# Pesan Tindak Lanjut untuk Grup Kelas — dari Kelompok 6

Siap disalin ke WhatsApp. Dasar: `cek-file-kelompok-1-5.md` (§4 dan §6), status 1 Desember 2026.
Kirim pesan **1** ke grup kelas, lalu pesan **2–6** ke perwakilan masing-masing kelompok
(atau ke grup kelas dengan menyebut kelompoknya).

---

## 1. Grup kelas — keputusan bersama

```
Assalamualaikum teman-teman, dari Kelompok 6 (Monitoring & Operations).

Kami sudah memeriksa file serah terima K1–K5. Ada 4 hal yang perlu kita putuskan bersama supaya demo akhir berjalan di satu sistem:

1. Cluster resmi: K5 sudah deploy aplikasi di cluster K4 (dc-control, dc-worker1, dc-worker2). Usul kami cluster K4 jadi cluster resmi untuk demo dan Live Challenge. Cluster K3 di Mac (vdc-*) cukup sebagai bukti uji.
2. Hostname: ikut cluster resmi, yaitu dc-* (sesuai contoh di soal). Ansible K2/K3 tinggal menyesuaikan inventory.
3. Monitoring: cukup satu stack, yaitu milik K6 (Prometheus + Grafana + alert). Prometheus/Grafana bawaan K2/K3 tidak perlu dipasang di cluster resmi supaya tidak dobel.
4. RAM dc-control: monitoring K6 ditempatkan di control plane agar tetap jalan kalau ada worker mati. Usul control plane 4 GB. Kalau laptop tidak kuat, kami ubah penempatannya.

Satu lagi: folder .vagrant/ di semua kelompok berisi private key SSH. Tolong jangan dimasukkan ke Git atau dibagikan.

Rincian lengkap ada di repo K6: documentation/integrasi/cek-file-kelompok-1-5.md. Terima kasih 🙏
```

## 2. Kelompok 1 — Infrastructure

```
Halo K1, dari K6. File kalian sudah kami cek, terima kasih. Beberapa catatan:
1. Mohon konfirmasi RAM final VM (usul dc-control 4 GB).
2. Laporan Ghufron masih ada placeholder [Isi Program Studi], [Isi Fakultas], [Tempatkan diagram ...] dan belum ada gambar.
3. Uji "buat ulang VM" (Kayla): screenshot masih menunjukkan "Machine already provisioned", jadi VM-nya hanya dinyalakan ulang. Perlu diulang sampai terlihat "Importing base box".
4. Pengukuran resource (Rafi) dilakukan di MacBook dengan Vagrantfile.mac, tapi file Vagrantfile.mac dan hasil-resource.txt belum ikut diserahkan.
5. Ada 1 screenshot Ade yang memperlihatkan jendela ChatGPT dan nama akun, sebaiknya di-crop.
6. Folder .vagrant/ (berisi private key) jangan ikut diserahkan/di-commit.
```

## 3. Kelompok 2 — Automation (Ansible)

```
Halo K2, dari K6. Catatan dari pemeriksaan file kalian:
1. Folder automation/ansible/ utama masih kosong; isinya ada di infrastructure/vagrant/handover/. Mohon dipindah.
2. group_vars/ dan host_vars/ kosong, jadi nilai (versi, IP, port) masih ditulis langsung di playbook.
3. Playbook Kubernetes me-restart containerd setiap dijalankan (tidak idempoten), Flannel masih pakai "latest", repo Docker dikunci amd64.
4. Laporan idempotency dan bukti individu belum ada.
5. node_exporter Docker kalian memakai port 9100. Monitoring K6 sudah kami pindah ke 9101 supaya tidak bentrok — mohon konfirmasi node_exporter kalian tetap dipakai atau tidak.
6. Mohon tambahkan aturan UFW: izinkan 10.244.0.0/16 ke port 9100/9101 (dan 30300/30900 dari 192.168.56.0/24). Contohnya ada di security/ufw-monitoring.sh repo K6.
7. Folder .vagrant/ (private key) jangan ikut diserahkan.
```

## 4. Kelompok 3 — Containerization

```
Halo K3, dari K6. Dokumentasi kalian paling lengkap, terima kasih banyak. Beberapa yang perlu disamakan:
1. Image: K5 men-deploy zakiafwanda/nusantara-customer:v1.0.0, sedangkan repo kalian lenitriagstn/nusantara-customer:v1.0.2. Mohon sepakati satu dengan K5.
2. pv.yaml dan nodeSelector monitoring kalian sekarang menunjuk node "minikube", padahal bukti uji kalian di vdc-worker1. Mohon disesuaikan ke worker cluster resmi.
3. Laporan Akhir PDF masih menyebut v1.0.0 dan "deployment menunggu K5" — perlu diperbarui.
4. Screenshot jaringan Docker (hasil container.png) ikut menampilkan container proyek lain (labvisit-*).
5. Pertimbangkan USER non-root di Dockerfile (temuan audit K6).
6. Hapus __pycache__/, file .backup, dan .vagrant/ dari folder serah terima.
```

## 5. Kelompok 4 — Kubernetes Cluster

```
Halo K4, dari K6. Cluster kalian kemungkinan jadi cluster resmi karena aplikasi K5 sudah jalan di sana. Beberapa permintaan:
1. Screenshot bukti menunjukkan dc-control sempat NotReady (TLS handshake timeout) — mohon dicek dan dilampirkan screenshot terbaru yang Ready.
2. Mohon serahkan dalam bentuk file: perintah/konfigurasi kubeadm init & join, manifest Flannel, dan manifest PV/PVC.
3. Versi containerd antar node belum sama (2.2.1 vs 2.4.2).
4. Workload uji (nginx-test, dll.) masih di namespace default bersama aplikasi K5 — sebaiknya dibersihkan.
5. Untuk monitoring K6 nanti kami butuh akses kubectl dari dc-control. Folder .vagrant/ jangan ikut diserahkan.
```

## 6. Kelompok 5 — Application & Service

```
Halo K5, dari K6. Handover kalian sudah kami terima dan sudah kami pakai untuk konfigurasi monitoring (namespace default, deployment nusantara-customer, service nusantara-customer-service:8080). Terima kasih! Beberapa permintaan:
1. Mohon kirim file manifest YAML (deployment, service, configmap, contoh secret, PV/PVC) dan bukti TC-07/08/10/12.
2. Nilai DB_PATH di ConfigMap berapa? Kami asumsikan /app/data/customers.db untuk backup.
3. Kontak K5 di handover belum diisi.
4. Aplikasi jalan 2 replika tapi datanya SQLite di dc-worker1, jadi kalau dc-worker1 mati aplikasi tetap mati total, dan 2 Pod menulis 1 file SQLite bisa memicu "database is locked". Mohon dicatat di laporan kalian sebagai keterbatasan.
5. Image kalian (v1.0.0 zakiafwanda) beda dengan repo K3 (v1.0.2 lenitriagstn) — mohon disepakati dengan K3.
6. Metrik kubelet_volume_stats_* yang kalian sarankan tidak tersedia untuk PV hostPath; K6 memakai pemakaian disk dc-worker1 sebagai gantinya.
7. Pertimbangkan namespace sendiri, bukan default.
```
