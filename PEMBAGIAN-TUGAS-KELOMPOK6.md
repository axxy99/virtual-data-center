# Pembagian Tugas Individu — Kelompok 6
## Monitoring, Security & Data Center Operations

Status per 28 November 2026. ✅ selesai di lab · ⏳ menunggu kelompok lain · 📝 dikerjakan sendiri oleh anggota

> **Kenapa file tidak dipisah per folder nama?** Soal menetapkan struktur repository bersama (`monitoring/`, `security/`, `backup-recovery/`, `testing/`, `documentation/`). Kepemilikan setiap file ditunjukkan oleh daftar di bawah ini, kepala (header) setiap file yang mencantumkan penanggung jawab, dan **commit Git atas nama masing-masing**.
>
> Bukti (screenshot dan hasil) diberi awalan nomor anggota, misalnya `33_query-M06-node-ready.png`, dan disimpan di `documentation/evidence/kelompok6/`.

---

## No. 33 — MUHAMMAD AZIZ BAIHAQI
**Tugas:** Merancang arsitektur monitoring dan menentukan metrik penting.
**Output wajib:** Diagram monitoring dan daftar metrik.

| Jenis | Folder / file |
|---|---|
| Dokumen utama | `documentation/monitoring-architecture.md` |
| Diagram | `documentation/diagrams/monitoring-architecture.png`, `.svg` |
| Skrip | `monitoring/check-metrics.sh` |
| Bukti | `documentation/evidence/kelompok6/metrics-check-*.txt`, `33_*.png` |
| Laporan insiden | `testing/incidents/INC-001-grafana-oomkilled.md`, `INC-002-chrome-ssl-error.md` |
| Refleksi | `documentation/refleksi/refleksi-33-muhammad-aziz-baihaqi.md` |
| Koordinasi kelompok | `documentation/kelompok6-design.md`, `documentation/laporan/laporan-kelompok6-draf.md`, `README-kelompok6.md`, `GIT-PANDUAN.md` |

| Status | Pekerjaan |
|---|---|
| ✅ | Diagram arsitektur, 15 metrik + PromQL, 9 aturan alert, kebutuhan resource |
| ✅ | Verifikasi metrik di lab: 14/17 query berisi data |
| ✅ | Dokumentasi troubleshooting INC-001 (OOMKilled) dan INC-002 (SSL) |
| 📝 | Screenshot `33_*` (lihat SCREENSHOT-CHECKLIST) |
| ✅ | Rancangan diperbaiki (v0.2): komponen inti monitoring di control plane — 📝 jalankan `bash lab/verify-perbaikan.sh` sebagai bukti |
| 📝 | Tulis ulang refleksi dengan kata sendiri |
| ⏳ | Konfirmasi namespace/nama Deployment ke **K5** → sesuaikan label query M-09 s.d. M-13 |
| ⏳ | Ulangi `check-metrics.sh` di sistem asli (setelah **K4** dan **K5** siap); pastikan M-03 disk terisi |

---

## No. 34 — JENIFER MAGDALENA
**Tugas:** Mengonfigurasi Prometheus dan pengumpulan metrik.
**Output wajib:** Konfigurasi Prometheus.

| Jenis | Folder / file |
|---|---|
| Folder kerja | `monitoring/prometheus/` |
| Konfigurasi | `values.yaml`, `blackbox-values.yaml`, `alert-rules.yaml`, `probe-customer-app.yaml` |
| Skrip | `install.sh` |
| Dokumen | `prometheus-design.md` |
| Bukti | `documentation/evidence/kelompok6/34_prometheus-status-*.txt`, `34_idempotency-*.txt` (sebelum: BERBEDA, sesudah: SAMA), `34_*.png` |
| Refleksi | `documentation/refleksi/refleksi-34-jenifer-magdalena.md` |

| Status | Pekerjaan |
|---|---|
| ✅ | Stack monitoring terpasang di lab, semua target UP, 9 aturan alert termuat |
| ✅ | Perbaikan OOMKilled (limit Grafana 512 Mi) dan penguncian versi chart 94.2.0; uji idempotency SAMA |
| 📝 | Screenshot Targets, Alerts, `helm list` |
| ✅ | Tabel *Catatan versi* (§8) dan penempatan komponen (§9) di `prometheus-design.md` |
| ⏳ | Pasang di cluster asli tanpa `values-lab.yaml` (setelah **K4** Ready + StorageClass) |
| ⏳ | Sesuaikan alamat probe dengan Service asli (**K5**) dan path health (**K3**) |
| ⏳ | Keputusan metrik control plane bersama **K4** (`prometheus-design.md` §5) |

---

## No. 35 — ABDUL AZIZ
**Tugas:** Membuat dashboard Grafana untuk menampilkan kondisi sistem.
**Output wajib:** Dashboard Grafana.

| Jenis | Folder / file |
|---|---|
| Folder kerja | `monitoring/grafana/` |
| Dashboard | `dashboard-sti-overview.json` (23 panel) |
| Skrip | `apply-dashboard.sh`, `create-viewer.sh` |
| Dokumen | `dashboard-design.md` |
| Bukti | `documentation/evidence/kelompok6/35_uji-dashboard-sebagai-kode-*.txt`, `35_*.png` |
| Refleksi | `documentation/refleksi/refleksi-35-abdul-aziz.md` |

| Status | Pekerjaan |
|---|---|
| ✅ | Dashboard termuat dari ConfigMap; tetap ada setelah Pod Grafana dihapus |
| 📝 | Screenshot dashboard normal, node mati, replika berubah, celah data |
| ✅ | Temuan F-07 diperbaiki: persistence Grafana aktif — 📝 bukti dari `lab/verify-perbaikan.sh` |
| ⏳ | Screenshot dashboard dengan aplikasi asli (setelah **K5** deploy) |

---

## No. 36 — ALYA SHABRINA
**Tugas:** Melakukan audit keamanan VM, container, dan Kubernetes.
**Output wajib:** Laporan audit keamanan.

| Jenis | Folder / file |
|---|---|
| Folder kerja | `security/` |
| Laporan | `audit-report.md` (33 butir checklist, 9 temuan) |
| Skrip | `run-audit.sh`, `audit-vm.sh`, `check-repo-secrets.sh`, `kube-bench/job-master.yaml`, `job-node.yaml` |
| Hasil | `security/results/20261128-135958/` |
| Bukti | `36_*.png` |
| Refleksi | `documentation/refleksi/refleksi-36-alya-shabrina.md` |

| Status | Pekerjaan |
|---|---|
| ✅ | Audit lab: Lynis 65/100, Trivy (77 CVE), kube-bench (control plane 10 FAIL, worker 2 FAIL) |
| 📝 | Screenshot ringkasan Trivy, kube-bench, Lynis, login admin/admin ditolak |
| ⏳ | Audit 3 VM asli dengan `audit-vm.sh` — SSH, firewall, swap (**K1**, **K2**) |
| ⏳ | Trivy image aplikasi asli (**K3**), kube-bench cluster asli (**K4**), cek manifest & Secret (**K5**) |
| ⏳ | Serahkan temuan F-01…F-09 ke pemiliknya, lalu periksa ulang setelah diperbaiki |

---

## No. 37 — M. FATIH ALFANANI
**Tugas:** Menyusun mekanisme backup dan recovery data.
**Output wajib:** Skrip/prosedur backup dan bukti restore.

| Jenis | Folder / file |
|---|---|
| Folder kerja | `backup-recovery/` |
| Skrip | `backup.sh`, `restore.sh`, `lib.sh` |
| Konfigurasi | `backup.env.example` (→ `backup.env` di sistem asli) |
| Dokumen | `recovery-procedure.md` |
| Bukti | `documentation/evidence/kelompok6/37_backup-log-*.txt`, `TC-14_*/`, `TC-12_*/`, `37_*.png` |
| Data backup | `backups/` (tidak di-commit) |
| Refleksi | `documentation/refleksi/refleksi-37-m-fatih-alfanani.md` |

| Status | Pekerjaan |
|---|---|
| ✅ | Backup aplikasi, snapshot etcd, ekspor objek K8s berhasil; restore TC-14 ±1 detik, data identik |
| 📝 | Screenshot TC-14 di browser (data ada → 404 → kembali) |
| ⏳ | Tentukan metode backup database asli (**K3**) dan isi `backup.env` |
| ⏳ | Salinan backup ke shared folder `/vagrant` (**K1**); jadwal cron di `dc-control` (**K4**) |

---

## No. 38 — ANWAR FAUZI
**Tugas:** Menyusun prosedur incident response dan melakukan simulasi gangguan.
**Output wajib:** Laporan insiden dan bukti pemulihan.

| Jenis | Folder / file |
|---|---|
| Prosedur | `backup-recovery/incident-response.md` (runbook RB-01 s.d. RB-06) |
| Rencana uji | `testing/kelompok6-test-plan.md` |
| Skrip | `testing/simulate.sh`, `testing/inject-fault.sh` |
| Latihan | `testing/live-challenge-latihan.md` |
| Laporan insiden | `testing/incidents/INC-20261128-*-TC-xx.md` (7 laporan) |
| Bukti | `documentation/evidence/kelompok6/TC-06_*` s.d. `TC-15_*`, `38_*.png` |
| Refleksi | `documentation/refleksi/refleksi-38-anwar-fauzi.md` |

| Status | Pekerjaan |
|---|---|
| ✅ | 7 simulasi BERHASIL (TC-06, 07, 08, 12, 13, 14, 15) dan laporan insiden terisi |
| 📝 | Isi nama petugas di setiap laporan insiden |
| 📝 | Screenshot "saat gangguan" (jalankan `simulate.sh` tanpa `NO_PAUSE`) |
| 📝 | Pimpin latihan Live Challenge bergiliran dengan `inject-fault.sh` |
| ⏳ | Ulangi simulasi di sistem asli, TC-06 dengan `vagrant halt` (**K1**, **K4**, **K5**) |
| ⏳ | TC-15 gangguan gabungan bersama dosen |

---

## Pekerjaan bersama (semua anggota)

| Folder / file | Isi | Status |
|---|---|---|
| `lab/` | Cluster latihan kind + aplikasi dummy + `run-all-evidence.sh` | ✅ |
| `documentation/evidence/kelompok6/SCREENSHOT-CHECKLIST.md` | Daftar screenshot per anggota | 📝 |
| `documentation/laporan/laporan-kelompok6-draf.md` | Draf BAB I–VI bagian K6 | ✅ draf lab, ⏳ data sistem asli |
| Repository Git | Setiap anggota commit file miliknya (`GIT-PANDUAN.md`) | 📝 |
| Video demonstrasi | Setiap anggota tampil menjelaskan bagiannya | ⏳ sistem asli |

## File tambahan 30 Nov – 1 Des (integrasi sistem asli & presentasi)

| File | Pemilik | Isi |
|---|---|---|
| `monitoring/prometheus/values-sistem-asli.yaml`, `grafana-pv.sh`, `probe-nusantara-customer.yaml` | 34 | Overlay cluster K4, PV statis Grafana, probe aplikasi K5 |
| `monitoring/grafana/dashboard-sti-overview.json` | 35 | Dashboard 23 panel (dimuat oleh `apply-dashboard.sh`) |
| `security/ufw-monitoring.sh` | 36 | Aturan firewall untuk monitoring |
| `backup-recovery/incident-response.md` | 38 | Runbook RB-01 s.d. RB-06 |
| `testing/kelompok6-test-plan.md`, `testing/live-challenge-latihan.md` | 38 | Rencana uji dan latihan Live Challenge |
| `config/sistem-asli.env`, `config/load-env.sh` | 33 (bersama) | Profil nilai sistem asli untuk semua skrip |
| `documentation/integrasi/` (cek file K1–K5, penyesuaian, pesan grup, file acuan) | 33 (bersama) | Hasil pemeriksaan & integrasi antarkelompok |
| `documentation/kelompok6-design.md`, `documentation/diagrams/` | 33 (bersama) | Desain K6 dan diagram arsitektur |
| `presentasi/demo.sh`, `presentasi/PANDUAN-PRESENTASI.md` | bersama | Demo terminal per anggota |

## Kelompok yang ditunggu — ringkas

| Kelompok | Ditunggu oleh | Untuk |
|---|---|---|
| K1 (VM) | 36, 37, 38 | Audit VM, shared folder backup, TC-06 dengan VM asli |
| K2 (Ansible) | 36 | Audit konfigurasi keamanan server |
| K3 (aplikasi & image) | 34, 36, 37 | Path health, scan image, metode backup database |
| K4 (cluster) | 33, 34, 35, 36, 37, 38 | Tempat memasang semua komponen K6 |
| K5 (deployment) | 33, 34, 35, 36, 38 | Nama Service/namespace, aplikasi yang dipantau, manifest |
