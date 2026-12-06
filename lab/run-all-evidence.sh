#!/usr/bin/env bash
# Menjalankan SEMUA pekerjaan Kelompok 6 yang bisa dikerjakan di lab, berurutan,
# lalu menyimpan bukti teksnya. Screenshot tetap diambil manual
# (lihat documentation/evidence/kelompok6/SCREENSHOT-CHECKLIST.md).
#
# Pemakaian (dari folder virtual-data-center, lab sudah terpasang):
#   bash lab/run-all-evidence.sh            # semua (±30–40 menit)
#   bash lab/run-all-evidence.sh 33 34 35   # hanya bagian tertentu
#   bash lab/run-all-evidence.sh 38         # hanya simulasi
#
# Nomor: 33 metrik · 34 Prometheus · 35 Grafana · 36 audit · 37 backup · 38 simulasi
set -uo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"
EVID="documentation/evidence/kelompok6"
mkdir -p "$EVID"
TS="$(date +%Y%m%d-%H%M%S)"
LOG="$EVID/run-all-$TS.log"
PROM_URL="${PROM_URL:-http://localhost:30900}"
GRAFANA_URL="${GRAFANA_URL:-http://localhost:30300}"
STEPS="${*:-33 34 35 36 37 38}"
SUMMARY=""

exec > >(tee -a "$LOG") 2>&1

hdr()  { printf '\n\033[1;34m######## %s ########\033[0m\n' "$*"; }
note() { SUMMARY="${SUMMARY}$1
"; }
want() { case " $STEPS " in *" $1 "*) return 0;; *) return 1;; esac; }

hdr "Pemeriksaan awal"
if ! kubectl get nodes >/dev/null 2>&1; then
  echo "Cluster tidak dapat dihubungi. Buka Docker Desktop lalu tunggu 1–2 menit, atau jalankan: bash lab/setup-lab.sh"
  exit 1
fi
kubectl config current-context
kubectl get nodes
kubectl -n monitoring get pods
curl -s -o /dev/null "$PROM_URL/-/ready" || { echo "Prometheus belum siap di $PROM_URL"; exit 1; }

# ------------------------------------------------------------------ 33
if want 33; then
  hdr "No. 33 — Verifikasi metrik M-01 s.d. M-15"
  if bash monitoring/check-metrics.sh; then note "33  OK   metrics-check-*.txt"; else note "33  GAGAL cek metrik"; fi
fi

# ------------------------------------------------------------------ 34
if want 34; then
  hdr "No. 34 — Versi komponen, status target, aturan alert"
  OUT="$EVID/34_prometheus-status-$TS.txt"
  {
    echo "# Status Prometheus — $(date '+%Y-%m-%d %H:%M:%S %Z')"
    echo; echo "## Release Helm (isi tabel Catatan versi di prometheus-design.md)"; helm list -n monitoring
    echo; echo "## Versi Kubernetes"; kubectl version 2>/dev/null
    echo; echo "## Image yang berjalan di namespace monitoring"
    kubectl -n monitoring get pods -o jsonpath='{range .items[*]}{range .spec.containers[*]}{.image}{"\n"}{end}{end}' | sort -u
    echo; echo "## Kesehatan target scrape (jumlah per status)"
    curl -s "$PROM_URL/api/v1/targets?state=active" | tr -d ' \n' | grep -oE '"health":"[a-z]+"' | sort | uniq -c
    echo; echo "## Daftar job target"
    curl -s "$PROM_URL/api/v1/targets?state=active" | tr -d ' \n' | grep -oE '"scrapePool":"[^"]+"' | sort -u
    echo; echo "## Aturan alert sti-vdc yang termuat"
    curl -s "$PROM_URL/api/v1/rules" | tr -d '\n' | grep -oE '"name":"(sti-vdc[^"]*|[A-Z][A-Za-z]+)"' | grep -E 'sti-vdc|NodeNotReady|NodeHigh|NodeDisk|AppEndpoint|AppReplicas|PodRestarting|PodNotHealthy|ScrapeTarget' | sort -u
    echo; echo "## Alert yang sedang aktif (firing)"
    curl -sG "$PROM_URL/api/v1/query" --data-urlencode 'query=ALERTS{alertstate="firing"}' | tr -d ' \n' | grep -oE '"alertname":"[^"]+"' | sort | uniq -c || true
  } > "$OUT" 2>&1
  cat "$OUT"
  hdr "No. 34 — Uji idempotency (helm upgrade ulang tanpa perubahan)"
  before="$(kubectl -n monitoring get pods --field-selector=status.phase=Running -o jsonpath='{range .items[*]}{.metadata.name}{"\n"}{end}' | sort)"
  EXTRA_VALUES=lab/values-lab.yaml bash monitoring/prometheus/install.sh >/dev/null 2>&1
  after="$(kubectl -n monitoring get pods --field-selector=status.phase=Running -o jsonpath='{range .items[*]}{.metadata.name}{"\n"}{end}' | sort)"
  {
    echo "# Uji idempotency — $(date '+%Y-%m-%d %H:%M:%S')"
    echo "Pod sebelum:"; echo "$before"; echo; echo "Pod sesudah:"; echo "$after"; echo
    if [ "$before" = "$after" ]; then echo "HASIL: SAMA — tidak ada Pod yang dibuat ulang (idempotent)"; else echo "HASIL: BERBEDA — ada Pod yang dibuat ulang"; fi
    echo; helm history monitoring -n monitoring | tail -n 5
  } | tee "$EVID/34_idempotency-$TS.txt"
  note "34  OK   34_prometheus-status, 34_idempotency"
fi

# ------------------------------------------------------------------ 35
if want 35; then
  hdr "No. 35 — Dashboard sebagai kode (hapus Pod Grafana, dashboard harus tetap ada)"
  PW="$(cat monitoring/.grafana-admin-password)"
  OUT="$EVID/35_uji-dashboard-sebagai-kode-$TS.txt"
  search() { curl -s -u "admin:$PW" "$GRAFANA_URL/api/search?query=STI" | grep -oE '"title":"[^"]+"' || echo "(tidak ditemukan)"; }
  users()  { curl -s -u "admin:$PW" "$GRAFANA_URL/api/users" | grep -oE '"login":"[^"]+"' || echo "(gagal membaca akun)"; }
  {
    echo "# Uji dashboard sebagai kode — $(date '+%Y-%m-%d %H:%M:%S')"
    echo "## Sebelum: dashboard di Grafana"; search
    echo "## Sebelum: akun Grafana"; users
    echo "## Pod Grafana sebelum"; kubectl -n monitoring get pods -l app.kubernetes.io/name=grafana
    echo; echo "## Menghapus Pod Grafana"
    kubectl -n monitoring delete pod -l app.kubernetes.io/name=grafana
    kubectl -n monitoring rollout status deploy/monitoring-grafana --timeout=300s
    for _ in $(seq 1 30); do [ "$(curl -s -o /dev/null -w '%{http_code}' "$GRAFANA_URL/api/health")" = "200" ] && break; sleep 5; done
    sleep 20
    echo; echo "## Pod Grafana sesudah (nama baru)"; kubectl -n monitoring get pods -l app.kubernetes.io/name=grafana
    echo "## Sesudah: dashboard di Grafana"; search
    echo "## Sesudah: akun Grafana (viewer harus tetap ada — temuan F-07)"; users
  } 2>&1 | tee "$OUT"
  if grep -q 'STI Digital Services' "$OUT"; then note "35  OK   dashboard tetap ada setelah Pod dihapus"; else note "35  CEK  dashboard tidak ditemukan — jalankan apply-dashboard.sh"; fi
  if [ "$(grep -c '"login":"viewer"' "$OUT")" -ge 2 ]; then note "35  OK   akun viewer tetap ada setelah Pod dihapus (F-07 tertutup)"; else note "35  CEK  akun viewer hilang/tidak ada — jalankan create-viewer.sh, periksa persistence"; fi
fi

# ------------------------------------------------------------------ 36
if want 36; then
  hdr "No. 36 — Audit keamanan cluster, image, monitoring, repository"
  bash security/run-audit.sh
  RES="$(ls -1td security/results/*/ 2>/dev/null | head -n 1)"
  hdr "No. 36 — Audit node (setara VM) di lab"
  for n in latihan-k6-control-plane latihan-k6-worker; do
    docker exec -i "$n" bash -s < security/audit-vm.sh > "${RES}vm-$n.txt" 2>&1
    echo "Disimpan: ${RES}vm-$n.txt"; grep -E 'Hardening index' "${RES}vm-$n.txt" || true
  done
  note "36  OK   ${RES:-security/results/} — isi tabel di security/audit-report.md"
fi

# ------------------------------------------------------------------ 37
if want 37; then
  hdr "No. 37 — Backup lengkap (aplikasi, etcd, objek Kubernetes)"
  if bash backup-recovery/backup.sh all; then
    bash backup-recovery/restore.sh list
    cp backups/backup.log "$EVID/37_backup-log-$TS.txt" 2>/dev/null
    note "37  OK   backup all + 37_backup-log (bukti restore: TC-14 di bagian 38)"
  else
    note "37  GAGAL backup — lihat log"
  fi
fi

# ------------------------------------------------------------------ 38
if want 38; then
  for tc in TC-07 TC-08 TC-12 TC-14 TC-13 TC-06 TC-15; do
    hdr "No. 38 — Simulasi $tc"
    if NO_PAUSE=1 bash testing/simulate.sh "$tc"; then
      res="$(ls -1t testing/incidents/INC-*-"$tc".md 2>/dev/null | head -n 1)"
      note "38  $tc  $(grep -E '^\| Hasil' "$res" 2>/dev/null | awk -F'|' '{print $3}' | tr -d ' ')  ${res}"
    else
      note "38  $tc  GAGAL dijalankan"
    fi
    sleep 20
  done
fi

hdr "RINGKASAN"
printf '%s' "$SUMMARY"
cat <<EOF

Log lengkap : $LOG
Bukti teks  : $EVID/  dan  security/results/  dan  testing/incidents/
Selanjutnya :
  1. Ambil screenshot sesuai $EVID/SCREENSHOT-CHECKLIST.md
  2. Lengkapi bagian bertanda "isi" di testing/incidents/INC-*.md
  3. Isi tabel hasil & temuan di security/audit-report.md
  4. Commit (lihat GIT-PANDUAN.md)
EOF
