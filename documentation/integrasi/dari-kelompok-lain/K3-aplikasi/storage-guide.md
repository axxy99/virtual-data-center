# Panduan Storage dan Persistensi

- Infrastruktur K2 menyediakan `vdc-pv`/`vdc-pvc` pada `/mnt/vdc-storage`; resource ini dipertahankan.
- Aplikasi menggunakan PV `nusantara-customer-pv`, PVC `nusantara-customer-pvc`, StorageClass `vdc-local-storage`, kapasitas 1Gi, RWO, reclaim policy Retain.
- Path host: `/mnt/vdc-storage/nusantara-customer` pada `vdc-worker1`. Node affinity wajib karena `hostPath` bersifat lokal.
- SQLite file: `/app/data/customers.db`, dipasang dari PVC. Deployment `replicas: 1`, strategi `Recreate`.

**Skalabilitas:** SQLite pada satu hostPath bukan backend yang aman untuk beberapa replika yang dapat berjalan serentak. Untuk target dua replika, migrasikan ke PostgreSQL dengan PVC database sendiri, Secret untuk kredensial, ConfigMap untuk host/port/database, readiness dependency, backup dan uji pemulihan. Migrasi tersebut tidak dilakukan otomatis pada paket ini karena memerlukan perubahan aplikasi dan proses migrasi data yang tidak boleh menghilangkan database lama.
