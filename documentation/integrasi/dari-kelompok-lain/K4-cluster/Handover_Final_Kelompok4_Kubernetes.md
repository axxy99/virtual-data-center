**DOKUMENTASI HANDOVER FINAL**

Kelompok 4 — Kubernetes Cluster Engineering

*Perancangan dan Implementasi Virtual Data Center*

Status dokumentasi: 30 November 2026

# 1. Tujuan

Dokumen ini merangkum konfigurasi cluster Kubernetes Kelompok 4, bukti
teknis yang telah dikumpulkan, serta catatan handover dan integrasi.
Dokumentasi disusun berdasarkan pekerjaan dan output terminal yang telah
ditunjukkan dalam sesi pendampingan. Dokumen ini tidak menyatakan bahwa
integrasi aplikasi kelompok lain sudah selesai.

# 2. Infrastruktur Cluster

| **Node**   | **Peran**     | **IP**        | **Status yang terverifikasi** |
|------------|---------------|---------------|-------------------------------|
| dc-control | Control Plane | 192.168.56.10 | Ready                         |
| dc-worker1 | Worker Node 1 | 192.168.56.11 | Ready                         |
| dc-worker2 | Worker Node 2 | 192.168.56.12 | Ready                         |

Platform: Ubuntu 22.04.5 LTS • Kubernetes v1.34.13 • Pod CIDR
10.244.0.0/16 • Flannel CNI menggunakan interface enp0s8 (host-only).

# 3. Workload dan Akses Service

Deployment Nginx bernama nginx-test berjalan dengan tiga replica.
Service NodePort menggunakan port 32042. Pengujian akses dari laptop
Windows ke Worker 1 (192.168.56.11:32042) telah dilakukan dan screenshot
respons Nginx dikumpulkan.

# 4. Persistent Storage — Kontribusi Nadine

PV nadine-pv berkapasitas 1Gi, mode akses RWO, reclaim policy Retain,
dan status Bound. PVC nadine-pvc juga Bound ke PV tersebut. Pod
nadine-storage-test berjalan pada dc-worker1. Pengujian persistence
sebelumnya dilakukan dengan menghapus lalu membuat kembali Pod dan
memeriksa kembali isi /data/bukti.txt.

# 5. Uji Teknis yang Telah Dilakukan

- Tiga node terdaftar dan berstatus Ready.

- Flannel networking dan komunikasi antar-Pod lintas node telah diuji.

- Deployment Nginx tiga replica dan Service NodePort telah diuji.

- Akses NodePort dari host Windows telah diperiksa.

- Cordon, Drain, dan Uncordon Worker 2 telah dilakukan.

- PV/PVC Nadine berstatus Bound; data persistence diuji setelah Pod
  dibuat ulang.

Catatan: pada screenshot bukti Nodes Ready terlihat pesan TLS handshake
timeout pada salah satu permintaan API sebelumnya, tetapi tabel node
tetap berhasil tampil dan ketiga node menunjukkan Ready. Catatan ini
dipertahankan secara transparan.

# 6. Bukti yang Tersimpan

| **01** | **01-Bukti-Kubernetes-Nodes-Ready.png**      | **Node Ready, IP, dan versi Kubernetes**  |
|--------|----------------------------------------------|-------------------------------------------|
| 02     | 02-Bukti-Deployment-Service-Nginx.png        | Deployment, Service, dan Pod Nginx        |
| 03     | 03-Bukti-Akses-NodePort.png                  | Akses Nginx melalui NodePort dari Windows |
| 04     | 04-Bukti-Persistent-Storage-Nadine.png       | PV, PVC, dan Pod storage test             |
| —      | Validasi_Handover_Kelompok1_2_Kelompok4.docx | Review file serah-terima Kelompok 1 dan 2 |

# 7. Catatan Handover Kelompok 1 dan 2

File konfigurasi dari kelompok lain telah ditinjau sebagai referensi.
Vagrantfile tidak dijalankan untuk menghindari konflik IP pada host-only
network. Playbook yang menginisialisasi cluster atau mengubah versi
Kubernetes/runtime tidak dijalankan pada cluster yang sudah berfungsi.
Manifest monitoring dan workload lain hanya menjadi referensi dan perlu
disesuaikan hostname, namespace, konfigurasi, serta prasyarat sebelum
digunakan.

# 8. Status Integrasi Lanjutan

| **Kelompok 1–2** | File handover diperiksa; dokumentasi validasi dibuat.                                      |
|------------------|--------------------------------------------------------------------------------------------|
| **Kelompok 3**   | Menunggu/ perlu konfirmasi artefak aplikasi yang akan diserahkan.                          |
| **Kelompok 4**   | Cluster 3 node berjalan; bukti teknis utama telah dikumpulkan.                             |
| **Kelompok 5**   | Deploy aplikasi belum dinyatakan selesai; menunggu manifest/image dan parameter integrasi. |
| **Kelompok 6**   | Monitoring, audit, dan pengujian penerima belum dinyatakan selesai.                        |

# 9. Kesimpulan

Cluster Kubernetes Kelompok 4 berada pada kondisi dasar siap integrasi:
tiga node Ready, workload Nginx tersedia, NodePort dapat diakses,
komunikasi jaringan Pod telah diuji, dan persistent storage Nadine telah
terikat serta diuji. Tahap berikutnya adalah melanjutkan integrasi
aplikasi dari kelompok terkait, kemudian menguji handover bersama
kelompok penerima.

*Dokumen kerja Kelompok 4 • disusun berdasarkan bukti yang tersedia per
30 November 2026*
