# File Acuan dari Kelompok 1–4

Salinan **hanya-baca** file serah terima kelompok lain yang dipakai Kelompok 6 untuk
menyesuaikan monitoring, backup, audit, dan simulasi ke sistem asli.
Disalin tanggal 30 November 2026 dari folder `file kel 1-5/`.

> Jangan mengedit file di folder ini. Jika ada perubahan, minta kelompok pemiliknya
> memperbarui file aslinya, lalu salin ulang. File asli tetap milik kelompok masing-masing.

## Asal file dan kegunaannya bagi K6

| File di sini | Asal (di `file kel 1-5/`) | Dipakai K6 untuk |
|---|---|---|
| `K1-infrastruktur/Vagrantfile` | `Kelompok1-ControlPlane/Vagrantfile` | Spesifikasi node (2 vCPU, 2 GB, IP .10–.12) di dokumen arsitektur |
| `K2-ansible/inventory.ini`, `ansible.cfg` | `Virtual-Data-Center-KEL2/infrastructure/vagrant/handover/automation/ansible/` | Daftar node untuk `security/audit-vm.sh` |
| `K2-ansible/role-security-tasks.yml` | `.../roles/security/tasks/main.yml` | Aturan UFW → `security/ufw-monitoring.sh` |
| `K2-ansible/node-exporter.yml` | `.../playbooks/node-exporter.yml` | Bentrok port 9100 dengan node-exporter K6 → overlay pakai 9101 |
| `K2-ansible/Vagrantfile`, `server-handover.md` | `Virtual-Data-Center-KEL2/infrastructure/vagrant/` | Perbandingan hostname `vdc-*` |
| `K3-aplikasi/kubernetes/*.yaml` | `Containerization-Application-Deployment-Kelompok-3/kubernetes/` | Namespace, label, Service, port, PV → probe, dashboard, backup |
| `K3-aplikasi/Dockerfile` | `.../application/Dockerfile` | Audit image (temuan F-02: tanpa `USER`) |
| `K3-aplikasi/kelompok6-handover.md` | `.../documentation/handover/` | Permintaan K3 kepada K6 |
| `K3-aplikasi/kelompok5-handover.md`, `kelompok3-image-version.md` | `.../documentation/handover/` | Nama & tag image, alasan 1 replika |
| `K3-aplikasi/recovery-guide.md`, `storage-guide.md` | `.../documentation/` | Cara backup SQLite yang konsisten |
| `K3-aplikasi/ansible/*` | `.../automation/ansible/` | Versi UFW & node_exporter yang dipakai di cluster K3 |
| `K4-cluster/*.docx` + versi `.md` | `Kubernetes-Kelompok4/Dokumentasi-Handover/` | Fakta cluster asli (versi, node, CNI, storage) |
| `K4-cluster/node-specifications.txt`, `cluster-design.txt` | `Praktikum Kelompok 4 Kubernetes/Kubernetes-Zaskia/` | Rencana RAM node |
| `K4-cluster/vagrant/Vagrantfile-dc-*` | `Praktikum Kelompok 4 Kubernetes/*/Vagrantfile` | RAM nyata per node (control 3 GB, worker 2 GB) |

## Sengaja TIDAK disalin

- Folder `.vagrant/` — berisi `private_key` SSH.
- Screenshot, ZIP, `__pycache__/`, file `.backup`, laporan kelompok lain.
- Manifest monitoring K2/K3 — tidak dipakai karena monitoring memakai stack K6 (lihat `../cek-file-kelompok-1-5.md` §4.3).

## Kelompok 5

| File di sini | Asal | Dipakai K6 untuk |
|---|---|---|
| `K5-deployment/handover-ke-kelompok6.md` | Dikirim K5, 1 Des 2026 | **Sumber utama identitas aplikasi** di `config/sistem-asli.env` (namespace `default`, Deployment `nusantara-customer`, container `customer-app`, Service `nusantara-customer-service:8080`, image `zakiafwanda/nusantara-customer:v1.0.0`) |

Manifest YAML K5 belum diserahkan. Saat diterima, salin ke `K5-deployment/` dan cocokkan
dengan `config/sistem-asli.env` serta `monitoring/prometheus/probe-nusantara-customer.yaml`.
