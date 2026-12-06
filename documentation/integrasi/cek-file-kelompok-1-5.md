# Hasil Pemeriksaan File Serah Terima Kelompok 1–5

| | |
|---|---|
| **Pemeriksa** | Kelompok 6 (koordinator: No. 33 Muhammad Aziz Baihaqi) |
| **Tanggal** | 30 November 2026 |
| **Sumber** | Folder `file kel 1-5/` |
| **Cakupan** | Kelengkapan luaran wajib (Bagian J & E soal) dan kecocokan antarkelompok. Pemeriksaan **statis**: seluruh file teks/YAML/skrip, **seluruh screenshot** (K1 47 gambar, K3 18 gambar, K4 6 gambar), docx, dan PDF dibaca; belum menjalankan apa pun di cluster asli. |

Keterangan: ✅ ada · ⚠️ ada tetapi bermasalah/tidak lengkap · ❌ tidak ditemukan · ⏳ belum diserahkan

---

## 1. Ringkasan

| Kelompok | Folder | Status | Masalah utama |
|---|---|---|---|
| K1 Infrastruktur | `Kelompok1-ControlPlane/` | ✅ cukup lengkap | Hostname `dc-*` berbeda dengan K2/K3 (`vdc-*`); RAM semua VM 2 GB; pengukuran Rafi dari lingkungan Mac yang berbeda; bukti "buat ulang VM" belum membuktikan pembuatan dari nol |
| K2 Ansible | `Virtual-Data-Center-KEL2/` | ⚠️ | Folder `automation/ansible/` utama **kosong**; isi ada di `infrastructure/vagrant/handover/`; tanpa bukti individu & laporan idempotency; playbook Kubernetes tidak idempoten |
| K3 Docker | `Containerization-Application-Deployment-Kelompok-3/` | ✅ paling lengkap | Sudah menjalankan cluster VM sendiri (`vdc-*`, v1.37.3, Mac arm64) — **berbeda dengan cluster K4**; tag image tidak konsisten; `pv.yaml` di repo kini menunjuk `minikube`; laporan PDF tertinggal |
| K4 Cluster | `Kubernetes-Kelompok4/`, `Praktikum Kelompok 4 Kubernetes/` | ⚠️ | Cluster nyata berjalan, tetapi **screenshot menunjukkan `dc-control` NotReady**; file konfigurasi cluster & manifest storage tidak ada; `.vagrant/` berisi private key |
| K5 Deployment | `dari-kelompok-lain/K5-deployment/handover-ke-kelompok6.md` (1 Des) | ⚠️ | Aplikasi **sudah berjalan di cluster K4** (`/health` ok); tetapi identitas berbeda dari K3 (namespace `default`, Service `nusantara-customer-service:30080`, container `customer-app`, image `zakiafwanda:v1.0.0`), **2 replika di SQLite**; manifest & bukti belum ikut diserahkan |

## 2. Fakta sistem asli (dari dokumen K4 — paling mutakhir, 30 Nov 2026)

| Item | Nilai |
|---|---|
| Node | `dc-control` 192.168.56.10 · `dc-worker1` .11 · `dc-worker2` .12 — dokumen: semua Ready; **screenshot: `dc-control` NotReady** |
| containerd | 2.2.1 (control, worker1), 2.4.2 (worker2) |
| Kubernetes | v1.34.13 (kubeadm), Ubuntu 22.04.5 |
| CNI | Flannel, interface `enp0s8`, Pod CIDR 10.244.0.0/16 |
| RAM | control 3 GB; worker 2 GB menurut Vagrantfile (rencana desain 2,5 GB) |
| Host | Laptop Windows (Intel Core Ultra 5, ±15,6 GB RAM) |
| Storage | PV/PVC statis (hostPath) — **tidak ada StorageClass dinamis** |

**Catatan:** ternyata ada **dua cluster berbeda** di bahan serah terima. Selain cluster K4 di atas, screenshot K3 (`documentation/bukti/01–11`, 30 Nov) menunjukkan cluster kedua di MacBook anggota K3:

| Item | Cluster K4 (Windows) | Cluster K3 (MacBook) |
|---|---|---|
| Hostname | `dc-control/worker1/worker2` | `vdc-control/worker1/worker2` |
| IP | 192.168.56.10–12 | 192.168.56.10–12 (sama) |
| OS / arsitektur | Ubuntu 22.04.5, x86_64 | Ubuntu 24.04.3, **arm64** |
| Kubernetes | v1.34.13 | **v1.37.3** |
| containerd | 2.2.1 / 2.4.2 | 2.4.2 (seragam) |
| Dibangun dengan | Manual per node (tanpa Ansible K2) | Ansible K2 yang dimodifikasi K3 (ok=14, changed=0 → idempoten pada run itu) |
| Aplikasi | Belum ada (hanya `nginx-test`) | `nusantara-customer` Running, PV Bound, persistensi lulus |
| Firewall | Tidak didokumentasikan | UFW aktif, **default deny incoming** |

Lihat §4.7 — kelas perlu menetapkan cluster mana yang menjadi sistem resmi untuk demo.

## 3. Pemeriksaan per kelompok

### Kelompok 1 — Infrastructure & Virtualization
| Luaran | Status | Catatan |
|---|---|---|
| Vagrantfile 3 VM | ✅ | `ubuntu/jammy64`, `dc-control/worker1/worker2`, 192.168.56.10–12, 2 vCPU, **2 GB RAM semua** |
| Diagram arsitektur, tabel spesifikasi (Ghufron) | ✅ | Diagram jelas (host Windows 11, 16 GB, 3 × 2 vCPU/2 GB/40 GB) |
| Laporan Ghufron (docx) | ⚠️ | Isi BAB I–V baik dan sesuai screenshot, tetapi masih ada placeholder `[Isi Program Studi]`, `[Isi Fakultas]`, `[Isi Nama Universitas]`, dan `[Tempatkan diagram ... di sini]` (docx tidak berisi gambar sama sekali) |
| VM & SSH (Annisa, Ahdan, Hendra) | ✅ | `vagrant status`, hostname, `ip addr`, `nproc`, `free -h`, ping — semua cocok dengan Vagrantfile |
| Konfigurasi jaringan & hasil uji (Ghufron) | ✅ | Ping 5 arah, 0% loss; disk 40 960 MB via `VBoxManage showmediuminfo` |
| Shared folder (Ade) | ⚠️ | `/vagrant` terbaca di ketiga VM. Catatan: log Kayla menunjukkan **Guest Additions 6.0.0 vs VirtualBox 7.0** (peringatan shared folder); satu screenshot Ade memperlihatkan jendela ChatGPT dan nama akun pribadi — sebaiknya di-crop |
| Pengukuran resource (Rafi) | ⚠️ | 7 screenshot **dari MacBook (aarch64) memakai `Vagrantfile.mac`**: disk 64 GB (root LVM 30 GB), swap 3,7 GiB — berbeda dari lingkungan Windows anggota lain (x86_64, 40 GB, tanpa swap). `Vagrantfile.mac` dan `hasil-resource.txt` tidak ikut diserahkan; tidak ada analisis tertulis |
| Uji hentikan/hapus/buat ulang VM (Kayla) | ⚠️ | `halt` → poweroff ✅, `destroy` → not created ✅. Namun dua screenshot "buat ulang" menampilkan `Machine already provisioned` dan uptime lama → itu **restart VM lama**, bukan VM yang dibuat ulang dari nol (seharusnya muncul `Importing base box`). Dokumen checklist tertulis tidak ada |
| Bukti individu 7 anggota | ✅ | Folder per anggota lengkap |
| Kerapian | ⚠️ | Folder `.vagrant/` (3 `private_key`) ikut tersalin; `Dokumentasi_Ghufron/` duplikat; `Vagrantfile_backup`, `hosts-worker2-backup` |

### Kelompok 2 — Automation & Configuration Management
| Luaran | Status | Catatan |
|---|---|---|
| Inventory | ⚠️ | Hanya di `infrastructure/vagrant/handover/automation/ansible/`; folder utama kosong |
| Playbook & roles | ⚠️ | Sama — lokasi bersarang, tidak sesuai struktur repository |
| Vagrantfile | ⚠️ | Versi K2 sendiri: hostname **`vdc-*`**, control 3 GB — berbeda dengan K1 dan cluster nyata (`dc-*`) |
| Laporan uji idempotency (Ovta) | ❌ | Tidak ditemukan |
| Bukti individu 7 anggota | ❌ | Tidak ditemukan |
| Variabel | ⚠️ | `group_vars/` dan `host_vars/` kosong; nilai (versi, IP, port) ditulis langsung di playbook |
| Playbook Kubernetes | ⚠️ | Versi v1.30 (cluster K4 v1.34.13, cluster K3 v1.37.3); config containerd ditulis ulang + restart **setiap run** → tidak idempoten; manifest Flannel diambil dari `latest`; repo Docker dikunci `arch=amd64` (gagal di Mac arm64 — K3 harus memodifikasinya) |
| Security | ⚠️ | Hanya UFW; belum ada hardening SSH |
| Monitoring | ⚠️ | node_exporter sebagai container Docker `--net host` di :9100 + Prometheus/Grafana sendiri (NodePort 30090/30030) — tumpang tindih dengan tugas K6 (lihat §4.3) |
| Kerapian | ⚠️ | `.vagrant/` berisi 3 `private_key` |

### Kelompok 3 — Containerization & Application
| Luaran | Status | Catatan |
|---|---|---|
| Source code aplikasi | ✅ | Flask + SQLite; `/`, `POST /customers`, `/api/customers`, `/health` |
| Dockerfile | ⚠️ | Valid, tetapi berjalan sebagai **root** (tanpa `USER`) — sama dengan temuan audit F-02 |
| Image & versi | ⚠️ | Dokumen: `docker.io/zakiafwanda/nusantara-customer:v1.0.0`; Deployment: `docker.io/lenitriagstn/nusantara-customer:v1.0.2` — **harus disepakati satu** |
| Volume & registry | ✅ | Docker Hub; PV/PVC hostPath, StorageClass `vdc-local-storage` |
| Handover K5 & K6 | ✅ | `documentation/handover/`, `deployment-guide.md`, `troubleshooting.md` |
| Bukti Docker (`evidence/kelompok3/`) | ✅ | UI aplikasi (data disamarkan), container healthy, uji persistensi Compose (down/up → data tetap) |
| Bukti cluster VM (`documentation/bukti/01–11`) | ✅ | Ansible ping & provisioning (ok=14, changed=0), UFW, 3 node Ready, Flannel, Pod+Service NodePort 30088, PV/PVC Bound, **Pod dihapus → data tetap**, node_exporter v1.8.2, `/health` = `v1.0.2`. Ini integrasi Vagrant→Ansible→K8s→aplikasi yang paling lengkap di antara semua kelompok |
| Bukti jaringan Docker (Fauzan) | ⚠️ | `hasil container.png` juga menampilkan container proyek lain (`labvisit-db/web/nginx/redis`) — sebaiknya diulang/di-crop |
| `pv.yaml` di repo | ⚠️ | `nodeAffinity` = **`minikube`**, padahal bukti cluster VM menunjukkan Pod di `vdc-worker1` dan Ansible default `app_storage_node: vdc-worker1`. File diubah setelah uji VM → versi di repo **tidak cocok dengan bukti** dan akan Pending di cluster VM. Monitoring K3 (`grafana-`/`prometheus-deployment.yaml`) juga `nodeSelector: minikube` |
| Laporan Akhir K3 (PDF, 10 hlm, 24 Nov) | ⚠️ | Rapi dan jujur, tetapi **tertinggal**: menyebut image `v1.0.0` dan "deployment Kubernetes menunggu K5", sedangkan repo per 30 Nov sudah memakai `v1.0.2` dan sudah berjalan di cluster VM. Tabel struktur berkas menyebut screenshot di `documentation/bukti/`, padahal gambar yang dirujuk ada di `evidence/kelompok3/` |
| Kerapian | ⚠️ | `__pycache__/`, ZIP asli, file `.backup` playbook K2, `.vagrant/` (3 `private_key`) ikut tersalin |

### Kelompok 4 — Kubernetes Cluster Engineering
Dua folder diperiksa: `Kubernetes-Kelompok4/` (handover final, validasi handover K1–K2, 4 screenshot, ZIP berisi file yang sama) dan `Praktikum Kelompok 4 Kubernetes/` (Vagrantfile per anggota, dokumen desain Zaskia).

| Luaran | Status | Catatan |
|---|---|---|
| Diagram & desain cluster (Zaskia) | ✅ | `diagrams/`, `planning/cluster-design.txt`, `documentation/` (analisis arsitektur, alur komunikasi, spesifikasi node) — lengkap dan rapi |
| Control plane (Nazwa) | ⚠️ | Vagrantfile `dc-control` 3 GB; **perintah `kubeadm init` & konfigurasi tidak ada** |
| Worker 1 (Hasbi), Worker 2 (Cahya) | ⚠️ | Vagrantfile `dc-worker1`/`dc-worker2` **2 GB** (rencana desain 2,5 GB); perintah `kubeadm join` tidak ada |
| Jaringan Pod (Elisabeth) | ⚠️ | Flannel disebut di docx; manifest/konfigurasi dan bukti uji antar-Pod tidak ada sebagai file |
| PV/PVC (Nadine) | ⚠️ | Screenshot Bound + uji persistensi berhasil; **manifest YAML tidak ada**; PV tanpa StorageClass |
| Deployment & NodePort uji | ✅ | `nginx-test` 3 replika, NodePort 32042, akses dari Windows berhasil |
| Validasi handover K1–K2 | ✅ | Dokumen keputusan per file yang sangat baik (mana dipakai, mana tidak boleh dijalankan) |

**Temuan penting dari screenshot dan dokumen K4:**

1. **`dc-control` berstatus `NotReady`** pada screenshot `01-Bukti-Kubernetes-Nodes-Ready.png`, disertai error `TLS handshake timeout` ke API server — padahal dokumen handover menyatakan ketiga node Ready. Gejala ini umum terjadi ketika control plane kekurangan RAM/CPU. **Perlu dicek ulang K4 sebelum integrasi.**
2. **Versi containerd tidak seragam:** `dc-control` dan `dc-worker1` 2.2.1, `dc-worker2` 2.4.2 — tanda node disiapkan manual secara terpisah, bukan oleh otomatisasi yang sama.
3. **Cluster dibangun tanpa Ansible K2.** Dokumen validasi K4 menyatakan playbook K2 tidak dijalankan (versi Kubernetes K2 v1.30, cluster v1.34.13; hostname `vdc-*` vs `dc-*`). Akibatnya rantai Vagrant → Ansible → Kubernetes yang diminta soal belum tersambung.
4. **Setiap node adalah proyek Vagrant terpisah** (tiga folder, satu Vagrantfile per VM), bukan satu Vagrantfile K1 untuk tiga VM.
5. **Folder `.vagrant/` berisi `private_key` SSH** (2 file, mis. `Kubernetes-Hasbi-Worker1/.vagrant/machines/default/virtualbox/private_key`). Jangan dibagikan atau di-commit ke Git (lihat §4.8).
6. Workload uji K4 (`nginx-test`, `nginx-worker1`, `nadine-storage-test`) berjalan di namespace `default` — perlu dibersihkan atau dipisah sebelum aplikasi K5 masuk.

### Kelompok 5 — Application & Service Management
Diterima 1 Des 2026: **hanya** `handover-ke-kelompok6.md` (disalin ke `dari-kelompok-lain/K5-deployment/`). Manifest disebut "di repo Kelompok 5" tetapi belum diserahkan; kontak K5 belum diisi.

| Item | Status | Catatan |
|---|---|---|
| Deployment di cluster resmi | ✅ | Cluster K4 (`dc-control/worker1/worker2`), `/health` → `{"status":"ok"}` |
| Identitas workload untuk K6 | ✅ | Lengkap: namespace, Deployment, label, container, Service, port, PVC, image |
| Kejujuran batas metrik | ✅ | Menyatakan aplikasi tidak punya `/metrics` dan tidak mengklaimnya |
| Konsistensi dengan K3 | ⚠️ | Namespace `default` (K3: `nusantara`), Service `nusantara-customer-service` NodePort **30080** (K3: `nusantara-customer` 30088), container `customer-app` (K3: `nusantara-customer`), image `zakiafwanda/...:v1.0.0` (repo K3: `lenitriagstn/...:v1.0.2`) |
| Replika | ⚠️ | **2 replika** dengan SQLite + PV hostPath RWO di `dc-worker1` (lihat §4.4) |
| Namespace | ⚠️ | `default` dipakai bersama workload uji K4 (`nginx-test`, dll.) |
| Metrik persistensi yang disarankan | ❌ | `kubelet_volume_stats_*` **tidak tersedia untuk volume hostPath** (kubelet tidak menghitung statistik hostPath) — K6 memakai disk `dc-worker1` dari node-exporter sebagai gantinya |
| Contoh query `up{instance="dc-worker1"}` | ⚠️ | Label `instance` berisi `IP:port`, bukan hostname; K6 memakai `kube_node_status_condition` untuk node mati |
| Manifest & bukti (TC-07/08/10/12, screenshot) | ⏳ | Belum diserahkan |

## 4. Masalah lintas kelompok (harus diputuskan bersama)

### 4.1 Hostname tidak seragam — **prioritas tinggi**
| Kelompok | Hostname |
|---|---|
| K1, K4 (cluster nyata) | `dc-control`, `dc-worker1`, `dc-worker2` |
| K2 (Vagrantfile & inventory), K3 (Ansible, dokumen, cluster VM K3) | `vdc-control`, `vdc-worker1`, `vdc-worker2` |

Soal memberi contoh `dc-*` dan cluster K4 memakai `dc-*`. Namun cluster K3 (yang sudah menjalankan aplikasi) memakai `vdc-*`, dan nama ini tertanam di Ansible K3 (`preflight_cluster.yml`, `app_storage_node`, `fix-node-network.yml`). **Usulan:** putuskan bersamaan dengan §4.7; jika cluster resmi = K4, seragamkan ke `dc-*` dan K2/K3 cukup mengganti variabel/inventory.

### 4.2 PV aplikasi tidak akan terikat di cluster mana pun — **prioritas tinggi**
`kubernetes/nusantara-customer/pv.yaml` (K3) saat ini memakai `nodeAffinity` ke node **`minikube`**. Di cluster K3 node-nya `vdc-worker1`, di cluster K4 `dc-worker1` → Pod aplikasi akan `Pending` di keduanya. Perbaikan (K3/K5): isi dengan nama worker cluster resmi, idealnya dari variabel Ansible `app_storage_node` agar tidak lupa lagi.

### 4.3 Monitoring dobel di namespace yang sama
K2 dan K3 menyertakan Prometheus (NodePort 30090), Grafana (30030), kube-state-metrics, blackbox, dan node_exporter di VM, sementara K6 (sesuai pembagian tugas) memasang kube-prometheus-stack (Grafana 30300, Prometheus 30900) di namespace `monitoring` yang sama. Risiko:
- **Bentrok port 9100:** node_exporter K2 berjalan di VM, sedangkan node-exporter K6 (DaemonSet `hostNetwork`) juga memakai port 9100 → Pod K6 gagal berjalan.
- Dua Prometheus dan dua Grafana memboroskan RAM control plane yang hanya 3 GB.

**Usulan:** satu stack monitoring saja, yaitu milik K6 (tugas resmi K6 di soal); manifest monitoring K2/K3 disimpan sebagai referensi/bukti, tidak di-deploy. Jika node_exporter K2 tetap dipertahankan, K6 menonaktifkan DaemonSet node-exporter dan mengambil metrik dari node_exporter K2.

### 4.4 Replika aplikasi
Soal meminta **minimal dua replika** (K5), tetapi aplikasi K3 memakai SQLite di hostPath sehingga K3 mengunci 1 replika + `Recreate`.

**Pembaruan 1 Des:** K5 menjalankan **2 replika**. Akibatnya:
- Kedua Pod harus di `dc-worker1` (PV `nodeAffinity` + RWO), jadi 2 replika **tidak** melindungi dari matinya `dc-worker1` — aplikasi tetap mati total (TC-06 terhadap worker1).
- Dua Pod × 2 worker gunicorn menulis satu file SQLite. Penguncian file SQLite umumnya aman di satu node, tetapi rawan `database is locked` saat beban tulis bersamaan.
- Rolling update aman (Pod baru di node yang sama).

Perlu disepakati K3–K5 dan dicatat di laporan: tetap 2 replika dengan keterbatasan di atas (memenuhi syarat soal), atau 1 replika dengan alasan teknis.

### 4.5 Kapasitas RAM
K1 menetapkan 2 GB per VM; cluster nyata K4: control 3 GB, worker 2 GB. Screenshot K4 sudah menunjukkan control plane NotReady dengan *TLS handshake timeout* — tanda control plane kekurangan resource **bahkan sebelum monitoring dipasang**. Rancangan K6 v0.2 menempatkan monitoring di control plane (±0,9 GiB request, ±1,8 GiB limit), sehingga **di cluster nyata rancangan ini berisiko memperburuk kondisi control plane**.

Pilihan yang perlu diputuskan bersama K1/K4:
- **A.** Naikkan RAM `dc-control` ke 4 GB (host Windows ±15,6 GB masih cukup untuk 4 + 2 + 2 GB), lalu pakai rancangan v0.2; atau
- **B.** Tetap 3 GB: komponen monitoring kembali dijadwalkan di worker, tetapi kube-state-metrics dan blackbox dibuat 2 replika di worker berbeda (pod anti-affinity) dan alert penting dicek ulang dengan TC-06.

### 4.6 Storage
Tidak ada StorageClass dinamis. Konfigurasi K6 `grafana.persistence` membutuhkan PV statis di `dc-control` (perlu dibuat K6 bersama K4).

### 4.7 Dua cluster berbeda — **prioritas tinggi**
Cluster K4 (Windows, `dc-*`, v1.34.13, x86_64, belum ada aplikasi) dan cluster K3 (MacBook, `vdc-*`, v1.37.3, arm64, aplikasi sudah berjalan) adalah dua sistem terpisah. Demo akhir dan *Live Challenge* hanya bisa di satu cluster. Pertimbangan:
- **Cluster K4:** sesuai pembagian tugas (K4 = pembangun cluster) dan hostname soal; tetapi dibangun manual, `dc-control` pernah NotReady, belum ada aplikasi.
- **Cluster K3:** rantai Vagrant → Ansible → Kubernetes → aplikasi sudah terbukti; tetapi bukan hasil K4, hostname `vdc-*`, arm64 (image aplikasi harus tersedia untuk arm64 *dan* amd64 bila pindah).

**Usulan:** cluster resmi = K4 (hostname `dc-*`), lalu Ansible K2/K3 dijalankan ulang ke cluster itu sebagai bukti rantai otomatisasi.

**Pembaruan 1 Des:** K5 sudah men-deploy aplikasi di **cluster K4** — secara praktis cluster resmi = K4 (`dc-*`). Karena aplikasi v1.0.0 berjalan di cluster K4 (x86_64), image itu tersedia untuk amd64. Tinggal dikonfirmasi bersama kelas. Apa pun keputusannya, K6 menyesuaikan target monitoring setelahnya. Periksa juga bahwa image `nusantara-customer` multi-arsitektur (amd64 + arm64).

### 4.8 Private key SSH di semua kelompok
Ditemukan **11 file `private_key`** di folder `.vagrant/`: K1 ×3, K2 ×3, K3 ×3, K4 ×2. Kunci ini memberi akses SSH ke VM masing-masing. Jangan di-commit ke Git atau dibagikan; repo bersama wajib punya `.gitignore` berisi `.vagrant/` (repo K6 sudah).

### 4.9 Firewall UFW dan monitoring
Role keamanan K2 (dipakai K3) mengaktifkan UFW dengan **default deny incoming**. Port yang dibuka: 22, 6443, 10250, 8472/udp, 30088, 9100 (dari 192.168.56.0/24), **dan semua port dari 192.168.56.0/24**.

*Koreksi pemeriksaan awal:* karena aturan terakhir itu, laptop host (192.168.56.1) **tetap bisa** membuka Grafana 30300 dan Prometheus 30900. Yang berisiko terblokir adalah Prometheus (IP Pod 10.244.x.x) saat membaca node-exporter di node tempat Prometheus sendiri berjalan. K6 menyiapkan `security/ufw-monitoring.sh` (lihat `penyesuaian-sistem-asli.md` §3); sebaiknya aturan yang sama juga ditambahkan K2 ke role security.

## 5. Penyesuaian yang harus dilakukan Kelompok 6

Status per 1 Des 2026 (setelah handover K5) — rincian dan cara menjalankan: **`penyesuaian-sistem-asli.md`**. Semua nilai dikumpulkan di `config/sistem-asli.env`.

| No | Penyesuaian | Nilai dari serah terima | Pemilik K6 | Status |
|---|---|---|---|---|
| 1 | Target probe | `http://nusantara-customer-service.default.svc.cluster.local:8080/health` (K5) | 34 | ✅ `probe-nusantara-customer.yaml` |
| 2 | Label metrik & dashboard | namespace `default`, deployment `nusantara-customer` (K5) | 33, 35 | ✅ alert, dashboard, `check-metrics.sh` |
| 3 | Backup aplikasi | SQLite `/app/data/customers.db`, label `app=nusantara-customer`, container `customer-app` (K5) | 37 | ✅ mode `sqlite` (Online Backup API); ⏳ konfirmasi `DB_PATH` K5 |
| 4 | PV statis untuk Grafana di control plane | Tidak ada StorageClass dinamis | 34, 35 | ✅ `grafana-pv.sh` + `values-sistem-asli.yaml` |
| 5 | node-exporter vs node_exporter K2 | Lihat §4.3 | 33, 34 | ✅ sementara: K6 pindah ke port 9101 |
| 6 | Audit image asli | Trivy `zakiafwanda/nusantara-customer:v1.0.0` (K5); Dockerfile tanpa `USER` | 36 | ✅ siap (`IMAGES` di profil) |
| 7 | Audit VM asli | `audit-vm.sh` di `dc-control`, `dc-worker1`, `dc-worker2` | 36 | ⏳ dijalankan di cluster K4 |
| 8 | Simulasi | TC-06 dengan VM asli; TC-14 dengan data SQLite | 38 | ✅ TC-14 SQLite otomatis; ⏳ dijalankan di cluster asli |
| 9 | Aturan UFW | Lihat §4.9 | 34, 36 | ✅ `security/ufw-monitoring.sh` |
| 10 | Nama node | Ikuti keputusan §4.7 | 33, 34 | ✅ tidak perlu: node control plane dideteksi otomatis |

## 6. Pesan tindak lanjut ke kelompok lain

Versi siap tempel untuk WhatsApp: **`pesan-grup-kelas.md`**.

| Ke | Permintaan |
|---|---|
| K1 | Konfirmasi RAM final (usul control plane 4 GB); hapus `.vagrant/` dari folder serah terima; lengkapi placeholder di laporan Ghufron dan sisipkan diagram; ulangi uji "buat ulang VM" sampai terlihat `Importing base box`; serahkan `Vagrantfile.mac` + `hasil-resource.txt` (Rafi) atau ulangi pengukuran di lingkungan Windows; crop screenshot Ade yang memperlihatkan akun ChatGPT; jelaskan bahwa cluster nyata dibuat dari Vagrantfile per node K4 |
| K2 | Pindahkan inventory/playbook/roles ke `automation/ansible/`; isi `group_vars/`; buat playbook Kubernetes idempoten (containerd hanya di-restart bila config berubah, versi Flannel dipatok, repo Docker tidak dikunci amd64); serahkan laporan idempotency dan bukti individu; tambahkan NodePort 30300/30900 ke UFW; konfirmasi apakah node_exporter di VM tetap dipakai |
| K3 | Sepakati satu nama & tag image (dan pastikan multi-arsitektur); kembalikan `nodeAffinity` PV & `nodeSelector` monitoring dari `minikube` ke nama worker cluster resmi; perbarui Laporan Akhir PDF (v1.0.2, sudah diuji di cluster VM); ulangi screenshot jaringan Docker tanpa container proyek lain; pertimbangkan `USER` non-root; hapus `__pycache__/`, `.backup`, `.vagrant/` |
| K4 | Periksa ulang `dc-control` yang NotReady di screenshot bukti; serahkan perintah/konfigurasi kubeadm & join, manifest Flannel, dan manifest PV/PVC Nadine dalam bentuk file; jangan sertakan `.vagrant/` (berisi private key); seragamkan versi containerd |
| K5 | Serahkan file manifest (deployment, service, configmap, contoh secret, PV/PVC) dan bukti TC-07/08/10/12; isi kontak; konfirmasi nilai `DB_PATH` di ConfigMap; sepakati dengan K3 satu image & tag (K5 `zakiafwanda:v1.0.0` vs repo K3 `lenitriagstn:v1.0.2`); catat keterbatasan 2 replika di SQLite (§4.4); pertimbangkan namespace sendiri, bukan `default`; ganti saran `kubelet_volume_stats` (tidak ada untuk hostPath) |
| Semua | Tetapkan **satu cluster resmi** (§4.7) dan satu hostname; sepakati satu stack monitoring (usulan: milik K6); jangan sertakan `.vagrant/` di Git |
