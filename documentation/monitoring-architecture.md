# Arsitektur Monitoring dan Daftar Metrik

| | |
|---|---|
| **Penanggung jawab** | No. 33 — Muhammad Aziz Baihaqi |
| **Kelompok** | 6 — Monitoring, Security & Data Center Operations |
| **Versi** | v0.2 — 28 November 2026 (revisi penempatan komponen setelah simulasi TC-06) |
| **Dokumen terkait** | `kelompok6-design.md`, `monitoring/prometheus/prometheus-design.md`, `monitoring/grafana/dashboard-design.md` |

---

## 1. Tujuan monitoring

Monitoring dirancang untuk menjawab empat pertanyaan administrator secara cepat:

1. **Apakah semua node sehat?** — status Ready, CPU, memori, disk.
2. **Apakah cluster menjalankan workload sesuai konfigurasi?** — jumlah Pod, replika, restart.
3. **Apakah aplikasi dapat diakses pelanggan?** — ketersediaan endpoint `/health` dan waktu respons.
4. **Apakah sistem monitoring sendiri berjalan?** — status target scrape Prometheus.

Pendekatan yang dipakai adalah **pull-based monitoring**: Prometheus secara berkala (setiap 30 detik) mengambil metrik dari exporter, menyimpannya sebagai *time series*, lalu Grafana membaca data tersebut untuk visualisasi.

## 2. Diagram arsitektur

Versi gambar untuk laporan dan presentasi: `documentation/diagrams/monitoring-architecture.png` (sumber: `.svg`).

![Arsitektur monitoring](diagrams/monitoring-architecture.png)

Versi Mermaid (tampil langsung di GitHub/GitLab):

```mermaid
flowchart TB
    subgraph VMs["Virtual Machine (Vagrant)"]
        direction LR
        CP["dc-control<br/>192.168.56.10"]
        W1["dc-worker1<br/>192.168.56.11"]
        W2["dc-worker2<br/>192.168.56.12"]
    end

    subgraph NS_MON["Namespace: monitoring"]
        OP["Prometheus Operator"]
        PROM["Prometheus<br/>:9090"]
        GRAF["Grafana<br/>:3000"]
        KSM["kube-state-metrics<br/>:8080"]
        BB["blackbox-exporter<br/>:9115"]
        NE["node-exporter (DaemonSet)<br/>:9100 di setiap node"]
        AM["Alertmanager<br/>(opsional)"]
    end

    subgraph NS_APP["Namespace aplikasi (K5)"]
        SVC["Service customer-app"]
        POD1["Pod customer-app #1"]
        POD2["Pod customer-app #2"]
    end

    API["kube-apiserver"]
    KUBELET["kubelet / cAdvisor :10250"]

    CP & W1 & W2 --- NE
    NE -->|metrik OS| PROM
    API -->|objek K8s| KSM
    KSM -->|status Deployment, Pod, Node| PROM
    KUBELET -->|CPU & memori container| PROM
    BB -->|HTTP GET /health| SVC
    SVC --> POD1 & POD2
    BB -->|probe_success| PROM
    OP -.->|mengelola konfigurasi| PROM
    PROM -->|PromQL| GRAF
    PROM -.->|alert| AM
    USER["Administrator / Dosen"] -->|NodePort 30300| GRAF
    USER -->|NodePort 30900| PROM
```

## 3. Komponen

| Komponen | Objek Kubernetes | Port | Fungsi |
|---|---|---|---|
| Prometheus Operator | Deployment | 443 (webhook) | Mengubah objek `ServiceMonitor`, `PodMonitor`, `Probe`, dan `PrometheusRule` menjadi konfigurasi Prometheus |
| Prometheus | StatefulSet | 9090 | Mengambil dan menyimpan metrik, mengevaluasi aturan alert |
| Grafana | Deployment | 3000 | Visualisasi dashboard |
| node-exporter | DaemonSet (1 Pod per node) | 9100 (sistem asli: **9101**, karena 9100 sudah dipakai node_exporter Docker K2 — `values-sistem-asli.yaml`) | Metrik OS: CPU, memori, disk, jaringan |
| kube-state-metrics | Deployment | 8080 | Metrik status objek Kubernetes: Node, Pod, Deployment |
| kubelet / cAdvisor | Bawaan setiap node | 10250 | Metrik penggunaan resource per container |
| blackbox-exporter | Deployment | 9115 | Uji ketersediaan endpoint HTTP aplikasi dari dalam cluster |
| Alertmanager | StatefulSet | 9093 | Mengelola notifikasi alert (opsional, dimatikan jika RAM terbatas) |

## 4. Alur data

1. **node-exporter** di setiap VM membaca `/proc` dan `/sys` lalu menyediakan metrik OS di port 9100.
2. **kube-state-metrics** membaca objek dari kube-apiserver dan mengubahnya menjadi metrik (misalnya jumlah replika yang tersedia).
3. **kubelet/cAdvisor** menyediakan metrik penggunaan CPU dan memori setiap container.
4. **blackbox-exporter** mengirim HTTP GET ke `http://customer-app.<namespace>.svc/health`; hasilnya (`probe_success` = 1 atau 0) diambil Prometheus.
5. **Prometheus** melakukan *scrape* semua target setiap 30 detik, menyimpan data selama masa retensi, dan mengevaluasi aturan alert.
6. **Grafana** menjalankan query PromQL ke Prometheus dan menampilkan hasilnya pada dashboard.

## 5. Daftar metrik

Ambang batas di bawah ini disesuaikan untuk lingkungan praktikum.

| ID | Kategori | Yang dipantau | Query PromQL | Normal | Peringatan |
|---|---|---|---|---|---|
| M-01 | Node | CPU utilization per node (%) | `100 - (avg by (instance) (rate(node_cpu_seconds_total{mode="idle"}[5m])) * 100)` | < 70% | > 80% selama 5 menit |
| M-02 | Node | Memory utilization per node (%) | `(1 - node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes) * 100` | < 75% | > 85% selama 5 menit |
| M-03 | Node | Disk usage root filesystem (%) | `(1 - node_filesystem_avail_bytes{mountpoint="/",fstype!="tmpfs"} / node_filesystem_size_bytes{mountpoint="/",fstype!="tmpfs"}) * 100` | < 70% | > 85% |
| M-04 | Node | Trafik jaringan masuk (byte/detik) | `rate(node_network_receive_bytes_total{device!~"lo\|veth.*\|cali.*\|flannel.*\|cni.*"}[5m])` | — | Informasi |
| M-05 | Cluster | Status node Ready | `kube_node_status_condition{condition="Ready",status="true"}` | 1 per node | 0 selama 1 menit |
| M-06 | Cluster | Jumlah node Ready | `sum(kube_node_status_condition{condition="Ready",status="true"})` | 3 | < 3 |
| M-07 | Cluster | Jumlah Pod berjalan per namespace | `sum by (namespace) (kube_pod_status_phase{phase="Running"})` | Stabil | Turun mendadak |
| M-08 | Cluster | Pod bermasalah (Pending/Failed/Unknown) | `sum by (namespace, phase) (kube_pod_status_phase{phase=~"Pending\|Failed\|Unknown"})` | 0 | > 0 selama 5 menit |
| M-09 | Aplikasi | Replika diinginkan vs tersedia | `kube_deployment_spec_replicas{deployment="customer-app"}` dan `kube_deployment_status_replicas_available{deployment="customer-app"}` | Sama | Tersedia < diinginkan selama 2 menit |
| M-10 | Aplikasi | Restart container (1 jam terakhir) | `increase(kube_pod_container_status_restarts_total{namespace="default"}[1h])` | 0 | > 3 dalam 15 menit |
| M-11 | Aplikasi | Ketersediaan endpoint `/health` | `probe_success{job=~".*customer-app.*"}` | 1 | 0 selama 1 menit |
| M-12 | Aplikasi | Waktu respons endpoint (detik) | `probe_duration_seconds{job=~".*customer-app.*"}` | < 0,5 s | > 2 s |
| M-13 | Aplikasi | CPU & memori Pod aplikasi | `sum by (pod) (rate(container_cpu_usage_seconds_total{namespace="default",pod=~"customer-app.*",container!=""}[5m]))` dan `sum by (pod) (container_memory_working_set_bytes{namespace="default",pod=~"customer-app.*",container!=""})` | — | Mendekati limit |
| M-14 | Monitoring | Target scrape yang down | `up == 0` | Tidak ada hasil | Ada target down |
| M-15 | Storage | Pemakaian PVC (%) | `kubelet_volume_stats_used_bytes / kubelet_volume_stats_capacity_bytes * 100` — **kosong untuk volume hostPath** (PV aplikasi & Grafana di sistem asli, local-path di lab); gantinya pakai M-04 disk `/` di node PV (`dc-worker1`) | < 80% | > 85% |

Catatan:

- Namespace `default` dan Deployment `customer-app` adalah asumsi. ⚠️ PERLU KONFIRMASI dengan K5. Jika berubah, cukup ganti label pada query.
- M-15 hanya muncul jika provisioner storage K4 melaporkan statistik volume. Provisioner `hostPath`/`local-path` biasanya tidak melaporkannya; dalam kasus itu, pemakaian disk dipantau lewat M-03.
- Metrik M-01 sampai M-15 memenuhi seluruh contoh metrik pada soal: CPU, memori, disk, status node, jumlah Pod, jumlah replika, restart, dan ketersediaan endpoint.

## 6. Aturan alert

Aturan alert ditulis sebagai objek `PrometheusRule` di `monitoring/prometheus/alert-rules.yaml`.

| Nama alert | Kondisi (PromQL) | Durasi `for` | Tingkat | Skenario terkait |
|---|---|---|---|---|
| `NodeNotReady` | `kube_node_status_condition{condition="Ready",status="true"} == 0` | 1m | critical | TC-02, TC-06 |
| `NodeHighCPU` | M-01 `> 80` | 5m | warning | — |
| `NodeHighMemory` | M-02 `> 85` | 5m | warning | — |
| `NodeDiskAlmostFull` | M-03 `> 85` | 5m | warning | — |
| `AppEndpointDown` | `probe_success{job=~".*customer-app.*"} == 0` | 1m | critical | TC-07, TC-08, TC-09 |
| `AppReplicasMismatch` | `kube_deployment_status_replicas_available != kube_deployment_spec_replicas` | 2m | warning | TC-05, TC-08, TC-10 |
| `PodRestartingTooOften` | `increase(kube_pod_container_status_restarts_total[15m]) > 3` | 0m | warning | TC-05, TC-11 |
| `PodNotHealthy` | M-08 `> 0` | 5m | warning | TC-05 |
| `ScrapeTargetDown` | `up == 0` | 2m | warning | TC-13 |

Status alert dapat dilihat di menu **Alerts** pada Prometheus. Jika Alertmanager diaktifkan, notifikasi dapat diteruskan ke email atau Telegram (pengembangan lanjutan).

## 7. Akses dan jaringan

| Layanan | Cara akses | Alamat |
|---|---|---|
| Grafana | NodePort | `http://192.168.56.11:30300` (dapat memakai IP node mana saja) |
| Prometheus | NodePort | `http://192.168.56.11:30900` |
| Alternatif | `kubectl port-forward` | `localhost:3000` / `localhost:9090` |

Jika K5 memakai Ingress, Grafana dapat diberi host `grafana.sti.local`. ⚠️ PERLU KONFIRMASI dengan K5.

## 8. Penyimpanan dan retensi

| Data | Penyimpanan | Retensi |
|---|---|---|
| Time series Prometheus | PVC 5 Gi (jika StorageClass tersedia), atau `emptyDir` | 3 hari / maksimal 2 GB |
| Dashboard Grafana | Disimpan sebagai kode: JSON di Git dan ConfigMap berlabel `grafana_dashboard: "1"` | Permanen di Git |
| Kredensial Grafana | Kubernetes Secret `grafana-admin` | — |

Dengan dashboard disimpan sebagai kode, Grafana dapat dihapus lalu dipasang ulang tanpa kehilangan dashboard (mendukung TC-13).

## 9. Kebutuhan resource

| Komponen | Request CPU | Request memori | Limit memori |
|---|---|---|---|
| Prometheus | 200m | 512 Mi | 1 Gi |
| Grafana | 100m | 256 Mi | 512 Mi |
| Prometheus Operator | 50m | 64 Mi | 128 Mi |
| kube-state-metrics | 50m | 64 Mi | 128 Mi |
| node-exporter (per node) | 20m | 32 Mi | 64 Mi |
| blackbox-exporter | 20m | 32 Mi | 64 Mi |
| **Total (3 node)** | **± 0,5 core** | **± 0,9 Gi** | **± 1,8 Gi** |

**Penempatan (revisi v0.2, 28 November 2026):** komponen inti monitoring — Prometheus, kube-state-metrics, Grafana, Prometheus Operator, dan blackbox-exporter — dijadwalkan di **node control plane** (`dc-control`); node-exporter tetap di setiap node. Alasan: pada simulasi TC-06 versi awal, komponen tersebut menumpuk di satu worker, sehingga ketika worker itu mati monitoring ikut tidak berfungsi dan alert `NodeNotReady` tidak menyala (*single point of failure*). Dengan penempatan di control plane, kegagalan worker mana pun tetap terdeteksi; kegagalan control plane sendiri melumpuhkan seluruh cluster, sehingga tidak menambah risiko.

Rekomendasi untuk K1: **control plane minimal 2 vCPU dan 4 GB RAM** (komponen Kubernetes + monitoring), worker minimal 2 vCPU dan 2–3 GB RAM untuk aplikasi K5.

## 10. Keamanan monitoring

- Password admin Grafana **tidak** memakai bawaan; disimpan di Secret `grafana-admin`.
- Dosen dan kelompok lain diberi akun dengan peran **Viewer**.
- Prometheus tidak memiliki autentikasi bawaan, sehingga NodePort 30900 hanya dibuka di jaringan privat `192.168.56.0/24`.
- Komponen monitoring berjalan di namespace terpisah (`monitoring`).

## 11. Dampak jika monitoring gagal

| Komponen gagal | Dampak | Dampak ke kelompok lain |
|---|---|---|
| Prometheus | Metrik baru tidak dikumpulkan, alert tidak dievaluasi, dashboard kosong | Aplikasi K5 tetap berjalan, tetapi gangguan tidak terdeteksi |
| Worker yang menampung komponen monitoring (rancangan v0.1) | Monitoring ikut mati bersama worker — gangguan tidak terdeteksi (temuan TC-06) | Diperbaiki pada v0.2: komponen inti dipindah ke control plane |
| Grafana | Dashboard tidak bisa dibuka; data tetap terkumpul di Prometheus | Administrator kehilangan visualisasi |
| node-exporter di satu node | Metrik OS node tersebut hilang | Masalah resource VM K1 tidak terlihat |
| kube-state-metrics | Status replika/Pod hilang dari dashboard | Uji scaling K5 tidak dapat dibuktikan lewat dashboard |
| blackbox-exporter | Ketersediaan aplikasi tidak diketahui | Gangguan aplikasi K3/K5 tidak terdeteksi |

Monitoring **tidak berada di jalur layanan**. Kegagalan monitoring tidak menghentikan aplikasi, tetapi menghilangkan kemampuan mendeteksi gangguan.

## 12. Cara membuktikan monitoring berhasil

Verifikasi otomatis seluruh metrik: `bash monitoring/check-metrics.sh` (hasil tersimpan di `documentation/evidence/kelompok6/`).


1. Prometheus → **Status → Targets**: semua target berstatus **UP**.
2. Query `sum(kube_node_status_condition{condition="Ready",status="true"})` mengembalikan **3**.
3. Query `probe_success` mengembalikan **1** untuk aplikasi.
4. Dashboard Grafana menampilkan data seluruh node dan aplikasi.
5. Saat satu Pod dihapus (TC-07) atau replika diubah (TC-08), perubahan terlihat di dashboard dalam waktu ≤ 1 menit.
