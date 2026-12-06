#!/usr/bin/env bash
# Memeriksa repository dari kredensial yang ikut ter-commit — Kelompok 6 (No. 36)
# Mengisi checklist R-01 dan R-02 pada security/audit-report.md.
# Hasil berupa KANDIDAT; setiap baris harus diperiksa manual.
set -u
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR" || exit 1

echo "== R-01 Kandidat kredensial di file kerja"
grep -rInE \
  '(password|passwd|pwd|secret|token|api[_-]?key)[[:space:]]*[:=][[:space:]]*["'\'']?[A-Za-z0-9/+_.-]{6,}|BEGIN (RSA |OPENSSH |EC )?PRIVATE KEY' \
  --exclude-dir=.git --exclude-dir=backups --exclude-dir=results --exclude-dir=.vagrant \
  --exclude='*.md' --exclude='check-repo-secrets.sh' . 2>/dev/null \
  || echo "(tidak ada kandidat)"

if [ -d .git ]; then
  echo
  echo "== R-01 Kandidat kredensial di riwayat Git"
  git log -p --all 2>/dev/null | grep -nE '^\+.*(password|token|api[_-]?key)[[:space:]]*[:=]|BEGIN .*PRIVATE KEY' | head -n 30 \
    || echo "(tidak ada kandidat)"
fi

echo
echo "== R-02 Isi .gitignore"
if [ -f .gitignore ]; then
  for p in backups/ .vagrant/ .env '*.pem' monitoring/.grafana-admin-password backup-recovery/backup.env; do
    if grep -qF "$p" .gitignore; then echo "  [OK]    $p"; else echo "  [KURANG] $p"; fi
  done
else
  echo "  .gitignore TIDAK ADA"
fi
