# Refleksi Individu — No. 37 M. Fatih Alfanani

| | |
|---|---|
| **Nama** | M. Fatih Alfanani |
| **Nomor** | 37 |
| **Kelompok** | 6 — Monitoring, Security & Data Center Operations |
| **Tugas individu** | Menyusun mekanisme backup dan recovery data |

> **DRAF.** Jawaban ini titik awal. Baca, pahami, lalu **tulis ulang dengan kata-kata sendiri** dan sesuaikan dengan yang benar-benar Anda kerjakan. Bagian bertanda **[ISI SENDIRI]** wajib diisi berdasarkan pengalaman pribadi. Jawaban ini akan ditanyakan saat ujian individu.

## 1. Apa masalah utama yang diselesaikan oleh proyek Virtual Data Center?

STI Digital Services membutuhkan infrastruktur untuk aplikasi layanan pelanggan yang dapat dibangun ulang secara konsisten, dikonfigurasi otomatis, tetap berjalan saat sebagian komponen gagal, serta dapat dipantau, diamankan, dicadangkan, dan dipulihkan. Proyek ini menjawabnya dengan Virtual Data Center: VM dibuat dengan Vagrant, dikonfigurasi dengan Ansible, aplikasi dikemas dengan Docker dan dijalankan di Kubernetes, lalu dipantau dengan Prometheus dan Grafana. Kelompok 6 menutup kebutuhan terakhir: administrator dapat melihat kondisi sistem dan memiliki prosedur keamanan, backup, dan pemulihan.

## 2. Apa tanggung jawab teknis yang Anda kerjakan?

Saya menyusun kebijakan backup (apa yang dicadangkan, jadwal, lokasi, retensi, RPO/RTO) dan skrip `backup.sh` untuk data aplikasi, snapshot etcd, dan ekspor objek Kubernetes, lengkap dengan checksum, salinan ke host, dan retensi otomatis. Untuk pemulihan saya membuat `restore.sh` dan prosedur restore.

## 3. Mengapa teknologi yang Anda gunakan diperlukan?

Persistent storage menjaga data saat Pod direstart, tetapi tidak melindungi dari data terhapus, rusak, atau disk hilang. Backup di lokasi terpisah dan checksum memastikan data bisa dipulihkan dan file backup tidak rusak.

## 4. Apa file konfigurasi terpenting yang Anda buat?

`backup-recovery/backup.sh`, `restore.sh`, dan `recovery-procedure.md`.

## 5. Bagaimana hasil pekerjaan Anda digunakan oleh kelompok lain?

Melindungi data aplikasi Kelompok 3/5. Shared folder dari Kelompok 1 dipakai untuk menyimpan salinan di laptop host. Snapshot etcd melindungi state cluster Kelompok 4.

## 6. Apa kendala terbesar yang Anda temukan?

**[ISI SENDIRI]** Ceritakan kendala Anda sendiri. Contoh: menentukan metode backup sebelum tahu database yang dipakai Kelompok 3, atau memindahkan snapshot etcd keluar dari node.

## 7. Bagaimana Anda membuktikan bahwa pekerjaan Anda berhasil?

Simulasi TC-14: data uji ditambahkan, dicadangkan, dihapus, lalu dipulihkan dan isinya sama persis. Ada juga `backup.log` dan uji checksum yang menolak file backup rusak.

## 8. Apa yang terjadi jika komponen yang Anda tangani mengalami kegagalan?

Jika backup gagal, data pelanggan tidak bisa dipulihkan setelah insiden. Saat restore, aplikasi bisa tidak tersedia sebentar. Restore etcd mengembalikan seluruh cluster ke kondisi saat snapshot.

## 9. Apa perbaikan yang akan Anda lakukan jika proyek dikembangkan menjadi data center yang lebih besar?

Backup ke object storage di luar lokasi (offsite), enkripsi backup, alat backup Kubernetes seperti Velero, replikasi database, dan uji restore terjadwal otomatis.

## 10. Apa kontribusi pribadi Anda terhadap keberhasilan proyek?

**[ISI SENDIRI]** Sebutkan pekerjaan yang benar-benar Anda lakukan dan commit Git Anda.
