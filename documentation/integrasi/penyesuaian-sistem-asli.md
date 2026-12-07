# Penyesuaian Kelompok 6 ke Sistem Asli

| | |
|---|---|
| **Tanggal** | 30 November 2026, diperbarui 1 Desember 2026 (handover K5) |
| **Dasar** | `cek-file-kelompok-1-5.md` dan file acuan di `dari-kelompok-lain/` |
| **Status** | **Dijalankan 7 Desember 2026** di sistem terintegrasi 3 VM Vagrant yang dibangun dari file K1–K5 (`integrasi-sistem/`): monitoring, audit, backup, dan TC-06/07/08/12/13/14 berhasil. Cluster milik K4 sendiri belum diakses |

Semua penyesuaian dikumpulkan dalam **satu profil**: `config/sistem-asli.env`.
Tanpa profil itu, semua skrip tetap memakai nilai lab kind, jadi latihan di Mac tidak berubah.

## 1. Cara memakai

Dari folder repo, di mesin yang punya `kubectl` ke cluster asli (mis. `dc-control`):

```bash
export VDC_ENV=config/sistem-asli.env

# Sekali di setiap node (atau lewat Ansible) — lihat §3
sudo bash security/ufw-monitoring.sh            # lihat rencana
sudo bash security/ufw-monitoring.sh --apply    # terapkan

bash monitoring/prometheus/install.sh   # + PV Grafana, overlay asli, probe aplikasi asli
bash monitoring/grafana/apply-dashboard.sh
bash monitoring/grafana/create-viewer.sh
bash monitoring/check-metrics.sh        # bukti M-01..M-15 untuk namespace nusantara
bash backup-recovery/backup.sh all      # backup SQLite + etcd + objek
bash security/run-audit.sh              # Trivy image aplikasi asli
bash testing/simulate.sh TC-14          # backup → hapus data uji → restore (otomatis)
```

> ⚠️ **Jangan** memakai profil ini di terminal yang `kubectl`-nya mengarah ke lab kind.
> `export VDC_ENV=...` berlaku untuk seluruh sesi terminal; setelah selesai jalankan `unset VDC_ENV`.
> Sejak 30 Nov 21:30 `install.sh` dan `grafana-pv.sh` menolak profil asli bila konteks kubectl `kind-*`
> (insiden: helm upgrade lab gagal karena PVC Grafana lab tidak bisa diubah ke StorageClass `vdc-monitoring-local`).

## 2. Apa yang disesuaikan

| No | Kebutuhan dari kelompok lain | Nilai serah terima | File K6 yang diubah/dibuat |
|---|---|---|---|
| 1 | Target probe `/health` (K5) | `http://nusantara-customer-service.default.svc.cluster.local:8080/health` | **baru** `monitoring/prometheus/probe-nusantara-customer.yaml` |
| 2 | Alert aplikasi | job `nusantara-customer-health` | `alert-rules.yaml`: `AppEndpointDown` mencakup lab dan aplikasi asli |
| 3 | Dashboard | namespace `default`, deployment `nusantara-customer` | `dashboard-sti-overview.json`: nilai awal variabel (lab juga `default`; deployment lab `customer-app` dipilih otomatis karena Grafana memilih opsi pertama bila nilai tidak ada) |
| 4 | Backup aplikasi (K3 + K5) | SQLite `/app/data/customers.db`, namespace `default`, label `app=nusantara-customer`, container `customer-app` | `lib.sh`, `backup.sh`, `restore.sh`: mode baru **`APP_STORAGE=sqlite`** memakai SQLite Online Backup API lewat `python3` di container (image tidak punya CLI `sqlite3`); cek `integrity_check`; restore menyimpan dulu kondisi lama (`pre-restore-*.db`) |
| 5 | Simulasi TC-14 | data SQLite | `simulate.sh`: TC-14 otomatis untuk SQLite (3 baris uji `@uji-tc14.test`) |
| 6 | Storage Grafana (K4: tanpa StorageClass dinamis) | PV statis hostPath | **baru** `grafana-pv.sh` (deteksi otomatis node control plane, `dc-*` atau `vdc-*`) + `values-sistem-asli.yaml` |
| 6b | Storage Prometheus (temuan TC-13, 6 Des) | PV statis hostPath `prometheus-pv` 3Gi di `/mnt/vdc-storage/prometheus` | `grafana-pv.sh` membuat PV kedua; `values-sistem-asli.yaml` §1b: `storageSpec` + initContainer `chown 1000:2000` (diperiksa `helm template` 6 Des, belum di K4) |
| 7 | Bentrok port 9100 (node_exporter Docker K2) | K2/K3 memakai 9100 | `values-sistem-asli.yaml`: node-exporter K6 → **9101** |
| 8 | Firewall UFW (role security K2/K3) | default deny incoming | **baru** `security/ufw-monitoring.sh` |
| 9 | Audit image (K5) | `docker.io/zakiafwanda/nusantara-customer:v1.0.0` | `config/sistem-asli.env` → `IMAGES` untuk `run-audit.sh` |
| 10 | Pengaman latihan | — | `inject-fault.sh` hanya berjalan bila konteks kubectl `kind-*` (aplikasi asli juga di namespace `default`) |
| 11 | Profil terpusat | — | **baru** `config/sistem-asli.env`, `config/load-env.sh`; dibaca `install.sh`, `check-metrics.sh`, `run-audit.sh`, `create-viewer.sh`, `lib.sh` (→ `backup.sh`, `restore.sh`, `simulate.sh`) |
| 12 | Izin folder Prometheus (ditemukan 7 Des di 3 VM) | subPath `prometheus-db` dibuat kubelet sesudah `chown` | `values-sistem-asli.yaml`: initContainer `mkdir -p /prometheus/prometheus-db && chown …` |
| 13 | Password Grafana lab vs asli | Satu file dipakai keduanya | `GRAFANA_PASSWORD_FILE` (asli: `monitoring/.grafana-admin-password-asli`) |
| 14 | Mesin Vagrant K1 bernama `worker1/worker2` | `simulate.sh` TC-06 memakai nama node | `vagrant halt ${WORKER#dc-}` (bisa ditimpa `VAGRANT_MACHINE`) |

Uji yang sudah dilakukan (statis, tanpa cluster): `bash -n` semua skrip, parse YAML/JSON,
uji fungsi backup/restore SQLite dengan database contoh berskema sama dengan `app.py` K3
(backup → hapus → restore → data kembali; input bukan SQLite ditolak; file DB tidak ada → tidak membuat DB kosong),
`helm template` chart 94.2.0 dengan `values.yaml` + `values-sistem-asli.yaml` di Mac (30 Nov 21:26: keluar `storageClassName: vdc-monitoring-local`, port/targetPort/`--web.listen-address` 9101),
dan pemeriksaan kunci values chart 94.2.0 (`prometheus-node-exporter.service.port/targetPort`,
`grafana.persistence.storageClassName`, `grafana.initChownData`).

## 3. Catatan UFW

Laptop host (192.168.56.1) sudah bisa membuka Grafana/Prometheus karena role K2 mengizinkan
semua port dari `192.168.56.0/24`. Yang berisiko adalah Prometheus (Pod `10.244.x.x`) membaca
node-exporter di **node tempat Prometheus sendiri berjalan**: paket masuk ke chain INPUT dengan IP Pod
sebagai sumber dan ditolak *default deny*. Gejala: `up{job="node-exporter"} == 0` hanya untuk
control plane. `ufw-monitoring.sh` mengizinkan `10.244.0.0/16` ke port 9100/9101. Pastikan dengan
`bash monitoring/check-metrics.sh` setelah instalasi.

## 4. Masih menunggu

| Hal | Dampak ke K6 | Yang perlu dilakukan setelahnya |
|---|---|---|
| Konfirmasi kelas: cluster resmi = K4 | K5 sudah men-deploy di cluster K4, jadi praktis sudah ditentukan | `VAGRANT_DIR` untuk TC-06; jalankan `audit-vm.sh` di node `dc-*` |
| File manifest K5 | Handover sudah menyebut identitas; file YAML belum ada | Bandingkan dengan `config/sistem-asli.env` saat diterima |
| Nilai `DB_PATH` di ConfigMap K5 | Lokasi file SQLite untuk backup | Asumsi `/app/data/customers.db`; cek `kubectl get cm nusantara-customer-config -o yaml` |
| Satu image & tag (K3 vs K5) | Target audit Trivy | Sekarang `zakiafwanda:v1.0.0` (yang berjalan); ubah `IMAGES` bila berganti |
| RAM control plane (A: 4 GB / B: 3 GB) | Penempatan monitoring | Jika B: hapus `nodeSelector` control plane di `values.yaml` dan uji ulang TC-06 |
| 2 replika di SQLite + PV hostPath `dc-worker1` | Mematikan `dc-worker1` = aplikasi mati total; `AppEndpointDown` menyala — sesuai harapan | Catat di laporan; TC-06 bawaan memilih worker yang tidak menjalankan aplikasi |
