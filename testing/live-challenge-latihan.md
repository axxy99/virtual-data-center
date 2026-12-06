# Latihan Live Challenge — Kelompok 6

Tujuan: setiap anggota terbiasa menghadapi gangguan **tanpa tahu sebelumnya** apa yang rusak, persis seperti Live Challenge dosen (Bagian I soal). Latihan memakai lab kind, jadi aman diulang.

## 1. Cara latihan

1. Satu anggota menjadi **penguji**, satu anggota menjadi **peserta** (bergiliran; semua orang wajib pernah menjadi peserta).
2. Peserta membalikkan badan. Penguji menjalankan:
   ```bash
   bash testing/inject-fault.sh        # 1 gangguan
   bash testing/inject-fault.sh 2      # tingkat lanjut: 2 gangguan sekaligus
   ```
3. Peserta mengerjakan 5 langkah wajib (di bawah) sambil berbicara keras-keras, seperti di depan dosen. Penguji mencatat waktu.
4. Selesai, penguji menjalankan `bash testing/inject-fault.sh --reveal` untuk mencocokkan, lalu `--reset` bila masih ada yang rusak.
5. Penguji memberi nilai dengan rubrik §4 dan mengajukan 2–3 pertanyaan lisan dari §5.

## 2. Lima langkah wajib peserta

| Langkah | Yang dilakukan | Perintah yang biasa dipakai |
|---|---|---|
| 1. Diagnosis | Lihat dari luar ke dalam: dashboard → Prometheus → kubectl | `kubectl get nodes`, `kubectl get pods -A \| grep -v Running`, `kubectl -n monitoring get deploy,ds,sts,probe,configmap`, Prometheus → Status → Targets, Alerts |
| 2. Jelaskan | Apa yang rusak, kenapa gejalanya begitu, dampaknya ke kelompok lain | — |
| 3. Tunjukkan file | File konfigurasi yang mengatur komponen tersebut | `values.yaml`, `probe-customer-app.yaml`, `dashboard-sti-overview.json`, `lab/dummy-app.yaml`, `backup.sh` |
| 4. Perbaiki | Satu perubahan pada satu waktu | Lihat §3 |
| 5. Buktikan | Tunjukkan kondisi normal | Targets UP, `probe_success` = 1, dashboard hijau, `kubectl get pods` Running |

## 3. Kunci jawaban (untuk penguji — jangan dibaca peserta sebelum latihan)

| Kode | Gangguan | Gejala yang terlihat | Perbaikan | Pemilik |
|---|---|---|---|---|
| F01 | Grafana replicas=0 | `localhost:30300` tidak bisa dibuka; `kubectl -n monitoring get deploy` → grafana 0/0 | `kubectl -n monitoring scale deploy monitoring-grafana --replicas=1` | 35 |
| F02 | Prometheus replicas=0 | `localhost:30900` gagal; dashboard "No data"; tidak ada Pod `prometheus-...-0` | `kubectl -n monitoring patch prometheus <nama> --type merge -p '{"spec":{"replicas":1}}'` (StatefulSet dikelola Operator, scale langsung akan dikembalikan) | 34 |
| F03 | ConfigMap dashboard dihapus | Dashboard STI hilang dari daftar | `bash monitoring/grafana/apply-dashboard.sh` | 35 |
| F04 | Probe dihapus | Target `customer-app-health` hilang; `probe_success` kosong; panel endpoint "No data" | `kubectl apply -f monitoring/prometheus/probe-customer-app.yaml` | 34 |
| F05 | Path probe salah | `probe_success` = 0 dan alert `AppEndpointDown`, padahal aplikasi bisa dibuka | `kubectl apply -f monitoring/prometheus/probe-customer-app.yaml` (perlihatkan path `/health` di file) | 34 / 33 |
| F06 | Data dihapus | `localhost:30080/pelanggan.csv` → 404 | `bash backup-recovery/restore.sh app` | 37 |
| F07 | Aplikasi replicas=0 | Aplikasi tidak bisa dibuka; `AppEndpointDown`; panel replika 0 | `kubectl scale deploy customer-app --replicas=2` | 38 (milik K5 di sistem asli) |
| F08 | targetPort Service salah | Aplikasi tidak bisa dibuka padahal Pod Running; `probe_success` = 0 | Bandingkan `kubectl get svc customer-app -o yaml` dengan port container, lalu `kubectl apply -f lab/dummy-app.yaml` | 38 (milik K5 di sistem asli) |
| F09 | Worker mati | `kubectl get nodes` → NotReady; Node Ready 2/3; alert `NodeNotReady` | `docker start latihan-k6-worker2` (sistem asli: `vagrant up dc-worker2`) | 38 (koordinasi K1/K4) |
| F10 | blackbox replicas=0 | `probe_success` hilang; target probe DOWN; aplikasi sebenarnya sehat | `kubectl -n monitoring scale deploy blackbox-prometheus-blackbox-exporter --replicas=1` | 34 |
| F11 | node-exporter tidak terjadwal | Gauge CPU/memori/disk "No data"; DaemonSet DESIRED 0 | `kubectl -n monitoring get ds -o yaml` → lihat `nodeSelector`; perbaiki dengan `EXTRA_VALUES=lab/values-lab.yaml bash monitoring/prometheus/install.sh` | 34 / 33 |
| F12 | kube-state-metrics replicas=0 | Panel Node Ready, replika, Pod Running "No data"; metrik node-exporter tetap ada | `kubectl -n monitoring scale deploy monitoring-kube-state-metrics --replicas=1` | 33 / 34 |

## 4. Rubrik penilaian latihan (mengikuti kriteria dosen)

| Skor | Kategori | Kriteria |
|---|---|---|
| 86–100 | Sangat baik | Diagnosis tepat < 5 menit, menjelaskan penyebab & dampak, menunjukkan file, memperbaiki sendiri, membuktikan pulih |
| 76–85 | Baik | Semua langkah selesai, tetapi perlu petunjuk kecil atau > 10 menit |
| 66–75 | Cukup | Perbaikan berhasil tetapi tidak bisa menjelaskan penyebab atau dampak |
| 0–65 | Kurang | Tidak menemukan masalah atau memperbaiki tanpa memahami |

Catat hasil setiap latihan:

| Tanggal | Peserta | Penguji | Gangguan | Waktu | Skor | Catatan |
|---|---|---|---|---|---|---|
| | | | | | | |

## 5. Pertanyaan lisan latihan

**Umum (semua anggota)**
1. Apa beda fungsi Vagrant, Ansible, Docker, dan Kubernetes dalam proyek ini?
2. Kalau monitoring mati, apakah aplikasi ikut mati? Apa dampaknya?
3. Bagaimana pekerjaanmu dipakai kelompok lain?

**No. 33** — Dari mana Prometheus tahu jumlah replika? (kube-state-metrics) · Kalau node-exporter mati, metrik apa yang hilang? (M-01–M-04) · Kenapa ambang CPU 80 % dengan durasi 5 menit, bukan langsung?

**No. 34** — Apa beda pull dan push monitoring? · Kenapa target controller-manager dinonaktifkan? · Apa fungsi Prometheus Operator dan objek Probe?

**No. 35** — Bagaimana dashboard tetap ada setelah Grafana dihapus? · Apa beda panel Stat dan Time series? · Kenapa akun dosen memakai peran Viewer?

**No. 36** — Apa itu CVE dan CIS Benchmark? · Kenapa Secret di Git berbahaya padahal sudah base64? · Temuan paling berisiko apa dan siapa yang harus memperbaikinya?

**No. 37** — Apa itu RPO dan RTO, dan berapa target kalian? · Kenapa backup disalin ke host? · Kenapa restore etcd berbahaya di cluster bersama?

**No. 38** — Sebutkan alur incident response kalian. · Pada gangguan gabungan, kenapa memperbaiki dari lapisan paling bawah? · Bagaimana membuktikan sistem sudah pulih?

**Tantangan tambahan:** dosen dapat meminta menjelaskan konfigurasi milik anggota lain — latih juga pertanyaan anggota lain.
