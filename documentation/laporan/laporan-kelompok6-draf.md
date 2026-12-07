# Laporan Akhir Kelompok 6
## Monitoring, Security & Data Center Operations

---

## Pembagian Bagian Laporan (untuk pengecekan)

Setiap anggota memeriksa bagian dengan nomornya. Label **Penanggung jawab** di bawah setiap subbab menunjukkan pemiliknya.

| No | Nama | Bagian yang diperiksa |
|---|---|---|
| 33 | Muhammad Aziz Baihaqi (koordinator) | BAB I; 2.1, 2.3; 3.1–3.3, 3.6, 3.7; 4.1, 4.3, 4.8, 4.9; 5.2; 5.3 butir 1, 4, 7, 8, 9, 11; kesimpulan 1, 5; saran 1; BAB VI (penyunting) |
| 34 | Jenifer Magdalena | 2.2, 2.3; 3.3 (alert); 4.2; Gambar 5.5; 5.2 baris TC-06, TC-13, idempotency; 5.3 butir 1, 6, 10; kesimpulan 1; saran 2, 3 |
| 35 | Abdul Aziz | 2.4; 3.4; 4.4; Gambar 5.3, 5.6, 5.8, 5.8a; 5.2 baris F-07 dan Tabel Status node; kesimpulan 1; saran 6 |
| 36 | Alya Shabrina | 2.5; 3.5 butir 1; 4.5; 5.3 butir 5; kesimpulan 2; saran 4 |
| 37 | M. Fatih Alfanani | 2.6; 3.5 butir 2; 4.6; Gambar 5.9–5.11; 5.3 butir 2; kesimpulan 3; saran 5 |
| 38 | Anwar Fauzi | 2.7; 3.5 butir 3; 4.7; 5.1 (semua simulasi); 5.3 butir 3; kesimpulan 4 |

Semua anggota juga memeriksa barisnya di tabel 3.6 dan Lampiran.

---

## BAB I — PENDAHULUAN (bagian Kelompok 6)

### 1.1 Latar Belakang

**Penanggung jawab:** No. 33 Muhammad Aziz Baihaqi — koordinator

STI Digital Services membutuhkan pusat data virtual untuk aplikasi layanan pelanggan internal. Selain dapat dibangun dan dijalankan, infrastruktur tersebut harus memenuhi dua kebutuhan operasional: *administrator harus dapat memantau kondisi server dan aplikasi* serta *infrastruktur harus memiliki prosedur keamanan, backup, dan pemulihan*. Sistem yang berjalan tanpa pemantauan membuat gangguan baru diketahui setelah pengguna terdampak; sistem tanpa backup dan prosedur pemulihan berisiko kehilangan data secara permanen. Kelompok 6 bertanggung jawab memenuhi kedua kebutuhan tersebut.

### 1.2 Rumusan Masalah

**Penanggung jawab:** No. 33 Muhammad Aziz Baihaqi

1. Bagaimana merancang dan menerapkan sistem monitoring yang dapat memantau kondisi node, cluster Kubernetes, dan ketersediaan aplikasi?
2. Bagaimana menilai tingkat keamanan VM, container, dan cluster Kubernetes secara terukur?
3. Bagaimana mekanisme backup dan restore yang dapat memulihkan data aplikasi dan state cluster?
4. Bagaimana prosedur penanganan insiden agar gangguan dapat dideteksi, didiagnosis, dan dipulihkan secara konsisten?

### 1.3 Tujuan

**Penanggung jawab:** No. 33 Muhammad Aziz Baihaqi — tiap anggota cek tujuan bidangnya (1→33/34/35, 2→36, 3→37, 4→38)

1. Menerapkan Prometheus dan Grafana beserta exporter dan aturan alert untuk memantau 15 metrik penting.
2. Melakukan audit keamanan berbasis tool standar (Lynis, Trivy, kube-bench/CIS Benchmark) dan menyusun rekomendasi.
3. Menyusun dan menguji skrip backup–restore dengan target RPO ≤ 24 jam dan RTO ≤ 15 menit untuk data aplikasi.
4. Menyusun runbook incident response dan membuktikannya melalui simulasi TC-06, TC-07, TC-08, TC-12, TC-13, TC-14, dan TC-15.

### 1.4 Manfaat

**Penanggung jawab:** No. 33 Muhammad Aziz Baihaqi

- **Bagi administrator:** kondisi seluruh data center terlihat dalam satu dashboard dan gangguan memicu alert.
- **Bagi kelompok lain:** hasil kerja mereka (VM, cluster, aplikasi) dapat dibuktikan berjalan melalui metrik, dan kelemahan keamanannya diketahui.
- **Bagi organisasi:** data pelanggan dapat dipulihkan dan waktu pemulihan gangguan dapat diukur.

---

## BAB II — LANDASAN TEORI (bagian monitoring, keamanan, dan operasi)

### 2.1 Monitoring Infrastruktur

**Penanggung jawab:** No. 33 Muhammad Aziz Baihaqi

Monitoring adalah pengumpulan data kondisi sistem secara berkala untuk mendeteksi masalah dan memahami perilaku sistem. Data monitoring umumnya berbentuk **metrik** (*time series*): nilai numerik yang dicatat bersama waktu dan label, misalnya pemakaian CPU per node. Metrik dibedakan menjadi metrik sumber daya (CPU, memori, disk, jaringan), metrik platform (status node, jumlah Pod, replika), dan metrik layanan (ketersediaan endpoint, waktu respons).

### 2.2 Prometheus

**Penanggung jawab:** No. 34 Jenifer Magdalena

Prometheus adalah sistem monitoring open source dan proyek *graduated* Cloud Native Computing Foundation (CNCF). Ciri utamanya:
- **Model pull:** Prometheus mengambil (*scrape*) metrik dari endpoint HTTP `/metrics` setiap interval tertentu.
- **Time series database** dengan label (*key–value*) untuk mengelompokkan data.
- **PromQL**, bahasa query untuk menghitung dan menggabungkan metrik, misalnya `rate()` untuk laju perubahan dan `sum by (...)` untuk agregasi.
- **Aturan alert** yang dievaluasi berkala; alert berstatus *pending* lalu *firing* bila kondisi bertahan selama durasi `for`.

**Prometheus Operator** memperluas Kubernetes dengan objek khusus (*Custom Resource*) seperti `ServiceMonitor`, `Probe`, dan `PrometheusRule`, sehingga konfigurasi monitoring dapat ditulis sebagai manifest dan disimpan di Git.

### 2.3 Exporter

**Penanggung jawab:** No. 33 Muhammad Aziz Baihaqi, No. 34 Jenifer Magdalena

Exporter menerjemahkan data sebuah sistem menjadi format metrik Prometheus:
- **node-exporter** — metrik sistem operasi (CPU, memori, filesystem, jaringan) dari setiap node.
- **kube-state-metrics** — status objek Kubernetes (kondisi node, fase Pod, replika Deployment, restart container) dari kube-apiserver.
- **cAdvisor (dalam kubelet)** — pemakaian resource setiap container.
- **blackbox-exporter** — menguji endpoint dari luar (HTTP, TCP, ICMP) dan menghasilkan `probe_success`.

### 2.4 Grafana

**Penanggung jawab:** No. 35 Abdul Aziz

Grafana adalah platform visualisasi yang menampilkan data dari berbagai sumber (termasuk Prometheus) dalam dashboard berisi panel (stat, gauge, time series, table). Dashboard dapat disimpan sebagai JSON sehingga dapat diversikan dan dimuat ulang (*dashboard as code*).

### 2.5 Keamanan Infrastruktur

**Penanggung jawab:** No. 36 Alya Shabrina

- **CVE (Common Vulnerabilities and Exposures)** — daftar kerentanan publik yang diberi nomor dan tingkat keparahan (LOW–CRITICAL).
- **Trivy** — pemindai kerentanan image container dan kesalahan konfigurasi (*misconfiguration*) manifest/Dockerfile.
- **CIS Kubernetes Benchmark** — pedoman konfigurasi aman Kubernetes dari Center for Internet Security; **kube-bench** memeriksa cluster terhadap pedoman ini.
- **Lynis** — alat audit keamanan sistem Linux yang menghasilkan *hardening index*.
- Prinsip yang digunakan: *least privilege* (hak akses minimum), *defense in depth* (pengamanan berlapis), dan pemisahan rahasia dari kode (Secret tidak disimpan polos di Git; base64 bukan enkripsi).

### 2.6 Backup dan Recovery

**Penanggung jawab:** No. 37 M. Fatih Alfanani

- **RPO (Recovery Point Objective)** — jumlah data maksimal yang boleh hilang, diukur sebagai jarak waktu ke backup terakhir.
- **RTO (Recovery Time Objective)** — waktu maksimal sampai layanan pulih.
- **Aturan 3-2-1** — 3 salinan data, pada 2 media berbeda, 1 salinan di luar lokasi utama.
- **etcd** — basis data key–value yang menyimpan seluruh state cluster Kubernetes; snapshot etcd memungkinkan pemulihan cluster.
- **Checksum (SHA-256)** — memastikan file backup tidak berubah atau rusak.

### 2.7 Incident Response

**Penanggung jawab:** No. 38 Anwar Fauzi

Incident response adalah proses terstruktur menangani gangguan. NIST SP 800-61 menggambarkan siklusnya sebagai persiapan; deteksi dan analisis; penahanan, pemberantasan, dan pemulihan; serta aktivitas pascainsiden. Kelompok 6 menyederhanakannya menjadi enam tahap: deteksi, triase, diagnosis, pemulihan, verifikasi, dan pencatatan, dengan **runbook** (langkah baku per jenis gangguan) dan **laporan insiden** sebagai bahan perbaikan.

---

## BAB III — ANALISIS DAN PERANCANGAN (bagian Kelompok 6)

### 3.1 Analisis Kebutuhan

**Penanggung jawab:** No. 33 Muhammad Aziz Baihaqi

**Kebutuhan fungsional**

| Kode | Kebutuhan |
|---|---|
| KF-01 | Sistem mengumpulkan metrik CPU, memori, disk, dan jaringan setiap node |
| KF-02 | Sistem memantau status node, jumlah Pod, replika, dan restart container |
| KF-03 | Sistem memeriksa ketersediaan endpoint `/health` aplikasi |
| KF-04 | Sistem menampilkan kondisi data center dalam dashboard |
| KF-05 | Sistem memberi alert ketika node mati, aplikasi tidak dapat diakses, atau replika tidak sesuai |
| KF-06 | Tersedia mekanisme backup dan restore data aplikasi dan state cluster |
| KF-07 | Tersedia laporan audit keamanan dan prosedur penanganan insiden |

**Kebutuhan nonfungsional**

| Kode | Kebutuhan |
|---|---|
| KNF-01 | Konfigurasi dapat dipasang ulang dengan satu perintah dan tersimpan di Git |
| KNF-02 | Stack monitoring muat di worker 3 GB RAM (total limit ± 1,8 GiB) |
| KNF-03 | Gangguan terdeteksi ≤ 1–2 menit |
| KNF-04 | RPO ≤ 24 jam, RTO ≤ 15 menit (data aplikasi) |
| KNF-05 | Akses dashboard untuk pihak luar kelompok bersifat baca-saja (Viewer) |

### 3.2 Arsitektur Monitoring

**Penanggung jawab:** No. 33 Muhammad Aziz Baihaqi

![Gambar 3.1](../diagrams/monitoring-architecture.png)
*Gambar 3.1 — Arsitektur monitoring Kelompok 6.*

Uraian komponen, alur data, dan penempatan: `documentation/monitoring-architecture.md` §2–§4.

### 3.3 Rancangan Metrik dan Alert

**Penanggung jawab:** No. 33 Muhammad Aziz Baihaqi — konfigurasi alert di Prometheus: No. 34

Tabel 3.x — Daftar metrik M-01 s.d. M-15 (`monitoring-architecture.md` §5).
Tabel 3.x — Aturan alert (9 aturan, `monitoring-architecture.md` §6).

### 3.4 Rancangan Dashboard

**Penanggung jawab:** No. 35 Abdul Aziz

Empat baris: status ringkas, resource node, aplikasi, Kubernetes (`monitoring/grafana/dashboard-design.md`).

### 3.5 Rancangan Keamanan, Backup, dan Incident Response

**Penanggung jawab:** No. 36 Alya Shabrina, No. 37 M. Fatih Alfanani, No. 38 Anwar Fauzi — butir 1 → No. 36, butir 2 → No. 37, butir 3 → No. 38

- Metodologi audit dan checklist 33 butir: `security/audit-report.md` §3–§4.
- Kebijakan backup (data, jadwal, lokasi, retensi, RPO/RTO): `backup-recovery/recovery-procedure.md` §2–§4.
- Tingkat keparahan, peran, alur, dan runbook: `backup-recovery/incident-response.md`.

### 3.6 Pembagian Tugas Kelompok 6

**Penanggung jawab:** No. 33 Muhammad Aziz Baihaqi — semua anggota cek barisnya masing-masing

| No | Nama | Tanggung jawab | Output |
|---|---|---|---|
| 33 | Muhammad Aziz Baihaqi | Arsitektur monitoring dan daftar metrik | Diagram, daftar metrik, aturan alert |
| 34 | Jenifer Magdalena | Konfigurasi Prometheus | `values.yaml`, alert, probe, skrip instalasi |
| 35 | Abdul Aziz | Dashboard Grafana | Dashboard JSON, akun viewer |
| 36 | Alya Shabrina | Audit keamanan | Laporan audit |
| 37 | M. Fatih Alfanani | Backup dan recovery | Skrip backup/restore, bukti restore |
| 38 | Anwar Fauzi | Incident response dan simulasi | Runbook, laporan insiden |

### 3.7 Ketergantungan dengan Kelompok Lain

**Penanggung jawab:** No. 33 Muhammad Aziz Baihaqi

Lihat `documentation/kelompok6-design.md` §6.

Hasil pemeriksaan file serah terima K1–K5 (30 November – 1 Desember 2026) dicatat di
`documentation/integrasi/cek-file-kelompok-1-5.md`. Temuan yang memengaruhi rancangan K6:

| Temuan | Dampak ke K6 | Keputusan K6 |
|---|---|---|
| Ada dua cluster: K4 (`dc-*`, v1.34.13, x86_64) dan K3 (`vdc-*`, v1.37.3, arm64); aplikasi K5 berjalan di cluster K4 | Target monitoring harus satu cluster | Mengikuti cluster K4; nama node control plane dideteksi otomatis |
| Identitas aplikasi K5 berbeda dari K3 (namespace `default`, Service `nusantara-customer-service`, container `customer-app`, image `zakiafwanda/...:v1.0.0`) | Probe, dashboard, backup, audit | Mengikuti K5 (yang benar-benar berjalan) |
| Data aplikasi SQLite di PV hostPath `dc-worker1`, 2 replika | Backup harus konsisten; 2 replika tidak tahan kehilangan `dc-worker1` | Backup memakai SQLite Online Backup API; keterbatasan dicatat |
| Tidak ada StorageClass dinamis (K4) | PVC Grafana (perbaikan F-07) akan Pending | PV statis hostPath di control plane |
| node_exporter Docker K2 sudah memakai port 9100 | DaemonSet node-exporter K6 bentrok port | node-exporter K6 di port 9101 (sistem asli) |
| UFW *default deny* dari role K2 | Prometheus (IP Pod) bisa ditolak saat membaca node-exporter di node yang sama | Aturan tambahan `security/ufw-monitoring.sh` |
| Statistik volume hostPath tidak dilaporkan kubelet | M-15 kosong | Diganti pemakaian disk node PV (M-04) |

---

## BAB IV — IMPLEMENTASI (bagian Kelompok 6)

### 4.1 Lingkungan Implementasi

**Penanggung jawab:** No. 33 Muhammad Aziz Baihaqi

| Komponen | Lab latihan | Sistem terintegrasi K1–K6 (3 VM Vagrant, diuji 7 Des 2026 — §4.9) |
|---|---|---|
| Cluster | kind, 1 control plane + 2 worker | 3 VM Vagrant (Vagrantfile K1) + kubeadm: `dc-control` 192.168.56.10, `dc-worker1` .11, `dc-worker2` .12 |
| Kubernetes | v1.37.0 | v1.34.13 (sama dengan K4), CNI Flannel (Pod CIDR 10.244.0.0/16; interface `eth1` di VirtualBox arm64, K4: `enp0s8`) |
| Container runtime | containerd 2.3.4 | containerd 2.4.2 di ketiga node (dipasang Ansible K2) |
| Host | MacBook Air (Apple Silicon), Docker Desktop | MacBook yang sama, VirtualBox 7.2, VM disimpan di SSD eksternal; control plane 3 GB, worker 2 GB (seperti K4) |
| Aplikasi yang dipantau | Aplikasi dummy `customer-app` (nginx + PVC) | Nusantara Customer (K3, Flask + SQLite) dengan identitas handover K5: namespace `default`, 2 replika, container `customer-app`, NodePort 30080. Image `lenitriagstn/nusantara-customer:v1.0.2` (K3, multi-arch) karena image K5 `zakiafwanda:v1.0.0` hanya amd64 |
| Storage | `local-path` (dinamis) | PV statis hostPath, tanpa StorageClass dinamis (aplikasi di `dc-worker1`, Grafana dan Prometheus di `dc-control`) |
| Chart kube-prometheus-stack | 94.2.0 (dikunci; Prometheus Operator v0.95.2) | Sama, ditambah `values-sistem-asli.yaml` |

### 4.2 Instalasi Stack Monitoring (No. 34)

**Penanggung jawab:** No. 34 Jenifer Magdalena

Instalasi memakai `monitoring/prometheus/install.sh` yang menjalankan `helm upgrade --install` sehingga dapat diulang tanpa efek samping. Konfigurasi utama `values.yaml`: interval scrape 30 detik, retensi 3 hari / 2 GB, Grafana dan Prometheus di NodePort 30300 dan 30900, Alertmanager dinonaktifkan untuk menghemat memori, serta target control plane dinonaktifkan karena hanya membuka metrik di 127.0.0.1 (lihat `prometheus-design.md` §5).

![Gambar 4.1](../evidence/kelompok6/34_pods-monitoring.png)
*Gambar 4.1 — Komponen monitoring di namespace `monitoring` semuanya Running.*

![Gambar 4.2](../evidence/kelompok6/34_helm-list.png)
*Gambar 4.2 — Release Helm `monitoring` (kube-prometheus-stack 94.2.0) dan `blackbox`.*

![Gambar 4.3](../evidence/kelompok6/34_targets-up.png)
*Gambar 4.3 — Prometheus Status → Target health: semua target UP.*

![Gambar 4.4](../evidence/kelompok6/34_alert-rules.png)
*Gambar 4.4 — Tiga grup aturan alert `sti-vdc` (node, application, monitoring) termuat.*

### 4.3 Verifikasi Metrik (No. 33)

**Penanggung jawab:** No. 33 Muhammad Aziz Baihaqi

Seluruh metrik diverifikasi dengan `monitoring/check-metrics.sh`.
Tabel 4.x — Hasil verifikasi metrik (28 November 2026, `metrics-check-20261128-135133.txt`): **14 dari 17 query berisi data, 0 error.**

| Metrik | Hasil |
|---|---|
| M-01 CPU / M-02 memori per node | 3 seri (contoh: CPU 5,1 %, memori 46,6 %) |
| M-03 disk root | **Kosong di lab** — node-exporter tanpa mount root filesystem (`values-lab.yaml`); berfungsi normal di VM asli |
| M-05/M-06 node Ready | 3 node, nilai 3 |
| M-09 replika target / tersedia | 2 / 2 |
| M-11 endpoint / M-12 waktu respons | 1 (UP) / 0,010 detik |
| M-13 CPU & memori Pod | 2 Pod (± 17 MB per Pod) |
| M-14 target DOWN | Kosong (sehat) |
| M-15 PVC | Kosong di lab (`local-path` tidak melaporkan statistik volume) |
Verifikasi ulang 6 Desember 2026 (`metrics-check-20261206-224230.txt`) memberi hasil yang sama: 14 metrik berisi data, 3 kosong, 0 error.

![Gambar 4.5](../evidence/kelompok6/33_hasil-check-metrics.png)
*Gambar 4.5 — Hasil `check-metrics.sh` (6 Des 2026).*

![Gambar 4.6](../evidence/kelompok6/33_query-M06-node-ready.png)
*Gambar 4.6 — Query M-06 jumlah node Ready = 3.*

![Gambar 4.7](../evidence/kelompok6/33_query-M01-cpu.png)
*Gambar 4.7 — Query M-01 pemakaian CPU per node (tab Graph, 1 jam).*

![Gambar 4.8](../evidence/kelompok6/33_query-M09-replika.png)
*Gambar 4.8 — Query M-09 replika tersedia `customer-app` = 2.*

![Gambar 4.9](../evidence/kelompok6/33_query-M11-probe.png)
*Gambar 4.9 — Query M-11 `probe_success` = 1.*

### 4.4 Dashboard Grafana (No. 35)

**Penanggung jawab:** No. 35 Abdul Aziz

Dashboard "STI Digital Services — Data Center Overview" (23 panel) dimuat dari ConfigMap berlabel `grafana_dashboard=1`. Uji: Pod Grafana dihapus, dashboard tetap tersedia setelah Pod baru berjalan.
Perbaikan 6 Desember 2026: pada tabel "Status node", warna latar kini hanya diterapkan ke kolom Ready (hijau 1, merah 0); sebelumnya kolom nama node ikut merah sehingga node sehat tampak bermasalah.

![Gambar 4.10](../evidence/kelompok6/35_dashboard-normal.png)
*Gambar 4.10 — Dashboard kondisi normal: Node Ready 3, endpoint UP, replika sesuai target.*

![Gambar 4.11](../evidence/kelompok6/35_login-viewer.png)
*Gambar 4.11 — Dashboard dibuka dengan akun `viewer`: tidak ada tombol Edit, menu Administration tidak tersedia.*

### 4.5 Audit Keamanan (No. 36)

**Penanggung jawab:** No. 36 Alya Shabrina

Audit dijalankan dengan `security/run-audit.sh` dan `security/audit-vm.sh`.
Tabel 4.x — Ringkasan hasil tool: Lynis 65/100; Trivy nginx 77 CVE (CRITICAL 3, HIGH 74); kube-bench control plane PASS 46/FAIL 10/WARN 50, worker PASS 17/FAIL 2/WARN 6 (rincian `audit-report.md` §5.1).
Tabel 4.x — 9 temuan (Tinggi 3, Sedang 4, Rendah 2) beserta rekomendasi dan pemiliknya (`audit-report.md` §5.2).

![Gambar 4.12](../evidence/kelompok6/36_trivy-image.png)
*Gambar 4.12 — Ringkasan Trivy image `nginx:1.27-alpine`: 77 CVE (HIGH 74, CRITICAL 3).*

![Gambar 4.13](../evidence/kelompok6/36_kube-bench.png)
*Gambar 4.13 — Ringkasan kube-bench control plane dan worker.*

![Gambar 4.14](../evidence/kelompok6/36_lynis.png)
*Gambar 4.14 — Lynis hardening index 65 pada node control plane dan worker.*

![Gambar 4.15](../evidence/kelompok6/36_grafana-admin-ditolak.png)
*Gambar 4.15 — Login Grafana dengan password bawaan `admin/admin` ditolak.*

### 4.6 Backup dan Restore (No. 37)

**Penanggung jawab:** No. 37 M. Fatih Alfanani

`backup-recovery/backup.sh` mencadangkan data aplikasi (arsip PVC), snapshot etcd, dan ekspor objek Kubernetes, masing-masing dengan checksum SHA-256 dan retensi otomatis. `restore.sh` memverifikasi checksum sebelum memulihkan.
![Gambar 4.16](../evidence/kelompok6/37_backup-all.png)
*Gambar 4.16 — Hasil `backup.sh all`: arsip aplikasi, snapshot etcd, dan ekspor objek Kubernetes.*

![Gambar 4.17](../evidence/kelompok6/37_restore-list.png)
*Gambar 4.17 — Daftar backup yang dapat dipulihkan (`restore.sh list`).*

### 4.7 Prosedur Incident Response (No. 38)

**Penanggung jawab:** No. 38 Anwar Fauzi

Runbook RB-01 s.d. RB-06 dan alat simulasi `testing/simulate.sh` yang mencatat bukti dan linimasa otomatis.

### 4.8 Penyesuaian ke Sistem Asli

**Penanggung jawab:** No. 33 Muhammad Aziz Baihaqi

Semua nilai hasil serah terima dikumpulkan dalam satu profil `config/sistem-asli.env`; tanpa profil itu semua skrip tetap memakai nilai lab. Penyesuaian utama (rincian: `documentation/integrasi/penyesuaian-sistem-asli.md`):

| No | Penyesuaian | Berkas |
|---|---|---|
| 1 | Probe `/health` ke `nusantara-customer-service.default.svc.cluster.local:8080` | `probe-nusantara-customer.yaml` |
| 2 | Alert `AppEndpointDown` mencakup aplikasi lab dan aplikasi asli; dashboard dibuka di namespace `default` | `alert-rules.yaml`, `dashboard-sti-overview.json` |
| 3 | Mode backup `sqlite` (Online Backup API + `integrity_check`, salinan `pre-restore` sebelum restore); TC-14 otomatis untuk SQLite | `lib.sh`, `backup.sh`, `restore.sh`, `simulate.sh` |
| 4 | PV statis Grafana di control plane; node-exporter port 9101 | `grafana-pv.sh`, `values-sistem-asli.yaml` |
| 5 | Aturan UFW untuk monitoring | `security/ufw-monitoring.sh` |
| 6 | Pengaman: profil asli ditolak bila kubectl mengarah ke lab kind; latihan gangguan hanya di lab | `install.sh`, `grafana-pv.sh`, `inject-fault.sh` |

Sebelum ada cluster asli, profil ini hanya diperiksa secara statis (`helm template` chart 94.2.0, 30 November 2026; uji fungsi backup/restore SQLite pada database contoh). Pada 7 Desember 2026 profil yang sama dijalankan tanpa perubahan nilai di sistem terintegrasi 3 VM (§4.9).

### 4.9 Integrasi ke Sistem Gabungan K1–K6 (7 Desember 2026)

**Penanggung jawab:** No. 33 Muhammad Aziz Baihaqi (integrasi) — monitoring → No. 34, 35; audit → No. 36; backup → No. 37; simulasi → No. 38

Cluster K4 berada di laptop Windows anggota K4, dan Kelompok 6 tidak memiliki akses `kubectl` ke sana. Karena itu sistem yang sama **dibangun ulang dari file serah terima K1–K5** di MacBook No. 33, lalu seluruh pekerjaan K6 dipasang di atasnya dengan profil `config/sistem-asli.env` tanpa mengubah nilainya. Semua berkas ada di folder `integrasi-sistem/` (README mencatat asal setiap berkas).

| Lapisan | Dari kelompok | Yang dipakai | Penyesuaian |
|---|---|---|---|
| 3 VM | K1 | Vagrantfile `dc-control/worker1/worker2`, 192.168.56.10–12 | Box `ubuntu/jammy64` hanya amd64 → `bento/ubuntu-22.04` arm64; RAM control plane 3 GB |
| Otomatisasi | K2 (versi uji K3) | Playbook base, docker, kubernetes, site (role common, security/UFW, docker, kubernetes), node-exporter | Inventory `dc-*`; versi Kubernetes menjadi variabel `k8s_minor=v1.34` |
| Cluster | K3/K4 | `install-kubernetes.yml`, `cluster-bootstrap.yml` (kubeadm + Flannel), `fix-node-network.yml` | Dipecah menjadi `node-ip.yml` dan `flannel-iface.yml` |
| Aplikasi | K3 + K5 | Image K3, identitas handover K5 | Manifest ditulis ulang sesuai handover (manifest K5 belum diserahkan) |
| Operasi | K6 | Monitoring, audit, backup, simulasi | Profil sistem asli |

Urutan pembuatan dari nol: `vagrant up` → `ansible-playbook playbooks/integrasi.yml` (satu perintah, ±20 menit) → `kubectl apply -f integrasi-sistem/kubernetes/` → `monitoring/prometheus/install.sh` → `apply-dashboard.sh` → backup dan cron dipasang di `dc-control` dengan Ansible. Masalah yang ditemukan saat integrasi dicatat di Tabel 5.2.

![Gambar 4.18](../evidence/kelompok6/integrasi/int_01_vagrant-vm.png)
*Gambar 4.18 — Tiga VM VirtualBox dari Vagrantfile K1 berjalan; `dc-worker1` dapat ping `dc-worker2`.*

![Gambar 4.19](../evidence/kelompok6/integrasi/int_03_ansible-idempoten.png)
*Gambar 4.19 — Playbook Ansible K2 dijalankan ulang: `changed=0 failed=0` di ketiga node (idempoten).*

![Gambar 4.20](../evidence/kelompok6/integrasi/int_02_cluster-aplikasi.png)
*Gambar 4.20 — Cluster kubeadm v1.34.13 (3 node Ready) dan aplikasi Nusantara Customer 2/2 replika, Service NodePort 30080, PVC Bound, `/health` ok.*

![Gambar 4.21](../evidence/kelompok6/integrasi/int_04_aplikasi-web.png)
*Gambar 4.21 — Aplikasi Nusantara Customer dibuka dari laptop host `http://192.168.56.11:30080`.*

![Gambar 4.22](../evidence/kelompok6/integrasi/int_05_prometheus-targets.png)
*Gambar 4.22 — Target Prometheus di `dc-control`: 21 dari 21 target UP, termasuk node-exporter ketiga node (port 9101), kubelet, API server, dan probe `/health` aplikasi K5.*

![Gambar 4.23](../evidence/kelompok6/integrasi/int_07_check-metrics.png)
*Gambar 4.23 — `check-metrics.sh` di sistem terintegrasi: 15 metrik berisi data, 0 error; M-11 `/health` aplikasi K5 = 1.*

![Gambar 4.24](../evidence/kelompok6/integrasi/int_06_grafana-dashboard.png)
*Gambar 4.24 — Dashboard STI di sistem terintegrasi: Node Ready 3, endpoint UP, data CPU/memori/disk dari `192.168.56.10–12`, namespace `default`, deployment `nusantara-customer`.*

![Gambar 4.25](../evidence/kelompok6/integrasi/int_10_audit.png)
*Gambar 4.25 — Audit di cluster dan VM asli: Trivy image aplikasi (54 HIGH, 0 CRITICAL), kube-bench, dan `audit-vm.sh` di ketiga VM (UFW aktif, swap mati; SSH masih menerima password; Lynis 60).*

![Gambar 4.26](../evidence/kelompok6/integrasi/int_08_backup-restore.png)
*Gambar 4.26 — Backup di `dc-control` (SQLite, snapshot etcd 29 MB, objek Kubernetes) dengan jadwal cron, dan TC-14 restore data uji.*

---

## BAB V — PENGUJIAN DAN EVALUASI (bagian Kelompok 6)

### 5.1 Hasil Pengujian Skenario

**Penanggung jawab:** No. 38 Anwar Fauzi — semua simulasi (termasuk baris *sistem terintegrasi*); gambar 5.5 → No. 34, 5.3/5.6/5.8/5.8a → No. 35, 5.9–5.11 → No. 37

| TC | Skenario | Hasil yang diharapkan | Waktu deteksi | Waktu pulih | Hasil | Bukti |
|---|---|---|---|---|---|---|
| TC-06 (28 Nov) | Worker tidak tersedia | Node NotReady terdeteksi, alert NodeNotReady | 53 detik (via kubectl) | 7 detik setelah node dinyalakan | BERHASIL dengan catatan: alert **tidak** menyala (monitoring ikut terganggu) | `TC-06_20261128-140910/` |
| TC-06 ulang (30 Nov, setelah perbaikan) | Worker tidak tersedia | Node NotReady terdeteksi, alert NodeNotReady | kubectl 52 detik; alert FIRING 101 detik setelah NotReady | 6 detik setelah node dinyalakan | **BERHASIL** — alert menyala, Grafana tetap tersedia | `TC-06_20261130-144840/` |
| TC-06 ulang ke-2 (30 Nov) | Worker tidak tersedia | Hasil perbaikan dapat diulang | kubectl 52 detik; alert FIRING 116 detik setelah NotReady | 6 detik setelah node dinyalakan | **BERHASIL**; catatan: `PrometheusMissingRuleEvaluations` sempat menyala | `TC-06_20261130-150154/` |
| TC-07 | Pod aplikasi dihapus | Pod pengganti dibuat otomatis | seketika | 3 detik | BERHASIL, tanpa downtime | `TC-07_20261128-140552/` |
| TC-08 | Replika 2 → 1 → 2 | Jumlah Pod mengikuti konfigurasi | seketika | 5 detik | BERHASIL | `TC-08_20261128-140616/` |
| TC-12 | Restart Pod dengan PVC | Data tetap tersedia | — | 3 detik | BERHASIL, data penanda utuh | `TC-12_20261128-140642/` |
| TC-13 | Monitoring dihentikan | Gangguan diketahui dan dipulihkan | 5 detik | Grafana 15 detik, Prometheus 21 detik | BERHASIL; dashboard dimuat ulang otomatis | `TC-13_20261128-140728/` |
| TC-14 | Hapus data lalu restore | Data pulih sama persis | seketika (manual) | ±1 detik (RTO 15 menit) | BERHASIL | `TC-14_20261128-140707/` |
| TC-15 | Gangguan gabungan | Diagnosis berlapis dan pemulihan | 52 detik | 18 detik setelah diagnosis | BERHASIL | `TC-15_20261128-141133/` |
| TC-07 (6 Des) | Pod aplikasi dihapus | Pod pengganti dibuat otomatis | seketika | 3 detik | BERHASIL, tanpa downtime | `TC-07_20261206-224544/` |
| TC-14 (6 Des) | Hapus data lalu restore | Data pulih sama persis | seketika (manual) | ±1 detik | BERHASIL; halaman 200 → 404 → 200 | `TC-14_20261206-224521/` |
| TC-08 (6 Des) | Replika 2 → 1 (ditahan 90 detik) → 2 | Penurunan replika terlihat di dashboard | seketika | 6 detik | BERHASIL; grafik M-09 turun ke 1 lalu naik | `TC-08_20261206-225643/` |
| TC-06 (6 Des) | Worker tidak tersedia | Alert NodeNotReady, Grafana tetap tersedia | kubectl 47 detik; alert FIRING 105 detik setelah NotReady | 6 detik setelah node dinyalakan | **BERHASIL** (uji ulang ke-3 setelah perbaikan) | `TC-06_20261206-225944/` |
| TC-13 (6 Des) | Monitoring dihentikan | Gangguan diketahui dan dipulihkan | seketika | Grafana 16 detik, Prometheus 20 detik | BERHASIL dengan **temuan**: seluruh riwayat metrik hilang | `TC-13_20261206-225213/` |
| TC-13 ulang (6 Des 23:44, setelah PVC Prometheus) | Monitoring dihentikan | Riwayat metrik tetap ada setelah Pod Prometheus dibuat ulang | seketika | Grafana 15 detik, Prometheus 21 detik | **BERHASIL** — riwayat utuh, temuan teratasi | `TC-13_20261206-234419/` |
| TC-15 (6 Des) | Gangguan gabungan | Diagnosis berlapis dan pemulihan | 57 detik | 21 detik setelah diagnosis | BERHASIL | `TC-15_20261206-225400/` |
| TC-07 (7 Des, sistem terintegrasi) | Pod aplikasi dihapus | Pod pengganti dibuat otomatis | seketika | 14 detik | BERHASIL, `/health` tetap ok | `TC-07_20261207-211007/` |
| TC-08 (7 Des, sistem terintegrasi) | Replika 2 → 1 → 2 | Jumlah Pod mengikuti konfigurasi | seketika | 16 detik | BERHASIL | `TC-08_20261207-211022/` |
| TC-12 (7 Des, sistem terintegrasi) | Semua Pod dengan PVC dihapus | Data tetap tersedia | — | 15 detik | BERHASIL, penanda dan database utuh di PV `dc-worker1` | `TC-12_20261207-211040/` |
| TC-14 (7 Des, sistem terintegrasi) | Hapus data lalu restore | Data pulih sama persis | seketika (manual) | 1 detik | BERHASIL, 3 baris uji kembali | `TC-14_20261207-211101/` |
| TC-13 (7 Des, sistem terintegrasi) | Monitoring dihentikan | Gangguan diketahui; riwayat tetap ada | 5 detik | Grafana 41 detik, Prometheus 21 detik | BERHASIL — sampel 21:07:49 tetap ada setelah Pod dibuat ulang 21:11:56 | `TC-13_20261207-211107/` |
| TC-06 (7 Des, sistem terintegrasi) | VM `dc-worker2` dimatikan (`vagrant halt`) | Alert NodeNotReady, monitoring tetap hidup | kubectl 57 detik; alert FIRING 116 detik setelah NotReady | Ready 43 detik setelah `vagrant up` | **BERHASIL** di VM sungguhan | `TC-06_20261207-211310/` |

Waktu diambil dari tabel di setiap `testing/incidents/INC-*-TC-xx.md`. Baris bertanda *sistem terintegrasi* dijalankan pada 3 VM Vagrant (§4.9); sisanya di lab kind.

Screenshot berikut diambil pada uji ulang 6 Desember 2026 (simulasi dijalankan tanpa `NO_PAUSE`, screenshot di setiap titik jeda).

![Gambar 5.1](../evidence/kelompok6/38_TC07_sebelum.png)
*Gambar 5.1 — TC-07: Pod sebelum penghapusan.*

![Gambar 5.2](../evidence/kelompok6/38_TC07_sesudah.png)
*Gambar 5.2 — TC-07: Pod `…-8chdv` diganti Pod baru `…-g9ntw` (umur 3 detik).*

![Gambar 5.3](../evidence/kelompok6/35_dashboard-replika.png)
*Gambar 5.3 — TC-08: panel replika M-09 turun ke 1 lalu kembali ke 2.*

![Gambar 5.4](../evidence/kelompok6/38_TC06_notready.png)
*Gambar 5.4 — TC-06: `latihan-k6-worker` NotReady.*

![Gambar 5.5](../evidence/kelompok6/34_alert-firing.png)
*Gambar 5.5 — TC-06: alert `NodeNotReady` dan `ScrapeTargetDown` FIRING.*

![Gambar 5.6](../evidence/kelompok6/35_dashboard-node-down.png)
*Gambar 5.6 — TC-06: dashboard menampilkan Node Ready 2 dan worker bernilai 0 (merah).*

![Gambar 5.6a](../evidence/kelompok6/integrasi/int_09_tc06-node-down.png)
*Gambar 5.6a — TC-06 di sistem terintegrasi (7 Des): `dc-worker2` dimatikan dengan Vagrant, alert `NodeNotReady` dan `ScrapeTargetDown` menyala, node pulih setelah dinyalakan.*

![Gambar 5.7](../evidence/kelompok6/38_TC13_grafana-mati.png)
*Gambar 5.7 — TC-13: Grafana tidak dapat dibuka dan Deployment Grafana 0/0.*

![Gambar 5.8](../evidence/kelompok6/35_dashboard-gap.png)
*Gambar 5.8 — TC-13: setelah Prometheus dibuat ulang, grafik hanya berisi data sejak ±22:53 (riwayat sebelumnya hilang).*

![Gambar 5.8a](../evidence/kelompok6/35_dashboard-setelah-perbaikan-TC13.png)
*Gambar 5.8a — TC-13 ulang setelah PVC Prometheus: grafik tetap berisi data sejak ±23:38, hanya ada celah singkat saat Prometheus mati.*

![Gambar 5.9](../evidence/kelompok6/37_TC14_1_data-awal.png)
*Gambar 5.9 — TC-14: data uji tersedia (HTTP 200).*

![Gambar 5.10](../evidence/kelompok6/37_TC14_2_data-hilang.png)
*Gambar 5.10 — TC-14: data uji dihapus (HTTP 404).*

![Gambar 5.11](../evidence/kelompok6/37_TC14_3_data-kembali.png)
*Gambar 5.11 — TC-14: data uji kembali setelah restore.*

![Gambar 5.12](../evidence/kelompok6/38_TC15_diagnosis.png)
*Gambar 5.12 — TC-15: hasil diagnosis cepat RB-06 memperlihatkan tiga masalah sekaligus.*

![Gambar 5.13](../evidence/kelompok6/38_TC15_pulih.png)
*Gambar 5.13 — TC-15: dashboard kembali normal setelah pemulihan berlapis.*

### 5.2 Troubleshooting yang Terjadi Selama Implementasi

**Penanggung jawab:** No. 33 Muhammad Aziz Baihaqi — baris TC-06/TC-13/idempotency → No. 34, F-07/Tabel Status node → No. 35

| Insiden | Gejala | Akar masalah | Perbaikan |
|---|---|---|---|
| INC-001 | Helm gagal, Grafana 2/3, OOMKilled berulang; instalasi ulang timeout | Limit memori Grafana 256 MiB terlalu kecil; indeks Helm gagal diunduh karena internet lambat | Limit dinaikkan ke 512 MiB (langsung di cluster dan di `values.yaml`); `install.sh` memakai indeks tersimpan |
| INC-002 | Chrome `ERR_SSL_PROTOCOL_ERROR` | Browser memaksa HTTPS, layanan lab hanya HTTP | Akses dengan `http://` eksplisit |
| Temuan TC-06 (SPOF monitoring) | Worker mati → alert NodeNotReady tidak menyala, Grafana tidak dapat diakses | Komponen inti monitoring menumpuk di satu worker | Dipindah ke control plane (`nodeSelector` + toleration); uji ulang 30 Nov: alert menyala (`33_34_35_perbaikan-20261130-144449.txt`) |
| Temuan audit F-07 | Akun viewer Grafana hilang setelah Pod dibuat ulang | Grafana tanpa penyimpanan persisten | `grafana.persistence` 1 Gi; uji ulang: viewer tetap ada (`35_uji-dashboard-sebagai-kode-20261130-144807.txt`) |
| Uji idempotency | Instalasi ulang membuat Pod baru (`34_idempotency-20261128-135132.txt`: BERBEDA) | Versi chart tidak dikunci; Helm mengambil chart terbaru (93.9.0 → 94.2.0) | Versi dikunci `--version 94.2.0`; uji ulang SAMA (`34_idempotency-20261128-143352.txt`) |
| Tabel "Status node" tampak merah (6 Des) | Kolom nama node berlatar merah walau node sehat | Pewarnaan `color-background` berlaku ke semua kolom, termasuk teks | *Override* `byType: string` → `cellOptions: auto` di `dashboard-sti-overview.json`; hanya kolom Ready yang diwarnai |
| Temuan TC-13 (6 Des) | Setelah Pod Prometheus dihapus, seluruh riwayat metrik hilang (bukan hanya celah selama gangguan) | `storageSpec` Prometheus masih dikomentari → TSDB di volume sementara Pod | `storageSpec` PVC 3 Gi di `values.yaml` (+ PV statis `prometheus-pv` untuk sistem asli); uji ulang 23:44: riwayat utuh (`34_35_prometheus-persisten-20261206-233919.txt`, Gambar 5.8a) |
| Profil asli terpasang ke lab (30 Nov 21:26) | `helm upgrade` gagal: PVC `monitoring-grafana` tidak dapat diubah | Profil `config/sistem-asli.env` masih aktif (`export VDC_ENV`) saat kubectl mengarah ke lab kind; StorageClass PVC tidak boleh diganti setelah dibuat | `unset VDC_ENV` lalu instal ulang profil lab (revisi 7 `deployed`, data Grafana utuh); `install.sh` dan `grafana-pv.sh` kini menolak profil asli pada konteks `kind-*` |
| Integrasi: containerd tidak siap untuk kubeadm (7 Des) | Ditemukan saat membaca playbook K2: urutan `docker.yml` → `kubernetes.yml` akan gagal di pemeriksaan `SystemdCgroup = true`, dan kubeadm tidak dapat memakai containerd | Paket `containerd.io` dari repo Docker menonaktifkan plugin CRI dan memakai cgroupfs; K2 hanya memeriksa, tidak menyiapkan | Playbook baru `containerd-cri.yml` (konfigurasi default + `SystemdCgroup = true`) sebelum `kubernetes.yml` |
| Integrasi: Ansible tidak idempoten (7 Des) | Setiap run ulang `changed=3` dan Flannel di-restart | `kubectl apply` manifest Flannel *latest* menghapus `--iface`, lalu patch menambahkannya lagi; konversi keyring `changed_when: true` | Flannel hanya dipasang bila namespace belum ada; keyring memakai `creates:`. Run ulang: `changed=0` (Gambar 4.19) |
| Integrasi: Prometheus CrashLoopBackOff (7 Des) | `open /prometheus/queries.active: permission denied` | Container memakai `subPath: prometheus-db`; folder itu dibuat kubelet **sesudah** initContainer `chown` berjalan sehingga milik root | initContainer di `values-sistem-asli.yaml` menjadi `mkdir -p /prometheus/prometheus-db && chown -R 1000:2000 /prometheus` — kesalahan ini tidak terlihat oleh `helm template` |
| Integrasi: password Grafana lab tertimpa (7 Des, dicegah) | Lab dan sistem asli memakai satu file `.grafana-admin-password` | `install.sh` selalu menulis ke file yang sama | Variabel `GRAFANA_PASSWORD_FILE` (profil asli: `…-asli`) di `install.sh`, `create-viewer.sh`, `run-audit.sh`, `demo.sh` |

Rincian: `testing/incidents/INC-001-grafana-oomkilled.md`, `INC-002-chrome-ssl-error.md`.

![Gambar 5.14](../evidence/kelompok6/INC001_1_helm-error.png)
*Gambar 5.14 — INC-001: Helm gagal karena `monitoring-grafana` tidak siap.*

![Gambar 5.15](../evidence/kelompok6/INC001_2_oomkilled.png)
*Gambar 5.15 — INC-001: Pod Grafana OOMKilled / CrashLoopBackOff berulang.*

![Gambar 5.16](../evidence/kelompok6/INC001_3_helm-timeout.png)
*Gambar 5.16 — INC-001: instalasi ulang timeout (`context deadline exceeded`) saat mengunduh indeks Helm.*

![Gambar 5.17](../evidence/kelompok6/INC001_4_lab-siap.png)
*Gambar 5.17 — INC-001: setelah perbaikan, lab siap (password ditutup).*

![Gambar 5.18](../evidence/kelompok6/INC002_1_ssl-error.png)
*Gambar 5.18 — INC-002: Chrome `ERR_SSL_PROTOCOL_ERROR` karena memaksa HTTPS.*

### 5.3 Analisis

**Penanggung jawab:** No. 33 Muhammad Aziz Baihaqi — tiap butir diberi nomor anggota pemiliknya

**Analisis hasil pengujian di lab:**

1. **Deteksi gangguan (KNF-03).** Gangguan aplikasi dan monitoring terdeteksi dalam hitungan detik. Pada pengujian pertama, node mati terdeteksi Kubernetes dalam 53 detik tetapi **alert `NodeNotReady` tidak menyala**, karena kube-state-metrics, Grafana, blackbox-exporter, dan Operator berada di worker yang dimatikan (*single point of failure* rancangan v0.1). Rancangan diperbaiki (v0.2): komponen inti monitoring dijadwalkan di control plane. Uji ulang 30 November 2026 membuktikan alert menyala 101 detik setelah node NotReady (memenuhi target ≤ 2 menit), node Ready terbaca 2, dan Grafana tetap tersedia. Konsekuensinya, VM control plane membutuhkan RAM ≥ 4 GB. *(No. 33, 34)*
2. **Pemulihan data (KNF-04).** Restore data uji selesai ±1 detik dengan data identik, jauh di bawah RTO 15 menit. Ukuran data lab sangat kecil; waktu di sistem asli akan bergantung pada ukuran database K3. *(No. 37)*
3. **Self-healing dan persistensi.** Pod pengganti siap dalam 3 detik tanpa downtime (2 replika); data PVC tetap utuh walaupun semua Pod dihapus. *(No. 38)*
4. **Keterbatasan monitoring.** (a) Interval scrape 30 detik membuat gangguan yang pulih < 30 detik tidak selalu terlihat di grafik (TC-07); perubahan yang bertahan ≥ 1 menit terlihat jelas (TC-08 6 Des, Gambar 5.3); (b) `/health` tidak mendeteksi kehilangan data (TC-14); (c) metrik disk M-03 dan PVC M-15 kosong di lab. *(No. 33)*
5. **Keamanan.** Temuan tertinggi: image dengan 3 CVE CRITICAL, container berjalan sebagai root, dan audit log API server nonaktif. Belum ada yang diperbaiki karena menunggu image dan manifest asli dari K3/K5 dan konfigurasi cluster K4. *(No. 36)*
6. **Reprodusibilitas.** Uji idempotency menemukan bahwa versi chart yang tidak dikunci membuat instalasi ulang menjadi upgrade diam-diam; setelah versi dikunci, instalasi ulang terbukti idempotent. *(No. 34)*
7. **Keterbatasan lab.** Kedua replika aplikasi dummy berada di satu node (`local-path`), swap aktif di node kind, dan alert `NodeClockNotSynchronising` muncul karena jam container kind. *(No. 33)*
8. **Integrasi antarkelompok.** Pemeriksaan file K1–K5 menunjukkan bahwa masalah terbesar bukan pada komponen tiap kelompok, melainkan pada ketidakseragaman antarkelompok: dua cluster berbeda, nama host `dc-*` vs `vdc-*`, identitas aplikasi K3 vs K5, dan dua stack monitoring. K6 menangani ini dengan profil konfigurasi terpusat sehingga perubahan nilai cukup di satu file. *(No. 33)*
9. **Ketersediaan aplikasi di sistem asli.** Aplikasi berjalan 2 replika, tetapi karena data SQLite berada di PV hostPath `dc-worker1`, kedua Pod selalu di node itu. Matinya `dc-worker1` akan menghentikan aplikasi sepenuhnya dan akan terdeteksi alert `AppEndpointDown`; ini batas rancangan aplikasi, bukan monitoring. *(No. 33)*
10. **Persistensi data monitoring (temuan TC-13, 6 Des).** Uji TC-13 pukul 22:52 menunjukkan Prometheus belum memakai penyimpanan persisten (`storageSpec` masih dikomentari), sehingga menghapus Pod Prometheus menghapus **seluruh** riwayat metrik, bukan hanya membuat celah selama gangguan (Gambar 5.8; sampel pertama setelah uji pukul 22:53:42). Perbaikan: `storageSpec` diaktifkan (PVC 3 Gi, lebih besar dari `retentionSize` 2 GB). Uji ulang pukul 23:44 membuktikan riwayat tetap utuh: sampel paling awal tetap ±23:38 walaupun Pod dibuat ulang pukul 23:44:41; yang tersisa hanya celah ±21 detik selama Prometheus mati (Gambar 5.8a). Di sistem terintegrasi PVC diikat ke PV statis hostPath `prometheus-pv` di `dc-control`; setelah perbaikan initContainer (Tabel 5.2), TC-13 tanggal 7 Desember membuktikan riwayat tetap utuh. *(No. 34)*
11. **Integrasi nyata (7 Des).** Seluruh konfigurasi K6 berjalan di 3 VM Vagrant yang dibangun dari file K1–K5 tanpa mengubah nilai profil: 15 metrik berisi data, dashboard menampilkan aplikasi K5, backup etcd dan SQLite berjalan di `dc-control`, dan enam skenario (TC-06, 07, 08, 12, 13, 14) berhasil. Integrasi juga menemukan tiga masalah yang tidak muncul di lab kind maupun pemeriksaan statis (runtime CRI, idempotency Ansible, izin folder Prometheus). Keterbatasan: cluster ini adalah tiruan cluster K4 di laptop No. 33 (arsitektur arm64, image aplikasi K3 sebagai pengganti image K5 yang hanya amd64), belum cluster milik K4 sendiri. *(No. 33)*

---

## BAB VI — PENUTUP (bagian Kelompok 6)

### 6.1 Kesimpulan

**Penanggung jawab:** No. 33 Muhammad Aziz Baihaqi — tiap butir diberi nomor anggota pemiliknya

**[Sesuaikan dengan hasil akhir]**
1. Stack monitoring berbasis Prometheus dan Grafana berhasil memantau node, cluster, dan aplikasi melalui 15 metrik dan 9 aturan alert. Kelemahan penempatan komponen yang ditemukan saat pengujian telah diperbaiki dan dibuktikan dengan uji ulang. *(No. 33, 34, 35)*
2. Audit keamanan tiga lapisan menghasilkan 9 temuan (3 tinggi, 4 sedang, 2 rendah) dengan rekomendasi untuk kelompok pemilik. *(No. 36)*
3. Mekanisme backup–restore berhasil memulihkan data uji dalam ±1 detik dengan data identik. *(No. 37)*
4. Runbook dan simulasi membuktikan gangguan dapat dideteksi dan dipulihkan secara terukur. *(No. 38)*
5. Seluruh pekerjaan K6 terbukti berjalan pada sistem gabungan 3 VM Vagrant yang dibangun dari konfigurasi K1–K5, bukan hanya di lab latihan. *(No. 33)*

### 6.2 Saran Pengembangan

**Penanggung jawab:** No. 33 Muhammad Aziz Baihaqi — tiap butir diberi nomor anggota pemiliknya

1. Monitoring di luar cluster (atau Prometheus kedua) agar kegagalan control plane juga terdeteksi. *(No. 33)*
2. Mengaktifkan Alertmanager dengan notifikasi ke Telegram/email. *(No. 34)*
3. Menerapkan PVC Prometheus (sudah terbukti di lab dan di sistem terintegrasi 3 VM) di cluster K4 milik kelas, lalu Prometheus high availability dan penyimpanan metrik jangka panjang (remote storage/backup TSDB). *(No. 34)*
4. Pemindaian image otomatis di proses build dan Pod Security Admission. *(No. 36)*
5. Backup offsite terenkripsi (misalnya Velero ke object storage) dan uji restore terjadwal. *(No. 37)*
6. Akses dashboard melalui Ingress dengan TLS. *(No. 35)*

---

## LAMPIRAN — Kontribusi Anggota Kelompok 6

**Penanggung jawab:** semua anggota — masing-masing cek barisnya sendiri

| No | Nama | Kontribusi teknis | File di repository | Bukti |
|---|---|---|---|---|
| 33 | Muhammad Aziz Baihaqi | Rancangan arsitektur monitoring, 15 metrik + PromQL, 9 aturan alert, diagram, verifikasi metrik, dokumentasi INC-001/002, integrasi sistem gabungan K1–K6 (3 VM Vagrant) | `documentation/monitoring-architecture.md`, `documentation/diagrams/*`, `monitoring/check-metrics.sh`, `integrasi-sistem/*` | `metrics-check-*.txt`, `33_*.png`, `integrasi/int_*.png` |
| 34 | Jenifer Magdalena | Konfigurasi dan instalasi Prometheus, alert, probe | `monitoring/prometheus/*` | `34_*.txt`, `34_*.png` |
| 35 | Abdul Aziz | Dashboard Grafana sebagai kode, akun viewer | `monitoring/grafana/*` | `35_*.txt`, `35_*.png` |
| 36 | Alya Shabrina | Audit keamanan VM, container, Kubernetes | `security/*` | `security/results/*`, `36_*.png` |
| 37 | M. Fatih Alfanani | Skrip dan prosedur backup–restore | `backup-recovery/backup.sh`, `restore.sh`, `recovery-procedure.md` | `37_*`, `TC-14_*` |
| 38 | Anwar Fauzi | Runbook incident response, simulasi gangguan | `backup-recovery/incident-response.md`, `testing/simulate.sh`, `testing/incidents/*` | `TC-xx_*`, `INC-*.md` |

> Sesuaikan kolom kontribusi dengan pekerjaan yang benar-benar dilakukan setiap anggota dan rujuk commit Git masing-masing.
