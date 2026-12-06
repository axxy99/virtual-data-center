#!/usr/bin/env bash
# Backup Virtual Data Center STI — Kelompok 6
# Penanggung jawab: No. 37 M. Fatih Alfanani
# Prosedur lengkap: backup-recovery/recovery-procedure.md
#
# Pemakaian:
#   bash backup-recovery/backup.sh app        # B-01 data aplikasi
#   bash backup-recovery/backup.sh etcd       # B-02 snapshot etcd
#   bash backup-recovery/backup.sh objects    # B-03 ekspor objek Kubernetes
#   bash backup-recovery/backup.sh all        # semuanya
#
# Konfigurasi: backup-recovery/backup.env (salin dari backup.env.example).
# Contoh cron di dc-control:
#   0 1 * * *  /opt/sti/backup-recovery/backup.sh app     >> /backup/cron.log 2>&1
#   30 1 * * * /opt/sti/backup-recovery/backup.sh etcd    >> /backup/cron.log 2>&1
#   45 1 * * * /opt/sti/backup-recovery/backup.sh objects >> /backup/cron.log 2>&1
set -euo pipefail
# shellcheck source=lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

TS="$(date +%Y%m%d-%H%M%S)"

backup_app() {
  local out
  log "== Backup data aplikasi (APP_STORAGE=$APP_STORAGE, namespace=$NAMESPACE)"
  case "$APP_STORAGE" in
    files)
      out="$BACKUP_DIR/app/app-$TS.tgz"
      app_exec tar czf - -C "$DATA_PATH" . > "$out"
      ;;
    sqlite)
      # Aplikasi Nusantara Customer (K3): satu file SQLite di PVC
      out="$BACKUP_DIR/app/app-$TS.db"
      app_exec python3 -c "$SQLITE_BACKUP_PY" "$DB_FILE" > "$out"
      sqlite_check_local "$out" || { rm -f "$out"; die "Backup SQLite tidak valid, backup GAGAL"; }
      ;;
    postgres)
      out="$BACKUP_DIR/app/app-$TS.sql"
      kubectl -n "$NAMESPACE" exec -i "$DB_TARGET" -- \
        pg_dump -U "$DB_USER" -d "$DB_NAME" --clean --if-exists > "$out"
      ;;
    mysql)
      out="$BACKUP_DIR/app/app-$TS.sql"
      kubectl -n "$NAMESPACE" exec -i "$DB_TARGET" -- \
        sh -c "mysqldump -u root -p\"\$MYSQL_ROOT_PASSWORD\" --databases $DB_NAME" > "$out"
      ;;
    *) die "APP_STORAGE tidak dikenal: $APP_STORAGE (pilih files|sqlite|postgres|mysql)";;
  esac
  [ -s "$out" ] || { rm -f "$out"; die "File backup kosong, backup GAGAL"; }
  sha256_make "$out"
  log "OK  $(basename "$out")  $(file_size "$out") byte"
  copy_out "$out" app
  apply_retention "$BACKUP_DIR/app" app "$RETENTION_APP"
}

backup_etcd() {
  local pod node snap out
  log "== Snapshot etcd"
  pod="$(kubectl -n kube-system get pod -l component=etcd -o jsonpath='{.items[0].metadata.name}')"
  [ -n "$pod" ] || die "Pod etcd tidak ditemukan (bukan cluster kubeadm?)"
  node="$(kubectl -n kube-system get pod "$pod" -o jsonpath='{.spec.nodeName}')"
  snap="snapshot-$TS.db"
  out="$BACKUP_DIR/etcd/etcd-$TS.db"

  kubectl -n kube-system exec "$pod" -- etcdctl \
    --endpoints=https://127.0.0.1:2379 \
    --cacert=/etc/kubernetes/pki/etcd/ca.crt \
    --cert=/etc/kubernetes/pki/etcd/server.crt \
    --key=/etc/kubernetes/pki/etcd/server.key \
    snapshot save "/var/lib/etcd/$snap"

  # Snapshot tersimpan di /var/lib/etcd pada node control plane.
  if command -v docker >/dev/null 2>&1 && docker inspect "$node" >/dev/null 2>&1; then
    # Lab kind: node adalah container Docker
    docker cp "$node:/var/lib/etcd/$snap" "$out"
    docker exec "$node" rm -f "/var/lib/etcd/$snap"
  elif [ "$(hostname)" = "$node" ]; then
    # Dijalankan langsung di dc-control
    if [ "$(id -u)" -eq 0 ]; then mv "/var/lib/etcd/$snap" "$out"
    else sudo mv "/var/lib/etcd/$snap" "$out" && sudo chown "$(id -u):$(id -g)" "$out"; fi
  else
    die "Snapshot dibuat di $node:/var/lib/etcd/$snap tetapi skrip tidak berjalan di node itu. Jalankan skrip ini di $node."
  fi
  [ -s "$out" ] || die "File snapshot kosong"
  sha256_make "$out"
  log "OK  $(basename "$out")  $(file_size "$out") byte"
  copy_out "$out" etcd
  apply_retention "$BACKUP_DIR/etcd" etcd "$RETENTION_ETCD"
}

backup_objects() {
  local out
  log "== Ekspor objek Kubernetes namespace $NAMESPACE"
  out="$BACKUP_DIR/k8s-objects/objects-$TS.yaml"
  kubectl -n "$NAMESPACE" get deploy,svc,ingress,configmap,secret,pvc -o yaml > "$out"
  chmod 600 "$out"   # berisi Secret
  sha256_make "$out"
  log "OK  $(basename "$out")  $(file_size "$out") byte"
  copy_out "$out" k8s-objects
  apply_retention "$BACKUP_DIR/k8s-objects" objects "$RETENTION_OBJECTS"
}

case "${1:-}" in
  app)     backup_app ;;
  etcd)    backup_etcd ;;
  objects) backup_objects ;;
  all)     backup_app; backup_etcd; backup_objects ;;
  *) echo "Pemakaian: $0 app|etcd|objects|all"; exit 1 ;;
esac
log "Selesai. Lokasi backup: $BACKUP_DIR"
