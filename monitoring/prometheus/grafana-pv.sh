#!/usr/bin/env bash
# Membuat StorageClass + PersistentVolume statis untuk Grafana dan Prometheus di SISTEM ASLI — Kelompok 6
# Penanggung jawab: No. 34 Jenifer Magdalena, No. 35 Abdul Aziz
#
# Alasan: cluster K4 tidak punya StorageClass dinamis, sehingga PVC Grafana
# (temuan audit F-07: akun viewer hilang tanpa persistence) akan Pending.
# Pola mengikuti PV aplikasi K3: hostPath + Retain + nodeAffinity + claimRef.
#
# Nama node control plane dideteksi otomatis (dc-control atau vdc-control),
# jadi skrip ini tidak bergantung pada keputusan hostname kelas.
# Aman dijalankan berulang kali. Dipanggil otomatis oleh install.sh (VDC_PROFILE=asli).
set -euo pipefail

NS="${MONITORING_NAMESPACE:-monitoring}"
PVC_NAME="${GRAFANA_PVC_NAME:-monitoring-grafana}"     # nama PVC dari chart (release "monitoring")
HOST_PATH="${GRAFANA_HOST_PATH:-/mnt/vdc-storage/grafana}"
# Prometheus (temuan TC-13): PVC dibuat otomatis oleh Prometheus Operator dari storageSpec
PROM_PVC_NAME="${PROM_PVC_NAME:-prometheus-monitoring-kube-prometheus-prometheus-db-prometheus-monitoring-kube-prometheus-prometheus-0}"
PROM_HOST_PATH="${PROM_HOST_PATH:-/mnt/vdc-storage/prometheus}"
SC_NAME="vdc-monitoring-local"

case "$(kubectl config current-context)" in
  kind-*|docker-desktop|minikube)
    [ -n "${FORCE_PROFILE:-}" ] || { echo "ERROR: grafana-pv.sh hanya untuk cluster asli, bukan lab $(kubectl config current-context)." >&2; exit 1; } ;;
esac

NODE="${GRAFANA_NODE:-$(kubectl get nodes -l node-role.kubernetes.io/control-plane \
  -o jsonpath='{.items[0].metadata.name}')}"
[ -n "$NODE" ] || { echo "ERROR: node control plane tidak ditemukan (isi GRAFANA_NODE=...)" >&2; exit 1; }
echo "PV Grafana: node $NODE, folder $HOST_PATH, PVC $NS/$PVC_NAME"
echo "PV Prometheus: node $NODE, folder $PROM_HOST_PATH, PVC $NS/$PROM_PVC_NAME"

kubectl apply -f - <<YAML
apiVersion: storage.k8s.io/v1
kind: StorageClass
metadata:
  name: $SC_NAME
  labels: { vdc/owner: kelompok-6 }
provisioner: kubernetes.io/no-provisioner
volumeBindingMode: WaitForFirstConsumer
reclaimPolicy: Retain
---
apiVersion: v1
kind: PersistentVolume
metadata:
  name: grafana-pv
  labels: { app.kubernetes.io/name: grafana, vdc/owner: kelompok-6 }
spec:
  capacity: { storage: 1Gi }
  volumeMode: Filesystem
  accessModes: [ReadWriteOnce]
  persistentVolumeReclaimPolicy: Retain
  storageClassName: $SC_NAME
  claimRef: { namespace: $NS, name: $PVC_NAME }
  hostPath:
    path: $HOST_PATH
    type: DirectoryOrCreate
  nodeAffinity:
    required:
      nodeSelectorTerms:
        - matchExpressions:
            - key: kubernetes.io/hostname
              operator: In
              values: [$NODE]
---
apiVersion: v1
kind: PersistentVolume
metadata:
  name: prometheus-pv
  labels: { app.kubernetes.io/name: prometheus, vdc/owner: kelompok-6 }
spec:
  capacity: { storage: 3Gi }
  volumeMode: Filesystem
  accessModes: [ReadWriteOnce]
  persistentVolumeReclaimPolicy: Retain
  storageClassName: $SC_NAME
  claimRef: { namespace: $NS, name: $PROM_PVC_NAME }
  hostPath:
    path: $PROM_HOST_PATH
    type: DirectoryOrCreate
  nodeAffinity:
    required:
      nodeSelectorTerms:
        - matchExpressions:
            - key: kubernetes.io/hostname
              operator: In
              values: [$NODE]
YAML
kubectl get pv grafana-pv prometheus-pv
