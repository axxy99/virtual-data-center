# Refleksi Individu — No. 35 Abdul Aziz

| | |
|---|---|
| **Nama** | Abdul Aziz |
| **Nomor** | 35 |
| **Kelompok** | 6 — Monitoring, Security & Data Center Operations |
| **Tugas individu** | Membuat dashboard Grafana untuk menampilkan kondisi sistem |

> **DRAF.** Jawaban ini titik awal. Baca, pahami, lalu **tulis ulang dengan kata-kata sendiri** dan sesuaikan dengan yang benar-benar Anda kerjakan. Bagian bertanda **[ISI SENDIRI]** wajib diisi berdasarkan pengalaman pribadi. Jawaban ini akan ditanyakan saat ujian individu.

## 1. Apa masalah utama yang diselesaikan oleh proyek Virtual Data Center?

STI Digital Services membutuhkan infrastruktur untuk aplikasi layanan pelanggan yang dapat dibangun ulang secara konsisten, dikonfigurasi otomatis, tetap berjalan saat sebagian komponen gagal, serta dapat dipantau, diamankan, dicadangkan, dan dipulihkan. Proyek ini menjawabnya dengan Virtual Data Center: VM dibuat dengan Vagrant, dikonfigurasi dengan Ansible, aplikasi dikemas dengan Docker dan dijalankan di Kubernetes, lalu dipantau dengan Prometheus dan Grafana. Kelompok 6 menutup kebutuhan terakhir: administrator dapat melihat kondisi sistem dan memiliki prosedur keamanan, backup, dan pemulihan.

## 2. Apa tanggung jawab teknis yang Anda kerjakan?

Saya membuat dashboard "STI Digital Services — Data Center Overview" dengan 4 baris: status ringkas, resource node, aplikasi, dan Kubernetes (23 panel). Dashboard disimpan sebagai JSON di Git dan dimuat otomatis melalui ConfigMap; saya juga membuat akun Viewer untuk dosen dan kelompok lain.

## 3. Mengapa teknologi yang Anda gunakan diperlukan?

Prometheus menyimpan angka, tetapi administrator butuh tampilan yang cepat dibaca. Grafana menampilkan kondisi seluruh data center dalam satu layar dengan warna hijau/kuning/merah. Menyimpan dashboard sebagai kode membuat dashboard tidak hilang saat Grafana dipasang ulang.

## 4. Apa file konfigurasi terpenting yang Anda buat?

`monitoring/grafana/dashboard-sti-overview.json` dan `apply-dashboard.sh`.

## 5. Bagaimana hasil pekerjaan Anda digunakan oleh kelompok lain?

Dashboard dipakai semua kelompok dan dosen untuk melihat kondisi sistem, dan menjadi bukti visual pengujian: node mati (K1/K4), scaling dan rollback (K5), serta simulasi gangguan (No. 38).

## 6. Apa kendala terbesar yang Anda temukan?

**[ISI SENDIRI]** Ceritakan kendala Anda sendiri. Contoh: menulis query panel yang tepat, mengatur ambang warna, atau membuat dashboard tetap ada setelah Pod Grafana dihapus.

## 7. Bagaimana Anda membuktikan bahwa pekerjaan Anda berhasil?

Screenshot dashboard saat normal dan saat gangguan (node turun ke 2, replika berubah, celah data saat monitoring mati), serta uji menghapus Pod Grafana: dashboard tetap muncul.

## 8. Apa yang terjadi jika komponen yang Anda tangani mengalami kegagalan?

Jika Grafana mati, dashboard tidak bisa dibuka, tetapi data tetap dikumpulkan Prometheus sehingga setelah Grafana pulih data tetap ada. Jika dashboard terhapus, dimuat ulang dari JSON di Git dengan `apply-dashboard.sh`.

## 9. Apa perbaikan yang akan Anda lakukan jika proyek dikembangkan menjadi data center yang lebih besar?

Dashboard per kelompok/aplikasi, autentikasi terpusat (LDAP/OAuth), Grafana dengan database eksternal agar bisa lebih dari satu replika, dan alert langsung dari Grafana.

## 10. Apa kontribusi pribadi Anda terhadap keberhasilan proyek?

**[ISI SENDIRI]** Sebutkan pekerjaan yang benar-benar Anda lakukan dan commit Git Anda.
