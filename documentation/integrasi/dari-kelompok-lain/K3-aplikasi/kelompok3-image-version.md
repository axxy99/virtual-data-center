# Catatan Versi Image — Leni Tri Agustin

## Aplikasi dan image

Image ini harus dibangun dari source code aplikasi Nusantara Customer milik Anan yang berada di `application/`, menggunakan Dockerfile di folder yang sama. Source code PostgreSQL dari arsip awal Leni tidak dipakai pada integrasi ini karena aplikasi kelompok yang disepakati menggunakan SQLite.

- Nama image lokal: `nusantara-customer`
- Tag rilis: `v1.0.0`
- Tag opsional untuk versi terbaru: `latest`
- Port aplikasi: `8080`
- Source build: `./application`
- Registry tujuan: registry Docker yang disepakati kelompok dan dapat diakses node Kubernetes.

## Build dan tag lokal

Jalankan dari folder utama repository:

```powershell
docker build -t nusantara-customer:v1.0.0 -t nusantara-customer:latest ./application
docker images nusantara-customer
```

Tag `v1.0.0` dipakai sebagai versi rilis yang tetap. Tag `latest` menunjuk build terbaru dan dapat berubah.

## Push ke registry

1. Salin `.env.example` menjadi `.env` dan ganti `USERNAME` dengan namespace registry kelompok.
2. Login menggunakan Docker CLI:

```powershell
docker login
```

3. Bangun image menggunakan nama registry dari `.env`, lalu push:

```powershell
docker compose build customer-app
docker compose push customer-app
```

Compose mengambil image name dari variabel `IMAGE_NAME`. Jangan commit `.env` dan jangan menulis token/password di dokumentasi.

## Verifikasi dan bukti yang harus dilampirkan

Setelah push berhasil, catat nama lengkap image dan tag registry. Buktikan image tersedia dengan menariknya kembali:

```powershell
docker pull docker.io/USERNAME/nusantara-customer:v1.0.0
docker image inspect docker.io/USERNAME/nusantara-customer:v1.0.0
```

Ganti `USERNAME` dengan namespace sebenarnya. Lampirkan screenshot atau catatan keluaran build, push, dan pull. Status **berhasil** baru dicentang setelah langkah tersebut benar-benar dilakukan; dokumen ini sendiri belum membuktikan push/pull sudah terjadi.

## Riwayat versi

| Versi | Perubahan | Status |
|---|---|---|
| `v1.0.0` | Rilis awal aplikasi Nusantara Customer dari folder `application/`. | Berhasil dibangun, di-push, dan di-pull dari Docker Hub pada 24 November 2026. |

Image `docker.io/zakiafwanda/nusantara-customer:v1.0.0` berhasil di-push dan ditarik kembali. Digest hasil push/pull: `sha256:e66df57422d091637f7aae147b9a5eabc6b5fe62764a1790203fd0099b3dfa9e`.
