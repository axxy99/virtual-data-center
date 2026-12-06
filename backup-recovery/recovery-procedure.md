# Kebijakan dan Prosedur Backup & Recovery

| | |
|---|---|
| **Penanggung jawab** | No. 37 — M. Fatih Alfanani |
| **Kelompok** | 6 — Monitoring, Security & Data Center Operations |
| **Versi** | v0.1 (desain) — 24 November 2026 |
| **Skenario uji terkait** | TC-12 (persistent storage), TC-14 (backup dan restore), TC-15 (gangguan gabungan) |

---

## 1. Tujuan

Menjamin data penting STI Digital Services dapat dipulihkan jika terhapus, rusak, atau hilang karena kegagalan Pod, node, maupun kesalahan manusia.

## 2. Apa yang dicadangkan

| ID | Data | Lokasi asli | Metode backup | Prioritas |
|---|---|---|---|---|
| B-01 | **Data pelanggan aplikasi** | Database / PVC aplikasi (K3, K5) | Dump database atau arsip `tar` isi PVC | Kritis |
| B-02 | **State cluster Kubernetes** | etcd di `dc-control` | `etcdctl snapshot save` | Tinggi |
| B-03 | Objek Kubernetes aktif | kube-apiserver | `kubectl get … -o yaml` (ekspor) | Sedang |
| B-04 | Konfigurasi (Vagrantfile, Ansible, Dockerfile, manifest, dashboard) | Repository Git | Git (sudah terversi, tidak perlu backup terpisah) | Tinggi |
| B-05 | Data metrik Prometheus | PVC Prometheus | **Tidak dicadangkan** — data metrik dapat dikumpulkan ulang; retensi hanya 3 hari | Rendah |

⚠️ PERLU KONFIRMASI dengan K3: jenis penyimpanan data aplikasi menentukan metode B-01 (lihat §5.1).

## 3. Target pemulihan

| Ukuran | Target | Arti |
|---|---|---|
| **RPO** (Recovery Point Objective) | ≤ 24 jam (≤ 1 jam saat demonstrasi, dengan backup manual sebelum uji) | Data maksimal yang boleh hilang |
| **RTO** (Recovery Time Objective) | ≤ 15 menit untuk data aplikasi; ≤ 60 menit untuk cluster | Waktu maksimal sampai layanan normal kembali |

## 4. Jadwal, lokasi, dan retensi

| Data | Jadwal | Lokasi penyimpanan | Retensi |
|---|---|---|---|
| B-01 | Harian 01:00 (cron di `dc-control`) + manual sebelum setiap demonstrasi/uji | `/backup/app/` di `dc-control` **dan** salinan ke shared folder host `/vagrant/backups/app/` | 7 file terakhir |
| B-02 | Harian 01:30 + sebelum perubahan besar pada cluster | `/backup/etcd/` dan `/vagrant/backups/etcd/` | 3 file terakhir |
| B-03 | Harian 01:45 | `/backup/k8s-objects/` dan `/vagrant/backups/k8s-objects/` | 3 file terakhir |

Penerapan prinsip **3-2-1** yang disederhanakan untuk praktikum:

- **3 salinan:** data asli, backup di VM, dan salinan di laptop host.
- **2 media:** disk VM dan disk host.
- **1 di luar cluster:** shared folder host, sehingga backup tetap ada walaupun seluruh VM dihapus (`vagrant destroy`).

Folder `backups/` dimasukkan ke `.gitignore` karena berisi data pelanggan. ⚠️ PERLU KONFIRMASI dengan K1 (No. 5 — Ade Fikri Wicaksono) bahwa shared folder `/vagrant` aktif di `dc-control`.

## 5. Prosedur backup

### 5.1 B-01 — Data aplikasi (pilih sesuai teknologi K3)

**Aplikasi asli: Nusantara Customer (K3) — SQLite `/app/data/customers.db`** *(dipakai saat ini)*

Persiapan sekali di `dc-control`: `sudo mkdir -p /backup && sudo chown vagrant:vagrant /backup`.

```bash
export VDC_ENV=config/sistem-asli.env
bash backup-recovery/backup.sh app          # hasil: /backup/app/app-<waktu>.db + .sha256
bash backup-recovery/restore.sh app -y      # restore backup terbaru
```

Skrip memakai SQLite Online Backup API melalui `python3` di dalam container (image
`python:3.12-slim` tidak punya CLI `sqlite3`). Cara ini konsisten walaupun aplikasi sedang
menulis — berbeda dengan menyalin file `.db` mentah yang bisa menghasilkan salinan rusak.
Hasil diperiksa dengan `PRAGMA integrity_check`. Sebelum restore, kondisi database saat itu
disimpan sebagai `pre-restore-<waktu>.db` sehingga restore yang keliru dapat dibatalkan.

**Jika memakai PostgreSQL:**
```bash
kubectl -n <ns> exec deploy/<postgres> -- pg_dump -U <user> -d <db> \
  > /backup/app/app-$(date +%F_%H%M).sql
```

**Jika memakai MySQL / MariaDB:**
```bash
kubectl -n <ns> exec deploy/<mysql> -- sh -c 'mysqldump -u root -p"$MYSQL_ROOT_PASSWORD" <db>' \
  > /backup/app/app-$(date +%F_%H%M).sql
```

**Jika memakai file biasa di PVC (lab kind: aplikasi dummy):**
```bash
POD=$(kubectl -n <ns> get pod -l app=customer-app -o jsonpath='{.items[0].metadata.name}')
kubectl -n <ns> exec "$POD" -- tar czf - -C <path-data> . \
  > /backup/app/app-$(date +%F_%H%M).tgz
```

Langkah setelah backup:
1. Buat checksum: `sha256sum <file> > <file>.sha256`.
2. Salin ke host: `cp <file>* /vagrant/backups/app/`.
3. Hapus file lebih lama dari retensi: `ls -1t /backup/app/app-* | tail -n +15 | xargs -r rm` (7 backup × 2 file).
4. Catat hasil di `/backup/backup.log` (tanggal, nama file, ukuran, status).

### 5.2 B-02 — Snapshot etcd

Pada cluster kubeadm, etcd berjalan sebagai static Pod dan image-nya sudah berisi `etcdctl`:

```bash
kubectl -n kube-system exec etcd-dc-control -- etcdctl \
  --endpoints=https://127.0.0.1:2379 \
  --cacert=/etc/kubernetes/pki/etcd/ca.crt \
  --cert=/etc/kubernetes/pki/etcd/server.crt \
  --key=/etc/kubernetes/pki/etcd/server.key \
  snapshot save /var/lib/etcd/snapshot-$(date +%F).db

# /var/lib/etcd di dalam Pod = /var/lib/etcd di node dc-control
sudo mv /var/lib/etcd/snapshot-*.db /backup/etcd/
sudo cp /backup/etcd/snapshot-*.db /vagrant/backups/etcd/
```

Verifikasi snapshot memakai `etcdutl snapshot status <file> -w table` (atau `etcdctl snapshot status` pada versi etcd lama).

### 5.3 B-03 — Ekspor objek Kubernetes

```bash
kubectl get deploy,svc,ingress,configmap,secret,pvc -n <ns> -o yaml \
  > /backup/k8s-objects/app-objects-$(date +%F).yaml
```

File ini berisi Secret, sehingga disimpan dengan izin `chmod 600` dan tidak di-commit ke Git.

### 5.4 Otomatisasi

Semua langkah di atas sudah digabung dalam skrip `backup-recovery/backup.sh` (restore: `restore.sh`, konfigurasi: `backup.env`) dan dijadwalkan dengan cron di `dc-control`:

```cron
0 1 * * *  /opt/sti/backup-recovery/backup.sh app     >> /backup/cron.log 2>&1
30 1 * * * /opt/sti/backup-recovery/backup.sh etcd    >> /backup/cron.log 2>&1
45 1 * * * /opt/sti/backup-recovery/backup.sh objects >> /backup/cron.log 2>&1
```

Alternatif: Kubernetes CronJob. Cron di node dipilih karena lebih sederhana dan langsung memiliki akses ke shared folder host.

## 6. Prosedur restore

### 6.1 Restore data aplikasi (TC-14)

| Langkah | Tindakan | Perintah / bukti |
|---|---|---|
| 1 | Pastikan insiden: data memang hilang/rusak | Screenshot aplikasi atau query database |
| 2 | Pilih file backup terbaru yang valid | `ls -lt /backup/app/`, lalu `sha256sum -c <file>.sha256` |
| 3 | (Opsional) hentikan sementara penulisan data | `kubectl scale deploy customer-app --replicas=0` |
| 4 | Pulihkan data | PostgreSQL: `kubectl exec -i deploy/<postgres> -- psql -U <user> -d <db> < <file>.sql` · File/PVC: `kubectl exec -i <pod> -- tar xzf - -C <path-data> < <file>.tgz` |
| 5 | Jalankan kembali aplikasi | `kubectl scale deploy customer-app --replicas=2` |
| 6 | Verifikasi | Data tampil kembali di aplikasi; `probe_success` = 1 di Grafana |
| 7 | Catat | Isi laporan insiden (`incident-response.md` §6) |

Catatan: restore PostgreSQL dari `pg_dump` ke database yang masih berisi tabel lama dapat menimbulkan konflik. Untuk restore penuh, kosongkan tabel terkait terlebih dahulu atau buat dump dengan opsi `--clean`.

### 6.2 Restore objek Kubernetes

```bash
kubectl apply -f /backup/k8s-objects/app-objects-<tanggal>.yaml
```

Cara utama tetap memakai manifest di Git (`kubectl apply -f kubernetes/`). Ekspor B-03 hanya cadangan jika manifest di Git tidak sesuai dengan kondisi terakhir.

### 6.3 Restore etcd (pemulihan bencana)

Restore etcd **mengganti seluruh state cluster** dan hanya dilakukan jika cluster rusak total. Langkah ini **didemonstrasikan di cluster latihan**, bukan pada cluster bersama, kecuali disetujui dosen dan K4.

1. Pindahkan manifest static Pod `kube-apiserver.yaml` dan `etcd.yaml` dari `/etc/kubernetes/manifests/` ke folder sementara agar keduanya berhenti.
2. Pulihkan snapshot ke direktori baru: `etcdutl snapshot restore <snapshot.db> --data-dir /var/lib/etcd-restore`.
3. Ubah `hostPath` volume data di `etcd.yaml` menjadi `/var/lib/etcd-restore`.
4. Kembalikan kedua manifest ke `/etc/kubernetes/manifests/`; tunggu kubelet menjalankan ulang.
5. Verifikasi: `kubectl get nodes`, `kubectl get pods -A`.

## 7. Pengujian backup

Backup yang tidak pernah diuji dianggap belum ada. Jadwal uji:

| Uji | Frekuensi | Bukti |
|---|---|---|
| Restore data aplikasi (TC-14) | Setiap minggu mulai minggu 5 dan saat demonstrasi | Screenshot sebelum hapus, sesudah hapus, sesudah restore |
| Verifikasi checksum file backup | Setiap backup | Isi `backup.log` |
| Data tetap ada setelah Pod direstart (TC-12) | Minggu 5 | Screenshot data sebelum dan sesudah `kubectl delete pod` |
| Restore etcd | Sekali di cluster latihan | Rekaman terminal |

## 8. Dampak ke kelompok lain

- Jika backup gagal, data pelanggan aplikasi K3/K5 tidak dapat dipulihkan setelah insiden.
- Restore data memerlukan aplikasi dihentikan sebentar, sehingga layanan K5 tidak tersedia selama proses restore (target ≤ 15 menit).
- Restore etcd mengembalikan seluruh objek cluster ke kondisi saat snapshot, sehingga perubahan K4/K5 setelah snapshot ikut hilang.
