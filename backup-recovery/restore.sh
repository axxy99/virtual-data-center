#!/usr/bin/env bash
# Restore Virtual Data Center STI — Kelompok 6
# Penanggung jawab: No. 37 M. Fatih Alfanani
# Prosedur lengkap: backup-recovery/recovery-procedure.md §6
#
# Pemakaian:
#   bash backup-recovery/restore.sh list                 # daftar backup
#   bash backup-recovery/restore.sh app [FILE] [-y]      # restore data aplikasi (default: terbaru)
#   bash backup-recovery/restore.sh objects FILE [-y]    # terapkan ulang ekspor objek Kubernetes
#   bash backup-recovery/restore.sh etcd                 # tampilkan langkah restore etcd (manual)
set -euo pipefail
# shellcheck source=lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

MODE="${1:-}"; shift || true
FILE=""; YES=0
for a in "$@"; do
  case "$a" in
    -y|--yes) YES=1 ;;
    *) FILE="$a" ;;
  esac
done

confirm() {
  [ "$YES" -eq 1 ] && return 0
  local ans=""
  printf '%s Ketik "ya" untuk lanjut: ' "$1"
  read -r ans || true
  [ "$ans" = "ya" ] || { echo "Dibatalkan."; exit 1; }
}

restore_app() {
  local start
  [ -n "$FILE" ] || FILE="$(latest_backup "$BACKUP_DIR/app" app)"
  [ -n "$FILE" ] && [ -f "$FILE" ] || die "File backup aplikasi tidak ditemukan di $BACKUP_DIR/app"
  log "== Restore data aplikasi dari $(basename "$FILE")"
  sha256_verify "$FILE" || die "Checksum TIDAK cocok — file backup rusak. Pilih backup lain."
  confirm "Data aplikasi di namespace $NAMESPACE akan ditimpa dengan isi $(basename "$FILE")."
  start="$(date +%s)"
  case "$APP_STORAGE" in
    files)
      app_exec tar xzf - -C "$DATA_PATH" < "$FILE"
      log "Isi $DATA_PATH setelah restore:"
      app_exec ls -la "$DATA_PATH"
      ;;
    sqlite)
      # Simpan dulu kondisi sekarang agar restore yang salah bisa dibatalkan
      local pre
      pre="$BACKUP_DIR/app/pre-restore-$(date +%Y%m%d-%H%M%S).db"
      if app_exec python3 -c "$SQLITE_BACKUP_PY" "$DB_FILE" > "$pre" 2>/dev/null && [ -s "$pre" ]; then
        sha256_make "$pre"; log "Kondisi sebelum restore disimpan: $(basename "$pre")"
      else
        rm -f "$pre"; log "PERINGATAN: database lama tidak dapat disalin (mungkin belum ada)"
      fi
      app_exec python3 -c "$SQLITE_RESTORE_PY" "$DB_FILE" < "$FILE"
      ;;
    postgres)
      kubectl -n "$NAMESPACE" exec -i "$DB_TARGET" -- psql -U "$DB_USER" -d "$DB_NAME" < "$FILE"
      ;;
    mysql)
      kubectl -n "$NAMESPACE" exec -i "$DB_TARGET" -- sh -c 'mysql -u root -p"$MYSQL_ROOT_PASSWORD"' < "$FILE"
      ;;
    *) die "APP_STORAGE tidak dikenal: $APP_STORAGE";;
  esac
  log "OK  restore selesai dalam $(( $(date +%s) - start )) detik"
}

restore_objects() {
  [ -n "$FILE" ] && [ -f "$FILE" ] || die "Sebutkan file: restore.sh objects $BACKUP_DIR/k8s-objects/objects-....yaml"
  sha256_verify "$FILE" || die "Checksum TIDAK cocok"
  confirm "Objek Kubernetes dari $(basename "$FILE") akan diterapkan ulang (kubectl apply)."
  kubectl apply -f "$FILE"
  log "OK  objek diterapkan dari $(basename "$FILE")"
}

case "$MODE" in
  list)
    for d in app etcd k8s-objects; do
      echo "== $BACKUP_DIR/$d"
      ls -lt "$BACKUP_DIR/$d" 2>/dev/null | grep -v '\.sha256$' || true
    done ;;
  app)     restore_app ;;
  objects) restore_objects ;;
  etcd)
    cat <<'EOF'
Restore etcd MENGGANTI seluruh state cluster dan dilakukan manual di node control plane.
Lakukan hanya di cluster latihan atau dengan persetujuan dosen dan Kelompok 4.
Langkah lengkap: backup-recovery/recovery-procedure.md §6.3
  1. sudo mv /etc/kubernetes/manifests/{kube-apiserver,etcd}.yaml /root/manifests-backup/
  2. sudo etcdutl snapshot restore /backup/etcd/etcd-<waktu>.db --data-dir /var/lib/etcd-restore
  3. Ubah hostPath volume etcd-data di etcd.yaml menjadi /var/lib/etcd-restore
  4. sudo mv /root/manifests-backup/*.yaml /etc/kubernetes/manifests/
  5. kubectl get nodes && kubectl get pods -A
EOF
    ;;
  *) echo "Pemakaian: $0 list | app [FILE] [-y] | objects FILE [-y] | etcd"; exit 1 ;;
esac
