# SambungKataKiller

**Word Suggester & Auto-Copy Helper** berbasis KBBI untuk game **Sambung Kata** di Roblox, dirancang khusus untuk **Delta Executor** (Mobile & PC) dengan antarmuka gelap modern beraksen **Emerald Green (`#10B981`)**.

---

## Struktur Proyek

- `script.lua` — Script utama Roblox Luau (Floating GUI di `CoreGui`, sistem skoring `GetKillerScore`, auto-copy `setclipboard`, pelacakan kata terpakai, anti memory leak, dan template opsional Auto-Detect via Dark Dex).
- `kbbi.txt` — Database kosakata baku KBBI berisi **29.476 kata** (1 kata per baris, huruf kecil semua, tanpa spasi/tanda baca), mencakup awalan sulit (`A-Z`, `IF`, `EX`/`EKS`, `KS`, `PS`, `NG`, `NY`, `KH`, `SY`, `SK`, `SP`, `ST`, `TR`, `PR`, `KL`, `KR`, `FR`, `FL`, `GL`, `GR`, `UA`, `IA`, `IO`, `EO`, `IKH`, `ANG`, `ING`, `UNG`) dan prioritas akhiran mematikan.
- `README.md` — Panduan setup & penggunaan.

---

## Sistem Prioritas Akhiran (`GetKillerScore`)

Setiap kali kamu mengetik 1–3 huruf awalan, maksimal **15 rekomendasi teratas** otomatis diurutkan berdasarkan tingkat kesulitan akhiran untuk lawan:

| Prioritas | Akhiran Target | Badge di GUI |
| :--- | :--- | :--- |
| **Prioritas 1** | `-ks`, `-ps`, `-kh`, `-lm`, `-ns`, `-rn`, `-rt`, `-z`, `-f` | Hijau Emerald (`P1 -KS`, `P1 -Z`, dst.) |
| **Prioritas 2** | `-ang`, `-ing`, `-ung`, `-eo`, `-io`, `-ua`, `-ia`, `-ng` | Teal (`P2 -ANG`, `P2 -NG`, dst.) |
| **Normal** | Akhiran lainnya | Abu-abu (jumlah huruf) |

---

## Cara Upload `kbbi.txt` ke GitHub Raw

1. Buka [github.com](https://github.com) lalu login ke akun GitHub kamu.
2. Buat repository baru dengan klik tombol **New** (misalnya beri nama `sambungkata-kbbi`), pastikan visibilitasnya **Public**, lalu klik **Create repository**.
3. Di halaman repository baru tersebut, klik **uploading an existing file** (atau **Add file → Upload files**).
4. Drag & drop file `kbbi.txt` dari folder proyek ini, lalu klik **Commit changes**.
5. Klik file `kbbi.txt` yang sudah ter-upload di GitHub, lalu klik tombol **Raw** di pojok kanan atas tampilan file.
6. Salin URL yang muncul di address bar browser. Formatnya akan terlihat seperti ini:
   ```text
   https://raw.githubusercontent.com/NAMA_USER/sambungkata-kbbi/main/kbbi.txt
   ```

---

## Cara Menjalankan `script.lua` di Delta Executor

1. Buka file `script.lua` dengan editor teks (Notepad / VS Code / editor di HP).
2. Cari bagian `CONFIG` di dekat baris paling atas dan ganti URL-nya dengan URL GitHub Raw milikmu:
   ```lua
   local CONFIG = {
       DICTIONARY_URL = "https://raw.githubusercontent.com/NAMA_USER/sambungkata-kbbi/main/kbbi.txt",
       MAX_RESULTS = 15,
       ...
   }
   ```
3. Buka Roblox dan masuk ke game **Sambung Kata**.
4. Buka panel **Delta Executor**, salin seluruh isi `script.lua`, lalu tempel ke tab **Script Editor**.
5. Tekan tombol **Execute**.
6. Floating GUI **SambungKataKiller** akan langsung muncul dan mengunduh `kbbi.txt` secara otomatis (tunggu hingga indikator footer menunjukkan `Siap • 29476 kata KBBI`).

---

## Cara Menggunakan GUI

- **Drag / Geser**: Seret bagian header atas (mendukung sentuhan layar HP maupun mouse PC).
- **Cari Cepat**: Ketik 1, 2, atau 3 huruf awalan di kolom pencarian; daftar kata akan langsung ter-filter secara real-time.
- **Auto-Copy & Tandai Terpakai**: Klik salah satu tombol kata untuk langsung menyalinnya ke clipboard (`setclipboard`), lalu paste ke kolom chat/jawaban game. Kata tersebut otomatis berubah menjadi **merah redup (`TERPAKAI`)** dan tidak akan muncul lagi pada pencarian ronde berikutnya.
- **Reset Riwayat (`RST`)**: Klik tombol **`RST`** di header untuk mengosongkan daftar `UsedWords` saat memulai pertandingan baru.
- **Minimize (`-` / `+`) & Close (`X`)**: Perkecil jendela agar tidak menghalangi layar, atau tutup permanen (semua event connection otomatis dibersihkan tanpa memory leak).

---

## Opsional: Mengaktifkan Auto-Detect Soal (via Dark Dex)

Di bagian paling bawah `script.lua`, terdapat blok kode yang dikomentari (`--[=[ ... ]=]`) untuk menghubungkan `TargetLabel:GetPropertyChangedSignal("Text")` dari `PlayerGui`.

1. Jalankan **Dark Dex** di dalam game Sambung Kata untuk mencari lokasi `TextLabel` yang menampilkan huruf/kata soal di dalam `Players.LocalPlayer.PlayerGui`.
2. Hapus pembuka `--[=[` dan penutup `]=]` di bagian bawah `script.lua`.
3. Ganti path `WaitForChild(...)` sesuai hierarki GUI game yang ditemukan di Dark Dex.
4. Simpan dan jalankan ulang `script.lua` — UI lama akan dibersihkan otomatis sebelum UI baru dimuat.
