#!/usr/bin/env bash
# Fungsi bersama untuk backup.sh dan restore.sh — Kelompok 6 (No. 37)
# Kompatibel dengan bash 3.2 (macOS) dan Linux.

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# Profil sistem asli (opsional): export VDC_ENV=config/sistem-asli.env
# shellcheck source=../config/load-env.sh
. "$ROOT_DIR/config/load-env.sh"
# Tanpa profil: backup.env (jika ada) atau nilai bawaan lab di bawah.
if [ -z "${VDC_ENV:-}" ]; then
  ENV_FILE="${BACKUP_ENV:-$ROOT_DIR/backup-recovery/backup.env}"
  # shellcheck disable=SC1090
  [ -f "$ENV_FILE" ] && . "$ENV_FILE"
fi

NAMESPACE="${NAMESPACE:-default}"
APP_SELECTOR="${APP_SELECTOR:-app=customer-app}"
APP_CONTAINER="${APP_CONTAINER:-}"
APP_STORAGE="${APP_STORAGE:-files}"
DATA_PATH="${DATA_PATH:-/usr/share/nginx/html}"
DB_FILE="${DB_FILE:-$DATA_PATH/customers.db}"   # untuk APP_STORAGE=sqlite
DB_TARGET="${DB_TARGET:-deploy/postgres}"
DB_USER="${DB_USER:-postgres}"
DB_NAME="${DB_NAME:-customers}"
BACKUP_DIR="${BACKUP_DIR:-$ROOT_DIR/backups}"
COPY_TO="${COPY_TO:-}"
RETENTION_APP="${RETENTION_APP:-7}"
RETENTION_ETCD="${RETENTION_ETCD:-3}"
RETENTION_OBJECTS="${RETENTION_OBJECTS:-3}"
KIND_CLUSTER="${KIND_CLUSTER:-latihan-k6}"

mkdir -p "$BACKUP_DIR/app" "$BACKUP_DIR/etcd" "$BACKUP_DIR/k8s-objects"
LOG_FILE="$BACKUP_DIR/backup.log"

log() {
  local line
  line="$(date '+%Y-%m-%d %H:%M:%S') $*"
  echo "$line"
  echo "$line" >> "$LOG_FILE"
}

die() { log "ERROR: $*"; exit 1; }

# Checksum (macOS memakai shasum, Linux memakai sha256sum)
sha256_make() {   # $1 = path file
  local dir name
  dir="$(dirname "$1")"; name="$(basename "$1")"
  if command -v sha256sum >/dev/null 2>&1; then
    (cd "$dir" && sha256sum "$name" > "$name.sha256")
  else
    (cd "$dir" && shasum -a 256 "$name" > "$name.sha256")
  fi
}

sha256_verify() { # $1 = path file; mengembalikan 0 jika cocok
  local dir name
  dir="$(dirname "$1")"; name="$(basename "$1")"
  [ -f "$1.sha256" ] || { log "PERINGATAN: file checksum $name.sha256 tidak ada"; return 0; }
  if command -v sha256sum >/dev/null 2>&1; then
    (cd "$dir" && sha256sum -c "$name.sha256")
  else
    (cd "$dir" && shasum -a 256 -c "$name.sha256")
  fi
}

file_size() { wc -c < "$1" | tr -d ' '; }

app_pod() {
  kubectl -n "$NAMESPACE" get pod -l "$APP_SELECTOR" \
    --field-selector=status.phase=Running \
    -o jsonpath='{.items[0].metadata.name}' 2>/dev/null
}

# kubectl exec ke container aplikasi; argumen = perintah
app_exec() {
  local pod
  pod="$(app_pod)"
  [ -n "$pod" ] || die "Tidak ada Pod Running dengan label $APP_SELECTOR di namespace $NAMESPACE"
  if [ -n "$APP_CONTAINER" ]; then
    kubectl -n "$NAMESPACE" exec -i "$pod" -c "$APP_CONTAINER" -- "$@"
  else
    kubectl -n "$NAMESPACE" exec -i "$pod" -- "$@"
  fi
}

copy_out() {      # $1 = file, $2 = subfolder
  [ -n "$COPY_TO" ] || return 0
  if mkdir -p "$COPY_TO/$2" 2>/dev/null && [ -w "$COPY_TO/$2" ]; then
    cp "$1" "$1.sha256" "$COPY_TO/$2/" && log "Salinan ke $COPY_TO/$2/"
  else
    log "PERINGATAN: COPY_TO=$COPY_TO tidak dapat ditulis, salinan kedua dilewati"
  fi
}

apply_retention() { # $1 = folder, $2 = awalan nama, $3 = jumlah disimpan
  ls -1t "$1"/"$2"-* 2>/dev/null | grep -v '\.sha256$' | tail -n +"$(( $3 + 1 ))" | \
    while read -r old; do
      rm -f "$old" "$old.sha256"
      log "Retensi: hapus $(basename "$old")"
    done || true
}

# ---------------------------------------------------------------- SQLite
# Image aplikasi K3 (python:3.12-slim) tidak punya CLI sqlite3, tetapi punya modul
# Python sqlite3. Backup memakai SQLite Online Backup API (sama dengan saran
# recovery-guide K3) sehingga hasilnya konsisten walaupun aplikasi sedang menulis.
SQLITE_BACKUP_PY='import os, sqlite3, sys, tempfile
db = sys.argv[1]
if not os.path.isfile(db):
    sys.exit("File database tidak ditemukan: " + db)
src = sqlite3.connect("file:" + db + "?mode=ro", uri=True)
fd, tmp = tempfile.mkstemp(suffix=".db"); os.close(fd)
dst = sqlite3.connect(tmp); src.backup(dst); dst.close(); src.close()
with open(tmp, "rb") as f:
    sys.stdout.buffer.write(f.read())
os.remove(tmp)'

SQLITE_RESTORE_PY='import os, sqlite3, sys, tempfile
db = sys.argv[1]
data = sys.stdin.buffer.read()
if not data.startswith(b"SQLite format 3"):
    sys.exit("Input bukan file SQLite, restore dibatalkan")
fd, tmp = tempfile.mkstemp(suffix=".db"); os.write(fd, data); os.close(fd)
src = sqlite3.connect(tmp)
if src.execute("PRAGMA integrity_check").fetchone()[0] != "ok":
    sys.exit("File backup gagal integrity_check, restore dibatalkan")
dst = sqlite3.connect(db); src.backup(dst)
tables = [r[0] for r in dst.execute("SELECT name FROM sqlite_master WHERE type=?", ("table",))]
for t in tables:
    if not t.startswith("sqlite_"):
        print("  tabel %s: %d baris" % (t, dst.execute("SELECT COUNT(*) FROM \"%s\"" % t).fetchone()[0]))
dst.close(); src.close(); os.remove(tmp)'

# Periksa file backup SQLite di mesin lokal (jika python3 tersedia)
sqlite_check_local() { # $1 = file
  head -c 15 "$1" | grep -q 'SQLite format 3' || { log "File $(basename "$1") bukan database SQLite"; return 1; }
  if command -v python3 >/dev/null 2>&1; then
    local res
    res="$(python3 -c 'import sqlite3,sys; print(sqlite3.connect(sys.argv[1]).execute("PRAGMA integrity_check").fetchone()[0])' "$1" 2>&1)"
    [ "$res" = "ok" ] || { log "integrity_check gagal: $res"; return 1; }
    log "integrity_check: ok"
  fi
}

latest_backup() { # $1 = folder, $2 = awalan
  ls -1t "$1"/"$2"-* 2>/dev/null | grep -v '\.sha256$' | head -n 1 || true
}
