# INC-002 — Grafana, Prometheus, dan aplikasi tidak bisa dibuka di Chrome (ERR_SSL_PROTOCOL_ERROR)

| Item | Isi |
|---|---|
| Tanggal | 24 November 2026 |
| Skenario | Kejadian nyata setelah instalasi lab (bukan simulasi) |
| Tingkat keparahan | SEV-4 — layanan berjalan normal, hanya akses dari satu browser gagal |
| Petugas (IC) | Muhammad Aziz Baihaqi (No. 33) |
| Komponen terdampak | Akses browser ke `localhost:30300`, `:30900`, `:30080` |
| Waktu deteksi | ±10.56 WIB |
| Hasil | BERHASIL — dapat diakses melalui `http://` |

## Gejala

Semua alamat lab di Chrome menampilkan **"Situs ini tidak dapat menyediakan sambungan aman — localhost mengirimkan tanggapan yang tidak valid. ERR_SSL_PROTOCOL_ERROR"**.

Bukti: `documentation/evidence/kelompok6/INC002_1_ssl-error.png`.

## Diagnosis dan akar masalah

1. Layanan diperiksa dari Terminal, bukan dari browser:
   ```bash
   curl -s http://localhost:30300/api/health   # {"database":"ok",...}
   curl -s http://localhost:30080/health       # OK
   ```
   Keduanya merespons → **layanan sehat**, masalah ada di sisi browser.
2. Chrome mengubah alamat menjadi **`https://`** (fitur *Always use secure connections* / kebijakan HSTS untuk `localhost` yang pernah dipasang proyek web lain), sedangkan NodePort lab hanya melayani **HTTP** tanpa TLS. Server menerima jabat tangan TLS yang tidak dikenalnya, sehingga Chrome melaporkan respons tidak valid.

## Tindakan pemulihan

- Mengetik alamat lengkap dengan skema: `http://localhost:30300` (tidak memilih saran autocomplete yang berisi `https://`).
- Alternatif yang disiapkan: `http://127.0.0.1:30300`, browser Safari, mematikan *Always use secure connections* di `chrome://settings/security`, atau menghapus kebijakan HSTS `localhost` di `chrome://net-internals/#hsts`.

## Verifikasi

Grafana terbuka dan login berhasil di `http://localhost:30300`.

## Pelajaran dan pencegahan

1. **Pisahkan masalah layanan dan masalah klien.** Uji dari dalam (curl, `kubectl get endpoints`) sebelum mengubah konfigurasi server.
2. Di dokumentasi dan laporan, selalu tulis alamat lengkap dengan `http://`.
3. Pengembangan lanjutan: memasang Ingress dengan sertifikat TLS (bekerja sama dengan Kelompok 5) agar akses dashboard terenkripsi.
