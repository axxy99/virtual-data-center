#!/usr/bin/env bash
# Audit keamanan satu VM / node Linux — Kelompok 6 (No. 36 Alya Shabrina)
# Mengisi checklist V-01 s.d. V-10 pada security/audit-report.md.
#
# Jalankan DI DALAM VM (butuh sudo), contoh dari laptop host:
#   vagrant ssh dc-control -c 'sudo bash /vagrant/security/audit-vm.sh' > security/results/vm-dc-control.txt
# Latihan di lab kind (node = container Docker):
#   docker exec -i latihan-k6-worker bash -s < security/audit-vm.sh > security/results/vm-latihan-worker.txt
#
# Set SKIP_LYNIS=1 untuk melewati instalasi/eksekusi Lynis.
set -u

section() { printf '\n========== %s ==========\n' "$*"; }
have() { command -v "$1" >/dev/null 2>&1; }

section "Identitas"
echo "Host   : $(hostname)"
echo "Waktu  : $(date '+%Y-%m-%d %H:%M:%S %Z')"
. /etc/os-release 2>/dev/null && echo "OS     : ${PRETTY_NAME:-?}"
echo "Kernel : $(uname -r)"

section "V-01 / V-02 Konfigurasi SSH"
if have sshd; then
  sshd -T 2>/dev/null | grep -Ei '^(permitrootlogin|passwordauthentication|pubkeyauthentication|port) '
else
  echo "sshd tidak terpasang di node ini."
fi

section "V-03 Firewall"
if have ufw; then ufw status verbose
elif have firewall-cmd; then firewall-cmd --list-all
else echo "ufw / firewalld tidak ditemukan."; fi

section "V-04 / V-05 Port yang mendengarkan"
if have ss; then ss -tulpn
elif have netstat; then netstat -tulpn
else echo "ss / netstat tidak tersedia."; fi

section "V-07 Pengguna dengan sudo"
getent group sudo 2>/dev/null || getent group wheel 2>/dev/null || echo "grup sudo/wheel tidak ditemukan"

section "V-08 Paket yang dapat diperbarui"
if have apt; then apt list --upgradable 2>/dev/null | tail -n +2 | wc -l | xargs echo "Jumlah paket:"
else echo "apt tidak tersedia."; fi

section "V-09 Swap"
if [ -z "$(swapon --show 2>/dev/null)" ]; then echo "Swap NONAKTIF (sesuai syarat kubelet)"; else swapon --show; fi

section "Layanan Kubernetes"
for s in kubelet containerd docker; do
  if have systemctl; then printf '%-12s %s\n' "$s" "$(systemctl is-active "$s" 2>/dev/null)"; fi
done

section "V-10 Lynis"
if [ "${SKIP_LYNIS:-0}" = "1" ]; then
  echo "Dilewati (SKIP_LYNIS=1)."
else
  if ! have lynis && have apt-get; then
    apt-get update -qq >/dev/null 2>&1 && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq lynis >/dev/null 2>&1
  fi
  if have lynis; then
    lynis audit system --quick --no-colors 2>/dev/null | grep -E 'Hardening index|Tests performed|Warnings|Suggestions|\[ WARNING \]' | head -n 60
  else
    echo "Lynis tidak dapat dipasang."
  fi
fi
