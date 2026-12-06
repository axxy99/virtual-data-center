# Refleksi Individu — No. 36 Alya Shabrina

| | |
|---|---|
| **Nama** | Alya Shabrina |
| **Nomor** | 36 |
| **Kelompok** | 6 — Monitoring, Security & Data Center Operations |
| **Tugas individu** | Melakukan audit keamanan VM, container, dan Kubernetes |

> **DRAF.** Jawaban ini titik awal. Baca, pahami, lalu **tulis ulang dengan kata-kata sendiri** dan sesuaikan dengan yang benar-benar Anda kerjakan. Bagian bertanda **[ISI SENDIRI]** wajib diisi berdasarkan pengalaman pribadi. Jawaban ini akan ditanyakan saat ujian individu.

## 1. Apa masalah utama yang diselesaikan oleh proyek Virtual Data Center?

STI Digital Services membutuhkan infrastruktur untuk aplikasi layanan pelanggan yang dapat dibangun ulang secara konsisten, dikonfigurasi otomatis, tetap berjalan saat sebagian komponen gagal, serta dapat dipantau, diamankan, dicadangkan, dan dipulihkan. Proyek ini menjawabnya dengan Virtual Data Center: VM dibuat dengan Vagrant, dikonfigurasi dengan Ansible, aplikasi dikemas dengan Docker dan dijalankan di Kubernetes, lalu dipantau dengan Prometheus dan Grafana. Kelompok 6 menutup kebutuhan terakhir: administrator dapat melihat kondisi sistem dan memiliki prosedur keamanan, backup, dan pemulihan.

## 2. Apa tanggung jawab teknis yang Anda kerjakan?

Saya mengaudit keamanan tiga lapisan: VM (SSH, firewall, port, swap, Lynis), container (kerentanan image dengan Trivy, user non-root, tag image), dan Kubernetes (CIS Benchmark dengan kube-bench, RBAC, resource limit, securityContext, Secret, NetworkPolicy), ditambah Grafana dan repository Git. Temuan diberi tingkat risiko dan rekomendasi untuk kelompok pemilik.

## 3. Mengapa teknologi yang Anda gunakan diperlukan?

Infrastruktur yang berjalan belum tentu aman. Audit dengan tool standar (Lynis, Trivy, kube-bench mengacu CIS Benchmark) memberi penilaian yang terukur dan bisa diulang, bukan sekadar perkiraan.

## 4. Apa file konfigurasi terpenting yang Anda buat?

`security/audit-report.md` (metodologi, checklist, temuan) dan skrip `security/run-audit.sh` serta `security/audit-vm.sh`.

## 5. Bagaimana hasil pekerjaan Anda digunakan oleh kelompok lain?

Temuan audit diserahkan ke pemiliknya: SSH dan firewall ke K1/K2, kerentanan image ke K3, konfigurasi cluster ke K4, manifest dan Secret ke K5. Setelah diperbaiki, saya memeriksa ulang.

## 6. Apa kendala terbesar yang Anda temukan?

**[ISI SENDIRI]** Ceritakan kendala Anda sendiri. Contoh: membedakan temuan yang benar-benar berisiko dari temuan yang wajar di lingkungan praktikum.

## 7. Bagaimana Anda membuktikan bahwa pekerjaan Anda berhasil?

Hasil setiap tool tersimpan di `security/results/`, tabel temuan terisi dengan bukti, dan ada bukti sebelum/sesudah untuk temuan yang sudah diperbaiki.

## 8. Apa yang terjadi jika komponen yang Anda tangani mengalami kegagalan?

Jika audit tidak dilakukan, kelemahan seperti kredensial di Git, container root, atau port yang terbuka tidak diketahui dan bisa dieksploitasi. Audit tidak menghentikan layanan, tetapi tanpa audit risiko keamanan tidak terkendali.

## 9. Apa perbaikan yang akan Anda lakukan jika proyek dikembangkan menjadi data center yang lebih besar?

Scan image otomatis di proses build (CI), policy enforcement (Pod Security Admission, Kyverno/OPA), manajemen Secret terpusat (Vault/Sealed Secrets), NetworkPolicy default-deny, dan audit log Kubernetes.

## 10. Apa kontribusi pribadi Anda terhadap keberhasilan proyek?

**[ISI SENDIRI]** Sebutkan pekerjaan yang benar-benar Anda lakukan dan commit Git Anda.
