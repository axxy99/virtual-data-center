# shellcheck shell=bash
# Profil terminal untuk SISTEM TERINTEGRASI (3 VM Vagrant di MacBook) — Kelompok 6
# Pemakaian, dari folder virtual-data-center:
#   source integrasi-sistem/env.sh
#   bash presentasi/demo.sh cek
# Kembali ke lab kind: buka terminal baru.
_root="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")/.." && pwd)"
export KUBECONFIG="$_root/integrasi-sistem/kubeconfig"      # diambil dari dc-control (tidak di-commit)
export VDC_ENV=config/sistem-asli.env                         # nilai handover K5 (namespace default, port 30080)
set -a; . "$_root/config/sistem-asli.env"; set +a             # PROM_URL, GRAFANA_URL, APP_* untuk demo.sh
export VAGRANT_DIR="$_root/integrasi-sistem"                  # TC-06: vagrant halt/up worker
export VAGRANT_DEFAULT_PROVIDER=virtualbox
# Image yang benar-benar berjalan di VM arm64 (image K5 zakiafwanda:v1.0.0 hanya amd64)
export IMAGES=docker.io/lenitriagstn/nusantara-customer:v1.0.2
unset _root
echo "[sistem terintegrasi] Grafana $GRAFANA_URL · Prometheus $PROM_URL · aplikasi $APP_NODEPORT_URL"
