#!/usr/bin/env bash
# Audit keamanan container, Kubernetes, monitoring, dan repository — Kelompok 6
# Penanggung jawab: No. 36 Alya Shabrina
# Checklist dan cara menilai: security/audit-report.md
#
# Pemakaian:
#   bash security/run-audit.sh
#   IMAGES="registry.local:5000/customer-app:v1" APP_NS=sti bash security/run-audit.sh
#   SKIP_KUBE_BENCH=1 bash security/run-audit.sh
#   VDC_ENV=config/sistem-asli.env bash security/run-audit.sh   # image & namespace asli
#
# Hasil: security/results/<waktu>/  (lampirkan di audit-report.md §5)
set -uo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# Profil sistem asli (opsional): export VDC_ENV=config/sistem-asli.env
. "$ROOT_DIR/config/load-env.sh"
TS="$(date +%Y%m%d-%H%M%S)"
OUT="$ROOT_DIR/security/results/$TS"
APP_NS="${APP_NS:-default}"
IMAGES="${IMAGES:-nginx:1.27-alpine busybox:1.36}"   # lab: image aplikasi dummy
GRAFANA_URL="${GRAFANA_URL:-http://localhost:30300}"
mkdir -p "$OUT"

step() { printf '\n==> %s\n' "$*"; }
have() { command -v "$1" >/dev/null 2>&1; }

# ------------------------------------------------------------ Container (C-01..C-07)
if have trivy; then
  for img in $IMAGES; do
    safe="$(echo "$img" | tr '/:' '__')"
    step "Trivy image $img (C-01, C-05)"
    trivy image --quiet --severity HIGH,CRITICAL --scanners vuln,secret "$img" > "$OUT/trivy-image-$safe.txt" 2>&1
    grep -E '^Total:' "$OUT/trivy-image-$safe.txt" || echo "(lihat file hasil)"
  done
  step "Trivy config — misconfiguration manifest & Dockerfile (C-02..C-04, K-05, K-06)"
  for d in kubernetes application lab monitoring; do
    [ -d "$ROOT_DIR/$d" ] || continue
    trivy config --quiet "$ROOT_DIR/$d" > "$OUT/trivy-config-$d.txt" 2>&1
    echo "$d: $(grep -cE '\((HIGH|CRITICAL)\)' "$OUT/trivy-config-$d.txt" | tr -d ' ') temuan HIGH/CRITICAL"
  done
else
  echo "PERINGATAN: trivy belum terpasang (brew install trivy). Pemeriksaan container dilewati." | tee "$OUT/trivy-SKIPPED.txt"
fi

# ------------------------------------------------------------ Kubernetes (K-01..K-03)
if [ "${SKIP_KUBE_BENCH:-0}" != "1" ]; then
  for job in master node; do
    step "kube-bench $job (CIS Benchmark)"
    kubectl delete job "kube-bench-$job" -n default --ignore-not-found >/dev/null
    kubectl apply -f "$ROOT_DIR/security/kube-bench/job-$job.yaml" >/dev/null
    if kubectl wait --for=condition=complete "job/kube-bench-$job" -n default --timeout=300s >/dev/null 2>&1; then
      kubectl logs "job/kube-bench-$job" -n default > "$OUT/kube-bench-$job.txt"
      grep -E '^[0-9]+ checks (PASS|FAIL|WARN|INFO)' "$OUT/kube-bench-$job.txt" | tail -n 4
    else
      echo "Job kube-bench-$job tidak selesai. Cek: kubectl describe job kube-bench-$job"
    fi
    kubectl delete job "kube-bench-$job" -n default --ignore-not-found >/dev/null
  done
fi

# ------------------------------------------------------------ Kubernetes (K-04..K-11)
step "Pemeriksaan objek Kubernetes"
{
  echo "### K-04 ClusterRoleBinding ke cluster-admin"
  kubectl get clusterrolebindings -o jsonpath='{range .items[?(@.roleRef.name=="cluster-admin")]}{.metadata.name}{"\t"}{range .subjects[*]}{.kind}/{.name} {end}{"\n"}{end}'
  echo
  echo "### K-05 Container tanpa resource limit memori (namespace $APP_NS)"
  kubectl -n "$APP_NS" get pods -o jsonpath='{range .items[*]}{.metadata.name}{"\t"}{range .spec.containers[*]}{.name}={.resources.limits.memory} {end}{"\n"}{end}'
  echo "(nilai kosong setelah '=' berarti TIDAK ada limit)"
  echo
  echo "### K-06 securityContext Pod/container (namespace $APP_NS)"
  kubectl -n "$APP_NS" get pods -o jsonpath='{range .items[*]}{.metadata.name}{"\tpod.runAsNonRoot="}{.spec.securityContext.runAsNonRoot}{"\t"}{range .spec.containers[*]}{.name}.allowPrivilegeEscalation={.securityContext.allowPrivilegeEscalation} {end}{"\n"}{end}'
  echo
  echo "### K-06 User yang menjalankan proses container aplikasi"
  for p in $(kubectl -n "$APP_NS" get pods -o jsonpath='{.items[*].metadata.name}'); do
    printf '%s: ' "$p"; kubectl -n "$APP_NS" exec "$p" -- id 2>/dev/null || echo "(tidak dapat exec)"
  done
  echo
  echo "### K-07 / K-08 Secret di namespace $APP_NS"
  kubectl -n "$APP_NS" get secrets
  echo
  echo "### K-09 Probe liveness/readiness"
  kubectl -n "$APP_NS" get deploy -o jsonpath='{range .items[*]}{.metadata.name}{"\t"}{range .spec.template.spec.containers[*]}{.name}: liveness={.livenessProbe.httpGet.path} readiness={.readinessProbe.httpGet.path} {end}{"\n"}{end}'
  echo
  echo "### K-10 NetworkPolicy"
  kubectl get networkpolicy -A 2>&1
  echo
  echo "### K-11 Service yang terbuka ke luar (NodePort / LoadBalancer)"
  kubectl get svc -A -o jsonpath='{range .items[?(@.spec.type!="ClusterIP")]}{.metadata.namespace}/{.metadata.name}{"\t"}{.spec.type}{"\t"}{range .spec.ports[*]}{.nodePort} {end}{"\n"}{end}'
  echo
  echo "### Ingress"
  kubectl get ingress -A 2>&1
} > "$OUT/kubernetes-checks.txt" 2>&1
echo "Disimpan: kubernetes-checks.txt"

# ------------------------------------------------------------ Monitoring (M-01..M-03)
step "Monitoring"
{
  echo "### M-01 Login Grafana dengan admin/admin (harus DITOLAK: 401)"
  echo "HTTP $(curl -s -o /dev/null -w '%{http_code}' -u admin:admin "$GRAFANA_URL/api/user")"
  echo
  echo "### M-02 Daftar akun Grafana (butuh password admin)"
  if [ -f "$ROOT_DIR/monitoring/.grafana-admin-password" ]; then
    curl -s -u "admin:$(cat "$ROOT_DIR/monitoring/.grafana-admin-password")" "$GRAFANA_URL/api/users" \
      | grep -oE '"login":"[^"]*"|"role":"[^"]*"' | paste - - 2>/dev/null
  fi
} > "$OUT/monitoring-checks.txt" 2>&1
cat "$OUT/monitoring-checks.txt"

# ------------------------------------------------------------ Repository (R-01, R-02)
step "Repository"
bash "$ROOT_DIR/security/check-repo-secrets.sh" > "$OUT/repo-secrets.txt" 2>&1
tail -n 8 "$OUT/repo-secrets.txt"

echo
echo "Semua hasil audit tersimpan di: security/results/$TS/"
echo "Untuk VM: jalankan security/audit-vm.sh di setiap VM (lihat komentar di file itu)."
