#!/usr/bin/env bash
# Memuat dashboard Grafana sebagai kode (ConfigMap berlabel grafana_dashboard=1).
# Sidecar Grafana otomatis membaca ConfigMap ini, sehingga dashboard tetap ada
# walaupun Pod Grafana dihapus atau dipasang ulang (mendukung TC-13).
#
# Penanggung jawab: No. 35 Abdul Aziz
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
NS="${MONITORING_NAMESPACE:-monitoring}"
DASH_DIR="$ROOT_DIR/monitoring/grafana"

for f in "$DASH_DIR"/dashboard-*.json; do
  name="$(basename "$f" .json)"
  echo "==> ConfigMap $name dari $(basename "$f")"
  kubectl -n "$NS" create configmap "$name" --from-file="$(basename "$f")=$f" \
    --dry-run=client -o yaml | kubectl apply -f -
  kubectl -n "$NS" label configmap "$name" grafana_dashboard=1 --overwrite
done

echo
echo "Dashboard dimuat. Buka Grafana → Dashboards → 'STI Digital Services — Data Center Overview'."
echo "Jika belum muncul, tunggu ±30 detik (sidecar memeriksa ConfigMap secara berkala)."
