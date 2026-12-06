# Panduan Recovery

## Skenario A - Pod aplikasi dihapus / crash (aman)
```bash
kubectl -n nusantara get pod -l app=nusantara-customer -o wide     # catat nama Pod lama
curl -s http://192.168.56.11:30088/api/customers                   # catat data
date +%T; kubectl -n nusantara delete pod -l app=nusantara-customer
kubectl -n nusantara get pods -w                                   # Terminating -> Pod baru ContainerCreating -> Running 1/1
until curl -fs http://192.168.56.11:30088/health; do sleep 2; done; date +%T   # selisih waktu = waktu pulih
curl -s http://192.168.56.11:30088/api/customers                   # data identik
```
Mekanisme: Deployment (ReplicaSet) menjaga `replicas: 1` -> Pod baru dijadwalkan ke `vdc-worker1` (diwajibkan `nodeAffinity` pada PV) -> PVC yang sama di-mount ke `/app/data` -> SQLite terbaca kembali. Selama jeda (beberapa detik) aplikasi tidak tersedia; ini konsekuensi satu replica (SQLite).
Pada Prometheus, `probe_success` turun ke 0 sesaat lalu kembali 1; alert `NusantaraHealthDown` hanya muncul bila down > 1 menit.

## Skenario B - Container gagal health check
Liveness probe (`/health`, 3 gagal berturut-turut) me-restart container otomatis. Pantau: `kubectl -n nusantara get pod -w` (kolom RESTARTS bertambah); data tetap karena volume hidup di luar container.

## Skenario C - Rollout bermasalah (versi baru rusak)
```bash
kubectl -n nusantara rollout status deployment/nusantara-customer
kubectl -n nusantara rollout undo deployment/nusantara-customer
```
Database tidak berubah oleh undo. Perhatikan: bila versi baru memigrasi skema SQLite, lakukan backup dulu (lihat bawah).

## Skenario D - Node worker1 mati
Karena PV terikat ke `vdc-worker1` (hostPath), Pod **tidak** dapat pindah ke node lain: ia berstatus `Pending` sampai worker1 pulih (`vagrant reload vdc-worker1`). Ini kompromi sadar demi keamanan data pada storage lokal. Data tetap utuh di disk VM. (Memindahkan Pod ke node lain butuh storage jaringan seperti NFS - di luar lingkup K2/K3.)

## Skenario E - Prometheus/Grafana restart
Dashboard dan datasource kembali otomatis (provisioning ConfigMap). Riwayat metrik Prometheus hilang karena `emptyDir` milik K2 (retensi 3 hari).

## Backup & restore SQLite (disarankan sebelum update)
Backup konsisten memakai API backup SQLite (aman walau aplikasi berjalan):
```bash
kubectl -n nusantara exec deploy/nusantara-customer -- python -c "
import sqlite3
s=sqlite3.connect('/app/data/customers.db'); d=sqlite3.connect('/app/data/backup.db'); s.backup(d); d.close(); s.close()"
kubectl -n nusantara cp $(kubectl -n nusantara get pod -l app=nusantara-customer -o name | cut -d/ -f2):/app/data/backup.db ./customers-backup-$(date +%F).db
```
Restore: scale ke 0 (`kubectl -n nusantara scale deploy/nusantara-customer --replicas=0`), salin berkas ke `/mnt/vdc-storage/nusantara-customer/customers.db` di worker1, scale ke 1.

## Yang TIDAK boleh dilakukan saat pengujian
`kubectl delete pvc/pv`, `rm -rf /mnt/vdc-storage/...`, `kubeadm reset`, `vagrant destroy`.
