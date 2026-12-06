# Refleksi Individu — No. 38 Anwar Fauzi

| | |
|---|---|
| **Nama** | Anwar Fauzi |
| **Nomor** | 38 |
| **Kelompok** | 6 — Monitoring, Security & Data Center Operations |
| **Tugas individu** | Menyusun prosedur incident response dan melakukan simulasi gangguan |

> **DRAF.** Jawaban ini titik awal. Baca, pahami, lalu **tulis ulang dengan kata-kata sendiri** dan sesuaikan dengan yang benar-benar Anda kerjakan. Bagian bertanda **[ISI SENDIRI]** wajib diisi berdasarkan pengalaman pribadi. Jawaban ini akan ditanyakan saat ujian individu.

## 1. Apa masalah utama yang diselesaikan oleh proyek Virtual Data Center?

STI Digital Services membutuhkan infrastruktur untuk aplikasi layanan pelanggan yang dapat dibangun ulang secara konsisten, dikonfigurasi otomatis, tetap berjalan saat sebagian komponen gagal, serta dapat dipantau, diamankan, dicadangkan, dan dipulihkan. Proyek ini menjawabnya dengan Virtual Data Center: VM dibuat dengan Vagrant, dikonfigurasi dengan Ansible, aplikasi dikemas dengan Docker dan dijalankan di Kubernetes, lalu dipantau dengan Prometheus dan Grafana. Kelompok 6 menutup kebutuhan terakhir: administrator dapat melihat kondisi sistem dan memiliki prosedur keamanan, backup, dan pemulihan.

## 2. Apa tanggung jawab teknis yang Anda kerjakan?

Saya menyusun prosedur incident response: tingkat keparahan, peran saat insiden, alur deteksi–triase–diagnosis–pemulihan–verifikasi–pencatatan, runbook RB-01 s.d. RB-06, dan template laporan insiden. Saya juga menjalankan simulasi gangguan TC-06, 07, 08, 12, 13, 14, dan 15 dengan skrip yang mencatat bukti dan linimasa otomatis.

## 3. Mengapa teknologi yang Anda gunakan diperlukan?

Saat gangguan terjadi, tim butuh langkah baku agar tidak panik dan tidak memperbaiki secara acak. Simulasi membuktikan bahwa monitoring mendeteksi gangguan dan prosedur benar-benar memulihkan sistem.

## 4. Apa file konfigurasi terpenting yang Anda buat?

`backup-recovery/incident-response.md`, `testing/simulate.sh`, dan laporan `testing/incidents/INC-*.md`.

## 5. Bagaimana hasil pekerjaan Anda digunakan oleh kelompok lain?

Runbook menghubungkan setiap gejala ke kelompok pemilik komponen. Simulasi menguji hasil kerja semua kelompok: VM (K1), cluster (K4), aplikasi (K5), monitoring dan backup (K6).

## 6. Apa kendala terbesar yang Anda temukan?

**[ISI SENDIRI]** Ceritakan kendala Anda sendiri. Contoh: mendiagnosis gangguan gabungan TC-15 ketika beberapa gejala muncul bersamaan.

## 7. Bagaimana Anda membuktikan bahwa pekerjaan Anda berhasil?

Setiap simulasi punya bukti sebelum/saat/sesudah, waktu deteksi dan pulih tercatat di laporan insiden, dan hasilnya BERHASIL.

## 8. Apa yang terjadi jika komponen yang Anda tangani mengalami kegagalan?

Tanpa prosedur, penanganan insiden lambat dan bisa memperparah keadaan, misalnya memperbaiki lapisan atas sebelum node pulih. Bukti pengujian TC juga tidak lengkap.

## 9. Apa perbaikan yang akan Anda lakukan jika proyek dikembangkan menjadi data center yang lebih besar?

Rotasi on-call, integrasi alert ke sistem tiket, postmortem rutin, chaos engineering terjadwal, dan otomatisasi pemulihan (self-healing di luar Kubernetes).

## 10. Apa kontribusi pribadi Anda terhadap keberhasilan proyek?

**[ISI SENDIRI]** Sebutkan pekerjaan yang benar-benar Anda lakukan dan commit Git Anda.
