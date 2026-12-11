# SambungKataKiller v4

**Word Suggester, Auto-Type, Auto-Seat & Mode Tidur** berbasis **KBBI resmi** untuk game **Sambung Kata** di Roblox, dirancang khusus untuk **Delta Executor** (Mobile & PC) dengan antarmuka gelap modern.

---

## Struktur Proyek

- `script.lua` — Script utama Roblox Luau (hasil build otomatis 1 file siap pakai di Delta Executor).
- `src/` — Source code modular (`01_config_state.lua` s.d. `08_autoseat.lua`) agar pengembangan rapi dan hemat register lokal Luau.
- `build.ps1` / `build.bat` — Bundler **1-klik** untuk menggabungkan semua modul di `src/` menjadi `script.lua`.
- `kbbi.txt` — Database **109.935 kata resmi** hasil perluasan menyesuaikan kamus 300.000+ kata milik game (1 kata per baris, huruf kecil semua, tanpa spasi/tanda baca):
  - **KBBI VI Penuh + KBBI V** (termasuk bahasa daerah, slang, istilah medis, kimia, biologi, teknologi), bersih dari kata vulgar/profan dan singkatan non-kata.
  - **Paket Kurasi Nyata**: nama **dinosaurus** (`baryonyx`, `archaeopteryx`, `triceratops`, `velociraptor`, dst.), **nama tempat** (`iraq`, `bordeaux`, `phoenix`, `dusseldorf`, `vaduz`, `cadiz`, `izmir`, `ufa`, `uzbekistan`, dst.), **tokoh terkenal** (`leibniz`, `ortiz`, `lorentz`, `berlioz`, `chavez`, `pavlov`, `xavi`, `xerxes`, dst.), serta serapan ilmiah berujung langka (`-x`, `-q`, `-z`, `-iz`, `-uz`, `-uf`, `-if`, `-rf`, `-ks`, `-tz`).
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
  - **Otomatis berpindah kemampuan `SNT` ↔ `BRT` dengan rasio 65:35** (65% mode santai/mudah, 35% mode brutal) melawan pemain biasa — dan otomatis beralih ke **Auto-Tryhard (85% Brutal, 100% Brutal di Ronde 15+)** saat mendeteksi lawan **Lv 25+** di meja.
  - **Kecepatan ketik otomatis mengikuti ronde**: Ronde **1–10** memakai **`SLW`**, Ronde **11–40** memakai **`NRM`**, Ronde **41+** memakai **`FST`** (vs Lv 25+: minimal `NRM`, `FST` di Ronde 20+; jika timer ≤ 3,8 detik langsung **`PNC` / Panic Boost** tanpa typo).
  - Menutup layar dengan overlay hitam (menampilkan durasi, match, kata, mode aktif / peringatan `PRO Lv.XX`, kunci akhiran Attrition, dan ronde → kecepatan) + mematikan render 3D + membatasi FPS ke 12 + mute audio untuk menghemat baterai & menjaga suhu HP.
  - **Filter Kursi Ketat (Anti-Ayunan & Anti-Kursi Air)**: Otomatis menolak ayunan (unanchored / `RopeConstraint` / `Swing`) dan kursi tepi air/kolam/dekorasi, hanya fokus pada meja pertandingan **2, 4, 2v2, dan lingkaran tengah hingga 8 orang**, serta langsung berdiri jika tidak sengaja tersenggol.
  - Otomatis mencoba hingga **12 kata** per giliran dan **Auto-Rejoin** jika terputus/ter-kick (serta melanjutkan Mode Tidur otomatis saat masuk lagi).
  - Ketuk **`ZZZ`** lagi (atau **`X`**) untuk keluar dari Mode Tidur dan memulihkan layar, FPS, grafis, dan volume.
- **Upgrade Anti-Lv 25+ (Aktif Otomatis):**
  - **Auto-Tryhard vs Lv 25+**: Membaca level lawan di meja (`BillboardGui` & `leaderstats`), otomatis menaikkan porsi Brutal, mematikan mikro-typo, dan mempercepat tempo.
  - **Panic Timer Boost (`PNC`)**: Saat sisa waktu giliran ≤ 3,8 detik (atau retry ≥ 2×), jeda reaksi dipangkas menjadi `0,04 dtk`, mengetik kilat (`0,035–0,065 dtk/huruf`), dan memprioritaskan kata pendek 4–6 huruf.
  - **Dual-Layer Dead-End Radar & Anti-Bumerang**: Menghitung sisa balasan 2 huruf + 1 huruf langka (`x`, `q`, `z`, `v`, `f`, `y`, `w`) dan menghindari akhiran yang memberi lawan banyak kata serangan balik.
  - **Attrition Lock (Kunci/Kuras Hafalan)**: Menggempur akhiran killer yang sama hingga 5× beruntun di ronde 8+ / vs Lv 25+ untuk menguras hafalan lawan, lalu otomatis berotasi.
  - **Pelacakan Kata Ketat + Prioritas Kata Pendek (Ronde 25+)**: Memantau chat, billboard kepala, dan UI riwayat kata di layar + memprioritaskan kata killer pendek di ronde lanjut.
  - **Sinkronisasi Auto-Learn**: Menyerap kata rekomendasi dari layar `ELIMINATED` maupun kata valid yang dimainkan lawan di meja (jika terbukti lolos oleh server) dengan prioritas `+24` permanen.
  - **Auto-Quest Hunter v2 + Auto-Claim**: Mendeteksi misi kata panjang (`15+ huruf`), kata berakhiran huruf tertentu, maupun kata pendek (`<= 4/5 huruf`), serta otomatis mengklaim hadiah quest selesai saat di lobi (aman dari tombol Robux/Shop/Restore).
  - **Pelacak Win/Lose, Streak & Prefix Maut (`SambungKataKiller_Stats.json`)**: Mencatat rekor menang/kalah, winrate, streak terbaik, dan awalan yang paling sering menyebabkan kekalahan secara permanen (tampil di overlay Mode Tidur & panel `CFG`).
  - **Smart Crowded Server Hop**: Saat server sepi pemain (`<= 8` orang) atau minim meja terbuka (`<= 1` meja) di luar match, otomatis memindai server publik Roblox yang **ramai tapi tidak penuh** dan berpindah server (bisa juga dipicu manual dari panel `CFG`).
  - **Humanisasi v2 (Jeda Mikir Proporsional & Stealth Auto-Santai)**: Awalan langka (`IF`/`KS`/`UZ`) otomatis diberi jeda mikir lebih natural (nonaktif saat Panic/Pro/timer mepet); saat ada tuduhan bot/script di chat, Stealth Shield otomatis menurunkan mode ke `SNT` & menghindari kata aneh selama 90 detik.
  - **Panel Settings In-Game (`CFG`) + Simpan Profil (`SambungKataKiller_Config.json`)**: Ubah rasio Tidur `SNT/BRT`, batas level Pro, batas server sepi, Auto-Claim Quest, Humanisasi v2, Stealth Auto-SNT, timeout meja, dan `SCRIPT_URL` langsung dari HUD tanpa edit kode.
  - **2-Ply Minimax Trap Engine**: Mengevaluasi ulang Top 15 kandidat Mode Brutal 2 langkah ke depan (simulasi balasan lawan → sisa counter kita) agar tidak pernah kena skakmat balik.
  - **Pre-Turn Anticipation**: Membaca ketikan live lawan di billboard kepala untuk menyiapkan kandidat 2-huruf & 1-huruf sebelum giliran pindah + polling `0,12 dtk` saat melawan Lv 25+ / Ronde 20+.
  - **On-The-Fly Auto-Affix**: Merakit bentuk berimbuhan Indonesia sah (`-nya`, `-kan`, `-an`, `-i`, `ke-...-an`, `ber-`, `ter-`, `memper-`, dll.) otomatis saat butuh kata panjang 15+ huruf atau saat stok kata baru habis.
  - **Smart Counter Hoarding**: Menghemat kata counter jebakan 2-huruf (`if-`, `ks-`, `iz-`, `uz-`, `uf-`, dll.) agar tidak terbuang di giliran 1-huruf biasa.
  - **Riwayat Achievement Permanen (`SambungKataKiller_Used.txt`)**: Menyimpan kata yang sudah pernah dipakai ke file lokal lintas sesi/rejoin (tidak ikut tereset saat ganti match; reset manual lewat `RST`, sedangkan Blacklist tetap permanen).
- **`SEAT` (Auto-Seat Hands-Free)**: Otomatis mencari kursi, duduk, menyalakan **Auto-Detect + Auto-Type Adaptif Ronde (`RND`)** agar akun langsung bermain sendiri saat HP ditinggal (tanpa menggelapkan layar).
- **`SNT` / `BRT`**: Ganti Mode Santai (kata harian & lucu KBBI) ↔ Mode Brutal (akhiran mematikan `-if`/`-rf`/`-ds`/`-nt` + Dead-End Radar).
- **`AUTO`**: Toggle Auto-Detect awalan soal (1–4 huruf).
- **`OFF` / `RND` / `SLW` / `NRM` / `FST`**: Mode Auto-Type:
  - **`RND` (Adaptif Ronde)**: Otomatis menyesuaikan kecepatan — Ronde **1–10 → `SLW`**, Ronde **11–40 → `NRM`**, Ronde **41+ → `FST`** (otomatis mendeteksi label ronde dari UI game, dengan penghitung giliran cadangan jika UI tidak menampilkan ronde).
  - **`SLW` (Pelan Santai)**: Sedikit lebih pelan di bawah Normal (`0.20–0.32 dtk/huruf`).
  - **`NRM` (Normal Santai)**: Kecepatan manusiawi normal (`0.14–0.24 dtk/huruf`).
  - **`FST` (Lebih Cepat)**: Lebih sigap untuk ronde lanjut (`0.08–0.14 dtk/huruf`).
- **`RST`**: Reset **manual** riwayat kata terpakai lintas match (`UsedWords`) & penghitung ronde. Saat ganti match, riwayat kata yang sudah pernah kamu gunakan **tidak direset otomatis** agar tiap game selalu memakai kata baru (membuka Achievement/Index); kata lama hanya dipakai ulang otomatis dengan badge **`REUSE`** jika kata baru untuk awalan tersebut benar-benar habis/mentok.
- **`+` / `-` & `X`**: Perluas daftar ke Top 15 atau tutup permanen tanpa memory leak.
