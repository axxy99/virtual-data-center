# Rencana dan Laporan Audit Keamanan

| | |
|---|---|
| **Penanggung jawab** | No. 36 — Alya Shabrina |
| **Kelompok** | 6 — Monitoring, Security & Data Center Operations |
| **Versi** | v0.2 (hasil audit lab) — 28 November 2026 |
| **Status** | Audit lab selesai. Ulangi di sistem asli setelah integrasi. |

---

## 1. Tujuan

Menilai kondisi keamanan Virtual Data Center pada tiga lapisan (VM, container, Kubernetes), menemukan kelemahan konfigurasi, memberi tingkat risiko, dan menyerahkan rekomendasi perbaikan kepada kelompok pemilik komponen.

## 2. Ruang lingkup

| Lapisan | Objek audit | Pemilik komponen |
|---|---|---|
| VM / OS | `dc-control`, `dc-worker1`, `dc-worker2` | K1, K2 |
| Container | Image aplikasi `customer-app`, Dockerfile | K3 |
| Kubernetes — cluster | Control plane, kubelet, RBAC | K4 |
| Kubernetes — workload | Deployment, Service, Ingress, ConfigMap, Secret | K5 |
| Monitoring | Prometheus, Grafana | K6 |
| Repository | Repository Git bersama | Semua |

## 3. Metodologi dan tools

| Tool | Lapisan | Perintah | Acuan |
|---|---|---|---|
| Lynis | VM / OS | `sudo lynis audit system` | Hardening index Lynis |
| Pemeriksaan manual | VM / OS | `ss -tulpn`, `sudo ufw status verbose`, `sshd -T` | Checklist §4.1 |
| Trivy (image) | Container | `trivy image --severity HIGH,CRITICAL <registry>/customer-app:<tag>` | Basis data CVE |
| Trivy (konfigurasi) | Dockerfile & manifest | `trivy config application/` dan `trivy config kubernetes/` | Aturan misconfiguration Trivy |
| kube-bench | Kubernetes | Dijalankan sebagai Job di control plane dan worker (manifest resmi kube-bench) | CIS Kubernetes Benchmark |
| kubectl | Kubernetes | `kubectl auth can-i --list`, `kubectl get clusterrolebindings` | Checklist §4.3 |
| Pemeriksaan Git | Repository | `git log -p` / pencarian kata `password`, `token`, `secret` | Checklist §4.4 |

### Penilaian tingkat risiko

| Tingkat | Kriteria | Batas waktu perbaikan (praktikum) |
|---|---|---|
| **Kritis** | Dapat langsung dieksploitasi dan berdampak ke seluruh sistem (misalnya kredensial bocor, akses root tanpa autentikasi) | Sebelum demonstrasi berikutnya |
| **Tinggi** | Membuka akses tidak sah atau CVE HIGH/CRITICAL yang ada perbaikannya | Minggu berjalan |
| **Sedang** | Praktik buruk yang menambah risiko (container root, tanpa resource limit) | Sebelum laporan akhir |
| **Rendah** | Rekomendasi hardening tambahan | Dicatat sebagai saran |

## 4. Checklist audit

Kolom **Hasil** diisi: ✅ Sesuai / ❌ Tidak sesuai / ➖ Tidak berlaku.

### 4.1 VM / OS (K1, K2)

| ID | Pemeriksaan | Cara memeriksa | Hasil | Catatan |
|---|---|---|---|---|
| V-01 | Login SSH root dinonaktifkan | `sudo sshd -T \| grep permitrootlogin` → `no` | ➖ | Lab: node kind tidak memakai SSH. Periksa ulang di VM Vagrant asli. |
| V-02 | Autentikasi SSH memakai key, bukan password | `sudo sshd -T \| grep passwordauthentication` → `no` | ➖ | Sama dengan V-01. |
| V-03 | Firewall aktif | `sudo ufw status` → `active` | ❌ | Tidak ada ufw/firewalld di node lab. Di sistem asli: verifikasi role security K2. |
| V-04 | Port control plane hanya yang diperlukan: 22, 6443, 2379–2380, 10250, 10257, 10259 + port CNI | `ss -tulpn` dan aturan firewall | ✅ | Control plane: 6443, 10250, 10256, 9100 di semua interface; etcd 2379/2380 di IP node; controller-manager/scheduler/etcd-metrics hanya 127.0.0.1. |
| V-05 | Port worker hanya yang diperlukan: 22, 10250, 10256, 30000–32767 + port CNI | `ss -tulpn` dan aturan firewall | ✅ | Worker: 10250, 10256, 9100 terbuka; selebihnya hanya 127.0.0.1. |
| V-06 | Port CNI sesuai (Calico: TCP 179, UDP 4789; Flannel: UDP 8472) | Konfirmasi CNI dengan K4 | ➖ | Lab memakai CNI kindnet. Konfirmasi CNI sistem asli dengan K4. |
| V-07 | User non-root dengan sudo untuk administrasi | `getent group sudo` | ✅ | Grup sudo tanpa anggota (node kind berjalan sebagai root container). |
| V-08 | Paket sistem diperbarui | `apt list --upgradable` | ✅ | 0 paket perlu diperbarui. |
| V-09 | Swap nonaktif (syarat kubelet) | `swapon --show` kosong | ❌ | Swap 1 GiB aktif (`/var/lib/swap`) — bawaan lingkungan kind; di VM asli swap wajib nonaktif. |
| V-10 | Skor hardening Lynis dicatat | `lynis audit system` | ✅ | Lynis hardening index 65/100 (244 tes, 1 warning, 38 saran) di kedua node. |

### 4.2 Container (K3)

| ID | Pemeriksaan | Cara memeriksa | Hasil | Catatan |
|---|---|---|---|---|
| C-01 | Tidak ada CVE CRITICAL yang sudah ada perbaikannya | `trivy image --severity CRITICAL --ignore-unfixed` | ❌ | `nginx:1.27-alpine`: 77 kerentanan (HIGH 74, CRITICAL 3) yang semuanya sudah ada versi perbaikannya. `busybox:1.36` tidak dapat dipindai (tanpa basis data paket). |
| C-02 | Base image kecil dan resmi (alpine/slim/distroless) | Baca `FROM` di Dockerfile | ✅ | Base image alpine/busybox kecil dan resmi. |
| C-03 | Container berjalan sebagai user non-root (`USER`) | Dockerfile / `docker inspect` | ❌ | Proses container berjalan sebagai `uid=0(root)`. |
| C-04 | Tag image spesifik, bukan `latest` | Dockerfile, manifest K5 | ✅ | Tag spesifik dipakai (`nginx:1.27-alpine`, `busybox:1.36`). |
| C-05 | Tidak ada kredensial di dalam image / Dockerfile | `trivy image --scanners secret` | ✅ | Tidak ada secret ditemukan di image. |
| C-06 | Ada `.dockerignore` (tidak menyalin `.git`, `.env`) | Cek repository | ➖ | Aplikasi dummy tidak dibangun dari Dockerfile. Periksa repository K3. |
| C-07 | Registry image hanya dapat diakses dari jaringan privat | Konfigurasi registry K3 | ➖ | Registry belum ada di lab. Konfirmasi dengan K3. |

### 4.3 Kubernetes (K4, K5)

| ID | Pemeriksaan | Cara memeriksa | Hasil | Catatan |
|---|---|---|---|---|
| K-01 | Hasil kube-bench control plane: jumlah PASS/FAIL/WARN dicatat | Log Job kube-bench | ⚠️ | Control plane: PASS 46, FAIL 10, WARN 50 (master 39/10/11, etcd 7/0/0, controlplane 0/0/5, policies 0/0/34). |
| K-02 | Hasil kube-bench worker dicatat | Log Job kube-bench | ⚠️ | Worker: PASS 17, FAIL 2, WARN 6. |
| K-03 | Akses anonim ke kubelet dinonaktifkan | kube-bench bagian 4.2 | ✅ | Tidak termasuk daftar FAIL kube-bench bagian 4.2. |
| K-04 | Tidak ada ClusterRoleBinding `cluster-admin` yang tidak perlu | `kubectl get clusterrolebindings -o wide` | ✅ | Hanya binding bawaan (`cluster-admin` → system:masters, `kubeadm:cluster-admins`). |
| K-05 | Pod aplikasi memiliki `resources.requests` dan `limits` | `kubectl get deploy customer-app -o yaml` | ✅ | Container `web` punya limit memori 64 Mi. Init container tanpa request/limit (Trivy KSV-0015/16/18). |
| K-06 | Pod memiliki `securityContext` (`runAsNonRoot`, `allowPrivilegeEscalation: false`) | Manifest K5 | ❌ | `runAsNonRoot` dan `allowPrivilegeEscalation` tidak diset; container root (Trivy KSV-0118 HIGH). |
| K-07 | Data rahasia memakai Secret, bukan ConfigMap | Manifest K5 | ➖ | Belum ada Secret di namespace aplikasi lab. Periksa manifest K5. |
| K-08 | Secret tidak di-commit dalam bentuk nilai asli ke Git (base64 **bukan** enkripsi) | Cek `kubernetes/secret.yaml` | ✅ | Tidak ada Secret di repository (lihat R-01). |
| K-09 | Aplikasi memiliki liveness/readiness probe | Manifest K5 | ✅ | Liveness dan readiness `/health` terpasang. |
| K-10 | NetworkPolicy membatasi akses ke database (jika ada) | `kubectl get networkpolicy -A` | ❌ | Tidak ada NetworkPolicy di seluruh cluster. |
| K-11 | Service yang dibuka ke luar (NodePort/Ingress) hanya yang diperlukan | `kubectl get svc -A` | ⚠️ | NodePort terbuka: 30080 (aplikasi), 30300 (Grafana), 30900 dan 31788 (Prometheus + reloader). Semuanya disengaja untuk lab; batasi di sistem asli. |

### 4.4 Monitoring dan repository (K6, semua)

| ID | Pemeriksaan | Cara memeriksa | Hasil | Catatan |
|---|---|---|---|---|
| M-01 | Password Grafana bukan bawaan | Login dengan `admin/admin` gagal | ✅ | Login `admin/admin` ditolak (HTTP 401). |
| M-02 | Akun viewer tersedia untuk pihak luar kelompok | Grafana → Users | ✅ | Awalnya ❌ (viewer hilang setelah Pod Grafana dibuat ulang). Setelah perbaikan F-07: `admin` dan `viewer` tetap ada setelah Pod dihapus. |
| M-03 | Prometheus hanya dapat diakses dari jaringan privat | Uji akses dari luar `192.168.56.0/24` | ⚠️ | Lab: hanya dapat diakses dari localhost Mac. Di sistem asli uji dari luar 192.168.56.0/24. |
| R-01 | Tidak ada password, token, atau private key di repository | Pencarian di riwayat Git | ✅ | Tidak ada kandidat kredensial di file kerja. |
| R-02 | `.gitignore` mengecualikan file sensitif (`.env`, `*.pem`, `.vagrant/`) | Cek `.gitignore` | ✅ | `.gitignore` memuat backups/, .vagrant/, .env, *.pem, password Grafana, backup.env. |

## 5. Hasil audit

**Tanggal audit:** 28 November 2026  **Auditor:** Alya Shabrina (No. 36)  **Lingkungan:** lab kind `kind-latihan-k6` (Kubernetes v1.37.0)
**Bukti:** `security/results/20261128-135958/`

> Audit ini dilakukan di **lab latihan**. Butir bertanda ➖ dan temuan VM wajib diulang di sistem asli (3 VM Vagrant) setelah Kelompok 1, 2, 4, dan 5 selesai.

### 5.1 Ringkasan

| Tingkat | Jumlah temuan | Sudah diperbaiki |
|---|---|---|
| Kritis | 0 | — |
| Tinggi | 3 (F-01, F-02, F-03) | 0 |
| Sedang | 4 (F-04 s.d. F-07) | 1 (F-07) |
| Rendah | 2 (F-08, F-09) | 0 |

| Ringkasan tool | Hasil |
|---|---|
| Lynis hardening index (control plane / worker) | 65 / 65 (244 tes; 1 warning; 38 saran) |
| Trivy image `nginx:1.27-alpine` (CRITICAL / HIGH) | 3 / 74 — total 77, semua *fixed* di versi baru |
| Trivy image `busybox:1.36` | Tidak dapat dipindai (tanpa basis data paket OS) |
| Trivy config manifest lab | 30 kegagalan dari 129 tes (HIGH 5, MEDIUM 7, LOW 18) |
| Trivy config manifest monitoring | 0 kegagalan |
| kube-bench control plane (PASS / FAIL / WARN) | 46 / 10 / 50 |
| kube-bench worker (PASS / FAIL / WARN) | 17 / 2 / 6 |
| Login Grafana `admin/admin` | Ditolak (HTTP 401) |
| Kredensial di repository | Tidak ditemukan |

### 5.2 Daftar temuan

| ID temuan | ID checklist | Deskripsi | Tingkat | Bukti | Rekomendasi | Pemilik | Status |
|---|---|---|---|---|---|---|---|
| F-01 | C-01 | Image `nginx:1.27-alpine` memiliki 3 CVE CRITICAL (CVE-2026-111497 brotli-libs; CVE-2026-31789 libcrypto3 & libssl3) dan 74 HIGH; semuanya sudah ada versi perbaikan | Tinggi | `trivy-image-nginx_1.27-alpine.txt` | Pakai tag nginx/alpine terbaru dan pindai ulang setiap build | K3 (image asli) | Terbuka |
| F-02 | C-03, K-06 | Container aplikasi berjalan sebagai root; `runAsNonRoot`, `allowPrivilegeEscalation: false`, `readOnlyRootFilesystem`, dan `capabilities.drop: [ALL]` tidak diset (Trivy KSV-0118, KSV-0014 HIGH) | Tinggi | `kubernetes-checks.txt` (`uid=0(root)`), `trivy-config-lab.txt` | Tambah `USER` non-root di Dockerfile dan `securityContext` di Deployment; gunakan image nginx-unprivileged (port 8080) | K3, K5 | Terbuka |
| F-03 | K-01 | kube-bench: audit log API server tidak aktif (1.2.16–1.2.19) — aksi terhadap cluster tidak tercatat | Tinggi | `kube-bench-master.txt` | Aktifkan `--audit-log-path`, `--audit-log-maxage=30`, `--audit-log-maxbackup=10`, `--audit-log-maxsize=100` di kube-apiserver | K4 | Terbuka |
| F-04 | K-01 | kube-bench: `--profiling` aktif di API server, controller-manager, scheduler (1.2.15, 1.3.2, 1.4.1); `--kubelet-certificate-authority` tidak diset (1.2.5); 1.1.12 kepemilikan direktori etcd; 1.2.30 *token expiration* | Sedang | `kube-bench-master.txt` | Set `--profiling=false`; atur sertifikat CA kubelet; sesuaikan kepemilikan `/var/lib/etcd` | K4 | Terbuka |
| F-05 | K-02 | kube-bench worker: izin file layanan kubelet dan `config.yaml` lebih longgar dari 600 (4.1.1, 4.1.9) | Sedang | `kube-bench-node.txt` | `chmod 600` pada file tersebut melalui role Ansible | K2, K4 | Terbuka |
| F-06 | K-10 | Tidak ada NetworkPolicy; semua Pod dapat saling berkomunikasi | Sedang | `kubernetes-checks.txt` | NetworkPolicy *default-deny* per namespace + izin eksplisit (aplikasi ↔ database, monitoring → target) | K5 | Terbuka |
| F-07 | M-02 | Akun Grafana selain admin hilang ketika Pod Grafana dibuat ulang (tanpa penyimpanan persisten) | Sedang | `monitoring-checks.txt`, INC TC-13 | Aktifkan `grafana.persistence` atau buat akun lewat provisioning/skrip setelah restart | K6 (No. 35) | **Selesai** (30 Nov 2026) — persistence 1 Gi; akun viewer tetap ada setelah Pod Grafana dihapus (`35_uji-dashboard-sebagai-kode-20261130-144807.txt`) |
| F-08 | V-09 | Swap aktif di node lab | Rendah (khusus lab) | `vm-latihan-k6-*.txt` | Pastikan swap nonaktif di VM asli (syarat kubelet) | K1, K2 | Terbuka (periksa di VM asli) |
| F-09 | K-11 | Grafana dan Prometheus terbuka lewat NodePort; Prometheus tanpa autentikasi | Rendah | `kubernetes-checks.txt` | Batasi akses ke jaringan privat (firewall) atau gunakan Ingress + autentikasi | K6, K2 | Terbuka |

### 5.3 Catatan tambahan

- Alert bawaan `NodeClockNotSynchronising` aktif di ketiga node lab (jam container kind tidak disinkronkan NTP) dan `PrometheusNotConnectedToAlertmanagers` aktif karena Alertmanager sengaja dimatikan. Keduanya bukan temuan keamanan, tetapi perlu dijelaskan saat demonstrasi.
- Banyak WARN kube-bench pada bagian *policies* (34) bersifat manual (RBAC, Pod Security, Secret management) dan menjadi masukan pengembangan, bukan kegagalan otomatis.

### 5.4 Contoh penulisan temuan

> **F-xx — Container aplikasi berjalan sebagai root**
> *Tingkat:* Sedang. *Checklist:* C-03, K-06. *Pemilik:* K3, K5.
> *Bukti:* `kubectl exec <pod> -- id` menghasilkan `uid=0(root)`.
> *Risiko:* jika aplikasi berhasil diretas, penyerang memiliki hak root di dalam container sehingga peluang keluar ke node lebih besar.
> *Rekomendasi:* tambahkan `USER` non-root di Dockerfile dan `securityContext.runAsNonRoot: true` di Deployment.

## 6. Rekomendasi umum

Diisi dari temuan. Rekomendasi awal yang hampir selalu relevan untuk lingkungan praktikum:

1. Gunakan SSH key dan nonaktifkan login root.
2. Aktifkan firewall dan buka hanya port yang dibutuhkan Kubernetes.
3. Jalankan container sebagai non-root dan tetapkan resource limit.
4. Jangan menyimpan nilai Secret asli di Git; simpan file contoh (`secret.example.yaml`).
5. Pindai image dengan Trivy setiap kali image baru dibuat (bisa ditambahkan ke proses build K3).

## 7. Tindak lanjut

Setiap temuan diserahkan ke kelompok pemilik. Setelah diperbaiki, auditor memeriksa ulang dan mengubah status menjadi **Selesai** disertai bukti sesudah perbaikan.
