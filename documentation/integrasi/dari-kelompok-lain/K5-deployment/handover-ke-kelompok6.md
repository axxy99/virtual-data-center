# Handover Kelompok 5 -> Kelompok 6 (Monitoring & Operations)

Diisi setelah verifikasi akhir di cluster Kelompok 4. Yang dibutuhkan Kelompok 6 hanya identitas workload
dan endpoint; tidak perlu akses file rahasia.

## Identitas workload

| Item | Nilai |
|---|---|
| Cluster | Kubernetes Kelompok 4 (dc-control `192.168.56.10`, dc-worker1 `.11`, dc-worker2 `.12`) |
| Namespace | `default` |
| Deployment | `nusantara-customer` (2 replika) |
| Label pod | `app=nusantara-customer` |
| Container | `customer-app` |
| Service | `nusantara-customer-service` — NodePort `30080`, port `8080` |
| Container port | `8080` |
| Endpoint web | `http://192.168.56.11:30080` |
| Health check | `http://192.168.56.11:30080/health` -> `{"status":"ok"}` |
| Metrics port | belum tersedia (aplikasi belum expose `/metrics`) |
| ConfigMap | `nusantara-customer-config` (APP_NAME, PORT, DB_PATH) |
| Secret | `nusantara-customer-secret` (placeholder, aplikasi masih SQLite) |
| PV/PVC | `nusantara-customer-pv` / `nusantara-customer-pvc`, 1Gi, RWO, `dc-worker1` |
| Image | `docker.io/zakiafwanda/nusantara-customer:v1.0.0` |

## Yang bisa dipantau Kelompok 6 tanpa mengubah aplikasi

- **kube-state-metrics**: `kube_deployment_status_replicas_available{deployment="nusantara-customer"}`,
  `kube_pod_container_status_restarts_total{namespace="default"}`, `kube_pod_status_phase`.
- **node-exporter**: CPU/RAM/disk `dc-control`, `dc-worker1`, `dc-worker2`.
- **cAdvisor/kubelet**: `container_cpu_usage_seconds_total`, `container_memory_working_set_bytes` untuk container `customer-app`.
- **Blackbox exporter** (disarankan): probe `http://192.168.56.11:30080/health` tiap 30 detik ->
  `probe_success`, `probe_duration_seconds`.
- **Persistensi**: `kubelet_volume_stats_available_bytes{persistentvolumeclaim="nusantara-customer-pvc"}`.

## Metrik yang TIDAK tersedia (jangan diklaim ada)

Aplikasi tidak mengekspos `/metrics` (tidak ada Prometheus client). Kalau Kelompok 6 butuh metrik aplikasi
(jumlah pelanggan, request rate), harus ditambahkan oleh Kelompok 3/5 sebagai perubahan kode — bukan konfigurasi.

## Skenario gangguan yang relevan untuk Kelompok 6

| Gangguan | Gejala di monitoring | Tindakan |
|---|---|---|
| Pod aplikasi dihapus | `kube_pod_status_phase` -> `Succeeded/Failed`, `replicas_available` turun sesaat | tidak perlu; Deployment membuat pengganti |
| Deployment di-scale 0 | `replicas_available` = 0, `probe_success` = 0 | `kubectl scale deploy/nusantara-customer --replicas=2` |
| Node worker mati | `up{instance="dc-worker1"} = 0`, Pod `Pending` | nyalakan node; Pod kembali Running |
| Container restart berulang | `kube_pod_container_status_restarts_total` naik | `kubectl logs`, `kubectl describe pod` |

## Bukti yang diserahkan

1. URL web + `/health` (screenshot browser).
2. `kubectl get deploy,pods,svc,pvc -o wide` (screenshot).
3. Hasil TC-07, TC-08, TC-10, TC-12 di cluster K4.
4. Manifest lengkap di repo Kelompok 5.

Kontak Kelompok 5: (isi nama + nomor).
