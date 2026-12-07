# Sistem Terintegrasi K1–K6 di MacBook

Folder ini menjalankan **satu sistem utuh** dari hasil serah terima Kelompok 1–5, lalu
monitoring, keamanan, backup, dan incident response Kelompok 6 dipasang di atasnya.
Tujuannya membuktikan bahwa konfigurasi K6 bekerja di **3 VM Vagrant + kubeadm**
(bukan hanya di lab kind), sesuai Bagian C dan K soal.

> Cluster K4 berada di laptop Windows anggota K4. Karena Kelompok 6 tidak punya akses
> `kubectl` ke sana, sistem yang sama dibangun ulang di MacBook No. 33 dari file
> masing-masing kelompok. Nama host, IP, versi Kubernetes, dan identitas aplikasi
> mengikuti sistem K4/K5, jadi skrip K6 berjalan tanpa diubah.

## Asal setiap bagian

| Lapisan | Kelompok | Sumber (folder `file kel 1-5/`) | File di sini | Penyesuaian |
|---|---|---|---|---|
| 3 VM Vagrant | K1 | `Kelompok1-ControlPlane/Vagrantfile` | `Vagrantfile` | Box `ubuntu/jammy64` hanya amd64 → `bento/ubuntu-22.04` (arm64, tetap Ubuntu 22.04); RAM control plane 3 GB seperti K4 |
| Ansible: base, Docker, persiapan Kubernetes, security (UFW), node-exporter | K2 | `Virtual-Data-Center-KEL2/.../automation/ansible` (versi yang sudah diuji K3 di Mac) | `ansible/playbooks/*.yml`, `ansible/roles/` | Inventory memakai `dc-*` + IP; versi Kubernetes jadi variabel `k8s_minor` |
| Instalasi kubeadm + bootstrap cluster | K3 (dari K2) / K4 | `Containerization-...-Kelompok-3/automation/ansible/playbooks/` | `install-kubernetes.yml`, `cluster-bootstrap.yml` | Versi `v1.34` mengikuti cluster K4 (v1.34.x); nama node dari inventory |
| Perbaikan jaringan node | K3 | `fix-node-network.yml` | `node-ip.yml`, `flannel-iface.yml` | Dipisah per langkah; interface jadi variabel `flannel_iface` |
| Runtime CRI | K6 (integrasi) | — | `containerd-cri.yml` | containerd dari repo Docker menonaktifkan CRI; `kubernetes.yml` K2 hanya memeriksa `SystemdCgroup`, jadi langkah ini menyiapkannya |
| Image aplikasi | K3 | `application/Dockerfile`, Docker Hub `lenitriagstn/nusantara-customer:v1.0.2` | (ditarik dari registry) | Image K5 `zakiafwanda/nusantara-customer:v1.0.0` hanya amd64 → dipakai image K3 multi-arch dari Dockerfile yang sama |
| Deployment, Service, ConfigMap, Secret, PV/PVC | K5 | `handover-ke-kelompok6.md` (manifest K5 belum diserahkan) | `kubernetes/*.yaml` | Ditulis ulang persis sesuai identitas handover: namespace `default`, 2 replika, container `customer-app`, Service `nusantara-customer-service` NodePort 30080, PVC di `dc-worker1` |
| Monitoring, audit, backup, incident | K6 | repo ini | `../monitoring`, `../security`, `../backup-recovery`, `../testing` | Profil `config/sistem-asli.env` |

## Menjalankan dari nol

```bash
cd integrasi-sistem
vagrant up --provider=virtualbox
cd ansible && ansible-playbook playbooks/integrasi.yml && cd ..
vagrant ssh control -c 'sudo cat /etc/kubernetes/admin.conf' > kubeconfig
cd ..
source integrasi-sistem/env.sh
kubectl apply -f integrasi-sistem/kubernetes/
bash monitoring/prometheus/install.sh
bash monitoring/grafana/apply-dashboard.sh
```

VM disimpan di SSD eksternal (`/Volumes/NVME 512 GB/VirtualBox VMs`). **Jangan cabut SSD saat VM menyala.**

Mematikan: `cd integrasi-sistem && vagrant halt`. Menyalakan lagi: `vagrant up` (cluster ikut kembali).

## Hasil (7 Desember 2026)

| Pemeriksaan | Hasil | Bukti |
|---|---|---|
| 3 VM, hostname & IP K1, saling ping | ✓ | `documentation/evidence/kelompok6/integrasi/int_01_vagrant-vm.png` |
| Ansible dari nol lalu dijalankan ulang | run ulang `changed=0 failed=0` | `ansible-run1-dari-nol.log`, `ansible-run-idempoten.log`, `int_03_*.png` |
| Cluster kubeadm v1.34.13, 3 node Ready, aplikasi 2/2, `/health` ok | ✓ | `int_02_*.png`, `int_04_*.png` |
| Monitoring K6 (15 metrik, 0 error), dashboard, akun viewer | ✓ | `metrics-check-20261207-210911.txt`, `int_05/06/07_*.png` |
| Audit Trivy, kube-bench, `audit-vm.sh` 3 VM | ✓ | `security/results/20261207-211709/`, `int_10_*.png` |
| Backup di `dc-control` + cron; TC-14 restore | ✓ | `37_backup-dc-control.txt`, `int_08_*.png` |
| TC-06, 07, 08, 12, 13, 14 | semua BERHASIL | `TC-xx_20261207-*/`, `testing/incidents/INC-20261207-*` |

Masalah yang ditemukan dan diperbaiki saat integrasi: runtime CRI containerd (`containerd-cri.yml`),
idempotency Flannel & keyring (playbook K3/K2), izin folder Prometheus (`values-sistem-asli.yaml`),
file password Grafana terpisah untuk lab dan sistem asli.

Terminal untuk sistem ini: `source integrasi-sistem/env.sh` (mengatur `KUBECONFIG`, `VDC_ENV`, alamat
Grafana/Prometheus/aplikasi). Password admin Grafana: `monitoring/.grafana-admin-password-asli` (tidak di-commit).
