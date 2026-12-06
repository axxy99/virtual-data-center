#!/usr/bin/env bash
# Memasang lab latihan Kelompok 6 di laptop (macOS/Linux) dengan satu perintah:
#   cluster kind 3 node + aplikasi dummy + Prometheus/Grafana/blackbox + alert + dashboard
#
# Pemakaian (dari folder virtual-data-center):
#   bash lab/setup-lab.sh
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CLUSTER_NAME="latihan-k6"
cd "$ROOT_DIR"

log() { printf '\n\033[1;34m==> %s\033[0m\n' "$*"; }

log "Memeriksa tool"
missing=""
for t in docker kind kubectl helm openssl curl; do
  if command -v "$t" >/dev/null 2>&1; then printf '  %-8s OK\n' "$t"; else printf '  %-8s BELUM ADA\n' "$t"; missing="$missing $t"; fi
done
if [ -n "$missing" ]; then
  cat <<EOF

Tool belum lengkap:$missing
Di macOS:
  1. Pasang Docker Desktop (https://www.docker.com/products/docker-desktop/) lalu buka aplikasinya.
     Settings → Resources → Memory minimal 6 GB.
  2. brew install kind kubectl helm
Setelah itu jalankan ulang: bash lab/setup-lab.sh
EOF
  exit 1
fi
docker info >/dev/null 2>&1 || { echo "Docker belum berjalan. Buka Docker Desktop dulu."; exit 1; }

log "Cluster kind '$CLUSTER_NAME' (1 control plane + 2 worker)"
if kind get clusters 2>/dev/null | grep -qx "$CLUSTER_NAME"; then
  echo "Cluster sudah ada, dipakai ulang."
else
  kind create cluster --config lab/kind-config.yaml
fi
kubectl config use-context "kind-$CLUSTER_NAME"
kubectl wait --for=condition=Ready nodes --all --timeout=300s
kubectl get nodes -o wide

log "Aplikasi dummy customer-app (pengganti aplikasi K3/K5)"
kubectl apply -f lab/dummy-app.yaml
kubectl rollout status deploy/customer-app --timeout=300s

log "Stack monitoring (No. 34)"
EXTRA_VALUES=lab/values-lab.yaml bash monitoring/prometheus/install.sh

log "Dashboard Grafana (No. 35)"
bash monitoring/grafana/apply-dashboard.sh

log "Menunggu Grafana dapat diakses di http://localhost:30300"
for _ in $(seq 1 36); do
  [ "$(curl -s -o /dev/null -w '%{http_code}' http://localhost:30300/api/health)" = "200" ] && break
  sleep 5
done
bash monitoring/grafana/create-viewer.sh || true

cat <<EOF

=====================================================================
 LAB SIAP
   Aplikasi   : http://localhost:30080          (/health, /pelanggan.csv)
   Prometheus : http://localhost:30900          (Status → Targets, Alerts)
   Grafana    : http://localhost:30300          user: admin
                password: $(cat monitoring/.grafana-admin-password)
                Dashboard: "STI Digital Services — Data Center Overview"

 Langkah berikutnya (tunggu ±2 menit agar metrik terkumpul):
   bash monitoring/check-metrics.sh         # No. 33 verifikasi metrik
   bash security/run-audit.sh               # No. 36 audit keamanan
   bash backup-recovery/backup.sh all       # No. 37 backup
   bash testing/simulate.sh TC-07           # No. 38 simulasi gangguan
 Panduan lengkap: lab/README.md
=====================================================================
EOF
