Proyek: Perancangan dan Implementasi Virtual Data Center Menggunakan
Docker, Vagrant, Ansible, dan Kubernetes

# 1. Tujuan

Dokumen ini mencatat pemeriksaan arsip serah-terima Kelompok 1 dan
Kelompok 2 serta keputusan penggunaan, referensi, atau larangan
menjalankan berkas tertentu pada cluster Kubernetes Kelompok 4 yang
telah dibangun dan diuji.

# 2. Kondisi cluster Kelompok 4 yang sudah tersedia

- VM Control Plane: dc-control — 192.168.56.10

- Worker 1: dc-worker1 — 192.168.56.11

- Worker 2: dc-worker2 — 192.168.56.12

- Kubernetes v1.34.13; seluruh node sebelumnya terverifikasi Ready.

- Flannel menggunakan interface enp0s8 dan jaringan Pod 10.244.0.0/16.

- Deployment nginx-test 3 replica dan NodePort 32042 sudah diuji.

- Pengujian komunikasi antar-Pod, NodePort, dan drain/uncordon sudah
  dilakukan.

- PV/PVC Nadine (nadine-pv/nadine-pvc) sudah Bound dan uji persistensi
  file berhasil setelah Pod dibuat ulang.

# 3. Pemeriksaan arsip Kelompok 1

Isi penting yang diperiksa:

- Vagrantfile utama mendefinisikan dc-control, dc-worker1, dc-worker2
  dengan IP 192.168.56.10, .11, dan .12.

- Vagrantfile utama kompatibel sebagai referensi nama VM dan alamat IP,
  tetapi tidak perlu dijalankan ulang karena VM Kelompok 4 sudah
  tersedia.

- Vagrantfile_backup adalah salinan/versi lama yang hanya memuat Control
  Plane; gunakan sebagai referensi historis saja.

- Folder .vagrant berisi metadata/status dan materi privat Vagrant;
  tidak disalin atau dibagikan.

- Bukti screenshot dan bukti shared-folder diperlakukan sebagai
  referensi dokumentasi, bukan konfigurasi untuk dieksekusi.

# 4. Pemeriksaan arsip Kelompok 2

Dokumentasi handover menyebut VM vdc-control/vdc-worker1/vdc-worker2, IP
yang sama (.10, .11, .12), Ubuntu 22.04.5, Docker/containerd,
Kubernetes, UFW, Prometheus, dan Grafana. Beberapa berkas dan klaim
teknis dicatat sebagai referensi; tidak berarti semua komponen sudah
terverifikasi pada cluster Kelompok 4.

Keputusan per berkas:

| Berkas / komponen                  | Keputusan                                  | Alasan / tindakan                                                                                                                              |
|------------------------------------|--------------------------------------------|------------------------------------------------------------------------------------------------------------------------------------------------|
| server-handover.md                 | Gunakan sebagai dokumen referensi          | Membaca ringkasan serah-terima; klaimnya bukan otomatis bukti cluster kita.                                                                    |
| inventory.ini                      | Referensi saja                             | Nama host vdc-\* berbeda dari dc-\*; IP serupa.                                                                                                |
| ansible.cfg                        | Referensi saja                             | Tidak perlu menjalankan Ansible untuk validasi awal.                                                                                           |
| Playbook base.yml                  | Referensi saja                             | Tidak perlu mengubah VM yang sudah stabil.                                                                                                     |
| Playbook docker.yml                | Jangan jalankan                            | Mengubah instalasi/runtime Docker dan containerd tidak diperlukan.                                                                             |
| Playbook install-kubernetes.yml    | Jangan jalankan                            | Menggunakan repositori Kubernetes v1.30; cluster Kelompok 4 memakai v1.34.13.                                                                  |
| Playbook kubernetes.yml            | Referensi saja                             | Berisi konfigurasi OS/containerd yang tidak perlu diterapkan ulang.                                                                            |
| Playbook site.yml                  | Jangan jalankan                            | Menggabungkan beberapa role dan berpotensi mengubah konfigurasi node.                                                                          |
| Playbook cluster-bootstrap.yml     | Jangan jalankan                            | Perintah kubeadm init/join dan instalasi CNI berisiko mengganggu cluster yang sudah ada.                                                       |
| node-exporter.yml                  | Referensi untuk integrasi monitoring nanti | Node Exporter dapat dipertimbangkan pada tahap monitoring, setelah kompatibilitas diperiksa.                                                   |
| test-deployment.yml                | Referensi saja                             | Deployment Nginx 3 replica; cluster kita sudah punya Nginx yang diuji.                                                                         |
| nginx-service.yaml                 | Referensi saja                             | NodePort 30080; cluster kita sudah menggunakan NodePort 32042. Jangan apply tanpa rencana port.                                                |
| storage-pv.yaml / storage-pvc.yaml | Referensi saja                             | Kelompok 4 sudah memiliki PV/PVC Nadine dan uji persistensi.                                                                                   |
| storage-test-pod.yaml              | Jangan jalankan langsung                   | Perlu memeriksa target node/hostname dan konfigurasi storage terlebih dahulu.                                                                  |
| Prometheus & Grafana manifests     | Referensi integrasi monitoring             | NodeSelector menggunakan hostname vdc-control, sedangkan cluster kita dc-control; perlu adaptasi. Konfigurasi dan Secret juga perlu diperiksa. |
| ConfigMap                          | Referensi saja                             | Bukan konfigurasi wajib untuk cluster kita.                                                                                                    |

# 5. Perbedaan yang perlu diperhatikan

- Hostname Kelompok 2 menggunakan vdc-\* sedangkan cluster Kelompok 4
  menggunakan dc-\*.

- Alamat IP host-only sama atau berdekatan pada arsip; jangan menyalakan
  Vagrantfile arsip secara paralel karena dapat menimbulkan konflik
  IP/VM.

- Playbook instalasi Kubernetes Kelompok 2 memakai versi v1.30, berbeda
  dari cluster Kelompok 4 v1.34.13.

- Manifest monitoring Kelompok 2 memiliki nodeSelector yang merujuk
  vdc-control sehingga tidak akan cocok langsung dengan hostname
  dc-control tanpa penyesuaian.

- NodePort 30080 di arsip Kelompok 2 berbeda dengan NodePort 32042 pada
  Nginx yang sudah diuji di cluster Kelompok 4.

# 6. Keputusan Kelompok 4

Cluster Kelompok 4 yang sudah berjalan tetap dipertahankan. Arsip
Kelompok 1 dan 2 dipakai untuk pembanding, pemahaman konfigurasi, dan
bahan integrasi berikutnya. Tidak ada Vagrantfile, playbook, atau
manifest dari ZIP yang diterapkan langsung pada tahap validasi ini.

# 7. Status validasi

Status: pemeriksaan arsip dan klasifikasi berkas selesai berdasarkan isi
ZIP yang telah diperiksa. Penerapan konfigurasi Kelompok 1/2 ke cluster
Kelompok 4 tidak dilakukan pada tahap ini.

Langkah berikutnya: lanjutkan validasi handover dan kumpulkan bukti
teknis dari cluster Kelompok 4 yang aktif.
