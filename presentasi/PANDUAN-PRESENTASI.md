# Panduan Presentasi Praktik di Terminal — Kelompok 6

Urutan: **33 → 34 → 35 → 36 → 37 → 38**, satu laptop (MacBook Aziz), ±5–7 menit per orang.
Setiap anggota menjalankan bagiannya sendiri:

```bash
bash presentasi/demo.sh 33     # ganti 33 dengan nomor masing-masing
```

Skrip berhenti di setiap langkah: baca poin kuning ke dosen, lalu tekan **Enter** untuk menjalankan
perintah (`s` = lewati, `q` = berhenti). Langkah bertanda *(Opsional)* dilewati bila waktu sempit.

---

## 0. Sebelum presentasi (±10 menit sebelumnya)

1. Buka **Docker Desktop**, tunggu sampai hijau (cluster lab ikut menyala ±1–2 menit).
2. Buka Terminal, lalu:
   ```bash
   cd ~/"Documents/tugas besar praktikum/virtual-data-center"
   unset VDC_ENV
   bash presentasi/demo.sh cek
   ```
   Harus muncul **SIAP PRESENTASI ✓**. Jika ada Pod belum Running, tunggu 1 menit lalu ulangi.
3. Perbesar huruf Terminal (**Cmd +** dua–tiga kali) agar terbaca di proyektor.
4. Buka di browser: Grafana `http://localhost:30300` (login dulu, jangan perlihatkan password)
   dan Prometheus `http://localhost:30900` → Alerts.
5. Tutup jendela yang memuat password (`.grafana-admin-password`, output `setup-lab.sh`).

> Jangan ketik perintah dengan komentar `# ...` langsung di Terminal Mac — zsh membacanya sebagai argumen.

### 0b. Mode sistem terintegrasi 3 VM (disarankan untuk video & demo akhir)

Sistem gabungan K1–K6 (3 VM Vagrant `dc-*`, cluster kubeadm, aplikasi Nusantara Customer) ada di
`integrasi-sistem/` — lihat README di sana. VM tersimpan di **SSD eksternal "NVME 512 GB"**: colok SSD dulu,
dan jangan cabut selama VM menyala.

```bash
cd ~/"Documents/tugas besar praktikum/virtual-data-center/integrasi-sistem"
vagrant up
```
```bash
cd ..
source integrasi-sistem/env.sh
bash presentasi/demo.sh cek
```

Alamat di browser: Grafana `http://192.168.56.10:30300` (password admin di `monitoring/.grafana-admin-password-asli`,
jangan diperlihatkan), Prometheus `http://192.168.56.10:30900`, aplikasi `http://192.168.56.11:30080`.
Semua `bash presentasi/demo.sh <nomor>` berjalan sama; latihan gangguan acak (`inject-fault.sh`) hanya untuk lab kind,
jadi di mode ini pakai `simulate.sh` (TC-06 mematikan VM `dc-worker2` dengan Vagrant).
Selesai: `cd integrasi-sistem && vagrant halt` sebelum SSD dilepas.

---

## Pembuka (No. 33, ±1 menit)

> "Kelompok 6 bertugas memastikan Virtual Data Center bisa **dipantau, aman, dapat dipulihkan, dan
> ditangani saat terjadi gangguan**. Karena cluster asli dibangun Kelompok 4, kami berlatih di
> **lab tiruan** di laptop (kind: 1 control plane + 2 worker) yang meniru 3 VM. Konfigurasi untuk
> cluster asli sudah kami siapkan di `config/sistem-asli.env` berdasarkan handover K1–K5.
> Kami tampilkan per anggota sesuai pembagian tugas."

---

## No. 33 — Muhammad Aziz Baihaqi · Arsitektur Monitoring & Metrik Kunci

| Langkah | Yang dijelaskan | Yang terlihat di layar |
|---|---|---|
| 1 Cluster | 3 node meniru `dc-control`, `dc-worker1`, `dc-worker2` | 3 node `Ready` |
| 2 Komponen | Prometheus mengumpulkan, Grafana menampilkan, exporter menyediakan data. Komponen inti sengaja di **control plane** — hasil temuan TC-06: dulu ikut mati saat worker mati | Kolom NODE: semua di `control-plane`, node-exporter di tiap node |
| 3 Metrik | 4 contoh dari 15 metrik: node Ready, CPU per node, replika aplikasi, `/health` | Angka langsung dari Prometheus |
| 4 check-metrics | Satu skrip memverifikasi M-01…M-15 dan menyimpan bukti | Ringkasan "x metrik berisi data, 0 error" |
| 5 Alert | 9 aturan alert + alert yang sedang aktif | Daftar nama alert |

Kenapa metrik itu dipilih: mewakili 4 lapisan — **node** (CPU, memori, disk), **cluster** (node Ready, Pod),
**aplikasi** (replika, `/health`, waktu respons), **monitoring itu sendiri** (target DOWN).

## No. 34 — Jenifer Magdalena · Instalasi Prometheus

| Langkah | Yang dijelaskan |
|---|---|
| 1 Helm | Dipasang dengan Helm, versi chart **dikunci 94.2.0**. Tanpa dikunci, instal ulang diam-diam meng-upgrade (temuan uji idempotency) |
| 2 values.yaml | NodePort, retensi 3 hari, scrape 30 detik, penempatan control plane, persistence Grafana |
| 3 Target | Semua target `up`; daftar job yang di-scrape |
| 4 Probe & Rule | Monitoring ditulis sebagai YAML (Infrastructure as Code), bukan klik manual |
| 5 *(Opsional)* Idempotency | Instal ulang → Pod **SAMA** |

## No. 35 — Abdul Aziz · Dashboard Grafana

| Langkah | Yang dijelaskan |
|---|---|
| 1 ConfigMap | Dashboard 23 panel disimpan sebagai kode (ConfigMap berlabel `grafana_dashboard=1`) |
| 2 Isi Grafana | Dashboard STI ada; akun `admin` dan `viewer` (untuk dosen) |
| 3 PVC | Grafana punya penyimpanan persisten — perbaikan temuan audit F-07 |
| 4 Hapus Pod | Pod Grafana dihapus → Pod baru → dashboard **dan** akun viewer tetap ada |

Setelah itu tunjukkan dashboard di browser (panel node, aplikasi, alert).

## No. 36 — Alya Shabrina · Audit Keamanan

| Langkah | Yang dijelaskan |
|---|---|
| 1 Repo | Tidak ada password/token di repository; `.gitignore` lengkap |
| 2 Cek langsung | Container berjalan sebagai **root** (`uid=0`) → temuan F-02 |
| 3 Tool | Trivy (kerentanan image), kube-bench (CIS Benchmark cluster) |
| 4 Temuan | 9 temuan dengan tingkat, pemilik perbaikan, dan status |

Audit dilakukan 3 lapisan: **VM/OS** (Lynis), **container/image** (Trivy), **Kubernetes** (kube-bench + pemeriksaan manual).

## No. 37 — M. Fatih Alfanani · Backup & Restore

| Langkah | Yang dijelaskan |
|---|---|
| 1 Backup aplikasi | Arsip data + checksum SHA-256 (sistem asli: SQLite dengan Online Backup API) |
| 2 Backup etcd | Snapshot seluruh state cluster |
| 3 Daftar & checksum | Retensi otomatis; restore selalu cek checksum dulu |
| 4 TC-14 | Data dihapus lalu dipulihkan → **identik**, ±1 detik (target RTO 15 menit) |

Strategi 3-2-1: data asli, backup di VM, salinan di laptop host (shared folder).

## No. 38 — Anwar Fauzi · Incident Response

| Langkah | Yang dijelaskan |
|---|---|
| 1 Runbook | 6 runbook RB-01…RB-06 |
| 2 TC-07 | Pod dihapus → Deployment membuat pengganti (self-healing); linimasa tercatat otomatis di `testing/incidents/` |
| 3 *(Opsional)* Gangguan acak | Latihan Live Challenge: diagnosis dari luar ke dalam (node → Pod → alert), lalu jawaban dibuka dan lab dipulihkan |
| 4 *(Opsional ±4 menit)* TC-06 | Worker dimatikan → alert `NodeNotReady` menyala ±1,5–2 menit, Grafana tetap hidup |

Alur penanganan: **deteksi → klasifikasi (SEV) → diagnosis → pemulihan → verifikasi → laporan insiden**.

## Penutup (No. 33, ±1 menit)

> "Temuan penting kami: (1) monitoring sempat menjadi *single point of failure* — sudah diperbaiki dan
> diuji ulang dua kali; (2) di sistem asli, aplikasi K5 berjalan 2 replika tetapi datanya SQLite di
> `dc-worker1`, jadi bila `dc-worker1` mati aplikasi tetap mati — ini batas rancangan aplikasi dan
> akan terdeteksi alert `AppEndpointDown`. Konfigurasi untuk cluster K4 sudah siap dijalankan."

---

## Pertanyaan yang mungkin ditanyakan dosen

| Pertanyaan | Jawaban singkat | Siapa |
|---|---|---|
| Kenapa di lab, bukan cluster asli? | Cluster asli milik K4 dan baru selesai; kami latihan dulu di lab yang strukturnya sama. Semua nilai sistem asli sudah disiapkan di `config/sistem-asli.env` | 33 |
| Apa beda Prometheus dan Grafana? | Prometheus mengambil & menyimpan metrik serta menilai alert; Grafana hanya menampilkan | 34 |
| Kenapa alert tidak langsung menyala? | `for: 1m` agar tidak muncul alert palsu saat node terputus sebentar, ditambah interval scrape 30 detik | 33 / 38 |
| Kalau control plane yang mati? | Seluruh cluster lumpuh termasuk monitoring; saran pengembangan: monitoring di luar cluster | 33 |
| Apa itu idempotent? | Dijalankan berulang hasilnya sama, tidak membuat perubahan bila tidak ada yang berubah | 34 |
| Kalau Grafana dihapus, dashboard hilang? | Tidak — dashboard dari ConfigMap, akun di PVC (dibuktikan langkah 4 No. 35) | 35 |
| Temuan keamanan paling berbahaya? | Container root, CVE CRITICAL di image, audit log API server mati | 36 |
| Bagaimana tahu backup tidak rusak? | Checksum SHA-256 dicek sebelum restore; SQLite juga `integrity_check` | 37 |
| Berapa lama pemulihan? | Restore data ±1 detik; node kembali Ready ±6 detik setelah dinyalakan | 37 / 38 |
| Bagaimana mendiagnosis gangguan yang tidak diketahui? | Dari luar ke dalam: aplikasi → Service → Pod → node → monitoring, dibantu alert yang aktif | 38 |

## Jika ada masalah saat presentasi

| Masalah | Tindakan cepat |
|---|---|
| `kubectl` tidak terhubung | Pastikan Docker Desktop hijau, tunggu 1 menit |
| Grafana tidak terbuka di browser | Pakai `http://` (bukan https) — lihat INC-002 |
| Setelah demo gangguan lab tidak normal | `bash testing/inject-fault.sh --reset` |
| Pod Grafana lama Pending | `kubectl -n monitoring get pods` lalu tunggu; jangan diulang hapus |
