#!/usr/bin/env bash
# Demo presentasi praktik di terminal — Kelompok 6
# Panduan bicara lengkap: presentasi/PANDUAN-PRESENTASI.md
#
# Pemakaian (dari folder virtual-data-center, lab kind sudah berjalan):
#   bash presentasi/demo.sh cek     # pemeriksaan sebelum presentasi
#   bash presentasi/demo.sh 33      # Muhammad Aziz Baihaqi — arsitektur & metrik
#   bash presentasi/demo.sh 34      # Jenifer Magdalena     — instalasi Prometheus
#   bash presentasi/demo.sh 35      # Abdul Aziz            — dashboard Grafana
#   bash presentasi/demo.sh 36      # Alya Shabrina         — audit keamanan
#   bash presentasi/demo.sh 37      # M. Fatih Alfanani     — backup & restore
#   bash presentasi/demo.sh 38      # Anwar Fauzi           — incident response
#
# Setiap langkah: judul + poin yang dijelaskan + perintah, lalu menunggu tombol.
#   Enter = jalankan   s = lewati   q = berhenti
# Password Grafana TIDAK pernah ditampilkan di layar.
set -uo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR" || exit 1
PROM="${PROM_URL:-http://localhost:30900}"
GRAF="${GRAFANA_URL:-http://localhost:30300}"
# Sistem terintegrasi 3 VM: jalankan dulu "source integrasi-sistem/env.sh" (VDC_ENV ikut aktif).
if [ -n "${VDC_ENV:-}" ]; then MODE=integrasi; else MODE=lab; fi
DEP="${APP_DEPLOY:-customer-app}"                       # lab: customer-app · integrasi: nusantara-customer
APP_URL="${APP_NODEPORT_URL:-http://localhost:30080}"
NOMOR=0

B=$'\033[1m'; C=$'\033[1;36m'; Y=$'\033[0;33m'; G=$'\033[1;32m'; R=$'\033[1;31m'; N=$'\033[0m'

judul() { clear 2>/dev/null; printf '%s\n%s\n%s\n\n' "${C}════════════════════════════════════════════════════════════${N}" "${C}  $*${N}" "${C}════════════════════════════════════════════════════════════${N}"; }

# step "Judul" "poin penjelasan"  → 0 = jalankan, 1 = lewati
step() {
  NOMOR=$((NOMOR + 1))
  printf '\n%s\n' "${B}[$NOMOR] $1${N}"
  printf '%s\n' "${Y}$2${N}"
  printf '%s' "${G}   Enter = jalankan · s = lewati · q = selesai > ${N}"
  local ans=""; read -r ans </dev/tty || true
  case "$ans" in
    q|Q) echo "Selesai."; exit 0 ;;
    s|S) echo "(dilewati)"; return 1 ;;
  esac
  return 0
}

# run 'perintah'  → tampilkan lalu jalankan
run() { printf '%s\n' "${B}\$ $1${N}"; eval "$1"; }

# q 'PromQL'  → tampilkan hasil query Prometheus secara ringkas (tanpa python/jq)
q() {
  printf '%s\n' "${B}PromQL: $1${N}"
  curl -sG "$PROM/api/v1/query" --data-urlencode "query=$1" | tr -d '\n' \
    | grep -oE '"metric":\{[^}]*\},"value":\[[^]]*\]' \
    | sed -E 's/"metric":\{([^}]*)\},"value":\[[0-9.]+,"([^"]*)"\]/  \1  =>  \2/; s/"__name__":"[^"]*",?//; s/"//g' \
    || echo "  (kosong)"
}

pw() { cat "${GRAFANA_PASSWORD_FILE:-monitoring/.grafana-admin-password}"; }
graf_dash()  { curl -s -u "admin:$(pw)" "$GRAF/api/search?query=STI" | grep -oE '"title":"[^"]+"' || echo "(tidak ditemukan)"; }
graf_users() { curl -s -u "admin:$(pw)" "$GRAF/api/users" | grep -oE '"login":"[^"]+"' || echo "(gagal membaca akun)"; }
selesai() { printf '\n%s\n' "${G}Bagian $1 selesai. Silakan serahkan ke anggota berikutnya.${N}"; }

# ------------------------------------------------------------------ cek
demo_cek() {
  judul "Pemeriksaan sebelum presentasi"
  local ok=1
  ctx="$(kubectl config current-context 2>/dev/null)"
  if [ "$MODE" = integrasi ]; then
    case "$ctx" in kind-*) echo "${R}VDC_ENV aktif tetapi kubectl mengarah ke lab '$ctx'. Jalankan: source integrasi-sistem/env.sh${N}"; ok=0 ;;
      *) echo "Mode            : sistem terintegrasi 3 VM ($ctx) ✓" ;; esac
  else
    case "$ctx" in kind-*) echo "Konteks kubectl : $ctx ✓" ;; *) echo "${R}Konteks kubectl '$ctx' bukan lab kind.${N}"; ok=0 ;; esac
  fi
  if kubectl get nodes >/dev/null 2>&1; then
    kubectl get nodes
    nr="$(kubectl get nodes --no-headers | grep -c ' Ready')"; [ "$nr" -eq 3 ] || { echo "${R}Belum 3 node Ready.${N}"; ok=0; }
  else echo "${R}Cluster tidak dapat dihubungi — lab: buka Docker Desktop; integrasi: cd integrasi-sistem && vagrant up${N}"; ok=0; fi
  echo; kubectl -n monitoring get pods 2>/dev/null
  bad="$(kubectl get pods -A --no-headers 2>/dev/null | grep -vE 'Running|Completed' | wc -l | tr -d ' ')"
  [ "$bad" = "0" ] || { echo "${R}Ada $bad Pod yang tidak Running.${N}"; ok=0; }
  [ "$(curl -s -o /dev/null -w '%{http_code}' "$PROM/-/ready")" = "200" ] && echo "Prometheus      : siap ✓" || { echo "${R}Prometheus belum siap di $PROM${N}"; ok=0; }
  [ "$(curl -s -o /dev/null -w '%{http_code}' "$GRAF/api/health")" = "200" ] && echo "Grafana         : siap ✓" || { echo "${R}Grafana belum siap di $GRAF${N}"; ok=0; }
  [ "$(curl -s -o /dev/null -w '%{http_code}' "$APP_URL/health")" = "200" ] && echo "Aplikasi        : siap ✓ ($APP_URL)" || { echo "${R}Aplikasi tidak menjawab di $APP_URL${N}"; ok=0; }
  [ -f testing/.fault-state ] && { echo "${R}Masih ada gangguan latihan aktif: bash testing/inject-fault.sh --reset${N}"; ok=0; }
  echo
  if [ "$ok" = 1 ]; then echo "${G}SIAP PRESENTASI ✓${N}"; else echo "${R}Belum siap — perbaiki yang merah di atas.${N}"; fi
  echo "Tip: perbesar huruf Terminal (Cmd +) dan buka Grafana $GRAF di browser."
}

# ------------------------------------------------------------------ 33
demo_33() {
  judul "No. 33 Muhammad Aziz Baihaqi — Arsitektur Monitoring & Metrik Kunci"
  if [ "$MODE" = integrasi ]; then CL="3 VM Vagrant dc-control/dc-worker1/dc-worker2 (Vagrantfile K1, Ansible K2, kubeadm K4, aplikasi K3/K5)."
  else CL="Lab kind 1 control plane + 2 worker meniru 3 VM dc-control/dc-worker1/dc-worker2."; fi
  step "Cluster yang dipantau" "$CL" \
    && run 'kubectl get nodes -o wide'
  step "Komponen monitoring dan penempatannya" "Prometheus, Grafana, kube-state-metrics, Operator, blackbox di CONTROL PLANE (perbaikan SPOF dari TC-06); node-exporter di setiap node." \
    && run 'kubectl -n monitoring get pods -o wide'
  step "Metrik kunci langsung dari Prometheus" "Contoh M-05 node Ready, M-01 CPU per node, M-09 replika aplikasi, M-11 /health aplikasi." && {
    q 'sum(kube_node_status_condition{condition="Ready",status="true"})'
    q 'round(100 * (1 - avg by (instance) (rate(node_cpu_seconds_total{mode="idle"}[5m]))), 0.1)'
    q "kube_deployment_status_replicas_available{deployment=\"$DEP\"}"
    q 'probe_success'
  }
  step "Verifikasi 15 metrik sekaligus" "check-metrics.sh menguji M-01 s.d. M-15 dan menyimpan bukti ke documentation/evidence/kelompok6/." \
    && run 'bash monitoring/check-metrics.sh'
  step "Aturan alert yang dirancang" "9 alert di PrometheusRule sti-vdc-rules, plus alert yang sedang aktif saat ini." && {
    run "kubectl -n monitoring get prometheusrule sti-vdc-rules -o jsonpath='{range .spec.groups[*].rules[*]}{.alert}{\"\\n\"}{end}'"
    q 'ALERTS{alertstate="firing"}'
  }
  selesai 33
}

# ------------------------------------------------------------------ 34
demo_34() {
  judul "No. 34 Jenifer Magdalena — Instalasi Prometheus (Infrastructure as Code)"
  step "Stack terpasang lewat Helm, versi dikunci" "Versi chart dikunci 94.2.0 agar instalasi ulang idempotent (temuan uji idempotency)." && {
    run 'helm list -n monitoring'
    run 'grep -n "_VERSION=" monitoring/prometheus/install.sh'
  }
  step "Konfigurasi penting di values.yaml" "NodePort 30900/30300, retensi 3 hari, scrape 30 detik, penempatan di control plane, Grafana persistence." \
    && run 'grep -nE "nodePort|retention|scrapeInterval|control-plane: \"\"|persistence:|enabled: true" monitoring/prometheus/values.yaml | head -20'
  step "Target scrape sehat" "Semua target yang di-scrape Prometheus harus berstatus up." && {
    run "curl -s \"$PROM/api/v1/targets?state=active\" | tr -d ' \\n' | grep -oE '\"health\":\"[a-z]+\"' | sort | uniq -c"
    run "curl -s \"$PROM/api/v1/targets?state=active\" | tr -d ' \\n' | grep -oE '\"scrapePool\":\"[^\"]+\"' | sort -u"
  }
  step "Objek monitoring sebagai kode" "Probe (cek /health aplikasi via blackbox) dan PrometheusRule (alert) disimpan sebagai YAML di Git." \
    && run 'kubectl -n monitoring get probe,prometheusrule'
  step "(Opsional ±1–2 menit) Uji idempotency" "Instal ulang tanpa perubahan: nama Pod sebelum dan sesudah harus SAMA." && {
    before="$(kubectl -n monitoring get pods -o name | sort)"
    run 'EXTRA_VALUES=lab/values-lab.yaml bash monitoring/prometheus/install.sh >/dev/null 2>&1; helm history monitoring -n monitoring | tail -3'
    after="$(kubectl -n monitoring get pods -o name | sort)"
    if [ "$before" = "$after" ]; then echo "${G}HASIL: SAMA — tidak ada Pod dibuat ulang (idempotent)${N}"; else echo "${R}HASIL: BERBEDA${N}"; fi
  }
  selesai 34
}

# ------------------------------------------------------------------ 35
demo_35() {
  judul "No. 35 Abdul Aziz — Dashboard Grafana sebagai Kode"
  step "Dashboard disimpan sebagai ConfigMap" "JSON dashboard (23 panel) dimuat sidecar Grafana dari ConfigMap berlabel grafana_dashboard=1." && {
    run 'kubectl -n monitoring get configmap -l grafana_dashboard=1'
    run 'bash monitoring/grafana/apply-dashboard.sh'
  }
  step "Isi Grafana saat ini" "Dashboard STI dan akun (admin + viewer untuk dosen). Password tidak ditampilkan." && {
    run 'graf_dash'; run 'graf_users'
  }
  step "Penyimpanan persisten Grafana (perbaikan F-07)" "Grafana memakai PVC 1Gi sehingga akun tidak hilang saat Pod dibuat ulang." \
    && run 'kubectl -n monitoring get pvc'
  step "(±1–2 menit) Uji: hapus Pod Grafana" "Pod baru dibuat otomatis; dashboard dan akun viewer harus tetap ada." && {
    run 'kubectl -n monitoring delete pod -l app.kubernetes.io/name=grafana'
    run 'kubectl -n monitoring rollout status deploy/monitoring-grafana --timeout=300s'
    printf 'Menunggu Grafana siap'; for _ in $(seq 1 40); do [ "$(curl -s -o /dev/null -w '%{http_code}' "$GRAF/api/health")" = "200" ] && break; printf '.'; sleep 3; done; echo; sleep 15
    run 'kubectl -n monitoring get pods -l app.kubernetes.io/name=grafana'
    run 'graf_dash'; run 'graf_users'
  }
  echo "Tunjukkan juga dashboard di browser: $GRAF (Dashboards → STI Digital Services)."
  selesai 35
}

# ------------------------------------------------------------------ 36
demo_36() {
  judul "No. 36 Alya Shabrina — Audit Keamanan"
  RES="$(ls -1td security/results/*/ 2>/dev/null | head -n 1)"
  step "Repository bebas kredensial" "Tidak ada password/token di file kerja; .gitignore melindungi backup, password Grafana, .vagrant." \
    && run 'bash security/check-repo-secrets.sh'
  step "Cek langsung: container berjalan sebagai root (temuan F-02)" "id di dalam container dan securityContext Deployment." && {
    run "kubectl exec deploy/$DEP -- id"
    run "kubectl get deploy $DEP -o jsonpath='runAsNonRoot={.spec.template.spec.securityContext.runAsNonRoot}{\"\\n\"}'"
  }
  step "Hasil tool audit (dijalankan dengan run-audit.sh)" "Trivy untuk image, kube-bench (CIS Benchmark) untuk cluster. Folder: ${RES:-security/results/}" && {
    run "grep -h '^Total:' ${RES}trivy-image-*.txt"
    run "grep -A3 '== Summary' ${RES}kube-bench-master.txt ${RES}kube-bench-node.txt | grep -E 'Summary|PASS|FAIL|WARN'"
  }
  step "Temuan dan rekomendasi" "9 temuan (3 Tinggi, 4 Sedang, 2 Rendah), masing-masing dengan pemilik perbaikan." \
    && run "grep '^| F-0' security/audit-report.md | awk -F'|' '{printf \"%-5s %-8s %-10s %s\\n\", \$2, \$5, \$9, substr(\$4,1,70)}'"
  selesai 36
}

# ------------------------------------------------------------------ 37
demo_37() {
  judul "No. 37 M. Fatih Alfanani — Backup & Restore"
  step "Backup data aplikasi" "Arsip data PVC + checksum SHA-256; sistem asli memakai mode SQLite (Online Backup API)." \
    && run 'bash backup-recovery/backup.sh app'
  step "Backup snapshot etcd" "Seluruh state cluster Kubernetes disimpan; dipakai bila cluster rusak." \
    && run 'bash backup-recovery/backup.sh etcd'
  step "Daftar backup dan verifikasi checksum" "Retensi otomatis; restore selalu memeriksa checksum lebih dulu." && {
    run 'bash backup-recovery/restore.sh list'
    f="$(ls -1t backups/app/app-* 2>/dev/null | grep -v sha256 | head -n 1)"
    [ -n "$f" ] && run "(cd backups/app && shasum -a 256 -c $(basename "$f").sha256)"
  }
  step "(±30 detik) Simulasi TC-14: hapus data lalu restore" "Data uji ditambah → backup → dihapus → restore → dibandingkan harus identik." && {
    run 'NO_PAUSE=1 bash testing/simulate.sh TC-14'
    run "grep -E '^\\| (Hasil|Waktu|Durasi)' \"\$(ls -1t testing/incidents/INC-*-TC-14.md | head -n 1)\""
  }
  selesai 37
}

# ------------------------------------------------------------------ 38
demo_38() {
  judul "No. 38 Anwar Fauzi — Incident Response"
  step "Runbook penanganan insiden" "6 runbook RB-01 s.d. RB-06 di backup-recovery/incident-response.md." \
    && run "grep '^### RB-' backup-recovery/incident-response.md"
  step "(±30 detik) Simulasi TC-07: Pod aplikasi dihapus" "Deployment membuat Pod pengganti otomatis (self-healing); linimasa dicatat otomatis." && {
    run 'NO_PAUSE=1 bash testing/simulate.sh TC-07'
    inc="$(ls -1t testing/incidents/INC-*-TC-07.md | head -n 1)"
    run "sed -n '/## Linimasa/,/## Diagnosis/p' \"$inc\" | head -n 12"
  }
  step "(Opsional) Latihan Live Challenge: gangguan acak" "Satu gangguan acak diberikan, lalu didiagnosis dari luar ke dalam." && {
    run 'bash testing/inject-fault.sh'
    echo "${Y}Diagnosis: Grafana → Prometheus Alerts → perintah di bawah.${N}"
    run "kubectl get nodes; kubectl get pods -A | grep -vE 'Running|Completed' || echo 'semua Pod Running'"
    run "curl -sG \"$PROM/api/v1/query\" --data-urlencode 'query=ALERTS{alertstate=\"firing\"}' | tr -d ' \\n' | grep -oE '\"alertname\":\"[^\"]+\"' | sort | uniq -c"
    printf '%s' "${G}   Enter untuk membuka jawaban dan memulihkan lab > ${N}"; read -r _ </dev/tty || true
    run 'bash testing/inject-fault.sh --reveal'
    run 'bash testing/inject-fault.sh --reset'
  }
  step "(Opsional ±4 menit) Simulasi TC-06: worker dimatikan" "Node NotReady → alert NodeNotReady menyala, Grafana tetap tersedia (bukti perbaikan SPOF)." \
    && run 'NO_PAUSE=1 bash testing/simulate.sh TC-06'
  selesai 38
}

case "${1:-}" in
  cek) demo_cek ;;
  33|34|35|36|37|38) demo_"$1" ;;
  *) sed -n '2,16p' "$0"; exit 1 ;;
esac
