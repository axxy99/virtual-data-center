# Handover untuk Kelompok 6

Namespace aplikasi `nusantara`; Deployment dan Service `nusantara-customer`; endpoint health `http://192.168.56.11:30088/health`. Monitoring tersedia di folder `monitoring/` dan deployment monitoring dijalankan melalui `scripts/deploy-all.sh` setelah secret Grafana dibuat.

Storage aplikasi berada di PV/PVC `nusantara-customer-pv`/`nusantara-customer-pvc` pada `/mnt/vdc-storage/nusantara-customer` di worker1. Database saat ini SQLite di `/app/data/customers.db`. Backup harus mengikutsertakan file database dari node worker1 dengan prosedur konsisten; jangan menganggap `emptyDir` Prometheus persisten.

Pantau status Pod/Deployment/PVC, endpoint Service, `/health`, Prometheus targets, blackbox probe, node exporter, kube-state-metrics dan kapasitas disk worker1. Pemulihan Pod otomatis oleh Deployment; pemulihan kehilangan worker1 atau storage lokal membutuhkan restore backup pada node yang sesuai.
