# shellcheck shell=bash
# Memuat profil lingkungan dari VDC_ENV (opsional) — Kelompok 6.
# Dipanggil oleh skrip setelah ROOT_DIR diisi, sebelum nilai bawaan lab.
#   export VDC_ENV=config/sistem-asli.env   → semua skrip memakai nilai sistem asli
#   (tanpa VDC_ENV)                         → nilai bawaan lab kind
if [ -n "${VDC_ENV:-}" ]; then
  case "$VDC_ENV" in
    /*) _vdc_env_file="$VDC_ENV" ;;
    *)  _vdc_env_file="$ROOT_DIR/$VDC_ENV" ;;
  esac
  if [ ! -f "$_vdc_env_file" ]; then
    echo "ERROR: VDC_ENV=$VDC_ENV tidak ditemukan" >&2
    exit 1
  fi
  # shellcheck disable=SC1090
  . "$_vdc_env_file"
  echo "[profil] $VDC_ENV" >&2
  unset _vdc_env_file
fi
