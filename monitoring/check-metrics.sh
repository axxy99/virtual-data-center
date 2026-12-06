#!/usr/bin/env bash
# Memverifikasi seluruh metrik penting M-01 s.d. M-15 (monitoring-architecture.md §5)
# langsung ke API Prometheus, lalu menyimpan hasilnya sebagai bukti.
#
# Penanggung jawab: No. 33 Muhammad Aziz Baihaqi
#
# Pemakaian:
#   bash monitoring/check-metrics.sh                               # lab: http://localhost:30900
#   PROM_URL=http://192.168.56.11:30900 bash monitoring/check-metrics.sh
#   APP_NS=default APP_DEPLOY=customer-app bash monitoring/check-metrics.sh
#   VDC_ENV=config/sistem-asli.env bash monitoring/check-metrics.sh  # sistem asli
set -uo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# Profil sistem asli (opsional): export VDC_ENV=config/sistem-asli.env
. "$ROOT_DIR/config/load-env.sh"
PROM_URL="${PROM_URL:-http://localhost:30900}"
APP_NS="${APP_NS:-default}"
APP_DEPLOY="${APP_DEPLOY:-customer-app}"
OUT_DIR="$ROOT_DIR/documentation/evidence/kelompok6"
OUT="$OUT_DIR/metrics-check-$(date +%Y%m%d-%H%M%S).txt"
mkdir -p "$OUT_DIR"

IDS=(M-01 M-02 M-03 M-04 M-05 M-06 M-07 M-08 M-09a M-09b M-10 M-11 M-12 M-13a M-13b M-14 M-15)
NAMES=(
  "CPU utilization per node (%)"
  "Memory utilization per node (%)"
  "Disk usage root filesystem (%)"
  "Trafik jaringan masuk (byte/s)"
  "Status node Ready"
  "Jumlah node Ready"
  "Pod Running per namespace"
  "Pod Pending/Failed/Unknown"
  "Replika diinginkan"
  "Replika tersedia"
  "Restart container 1 jam"
  "Ketersediaan endpoint /health"
  "Waktu respons endpoint (s)"
  "CPU Pod aplikasi (core)"
  "Memori Pod aplikasi (byte)"
  "Target scrape DOWN (boleh kosong)"
  "Pemakaian PVC (%) (boleh kosong di local-path)"
)
QUERIES=(
  '100 - (avg by (instance) (rate(node_cpu_seconds_total{mode="idle"}[5m])) * 100)'
  '(1 - node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes) * 100'
  '(1 - node_filesystem_avail_bytes{mountpoint="/",fstype!="tmpfs"} / node_filesystem_size_bytes{mountpoint="/",fstype!="tmpfs"}) * 100'
  'rate(node_network_receive_bytes_total{device!~"lo|veth.*|cali.*|flannel.*|cni.*"}[5m])'
  'kube_node_status_condition{condition="Ready",status="true"}'
  'sum(kube_node_status_condition{condition="Ready",status="true"})'
  'sum by (namespace) (kube_pod_status_phase{phase="Running"})'
  'sum by (namespace, phase) (kube_pod_status_phase{phase=~"Pending|Failed|Unknown"})'
  "kube_deployment_spec_replicas{namespace=\"$APP_NS\",deployment=\"$APP_DEPLOY\"}"
  "kube_deployment_status_replicas_available{namespace=\"$APP_NS\",deployment=\"$APP_DEPLOY\"}"
  "increase(kube_pod_container_status_restarts_total{namespace=\"$APP_NS\"}[1h])"
  "probe_success{job=~\".*$APP_DEPLOY.*\"}"
  "probe_duration_seconds{job=~\".*$APP_DEPLOY.*\"}"
  "sum by (pod) (rate(container_cpu_usage_seconds_total{namespace=\"$APP_NS\",pod=~\"$APP_DEPLOY.*\",container!=\"\"}[5m]))"
  "sum by (pod) (container_memory_working_set_bytes{namespace=\"$APP_NS\",pod=~\"$APP_DEPLOY.*\",container!=\"\"})"
  'up == 0'
  'kubelet_volume_stats_used_bytes / kubelet_volume_stats_capacity_bytes * 100'
)

if ! curl -s -o /dev/null "$PROM_URL/-/ready"; then
  echo "ERROR: Prometheus tidak dapat dihubungi di $PROM_URL" >&2
  exit 1
fi

{
  echo "Verifikasi metrik Virtual Data Center STI — Kelompok 6"
  echo "Waktu      : $(date '+%Y-%m-%d %H:%M:%S %Z')"
  echo "Prometheus : $PROM_URL"
  echo "Aplikasi   : $APP_NS/$APP_DEPLOY"
  echo
  printf '%-6s %-48s %-8s %s\n' "ID" "Metrik" "Seri" "Contoh nilai"
  printf '%s\n' "------------------------------------------------------------------------------------------"
} | tee "$OUT"

ok=0; empty=0; err=0
i=0
while [ $i -lt ${#IDS[@]} ]; do
  resp="$(curl -sG "$PROM_URL/api/v1/query" --data-urlencode "query=${QUERIES[$i]}" | tr -d ' \n')"
  if ! printf '%s' "$resp" | grep -q '"status":"success"'; then
    count="ERROR"; sample="$(printf '%s' "$resp" | head -c 80)"
  else
    count="$(printf '%s' "$resp" | grep -o '"metric":' | wc -l | tr -d ' ')"
    sample="$(printf '%s' "$resp" | grep -o '"value":\[[^]]*\]' | head -n 1 | sed 's/.*,"\(.*\)"\]/\1/')"
  fi
  case "$count" in 0) empty=$((empty+1));; ERROR) err=$((err+1));; *) ok=$((ok+1));; esac
  printf '%-6s %-48s %-8s %s\n' "${IDS[$i]}" "${NAMES[$i]}" "$count" "${sample:-—}" | tee -a "$OUT"
  i=$((i+1))
done

{
  echo
  echo "Ringkasan: $ok metrik berisi data, $empty metrik kosong, $err query error."
  echo "Catatan: M-14 kosong berarti tidak ada target DOWN (sehat)."
  echo "         M-15 kosong wajar untuk volume hostPath/local-path (kubelet tidak menghitungnya);"
  echo "         pantau disk node tempat PV berada lewat M-04 (sistem asli: dc-worker1)."
} | tee -a "$OUT"

echo
echo "Bukti disimpan: ${OUT#$ROOT_DIR/}"
