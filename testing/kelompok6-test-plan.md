# Rencana Pengujian Kelompok 6

| | |
|---|---|
| **Koordinator** | No. 38 — Anwar Fauzi |
| **Kelompok** | 6 — Monitoring, Security & Data Center Operations |
| **Versi** | v0.1 — 24 November 2026 |
| **Aturan bukti** | Setiap uji memiliki bukti **sebelum** dan **sesudah** (sesuai Bagian H soal) |

---

## 1. Lingkungan uji

| Tahap | Lingkungan | Tujuan |
|---|---|---|
| Lab lokal (minggu 2–3) | kind/minikube di laptop anggota, aplikasi dummy | Melatih konfigurasi dan prosedur tanpa menunggu kelompok lain |
| Integrasi (minggu 4–5) | Cluster bersama `dc-control`, `dc-worker1`, `dc-worker2` | Membuktikan konfigurasi pada sistem asli |
| Demonstrasi (minggu 6) | Cluster bersama | Skenario TC dan Live Challenge |

## 2. Uji fungsional komponen K6

| ID | Komponen | Langkah | Hasil yang diharapkan | PIC | Hasil | Bukti |
|---|---|---|---|---|---|---|
| K6-01 | Prometheus | Buka `/targets` | Semua target UP | 34 | | |
| K6-02 | Prometheus | Query `sum(kube_node_status_condition{condition="Ready",status="true"})` | 3 | 34 | | |
| K6-03 | blackbox | Query `probe_success` | 1 | 34 | | |
| K6-04 | Alert | Menu Alerts menampilkan aturan `sti-vdc.rules` | Semua aturan termuat | 34 | | |
| K6-05 | Grafana | Login dengan `admin/admin` | Ditolak | 35 | | |
| K6-06 | Grafana | Buka dashboard STI Overview | Semua panel berisi data | 35 | | |
| K6-07 | Grafana | Hapus Pod Grafana, buka kembali | Dashboard tetap ada (dimuat dari ConfigMap) | 35 | | |
| K6-08 | Daftar metrik | Setiap metrik M-01 s.d. M-15 diuji di Prometheus | Semua menghasilkan data (M-15 sesuai catatan) | 33 | | |
| K6-09 | Audit | Lynis, Trivy, kube-bench dijalankan | Hasil tercatat di `audit-report.md` | 36 | | |
| K6-10 | Backup | Jalankan `backup.sh app` | File backup + checksum ada di VM dan host | 37 | | |
| K6-11 | Backup | Jalankan `backup.sh etcd` | Snapshot valid (`snapshot status`) | 37 | | |
| K6-12 | Idempotency | Jalankan ulang `helm upgrade --install` tanpa perubahan | Tidak ada Pod yang dibuat ulang | 34 | | |

## 3. Skenario wajib yang dipimpin atau diamati K6

| TC | Skenario | Tindakan | Yang dibuktikan K6 | Runbook | PIC |
|---|---|---|---|---|---|
| TC-06 | Worker tidak tersedia | `vagrant halt dc-worker2` | Alert `NodeNotReady` aktif, Node Ready 2/3 di Grafana, aplikasi tetap dapat diakses dari replika lain | RB-01 | 38 |
| TC-07 | Pod gagal | `kubectl delete pod <pod-customer-app>` | Panel replika turun sebentar lalu pulih; endpoint tetap UP | RB-02 | 35 |
| TC-08 | Replika berubah | Replika → 1 → 2 | Panel replika mengikuti; jika replika 0, `AppEndpointDown` aktif | RB-03 | 35 |
| TC-12 | Penyimpanan diuji | Restart Pod yang memakai PVC | Data tetap tersedia | RB-05 | 37 |
| TC-13 | Monitoring terganggu | `kubectl -n monitoring scale deploy monitoring-grafana --replicas=0` dan/atau hapus Pod Prometheus | Gangguan terdeteksi, dipulihkan sesuai runbook, terlihat celah data | RB-04 | 34, 35 |
| TC-14 | Backup dan restore | Tambah data uji → backup → hapus data → restore | Data kembali sama dengan sebelum dihapus | RB-05 | 37 |
| TC-15 | Gangguan gabungan | Contoh: worker mati + Grafana dimatikan + data dihapus | Diagnosis berlapis, pemulihan dari lapisan bawah, laporan insiden lengkap | RB-06 | 38 + semua |

## 4. Rincian langkah dan bukti

Gunakan format berikut untuk setiap TC di `testing/test-results.md` (dokumen bersama).

### Contoh: TC-14 — Backup dan restore

| No | Langkah | Perintah | Bukti |
|---|---|---|---|
| 1 | Tambah 3 data pelanggan uji melalui formulir aplikasi | — | `TC-14_1_data-awal.png` |
| 2 | Jalankan backup | `sudo /opt/sti/backup.sh app` | `TC-14_2_backup.png` (output + `ls -l /backup/app`) |
| 3 | Hapus data uji (simulasi insiden) | Hapus lewat database / `kubectl exec` | `TC-14_3_data-hilang.png` |
| 4 | Restore | Sesuai `recovery-procedure.md` §6.1 | `TC-14_4_restore.png` |
| 5 | Verifikasi | Buka aplikasi | `TC-14_5_data-kembali.png` |
| 6 | Catat waktu: hapus → pulih | — | Durasi dibandingkan dengan RTO 15 menit |

### Contoh: TC-13 — Monitoring terganggu

| No | Langkah | Perintah | Bukti |
|---|---|---|---|
| 1 | Kondisi normal | Buka dashboard | `TC-13_1_normal.png` |
| 2 | Gangguan | `kubectl -n monitoring scale deploy monitoring-grafana --replicas=0` | `TC-13_2_grafana-down.png` |
| 3 | Diagnosis | `kubectl get deploy -n monitoring` (READY 0/0) | `TC-13_3_diagnosis.png` |
| 4 | Pemulihan | `--replicas=1` | `TC-13_4_pulih.png` |
| 5 | Verifikasi | Dashboard tampil lagi; data tetap terkumpul karena Prometheus tidak berhenti | `TC-13_5_verifikasi.png` |

## 5. Persiapan Live Challenge Kelompok 6

Contoh tantangan dosen: *menghentikan layanan monitoring atau menghapus data uji.*

| Kemungkinan tantangan | Yang harus bisa dilakukan setiap anggota |
|---|---|
| Grafana / Prometheus dimatikan | Menemukan komponen yang mati dengan `kubectl get … -n monitoring`, menjelaskan dampaknya, memulihkan, menunjukkan targets UP |
| Release Helm monitoring dihapus | Memasang ulang dengan `helm upgrade --install … -f values.yaml`, menunjukkan dashboard kembali otomatis |
| ConfigMap dashboard dihapus | Membuat ulang dari JSON di Git |
| Probe dihapus / alamat diubah | Menunjukkan `probe_success` hilang/0, memperbaiki file `probe-customer-app.yaml` |
| Data uji dihapus | Menjalankan restore dari backup terbaru dan membuktikan data kembali |
| File backup dirusak | Mendeteksi dengan `sha256sum -c`, memakai backup sebelumnya |

Pertanyaan lisan yang perlu disiapkan setiap anggota:

1. Apa beda Prometheus dan Grafana? (Prometheus mengumpulkan dan menyimpan metrik; Grafana menampilkan.)
2. Kalau monitoring mati, apakah aplikasi ikut mati? (Tidak; yang hilang kemampuan mendeteksi gangguan.)
3. Dari mana Prometheus tahu jumlah replika? (kube-state-metrics yang membaca kube-apiserver.)
4. Kenapa backup disalin ke host? (Agar tetap ada walaupun VM atau cluster rusak/dihapus.)
5. Apa yang terjadi pada data jika Pod dihapus tetapi PVC tetap ada? (Data tetap; Pod baru memasang PVC yang sama.)

## 6. Rekap hasil

| ID | Status | Tanggal | Catatan |
|---|---|---|---|
| K6-01 … K6-12 | | | |
| TC-06 | | | |
| TC-07 | | | |
| TC-08 | | | |
| TC-12 | | | |
| TC-13 | | | |
| TC-14 | | | |
| TC-15 | | | |
