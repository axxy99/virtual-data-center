#!/usr/bin/env bash
# Instalasi stack monitoring Kelompok 6 (Prometheus, Grafana, exporter, blackbox,
# aturan alert, probe aplikasi). Aman dijalankan berulang kali (idempotent).
#
# Penanggung jawab: No. 34 Jenifer Magdalena
#
# Pemakaian:
#   VDC_ENV=config/sistem-asli.env bash monitoring/prometheus/install.sh   # cluster asli
#   EXTRA_VALUES=lab/values-lab.yaml bash monitoring/prometheus/install.sh   # lab kind di Mac
#
# Profil asli (VDC_PROFILE=asli, diisi oleh config/sistem-asli.env):
#   - values tambahan monitoring/prometheus/values-sistem-asli.yaml
#   - PV statis Grafana + Prometheus (grafana-pv.sh) karena cluster asli tanpa StorageClass dinamis
#   - probe aplikasi asli probe-nusantara-customer.yaml
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
# Profil sistem asli (opsional): export VDC_ENV=config/sistem-asli.env
. "$ROOT_DIR/config/load-env.sh"
NS="${MONITORING_NAMESPACE:-monitoring}"
VALUES="$ROOT_DIR/monitoring/prometheus/values.yaml"
EXTRA_VALUES="${EXTRA_VALUES:-}"
PROFILE="${VDC_PROFILE:-lab}"
if [ "$PROFILE" = "asli" ] && [ -z "$EXTRA_VALUES" ]; then
  EXTRA_VALUES="monitoring/prometheus/values-sistem-asli.yaml"
fi
case "$PROFILE" in
  asli) PROBE_FILE="monitoring/prometheus/probe-nusantara-customer.yaml" ;;
  *)    PROBE_FILE="monitoring/prometheus/probe-customer-app.yaml" ;;
esac
# Lab dan sistem asli memakai file password terpisah (sistem-asli.env: ...-asli)
PASSWORD_REL="${GRAFANA_PASSWORD_FILE:-monitoring/.grafana-admin-password}"
PASSWORD_FILE="$ROOT_DIR/$PASSWORD_REL"

# Versi chart DIKUNCI agar instalasi ulang idempotent (lihat 34_idempotency:
# tanpa versi, Helm mengambil chart terbaru 94.2.0 sehingga Pod dibuat ulang).
# Ubah angka ini hanya bila memang ingin upgrade, lalu commit perubahannya.
KPS_VERSION="${KPS_VERSION:-94.2.0}"
BLACKBOX_VERSION="${BLACKBOX_VERSION:-12.0.0}"

installed_version() {  # $1 = nama release → versi chart yang terpasang
  helm list -n "$NS" -f "^$1\$" -o json 2>/dev/null \
    | grep -oE '"chart":"[^"]+"' | head -n 1 | sed -E 's/.*-([0-9]+\.[0-9]+\.[0-9]+)"$/\1/'
}

log() { printf '\n==> %s\n' "$*"; }

for tool in kubectl helm openssl; do
  command -v "$tool" >/dev/null 2>&1 || { echo "ERROR: '$tool' belum terpasang." >&2; exit 1; }
done

CONTEXT="$(kubectl config current-context)"
log "Profil: $PROFILE    Konteks kubectl: $CONTEXT"
# Pengaman: profil asli tidak boleh dipasang ke lab kind (PVC Grafana lab sudah
# terikat StorageClass "standard" dan tidak bisa diubah → helm upgrade gagal).
if [ "$PROFILE" = "asli" ] && [ -z "${FORCE_PROFILE:-}" ]; then
  case "$CONTEXT" in
    kind-*|docker-desktop|minikube)
      echo "ERROR: profil ASLI (VDC_ENV=${VDC_ENV:-}) tetapi kubectl mengarah ke cluster lab '$CONTEXT'." >&2
      echo "       Untuk lab jalankan:  unset VDC_ENV; EXTRA_VALUES=lab/values-lab.yaml bash monitoring/prometheus/install.sh" >&2
      exit 1 ;;
  esac
fi
kubectl get nodes

log "Namespace $NS"
kubectl create namespace "$NS" --dry-run=client -o yaml | kubectl apply -f -

log "Secret admin Grafana (grafana-admin)"
if kubectl -n "$NS" get secret grafana-admin >/dev/null 2>&1; then
  echo "Secret sudah ada, password tidak diubah."
  kubectl -n "$NS" get secret grafana-admin -o jsonpath='{.data.admin-password}' | base64 --decode > "$PASSWORD_FILE"
else
  GRAFANA_PASSWORD="$(openssl rand -base64 18 | tr -d '/+=' | cut -c1-16)"
  kubectl -n "$NS" create secret generic grafana-admin \
    --from-literal=admin-user=admin \
    --from-literal=admin-password="$GRAFANA_PASSWORD"
  printf '%s' "$GRAFANA_PASSWORD" > "$PASSWORD_FILE"
fi
chmod 600 "$PASSWORD_FILE"
echo "Password admin Grafana disimpan di: $PASSWORD_REL (tidak di-commit)"

if [ "$PROFILE" = "asli" ]; then
  log "PV statis Grafana + Prometheus (cluster asli tanpa StorageClass dinamis)"
  bash "$ROOT_DIR/monitoring/prometheus/grafana-pv.sh"
fi

log "Repository Helm prometheus-community"
# Indeks repository cukup besar; di internet lambat unduhannya bisa timeout.
# Jika repo sudah pernah ditambahkan, indeks lama (cache) tetap dipakai.
if helm repo list 2>/dev/null | grep -q '^prometheus-community'; then
  echo "Repository sudah ada. Memperbarui indeks (boleh gagal jika internet lambat)..."
  helm repo update prometheus-community \
    || echo "PERINGATAN: gagal memperbarui indeks, memakai indeks yang tersimpan."
else
  helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
fi

log "kube-prometheus-stack (release: monitoring)"
VALUES_ARGS=(-f "$VALUES")
if [ -n "$EXTRA_VALUES" ]; then
  VALUES_ARGS+=(-f "$ROOT_DIR/$EXTRA_VALUES")
  echo "Memakai values tambahan: $EXTRA_VALUES"
fi
echo "Versi chart kube-prometheus-stack: $KPS_VERSION"
helm upgrade --install monitoring prometheus-community/kube-prometheus-stack \
  --version "$KPS_VERSION" \
  -n "$NS" "${VALUES_ARGS[@]}" --wait --timeout 15m

log "prometheus-blackbox-exporter (release: blackbox)"
[ -n "$BLACKBOX_VERSION" ] || BLACKBOX_VERSION="$(installed_version blackbox)"
BB_ARGS=()
if [ -n "$BLACKBOX_VERSION" ]; then
  BB_ARGS=(--version "$BLACKBOX_VERSION")
  echo "Versi chart blackbox-exporter: $BLACKBOX_VERSION"
fi
helm upgrade --install blackbox prometheus-community/prometheus-blackbox-exporter \
  ${BB_ARGS[@]+"${BB_ARGS[@]}"} \
  -n "$NS" -f "$ROOT_DIR/monitoring/prometheus/blackbox-values.yaml" --wait --timeout 5m

log "Aturan alert dan probe aplikasi"
kubectl apply -f "$ROOT_DIR/monitoring/prometheus/alert-rules.yaml"
kubectl apply -f "$ROOT_DIR/$PROBE_FILE"

log "Status Pod monitoring"
kubectl -n "$NS" get pods -o wide

log "Catat versi untuk prometheus-design.md §8"
helm list -n "$NS"
kubectl version 2>/dev/null | tail -n 1 || true

cat <<EOF

Selesai.
  Prometheus : http://<IP-node>:30900   (lab kind: http://localhost:30900)
  Grafana    : http://<IP-node>:30300   (lab kind: http://localhost:30300)
  Login      : admin / isi file $PASSWORD_REL

Langkah berikutnya: bash monitoring/grafana/apply-dashboard.sh
EOF
