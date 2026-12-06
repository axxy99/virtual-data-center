# DOKUMENTASI SERAH TERIMA SERVER
## Virtual Data Center - Kelompok 2

### 1. Infrastruktur VM

| VM | Hostname | IP |
|---|---|---|
| Control | vdc-control | 192.168.56.10 |
| Worker 1 | vdc-worker1 | 192.168.56.11 |
| Worker 2 | vdc-worker2 | 192.168.56.12 |

### 2. Spesifikasi
- OS: Ubuntu 22.04.5 LTS
- Virtualization: VirtualBox
- Provisioning: Vagrant
- Automation: Ansible
- SSH User: vagrant
- Network: 192.168.56.0/24

### 3. Layanan
- Docker
- Containerd
- Kubernetes
- Kubelet
- UFW Firewall
- Prometheus
- Grafana

### 4. Status Integrasi
- Ansible berhasil terhubung ke ketiga VM.
- Ketiga node Kubernetes berstatus Ready.
- Node Exporter berjalan pada ketiga VM.
- Prometheus berhasil mengambil metrik ketiga VM.
- Grafana sudah berjalan pada namespace monitoring.

### 5. Catatan
Nama hostname dan IP harus dipertahankan
ketika melakukan integrasi dengan kelompok lain.
