# SambungKataKiller v4

**Word Suggester, Auto-Type, Auto-Seat & Mode Tidur** berbasis **KBBI resmi** untuk game **Sambung Kata** di Roblox, dirancang khusus untuk **Delta Executor** (Mobile & PC) dengan antarmuka gelap modern.

---

## Struktur Proyek

- `script.lua` — Script utama Roblox Luau v4 (Floating HUD di `CoreGui`, Dual Mode Santai/Brutal, Counter Awalan `IF/RF/DS/NT`, Auto-Detect, Auto-Type manusiawi + Auto-Blacklist, Auto-Seat hands-free, Anti-AFK, dan Mode Tidur `ZZZ`).
- `kbbi.txt` — Database **69.418 kata KBBI resmi** hasil audit (1 kata per baris, huruf kecil semua, tanpa spasi/tanda baca):
  - Inti **69.206 kata KBBI V** (dikonfirmasi silang dengan KBBI VI) — bersih dari kata bahasa Inggris mentah, kata karangan, singkatan/kode non-kata, dan kata vulgar.
  - Perluasan **212 lema resmi KBBI VI** khusus untuk memperkaya akhiran target (`-if`, `-rf`, `-nt`) dan counter awalan (`if-`), dengan prioritas otomatis pada kata KBBI V terlebih dahulu agar tingkat lolos maksimal di semua server Sambung Kata Roblox.
- `README.md` — Panduan setup & penggunaan.

---

## Target Akhiran & Counter Awalan (`IF`, `RF`, `DS`, `NT`)

### Jumlah Kata Asli KBBI di `kbbi.txt`

| Target | Jumlah Kata Berakhiran Target | Sisa Counter Awalan KBBI | Keterangan |
| :--- | :--- | :--- | :--- |
| **`IF`** | **602 kata** (405 KBBI V + 197 KBBI VI) | **9 kata** (`ifrit`, `iftar`, `iftitah`, `ifah`, `ifumi`, `iftirasy`, `ifa`, `ifaa`, `ifut`) | Prioritas counter KBBI V otomatis di puncak (`CTR`) saat awalan `IF` muncul |
| **`RF`** | **30 kata** (`morf`, `amorf`, `alomorf`, `metamorf`, `polimorf`, dst.) | **0 kata** | Buntu total di KBBI (mode 2 huruf) |
| **`DS`** | **1 kata** (`aids`) | **0 kata** | Buntu total di KBBI (tanpa kata karangan) |
| **`NT`** | **8 kata** (`front`, `sprint`, `vent`, `deodorant`, `litigant`, `antarsprint`, `forint`, `mint`) | **0 kata** | Buntu total di KBBI (kata Inggris palsu seperti `accent`/`agent` dihapus) |

### Sistem Prioritas Akhiran (`GetKillerScore`)

| Prioritas | Akhiran Target (100% Terverifikasi KBBI) | Badge di GUI |
| :--- | :--- | :--- |
| **Target Utama** | `-if`, `-rf`, `-ds`, `-nt` | `KO 0` / `P1 -IF` / `P1 -RF` / `P1 -DS` / `P1 -NT` |
| **Prioritas 1** | `-ks`, `-ns`, `-rm`, `-rs`, `-rn`, `-rt`, `-rd`, `-rk`, `-rp`, `-lt`, `-lm`, `-nk`, `-ts`, `-lk`, `-lf`, `-rg`, `-tt`, `-rb`, `-ls`, `-nd`, `-tz`, `-lp`, `-lb`, `-ie` | `KO 0` / `P1 -KS`, dst. |
| **Prioritas 2** | `-ue`, `-uo`, `-ii`, `-ea`, `-uu`, `-ee`, `-iu`, `-oa`, `-oe`, `-uz`, `-iz`, `-uf`, `-aa`, `-oo`, `-eo`, `-ia`, `-io`, `-ua`, `-ui`, `-oi`, `-eu`, `-ing`, `-ung`, `-ong`, `-eng`, `-ang`, `-ng` | `P2 -UE`, `P2 -NG`, dst. |
| **Counter Awalan** | Bar **`SISA AWALAN`** real-time di HUD (`IF:9  RF:0  DS:0  NT:0 \| AWAL:n`) + prioritas badge **`CTR`** jika awalan `IF` muncul | `CTR` / `COUNTER` |

---

## Cara Upload `kbbi.txt` ke GitHub Raw

1. Upload file `kbbi.txt` terbaru dari folder ini ke repository GitHub kamu (ganti/timpa file `kbbi.txt` yang lama lalu **Commit changes**).
2. Buka file `kbbi.txt` di GitHub, klik tombol **Raw**, lalu salin URL-nya ke `CONFIG.DICTIONARY_URL` di `script.lua`.
3. (Opsional untuk **Auto-Rejoin Mode Tidur**) Upload juga `script.lua` ke GitHub Raw dan tempel URL raw-nya di `CONFIG.SCRIPT_URL` — atau taruh `script.lua` di folder `autoexec` Delta Executor agar otomatis jalan kembali setelah rejoin.

---

## Kontrol HUD (`script.lua`)

- **`ZZZ` (Mode Tidur)**: Sekali klik untuk meninggalkan HP semalaman:
  - Otomatis menyalakan **Auto-Seat + Auto-Detect + Auto-Type Adaptif Ronde (`RND`)**.
  - **Otomatis berpindah kemampuan `SNT` ↔ `BRT` dengan rasio 65:35** (65% mode santai/mudah, 35% mode brutal) di setiap giliran agar permainan bervariasi dan tidak terpaku pada satu gaya saja.
  - **Kecepatan ketik otomatis mengikuti ronde**: Ronde **1–10** memakai **`SLW`** (sedikit di bawah normal), Ronde **11–40** memakai **`NRM`** (normal), dan Ronde **41+** memakai **`FST`** (cepat).
  - Menutup layar dengan overlay hitam (menampilkan durasi, match, kata, mode aktif 65/35, dan ronde → kecepatan) + mematikan render 3D + membatasi FPS ke 12 + mute audio untuk menghemat baterai & menjaga suhu HP.
  - Otomatis mencari meja kosong (dan **menjelajahi map** jika belum ada meja kosong di dekat karakter), menutup popup hasil match (Menang/Kalah), keluar dari mode Spectate, serta **Leave** dan pindah meja jika 60 detik belum mulai.
  - Otomatis mencoba hingga **12 kata** per giliran dan **Auto-Rejoin** jika terputus/ter-kick (serta melanjutkan Mode Tidur otomatis saat masuk lagi).
  - Ketuk **`ZZZ`** lagi (atau **`X`**) untuk keluar dari Mode Tidur dan memulihkan layar, FPS, grafis, dan volume.
- **`SEAT` (Auto-Seat Hands-Free)**: Otomatis mencari kursi, duduk, menyalakan **Auto-Detect + Auto-Type Adaptif Ronde (`RND`)** agar akun langsung bermain sendiri saat HP ditinggal (tanpa menggelapkan layar).
- **`SNT` / `BRT`**: Ganti Mode Santai (kata harian & lucu KBBI) ↔ Mode Brutal (akhiran mematikan `-if`/`-rf`/`-ds`/`-nt` + Dead-End Radar).
- **`AUTO`**: Toggle Auto-Detect awalan soal (1–4 huruf).
- **`OFF` / `RND` / `SLW` / `NRM` / `FST`**: Mode Auto-Type:
  - **`RND` (Adaptif Ronde)**: Otomatis menyesuaikan kecepatan — Ronde **1–10 → `SLW`**, Ronde **11–40 → `NRM`**, Ronde **41+ → `FST`** (otomatis mendeteksi label ronde dari UI game, dengan penghitung giliran cadangan jika UI tidak menampilkan ronde).
  - **`SLW` (Pelan Santai)**: Sedikit lebih pelan di bawah Normal (`0.20–0.32 dtk/huruf`).
  - **`NRM` (Normal Santai)**: Kecepatan manusiawi normal (`0.14–0.24 dtk/huruf`).
  - **`FST` (Lebih Cepat)**: Lebih sigap untuk ronde lanjut (`0.08–0.14 dtk/huruf`).
- **`RST`**: Reset riwayat kata terpakai & penghitung ronde (otomatis reset juga setiap selesai match).
- **`+` / `-` & `X`**: Perluas daftar ke Top 15 atau tutup permanen tanpa memory leak.
