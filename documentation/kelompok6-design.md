# Dokumen Desain Kelompok 6 — Monitoring, Security & Data Center Operations

| | |
|---|---|
| **Proyek** | Virtual Data Center — STI Digital Services |
| **Kelompok** | 6 — Monitoring, Security & Data Center Operations |
| **Versi** | v0.1 (draf perencanaan) |
| **Tanggal** | 24 November 2026 |
| **Status** | Minggu 1 — Perencanaan |

> Tanda **⚠️ PERLU KONFIRMASI** berarti nilainya masih asumsi dan harus disepakati dengan kelompok lain sebelum implementasi.

---

## 1. Tujuan

Memastikan Virtual Data Center STI Digital Services dapat **dipantau, diamankan, dicadangkan, dan dipulihkan** ketika terjadi gangguan. Kelompok 6 menjawab dua kebutuhan dari studi kasus:

- *Administrator harus dapat memantau kondisi server dan aplikasi.*
- *Infrastruktur harus memiliki prosedur keamanan, backup, dan pemulihan.*

## 2. Ruang lingkup

**Termasuk:**

1. Pemasangan dan konfigurasi Prometheus beserta exporter (node-exporter, kube-state-metrics, blackbox-exporter).
2. Dashboard Grafana untuk kondisi node, cluster, dan aplikasi.
3. Aturan alert dasar untuk kondisi kritis.
4. Audit keamanan pada tiga lapisan: VM, container, dan Kubernetes.
5. Mekanisme backup dan restore data aplikasi serta state cluster (etcd).
6. Prosedur incident response dan simulasi gangguan (TC-06, TC-07, TC-08, TC-12, TC-13, TC-14, TC-15).

**Tidak termasuk** (tanggung jawab kelompok lain):

- Pembuatan VM dan jaringan (K1), provisioning server (K2), pembuatan aplikasi dan image (K3), pembangunan cluster (K4), deployment aplikasi (K5).
- Kelompok 6 **mengaudit dan memberi rekomendasi**; perbaikan dilakukan bersama kelompok pemilik komponen.

## 3. Anggota dan tanggung jawab

| No | Nama | Peran | Output wajib | File utama di repository |
|---|---|---|---|---|
| 33 | Muhammad Aziz Baihaqi | Arsitek monitoring | Diagram monitoring, daftar metrik | `documentation/monitoring-architecture.md` |
| 34 | Jenifer Magdalena | Engineer Prometheus | Konfigurasi Prometheus | `monitoring/prometheus/prometheus-design.md`, `values.yaml` |
| 35 | Abdul Aziz | Engineer Grafana | Dashboard Grafana | `monitoring/grafana/dashboard-design.md`, `dashboard.json` |
| 36 | Alya Shabrina | Auditor keamanan | Laporan audit keamanan | `security/audit-report.md` |
| 37 | M. Fatih Alfanani | Engineer backup & recovery | Skrip/prosedur backup, bukti restore | `backup-recovery/recovery-procedure.md`, `backup.sh`, `restore.sh` |
| 38 | Anwar Fauzi | Incident responder | Laporan insiden, bukti pemulihan | `backup-recovery/incident-response.md` |

Rencana pengujian kelompok: `testing/kelompok6-test-plan.md` (dikerjakan bersama, koordinator: No. 38).

## 4. Arsitektur ringkas

```mermaid
flowchart LR
    subgraph Host["Host / Laptop"]
        Admin["Administrator / Dosen<br/>(browser)"]
    end
    subgraph Cluster["Kubernetes Cluster"]
        subgraph CP["dc-control 192.168.56.10"]
            NE1[node-exporter]
            ETCD[(etcd)]
        end
        subgraph W1["dc-worker1 192.168.56.11"]
            NE2[node-exporter]
            APP1[customer-app pod]
            PROM[Prometheus]
        end
        subgraph W2["dc-worker2 192.168.56.12"]
            NE3[node-exporter]
            APP2[customer-app pod]
            GRAF[Grafana]
            KSM[kube-state-metrics]
            BB[blackbox-exporter]
        end
    end
    NE1 & NE2 & NE3 --> PROM
    KSM --> PROM
    BB -- "probe /health" --> APP1 & APP2
    BB --> PROM
    PROM --> GRAF
    Admin -- "NodePort 30300" --> GRAF
    Admin -- "NodePort 30900" --> PROM
```

Penempatan Pod Prometheus/Grafana di worker ditentukan scheduler Kubernetes; gambar di atas hanya ilustrasi. Rincian lengkap ada di `monitoring-architecture.md`.

## 5. Kebutuhan perangkat lunak

| Perangkat lunak | Fungsi | Dipasang di | Cara pemasangan |
|---|---|---|---|
| Helm 3 | Package manager Kubernetes | Control plane / host | Ansible (K2) atau manual |
| kube-prometheus-stack | Prometheus Operator, Prometheus, Grafana, node-exporter, kube-state-metrics | Namespace `monitoring` | Helm chart |
| prometheus-blackbox-exporter | Probe HTTP endpoint `/health` | Namespace `monitoring` | Helm chart |
| Trivy | Scan kerentanan image dan manifest | Host / control plane | Paket biner |
| kube-bench | Audit CIS Kubernetes Benchmark | Dijalankan sebagai Job | Manifest resmi kube-bench |
| Lynis | Audit keamanan OS VM | Setiap VM | Paket distro |
| etcdctl | Snapshot etcd | Sudah ada di Pod etcd (kubeadm) | — |

Versi aktual setiap komponen dicatat saat instalasi pada `monitoring/prometheus/prometheus-design.md` bagian *Catatan versi*.

## 6. Ketergantungan dan serah terima

| Dari | Yang dibutuhkan K6 | Dibutuhkan untuk | Uji penerimaan oleh K6 |
|---|---|---|---|
| K1 | IP & hostname 3 VM, akses SSH, shared folder host | Audit VM, lokasi salinan backup | `ping`, `ssh`, akses shared folder |
| K1 | RAM worker ≥ 3 GB ⚠️ PERLU KONFIRMASI | Menampung stack monitoring | `free -h` di tiap worker |
| K2 | Daftar konfigurasi security role (SSH, firewall, sudo) | Audit VM | Membaca role `security/` |
| K3 | Cara aplikasi menyimpan data (DB atau file), path data, endpoint health | Desain backup & probe | `curl /health`, inspeksi Dockerfile |
| K4 | Cluster Ready, StorageClass/PV, akses `kubectl` admin | Instalasi monitoring, backup etcd | `kubectl get nodes`, `kubectl get sc` |
| K5 | Nama namespace, Deployment, Service, port | Target probe, panel replika | `kubectl get deploy,svc -n <ns>` |

### Hal yang harus disepakati (⚠️ PERLU KONFIRMASI)

- [ ] **K3:** database apa yang dipakai (PostgreSQL / MySQL / SQLite / file JSON)? Di path mana data disimpan?
- [ ] **K3:** path endpoint health (asumsi: `/health`, mengembalikan HTTP 200) dan apakah aplikasi menyediakan `/metrics`.
- [ ] **K5:** namespace aplikasi (asumsi: `default`), nama Deployment (asumsi: `customer-app`), nama dan port Service (asumsi: `customer-app:80`).
- [ ] **K4:** CNI yang dipakai (Calico/Flannel) — memengaruhi port firewall yang diaudit.
- [ ] **K4:** apakah `kube-scheduler`, `kube-controller-manager`, dan `etcd` boleh membuka metrik ke IP node (lihat `prometheus-design.md` §5).
- [ ] **K4:** StorageClass yang tersedia untuk PVC Prometheus.
- [ ] **K1:** lokasi shared folder host untuk menyimpan salinan backup di luar cluster.

## 7. Serah terima dari K6 ke kelompok lain

| Penerima | Yang diserahkan |
|---|---|
| Semua kelompok | URL dashboard Grafana (akun viewer), laporan audit beserta rekomendasi |
| K1, K2 | Temuan audit VM (SSH, firewall, paket) |
| K3 | Hasil scan Trivy image aplikasi |
| K4 | Hasil kube-bench, temuan RBAC dan konfigurasi cluster |
| K5 | Temuan manifest (resource limit, securityContext, Secret), hasil uji self-healing dari sisi monitoring |
| Dosen | Laporan monitoring, hasil uji TC, prosedur backup/restore, laporan insiden |

## 8. Rencana kerja

| Minggu | Kegiatan K6 | Target hasil |
|---|---|---|
| 1 | Desain arsitektur monitoring, daftar metrik, rencana audit, backup, dan incident response | Dokumen ini dan dokumen per anggota (v0.1) |
| 2 | Latihan di cluster lokal (kind/minikube): Helm, Prometheus, Grafana, blackbox | Konfigurasi `values.yaml` teruji di lab lokal |
| 3 | Latihan backup/restore dan simulasi gangguan di lab lokal; audit VM setelah K1/K2 selesai | Skrip backup/restore, temuan audit VM |
| 4 | Instalasi stack monitoring di cluster asli setelah K4 Ready; kube-bench | Prometheus targets UP, dashboard node tampil |
| 5 | Integrasi dengan aplikasi K5: probe `/health`, panel replika, backup data aplikasi; Trivy image K3 | Dashboard lengkap, bukti backup/restore |
| 6 | Simulasi TC-06/07/08/12/13/14/15, rekam video, latihan Live Challenge | Laporan pengujian dan insiden final |

## 9. Risiko dan mitigasi

| Risiko | Dampak | Mitigasi |
|---|---|---|
| RAM worker tidak cukup untuk stack monitoring | Pod monitoring `Pending`/`OOMKilled` | Retensi pendek, Alertmanager dimatikan, resource limit diset |
| Cluster K4 terlambat siap | Integrasi tertunda | Semua konfigurasi diuji dulu di cluster lokal |
| Dashboard hilang saat Grafana dihapus (TC-13) | Bukti monitoring hilang | Dashboard disimpan sebagai kode (JSON di Git + ConfigMap) |
| Backup tersimpan di node yang sama dengan data | Data dan backup hilang bersamaan | Salinan backup ke shared folder host (K1) |
| Restore etcd merusak cluster | Cluster tidak bisa dipakai | Restore etcd hanya didemonstrasikan di lab lokal; cluster asli cukup snapshot + verifikasi |
| Secret tersimpan polos di Git | Kebocoran kredensial | Audit repository, rekomendasi `.gitignore` / template Secret |

## 10. Pemetaan ke luaran wajib (Bagian J)

| Luaran | Dokumen / file K6 |
|---|---|
| 8. Monitoring | `monitoring/prometheus/*`, `monitoring/grafana/*` |
| 9. Dokumen pengujian | `testing/kelompok6-test-plan.md` |
| 10. Dokumen keamanan | `security/audit-report.md` |
| 11. Dokumen backup | `backup-recovery/recovery-procedure.md` |
| 14. Bukti pekerjaan individu | Commit Git atas nama masing-masing + screenshot di `documentation/evidence/kelompok6/` |

## 11. Konvensi kerja

- Namespace: `monitoring` untuk seluruh komponen K6.
- Nama release Helm: `monitoring` (kube-prometheus-stack) dan `blackbox` (blackbox-exporter).
- Format pesan commit: `k6(<bagian>): <perubahan>`, contoh `k6(grafana): tambah panel replika aplikasi`.
- Bukti (screenshot) diberi nama `TC-xx_sebelum.png` / `TC-xx_sesudah.png` dan disimpan di `documentation/evidence/kelompok6/`.
- Setiap anggota melakukan commit untuk file miliknya sendiri sebagai bukti kontribusi individu.
