#!/usr/bin/env bash
# Latihan Live Challenge Kelompok 6 — memberi gangguan ACAK pada lab tanpa
# memberi tahu jenisnya. Peserta harus mendiagnosis, menjelaskan, memperbaiki,
# dan membuktikan sistem normal kembali (sesuai aturan Live Challenge Bagian I).
#
# Pemakaian (dijalankan oleh "dosen" / anggota yang menguji):
#   bash testing/inject-fault.sh            # 1 gangguan acak
#   bash testing/inject-fault.sh 2          # 2 gangguan sekaligus (gaya TC-15)
#   bash testing/inject-fault.sh --list     # daftar semua gangguan yang mungkin
#   bash testing/inject-fault.sh --reveal   # tampilkan gangguan terakhir (setelah peserta selesai)
#   bash testing/inject-fault.sh --reset    # kembalikan lab ke kondisi normal
#
# Panduan: testing/live-challenge-latihan.md
#
# ⚠️ Khusus LAB kind (aplikasi dummy customer-app di namespace default).
#    Jangan dijalankan di cluster asli; Live Challenge sungguhan diberikan dosen.
set -uo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"
STATE="$ROOT_DIR/testing/.fault-state"
NS=default
MNS=monitoring

# Pengaman: hanya boleh berjalan di lab kind. (Aplikasi asli K5 juga berada di
# namespace default, jadi pemeriksaan memakai nama konteks kubectl.)
if [ -z "${FORCE_LAB:-}" ]; then
  case "$(kubectl config current-context 2>/dev/null)" in
    kind-*) ;;
    *) echo "Berhenti: konteks kubectl '$(kubectl config current-context 2>/dev/null)' bukan lab kind." >&2
       echo "Skrip ini hanya untuk latihan di lab. (Paksa dengan FORCE_LAB=1 jika yakin.)" >&2
       exit 1 ;;
  esac
fi

NAMES=(
  "F01 Grafana dihentikan (replicas=0)"
  "F02 Prometheus dihentikan (CR Prometheus replicas=0)"
  "F03 ConfigMap dashboard STI dihapus"
  "F04 Objek Probe customer-app dihapus"
  "F05 Alamat probe diubah ke path yang salah (/healthz)"
  "F06 Data pelanggan.csv dihapus"
  "F07 Aplikasi customer-app di-scale ke 0"
  "F08 targetPort Service customer-app diubah ke 8080"
  "F09 Worker latihan-k6-worker2 dimatikan"
  "F10 blackbox-exporter dihentikan (replicas=0)"
  "F11 node-exporter tidak bisa dijadwalkan (nodeSelector salah)"
  "F12 kube-state-metrics dihentikan (replicas=0)"
)

prom_cr() { kubectl -n $MNS get prometheus -o name | head -n 1; }

inject() {
  case "$1" in
    0)  kubectl -n $MNS scale deploy monitoring-grafana --replicas=0 ;;
    1)  kubectl -n $MNS patch "$(prom_cr)" --type merge -p '{"spec":{"replicas":0}}' ;;
    2)  kubectl -n $MNS delete configmap dashboard-sti-overview ;;
    3)  kubectl -n $MNS delete probe customer-app-health ;;
    4)  kubectl -n $MNS patch probe customer-app-health --type json \
          -p '[{"op":"replace","path":"/spec/targets/staticConfig/static/0","value":"http://customer-app.default.svc.cluster.local/healthz"}]' ;;
    5)  bash backup-recovery/backup.sh app >/dev/null 2>&1   # pastikan ada backup terbaru
        kubectl -n $NS exec deploy/customer-app -- rm -f /usr/share/nginx/html/pelanggan.csv ;;
    6)  kubectl -n $NS scale deploy customer-app --replicas=0 ;;
    7)  kubectl -n $NS patch svc customer-app --type json \
          -p '[{"op":"replace","path":"/spec/ports/0/targetPort","value":8080}]' ;;
    8)  docker stop latihan-k6-worker2 ;;
    9)  kubectl -n $MNS scale deploy blackbox-prometheus-blackbox-exporter --replicas=0 ;;
    10) kubectl -n $MNS patch ds monitoring-prometheus-node-exporter \
          -p '{"spec":{"template":{"spec":{"nodeSelector":{"latihan":"tidak-ada"}}}}}' ;;
    11) kubectl -n $MNS scale deploy monitoring-kube-state-metrics --replicas=0 ;;
  esac
}

reset_all() {
  echo "Mengembalikan lab ke kondisi normal..."
  docker start latihan-k6-worker2 >/dev/null 2>&1 || true
  kubectl -n $MNS scale deploy monitoring-grafana --replicas=1
  kubectl -n $MNS patch "$(prom_cr)" --type merge -p '{"spec":{"replicas":1}}'
  kubectl -n $MNS scale deploy blackbox-prometheus-blackbox-exporter --replicas=1
  kubectl -n $MNS scale deploy monitoring-kube-state-metrics --replicas=1
  kubectl -n $MNS patch ds monitoring-prometheus-node-exporter --type json \
    -p '[{"op":"remove","path":"/spec/template/spec/nodeSelector/latihan"}]' 2>/dev/null || true
  kubectl apply -f lab/dummy-app.yaml
  kubectl apply -f monitoring/prometheus/probe-customer-app.yaml
  bash monitoring/grafana/apply-dashboard.sh >/dev/null
  kubectl -n $NS rollout status deploy/customer-app --timeout=180s
  if ! kubectl -n $NS exec deploy/customer-app -- test -f /usr/share/nginx/html/pelanggan.csv 2>/dev/null; then
    bash backup-recovery/restore.sh app -y
  fi
  rm -f "$STATE"
  echo "Lab normal kembali."
}

case "${1:-1}" in
  --list)
    printf '%s\n' "${NAMES[@]}"; exit 0 ;;
  --reveal)
    if [ -f "$STATE" ]; then echo "Gangguan yang diberikan:"; cat "$STATE"; else echo "Belum ada gangguan yang tercatat."; fi
    exit 0 ;;
  --reset)
    reset_all; exit 0 ;;
  [1-4])
    COUNT="$1" ;;
  *)
    sed -n '2,15p' "$0"; exit 1 ;;
esac

[ -f "$STATE" ] && { echo "Masih ada gangguan aktif. Jalankan --reveal lalu --reset dulu."; exit 1; }

chosen=""
while [ "$(echo "$chosen" | wc -w | tr -d ' ')" -lt "$COUNT" ]; do
  i=$(( RANDOM % ${#NAMES[@]} ))
  case " $chosen " in *" $i "*) ;; *) chosen="$chosen $i" ;; esac
done

{
  echo "Waktu: $(date '+%Y-%m-%d %H:%M:%S')"
  for i in $chosen; do echo "  - ${NAMES[$i]}"; done
} > "$STATE"

for i in $chosen; do inject "$i" >/dev/null 2>&1; done

clear 2>/dev/null || true
cat <<EOF
=====================================================================
 LIVE CHALLENGE DIMULAI — $COUNT gangguan diberikan pada lab.
 Waktu mulai: $(date '+%H:%M:%S')

 Tugas peserta (sesuai aturan Bagian I):
   1. Diagnosis: temukan apa yang rusak (jangan langsung memperbaiki).
   2. Jelaskan penyebab dan dampaknya ke kelompok lain.
   3. Tunjukkan file konfigurasi yang terkait.
   4. Perbaiki.
   5. Buktikan sistem normal kembali (Prometheus Targets, dashboard, aplikasi).

 Penguji: setelah selesai, jalankan
   bash testing/inject-fault.sh --reveal    # cocokkan dengan jawaban peserta
   bash testing/inject-fault.sh --reset     # jika ada yang belum pulih
=====================================================================
EOF
