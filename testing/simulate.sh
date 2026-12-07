#!/usr/bin/env bash
# Simulasi gangguan dan pemulihan — Kelompok 6
# Penanggung jawab: No. 38 Anwar Fauzi
# Runbook: backup-recovery/incident-response.md   Rencana uji: testing/kelompok6-test-plan.md
#
# Pemakaian:
#   bash testing/simulate.sh TC-06   # worker tidak tersedia      (RB-01)
#   bash testing/simulate.sh TC-07   # Pod aplikasi dihapus       (RB-02)
#   bash testing/simulate.sh TC-08   # replika diturunkan/dinaikkan (RB-03)
#   bash testing/simulate.sh TC-12   # data tetap ada setelah Pod direstart (RB-05)
#   bash testing/simulate.sh TC-13   # monitoring dihentikan      (RB-04)
#   bash testing/simulate.sh TC-14   # hapus data uji lalu restore (RB-05)
#   bash testing/simulate.sh TC-15   # gangguan gabungan          (RB-06)
#
# Setiap simulasi menyimpan bukti teks sebelum/saat/sesudah di
#   documentation/evidence/kelompok6/<TC>_<waktu>/
# dan membuat draf laporan insiden di testing/incidents/.
# Skrip berhenti di titik penting agar Anda dapat mengambil SCREENSHOT Grafana.
#
# Variabel opsional:
#   WORKER=<nama node>        node yang dimatikan (default: worker yang tidak menjalankan aplikasi)
#   VAGRANT_DIR=<folder>      sistem asli: folder Vagrantfile, agar node dimatikan dengan vagrant halt
#   PROM_URL, GRAFANA_URL     default http://localhost:30900 dan http://localhost:30300
#   NO_PAUSE=1                jalankan tanpa jeda
set -uo pipefail

# Konfigurasi aplikasi dibagi dengan skrip backup (NAMESPACE, APP_SELECTOR, DATA_PATH, ...)
# shellcheck source=../backup-recovery/lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/../backup-recovery/lib.sh"
set +e

TC="$(echo "${1:-}" | tr 'a-z' 'A-Z')"
APP_DEPLOY="${APP_DEPLOY:-customer-app}"
PROM_URL="${PROM_URL:-http://localhost:30900}"
GRAFANA_URL="${GRAFANA_URL:-http://localhost:30300}"
VAGRANT_DIR="${VAGRANT_DIR:-}"
TS="$(date +%Y%m%d-%H%M%S)"
EVID_REL="documentation/evidence/kelompok6/${TC}_$TS"
EVID="$ROOT_DIR/$EVID_REL"
INC="$ROOT_DIR/testing/incidents/INC-$TS-$TC.md"
TIMELINE=""
RESULT="(isi: BERHASIL / GAGAL)"
START_EPOCH="$(date +%s)"
DETECT_TIME=""; RECOVER_TIME=""

# ------------------------------------------------------------------ utilitas
mark() {
  TIMELINE="${TIMELINE}| $(date +%H:%M:%S) | $* |
"
  printf '\n>>> [%s] %s\n' "$(date +%H:%M:%S)" "$*"
}
pause() {
  [ "${NO_PAUSE:-0}" = "1" ] && return 0
  printf '\n[SCREENSHOT] %s\n            Tekan Enter untuk lanjut... ' "$1"
  read -r _ || true
}
prom() {
  printf '%s => ' "$1"
  curl -sG --max-time 5 "$PROM_URL/api/v1/query" --data-urlencode "query=$1" | tr -d ' \n' \
    | grep -oE '"metric":\{[^}]*\},"value":\[[^]]*\]' \
    | sed -E 's/"metric":(\{[^}]*\}),"value":\[[^,]+,"([^"]*)"\]/\1 = \2/' | tr '\n' ' '
  echo
}
snap() {
  local f="$EVID/$1.txt"
  {
    echo "# $1 — $(date '+%Y-%m-%d %H:%M:%S %Z')"
    echo; echo "## Node"; kubectl get nodes -o wide
    echo; echo "## Aplikasi ($NAMESPACE)"; kubectl -n "$NAMESPACE" get deploy,pods,svc,endpoints -o wide
    echo; echo "## Pod tidak Running (seluruh cluster)"; kubectl get pods -A | grep -vE ' Running | Completed ' || echo "(tidak ada)"
    echo; echo "## Monitoring"; kubectl -n monitoring get deploy,statefulset
    echo; echo "## Metrik Prometheus"
    prom 'sum(kube_node_status_condition{condition="Ready",status="true"})'
    prom "probe_success{job=~\".*$APP_DEPLOY.*\"}"
    prom "kube_deployment_status_replicas_available{namespace=\"$NAMESPACE\",deployment=\"$APP_DEPLOY\"}"
    prom 'ALERTS{alertstate="firing"}'
    echo; echo "## Grafana /api/health: HTTP $(curl -s -o /dev/null -w '%{http_code}' --max-time 3 "$GRAFANA_URL/api/health")"
    [ -n "${2:-}" ] && { echo; echo "## Catatan"; echo "$2"; }
  } > "$f" 2>&1
  echo "    bukti: $EVID_REL/$1.txt"
}
wait_for() {   # deskripsi, batas detik, perintah...
  local desc="$1" max="$2" t=0; shift 2
  printf '    menunggu: %s ' "$desc"
  until "$@"; do
    sleep 5; t=$((t + 5)); printf '.'
    [ "$t" -ge "$max" ] && { echo " BATAS WAKTU ${max}s"; return 1; }
  done
  echo " OK (${t}s)"
}

# ------------------------------------------------------------------ kondisi
node_ready()      { [ "$(kubectl get node "$WORKER" -o jsonpath='{.status.conditions[?(@.type=="Ready")].status}' 2>/dev/null)" = "True" ]; }
node_not_ready()  { ! node_ready; }
replicas_ok() {
  local spec avail
  spec="$(kubectl -n "$NAMESPACE" get deploy "$APP_DEPLOY" -o jsonpath='{.spec.replicas}')"
  avail="$(kubectl -n "$NAMESPACE" get deploy "$APP_DEPLOY" -o jsonpath='{.status.availableReplicas}')"
  [ "${avail:-0}" = "$spec" ]
}
grafana_up()      { [ "$(curl -s -o /dev/null -w '%{http_code}' --max-time 3 "$GRAFANA_URL/api/health")" = "200" ]; }
grafana_down()    { ! grafana_up; }
prometheus_up()   { [ "$(curl -s -o /dev/null -w '%{http_code}' --max-time 3 "$PROM_URL/-/ready")" = "200" ]; }
ALERT_NAME=""
alert_firing() {
  curl -sG --max-time 5 "$PROM_URL/api/v1/query" \
    --data-urlencode "query=ALERTS{alertname=\"$ALERT_NAME\",alertstate=\"firing\"}" \
    | tr -d ' \n' | grep -q '"alertname"'
}
monitoring_placement() {
  kubectl -n monitoring get pods -o custom-columns=POD:.metadata.name,NODE:.spec.nodeName --no-headers 2>/dev/null
}

# ------------------------------------------------------------------ aksi
pick_worker() {
  [ -n "${WORKER:-}" ] && return 0
  local app_nodes w
  app_nodes="$(kubectl -n "$NAMESPACE" get pods -l "$APP_SELECTOR" -o jsonpath='{.items[*].spec.nodeName}')"
  for w in $(kubectl get nodes -l '!node-role.kubernetes.io/control-plane' -o jsonpath='{.items[*].metadata.name}'); do
    WORKER="$w"
    case " $app_nodes " in *" $w "*) ;; *) break ;; esac
  done
  echo "    node yang akan dimatikan: $WORKER (Pod aplikasi berada di: ${app_nodes:-?})"
}
stop_worker() {
  if command -v docker >/dev/null 2>&1 && docker inspect "$WORKER" >/dev/null 2>&1; then
    docker stop "$WORKER" >/dev/null && echo "    docker stop $WORKER"
  elif [ -n "$VAGRANT_DIR" ]; then
    (cd "$VAGRANT_DIR" && vagrant halt "${VAGRANT_MACHINE:-${WORKER#dc-}}")   # Vagrantfile K1: worker1/worker2
  else
    pause "Matikan $WORKER secara manual (contoh: vagrant halt $WORKER), lalu tekan Enter"
  fi
}
start_worker() {
  if command -v docker >/dev/null 2>&1 && docker inspect "$WORKER" >/dev/null 2>&1; then
    docker start "$WORKER" >/dev/null && echo "    docker start $WORKER"
  elif [ -n "$VAGRANT_DIR" ]; then
    (cd "$VAGRANT_DIR" && vagrant up "${VAGRANT_MACHINE:-${WORKER#dc-}}")
  else
    pause "Hidupkan kembali $WORKER (contoh: vagrant up $WORKER), lalu tekan Enter"
  fi
}
scale_grafana() { kubectl -n monitoring scale deploy monitoring-grafana --replicas="$1"; }
test_file="$DATA_PATH/pelanggan-uji.csv"
write_test_data() {
  app_exec sh -c "printf 'id,nama,telepon\n101,Pelanggan Uji A,08111111101\n102,Pelanggan Uji B,08111111102\n103,Pelanggan Uji C,08111111103\n' > $test_file"
}
read_test_data() { app_exec cat "$test_file" 2>/dev/null; }

# ------------------------------------------------------------------ skenario
run_tc06() {
  pick_worker
  snap 1-sebelum; pause "Grafana kondisi normal (Node Ready 3/3)"
  mark "GANGGUAN: worker $WORKER dimatikan"; stop_worker
  wait_for "$WORKER menjadi NotReady" 240 node_not_ready && { DETECT_TIME="$(date +%H:%M:%S)"; mark "DETEKSI (kubectl): $WORKER NotReady"; }
  ALERT_NAME=NodeNotReady
  if wait_for "alert NodeNotReady FIRING di Prometheus" 240 alert_firing; then
    mark "DETEKSI (monitoring): alert NodeNotReady FIRING"
  else
    mark "CATATAN: alert NodeNotReady TIDAK menyala dalam 4 menit — periksa penempatan komponen monitoring"
  fi
  snap 2-saat-gangguan "kubectl describe node $WORKER:
$(kubectl describe node "$WORKER" | sed -n '/Conditions:/,/Addresses:/p')

Penempatan Pod monitoring (POD / NODE):
$(monitoring_placement)"
  pause "Grafana: Node Ready 2/3, tabel node, Prometheus → Alerts (NodeNotReady)"
  mark "PEMULIHAN: menghidupkan kembali $WORKER"; start_worker
  wait_for "$WORKER kembali Ready" 300 node_ready && { RECOVER_TIME="$(date +%H:%M:%S)"; mark "PULIH: $WORKER Ready"; RESULT="BERHASIL"; }
  snap 3-sesudah; pause "Grafana kembali Node Ready 3/3"
}
run_tc07() {
  local pod
  snap 1-sebelum; pause "Grafana panel replika normal"
  pod="$(app_pod)"
  mark "GANGGUAN: Pod $pod dihapus"; kubectl -n "$NAMESPACE" delete pod "$pod" --wait=false
  DETECT_TIME="$(date +%H:%M:%S)"
  sleep 3; snap 2-saat-gangguan
  wait_for "Deployment membuat Pod pengganti" 180 replicas_ok && { RECOVER_TIME="$(date +%H:%M:%S)"; mark "PULIH: replika kembali sesuai target (Pod pengganti dibuat otomatis)"; RESULT="BERHASIL"; }
  snap 3-sesudah; pause "Grafana: replika turun sebentar lalu kembali; nama Pod baru di kubectl"
}
run_tc08() {
  local orig
  orig="$(kubectl -n "$NAMESPACE" get deploy "$APP_DEPLOY" -o jsonpath='{.spec.replicas}')"
  snap 1-sebelum; pause "Grafana replika = $orig"
  mark "PERUBAHAN: replika $orig → 1"; kubectl -n "$NAMESPACE" scale deploy "$APP_DEPLOY" --replicas=1
  wait_for "replika = 1" 120 replicas_ok; DETECT_TIME="$(date +%H:%M:%S)"
  snap 2-replika-1; pause "Grafana panel replika = 1"
  mark "PERUBAHAN: replika 1 → $orig"; kubectl -n "$NAMESPACE" scale deploy "$APP_DEPLOY" --replicas="$orig"
  wait_for "replika = $orig" 180 replicas_ok && { RECOVER_TIME="$(date +%H:%M:%S)"; mark "PULIH: jumlah Pod mengikuti konfigurasi ($orig)"; RESULT="BERHASIL"; }
  snap 3-sesudah; pause "Grafana panel replika kembali $orig"
}
run_tc12() {
  local marker="TC12-$TS" got
  app_exec sh -c "echo $marker > $DATA_PATH/tc12-marker.txt"
  mark "PERSIAPAN: penanda $marker ditulis ke volume persisten"
  snap 1-sebelum "Isi tc12-marker.txt: $(app_exec cat "$DATA_PATH/tc12-marker.txt")"
  mark "GANGGUAN: semua Pod $APP_DEPLOY dihapus"; kubectl -n "$NAMESPACE" delete pod -l "$APP_SELECTOR" --wait=false
  DETECT_TIME="$(date +%H:%M:%S)"; sleep 3; snap 2-saat-gangguan
  wait_for "Pod baru Running" 180 replicas_ok
  got="$(app_exec cat "$DATA_PATH/tc12-marker.txt" 2>/dev/null)"
  RECOVER_TIME="$(date +%H:%M:%S)"
  if [ "$got" = "$marker" ]; then RESULT="BERHASIL"; mark "PULIH: data penanda masih ada di Pod baru ($got)"
  else RESULT="GAGAL"; mark "GAGAL: data penanda tidak ditemukan (isi: '${got:-kosong}')"; fi
  snap 3-sesudah "Isi tc12-marker.txt setelah restart: ${got:-TIDAK ADA}"
}
run_tc13() {
  snap 1-sebelum; pause "Grafana terbuka normal"
  mark "GANGGUAN A: Grafana dihentikan (replicas=0)"; scale_grafana 0
  wait_for "Grafana tidak dapat diakses" 120 grafana_down && { DETECT_TIME="$(date +%H:%M:%S)"; mark "DETEKSI: Grafana HTTP tidak merespons; kubectl -n monitoring get deploy → READY 0/0"; }
  snap 2-grafana-mati; pause "Browser Grafana error + kubectl -n monitoring get deploy"
  mark "PEMULIHAN A: Grafana replicas=1"; scale_grafana 1
  wait_for "Grafana kembali" 240 grafana_up && mark "PULIH A: Grafana dapat diakses, dashboard dimuat ulang dari ConfigMap"
  mark "GANGGUAN B: Pod Prometheus dihapus"; kubectl -n monitoring delete pod -l app.kubernetes.io/name=prometheus --wait=false
  sleep 5; snap 3-prometheus-dihapus
  wait_for "Prometheus siap kembali (dibuat ulang oleh Operator)" 300 prometheus_up && { RECOVER_TIME="$(date +%H:%M:%S)"; mark "PULIH B: Prometheus Ready; terdapat celah data selama gangguan"; RESULT="BERHASIL"; }
  sleep 40; snap 4-sesudah
  pause "Dashboard Grafana: tampil lagi dengan celah data (gap) di grafik"
}
# Data uji SQLite (aplikasi Nusantara Customer K3): baris berlabel email @uji-tc14.test
SQL_TEST_PY='import sqlite3, sys
db, act = sys.argv[1], sys.argv[2]
c = sqlite3.connect(db)
if act == "write":
    c.executemany("INSERT INTO customers (nama, email, telepon, keluhan) VALUES (?, ?, ?, ?)",
        [("Pelanggan Uji %s" % x, "uji%s@uji-tc14.test" % x, "0811111110%s" % x, "Data uji TC-14") for x in "123"])
    c.commit()
elif act == "delete":
    c.execute("DELETE FROM customers WHERE email LIKE ?", ("%@uji-tc14.test",)); c.commit()
for r in c.execute("SELECT nama, email FROM customers WHERE email LIKE ? ORDER BY email", ("%@uji-tc14.test",)):
    print("%s,%s" % r)'
sql_test() { app_exec python3 -c "$SQL_TEST_PY" "$DB_FILE" "$1"; }

run_tc14_sqlite() {
  local before after
  sql_test delete >/dev/null 2>&1   # bersihkan sisa uji sebelumnya
  before="$(sql_test write)"
  mark "PERSIAPAN: 3 data pelanggan uji ditambahkan ke $DB_FILE"
  snap 1-sebelum "Data uji di SQLite:
$before"
  pause "Data uji terlihat di halaman aplikasi (http://<IP-node>:30088)"
  mark "BACKUP: backup.sh app (SQLite Online Backup API)"; bash "$ROOT_DIR/backup-recovery/backup.sh" app
  mark "GANGGUAN: data uji dihapus dari database"; sql_test delete >/dev/null; DETECT_TIME="$(date +%H:%M:%S)"
  snap 2-data-hilang "Data uji setelah dihapus: $(sql_test read | grep -c . || true) baris"
  pause "Data uji hilang dari halaman aplikasi"
  mark "RESTORE: restore.sh app (backup terbaru)"; bash "$ROOT_DIR/backup-recovery/restore.sh" app -y
  after="$(sql_test read)"; RECOVER_TIME="$(date +%H:%M:%S)"
  if [ -n "$after" ] && [ "$after" = "$before" ]; then RESULT="BERHASIL"; mark "PULIH: data uji kembali sama persis dengan sebelum dihapus"
  else RESULT="GAGAL"; mark "GAGAL: data setelah restore berbeda"; fi
  snap 3-sesudah "Data setelah restore:
$after"
  pause "Data uji tampil kembali di aplikasi"
}

run_tc14() {
  local before after
  if [ "$APP_STORAGE" = "sqlite" ]; then run_tc14_sqlite; return; fi
  if [ "$APP_STORAGE" != "files" ]; then
    pause "Tambahkan beberapa data uji lewat aplikasi"
    snap 1-sebelum
    mark "BACKUP"; bash "$ROOT_DIR/backup-recovery/backup.sh" app
    pause "Hapus data uji lewat aplikasi/database"
    mark "GANGGUAN: data uji dihapus"; DETECT_TIME="$(date +%H:%M:%S)"; snap 2-data-hilang
    mark "RESTORE"; bash "$ROOT_DIR/backup-recovery/restore.sh" app -y && RECOVER_TIME="$(date +%H:%M:%S)"
    pause "Pastikan data uji kembali di aplikasi"; snap 3-sesudah; return
  fi
  write_test_data; before="$(read_test_data)"
  mark "PERSIAPAN: 3 data pelanggan uji ditambahkan ($test_file)"
  snap 1-sebelum "Data uji:
$before"
  pause "Data uji terlihat di http://localhost:30080/pelanggan-uji.csv"
  mark "BACKUP: backup.sh app"; bash "$ROOT_DIR/backup-recovery/backup.sh" app
  mark "GANGGUAN: data uji dihapus"; app_exec rm -f "$test_file"; DETECT_TIME="$(date +%H:%M:%S)"
  snap 2-data-hilang "Isi file setelah dihapus: $(read_test_data || echo 'FILE TIDAK ADA')"
  pause "Data uji hilang (halaman 404)"
  mark "RESTORE: restore.sh app (backup terbaru)"; bash "$ROOT_DIR/backup-recovery/restore.sh" app -y
  after="$(read_test_data)"; RECOVER_TIME="$(date +%H:%M:%S)"
  if [ "$after" = "$before" ]; then RESULT="BERHASIL"; mark "PULIH: data uji kembali sama persis dengan sebelum dihapus"
  else RESULT="GAGAL"; mark "GAGAL: data setelah restore berbeda"; fi
  snap 3-sesudah "Data setelah restore:
$after"
  pause "Data uji tampil kembali"
}
run_tc15() {
  local before diag="$EVID/diagnosis.txt"
  pick_worker
  write_test_data; before="$(read_test_data)"
  mark "PERSIAPAN: data uji ditulis dan dicadangkan"; bash "$ROOT_DIR/backup-recovery/backup.sh" app >/dev/null
  snap 1-sebelum; pause "Kondisi normal"
  mark "GANGGUAN 1: worker $WORKER dimatikan"; stop_worker
  mark "GANGGUAN 2: Grafana dihentikan"; scale_grafana 0
  mark "GANGGUAN 3: data uji dihapus"; app_exec rm -f "$test_file"
  wait_for "$WORKER NotReady" 240 node_not_ready; DETECT_TIME="$(date +%H:%M:%S)"
  mark "DIAGNOSIS: menjalankan perintah diagnosis cepat (RB-06)"
  {
    echo "### kubectl get nodes";          kubectl get nodes -o wide
    echo; echo "### Pod tidak Running";    kubectl get pods -A -o wide | grep -vE ' Running | Completed '
    echo; echo "### Deployment/Service/Endpoints aplikasi"; kubectl -n "$NAMESPACE" get deploy,svc,endpoints
    echo; echo "### Monitoring";           kubectl -n monitoring get deploy,statefulset
    echo; echo "### Event terbaru";        kubectl get events -A --sort-by=.lastTimestamp | tail -n 20
    echo; echo "### Data uji";             read_test_data || echo "FILE DATA UJI TIDAK ADA"
  } > "$diag" 2>&1
  echo "    bukti: $EVID_REL/diagnosis.txt"
  snap 2-saat-gangguan
  pause "Jelaskan 3 masalah dari hasil diagnosis. Pemulihan dimulai dari lapisan paling bawah."
  mark "PEMULIHAN 1 (lapisan VM/cluster): menghidupkan $WORKER"; start_worker
  wait_for "$WORKER Ready" 300 node_ready && mark "PULIH 1: $WORKER Ready"
  mark "PEMULIHAN 2 (lapisan monitoring): Grafana replicas=1"; scale_grafana 1
  wait_for "Grafana kembali" 240 grafana_up && mark "PULIH 2: Grafana dapat diakses"
  mark "PEMULIHAN 3 (lapisan data): restore data"; bash "$ROOT_DIR/backup-recovery/restore.sh" app -y >/dev/null
  if [ "$(read_test_data)" = "$before" ]; then mark "PULIH 3: data uji kembali"; RESULT="BERHASIL"; else RESULT="GAGAL"; mark "GAGAL: data belum kembali"; fi
  RECOVER_TIME="$(date +%H:%M:%S)"
  snap 3-sesudah; pause "Semua kembali normal: Node 3/3, Grafana hidup, data uji ada"
}

write_incident() {
  local dur=$(( $(date +%s) - START_EPOCH ))
  mkdir -p "$(dirname "$INC")"
  cat > "$INC" <<EOF
# INC-$TS — Simulasi $TC

| Item | Isi |
|---|---|
| Tanggal | $(date '+%Y-%m-%d') |
| Skenario | $TC |
| Tingkat keparahan | (isi: SEV-1/2/3 — lihat incident-response.md §2) |
| Petugas (IC) | (isi nama) |
| Lingkungan | $(kubectl config current-context) |
| Waktu deteksi | ${DETECT_TIME:-—} |
| Waktu pulih | ${RECOVER_TIME:-—} |
| Durasi simulasi total | ${dur} detik |
| Hasil | $RESULT |

## Gejala
(isi: apa yang terlihat di Grafana / Prometheus Alerts / kubectl. Lampirkan screenshot.)

## Linimasa (dicatat otomatis oleh testing/simulate.sh)
| Jam | Kejadian / tindakan |
|---|---|
$TIMELINE
## Diagnosis dan akar masalah
(isi: perintah yang dipakai, output penting, penyebab)

## Tindakan pemulihan
(isi: perintah / file yang diubah; runbook yang diikuti)

## Verifikasi
Bukti teks: \`$EVID_REL/\`
$(ls "$EVID" 2>/dev/null | sed 's/^/- /')

## Dampak ke kelompok lain
(isi)

## Pelajaran dan pencegahan
(isi)
EOF
  echo
  echo "Draf laporan insiden: ${INC#$ROOT_DIR/}  (lengkapi bagian bertanda 'isi')"
}

# ------------------------------------------------------------------ main
case "$TC" in
  TC-06|TC-07|TC-08|TC-12|TC-13|TC-14|TC-15) ;;
  *) sed -n '2,25p' "$0"; exit 1 ;;
esac
mkdir -p "$EVID"
echo "== Simulasi $TC  |  konteks: $(kubectl config current-context)  |  bukti: $EVID_REL"
mark "MULAI simulasi $TC"
case "$TC" in
  TC-06) run_tc06 ;; TC-07) run_tc07 ;; TC-08) run_tc08 ;; TC-12) run_tc12 ;;
  TC-13) run_tc13 ;; TC-14) run_tc14 ;; TC-15) run_tc15 ;;
esac
mark "SELESAI simulasi $TC — hasil: $RESULT"
write_incident
