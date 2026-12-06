#!/usr/bin/env bash
# Menghapus cluster latihan kind. File di repository (konfigurasi, bukti, backup) tidak dihapus.
set -euo pipefail
kind delete cluster --name latihan-k6
echo "Cluster latihan dihapus. Buat ulang kapan saja dengan: bash lab/setup-lab.sh"
