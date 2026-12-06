# Prosedur Incident Response

| | |
|---|---|
| **Penanggung jawab** | No. 38 — Anwar Fauzi |
| **Kelompok** | 6 — Monitoring, Security & Data Center Operations |
| **Versi** | v0.1 (desain) — 24 November 2026 |
| **Dokumen terkait** | `recovery-procedure.md`, `documentation/monitoring-architecture.md`, `testing/kelompok6-test-plan.md` |

---

## 1. Tujuan

Menyediakan langkah baku agar setiap gangguan pada Virtual Data Center dapat **dideteksi, didiagnosis, dipulihkan, dan dicatat** secara konsisten oleh siapa pun yang bertugas, termasuk saat Live Challenge.

## 2. Tingkat keparahan

| Tingkat | Definisi | Contoh | Target respons |
|---|---|---|---|
| **SEV-1 Kritis** | Aplikasi tidak dapat diakses atau data hilang | `probe_success` = 0, data pelanggan terhapus | Mulai ditangani ≤ 5 menit |
| **SEV-2 Tinggi** | Layanan masih berjalan tetapi kapasitas atau redundansi berkurang | 1 worker NotReady, replika kurang dari target | ≤ 15 menit |
| **SEV-3 Sedang** | Fungsi pendukung terganggu | Monitoring mati, satu target scrape down | ≤ 30 menit |
| **SEV-4 Rendah** | Peringatan tanpa dampak layanan | CPU/memori mendekati ambang | Dicatat, ditinjau |

## 3. Peran saat insiden

| Peran | Tugas | Petugas utama | Cadangan |
|---|---|---|---|
| Incident Commander (IC) | Memimpin penanganan, menentukan tingkat keparahan, memutuskan langkah | Anwar Fauzi (38) | Muhammad Aziz Baihaqi (33) |
| Monitoring Analyst | Membaca dashboard/alert, memberi data diagnosis | Abdul Aziz (35) | Jenifer Magdalena (34) |
| Recovery Engineer | Menjalankan perbaikan dan restore | M. Fatih Alfanani (37) | Anwar Fauzi (38) |
| Komunikasi & Pencatat | Menghubungi kelompok terkait, mencatat linimasa | Alya Shabrina (36) | Muhammad Aziz Baihaqi (33) |

Saat Live Challenge, mahasiswa yang ditunjuk dosen menjalankan seluruh peran sendiri, tetapi tetap mengikuti alur yang sama.

## 4. Alur penanganan

```mermaid
flowchart LR
    A[1. Deteksi<br/>alert / dashboard / laporan] --> B[2. Triase<br/>tentukan SEV & komponen]
    B --> C[3. Diagnosis<br/>kumpulkan bukti, cari penyebab]
    C --> D[4. Pemulihan<br/>jalankan runbook]
    D --> E[5. Verifikasi<br/>sistem normal kembali]
    E --> F[6. Pencatatan<br/>laporan insiden & pelajaran]
    E -- belum normal --> C
```

1. **Deteksi** — dari alert Prometheus, panel merah di Grafana, atau laporan pengguna. Catat jam deteksi.
2. **Triase** — tentukan tingkat keparahan dan komponen yang terdampak (VM, jaringan, Ansible, image, cluster, aplikasi, monitoring, data).
3. **Diagnosis** — kumpulkan bukti **sebelum** mengubah apa pun (screenshot, output perintah). Jelaskan penyebab.
4. **Pemulihan** — jalankan runbook yang sesuai (§5). Satu perubahan pada satu waktu.
5. **Verifikasi** — buktikan sistem kembali normal dengan perintah dan dashboard.
6. **Pencatatan** — isi laporan insiden (§6) dan beri tahu kelompok terdampak.

### Perintah diagnosis cepat (urutan dari luar ke dalam)

```bash
kubectl get nodes -o wide                        # node Ready?
kubectl get pods -A -o wide | grep -v Running    # Pod bermasalah?
kubectl get deploy,svc,endpoints -n <ns>         # replika & endpoint Service
kubectl describe pod <pod> -n <ns>               # bagian Events
kubectl logs <pod> -n <ns> --previous            # log sebelum crash
kubectl get events -A --sort-by=.lastTimestamp | tail -20
```

## 5. Runbook

### RB-01 — Node NotReady / worker mati (TC-01, TC-02, TC-06; SEV-2)

| Tahap | Isi |
|---|---|
| Gejala | Alert `NodeNotReady`; panel Node Ready 2/3; Pod di node tersebut berstatus `Terminating`/`Unknown` |
| Diagnosis | `kubectl get nodes`; `kubectl describe node <node>` (Conditions); dari host: `vagrant status`; `ping 192.168.56.1x`; di node: `systemctl status kubelet containerd`, `journalctl -u kubelet -n 50` |
| Penyebab umum | VM mati, jaringan putus, kubelet/containerd berhenti, IP berubah, disk penuh, swap aktif kembali |
| Pemulihan | VM mati → `vagrant up <vm>`; kubelet berhenti → `sudo systemctl restart kubelet`; IP berubah → koordinasi K1 (Vagrantfile) dan K2 (inventory) |
| Verifikasi | Node kembali `Ready`; Pod aplikasi berjalan sesuai jumlah replika; Node Ready 3/3 di Grafana |
| Kelompok terkait | K1 (VM, jaringan), K4 (cluster) |

### RB-02 — Pod gagal: CrashLoopBackOff / ImagePullBackOff (TC-05, TC-07, TC-11; SEV-1/2)

| Tahap | Isi |
|---|---|
| Gejala | Alert `PodRestartingTooOften` / `AppReplicasMismatch`; replika tersedia < target |
| Diagnosis | `kubectl describe pod` (Events); `kubectl logs --previous`; `kubectl rollout history deploy/customer-app` |
| Penyebab umum | Tag image salah (ImagePullBackOff), nilai ConfigMap salah, dependensi aplikasi hilang, resource limit terlalu kecil (OOMKilled) |
| Pemulihan | Perbaiki tag/ConfigMap lalu `kubectl apply`; atau kembalikan versi terakhir yang baik: `kubectl rollout undo deploy/customer-app` |
| Verifikasi | `kubectl rollout status deploy/customer-app` sukses; restart tidak bertambah |
| Kelompok terkait | K3 (image), K5 (Deployment, ConfigMap) |

### RB-03 — Aplikasi tidak dapat diakses (TC-08, TC-09; SEV-1)

| Tahap | Isi |
|---|---|
| Gejala | Alert `AppEndpointDown`; panel endpoint DOWN |
| Diagnosis | `kubectl get deploy customer-app` (replika 0?); `kubectl get endpoints customer-app` (kosong?); bandingkan `port`/`targetPort` Service dengan port container; uji dari dalam cluster: `kubectl run tmp --rm -it --image=busybox -- wget -qO- http://customer-app.<ns>.svc/health` |
| Penyebab umum | Replika diubah ke 0, `targetPort` Service salah, selector label tidak cocok, Ingress salah |
| Pemulihan | `kubectl scale deploy customer-app --replicas=2`; perbaiki `service.yaml` dari Git lalu `kubectl apply -f kubernetes/service.yaml` |
| Verifikasi | Endpoint terisi IP Pod; `probe_success` kembali 1 |
| Kelompok terkait | K5 |

### RB-04 — Monitoring terganggu (TC-13; SEV-3)

| Tahap | Isi |
|---|---|
| Gejala | Grafana tidak dapat dibuka, dashboard "No data", atau target scrape down |
| Diagnosis | `kubectl get pods,deploy,statefulset -n monitoring`; `kubectl get prometheus -n monitoring`; `helm status monitoring -n monitoring`; `kubectl describe pod` untuk Pod yang tidak Running |
| Penyebab umum | Deployment Grafana di-scale ke 0, Pod Prometheus dihapus/OOMKilled, release Helm dihapus |
| Pemulihan | Grafana: `kubectl -n monitoring scale deploy monitoring-grafana --replicas=1`; Prometheus: periksa objek `prometheus` (spec.replicas) lalu Pod dibuat ulang otomatis oleh Operator; release hilang: `helm upgrade --install monitoring prometheus-community/kube-prometheus-stack -n monitoring -f monitoring/prometheus/values.yaml` |
| Verifikasi | Semua target **UP**; dashboard kembali tampil (dashboard dimuat ulang otomatis dari ConfigMap); terlihat celah data selama monitoring mati |
| Kelompok terkait | Tidak ada dampak langsung ke layanan; semua kelompok kehilangan visibilitas selama gangguan |

### RB-05 — Data hilang atau rusak (TC-14; SEV-1)

| Tahap | Isi |
|---|---|
| Gejala | Data pelanggan tidak tampil atau tidak sesuai |
| Diagnosis | Pastikan bukan masalah tampilan: cek langsung database/PVC; cek apakah PVC masih `Bound`: `kubectl get pvc -n <ns>` |
| Pemulihan | Ikuti `recovery-procedure.md` §6.1 memakai backup terbaru yang lolos verifikasi checksum |
| Verifikasi | Data kembali tampil; jumlah data sesuai backup |
| Kelompok terkait | K3, K5 |

### RB-06 — Gangguan gabungan (TC-15)

1. Jangan memperbaiki sebelum melihat gambaran utuh. Jalankan semua *perintah diagnosis cepat* (§4).
2. Daftar semua gejala, lalu kelompokkan per lapisan: **VM/jaringan → cluster → aplikasi → monitoring → data**.
3. Perbaiki **dari lapisan paling bawah**. Contoh: worker mati dan Service salah port — hidupkan worker dulu, baru perbaiki Service.
4. Setelah tiap perbaikan, verifikasi sebelum lanjut ke masalah berikutnya.
5. Catat setiap masalah sebagai baris tersendiri di linimasa laporan insiden.

## 6. Template laporan insiden

Simpan sebagai `testing/incidents/INC-<nomor>.md`.

```markdown
# INC-<nomor> — <judul singkat>

| Item | Isi |
|---|---|
| Tanggal | |
| Skenario | TC-xx / Live Challenge |
| Tingkat keparahan | SEV-x |
| Petugas (IC) | |
| Komponen terdampak | |
| Kelompok terdampak | |
| Waktu deteksi | |
| Waktu pulih | |
| Durasi gangguan | |

## Gejala
<apa yang terlihat; sertakan screenshot sebelum>

## Linimasa
| Jam | Kejadian / tindakan |
|---|---|

## Diagnosis dan akar masalah
<bukti perintah & output, penyebab>

## Tindakan pemulihan
<perintah / file yang diubah, commit terkait>

## Verifikasi
<bukti sesudah: screenshot dashboard, output kubectl>

## Dampak ke kelompok lain

## Pelajaran dan pencegahan
```

## 7. Kontak antarkelompok saat insiden

| Gejala mengarah ke | Hubungi | Yang perlu disiapkan |
|---|---|---|
| VM, IP, jaringan, shared folder | Kelompok 1 | Output `vagrant status`, `ping`, `ip a` |
| Konfigurasi server, user, firewall | Kelompok 2 | Output `ansible-playbook` / file role |
| Image, Dockerfile, aplikasi | Kelompok 3 | Pesan error `kubectl describe` / `logs` |
| Node, CNI, storage cluster | Kelompok 4 | `kubectl describe node`, `kubectl get pods -n kube-system` |
| Deployment, Service, Ingress, ConfigMap | Kelompok 5 | Manifest terkait, `kubectl get endpoints` |

## 8. Bukti yang wajib disimpan

Untuk setiap simulasi: screenshot **sebelum gangguan**, **saat gangguan**, dan **sesudah pemulihan**, ditambah laporan insiden yang sudah diisi. Simpan di `documentation/evidence/kelompok6/` dan `testing/incidents/`.
