# Kelompok 6 — Monitoring, Security & Data Center Operations

Paket kerja Kelompok 6 untuk proyek Virtual Data Center STI Digital Services. Struktur folder mengikuti struktur repository bersama yang disarankan soal, sehingga dapat langsung disalin ke repository Git bersama.

## Mulai cepat (lab latihan di laptop)

```bash
brew install kind kubectl helm trivy     # + Docker Desktop
bash lab/setup-lab.sh
```

Panduan lengkap, termasuk bukti yang harus dikumpulkan tiap anggota: [`lab/README.md`](lab/README.md).

Kumpulkan semua bukti teks sekaligus (±30–40 menit), lalu ambil screenshot sesuai checklist:

```bash
bash lab/run-all-evidence.sh
```

## Sistem asli (cluster kelas)

Semua nilai hasil serah terima K1–K4 dikumpulkan di `config/sistem-asli.env`:

```bash
export VDC_ENV=config/sistem-asli.env
bash monitoring/prometheus/install.sh
```

Rincian penyesuaian dan hal yang masih menunggu: `documentation/integrasi/penyesuaian-sistem-asli.md`.
File acuan kelompok lain: `documentation/integrasi/dari-kelompok-lain/`.

## Dokumen pendukung

| File | Isi |
|---|---|
| `GIT-PANDUAN.md` | Cara membuat repository dan commit per anggota |
| `documentation/evidence/kelompok6/SCREENSHOT-CHECKLIST.md` | Daftar screenshot wajib per anggota |
| `documentation/refleksi/refleksi-3x-*.md` | Draf jawaban refleksi Bagian P (tulis ulang dengan kata sendiri) |
| `documentation/laporan/laporan-kelompok6-draf.md` | Draf bab laporan akhir bagian Kelompok 6 |
| `testing/incidents/INC-001…, INC-002…` | Laporan insiden troubleshooting nyata saat instalasi |
| `testing/inject-fault.sh`, `testing/live-challenge-latihan.md` | Alat dan panduan latihan Live Challenge |

## Isi per anggota

| No | Anggota | Dokumen | File kerja (konfigurasi / skrip) |
|---|---|---|---|
| 33 | Muhammad Aziz Baihaqi | `documentation/monitoring-architecture.md` | `documentation/diagrams/monitoring-architecture.svg/.png`, `monitoring/check-metrics.sh` |
| 34 | Jenifer Magdalena | `monitoring/prometheus/prometheus-design.md` | `monitoring/prometheus/values.yaml`, `blackbox-values.yaml`, `alert-rules.yaml`, `probe-customer-app.yaml`, `install.sh` |
| 35 | Abdul Aziz | `monitoring/grafana/dashboard-design.md` | `monitoring/grafana/dashboard-sti-overview.json`, `apply-dashboard.sh`, `create-viewer.sh` |
| 36 | Alya Shabrina | `security/audit-report.md` | `security/run-audit.sh`, `audit-vm.sh`, `check-repo-secrets.sh`, `kube-bench/` |
| 37 | M. Fatih Alfanani | `backup-recovery/recovery-procedure.md` | `backup-recovery/backup.sh`, `restore.sh`, `lib.sh`, `backup.env.example` |
| 38 | Anwar Fauzi | `backup-recovery/incident-response.md`, `testing/kelompok6-test-plan.md` | `testing/simulate.sh` (membuat `testing/incidents/INC-*.md`) |
| Semua | — | `documentation/kelompok6-design.md` | `lab/` (cluster latihan kind + aplikasi dummy) |

## Lokasi bukti

| Bukti | Lokasi |
|---|---|
| Hasil verifikasi metrik | `documentation/evidence/kelompok6/metrics-check-*.txt` |
| Bukti simulasi TC (teks sebelum/saat/sesudah) | `documentation/evidence/kelompok6/TC-xx_*/` |
| Screenshot | `documentation/evidence/kelompok6/` (diambil manual) |
| Laporan insiden | `testing/incidents/INC-*.md` |
| Hasil audit | `security/results/<waktu>/` |
| File backup | `backups/` (tidak di-commit; berisi data) |

Tanda **⚠️ PERLU KONFIRMASI** di dalam dokumen menandai nilai yang masih asumsi dan harus disepakati dengan kelompok lain.

Setiap anggota meng-commit file miliknya sendiri dan wajib mampu menjelaskan isinya saat ujian individu dan Live Challenge.
