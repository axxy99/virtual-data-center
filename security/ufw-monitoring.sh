#!/usr/bin/env bash
# Aturan UFW yang dibutuhkan monitoring Kelompok 6 di SISTEM ASLI
# Penanggung jawab: No. 36 Alya Shabrina (audit), No. 34 Jenifer Magdalena (monitoring)
#
# Latar belakang (cek-file-kelompok-1-5.md §4.9): role security Ansible K2/K3
# mengaktifkan UFW "default deny incoming" dan hanya membuka 22, 6443, 10250,
# 8472/udp, 30088, 9100 (dari 192.168.56.0/24), serta semua port dari 192.168.56.0/24.
#   - Akses browser laptop host (192.168.56.1) ke Grafana/Prometheus sudah lolos
#     lewat aturan 192.168.56.0/24. Aturan 30300/30900 di bawah dibuat eksplisit
#     agar terdokumentasi dan tetap berlaku bila aturan umum itu dipersempit.
#   - Yang berisiko terblokir: Prometheus (Pod, IP 10.244.x.x) mengambil metrik
#     node-exporter (hostNetwork) di node TEMPAT PROMETHEUS BERJALAN. Paket itu
#     masuk lewat chain INPUT dengan IP Pod sebagai sumber → ditolak default deny.
#     Gejala: up{job="node-exporter"} = 0 untuk satu node saja (control plane).
#
# Pemakaian — jalankan di SETIAP node (dc-control, dc-worker1, dc-worker2):
#   sudo bash security/ufw-monitoring.sh            # tampilkan rencana saja (aman)
#   sudo bash security/ufw-monitoring.sh --apply    # terapkan
# Atau dari dc-control lewat Ansible (inventory K2):
#   ansible all -b -m script -a "security/ufw-monitoring.sh --apply"
# Perintah ufw idempoten: aturan yang sudah ada dilewati ("Skipping adding existing rule").
#
# Sebaiknya aturan ini juga ditambahkan K2 ke roles/security/tasks/main.yml.
set -euo pipefail

VM_NET="${VM_NET:-192.168.56.0/24}"
POD_CIDR="${POD_CIDR:-10.244.0.0/16}"
APPLY=0; [ "${1:-}" = "--apply" ] && APPLY=1

RULES=(
  "allow proto tcp from $VM_NET to any port 30300 comment K6-grafana-nodeport"
  "allow proto tcp from $VM_NET to any port 30900 comment K6-prometheus-nodeport"
  "allow proto tcp from $POD_CIDR to any port 9101 comment K6-node-exporter-dari-pod"
  "allow proto tcp from $POD_CIDR to any port 9100 comment node_exporter-K2-dari-pod"
)

command -v ufw >/dev/null 2>&1 || { echo "ufw tidak terpasang di $(hostname) — tidak ada yang perlu diubah."; exit 0; }

echo "Node: $(hostname)"
ufw status | head -n 1 || true
for r in "${RULES[@]}"; do
  if [ "$APPLY" -eq 1 ]; then
    # shellcheck disable=SC2086
    ufw $r
  else
    echo "  (rencana) ufw $r"
  fi
done
if [ "$APPLY" -eq 1 ]; then
  ufw status numbered | grep -E "K6-|K2-|30300|30900|9101|9100" || true
else
  echo "Belum ada yang diubah. Jalankan ulang dengan --apply untuk menerapkan."
fi
