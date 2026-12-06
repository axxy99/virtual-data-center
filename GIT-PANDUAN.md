# Panduan Git Kelompok 6

Tujuan: semua file Kelompok 6 tersimpan di Git, dan **setiap anggota punya commit atas namanya sendiri** sebagai bukti pekerjaan individu (Bagian D dan O soal).

> Jika repository bersama 6 kelompok sudah dibuat, gunakan repository itu dan kerjakan di branch `kelompok6`. Jika belum, mulai dengan repository Kelompok 6 sendiri, lalu gabungkan nanti.

## 1. Koordinator (No. 33) — membuat repository

1. Buat repository **private** di GitHub, misalnya `virtual-data-center`, tanpa README.
2. Di Terminal:
   ```bash
   cd ~/Documents/"tugas besar praktikum"/virtual-data-center
   git init -b main
   git config user.name  "Muhammad Aziz Baihaqi"
   git config user.email "<email GitHub Anda>"
   ```
3. Commit **hanya file bersama dan file milik No. 33**:
   ```bash
   git add .gitignore README-kelompok6.md GIT-PANDUAN.md lab/ \
           documentation/kelompok6-design.md documentation/monitoring-architecture.md \
           documentation/diagrams/ monitoring/check-metrics.sh \
           documentation/laporan/ testing/kelompok6-test-plan.md \
           testing/incidents/INC-001-grafana-oomkilled.md testing/incidents/INC-002-chrome-ssl-error.md \
           documentation/evidence/kelompok6/SCREENSHOT-CHECKLIST.md \
           documentation/refleksi/refleksi-33-muhammad-aziz-baihaqi.md
   git commit -m "k6(monitoring): arsitektur monitoring, daftar metrik, lab latihan"
   git remote add origin https://github.com/<username>/virtual-data-center.git
   git push -u origin main
   ```
4. GitHub → **Settings → Collaborators** → undang 5 anggota lain.
5. Kirim file milik anggota lain kepada masing-masing (zip lewat WhatsApp/Drive) — **jangan di-commit oleh koordinator**.

Periksa sebelum push: `git status` tidak boleh memuat `backups/` atau `monitoring/.grafana-admin-password` (sudah dikecualikan `.gitignore`).

## 2. Setiap anggota — commit bagiannya sendiri

```bash
git clone https://github.com/<username>/virtual-data-center.git
cd virtual-data-center
git config user.name  "<Nama Lengkap>"
git config user.email "<email GitHub>"
# salin file milik Anda dari zip ke folder yang sama, lalu:
git add <file-file milik Anda>
git commit -m "k6(<bagian>): <apa yang dikerjakan>"
git pull --rebase
git push
```

| No | File yang di-commit sendiri | Contoh pesan commit |
|---|---|---|
| 34 Jenifer | `monitoring/prometheus/` (semua), `documentation/refleksi/refleksi-34-*.md` | `k6(prometheus): konfigurasi values, alert, probe` |
| 35 Abdul Aziz | `monitoring/grafana/` (semua), `documentation/refleksi/refleksi-35-*.md` | `k6(grafana): dashboard STI overview sebagai kode` |
| 36 Alya | `security/` (semua), `documentation/refleksi/refleksi-36-*.md` | `k6(security): skrip dan checklist audit` |
| 37 Fatih | `backup-recovery/backup.sh`, `restore.sh`, `lib.sh`, `backup.env.example`, `recovery-procedure.md`, refleksi-37 | `k6(backup): skrip backup restore dan prosedur` |
| 38 Anwar | `backup-recovery/incident-response.md`, `testing/simulate.sh`, `testing/inject-fault.sh`, `testing/live-challenge-latihan.md`, refleksi-38 | `k6(incident): runbook dan simulasi gangguan` |

## 3. Commit berikutnya (bukti kerja berkelanjutan)

Setiap kali menjalankan lab atau memperbarui dokumen, commit hasilnya:

```bash
git add documentation/evidence/kelompok6/33_*      # screenshot dan hasil milik sendiri
git commit -m "k6(monitoring): bukti verifikasi metrik M-01 s.d. M-15"
git push
```

Format pesan commit: `k6(<bagian>): <perubahan>` — bagian: `monitoring`, `prometheus`, `grafana`, `security`, `backup`, `incident`, `docs`.

## 4. Aturan singkat

- `git pull --rebase` sebelum mulai bekerja dan sebelum `push`.
- Satu commit = satu perubahan yang jelas; hindari commit "update" tanpa keterangan.
- Jangan pernah commit password, token, file backup, atau screenshot yang memuat password.
- Jika terjadi konflik, selesaikan bersama pemilik file.
