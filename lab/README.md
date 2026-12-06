# Panduan Lab Latihan Kelompok 6 (macOS)

Lab ini membuat cluster Kubernetes 3 node di dalam Docker (kind) beserta aplikasi dummy, sehingga seluruh pekerjaan No. 33–38 dapat dikerjakan dan dibuktikan **tanpa menunggu kelompok lain**. Setelah cluster asli dari Kelompok 4 siap, file yang sama dipakai di sistem asli (lihat §6).

## 1. Persiapan (sekali saja)

1. Pasang **Docker Desktop**, buka aplikasinya, lalu atur **Settings → Resources → Memory ≥ 6 GB**, **CPU ≥ 4**.
2. Pasang Homebrew bila belum ada (https://brew.sh), kemudian di Terminal:
   ```bash
   brew install kind kubectl helm trivy
   ```
3. Masuk ke folder proyek:
   ```bash
   cd ~/Documents/"tugas besar praktikum"/virtual-data-center
   ```

## 2. Pasang lab

```bash
bash lab/setup-lab.sh
```

Proses pertama memakan waktu ±10–15 menit (mengunduh image). Di akhir, skrip menampilkan alamat dan password Grafana.

| Layanan | Alamat |
|---|---|
| Aplikasi dummy | http://localhost:30080 (`/health`, `/pelanggan.csv`) |
| Prometheus | http://localhost:30900 |
| Grafana | http://localhost:30300 (user `admin`, password di `monitoring/.grafana-admin-password`) |

## 3. Pekerjaan dan bukti per anggota

Simpan screenshot di `documentation/evidence/kelompok6/` dengan nama yang jelas, misalnya `33_prometheus-query-M01.png`.

### No. 33 — Muhammad Aziz Baihaqi (arsitektur & metrik)
```bash
bash monitoring/check-metrics.sh
```
- Hasil: tabel M-01 s.d. M-15 beserta jumlah seri data, tersimpan otomatis di `documentation/evidence/kelompok6/metrics-check-*.txt`.
- Screenshot: Prometheus → Graph untuk beberapa query penting (M-01, M-06, M-09, M-11).
- Dokumen: `documentation/monitoring-architecture.md`, diagram `documentation/diagrams/monitoring-architecture.png`.

### No. 34 — Jenifer Magdalena (Prometheus)
- File: `monitoring/prometheus/values.yaml`, `alert-rules.yaml`, `probe-customer-app.yaml`, `install.sh`.
- Screenshot: Prometheus → **Status → Targets** (semua UP) dan **Alerts** (aturan `sti-vdc.*` termuat).
- Uji idempotency: jalankan ulang `EXTRA_VALUES=lab/values-lab.yaml bash monitoring/prometheus/install.sh` → `kubectl -n monitoring get pods` menunjukkan Pod tidak dibuat ulang (umur Pod tetap).

### No. 35 — Abdul Aziz (Grafana)
- File: `monitoring/grafana/dashboard-sti-overview.json`, `apply-dashboard.sh`, `create-viewer.sh`.
- Screenshot: dashboard **STI Digital Services — Data Center Overview** saat normal.
- Uji dashboard sebagai kode: `kubectl -n monitoring delete pod -l app.kubernetes.io/name=grafana` → setelah Pod baru jalan, dashboard tetap ada.
- Jika dashboard diubah di UI: Export JSON → timpa file JSON → `bash monitoring/grafana/apply-dashboard.sh` → commit.

### No. 36 — Alya Shabrina (audit keamanan)
```bash
bash security/run-audit.sh
docker exec -i latihan-k6-worker bash -s < security/audit-vm.sh > security/results/vm-latihan-worker.txt
```
- Hasil di `security/results/<waktu>/`: Trivy image & config, kube-bench, pemeriksaan objek Kubernetes, Grafana, repository.
- Isi tabel checklist dan temuan di `security/audit-report.md` dari file hasil tersebut.

### No. 37 — M. Fatih Alfanani (backup & recovery)
```bash
bash backup-recovery/backup.sh all          # data aplikasi + snapshot etcd + objek K8s
bash backup-recovery/restore.sh list
bash testing/simulate.sh TC-14              # bukti hapus data → restore
```
- Backup tersimpan di `backups/` (tidak di-commit), log di `backups/backup.log`.
- Bukti: folder `documentation/evidence/kelompok6/TC-14_*` dan screenshot data sebelum/hilang/kembali.

### No. 38 — Anwar Fauzi (incident response)
```bash
bash testing/simulate.sh TC-07   # Pod dihapus
bash testing/simulate.sh TC-08   # replika 1 lalu kembali
bash testing/simulate.sh TC-06   # worker mati
bash testing/simulate.sh TC-12   # data tetap ada setelah Pod direstart
bash testing/simulate.sh TC-13   # monitoring dihentikan
bash testing/simulate.sh TC-15   # gangguan gabungan
```
- Setiap simulasi menyimpan bukti sebelum/saat/sesudah dan membuat draf laporan di `testing/incidents/INC-*.md`. Lengkapi bagian bertanda *isi*.
- Skrip berhenti di setiap titik penting: ambil screenshot Grafana saat diminta.

## 4. Catatan khusus lab kind

- PVC di kind memakai provisioner `local-path`, sehingga kedua replika aplikasi dummy berada di **node yang sama**. Pada TC-06, skrip otomatis mematikan worker yang **tidak** menjalankan aplikasi agar terlihat layanan tetap berjalan. Untuk melihat dampak ketika node aplikasi mati: `WORKER=<nama-node-aplikasi> bash testing/simulate.sh TC-06`.
- `lab/values-lab.yaml` mematikan mount root filesystem node-exporter karena tidak didukung Docker Desktop. Akibatnya metrik disk (M-03) menunjukkan disk container node, bukan disk Mac.
- M-15 (pemakaian PVC) kosong di kind karena `local-path` tidak melaporkan statistik volume.

## 5. Mematikan dan membuat ulang

```bash
bash lab/teardown-lab.sh    # hapus cluster
bash lab/setup-lab.sh       # buat ulang dari nol (bukti bahwa konfigurasi dapat direproduksi)
```

Docker Desktop boleh ditutup saat tidak dipakai; cluster ikut berhenti dan dapat dinyalakan lagi dengan membuka Docker Desktop.

## 6. Pindah ke sistem asli (minggu 4–5)

| Langkah | Perintah di sistem asli |
|---|---|
| Konfirmasi nama aplikasi dengan K5 | Ubah target di `monitoring/prometheus/probe-customer-app.yaml` bila perlu |
| Pasang monitoring | `bash monitoring/prometheus/install.sh` (**tanpa** `EXTRA_VALUES`) |
| Dashboard & viewer | `bash monitoring/grafana/apply-dashboard.sh` dan `GRAFANA_URL=http://192.168.56.11:30300 bash monitoring/grafana/create-viewer.sh` |
| Cek metrik | `PROM_URL=http://192.168.56.11:30900 APP_NS=<ns> bash monitoring/check-metrics.sh` |
| Backup | Salin `backup-recovery/backup.env.example` → `backup.env`, sesuaikan dengan aplikasi K3, jalankan di `dc-control` |
| Audit | `IMAGES=<image-K3> APP_NS=<ns> GRAFANA_URL=... bash security/run-audit.sh`; `audit-vm.sh` di setiap VM |
| Simulasi | `VAGRANT_DIR=<folder Vagrantfile> PROM_URL=... GRAFANA_URL=... bash testing/simulate.sh TC-06` |

Aplikasi dummy (`lab/dummy-app.yaml`) **tidak** dipasang di sistem asli.
