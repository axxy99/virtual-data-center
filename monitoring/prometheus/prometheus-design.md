# Desain Konfigurasi Prometheus

| | |
|---|---|
| **Penanggung jawab** | No. 34 — Jenifer Magdalena |
| **Kelompok** | 6 — Monitoring, Security & Data Center Operations |
| **Versi** | v0.1 — 24 November 2026 |
| **Mengacu pada** | `documentation/monitoring-architecture.md` (daftar metrik M-01 s.d. M-15) |

---

## 1. Metode instalasi

Prometheus dipasang memakai Helm chart **kube-prometheus-stack**. Chart ini dipilih karena satu kali instalasi sudah mencakup Prometheus Operator, Prometheus, Grafana, node-exporter, kube-state-metrics, serta aturan dan dashboard bawaan untuk Kubernetes.

| Parameter | Nilai |
|---|---|
| Repository Helm | `https://prometheus-community.github.io/helm-charts` |
| Chart | `prometheus-community/kube-prometheus-stack` |
| Nama release | `monitoring` |
| Namespace | `monitoring` |
| File konfigurasi | `monitoring/prometheus/values.yaml` |
| Chart tambahan | `prometheus-community/prometheus-blackbox-exporter` (release `blackbox`) |

Perintah instalasi:

```bash
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo update
kubectl create namespace monitoring
kubectl -n monitoring create secret generic grafana-admin \
  --from-literal=admin-user=admin \
  --from-literal=admin-password='<password-kuat>'
helm upgrade --install monitoring prometheus-community/kube-prometheus-stack \
  -n monitoring -f monitoring/prometheus/values.yaml
helm upgrade --install blackbox prometheus-community/prometheus-blackbox-exporter \
  -n monitoring
```

`helm upgrade --install` dipakai agar perintah yang sama bisa dijalankan berulang kali (idempotent), baik untuk instalasi pertama maupun pembaruan.

**Versi chart dikunci** (`KPS_VERSION=94.2.0` di `install.sh`). Uji idempotency 28 November 2026 menunjukkan bahwa tanpa versi, `helm upgrade --install` mengambil chart terbaru (93.9.0 → 94.2.0) sehingga Pod dibuat ulang dan hasilnya tidak konsisten. Upgrade versi hanya dilakukan dengan sengaja: ubah angka versi, uji di lab, lalu commit.

## 2. Rencana `values.yaml`

```yaml
# monitoring/prometheus/values.yaml (rencana)
prometheus:
  service:
    type: NodePort
    nodePort: 30900
  prometheusSpec:
    scrapeInterval: 30s
    evaluationInterval: 30s
    retention: 3d
    retentionSize: 2GB
    # Ambil semua ServiceMonitor/PodMonitor/Probe/Rule tanpa harus berlabel release
    serviceMonitorSelectorNilUsesHelmValues: false
    podMonitorSelectorNilUsesHelmValues: false
    probeSelectorNilUsesHelmValues: false
    ruleSelectorNilUsesHelmValues: false
    resources:
      requests: { cpu: 200m, memory: 512Mi }
      limits: { memory: 1Gi }
    # Aktif sejak 6 Des 2026 (temuan TC-13: tanpa PVC, hapus Pod = seluruh riwayat hilang).
    # 3Gi > retentionSize 2GB. Sistem asli: PV statis prometheus-pv (grafana-pv.sh).
    storageSpec:
      volumeClaimTemplate:
        spec:
          accessModes: ["ReadWriteOnce"]
          resources: { requests: { storage: 3Gi } }

grafana:
  service:
    type: NodePort
    nodePort: 30300
  admin:
    existingSecret: grafana-admin
    userKey: admin-user
    passwordKey: admin-password
  sidecar:
    dashboards:
      enabled: true
      label: grafana_dashboard
      searchNamespace: ALL
  resources:
    requests: { cpu: 100m, memory: 256Mi }
    limits: { memory: 512Mi }

alertmanager:
  enabled: false        # aktifkan jika RAM worker mencukupi

prometheus-node-exporter:
  resources:
    requests: { cpu: 20m, memory: 32Mi }
    limits: { memory: 64Mi }

kube-state-metrics:
  resources:
    requests: { cpu: 50m, memory: 64Mi }
    limits: { memory: 128Mi }
```

## 3. Target scrape

| Job / target | Sumber metrik | Cara ditemukan | Metrik yang dipakai |
|---|---|---|---|
| `node-exporter` | Port 9100 di 3 node (sistem asli: 9101, lihat `values-sistem-asli.yaml`) | ServiceMonitor bawaan chart | M-01 s.d. M-04 |
| `kube-state-metrics` | Port 8080 | ServiceMonitor bawaan chart | M-05 s.d. M-10 |
| `kubelet` (termasuk cAdvisor) | Port 10250 di 3 node | ServiceMonitor bawaan chart | M-13, M-15 |
| `apiserver` | Port 6443 | ServiceMonitor bawaan chart | Kesehatan control plane |
| `prometheus`, `grafana`, `operator` | Komponen monitoring | ServiceMonitor bawaan chart | M-14 |
| `probe/monitoring/customer-app-health` | blackbox-exporter → `/health` aplikasi | Objek `Probe` (file `probe-customer-app.yaml`) | M-11, M-12 |
| `customer-app` `/metrics` (opsional) | Aplikasi K3, jika menyediakan endpoint metrik | Objek `ServiceMonitor` | Metrik khusus aplikasi |

### Objek Probe untuk endpoint aplikasi

```yaml
# monitoring/prometheus/probe-customer-app.yaml (rencana)
apiVersion: monitoring.coreos.com/v1
kind: Probe
metadata:
  name: customer-app-health
  namespace: monitoring
spec:
  interval: 30s
  module: http_2xx
  prober:
    url: blackbox-prometheus-blackbox-exporter.monitoring.svc:9115
  targets:
    staticConfig:
      static:
        - http://customer-app.default.svc/health   # ⚠️ PERLU KONFIRMASI nama Service & namespace dari K5
```

## 4. Aturan alert

Aturan dari tabel §6 `monitoring-architecture.md` ditulis dalam satu file `monitoring/prometheus/alert-rules.yaml`. Contoh struktur:

```yaml
apiVersion: monitoring.coreos.com/v1
kind: PrometheusRule
metadata:
  name: sti-vdc-rules
  namespace: monitoring
spec:
  groups:
    - name: sti-vdc.rules
      rules:
        - alert: NodeNotReady
          expr: kube_node_status_condition{condition="Ready",status="true"} == 0
          for: 1m
          labels: { severity: critical }
          annotations:
            summary: "Node {{ $labels.node }} tidak Ready"
        - alert: AppEndpointDown
          expr: probe_success{job=~".*customer-app.*"} == 0
          for: 1m
          labels: { severity: critical }
          annotations:
            summary: "Endpoint /health customer-app tidak dapat diakses"
        # ... aturan lain sesuai tabel alert
```

## 5. Catatan khusus cluster kubeadm (koordinasi dengan K4)

Pada cluster yang dibangun dengan kubeadm, `kube-controller-manager`, `kube-scheduler`, `etcd`, dan `kube-proxy` secara bawaan hanya membuka metrik di `127.0.0.1`. Akibatnya target tersebut tampil **DOWN** di Prometheus. Ada dua pilihan:

| Pilihan | Cara | Kelebihan / kekurangan |
|---|---|---|
| A. Buka metrik ke IP node (disarankan bila disepakati K4) | `--bind-address=0.0.0.0` pada controller-manager dan scheduler; `--listen-metrics-urls=http://0.0.0.0:2381` pada etcd; `metricsBindAddress: 0.0.0.0:10249` pada ConfigMap kube-proxy | Metrik control plane lengkap; port metrik terbuka di jaringan privat (dicatat di audit keamanan) |
| B. Nonaktifkan target tersebut | `kubeControllerManager.enabled: false`, `kubeScheduler.enabled: false`, `kubeEtcd.enabled: false`, `kubeProxy.enabled: false` di `values.yaml` | Tidak ada target DOWN palsu; metrik komponen tersebut tidak tersedia |

Keputusan: ⚠️ PERLU KONFIRMASI dengan K4. Pilihan B dipakai sementara agar status target bersih.

## 6. Verifikasi

| No | Langkah | Hasil yang diharapkan |
|---|---|---|
| 1 | `kubectl get pods -n monitoring` | Semua Pod `Running`; node-exporter berjumlah 3 |
| 2 | Buka `http://<IP-node>:30900/targets` | Semua target **UP** |
| 3 | Query `up` | Nilai 1 untuk semua target |
| 4 | Query `sum(kube_node_status_condition{condition="Ready",status="true"})` | 3 |
| 5 | Query `probe_success` | 1 |
| 6 | Menu **Alerts** | Aturan `sti-vdc.rules` termuat, status *inactive* saat sistem normal |
| 7 | `helm upgrade --install` dijalankan ulang tanpa perubahan `values.yaml` | Release naik revisi, tidak ada Pod yang dibuat ulang |

## 7. Troubleshooting umum

| Gejala | Kemungkinan penyebab | Pemeriksaan / perbaikan |
|---|---|---|
| Pod Prometheus `Pending` | RAM/CPU worker kurang, atau PVC tidak terikat | `kubectl describe pod`; kecilkan request atau minta StorageClass ke K4 |
| Pod `OOMKilled` | Limit memori terlalu kecil | Naikkan `limits.memory`, kurangi retensi |
| Target controller-manager/scheduler/etcd DOWN | Metrik bind ke 127.0.0.1 (§5) | Pilihan A atau B |
| Probe tidak muncul di targets | Objek Probe tidak terbaca / nama Service salah | `kubectl get probe -n monitoring`; cek `probeSelectorNilUsesHelmValues` |
| `probe_success` = 0 padahal aplikasi berjalan | Port/path salah, atau DNS Service salah | `kubectl run tmp --rm -it --image=busybox -- wget -qO- http://customer-app.default.svc/health` |
| Grafana "No data" | Datasource salah atau query label tidak cocok | Uji query yang sama di Prometheus |

## 8. Catatan versi (lab, 28 November 2026)

| Komponen | Versi |
|---|---|
| Chart kube-prometheus-stack | 94.2.0 (dikunci di `install.sh`) |
| Chart prometheus-blackbox-exporter | 12.0.0 (dikunci di `install.sh`) |
| Prometheus | v3.16.0 |
| Prometheus Operator | v0.95.2 |
| Grafana | 13.3.2 |
| kube-state-metrics | v2.20.0 |
| node-exporter | v1.13.1 |
| blackbox-exporter | v0.29.1 |
| Kubernetes (lab kind) | v1.37.0 |
| Kubernetes (sistem asli, dari K4) | ⏳ |

Sumber: `documentation/evidence/kelompok6/34_prometheus-status-20261128-143352.txt`.

## 9. Penempatan komponen dan penyimpanan Grafana

**Masalah (simulasi TC-06, 28 November 2026):** kube-state-metrics, Grafana, blackbox-exporter, dan Prometheus Operator terjadwal di worker yang sama. Ketika worker itu dimatikan, metrik status node dan probe hilang, Grafana tidak dapat diakses, dan alert `NodeNotReady` tidak menyala.

**Perbaikan di `values.yaml` dan `blackbox-values.yaml`:** Prometheus, kube-state-metrics, Grafana, Operator, dan blackbox-exporter diberi `nodeSelector: node-role.kubernetes.io/control-plane: ""` dan toleration untuk taint control plane. node-exporter tetap berjalan di semua node.

| Kondisi | Dampak ke monitoring setelah perbaikan |
|---|---|
| Satu worker mati | Monitoring tetap berjalan dan melaporkan node NotReady |
| Control plane mati | Seluruh cluster tidak dapat dikelola; monitoring ikut mati (tidak ada kerugian tambahan) |

**Temuan audit F-07:** `grafana.persistence.enabled: true` (PVC 1 Gi) agar akun pengguna seperti `viewer` tidak hilang saat Pod Grafana dibuat ulang.

⚠️ **PERLU KONFIRMASI dengan K1 dan K4:**
- VM control plane membutuhkan RAM lebih besar (rekomendasi ≥ 4 GB) karena menampung komponen inti monitoring (request ± 0,9 GiB, limit ± 1,8 GiB) selain komponen Kubernetes.
- Persistence Grafana membutuhkan StorageClass. Jika cluster asli belum punya StorageClass, set `grafana.persistence.enabled: false` sementara dan jalankan ulang `create-viewer.sh` setiap Grafana dibuat ulang.

Pembuktian: `bash lab/verify-perbaikan.sh` (bukti sebelum/sesudah di `documentation/evidence/kelompok6/33_34_35_perbaikan-*.txt`).
