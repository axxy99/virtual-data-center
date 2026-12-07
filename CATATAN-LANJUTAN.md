# Catatan Lanjutan untuk Sesi Claude Berikutnya

Ditulis 6 Desember 2026 sebagai serah terima dari sesi sebelumnya. **Baca file ini dulu** sebelum melanjutkan.

## Konteks singkat
- Pengguna: Muhammad Aziz Baihaqi (No. 33), Kelompok 6 — Monitoring, Security & Data Center Operations,
  tugas besar praktikum Virtual Data Center (UMPRI). Anggota: 33 Aziz, 34 Jenifer Magdalena, 35 Abdul Aziz,
  36 Alya Shabrina, 37 M. Fatih Alfanani, 38 Anwar Fauzi. Pembagian file: `PEMBAGIAN-TUGAS-KELOMPOK6.md`.
- Lab latihan: cluster **kind `latihan-k6`** di MacBook (Docker Desktop), 1 control plane + 2 worker.
  Prometheus `http://localhost:30900`, Grafana `http://localhost:30300` (user `admin`, password di
  `monitoring/.grafana-admin-password` — **jangan pernah ditampilkan/di-screenshot**; salin dengan
  `pbcopy < monitoring/.grafana-admin-password`), aplikasi dummy `http://localhost:30080`.
- Sistem asli = cluster **K4** (`dc-control/worker1/worker2`, 192.168.56.10–12) dengan aplikasi K5.
  Semua nilainya di `config/sistem-asli.env`. **Belum** dijalankan di sana (belum ada akses kubectl).

## Sudah selesai
- Semua dokumen desain, konfigurasi, skrip, audit, backup/restore, runbook, 9 laporan insiden (terisi).
- Lab teruji: 7 simulasi BERHASIL; perbaikan SPOF monitoring (TC-06) dan F-07 terbukti.
- Pemeriksaan file K1–K5 + penyesuaian ke sistem asli: `documentation/integrasi/`
  (`cek-file-kelompok-1-5.md`, `penyesuaian-sistem-asli.md`, `pesan-grup-kelas.md`, `dari-kelompok-lain/`).
- Draf laporan K6: `documentation/laporan/laporan-kelompok6-draf.md`.
- Demo presentasi terminal: `presentasi/demo.sh` + `presentasi/PANDUAN-PRESENTASI.md`.

## Selesai 6 Des 2026 (sesi kedua)
- **Screenshot bukti 34/34** di `documentation/evidence/kelompok6/` — checklist sudah dicentang dan berisi catatan
  cara pengambilan. Simulasi TC-06/07/08/13/14/15 dijalankan ulang tanpa `NO_PAUSE`, semuanya BERHASIL
  (bukti teks `TC-xx_20261206-*`, laporan insiden `testing/incidents/INC-20261206-*`).
- Dashboard: tabel "Status node" diperbaiki (kolom nama node tidak lagi ikut merah) dan sudah di-apply ke Grafana.
- Password Grafana `viewer` di-reset → `monitoring/.grafana-viewer-password` (di-gitignore). Berikan ke dosen bila diminta.
- **Temuan TC-13:** Prometheus lab tanpa penyimpanan permanen → hapus Pod = seluruh riwayat metrik hilang. **Sudah diperbaiki** (23:39):
  `storageSpec` PVC 3Gi di `values.yaml`; sistem asli: PV statis `prometheus-pv` (`grafana-pv.sh`) + `values-sistem-asli.yaml` §1b.
  Uji ulang TC-13 23:44 → riwayat utuh (`INC-20261206-234419-TC-13.md`, Gambar 5.8a di draf laporan).
- Hasil uji coba duplikat dipindah ke `~/.Trash/vdc-duplikat-20261206`.
- Laporan insiden 6 Des (TC-06/07/08/13/14/15) sudah diisi dari bukti teks + screenshot. Draf lama yang masih kosong:
  `INC-20261201-111639-TC-14.md` dan `INC-20261206-220605-TC-07.md` (latihan tanpa screenshot) — boleh dihapus atau diabaikan.
- Draf laporan `documentation/laporan/laporan-kelompok6-draf.md`: 36 gambar terpasang (Gambar 3.1, 4.1–4.17, 5.1–5.18),
  tabel 5.1 ditambah hasil uji 6 Des, analisis no. 10 (persistensi Prometheus) dan saran no. 3 diperbarui.

## Belum selesai (urutan prioritas)
1. Anggota memeriksa laporan insiden 6 Des dan draf laporan; ubah kalimat yang kurang tepat dengan kata sendiri.
2. **Refleksi** `documentation/refleksi/` — draf; tiap anggota menulis ulang dengan kata sendiri (jangan ditulis Claude).
3. Kirim `documentation/integrasi/pesan-grup-kelas.md` ke grup kelas; tunggu manifest YAML, bukti, dan `DB_PATH` dari K5.
4. Jalankan di cluster K4 (`penyesuaian-sistem-asli.md` §1) setelah ada akses kubectl ke `dc-control`.
5. Git: **selesai (7 Des)** — atas keputusan pengguna, semua file anggota + laporan di-commit sekaligus oleh No. 33
   (commit `16632d2`) dan sudah di-push ke repo private https://github.com/axxy99/virtual-data-center. Paket zip per anggota
   tidak dipakai lagi (dipindah ke `~/.Trash/paket-anggota-k6-lama`). Satu zip gabungan seluruh project (bersih, tanpa password/
   `backups/`): `../virtual-data-center-kelompok6.zip`. Kontribusi tiap anggota tercatat di Lampiran laporan.
   File ini (`CATATAN-LANJUTAN.md`) sengaja tidak di-commit.
6. Video demonstrasi per anggota (bisa memakai `presentasi/demo.sh`).
7. ~~Laporan akhir gabungan seluruh kelas~~ — **tidak perlu** (kata dosen, 7 Des). Laporan cukup per kelompok:
   `documentation/laporan/laporan-kelompok6.docx` (dibuat dari file `.md`; Daftar Pustaka tidak diperlukan, sudah dihapus).

## Aturan penting
- Di lab: **jangan** `export VDC_ENV=config/sistem-asli.env` (jalankan `unset VDC_ENV`). `install.sh` menolak profil asli pada konteks `kind-*`.
- Cek kesiapan lab: `bash presentasi/demo.sh cek` → harus **SIAP PRESENTASI ✓**.
- Di zsh jangan ketik komentar `# ...` setelah perintah.
- Jangan screenshot/commit password, `backups/` (berisi data & secret di snapshot etcd), atau folder `.vagrant/`.
- Folder `file kel 1-5/` milik kelompok lain — hanya dibaca.

## Sistem terintegrasi 3 VM (7 Des 2026, malam)

- Dibangun dari file K1–K5 di `integrasi-sistem/` (README di sana). VM VirtualBox di **SSD eksternal
  "NVME 512 GB"** (`VBoxManage` machinefolder sudah diarahkan ke `/Volumes/NVME 512 GB/VirtualBox VMs`).
  Jangan cabut SSD saat VM menyala; matikan dulu: `cd integrasi-sistem && vagrant halt`.
- Shell pengguna mengatur `VAGRANT_DEFAULT_PROVIDER=qemu` → selalu pakai `--provider=virtualbox` atau `source integrasi-sistem/env.sh`.
- 9 entri VM VirtualBox lama yang file-nya sudah tidak ada dihapus dari daftar (cadangan VirtualBox.xml di scratchpad sesi).
- Terminal: `source integrasi-sistem/env.sh` → `bash presentasi/demo.sh cek` = SIAP PRESENTASI.
  Grafana http://192.168.56.10:30300 (password: `monitoring/.grafana-admin-password-asli`), Prometheus :30900, aplikasi http://192.168.56.11:30080.
- Hasil: Ansible idempoten (changed=0), 15 metrik, audit, backup + cron di dc-control, TC-06/07/08/12/13/14 BERHASIL.
  Laporan §4.9, Tabel 5.1/5.2, Gambar 4.18–4.26 dan 5.6a. Belum di-commit saat catatan ini ditulis.
