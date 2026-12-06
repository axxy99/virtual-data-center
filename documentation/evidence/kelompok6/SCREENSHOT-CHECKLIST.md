# Checklist Screenshot Kelompok 6

Bukti teks dibuat otomatis oleh `bash lab/run-all-evidence.sh`. Screenshot di bawah ini **diambil manual** (macOS: `Cmd + Shift + 4` lalu pilih area, atau `Cmd + Shift + 4` → `Spasi` → klik jendela).

Simpan di folder ini dengan nama persis seperti kolom **Nama file**, agar mudah dirujuk di laporan.

> Jangan ambil screenshot yang memperlihatkan password (output akhir `setup-lab.sh`, file `.grafana-admin-password`).

## Status: 34/34 selesai (6 Desember 2026, cluster `kind-latihan-k6`)

- Screenshot browser (Prometheus, Grafana) diambil otomatis dengan Chrome headless.
  Screenshot "terminal" berisi output asli perintah yang dijalankan saat itu, ditampilkan sebagai jendela
  terminal; baris terakhir memuat jam pengambilan. Jika dosen mensyaratkan jendela Terminal asli, ambil ulang dengan `Cmd + Shift + 4`.
- Simulasi dijalankan **tanpa** `NO_PAUSE`; bukti teksnya ada di folder `TC-xx_20261206-*` dan
  laporan insiden di `testing/incidents/INC-20261206-*`. Semua hasil: BERHASIL.
- `36_trivy-image`, `36_kube-bench`, `36_lynis` = ringkasan dari hasil audit `security/results/20261128-135958/`
  (sama dengan yang dirujuk di `security/audit-report.md`).
- `38_TC13_grafana-mati.png` = gabungan dua tangkapan (browser error + terminal `kubectl -n monitoring get deploy`).
- `INC001_4_lab-siap.png`: password admin dan viewer sudah ditutup kotak hitam. File asli di Downloads masih memperlihatkan password — jangan dibagikan.
- Password akun Grafana `viewer` di-reset pada 6 Des dan disimpan di `monitoring/.grafana-viewer-password` (di-gitignore).
- Temuan TC-13: Prometheus di lab tidak memakai penyimpanan permanen (`storageSpec` dinonaktifkan di `values.yaml`),
  sehingga menghapus Pod Prometheus menghapus **seluruh** riwayat metrik, bukan hanya membuat celah singkat
  (terlihat di `35_dashboard-gap.png`). **Sudah diperbaiki 6 Des 23:39:** `storageSpec` PVC 3Gi diaktifkan; uji ulang TC-13 (23:44)
  membuktikan riwayat tetap utuh → `35_dashboard-setelah-perbaikan-TC13.png`, `34_35_prometheus-persisten-20261206-233919.txt`,
  `testing/incidents/INC-20261206-234419-TC-13.md`.

## No. 33 — Muhammad Aziz Baihaqi (arsitektur & metrik)

| ✓ | Nama file | Apa yang di-screenshot |
|---|---|---|
| ✓ | `33_query-M06-node-ready.png` | Prometheus → Query: `sum(kube_node_status_condition{condition="Ready",status="true"})` → hasil **3** |
| ✓ | `33_query-M01-cpu.png` | Prometheus → Query M-01 (CPU per node) → tab **Graph** |
| ✓ | `33_query-M09-replika.png` | Query `kube_deployment_status_replicas_available{deployment="customer-app"}` → **2** |
| ✓ | `33_query-M11-probe.png` | Query `probe_success` → **1** |
| ✓ | `33_hasil-check-metrics.png` | Terminal setelah `bash monitoring/check-metrics.sh` (tabel + ringkasan) |

## No. 34 — Jenifer Magdalena (Prometheus)

| ✓ | Nama file | Apa yang di-screenshot |
|---|---|---|
| ✓ | `34_targets-up.png` | `localhost:30900` → **Status → Targets** (semua UP) |
| ✓ | `34_alert-rules.png` | Menu **Alerts**: grup `sti-vdc.node`, `sti-vdc.application`, `sti-vdc.monitoring` |
| ✓ | `34_alert-firing.png` | Menu **Alerts** saat simulasi TC-06/TC-08: `NodeNotReady` / `AppEndpointDown` merah (FIRING) |
| ✓ | `34_pods-monitoring.png` | Terminal: `kubectl -n monitoring get pods` semua Running |
| ✓ | `34_helm-list.png` | Terminal: `helm list -n monitoring` |

## No. 35 — Abdul Aziz (Grafana)

| ✓ | Nama file | Apa yang di-screenshot |
|---|---|---|
| ✓ | `35_dashboard-normal.png` | `localhost:30300/d/sti-vdc-overview` — seluruh dashboard, baris atas hijau |
| ✓ | `35_dashboard-node-down.png` | Dashboard saat TC-06: Node Ready **2**, tabel node ada 0 |
| ✓ | `35_dashboard-replika.png` | Dashboard saat TC-08: grafik replika turun ke 1 lalu naik |
| ✓ | `35_dashboard-gap.png` | Dashboard setelah TC-13: grafik dengan celah (gap) data |
| ✓ | `35_login-viewer.png` | Login sebagai `viewer` — tidak ada tombol Edit |

## No. 36 — Alya Shabrina (audit keamanan)

| ✓ | Nama file | Apa yang di-screenshot |
|---|---|---|
| ✓ | `36_trivy-image.png` | Terminal: ringkasan `Total: ... (HIGH: x, CRITICAL: y)` |
| ✓ | `36_kube-bench.png` | Terminal: ringkasan `checks PASS / FAIL / WARN` |
| ✓ | `36_lynis.png` | Terminal: `Hardening index` dari hasil `audit-vm.sh` |
| ✓ | `36_grafana-admin-ditolak.png` | Login Grafana `admin/admin` → ditolak |

## No. 37 — M. Fatih Alfanani (backup & recovery)

| ✓ | Nama file | Apa yang di-screenshot |
|---|---|---|
| ✓ | `37_backup-all.png` | Terminal: output `bash backup-recovery/backup.sh all` |
| ✓ | `37_restore-list.png` | Terminal: `bash backup-recovery/restore.sh list` |
| ✓ | `37_TC14_1_data-awal.png` | `curl -i localhost:30080/pelanggan-uji.csv` → HTTP 200, 3 data uji (nginx mengirim .csv sebagai unduhan, jadi bukti diambil dengan curl) |
| ✓ | `37_TC14_2_data-hilang.png` | `curl -i` halaman yang sama → **404** |
| ✓ | `37_TC14_3_data-kembali.png` | `curl -i` setelah restore → HTTP 200, data kembali |

> Untuk TC-14 dengan screenshot browser, jalankan **tanpa** `NO_PAUSE`: `bash testing/simulate.sh TC-14` — skrip akan berhenti di setiap titik.

## No. 38 — Anwar Fauzi (incident response)

Jalankan simulasi **tanpa** `NO_PAUSE` agar skrip berhenti di setiap titik screenshot: `bash testing/simulate.sh TC-xx`.

| ✓ | Nama file | Apa yang di-screenshot |
|---|---|---|
| ✓ | `38_TC07_sebelum.png` / `_sesudah.png` | `kubectl get pods -o wide`: nama Pod lama → Pod baru |
| ✓ | `38_TC06_notready.png` | `kubectl get nodes`: satu worker **NotReady** |
| ✓ | `38_TC13_grafana-mati.png` | Browser Grafana gagal dibuka + `kubectl -n monitoring get deploy` READY 0/0 |
| ✓ | `38_TC15_diagnosis.png` | Terminal: isi `diagnosis.txt` (tiga masalah sekaligus) |
| ✓ | `38_TC15_pulih.png` | Dashboard kembali normal setelah pemulihan |

## Semua — troubleshooting saat instalasi (sudah terjadi 24 Nov 2026)

| ✓ | Nama file | Isi (screenshot yang sudah ada) |
|---|---|---|
| ✓ | `INC001_1_helm-error.png` | Error `monitoring-grafana not ready` |
| ✓ | `INC001_2_oomkilled.png` | Daftar Pod Grafana OOMKilled / CrashLoopBackOff |
| ✓ | `INC001_3_helm-timeout.png` | Error `context deadline exceeded` repository Helm |
| ✓ | `INC001_4_lab-siap.png` | Grafana baru 3/3 Running + LAB SIAP (**potong bagian password**) |
| ✓ | `INC002_1_ssl-error.png` | Chrome `ERR_SSL_PROTOCOL_ERROR` |
