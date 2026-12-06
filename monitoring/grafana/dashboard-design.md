# Desain Dashboard Grafana

| | |
|---|---|
| **Penanggung jawab** | No. 35 — Abdul Aziz |
| **Kelompok** | 6 — Monitoring, Security & Data Center Operations |
| **Versi** | v0.1 — 24 November 2026 |
| **Sumber data** | Prometheus (datasource bawaan kube-prometheus-stack) |
| **Mengacu pada** | Daftar metrik `documentation/monitoring-architecture.md` §5 |

---

## 1. Prinsip desain

1. **Satu layar, kondisi seluruh data center.** Administrator dapat menilai kesehatan sistem dalam 5 detik dari baris paling atas.
2. **Dari umum ke rinci.** Baris atas berisi status ringkas, baris bawah berisi grafik detail.
3. **Warna konsisten:** hijau = normal, kuning = peringatan, merah = kritis.
4. **Dashboard sebagai kode.** Dashboard diekspor ke JSON, disimpan di Git, dan dimuat otomatis melalui ConfigMap sehingga tidak hilang saat Grafana dipasang ulang.

## 2. Daftar dashboard

| Dashboard | Sumber | Fungsi |
|---|---|---|
| **STI Digital Services — Data Center Overview** | Dibuat kelompok 6 | Dashboard utama untuk demonstrasi dan pengujian |
| Node Exporter / Nodes | Bawaan kube-prometheus-stack | Detail OS per node |
| Kubernetes / Compute Resources / Cluster | Bawaan kube-prometheus-stack | Detail resource cluster |
| Kubernetes / Compute Resources / Namespace (Pods) | Bawaan kube-prometheus-stack | Detail resource per Pod |

## 3. Variabel dashboard

| Variabel | Query | Kegunaan |
|---|---|---|
| `$node` | `label_values(node_uname_info, nodename)` | Memfilter panel node |
| `$namespace` | `label_values(kube_pod_info, namespace)` (default: `default`) | Memfilter panel aplikasi |
| `$deployment` | `label_values(kube_deployment_spec_replicas{namespace="$namespace"}, deployment)` (default: `customer-app`) | Memfilter panel replika |

## 4. Tata letak dashboard utama

```
┌───────────────────────────────────────────────────────────────────────────┐
│ BARIS 1 — STATUS RINGKAS                                                  │
│ [Node Ready 3/3] [Endpoint UP] [Replika 2/2] [Pod Running] [Restart 1j]   │
├───────────────────────────────────────────────────────────────────────────┤
│ BARIS 2 — RESOURCE NODE                                                   │
│ [Gauge CPU per node]      [Gauge Memori per node]    [Gauge Disk per node]│
│ [Time series CPU 3 node ─────────] [Time series Memori 3 node ──────────] │
├───────────────────────────────────────────────────────────────────────────┤
│ BARIS 3 — APLIKASI customer-app                                           │
│ [Time series probe_success] [Time series waktu respons] [Replika vs target]│
│ [CPU per Pod aplikasi]      [Memori per Pod aplikasi]   [Restart per Pod] │
├───────────────────────────────────────────────────────────────────────────┤
│ BARIS 4 — KUBERNETES                                                      │
│ [Pod per fase (Running/Pending/Failed)] [Tabel status node] [Target down] │
└───────────────────────────────────────────────────────────────────────────┘
```

## 5. Spesifikasi panel

### Baris 1 — Status ringkas

| Panel | Jenis | Query | Ambang warna |
|---|---|---|---|
| Node Ready | Stat | `sum(kube_node_status_condition{condition="Ready",status="true"})` | 3 hijau, 2 kuning, ≤1 merah |
| Endpoint aplikasi | Stat (value mapping 1 = UP, 0 = DOWN) | `min(probe_success{job=~".*customer-app.*"})` | 1 hijau, 0 merah |
| Replika tersedia | Stat | `kube_deployment_status_replicas_available{namespace="$namespace",deployment="$deployment"}` | ≥ target hijau, < target merah |
| Pod Running | Stat | `sum(kube_pod_status_phase{namespace="$namespace",phase="Running"})` | — |
| Restart 1 jam | Stat | `sum(increase(kube_pod_container_status_restarts_total{namespace="$namespace"}[1h]))` | 0 hijau, 1–3 kuning, > 3 merah |

### Baris 2 — Resource node

| Panel | Jenis | Query | Satuan / ambang |
|---|---|---|---|
| CPU per node | Gauge | `100 - (avg by (instance) (rate(node_cpu_seconds_total{mode="idle"}[5m])) * 100)` | %, kuning 70, merah 80 |
| Memori per node | Gauge | `(1 - node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes) * 100` | %, kuning 75, merah 85 |
| Disk per node | Gauge | `(1 - node_filesystem_avail_bytes{mountpoint="/",fstype!="tmpfs"} / node_filesystem_size_bytes{mountpoint="/",fstype!="tmpfs"}) * 100` | %, kuning 70, merah 85 |
| Tren CPU | Time series | Query CPU di atas | % |
| Tren memori | Time series | Query memori di atas | % |

### Baris 3 — Aplikasi

| Panel | Jenis | Query | Satuan |
|---|---|---|---|
| Ketersediaan endpoint | Time series (step) | `probe_success{job=~".*customer-app.*"}` | 0/1 |
| Waktu respons | Time series | `probe_duration_seconds{job=~".*customer-app.*"}` | detik |
| Replika vs target | Time series (2 garis) | `kube_deployment_spec_replicas{deployment="$deployment"}` dan `kube_deployment_status_replicas_available{deployment="$deployment"}` | jumlah |
| CPU per Pod | Time series | `sum by (pod) (rate(container_cpu_usage_seconds_total{namespace="$namespace",pod=~"$deployment.*",container!=""}[5m]))` | core |
| Memori per Pod | Time series | `sum by (pod) (container_memory_working_set_bytes{namespace="$namespace",pod=~"$deployment.*",container!=""})` | byte |
| Restart per Pod | Bar gauge | `kube_pod_container_status_restarts_total{namespace="$namespace"}` | jumlah |

### Baris 4 — Kubernetes

| Panel | Jenis | Query |
|---|---|---|
| Pod per fase | Time series (stacked) | `sum by (phase) (kube_pod_status_phase)` |
| Status node | Table | `kube_node_status_condition{condition="Ready",status="true"}` (kolom: node, value → Ready/NotReady) |
| Target scrape down | Table | `up == 0` |

## 6. Penyimpanan dashboard sebagai kode

1. Buat dashboard di UI Grafana.
2. Ekspor: **Dashboard → Share → Export → Save to file** (aktifkan *Export for sharing externally* agar datasource tidak terkunci ke UID tertentu).
3. Simpan sebagai `monitoring/grafana/dashboard-sti-overview.json` lalu commit ke Git.
4. Muat otomatis melalui ConfigMap:

```bash
kubectl -n monitoring create configmap dashboard-sti-overview \
  --from-file=monitoring/grafana/dashboard-sti-overview.json \
  --dry-run=client -o yaml | kubectl apply -f -
kubectl -n monitoring label configmap dashboard-sti-overview grafana_dashboard=1 --overwrite
```

Sidecar Grafana membaca semua ConfigMap berlabel `grafana_dashboard=1` dan memuat dashboard tanpa perlu impor manual.

## 7. Akun dan hak akses

| Akun | Peran | Pengguna |
|---|---|---|
| `admin` | Admin | Kelompok 6 (password di Secret `grafana-admin`) |
| `viewer` | Viewer | Dosen dan kelompok lain |

## 8. Pemakaian saat pengujian

| Skenario | Panel yang diamati | Perubahan yang diharapkan |
|---|---|---|
| TC-06 worker mati | Node Ready, tabel status node, gauge node | 3 → 2, node tampil NotReady, metrik node berhenti |
| TC-07 Pod dihapus | Pod Running, Replika vs target | Turun sebentar lalu kembali |
| TC-08 replika 1 → naik | Replika vs target | Garis mengikuti nilai baru |
| TC-09 port Service salah | Ketersediaan endpoint | 1 → 0 → 1 setelah diperbaiki |
| TC-10 rolling update | Replika vs target, Pod per fase | Pod baru muncul, Pod lama berhenti bertahap |
| TC-13 monitoring dihentikan | Seluruh dashboard | Celah data (gap) selama monitoring mati |

## 9. Cara membuktikan

- Screenshot dashboard dalam kondisi normal (semua hijau).
- Screenshot saat gangguan dan setelah pemulihan untuk setiap TC di atas.
- File JSON dashboard ada di Git dan termuat otomatis setelah Grafana dipasang ulang.
