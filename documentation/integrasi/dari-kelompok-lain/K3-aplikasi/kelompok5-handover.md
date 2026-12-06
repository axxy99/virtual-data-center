# Handover untuk Kelompok 5

Aplikasi yang diserahkan: Nusantara Customer Service (Flask), namespace `nusantara`, Service `nusantara-customer`, NodePort `30088`, container port `8080`, image `docker.io/zakiafwanda/nusantara-customer:v1.0.0`.

Manifest: `kubernetes/nusantara-customer/`. Storage: PVC `nusantara-customer-pvc` → PV `nusantara-customer-pv`, hostPath `/mnt/vdc-storage/nusantara-customer` di `vdc-worker1`. Endpoint `/health`, `/api/customers`, form `POST /customers`.

**Replika yang didukung saat ini: satu.** SQLite lokal tidak boleh dinaikkan menjadi dua replika. Target dua replika memerlukan migrasi database terpusat (disarankan PostgreSQL) dan pengujian sebelum mengubah Deployment.

Perintah verifikasi: `./scripts/validate-manifests.sh`, `./scripts/verify-image-pull.sh`, `./scripts/test-integration.sh all`. Pengujian cluster harus dilakukan pada VDC aktif; jangan menyatakan berhasil hanya dari validasi statis.
