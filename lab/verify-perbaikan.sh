#!/usr/bin/env bash
# Menerapkan dan membuktikan dua perbaikan Kelompok 6 di lab (±10 menit):
#   1. SPOF monitoring (temuan TC-06): komponen inti monitoring dipindah ke control plane
#      → No. 33 (rancangan) & No. 34 (konfigurasi)
#   2. Temuan audit F-07: Grafana memakai penyimpanan persisten agar akun viewer tidak hilang
#      → No. 35
#
# Pemakaian (dari folder virtual-data-center, lab sudah terpasang):
#   bash lab/verify-perbaikan.sh
#
# Bukti: documentation/evidence/kelompok6/33_34_35_perbaikan-<waktu>.txt
#        + folder TC-06 baru + 35_uji-dashboard-sebagai-kode-<waktu>.txt
set -uo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"
EVID="documentation/evidence/kelompok6"
mkdir -p "$EVID"
TS="$(date +%Y%m%d-%H%M%S)"
OUT="$EVID/33_34_35_perbaikan-$TS.txt"
GRAFANA_URL="${GRAFANA_URL:-http://localhost:30300}"
CORE='monitoring-grafana|kube-state-metrics|kube-prometheus-operator|blackbox|prometheus-monitoring-kube-prometheus-prometheus'

hdr() { printf '\n\033[1;34m######## %s ########\033[0m\n' "$*"; }
placement() {
  kubectl -n monitoring get pods -o custom-columns=POD:.metadata.name,NODE:.spec.nodeName,STATUS:.status.phase --no-headers \
    | grep -E "$CORE" | grep -v admission
}
grafana_users() {
  curl -s -u "admin:$(cat monitoring/.grafana-admin-password)" "$GRAFANA_URL/api/users" \
    | grep -oE '"login":"[^"]+"' || echo "(gagal membaca akun)"
}

kubectl get nodes >/dev/null 2>&1 || { echo "Cluster tidak dapat dihubungi. Buka Docker Desktop dulu."; exit 1; }

{
  echo "# Bukti perbaikan SPOF monitoring dan temuan F-07 — $(date '+%Y-%m-%d %H:%M:%S %Z')"
  echo; echo "## SEBELUM — penempatan komponen inti monitoring (POD / NODE / STATUS)"; placement
  echo; echo "## SEBELUM — PVC di namespace monitoring"; kubectl -n monitoring get pvc 2>&1
  echo; echo "## SEBELUM — akun Grafana"; grafana_users
} | tee "$OUT"

hdr "Menerapkan konfigurasi baru (values.yaml + blackbox-values.yaml)"
if ! EXTRA_VALUES=lab/values-lab.yaml bash monitoring/prometheus/install.sh; then
  cat <<'EOF' | tee -a "$OUT"

GAGAL memasang konfigurasi baru. Periksa:
  kubectl -n monitoring get pods -o wide
  kubectl -n monitoring get pvc            # PVC Grafana Pending? → StorageClass bermasalah
  kubectl -n monitoring describe pod -l app.kubernetes.io/name=grafana
Jika PVC Grafana tidak pernah Bound, sementara jalankan:
  EXTRA_VALUES=lab/values-lab.yaml bash monitoring/prometheus/install.sh   # setelah set grafana.persistence.enabled=false
lalu kirim output perintah di atas.
EOF
  exit 1
fi
bash monitoring/grafana/apply-dashboard.sh >/dev/null

hdr "Menunggu Grafana dan membuat ulang akun viewer di penyimpanan persisten"
for _ in $(seq 1 36); do
  [ "$(curl -s -o /dev/null -w '%{http_code}' "$GRAFANA_URL/api/health")" = "200" ] && break; sleep 5
done
# Password viewer hanya ditampilkan di layar, tidak dicatat di file bukti (akan masuk Git)
bash monitoring/grafana/create-viewer.sh 2>&1 | tee /dev/stderr | sed -E 's#(Login: viewer / )[^ ]+#\1******** (disensor)#' >> "$OUT"

{
  echo; echo "## SESUDAH — penempatan komponen inti monitoring (POD / NODE / STATUS)"; placement
  echo; echo "## SESUDAH — PVC di namespace monitoring"; kubectl -n monitoring get pvc 2>&1
  echo; echo "## SESUDAH — akun Grafana"; grafana_users
} | tee -a "$OUT"

CP_NODE="$(kubectl get nodes -l node-role.kubernetes.io/control-plane -o jsonpath='{.items[0].metadata.name}')"
NOT_ON_CP="$(placement | awk -v cp="$CP_NODE" '$2!=cp' | grep -v Succeeded)"
{
  echo
  if [ -z "$NOT_ON_CP" ]; then
    echo "HASIL PENEMPATAN: SEMUA komponen inti monitoring berada di $CP_NODE (control plane)"
  else
    echo "HASIL PENEMPATAN: masih ada komponen di luar control plane:"; echo "$NOT_ON_CP"
  fi
} | tee -a "$OUT"

hdr "Uji F-07: hapus Pod Grafana, dashboard DAN akun viewer harus tetap ada"
bash lab/run-all-evidence.sh 35

hdr "Uji SPOF: ulangi TC-06 — alert NodeNotReady harus menyala"
NO_PAUSE=1 bash testing/simulate.sh TC-06
INC="$(ls -1t testing/incidents/INC-*-TC-06.md | head -n 1)"
{
  echo; echo "## Hasil TC-06 setelah perbaikan ($INC)"
  grep -E 'DETEKSI|CATATAN|PULIH' "$INC"
} | tee -a "$OUT"

hdr "RINGKASAN"
grep -qE 'SEMUA komponen inti' "$OUT" && echo "✅ Penempatan monitoring di control plane" || echo "❌ Penempatan monitoring belum sesuai"
grep -q 'alert NodeNotReady FIRING' "$INC" && echo "✅ Alert NodeNotReady menyala saat worker mati (SPOF tertutup)" || echo "❌ Alert NodeNotReady belum menyala — kirim isi $INC"
LAST35="$(ls -1t "$EVID"/35_uji-dashboard-sebagai-kode-*.txt | head -n 1)"
[ "$(grep -c '"login":"viewer"' "$LAST35")" -ge 2 ] && echo "✅ Akun viewer tetap ada setelah Pod Grafana dihapus (F-07 tertutup)" || echo "❌ Akun viewer hilang — kirim isi $LAST35"
echo
echo "Bukti: $OUT"
echo "       $LAST35"
echo "       $INC"
