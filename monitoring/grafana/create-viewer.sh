#!/usr/bin/env bash
# Membuat akun Grafana berperan Viewer untuk dosen dan kelompok lain.
# Penanggung jawab: No. 35 Abdul Aziz
#
# Pemakaian:
#   bash monitoring/grafana/create-viewer.sh                    # lab: http://localhost:30300
#   GRAFANA_URL=http://192.168.56.11:30300 bash monitoring/grafana/create-viewer.sh
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
# Profil sistem asli (opsional): export VDC_ENV=config/sistem-asli.env
. "$ROOT_DIR/config/load-env.sh"
GRAFANA_URL="${GRAFANA_URL:-http://localhost:30300}"
ADMIN_PASSWORD="$(cat "$ROOT_DIR/${GRAFANA_PASSWORD_FILE:-monitoring/.grafana-admin-password}")"
VIEWER_USER="${VIEWER_USER:-viewer}"
VIEWER_PASSWORD="${VIEWER_PASSWORD:-$(openssl rand -base64 12 | tr -d '/+=' | cut -c1-12)}"

code="$(curl -s -o /tmp/grafana-viewer.json -w '%{http_code}' -u "admin:$ADMIN_PASSWORD" \
  -H 'Content-Type: application/json' \
  -X POST "$GRAFANA_URL/api/admin/users" \
  -d "{\"name\":\"Viewer\",\"login\":\"$VIEWER_USER\",\"password\":\"$VIEWER_PASSWORD\"}")"

case "$code" in
  200) echo "Akun dibuat. Login: $VIEWER_USER / $VIEWER_PASSWORD (peran Viewer)";;
  412) echo "Akun '$VIEWER_USER' sudah ada.";;
  *)   echo "Gagal membuat akun (HTTP $code):"; cat /tmp/grafana-viewer.json; echo; exit 1;;
esac
