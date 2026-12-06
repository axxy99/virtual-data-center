# Refleksi Individu — No. 33 Muhammad Aziz Baihaqi

| | |
|---|---|
| **Nama** | Muhammad Aziz Baihaqi |
| **Nomor** | 33 |
| **Kelompok** | 6 — Monitoring, Security & Data Center Operations |
| **Tugas individu** | Merancang arsitektur monitoring dan menentukan metrik penting |

> **DRAF.** Jawaban ini titik awal. Baca, pahami, lalu **tulis ulang dengan kata-kata sendiri** dan sesuaikan dengan yang benar-benar Anda kerjakan. Bagian bertanda **[ISI SENDIRI]** wajib diisi berdasarkan pengalaman pribadi. Jawaban ini akan ditanyakan saat ujian individu.

## 1. Apa masalah utama yang diselesaikan oleh proyek Virtual Data Center?

STI Digital Services membutuhkan infrastruktur untuk aplikasi layanan pelanggan yang dapat dibangun ulang secara konsisten, dikonfigurasi otomatis, tetap berjalan saat sebagian komponen gagal, serta dapat dipantau, diamankan, dicadangkan, dan dipulihkan. Proyek ini menjawabnya dengan Virtual Data Center: VM dibuat dengan Vagrant, dikonfigurasi dengan Ansible, aplikasi dikemas dengan Docker dan dijalankan di Kubernetes, lalu dipantau dengan Prometheus dan Grafana. Kelompok 6 menutup kebutuhan terakhir: administrator dapat melihat kondisi sistem dan memiliki prosedur keamanan, backup, dan pemulihan.

## 2. Apa tanggung jawab teknis yang Anda kerjakan?

Saya merancang arsitektur monitoring: komponen apa yang dipakai (Prometheus, Grafana, node-exporter, kube-state-metrics, blackbox-exporter), bagaimana data mengalir dari node dan aplikasi ke Prometheus lalu ke Grafana, dan di namespace mana semuanya berjalan. Saya juga menentukan 15 metrik penting (M-01 s.d. M-15) beserta query PromQL dan ambang batasnya, serta 9 aturan alert. Rancangan ini menjadi acuan konfigurasi Prometheus (No. 34) dan dashboard Grafana (No. 35).

## 3. Mengapa teknologi yang Anda gunakan diperlukan?

Tanpa monitoring, administrator tidak tahu ada node yang mati atau aplikasi yang tidak bisa diakses sampai pelanggan mengeluh. Prometheus dipilih karena menjadi standar monitoring Kubernetes, mengambil metrik secara pull, dan punya bahasa query (PromQL) untuk menghitung persentase CPU, jumlah node Ready, atau ketersediaan endpoint. Exporter diperlukan karena setiap jenis data punya sumber berbeda: node-exporter untuk OS, kube-state-metrics untuk status objek Kubernetes, blackbox-exporter untuk menguji aplikasi dari luar.

## 4. Apa file konfigurasi terpenting yang Anda buat?

`documentation/monitoring-architecture.md` (diagram, daftar metrik, aturan alert, kebutuhan resource) dan `documentation/diagrams/monitoring-architecture.png`. Untuk pembuktian, `monitoring/check-metrics.sh` yang memeriksa seluruh metrik langsung ke API Prometheus.

## 5. Bagaimana hasil pekerjaan Anda digunakan oleh kelompok lain?

Daftar metrik dipakai No. 34 untuk aturan alert dan No. 35 untuk panel dashboard. Metrik replika dan ketersediaan endpoint dipakai untuk membuktikan uji scaling, self-healing, dan rolling update Kelompok 5. Metrik node dipakai untuk mendeteksi gangguan VM Kelompok 1 dan cluster Kelompok 4 (TC-01, TC-02, TC-06). Rekomendasi kebutuhan resource saya berikan ke Kelompok 1.

## 6. Apa kendala terbesar yang Anda temukan?

**[ISI SENDIRI]** Contoh dari pengalaman nyata: saat memasang lab, Grafana terus OOMKilled karena limit memori 256 MiB yang saya tetapkan di rancangan terlalu kecil, dan instalasi ulang gagal karena internet lambat. Saya mendiagnosis lewat status Pod, menaikkan limit menjadi 512 MiB di `values.yaml`, dan memperbarui tabel kebutuhan resource (lihat INC-001). Pelajarannya: angka resource di rancangan harus diverifikasi dengan pengukuran.

## 7. Bagaimana Anda membuktikan bahwa pekerjaan Anda berhasil?

Dengan menjalankan `bash monitoring/check-metrics.sh`, yang menampilkan jumlah seri data untuk setiap metrik M-01 s.d. M-15 dan menyimpannya sebagai bukti. Saya juga menunjukkan query langsung di Prometheus, misalnya jumlah node Ready = 3, dan saat simulasi worker dimatikan nilainya turun menjadi 2 lalu alert NodeNotReady aktif. Artinya metrik yang saya rancang benar-benar mendeteksi gangguan.

## 8. Apa yang terjadi jika komponen yang Anda tangani mengalami kegagalan?

Jika rancangan metrik salah (label salah atau metrik tidak ada), panel dashboard menjadi "No data" dan alert tidak pernah aktif, sehingga gangguan tidak terdeteksi. Jika komponen sumber metrik gagal: node-exporter mati → metrik CPU/memori/disk hilang; kube-state-metrics mati → status node, replika, dan Pod hilang; blackbox mati → ketersediaan aplikasi tidak diketahui. Aplikasi tetap berjalan, tetapi administrator "buta".

## 9. Apa perbaikan yang akan Anda lakukan jika proyek dikembangkan menjadi data center yang lebih besar?

Memakai Alertmanager untuk mengirim notifikasi ke Telegram/email, menambah metrik aplikasi (jumlah request, error rate, latensi), menyimpan metrik jangka panjang (Thanos atau remote storage), menjalankan Prometheus secara high availability, dan membuat SLO (misalnya ketersediaan 99,5 %) dengan alert berbasis SLO.

## 10. Apa kontribusi pribadi Anda terhadap keberhasilan proyek?

**[ISI SENDIRI]** Contoh: menyusun rancangan monitoring yang menjadi acuan seluruh anggota K6, membuat diagram, memverifikasi metrik di lab, mendokumentasikan troubleshooting OOMKilled, dan mengoordinasikan pertanyaan ke kelompok lain. Sebutkan juga commit Git yang Anda buat.
