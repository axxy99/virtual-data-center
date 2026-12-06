# Refleksi Individu — No. 34 Jenifer Magdalena

| | |
|---|---|
| **Nama** | Jenifer Magdalena |
| **Nomor** | 34 |
| **Kelompok** | 6 — Monitoring, Security & Data Center Operations |
| **Tugas individu** | Mengonfigurasi Prometheus dan pengumpulan metrik |

> **DRAF.** Jawaban ini titik awal. Baca, pahami, lalu **tulis ulang dengan kata-kata sendiri** dan sesuaikan dengan yang benar-benar Anda kerjakan. Bagian bertanda **[ISI SENDIRI]** wajib diisi berdasarkan pengalaman pribadi. Jawaban ini akan ditanyakan saat ujian individu.

## 1. Apa masalah utama yang diselesaikan oleh proyek Virtual Data Center?

STI Digital Services membutuhkan infrastruktur untuk aplikasi layanan pelanggan yang dapat dibangun ulang secara konsisten, dikonfigurasi otomatis, tetap berjalan saat sebagian komponen gagal, serta dapat dipantau, diamankan, dicadangkan, dan dipulihkan. Proyek ini menjawabnya dengan Virtual Data Center: VM dibuat dengan Vagrant, dikonfigurasi dengan Ansible, aplikasi dikemas dengan Docker dan dijalankan di Kubernetes, lalu dipantau dengan Prometheus dan Grafana. Kelompok 6 menutup kebutuhan terakhir: administrator dapat melihat kondisi sistem dan memiliki prosedur keamanan, backup, dan pemulihan.

## 2. Apa tanggung jawab teknis yang Anda kerjakan?

Saya mengonfigurasi stack Prometheus memakai Helm chart kube-prometheus-stack: nilai konfigurasi di `values.yaml` (interval scrape 30 detik, retensi 3 hari, resource, NodePort 30900), aturan alert di `alert-rules.yaml`, pemeriksaan endpoint aplikasi lewat blackbox-exporter dan objek Probe, serta skrip `install.sh` yang aman dijalankan berulang.

## 3. Mengapa teknologi yang Anda gunakan diperlukan?

Prometheus mengumpulkan dan menyimpan metrik secara berkala sehingga kondisi sistem bisa dilihat dari waktu ke waktu. Helm dipakai agar instalasi konsisten dan bisa diulang dengan satu perintah. Prometheus Operator memungkinkan target dan aturan ditulis sebagai objek Kubernetes (ServiceMonitor, Probe, PrometheusRule), sehingga konfigurasi tersimpan di Git.

## 4. Apa file konfigurasi terpenting yang Anda buat?

`monitoring/prometheus/values.yaml`, `alert-rules.yaml`, `probe-customer-app.yaml`, dan `install.sh`.

## 5. Bagaimana hasil pekerjaan Anda digunakan oleh kelompok lain?

Grafana (No. 35) membaca data dari Prometheus. Simulasi No. 38 dan uji scaling/rollback Kelompok 5 dibuktikan lewat metrik dan alert. Kelompok 4 terkait karena target control plane membutuhkan kesepakatan konfigurasi cluster.

## 6. Apa kendala terbesar yang Anda temukan?

**[ISI SENDIRI]** Ceritakan kendala Anda sendiri. Contoh: memahami mengapa target controller-manager/scheduler/etcd tampil DOWN di cluster kubeadm, atau Grafana OOMKilled saat instalasi.

## 7. Bagaimana Anda membuktikan bahwa pekerjaan Anda berhasil?

Halaman Status → Targets menunjukkan semua target UP, menu Alerts memuat aturan `sti-vdc.*`, alert NodeNotReady dan AppEndpointDown benar-benar aktif saat simulasi, dan `helm upgrade --install` ulang tanpa perubahan tidak membuat Pod baru (idempotent).

## 8. Apa yang terjadi jika komponen yang Anda tangani mengalami kegagalan?

Jika Prometheus mati, metrik baru tidak terkumpul, alert tidak dievaluasi, dan dashboard kosong. Aplikasi tetap berjalan tetapi gangguan tidak terdeteksi. Karena StatefulSet Prometheus dikelola Operator, Pod yang dihapus dibuat ulang otomatis; terlihat celah data selama mati.

## 9. Apa perbaikan yang akan Anda lakukan jika proyek dikembangkan menjadi data center yang lebih besar?

Prometheus high availability (2 replika), penyimpanan persisten di PVC, remote write ke penyimpanan jangka panjang, Alertmanager dengan notifikasi, dan federasi untuk banyak cluster.

## 10. Apa kontribusi pribadi Anda terhadap keberhasilan proyek?

**[ISI SENDIRI]** Sebutkan pekerjaan yang benar-benar Anda lakukan dan commit Git Anda.
