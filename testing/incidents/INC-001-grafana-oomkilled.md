# INC-001 — Grafana gagal berjalan (OOMKilled) saat instalasi stack monitoring

| Item | Isi |
|---|---|
| Tanggal | 24 November 2026 |
| Skenario | Kejadian nyata saat instalasi lab (bukan simulasi) |
| Tingkat keparahan | SEV-3 — fungsi pendukung (monitoring) tidak tersedia; aplikasi tetap berjalan |
| Petugas (IC) | Muhammad Aziz Baihaqi (No. 33) |
| Lingkungan | Lab kind `kind-latihan-k6` (Kubernetes v1.37.0, Docker Desktop, MacBook Air Apple Silicon) |
| Komponen terdampak | Grafana (`monitoring-grafana`), proses instalasi Helm `kube-prometheus-stack` |
| Kelompok terdampak | Tidak ada (lingkungan latihan K6) |
| Waktu deteksi | ±10.20 WIB |
| Waktu pulih | ±10.54 WIB |
| Durasi gangguan | ±34 menit |
| Hasil | BERHASIL dipulihkan |

> Draf disusun dari screenshot kejadian. Periksa jam dan langkah di linimasa; sesuaikan bila ada yang berbeda dengan yang benar-benar dijalankan.

## Gejala

1. `bash lab/setup-lab.sh` berhenti di tahap `kube-prometheus-stack` dengan pesan:
   `Error: resource Deployment/monitoring/monitoring-grafana not ready. status: Failed`
2. `kubectl get pods -n monitoring -w` menunjukkan Pod Grafana hanya **2/3 READY** dan berganti-ganti status **OOMKilled → CrashLoopBackOff → Running**, restart hingga 10 kali.
3. Komponen lain (Prometheus, Operator, node-exporter, kube-state-metrics) berjalan normal.
4. Saat instalasi diulang, muncul masalah kedua: `Error: looks like "https://prometheus-community.github.io/helm-charts" is not a valid chart repository ... context deadline exceeded`.
5. Penggunaan Mac: CPU 99–100 %, RAM 83–84 %.

Bukti: `documentation/evidence/kelompok6/INC001_1_helm-error.png`, `INC001_2_oomkilled.png`, `INC001_3_helm-timeout.png`.

## Linimasa

| Jam (WIB) | Kejadian / tindakan |
|---|---|
| 10.02 | `bash lab/setup-lab.sh` dijalankan; cluster 3 node dan aplikasi dummy berhasil dibuat |
| 10.16 | Instalasi `kube-prometheus-stack` tidak menampilkan output (Helm menunggu semua Pod siap) |
| 10.20 | Helm berhenti: `monitoring-grafana not ready`; Pod Grafana 2/3, restart 1 |
| 10.21 | Diagnosis awal: batas memori Grafana 256 MiB diduga terlalu kecil; `values.yaml` diubah menjadi request 256 MiB / limit 512 MiB |
| 10.27 | Pemantauan menunjukkan status **OOMKilled** berulang — dugaan terkonfirmasi |
| 10.29 | `setup-lab.sh` dijalankan ulang |
| 10.47 | Instalasi ulang gagal di tahap repository Helm: unduhan indeks timeout (internet lambat); konfigurasi baru belum sempat diterapkan, Pod lama masih OOMKilled |
| 10.48 | Perbaikan cepat langsung di cluster: `kubectl -n monitoring set resources deploy/monitoring-grafana -c grafana --requests=memory=256Mi --limits=memory=512Mi` |
| 10.48 | `install.sh` diubah agar memakai indeks Helm yang tersimpan jika pembaruan gagal |
| 10.50 | Pod Grafana baru dibuat; Pod lama Terminating |
| 10.54 | Grafana baru **3/3 Running**, blackbox-exporter Running, dashboard dimuat — `LAB SIAP` |

## Diagnosis dan akar masalah

| Masalah | Bukti | Akar masalah |
|---|---|---|
| Grafana tidak pernah siap | Status `OOMKilled` pada `kubectl get pods -w` (dapat dikonfirmasi dengan `kubectl describe pod` → `Last State: Terminated, Reason: OOMKilled`) | Limit memori container Grafana (256 MiB) di bawah kebutuhan Grafana versi terbaru saat start (memuat plugin, dashboard bawaan, dan sidecar). Kernel menghentikan proses ketika melewati limit (cgroup OOM killer). |
| Helm gagal menunggu | `status: Failed` pada Deployment | Konsekuensi masalah pertama: opsi `--wait` membuat Helm menganggap instalasi gagal jika Deployment tidak siap. |
| Instalasi ulang gagal | `context deadline exceeded` | `helm repo add --force-update` selalu mengunduh ulang indeks repository yang berukuran besar; koneksi internet saat itu hanya beberapa KB/s sehingga melewati batas waktu. |
| CPU Mac 100 % | Menu bar | Faktor pemberat: semua image diunduh dan dijalankan bersamaan di 3 node kind, sehingga start Grafana lebih lambat dan pemakaian memori puncaknya lebih tinggi. |

## Tindakan pemulihan

1. **Perbaikan cepat (langsung di cluster):**
   ```bash
   kubectl -n monitoring set resources deploy/monitoring-grafana -c grafana \
     --requests=memory=256Mi --limits=memory=512Mi
   ```
   Deployment membuat Pod baru dengan limit baru; Pod lama dihentikan.
2. **Perbaikan permanen (konfigurasi di Git):**
   - `monitoring/prometheus/values.yaml` → `grafana.resources` request 256 Mi, limit 512 Mi.
   - `monitoring/prometheus/install.sh` → jika repository sudah ada, cukup `helm repo update`; bila gagal, gunakan indeks yang tersimpan.
   - Dokumen `monitoring-architecture.md` §9 dan `prometheus-design.md` §2 diperbarui.
3. Menjalankan ulang `bash lab/setup-lab.sh` sampai selesai.

Kedua perbaikan diperlukan: perbaikan cepat memulihkan layanan saat itu, sedangkan perbaikan di `values.yaml` mencegah nilai lama kembali ketika Helm dijalankan ulang (Helm akan menimpa perubahan manual dengan isi `values.yaml`).

## Verifikasi

- `kubectl get pods -n monitoring`: Pod Grafana baru **3/3 Running**, restart 0.
- `setup-lab.sh` menampilkan `LAB SIAP`; dashboard dan akun viewer berhasil dibuat.
- `curl http://localhost:30300/api/health` → `"database":"ok"`.
- Bukti: `INC001_4_lab-siap.png`.

## Dampak ke kelompok lain

Tidak ada dampak langsung karena terjadi di lab latihan. Pada sistem asli, kondisi serupa akan membuat administrator dan semua kelompok **kehilangan dashboard**; Prometheus tetap mengumpulkan metrik dan aplikasi K5 tetap berjalan.

## Pelajaran dan pencegahan

1. **Ukur kebutuhan resource sebelum menetapkan limit.** Nilai limit dari perkiraan bisa terlalu kecil; pantau `container_memory_working_set_bytes` lalu beri ruang ±50 %.
2. **OOMKilled = masalah memori, bukan bug aplikasi.** Langkah pertama adalah `kubectl describe pod` → lihat `Last State`.
3. **Perbaikan langsung di cluster harus disalin ke file konfigurasi**, jika tidak akan hilang pada instalasi berikutnya.
4. **Skrip instalasi harus tahan internet lambat**; gunakan cache bila tersedia.
5. Rekomendasi untuk Kelompok 1: worker sistem asli minimal 3 GB RAM agar Grafana (limit 512 MiB) dan Prometheus (limit 1 GiB) muat bersama aplikasi.
