--[[
    ============================================================================
    SambungKataKiller v4 — KBBI Bersih, Target & Counter IF/RF/DS/NT, Auto-Seat & Mode Tidur
    Target Executor : Delta Executor (Roblox Luau - Mobile & PC)
    Theme           : Modern Dark Slate + Emerald / Sky / Rose Mode Accents
    ============================================================================
]]

-- // 0. ANTI-DUPLICATE & MEMORY LEAK CLEANUP + AUTOEXEC BOOT GUARD //
if _G.SambungKataKillerCleanup then
    pcall(_G.SambungKataKillerCleanup, true)
end

if not game:IsLoaded() then
    pcall(function()
        game.Loaded:Wait()
    end)
end

local Players = game:GetService("Players")
do
    local waitStart = os.clock()
    while not Players.LocalPlayer and (os.clock() - waitStart) < 30 do
        task.wait(0.2)
    end
end
local CoreGui = game:GetService("CoreGui")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local GuiService, PathfindingService, VirtualInputManager, TextChatService, RunService, TeleportService, VirtualUser
do
    local function SafeGetService(serviceName)
        local ok, svc = pcall(function()
            return game:GetService(serviceName)
        end)
        return ok and svc or nil
    end

    GuiService = SafeGetService("GuiService")
    PathfindingService = SafeGetService("PathfindingService")
    VirtualInputManager = SafeGetService("VirtualInputManager")
    TextChatService = SafeGetService("TextChatService")
    RunService = SafeGetService("RunService")
    TeleportService = SafeGetService("TeleportService")
    VirtualUser = SafeGetService("VirtualUser")
end

local GUI_NAME = "SambungKataKillerGUI"
local GuiParent
do
    local ok, parent = pcall(function()
        return CoreGui
    end)
    if ok and parent then
        GuiParent = parent
    elseif typeof(gethui) == "function" then
        GuiParent = gethui()
    else
        GuiParent = Players.LocalPlayer:WaitForChild("PlayerGui")
    end
    local existingGui = GuiParent:FindFirstChild(GUI_NAME)
    if existingGui then
        existingGui:Destroy()
    end
end

-- // 1. KONFIGURASI //
local CONFIG = {
    DICTIONARY_URL = "https://raw.githubusercontent.com/erwinnanda147258-cmd/sambungkata-kbbi/refs/heads/main/kbbi.txt",
    MAX_RESULTS = 15,
    WINDOW_WIDTH = 398,
    HEADER_HEIGHT = 24,
    FILTER_HEIGHT = 22,
    QUICKBAR_HEIGHT = 30,
    COMPACT_HEIGHT = 94,       -- Mode default: Compact (sudah termasuk baris counter SISA AWALAN)
    EXPANDED_HEIGHT = 304,     -- Mode expand (+): Chip filter instan + full 15 rekomendasi + footer
    AUTO_DETECT_INTERVAL = 0.28,
    MAX_AUTO_RETRIES_PER_TURN = 6, -- Otomatis coba hingga 6 kata berikutnya jika ditolak game (lebih cepat & aman di Ranked)
    ANTI_AFK_MIN_INTERVAL = 12,    -- Detak anti-AFK lebih cepat agar tidak terdeteksi AFK in-game
    ANTI_AFK_MAX_INTERVAL = 18,
    DEAD_END_SCAN_LIMIT = 140,     -- Jumlah kandidat yang dipindai Dead-End Radar tiap pencarian
    AUTO_SEAT_SCAN_INTERVAL = 2.2, -- Cek kursi kosong tiap 2.2 detik saat Auto-Seat aktif
    AUTO_SEAT_WAIT_TIMEOUT = 60,   -- Jika duduk 1 menit (60 detik) belum mulai -> tekan Leave & cari kursi lain
    BLACKLIST_FILE = "SambungKataKiller_Blacklist.txt", -- File permanen untuk kata yang ditolak server game
    LEARNED_FILE = "SambungKataKiller_Learned.txt",     -- File permanen untuk kata yang diserap dari layar ELIMINATED
    KBBI_CACHE_FILE = "SambungKataKiller_KBBI_Cache.txt", -- Cache offline kbbi.txt agar startup & rejoin < 0.5 dtk!
    USED_WORDS_FILE = "SambungKataKiller_Used.txt",     -- File permanen riwayat kata lintas sesi (buka Achievement/Index)
    CONFIG_FILE = "SambungKataKiller_Config.json",      -- File profil pengaturan in-game permanen
    STATS_FILE = "SambungKataKiller_Stats.json",        -- File statistik Win/Lose/Streak & prefix maut permanen
    AUTO_QUEST_MAX_ROUND = 12,     -- Selesaikan quest kata panjang (15+ huruf) hanya di ronde awal (timer longgar)
    AUTO_CLAIM_QUEST = true,       -- Otomatis klaim hadiah quest selesai saat di lobi
    -- Humanisasi v2 & Stealth Auto-Adapt
    HUMAN_DIFFICULTY_DELAY = true, -- Jeda mikir proporsional: awalan langka (IF/KS/UZ) lebih lama mikir daripada awalan umum
    STEALTH_AUTO_CASUAL = true,    -- Saat ada tuduhan bot/script di chat -> otomatis turun ke SNT & hindari kata langka 90 dtk
    -- Upgrade AI Strategi (Poin 2) & UX HUD (Poin 3)
    OPPONENT_WEAKNESS_TRACKER = true, -- Lacak akhiran yang bikin lawan lama mikir / mentok secara real-time
    TEAM_AWARE_2V2 = true,            -- Di meja 2v2, otomatis lempar kata aman jika giliran berikutnya rekan setim
    UI_SCALE = 1.0,                   -- Skala HUD: 0.85 | 1.0 | 1.15
    HUD_POS_X = -1,                   -- Posisi X tersimpan (-1 = default tengah atas)
    HUD_POS_Y = -1,                   -- Posisi Y tersimpan (-1 = default atas)
    PC_HOTKEYS = true,                -- Shortcut keyboard PC (RShift, F1-F4, 1/2)
    -- Smart Crowded Server Hop: pindah ke server ramai jika server saat ini sepi / sedikit meja terbuka
    SMART_HOP_ENABLED = true,          -- Aktifkan pindah otomatis ke server ramai (berfungsi di Mode Tidur & Auto-Seat)
    SMART_HOP_MIN_PLAYERS = 8,         -- Jika pemain di server <= angka ini -> dianggap sepi
    SMART_HOP_LOW_POP_GRACE = 45,      -- Detik bertahan di server sepi (di luar match) sebelum pindah server ramai
    SMART_HOP_FEW_TABLES = 1,          -- Jika meja terbuka/berpemain <= angka ini -> dianggap sepi meja
    SMART_HOP_FEW_TABLES_GRACE = 90,   -- Detik tanpa cukup meja terbuka sebelum pindah server ramai
    SMART_HOP_TARGET_MIN_PLAYERS = 12, -- Minimal pemain di server tujuan agar pasti ramai tapi belum penuh
    -- Counter awalan: tampilkan sisa kata KBBI yang BERAWALAN IF / KS / RF / DS / NT (= jalan keluar lawan)
    COUNTER_PREFIXES = { "if", "ks", "rf", "ds", "nt" },
    SURVIVAL_MAX_GUESSES = 10,     -- Maksimal tebakan fonetis saat kamus benar-benar 0 kata (mode Auto-Type / Tidur)
    -- MODE TIDUR (tombol ZZZ): akun tetap main sendiri, cari meja otomatis, hemat baterai & auto-rejoin
    SLEEP_CASUAL_CHANCE = 0.65,    -- Perbandingan Mode Tidur normal: 65% Santai (mudah) : 35% Brutal
    PRO_OPPONENT_LEVEL = 25,       -- Lawan Lv 25+ di meja otomatis memicu Mode Tryhard (anti-kalah vs pro)
    PRO_SLEEP_CASUAL_CHANCE = 0.15,-- Saat lawan Lv 25+: Mode Tidur naik jadi 85% Brutal (100% Brutal di Ronde 15+)
    PANIC_TIMER_THRESHOLD = 3.8,   -- Jika sisa timer giliran <= 3.8 detik -> aktifkan Panic Boost (cepat + kata pendek)
    SHORT_WORD_ROUND = 25,         -- Mulai Ronde 25+ prioritaskan kata killer pendek (4-8 huruf) agar anti-timeout
    SLEEP_MAX_RETRIES = 12,        -- coba hingga 12 kata per giliran saat mode tidur aktif
    SLEEP_FPS_CAP = 12,            -- batasi FPS saat tidur (hemat baterai & suhu HP)
    SLEEP_FPS_RESTORE = 60,        -- FPS saat mode tidur dimatikan
    SLEEP_REJOIN = true,           -- otomatis rejoin jika terputus / kena kick saat mode tidur aktif
    SLEEP_REJOIN_DELAY = 6,
    SLEEP_HOP_AFTER = 420,         -- detik tanpa match -> pindah server (butuh SCRIPT_URL, 0 = mati)
    SLEEP_FLAG_FILE = "SambungKataKiller_Sleep.txt", -- penanda agar mode tidur lanjut otomatis setelah rejoin
    SLEEP_RESUME_WINDOW = 900,     -- detik: lanjutkan mode tidur jika rejoin dalam rentang ini
    -- Isi dengan URL raw script.lua milikmu agar script otomatis jalan lagi setelah rejoin / pindah server
    -- (alternatif: simpan script.lua di folder autoexec Delta).
    SCRIPT_URL = "https://raw.githubusercontent.com/erwinnanda147258-cmd/sambungkata-kbbi/refs/heads/main/script.lua",
    -- Batas ronde untuk kecepatan mengetik adaptif (Mode RND & Mode Tidur):
    -- Ronde 1-10 -> SLW (di bawah normal), Ronde 11-40 -> NRM (normal), Ronde 41+ -> FST (cepat)
    ROUND_SLOW_MAX = 10,
    ROUND_NORMAL_MAX = 40,
    -- Kecepatan Auto-Type (detik per huruf, ada variasi ritme natural & mikro-typo manusiawi)
    TYPE_SPEEDS = {
        [1] = { name = "SLW", label = "Pelan Santai",  minDelay = 0.20, maxDelay = 0.32, typoChance = 0.18, hesitateChance = 0.12 },
        [2] = { name = "NRM", label = "Normal Santai", minDelay = 0.14, maxDelay = 0.24, typoChance = 0.16, hesitateChance = 0.08 },
        [3] = { name = "FST", label = "Lebih Cepat",   minDelay = 0.08, maxDelay = 0.14, typoChance = 0.06, hesitateChance = 0.03 },
        [4] = { name = "PNC", label = "Panic Cepat",   minDelay = 0.035, maxDelay = 0.065, typoChance = 0, hesitateChance = 0 },
    },
}

local COLORS = {
    BG_MAIN       = Color3.fromRGB(15, 23, 42),    -- #0F172A
    BG_HEADER     = Color3.fromRGB(17, 24, 39),    -- #111827
    BG_SURFACE    = Color3.fromRGB(30, 41, 59),    -- #1E293B
    BG_HOVER      = Color3.fromRGB(51, 65, 85),    -- #334155
    BORDER        = Color3.fromRGB(51, 65, 85),    -- #334155
    ACCENT        = Color3.fromRGB(16, 185, 129),  -- #10B981 (Emerald Green)
    ACCENT_DARK   = Color3.fromRGB(6, 78, 59),     -- #064E3B
    ACCENT_TEXT   = Color3.fromRGB(110, 231, 183), -- #6EE7B7
    CASUAL_BG     = Color3.fromRGB(12, 74, 110),   -- #0C4A6E (Sky Blue gelap - Mode Santai)
    CASUAL_TEXT   = Color3.fromRGB(125, 211, 252), -- #7DD3FC (Sky Blue terang)
    CASUAL_STROKE = Color3.fromRGB(56, 189, 248),  -- #38BDF8
    FUNNY_BG      = Color3.fromRGB(112, 26, 117),  -- #701A75 (Fuchsia gelap - Kata Lucu)
    FUNNY_TEXT    = Color3.fromRGB(240, 171, 252), -- #F0ABFC (Fuchsia terang)
    FUNNY_STROKE  = Color3.fromRGB(217, 70, 239),  -- #D946EF
    BRUTAL_BG     = Color3.fromRGB(136, 19, 55),   -- #881337 (Rose gelap - Mode Brutal)
    BRUTAL_TEXT   = Color3.fromRGB(253, 164, 175), -- #FDA4AF (Rose terang)
    BRUTAL_STROKE = Color3.fromRGB(244, 63, 94),   -- #F43F5E
    KO_BG         = Color3.fromRGB(153, 27, 27),   -- #991B1B (Merah menyala - Skakmat / Dead-End)
    KO_TEXT       = Color3.fromRGB(254, 240, 138), -- #FEF08A (Kuning emas terang)
    KO_STROKE     = Color3.fromRGB(250, 204, 21),  -- #FACC15 (Emas)
    SEAT_BG       = Color3.fromRGB(20, 83, 45),    -- #14532D (Hijau aktif Auto-Seat)
    SEAT_TEXT     = Color3.fromRGB(134, 239, 172), -- #86EFAC
    CUSTOM_BG     = Color3.fromRGB(120, 53, 15),   -- Amber gelap (Custom Suffix match)
    CUSTOM_TEXT   = Color3.fromRGB(252, 211, 77),  -- Amber terang
    CUSTOM_STROKE = Color3.fromRGB(245, 158, 11),  -- #F59E0B
    TIER2_BG      = Color3.fromRGB(19, 78, 74),    -- #134E4A
    TIER2_TEXT    = Color3.fromRGB(94, 234, 212),  -- #5EEAD4
    SLEEP_BG      = Color3.fromRGB(49, 46, 129),   -- #312E81 (Indigo gelap - Mode Tidur)
    SLEEP_TEXT    = Color3.fromRGB(199, 210, 254), -- #C7D2FE
    SLEEP_STROKE  = Color3.fromRGB(129, 140, 248), -- #818CF8
    COUNTER_BG    = Color3.fromRGB(6, 95, 70),     -- #065F46 (Emerald tegas - Counter Awalan IF)
    COUNTER_TEXT  = Color3.fromRGB(167, 243, 208), -- #A7F3D0
    COUNTER_STROKE = Color3.fromRGB(52, 211, 153), -- #34D399
    USED_BG       = Color3.fromRGB(69, 10, 10),    -- #450A0A (Merah Redup)
    USED_STROKE   = Color3.fromRGB(153, 27, 27),   -- #991B1B
    USED_TEXT     = Color3.fromRGB(248, 113, 113), -- #F87171
    TEXT_PRIMARY  = Color3.fromRGB(248, 250, 252), -- #F8FAFC
    TEXT_MUTED    = Color3.fromRGB(148, 163, 184), -- #94A3B8
    DANGER        = Color3.fromRGB(239, 68, 68),   -- #EF4444
}

-- // 2. STATE & CONNECTION TRACKING //
local Connections = {}
local BrutalBuckets = {}
local CasualBuckets = {}
local WordSet = {}
local Prefix1Total = {}
local Prefix2Total = {}
local Prefix1Remaining = {}
local Prefix2Remaining = {}
local Prefix1KillerCount = {} -- Anti-Bumerang: jumlah kata Tier-1 berawalan 1 huruf tertentu
local Prefix2KillerCount = {} -- Anti-Bumerang: jumlah kata Tier-1 berawalan 2 huruf tertentu
local UsedWords = {}      -- Riwayat lintas match (TIDAK reset otomatis agar terus buka Achievement/Index; reset manual via RST)
local MatchUsedWords = {} -- Riwayat khusus match saat ini (direset otomatis tiap match selesai)
local MatchUsedCount = 0  -- Jumlah kata terpakai di match saat ini (untuk estimasi ronde akurat!)
local UsedCount = 0
local RejectedWords = {}
local RejectedCount = 0
local TotalWordsLoaded = 0
local IsDictionaryLoaded = false
local IsExpanded = false
local IsDestroyed = false
local IsProgrammaticSearch = false
local IsAutoTyping = false
local DictMode = "SNT" -- "SNT" = Mode Santai (Harian & Lucu, fallback Brutal), "BRT" = Mode Brutal (Akhiran Sulit, fallback Santai)
local AutoDetectEnabled = true
local AutoSeatEnabled = false -- Toggle otomatis mencari & duduk di kursi pertandingan
local AutoTypeMode = 0 -- 0 = OFF, 1 = Pelan (SLW), 2 = Normal (NRM), 3 = Cepat (FST), 4 = Adaptif Ronde (RND: 1-10 SLW, 11-40 NRM, 41+ FST)
local CurrentMatchRound = 1
local PromptTurnCount = 0
local TypingSessionId = 0
local LastDetectedPrompt = ""
local LastAutoTypedPrompt = ""
local LastAutoTypedWord = ""
local LastAutoTypeFinishTime = 0
local Survival = {
    LastWasGuess = false,
    Tried = {},
    SpecialHints = {
        egi = { "egis", "egir", "egin", "egit", "egil", "egik", "egian", "egio", "egiptologi" },
        nt  = { "ntah", "ntar", "ntik", "ntan", "ntis", "ntok", "ntuk", "ntus", "ntri", "nta", "nti" },
        ds  = { "dsb", "dsa", "dsi", "dsar", "dsin", "dsis", "dsan", "dson" },
        rf  = { "rfid", "rfa", "rfi", "rfis", "rfik", "rfan", "rfon" },
        ns  = { "nsaid", "nsi", "nsia", "nsan", "nsis", "nsor", "nsur", "nsik" },
        ks  = { "ksi", "ksatria", "ksilem", "ksilofon", "ksenon", "kserofit", "ksantofil", "ksilosa", "ksilografi", "ksenofobia" },
        ly  = { "lynx", "lyon", "lyra", "lyme", "lychee", "lycopene", "lyre", "lyric", "lymph", "lysis", "lyceum", "lynch", "lysimeter", "lycanthrope" },
        cy  = { "cyber", "cycle", "cyborg", "cylinder", "cymbal", "cyclone", "cyan", "cypress", "cynic", "cyst" },
        gy  = { "gym", "gypsum", "gyro", "gyrate", "gypsy", "gyrus" },
        py  = { "python", "pyramid", "pyro", "pyrite", "pylon", "pyre", "pyrenees", "pythagoras" },
        ry  = { "rye", "ryokan", "ryukyu" },
        ty  = { "tycoon", "type", "typhoon", "typical", "tyrant", "tyre", "tyrannosaurus" },
        vy  = { "vying", "vyse" },
        wy  = { "wyvern", "wyoming", "wych" },
        xy  = { "xylem", "xylophone", "xylene", "xylograph" },
        zy  = { "zygote", "zymase", "zydeco", "zygoma" },
        ax  = { "axis", "axiom", "axle", "axon", "axolotl", "axilla" },
        ex  = { "exit", "extra", "exam", "exact", "exile", "exotic", "export", "exodus", "expor" },
        ix  = { "ixora", "ixia", "ixodes" },
        ox  = { "oxide", "oxygen", "oxymoron", "oxford", "oxalis" },
        ux  = { "uxorious", "uxor" },
        yx  = { "yxis", "yxor" },
        ie  = { "iets", "ieuan", "ieper" },
        tz  = { "tzar", "tzatziki", "tzarina" },
        nd  = { "ndoro", "nduk", "ndableg", "ndeso", "ndalu" },
        tt  = { "ttd", "ttg", "tti", "ttm" },
        pf  = { "pfennig", "pfeffer", "pfalz" },
        sq  = { "squad", "square", "squash", "squid", "squire", "squat" },
        sv  = { "svalbard", "svedberg", "svelte" },
        wh  = { "whale", "wheat", "wheel", "whisky", "whiskey", "white", "whistle", "wharf" },
        wr  = { "wrap", "wrath", "wreath", "wreck", "wren", "wrench", "wrist", "write", "wrong" },
        bm  = { "bmx", "bmkg", "bmn", "bmt" },
    },
    AfterVowel = {
        "s", "n", "r", "t", "k", "l", "m", "p", "h",
        "an", "in", "is", "ik", "ir", "al", "ar", "as", "at", "ak",
        "us", "um", "un", "si", "ti", "ni", "ri", "la", "ra", "na", "ta", "ka", "sa", "ng",
    },
    AfterConsonant = {
        "a", "i", "u", "e", "o",
        "an", "ah", "ar", "as", "at", "ak", "al",
        "in", "is", "ik", "ir", "id",
        "on", "or", "os", "um", "un", "us",
        "en", "er", "es", "ia", "io", "ua", "ui", "ai", "au", "ang", "ing", "ung",
    },
}
local LastTypedLength = 0
local TargetBoxHasPrefix = nil
local AutoRetryCount = 0
local SleepModeEnabled = false -- Mode Tidur (tombol ZZZ): auto seat + auto type + hemat baterai + auto rejoin
local SleepStats = {
    StartTime = 0, Matches = 0, Words = 0, LastMatchAt = 0, ActiveTurnAt = 0, SntTurns = 0, BrtTurns = 0,
    Wins = 0, Losses = 0, Streak = 0, BestStreak = 0,
    DeadPrefixes = {}, LastOutcome = "", LastOutcomeAt = 0, SessionWins = 0, SessionLosses = 0,
}
local SleepRestore -- Forward declaration agar Cleanup bisa mengembalikan grafis/suara
local DetectRoundFromPlayerGui -- Forward declaration untuk deteksi ronde dari GUI game
local DetectTurnTimerFromPlayerGui -- Forward declaration untuk deteksi sisa timer giliran (Panic Boost)
local ScanTableOpponentMaxLevel    -- Forward declaration untuk deteksi lawan Lv 30+ di meja
local GetCurrentMatchRound     -- Forward declaration untuk nomor ronde aktif
local GetEffectiveSpeedIndex   -- Forward declaration untuk kecepatan ketik efektif (1=SLW, 2=NRM, 3=FST, 4=PNC)
local RollSleepDictMode        -- Forward declaration untuk acak SNT/BRT (65:35 normal, 15:85 vs Lv 30+)
local IsInstanceVisible        -- Forward declaration agar bisa dipakai di Learned & detector tanpa shadow

-- State Pro / Lv 30+ Threat, Panic Timer & Attrition Lock (Kunci/Kuras Hafalan)
local TableThreat = { MaxLevel = 0, ProName = "", IsProMatch = false, LastScanAt = 0 }
local TurnTimerState = { Seconds = nil, IsPanic = false, LastScanAt = 0 }
local Attrition = { LockedSuffix = "", HitCount = 0 }
-- State Auto-Quest Hunter, Smart Counter Hoarding & Pre-Turn Anticipation
local QuestState = {
    NeedLongWords = false, MinLen = 15, Progress = 0, Target = 0, LastScanAt = 0,
    NeedEndChar = "", NeedStartChar = "", NeedShortWords = false, MaxLen = 5,
    HasClaimable = false, LastClaimAttemptAt = 0, ActiveLabel = "",
}
local OpponentProfile = { FavoriteEndings = {}, HoardedPrefixes = {} }
local PrecomputeCache = { Prefix1 = "", Word1 = "", Prefix2 = "", Word2 = "", Mode = "", BuiltAt = 0 }
local ScanActiveQuestsFromPlayerGui -- Forward declaration
local PrecomputeForPrefix           -- Forward declaration
local HOARD_CANDIDATE_2 = {
    ["if"] = true, ["ks"] = true, ["uf"] = true, ["iz"] = true, ["uz"] = true,
    ["ly"] = true, ["sy"] = true,
    ["ue"] = true, ["uo"] = true, ["ea"] = true, ["iu"] = true, ["oa"] = true, ["oe"] = true,
}
local ATTRITION_ELIGIBLE = {
    -- Fokus pada jebakan NYATA (tidak fallback ke huruf mudah S/T/M/N/D):
    ["if"] = true, ["uf"] = true, ["iz"] = true, ["uz"] = true, ["ks"] = true,
    ["ly"] = true, ["rf"] = true, ["lf"] = true, ["tz"] = true, ["sy"] = true,
    ["ue"] = true, ["uo"] = true, ["ea"] = true, ["iu"] = true,
    ["oa"] = true, ["oe"] = true, ["x"] = true, ["z"] = true, ["f"] = true, ["y"] = true,
}
local RARE_LAST_CHAR_BONUS = {
    -- Bonus besar untuk 1 huruf terakhir langka (aman & mematikan meski game fallback ke 1 huruf!)
    x = 380, q = 380, z = 350, f = 260, y = 240, v = 220, w = 210, c = 120,
}

pcall(function()
    math.randomseed(os.time() + math.floor(os.clock() * 1000))
end)
local TriggerAntiAfkPulse -- Forward declaration agar bisa dipanggil saat Auto-Type
local ResetUsedWords      -- Reset MANUAL penuh (hapus UsedWords lintas match + MatchUsedWords)
local ResetMatchWords     -- Reset otomatis antar match (hanya MatchUsedWords, UsedWords tetap utuh!)
local Learned = { Words = {}, Count = 0, LastScanAt = 0 } -- Auto-Learn kata rekomendasi saat kalah (ELIMINATED)
-- ProEngine: 3-Letter Dead-End Radar, 2-Strike Smart Blacklist, & Stealth Anti-Report Shield (1 tabel = hemat lokal Luau!)
local ProEngine = {
    P3Total = {},
    P3Rem = {},
    PromptLens = {},
    Is3LetterMode = false,
    Strikes = {},
    ShieldUntil = 0,
    SuspicionKeywords = {
        "script", "cheat", "macro", "autob", "bot ", " bot", "hack", "exploit",
        "report", "lapor", "ngecit", "cheater", "scripter", "auto ketik", "autotype",
    },
    HttpService = nil,
    Hop = {
        LowPopSince = 0,
        FewTablesSince = 0,
        LastOpenTableCount = 99,
        LastActiveTableCount = 99,
        LastHopAttemptAt = 0,
        LastReason = "",
        LastTargetServerId = "",
        FailedServerIds = {},
        PendingAutoResume = false,
        IsMatchLocked = nil,
        ClickPlayButton = nil,
        TryJoinViaServerPanel = nil,
    },
    SettingsUI = { Open = false },
    FilterChip = "ALL", -- "ALL" | "SHORT" (3-5 hrf) | "LONG" (10+ hrf) | "RARE" (ujung X/Q/Z/F/Y/V/W)
    Attack = {
        Enabled = false,
        Mode = "AUTO", -- "AUTO" (kunci otomatis 1 akhiran maut) atau preset ("if","ks","x","z","f","y","uf","iz","uz","sy")
        LockedSuffix = "",
        Presets = { "AUTO", "if", "ks", "x", "z", "f", "y", "uf", "iz", "sy" },
        AutoPool = { "if", "ks", "uf", "iz", "uz", "x", "z", "f", "sy", "y" },
    },
    Actions = {},
    B2 = {}, -- Sub-index 2-huruf BrutalBuckets untuk Minimax lebih dalam (O(k) bebas lag di HP!)
    Weakness = {
        LastSentSuffix2 = "",
        LastSentSuffix1 = "",
        LastSentWord = "",
        LastSentAt = 0,
        Scores = {},
        BestSuffix = "",
        BestScore = 0,
        Samples = 0,
    },
    Team2v2 = {
        Is2v2 = false,
        NextIsTeammate = false,
        TeammateName = "",
        LastSpeakerName = "",
        LastScanAt = 0,
    },
    UI = {
        Minimized = false,
        Bubble = nil,
        BubbleModeLbl = nil,
        BubbleDot = nil,
        MainScale = nil,
        SettingsScale = nil,
        BubbleScale = nil,
        ApplyScale = nil,
        SetMinimized = nil,
        RefreshBubble = nil,
        SaveHudPos = nil,
        RestoreHudPos = nil,
    },
    Perf = {
        GuiInst = nil,
        GuiDesc = nil,
        GuiAt = 0,
    },
    Cfg = {
        Keys = {
            "SLEEP_CASUAL_CHANCE", "PRO_OPPONENT_LEVEL", "AUTO_SEAT_WAIT_TIMEOUT",
            "SMART_HOP_ENABLED", "SMART_HOP_MIN_PLAYERS", "SMART_HOP_FEW_TABLES",
            "AUTO_CLAIM_QUEST", "HUMAN_DIFFICULTY_DELAY", "STEALTH_AUTO_CASUAL",
            "OPPONENT_WEAKNESS_TRACKER", "TEAM_AWARE_2V2", "UI_SCALE",
            "HUD_POS_X", "HUD_POS_Y", "PC_HOTKEYS",
            "SCRIPT_URL",
        },
        Defaults = {},
    },
    Stats = {},
}

do
    local okHttp, httpSvc = pcall(function() return game:GetService("HttpService") end)
    ProEngine.HttpService = okHttp and httpSvc or nil

    for _, k in ipairs(ProEngine.Cfg.Keys) do
        ProEngine.Cfg.Defaults[k] = CONFIG[k]
    end

    function ProEngine.Cfg.Load()
        local hs = ProEngine.HttpService
        if not hs or typeof(isfile) ~= "function" or typeof(readfile) ~= "function" then
            return false
        end
        local okEx, exists = pcall(isfile, CONFIG.CONFIG_FILE)
        if not okEx or not exists then return false end
        local okRead, raw = pcall(readfile, CONFIG.CONFIG_FILE)
        if not okRead or typeof(raw) ~= "string" or #raw < 2 then return false end
        local okDec, data = pcall(function() return hs:JSONDecode(raw) end)
        if not okDec or typeof(data) ~= "table" then return false end
        for _, k in ipairs(ProEngine.Cfg.Keys) do
            local v = data[k]
            if v ~= nil and typeof(v) == typeof(ProEngine.Cfg.Defaults[k]) then
                CONFIG[k] = v
            end
        end
        return true
    end

    function ProEngine.Cfg.Save()
        local hs = ProEngine.HttpService
        if not hs or typeof(writefile) ~= "function" then return false end
        local payload = {}
        for _, k in ipairs(ProEngine.Cfg.Keys) do
            payload[k] = CONFIG[k]
        end
        local okEnc, raw = pcall(function() return hs:JSONEncode(payload) end)
        if okEnc and typeof(raw) == "string" then
            pcall(writefile, CONFIG.CONFIG_FILE, raw)
            return true
        end
        return false
    end

    function ProEngine.Cfg.ResetDefaults()
        for _, k in ipairs(ProEngine.Cfg.Keys) do
            CONFIG[k] = ProEngine.Cfg.Defaults[k]
        end
        ProEngine.Cfg.Save()
    end

    function ProEngine.Stats.Load()
        local hs = ProEngine.HttpService
        if not hs or typeof(isfile) ~= "function" or typeof(readfile) ~= "function" then return end
        local okEx, exists = pcall(isfile, CONFIG.STATS_FILE)
        if not okEx or not exists then return end
        local okRead, raw = pcall(readfile, CONFIG.STATS_FILE)
        if not okRead or typeof(raw) ~= "string" or #raw < 2 then return end
        local okDec, data = pcall(function() return hs:JSONDecode(raw) end)
        if not okDec or typeof(data) ~= "table" then return end
        SleepStats.Wins = tonumber(data.Wins) or 0
        SleepStats.Losses = tonumber(data.Losses) or 0
        SleepStats.Streak = tonumber(data.Streak) or 0
        SleepStats.BestStreak = tonumber(data.BestStreak) or 0
        if typeof(data.DeadPrefixes) == "table" then
            SleepStats.DeadPrefixes = data.DeadPrefixes
        end
    end

    function ProEngine.Stats.Save()
        local hs = ProEngine.HttpService
        if not hs or typeof(writefile) ~= "function" then return end
        local okEnc, raw = pcall(function()
            return hs:JSONEncode({
                Wins = SleepStats.Wins,
                Losses = SleepStats.Losses,
                Streak = SleepStats.Streak,
                BestStreak = SleepStats.BestStreak,
                DeadPrefixes = SleepStats.DeadPrefixes,
            })
        end)
        if okEnc and typeof(raw) == "string" then
            pcall(writefile, CONFIG.STATS_FILE, raw)
        end
    end

    function ProEngine.Stats.RecordOutcome(isWin, deadPrefix)
        local now = os.clock()
        if (now - (SleepStats.LastOutcomeAt or 0)) < 12 then
            return false
        end
        SleepStats.LastOutcomeAt = now
        if isWin then
            SleepStats.Wins += 1
            SleepStats.SessionWins += 1
            SleepStats.Streak += 1
            if SleepStats.Streak > SleepStats.BestStreak then
                SleepStats.BestStreak = SleepStats.Streak
            end
            SleepStats.LastOutcome = "WIN"
            if ProEngine.Weakness and ProEngine.Weakness.RecordOpponentFail then
                ProEngine.Weakness.RecordOpponentFail()
            end
        else
            SleepStats.Losses += 1
            SleepStats.SessionLosses += 1
            SleepStats.Streak = 0
            SleepStats.LastOutcome = "LOSE"
            local dp = string.lower((string.gsub(deadPrefix or "", "[^%a]", "")))
            if #dp >= 1 and #dp <= 4 then
                SleepStats.DeadPrefixes[dp] = (SleepStats.DeadPrefixes[dp] or 0) + 1
            end
        end
        ProEngine.Stats.Save()
        return true
    end

    function ProEngine.Stats.GetTopDeadPrefixes(limit)
        local arr = {}
        for pref, cnt in pairs(SleepStats.DeadPrefixes or {}) do
            if tonumber(cnt) and cnt > 0 then
                table.insert(arr, { p = pref, c = cnt })
            end
        end
        table.sort(arr, function(a, b)
            if a.c ~= b.c then return a.c > b.c end
            return a.p < b.p
        end)
        local parts = {}
        local n = math.min(#arr, limit or 3)
        for i = 1, n do
            table.insert(parts, string.upper(arr[i].p) .. "(" .. tostring(arr[i].c) .. ")")
        end
        return (#parts > 0) and table.concat(parts, ", ") or "-"
    end

    function ProEngine.Stats.GetWinrateText()
        local total = (SleepStats.Wins or 0) + (SleepStats.Losses or 0)
        if total == 0 then return "0W/0L (0%)" end
        local pct = math.floor(((SleepStats.Wins / total) * 100) + 0.5)
        return tostring(SleepStats.Wins) .. "W/" .. tostring(SleepStats.Losses) .. "L (" .. tostring(pct) .. "%)"
    end

    function ProEngine.Stats.Reset()
        SleepStats.Wins = 0
        SleepStats.Losses = 0
        SleepStats.Streak = 0
        SleepStats.BestStreak = 0
        SleepStats.SessionWins = 0
        SleepStats.SessionLosses = 0
        table.clear(SleepStats.DeadPrefixes)
        ProEngine.Stats.Save()
    end

    ProEngine.Cfg.Load()
    ProEngine.Stats.Load()
end

-- Shared PlayerGui Descendants Snapshot Cache (TTL 0.16 dtk) -> hemat 5-8x GC & CPU di HP!
function ProEngine.GetGuiDescendants(playerGui, forceFresh)
    if not playerGui then return {} end
    local now = os.clock()
    local perf = ProEngine.Perf
    if not forceFresh and perf.GuiInst == playerGui and perf.GuiDesc and (now - perf.GuiAt) < 0.16 then
        return perf.GuiDesc
    end
    local ok, list = pcall(function()
        return playerGui:GetDescendants()
    end)
    if ok and typeof(list) == "table" then
        perf.GuiInst = playerGui
        perf.GuiDesc = list
        perf.GuiAt = now
        return list
    end
    return {}
end

function ProEngine.RecordPromptLength(len)
    if not len or len < 1 or len > 5 then return end
    table.insert(ProEngine.PromptLens, len)
    if #ProEngine.PromptLens > 4 then
        table.remove(ProEngine.PromptLens, 1)
    end
    local count3 = 0
    for _, l in ipairs(ProEngine.PromptLens) do
        if l >= 3 then count3 += 1 end
    end
    ProEngine.Is3LetterMode = (count3 >= 2)
end

function ProEngine.GetRemainingReplies3(word)
    local len = #word
    if len < 3 then return 999 end
    local last3 = string.sub(word, len - 2, len)
    local rem = ProEngine.P3Rem[last3] or 0
    if string.sub(word, 1, 3) == last3 and not MatchUsedWords[word] then
        rem -= 1
    end
    return math.max(0, rem)
end

function ProEngine.IsStealthActive()
    return os.clock() < (ProEngine.ShieldUntil or 0)
end

function ProEngine.CheckChatSuspicion(rawMsg, senderPlr)
    if not rawMsg or typeof(rawMsg) ~= "string" then return false end
    if senderPlr == Players.LocalPlayer then return false end
    local lt = string.lower((string.gsub(rawMsg, "<[^>]+>", "")))
    if #lt < 3 then return false end
    local triggered = (lt == "bot" or lt == "cit" or lt == "cheat" or lt == "script" or lt == "report")
    if not triggered then
        for _, kw in ipairs(ProEngine.SuspicionKeywords) do
            if string.find(lt, kw, 1, true) then
                triggered = true
                break
            end
        end
    end
    if triggered then
        ProEngine.ShieldUntil = os.clock() + 90
        return true
    end
    return false
end

function ProEngine.HasInvalidWordErrorUi(playerGui, ignoreGui)
    if not playerGui then return false end
    for _, obj in ipairs(ProEngine.GetGuiDescendants(playerGui, true)) do
        if obj:IsA("TextLabel") and (not ignoreGui or not obj:IsDescendantOf(ignoreGui))
            and IsInstanceVisible(obj, playerGui) and typeof(obj.Text) == "string" then
            local lt = string.lower((string.gsub(obj.Text, "<[^>]+>", "")))
            if #lt >= 5 and #lt <= 80 then
                if string.find(lt, "tidak valid", 1, true)
                    or string.find(lt, "not valid", 1, true)
                    or string.find(lt, "invalid word", 1, true)
                    or string.find(lt, "bukan kata", 1, true)
                    or string.find(lt, "tidak ditemukan", 1, true)
                    or string.find(lt, "not in dictionary", 1, true)
                    or string.find(lt, "word not found", 1, true) then
                    return true
                end
            end
        end
    end
    return false
end

-- // LIVE OPPONENT WEAKNESS TRACKER & 2v2 TEAM-AWARE ENGINE //
do
    local function RecomputeBestWeakness()
        local bestSuf = ""
        local bestSc = 0
        for suf, sc in pairs(ProEngine.Weakness.Scores) do
            if sc > bestSc then
                bestSc = sc
                bestSuf = suf
            end
        end
        if bestSc >= 1.5 then
            ProEngine.Weakness.BestSuffix = bestSuf
            ProEngine.Weakness.BestScore = bestSc
        else
            ProEngine.Weakness.BestSuffix = ""
            ProEngine.Weakness.BestScore = 0
        end
    end

    function ProEngine.Weakness.Reset()
        ProEngine.Weakness.LastSentSuffix2 = ""
        ProEngine.Weakness.LastSentSuffix1 = ""
        ProEngine.Weakness.LastSentWord = ""
        ProEngine.Weakness.LastSentAt = 0
        ProEngine.Weakness.BestSuffix = ""
        ProEngine.Weakness.BestScore = 0
        ProEngine.Weakness.Samples = 0
        table.clear(ProEngine.Weakness.Scores)
    end

    function ProEngine.Weakness.RecordOurSend(word)
        if not CONFIG.OPPONENT_WEAKNESS_TRACKER or typeof(word) ~= "string" or #word < 3 then
            return
        end
        local wLen = #word
        ProEngine.Weakness.LastSentWord = word
        ProEngine.Weakness.LastSentSuffix2 = string.sub(word, wLen - 1, wLen)
        ProEngine.Weakness.LastSentSuffix1 = string.sub(word, wLen, wLen)
        ProEngine.Weakness.LastSentAt = os.clock()
    end

    function ProEngine.Weakness.RecordOpponentReply(replyWord, speakerName)
        if not CONFIG.OPPONENT_WEAKNESS_TRACKER then return end
        local sentAt = ProEngine.Weakness.LastSentAt or 0
        if sentAt <= 0 then return end
        -- Jangan catat rekan setim di mode 2v2 sebagai kelemahan lawan
        if ProEngine.Team2v2.Is2v2 and #ProEngine.Team2v2.TeammateName > 0
            and speakerName == ProEngine.Team2v2.TeammateName then
            ProEngine.Weakness.LastSentAt = 0
            return
        end
        local dt = os.clock() - sentAt
        ProEngine.Weakness.LastSentAt = 0
        if dt < 0.35 or dt > 25 then return end

        local s2 = ProEngine.Weakness.LastSentSuffix2 or ""
        local s1 = ProEngine.Weakness.LastSentSuffix1 or ""
        local delta2, delta1 = 0, 0
        if dt >= 5.5 then
            delta2, delta1 = 3.0, 1.8 -- Lawan sangat kesulitan / hampir timeout!
        elseif dt >= 3.8 then
            delta2, delta1 = 1.6, 0.9 -- Lawan terlihat mikir lama
        elseif dt <= 1.6 then
            delta2, delta1 = -0.6, -0.3 -- Lawan hafal & jawab kilat -> kurangi prioritas
        end
        if delta2 ~= 0 and #s2 == 2 then
            ProEngine.Weakness.Scores[s2] = math.clamp((ProEngine.Weakness.Scores[s2] or 0) + delta2, -2.5, 9.0)
        end
        if delta1 ~= 0 and #s1 == 1 then
            ProEngine.Weakness.Scores[s1] = math.clamp((ProEngine.Weakness.Scores[s1] or 0) + delta1, -2.0, 6.0)
        end
        ProEngine.Weakness.Samples += 1
        RecomputeBestWeakness()
    end

    function ProEngine.Weakness.RecordOpponentFail()
        if not CONFIG.OPPONENT_WEAKNESS_TRACKER then return end
        local sentAt = ProEngine.Weakness.LastSentAt or 0
        if sentAt <= 0 or (os.clock() - sentAt) > 18 then return end
        local s2 = ProEngine.Weakness.LastSentSuffix2 or ""
        local s1 = ProEngine.Weakness.LastSentSuffix1 or ""
        ProEngine.Weakness.LastSentAt = 0
        if #s2 == 2 then
            ProEngine.Weakness.Scores[s2] = math.clamp((ProEngine.Weakness.Scores[s2] or 0) + 4.0, -2.5, 9.0)
        end
        if #s1 == 1 then
            ProEngine.Weakness.Scores[s1] = math.clamp((ProEngine.Weakness.Scores[s1] or 0) + 2.0, -2.0, 6.0)
        end
        ProEngine.Weakness.Samples += 1
        RecomputeBestWeakness()
    end

    function ProEngine.Team2v2.Reset()
        ProEngine.Team2v2.Is2v2 = false
        ProEngine.Team2v2.NextIsTeammate = false
        ProEngine.Team2v2.TeammateName = ""
        ProEngine.Team2v2.LastSpeakerName = ""
        ProEngine.Team2v2.LastScanAt = 0
    end

    function ProEngine.Team2v2.OnExternalSpeaker(speakerName)
        if typeof(speakerName) ~= "string" or #speakerName == 0 or speakerName == "UI" or speakerName == "Kamu" then
            return
        end
        ProEngine.Team2v2.LastSpeakerName = speakerName
        if ProEngine.Team2v2.Is2v2 and #ProEngine.Team2v2.TeammateName > 0 then
            -- Di meja 2v2: jika yang baru saja menjawab SEBELUM kita adalah lawan, giliran SETELAH kita berpeluang rekan setim!
            -- Jika rekan setim baru saja menjawab tepat sebelum kita, maka giliran setelah kita pasti lawan.
            ProEngine.Team2v2.NextIsTeammate = (speakerName ~= ProEngine.Team2v2.TeammateName)
        else
            ProEngine.Team2v2.NextIsTeammate = false
        end
    end
end

local function TrackConnection(conn)
    table.insert(Connections, conn)
    return conn
end

local function CopyToClipboard(text)
    local fn = setclipboard or toclipboard or (Clipboard and Clipboard.set)
    if typeof(fn) == "function" then
        local ok = pcall(fn, text)
        return ok
    end
    return false
end

local function SafeFireSignal(signal, ...)
    if typeof(firesignal) == "function" and signal then
        pcall(firesignal, signal, ...)
        return true
    end
    return false
end

-- // 2B. AUTO-BLACKLIST KATA DITOLAK (SIMPAN PERMANEN DI FILE LOKAL EXECUTOR) //
local function LoadBlacklist()
    table.clear(RejectedWords)
    RejectedCount = 0
    if typeof(isfile) == "function" and typeof(readfile) == "function" then
        local okExists, exists = pcall(isfile, CONFIG.BLACKLIST_FILE)
        if okExists and exists then
            local okRead, content = pcall(readfile, CONFIG.BLACKLIST_FILE)
            if okRead and typeof(content) == "string" then
                for line in string.gmatch(content, "[^\r\n]+") do
                    local w = string.lower((string.gsub(line, "%s+", "")))
                    if #w >= 3 and not RejectedWords[w] then
                        RejectedWords[w] = true
                        RejectedCount += 1
                    end
                end
            end
        end
    end
end

local function SaveBlacklistToDisk()
    if typeof(writefile) ~= "function" then return end
    local lines = {}
    for w in pairs(RejectedWords) do
        table.insert(lines, w)
    end
    table.sort(lines)
    pcall(writefile, CONFIG.BLACKLIST_FILE, table.concat(lines, "\n"))
end

local function AddWordToBlacklist(word)
    if typeof(word) ~= "string" then return false end
    local w = string.lower((string.gsub(word, "%s+", "")))
    if #w < 3 or RejectedWords[w] then
        return false
    end
    RejectedWords[w] = true
    RejectedCount += 1
    if typeof(appendfile) == "function" and typeof(isfile) == "function" then
        local okExists, exists = pcall(isfile, CONFIG.BLACKLIST_FILE)
        if okExists and exists then
            pcall(appendfile, CONFIG.BLACKLIST_FILE, "\n" .. w)
        else
            SaveBlacklistToDisk()
        end
    else
        SaveBlacklistToDisk()
    end
    return true
end

-- // 2C. RIWAYAT KATA LINTAS SESI PERMANEN (BUKA ACHIEVEMENT & INDEX ANTAR REJOIN / HARI BERIKUTNYA) //
local function LoadUsedHistory()
    table.clear(UsedWords)
    UsedCount = 0
    if typeof(isfile) == "function" and typeof(readfile) == "function" then
        local okExists, exists = pcall(isfile, CONFIG.USED_WORDS_FILE)
        if okExists and exists then
            local okRead, content = pcall(readfile, CONFIG.USED_WORDS_FILE)
            if okRead and typeof(content) == "string" then
                for line in string.gmatch(content, "[^\r\n]+") do
                    local w = string.lower((string.gsub(line, "%s+", "")))
                    if #w >= 3 and not UsedWords[w] then
                        UsedWords[w] = true
                        UsedCount += 1
                    end
                end
            end
        end
    end
end

local function SaveUsedHistoryToDisk()
    if typeof(writefile) ~= "function" then return end
    local lines = {}
    for w in pairs(UsedWords) do
        table.insert(lines, w)
    end
    table.sort(lines)
    pcall(writefile, CONFIG.USED_WORDS_FILE, table.concat(lines, "\n"))
end

local function AppendUsedWordToDisk(word)
    if typeof(word) ~= "string" or #word < 3 then return end
    if typeof(appendfile) == "function" and typeof(isfile) == "function" then
        local okExists, exists = pcall(isfile, CONFIG.USED_WORDS_FILE)
        if okExists and exists then
            pcall(appendfile, CONFIG.USED_WORDS_FILE, "\n" .. word)
            return
        end
    end
    SaveUsedHistoryToDisk()
end

-- // 3. SISTEM SKORING DUAL MODE: SANTAI (HARIAN & LUCU) vs BRUTAL (ANTI-FALLBACK) //
-- v5: Dirombak agar TIDAK memberi musuh huruf mudah (S/T/M/N/D) saat server fallback dari akhiran 0-kata!
-- Prioritas tertinggi = JEBAKAN 2-HURUF NYATA (sisa 1-6 kata, server TIDAK fallback) + UJUNG 1-HURUF LANGKA (X/Q/Z/F/Y/V/W).
local TARGET_COUNTER_RANK, KBBI_VERIFIED_EXTRAS, EndsWith, GetKillerScore, WordVarietyHash, GetCasualScore
do
local PRIORITY_1_SUFFIXES = {
    -- 1. DOUBLE TRAP: jebakan 2-huruf sempit (1-9 kata, tak fallback) + huruf akhir langka!
    { suffix = "if", score = 152 },
    { suffix = "uf", score = 150 },
    { suffix = "iz", score = 149 },
    { suffix = "uz", score = 148 },
    { suffix = "ly", score = 147 },
    { suffix = "ks", score = 146 },
    -- 2. UJUNG 1-HURUF SUPER LANGKA: tetap mematikan walau mode 1-huruf atau server fallback!
    { suffix = "x",  score = 144 },
    { suffix = "q",  score = 144 },
    { suffix = "tz", score = 143 },
    { suffix = "z",  score = 142 },
    { suffix = "rf", score = 140 },
    { suffix = "lf", score = 139 },
    { suffix = "f",  score = 136 },
    { suffix = "sy", score = 134 },
    -- 3. JEBAKAN 2-HURUF NYATA (sisa 1-6 kata di KBBI -> server mengunci musuh di 2 huruf ini!)
    { suffix = "ue", score = 132 },
    { suffix = "uo", score = 131 },
    { suffix = "ii", score = 130 },
    { suffix = "ea", score = 129 },
    { suffix = "uu", score = 128 },
    { suffix = "ee", score = 127 },
    { suffix = "iu", score = 126 },
    { suffix = "oa", score = 125 },
    { suffix = "oe", score = 124 },
    { suffix = "aa", score = 122 },
    -- 4. Ujung 1-huruf agak langka
    { suffix = "y",  score = 118 },
    { suffix = "v",  score = 116 },
    { suffix = "w",  score = 114 },
    { suffix = "c",  score = 110 },
}

-- Prioritas 2: akhiran 2-huruf 0-kata yang huruf akhirnya umum (S/T/M/N/D/K) -> diturunkan ke P2
-- karena server sering fallback ke 1 huruf terakhir; tetap bisa dicari langsung lewat kolom UJG:
local PRIORITY_2_SUFFIXES = {
    { suffix = "ps", score = 74 },
    { suffix = "kh", score = 73 },
    { suffix = "ns", score = 70 },
    { suffix = "nt", score = 69 },
    { suffix = "ds", score = 68 },
    { suffix = "rm", score = 66 },
    { suffix = "rs", score = 65 },
    { suffix = "rn", score = 64 },
    { suffix = "rt", score = 63 },
    { suffix = "rd", score = 62 },
    { suffix = "rk", score = 61 },
    { suffix = "rp", score = 60 },
    { suffix = "lt", score = 59 },
    { suffix = "lm", score = 58 },
    { suffix = "nk", score = 57 },
    { suffix = "ts", score = 56 },
    { suffix = "lk", score = 55 },
    { suffix = "rg", score = 54 },
    { suffix = "tt", score = 53 },
    { suffix = "rb", score = 52 },
    { suffix = "ls", score = 51 },
    { suffix = "nd", score = 50 },
    { suffix = "lp", score = 49 },
    { suffix = "lb", score = 48 },
    { suffix = "ie", score = 47 },
    { suffix = "oo", score = 46 },
    { suffix = "eo", score = 45 },
    { suffix = "ia", score = 44 },
    { suffix = "io", score = 43 },
    { suffix = "ua", score = 42 },
    { suffix = "ui", score = 41 },
    { suffix = "oi", score = 40 },
    { suffix = "eu", score = 39 },
    { suffix = "ing", score = 38 },
    { suffix = "ung", score = 37 },
    { suffix = "ong", score = 36 },
    { suffix = "eng", score = 35 },
    { suffix = "ang", score = 34 },
    { suffix = "ng", score = 33 },
}

local PRIORITY_3_SUFFIXES = {
    "ik", "uk", "ok", "ek", "is",
}

-- Counter prioritas jika akhiran target (IF/KS/RF/DS/NT) muncul sebagai AWALAN soal dari lawan.
-- Urutan: kata KBBI V yang 100% pasti lolos lebih dulu (ifrit..ifumi; ksi), baru varian resmi KBBI lainnya.
TARGET_COUNTER_RANK = {
    ["ifrit"] = 1, ["iftar"] = 2, ["iftitah"] = 3, ["ifah"] = 4, ["ifumi"] = 5,
    ["iftirasy"] = 6, ["ifa"] = 7, ["ifaa"] = 8, ["ifut"] = 9,
    ["ksi"] = 1, ["ksatria"] = 2, ["ksilem"] = 3, ["ksilofon"] = 4,
    ["ksenon"] = 5, ["kserofit"] = 6, ["ksantofil"] = 7,
    ["lynx"] = 1, ["lyon"] = 2,
    ["tsunami"] = 1, ["tsar"] = 2, ["tsetse"] = 3,
    ["ptialin"] = 1, ["ptosis"] = 2, ["ptomaina"] = 3, ["pteridofita"] = 4,
    ["pneumonia"] = 1, ["pneumatik"] = 2, ["pneumologi"] = 3, ["pneumonitis"] = 4,
    ["mbak"] = 1, ["mbah"] = 2, ["mbakyu"] = 3, ["mbok"] = 4, ["mbeling"] = 5,
}

-- Lema tambahan KBBI VI (khusus -if/-rf/-nt & counter if-): tetap dipakai, tapi kata KBBI V diprioritaskan +6 dulu.
local KBBI6_EXTRA_SET = {
    ["abusif"] = true, ["adjudikatif"] = true, ["adrif"] = true, ["aferitif"] = true,
    ["akreditif"] = true, ["aksentuatif"] = true, ["akulturatif"] = true, ["alienatif"] = true,
    ["antimorf"] = true, ["antinosiseptif"] = true, ["antipasif"] = true, ["antiproliferatif"] = true,
    ["atentif"] = true, ["auditif"] = true, ["autoregresif"] = true, ["autoritatif"] = true,
    ["aversif"] = true, ["awaaktif"] = true, ["basaif"] = true, ["beralomorf"] = true,
    ["beramorf"] = true, ["beranaglif"] = true, ["berkolektif"] = true, ["berkompetitif"] = true,
    ["bioadhesif"] = true, ["bioglif"] = true, ["biopreservatif"] = true, ["dekonstruktif"] = true,
    ["delegatif"] = true, ["deliberatif"] = true, ["depuratif"] = true, ["desisif"] = true,
    ["difusif"] = true, ["dilutif"] = true, ["dimetomorf"] = true, ["distraktif"] = true,
    ["divif"] = true, ["divisif"] = true, ["dodikif"] = true, ["dwitransitif"] = true,
    ["efusif"] = true, ["ekatransitif"] = true, ["eksfoliatif"] = true, ["eksklamatif"] = true,
    ["ekstrusif"] = true, ["elektrokonvulsif"] = true, ["enumeratif"] = true, ["erosif"] = true,
    ["evolutif"] = true, ["fasilitatif"] = true, ["filoprogenetif"] = true, ["forint"] = true,
    ["formulatif"] = true, ["fotoaktif"] = true, ["fotoprotektif"] = true, ["fragmentatif"] = true,
    ["frekuentif"] = true, ["gastroprotektif"] = true, ["genetif"] = true, ["ginandromorf"] = true,
    ["glif"] = true, ["hepatoprotektif"] = true, ["heteroaglutinatif"] = true,
    ["heterofermantif"] = true, ["heteromorf"] = true, ["hidromorf"] = true, ["hiperagresif"] = true,
    ["hiperreaktif"] = true, ["hipoaktif"] = true, ["hiposensitif"] = true, ["ifa"] = true,
    ["ifaa"] = true, ["iftirasy"] = true, ["ifut"] = true, ["iluminatif"] = true,
    ["imperfektif"] = true, ["inaktif"] = true, ["inefektif"] = true, ["ineratif"] = true,
    ["infiltratif"] = true, ["inflamatif"] = true, ["injektif"] = true, ["inkonklusif"] = true,
    ["inkuisitif"] = true, ["insensitif"] = true, ["insertif"] = true, ["insisif"] = true,
    ["inspektif"] = true, ["interpretif"] = true, ["intersubjektif"] = true, ["intimidatif"] = true,
    ["introspektif"] = true, ["intrusif"] = true, ["judikatif"] = true, ["kalkulatif"] = true,
    ["kardioprotektif"] = true, ["kardioselektif"] = true, ["kemopreventif"] = true,
    ["koherensif"] = true, ["kolokatif"] = true, ["komemoratif"] = true, ["kominutif"] = true,
    ["ksatria"] = true, ["ksilem"] = true, ["ksilofon"] = true, ["ksenon"] = true, ["kserofit"] = true, ["ksantofil"] = true,
    ["kompilatif"] = true, ["komplementatif"] = true, ["komutatif"] = true, ["konsiliatif"] = true,
    ["kontraintuitif"] = true, ["kontrastif"] = true, ["kotif"] = true, ["leitmotif"] = true,
    ["malaadaptif"] = true, ["maladaptif"] = true, ["mediatif"] = true, ["memotif"] = true,
    ["menakrif"] = true, ["metakognitif"] = true, ["mint"] = true, ["mukoadhesif"] = true,
    ["multiobjektif"] = true, ["multitarif"] = true, ["neokonservatif"] = true, ["neomorf"] = true,
    ["neurodegeneratif"] = true, ["neurogeneratif"] = true, ["nonablatif"] = true,
    ["nonabrasif"] = true, ["nonadaptif"] = true, ["nonadhesif"] = true, ["nondestruktif"] = true,
    ["nondirektif"] = true, ["nondiskriminatif"] = true, ["nonefektif"] = true, ["noneksklusif"] = true,
    ["nonfiguratif"] = true, ["noninteraktif"] = true, ["nonintrusif"] = true, ["noninvasif"] = true,
    ["nonkognitif"] = true, ["nonkompetitif"] = true, ["nonkomutatif"] = true, ["nonkonduktif"] = true,
    ["nonkonservatif"] = true, ["nonkumulatif"] = true, ["nonnegatif"] = true, ["nosiseptif"] = true,
    ["observatif"] = true, ["opresif"] = true, ["overprotektif"] = true, ["pemotif"] = true,
    ["penetratif"] = true, ["penginisiatif"] = true, ["perioperatif"] = true, ["preemtif"] = true,
    ["prepotif"] = true, ["prerogratif"] = true, ["proprioseptif"] = true, ["propulsif"] = true,
    ["punitif"] = true, ["putatif"] = true, ["radiosensitif"] = true, ["redistributif"] = true,
    ["reedukatif"] = true, ["refleksif"] = true, ["reklusif"] = true, ["rekomendatif"] = true,
    ["rekursif"] = true, ["renoprotektif"] = true, ["reparatif"] = true, ["replikatif"] = true,
    ["resiprokatif"] = true, ["resolutif"] = true, ["retroreflektif"] = true, ["rif"] = true,
    ["rizomorf"] = true, ["seduktif"] = true, ["segmentatif"] = true, ["seinteraktif"] = true,
    ["semasif"] = true, ["semikuantitatif"] = true, ["serif"] = true, ["seronegatif"] = true,
    ["seropositif"] = true, ["sirkulatif"] = true, ["sitoprotektif"] = true, ["skizoafektif"] = true,
    ["statif"] = true, ["submisif"] = true, ["subordinatif"] = true, ["subtraktif"] = true,
    ["supermasif"] = true, ["taif"] = true, ["takadaptif"] = true, ["takrestriktif"] = true,
    ["taktransitif"] = true, ["tardif"] = true, ["teradaptif"] = true, ["teraspiratif"] = true,
    ["teratraktif"] = true, ["terefektif"] = true, ["tereksklusif"] = true, ["tereksplosif"] = true,
    ["terkolaboratif"] = true, ["terkreatif"] = true, ["ternegatif"] = true, ["terofensif"] = true,
    ["terpositif"] = true, ["terprimitif"] = true, ["thaif"] = true, ["ultradefensif"] = true,
    ["ultrakonservatif"] = true, ["vasoaktif"] = true, ["waif"] = true,
}

local FunnyWordSet = {}
local DailyWordSet = {}
do
-- Bank kata Lucu/Seru (Mode Santai). v4: HANYA kata KBBI V resmi di kbbi.txt.
local FUNNY_WORDS_LIST = {
    "absurd", "aduh", "aduhai", "ajaib", "alamak", "alot", "ambyar", "amburadul", "ampun", "aneh",
    "anteng", "apek", "apes", "asik", "astaga", "asyik", "awur", "ayun", "badut", "baper", "basi",
    "bawel", "becek", "begadang", "belagu", "belek", "belo", "bengong", "benjol", "berisik", "bersin",
    "bingung", "bisul", "bloon", "bocor", "bogel", "bokek", "bolot", "boncel", "bongkok", "bosan",
    "botak", "bubar", "bucin", "budek", "buluk", "buncit", "bungkuk", "burik", "buset", "buyar",
    "cakep", "canda", "cantik", "capek", "cegukan", "cekikikan", "ceking", "celoteh", "cemberut",
    "cengeng", "cengengesan", "centil", "cerewet", "ceria", "ceroboh", "cie", "cilukba", "cimplung",
    "cuan", "culun", "cupu", "curhat", "curiga", "dagelan", "dandan", "dekil", "dengkur", "diskon",
    "dodol", "doyan", "dongkol", "dungu", "dusta", "dugem", "durhaka", "edan", "egois", "ejek", "eksis",
    "elok", "emak", "emosi", "empuk", "enak", "encok", "enggak", "enteng", "eror", "estetik", "fakta",
    "fana", "fanatik", "fantasi", "foya", "frustasi", "gabut", "gaduh", "gagap", "galak", "galau",
    "gampang", "ganteng", "garuk", "gatal", "gaul", "gawat", "geblek", "geger", "gelak", "gelap",
    "geledek", "geli", "gelisah", "gemas", "gembel", "gembira", "gembul", "gempar", "gemuk", "gendeng",
    "gendut", "gengsi", "genit", "gerah", "geram", "gerutu", "gila", "girang", "gokil", "gombal",
    "gondok", "gosip", "gosong", "gratis", "greget", "grogi", "gulung", "gurih", "guyon", "halu",
    "hancur", "hantu", "haru", "haus", "heboh", "heran", "hilang", "hoki", "hore", "horor", "igau",
    "iklan", "imut", "ingus", "insaf", "intip", "iseng", "istirahat", "jabrik", "jagoan", "jahil",
    "jajan", "jail", "jambak", "jangkung", "jatuh", "jeda", "jelek", "jempol", "jengkel", "jenong",
    "jenuh", "jerawat", "jijik", "jigong", "jitu", "joget", "jomblo", "jompo", "jongkok", "jorok",
    "jujur", "julid", "jumpa", "kabur", "kacau", "kadas", "kaget", "kalap", "kalem", "kambuh", "kandas",
    "kangen", "kapok", "karbitan", "kocak", "kecut", "kece", "kecewa", "kejut", "kelakar", "kelar",
    "keliru", "kelit", "kelojotan", "kemaruk", "kemayu", "kembung", "kenyang", "kentut", "kepo",
    "kepleset", "keram", "kere", "kerempeng", "keren", "keriting", "kesal", "kesandung", "kesel",
    "kesiangan", "ketawa", "ketiduran", "ketombe", "khayal", "kidal", "kikir", "kikuk", "kipas",
    "kirik", "kodok", "kojor", "kolor", "komedi", "komedo", "konyol", "kosong", "kribo", "kucek",
    "kucel", "kudet", "kudis", "kaku", "kulit", "kumal", "kumat", "kumis", "kumpul", "kuper", "kurap",
    "kurus", "kusut", "kutu", "labil", "latah", "lawak", "lecek", "lecet", "ledek", "lega", "lelah",
    "lelet", "lemas", "lembek", "lemot", "lengah", "lenyap", "lepek", "lesu", "letih", "libur", "licik",
    "licin", "lincah", "linglung", "lipat", "lirik", "loyo", "lucu", "ludes", "lugu", "lupa", "luput",
    "lusuh", "luwes", "mabar", "mabok", "mabuk", "macet", "mager", "mahal", "main", "makin", "maklum",
    "malas", "malu", "mampet", "mampus", "mancung", "mandek", "mangkel", "manja", "mantap", "mantul",
    "marah", "masam", "matre", "meledek", "melempem", "meler", "meleyot", "melongo", "melotot", "memar",
    "memble", "menang", "mendengkur", "mengantuk", "menggeliat", "mengigau", "menguap", "menipu",
    "menjerit", "mentok", "menyengir", "merajuk", "merana", "merinding", "meriang", "merongrong",
    "mesem", "mewek", "minggat", "miring", "misuh", "modus", "mogok", "molor", "monyong", "mubazir",
    "mujur", "mules", "mulus", "mumet", "mundur", "mungil", "muntah", "murah", "murung", "musnah",
    "nakal", "narsis", "nekat", "nelangsa", "ngawur", "ngiler", "ngorok", "ngotot", "nongkrong",
    "norak", "nyanyi", "nyeleneh", "nyinyir", "obrol", "ogah", "ojol", "oleng", "omel", "omong",
    "ompong", "ongkir", "oppa", "orak", "orok", "otak", "pamer", "panas", "panik", "pansos", "panu",
    "parah", "parno", "pasrah", "patah", "payah", "pecah", "pecicilan", "pegal", "pelit", "pelor",
    "pelupa", "pemalu", "pemalas", "penasaran", "pendek", "pening", "penyok", "peot", "percaya",
    "pesek", "pikun", "pilek", "pincang", "pingsan", "pintar", "plontos", "polos", "pongah", "prihatin",
    "promo", "puas", "pucat", "pusing", "puyeng", "rajin", "ramai", "rancu", "rapuh", "rawan",
    "rebahan", "receh", "rehat", "remeh", "rempong", "repot", "resah", "rewel", "riang", "ribet",
    "ribut", "rileks", "rindu", "ringkih", "risau", "risih", "riuh", "robek", "roboh", "rontok", "rugi",
    "rusuh", "ruwet", "sabar", "sakit", "salah", "salting", "santai", "sarap", "sayang", "sebal",
    "sebel", "sedih", "segan", "segar", "semaput", "sembrono", "sempoyongan", "senang", "sendawa",
    "sendu", "sengit", "sengsara", "senyum", "sepi", "serakah", "seram", "serbu", "serius", "seru",
    "sesak", "sesat", "setan", "setia", "sial", "sialan", "sibuk", "sigap", "sikat", "silau", "simpel",
    "sindiran", "singkat", "sipit", "sok", "sombong", "songong", "sopan", "spontan", "stres", "sultan",
    "sumpek", "sungkan", "suntuk", "supel", "suram", "susah", "syok", "tabrak", "takjub", "takut",
    "tamak", "tamat", "tampan", "tangis", "tawa", "tebal", "tebar", "tegang", "tegar", "tekor", "telat",
    "teledor", "tembem", "tenang", "tengil", "tepar", "terbahak", "terbelalak", "tercengang",
    "tergelak", "terjatuh", "terkejut", "terpeleset", "terpesona", "tersandung", "tersenyum",
    "tersesat", "tertawa", "tidur", "tirus", "tonggos", "tumbang", "tumpah", "tuntas", "ulah", "ulet",
    "umpat", "unyu", "upil", "urakan", "usil", "utang", "viral", "vokal", "waduh", "wajar", "wangi",
    "waras", "waswas", "wujud", "yakin", "yatim", "yuk", "zombi", "zalim", "zaman",
}

-- Bank kata Harian (Mode Santai). v4: HANYA kata KBBI V resmi di kbbi.txt.
local DAILY_WORDS_LIST = {
    "bakso", "seblak", "cilok", "cireng", "cimol", "basreng", "batagor", "martabak", "ketoprak",
    "pecel", "rendang", "soto", "rawon", "gudeg", "opor", "ketupat", "lontong", "pempek", "tekwan",
    "rujak", "lotek", "karedok", "sate", "gulai", "tongseng", "bakmi", "bihun", "nasi", "bubur",
    "gorengan", "bakwan", "mendoan", "pastel", "lemper", "klepon", "cenil", "serabi", "pukis", "bika",
    "bolu", "donat", "roti", "kerupuk", "keripik", "emping", "rempeyek", "tempe", "tahu", "telur",
    "ayam", "ikan", "udang", "sambal", "kecap", "saus", "kopi", "teh", "susu", "boba", "cendol",
    "dawet", "cincau", "jus", "sirup", "jamu", "wedang", "bajigur", "bandrek", "sekoteng", "kolak",
    "puding", "agar", "permen", "cokelat", "coklat", "keju", "mentega", "madu", "gula", "garam", "lada",
    "bawang", "cabai", "cabe", "tomat", "timun", "wortel", "bayam", "kangkung", "sawi", "kubis",
    "terong", "kentang", "singkong", "ubi", "jagung", "kacang", "pisang", "mangga", "apel", "jeruk",
    "anggur", "semangka", "melon", "nanas", "pepaya", "jambu", "durian", "rambutan", "manggis", "salak",
    "kelapa", "alpukat", "stroberi", "kurma", "sawo", "makan", "minum", "bangun", "mandi", "gosok",
    "cuci", "jemur", "setrika", "sapu", "pel", "masak", "goreng", "rebus", "kukus", "bakar", "panggang",
    "potong", "belanja", "bayar", "kerja", "lembur", "gajian", "cuti", "sekolah", "kuliah", "belajar",
    "baca", "tulis", "hitung", "ujian", "tugas", "skripsi", "wisuda", "kelas", "guru", "dosen", "murid",
    "teman", "sahabat", "tetangga", "keluarga", "ayah", "ibu", "kakak", "adik", "kakek", "nenek",
    "paman", "bibi", "sepupu", "pacar", "suami", "istri", "anak", "bayi", "balita", "remaja", "dewasa",
    "warga", "rakyat", "jalan", "lari", "lompat", "duduk", "berdiri", "tiduran", "dengar", "gambar",
    "lukis", "foto", "video", "rekam", "edit", "kirim", "terima", "telepon", "pesan", "status",
    "komentar", "suka", "simpan", "unduh", "unggah", "cari", "tanya", "jawab", "cerita", "bercanda",
    "menangis", "bangga", "bahagia", "lapar", "sehat", "demam", "batuk", "flu", "mual", "kram",
    "keseleo", "kurir", "paket", "rumah", "kamar", "dapur", "teras", "garasi", "taman", "kebun",
    "pagar", "pintu", "jendela", "atap", "lantai", "dinding", "kasur", "bantal", "guling", "selimut",
    "lemari", "meja", "kursi", "sofa", "karpet", "tirai", "lampu", "kulkas", "kompor", "wajan", "panci",
    "piring", "mangkok", "mangkuk", "gelas", "cangkir", "sendok", "garpu", "pisau", "talenan",
    "saringan", "ceret", "teko", "termos", "ember", "gayung", "sabun", "sampo", "handuk", "pasta",
    "sisir", "cermin", "bedak", "parfum", "baju", "kaos", "kemeja", "jaket", "celana", "rok", "daster",
    "piyama", "sarung", "peci", "topi", "kerudung", "jilbab", "sepatu", "sandal", "sendal", "tas",
    "ransel", "dompet", "kunci", "jam", "kacamata", "payung", "mantel", "helm", "buku", "pena",
    "pulpen", "pensil", "spidol", "penghapus", "penggaris", "gunting", "lem", "kertas", "map", "kapur",
    "papan", "komputer", "laptop", "ponsel", "gawai", "layar", "tetikus", "kabel", "colokan", "baterai",
    "sinyal", "kuota", "aplikasi", "gim", "akun", "sandi", "kamera", "motor", "mobil", "sepeda",
    "becak", "angkot", "bus", "kereta", "pesawat", "kapal", "perahu", "ojek", "taksi", "truk", "delman",
    "roket", "matahari", "bulan", "bintang", "awan", "langit", "hujan", "gerimis", "petir", "kilat",
    "angin", "badai", "pelangi", "embun", "kabut", "gunung", "bukit", "lembah", "hutan", "pohon",
    "daun", "bunga", "rumput", "akar", "batang", "ranting", "sungai", "danau", "laut", "pantai",
    "ombak", "pasir", "batu", "tanah", "lumpur", "api", "air", "asap", "kucing", "burung", "bebek",
    "angsa", "kambing", "sapi", "kerbau", "kuda", "kelinci", "hamster", "tikus", "cicak", "tokek",
    "katak", "ular", "buaya", "kura", "penyu", "hiu", "paus", "gurita", "kepiting", "semut", "nyamuk",
    "lalat", "lebah", "tawon", "kupu", "capung", "belalang", "jangkrik", "kecoa", "laba", "cacing",
    "siput", "bekicot", "gajah", "jerapah", "singa", "harimau", "macan", "beruang", "panda", "monyet",
    "kera", "gorila", "rusa", "kancil", "tupai", "kelelawar", "elang", "gagak", "merpati", "beo",
    "parkit", "penguin", "unta", "zebra", "pasar", "warung", "toko", "kantin", "restoran", "kafe",
    "hotel", "kantor", "pabrik", "bengkel", "salon", "klinik", "apotek", "masjid", "gereja", "pura",
    "vihara", "stasiun", "terminal", "bandara", "pelabuhan", "stadion", "lapangan", "kolam", "bola",
    "basket", "voli", "tenis", "renang", "silat", "karate", "tinju", "panah", "catur", "karambol",
    "congklak", "kelereng", "gasing", "layangan", "esok", "lusa", "kemarin", "tadi", "nanti", "aman",
    "beres", "ekonomi", "ekonom", "ekonomis", "makroekonomi", "mikroekonomi", "inflasi", "deflasi",
    "stagflasi", "hiperinflasi", "resesi", "depresi", "devaluasi", "revaluasi", "depresiasi",
    "apresiasi", "amortisasi", "fluktuasi", "volatilitas", "monopoli", "oligopoli", "duopoli",
    "monopsoni", "oligopsoni", "kartel", "konglomerasi", "konglomerat", "subsidi", "tarif", "embargo",
    "dumping", "proteksi", "proteksionisme", "deregulasi", "regulasi", "privatisasi", "nasionalisasi",
    "globalisasi", "liberalisasi", "kapitalisme", "kapitalis", "sosialisme", "merkantilisme",
    "komoditas", "komoditi", "produksi", "produsen", "produktivitas", "distribusi", "distributor",
    "konsumsi", "konsumen", "konsumerisme", "konsumtif", "permintaan", "penawaran", "keseimbangan",
    "elastisitas", "utilitas", "efisiensi", "efektivitas", "kelangkaan", "surplus", "defisit", "neraca",
    "fiskal", "moneter", "anggaran", "pendapatan", "pemasukan", "pengeluaran", "pertumbuhan",
    "pembangunan", "kemiskinan", "pengangguran", "kesejahteraan", "ketimpangan", "bank", "bankir",
    "perbankan", "nasabah", "tabungan", "menabung", "deposito", "giro", "cek", "bilyet", "wesel",
    "transfer", "kliring", "valuta", "valas", "kurs", "devisa", "rupiah", "dolar", "euro", "yen",
    "yuan", "ringgit", "won", "kredit", "kreditur", "debit", "debitur", "pinjaman", "pinjol", "hutang",
    "piutang", "cicilan", "angsuran", "tenor", "suku", "margin", "nisbah", "syariah", "riba", "gadai",
    "pegadaian", "agunan", "jaminan", "hipotek", "fidusia", "kolateral", "likuiditas", "solvabilitas",
    "rentabilitas", "profitabilitas", "likuid", "likuidasi", "pailit", "bangkrut", "restrukturisasi",
    "akuisisi", "merger", "divestasi", "investasi", "investor", "portofolio", "saham", "obligasi",
    "sukuk", "reksadana", "dividen", "kupon", "bursa", "emiten", "ipo", "broker", "pialang",
    "sekuritas", "spekulan", "spekulasi", "arbitrase", "indeks", "kapitalisasi", "valuasi",
    "prospektus", "aset", "ekuitas", "liabilitas", "modal", "permodalan", "ventura", "inkubator",
    "rintisan", "korporasi", "perseroan", "koperasi", "waralaba", "lisensi", "royalti", "paten",
    "merek", "akuntansi", "akuntan", "audit", "auditor", "jurnal", "kas", "kasir", "untung", "omzet",
    "omset", "profit", "bruto", "neto", "netto", "tara", "beban", "biaya", "ongkos", "penyusutan",
    "akumulasi", "rekonsiliasi", "saldo", "mutasi", "pajak", "perpajakan", "bea", "cukai", "retribusi",
    "pungutan", "iuran", "sumbangan", "zakat", "infak", "sedekah", "wakaf", "faktur", "kuitansi",
    "kwitansi", "nota", "struk", "bon", "resi", "tagihan", "rekening", "uang", "duit", "kembalian",
    "tunai", "nontunai", "kartu", "asuransi", "premi", "polis", "klaim", "aktuaria", "aktuaris", "dana",
    "pensiun", "pesangon", "gaji", "upah", "honor", "insentif", "bonus", "tunjangan", "komisi", "bazar",
    "ekspo", "pameran", "lelang", "tender", "kontrak", "kesepakatan", "transaksi", "dagang", "pedagang",
    "perdagangan", "niaga", "perniagaan", "bisnis", "pebisnis", "pengusaha", "wirausaha", "wiraswasta",
    "mitra", "kemitraan", "ekspor", "eksportir", "impor", "importir", "pabean", "logistik", "ekspedisi",
    "kargo", "kontainer", "gudang", "stok", "persediaan", "inventaris", "pasokan", "pemasok", "suplai",
    "vendor", "agen", "grosir", "eceran", "ritel", "retail", "kios", "lapak", "gerai", "cabang", "mal",
    "minimarket", "swalayan", "pelanggan", "pembeli", "penjual", "pemasaran", "promosi", "brosur",
    "katalog", "potongan", "rabat", "harga", "banderol", "tawar", "menawar", "negosiasi", "laku",
    "laris", "obral", "borong", "kulakan", "ecer", "peluang", "risiko", "strategi", "target", "kuartal",
    "tahunan", "dokter", "perawat", "bidan", "apoteker", "polisi", "tentara", "hakim", "jaksa",
    "pengacara", "notaris", "arsitek", "insinyur", "teknisi", "montir", "tukang", "kuli", "petani",
    "nelayan", "peternak", "penjahit", "koki", "barista", "pelayan", "pramusaji", "satpam", "sopir",
    "supir", "pilot", "pramugari", "masinis", "nakhoda", "wartawan", "jurnalis", "penulis", "penyanyi",
    "aktor", "aktris", "pelawak", "komika", "desainer", "admin", "sekretaris", "manajer", "direktur",
    "bos", "karyawan", "pegawai", "buruh", "magang", "relawan", "ketua", "wakil", "anggota", "lurah",
    "camat", "bupati", "walikota", "gubernur", "menteri", "presiden", "kepala", "rambut", "wajah",
    "muka", "dahi", "alis", "mata", "hidung", "pipi", "telinga", "kuping", "mulut", "bibir", "gigi",
    "lidah", "dagu", "leher", "bahu", "pundak", "lengan", "siku", "tangan", "jari", "kuku", "dada",
    "perut", "pinggang", "punggung", "paha", "lutut", "betis", "kaki", "tumit", "jantung", "paru",
    "hati", "ginjal", "lambung", "usus", "darah", "tulang", "otot", "keringat", "obat", "resep",
    "vitamin", "vaksin", "suntik", "infus", "perban", "plester", "salep", "tetes", "tablet", "kapsul",
    "puyer", "rawat", "inap", "operasi", "internet", "jaringan", "server", "domain", "situs", "web",
    "blog", "email", "notifikasi", "profil", "beranda", "unggahan", "konten", "balasan", "pengikut",
    "blokir", "lapor", "privasi", "keamanan", "verifikasi", "kode", "pin", "daftar", "hapus", "salin",
    "tempel", "ulang", "sentuh", "tombol", "menu", "opsi", "pengaturan", "suara", "volume", "kecerahan",
    "pengisi", "daya", "memori", "penyimpanan", "galeri", "album", "rekaman", "panggilan", "kontak",
    "kalender", "alarm", "kalkulator", "catatan", "peta", "navigasi", "rute", "jarak", "lancar", "tol",
    "islam", "islami", "muslim", "muslimin", "muslimat", "mukmin", "mukminin", "mukminat", "iman",
    "tauhid", "syahadat", "salat", "wudu", "wudhu", "tayamum", "junub", "janabah", "hadas", "najis",
    "taharah", "istinja", "suci", "azan", "adzan", "iqamat", "muazin", "muadzin", "imam", "makmum",
    "masbuk", "jemaah", "jamaah", "saf", "kiblat", "mihrab", "mimbar", "musala", "mushola", "surau",
    "langgar", "sajadah", "mukena", "kopiah", "sorban", "gamis", "rukuk", "ruku", "iktidal", "sujud",
    "tasyahud", "salam", "kunut", "witir", "tarawih", "tahajud", "duha", "rawatib", "istikharah",
    "hajat", "taubat", "jumat", "khutbah", "khotbah", "khatib", "bilal", "marbot", "puasa", "saum",
    "sahur", "imsak", "iftar", "takjil", "ramadan", "ramadhan", "lailatulqadar", "iktikaf", "itikaf",
    "fidyah", "kafarat", "kifarat", "qada", "fitrah", "nisab", "haul", "amil", "mustahik", "muzaki",
    "waqaf", "hibah", "wasiat", "faraid", "waris", "haji", "umrah", "umroh", "ihram", "tawaf", "sai",
    "tahalul", "wukuf", "arafah", "mina", "muzdalifah", "jumrah", "jamarat", "mabrur", "kaabah",
    "zamzam", "hajar", "makkah", "mekah", "madinah", "nabawi", "kurban", "akikah", "sembelih", "halal",
    "haram", "makruh", "mubah", "sunah", "sunnah", "wajib", "fardu", "ain", "kifayah", "syariat",
    "fikih", "fatwa", "mufti", "kadi", "kias", "mazhab", "alquran", "mushaf", "wahyu", "ayat", "surah",
    "surat", "juz", "hizib", "tafsir", "mufasir", "qiraah", "qiraat", "qari", "qariah", "tilawah",
    "tadarus", "tartil", "tahfiz", "hafiz", "hafizah", "khatam", "hadis", "sanad", "matan", "rawi",
    "sahih", "hasan", "daif", "mutawatir", "ahad", "sirah", "tarikh", "riwayat", "doa", "zikir",
    "dzikir", "wirid", "tasbih", "tahmid", "takbir", "tahlil", "istigfar", "basmalah", "bismillah",
    "hamdalah", "alhamdulillah", "insyaallah", "masyaallah", "astagfirullah", "selawat", "maulid",
    "barzanji", "qasidah", "kasidah", "nasyid", "marawis", "hadrah", "rebana", "ratib", "yasin",
    "tahlilan", "pengajian", "majelis", "taklim", "dakwah", "dai", "mubalig", "ustaz", "ustazah",
    "ustadzah", "kiai", "ulama", "syekh", "habib", "buya", "santri", "santriwati", "pesantren",
    "madrasah", "akhlak", "adab", "ikhlas", "tawakal", "syukur", "kanaah", "tawadu", "tawaduk", "wara",
    "zuhud", "ridha", "rida", "reda", "amanah", "sidik", "tablig", "fatanah", "istiqamah", "istikamah",
    "ikhtiar", "muhasabah", "tafakur", "tadabur", "khusyuk", "khusuk", "takwa", "saleh", "salihah",
    "solehah", "ihsan", "silaturahmi", "silaturahim", "tasamuh", "toleransi", "musyawarah", "adil",
    "rahmat", "berkah", "berkat", "hidayah", "taufik", "magfirah", "ampunan", "syafaat", "karamah",
    "mukjizat", "makrifat", "tarekat", "hakikat", "tasawuf", "sufi", "wali", "aulia", "salik",
    "mursyid", "baiat", "dosa", "maksiat", "syirik", "musyrik", "kufur", "kafir", "munafik", "fasik",
    "murtad", "bidah", "khurafat", "takhayul", "ria", "sumah", "ujub", "takabur", "hasad", "dengki",
    "gibah", "fitnah", "dzalim", "aniaya", "bakhil", "israf", "tabzir", "suuzan", "husnuzan",
    "husnudzon", "allah", "ilahi", "rahman", "rahim", "malik", "kudus", "malaikat", "jibril", "mikail",
    "atid", "jin", "iblis", "syaitan", "dajal", "nabi", "rasul", "ululazmi", "tabiin", "khulafa",
    "khalifah", "khilafah", "ansar", "muhajirin", "quraisy", "isra", "taurat", "zabur", "injil",
    "suhuf", "kitab", "kiamat", "akhirat", "barzakh", "mahsyar", "mizan", "sirat", "hisab", "syurga",
    "surga", "jannah", "firdaus", "naim", "neraka", "jahanam", "pahala", "ganjaran", "azab", "siksa",
    "wafat", "jenazah", "kafan", "kain", "kubur", "ziarah", "takziah", "talkin", "syahid", "syuhada",
    "jihad", "mujahid", "mujahidin", "muharam", "safar", "rabiulawal", "rabiulakhir", "jumadilawal",
    "jumadilakhir", "rajab", "syaban", "syawal", "zulkaidah", "zulhijah", "idulfitri", "iduladha",
    "lebaran", "asyura", "tasyrik", "nikah", "akad", "ijab", "kabul", "mahar", "saksi", "walimah",
    "khitbah", "taaruf", "mahram", "muhrim", "aurat", "hijab", "khimar", "cadar", "talak", "rujuk",
    "idah", "khuluk", "nafkah", "sakinah",
}

for _, w in ipairs(FUNNY_WORDS_LIST) do
    FunnyWordSet[w] = true
end
for _, w in ipairs(DAILY_WORDS_LIST) do
    DailyWordSet[w] = true
end
end

-- v4.1: HANYA kata KBBI V/VI asli yang terverifikasi untuk memperkaya counter KS dan akhiran mematikan (-ps/-ks/-tz/-rf/-if).
-- Tetap bebas dari kata Inggris mentah / kata karangan.
KBBI_VERIFIED_EXTRAS = {
    "ksi", "ksatria", "ksilem", "ksilofon", "ksenon", "kserofit", "ksantofil",
    "korps", "triseps", "forseps", "kuadriseps", "relaps", "prolaps",
    "apeks", "sintaks", "sfinks", "feniks", "faks", "detoks", "influks", "kaliks", "faringks", "laringks",
    "hertz", "kilohertz", "megahertz", "gigahertz", "terahertz",
    "fyord", "konsern", "antropomorf", "biomorf", "geomorf", "homomorf", "megavolt", "miliwatt",
    "distributif", "federatif", "kompensatif", "kompresif", "konstitutif", "kontributif",
    "nutritif", "pejoratif", "prediktif", "preservatif", "regeneratif", "reproduktif",
    "repulsif", "retrospektif", "signifikatif", "ultimatif", "eruptif", "evasif",
    "festif", "fugitif", "kombatif", "kombinatif", "konfirmatif", "konsolidatif",
    "motivatif", "natif", "obligatif", "prohibitif", "proliferatif", "propagatif",
    "reversif", "rotatif", "simulatif", "subjungtif", "volatif",
    -- Counter awalan 2-huruf langka KBBI V/VI resmi (ts-, pt-, pn-, mb-, gn-, mn-, sf-, zw-)
    "tsunami", "tsar", "tsetse",
    "ptialin", "ptomaina", "ptosis", "pteridofita",
    "pneumonia", "pneumatik", "pneumatika", "pneumatofor", "pneumatofos",
    "pneumokoniosis", "pneumologi", "pneumonitis",
    "mbak", "mbah", "mbakyu", "mbok", "mbeling",
    "gnosis", "gneis", "mnemonik", "sfingter", "sferoid", "sfera", "zwiterion",
}

EndsWith = function(str, suffix)
    local strLen = #str
    local sufLen = #suffix
    if strLen < sufLen or sufLen == 0 then
        return false
    end
    return string.sub(str, strLen - sufLen + 1) == suffix
end

GetKillerScore = function(word)
    local kbbi5Bonus = KBBI6_EXTRA_SET[word] and 0 or 6
    for _, rule in ipairs(PRIORITY_1_SUFFIXES) do
        if EndsWith(word, rule.suffix) then
            return rule.score + kbbi5Bonus, 1, rule.suffix
        end
    end
    for _, rule in ipairs(PRIORITY_2_SUFFIXES) do
        if EndsWith(word, rule.suffix) then
            return rule.score, 2, rule.suffix
        end
    end
    for _, suffix in ipairs(PRIORITY_3_SUFFIXES) do
        if EndsWith(word, suffix) then
            return 30, 2, suffix
        end
    end
    return 0, 0, nil
end

-- Hash ringan untuk variasi urutan kata di Mode Santai agar terasa natural & tidak monoton
WordVarietyHash = function(word)
    local h = 2166136261
    for i = 1, #word do
        h = (h * 16777619 + string.byte(word, i)) % 1000003
    end
    return h
end

-- Deteksi kata yang terasa asing/ilmiah/teknis/dinosaurus agar TIDAK muncul di Mode Santai (anti-dicurigai!)
local function IsWeirdForCasual(word)
    if string.find(word, "[xqzvf]") then
        return true
    end
    if string.find(word, "ae") or string.find(word, "oe") or string.find(word, "eu")
        or string.find(word, "uo") or string.find(word, "ue") or string.find(word, "ii")
        or string.find(word, "uu") or string.find(word, "ee") or string.find(word, "aa")
        or string.find(word, "oo") or string.find(word, "iu") or string.find(word, "oa")
        or string.find(word, "ea") then
        return true
    end
    local weirdPatterns = {
        "saurus", "raptor", "pteryx", "logi", "grafi", "metri", "fobia", "filia",
        "itis", "ektomi", "skopi", "morf", "plasma", "genik", "tropik", "oksida",
        "klorida", "elektro", "mikro", "makro", "pseudo", "hetero", "poli", "mono",
        "neuro", "psiko", "kardio", "gastro", "hepato", "hiper", "hipo", "ultra",
        "proto", "endo", "ekto", "meso", "hidro", "bakteri", "kinetik", "statik",
    }
    for _, pat in ipairs(weirdPatterns) do
        if string.find(word, pat, 1, true) then
            return true
        end
    end
    return false
end

-- Cek apakah suatu kata adalah turunan berimbuhan yang wajar dari kata sehari-hari (mis: makanan, bermain, kesehatan)
local function IsEverydayDerived(word)
    local len = #word
    if len < 5 or len > 11 then return false end
    local function CheckRoot(r)
        return #r >= 3 and (DailyWordSet[r] == true or FunnyWordSet[r] == true)
    end
    -- Cek akhiran umum (-an, -kan, -i, -nya)
    if EndsWith(word, "an") and CheckRoot(string.sub(word, 1, len - 2)) then return true end
    if EndsWith(word, "kan") and CheckRoot(string.sub(word, 1, len - 3)) then return true end
    if EndsWith(word, "nya") and CheckRoot(string.sub(word, 1, len - 3)) then return true end
    if EndsWith(word, "i") and CheckRoot(string.sub(word, 1, len - 1)) then return true end
    -- Cek awalan umum (ber-, ter-, di-, me-, mem-, men-, meng-, pe-, se-, ke-)
    local pres = { "ber", "ter", "mem", "men", "meng", "di", "me", "pe", "se", "ke" }
    for _, p in ipairs(pres) do
        if len > #p + 2 and string.sub(word, 1, #p) == p then
            local rest = string.sub(word, #p + 1)
            if CheckRoot(rest) then return true end
            if EndsWith(rest, "an") and CheckRoot(string.sub(rest, 1, #rest - 2)) then return true end
            if EndsWith(rest, "kan") and CheckRoot(string.sub(rest, 1, #rest - 3)) then return true end
        end
    end
    return false
end

-- Skor Mode Santai: prioritaskan kata sehari-hari (HRN) & santai (FUN) yang natural & tidak aneh (anti-dicurigai!)
GetCasualScore = function(word, brutalTier)
    local isDaily = DailyWordSet[word] == true
    local isFunny = FunnyWordSet[word] == true
    local isEasyEnding = (brutalTier == 0)

    if isDaily and isEasyEnding then
        return 230, "HRN"
    elseif isFunny and isEasyEnding then
        return 215, "FUN"
    elseif isDaily and brutalTier == 2 then
        return 175, "HRN"
    elseif isFunny and brutalTier == 2 then
        return 165, "FUN"
    elseif isDaily then
        return 135, "HRN"
    elseif isFunny then
        return 125, "FUN"
    end

    -- Kata turunan dari kata sehari-hari (mis: makanan, bermain, berjalan, kesehatan) -> sangat natural!
    if isEasyEnding and IsEverydayDerived(word) and not IsWeirdForCasual(word) then
        return 155, "HRN"
    end

    -- Kata aneh / ilmiah / dinosaurus / huruf langka -> turunkan jauh ke bawah agar TIDAK muncul di Mode Santai!
    if IsWeirdForCasual(word) then
        return isEasyEnding and 14 or 5, "BRT"
    end

    if isEasyEnding then
        local len = #word
        local lastCh = string.sub(word, len, len)
        local friendlyEnd = (string.find("aiueonrtkslmgh", lastCh, 1, true) ~= nil)
        local bonus = friendlyEnd and 10 or 0
        if len >= 4 and len <= 7 then
            return 100 + bonus, "SNT"
        elseif len >= 3 and len <= 9 then
            return 82 + bonus, "SNT"
        else
            return 48 + bonus, "SNT"
        end
    elseif brutalTier == 2 then
        return 35, "SNT"
    else
        -- Fallback terakhir: kata mode brutal jika tidak ada kata harian/mudah untuk awalan tersebut
        return 8, "BRT"
    end
end
end -- // END SCORING SCOPE //

-- // 4. PEMBUATAN FLOATING HUD MODERN //
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = GUI_NAME
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.DisplayOrder = 999
ScreenGui.Parent = GuiParent

local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Size = UDim2.new(0, CONFIG.WINDOW_WIDTH, 0, CONFIG.COMPACT_HEIGHT)
MainFrame.Position = UDim2.new(0.5, -math.floor(CONFIG.WINDOW_WIDTH / 2), 0, 6)
MainFrame.BackgroundColor3 = COLORS.BG_MAIN
MainFrame.BackgroundTransparency = 0.14
MainFrame.BorderSizePixel = 0
MainFrame.ClipsDescendants = true
MainFrame.ZIndex = 10
MainFrame.Parent = ScreenGui

do
    local MainCorner = Instance.new("UICorner")
    MainCorner.CornerRadius = UDim.new(0, 9)
    MainCorner.Parent = MainFrame

    local MainStroke = Instance.new("UIStroke")
    MainStroke.Color = COLORS.BORDER
    MainStroke.Thickness = 1.2
    MainStroke.Transparency = 0.25
    MainStroke.Parent = MainFrame
end

local TopAccentBar = Instance.new("Frame")
TopAccentBar.Name = "TopAccentBar"
TopAccentBar.Size = UDim2.new(1, 0, 0, 2)
TopAccentBar.Position = UDim2.new(0, 0, 0, 0)
TopAccentBar.BackgroundColor3 = COLORS.CASUAL_STROKE
TopAccentBar.BorderSizePixel = 0
TopAccentBar.ZIndex = 5
TopAccentBar.Parent = MainFrame

-- // 4A. HEADER BAR (AREA DRAG + TOMBOL KONTROL) //
local Header = Instance.new("Frame")
Header.Name = "Header"
Header.Size = UDim2.new(1, 0, 0, CONFIG.HEADER_HEIGHT)
Header.Position = UDim2.new(0, 0, 0, 0)
Header.BackgroundColor3 = COLORS.BG_HEADER
Header.BorderSizePixel = 0
Header.Active = true
Header.Parent = MainFrame

do
    local HeaderDivider = Instance.new("Frame")
    HeaderDivider.Size = UDim2.new(1, 0, 0, 1)
    HeaderDivider.Position = UDim2.new(0, 0, 1, -1)
    HeaderDivider.BackgroundColor3 = COLORS.BORDER
    HeaderDivider.BackgroundTransparency = 0.55
    HeaderDivider.BorderSizePixel = 0
    HeaderDivider.Parent = Header
end

local StatusDot = Instance.new("Frame")
StatusDot.Name = "StatusDot"
StatusDot.Size = UDim2.new(0, 6, 0, 6)
StatusDot.Position = UDim2.new(0, 6, 0.5, -3)
StatusDot.BackgroundColor3 = COLORS.ACCENT
StatusDot.BorderSizePixel = 0
StatusDot.Parent = Header

do
    local DotCorner = Instance.new("UICorner")
    DotCorner.CornerRadius = UDim.new(1, 0)
    DotCorner.Parent = StatusDot
end

local TitleLabel = Instance.new("TextLabel")
TitleLabel.Name = "TitleLabel"
TitleLabel.Size = UDim2.new(1, -309, 1, 0)
TitleLabel.Position = UDim2.new(0, 16, 0, 0)
TitleLabel.BackgroundTransparency = 1
TitleLabel.Font = Enum.Font.GothamBold
TitleLabel.Text = "SK Killer"
TitleLabel.TextColor3 = COLORS.TEXT_PRIMARY
TitleLabel.TextSize = 10
TitleLabel.TextXAlignment = Enum.TextXAlignment.Left
TitleLabel.TextTruncate = Enum.TextTruncate.AtEnd
TitleLabel.Parent = Header

local SleepBtn, SeatBtn, ModeBtn, AutoBtn, TypeBtn, ResetBtn, ExpandBtn, CloseBtn
do
    local function CreateHeaderButton(name, text, width, rightOffset, bgColor, textColor)
        local btn = Instance.new("TextButton")
        btn.Name = name
        btn.Size = UDim2.new(0, width, 0, 17)
        btn.Position = UDim2.new(1, rightOffset, 0.5, -8)
        btn.BackgroundColor3 = bgColor
        btn.BorderSizePixel = 0
        btn.AutoButtonColor = false
        btn.Font = Enum.Font.GothamBold
        btn.Text = text
        btn.TextColor3 = textColor
        btn.TextSize = 8
        btn.Parent = Header

        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, 5)
        corner.Parent = btn

        return btn
    end

    SleepBtn = CreateHeaderButton("SleepBtn", "ZZZ", 28, -289, COLORS.BG_SURFACE, COLORS.TEXT_MUTED)
    SeatBtn = CreateHeaderButton("SeatBtn", "SEAT", 30, -258, COLORS.BG_SURFACE, COLORS.TEXT_MUTED)
    ProEngine.Attack.Btn = CreateHeaderButton("AttackBtn", "SRG", 30, -225, COLORS.BG_SURFACE, COLORS.TEXT_MUTED)
    ModeBtn = CreateHeaderButton("ModeBtn", "SNT", 32, -192, COLORS.CASUAL_BG, COLORS.CASUAL_TEXT)
    AutoBtn = CreateHeaderButton("AutoBtn", "AUTO", 30, -157, COLORS.ACCENT_DARK, COLORS.ACCENT_TEXT)
    TypeBtn = CreateHeaderButton("TypeBtn", "OFF", 30, -124, COLORS.BG_SURFACE, COLORS.TEXT_MUTED)
    ProEngine.SettingsUI.Btn = CreateHeaderButton("CfgBtn", "CFG", 24, -91, COLORS.BG_SURFACE, COLORS.CUSTOM_TEXT)
    ExpandBtn = CreateHeaderButton("ExpandBtn", "+", 18, -64, COLORS.BG_SURFACE, COLORS.TEXT_PRIMARY)
    ProEngine.UI.MinBtn = CreateHeaderButton("MinBtn", "_", 18, -43, COLORS.BG_SURFACE, COLORS.TEXT_MUTED)
    CloseBtn = CreateHeaderButton("CloseBtn", "X", 18, -22, Color3.fromRGB(69, 10, 10), COLORS.USED_TEXT)
end

-- // 4B. BARIS FILTER DUAL: AWALAN (AUTO/MANUAL) + UJUNG TARGET (MIS: if, x, ks) //
local SearchBox, SearchStroke, ClearSearchBtn
local SuffixBox, SuffixStroke, ClearSuffixBtn, SuffixTagLbl
do
    local FilterRow = Instance.new("Frame")
    FilterRow.Name = "FilterRow"
    FilterRow.Size = UDim2.new(1, -12, 0, CONFIG.FILTER_HEIGHT - 3)
    FilterRow.Position = UDim2.new(0, 6, 0, CONFIG.HEADER_HEIGHT + 3)
    FilterRow.BackgroundTransparency = 1
    FilterRow.Parent = MainFrame

    local function CreateFilterInput(name, pos, size, prefixTag, placeholder)
        local boxFrame = Instance.new("Frame")
        boxFrame.Name = name .. "Container"
        boxFrame.Position = pos
        boxFrame.Size = size
        boxFrame.BackgroundColor3 = COLORS.BG_SURFACE
        boxFrame.BorderSizePixel = 0
        boxFrame.Parent = FilterRow

        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, 5)
        corner.Parent = boxFrame

        local stroke = Instance.new("UIStroke")
        stroke.Color = COLORS.BORDER
        stroke.Thickness = 1
        stroke.Parent = boxFrame

        local tagLbl = Instance.new("TextLabel")
        tagLbl.Size = UDim2.new(0, 32, 1, 0)
        tagLbl.Position = UDim2.new(0, 5, 0, 0)
        tagLbl.BackgroundTransparency = 1
        tagLbl.Font = Enum.Font.GothamBold
        tagLbl.Text = prefixTag
        tagLbl.TextColor3 = COLORS.TEXT_MUTED
        tagLbl.TextSize = 9
        tagLbl.TextXAlignment = Enum.TextXAlignment.Left
        tagLbl.Parent = boxFrame

        local textBox = Instance.new("TextBox")
        textBox.Name = name
        textBox.Size = UDim2.new(1, -52, 1, 0)
        textBox.Position = UDim2.new(0, 36, 0, 0)
        textBox.BackgroundTransparency = 1
        textBox.Font = Enum.Font.GothamBold
        textBox.PlaceholderText = placeholder
        textBox.PlaceholderColor3 = Color3.fromRGB(100, 116, 139)
        textBox.Text = ""
        textBox.TextColor3 = COLORS.TEXT_PRIMARY
        textBox.TextSize = 10
        textBox.TextXAlignment = Enum.TextXAlignment.Left
        textBox.ClearTextOnFocus = false
        textBox.Parent = boxFrame

        local clearBtn = Instance.new("TextButton")
        clearBtn.Name = "ClearBtn"
        clearBtn.Size = UDim2.new(0, 16, 0, 16)
        clearBtn.Position = UDim2.new(1, -16, 0.5, -8)
        clearBtn.BackgroundTransparency = 1
        clearBtn.BorderSizePixel = 0
        clearBtn.Font = Enum.Font.GothamBold
        clearBtn.Text = "×"
        clearBtn.TextColor3 = COLORS.TEXT_MUTED
        clearBtn.TextSize = 11
        clearBtn.Visible = false
        clearBtn.Parent = boxFrame

        return textBox, stroke, clearBtn, tagLbl
    end

    SearchBox, SearchStroke, ClearSearchBtn = CreateFilterInput(
        "SearchBox",
        UDim2.new(0, 0, 0, 0),
        UDim2.new(0.5, -2, 1, 0),
        "AWL:",
        "auto..."
    )

    SuffixBox, SuffixStroke, ClearSuffixBtn, SuffixTagLbl = CreateFilterInput(
        "SuffixBox",
        UDim2.new(0.5, 2, 0, 0),
        UDim2.new(0.5, -2, 1, 0),
        "UJG:",
        "if, x..."
    )
end

-- // 4C. BAR 2 KATA MENGAMBANG (SELALU TAMPIL DI ATAS) //
local QuickEmptyLabel, RetryBtn
local QuickSlots = {}
do
    local QuickBar = Instance.new("Frame")
    QuickBar.Name = "QuickBar"
    QuickBar.Size = UDim2.new(1, -12, 0, CONFIG.QUICKBAR_HEIGHT - 4)
    QuickBar.Position = UDim2.new(0, 6, 0, CONFIG.HEADER_HEIGHT + CONFIG.FILTER_HEIGHT + 3)
    QuickBar.BackgroundTransparency = 1
    QuickBar.Parent = MainFrame

    QuickEmptyLabel = Instance.new("TextLabel")
    QuickEmptyLabel.Name = "QuickEmptyLabel"
    QuickEmptyLabel.Size = UDim2.new(1, 0, 1, 0)
    QuickEmptyLabel.BackgroundTransparency = 1
    QuickEmptyLabel.Font = Enum.Font.GothamMedium
    QuickEmptyLabel.Text = "Memuat database kamus KBBI..."
    QuickEmptyLabel.TextColor3 = COLORS.TEXT_MUTED
    QuickEmptyLabel.TextSize = 10
    QuickEmptyLabel.TextTruncate = Enum.TextTruncate.AtEnd
    QuickEmptyLabel.Parent = QuickBar

    local function CreateQuickSlot(index)
        local btn = Instance.new("TextButton")
        btn.Name = "QuickWord_" .. tostring(index)
        btn.Size = UDim2.new(0.5, -2, 1, 0)
        btn.Position = index == 1 and UDim2.new(0, 0, 0, 0) or UDim2.new(0.5, 2, 0, 0)
        btn.BackgroundColor3 = COLORS.BG_SURFACE
        btn.BorderSizePixel = 0
        btn.AutoButtonColor = false
        btn.Text = ""
        btn.Visible = false
        btn.Parent = QuickBar

        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, 6)
        corner.Parent = btn

        local stroke = Instance.new("UIStroke")
        stroke.Color = COLORS.ACCENT
        stroke.Thickness = 1
        stroke.Transparency = 0.35
        stroke.Parent = btn

        local wordLbl = Instance.new("TextLabel")
        wordLbl.Name = "WordLabel"
        wordLbl.Size = UDim2.new(1, -40, 1, 0)
        wordLbl.Position = UDim2.new(0, 6, 0, 0)
        wordLbl.BackgroundTransparency = 1
        wordLbl.Font = Enum.Font.GothamBold
        wordLbl.Text = ""
        wordLbl.TextColor3 = COLORS.TEXT_PRIMARY
        wordLbl.TextSize = 11
        wordLbl.TextXAlignment = Enum.TextXAlignment.Left
        wordLbl.TextTruncate = Enum.TextTruncate.AtEnd
        wordLbl.Parent = btn

        local badge = Instance.new("TextLabel")
        badge.Name = "Badge"
        badge.Size = UDim2.new(0, 32, 0, 14)
        badge.Position = UDim2.new(1, -36, 0.5, -7)
        badge.BackgroundColor3 = COLORS.ACCENT_DARK
        badge.BorderSizePixel = 0
        badge.Font = Enum.Font.GothamBold
        badge.Text = ""
        badge.TextColor3 = COLORS.ACCENT_TEXT
        badge.TextSize = 8
        badge.Parent = btn

        local badgeCorner = Instance.new("UICorner")
        badgeCorner.CornerRadius = UDim.new(0, 4)
        badgeCorner.Parent = badge

        local slot = {
            Button = btn,
            Stroke = stroke,
            WordLabel = wordLbl,
            Badge = badge,
            Entry = nil,
        }

        QuickSlots[index] = slot
        return slot
    end

    CreateQuickSlot(1)
    CreateQuickSlot(2)

    RetryBtn = Instance.new("TextButton")
    RetryBtn.Name = "RetryBtn"
    RetryBtn.Size = UDim2.new(0, 104, 0, 22)
    RetryBtn.Position = UDim2.new(0.5, -52, 0.5, -11)
    RetryBtn.BackgroundColor3 = COLORS.ACCENT
    RetryBtn.BorderSizePixel = 0
    RetryBtn.Font = Enum.Font.GothamBold
    RetryBtn.Text = "Coba Muat Ulang"
    RetryBtn.TextColor3 = COLORS.BG_MAIN
    RetryBtn.TextSize = 10
    RetryBtn.Visible = false
    RetryBtn.ZIndex = 6
    RetryBtn.Parent = QuickBar

    local RetryCorner = Instance.new("UICorner")
    RetryCorner.CornerRadius = UDim.new(0, 5)
    RetryCorner.Parent = RetryBtn
end

-- // 4C2. BARIS COUNTER AWALAN (SISA KATA KBBI BERAWALAN IF / RF / DS / NT + AWALAN SOAL AKTIF) //
local CounterLabel = Instance.new("TextLabel")
CounterLabel.Name = "CounterLabel"
CounterLabel.Size = UDim2.new(1, -12, 0, 14)
CounterLabel.Position = UDim2.new(0, 6, 0, CONFIG.HEADER_HEIGHT + CONFIG.FILTER_HEIGHT + CONFIG.QUICKBAR_HEIGHT - 3)
CounterLabel.BackgroundTransparency = 1
CounterLabel.Font = Enum.Font.GothamMedium
CounterLabel.RichText = true
CounterLabel.Text = "SISA AWALAN: memuat KBBI..."
CounterLabel.TextColor3 = COLORS.TEXT_MUTED
CounterLabel.TextSize = 9
CounterLabel.TextXAlignment = Enum.TextXAlignment.Left
CounterLabel.TextTruncate = Enum.TextTruncate.AtEnd
CounterLabel.Parent = MainFrame

-- // 4C2B. BAR MODE SERANG (1-KLIK KUNCI AKHIRAN SAMA: AUTO | IF | KS | X | Z | F | Y | UF | IZ | SY) //
do
    local atkBar = Instance.new("Frame")
    atkBar.Name = "AttackBar"
    atkBar.Size = UDim2.new(1, -12, 0, 19)
    atkBar.Position = UDim2.new(0, 6, 0, CONFIG.COMPACT_HEIGHT - 2)
    atkBar.BackgroundTransparency = 1
    atkBar.Visible = false
    atkBar.Parent = MainFrame

    local atkLayout = Instance.new("UIListLayout")
    atkLayout.FillDirection = Enum.FillDirection.Horizontal
    atkLayout.Padding = UDim.new(0, 2)
    atkLayout.SortOrder = Enum.SortOrder.LayoutOrder
    atkLayout.Parent = atkBar

    local atkBtns = {}
    local presets = ProEngine.Attack.Presets
    local countP = #presets
    for idx, pVal in ipairs(presets) do
        local isAuto = (pVal == "AUTO")
        local b = Instance.new("TextButton")
        b.Name = "Atk_" .. pVal
        b.Size = UDim2.new(isAuto and 0.14 or ((1 - 0.14) / (countP - 1)), -2, 1, 0)
        b.LayoutOrder = idx
        b.BackgroundColor3 = COLORS.BG_SURFACE
        b.BorderSizePixel = 0
        b.AutoButtonColor = false
        b.Font = Enum.Font.GothamBold
        b.Text = isAuto and "AUTO" or string.upper(pVal)
        b.TextColor3 = COLORS.TEXT_MUTED
        b.TextSize = 8
        b.Parent = atkBar

        local bc = Instance.new("UICorner")
        bc.CornerRadius = UDim.new(0, 4)
        bc.Parent = b

        local bs = Instance.new("UIStroke")
        bs.Color = COLORS.BORDER
        bs.Thickness = 1
        bs.Transparency = 0.55
        bs.Parent = b

        table.insert(atkBtns, { val = pVal, btn = b, stroke = bs })
        TrackConnection(b.MouseButton1Click:Connect(function()
            ProEngine.Attack.Enabled = true
            ProEngine.Attack.Mode = pVal
            if pVal == "AUTO" then
                ProEngine.Attack.LockedSuffix = ""
            else
                ProEngine.Attack.LockedSuffix = pVal
            end
            if ProEngine.Actions.OnAttackChanged then
                ProEngine.Actions.OnAttackChanged(true)
            end
        end))
    end

    ProEngine.Attack.Bar = atkBar
    ProEngine.Attack.RefreshUI = function()
        local on = ProEngine.Attack.Enabled == true
        local activeSuf = (ProEngine.Attack.Mode == "AUTO")
            and ProEngine.Attack.LockedSuffix
            or ProEngine.Attack.Mode
        local btn = ProEngine.Attack.Btn
        if btn and btn.Parent then
            if on then
                btn.BackgroundColor3 = COLORS.KO_BG
                btn.TextColor3 = COLORS.KO_TEXT
                btn.Text = (activeSuf and #activeSuf > 0) and ("S:" .. string.upper(activeSuf)) or "SRG"
            else
                btn.BackgroundColor3 = COLORS.BG_SURFACE
                btn.TextColor3 = COLORS.TEXT_MUTED
                btn.Text = "SRG"
            end
        end
        for _, item in ipairs(atkBtns) do
            local isSelected = on and (ProEngine.Attack.Mode == item.val)
            local isAutoLocked = on and (ProEngine.Attack.Mode == "AUTO")
                and (ProEngine.Attack.LockedSuffix == item.val)
                and (item.val ~= "AUTO")
            if isSelected then
                item.btn.BackgroundColor3 = COLORS.KO_BG
                item.btn.TextColor3 = COLORS.KO_TEXT
                item.stroke.Color = COLORS.KO_STROKE
                item.stroke.Transparency = 0.15
            elseif isAutoLocked then
                item.btn.BackgroundColor3 = COLORS.CUSTOM_BG
                item.btn.TextColor3 = COLORS.CUSTOM_TEXT
                item.stroke.Color = COLORS.CUSTOM_STROKE
                item.stroke.Transparency = 0.2
            else
                item.btn.BackgroundColor3 = COLORS.BG_SURFACE
                item.btn.TextColor3 = COLORS.TEXT_MUTED
                item.stroke.Color = COLORS.BORDER
                item.stroke.Transparency = 0.55
            end
        end
    end

    TrackConnection(ProEngine.Attack.Btn.MouseButton1Click:Connect(function()
        ProEngine.Attack.Enabled = not ProEngine.Attack.Enabled
        if ProEngine.Attack.Enabled and ProEngine.Attack.Mode ~= "AUTO" then
            ProEngine.Attack.LockedSuffix = ProEngine.Attack.Mode
        elseif not ProEngine.Attack.Enabled and ProEngine.Attack.Mode == "AUTO" then
            ProEngine.Attack.LockedSuffix = ""
        end
        if ProEngine.Actions.OnAttackChanged then
            ProEngine.Actions.OnAttackChanged(true)
        end
    end))
end

-- // 4C3. OVERLAY MODE TIDUR (LAYAR HITAM HEMAT BATERAI, TIDAK MENGHALANGI KLIK OTOMATIS KE GAME) //
local SleepOverlay = Instance.new("Frame")
SleepOverlay.Name = "SleepOverlay"
SleepOverlay.Position = UDim2.new(0, 0, 0, -120)
SleepOverlay.Size = UDim2.new(1, 0, 1, 240)
SleepOverlay.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
SleepOverlay.BorderSizePixel = 0
SleepOverlay.Active = false
SleepOverlay.Visible = false
SleepOverlay.ZIndex = 0
SleepOverlay.Parent = ScreenGui

local SleepInfoLabel = Instance.new("TextLabel")
SleepInfoLabel.Name = "SleepInfoLabel"
SleepInfoLabel.Size = UDim2.new(1, -40, 0, 110)
SleepInfoLabel.Position = UDim2.new(0, 20, 0.5, -25)
SleepInfoLabel.BackgroundTransparency = 1
SleepInfoLabel.Font = Enum.Font.GothamMedium
SleepInfoLabel.Text = ""
SleepInfoLabel.TextColor3 = COLORS.SLEEP_TEXT
SleepInfoLabel.TextTransparency = 0.35
SleepInfoLabel.TextSize = 13
SleepInfoLabel.TextWrapped = true
SleepInfoLabel.ZIndex = 0
SleepInfoLabel.Parent = SleepOverlay

-- // 4D. EXPANDED BODY (OPSIONAL SAAT TEKAN '+': CHIP FILTER INSTAN + FULL 15 KATA + FOOTER) //
local ExpandedBody = Instance.new("Frame")
ExpandedBody.Name = "ExpandedBody"
ExpandedBody.Size = UDim2.new(1, 0, 1, -CONFIG.COMPACT_HEIGHT)
ExpandedBody.Position = UDim2.new(0, 0, 0, CONFIG.COMPACT_HEIGHT)
ExpandedBody.BackgroundTransparency = 1
ExpandedBody.Visible = false
ExpandedBody.Parent = MainFrame

ProEngine.Attack.UpdateLayout = function(animate)
    local extraH = ProEngine.Attack.Enabled and 22 or 0
    if ProEngine.Attack.Bar then
        ProEngine.Attack.Bar.Visible = ProEngine.Attack.Enabled == true
    end
    ExpandedBody.Position = UDim2.new(0, 0, 0, CONFIG.COMPACT_HEIGHT + extraH)
    ExpandedBody.Size = UDim2.new(1, 0, 1, -(CONFIG.COMPACT_HEIGHT + extraH))
    local baseH = IsExpanded and CONFIG.EXPANDED_HEIGHT or CONFIG.COMPACT_HEIGHT
    local targetSize = UDim2.new(0, CONFIG.WINDOW_WIDTH, 0, baseH + extraH)
    if animate then
        TweenService:Create(MainFrame, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            Size = targetSize,
        }):Play()
    else
        MainFrame.Size = targetSize
    end
    if ProEngine.SettingsUI and ProEngine.SettingsUI.Open and ProEngine.SettingsUI.Panel then
        local sc = tonumber(CONFIG.UI_SCALE) or 1.0
        local mp = MainFrame.AbsolutePosition
        ProEngine.SettingsUI.Panel.Position = UDim2.new(0, mp.X, 0, mp.Y + math.floor((baseH + extraH) * sc) + 6)
    end
end

do
    local ExpandDivider = Instance.new("Frame")
    ExpandDivider.Size = UDim2.new(1, -12, 0, 1)
    ExpandDivider.Position = UDim2.new(0, 6, 0, 0)
    ExpandDivider.BackgroundColor3 = COLORS.BORDER
    ExpandDivider.BackgroundTransparency = 0.55
    ExpandDivider.BorderSizePixel = 0
    ExpandDivider.Parent = ExpandedBody

    -- Bar Chip Filter Instan (ALL | 3-5 HRF | 10+ HRF | X/Z/F/Y)
    local chipBar = Instance.new("Frame")
    chipBar.Name = "ChipBar"
    chipBar.Size = UDim2.new(1, -12, 0, 17)
    chipBar.Position = UDim2.new(0, 6, 0, 4)
    chipBar.BackgroundTransparency = 1
    chipBar.Parent = ExpandedBody

    local chipLayout = Instance.new("UIListLayout")
    chipLayout.FillDirection = Enum.FillDirection.Horizontal
    chipLayout.Padding = UDim.new(0, 4)
    chipLayout.SortOrder = Enum.SortOrder.LayoutOrder
    chipLayout.Parent = chipBar

    local chipDefs = {
        { id = "ALL",   label = "SEMUA",   w = 0.22 },
        { id = "SHORT", label = "3-5 HRF", w = 0.25 },
        { id = "LONG",  label = "10+ HRF", w = 0.25 },
        { id = "RARE",  label = "X/Z/F/Y", w = 0.28 },
    }
    local chipButtons = {}
    local function RefreshChipStyles()
        for _, item in ipairs(chipButtons) do
            local active = (ProEngine.FilterChip == item.id)
            if active then
                if item.id == "RARE" then
                    item.btn.BackgroundColor3 = COLORS.BRUTAL_BG
                    item.btn.TextColor3 = COLORS.BRUTAL_TEXT
                    item.stroke.Color = COLORS.BRUTAL_STROKE
                elseif item.id == "LONG" then
                    item.btn.BackgroundColor3 = COLORS.CUSTOM_BG
                    item.btn.TextColor3 = COLORS.CUSTOM_TEXT
                    item.stroke.Color = COLORS.CUSTOM_STROKE
                elseif item.id == "SHORT" then
                    item.btn.BackgroundColor3 = COLORS.CASUAL_BG
                    item.btn.TextColor3 = COLORS.CASUAL_TEXT
                    item.stroke.Color = COLORS.CASUAL_STROKE
                else
                    item.btn.BackgroundColor3 = COLORS.ACCENT_DARK
                    item.btn.TextColor3 = COLORS.ACCENT_TEXT
                    item.stroke.Color = COLORS.ACCENT
                end
                item.stroke.Transparency = 0.2
            else
                item.btn.BackgroundColor3 = COLORS.BG_SURFACE
                item.btn.TextColor3 = COLORS.TEXT_MUTED
                item.stroke.Color = COLORS.BORDER
                item.stroke.Transparency = 0.55
            end
        end
    end

    for idx, def in ipairs(chipDefs) do
        local cBtn = Instance.new("TextButton")
        cBtn.Name = "Chip_" .. def.id
        cBtn.Size = UDim2.new(def.w, -3, 1, 0)
        cBtn.LayoutOrder = idx
        cBtn.BackgroundColor3 = COLORS.BG_SURFACE
        cBtn.BorderSizePixel = 0
        cBtn.AutoButtonColor = false
        cBtn.Font = Enum.Font.GothamBold
        cBtn.Text = def.label
        cBtn.TextColor3 = COLORS.TEXT_MUTED
        cBtn.TextSize = 8
        cBtn.Parent = chipBar

        local cc = Instance.new("UICorner")
        cc.CornerRadius = UDim.new(0, 4)
        cc.Parent = cBtn

        local cs = Instance.new("UIStroke")
        cs.Color = COLORS.BORDER
        cs.Thickness = 1
        cs.Transparency = 0.55
        cs.Parent = cBtn

        table.insert(chipButtons, { id = def.id, btn = cBtn, stroke = cs })
        TrackConnection(cBtn.MouseButton1Click:Connect(function()
            local nextChip = (ProEngine.FilterChip == def.id and def.id ~= "ALL") and "ALL" or def.id
            ProEngine.FilterChip = nextChip
            RefreshChipStyles()
            if ProEngine.Actions.OnFilterChipChanged then
                ProEngine.Actions.OnFilterChipChanged(nextChip)
            end
        end))
    end
    ProEngine.Actions.RefreshChipStyles = RefreshChipStyles
    RefreshChipStyles()
end

local HintLabel = Instance.new("TextLabel")
HintLabel.Name = "HintLabel"
HintLabel.Size = UDim2.new(1, -14, 0, 14)
HintLabel.Position = UDim2.new(0, 7, 0, 23)
HintLabel.BackgroundTransparency = 1
HintLabel.Font = Enum.Font.Gotham
HintLabel.Text = "Top 15 • Isi UJG untuk target akhiran"
HintLabel.TextColor3 = COLORS.TEXT_MUTED
HintLabel.TextSize = 9
HintLabel.TextXAlignment = Enum.TextXAlignment.Left
HintLabel.TextTruncate = Enum.TextTruncate.AtEnd
HintLabel.Parent = ExpandedBody

local ResultScroll = Instance.new("ScrollingFrame")
ResultScroll.Name = "ResultScroll"
ResultScroll.Size = UDim2.new(1, -12, 1, -62)
ResultScroll.Position = UDim2.new(0, 6, 0, 39)
ResultScroll.BackgroundTransparency = 1
ResultScroll.BorderSizePixel = 0
ResultScroll.ScrollBarThickness = 3
ResultScroll.ScrollBarImageColor3 = COLORS.ACCENT
ResultScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
ResultScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
ResultScroll.Parent = ExpandedBody

do
    local ResultLayout = Instance.new("UIListLayout")
    ResultLayout.SortOrder = Enum.SortOrder.LayoutOrder
    ResultLayout.Padding = UDim.new(0, 3)
    ResultLayout.Parent = ResultScroll

    local ResultPadding = Instance.new("UIPadding")
    ResultPadding.PaddingRight = UDim.new(0, 5)
    ResultPadding.PaddingBottom = UDim.new(0, 3)
    ResultPadding.Parent = ResultScroll
end

local StatusLabel, UsedCounterLabel
do
    local Footer = Instance.new("Frame")
    Footer.Name = "Footer"
    Footer.Size = UDim2.new(1, 0, 0, 21)
    Footer.Position = UDim2.new(0, 0, 1, -21)
    Footer.BackgroundColor3 = COLORS.BG_HEADER
    Footer.BorderSizePixel = 0
    Footer.Parent = ExpandedBody

    local FooterDivider = Instance.new("Frame")
    FooterDivider.Size = UDim2.new(1, 0, 0, 1)
    FooterDivider.Position = UDim2.new(0, 0, 0, 0)
    FooterDivider.BackgroundColor3 = COLORS.BORDER
    FooterDivider.BackgroundTransparency = 0.55
    FooterDivider.BorderSizePixel = 0
    FooterDivider.Parent = Footer

    StatusLabel = Instance.new("TextLabel")
    StatusLabel.Name = "StatusLabel"
    StatusLabel.Size = UDim2.new(1, -78, 1, 0)
    StatusLabel.Position = UDim2.new(0, 7, 0, 0)
    StatusLabel.BackgroundTransparency = 1
    StatusLabel.Font = Enum.Font.GothamMedium
    StatusLabel.Text = "Memuat KBBI..."
    StatusLabel.TextColor3 = COLORS.TEXT_MUTED
    StatusLabel.TextSize = 9
    StatusLabel.TextXAlignment = Enum.TextXAlignment.Left
    StatusLabel.TextTruncate = Enum.TextTruncate.AtEnd
    StatusLabel.Parent = Footer

    UsedCounterLabel = Instance.new("TextLabel")
    UsedCounterLabel.Name = "UsedCounterLabel"
    UsedCounterLabel.Size = UDim2.new(0, 70, 1, 0)
    UsedCounterLabel.Position = UDim2.new(1, -74, 0, 0)
    UsedCounterLabel.BackgroundTransparency = 1
    UsedCounterLabel.Font = Enum.Font.GothamBold
    UsedCounterLabel.Text = "Terpakai: 0"
    UsedCounterLabel.TextColor3 = COLORS.ACCENT
    UsedCounterLabel.TextSize = 9
    UsedCounterLabel.TextXAlignment = Enum.TextXAlignment.Right
    UsedCounterLabel.Parent = Footer
end

-- // 4E. PANEL SETTINGS & STATISTIK WIN/LOSE (SIMPAN PERMANEN KE CONFIG.JSON) //
do
    local panel = Instance.new("Frame")
    panel.Name = "SettingsPanel"
    panel.Size = UDim2.new(0, CONFIG.WINDOW_WIDTH, 0, 264)
    panel.Position = UDim2.new(0.5, -math.floor(CONFIG.WINDOW_WIDTH / 2), 0, CONFIG.COMPACT_HEIGHT + 12)
    panel.BackgroundColor3 = COLORS.BG_MAIN
    panel.BorderSizePixel = 0
    panel.Visible = false
    panel.ZIndex = 12
    panel.Parent = ScreenGui

    local pCorner = Instance.new("UICorner")
    pCorner.CornerRadius = UDim.new(0, 10)
    pCorner.Parent = panel

    local pStroke = Instance.new("UIStroke")
    pStroke.Color = COLORS.CUSTOM_STROKE
    pStroke.Thickness = 1.1
    pStroke.Transparency = 0.25
    pStroke.Parent = panel

    -- Header Settings
    local sHead = Instance.new("Frame")
    sHead.Size = UDim2.new(1, 0, 0, 22)
    sHead.BackgroundColor3 = COLORS.BG_HEADER
    sHead.BorderSizePixel = 0
    sHead.ZIndex = 13
    sHead.Parent = panel

    local sHeadCorner = Instance.new("UICorner")
    sHeadCorner.CornerRadius = UDim.new(0, 10)
    sHeadCorner.Parent = sHead

    local sTitle = Instance.new("TextLabel")
    sTitle.Size = UDim2.new(1, -40, 1, 0)
    sTitle.Position = UDim2.new(0, 10, 0, 0)
    sTitle.BackgroundTransparency = 1
    sTitle.Font = Enum.Font.GothamBold
    sTitle.Text = "PENGATURAN & STATISTIK (AUTO-SAVE)"
    sTitle.TextColor3 = COLORS.CUSTOM_TEXT
    sTitle.TextSize = 9
    sTitle.TextXAlignment = Enum.TextXAlignment.Left
    sTitle.ZIndex = 14
    sTitle.Parent = sHead

    local sClose = Instance.new("TextButton")
    sClose.Size = UDim2.new(0, 18, 0, 16)
    sClose.Position = UDim2.new(1, -22, 0.5, -8)
    sClose.BackgroundColor3 = COLORS.USED_BG
    sClose.BorderSizePixel = 0
    sClose.Font = Enum.Font.GothamBold
    sClose.Text = "X"
    sClose.TextColor3 = COLORS.USED_TEXT
    sClose.TextSize = 8
    sClose.ZIndex = 14
    sClose.Parent = sHead
    local scCorner = Instance.new("UICorner")
    scCorner.CornerRadius = UDim.new(0, 4)
    scCorner.Parent = sClose

    -- Kartu Statistik Win/Lose & Prefix Maut
    local statsCard = Instance.new("Frame")
    statsCard.Size = UDim2.new(1, -12, 0, 34)
    statsCard.Position = UDim2.new(0, 6, 0, 26)
    statsCard.BackgroundColor3 = COLORS.BG_SURFACE
    statsCard.BorderSizePixel = 0
    statsCard.ZIndex = 13
    statsCard.Parent = panel
    local stCorner = Instance.new("UICorner")
    stCorner.CornerRadius = UDim.new(0, 6)
    stCorner.Parent = statsCard

    local statsLbl = Instance.new("TextLabel")
    statsLbl.Size = UDim2.new(1, -64, 1, -4)
    statsLbl.Position = UDim2.new(0, 7, 0, 2)
    statsLbl.BackgroundTransparency = 1
    statsLbl.Font = Enum.Font.GothamSemibold
    statsLbl.Text = "Rekor: 0W/0L (0%) | Streak: 0\nPrefix Maut: -"
    statsLbl.TextColor3 = COLORS.TEXT_PRIMARY
    statsLbl.TextSize = 9
    statsLbl.TextXAlignment = Enum.TextXAlignment.Left
    statsLbl.TextYAlignment = Enum.TextYAlignment.Center
    statsLbl.ZIndex = 14
    statsLbl.Parent = statsCard

    local rstStatsBtn = Instance.new("TextButton")
    rstStatsBtn.Size = UDim2.new(0, 52, 0, 20)
    rstStatsBtn.Position = UDim2.new(1, -56, 0.5, -10)
    rstStatsBtn.BackgroundColor3 = COLORS.USED_BG
    rstStatsBtn.BorderSizePixel = 0
    rstStatsBtn.Font = Enum.Font.GothamBold
    rstStatsBtn.Text = "Rst Stat"
    rstStatsBtn.TextColor3 = COLORS.USED_TEXT
    rstStatsBtn.TextSize = 8
    rstStatsBtn.ZIndex = 14
    rstStatsBtn.Parent = statsCard
    local rsCorner = Instance.new("UICorner")
    rsCorner.CornerRadius = UDim.new(0, 5)
    rsCorner.Parent = rstStatsBtn

    -- Kartu Manajer Kamus: Learned (Kata Serapan) + Copy ke Clipboard & Clear Blacklist 1-Klik
    local dictCard = Instance.new("Frame")
    dictCard.Size = UDim2.new(1, -12, 0, 34)
    dictCard.Position = UDim2.new(0, 6, 0, 64)
    dictCard.BackgroundColor3 = COLORS.BG_SURFACE
    dictCard.BorderSizePixel = 0
    dictCard.ZIndex = 13
    dictCard.Parent = panel
    local dcCorner = Instance.new("UICorner")
    dcCorner.CornerRadius = UDim.new(0, 6)
    dcCorner.Parent = dictCard

    local dictLbl = Instance.new("TextLabel")
    dictLbl.Size = UDim2.new(1, -138, 1, -4)
    dictLbl.Position = UDim2.new(0, 7, 0, 2)
    dictLbl.BackgroundTransparency = 1
    dictLbl.Font = Enum.Font.GothamSemibold
    dictLbl.Text = "Serapan (Learned): 0 kata\nBlacklist (Ditolak): 0 kata"
    dictLbl.TextColor3 = COLORS.TEXT_PRIMARY
    dictLbl.TextSize = 9
    dictLbl.TextXAlignment = Enum.TextXAlignment.Left
    dictLbl.TextYAlignment = Enum.TextYAlignment.Center
    dictLbl.ZIndex = 14
    dictLbl.Parent = dictCard

    local copyLrnBtn = Instance.new("TextButton")
    copyLrnBtn.Size = UDim2.new(0, 62, 0, 20)
    copyLrnBtn.Position = UDim2.new(1, -128, 0.5, -10)
    copyLrnBtn.BackgroundColor3 = COLORS.CASUAL_BG
    copyLrnBtn.BorderSizePixel = 0
    copyLrnBtn.Font = Enum.Font.GothamBold
    copyLrnBtn.Text = "Copy Lrn"
    copyLrnBtn.TextColor3 = COLORS.CASUAL_TEXT
    copyLrnBtn.TextSize = 8
    copyLrnBtn.ZIndex = 14
    copyLrnBtn.Parent = dictCard
    local clCorner = Instance.new("UICorner")
    clCorner.CornerRadius = UDim.new(0, 5)
    clCorner.Parent = copyLrnBtn

    local clearBlBtn = Instance.new("TextButton")
    clearBlBtn.Size = UDim2.new(0, 60, 0, 20)
    clearBlBtn.Position = UDim2.new(1, -63, 0.5, -10)
    clearBlBtn.BackgroundColor3 = COLORS.USED_BG
    clearBlBtn.BorderSizePixel = 0
    clearBlBtn.Font = Enum.Font.GothamBold
    clearBlBtn.Text = "Clear BL"
    clearBlBtn.TextColor3 = COLORS.USED_TEXT
    clearBlBtn.TextSize = 8
    clearBlBtn.ZIndex = 14
    clearBlBtn.Parent = dictCard
    local cbCorner = Instance.new("UICorner")
    cbCorner.CornerRadius = UDim.new(0, 5)
    cbCorner.Parent = clearBlBtn

    -- Scroll daftar pengaturan
    local scroll = Instance.new("ScrollingFrame")
    scroll.Size = UDim2.new(1, -12, 0, 126)
    scroll.Position = UDim2.new(0, 6, 0, 102)
    scroll.BackgroundTransparency = 1
    scroll.BorderSizePixel = 0
    scroll.ScrollBarThickness = 3
    scroll.ScrollBarImageColor3 = COLORS.BORDER
    scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    scroll.ZIndex = 13
    scroll.Parent = panel

    local sList = Instance.new("UIListLayout")
    sList.Padding = UDim.new(0, 4)
    sList.SortOrder = Enum.SortOrder.LayoutOrder
    sList.Parent = scroll

    local refreshers = {}
    local function AddRow(order, labelText, onClick, getDisplay)
        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, -4, 0, 22)
        row.BackgroundColor3 = COLORS.BG_SURFACE
        row.BorderSizePixel = 0
        row.LayoutOrder = order
        row.ZIndex = 14
        row.Parent = scroll
        local rc = Instance.new("UICorner")
        rc.CornerRadius = UDim.new(0, 5)
        rc.Parent = row

        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(1, -92, 1, 0)
        lbl.Position = UDim2.new(0, 7, 0, 0)
        lbl.BackgroundTransparency = 1
        lbl.Font = Enum.Font.GothamMedium
        lbl.Text = labelText
        lbl.TextColor3 = COLORS.TEXT_PRIMARY
        lbl.TextSize = 9
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.ZIndex = 15
        lbl.Parent = row

        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(0, 80, 0, 16)
        btn.Position = UDim2.new(1, -84, 0.5, -8)
        btn.BackgroundColor3 = COLORS.ACCENT_DARK
        btn.BorderSizePixel = 0
        btn.Font = Enum.Font.GothamBold
        btn.Text = ""
        btn.TextColor3 = COLORS.ACCENT_TEXT
        btn.TextSize = 8
        btn.ZIndex = 15
        btn.Parent = row
        local bc = Instance.new("UICorner")
        bc.CornerRadius = UDim.new(0, 4)
        bc.Parent = btn

        local function refresh()
            local txt, isOn = getDisplay()
            btn.Text = txt
            if isOn == true then
                btn.BackgroundColor3 = COLORS.ACCENT_DARK
                btn.TextColor3 = COLORS.ACCENT_TEXT
            elseif isOn == false then
                btn.BackgroundColor3 = COLORS.USED_BG
                btn.TextColor3 = COLORS.USED_TEXT
            else
                btn.BackgroundColor3 = COLORS.CASUAL_BG
                btn.TextColor3 = COLORS.CASUAL_TEXT
            end
        end
        table.insert(refreshers, refresh)
        TrackConnection(btn.MouseButton1Click:Connect(function()
            onClick()
            ProEngine.Cfg.Save()
            refresh()
        end))
        refresh()
    end

    local function CycleValue(current, choices)
        for i, v in ipairs(choices) do
            if math.abs(v - current) < 0.001 then
                return choices[(i % #choices) + 1]
            end
        end
        return choices[1]
    end

    AddRow(1, "Rasio Tidur (SNT / BRT)", function()
        CONFIG.SLEEP_CASUAL_CHANCE = CycleValue(CONFIG.SLEEP_CASUAL_CHANCE, { 0.65, 0.50, 0.35, 0.20, 0.80 })
    end, function()
        local snt = math.floor((CONFIG.SLEEP_CASUAL_CHANCE or 0.65) * 100 + 0.5)
        return tostring(snt) .. "% / " .. tostring(100 - snt) .. "%", nil
    end)

    AddRow(2, "Batas Level Tryhard (Pro)", function()
        CONFIG.PRO_OPPONENT_LEVEL = CycleValue(CONFIG.PRO_OPPONENT_LEVEL, { 20, 25, 30, 35, 50 })
    end, function()
        return "Lv " .. tostring(CONFIG.PRO_OPPONENT_LEVEL) .. "+", nil
    end)

    AddRow(3, "Pindah Server Ramai Otomatis", function()
        CONFIG.SMART_HOP_ENABLED = not CONFIG.SMART_HOP_ENABLED
    end, function()
        return CONFIG.SMART_HOP_ENABLED and "AKTIF" or "MATI", CONFIG.SMART_HOP_ENABLED
    end)

    AddRow(4, "Batas Server Sepi (Pemain)", function()
        CONFIG.SMART_HOP_MIN_PLAYERS = CycleValue(CONFIG.SMART_HOP_MIN_PLAYERS, { 6, 8, 10, 12, 15 })
    end, function()
        return "<= " .. tostring(CONFIG.SMART_HOP_MIN_PLAYERS) .. " Org", nil
    end)

    AddRow(5, "Auto-Claim Hadiah Quest", function()
        CONFIG.AUTO_CLAIM_QUEST = not CONFIG.AUTO_CLAIM_QUEST
    end, function()
        return CONFIG.AUTO_CLAIM_QUEST and "AKTIF" or "MATI", CONFIG.AUTO_CLAIM_QUEST
    end)

    AddRow(6, "Jeda Mikir Proporsional (v2)", function()
        CONFIG.HUMAN_DIFFICULTY_DELAY = not CONFIG.HUMAN_DIFFICULTY_DELAY
    end, function()
        return CONFIG.HUMAN_DIFFICULTY_DELAY and "AKTIF" or "MATI", CONFIG.HUMAN_DIFFICULTY_DELAY
    end)

    AddRow(7, "Stealth Auto-Santai (Anti-Report)", function()
        CONFIG.STEALTH_AUTO_CASUAL = not CONFIG.STEALTH_AUTO_CASUAL
    end, function()
        return CONFIG.STEALTH_AUTO_CASUAL and "AKTIF" or "MATI", CONFIG.STEALTH_AUTO_CASUAL
    end)

    AddRow(8, "Timeout Tunggu Meja (Leave)", function()
        CONFIG.AUTO_SEAT_WAIT_TIMEOUT = CycleValue(CONFIG.AUTO_SEAT_WAIT_TIMEOUT, { 45, 60, 90, 120 })
    end, function()
        return tostring(CONFIG.AUTO_SEAT_WAIT_TIMEOUT) .. " dtk", nil
    end)

    AddRow(9, "Skala HUD (UI Scale)", function()
        CONFIG.UI_SCALE = CycleValue(CONFIG.UI_SCALE or 1.0, { 0.85, 1.0, 1.15 })
        if ProEngine.UI.ApplyScale then
            ProEngine.UI.ApplyScale(CONFIG.UI_SCALE)
        end
    end, function()
        local pct = math.floor(((tonumber(CONFIG.UI_SCALE) or 1.0) * 100) + 0.5)
        return tostring(pct) .. "%", nil
    end)

    AddRow(10, "Lacak Kelemahan Lawan (AI)", function()
        CONFIG.OPPONENT_WEAKNESS_TRACKER = not CONFIG.OPPONENT_WEAKNESS_TRACKER
    end, function()
        return CONFIG.OPPONENT_WEAKNESS_TRACKER and "AKTIF" or "MATI", CONFIG.OPPONENT_WEAKNESS_TRACKER
    end)

    AddRow(11, "Team-Aware 2v2 (Aman Rekan)", function()
        CONFIG.TEAM_AWARE_2V2 = not CONFIG.TEAM_AWARE_2V2
    end, function()
        return CONFIG.TEAM_AWARE_2V2 and "AKTIF" or "MATI", CONFIG.TEAM_AWARE_2V2
    end)

    AddRow(12, "Shortcut PC (RShift/F1-F4/1-2)", function()
        CONFIG.PC_HOTKEYS = not CONFIG.PC_HOTKEYS
    end, function()
        return CONFIG.PC_HOTKEYS and "AKTIF" or "MATI", CONFIG.PC_HOTKEYS
    end)

    -- Baris input SCRIPT_URL untuk Auto-Rejoin/Hop
    local urlRow = Instance.new("Frame")
    urlRow.Size = UDim2.new(1, -4, 0, 22)
    urlRow.BackgroundColor3 = COLORS.BG_SURFACE
    urlRow.BorderSizePixel = 0
    urlRow.LayoutOrder = 13
    urlRow.ZIndex = 14
    urlRow.Parent = scroll
    local uc = Instance.new("UICorner")
    uc.CornerRadius = UDim.new(0, 5)
    uc.Parent = urlRow

    local urlLbl = Instance.new("TextLabel")
    urlLbl.Size = UDim2.new(0, 58, 1, 0)
    urlLbl.Position = UDim2.new(0, 7, 0, 0)
    urlLbl.BackgroundTransparency = 1
    urlLbl.Font = Enum.Font.GothamMedium
    urlLbl.Text = "Script URL"
    urlLbl.TextColor3 = COLORS.TEXT_MUTED
    urlLbl.TextSize = 8
    urlLbl.TextXAlignment = Enum.TextXAlignment.Left
    urlLbl.ZIndex = 15
    urlLbl.Parent = urlRow

    local urlBox = Instance.new("TextBox")
    urlBox.Size = UDim2.new(1, -72, 0, 16)
    urlBox.Position = UDim2.new(0, 66, 0.5, -8)
    urlBox.BackgroundColor3 = COLORS.BG_MAIN
    urlBox.BorderSizePixel = 0
    urlBox.ClearTextOnFocus = false
    urlBox.Font = Enum.Font.Gotham
    urlBox.PlaceholderText = "Raw URL script.lua (opsional)..."
    urlBox.PlaceholderColor3 = COLORS.TEXT_MUTED
    urlBox.Text = CONFIG.SCRIPT_URL or ""
    urlBox.TextColor3 = COLORS.TEXT_PRIMARY
    urlBox.TextSize = 8
    urlBox.TextXAlignment = Enum.TextXAlignment.Left
    urlBox.ClipsDescendants = true
    urlBox.ZIndex = 15
    urlBox.Parent = urlRow
    local ubc = Instance.new("UICorner")
    ubc.CornerRadius = UDim.new(0, 4)
    ubc.Parent = urlBox

    TrackConnection(urlBox.FocusLost:Connect(function()
        CONFIG.SCRIPT_URL = string.match(urlBox.Text or "", "^%s*(.-)%s*$") or ""
        ProEngine.Cfg.Save()
    end))

    -- Baris aman Reset Riwayat Kata Terpakai (dipindah dari Header agar tidak pernah kepencet + konfirmasi 2x tap!)
    local rstWordsRow = Instance.new("Frame")
    rstWordsRow.Size = UDim2.new(1, -4, 0, 22)
    rstWordsRow.BackgroundColor3 = COLORS.BG_SURFACE
    rstWordsRow.BorderSizePixel = 0
    rstWordsRow.LayoutOrder = 14
    rstWordsRow.ZIndex = 14
    rstWordsRow.Parent = scroll
    local rwc = Instance.new("UICorner")
    rwc.CornerRadius = UDim.new(0, 5)
    rwc.Parent = rstWordsRow

    local rwLbl = Instance.new("TextLabel")
    rwLbl.Size = UDim2.new(1, -96, 1, 0)
    rwLbl.Position = UDim2.new(0, 7, 0, 0)
    rwLbl.BackgroundTransparency = 1
    rwLbl.Font = Enum.Font.GothamMedium
    rwLbl.Text = "Reset Kata Terpakai (2x Tap)"
    rwLbl.TextColor3 = COLORS.USED_TEXT
    rwLbl.TextSize = 9
    rwLbl.TextXAlignment = Enum.TextXAlignment.Left
    rwLbl.ZIndex = 15
    rwLbl.Parent = rstWordsRow

    ResetBtn = Instance.new("TextButton")
    ResetBtn.Name = "ResetBtn"
    ResetBtn.Size = UDim2.new(0, 84, 0, 16)
    ResetBtn.Position = UDim2.new(1, -88, 0.5, -8)
    ResetBtn.BackgroundColor3 = COLORS.USED_BG
    ResetBtn.BorderSizePixel = 0
    ResetBtn.AutoButtonColor = false
    ResetBtn.Font = Enum.Font.GothamBold
    ResetBtn.Text = "Reset (0)"
    ResetBtn.TextColor3 = COLORS.USED_TEXT
    ResetBtn.TextSize = 8
    ResetBtn.ZIndex = 15
    ResetBtn.Parent = rstWordsRow
    local rbc = Instance.new("UICorner")
    rbc.CornerRadius = UDim.new(0, 4)
    rbc.Parent = ResetBtn

    -- Baris tombol aksi bawah (Hop Server Ramai & Reset Default)
    local hopBtn = Instance.new("TextButton")
    hopBtn.Size = UDim2.new(0.54, -8, 0, 22)
    hopBtn.Position = UDim2.new(0, 6, 1, -28)
    hopBtn.BackgroundColor3 = COLORS.SLEEP_BG
    hopBtn.BorderSizePixel = 0
    hopBtn.Font = Enum.Font.GothamBold
    hopBtn.Text = "Cari Server Ramai Sekarang"
    hopBtn.TextColor3 = COLORS.SLEEP_TEXT
    hopBtn.TextSize = 9
    hopBtn.ZIndex = 14
    hopBtn.Parent = panel
    local hbc = Instance.new("UICorner")
    hbc.CornerRadius = UDim.new(0, 6)
    hbc.Parent = hopBtn

    local defBtn = Instance.new("TextButton")
    defBtn.Size = UDim2.new(0.46, -8, 0, 22)
    defBtn.Position = UDim2.new(0.54, 2, 1, -28)
    defBtn.BackgroundColor3 = COLORS.BG_SURFACE
    defBtn.BorderSizePixel = 0
    defBtn.Font = Enum.Font.GothamBold
    defBtn.Text = "Reset Default"
    defBtn.TextColor3 = COLORS.TEXT_MUTED
    defBtn.TextSize = 9
    defBtn.ZIndex = 14
    defBtn.Parent = panel
    local dbc = Instance.new("UICorner")
    dbc.CornerRadius = UDim.new(0, 6)
    dbc.Parent = defBtn

    ProEngine.SettingsUI.Panel = panel
    ProEngine.SettingsUI.HopBtn = hopBtn
    ProEngine.SettingsUI.Refresh = function()
        if IsDestroyed then return end
        local curPlrs = #Players:GetPlayers()
        statsLbl.Text = "Rekor: " .. ProEngine.Stats.GetWinrateText()
            .. " | Streak: " .. tostring(SleepStats.Streak) .. " (Best " .. tostring(SleepStats.BestStreak) .. ") | Srv: " .. tostring(curPlrs) .. "p\n"
            .. "Prefix Maut: " .. ProEngine.Stats.GetTopDeadPrefixes(4)
        dictLbl.Text = "Serapan (Learned): " .. tostring(Learned.Count or 0) .. " kata\n"
            .. "Blacklist (Ditolak): " .. tostring(RejectedCount or 0) .. " kata"
        urlBox.Text = CONFIG.SCRIPT_URL or ""
        for _, fn in ipairs(refreshers) do
            pcall(fn)
        end
    end

    ProEngine.SettingsUI.SetOpen = function(openState)
        ProEngine.SettingsUI.Open = openState == true
        panel.Visible = ProEngine.SettingsUI.Open
        if ProEngine.SettingsUI.Open then
            -- Posisikan tepat di bawah MainFrame (terjepit aman di dalam layar meski HUD digeser ke bawah/pinggir)
            local mp = MainFrame.AbsolutePosition
            local ms = MainFrame.AbsoluteSize
            local sc = tonumber(CONFIG.UI_SCALE) or 1.0
            local cam = workspace.CurrentCamera
            local vp = (cam and cam.ViewportSize) or Vector2.new(1280, 720)
            local pW = CONFIG.WINDOW_WIDTH * sc
            local pH = 264 * sc
            local px = math.clamp(math.floor(mp.X + 0.5), 4, math.max(8, vp.X - pW - 4))
            local py = mp.Y + ms.Y + 6
            if py + pH > vp.Y - 4 then
                py = math.max(4, mp.Y - pH - 6)
            end
            py = math.clamp(math.floor(py + 0.5), 4, math.max(8, vp.Y - pH - 4))
            panel.Position = UDim2.new(0, px, 0, py)
            ProEngine.SettingsUI.Btn.BackgroundColor3 = COLORS.CUSTOM_BG
            ProEngine.SettingsUI.Btn.TextColor3 = COLORS.CUSTOM_TEXT
            ProEngine.SettingsUI.Refresh()
        else
            ProEngine.SettingsUI.Btn.BackgroundColor3 = COLORS.BG_SURFACE
            ProEngine.SettingsUI.Btn.TextColor3 = COLORS.CUSTOM_TEXT
        end
    end

    TrackConnection(ProEngine.SettingsUI.Btn.MouseButton1Click:Connect(function()
        ProEngine.SettingsUI.SetOpen(not ProEngine.SettingsUI.Open)
    end))
    TrackConnection(sClose.MouseButton1Click:Connect(function()
        ProEngine.SettingsUI.SetOpen(false)
    end))
    TrackConnection(rstStatsBtn.MouseButton1Click:Connect(function()
        ProEngine.Stats.Reset()
        ProEngine.SettingsUI.Refresh()
    end))
    TrackConnection(defBtn.MouseButton1Click:Connect(function()
        ProEngine.Cfg.ResetDefaults()
        if ProEngine.UI.ApplyScale then
            ProEngine.UI.ApplyScale(CONFIG.UI_SCALE or 1.0)
        end
        if ProEngine.UI.RestoreHudPos then
            ProEngine.UI.RestoreHudPos()
        end
        ProEngine.SettingsUI.Refresh()
    end))
    TrackConnection(copyLrnBtn.MouseButton1Click:Connect(function()
        if ProEngine.Actions.CopyLearned then
            local n = ProEngine.Actions.CopyLearned()
            copyLrnBtn.Text = (n and n > 0) and ("OK (" .. tostring(n) .. ")") or "Kosong"
            task.delay(1.5, function()
                if not IsDestroyed and copyLrnBtn and copyLrnBtn.Parent then
                    copyLrnBtn.Text = "Copy Lrn"
                end
            end)
        end
    end))
    TrackConnection(clearBlBtn.MouseButton1Click:Connect(function()
        if ProEngine.Actions.ClearBlacklist then
            local n = ProEngine.Actions.ClearBlacklist()
            clearBlBtn.Text = "Bersih!"
            task.delay(1.5, function()
                if not IsDestroyed and clearBlBtn and clearBlBtn.Parent then
                    clearBlBtn.Text = "Clear BL"
                end
            end)
        end
    end))
end

-- // 4F. FLOATING BUBBLE (MINIMIZE PILL), UI SCALE & SIMPAN POSISI HUD //
do
    local mainScale = Instance.new("UIScale")
    mainScale.Scale = tonumber(CONFIG.UI_SCALE) or 1.0
    mainScale.Parent = MainFrame

    local settingsScale = Instance.new("UIScale")
    settingsScale.Scale = tonumber(CONFIG.UI_SCALE) or 1.0
    settingsScale.Parent = ProEngine.SettingsUI.Panel

    local bubble = Instance.new("TextButton")
    bubble.Name = "FloatingBubble"
    bubble.Size = UDim2.new(0, 74, 0, 26)
    bubble.Position = UDim2.new(0, 12, 0, 12)
    bubble.BackgroundColor3 = COLORS.BG_HEADER
    bubble.BackgroundTransparency = 0.08
    bubble.BorderSizePixel = 0
    bubble.AutoButtonColor = false
    bubble.Text = ""
    bubble.Visible = false
    bubble.ZIndex = 15
    bubble.Parent = ScreenGui

    local bCorner = Instance.new("UICorner")
    bCorner.CornerRadius = UDim.new(1, 0)
    bCorner.Parent = bubble

    local bStroke = Instance.new("UIStroke")
    bStroke.Color = COLORS.CASUAL_STROKE
    bStroke.Thickness = 1.4
    bStroke.Transparency = 0.15
    bStroke.Parent = bubble

    local bScale = Instance.new("UIScale")
    bScale.Scale = tonumber(CONFIG.UI_SCALE) or 1.0
    bScale.Parent = bubble

    local bDot = Instance.new("Frame")
    bDot.Size = UDim2.new(0, 7, 0, 7)
    bDot.Position = UDim2.new(0, 9, 0.5, -3)
    bDot.BackgroundColor3 = COLORS.ACCENT
    bDot.BorderSizePixel = 0
    bDot.ZIndex = 16
    bDot.Parent = bubble
    local bdCorner = Instance.new("UICorner")
    bdCorner.CornerRadius = UDim.new(1, 0)
    bdCorner.Parent = bDot

    local bLbl = Instance.new("TextLabel")
    bLbl.Size = UDim2.new(1, -22, 1, 0)
    bLbl.Position = UDim2.new(0, 20, 0, 0)
    bLbl.BackgroundTransparency = 1
    bLbl.Font = Enum.Font.GothamBold
    bLbl.Text = "SK • SNT"
    bLbl.TextColor3 = COLORS.TEXT_PRIMARY
    bLbl.TextSize = 9
    bLbl.TextXAlignment = Enum.TextXAlignment.Left
    bLbl.ZIndex = 16
    bLbl.Parent = bubble

    ProEngine.UI.MainScale = mainScale
    ProEngine.UI.SettingsScale = settingsScale
    ProEngine.UI.Bubble = bubble
    ProEngine.UI.BubbleScale = bScale
    ProEngine.UI.BubbleDot = bDot
    ProEngine.UI.BubbleModeLbl = bLbl

    local function GetViewportSize()
        local cam = workspace.CurrentCamera
        return (cam and cam.ViewportSize) or Vector2.new(1280, 720)
    end

    local function ClampPositionToScreen(x, y, frameW, frameH)
        local vp = GetViewportSize()
        local maxX = math.max(8, vp.X - math.min(frameW, vp.X - 16) - 6)
        local maxY = math.max(6, vp.Y - math.min(frameH, vp.Y - 16) - 6)
        return math.clamp(math.floor(x + 0.5), 4, maxX), math.clamp(math.floor(y + 0.5), 4, maxY)
    end

    ProEngine.UI.RefreshBubble = function()
        if IsDestroyed or not bubble or not bubble.Parent then return end
        if SleepModeEnabled then
            bLbl.Text = "SK • ZZZ"
            bLbl.TextColor3 = COLORS.SLEEP_TEXT
            bStroke.Color = COLORS.SLEEP_STROKE
            bDot.BackgroundColor3 = COLORS.SLEEP_STROKE
        elseif ProEngine.Attack.Enabled then
            local suf = (ProEngine.Attack.Mode == "AUTO") and ProEngine.Attack.LockedSuffix or ProEngine.Attack.Mode
            bLbl.Text = (suf and #suf > 0) and ("SRG -" .. string.upper(suf)) or "SK • SRG"
            bLbl.TextColor3 = COLORS.KO_TEXT
            bStroke.Color = COLORS.KO_STROKE
            bDot.BackgroundColor3 = COLORS.KO_STROKE
        elseif DictMode == "BRT" then
            bLbl.Text = "SK • BRT"
            bLbl.TextColor3 = COLORS.BRUTAL_TEXT
            bStroke.Color = COLORS.BRUTAL_STROKE
            bDot.BackgroundColor3 = COLORS.BRUTAL_STROKE
        else
            bLbl.Text = "SK • SNT"
            bLbl.TextColor3 = COLORS.CASUAL_TEXT
            bStroke.Color = COLORS.CASUAL_STROKE
            bDot.BackgroundColor3 = COLORS.ACCENT
        end
    end

    ProEngine.UI.ApplyScale = function(scaleVal)
        local sc = tonumber(scaleVal) or 1.0
        if sc < 0.75 or sc > 1.3 then sc = 1.0 end
        CONFIG.UI_SCALE = sc
        mainScale.Scale = sc
        settingsScale.Scale = sc
        bScale.Scale = sc
        if ProEngine.SettingsUI and ProEngine.SettingsUI.Open and ProEngine.SettingsUI.Panel then
            local mp = MainFrame.AbsolutePosition
            local ms = MainFrame.AbsoluteSize
            local sx, sy = ClampPositionToScreen(mp.X, mp.Y + ms.Y + 6, CONFIG.WINDOW_WIDTH * sc, 264 * sc)
            ProEngine.SettingsUI.Panel.Position = UDim2.new(0, sx, 0, sy)
        end
    end

    ProEngine.UI.SaveHudPos = function()
        local mp = MainFrame.AbsolutePosition
        CONFIG.HUD_POS_X = math.floor(mp.X + 0.5)
        CONFIG.HUD_POS_Y = math.floor(mp.Y + 0.5)
        ProEngine.Cfg.Save()
    end

    ProEngine.UI.RestoreHudPos = function()
        local sc = tonumber(CONFIG.UI_SCALE) or 1.0
        local px = tonumber(CONFIG.HUD_POS_X) or -1
        local py = tonumber(CONFIG.HUD_POS_Y) or -1
        if px >= 0 and py >= 0 then
            local cx, cy = ClampPositionToScreen(px, py, CONFIG.WINDOW_WIDTH * sc, CONFIG.COMPACT_HEIGHT * sc)
            MainFrame.Position = UDim2.new(0, cx, 0, cy)
        else
            MainFrame.Position = UDim2.new(0.5, -math.floor((CONFIG.WINDOW_WIDTH * sc) / 2), 0, 6)
        end
    end

    ProEngine.UI.SetMinimized = function(mini)
        if IsDestroyed then return end
        local wantMini = (mini == true)
        ProEngine.UI.Minimized = wantMini
        if wantMini then
            local mp = MainFrame.AbsolutePosition
            local sc = tonumber(CONFIG.UI_SCALE) or 1.0
            local bx, by = ClampPositionToScreen(mp.X, mp.Y, 74 * sc, 26 * sc)
            bubble.Position = UDim2.new(0, bx, 0, by)
            ProEngine.UI.RefreshBubble()
            if ProEngine.SettingsUI and ProEngine.SettingsUI.Open and ProEngine.SettingsUI.SetOpen then
                ProEngine.SettingsUI.SetOpen(false)
            end
            MainFrame.Visible = false
            bubble.Visible = true
        else
            bubble.Visible = false
            MainFrame.Visible = true
        end
    end

    -- Drag & Tap untuk Floating Bubble (geser > 8px = drag, tap singkat = buka HUD kembali!)
    local bDragging = false
    local bMoved = false
    local bDragInput = nil
    local bDragStart = nil
    local bStartPos = nil

    TrackConnection(bubble.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            bDragging = true
            bMoved = false
            bDragStart = input.Position
            bStartPos = bubble.Position
        end
    end))
    TrackConnection(bubble.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch then
            bDragInput = input
        end
    end))
    TrackConnection(UserInputService.InputChanged:Connect(function(input)
        if bDragging and input == bDragInput then
            local delta = input.Position - bDragStart
            if delta.Magnitude >= 8 then
                bMoved = true
            end
            if bMoved then
                local sc = tonumber(CONFIG.UI_SCALE) or 1.0
                local nx, ny = ClampPositionToScreen(bStartPos.X.Offset + delta.X, bStartPos.Y.Offset + delta.Y, 74 * sc, 26 * sc)
                bubble.Position = UDim2.new(0, nx, 0, ny)
            end
        end
    end))
    TrackConnection(UserInputService.InputEnded:Connect(function(input)
        if bDragging and (input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch) then
            bDragging = false
            if not bMoved then
                ProEngine.UI.SetMinimized(false)
            end
        end
    end))

    if ProEngine.UI.MinBtn then
        TrackConnection(ProEngine.UI.MinBtn.MouseButton1Click:Connect(function()
            ProEngine.UI.SetMinimized(true)
        end))
    end

    ProEngine.UI.ApplyScale(CONFIG.UI_SCALE or 1.0)
    ProEngine.UI.RestoreHudPos()
end

-- // 5. HELPER UI & DRAG SYSTEM (PC + MOBILE TOUCH) //
local function SetStatus(text, color)
    if IsDestroyed then return end
    StatusLabel.Text = text
    StatusLabel.TextColor3 = color or COLORS.TEXT_MUTED
    -- Tampilkan status ringkas di TitleLabel jika sedang mengetik / menghapus / mode compact
    if string.sub(text, 1, 8) == "Mengetik"
        or string.sub(text, 1, 9) == "Menghapus"
        or string.sub(text, 1, 8) == "Terkirim"
        or string.sub(text, 1, 9) == "Auto-Coba"
        or string.sub(text, 1, 7) == "Stealth"
        or string.sub(text, 1, 8) == "Lag/Skip"
        or string.sub(text, 1, 9) == "Blacklist"
        or string.sub(text, 1, 7) == "Disalin"
        or string.sub(text, 1, 6) == "Filter"
        or string.sub(text, 1, 6) == "Serang"
        or string.sub(text, 1, 11) == "Mode Serang"
        or string.sub(text, 1, 7) == "Mentok!"
        or string.sub(text, 1, 5) == "Serap"
        or string.sub(text, 1, 10) == "Cari kursi"
        or string.sub(text, 1, 10) == "Menuju kur"
        or string.sub(text, 1, 7) == "Menekan"
        or string.sub(text, 1, 7) == "Upgrade"
        or string.sub(text, 1, 4) == "Join"
        or string.sub(text, 1, 10) == "Table List"
        or string.sub(text, 1, 7) == "1 menit"
        or string.sub(text, 1, 5) == "Duduk"
        or string.sub(text, 1, 6) == "Server"
        or string.sub(text, 1, 6) == "Quest:"
        or string.sub(text, 1, 6) == "Menang"
        or string.sub(text, 1, 5) == "Kalah"
        or string.sub(text, 1, 5) == "Tidur" then
        TitleLabel.Text = text
        TitleLabel.TextColor3 = color or COLORS.ACCENT_TEXT
    else
        TitleLabel.Text = "SK Killer"
        TitleLabel.TextColor3 = COLORS.TEXT_PRIMARY
    end
end

local function UpdateUsedCounter()
    if IsDestroyed then return end
    UsedCounterLabel.Text = "Terpakai: " .. tostring(UsedCount)
    if ResetBtn and ResetBtn.Parent then
        ResetBtn.Text = UsedCount > 0 and ("Reset (" .. tostring(UsedCount) .. ")") or "Reset (0)"
        ResetBtn.BackgroundColor3 = COLORS.USED_BG
        ResetBtn.TextColor3 = COLORS.USED_TEXT
    end
end

do
    local dragging = false
    local dragInput = nil
    local dragStart = nil
    local startPos = nil

    TrackConnection(Header.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = MainFrame.Position
        end
    end))

    TrackConnection(Header.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch then
            dragInput = input
        end
    end))

    TrackConnection(UserInputService.InputEnded:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch) then
            dragging = false
            if ProEngine.UI.SaveHudPos then
                ProEngine.UI.SaveHudPos()
            end
        end
    end))

    TrackConnection(UserInputService.InputChanged:Connect(function(input)
        if dragging and input == dragInput then
            local delta = input.Position - dragStart
            MainFrame.Position = UDim2.new(
                startPos.X.Scale,
                startPos.X.Offset + delta.X,
                startPos.Y.Scale,
                startPos.Y.Offset + delta.Y
            )
            if ProEngine.SettingsUI and ProEngine.SettingsUI.Open and ProEngine.SettingsUI.Panel then
                local mp = MainFrame.AbsolutePosition
                local ms = MainFrame.AbsoluteSize
                ProEngine.SettingsUI.Panel.Position = UDim2.new(0, mp.X, 0, mp.Y + ms.Y + 6)
            end
        end
    end))
end

TrackConnection(SearchBox.Focused:Connect(function()
    TweenService:Create(SearchStroke, TweenInfo.new(0.15), { Color = COLORS.ACCENT }):Play()
end))
TrackConnection(SearchBox.FocusLost:Connect(function()
    TweenService:Create(SearchStroke, TweenInfo.new(0.15), { Color = COLORS.BORDER }):Play()
end))

TrackConnection(SuffixBox.Focused:Connect(function()
    TweenService:Create(SuffixStroke, TweenInfo.new(0.15), { Color = COLORS.CUSTOM_STROKE }):Play()
end))
TrackConnection(SuffixBox.FocusLost:Connect(function()
    local hasSuffix = #string.gsub(SuffixBox.Text or "", "[^%a]", "") > 0
    local targetCol = hasSuffix and COLORS.CUSTOM_STROKE or COLORS.BORDER
    TweenService:Create(SuffixStroke, TweenInfo.new(0.15), { Color = targetCol }):Play()
end))

-- // 6. LOGIKA RENDER 2 KATA MENGAMBANG + LIST 15 KATA (DEAD-END RADAR, TARGET UJUNG & FALLBACK) //
local function DecrementPrefixCounts(word)
    if typeof(word) ~= "string" or #word < 2 then return end
    local p1 = string.sub(word, 1, 1)
    local p2 = string.sub(word, 1, 2)
    if Prefix1Remaining[p1] and Prefix1Remaining[p1] > 0 then
        Prefix1Remaining[p1] -= 1
    end
    if Prefix2Remaining[p2] and Prefix2Remaining[p2] > 0 then
        Prefix2Remaining[p2] -= 1
    end
    if #word >= 4 then
        local p3 = string.sub(word, 1, 3)
        if ProEngine.P3Rem[p3] and ProEngine.P3Rem[p3] > 0 then
            ProEngine.P3Rem[p3] -= 1
        end
    end
end

local function RestorePrefixCounts()
    table.clear(Prefix1Remaining)
    table.clear(Prefix2Remaining)
    table.clear(ProEngine.P3Rem)
    for k, v in pairs(Prefix1Total) do
        Prefix1Remaining[k] = v
    end
    for k, v in pairs(Prefix2Total) do
        Prefix2Remaining[k] = v
    end
    for k, v in pairs(ProEngine.P3Total) do
        ProEngine.P3Rem[k] = v
    end
    -- Kata yang sudah masuk Auto-Blacklist permanen tetap dikurangi dari sisa balasan
    for w in pairs(RejectedWords) do
        if WordSet[w] then
            DecrementPrefixCounts(w)
        end
    end
end

-- Hitung sisa kata balasan yang belum terpakai di match ini untuk akhiran 2 huruf dari suatu kata
local function GetRemainingReplies2(word)
    local len = #word
    if len < 2 then return 999 end
    local last2 = string.sub(word, len - 1, len)
    local rem = Prefix2Remaining[last2] or 0
    if string.sub(word, 1, 2) == last2 and not MatchUsedWords[word] then
        rem -= 1
    end
    return math.max(0, rem)
end

-- Hitung sisa kata balasan yang belum terpakai di match ini untuk akhiran 1 huruf (Dual-Layer Radar)
local function GetRemainingReplies1(word)
    local len = #word
    if len < 1 then return 999 end
    local last1 = string.sub(word, len, len)
    local rem = Prefix1Remaining[last1] or 0
    if string.sub(word, 1, 1) == last1 and not MatchUsedWords[word] then
        rem -= 1
    end
    return math.max(0, rem)
end

-- Hitung kata KBBI yang BERAWALAN `prefix` (1..n huruf). totalMode=true -> abaikan kata terpakai/ditolak.
local function CountStartingWith(prefix, totalMode)
    local n = #prefix
    if n == 0 then return 0 end
    if n == 1 then
        return (totalMode and Prefix1Total or Prefix1Remaining)[prefix] or 0
    end
    if n == 2 then
        return (totalMode and Prefix2Total or Prefix2Remaining)[prefix] or 0
    end
    if n == 3 then
        return (totalMode and ProEngine.P3Total or ProEngine.P3Rem)[prefix] or 0
    end
    local bucket = BrutalBuckets[string.sub(prefix, 1, 1)]
    if not bucket then return 0 end
    local c = 0
    for i = 1, #bucket do
        local w = bucket[i].word
        if string.sub(w, 1, n) == prefix and (totalMode or (not MatchUsedWords[w] and not RejectedWords[w])) then
            c += 1
        end
    end
    return c
end

-- Bar SISA AWALAN: "IF:9  RF:0  DS:0  NT:0 | XX:n" (merah = buntu, kuning = nyaris habis)
local function UpdateCounterBar(rawQuery)
    if IsDestroyed then return end
    if not IsDictionaryLoaded then
        CounterLabel.Text = "SISA AWALAN: memuat KBBI..."
        return
    end
    local function CounterHex(n)
        if n == 0 then return "F87171" end
        if n <= 3 then return "FACC15" end
        return "6EE7B7"
    end
    local cleaned = string.lower((string.gsub(rawQuery or "", "[^%a]", "")))
    local parts = {}
    local isTarget = false
    for _, p in ipairs(CONFIG.COUNTER_PREFIXES) do
        local n = CountStartingWith(p, false)
        local label = string.upper(p) .. ":" .. tostring(n)
        if cleaned == p then
            isTarget = true
            label = "[" .. label .. "]"
        end
        table.insert(parts, '<font color="#' .. CounterHex(n) .. '">' .. label .. "</font>")
    end
    local text = "SISA AWALAN  " .. table.concat(parts, "  ")
    if #cleaned > 0 and not isTarget then
        local n = CountStartingWith(cleaned, false)
        text ..= '  |  <b>' .. string.upper(cleaned) .. '</b>:<font color="#' .. CounterHex(n) .. '">' .. tostring(n) .. "</font>"
    end
    CounterLabel.Text = text
end

local function StyleQuickSlot(slot, entry, isUsed, isCustomMatch, customSuffix, rem2, isReuse)
    if isUsed then
        slot.Button.BackgroundColor3 = COLORS.USED_BG
        slot.Stroke.Color = COLORS.USED_STROKE
        slot.Stroke.Transparency = 0.25
        slot.WordLabel.TextColor3 = COLORS.USED_TEXT
        slot.Badge.BackgroundColor3 = Color3.fromRGB(127, 29, 29)
        slot.Badge.TextColor3 = COLORS.USED_TEXT
        slot.Badge.Text = "USED"
    elseif isReuse then
        slot.Button.BackgroundColor3 = COLORS.BG_SURFACE
        slot.WordLabel.TextColor3 = COLORS.CUSTOM_TEXT
        slot.Stroke.Color = COLORS.CUSTOM_STROKE
        slot.Stroke.Transparency = 0.2
        slot.Badge.BackgroundColor3 = COLORS.CUSTOM_BG
        slot.Badge.TextColor3 = COLORS.CUSTOM_TEXT
        slot.Badge.Text = "REUSE"
    elseif isCustomMatch then
        slot.Button.BackgroundColor3 = COLORS.BG_SURFACE
        slot.WordLabel.TextColor3 = COLORS.TEXT_PRIMARY
        slot.Stroke.Color = COLORS.CUSTOM_STROKE
        slot.Stroke.Transparency = 0.15
        slot.Badge.BackgroundColor3 = COLORS.CUSTOM_BG
        slot.Badge.TextColor3 = COLORS.CUSTOM_TEXT
        slot.Badge.Text = "-" .. string.upper(customSuffix)
        if rem2 ~= nil and #customSuffix <= 3 then
            slot.Badge.Text = slot.Badge.Text .. ":" .. tostring(rem2)
        end
    elseif TARGET_COUNTER_RANK[entry.word] ~= nil then
        slot.Button.BackgroundColor3 = COLORS.BG_SURFACE
        slot.WordLabel.TextColor3 = COLORS.TEXT_PRIMARY
        slot.Stroke.Color = COLORS.COUNTER_STROKE
        slot.Stroke.Transparency = 0.15
        slot.Badge.BackgroundColor3 = COLORS.COUNTER_BG
        slot.Badge.TextColor3 = COLORS.COUNTER_TEXT
        slot.Badge.Text = "CTR"
    elseif DictMode == "SNT" then
        slot.Button.BackgroundColor3 = COLORS.BG_SURFACE
        slot.WordLabel.TextColor3 = COLORS.TEXT_PRIMARY
        if entry.casualTag == "FUN" then
            slot.Stroke.Color = COLORS.FUNNY_STROKE
            slot.Stroke.Transparency = 0.25
            slot.Badge.BackgroundColor3 = COLORS.FUNNY_BG
            slot.Badge.TextColor3 = COLORS.FUNNY_TEXT
            slot.Badge.Text = "FUN"
        elseif entry.casualTag == "HRN" then
            slot.Stroke.Color = COLORS.CASUAL_STROKE
            slot.Stroke.Transparency = 0.3
            slot.Badge.BackgroundColor3 = COLORS.CASUAL_BG
            slot.Badge.TextColor3 = COLORS.CASUAL_TEXT
            slot.Badge.Text = "HRN"
        elseif entry.casualTag == "BRT" then
            slot.Stroke.Color = COLORS.BRUTAL_STROKE
            slot.Stroke.Transparency = 0.35
            slot.Badge.BackgroundColor3 = COLORS.BRUTAL_BG
            slot.Badge.TextColor3 = COLORS.BRUTAL_TEXT
            slot.Badge.Text = entry.suffix and ("-" .. string.upper(entry.suffix)) or "BRT"
        else
            slot.Stroke.Color = COLORS.BORDER
            slot.Stroke.Transparency = 0.55
            slot.Badge.BackgroundColor3 = COLORS.BG_MAIN
            slot.Badge.TextColor3 = COLORS.CASUAL_TEXT
            slot.Badge.Text = "SNT"
        end
    else
        slot.Button.BackgroundColor3 = COLORS.BG_SURFACE
        slot.WordLabel.TextColor3 = COLORS.TEXT_PRIMARY
        local lastCh = string.sub(entry.word, #entry.word, #entry.word)
        local isRareEnd = RARE_LAST_CHAR_BONUS[lastCh] ~= nil
        if rem2 ~= nil and rem2 >= 1 and rem2 <= 3 then
            slot.Stroke.Color = COLORS.KO_STROKE
            slot.Stroke.Transparency = 0.1
            slot.Badge.BackgroundColor3 = COLORS.KO_BG
            slot.Badge.TextColor3 = COLORS.KO_TEXT
            slot.Badge.Text = "LK " .. tostring(rem2)
        elseif rem2 ~= nil and rem2 == 0 and isRareEnd then
            slot.Stroke.Color = COLORS.KO_STROKE
            slot.Stroke.Transparency = 0.15
            slot.Badge.BackgroundColor3 = COLORS.KO_BG
            slot.Badge.TextColor3 = COLORS.KO_TEXT
            slot.Badge.Text = "KO-" .. string.upper(lastCh)
        elseif entry.tier == 1 then
            slot.Stroke.Color = COLORS.BRUTAL_STROKE
            slot.Stroke.Transparency = 0.25
            slot.Badge.BackgroundColor3 = COLORS.BRUTAL_BG
            slot.Badge.TextColor3 = COLORS.BRUTAL_TEXT
            slot.Badge.Text = "-" .. string.upper(entry.suffix)
        elseif entry.tier == 2 then
            slot.Stroke.Color = COLORS.BORDER
            slot.Stroke.Transparency = 0.45
            slot.Badge.BackgroundColor3 = COLORS.TIER2_BG
            slot.Badge.TextColor3 = COLORS.TIER2_TEXT
            slot.Badge.Text = "-" .. string.upper(entry.suffix)
        elseif entry.casualTag == "FUN" then
            slot.Stroke.Color = COLORS.FUNNY_STROKE
            slot.Stroke.Transparency = 0.3
            slot.Badge.BackgroundColor3 = COLORS.FUNNY_BG
            slot.Badge.TextColor3 = COLORS.FUNNY_TEXT
            slot.Badge.Text = "FUN"
        elseif entry.casualTag == "HRN" then
            slot.Stroke.Color = COLORS.CASUAL_STROKE
            slot.Stroke.Transparency = 0.35
            slot.Badge.BackgroundColor3 = COLORS.CASUAL_BG
            slot.Badge.TextColor3 = COLORS.CASUAL_TEXT
            slot.Badge.Text = "HRN"
        else
            slot.Stroke.Color = COLORS.BORDER
            slot.Stroke.Transparency = 0.6
            slot.Badge.BackgroundColor3 = COLORS.BG_MAIN
            slot.Badge.TextColor3 = COLORS.TEXT_MUTED
            slot.Badge.Text = tostring(#entry.word) .. "H"
        end
    end
end

local AutoTypeWord -- Forward declaration

local function MarkWordAsUsed(word)
    local copied = CopyToClipboard(word)
    local changed = false
    if not MatchUsedWords[word] then
        MatchUsedWords[word] = true
        MatchUsedCount += 1
        DecrementPrefixCounts(word)
        changed = true
    end
    if not UsedWords[word] then
        UsedWords[word] = true
        UsedCount += 1
        AppendUsedWordToDisk(word)
        UpdateUsedCounter()
        changed = true
    end
    if changed then
        UpdateCounterBar(SearchBox.Text)
    end

    if copied then
        SetStatus("Disalin: " .. word, COLORS.ACCENT)
    else
        SetStatus("Ditandai terpakai: " .. word, COLORS.USED_TEXT)
    end
end

ProEngine.Actions.ManualBlacklistWord = function(word)
    if IsDestroyed or typeof(word) ~= "string" or #word < 3 then return false end
    AddWordToBlacklist(word)
    UpdateCounterBar(SearchBox.Text)
    UpdateSuggestions(SearchBox.Text)
    if ProEngine.SettingsUI and ProEngine.SettingsUI.Refresh then
        ProEngine.SettingsUI.Refresh()
    end
    SetStatus("Blacklist manual: " .. word, COLORS.USED_TEXT)
    return true
end

ProEngine.Actions.TriggerQuickSlot = function(slotIndex)
    local slot = QuickSlots[slotIndex]
    if not slot or not slot.Entry or not slot.Button.Visible then return false end
    local word = slot.Entry.word
    MarkWordAsUsed(word)
    StyleQuickSlot(slot, slot.Entry, true, false, "")

    local listBtn = ResultScroll:FindFirstChild("Word_" .. word)
    if listBtn and listBtn:IsA("TextButton") then
        listBtn.BackgroundColor3 = COLORS.USED_BG
    end

    if AutoTypeMode > 0 and AutoTypeWord then
        local activePrefix = string.lower((string.gsub(SearchBox.Text or "", "[^%a]", "")))
        local needsErase = (LastAutoTypedPrompt == activePrefix and LastTypedLength > 0)
        LastAutoTypedPrompt = activePrefix
        AutoTypeWord(word, activePrefix, false, needsErase)
    end
    return true
end

for slotIdx, slot in ipairs(QuickSlots) do
    local pressToken = 0
    local suppressClick = false

    TrackConnection(slot.Button.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            if not slot.Entry then return end
            local holdWord = slot.Entry.word
            pressToken += 1
            local myToken = pressToken
            suppressClick = false
            task.delay(0.55, function()
                if not IsDestroyed and pressToken == myToken and slot.Entry and slot.Entry.word == holdWord then
                    suppressClick = true
                    ProEngine.Actions.ManualBlacklistWord(holdWord)
                end
            end)
        end
    end))
    TrackConnection(slot.Button.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            pressToken += 1
        end
    end))
    TrackConnection(slot.Button.MouseButton2Click:Connect(function()
        if slot.Entry then
            ProEngine.Actions.ManualBlacklistWord(slot.Entry.word)
        end
    end))
    TrackConnection(slot.Button.MouseButton1Click:Connect(function()
        if suppressClick then
            suppressClick = false
            return
        end
        ProEngine.Actions.TriggerQuickSlot(slotIdx)
    end))
end

local function ClearResultButtons()
    for _, child in ipairs(ResultScroll:GetChildren()) do
        if child:IsA("TextButton") then
            child:Destroy()
        end
    end
end

local function CreateWordButton(entry, rank, isCustomMatch, customSuffix, rem2, isReuse)
    local word = entry.word
    local isUsed = MatchUsedWords[word] == true

    local itemBtn = Instance.new("TextButton")
    itemBtn.Name = "Word_" .. word
    itemBtn.LayoutOrder = rank
    itemBtn.Size = UDim2.new(1, 0, 0, 25)
    itemBtn.BackgroundColor3 = isUsed and COLORS.USED_BG or COLORS.BG_SURFACE
    itemBtn.BorderSizePixel = 0
    itemBtn.AutoButtonColor = false
    itemBtn.Text = ""
    itemBtn.Parent = ResultScroll

    local itemCorner = Instance.new("UICorner")
    itemCorner.CornerRadius = UDim.new(0, 6)
    itemCorner.Parent = itemBtn

    local itemStroke = Instance.new("UIStroke")
    itemStroke.Thickness = (isCustomMatch or entry.tier == 1) and 1.1 or 1
    itemStroke.Parent = itemBtn

    local rankLbl = Instance.new("TextLabel")
    rankLbl.Size = UDim2.new(0, 18, 1, 0)
    rankLbl.Position = UDim2.new(0, 6, 0, 0)
    rankLbl.BackgroundTransparency = 1
    rankLbl.Font = Enum.Font.GothamBold
    rankLbl.Text = tostring(rank) .. "."
    rankLbl.TextSize = 10
    rankLbl.TextXAlignment = Enum.TextXAlignment.Left
    rankLbl.Parent = itemBtn

    local wordLbl = Instance.new("TextLabel")
    wordLbl.Size = UDim2.new(1, -86, 1, 0)
    wordLbl.Position = UDim2.new(0, 24, 0, 0)
    wordLbl.BackgroundTransparency = 1
    wordLbl.Font = Enum.Font.GothamBold
    wordLbl.Text = word
    wordLbl.TextSize = 11
    wordLbl.TextXAlignment = Enum.TextXAlignment.Left
    wordLbl.TextTruncate = Enum.TextTruncate.AtEnd
    wordLbl.Parent = itemBtn

    local badge = Instance.new("TextLabel")
    badge.Size = UDim2.new(0, 52, 0, 15)
    badge.Position = UDim2.new(1, -58, 0.5, -7)
    badge.BorderSizePixel = 0
    badge.Font = Enum.Font.GothamBold
    badge.TextSize = 9
    badge.Parent = itemBtn

    local badgeCorner = Instance.new("UICorner")
    badgeCorner.CornerRadius = UDim.new(0, 4)
    badgeCorner.Parent = badge

    local function ApplyVisualState(usedState)
        if usedState then
            itemBtn.BackgroundColor3 = COLORS.USED_BG
            itemStroke.Color = COLORS.USED_STROKE
            itemStroke.Transparency = 0.25
            rankLbl.TextColor3 = COLORS.USED_TEXT
            wordLbl.TextColor3 = COLORS.USED_TEXT
            badge.BackgroundColor3 = Color3.fromRGB(127, 29, 29)
            badge.TextColor3 = COLORS.USED_TEXT
            badge.Text = "TERPAKAI"
        elseif isReuse then
            itemBtn.BackgroundColor3 = COLORS.BG_SURFACE
            itemStroke.Color = COLORS.CUSTOM_STROKE
            itemStroke.Transparency = 0.25
            rankLbl.TextColor3 = COLORS.CUSTOM_TEXT
            wordLbl.TextColor3 = COLORS.CUSTOM_TEXT
            badge.BackgroundColor3 = COLORS.CUSTOM_BG
            badge.TextColor3 = COLORS.CUSTOM_TEXT
            badge.Text = "REUSE"
        elseif isCustomMatch then
            itemBtn.BackgroundColor3 = COLORS.BG_SURFACE
            itemStroke.Color = COLORS.CUSTOM_STROKE
            itemStroke.Transparency = 0.2
            rankLbl.TextColor3 = COLORS.CUSTOM_TEXT
            wordLbl.TextColor3 = COLORS.TEXT_PRIMARY
            badge.BackgroundColor3 = COLORS.CUSTOM_BG
            badge.TextColor3 = COLORS.CUSTOM_TEXT
            badge.Text = "UJG -" .. string.upper(customSuffix)
            if rem2 ~= nil and #customSuffix <= 3 then
                badge.Text = "-" .. string.upper(customSuffix) .. " sisa:" .. tostring(rem2)
            end
        elseif TARGET_COUNTER_RANK[word] ~= nil then
            itemBtn.BackgroundColor3 = COLORS.BG_SURFACE
            itemStroke.Color = COLORS.COUNTER_STROKE
            itemStroke.Transparency = 0.2
            rankLbl.TextColor3 = COLORS.COUNTER_TEXT
            wordLbl.TextColor3 = COLORS.TEXT_PRIMARY
            badge.BackgroundColor3 = COLORS.COUNTER_BG
            badge.TextColor3 = COLORS.COUNTER_TEXT
            badge.Text = "COUNTER"
        elseif DictMode == "SNT" then
            itemBtn.BackgroundColor3 = COLORS.BG_SURFACE
            rankLbl.TextColor3 = COLORS.TEXT_MUTED
            wordLbl.TextColor3 = COLORS.TEXT_PRIMARY
            if entry.casualTag == "FUN" then
                itemStroke.Color = COLORS.FUNNY_STROKE
                itemStroke.Transparency = 0.3
                badge.BackgroundColor3 = COLORS.FUNNY_BG
                badge.TextColor3 = COLORS.FUNNY_TEXT
                badge.Text = "LUCU"
            elseif entry.casualTag == "HRN" then
                itemStroke.Color = COLORS.CASUAL_STROKE
                itemStroke.Transparency = 0.35
                badge.BackgroundColor3 = COLORS.CASUAL_BG
                badge.TextColor3 = COLORS.CASUAL_TEXT
                badge.Text = "HARIAN"
            elseif entry.casualTag == "BRT" then
                itemStroke.Color = COLORS.BRUTAL_STROKE
                itemStroke.Transparency = 0.35
                badge.BackgroundColor3 = COLORS.BRUTAL_BG
                badge.TextColor3 = COLORS.BRUTAL_TEXT
                badge.Text = entry.suffix and ("BRT -" .. string.upper(entry.suffix)) or "BRUTAL"
            else
                itemStroke.Color = COLORS.BORDER
                itemStroke.Transparency = 0.55
                badge.BackgroundColor3 = COLORS.BG_MAIN
                badge.TextColor3 = COLORS.CASUAL_TEXT
                badge.Text = "SANTAI"
            end
        else
            itemBtn.BackgroundColor3 = COLORS.BG_SURFACE
            rankLbl.TextColor3 = COLORS.TEXT_MUTED
            wordLbl.TextColor3 = COLORS.TEXT_PRIMARY
            if rem2 ~= nil and rem2 == 0 then
                itemStroke.Color = COLORS.KO_STROKE
                itemStroke.Transparency = 0.15
                rankLbl.TextColor3 = COLORS.KO_TEXT
                badge.BackgroundColor3 = COLORS.KO_BG
                badge.TextColor3 = COLORS.KO_TEXT
                badge.Text = "SKAKMAT"
            elseif rem2 ~= nil and rem2 <= 3 then
                itemStroke.Color = COLORS.KO_STROKE
                itemStroke.Transparency = 0.25
                rankLbl.TextColor3 = COLORS.KO_TEXT
                badge.BackgroundColor3 = COLORS.KO_BG
                badge.TextColor3 = COLORS.KO_TEXT
                badge.Text = "MATI (" .. tostring(rem2) .. ")"
            elseif entry.tier == 1 then
                itemStroke.Color = COLORS.BRUTAL_STROKE
                itemStroke.Transparency = 0.3
                badge.BackgroundColor3 = COLORS.BRUTAL_BG
                badge.TextColor3 = COLORS.BRUTAL_TEXT
                badge.Text = "P1 -" .. string.upper(entry.suffix)
            elseif entry.tier == 2 then
                itemStroke.Color = COLORS.BORDER
                itemStroke.Transparency = 0.5
                badge.BackgroundColor3 = COLORS.TIER2_BG
                badge.TextColor3 = COLORS.TIER2_TEXT
                badge.Text = "P2 -" .. string.upper(entry.suffix)
            elseif entry.casualTag == "FUN" then
                itemStroke.Color = COLORS.FUNNY_STROKE
                itemStroke.Transparency = 0.35
                badge.BackgroundColor3 = COLORS.FUNNY_BG
                badge.TextColor3 = COLORS.FUNNY_TEXT
                badge.Text = "LUCU"
            elseif entry.casualTag == "HRN" then
                itemStroke.Color = COLORS.CASUAL_STROKE
                itemStroke.Transparency = 0.35
                badge.BackgroundColor3 = COLORS.CASUAL_BG
                badge.TextColor3 = COLORS.CASUAL_TEXT
                badge.Text = "HARIAN"
            else
                itemStroke.Color = COLORS.BORDER
                itemStroke.Transparency = 0.6
                badge.BackgroundColor3 = COLORS.BG_MAIN
                badge.TextColor3 = COLORS.TEXT_MUTED
                badge.Text = tostring(#word) .. " HRF"
            end
        end
    end

    ApplyVisualState(isUsed)

    itemBtn.MouseEnter:Connect(function()
        if not MatchUsedWords[word] then
            TweenService:Create(itemBtn, TweenInfo.new(0.1), { BackgroundColor3 = COLORS.BG_HOVER }):Play()
        end
    end)

    itemBtn.MouseLeave:Connect(function()
        if not MatchUsedWords[word] then
            TweenService:Create(itemBtn, TweenInfo.new(0.1), { BackgroundColor3 = COLORS.BG_SURFACE }):Play()
        end
    end)

    local pressToken = 0
    local suppressClick = false

    itemBtn.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            pressToken += 1
            local myToken = pressToken
            suppressClick = false
            task.delay(0.55, function()
                if not IsDestroyed and pressToken == myToken and itemBtn.Parent then
                    suppressClick = true
                    ProEngine.Actions.ManualBlacklistWord(word)
                end
            end)
        end
    end)

    itemBtn.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            pressToken += 1
        end
    end)

    itemBtn.MouseButton2Click:Connect(function()
        ProEngine.Actions.ManualBlacklistWord(word)
    end)

    itemBtn.MouseButton1Click:Connect(function()
        if suppressClick then
            suppressClick = false
            return
        end
        MarkWordAsUsed(word)
        ApplyVisualState(true)

        for _, slot in ipairs(QuickSlots) do
            if slot.Entry and slot.Entry.word == word then
                StyleQuickSlot(slot, slot.Entry, true, false, "")
            end
        end

        if AutoTypeMode > 0 and AutoTypeWord then
            local activePrefix = string.lower((string.gsub(SearchBox.Text or "", "[^%a]", "")))
            local needsErase = (LastAutoTypedPrompt == activePrefix and LastTypedLength > 0)
            LastAutoTypedPrompt = activePrefix
            AutoTypeWord(word, activePrefix, false, needsErase)
        end
    end)
end

local function HideQuickSlots(message)
    for _, slot in ipairs(QuickSlots) do
        slot.Entry = nil
        slot.Button.Visible = false
    end
    QuickEmptyLabel.Visible = true
    QuickEmptyLabel.Text = message
end

-- // 6B. ENGINE LANJUTAN: AUTO-AFFIX, 2-PLY MINIMAX, PRE-TURN ANTICIPATION & AUTO-QUEST HUNTER //
-- On-The-Fly Auto-Affix: merakit turunan imbuhan Indonesia sah dari kata dasar di WordSet
-- dipakai saat butuh kata panjang 15+ huruf (Quest) atau saat stok awalan langka habis!
local function GenerateAffixCandidates(prefix, minLen, maxCount)
    local AFFIX_SUFFIXES = { "nya", "kan", "lah", "kah", "an", "i" }
    local AFFIX_PREFIXES = { "ke", "ber", "ter", "di", "pe", "me", "se", "memper", "diper" }
    local out = {}
    local seen = {}
    if not IsDictionaryLoaded or #prefix == 0 then return out end
    local needLen = math.max(minLen or 4, #prefix + 1)
    local limit = maxCount or 6

    local function TryAdd(cand)
        if #cand < needLen or #cand > 24 then return false end
        if string.sub(cand, 1, #prefix) ~= prefix then return false end
        if seen[cand] or MatchUsedWords[cand] or RejectedWords[cand] then return false end
        if not string.match(cand, "^%a+$") then return false end
        seen[cand] = true
        local sc, tr, suf = GetKillerScore(cand)
        local csc, ctag = GetCasualScore(cand, tr)
        table.insert(out, {
            word = cand,
            score = sc,
            tier = tr,
            suffix = suf,
            casualScore = csc,
            casualTag = ctag,
            variety = WordVarietyHash(cand),
            isAffix = true,
        })
        return #out >= limit
    end

    -- 1. Tambahkan akhiran (-nya, -kan, -an, -i, -lah, -kah) pada kata dasar di bucket awalan ini
    local firstChar = string.sub(prefix, 1, 1)
    local bucket = BrutalBuckets[firstChar]
    if bucket then
        for i = 1, #bucket do
            local root = bucket[i].word
            if #root >= 4 and string.sub(root, 1, #prefix) == prefix then
                local rLast2 = string.sub(root, #root - 1, #root)
                local rLast3 = string.sub(root, #root - 2, #root)
                for _, sfx in ipairs(AFFIX_SUFFIXES) do
                    -- Cegah imbuhan ganda aneh (nya+nya, kan+kan, an+an)
                    if not (sfx == "nya" and rLast3 == "nya")
                        and not (sfx == "kan" and rLast3 == "kan")
                        and not (sfx == "an" and rLast2 == "an")
                        and not (sfx == "lah" and rLast3 == "lah")
                        and not (sfx == "kah" and rLast3 == "kah") then
                        if TryAdd(root .. sfx) then
                            return out
                        end
                    end
                end
            end
        end
    end

    -- 2. Jika awalan dimulai dengan prefiks imbuhan (ke-, ber-, ter-, di-, me-, pe-, se-, memper-, diper-)
    for _, pre in ipairs(AFFIX_PREFIXES) do
        if #prefix >= #pre and string.sub(prefix, 1, #pre) == pre then
            local remPref = string.sub(prefix, #pre + 1)
            local searchChar = (#remPref > 0) and string.sub(remPref, 1, 1) or nil
            local targetBuckets = searchChar and { BrutalBuckets[searchChar] } or { BrutalBuckets["k"], BrutalBuckets["p"], BrutalBuckets["t"], BrutalBuckets["s"], BrutalBuckets["a"] }
            for _, tb in ipairs(targetBuckets) do
                if tb then
                    for i = 1, math.min(#tb, 400) do
                        local root = tb[i].word
                        if #root >= 4 and (#remPref == 0 or string.sub(root, 1, #remPref) == remPref) then
                            if pre == "ke" then
                                if TryAdd("ke" .. root .. "an") then return out end
                                if TryAdd("ke" .. root .. "annya") then return out end
                            elseif pre == "memper" or pre == "diper" then
                                if TryAdd(pre .. root .. "kan") then return out end
                            else
                                if TryAdd(pre .. root) then return out end
                                if TryAdd(pre .. root .. "kan") then return out end
                            end
                        end
                    end
                end
            end
        end
    end

    return out
end

-- 2-Ply Minimax Trap Engine v2 (Sub-Index 2-Huruf) + 1v1 Self-Trap Guard + Trap Chain + 3-Huruf Radar:
-- Simulasi hingga 20 balasan terbaik lawan (L) -> cek sisa counter aman kita & potensi Trap Chain beruntun!
local function Evaluate2PlyMinimax(word, rem2)
    local wLen = #word
    if wLen < 2 then return 0 end
    local last3 = (wLen >= 4) and string.sub(word, wLen - 2, wLen) or ""
    local last2 = string.sub(word, wLen - 1, wLen)
    local last1 = string.sub(word, wLen, wLen)
    local rem3 = (#last3 == 3) and ProEngine.GetRemainingReplies3(word) or 999

    -- Prediksi awalan yang akan diterima lawan: dukung mode 3-huruf adaptif, 2-huruf, dan fallback 1-huruf
    local oppPrefix
    if ProEngine.Is3LetterMode and #last3 == 3 and rem3 >= 1 and rem3 <= 12 then
        oppPrefix = last3
    elseif rem2 >= 1 and rem2 <= 12 then
        oppPrefix = last2
    else
        oppPrefix = last1
    end
    local oppLen = #oppPrefix
    -- Gunakan sub-index 2-huruf ProEngine.B2 saat oppLen >= 2 (10-40x lebih cepat, bisa scan lebih dalam!)
    local oppBucket = (oppLen >= 2 and ProEngine.B2[string.sub(oppPrefix, 1, 2)])
        or BrutalBuckets[string.sub(oppPrefix, 1, 1)]
    if not oppBucket then return 0 end

    local maxCheck = (oppLen >= 2) and 20 or 14
    local checked = 0
    local worstMyReplies = 9999
    local totalMyReplies = 0
    local oppMaxScore = 0
    local lethalOppReplies = 0
    local trapChainReplies = 0
    for i = 1, #oppBucket do
        local oe = oppBucket[i]
        local ow = oe.word
        if ow ~= word and not MatchUsedWords[ow] and not RejectedWords[ow]
            and #ow > oppLen and (oppLen == 1 or string.sub(ow, 1, oppLen) == oppPrefix) then
            checked += 1
            if oe.score > oppMaxScore then
                oppMaxScore = oe.score
            end
            local oLen = #ow
            local oRem3 = (oLen >= 4) and ProEngine.GetRemainingReplies3(ow) or 999
            local oRem2 = GetRemainingReplies2(ow)
            local oLast2 = string.sub(ow, oLen - 1, oLen)
            local oLast1 = string.sub(ow, oLen, oLen)
            local myReplies
            local myKillerAmmo
            if ProEngine.Is3LetterMode and oRem3 >= 1 and oRem3 <= 12 then
                myReplies = oRem3
                myKillerAmmo = Prefix2KillerCount[oLast2] or 0
            elseif oRem2 >= 1 and oRem2 <= 12 then
                myReplies = oRem2
                myKillerAmmo = Prefix2KillerCount[oLast2] or 0
            else
                myReplies = GetRemainingReplies1(ow)
                myKillerAmmo = Prefix1KillerCount[oLast1] or 0
            end
            totalMyReplies += math.min(myReplies, 25)
            if myReplies <= 1 then
                lethalOppReplies += 1
            end
            if myReplies >= 5 and myKillerAmmo >= 2 then
                trapChainReplies += 1
            end
            if myReplies < worstMyReplies then
                worstMyReplies = myReplies
            end
            if checked >= maxCheck then
                break
            end
        end
    end

    if checked == 0 then
        return 55
    end
    local avgMyReplies = totalMyReplies / checked
    -- 1v1 Self-Trap Guard: jika lawan punya balasan yang memaksa kita masuk awalan 0-1 kata -> penalti keras anti-bumerang!
    if worstMyReplies == 0 then
        return -260 - (lethalOppReplies * 22)
    elseif worstMyReplies == 1 then
        return -145 - (lethalOppReplies * 12)
    elseif worstMyReplies <= 2 then
        return -75
    elseif worstMyReplies >= 6 and oppMaxScore < 135 then
        -- Trap Chain: lawan terpojok (rem2 sempit) & SEMUA balasan lawan justru memberi kita amunisi serangan lanjutan!
        local chainRatio = trapChainReplies / checked
        if rem2 >= 1 and rem2 <= 6 and chainRatio >= 0.6 then
            return 85
        elseif avgMyReplies >= 10 then
            return 60
        end
        return 45
    end
    return 0
end

-- Pre-Turn Anticipation: hitung cepat kandidat terbaik untuk ujung 2-huruf & 1-huruf kata yang sedang diketik lawan
PrecomputeForPrefix = function(oppLiveWord)
    if IsDestroyed or not IsDictionaryLoaded or typeof(oppLiveWord) ~= "string" or #oppLiveWord < 3 then
        return
    end
    local clean = string.lower((string.gsub(oppLiveWord, "[^%a]", "")))
    if #clean < 3 then return end
    local p2 = string.sub(clean, #clean - 1, #clean)
    local p1 = string.sub(clean, #clean, #clean)
    if PrecomputeCache.Prefix2 == p2 and PrecomputeCache.Prefix1 == p1
        and PrecomputeCache.Mode == DictMode and (os.clock() - PrecomputeCache.BuiltAt) < 1.5 then
        return
    end

    local function QuickPick(pref)
        local pLen = #pref
        local b = (DictMode == "SNT") and CasualBuckets[string.sub(pref, 1, 1)]
            or ((pLen >= 2 and ProEngine.B2[string.sub(pref, 1, 2)]) or BrutalBuckets[string.sub(pref, 1, 1)])
        if not b then return "" end
        local maxScan = (pLen == 1) and math.min(#b, 60) or #b
        for i = 1, maxScan do
            local w = b[i].word
            if not MatchUsedWords[w] and not UsedWords[w] and not RejectedWords[w]
                and (pLen == 1 or (#w > pLen and string.sub(w, 1, pLen) == pref)) then
                return w
            end
        end
        return ""
    end

    PrecomputeCache.Prefix2 = p2
    PrecomputeCache.Word2 = QuickPick(p2)
    PrecomputeCache.Prefix1 = p1
    PrecomputeCache.Word1 = QuickPick(p1)
    PrecomputeCache.Mode = DictMode
    PrecomputeCache.BuiltAt = os.clock()
end

-- Auto-Quest Hunter v2: deteksi misi aktif di panel Quests
-- Mendukung: kata panjang (15+ huruf), kata pendek (<=4/5 huruf), dan kata berakhiran huruf tertentu!
ScanActiveQuestsFromPlayerGui = function(playerGui, forceScan)
    if not playerGui then return false end
    local now = os.clock()
    if not forceScan and (now - (QuestState.LastScanAt or 0)) < 2.0 then
        return QuestState.NeedLongWords or QuestState.NeedShortWords or (#(QuestState.NeedEndChar or "") > 0)
    end
    QuestState.LastScanAt = now

    local foundLong, foundMinLen = false, 15
    local foundShort, foundMaxLen = false, 5
    local foundEndChar = ""
    local foundCur, foundTot = 0, 0
    local activeLabel = ""

    local function ExtractProgress(obj, lt)
        local c1, t1 = string.match(lt, "(%d+)%s*/%s*(%d+)")
        if c1 and t1 then
            return tonumber(c1), tonumber(t1)
        end
        local parent = obj.Parent
        if parent and parent ~= playerGui and not parent:IsA("ScreenGui") then
            for _, sib in ipairs(parent:GetDescendants()) do
                if sib:IsA("TextLabel") and sib.Visible and typeof(sib.Text) == "string" then
                    local sRaw = string.gsub(sib.Text, "<[^>]+>", "")
                    local sc, st = string.match(sRaw, "^%s*(%d+)%s*/%s*(%d+)%s*$")
                    if sc and st then
                        return tonumber(sc), tonumber(st)
                    end
                end
            end
        end
        return nil, nil
    end

    for _, obj in ipairs(ProEngine.GetGuiDescendants(playerGui)) do
        if obj:IsA("TextLabel") and not obj:IsDescendantOf(ScreenGui) and IsInstanceVisible(obj, playerGui) then
            local raw = string.gsub(obj.Text or "", "<[^>]+>", "")
            local lt = string.lower(raw)
            if #lt >= 6 and #lt <= 120 then
                -- 1. Quest kata panjang (mis. "Answer 4 long words (15+ letters)")
                if not foundLong and (string.find(lt, "long word", 1, true)
                    or string.find(lt, "kata panjang", 1, true)
                    or string.find(lt, "+ letters", 1, true)
                    or string.find(lt, "+ huruf", 1, true)) then
                    local lenMatch = string.match(lt, "(%d+)%+%s*letter") or string.match(lt, "(%d+)%+%s*huruf")
                    local minL = tonumber(lenMatch) or 15
                    if minL < 8 or minL > 22 then minL = 15 end
                    local curN, totN = ExtractProgress(obj, lt)
                    if not totN or (curN and curN < totN) then
                        foundLong = true
                        foundMinLen = minL
                        foundCur = curN or 0
                        foundTot = totN or 4
                        activeLabel = tostring(minL) .. "+ huruf"
                    end
                -- 2. Quest akhiran huruf tertentu (mis. "ending with A" / "berakhiran huruf S")
                elseif #foundEndChar == 0 and (string.find(lt, "ending with", 1, true)
                    or string.find(lt, "end with", 1, true)
                    or string.find(lt, "berakhiran", 1, true)
                    or string.find(lt, "berujung", 1, true)) then
                    local ch = string.match(lt, "ending with%s+['\"]?(%a)['\"]?")
                        or string.match(lt, "end with%s+the%s+letter%s+['\"]?(%a)['\"]?")
                        or string.match(lt, "end with%s+['\"]?(%a)['\"]?")
                        or string.match(lt, "berakhiran%s+huruf%s+['\"]?(%a)['\"]?")
                        or string.match(lt, "berakhiran%s+['\"]?(%a)['\"]?")
                        or string.match(lt, "berujung%s+['\"]?(%a)['\"]?")
                    if ch and #ch == 1 then
                        local curN, totN = ExtractProgress(obj, lt)
                        if not totN or (curN and curN < totN) then
                            foundEndChar = ch
                            if not foundLong then
                                foundCur = curN or 0
                                foundTot = totN or 5
                                activeLabel = "ujung -" .. string.upper(ch)
                            end
                        end
                    end
                -- 3. Quest kata pendek (mis. "short words (4 letters or less)" / "kata pendek")
                elseif not foundShort and (string.find(lt, "short word", 1, true)
                    or string.find(lt, "kata pendek", 1, true)) then
                    local maxMatch = string.match(lt, "(%d+)%s*letter") or string.match(lt, "(%d+)%s*huruf")
                    local maxL = tonumber(maxMatch) or 5
                    if maxL < 3 or maxL > 6 then maxL = 5 end
                    local curN, totN = ExtractProgress(obj, lt)
                    if not totN or (curN and curN < totN) then
                        foundShort = true
                        foundMaxLen = maxL
                        if not foundLong and #foundEndChar == 0 then
                            foundCur = curN or 0
                            foundTot = totN or 5
                            activeLabel = "<=" .. tostring(maxL) .. " huruf"
                        end
                    end
                end
            end
        end
    end

    QuestState.NeedLongWords = foundLong
    QuestState.MinLen = foundMinLen
    QuestState.NeedShortWords = foundShort
    QuestState.MaxLen = foundMaxLen
    QuestState.NeedEndChar = foundEndChar
    QuestState.Progress = foundCur
    QuestState.Target = foundTot
    QuestState.ActiveLabel = activeLabel
    return foundLong or foundShort or (#foundEndChar > 0)
end

local function UpdateSuggestionsCore(rawQuery)
    if IsDestroyed then return {} end

    ClearResultButtons()
    ResultScroll.CanvasPosition = Vector2.new(0, 0)

    local cleanedPrefix = string.lower((string.gsub(rawQuery or "", "[^%a]", "")))
    local cleanedSuffix = string.lower((string.gsub(SuffixBox.Text or "", "[^%a]", "")))

    ClearSearchBtn.Visible = #(rawQuery or "") > 0
    ClearSuffixBtn.Visible = #(SuffixBox.Text or "") > 0

    if not IsDictionaryLoaded then
        HideQuickSlots("Database KBBI belum dimuat...")
        return {}
    end

    if #cleanedPrefix == 0 then
        HideQuickSlots("Menunggu awalan (AUTO) atau ketik di kolom AWAL...")
        return {}
    end

    local firstChar = string.sub(cleanedPrefix, 1, 1)
    local stealthForceCasual = CONFIG.STEALTH_AUTO_CASUAL
        and ProEngine.IsStealthActive()
        and not TurnTimerState.IsPanic
        and not ProEngine.Attack.Enabled
    local team2v2SafeMode = CONFIG.TEAM_AWARE_2V2
        and ProEngine.Team2v2.Is2v2
        and ProEngine.Team2v2.NextIsTeammate
        and not ProEngine.Attack.Enabled
        and (#cleanedSuffix == 0)
    local effectiveDictMode = ProEngine.Attack.Enabled and "BRT"
        or ((stealthForceCasual or team2v2SafeMode) and "SNT" or DictMode)
    local activeBuckets = (effectiveDictMode == "SNT") and CasualBuckets or BrutalBuckets
    local bucket = (effectiveDictMode == "BRT" and #cleanedPrefix >= 2 and ProEngine.B2[string.sub(cleanedPrefix, 1, 2)])
        or activeBuckets[firstChar]
    if not bucket then
        HideQuickSlots("Tidak ada kata KBBI dengan awalan \"" .. string.upper(cleanedPrefix) .. "\"")
        return {}
    end

    local prefixLen = #cleanedPrefix
    local results = {}
    local isCustomFlag = {}
    local isReuseFlag = {}
    local customMatchCount = 0

    -- MODE SERANG (SRG): otomatis mengunci 1 akhiran mematikan yang SAMA di tiap giliran agar lawan kehabisan kata!
    local attackTarget = ""
    if #cleanedSuffix == 0 and ProEngine.Attack.Enabled then
        if ProEngine.Attack.Mode ~= "AUTO" then
            attackTarget = ProEngine.Attack.Mode
            ProEngine.Attack.LockedSuffix = attackTarget
        else
            local curLock = ProEngine.Attack.LockedSuffix or ""
            -- Pertahankan kunci yang sama selama masih ada sisa balasan lawan (atau berujung huruf langka X/Z/F/Y)
            local lockStillValid = (#curLock > 0) and (CountStartingWith(curLock, false) > 0 or RARE_LAST_CHAR_BONUS[curLock] ~= nil)
            if lockStillValid then
                attackTarget = curLock
            else
                -- Pilih akhiran maut terbaik: utamakan kelemahan live lawan (jika kuat), lalu AutoPool!
                local chosen = ""
                local weakCand = (CONFIG.OPPONENT_WEAKNESS_TRACKER and (ProEngine.Weakness.BestScore or 0) >= 2.5)
                    and ProEngine.Weakness.BestSuffix or ""
                if #weakCand > 0 then
                    for i = 1, #bucket do
                        local w = bucket[i].word
                        if not MatchUsedWords[w] and not UsedWords[w] and not RejectedWords[w]
                            and (prefixLen == 1 or (#w > prefixLen and string.sub(w, 1, prefixLen) == cleanedPrefix))
                            and EndsWith(w, weakCand) then
                            chosen = weakCand
                            break
                        end
                    end
                end
                if #chosen == 0 then
                    for _, candSuf in ipairs(ProEngine.Attack.AutoPool) do
                    local remOpp = CountStartingWith(candSuf, false)
                    if remOpp > 0 or RARE_LAST_CHAR_BONUS[candSuf] ~= nil then
                        local hasAmmo = false
                        for i = 1, #bucket do
                            local w = bucket[i].word
                            if not MatchUsedWords[w] and not UsedWords[w] and not RejectedWords[w]
                                and (prefixLen == 1 or (#w > prefixLen and string.sub(w, 1, prefixLen) == cleanedPrefix))
                                and EndsWith(w, candSuf) then
                                hasAmmo = true
                                break
                            end
                        end
                        if hasAmmo then
                            chosen = candSuf
                            break
                        end
                    end
                end
                end
                if #chosen > 0 then
                    ProEngine.Attack.LockedSuffix = chosen
                    attackTarget = chosen
                end
            end
        end
        if ProEngine.Attack.RefreshUI then
            ProEngine.Attack.RefreshUI()
        end
    end

    local effectiveSuffix = (#cleanedSuffix > 0) and cleanedSuffix or attackTarget
    local isAttackLockActive = (#cleanedSuffix == 0 and #attackTarget > 0)

    -- Highlight visual kolom UJUNG jika diisi manual atau sedang dikunci Mode Serang
    SuffixTagLbl.TextColor3 = (#effectiveSuffix > 0) and COLORS.CUSTOM_TEXT or COLORS.TEXT_MUTED
    if not SuffixBox:IsFocused() then
        SuffixStroke.Color = isAttackLockActive and COLORS.KO_STROKE
            or ((#cleanedSuffix > 0) and COLORS.CUSTOM_STROKE or COLORS.BORDER)
    end

    -- PASS 1: Target UJUNG manual ATAU Mode Serang (SRG) — semua hasil utama berakhiran SAMA!
    if #effectiveSuffix > 0 then
        local targetCands = {}
        local isPanicNowP1 = TurnTimerState.IsPanic or (AutoRetryCount >= 2)
        local preferShortP1 = isPanicNowP1 or TableThreat.IsProMatch or (CurrentMatchRound >= CONFIG.SHORT_WORD_ROUND)
        for i = 1, #bucket do
            local entry = bucket[i]
            local w = entry.word
            if not MatchUsedWords[w] and not UsedWords[w] and not RejectedWords[w] then
                local validLength = (prefixLen == 1) or (#w > prefixLen)
                if validLength
                    and (prefixLen == 1 or string.sub(w, 1, prefixLen) == cleanedPrefix)
                    and EndsWith(w, effectiveSuffix) then
                    local sc = entry.score
                    -- Hemat kata counter langka (mis. ifrit/ksatria) pada giliran 1-huruf biasa
                    if prefixLen == 1 and TARGET_COUNTER_RANK[w] ~= nil then
                        sc -= 120
                    end
                    if preferShortP1 then
                        if #w <= 7 then sc += 35 elseif #w >= 11 then sc -= 35 end
                    end
                    if Learned.Words[w] then
                        sc += 20
                    end
                    table.insert(targetCands, { entry = entry, sc = sc })
                    if #targetCands >= 60 then
                        break
                    end
                end
            end
        end
        table.sort(targetCands, function(a, b)
            if a.sc ~= b.sc then return a.sc > b.sc end
            if #a.entry.word ~= #b.entry.word then return #a.entry.word < #b.entry.word end
            return a.entry.word < b.entry.word
        end)
        for _, tc in ipairs(targetCands) do
            table.insert(results, tc.entry)
            isCustomFlag[#results] = true
            isReuseFlag[#results] = false
            customMatchCount += 1
            if #results >= CONFIG.MAX_RESULTS then
                break
            end
        end
    end

    -- PASS 1B: CHIP FILTER INSTAN (3-5 HRF | 10+ HRF | X/Z/F/Y) saat tidak memakai UJUNG/Mode Serang
    local activeChip = (#effectiveSuffix == 0) and (ProEngine.FilterChip or "ALL") or "ALL"
    local chipMatchCount = 0
    if activeChip ~= "ALL" and #results < CONFIG.MAX_RESULTS then
        local chipCandidates = {}
        for i = 1, #bucket do
            local entry = bucket[i]
            local w = entry.word
            if not MatchUsedWords[w] and not UsedWords[w] and not RejectedWords[w] then
                local validLength = (prefixLen == 1) or (#w > prefixLen)
                if validLength and (prefixLen == 1 or string.sub(w, 1, prefixLen) == cleanedPrefix) then
                    local wLen = #w
                    local last1 = string.sub(w, wLen, wLen)
                    local chipOk = false
                    if activeChip == "SHORT" then
                        chipOk = (wLen >= 3 and wLen <= 5)
                    elseif activeChip == "LONG" then
                        chipOk = (wLen >= 10)
                    elseif activeChip == "RARE" then
                        chipOk = (RARE_LAST_CHAR_BONUS[last1] ~= nil and last1 ~= "c")
                    end
                    if chipOk then
                        local rem2 = GetRemainingReplies2(w)
                        local sc = (effectiveDictMode == "BRT") and entry.score or entry.casualScore
                        if activeChip == "LONG" then
                            sc += wLen * 8
                        elseif activeChip == "SHORT" then
                            sc += (6 - wLen) * 15
                        elseif activeChip == "RARE" then
                            sc += (RARE_LAST_CHAR_BONUS[last1] or 0)
                        end
                        table.insert(chipCandidates, { entry = entry, rem2 = rem2, sc = sc })
                        if #chipCandidates >= 120 then break end
                    end
                end
            end
        end
        table.sort(chipCandidates, function(a, b)
            if a.sc ~= b.sc then return a.sc > b.sc end
            if activeChip == "LONG" and #a.entry.word ~= #b.entry.word then
                return #a.entry.word > #b.entry.word
            elseif #a.entry.word ~= #b.entry.word then
                return #a.entry.word < #b.entry.word
            end
            return a.entry.word < b.entry.word
        end)
        for _, cand in ipairs(chipCandidates) do
            table.insert(results, cand.entry)
            isCustomFlag[#results] = false
            isReuseFlag[#results] = false
            chipMatchCount += 1
            if #results >= CONFIG.MAX_RESULTS then break end
        end
    end

    -- PASS 2 (AUTOMATIC FALLBACK + DEAD-END RADAR + KOLABORASI SNT <-> BRT):
    -- Kumpulkan hingga DEAD_END_SCAN_LIMIT kandidat, hitung sisa balasan 2-huruf secara real-time,
    -- Mode BRT mengutamakan SKAKMAT/akhir sulit lalu kolaborasi ke kata Mode Santai (FUN/HRN) jika habis;
    -- Mode SNT mengutamakan kata Harian/Lucu ramah lalu fallback ke Brutal jika tidak ada!
    local resultsRem2 = {}
    for idx = 1, #results do
        resultsRem2[idx] = GetRemainingReplies2(results[idx].word)
    end

    if #results < CONFIG.MAX_RESULTS then
        local alreadyAdded = {}
        for _, e in ipairs(results) do
            alreadyAdded[e.word] = true
        end

        local candidates = {}
        local scanLimit = CONFIG.DEAD_END_SCAN_LIMIT
        local isPanicNow = TurnTimerState.IsPanic or (AutoRetryCount >= 2)
        local questLongActive = QuestState.NeedLongWords
            and DictMode == "BRT"
            and not isPanicNow
            and not TableThreat.IsProMatch
            and (CurrentMatchRound <= (CONFIG.AUTO_QUEST_MAX_ROUND or 12))
            and (#cleanedSuffix == 0)
        local preferShort = isPanicNow or TableThreat.IsProMatch or (CurrentMatchRound >= CONFIG.SHORT_WORD_ROUND)
        local activeLock = (DictMode == "BRT" and #Attrition.LockedSuffix > 0
            and (TableThreat.IsProMatch or CurrentMatchRound >= 8)) and Attrition.LockedSuffix or ""
        local questMinLen = QuestState.MinLen or 15
        local foundLongInScan = false

        for i = 1, #bucket do
            local entry = bucket[i]
            if not MatchUsedWords[entry.word] and not UsedWords[entry.word] and not RejectedWords[entry.word] and not alreadyAdded[entry.word] then
                local validLength = (prefixLen == 1) or (#entry.word > prefixLen)
                if validLength and (prefixLen == 1 or string.sub(entry.word, 1, prefixLen) == cleanedPrefix) then
                    local w = entry.word
                    local wLen = #w
                    local rem2 = GetRemainingReplies2(w)
                    local rem1 = GetRemainingReplies1(w)
                    local last1 = string.sub(w, wLen, wLen)
                    local last2 = wLen >= 2 and string.sub(w, wLen - 1, wLen) or last1
                    local dynScore = 0
                    local ctrRank = TARGET_COUNTER_RANK[w]

                    if ctrRank ~= nil and (cleanedPrefix == "if" or cleanedPrefix == "ks" or cleanedPrefix == "ly"
                        or cleanedPrefix == "ts" or cleanedPrefix == "pt" or cleanedPrefix == "pn" or cleanedPrefix == "mb") then
                        -- Counter awalan langka prioritas (IF/KS/LY/TS/PT/PN/MB): dahulukan kata KBBI V resmi terbaik!
                        dynScore = 1000 - (ctrRank * 10)
                    elseif effectiveDictMode == "BRT" then
                        -- 1. TRUE-TRAP BRUTAL RADAR (Anti-Fallback):
                        --    - rem2 = 1..6 -> JEBAKAN NYATA! Server TIDAK fallback ke 1 huruf, lawan benar-benar terkunci!
                        --    - rem2 = 0 + huruf akhir langka (X/Q/Z/F/Y/V/W) -> TETAP mematikan walau fallback ke 1 huruf!
                        --    - rem2 = 0 + huruf akhir umum (S/T/M/N/D/K) -> DIHINDARI karena server fallback jadi huruf gampang!
                        dynScore = entry.score
                        local rareBonus = RARE_LAST_CHAR_BONUS[last1]
                        if rem2 >= 1 and rem2 <= 3 then
                            dynScore += 560 - ((rem2 - 1) * 55) -- LOCK 1 (+560), LOCK 2 (+505), LOCK 3 (+450)
                        elseif rem2 >= 4 and rem2 <= 6 then
                            dynScore += 360 - ((rem2 - 4) * 30) -- LOCK 4..6 (+360..+300)
                        elseif rem2 >= 7 and rem2 <= 10 then
                            dynScore += 220 - ((rem2 - 7) * 20) -- Sempit (mis: IF=9)
                        elseif rem2 == 0 then
                            if rareBonus then
                                -- Contoh: -rf (F), -lf (F), -tz (Z) -> fallback ke F / Z tetap mematikan!
                                dynScore += 320
                            else
                                -- Contoh: -ns (S), -nt (T), -ds (S), -rm (M) -> fallback ke huruf gampang!
                                dynScore += 30
                                if rem1 >= 3000 then
                                    dynScore -= 55
                                end
                            end
                        elseif entry.tier == 0 then
                            -- Kolaborasi BRT -> SNT: jika tidak ada akhiran sulit, ambil kata lucu/harian dari Mode Santai!
                            if entry.casualTag == "FUN" then
                                dynScore += 22
                            elseif entry.casualTag == "HRN" then
                                dynScore += 16
                            end
                        end

                        -- Layer 1-huruf: sangat mematikan baik di mode 1-huruf maupun saat fallback 1-huruf
                        if rem1 == 0 then
                            dynScore += 450
                        elseif rem1 <= 30 then
                            dynScore += 240 - (rem1 * 4)
                        elseif rem1 <= 120 then
                            dynScore += 120 - math.floor(rem1 * 0.6)
                        end
                        if rareBonus then
                            dynScore += rareBonus
                        end

                        -- 2. Anti-Bumerang (Lookahead 1 langkah): hindari menyodorkan awalan yang punya banyak killer balik
                        local oppKill1 = Prefix1KillerCount[last1] or 0
                        local oppKill2 = Prefix2KillerCount[last2] or 0
                        if rem2 > 8 or (rem2 == 0 and not rareBonus) then
                            if oppKill1 >= 45 then
                                dynScore -= 24
                            elseif oppKill1 <= 8 then
                                dynScore += 26
                            end
                        end
                        if oppKill2 == 0 and rem2 >= 1 and rem2 <= 10 then
                            dynScore += 24 -- Lawan terkunci di 2 huruf DAN tidak punya serangan balik killer!
                        end
                        -- Bonus Counter-Safe: jika akhiran masih punya stok counter aman atau berujung huruf langka
                        if (rem2 >= 1 and rem2 <= 9 and (Prefix2Remaining[last2] or 0) >= 2) or (rem2 == 0 and rareBonus) then
                            dynScore += 14
                        end

                        -- 3. Strategi Kunci / Kuras Hafalan (Attrition Lock): gempur akhiran killer sama berturut-turut!
                        if #activeLock > 0 and EndsWith(w, activeLock) then
                            dynScore += 80
                        end

                        -- 3B. Live Opponent Weakness Tracker: serang akhiran yang terbukti bikin lawan lama mikir / mentok!
                        if CONFIG.OPPONENT_WEAKNESS_TRACKER then
                            local wSc2 = ProEngine.Weakness.Scores[last2]
                            if wSc2 and wSc2 ~= 0 then
                                dynScore += math.clamp(math.floor(wSc2 * 45), -40, 210)
                            end
                            local wSc1 = ProEngine.Weakness.Scores[last1]
                            if wSc1 and wSc1 ~= 0 then
                                dynScore += math.clamp(math.floor(wSc1 * 28), -20, 120)
                            end
                        end
                    else
                        -- Mode Santai / 2v2 Team-Aware: hindari memberi jalan buntu ke lawan pemula / rekan setim!
                        dynScore = entry.casualScore
                        if wLen >= 4 and wLen <= 6 then
                            dynScore += 12
                        end
                        if team2v2SafeMode then
                            -- 2v2 Aman Rekan: hindari keras akhiran langka & dead-end, pilih akhiran super lega!
                            if RARE_LAST_CHAR_BONUS[last1] ~= nil or rem2 <= 5 then
                                dynScore -= 240
                            elseif rem2 >= 20 then
                                dynScore += 48
                            elseif rem2 >= 12 then
                                dynScore += 22
                            end
                        elseif rem2 <= 3 and entry.casualScore > 10 then
                            dynScore -= 85
                        elseif rem2 >= 15 then
                            dynScore += 8
                        end
                    end

                    -- 4. Prioritas Kata Terverifikasi Server (Auto-Learn dari ELIMINATED / Lawan)
                    if Learned.Words[w] then
                        dynScore += (DictMode == "BRT") and 24 or 4
                    end

                    -- 5. Smart Counter Hoarding: pada giliran 1-huruf biasa, HEMAT kata counter jebakan 2-huruf
                    --    (mis. jangan buang "ifrit"/"ksatria"/"izmir" saat soal cuma "I"/"K"!)
                    if prefixLen == 1 and wLen >= 2 then
                        local start2 = string.sub(w, 1, 2)
                        local isHoarded = OpponentProfile.HoardedPrefixes[start2]
                            or (TARGET_COUNTER_RANK[w] ~= nil)
                            or (TableThreat.IsProMatch and HOARD_CANDIDATE_2[start2] and (Prefix2Remaining[start2] or 99) <= 12)
                        if isHoarded then
                            dynScore -= 160
                        end
                    end

                    -- 6. Auto-Quest Hunter v2: kata panjang 15+ huruf, akhiran huruf target, atau kata pendek
                    if questLongActive and wLen >= questMinLen then
                        dynScore += 900
                        foundLongInScan = true
                    elseif #cleanedSuffix == 0 and not isPanicNow and not TableThreat.IsProMatch
                        and #(QuestState.NeedEndChar or "") == 1 and last1 == QuestState.NeedEndChar then
                        dynScore += 850
                    elseif #cleanedSuffix == 0 and not isPanicNow and not TableThreat.IsProMatch
                        and QuestState.NeedShortWords and wLen <= (QuestState.MaxLen or 5) then
                        dynScore += 780
                    elseif isPanicNow then
                        -- Prioritas Kata Pendek saat Panic / Ronde 25+ / Lawan Lv 25+
                        if wLen >= 4 and wLen <= 6 then
                            dynScore += 75
                        elseif wLen <= 8 then
                            dynScore += 30
                        elseif wLen >= 10 then
                            dynScore -= 85
                        end
                    elseif preferShort then
                        if wLen >= 4 and wLen <= 6 then
                            dynScore += 34
                        elseif wLen <= 8 then
                            dynScore += 16
                        elseif wLen >= 13 then
                            dynScore -= 55
                        elseif wLen >= 10 then
                            dynScore -= 26
                        end
                    end

                    if DictMode == "BRT" and not isPanicNow and not questLongActive and #entry.word >= 4 then
                        -- Adaptive 3-Letter Dead-End Radar: jika meja sedang mode 3-huruf, prioritaskan akhiran 3-huruf buntu!
                        local rem3 = ProEngine.GetRemainingReplies3(entry.word)
                        if ProEngine.Is3LetterMode then
                            if rem3 == 0 then
                                dynScore += 420
                            elseif rem3 <= 2 then
                                dynScore += 240 - (rem3 * 40)
                            elseif rem3 <= 5 then
                                dynScore += 95 - (rem3 * 12)
                            end
                        elseif rem3 <= 2 then
                            -- Bonus kecil meski di mode 2-huruf jika ujung 3-hurufnya juga super sempit
                            dynScore += 28
                        end
                    end

                    table.insert(candidates, {
                        entry = entry,
                        rem2 = rem2,
                        dynScore = dynScore,
                    })
                    if #candidates >= scanLimit then
                        break
                    end
                end
            end
        end

        -- Jika Auto-Quest kata panjang aktif tapi 140 kandidat teratas belum memuat kata >= questMinLen, pindai khusus!
        if questLongActive and not foundLongInScan then
            local longAdded = 0
            for i = 1, #bucket do
                local entry = bucket[i]
                local w = entry.word
                if #w >= questMinLen and not MatchUsedWords[w] and not UsedWords[w] and not RejectedWords[w]
                    and not alreadyAdded[w] and (prefixLen == 1 or string.sub(w, 1, prefixLen) == cleanedPrefix) then
                    table.insert(candidates, {
                        entry = entry,
                        rem2 = GetRemainingReplies2(w),
                        dynScore = 950 + entry.score,
                    })
                    longAdded += 1
                    if longAdded >= 5 then break end
                end
            end
            -- Jika masih 0 di kamus statis, rakit on-the-fly lewat Auto-Affix!
            if longAdded == 0 then
                for _, afx in ipairs(GenerateAffixCandidates(cleanedPrefix, questMinLen, 4)) do
                    table.insert(candidates, {
                        entry = afx,
                        rem2 = GetRemainingReplies2(afx.word),
                        dynScore = 920 + afx.score,
                    })
                end
            end
        end

        table.sort(candidates, function(a, b)
            if a.dynScore ~= b.dynScore then
                return a.dynScore > b.dynScore
            end
            if DictMode == "BRT" then
                if a.rem2 ~= b.rem2 then
                    return a.rem2 < b.rem2
                end
                if #a.entry.word ~= #b.entry.word then
                    return #a.entry.word < #b.entry.word
                end
            else
                if a.entry.variety ~= b.entry.variety then
                    return a.entry.variety < b.entry.variety
                end
            end
            return a.entry.word < b.entry.word
        end)

        -- 2-Ply Minimax Trap Engine v2 + Trap Chain: evaluasi ulang Top 22 kandidat Mode Brutal (2 langkah ke depan!)
        if effectiveDictMode == "BRT" and not isPanicNow and not questLongActive and #candidates > 1 then
            local topN = math.min(#candidates, 22)
            for idx = 1, topN do
                local c = candidates[idx]
                c.dynScore += Evaluate2PlyMinimax(c.entry.word, c.rem2)
            end
            table.sort(candidates, function(a, b)
                if a.dynScore ~= b.dynScore then
                    return a.dynScore > b.dynScore
                end
                if a.rem2 ~= b.rem2 then
                    return a.rem2 < b.rem2
                end
                if #a.entry.word ~= #b.entry.word then
                    return #a.entry.word < #b.entry.word
                end
                return a.entry.word < b.entry.word
            end)
        end

        for _, cand in ipairs(candidates) do
            table.insert(results, cand.entry)
            isCustomFlag[#results] = false
            isReuseFlag[#results] = false
            resultsRem2[#results] = cand.rem2
            if #results >= CONFIG.MAX_RESULTS then
                break
            end
        end
    end

    -- PASS 2.5 (ON-THE-FLY AUTO-AFFIX): jika stok kata baru di kamus habis, coba rakit bentuk berimbuhan KBBI sah!
    local usedAffixFallback = false
    if #results == 0 then
        for _, afx in ipairs(GenerateAffixCandidates(cleanedPrefix, 4, 8)) do
            table.insert(results, afx)
            isCustomFlag[#results] = false
            isReuseFlag[#results] = false
            resultsRem2[#results] = GetRemainingReplies2(afx.word)
            usedAffixFallback = true
        end
    end

    -- PASS 3 (FALLBACK MENTOK — BOLEH PAKAI ULANG KATA LAMA!):
    -- Jika semua kata BARU untuk awalan ini sudah habis pernah dipakai di match sebelumnya,
    -- izinkan memakai ulang kata dari UsedWords selama BELUM terpakai di match ini (MatchUsedWords)!
    local usedReuseFallback = false
    if #results == 0 then
        for i = 1, #bucket do
            local entry = bucket[i]
            if UsedWords[entry.word] and not MatchUsedWords[entry.word] and not RejectedWords[entry.word] then
                local validLength = (prefixLen == 1) or (#entry.word > prefixLen)
                if validLength and (prefixLen == 1 or string.sub(entry.word, 1, prefixLen) == cleanedPrefix) then
                    table.insert(results, entry)
                    isCustomFlag[#results] = false
                    isReuseFlag[#results] = true
                    resultsRem2[#results] = GetRemainingReplies2(entry.word)
                    usedReuseFallback = true
                    if #results >= CONFIG.MAX_RESULTS then
                        break
                    end
                end
            end
        end
    end

    if #results == 0 then
        if CountStartingWith(cleanedPrefix, true) == 0 then
            HideQuickSlots("BUNTU: 0 kata KBBI asli berawalan \"" .. string.upper(cleanedPrefix) .. "\"")
        else
            HideQuickSlots("Tidak ada kata tersisa untuk \"" .. string.upper(cleanedPrefix) .. "\" (tekan RST)")
        end
        return {}
    end

    if usedReuseFallback then
        HintLabel.Text = "Mentok kata baru! Memakai ulang kata lama (aman di match ini)"
    elseif usedAffixFallback then
        HintLabel.Text = "AUTO-AFFIX! Merakit bentuk berimbuhan Indonesia otomatis"
    elseif QuestState.NeedLongWords and results[1] and #results[1].word >= (QuestState.MinLen or 15) then
        HintLabel.Text = "AUTO-QUEST! Kata " .. tostring(QuestState.MinLen or 15) .. "+ huruf (" .. tostring(QuestState.Progress) .. "/" .. tostring(QuestState.Target) .. ")"
    elseif activeChip ~= "ALL" then
        local chipName = (activeChip == "SHORT" and "Pendek 3-5 HRF")
            or (activeChip == "LONG" and "Panjang 10+ HRF")
            or "Ujung Langka X/Q/Z/F/Y/V/W"
        if chipMatchCount > 0 then
            HintLabel.Text = "Filter " .. chipName .. " (" .. tostring(chipMatchCount) .. " cocok)"
        else
            HintLabel.Text = "Filter " .. chipName .. " kosong untuk " .. string.upper(cleanedPrefix) .. " → Fallback normal"
        end
    elseif isAttackLockActive then
        local remOpp = CountStartingWith(effectiveSuffix, false)
        if customMatchCount > 0 then
            HintLabel.Text = "MODE SERANG -" .. string.upper(effectiveSuffix) .. " (" .. tostring(customMatchCount) .. " amunisi • sisa lawan: " .. tostring(remOpp) .. ")"
        else
            HintLabel.Text = "Serang -" .. string.upper(effectiveSuffix) .. " kosong utk " .. string.upper(cleanedPrefix) .. " → Fallback (kunci tetap aktif)"
        end
    elseif #cleanedSuffix > 0 then
        if customMatchCount > 0 then
            HintLabel.Text = "Target UJUNG -" .. string.upper(cleanedSuffix) .. " (" .. tostring(customMatchCount) .. " cocok)"
        else
            HintLabel.Text = "Ujung -" .. string.upper(cleanedSuffix) .. " kosong untuk " .. string.upper(cleanedPrefix) .. " → Fallback mode " .. DictMode
        end
    else
        if team2v2SafeMode then
            HintLabel.Text = "2v2 AMAN (Rekan: " .. (ProEngine.Team2v2.TeammateName ~= "" and ProEngine.Team2v2.TeammateName or "Tim") .. ") • Hindari jebakan otomatis"
        elseif effectiveDictMode == "SNT" then
            HintLabel.Text = "Mode SANTAI (Harian & Lucu) • Klik kanan / tahan 0.5d = BL"
        else
            local topRem = resultsRem2[1]
            local proTag = TableThreat.IsProMatch and ("PRO Lv." .. tostring(TableThreat.MaxLevel) .. " • ") or ""
            local weakTag = (CONFIG.OPPONENT_WEAKNESS_TRACKER and #(ProEngine.Weakness.BestSuffix or "") > 0)
                and ("LEMAH -" .. string.upper(ProEngine.Weakness.BestSuffix) .. " • ") or ""
            local lockTag = (#Attrition.LockedSuffix > 0) and ("KUNCI -" .. string.upper(Attrition.LockedSuffix) .. " • ") or ""
            if TurnTimerState.IsPanic then
                HintLabel.Text = "PANIC BOOST! Prioritas kata pendek & ketik kilat!"
            elseif topRem and topRem == 0 then
                HintLabel.Text = proTag .. weakTag .. lockTag .. "SKAKMAT! #1 punya 0 balasan tersisa"
            elseif topRem and topRem <= 3 then
                HintLabel.Text = proTag .. weakTag .. lockTag .. "RADAR MATI! #1 sisa " .. tostring(topRem) .. " balasan"
            else
                HintLabel.Text = proTag .. weakTag .. lockTag .. "BRUTAL + Minimax v2 & Trap Chain"
            end
        end
    end

    -- Tampilkan Top 2 kata di Floating QuickBar atas!
    QuickEmptyLabel.Visible = false
    for idx = 1, 2 do
        local slot = QuickSlots[idx]
        local entry = results[idx]
        if entry then
            slot.Entry = entry
            slot.WordLabel.Text = entry.word
            slot.Button.Size = (#results == 1) and UDim2.new(1, 0, 1, 0) or UDim2.new(0.5, -2, 1, 0)
            StyleQuickSlot(slot, entry, MatchUsedWords[entry.word] == true, isCustomFlag[idx] == true, effectiveSuffix, resultsRem2[idx], isReuseFlag[idx] == true)
            slot.Button.Visible = true
        else
            slot.Entry = nil
            slot.Button.Visible = false
        end
    end

    -- Lazy Render: hanya buat 15 tombol UI di bawah jika panel sedang di-Expand (+) -> hemat GC & anti-lag di HP!
    if IsExpanded then
        for rank, entry in ipairs(results) do
            CreateWordButton(entry, rank, isCustomFlag[rank] == true, effectiveSuffix, resultsRem2[rank], isReuseFlag[rank] == true)
        end
    end

    return results
end

local function UpdateSuggestions(rawQuery)
    local results = UpdateSuggestionsCore(rawQuery)
    UpdateCounterBar(rawQuery)
    return results
end

-- Binding aksi Manajer Learned, Blacklist, & Filter Chip (100% aman urutan deklarasi)
ProEngine.Actions.CopyLearned = function()
    local list = {}
    for w in pairs(Learned.Words) do
        table.insert(list, w)
    end
    table.sort(list)
    if #list == 0 then
        SetStatus("Belum ada kata Learned untuk disalin", COLORS.TEXT_MUTED)
        return 0
    end
    local ok = CopyToClipboard(table.concat(list, "\n"))
    if ok then
        SetStatus("Disalin " .. tostring(#list) .. " kata Learned ke clipboard!", COLORS.ACCENT_TEXT)
    else
        SetStatus("Clipboard tidak didukung executor (" .. tostring(#list) .. " kata)", COLORS.USED_TEXT)
    end
    return #list
end

ProEngine.Actions.ClearBlacklist = function()
    local oldCount = RejectedCount or 0
    table.clear(RejectedWords)
    table.clear(ProEngine.Strikes)
    RejectedCount = 0
    SaveBlacklistToDisk()
    RestorePrefixCounts()
    UpdateCounterBar(SearchBox.Text)
    UpdateSuggestions(SearchBox.Text)
    if ProEngine.SettingsUI and ProEngine.SettingsUI.Refresh then
        ProEngine.SettingsUI.Refresh()
    end
    SetStatus("Blacklist dibersihkan (" .. tostring(oldCount) .. " kata dipulihkan)!", COLORS.ACCENT_TEXT)
    return oldCount
end

ProEngine.Actions.OnFilterChipChanged = function(chipId)
    local labelMap = {
        ALL = "Semua (Normal)",
        SHORT = "Pendek 3-5 Huruf",
        LONG = "Panjang 10+ Huruf",
        RARE = "Ujung Langka X/Z/F/Y",
    }
    SetStatus("Filter: " .. (labelMap[chipId] or chipId), COLORS.ACCENT_TEXT)
    UpdateSuggestions(SearchBox.Text)
end

ProEngine.Actions.OnAttackChanged = function(animate)
    if ProEngine.Attack.UpdateLayout then
        ProEngine.Attack.UpdateLayout(animate == true)
    end
    if ProEngine.Attack.RefreshUI then
        ProEngine.Attack.RefreshUI()
    end
    if ProEngine.UI and ProEngine.UI.RefreshBubble then
        ProEngine.UI.RefreshBubble()
    end
    if ProEngine.Attack.Enabled then
        local modeTag = (ProEngine.Attack.Mode == "AUTO")
            and "AUTO (kunci 1 ujung maut)"
            or ("KUNCI -" .. string.upper(ProEngine.Attack.Mode))
        SetStatus("Mode Serang: " .. modeTag, COLORS.KO_TEXT)
    else
        SetStatus("Mode Serang: NONAKTIF", COLORS.TEXT_MUTED)
    end
    UpdateSuggestions(SearchBox.Text)
end

-- // 7. DOWNLOAD, CACHE OFFLINE & PARSING KAMUS KBBI //
local function LoadDictionary()
    if IsDestroyed then return end

    IsDictionaryLoaded = false
    RetryBtn.Visible = false
    HideQuickSlots("Memuat database KBBI...")
    StatusDot.BackgroundColor3 = Color3.fromRGB(245, 158, 11)
    SetStatus("Memuat kbbi.txt...", COLORS.TEXT_MUTED)

    local function ParseAndApplyDictionary(response, sourceLabel)
        if IsDestroyed or typeof(response) ~= "string" or #response == 0 then
            return false
        end
        if string.sub(response, 1, 1) == "<" or string.find(response, "404: Not Found", 1, true) then
            return false
        end

        table.clear(BrutalBuckets)
        table.clear(CasualBuckets)
        table.clear(WordSet)
        table.clear(Prefix1Total)
        table.clear(Prefix2Total)
        table.clear(Prefix1Remaining)
        table.clear(Prefix2Remaining)
        table.clear(Prefix1KillerCount)
        table.clear(Prefix2KillerCount)
        table.clear(ProEngine.P3Total)
        table.clear(ProEngine.P3Rem)
        table.clear(ProEngine.B2)
        local count = 0

        local function RegisterWord(rawWord, allowAcronym)
            local word = string.lower((string.gsub(rawWord or "", "%s+", "")))
            if #word >= 3 and not WordSet[word] and string.match(word, "^%a+$")
                and (allowAcronym or string.match(word, "[aiueo]")) then
                WordSet[word] = true
                count += 1

                local firstChar = string.sub(word, 1, 1)
                local firstTwo = string.sub(word, 1, 2)
                local firstThree = (#word >= 4) and string.sub(word, 1, 3) or nil
                Prefix1Total[firstChar] = (Prefix1Total[firstChar] or 0) + 1
                Prefix2Total[firstTwo] = (Prefix2Total[firstTwo] or 0) + 1
                if firstThree then
                    ProEngine.P3Total[firstThree] = (ProEngine.P3Total[firstThree] or 0) + 1
                end
                if not MatchUsedWords[word] and not RejectedWords[word] then
                    Prefix1Remaining[firstChar] = (Prefix1Remaining[firstChar] or 0) + 1
                    Prefix2Remaining[firstTwo] = (Prefix2Remaining[firstTwo] or 0) + 1
                    if firstThree then
                        ProEngine.P3Rem[firstThree] = (ProEngine.P3Rem[firstThree] or 0) + 1
                    end
                end
                local brutalBucket = BrutalBuckets[firstChar]
                if not brutalBucket then
                    brutalBucket = {}
                    BrutalBuckets[firstChar] = brutalBucket
                end
                local casualBucket = CasualBuckets[firstChar]
                if not casualBucket then
                    casualBucket = {}
                    CasualBuckets[firstChar] = casualBucket
                end

                local score, tier, suffix = GetKillerScore(word)
                local casualScore, casualTag = GetCasualScore(word, tier)
                if tier == 1 then
                    Prefix1KillerCount[firstChar] = (Prefix1KillerCount[firstChar] or 0) + 1
                    Prefix2KillerCount[firstTwo] = (Prefix2KillerCount[firstTwo] or 0) + 1
                end
                local entry = {
                    word = word,
                    score = score,
                    tier = tier,
                    suffix = suffix,
                    casualScore = casualScore,
                    casualTag = casualTag,
                    variety = WordVarietyHash(word),
                }
                table.insert(brutalBucket, entry)
                table.insert(casualBucket, entry)
            end
        end

        for line in string.gmatch(response, "[^\r\n]+") do
            RegisterWord(line)
        end

        -- Gabungkan tambahan KBBI terverifikasi (counter ks- & akhiran -ps/-ks/-if/-tz/-rf) agar langsung aktif
        for _, w in ipairs(KBBI_VERIFIED_EXTRAS) do
            RegisterWord(w)
        end

        -- Gabungkan kata hasil Auto-Learn (diserap dari layar kalah ELIMINATED pada pertandingan sebelumnya)
        if Learned.Load then
            Learned.Load()
        end
        for w in pairs(Learned.Words) do
            RegisterWord(w, true)
        end

        for _, bucket in pairs(BrutalBuckets) do
            table.sort(bucket, function(a, b)
                if a.score ~= b.score then
                    return a.score > b.score
                end
                -- Kolaborasi BRT -> SNT: jika tidak ada skor akhiran sulit, dahulukan kata lucu/harian
                if a.score == 0 and a.casualScore ~= b.casualScore then
                    return a.casualScore > b.casualScore
                end
                local aCommon = #a.word >= 4
                local bCommon = #b.word >= 4
                if aCommon ~= bCommon then
                    return aCommon
                end
                if #a.word ~= #b.word then
                    return #a.word < #b.word
                end
                return a.word < b.word
            end)
            -- Bangun sub-index 2-huruf dari bucket yang sudah terurut (O(N) tanpa sort ulang!)
            for _, ent in ipairs(bucket) do
                if #ent.word >= 2 then
                    local p2 = string.sub(ent.word, 1, 2)
                    local b2 = ProEngine.B2[p2]
                    if not b2 then
                        b2 = {}
                        ProEngine.B2[p2] = b2
                    end
                    table.insert(b2, ent)
                end
            end
        end

        for _, bucket in pairs(CasualBuckets) do
            table.sort(bucket, function(a, b)
                if a.casualScore ~= b.casualScore then
                    return a.casualScore > b.casualScore
                end
                if a.casualScore >= 115 then
                    -- Untuk kata harian & lucu, gunakan variasi hash agar tidak monoton alfabetis
                    if a.variety ~= b.variety then
                        return a.variety < b.variety
                    end
                elseif a.casualScore == 10 then
                    -- Fallback brutal: urutkan dari akhiran tersulit
                    if a.score ~= b.score then
                        return a.score > b.score
                    end
                end
                if #a.word ~= #b.word then
                    return #a.word < #b.word
                end
                return a.word < b.word
            end)
        end

        if IsDestroyed then return false end

        TotalWordsLoaded = count
        IsDictionaryLoaded = count > 0

        if IsDictionaryLoaded then
            StatusDot.BackgroundColor3 = COLORS.ACCENT
            local tag = sourceLabel and (" [" .. sourceLabel .. "]") or ""
            SetStatus("Siap • " .. tostring(TotalWordsLoaded) .. " kata KBBI" .. tag, COLORS.ACCENT)
            UpdateSuggestions(SearchBox.Text)
            return true
        end
        return false
    end

    task.spawn(function()
        -- 1. Coba muat dari CACHE OFFLINE lokal dulu agar startup & Auto-Rejoin Mode Tidur instan (< 0.5 detik)!
        local cachedContent = nil
        if typeof(isfile) == "function" and typeof(readfile) == "function" then
            local okEx, exists = pcall(isfile, CONFIG.KBBI_CACHE_FILE)
            if okEx and exists then
                local okRd, data = pcall(readfile, CONFIG.KBBI_CACHE_FILE)
                if okRd and typeof(data) == "string" and #data > 50000 and string.sub(data, 1, 1) ~= "<" then
                    cachedContent = data
                end
            end
        end

        if cachedContent and ParseAndApplyDictionary(cachedContent, "Cache") then
            -- Sinkronisasi senyap di latar belakang: jika GitHub punya kbbi.txt versi baru, perbarui cache!
            task.spawn(function()
                task.wait(3)
                if IsDestroyed then return end
                local okFresh, fresh = pcall(function()
                    return game:HttpGet(CONFIG.DICTIONARY_URL)
                end)
                if okFresh and typeof(fresh) == "string" and #fresh > 50000
                    and string.sub(fresh, 1, 1) ~= "<" and not string.find(fresh, "404: Not Found", 1, true) then
                    if #fresh ~= #cachedContent then
                        if typeof(writefile) == "function" then
                            pcall(writefile, CONFIG.KBBI_CACHE_FILE, fresh)
                        end
                        if not IsDestroyed and not IsAutoTyping then
                            ParseAndApplyDictionary(fresh, "Sync")
                        end
                    end
                end
            end)
            return
        end

        -- 2. Belum ada cache lokal -> unduh langsung dari GitHub lalu simpan ke cache offline
        HideQuickSlots("Mengunduh database KBBI dari GitHub...")
        SetStatus("Mengunduh kbbi.txt...", COLORS.TEXT_MUTED)
        local success, response = pcall(function()
            return game:HttpGet(CONFIG.DICTIONARY_URL)
        end)

        if IsDestroyed then return end

        if not success or typeof(response) ~= "string" or #response == 0 then
            StatusDot.BackgroundColor3 = COLORS.DANGER
            HideQuickSlots("")
            RetryBtn.Visible = true
            SetStatus("Gagal HttpGet kbbi.txt", COLORS.USED_TEXT)
            return
        end

        if string.sub(response, 1, 1) == "<" or string.find(response, "404: Not Found", 1, true) then
            StatusDot.BackgroundColor3 = COLORS.DANGER
            HideQuickSlots("")
            RetryBtn.Visible = true
            SetStatus("URL kbbi.txt tidak valid (404/HTML)", COLORS.USED_TEXT)
            return
        end

        if typeof(writefile) == "function" and #response > 50000 then
            pcall(writefile, CONFIG.KBBI_CACHE_FILE, response)
        end

        if not ParseAndApplyDictionary(response, "Online") then
            StatusDot.BackgroundColor3 = COLORS.DANGER
            HideQuickSlots("")
            RetryBtn.Visible = true
            SetStatus("Error: 0 kata dimuat", COLORS.USED_TEXT)
        end
    end)
end

-- // 7B. AUTO-LEARN: SERAP 3 KATA REKOMENDASI DARI LAYAR KALAH (ELIMINATED) //
do
    function Learned.Load()
        table.clear(Learned.Words)
        Learned.Count = 0
        if typeof(isfile) == "function" and typeof(readfile) == "function" then
            local okEx, exists = pcall(isfile, CONFIG.LEARNED_FILE)
            if okEx and exists then
                local okRd, content = pcall(readfile, CONFIG.LEARNED_FILE)
                if okRd and typeof(content) == "string" then
                    for line in string.gmatch(content, "[^\r\n]+") do
                        local w = string.lower((string.gsub(line, "%s+", "")))
                        if #w >= 3 and string.match(w, "^%a+$") and not Learned.Words[w] then
                            Learned.Words[w] = true
                            Learned.Count += 1
                        end
                    end
                end
            end
        end
    end

    function Learned.SaveWord(word)
        if typeof(writefile) ~= "function" then return end
        if typeof(appendfile) == "function" and typeof(isfile) == "function" then
            local okEx, exists = pcall(isfile, CONFIG.LEARNED_FILE)
            if okEx and exists then
                pcall(appendfile, CONFIG.LEARNED_FILE, "\n" .. word)
                return
            end
        end
        local lines = {}
        for w in pairs(Learned.Words) do
            table.insert(lines, w)
        end
        table.sort(lines)
        pcall(writefile, CONFIG.LEARNED_FILE, table.concat(lines, "\n"))
    end

    function Learned.RegisterLive(rawWord)
        local word = string.lower((string.gsub(rawWord or "", "%s+", "")))
        if #word < 3 or not string.match(word, "^%a+$") then
            return false
        end
        local isNew = false
        if not Learned.Words[word] then
            Learned.Words[word] = true
            Learned.Count += 1
            Learned.SaveWord(word)
            isNew = true
        end
        -- Jika sebelumnya pernah ter-blacklist, bersihkan karena server sendiri merekomendasikannya!
        if RejectedWords[word] then
            RejectedWords[word] = nil
            RejectedCount = math.max(0, RejectedCount - 1)
            SaveBlacklistToDisk()
        end
        if not WordSet[word] then
            WordSet[word] = true
            TotalWordsLoaded += 1
            local firstChar = string.sub(word, 1, 1)
            local firstTwo = string.sub(word, 1, 2)
            Prefix1Total[firstChar] = (Prefix1Total[firstChar] or 0) + 1
            Prefix2Total[firstTwo] = (Prefix2Total[firstTwo] or 0) + 1
            if #word >= 4 then
                local firstThree = string.sub(word, 1, 3)
                ProEngine.P3Total[firstThree] = (ProEngine.P3Total[firstThree] or 0) + 1
                if not MatchUsedWords[word] then
                    ProEngine.P3Rem[firstThree] = (ProEngine.P3Rem[firstThree] or 0) + 1
                end
            end
            if not MatchUsedWords[word] then
                Prefix1Remaining[firstChar] = (Prefix1Remaining[firstChar] or 0) + 1
                Prefix2Remaining[firstTwo] = (Prefix2Remaining[firstTwo] or 0) + 1
            end
            local brutalBucket = BrutalBuckets[firstChar]
            if not brutalBucket then
                brutalBucket = {}
                BrutalBuckets[firstChar] = brutalBucket
            end
            local casualBucket = CasualBuckets[firstChar]
            if not casualBucket then
                casualBucket = {}
                CasualBuckets[firstChar] = casualBucket
            end
            local score, tier, suffix = GetKillerScore(word)
            local casualScore, casualTag = GetCasualScore(word, tier)
            if tier == 1 then
                Prefix1KillerCount[firstChar] = (Prefix1KillerCount[firstChar] or 0) + 1
                Prefix2KillerCount[firstTwo] = (Prefix2KillerCount[firstTwo] or 0) + 1
            end
            local entry = {
                word = word,
                score = score,
                tier = tier,
                suffix = suffix,
                casualScore = casualScore,
                casualTag = casualTag,
                variety = WordVarietyHash(word),
            }
            table.insert(brutalBucket, entry)
            table.insert(casualBucket, entry)
            if #word >= 2 then
                local b2 = ProEngine.B2[firstTwo]
                if not b2 then
                    b2 = {}
                    ProEngine.B2[firstTwo] = b2
                end
                table.insert(b2, entry)
                table.sort(b2, function(a, b)
                    if a.score ~= b.score then return a.score > b.score end
                    if #a.word ~= #b.word then return #a.word < #b.word end
                    return a.word < b.word
                end)
            end
            table.sort(brutalBucket, function(a, b)
                if a.score ~= b.score then return a.score > b.score end
                if a.score == 0 and a.casualScore ~= b.casualScore then return a.casualScore > b.casualScore end
                if #a.word ~= #b.word then return #a.word < #b.word end
                return a.word < b.word
            end)
            table.sort(casualBucket, function(a, b)
                if a.casualScore ~= b.casualScore then return a.casualScore > b.casualScore end
                if #a.word ~= #b.word then return #a.word < #b.word end
                return a.word < b.word
            end)
            isNew = true
        end
        return isNew
    end

    local LEARN_IGNORE = {
        eliminated = true, winning = true, bonus = true, correct = true, answer = true,
        restore = true, streak = true, server = true, close = true, anywhere = true,
        new = true, more = true, words = true, start = true, with = true, could = true,
        have = true, used = true, spectate = true, chill = true, ranked = true,
    }

    -- Serap kata valid yang benar-benar lolos dimainkan lawan di meja (jika belum ada di kamus)
    function Learned.AbsorbOpponentWord(rawWord)
        if IsDestroyed or not IsDictionaryLoaded or typeof(rawWord) ~= "string" then return false end
        local clean = string.lower((string.match(rawWord, "^%s*(.-)%s*$") or ""))
        if #clean < 3 or #clean > 18 or not string.match(clean, "^%a+$") then return false end
        if not string.match(clean, "[aiueo]") or LEARN_IGNORE[clean] then return false end
        if WordSet[clean] or Learned.Words[clean] then return false end
        local ok = Learned.RegisterLive(clean)
        if ok then
            SetStatus("Serap kata lawan: " .. clean, COLORS.ACCENT)
            UpdateCounterBar(SearchBox.Text)
        end
        return ok
    end

    function Learned.AbsorbFromEliminatedGui(playerGui, forceNow)
        if IsDestroyed or not IsDictionaryLoaded or not playerGui then return 0 end
        local now = os.clock()
        if not forceNow and (now - (Learned.LastScanAt or 0)) < 1.0 then return 0 end
        Learned.LastScanAt = now

        local anchorObj = nil
        local hintPrefix = ""
        for _, obj in ipairs(ProEngine.GetGuiDescendants(playerGui)) do
            if obj:IsA("TextLabel") and not obj:IsDescendantOf(ScreenGui) and IsInstanceVisible(obj, playerGui) then
                local raw = string.gsub(obj.Text or "", "<[^>]+>", "")
                local lt = string.lower(raw)
                if string.find(lt, "could have used", 1, true)
                    or string.find(lt, "bisa memakai", 1, true)
                    or string.find(lt, "kata yang bisa", 1, true) then
                    anchorObj = obj
                end
                local prefMatch = string.match(lt, "start%s+with%s*['\"]?(%a+)['\"]?")
                    or string.match(lt, "awalan%s*['\"]?(%a+)['\"]?")
                if prefMatch and #prefMatch >= 1 and #prefMatch <= 5 then
                    hintPrefix = prefMatch
                    if not anchorObj then anchorObj = obj end
                end
            end
        end

        if not anchorObj then return 0 end
        if #hintPrefix == 0 and #LastDetectedPrompt >= 1 and #LastDetectedPrompt <= 5 then
            hintPrefix = string.lower(LastDetectedPrompt)
        end

        local container = anchorObj.Parent
        if container and container.Parent and container.Parent ~= playerGui and not container.Parent:IsA("ScreenGui") then
            container = container.Parent
        end
        if not container then return 0 end

        local absorbed = {}
        local function TryAbsorbToken(tok)
            local clean = string.lower(tok or "")
            if #clean >= 3 and #clean <= 20 and string.match(clean, "^%a+$") and not LEARN_IGNORE[clean] then
                local prefixOk = (#hintPrefix == 0)
                    or (#clean > #hintPrefix and string.sub(clean, 1, #hintPrefix) == hintPrefix)
                if prefixOk and Learned.RegisterLive(clean) then
                    table.insert(absorbed, clean)
                end
            end
        end

        for _, desc in ipairs(container:GetDescendants()) do
            if (desc:IsA("TextLabel") or desc:IsA("TextButton")) and desc.Visible then
                local raw = string.gsub(desc.Text or "", "<[^>]+>", "")
                local single = string.match(raw, "^%s*(%a+)%s*$")
                if single then
                    TryAbsorbToken(single)
                elseif string.find(raw, ",", 1, true) or string.find(raw, "•", 1, true) or string.find(raw, "|", 1, true) then
                    for tok in string.gmatch(raw, "%a+") do
                        TryAbsorbToken(tok)
                    end
                end
            end
        end

        if #absorbed > 0 then
            SetStatus("Serap +" .. tostring(#absorbed) .. " kata: " .. table.concat(absorbed, ", "), COLORS.ACCENT)
            UpdateCounterBar(SearchBox.Text)
        end
        return #absorbed
    end
end

-- // 8. EVENT HANDLERS //
TrackConnection(SearchBox:GetPropertyChangedSignal("Text"):Connect(function()
    if IsProgrammaticSearch then
        return
    end
    UpdateSuggestions(SearchBox.Text)
end))

TrackConnection(SuffixBox:GetPropertyChangedSignal("Text"):Connect(function()
    UpdateSuggestions(SearchBox.Text)
end))

TrackConnection(ClearSearchBtn.MouseButton1Click:Connect(function()
    SearchBox.Text = ""
    LastDetectedPrompt = ""
    LastAutoTypedPrompt = ""
    LastTypedLength = 0
    TargetBoxHasPrefix = nil
    AutoRetryCount = 0
    SearchBox:CaptureFocus()
end))

TrackConnection(ClearSuffixBtn.MouseButton1Click:Connect(function()
    SuffixBox.Text = ""
    UpdateSuggestions(SearchBox.Text)
end))

TrackConnection(RetryBtn.MouseButton1Click:Connect(function()
    LoadDictionary()
end))

-- // 8A. KONTROL AUTO-TYPE / AUTO-SEAT / MODE TIDUR //
local function ApplyAutoDetectState(enabled)
    AutoDetectEnabled = enabled
    if enabled then
        AutoBtn.BackgroundColor3 = COLORS.ACCENT_DARK
        AutoBtn.TextColor3 = COLORS.ACCENT_TEXT
        LastDetectedPrompt = ""
        SetStatus("Auto-Detect: AKTIF", COLORS.ACCENT)
    else
        AutoBtn.BackgroundColor3 = COLORS.BG_SURFACE
        AutoBtn.TextColor3 = COLORS.TEXT_MUTED
        SetStatus("Auto-Detect: NONAKTIF (manual)", COLORS.TEXT_MUTED)
    end
end

-- Ganti Mode Kamus: "SNT" (Santai/Mudah) <-> "BRT" (Brutal/Akhiran Sulit)
local function ApplyDictMode(newMode, refreshSuggestions, statusText)
    if newMode ~= "BRT" then
        newMode = "SNT"
    end
    DictMode = newMode
    if DictMode == "BRT" then
        ModeBtn.Text = "BRT"
        ModeBtn.BackgroundColor3 = COLORS.BRUTAL_BG
        ModeBtn.TextColor3 = COLORS.BRUTAL_TEXT
        TopAccentBar.BackgroundColor3 = COLORS.BRUTAL_STROKE
        if statusText ~= false then
            SetStatus(statusText or "Mode: BRUTAL (Akhiran Sulit)", COLORS.BRUTAL_TEXT)
        end
    else
        ModeBtn.Text = "SNT"
        ModeBtn.BackgroundColor3 = COLORS.CASUAL_BG
        ModeBtn.TextColor3 = COLORS.CASUAL_TEXT
        TopAccentBar.BackgroundColor3 = COLORS.CASUAL_STROKE
        if statusText ~= false then
            SetStatus(statusText or "Mode: SANTAI (Harian & Lucu)", COLORS.CASUAL_TEXT)
        end
    end
    if ProEngine.UI and ProEngine.UI.RefreshBubble then
        ProEngine.UI.RefreshBubble()
    end
    if refreshSuggestions then
        UpdateSuggestions(SearchBox.Text)
    end
end

-- Acak mode di Mode Tidur: 65% Santai : 35% Brutal (otomatis naik jadi 85%-100% Brutal saat lawan Lv 30+!)
RollSleepDictMode = function(refreshSuggestions)
    if CONFIG.STEALTH_AUTO_CASUAL and ProEngine.IsStealthActive() then
        SleepStats.SntTurns += 1
        ApplyDictMode("SNT", refreshSuggestions == true, false)
        return "SNT"
    end
    local chance = CONFIG.SLEEP_CASUAL_CHANCE or 0.65
    if TableThreat.IsProMatch then
        chance = (CurrentMatchRound >= 15) and 0 or (CONFIG.PRO_SLEEP_CASUAL_CHANCE or 0.15)
    end
    local chosen = (math.random() < chance) and "SNT" or "BRT"
    if chosen == "SNT" then
        SleepStats.SntTurns += 1
    else
        SleepStats.BrtTurns += 1
    end
    ApplyDictMode(chosen, refreshSuggestions == true, false)
    return chosen
end

-- Perbarui kunci akhiran Attrition (Kuras Hafalan) setelah kita mengirim kata killer
local function UpdateAttritionAfterSend(word)
    if DictMode ~= "BRT" or typeof(word) ~= "string" or #word < 3 then return end
    local wLen = #word
    local last2 = string.sub(word, wLen - 1, wLen)
    local last1 = string.sub(word, wLen, wLen)
    local matchedSuf = ATTRITION_ELIGIBLE[last2] and last2 or (ATTRITION_ELIGIBLE[last1] and last1 or nil)
    if not matchedSuf then return end

    if Attrition.LockedSuffix == matchedSuf then
        Attrition.HitCount += 1
        -- Setelah menggempur akhiran sama 5x, rotasi agar tak mudah ditebak jika lawan punya stok cadangan
        if Attrition.HitCount >= 5 then
            Attrition.LockedSuffix = ""
            Attrition.HitCount = 0
        end
    elseif #Attrition.LockedSuffix == 0 and (TableThreat.IsProMatch or CurrentMatchRound >= 8) then
        Attrition.LockedSuffix = matchedSuf
        Attrition.HitCount = 1
    end
end

-- Pilih indeks kecepatan ketik berdasarkan nomor ronde:
-- Normal: Ronde 1-10 -> 1 (SLW), Ronde 11-40 -> 2 (NRM), Ronde 41+ -> 3 (FST)
-- Vs Lawan Lv 30+: minimal NRM (2), dan mulai Ronde 20+ langsung FST (3)!
do
    local function GetRoundBasedSpeedIndex(roundNum)
        local r = math.max(1, tonumber(roundNum) or 1)
        if TableThreat.IsProMatch then
            return (r >= 20) and 3 or 2
        end
        if r <= CONFIG.ROUND_SLOW_MAX then
            return 1
        elseif r <= CONFIG.ROUND_NORMAL_MAX then
            return 2
        else
            return 3
        end
    end

    GetEffectiveSpeedIndex = function(playerGui)
        local r = GetCurrentMatchRound and GetCurrentMatchRound(playerGui) or CurrentMatchRound
        if DetectTurnTimerFromPlayerGui then
            DetectTurnTimerFromPlayerGui(playerGui)
        end
        if TurnTimerState.IsPanic then
            return 4, r
        end
        if AutoTypeMode == 1 or AutoTypeMode == 2 or AutoTypeMode == 3 then
            return AutoTypeMode, r
        elseif AutoTypeMode == 4 then
            return GetRoundBasedSpeedIndex(r), r
        end
        return 2, r
    end
end

-- Auto-Type & 4 Mode Aktif: 0 = OFF, 1 = SLW (Pelan), 2 = NRM (Normal), 3 = FST (Cepat), 4 = RND (Adaptif Ronde)
local function ApplyAutoTypeMode(mode)
    AutoTypeMode = mode
    LastAutoTypedPrompt = ""
    LastTypedLength = 0
    TargetBoxHasPrefix = nil
    AutoRetryCount = 0
    if mode == 0 then
        TypingSessionId += 1
        IsAutoTyping = false
        TypeBtn.Text = "OFF"
        TypeBtn.BackgroundColor3 = COLORS.BG_SURFACE
        TypeBtn.TextColor3 = COLORS.TEXT_MUTED
        SetStatus("Auto-Type: NONAKTIF", COLORS.TEXT_MUTED)
    elseif mode == 1 then
        TypeBtn.Text = "SLW"
        TypeBtn.BackgroundColor3 = COLORS.CASUAL_BG
        TypeBtn.TextColor3 = COLORS.CASUAL_TEXT
        SetStatus("Auto-Type: PELAN SANTAI (di bawah Normal)", COLORS.CASUAL_TEXT)
    elseif mode == 2 then
        TypeBtn.Text = "NRM"
        TypeBtn.BackgroundColor3 = COLORS.ACCENT_DARK
        TypeBtn.TextColor3 = COLORS.ACCENT_TEXT
        SetStatus("Auto-Type: NORMAL SANTAI", COLORS.ACCENT)
    elseif mode == 3 then
        TypeBtn.Text = "FST"
        TypeBtn.BackgroundColor3 = COLORS.CUSTOM_BG
        TypeBtn.TextColor3 = COLORS.CUSTOM_TEXT
        SetStatus("Auto-Type: SEDIKIT LEBIH CEPAT", COLORS.CUSTOM_TEXT)
    else
        TypeBtn.Text = "RND"
        TypeBtn.BackgroundColor3 = COLORS.SLEEP_BG
        TypeBtn.TextColor3 = COLORS.SLEEP_TEXT
        SetStatus("Auto-Type: ADAPTIF RONDE (1-10 SLW, 11-40 NRM, 41+ FST)", COLORS.SLEEP_TEXT)
    end
end

-- Auto-Seat = HANDS-FREE: otomatis cari kursi, duduk, DAN main sendiri (Auto-Detect + Auto-Type Adaptif Ronde ikut menyala)
local function ApplySeatState(enabled)
    AutoSeatEnabled = enabled
    if enabled then
        SeatBtn.BackgroundColor3 = COLORS.SEAT_BG
        SeatBtn.TextColor3 = COLORS.SEAT_TEXT
        if not AutoDetectEnabled then
            ApplyAutoDetectState(true)
        end
        if AutoTypeMode == 0 then
            ApplyAutoTypeMode(4)
        end
        SetStatus("Auto-Seat: AKTIF • cari kursi & main sendiri", COLORS.SEAT_TEXT)
    else
        SeatBtn.BackgroundColor3 = COLORS.BG_SURFACE
        SeatBtn.TextColor3 = COLORS.TEXT_MUTED
        SetStatus("Auto-Seat: NONAKTIF", COLORS.TEXT_MUTED)
    end
end

-- // 8B. MODE TIDUR (ZZZ): TINGGAL TIDUR, AKUN TETAP MAIN, CARI MEJA OTOMATIS, HEMAT BATERAI, AUTO REJOIN //
local StartSleepWatchdog
do
local SleepSaved = nil
local SleepRejoining = false

local function SleepFlagWrite(value)
    if typeof(writefile) == "function" then
        pcall(writefile, CONFIG.SLEEP_FLAG_FILE, value)
    end
end

local function FormatDuration(sec)
    sec = math.max(0, math.floor(sec))
    return string.format("%02d:%02d:%02d", math.floor(sec / 3600), math.floor((sec % 3600) / 60), sec % 60)
end

local function ApplyPowerSaver(on)
    if on then
        SleepSaved = SleepSaved or {}
        if RunService then
            pcall(function()
                RunService:Set3dRenderingEnabled(false)
            end)
        end
        if typeof(setfpscap) == "function" then
            pcall(setfpscap, CONFIG.SLEEP_FPS_CAP)
        end
        pcall(function()
            local rendering = settings().Rendering
            if SleepSaved.quality == nil then
                SleepSaved.quality = rendering.QualityLevel
            end
            rendering.QualityLevel = Enum.QualityLevel.Level01
        end)
        pcall(function()
            local ugs = UserSettings():GetService("UserGameSettings")
            if SleepSaved.volume == nil then
                SleepSaved.volume = ugs.MasterVolume
            end
            ugs.MasterVolume = 0
        end)
    else
        if RunService then
            pcall(function()
                RunService:Set3dRenderingEnabled(true)
            end)
        end
        if typeof(setfpscap) == "function" then
            pcall(setfpscap, CONFIG.SLEEP_FPS_RESTORE)
        end
        if SleepSaved then
            pcall(function()
                if SleepSaved.quality ~= nil then
                    settings().Rendering.QualityLevel = SleepSaved.quality
                end
            end)
            pcall(function()
                if SleepSaved.volume ~= nil then
                    UserSettings():GetService("UserGameSettings").MasterVolume = SleepSaved.volume
                end
            end)
        end
        SleepSaved = nil
    end
end

local function RefreshSleepOverlay()
    if not SleepModeEnabled or IsDestroyed then return end
    local localPlayer = Players.LocalPlayer
    local playerGui = localPlayer and localPlayer:FindFirstChild("PlayerGui")
    local effIdx, curRound = GetEffectiveSpeedIndex(playerGui)
    local effSpeed = CONFIG.TYPE_SPEEDS[effIdx] or CONFIG.TYPE_SPEEDS[2]
    local speedTag = (AutoTypeMode == 4)
        and ("Ronde " .. tostring(curRound) .. " -> " .. effSpeed.name)
        or (effSpeed.name .. " (Ronde " .. tostring(curRound) .. ")")
    local sntPct = math.floor((CONFIG.SLEEP_CASUAL_CHANCE or 0.65) * 100 + 0.5)
    local ratioTag = ProEngine.IsStealthActive()
        and "STEALTH SNT"
        or (TableThreat.IsProMatch
            and ("TRYHARD vs Lv." .. tostring(TableThreat.MaxLevel))
            or ("Auto " .. tostring(sntPct) .. "/" .. tostring(100 - sntPct)))
    local lockInfo = (#Attrition.LockedSuffix > 0)
        and ("  |  Kunci -" .. string.upper(Attrition.LockedSuffix))
        or ""
    local srvPlrs = #Players:GetPlayers()
    local openTblTxt = (ProEngine.Hop.LastOpenTableCount < 90)
        and tostring(ProEngine.Hop.LastOpenTableCount)
        or "?"
    SleepInfoLabel.Text = "MODE TIDUR AKTIF\n"
        .. "Durasi " .. FormatDuration(os.clock() - SleepStats.StartTime)
        .. "  |  Match " .. tostring(SleepStats.Matches)
        .. "  |  Kata " .. tostring(SleepStats.Words) .. "\n"
        .. "Rekor: " .. ProEngine.Stats.GetWinrateText()
        .. "  |  Streak " .. tostring(SleepStats.Streak) .. " (Best " .. tostring(SleepStats.BestStreak) .. ")\n"
        .. "Prefix Maut: " .. ProEngine.Stats.GetTopDeadPrefixes(3)
        .. "  |  Server: " .. tostring(srvPlrs) .. "p (Meja: " .. openTblTxt .. ")\n"
        .. "Mode: " .. DictMode .. " (" .. ratioTag .. ")  |  Ketik: " .. speedTag .. lockInfo .. "\n"
        .. tostring(StatusLabel.Text) .. "\n\n"
        .. "(Ketuk tombol ZZZ di HUD atas untuk keluar Mode Tidur)"
end

local function SetSleepMode(enabled)
    if IsDestroyed or enabled == SleepModeEnabled then return end
    SleepModeEnabled = enabled
    if enabled then
        SleepStats.StartTime = os.clock()
        SleepStats.LastMatchAt = os.clock()
        SleepStats.Matches = 0
        SleepStats.Words = 0
        SleepStats.SntTurns = 0
        SleepStats.BrtTurns = 0
        SleepBtn.BackgroundColor3 = COLORS.SLEEP_BG
        SleepBtn.TextColor3 = COLORS.SLEEP_TEXT
        ApplySeatState(true)
        if not AutoDetectEnabled then
            ApplyAutoDetectState(true)
        end
        -- Di Mode Tidur, aktifkan kecepatan adaptif ronde (1-10 SLW, 11-40 NRM, 41+ FST)
        ApplyAutoTypeMode(4)
        -- Acak mode awal 65% Santai : 35% Brutal
        RollSleepDictMode(true)
        SleepOverlay.Visible = true
        ApplyPowerSaver(true)
        SleepFlagWrite(tostring(os.time()))
        SetStatus("Tidur: AKTIF • 65/35 SNT/BRT & adaptif ronde", COLORS.SLEEP_TEXT)
        RefreshSleepOverlay()
    else
        SleepOverlay.Visible = false
        ApplyPowerSaver(false)
        SleepFlagWrite("0")
        SleepBtn.BackgroundColor3 = COLORS.BG_SURFACE
        SleepBtn.TextColor3 = COLORS.TEXT_MUTED
        SetStatus("Tidur: NONAKTIF • layar & grafis dipulihkan", COLORS.TEXT_MUTED)
    end
    if ProEngine.UI and ProEngine.UI.RefreshBubble then
        ProEngine.UI.RefreshBubble()
    end
end

SleepRestore = function(isReload)
    if SleepModeEnabled then
        SleepModeEnabled = false
        pcall(ApplyPowerSaver, false)
        if not isReload then
            SleepFlagWrite("0")
        end
    end
end

local function QueueReexecute()
    local qFn = (typeof(queue_on_teleport) == "function" and queue_on_teleport)
        or (typeof(queueonteleport) == "function" and queueonteleport)
        or (typeof(syn) == "table" and typeof(syn.queue_on_teleport) == "function" and syn.queue_on_teleport)
        or nil
    if not qFn then return false end

    local url = (typeof(CONFIG.SCRIPT_URL) == "string") and (string.match(CONFIG.SCRIPT_URL, "^%s*(.-)%s*$") or "") or ""
    if #url > 8 then
        local safeUrl = string.gsub(url, '"', '\\"')
        local payload = 'if not game:IsLoaded() then pcall(function() game.Loaded:Wait() end) end; '
            .. 'task.wait(1.5); loadstring(game:HttpGet("' .. safeUrl .. '"))()'
        local ok = pcall(qFn, payload)
        return ok
    end

    -- Cadangan lokal jika user menyimpan script di workspace Delta (atau memakai folder autoexec)
    if typeof(isfile) == "function" then
        for _, fname in ipairs({ "script.lua", "SambungKataKiller.lua", "sambungkata.lua" }) do
            local okEx, exists = pcall(isfile, fname)
            if okEx and exists then
                local payload = 'if not game:IsLoaded() then pcall(function() game.Loaded:Wait() end) end; '
                    .. 'task.wait(1.5); if isfile("' .. fname .. '") then loadstring(readfile("' .. fname .. '"))() end'
                local ok = pcall(qFn, payload)
                return ok
            end
        end
    end
    return false
end

local function SleepRejoin(reason)
    if IsDestroyed or SleepRejoining or not SleepModeEnabled or not CONFIG.SLEEP_REJOIN or not TeleportService then
        return
    end
    SleepRejoining = true
    SetStatus("Tidur: terputus (" .. reason .. ") • rejoin...", COLORS.CUSTOM_TEXT)
    SleepFlagWrite(tostring(os.time()))
    QueueReexecute()
    task.wait(CONFIG.SLEEP_REJOIN_DELAY)
    for attempt = 1, 6 do
        pcall(function()
            if game.JobId ~= "" and attempt <= 2 then
                TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, Players.LocalPlayer)
            else
                TeleportService:Teleport(game.PlaceId, Players.LocalPlayer)
            end
        end)
        task.wait(12) -- jika teleport berhasil, script ini otomatis hilang & dijalankan ulang di server baru
    end
    SleepRejoining = false
end

local function FindCrowdedServerCandidate(curPlayers)
    if not ProEngine.HttpService then return nil end
    local candidates = {}
    local failedIds = ProEngine.Hop.FailedServerIds or {}
    local cursor = ""
    for _ = 1, 3 do
        local url = "https://games.roblox.com/v1/games/" .. tostring(game.PlaceId)
            .. "/servers/Public?sortOrder=Desc&limit=100"
        if cursor ~= "" then
            url = url .. "&cursor=" .. ProEngine.HttpService:UrlEncode(cursor)
        end
        local okReq, body = pcall(function()
            return game:HttpGet(url)
        end)
        if not okReq or typeof(body) ~= "string" or #body < 10 then
            break
        end
        local okDec, decoded = pcall(function()
            return ProEngine.HttpService:JSONDecode(body)
        end)
        if not okDec or typeof(decoded) ~= "table" or typeof(decoded.data) ~= "table" then
            break
        end
        for _, srv in ipairs(decoded.data) do
            local id = srv.id
            local playing = tonumber(srv.playing) or 0
            local maxP = tonumber(srv.maxPlayers) or 0
            if typeof(id) == "string" and #id > 0 and id ~= game.JobId and not failedIds[id]
                and maxP >= 4 and playing >= 4 and playing <= (maxP - 1) then
                -- Skor: prioritaskan SERVER PALING RAMAI yang masih punya ruang aman (>= 2 slot kosong) agar tidak gagal penuh
                local freeSlots = maxP - playing
                local score = playing * 25
                if freeSlots >= 2 then
                    score += 180
                end
                if playing >= (CONFIG.SMART_HOP_TARGET_MIN_PLAYERS or 12) then
                    score += 220
                end
                if playing > curPlayers then
                    score += 100
                end
                table.insert(candidates, { id = id, playing = playing, maxP = maxP, score = score })
            end
        end
        cursor = (typeof(decoded.nextPageCursor) == "string") and decoded.nextPageCursor or ""
        if cursor == "" or #candidates >= 10 then
            break
        end
    end

    if #candidates == 0 then
        return nil
    end
    table.sort(candidates, function(a, b)
        if a.score ~= b.score then return a.score > b.score end
        return a.playing > b.playing
    end)
    local topN = math.min(#candidates, 2)
    return candidates[math.random(1, topN)]
end

local function SleepHopServer(reasonText, bypassCooldown)
    if SleepRejoining or not TeleportService then return end
    if not bypassCooldown and (os.clock() - (ProEngine.Hop.LastHopAttemptAt or 0)) < 25 then return end
    SleepRejoining = true
    ProEngine.Hop.LastHopAttemptAt = os.clock()
    local reason = reasonText or "sepi"
    ProEngine.Hop.LastReason = reason
    local curPlayers = #Players:GetPlayers()
    SetStatus("Server (" .. reason .. ") • cari server paling ramai...", COLORS.CUSTOM_TEXT)
    SleepStats.LastMatchAt = os.clock()
    if SleepModeEnabled then
        SleepFlagWrite(tostring(os.time()))
    end
    QueueReexecute()

    local best = FindCrowdedServerCandidate(curPlayers)
    if best then
        ProEngine.Hop.LastTargetServerId = best.id
        SetStatus("Server ramai ketemu (" .. tostring(best.playing) .. "/" .. tostring(best.maxP) .. ") • pindah...", COLORS.ACCENT_TEXT)
        local okTp = pcall(function()
            TeleportService:TeleportToPlaceInstance(game.PlaceId, best.id, Players.LocalPlayer)
        end)
        if not okTp then
            ProEngine.Hop.FailedServerIds[best.id] = true
            local lp = Players.LocalPlayer
            local pg = lp and lp:FindFirstChild("PlayerGui")
            local okPanel, joinedPanel = false, false
            if pg and typeof(ProEngine.Hop.TryJoinViaServerPanel) == "function" then
                okPanel, joinedPanel = pcall(ProEngine.Hop.TryJoinViaServerPanel, pg)
            end
            if not (okPanel and joinedPanel) then
                pcall(function()
                    TeleportService:Teleport(game.PlaceId, Players.LocalPlayer)
                end)
            end
        end
    else
        ProEngine.Hop.LastTargetServerId = ""
        -- Cadangan Layer 2B: gunakan panel "SERVER BETA" bawaan game jika API Roblox sedang limit/429
        local lp = Players.LocalPlayer
        local pg = lp and lp:FindFirstChild("PlayerGui")
        local okPanel, joinedPanel = false, false
        if pg and typeof(ProEngine.Hop.TryJoinViaServerPanel) == "function" then
            okPanel, joinedPanel = pcall(ProEngine.Hop.TryJoinViaServerPanel, pg)
        end
        if not (okPanel and joinedPanel) then
            SetStatus("Server: fallback teleport publik...", COLORS.CUSTOM_TEXT)
            pcall(function()
                TeleportService:Teleport(game.PlaceId, Players.LocalPlayer)
            end)
        end
    end
    task.wait(22)
    SleepRejoining = false
end

if ProEngine.SettingsUI and ProEngine.SettingsUI.HopBtn then
    TrackConnection(ProEngine.SettingsUI.HopBtn.MouseButton1Click:Connect(function()
        task.spawn(SleepHopServer, "manual")
    end))
end

StartSleepWatchdog = function()
    -- 1. Auto-rejoin jika koneksi putus / kena kick saat mode tidur aktif
    if GuiService then
        pcall(function()
            TrackConnection(GuiService.ErrorMessageChanged:Connect(function(message)
                if typeof(message) == "string" and #message > 0 then
                    task.spawn(SleepRejoin, "error")
                end
            end))
        end)
    end
    task.spawn(function()
        pcall(function()
            local promptGui = CoreGui:WaitForChild("RobloxPromptGui", 10)
            local overlay = promptGui and promptGui:WaitForChild("promptOverlay", 10)
            if overlay then
                TrackConnection(overlay.ChildAdded:Connect(function(child)
                    if child.Name == "ErrorPrompt" then
                        task.spawn(SleepRejoin, "disconnect")
                    end
                end))
            end
        end)
    end)

    -- 1B. Jika target server tiba-tiba penuh / TeleportInitFailed -> tandai gagal & langsung coba server ramai berikutnya!
    if TeleportService then
        pcall(function()
            TrackConnection(TeleportService.TeleportInitFailed:Connect(function(plr)
                if plr ~= Players.LocalPlayer then return end
                if ProEngine.Hop.LastTargetServerId ~= "" then
                    ProEngine.Hop.FailedServerIds[ProEngine.Hop.LastTargetServerId] = true
                    ProEngine.Hop.LastTargetServerId = ""
                end
                if SleepModeEnabled or AutoSeatEnabled then
                    SetStatus("Server tujuan penuh • cari server ramai lain...", COLORS.CUSTOM_TEXT)
                    task.delay(3, function()
                        if IsDestroyed then return end
                        SleepRejoining = false
                        SleepHopServer("retry server penuh", true)
                    end)
                end
            end))
        end)
    end

    -- 2. Lanjutkan mode tidur otomatis jika baru saja rejoin / pindah server:
    --    Urutan wajib: tunggu game & kamus siap -> OTOMATIS KLIK TOMBOL "PLAY" di layar awal -> tunggu masuk lobi -> aktifkan ZZZ!
    task.spawn(function()
        if typeof(isfile) ~= "function" or typeof(readfile) ~= "function" then return end
        local okFlag, content = pcall(function()
            if isfile(CONFIG.SLEEP_FLAG_FILE) then
                return readfile(CONFIG.SLEEP_FLAG_FILE)
            end
            return nil
        end)
        local stamp = okFlag and tonumber(content) or nil
        if stamp and stamp > 0 and (os.time() - stamp) <= CONFIG.SLEEP_RESUME_WINDOW then
            ProEngine.Hop.PendingAutoResume = true
            SetStatus("Auto-Resume: masuk server baru • cari tombol PLAY...", COLORS.SLEEP_TEXT)

            -- Tunggu kamus siap (dengan cache lokal < 0.5 dtk)
            for _ = 1, 90 do
                if IsDestroyed then return end
                if IsDictionaryLoaded then break end
                task.wait(0.5)
            end

            -- Fase 1: Pindai & klik tombol PLAY di layar awal SEBELUM mengaktifkan overlay gelap ZZZ
            local lp = Players.LocalPlayer
            local pg = lp and lp:WaitForChild("PlayerGui", 15)
            local clickedPlayAt = 0
            local playAttempts = 0
            local scanStart = os.clock()
            while not IsDestroyed and (os.clock() - scanStart) < 18 do
                local foundAndClicked = false
                if pg and typeof(ProEngine.Hop.ClickPlayButton) == "function" then
                    local okClick, res = pcall(ProEngine.Hop.ClickPlayButton, pg)
                    if okClick and res then
                        foundAndClicked = true
                        playAttempts += 1
                        clickedPlayAt = os.clock()
                        SetStatus("Auto-Resume: klik tombol PLAY (" .. tostring(playAttempts) .. ")...", COLORS.ACCENT_TEXT)
                    end
                end
                if foundAndClicked then
                    task.wait(1.6)
                    if playAttempts >= 5 then
                        break
                    end
                else
                    local ch = lp and lp.Character
                    local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
                    if (clickedPlayAt > 0 and (os.clock() - clickedPlayAt) >= 1.5)
                        or ((os.clock() - scanStart) >= 4.5 and hrp ~= nil) then
                        break
                    end
                    task.wait(0.6)
                end
            end

            -- Tunggu sebentar agar karakter & lobi benar-benar siap setelah klik PLAY
            local charWaitStart = os.clock()
            while not IsDestroyed and (os.clock() - charWaitStart) < 6 do
                local ch = lp and lp.Character
                if ch and ch:FindFirstChild("HumanoidRootPart") then
                    break
                end
                task.wait(0.4)
            end

            ProEngine.Hop.PendingAutoResume = false
            if not IsDestroyed and not SleepModeEnabled then
                task.wait(1.0)
                SetSleepMode(true)
            end
        end
    end)

    -- 3. Detak mode tidur & Smart Crowded Server Hop (Layer 2):
    --    Tetap diam jika server ramai & terus dapat match; langsung pindah ke server paling ramai jika sepi / buntu (misal subuh)!
    task.spawn(function()
        local tick = 0
        while not IsDestroyed do
            task.wait(1)
            tick += 1
            if ProEngine.SettingsUI and ProEngine.SettingsUI.Open and tick % 3 == 0 then
                pcall(ProEngine.SettingsUI.Refresh)
            end
            if SleepModeEnabled then
                if tick % 2 == 0 then
                    RefreshSleepOverlay()
                end
                if tick % 30 == 0 then
                    SleepFlagWrite(tostring(os.time()))
                end
                if not AutoSeatEnabled then
                    ApplySeatState(true)
                end
                if AutoTypeMode == 0 then
                    ApplyAutoTypeMode(4)
                end
                if not AutoDetectEnabled then
                    ApplyAutoDetectState(true)
                end
                if CONFIG.SLEEP_HOP_AFTER > 0 and not SleepRejoining
                    and (os.clock() - SleepStats.LastMatchAt) > CONFIG.SLEEP_HOP_AFTER then
                    task.spawn(SleepHopServer, "lama tanpa match")
                end
            end

            -- Smart Crowded Server Hop (Layer 2): cek saat TIDAK dalam match aktif & tidak baru saja selesai match
            if CONFIG.SMART_HOP_ENABLED and (SleepModeEnabled or AutoSeatEnabled)
                and not SleepRejoining and not IsAutoTyping and not ProEngine.Hop.PendingAutoResume then
                local lp = Players.LocalPlayer
                local pg = lp and lp:FindFirstChild("PlayerGui")
                local ch = lp and lp.Character
                local hum = ch and ch:FindFirstChildOfClass("Humanoid")
                local seatedNow = hum and (hum.Sit or hum.SeatPart ~= nil) or false
                local activeLock = (ProEngine.Hop.IsMatchLocked and ProEngine.Hop.IsMatchLocked(pg, seatedNow, hum and hum.SeatPart or nil, false)) or false
                local now = os.clock()
                local recentlyHadMatch = ((now - (SleepStats.LastMatchAt or 0)) <= 45)
                if activeLock or recentlyHadMatch then
                    -- Sedang bertanding ATAU baru saja dapat match (server lancar) -> JANGAN pindah!
                    ProEngine.Hop.LowPopSince = 0
                    ProEngine.Hop.FewTablesSince = 0
                else
                    -- Tidak sedang match & > 45 dtk tanpa match (termasuk jika duduk sendirian menunggu di server sepi!)
                    local curPlrs = #Players:GetPlayers()
                    if curPlrs <= (CONFIG.SMART_HOP_MIN_PLAYERS or 8) then
                        if ProEngine.Hop.LowPopSince == 0 then
                            ProEngine.Hop.LowPopSince = now
                        elseif (now - ProEngine.Hop.LowPopSince) >= (CONFIG.SMART_HOP_LOW_POP_GRACE or 45) then
                            ProEngine.Hop.LowPopSince = 0
                            task.spawn(SleepHopServer, "sepi " .. tostring(curPlrs) .. " org")
                        end
                    else
                        ProEngine.Hop.LowPopSince = 0
                    end

                    if ProEngine.Hop.LastOpenTableCount <= (CONFIG.SMART_HOP_FEW_TABLES or 1) then
                        if ProEngine.Hop.FewTablesSince == 0 then
                            ProEngine.Hop.FewTablesSince = now
                        elseif (now - ProEngine.Hop.FewTablesSince) >= (CONFIG.SMART_HOP_FEW_TABLES_GRACE or 90) then
                            ProEngine.Hop.FewTablesSince = 0
                            task.spawn(SleepHopServer, "meja minim (" .. tostring(ProEngine.Hop.LastOpenTableCount) .. ")")
                        end
                    else
                        ProEngine.Hop.FewTablesSince = 0
                    end
                end
            end
        end
    end)
end

TrackConnection(SleepBtn.MouseButton1Click:Connect(function()
    SetSleepMode(not SleepModeEnabled)
end))
end -- // END MODE TIDUR SCOPE (hemat register lokal Luau) //

-- Toggle Auto-Seat (otomatis cari kursi, duduk, dan main sendiri sehingga HP bisa ditinggal)
TrackConnection(SeatBtn.MouseButton1Click:Connect(function()
    ApplySeatState(not AutoSeatEnabled)
end))

-- Toggle Mode Kamus: SNT (Santai / Harian & Lucu) <-> BRT (Brutal / Akhiran Sulit)
TrackConnection(ModeBtn.MouseButton1Click:Connect(function()
    ApplyDictMode(DictMode == "SNT" and "BRT" or "SNT", true)
end))

-- Toggle Auto-Detect Soal (1-4 huruf awalan)
TrackConnection(AutoBtn.MouseButton1Click:Connect(function()
    ApplyAutoDetectState(not AutoDetectEnabled)
end))

-- Toggle Auto-Type & 4 Mode Kecepatan: OFF -> RND (Adaptif Ronde) -> SLW (Pelan) -> NRM (Normal) -> FST (Cepat) -> OFF
TrackConnection(TypeBtn.MouseButton1Click:Connect(function()
    local nextMap = { [0] = 4, [4] = 1, [1] = 2, [2] = 3, [3] = 0 }
    ApplyAutoTypeMode(nextMap[AutoTypeMode] or 0)
end))

-- Reset otomatis antar match: HANYA hapus MatchUsedWords (kata yang dipakai di match itu),
-- sedangkan UsedWords (riwayat lintas match untuk Achievement/Index) TETAP UTUH!
ResetMatchWords = function(reasonText)
    table.clear(MatchUsedWords)
    MatchUsedCount = 0
    CurrentMatchRound = 1
    PromptTurnCount = 0
    Attrition.LockedSuffix = ""
    Attrition.HitCount = 0
    table.clear(OpponentProfile.FavoriteEndings)
    table.clear(OpponentProfile.HoardedPrefixes)
    if ProEngine.Weakness and ProEngine.Weakness.Reset then
        ProEngine.Weakness.Reset()
    end
    if ProEngine.Team2v2 and ProEngine.Team2v2.Reset then
        ProEngine.Team2v2.Reset()
    end
    PrecomputeCache.Prefix1 = ""
    PrecomputeCache.Prefix2 = ""
    TableThreat.MaxLevel = 0
    TableThreat.ProName = ""
    TableThreat.IsProMatch = false
    TurnTimerState.Seconds = nil
    TurnTimerState.IsPanic = false
    table.clear(ProEngine.PromptLens)
    ProEngine.Is3LetterMode = false
    if ProEngine.Attack.Mode == "AUTO" then
        ProEngine.Attack.LockedSuffix = ""
        if ProEngine.Attack.RefreshUI then
            ProEngine.Attack.RefreshUI()
        end
    end
    RestorePrefixCounts()
    LastDetectedPrompt = ""
    LastAutoTypedPrompt = ""
    LastTypedLength = 0
    TargetBoxHasPrefix = nil
    AutoRetryCount = 0
    UpdateCounterBar(SearchBox.Text)
    SetStatus(reasonText or "Match selesai • Riwayat kata tetap disimpan (RST untuk reset)", COLORS.ACCENT)
    UpdateSuggestions(SearchBox.Text)
end

-- Reset MANUAL penuh lewat tombol RST: hapus riwayat lintas match (UsedWords) + match saat ini (MatchUsedWords)
ResetUsedWords = function(reasonText)
    table.clear(UsedWords)
    table.clear(MatchUsedWords)
    MatchUsedCount = 0
    UsedCount = 0
    SaveUsedHistoryToDisk()
    CurrentMatchRound = 1
    PromptTurnCount = 0
    Attrition.LockedSuffix = ""
    Attrition.HitCount = 0
    table.clear(OpponentProfile.FavoriteEndings)
    table.clear(OpponentProfile.HoardedPrefixes)
    if ProEngine.Weakness and ProEngine.Weakness.Reset then
        ProEngine.Weakness.Reset()
    end
    if ProEngine.Team2v2 and ProEngine.Team2v2.Reset then
        ProEngine.Team2v2.Reset()
    end
    PrecomputeCache.Prefix1 = ""
    PrecomputeCache.Prefix2 = ""
    TableThreat.MaxLevel = 0
    TableThreat.ProName = ""
    TableThreat.IsProMatch = false
    TurnTimerState.Seconds = nil
    TurnTimerState.IsPanic = false
    table.clear(ProEngine.PromptLens)
    ProEngine.Is3LetterMode = false
    table.clear(ProEngine.Strikes)
    if ProEngine.Attack.Mode == "AUTO" then
        ProEngine.Attack.LockedSuffix = ""
        if ProEngine.Attack.RefreshUI then
            ProEngine.Attack.RefreshUI()
        end
    end
    RestorePrefixCounts()
    LastDetectedPrompt = ""
    LastAutoTypedPrompt = ""
    LastTypedLength = 0
    TargetBoxHasPrefix = nil
    AutoRetryCount = 0
    UpdateUsedCounter()
    UpdateCounterBar(SearchBox.Text)
    SetStatus(reasonText or "Riwayat kata terpakai direset manual!", COLORS.ACCENT)
    UpdateSuggestions(SearchBox.Text)
end

do
    local confirmResetUntil = 0
    TrackConnection(ResetBtn.MouseButton1Click:Connect(function()
        local now = os.clock()
        if now <= confirmResetUntil then
            confirmResetUntil = 0
            ResetUsedWords("Riwayat kata terpakai direset manual!")
            if ProEngine.SettingsUI and ProEngine.SettingsUI.Refresh then
                ProEngine.SettingsUI.Refresh()
            end
        else
            confirmResetUntil = now + 3.0
            ResetBtn.Text = "Yakin? Tap 1x"
            ResetBtn.BackgroundColor3 = COLORS.DANGER
            ResetBtn.TextColor3 = COLORS.TEXT_PRIMARY
            task.delay(3.1, function()
                if not IsDestroyed and os.clock() > confirmResetUntil then
                    UpdateUsedCounter()
                end
            end)
        end
    end))
end

-- Toggle Compact (2 kata mengambang) <-> Expanded (full 15 kata)
TrackConnection(ExpandBtn.MouseButton1Click:Connect(function()
    IsExpanded = not IsExpanded
    ExpandBtn.Text = IsExpanded and "-" or "+"
    ExpandedBody.Visible = IsExpanded
    if IsExpanded then
        UpdateSuggestions(SearchBox.Text)
    end
    if ProEngine.Attack.UpdateLayout then
        ProEngine.Attack.UpdateLayout(true)
    else
        local targetHeight = IsExpanded and CONFIG.EXPANDED_HEIGHT or CONFIG.COMPACT_HEIGHT
        TweenService:Create(MainFrame, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            Size = UDim2.new(0, CONFIG.WINDOW_WIDTH, 0, targetHeight),
        }):Play()
    end
end))

-- // 8B. SHORTCUT KEYBOARD PC (RShift = Minimize, F1 = Mode, F2 = AutoType, F3 = Serang, F4 = AutoDetect, 1/2 = QuickSlot) //
TrackConnection(UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if IsDestroyed or not CONFIG.PC_HOTKEYS then return end
    if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
    local kc = input.KeyCode

    -- RightShift selalu aktif untuk sembunyikan/tampilkan HUD (Floating Bubble)
    if kc == Enum.KeyCode.RightShift then
        if ProEngine.UI and ProEngine.UI.SetMinimized then
            ProEngine.UI.SetMinimized(not ProEngine.UI.Minimized)
        end
        return
    end

    -- Abaikan hotkey lain saat sedang mengetik di TextBox / Chat
    if gameProcessed or UserInputService:GetFocusedTextBox() ~= nil then
        return
    end

    if kc == Enum.KeyCode.F1 then
        ApplyDictMode(DictMode == "SNT" and "BRT" or "SNT", true)
    elseif kc == Enum.KeyCode.F2 then
        local nextMap = { [0] = 4, [4] = 1, [1] = 2, [2] = 3, [3] = 0 }
        ApplyAutoTypeMode(nextMap[AutoTypeMode] or 0)
    elseif kc == Enum.KeyCode.F3 then
        ProEngine.Attack.Enabled = not ProEngine.Attack.Enabled
        if ProEngine.Attack.Enabled and ProEngine.Attack.Mode ~= "AUTO" then
            ProEngine.Attack.LockedSuffix = ProEngine.Attack.Mode
        elseif not ProEngine.Attack.Enabled and ProEngine.Attack.Mode == "AUTO" then
            ProEngine.Attack.LockedSuffix = ""
        end
        if ProEngine.Actions.OnAttackChanged then
            ProEngine.Actions.OnAttackChanged(true)
        end
    elseif kc == Enum.KeyCode.F4 then
        ApplyAutoDetectState(not AutoDetectEnabled)
    elseif kc == Enum.KeyCode.One or kc == Enum.KeyCode.KeypadOne then
        if ProEngine.Actions.TriggerQuickSlot then
            ProEngine.Actions.TriggerQuickSlot(1)
        end
    elseif kc == Enum.KeyCode.Two or kc == Enum.KeyCode.KeypadTwo then
        if ProEngine.Actions.TriggerQuickSlot then
            ProEngine.Actions.TriggerQuickSlot(2)
        end
    end
end))

-- Cleanup Global (bebas memory leak)
local function Cleanup(isReload)
    if IsDestroyed then return end
    IsDestroyed = true
    TypingSessionId += 1
    IsAutoTyping = false

    if SleepRestore then
        pcall(SleepRestore, isReload == true)
    end

    for _, conn in ipairs(Connections) do
        if conn and conn.Connected then
            pcall(function()
                conn:Disconnect()
            end)
        end
    end
    table.clear(Connections)

    if ScreenGui and ScreenGui.Parent then
        ScreenGui:Destroy()
    end

    if _G.SambungKataKillerCleanup == Cleanup then
        _G.SambungKataKillerCleanup = nil
    end
end

_G.SambungKataKillerCleanup = Cleanup

TrackConnection(CloseBtn.MouseButton1Click:Connect(function()
    Cleanup()
end))

-- // 9. AUTO-DETECT OTOMATIS (1-4 HURUF: Starts with: & BillboardGui Kepala) //
IsInstanceVisible = function(inst, stopAt)
    local cur = inst
    while cur and cur ~= stopAt and cur ~= game do
        if cur:IsA("ScreenGui") or cur:IsA("BillboardGui") then
            if not cur.Enabled then
                return false
            end
        elseif cur:IsA("GuiObject") then
            if not cur.Visible then
                return false
            end
        end
        cur = cur.Parent
    end
    return true
end

local DetectPromptFromPlayerGui, DetectPromptFromHeadBillboard
do
local IGNORED_UI_TOKENS = {
    vip = true, wpm = true, fps = true, ping = true, afk = true,
    new = true, max = true, top = true, off = true, nrm = true,
    slw = true, rnd = true, zzz = true, ctr = true,
    fst = true, rst = true, auto = true, used = true, pro = true,
    snt = true, brt = true, fun = true, hrn = true, seat = true,
    lvl = true, exp = true, win = true, lose = true, rank = true,
    shop = true, play = true, mute = true, chat = true, menu = true,
}

-- Deteksi nomor ronde aktif dari UI game (mis: "Round 12", "Ronde: 15", "Turn 8", "Babak 22")
DetectRoundFromPlayerGui = function(playerGui)
    if not playerGui then return nil end
    for _, obj in ipairs(ProEngine.GetGuiDescendants(playerGui)) do
        if obj:IsA("TextLabel") and not obj:IsDescendantOf(ScreenGui) and IsInstanceVisible(obj, playerGui) then
            local raw = string.gsub(obj.Text or "", "<[^>]+>", "")
            local lowerText = string.lower(raw)
            local numStr = string.match(lowerText, "round%s*[:#%-]?%s*(%d+)")
                or string.match(lowerText, "ronde%s*[:#%-]?%s*(%d+)")
                or string.match(lowerText, "babak%s*[:#%-]?%s*(%d+)")
                or string.match(lowerText, "giliran%s*[:#%-]?%s*(%d+)")
                or string.match(lowerText, "turn%s*[:#%-]?%s*(%d+)")
                or string.match(lowerText, "kata%s+ke[%s%-:]*(%d+)")
            if not numStr then
                local nameLower = string.lower(obj.Name or "")
                if string.find(nameLower, "round", 1, true)
                    or string.find(nameLower, "ronde", 1, true)
                    or string.find(nameLower, "babak", 1, true)
                    or string.find(nameLower, "turn", 1, true) then
                    numStr = string.match(lowerText, "^%s*(%d+)")
                end
            end
            if numStr then
                local n = tonumber(numStr)
                if n and n >= 1 and n <= 999 then
                    return n
                end
            end
        end
    end
    return nil
end

-- Deteksi sisa timer giliran (detik) di PlayerGui untuk memicu Panic Boost saat waktu <= 3.8 detik
DetectTurnTimerFromPlayerGui = function(playerGui)
    if not playerGui then
        TurnTimerState.Seconds = nil
        TurnTimerState.IsPanic = false
        return nil
    end
    local now = os.clock()
    if (now - (TurnTimerState.LastScanAt or 0)) < 0.25 then
        return TurnTimerState.Seconds
    end
    TurnTimerState.LastScanAt = now

    local foundSec = nil
    for _, obj in ipairs(ProEngine.GetGuiDescendants(playerGui)) do
        if obj:IsA("TextLabel") and not obj:IsDescendantOf(ScreenGui) and IsInstanceVisible(obj, playerGui) then
            local raw = string.gsub(obj.Text or "", "<[^>]+>", "")
            local trimmed = string.lower((string.match(raw, "^%s*(.-)%s*$") or ""))
            if #trimmed > 0 and #trimmed <= 16 then
                local sec = nil
                local s1 = string.match(trimmed, "^(%d+%.?%d*)%s*s$") or string.match(trimmed, "^(%d+%.?%d*)%s*dtk$")
                if s1 then
                    sec = tonumber(s1)
                else
                    local s0 = string.match(trimmed, "^0:(%d%d)$") or string.match(trimmed, "^00:(%d%d)$")
                    if s0 then
                        sec = tonumber(s0)
                    else
                        local nLower = string.lower(obj.Name or "")
                        if string.find(nLower, "timer", 1, true)
                            or string.find(nLower, "time", 1, true)
                            or string.find(nLower, "countdown", 1, true)
                            or string.find(nLower, "waktu", 1, true)
                            or string.find(nLower, "detik", 1, true) then
                            sec = tonumber(string.match(trimmed, "^(%d+%.?%d*)$"))
                        end
                    end
                end
                if sec and sec > 0 and sec <= 25 then
                    if not foundSec or sec < foundSec then
                        foundSec = sec
                    end
                end
            end
        end
    end

    TurnTimerState.Seconds = foundSec
    TurnTimerState.IsPanic = (foundSec ~= nil and foundSec <= (CONFIG.PANIC_TIMER_THRESHOLD or 3.8))
    return foundSec
end

-- Nomor ronde aktif: utamakan pembacaan langsung UI game, fallback ke penghitung giliran/kata match ini
GetCurrentMatchRound = function(playerGui)
    local uiRound = DetectRoundFromPlayerGui(playerGui)
    if uiRound then
        CurrentMatchRound = uiRound
        return uiRound
    end
    local est = math.max(1, MatchUsedCount + 1, PromptTurnCount)
    CurrentMatchRound = est
    return est
end

local function ExtractShortPrefix(rawText, allowAllAlpha)
    if typeof(rawText) ~= "string" then
        return nil
    end
    local stripped = string.gsub(rawText, "<[^>]+>", "")
    local trimmed = string.match(stripped, "^%s*(.-)%s*$") or ""
    local lower = string.lower(trimmed)
    if #lower >= 1 and #lower <= 5 and string.match(lower, "^%a+$")
        and (allowAllAlpha or not IGNORED_UI_TOKENS[lower]) then
        return lower
    end
    return nil
end

DetectPromptFromPlayerGui = function(playerGui)
    for _, obj in ipairs(ProEngine.GetGuiDescendants(playerGui)) do
        if obj:IsA("TextLabel") and IsInstanceVisible(obj, playerGui) then
            local raw = string.gsub(obj.Text or "", "<[^>]+>", "")
            local lowerText = string.lower(raw)

            if string.find(lowerText, "starts with", 1, true)
                or string.find(lowerText, "awalan", 1, true)
                or string.find(lowerText, "dimulai", 1, true) then
                local inline = string.match(lowerText, "starts%s+with%s*:?%s*(%a+)")
                    or string.match(lowerText, "awalan%s*:?%s*(%a+)")
                    or string.match(lowerText, "dimulai%s*:?%s*(%a+)")
                if inline and #inline >= 1 and #inline <= 5 then
                    return inline
                end

                local originPos = obj.AbsolutePosition
                local containers = { obj.Parent, obj.Parent and obj.Parent.Parent }
                for _, container in ipairs(containers) do
                    if container and container ~= playerGui then
                        for _, sibling in ipairs(container:GetDescendants()) do
                            if sibling ~= obj and sibling:IsA("TextLabel") and IsInstanceVisible(sibling, playerGui) then
                                local dist = (sibling.AbsolutePosition - originPos).Magnitude
                                if dist <= 220 then
                                    -- Di samping label "Starts with:" / "Awalan:", izinkan semua 1-5 huruf termasuk ping/menu/auto/pro!
                                    local found = ExtractShortPrefix(sibling.Text, true)
                                    if found then
                                        return found
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    return nil
end

DetectPromptFromHeadBillboard = function(character)
    if not character then
        return nil
    end
    local head = character:FindFirstChild("Head")
    local searchRoots = {}
    if head then
        table.insert(searchRoots, head)
    end
    table.insert(searchRoots, character)

    for _, root in ipairs(searchRoots) do
        for _, obj in ipairs(root:GetDescendants()) do
            if obj:IsA("BillboardGui") and obj.Enabled then
                for _, child in ipairs(obj:GetDescendants()) do
                    if child:IsA("TextLabel") and child.Visible then
                        local found = ExtractShortPrefix(child.Text)
                        if found then
                            return found
                        end
                    end
                end
            end
        end
    end
    return nil
end
end -- // END PROMPT DETECT SCOPE //

-- // 9B. HANDS-FREE AUTO-TYPE ENGINE (TEXTBOX + ON-SCREEN KEYBOARD + AUTO-RETRY) //
local function FindGameTextBox()
    local focused = UserInputService:GetFocusedTextBox()
    if focused and focused ~= SearchBox and focused ~= SuffixBox
        and not focused:IsDescendantOf(ScreenGui) and focused.TextEditable then
        local fullName = string.lower(focused:GetFullName())
        if not string.find(fullName, "chat", 1, true) then
            return focused
        end
    end

    local localPlayer = Players.LocalPlayer
    local playerGui = localPlayer and localPlayer:FindFirstChild("PlayerGui")
    if not playerGui then
        return nil
    end

    -- Prioritaskan TextBox yang terlihat & aktif di PlayerGui (abaikan chat/search toko)
    local bestBox = nil
    local bestScore = -1

    for _, obj in ipairs(ProEngine.GetGuiDescendants(playerGui)) do
        if obj:IsA("TextBox") and obj ~= SearchBox and obj ~= SuffixBox
            and not obj:IsDescendantOf(ScreenGui)
            and obj.TextEditable and IsInstanceVisible(obj, playerGui) then
            local fullName = string.lower(obj:GetFullName())
            if not string.find(fullName, "chat", 1, true)
                and not string.find(fullName, "search", 1, true)
                and not string.find(fullName, "shop", 1, true)
                and not string.find(fullName, "store", 1, true) then
                -- Beri skor lebih tinggi untuk TextBox yang posisinya di bagian bawah/tengah layar
                local score = 10
                if string.find(fullName, "word", 1, true)
                    or string.find(fullName, "kata", 1, true)
                    or string.find(fullName, "answer", 1, true)
                    or string.find(fullName, "input", 1, true)
                    or string.find(fullName, "type", 1, true) then
                    score += 50
                end
                if obj.AbsoluteSize.X >= 80 then
                    score += 10
                end
                if score > bestScore then
                    bestScore = score
                    bestBox = obj
                end
            end
        end
    end

    return bestBox
end

-- Deteksi jika game memakai keyboard tombol A-Z di layar (khusus beberapa game HP)
local function FindOnScreenKeyboard(playerGui)
    if not playerGui then return nil end
    local letterButtons = {}
    local letterCount = 0
    local sampleLetterBtn = nil

    for _, obj in ipairs(ProEngine.GetGuiDescendants(playerGui)) do
        if obj:IsA("TextButton") and not obj:IsDescendantOf(ScreenGui) and IsInstanceVisible(obj, playerGui) then
            local txt = string.lower(string.match(obj.Text or "", "^%s*(.-)%s*$") or "")
            if #txt == 1 and string.match(txt, "^%a$") then
                if not letterButtons[txt] then
                    letterButtons[txt] = obj
                    letterCount += 1
                    if not sampleLetterBtn then
                        sampleLetterBtn = obj
                    end
                end
            end
        end
    end

    if letterCount < 18 then
        return nil
    end

    -- Cari container keyboard agar tombol Backspace & Submit yang ditemukan benar-benar bagian dari keyboard
    local kbContainer = sampleLetterBtn and sampleLetterBtn.Parent or playerGui
    for _ = 1, 3 do
        if not kbContainer or kbContainer == playerGui then break end
        if kbContainer:IsA("ScreenGui") then break end
        if kbContainer.Parent and kbContainer.Parent ~= playerGui then
            kbContainer = kbContainer.Parent
        else
            break
        end
    end

    local submitBtn = nil
    local submitScore = -1
    local backspaceBtn = nil
    local backspaceScore = -1

    local function ScanSpecialButtons(root)
        for _, obj in ipairs(root:GetDescendants()) do
            if (obj:IsA("TextButton") or obj:IsA("ImageButton"))
                and not obj:IsDescendantOf(ScreenGui)
                and IsInstanceVisible(obj, playerGui) then
                local txt = obj:IsA("TextButton")
                    and string.lower(string.match(obj.Text or "", "^%s*(.-)%s*$") or "")
                    or ""
                local nameLower = string.lower(obj.Name or "")

                -- Lewati tombol huruf A-Z tunggal
                if not (#txt == 1 and string.match(txt, "^%a$")) then
                    -- Deteksi tombol Backspace / Hapus
                    local bsScore = -1
                    if txt == "⌫" or txt == "←" or txt == "<-" or txt == "<" or txt == "«"
                        or txt == "del" or txt == "delete" or txt == "back" or txt == "backspace"
                        or txt == "hapus" or txt == "clear" or txt == "clr" or txt == "bs" or txt == "bksp" then
                        bsScore = 100
                    elseif string.find(nameLower, "backspace", 1, true)
                        or string.find(nameLower, "bksp", 1, true)
                        or string.find(nameLower, "delete", 1, true)
                        or string.find(nameLower, "erase", 1, true)
                        or string.find(nameLower, "hapus", 1, true)
                        or string.find(nameLower, "clear", 1, true) then
                        bsScore = 80
                    elseif string.find(nameLower, "del", 1, true)
                        or string.find(nameLower, "back", 1, true) then
                        bsScore = 60
                    end

                    if bsScore > backspaceScore then
                        backspaceScore = bsScore
                        backspaceBtn = obj
                    end

                    -- Deteksi tombol Submit / Enter / Kirim
                    local subScore = -1
                    if txt == "enter" or txt == "submit" or txt == "kirim" or txt == "send"
                        or txt == "ok" or txt == "✓" or txt == "✔" or txt == "↵" or txt == "⏎" then
                        subScore = 100
                    elseif string.find(nameLower, "submit", 1, true)
                        or string.find(nameLower, "enter", 1, true)
                        or string.find(nameLower, "kirim", 1, true)
                        or string.find(nameLower, "send", 1, true)
                        or string.find(nameLower, "confirm", 1, true) then
                        subScore = 80
                    end

                    if subScore > submitScore then
                        submitScore = subScore
                        submitBtn = obj
                    end
                end
            end
        end
    end

    ScanSpecialButtons(kbContainer)
    if (not backspaceBtn or not submitBtn) and kbContainer ~= playerGui then
        ScanSpecialButtons(playerGui)
    end

    return {
        letters = letterButtons,
        submit = submitBtn,
        backspace = backspaceBtn,
    }
end

local function SendMouseJitter(targetX, targetY)
    if not VirtualInputManager then return end
    pcall(function()
        local x, y = targetX, targetY
        if not x or not y then
            local cam = workspace and workspace.CurrentCamera
            local vp = cam and cam.ViewportSize or Vector2.new(800, 600)
            x = math.floor(vp.X * 0.5) + math.random(-24, 24)
            y = math.floor(vp.Y * 0.5) + math.random(-24, 24)
        end
        VirtualInputManager:SendMouseMoveEvent(x, y, game)
        VirtualInputManager:SendMouseMoveEvent(x + math.random(-3, 3), y + math.random(-3, 3), game)
    end)
end

local function ClickGuiButton(btn)
    if not btn or not btn.Parent then return end
    -- Kirim sinyal gerak pointer ke posisi tombol agar game mendeteksi input UserInputService nyata (anti-AFK)
    pcall(function()
        local pos = btn.AbsolutePosition
        local sz = btn.AbsoluteSize
        if pos and sz and sz.X > 0 and sz.Y > 0 then
            SendMouseJitter(math.floor(pos.X + sz.X * 0.5), math.floor(pos.Y + sz.Y * 0.5))
        end
    end)
    SafeFireSignal(btn.MouseButton1Down)
    SafeFireSignal(btn.MouseButton1Click)
    SafeFireSignal(btn.Activated)
    SafeFireSignal(btn.MouseButton1Up)
end

local function SendSingleKey(keyCode)
    if not VirtualInputManager then return end
    pcall(function()
        VirtualInputManager:SendKeyEvent(true, keyCode, false, game)
        task.wait(0.028)
        VirtualInputManager:SendKeyEvent(false, keyCode, false, game)
    end)
end

local function HasActiveGameInput(playerGui)
    if FindGameTextBox() ~= nil then
        return true
    end
    if FindOnScreenKeyboard(playerGui) ~= nil then
        return true
    end
    return false
end

local GenerateSurvivalGuess
-- Peta tombol QWERTY bertetangga & konfigurasi ritme jari manusia (di dalam scope AutoTypeWord agar hemat register)
do
local function FindNearbySubmitButton(targetBox, playerGui)
    if not targetBox or not playerGui then return nil end
    local boxPos = targetBox.AbsolutePosition
    local containers = { targetBox.Parent, targetBox.Parent and targetBox.Parent.Parent }

    for _, container in ipairs(containers) do
        if container and container ~= playerGui then
            for _, btn in ipairs(container:GetDescendants()) do
                if (btn:IsA("TextButton") or btn:IsA("ImageButton")) and IsInstanceVisible(btn, playerGui) then
                    local dist = (btn.AbsolutePosition - boxPos).Magnitude
                    if dist <= 320 then
                        local nameLower = string.lower(btn.Name)
                        local txtLower = btn:IsA("TextButton") and string.lower(btn.Text or "") or ""
                        if string.find(nameLower, "submit", 1, true)
                            or string.find(nameLower, "send", 1, true)
                            or string.find(nameLower, "enter", 1, true)
                            or string.find(nameLower, "kirim", 1, true)
                            or string.find(txtLower, "submit", 1, true)
                            or string.find(txtLower, "send", 1, true)
                            or string.find(txtLower, "enter", 1, true)
                            or string.find(txtLower, "kirim", 1, true)
                            or txtLower == "ok" or txtLower == "✓" or txtLower == "→" then
                            return btn
                        end
                    end
                end
            end
        end
    end
    return nil
end

local function GetCurrentBillboardExtraLength(character, cleanPrefix)
    if not character or #cleanPrefix == 0 then
        return 0
    end
    local head = character:FindFirstChild("Head")
    local root = head or character
    for _, obj in ipairs(root:GetDescendants()) do
        if obj:IsA("BillboardGui") and obj.Enabled then
            for _, child in ipairs(obj:GetDescendants()) do
                if child:IsA("TextLabel") and child.Visible then
                    local stripped = string.gsub(child.Text or "", "<[^>]+>", "")
                    local trimmed = string.lower(string.match(stripped, "^%s*(.-)%s*$") or "")
                    if #trimmed > #cleanPrefix
                        and string.match(trimmed, "^%a+$")
                        and string.sub(trimmed, 1, #cleanPrefix) == cleanPrefix then
                        return #trimmed - #cleanPrefix
                    end
                end
            end
        end
    end
    return 0
end

local TYPING_CFG = {
    Neighbors = {
        a = "sqw", b = "vgn", c = "xdf", d = "sfe", e = "wr",  f = "dgr",
        g = "fht", h = "gjy", i = "uo",  j = "hku", k = "jli", l = "ko",
        m = "nj",  n = "bmh", o = "ip",  p = "ol",  q = "wa",  r = "et",
        s = "adw", t = "ry",  u = "yi",  v = "cb",  w = "qe",  x = "zc",
        y = "tu",  z = "xs",
    },
    RareKeys = { x = true, z = true, q = true, v = true, f = true, w = true, y = true },
    FastKeys = { a = true, i = true, u = true, e = true, o = true, n = true, r = true, s = true, t = true, k = true },
}

local function PickRealisticTypo(ch)
    local neighbors = TYPING_CFG.Neighbors[ch]
    if not neighbors or #neighbors == 0 then
        return nil
    end
    local pick = math.random(1, #neighbors)
    return string.sub(neighbors, pick, pick)
end

-- Variasi ritme ketik per huruf seperti jari manusia asli
local function GetHumanCharDelay(ch, prevCh, speed)
    local base = speed.minDelay + math.random() * (speed.maxDelay - speed.minDelay)
    if prevCh and ch == prevCh then
        -- Huruf kembar (misal: kk, nn, tt) biasanya ditekan lebih cepat
        base *= 0.68
    elseif TYPING_CFG.RareKeys[ch] then
        -- Huruf jarang butuh waktu cari lebih lama
        base *= (1.18 + math.random() * 0.22)
    elseif TYPING_CFG.FastKeys[ch] then
        base *= (0.86 + math.random() * 0.18)
    end
    -- Sesekali ada jeda mikir sangat singkat di tengah kata agar tidak seperti robot
    if speed.hesitateChance and math.random() < speed.hesitateChance then
        base += 0.08 + math.random() * 0.1
    end
    return base
end

-- Generator tebakan darurat HANYA saat kamus KBBI benar-benar 0 hasil tersisa untuk awalan tersebut
GenerateSurvivalGuess = function(prefix)
    local clean = string.lower((string.gsub(prefix or "", "[^%a]", "")))
    if #clean == 0 then return nil end

    local special = Survival.SpecialHints[clean]
    if special then
        for _, cand in ipairs(special) do
            if #cand > #clean and not Survival.Tried[cand] and not MatchUsedWords[cand] and not RejectedWords[cand] then
                Survival.Tried[cand] = true
                return cand
            end
        end
    end

    local lastCh = string.sub(clean, #clean, #clean)
    local isVowelEnd = (lastCh == "a" or lastCh == "i" or lastCh == "u" or lastCh == "e" or lastCh == "o")
    local pool = isVowelEnd and Survival.AfterVowel or Survival.AfterConsonant

    for _, ext in ipairs(pool) do
        local cand = clean .. ext
        if #cand >= 3 and #cand > #clean and not Survival.Tried[cand] and not MatchUsedWords[cand] and not RejectedWords[cand] then
            Survival.Tried[cand] = true
            return cand
        end
    end

    return nil
end

local SubmitTypoCountdown = math.random(7, 10)

-- Buat rencana typo manusiawi lalu klik OK -> hapus -> ketik benar -> klik OK lagi (depan / tengah / akhir)
-- Contoh akhir: "bayi" -> ketik "bayii" -> OK -> hapus 1 huruf -> "bayi" -> OK!
local function BuildSubmitTypoPlan(cleanPrefix, continuation)
    local cLen = #continuation
    if cLen < 2 then return nil end

    -- Pilih posisi acak: 1 = depan, 2 = tengah (jika >=3 huruf), 3 = akhir (dobel huruf terakhir, mis. bayii)
    local mode = (cLen >= 3) and math.random(1, 3) or ((math.random(1, 2) == 1) and 1 or 3)
    local typoCont, eraseCount, retypeTail

    if mode == 3 then
        -- Typo akhir: dobel huruf terakhir (bayi -> bayii), hapus 1 huruf, langsung OK lagi!
        local lastCh = string.sub(continuation, cLen, cLen)
        typoCont = continuation .. lastCh
        eraseCount = 1
        retypeTail = ""
    elseif mode == 2 then
        -- Typo tengah: ganti 1 huruf tengah dengan tombol QWERTY sebelah, lalu hapus mundur & perbaiki
        local midIdx = math.random(2, cLen - 1)
        local origCh = string.sub(continuation, midIdx, midIdx)
        local wrongCh = PickRealisticTypo(origCh) or origCh
        typoCont = string.sub(continuation, 1, midIdx - 1) .. wrongCh .. string.sub(continuation, midIdx + 1)
        eraseCount = cLen - midIdx + 1
        retypeTail = string.sub(continuation, midIdx)
    else
        -- Typo depan: ganti huruf pertama lanjutan dengan tombol QWERTY sebelah, lalu hapus & ketik ulang
        local firstCh = string.sub(continuation, 1, 1)
        local wrongCh = PickRealisticTypo(firstCh) or firstCh
        typoCont = wrongCh .. string.sub(continuation, 2)
        eraseCount = cLen
        retypeTail = continuation
    end

    -- Pastikan hasil typo BUKAN kata KBBI valid (agar tidak malah diterima sebagai kata aneh!)
    local fullTypo = cleanPrefix .. typoCont
    if typoCont == continuation or WordSet[fullTypo] then
        local lastCh = string.sub(continuation, cLen, cLen)
        typoCont = continuation .. lastCh
        eraseCount = 1
        retypeTail = ""
        if WordSet[cleanPrefix .. typoCont] then
            return nil
        end
    end

    return {
        typoCont = typoCont,
        eraseCount = eraseCount,
        retypeTail = retypeTail,
    }
end

AutoTypeWord = function(word, expectedPrefix, withReactionDelay, isRetry, isSurvivalGuess)
    if IsDestroyed or AutoTypeMode == 0 or typeof(word) ~= "string" or #word == 0 then
        return
    end

    local cleanPrefix = string.lower((string.gsub(expectedPrefix or "", "[^%a]", "")))
    if #cleanPrefix > 0 and string.sub(word, 1, #cleanPrefix) ~= cleanPrefix then
        SetStatus("Dibatalkan: kata tidak cocok awalan " .. string.upper(cleanPrefix), COLORS.USED_TEXT)
        return
    end

    -- Potong huruf awalan (1-4 huruf) karena game Sambung Kata sudah menyediakan awalan tersebut
    local continuation = word
    if #cleanPrefix > 0 and string.sub(word, 1, #cleanPrefix) == cleanPrefix then
        continuation = string.sub(word, #cleanPrefix + 1)
    end
    if #continuation == 0 then
        return
    end

    TypingSessionId += 1
    local mySession = TypingSessionId
    local lpInit = Players.LocalPlayer
    local pgInit = lpInit and lpInit:FindFirstChild("PlayerGui")
    local speedIdx, activeRound = GetEffectiveSpeedIndex(pgInit)
    local isPanic = TurnTimerState.IsPanic or (isRetry and AutoRetryCount >= 2)
    local stealthActive = ProEngine.IsStealthActive() and not isPanic and not isSurvivalGuess
    if isPanic then
        speedIdx = 4 -- Panic Boost: ketik kilat tanpa typo agar anti-timeout!
    elseif isSurvivalGuess then
        -- Saat survival tebakan darurat, pakai kecepatan FST tanpa typo agar sempat mencoba beberapa kemungkinan
        speedIdx = 3
    elseif stealthActive then
        -- Stealth Anti-Report Shield: turunkan kecepatan 1 tingkat saat ada pemain mencurigai di chat meja
        speedIdx = math.max(1, speedIdx - 1)
    end
    local speed = CONFIG.TYPE_SPEEDS[speedIdx] or CONFIG.TYPE_SPEEDS[2]
    local speedBadge = isSurvivalGuess
        and "TBK"
        or (isPanic and "PNC" or (stealthActive and (speed.name .. "•STL") or ((AutoTypeMode == 4) and (speed.name .. "•R" .. tostring(activeRound)) or speed.name)))

    -- Tentukan apakah kata ini memakai typo manusiawi:
    -- Hanya aktif di Mode Santai (SNT) pada Ronde 1-19 (dan tidak melawan Lv 20+ / tidak Panic / bukan retry).
    -- Di atas Ronde 19 atau melawan Lv 20+, SEMUA typo dimatikan total agar 100% akurat & cepat!
    local typoIndex = -1
    local submitTypoPlan = nil
    local disableTypo = isRetry or isSurvivalGuess or isPanic
        or TableThreat.IsProMatch
        or (TableThreat.MaxLevel >= 20)
        or (activeRound >= 20)

    if not disableTypo and (DictMode == "SNT" or (stealthActive and CONFIG.STEALTH_AUTO_CASUAL)) and #continuation >= 2
        and (not TurnTimerState.Seconds or TurnTimerState.Seconds > 5.0) then
        SubmitTypoCountdown -= 1
        if SubmitTypoCountdown <= 0 then
            SubmitTypoCountdown = math.random(7, 10)
            submitTypoPlan = BuildSubmitTypoPlan(cleanPrefix, continuation)
        end
    end

    if not disableTypo and not submitTypoPlan and #continuation >= 4
        and speed.typoChance and math.random() < speed.typoChance then
        typoIndex = math.random(2, #continuation - 1)
    end

    task.spawn(function()
        local okExec = pcall(function()
            local localPlayer = Players.LocalPlayer
            local playerGui = localPlayer:FindFirstChild("PlayerGui")

            if withReactionDelay then
                -- Jeda reaksi manusiawi menyesuaikan mode kecepatan (PNC kilat, FST sigap, NRM sedang, SLW santai)
                local lengthFactor = math.min(#word, 10) * 0.025
                local reactTime
                if isPanic or speedIdx == 4 then
                    reactTime = 0.04
                elseif speedIdx == 1 then
                    reactTime = 0.70 + math.random() * 0.48 + lengthFactor
                elseif speedIdx == 2 then
                    reactTime = 0.50 + math.random() * 0.42 + lengthFactor
                else
                    reactTime = 0.22 + math.random() * 0.18
                end
                if stealthActive then
                    reactTime += 0.25 + math.random() * 0.20
                end
                -- Humanisasi v2: jeda mikir proporsional berdasarkan kelangkaan awalan (aman: mati saat Panic/Pro/Timer mepet)
                if CONFIG.HUMAN_DIFFICULTY_DELAY and not isPanic and speedIdx ~= 4
                    and not TableThreat.IsProMatch and #cleanPrefix > 0
                    and (not TurnTimerState.Seconds or TurnTimerState.Seconds > 5.5) then
                    local prefRem = (#cleanPrefix >= 2)
                        and (Prefix2Remaining[string.sub(cleanPrefix, 1, 2)] or 0)
                        or (Prefix1Remaining[cleanPrefix] or 0)
                    if prefRem <= 15 then
                        reactTime += 0.55 + math.random() * 0.60
                    elseif prefRem <= 60 then
                        reactTime += 0.25 + math.random() * 0.30
                    elseif #cleanPrefix >= 3 then
                        reactTime += 0.30 + math.random() * 0.35
                    end
                end
                if TurnTimerState.Seconds and TurnTimerState.Seconds > 0 then
                    local safeMaxReact = math.max(0.08, TurnTimerState.Seconds - 3.8)
                    if reactTime > safeMaxReact then
                        reactTime = safeMaxReact
                    end
                end
                task.wait(reactTime)
                if IsDestroyed or mySession ~= TypingSessionId or AutoTypeMode == 0 then
                    return
                end
            end

            -- Cari input game: TextBox atau On-Screen Keyboard (tunggu sebentar jika baru ganti giliran)
            local targetBox = FindGameTextBox()
            local onScreenKb = (not targetBox) and FindOnScreenKeyboard(playerGui) or nil

            if not targetBox and not onScreenKb and withReactionDelay then
                for _ = 1, 8 do
                    task.wait(0.1)
                    if IsDestroyed or mySession ~= TypingSessionId or AutoTypeMode == 0 then
                        return
                    end
                    targetBox = FindGameTextBox()
                    if targetBox then break end
                    onScreenKb = FindOnScreenKeyboard(playerGui)
                    if onScreenKb then break end
                end
            end

            -- Jika tidak ada kolom ketik aktif (bukan giliranmu), keluar rapi tanpa membuang kata
            if not targetBox and not onScreenKb then
                if not withReactionDelay then
                    SetStatus("Disalin (buka kolom ketik game dulu): " .. word, COLORS.USED_TEXT)
                end
                return
            end

            IsAutoTyping = true

            -- Detak aktivitas nyata sebelum mengetik agar timer AFK in-game langsung ter-reset
            if TriggerAntiAfkPulse then
                TriggerAntiAfkPulse(true)
            end

            -- Tandai kata terpakai sekarang (kecuali tebakan darurat survival agar tidak mengotori UsedWords)
            if not isSurvivalGuess then
                MarkWordAsUsed(word)
                for _, slot in ipairs(QuickSlots) do
                    if slot.Entry and slot.Entry.word == word then
                        StyleQuickSlot(slot, slot.Entry, true, false, "")
                    end
                end
            end

            if targetBox then
                pcall(function()
                    targetBox:CaptureFocus()
                end)
                task.wait(0.08)

                if IsDestroyed or mySession ~= TypingSessionId or AutoTypeMode == 0 or not targetBox.Parent then
                    return
                end

                local existingRaw = targetBox.Text or ""
                local existingClean = string.lower((string.gsub(existingRaw, "%s+", "")))

                -- Deteksi di percobaan pertama apakah TextBox memang menyimpan huruf awalan di dalamnya
                if not isRetry and TargetBoxHasPrefix == nil then
                    if #cleanPrefix > 0 and existingClean == cleanPrefix then
                        TargetBoxHasPrefix = true
                    elseif #existingClean == 0 then
                        TargetBoxHasPrefix = false
                    end
                end

                -- Hapus kata salah / sisa ketikan sebelumnya sebelum mengetik kata baru!
                local needsErase = isRetry or (#existingClean > 0 and existingClean ~= cleanPrefix)
                if needsErase then
                    SetStatus("Menghapus kata salah...", COLORS.CUSTOM_TEXT)

                    local keepPrefixInBox = (TargetBoxHasPrefix == true)
                        and (#cleanPrefix > 0)
                        and (string.sub(existingClean, 1, #cleanPrefix) == cleanPrefix)
                    local targetBaseLen = keepPrefixInBox and #cleanPrefix or 0

                    if #existingRaw > targetBaseLen then
                        for _ = 1, 40 do
                            if IsDestroyed or mySession ~= TypingSessionId or AutoTypeMode == 0 or not targetBox.Parent then
                                return
                            end
                            local cur = targetBox.Text or ""
                            if #cur <= targetBaseLen then
                                break
                            end
                            local shortened = string.sub(cur, 1, #cur - 1)
                            targetBox.Text = shortened
                            task.wait(0.03)
                            -- Jika game mengunci huruf awalan di dalam TextBox, berhenti menghapus
                            if (targetBox.Text or "") == cur then
                                break
                            end
                        end
                    elseif isRetry and LastTypedLength > 0 then
                        -- Jika TextBox terlihat kosong tapi huruf masih ada di buffer game, kirim Backspace
                        local extraLen = GetCurrentBillboardExtraLength(localPlayer.Character, cleanPrefix)
                        local eraseCount = math.max(LastTypedLength, extraLen) + 2
                        for _ = 1, eraseCount do
                            if IsDestroyed or mySession ~= TypingSessionId or AutoTypeMode == 0 then
                                return
                            end
                            SendSingleKey(Enum.KeyCode.Backspace)
                            task.wait(0.04)
                        end
                    end

                    LastTypedLength = 0
                    task.wait(0.08)
                    if IsDestroyed or mySession ~= TypingSessionId or AutoTypeMode == 0 or not targetBox.Parent then
                        return
                    end
                end

                -- Re-cek isi TextBox setelah dibersihkan: SELALU ketik lanjutannya saja (tanpa mengulang awalan!)
                local currentRaw = targetBox.Text or ""
                local currentClean = string.lower((string.gsub(currentRaw, "%s+", "")))
                local typedBuffer = ""
                if #cleanPrefix > 0 and currentClean == cleanPrefix then
                    typedBuffer = currentRaw
                    TargetBoxHasPrefix = true
                else
                    typedBuffer = ""
                    if #currentRaw > 0 then
                        targetBox.Text = ""
                    end
                end

                local textToType = submitTypoPlan and submitTypoPlan.typoCont or continuation
                local typedCount = 0
                local prevCh = nil
                SetStatus("Mengetik (" .. speedBadge .. "): " .. word, COLORS.ACCENT)

                for idx = 1, #textToType do
                    if IsDestroyed or mySession ~= TypingSessionId or AutoTypeMode == 0 then
                        return
                    end
                    if not targetBox or not targetBox.Parent or not IsInstanceVisible(targetBox, playerGui) then
                        return
                    end

                    local ch = string.sub(textToType, idx, idx)

                    -- Simulasi mikro-typo realistis (salah pencet tombol sebelah -> jeda sadar -> hapus -> ketik benar)
                    if idx == typoIndex then
                        local wrongCh = PickRealisticTypo(ch)
                        if wrongCh then
                            targetBox.Text = typedBuffer .. wrongCh
                            task.wait(0.14 + math.random() * 0.11)
                            if IsDestroyed or mySession ~= TypingSessionId or AutoTypeMode == 0 or not targetBox.Parent then
                                return
                            end
                            targetBox.Text = typedBuffer
                            task.wait(0.08 + math.random() * 0.06)
                            if IsDestroyed or mySession ~= TypingSessionId or AutoTypeMode == 0 or not targetBox.Parent then
                                return
                            end
                        end
                    end

                    typedBuffer = typedBuffer .. ch
                    targetBox.Text = typedBuffer
                    typedCount += 1
                    LastTypedLength = typedCount

                    -- Kirim sinyal aktivitas pointer ringan saat mengetik agar tidak dianggap AFK di mode NRM maupun FST
                    if idx % 2 == 1 then
                        SendMouseJitter()
                    end

                    -- Jika game otomatis menyisipkan awalan di depan ketikan pertama, sinkronkan buffer
                    if idx == 1 and #cleanPrefix > 0 and TargetBoxHasPrefix ~= true then
                        task.wait(0.03)
                        local actualAfterFirst = targetBox.Text or ""
                        if string.lower(actualAfterFirst) == (cleanPrefix .. string.lower(typedBuffer)) then
                            typedBuffer = actualAfterFirst
                            TargetBoxHasPrefix = true
                        end
                    end

                    local delayTime = GetHumanCharDelay(ch, prevCh, speed)
                    prevCh = ch
                    -- Micro-breath pause manusiawi pada kata panjang (>= 11 huruf) tiap 6 ketikan (non-Panic)
                    if not isPanic and not isSurvivalGuess and #textToType >= 11 and idx % 6 == 0 and idx < #textToType - 1 then
                        delayTime += 0.15 + math.random() * 0.12
                    end
                    task.wait(delayTime)
                end

                if IsDestroyed or mySession ~= TypingSessionId or AutoTypeMode == 0 then
                    return
                end

                -- Jeda natural singkat sebelum kirim (multi-method submit agar 100% terkirim di HP & PC)
                task.wait(isPanic and 0.04 or (0.14 + math.random() * 0.1))

                -- Pastikan TextBox masih fokus lalu kirim lewat Return + ReleaseFocus(true) + firesignal
                pcall(function()
                    if not targetBox:IsFocused() then
                        targetBox:CaptureFocus()
                        task.wait(0.03)
                    end
                end)
                SendSingleKey(Enum.KeyCode.Return)
                pcall(function()
                    targetBox:ReleaseFocus(true)
                end)
                SafeFireSignal(targetBox.FocusLost, true)

                -- Jika game memakai tombol Kirim/Submit di samping TextBox dan teks belum terkirim, klik tombolnya
                task.wait(0.18)
                if targetBox and targetBox.Parent and IsInstanceVisible(targetBox, playerGui)
                    and #(targetBox.Text or "") >= #textToType then
                    local submitBtn = FindNearbySubmitButton(targetBox, playerGui)
                    if submitBtn then
                        ClickGuiButton(submitBtn)
                    end
                end

                -- Simulasi manusiawi Submit-Typo (mis. bayii -> OK -> hapus 1 huruf -> bayi -> OK!)
                if submitTypoPlan and targetBox and targetBox.Parent and IsInstanceVisible(targetBox, playerGui) then
                    task.wait(0.42 + math.random() * 0.22)
                    if IsDestroyed or mySession ~= TypingSessionId or AutoTypeMode == 0
                        or not targetBox.Parent or not IsInstanceVisible(targetBox, playerGui) then
                        return
                    end
                    SetStatus("Perbaiki typo: " .. word, COLORS.CUSTOM_TEXT)
                    pcall(function() targetBox:CaptureFocus() end)
                    task.wait(0.06)
                    for _ = 1, submitTypoPlan.eraseCount do
                        if IsDestroyed or mySession ~= TypingSessionId or AutoTypeMode == 0 or not targetBox.Parent then
                            return
                        end
                        local curT = targetBox.Text or ""
                        if #curT > 0 then
                            targetBox.Text = string.sub(curT, 1, #curT - 1)
                            typedBuffer = targetBox.Text
                        else
                            SendSingleKey(Enum.KeyCode.Backspace)
                        end
                        task.wait(0.055 + math.random() * 0.03)
                    end
                    if #submitTypoPlan.retypeTail > 0 then
                        local prevFix = nil
                        for j = 1, #submitTypoPlan.retypeTail do
                            if IsDestroyed or mySession ~= TypingSessionId or AutoTypeMode == 0 or not targetBox.Parent then
                                return
                            end
                            local chFix = string.sub(submitTypoPlan.retypeTail, j, j)
                            typedBuffer = (targetBox.Text or "") .. chFix
                            targetBox.Text = typedBuffer
                            task.wait(GetHumanCharDelay(chFix, prevFix, speed))
                            prevFix = chFix
                        end
                    end
                    LastTypedLength = #continuation
                    task.wait(0.13 + math.random() * 0.08)
                    pcall(function()
                        if not targetBox:IsFocused() then
                            targetBox:CaptureFocus()
                            task.wait(0.03)
                        end
                    end)
                    SendSingleKey(Enum.KeyCode.Return)
                    pcall(function() targetBox:ReleaseFocus(true) end)
                    SafeFireSignal(targetBox.FocusLost, true)
                    task.wait(0.16)
                    if targetBox and targetBox.Parent and IsInstanceVisible(targetBox, playerGui)
                        and #(targetBox.Text or "") >= #continuation then
                        local submitBtn2 = FindNearbySubmitButton(targetBox, playerGui)
                        if submitBtn2 then
                            ClickGuiButton(submitBtn2)
                        end
                    end
                end

                SleepStats.Words += 1
                SleepStats.ActiveTurnAt = os.clock()
                if not isSurvivalGuess then
                    UpdateAttritionAfterSend(word)
                    ProEngine.Weakness.RecordOurSend(word)
                end
                SetStatus("Terkirim: " .. word, COLORS.ACCENT)
                -- Detak aktivitas nyata setelah submit (fokus sudah dilepas) agar tidak terdeteksi AFK
                task.wait(0.06)
                if TriggerAntiAfkPulse then
                    TriggerAntiAfkPulse(true)
                end
            elseif onScreenKb then
                -- Jika retry (kata sebelumnya salah/ditolak), HAPUS dulu kata yang salah sebelum mengetik kata baru!
                if isRetry then
                    local extraLen = GetCurrentBillboardExtraLength(localPlayer.Character, cleanPrefix)
                    local eraseCount = math.max(LastTypedLength, extraLen)
                    if eraseCount <= 0 then
                        eraseCount = 8
                    end
                    eraseCount += 2

                    SetStatus("Menghapus kata salah...", COLORS.CUSTOM_TEXT)
                    for _ = 1, eraseCount do
                        if IsDestroyed or mySession ~= TypingSessionId or AutoTypeMode == 0 then
                            return
                        end
                        if onScreenKb.backspace then
                            ClickGuiButton(onScreenKb.backspace)
                        else
                            SendSingleKey(Enum.KeyCode.Backspace)
                        end
                        task.wait(0.045 + math.random() * 0.02)
                    end
                    LastTypedLength = 0
                    task.wait(0.1)
                    if IsDestroyed or mySession ~= TypingSessionId or AutoTypeMode == 0 then
                        return
                    end
                end

                -- Mode Keyboard Layar A-Z: hanya tekan huruf LANJUTAN (tanpa mengulang awalan 1-4 huruf!)
                local lettersToTap = submitTypoPlan and submitTypoPlan.typoCont or continuation
                local typedCount = 0
                local prevCh = nil
                SetStatus("Mengetik (" .. speedBadge .. "): " .. word, COLORS.ACCENT)

                for i = 1, #lettersToTap do
                    if IsDestroyed or mySession ~= TypingSessionId or AutoTypeMode == 0 then
                        return
                    end
                    local ch = string.sub(lettersToTap, i, i)

                    -- Simulasi mikro-typo realistis di keyboard layar (hanya jika tombol Backspace tersedia)
                    if i == typoIndex and onScreenKb.backspace then
                        local wrongCh = PickRealisticTypo(ch)
                        local wrongBtn = wrongCh and onScreenKb.letters[wrongCh]
                        if wrongBtn then
                            ClickGuiButton(wrongBtn)
                            task.wait(0.14 + math.random() * 0.11)
                            if IsDestroyed or mySession ~= TypingSessionId or AutoTypeMode == 0 then
                                return
                            end
                            ClickGuiButton(onScreenKb.backspace)
                            task.wait(0.08 + math.random() * 0.06)
                            if IsDestroyed or mySession ~= TypingSessionId or AutoTypeMode == 0 then
                                return
                            end
                        end
                    end

                    local keyBtn = onScreenKb.letters[ch]
                    if keyBtn then
                        ClickGuiButton(keyBtn)
                        typedCount += 1
                        LastTypedLength = typedCount
                    end
                    local delayTime = GetHumanCharDelay(ch, prevCh, speed)
                    prevCh = ch
                    -- Micro-breath pause manusiawi pada kata panjang (>= 11 huruf) tiap 6 ketikan di keyboard layar
                    if not isPanic and not isSurvivalGuess and #lettersToTap >= 11 and i % 6 == 0 and i < #lettersToTap - 1 then
                        delayTime += 0.15 + math.random() * 0.12
                    end
                    task.wait(delayTime)
                end

                if IsDestroyed or mySession ~= TypingSessionId or AutoTypeMode == 0 then
                    return
                end

                task.wait(isPanic and 0.04 or (0.14 + math.random() * 0.1))
                if onScreenKb.submit then
                    ClickGuiButton(onScreenKb.submit)
                else
                    SendSingleKey(Enum.KeyCode.Return)
                end

                -- Simulasi manusiawi Submit-Typo di keyboard layar (klik OK -> jeda sadar -> hapus -> ketik benar -> klik OK!)
                if submitTypoPlan and HasActiveGameInput(playerGui) then
                    task.wait(0.42 + math.random() * 0.22)
                    if IsDestroyed or mySession ~= TypingSessionId or AutoTypeMode == 0 or not HasActiveGameInput(playerGui) then
                        return
                    end
                    SetStatus("Perbaiki typo: " .. word, COLORS.CUSTOM_TEXT)
                    for _ = 1, submitTypoPlan.eraseCount do
                        if IsDestroyed or mySession ~= TypingSessionId or AutoTypeMode == 0 then
                            return
                        end
                        if onScreenKb.backspace then
                            ClickGuiButton(onScreenKb.backspace)
                        else
                            SendSingleKey(Enum.KeyCode.Backspace)
                        end
                        task.wait(0.06 + math.random() * 0.03)
                    end
                    if #submitTypoPlan.retypeTail > 0 then
                        local prevFix = nil
                        for j = 1, #submitTypoPlan.retypeTail do
                            if IsDestroyed or mySession ~= TypingSessionId or AutoTypeMode == 0 then
                                return
                            end
                            local chFix = string.sub(submitTypoPlan.retypeTail, j, j)
                            local fixBtn = onScreenKb.letters[chFix]
                            if fixBtn then
                                ClickGuiButton(fixBtn)
                            end
                            task.wait(GetHumanCharDelay(chFix, prevFix, speed))
                            prevFix = chFix
                        end
                    end
                    LastTypedLength = #continuation
                    task.wait(0.13 + math.random() * 0.08)
                    if onScreenKb.submit then
                        ClickGuiButton(onScreenKb.submit)
                    else
                        SendSingleKey(Enum.KeyCode.Return)
                    end
                end

                SleepStats.Words += 1
                SleepStats.ActiveTurnAt = os.clock()
                if not isSurvivalGuess then
                    UpdateAttritionAfterSend(word)
                    ProEngine.Weakness.RecordOurSend(word)
                end
                SetStatus("Terkirim: " .. word, COLORS.ACCENT)
                task.wait(0.06)
                if TriggerAntiAfkPulse then
                    TriggerAntiAfkPulse(true)
                end
            end
        end)

        -- SELALU reset IsAutoTyping (anti stuck selamanya walau ada error!)
        if mySession == TypingSessionId then
            IsAutoTyping = false
            LastAutoTypeFinishTime = os.clock()
        end

        if not okExec and not IsDestroyed then
            SetStatus("Auto-Type ulangi di giliran berikutnya", COLORS.USED_TEXT)
        end
    end)
end
end -- // END AUTOTYPE SCOPE //

local function StartAutoDetectLoop()
    task.spawn(function()
        local localPlayer = Players.LocalPlayer
        local playerGui = localPlayer:WaitForChild("PlayerGui")

        while not IsDestroyed do
            if AutoDetectEnabled and IsDictionaryLoaded then
                -- Saat sedang mengetik, abaikan HeadBillboard agar ketikan kita sendiri tidak dianggap awalan baru
                local ok, detected = pcall(function()
                    local fromGui = DetectPromptFromPlayerGui(playerGui)
                    if fromGui then
                        return fromGui
                    end
                    if not IsAutoTyping then
                        return DetectPromptFromHeadBillboard(localPlayer.Character)
                    end
                    return nil
                end)

                if ok and detected then
                    SleepStats.ActiveTurnAt = os.clock()
                    if detected ~= LastDetectedPrompt then
                        LastDetectedPrompt = detected
                        PromptTurnCount += 1
                        ProEngine.RecordPromptLength(#detected)
                        GetCurrentMatchRound(playerGui)
                        LastAutoTypedPrompt = ""
                        LastAutoTypedWord = ""
                        Survival.LastWasGuess = false
                        table.clear(Survival.Tried)
                        LastTypedLength = 0
                        TargetBoxHasPrefix = nil
                        AutoRetryCount = 0
                        TypingSessionId += 1
                        IsAutoTyping = false

                        -- Perbarui SearchBox & rekomendasi SECARA SINKRON
                        IsProgrammaticSearch = true
                        SearchBox.Text = detected
                        IsProgrammaticSearch = false
                        UpdateSuggestions(detected)
                        SetStatus("Auto-Detect: " .. string.upper(detected), COLORS.ACCENT)
                    end

                    -- Hands-free Auto-Type:
                    -- 1. Jika bukan giliran kita (input tidak tampil), reset kunci giliran agar giliran berikutnya siap!
                    -- 2. Jika giliran kita aktif & belum ketik -> di Mode Tidur, acak 65% SNT : 35% BRT lalu ketik #1!
                    -- 3. AUTO-RECOVERY + AUTO-BLACKLIST: Jika kata KBBI ditolak game, masukkan ke Blacklist permanen & coba kata berikutnya!
                    -- 4. SURVIVAL AUTO-GUESS: Jika kamus KBBI benar-benar 0 hasil tersisa (mentok), coba ketik lanjutan fonetis yang mungkin lolos!
                    local inputActive = HasActiveGameInput(playerGui)
                    if inputActive then
                        SleepStats.ActiveTurnAt = os.clock()
                    end
                    if not inputActive then
                        LastAutoTypedPrompt = ""
                        LastAutoTypedWord = ""
                        Survival.LastWasGuess = false
                        table.clear(Survival.Tried)
                        LastTypedLength = 0
                        TargetBoxHasPrefix = nil
                        AutoRetryCount = 0
                    elseif AutoTypeMode > 0 and not IsAutoTyping then
                        local maxRetries = SleepModeEnabled and CONFIG.SLEEP_MAX_RETRIES or CONFIG.MAX_AUTO_RETRIES_PER_TURN
                        if Survival.LastWasGuess then
                            maxRetries = math.max(maxRetries, CONFIG.SURVIVAL_MAX_GUESSES or 10)
                        end
                        -- Pindai ancaman lawan Lv 25+, sisa timer giliran & quest aktif sebelum memilih kata
                        if ScanTableOpponentMaxLevel then
                            ScanTableOpponentMaxLevel()
                        end
                        if DetectTurnTimerFromPlayerGui then
                            DetectTurnTimerFromPlayerGui(playerGui)
                        end
                        if ScanActiveQuestsFromPlayerGui then
                            ScanActiveQuestsFromPlayerGui(playerGui)
                        end
                        local retryWait = (TurnTimerState.IsPanic and 0.55)
                            or (Survival.LastWasGuess and 0.70)
                            or 0.90
                        local shouldFirstType = (LastAutoTypedPrompt ~= detected)
                        local shouldAutoRetry = (LastAutoTypedPrompt == detected)
                            and (AutoRetryCount < maxRetries)
                            and ((os.clock() - LastAutoTypeFinishTime) >= retryWait)

                        if shouldFirstType or shouldAutoRetry then
                            -- Pre-Turn Anticipation: jika kandidat sudah di-precompute sebelum giliran masuk, langsung siap!
                            local preWord = nil
                            if shouldFirstType and not SleepModeEnabled and not QuestState.NeedLongWords
                                and PrecomputeCache.Mode == DictMode and (os.clock() - PrecomputeCache.BuiltAt) <= 4.0 then
                                if PrecomputeCache.Prefix2 == detected and #PrecomputeCache.Word2 > 0 then
                                    preWord = PrecomputeCache.Word2
                                elseif PrecomputeCache.Prefix1 == detected and #PrecomputeCache.Word1 > 0 then
                                    preWord = PrecomputeCache.Word1
                                end
                            end

                            if shouldFirstType and SleepModeEnabled then
                                -- Mode Tidur: otomatis 65:35 SNT/BRT (atau 85-100% BRT saat lawan Lv 25+!)
                                RollSleepDictMode(false)
                                UpdateSuggestions(detected)
                            elseif shouldFirstType and (TurnTimerState.IsPanic or TableThreat.IsProMatch or QuestState.NeedLongWords) then
                                -- Segarkan ranking dengan prioritas Quest / kata pendek / Panic / 2-Ply Minimax terbaru!
                                UpdateSuggestions(detected)
                            elseif shouldAutoRetry then
                                AutoRetryCount += 1
                                -- 2-Strike Smart Blacklist: lindungi kata KBBI asli dari 1x lag jaringan!
                                -- Blacklist permanen hanya jika ditolak 2x ATAU UI game jelas menampilkan error kata tidak valid.
                                if not Survival.LastWasGuess and #LastAutoTypedWord >= 3 then
                                    local strikes = (ProEngine.Strikes[LastAutoTypedWord] or 0) + 1
                                    ProEngine.Strikes[LastAutoTypedWord] = strikes
                                    local hasUiReject = ProEngine.HasInvalidWordErrorUi(playerGui, ScreenGui)
                                    if strikes >= 2 or hasUiReject then
                                        ProEngine.Strikes[LastAutoTypedWord] = nil
                                        AddWordToBlacklist(LastAutoTypedWord)
                                        UpdateSuggestions(detected)
                                        SetStatus("Blacklist (" .. (hasUiReject and "UI" or "2/2") .. ") • Coba #" .. tostring(AutoRetryCount + 1) .. "...", COLORS.CUSTOM_TEXT)
                                    else
                                        UpdateSuggestions(detected)
                                        SetStatus("Lag/Skip (1/2) • Coba #" .. tostring(AutoRetryCount + 1) .. "...", COLORS.CUSTOM_TEXT)
                                    end
                                else
                                    UpdateSuggestions(detected)
                                end
                            end

                            local topSlot = QuickSlots[1]
                            local topWord = (topSlot and topSlot.Entry and topSlot.Entry.word) or preWord
                            if topWord and not MatchUsedWords[topWord] and not RejectedWords[topWord]
                                and string.sub(topWord, 1, #detected) == detected then
                                LastAutoTypedPrompt = detected
                                LastAutoTypedWord = topWord
                                Survival.LastWasGuess = false
                                AutoTypeWord(topWord, detected, shouldFirstType, shouldAutoRetry, false)
                            else
                                -- MENTOK KOSONG DI KAMUS: aktifkan Survival Auto-Guess (ketik lanjutan fonetis yang mungkin lolos)
                                local guessWord = GenerateSurvivalGuess(detected)
                                if guessWord then
                                    LastAutoTypedPrompt = detected
                                    LastAutoTypedWord = guessWord
                                    Survival.LastWasGuess = true
                                    SetStatus("Mentok! Tebak: " .. guessWord, COLORS.CUSTOM_TEXT)
                                    AutoTypeWord(guessWord, detected, false, shouldAutoRetry, true)
                                end
                            end
                        end
                    end
                end
            end
            if IsDictionaryLoaded and not IsAutoTyping and Learned.AbsorbFromEliminatedGui then
                pcall(Learned.AbsorbFromEliminatedGui, playerGui)
            end
            -- Poll lebih cepat (0.12 dtk) saat sedang duduk menghadapi lawan Lv 25+ / ronde 20+ (Pre-Turn Anticipation!)
            local pollWait = (TableThreat.IsProMatch or CurrentMatchRound >= 20 or TurnTimerState.IsPanic)
                and 0.12 or CONFIG.AUTO_DETECT_INTERVAL
            task.wait(pollWait)
        end
    end)
end

-- // 9C. AUTO-TRACK KATA TERPAKAI (KHUSUS SAAT SEDANG DUDUK & HANYA PEMAIN DI MEJA KITA!) //
local function IsLocalPlayerSeatedInMatch()
    local lp = Players.LocalPlayer
    local char = lp and lp.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 then
        return false
    end
    return hum.Sit or (hum.SeatPart ~= nil)
end

local function IsPlayerAtMyTable(otherPlr, maxRadius)
    if not IsLocalPlayerSeatedInMatch() or not otherPlr then
        return false
    end
    local lp = Players.LocalPlayer
    if otherPlr == lp then
        return true
    end

    local myChar = lp.Character
    local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")
    local myRoot = (myHum and myHum.SeatPart) or (myChar and myChar:FindFirstChild("HumanoidRootPart"))
    if not myRoot then
        return false
    end

    local otherChar = otherPlr.Character
    local otherHum = otherChar and otherChar:FindFirstChildOfClass("Humanoid")
    if not otherHum or otherHum.Health <= 0 then
        return false
    end
    -- Pemain lawan harus juga sedang duduk di meja (bukan orang yang lewat di lobi)
    if not (otherHum.Sit or otherHum.SeatPart ~= nil) then
        return false
    end

    local otherRoot = otherHum.SeatPart or otherChar:FindFirstChild("HumanoidRootPart")
    if not otherRoot then
        return false
    end

    return (otherRoot.Position - myRoot.Position).Magnitude <= (maxRadius or 30)
end

-- Deteksi level tertinggi lawan yang duduk satu meja (baca BillboardGui "Lv.35" & leaderstats)
ScanTableOpponentMaxLevel = function(forceScan)
    local now = os.clock()
    if not forceScan and (now - (TableThreat.LastScanAt or 0)) < 1.2 then
        return TableThreat.MaxLevel, TableThreat.IsProMatch
    end
    TableThreat.LastScanAt = now

    if not IsLocalPlayerSeatedInMatch() then
        TableThreat.MaxLevel = 0
        TableThreat.ProName = ""
        TableThreat.IsProMatch = false
        return 0, false
    end

    local lp = Players.LocalPlayer
    local maxLv = 0
    local proName = ""
    local tablePlayers = {}
    local myChar = lp and lp.Character
    local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")
    local mySeat = myHum and myHum.SeatPart

    -- Deteksi meja 2v2 & rekan setim secara otomatis (Team / TeamColor / Attribute / Warna Kursi / Nama Model)
    local is2v2Table = false
    local myTeamKey = nil
    if lp then
        if lp.Team then
            myTeamKey = "T:" .. tostring(lp.Team.Name)
        elseif lp.TeamColor and lp.TeamColor ~= BrickColor.new("White") and lp.TeamColor ~= BrickColor.new("Medium stone grey") then
            myTeamKey = "TC:" .. tostring(lp.TeamColor.Name)
        end
        if not myTeamKey then
            for _, attrName in ipairs({ "Team", "TeamId", "TeamColor", "Side", "Tim" }) do
                local okA, val = pcall(function() return lp:GetAttribute(attrName) end)
                if okA and val ~= nil and tostring(val) ~= "" then
                    myTeamKey = "A:" .. attrName .. ":" .. tostring(val)
                    break
                end
            end
        end
    end
    if mySeat then
        local seatFull = string.lower(mySeat:GetFullName())
        if string.find(seatFull, "2v2", 1, true) or string.find(seatFull, "2 vs 2", 1, true)
            or string.find(seatFull, "team", 1, true) or string.find(seatFull, "tim", 1, true) then
            is2v2Table = true
        end
        if not myTeamKey then
            local sn = string.lower(mySeat.Name or "")
            local teamTag = string.match(sn, "(team%w+)") or string.match(sn, "(tim%w+)")
                or (string.find(sn, "red", 1, true) and "red")
                or (string.find(sn, "blue", 1, true) and "blue")
                or (string.find(sn, "merah", 1, true) and "merah")
                or (string.find(sn, "biru", 1, true) and "biru")
            if teamTag then
                myTeamKey = "S:" .. teamTag
            elseif is2v2Table then
                myTeamKey = "SC:" .. tostring(mySeat.BrickColor.Name)
            end
        end
    end

    for _, otherPlr in ipairs(Players:GetPlayers()) do
        if otherPlr ~= lp and IsPlayerAtMyTable(otherPlr, 34) then
            table.insert(tablePlayers, otherPlr)
        end
    end

    -- Cek apakah kita punya rekan setim yang masih duduk di meja (khusus 2v2)
    local detectedTeammate = ""
    if CONFIG.TEAM_AWARE_2V2 and (is2v2Table or #tablePlayers == 3) then
        local pg = lp and lp:FindFirstChild("PlayerGui")
        if not is2v2Table and pg then
            for _, obj in ipairs(ProEngine.GetGuiDescendants(pg)) do
                if obj:IsA("TextLabel") and not obj:IsDescendantOf(ScreenGui) and IsInstanceVisible(obj, pg)
                    and typeof(obj.Text) == "string" then
                    local lt = string.lower((string.gsub(obj.Text, "<[^>]+>", "")))
                    if #lt <= 48 and (string.find(lt, "2v2", 1, true) or string.find(lt, "2 vs 2", 1, true)
                        or string.find(lt, "tim merah", 1, true) or string.find(lt, "tim biru", 1, true)
                        or string.find(lt, "red team", 1, true) or string.find(lt, "blue team", 1, true)) then
                        is2v2Table = true
                        break
                    end
                end
            end
        end

        if is2v2Table then
            local function GetOtherTeamKey(otherPlr)
                if otherPlr.Team then
                    return "T:" .. tostring(otherPlr.Team.Name)
                elseif otherPlr.TeamColor and otherPlr.TeamColor ~= BrickColor.new("White") and otherPlr.TeamColor ~= BrickColor.new("Medium stone grey") then
                    return "TC:" .. tostring(otherPlr.TeamColor.Name)
                end
                for _, attrName in ipairs({ "Team", "TeamId", "TeamColor", "Side", "Tim" }) do
                    local okA, val = pcall(function() return otherPlr:GetAttribute(attrName) end)
                    if okA and val ~= nil and tostring(val) ~= "" then
                        return "A:" .. attrName .. ":" .. tostring(val)
                    end
                end
                local oChar = otherPlr.Character
                local oHum = oChar and oChar:FindFirstChildOfClass("Humanoid")
                local oSeat = oHum and oHum.SeatPart
                if oSeat then
                    local osn = string.lower(oSeat.Name or "")
                    local oTag = string.match(osn, "(team%w+)") or string.match(osn, "(tim%w+)")
                        or (string.find(osn, "red", 1, true) and "red")
                        or (string.find(osn, "blue", 1, true) and "blue")
                        or (string.find(osn, "merah", 1, true) and "merah")
                        or (string.find(osn, "biru", 1, true) and "biru")
                    if oTag then return "S:" .. oTag end
                    return "SC:" .. tostring(oSeat.BrickColor.Name)
                end
                return nil
            end

            if myTeamKey then
                local matches = {}
                for _, otherPlr in ipairs(tablePlayers) do
                    if GetOtherTeamKey(otherPlr) == myTeamKey then
                        table.insert(matches, otherPlr.Name)
                    end
                end
                -- Valid jika tepat 1 pemain lain berbagi tim yang sama (bukan semua pemain warna kursi sama!)
                if #matches == 1 then
                    detectedTeammate = matches[1]
                end
            end
        end
    end

    ProEngine.Team2v2.Is2v2 = is2v2Table
    ProEngine.Team2v2.TeammateName = detectedTeammate
    if not is2v2Table or #detectedTeammate == 0 then
        ProEngine.Team2v2.NextIsTeammate = false
    end

    for _, otherPlr in ipairs(tablePlayers) do
        -- Jangan anggap rekan setim 2v2 sebagai musuh Pro!
        if otherPlr.Name ~= detectedTeammate then
            local foundLv = 0
            -- 1. Cek leaderstats jika ada
            local ls = otherPlr:FindFirstChild("leaderstats")
            if ls then
                for _, stat in ipairs(ls:GetChildren()) do
                    local sn = string.lower(stat.Name or "")
                    if sn == "lv" or sn == "lvl" or sn == "level" then
                        local v = tonumber(stat.Value)
                        if v and v > foundLv then foundLv = v end
                    end
                end
            end
            -- 2. Cek BillboardGui di atas kepala pemain (mis: "Lv.35", "Lvl 42", "Level 31")
            local char = otherPlr.Character
            if char then
                for _, obj in ipairs(char:GetDescendants()) do
                    if obj:IsA("BillboardGui") and obj.Enabled then
                        for _, child in ipairs(obj:GetDescendants()) do
                            if child:IsA("TextLabel") and child.Visible and typeof(child.Text) == "string" then
                                local raw = string.gsub(child.Text, "<[^>]+>", "")
                                local lt = string.lower(raw)
                                local lvStr = string.match(lt, "lvl?%.?%s*(%d+)")
                                    or string.match(lt, "level%s*[:%.]?%s*(%d+)")
                                if lvStr then
                                    local v = tonumber(lvStr)
                                    if v and v >= 1 and v <= 9999 and v > foundLv then
                                        foundLv = v
                                    end
                                end
                            end
                        end
                    end
                end
            end
            if foundLv > maxLv then
                maxLv = foundLv
                proName = otherPlr.Name
            end
        end
    end

    local wasPro = TableThreat.IsProMatch
    TableThreat.MaxLevel = maxLv
    TableThreat.ProName = proName
    TableThreat.IsProMatch = (maxLv >= (CONFIG.PRO_OPPONENT_LEVEL or 25))
    if TableThreat.IsProMatch and not wasPro then
        SetStatus("Lawan PRO Lv." .. tostring(maxLv) .. " terdeteksi! Auto-Tryhard aktif", COLORS.BRUTAL_TEXT)
    end
    return maxLv, TableThreat.IsProMatch
end

local function MarkExternalWordUsed(word, sourceName)
    if IsDestroyed or not IsDictionaryLoaded or not word then
        return
    end
    -- Hanya tandai kata terpakai saat kita benar-benar sedang duduk & main di meja!
    if not IsLocalPlayerSeatedInMatch() then
        return
    end
    if MatchUsedWords[word] or not WordSet[word] then
        return
    end

    MatchUsedWords[word] = true
    MatchUsedCount += 1
    SleepStats.ActiveTurnAt = os.clock()
    DecrementPrefixCounts(word)
    -- Hanya kata yang kita ketik sendiri ("Kamu") yang disimpan ke riwayat lintas match (Achievement/Index)
    if sourceName == "Kamu" then
        ProEngine.Weakness.RecordOurSend(word)
        if not UsedWords[word] then
            UsedWords[word] = true
            UsedCount += 1
            AppendUsedWordToDisk(word)
            UpdateUsedCounter()
        end
    end
    -- Smart Counter Hoarding + Live Opponent Weakness Tracker + 2v2 Turn-Order Tracker
    if sourceName and sourceName ~= "Kamu" and sourceName ~= "UI" and #word >= 3 then
        ProEngine.Weakness.RecordOpponentReply(word, sourceName)
        ProEngine.Team2v2.OnExternalSpeaker(sourceName)
        local wLen = #word
        local last2 = string.sub(word, wLen - 1, wLen)
        local last1 = string.sub(word, wLen, wLen)
        if HOARD_CANDIDATE_2[last2] then
            OpponentProfile.FavoriteEndings[last2] = (OpponentProfile.FavoriteEndings[last2] or 0) + 1
            OpponentProfile.HoardedPrefixes[last2] = true
        end
        if RARE_LAST_CHAR_BONUS[last1] then
            OpponentProfile.FavoriteEndings[last1] = (OpponentProfile.FavoriteEndings[last1] or 0) + 1
        end
    end
    UpdateCounterBar(SearchBox.Text)

    local tag = sourceName and (" (" .. sourceName .. ")") or ""
    SetStatus("Terpakai" .. tag .. ": " .. word, COLORS.USED_TEXT)

    local needsRefresh = false
    for _, slot in ipairs(QuickSlots) do
        if slot.Entry and slot.Entry.word == word then
            needsRefresh = true
            break
        end
    end
    if not needsRefresh and ResultScroll:FindFirstChild("Word_" .. word) then
        needsRefresh = true
    end
    if needsRefresh then
        UpdateSuggestions(SearchBox.Text)
    end
end

local function StartUsedWordTrackers()
    local activeBoxConn = nil
    local lastTypedBuffer = ""

    local function ExtractSingleValidWord(rawText)
        if typeof(rawText) ~= "string" then
            return nil
        end
        local stripped = string.gsub(rawText, "<[^>]+>", "")
        local trimmed = string.match(stripped, "^%s*(.-)%s*$") or ""
        local lower = string.lower(trimmed)
        if #lower >= 3 and string.match(lower, "^%a+$") and WordSet[lower] then
            return lower
        end
        return nil
    end

    local function ResolveManualTypedWord(rawText)
        if typeof(rawText) ~= "string" then
            return nil
        end
        local stripped = string.gsub(rawText, "<[^>]+>", "")
        local trimmed = string.lower(string.match(stripped, "^%s*(.-)%s*$") or "")
        if #trimmed == 0 or not string.match(trimmed, "^%a+$") then
            return nil
        end

        if #trimmed >= 3 and WordSet[trimmed] then
            return trimmed
        end

        if LastDetectedPrompt and #LastDetectedPrompt > 0 then
            if string.sub(trimmed, 1, #LastDetectedPrompt) ~= LastDetectedPrompt then
                local combined = LastDetectedPrompt .. trimmed
                if #combined >= 3 and WordSet[combined] then
                    return combined
                end
            end
        end

        return nil
    end

    local function CommitManualBuffer(textBox)
        if IsAutoTyping or not IsLocalPlayerSeatedInMatch() then
            lastTypedBuffer = ""
            return
        end
        local candidate = ResolveManualTypedWord(textBox and textBox.Text or "")
            or ResolveManualTypedWord(lastTypedBuffer)
        if candidate then
            MarkExternalWordUsed(candidate, "Kamu")
        end
        lastTypedBuffer = ""
    end

    TrackConnection(UserInputService.TextBoxFocused:Connect(function(textBox)
        if IsDestroyed or IsAutoTyping or not IsLocalPlayerSeatedInMatch() or not textBox
            or textBox == SearchBox or textBox == SuffixBox
            or textBox:IsDescendantOf(ScreenGui) then
            return
        end

        if activeBoxConn and activeBoxConn.Connected then
            activeBoxConn:Disconnect()
        end
        lastTypedBuffer = textBox.Text or ""

        activeBoxConn = TrackConnection(textBox:GetPropertyChangedSignal("Text"):Connect(function()
            if IsDestroyed or IsAutoTyping or not IsLocalPlayerSeatedInMatch() then return end
            local current = textBox.Text or ""
            if #current > 0 then
                lastTypedBuffer = current
            elseif #lastTypedBuffer > 0 then
                CommitManualBuffer(nil)
            end
        end))
    end))

    TrackConnection(UserInputService.TextBoxFocusReleased:Connect(function(textBox)
        if IsDestroyed or not textBox
            or textBox == SearchBox or textBox == SuffixBox
            or textBox:IsDescendantOf(ScreenGui) then
            return
        end
        CommitManualBuffer(textBox)
        if activeBoxConn and activeBoxConn.Connected then
            activeBoxConn:Disconnect()
            activeBoxConn = nil
        end
    end))

    if TextChatService then
        pcall(function()
            TrackConnection(TextChatService.MessageReceived:Connect(function(message)
                if IsDestroyed or not message or not IsLocalPlayerSeatedInMatch() then return end
                local senderPlr = nil
                if message.TextSource then
                    if message.TextSource.UserId then
                        senderPlr = Players:GetPlayerByUserId(message.TextSource.UserId)
                    end
                    if not senderPlr and message.TextSource.Name then
                        senderPlr = Players:FindFirstChild(message.TextSource.Name)
                    end
                end
                -- Abaikan chat dari pemain di meja lain atau pemain yang sedang berdiri di lobi!
                if not senderPlr or not IsPlayerAtMyTable(senderPlr, 30) then
                    return
                end
                if ProEngine.CheckChatSuspicion(message.Text, senderPlr) then
                    SetStatus("Stealth Shield (90d) • Ritme santai", COLORS.CASUAL_TEXT)
                end
                local word = ExtractSingleValidWord(message.Text)
                if word then
                    MarkExternalWordUsed(word, senderPlr.Name)
                end
            end))
        end)
    end

    local function HookPlayerChat(plr)
        TrackConnection(plr.Chatted:Connect(function(msg)
            if IsDestroyed or not IsLocalPlayerSeatedInMatch() then return end
            if not IsPlayerAtMyTable(plr, 30) then return end
            if ProEngine.CheckChatSuspicion(msg, plr) then
                SetStatus("Stealth Shield (90d) • Ritme santai", COLORS.CASUAL_TEXT)
            end
            local word = ExtractSingleValidWord(msg)
            if word then
                MarkExternalWordUsed(word, plr.Name)
            end
        end))
    end

    for _, plr in ipairs(Players:GetPlayers()) do
        HookPlayerChat(plr)
    end
    TrackConnection(Players.PlayerAdded:Connect(HookPlayerChat))

    task.spawn(function()
        local labelState = setmetatable({}, { __mode = "k" })

        local wasCleared = false
        while not IsDestroyed do
            local seatedInMatch = IsDictionaryLoaded and IsLocalPlayerSeatedInMatch()
            if seatedInMatch then
                wasCleared = false
                for _, plr in ipairs(Players:GetPlayers()) do
                    -- Hanya pantau BillboardGui pemain yang DUDUK DI MEJA KITA (radius 30 stud), abaikan meja lain!
                    if IsPlayerAtMyTable(plr, 30) then
                        local char = plr.Character
                        if char then
                            local plrNameLower = string.lower(plr.Name)
                            local displayLower = string.lower(plr.DisplayName or "")

                            for _, obj in ipairs(char:GetDescendants()) do
                                if obj:IsA("BillboardGui") and obj.Enabled then
                                    for _, child in ipairs(obj:GetDescendants()) do
                                        if child:IsA("TextLabel") and child.Visible then
                                            local stripped = string.gsub(child.Text or "", "<[^>]+>", "")
                                            local curr = string.lower(string.match(stripped, "^%s*(.-)%s*$") or "")

                                            if curr ~= plrNameLower and curr ~= displayLower then
                                                -- Pre-Turn Anticipation: saat lawan sedang mengetik kata di kepalanya, precompute balasan 0ms!
                                                if plr ~= Players.LocalPlayer and #curr >= 3 and string.match(curr, "^%a+$") and PrecomputeForPrefix then
                                                    PrecomputeForPrefix(curr)
                                                end
                                                local state = labelState[child]
                                                if not state then
                                                    labelState[child] = { text = curr, ticks = 0 }
                                                else
                                                    local prev = state.text
                                                    if curr ~= prev then
                                                        if #prev >= 3 then
                                                            local isStillTypingSame = (#curr > #prev and string.sub(curr, 1, #prev) == prev)
                                                            if not isStillTypingSame then
                                                                if WordSet[prev] then
                                                                    MarkExternalWordUsed(prev, plr.Name)
                                                                elseif plr ~= Players.LocalPlayer and #prev >= 4
                                                                    and string.match(prev, "^%a+$")
                                                                    and #LastDetectedPrompt >= 1
                                                                    and EndsWith(prev, LastDetectedPrompt)
                                                                    and Learned.AbsorbOpponentWord then
                                                                    -- Kata lawan belum ada di kamus tapi terbukti lolos (ujungnya jadi soal baru!)
                                                                    if Learned.AbsorbOpponentWord(prev) then
                                                                        MarkExternalWordUsed(prev, plr.Name)
                                                                    end
                                                                end
                                                            end
                                                        end
                                                        state.text = curr
                                                        state.ticks = 0
                                                    else
                                                        if #curr >= 3 and not MatchUsedWords[curr] then
                                                            state.ticks += 1
                                                            if state.ticks >= 2 then
                                                                if WordSet[curr] then
                                                                    MarkExternalWordUsed(curr, plr.Name)
                                                                elseif plr ~= Players.LocalPlayer and #curr >= 4
                                                                    and string.match(curr, "^%a+$")
                                                                    and #LastDetectedPrompt >= 1
                                                                    and EndsWith(curr, LastDetectedPrompt)
                                                                    and Learned.AbsorbOpponentWord then
                                                                    if Learned.AbsorbOpponentWord(curr) then
                                                                        MarkExternalWordUsed(curr, plr.Name)
                                                                    end
                                                                end
                                                            end
                                                        end
                                                    end
                                                end
                                            end
                                        end
                                    end
                                end
                            end
                        end
                    end
                end
            else
                -- Saat belum duduk di meja, bersihkan cache label sekali saja lalu tidur lebih santai (anti-lag lobi)
                if not wasCleared then
                    table.clear(labelState)
                    wasCleared = true
                end
            end
            -- Pantau juga UI riwayat / kata terakhir di PlayerGui agar kata lawan tak pernah terlewat
            if seatedInMatch then
                local lp = Players.LocalPlayer
                local pg = lp and lp:FindFirstChild("PlayerGui")
                if pg then
                    for _, obj in ipairs(ProEngine.GetGuiDescendants(pg)) do
                        if obj:IsA("TextLabel") and not obj:IsDescendantOf(ScreenGui) and IsInstanceVisible(obj, pg) then
                            local raw = string.gsub(obj.Text or "", "<[^>]+>", "")
                            local lt = string.lower((string.match(raw, "^%s*(.-)%s*$") or ""))
                            local histWord = string.match(lt, "^last%s+word%s*:?%s*(%a+)$")
                                or string.match(lt, "^previous%s*:?%s*(%a+)$")
                                or string.match(lt, "^kata%s+sebelumnya%s*:?%s*(%a+)$")
                                or string.match(lt, "^kata%s*:?%s*(%a+)$")
                            if histWord and #histWord >= 3 and histWord ~= LastDetectedPrompt then
                                if WordSet[histWord] and not MatchUsedWords[histWord] then
                                    MarkExternalWordUsed(histWord, "UI")
                                elseif #histWord >= 4 and #LastDetectedPrompt >= 1
                                    and EndsWith(histWord, LastDetectedPrompt)
                                    and Learned.AbsorbOpponentWord then
                                    if Learned.AbsorbOpponentWord(histWord) then
                                        MarkExternalWordUsed(histWord, "UI")
                                    end
                                end
                            end
                        end
                    end
                end
            end
            task.wait(seatedInMatch and 0.35 or 1.0)
        end
    end)
end

-- // 9D. ANTI-AFK OTOMATIS (ANTI IDLE KICK ROBLOX & ANTI AFK IN-GAME SAAT AUTO-TYPE) //
local function StartAntiAfk()
    local localPlayer = Players.LocalPlayer
    if not localPlayer then return end

    local shiftToggle = false

    TriggerAntiAfkPulse = function(allowKey)
        if IsDestroyed then return end

        -- 1. VirtualUser di koordinat layar acak (bukan 0,0) untuk reset idle timer Roblox
        if VirtualUser then
            pcall(function()
                local cam = workspace and workspace.CurrentCamera
                local vp = cam and cam.ViewportSize or Vector2.new(800, 600)
                local rx = math.random(20, math.max(21, math.floor(vp.X) - 20))
                local ry = math.random(20, math.max(21, math.floor(vp.Y) - 20))
                VirtualUser:CaptureController()
                VirtualUser:ClickButton2(Vector2.new(rx, ry))
            end)
        end

        -- 2. Sinyal gerak mouse ringan (selalu aman, tidak mengganggu TextBox/karakter, memicu UserInputService.InputChanged)
        SendMouseJitter()

        -- 3. Sinyal tombol aman (LeftShift/RightShift tidak mengetik huruf & tidak membuat karakter berdiri/lompat)
        -- memicu UserInputService.InputBegan & InputEnded saat tidak sedang fokus TextBox
        local canSendKey = (allowKey ~= false)
        if canSendKey and VirtualInputManager and not UserInputService:GetFocusedTextBox() then
            shiftToggle = not shiftToggle
            local safeKey = shiftToggle and Enum.KeyCode.LeftShift or Enum.KeyCode.RightShift
            pcall(function()
                VirtualInputManager:SendKeyEvent(true, safeKey, false, game)
                task.wait(0.035)
                VirtualInputManager:SendKeyEvent(false, safeKey, false, game)
            end)
        end
    end

    -- 1. Nonaktifkan koneksi Idled bawaan jika executor mendukung getconnections
    if typeof(getconnections) == "function" then
        pcall(function()
            for _, conn in ipairs(getconnections(localPlayer.Idled)) do
                if conn and conn.Disable then
                    pcall(function()
                        conn:Disable()
                    end)
                end
            end
        end)
    end

    -- 2. Tangkap event Roblox Idled langsung agar tidak kena kick 20 menit
    pcall(function()
        TrackConnection(localPlayer.Idled:Connect(function()
            TriggerAntiAfkPulse(not IsAutoTyping)
        end))
    end)

    -- 3. Detak berkala tiap 12-18 detik untuk mencegah deteksi AFK dari script game Sambung Kata
    -- (aktif baik saat menunggu giliran maupun saat Auto-Type NRM / FST menyala)
    task.spawn(function()
        while not IsDestroyed do
            local waitTime = CONFIG.ANTI_AFK_MIN_INTERVAL
                + math.random() * (CONFIG.ANTI_AFK_MAX_INTERVAL - CONFIG.ANTI_AFK_MIN_INTERVAL)
            local elapsed = 0
            while elapsed < waitTime and not IsDestroyed do
                task.wait(1)
                elapsed += 1
            end
            if IsDestroyed then break end
            TriggerAntiAfkPulse(not IsAutoTyping)
        end
    end)

    -- 4. AUTO-DISMISS POPUP AFK IN-GAME (lapisan tambahan jika game memunculkan tombol konfirmasi AFK)
    local function ExtractCleanText(obj)
        local parts = {}
        if (obj:IsA("TextButton") or obj:IsA("TextLabel")) and typeof(obj.Text) == "string" and #obj.Text > 0 then
            table.insert(parts, obj.Text)
        end
        for _, desc in ipairs(obj:GetDescendants()) do
            if (desc:IsA("TextLabel") or desc:IsA("TextButton")) and desc.Visible then
                if typeof(desc.Text) == "string" and #desc.Text > 0 then
                    table.insert(parts, desc.Text)
                end
            end
        end
        local joined = string.lower(table.concat(parts, " "))
        joined = string.gsub(joined, "<[^>]+>", "")
        return string.match(joined, "^%s*(.-)%s*$") or ""
    end

    local function ContainerMentionsAfk(btn, playerGui)
        local containers = { btn.Parent, btn.Parent and btn.Parent.Parent }
        for _, c in ipairs(containers) do
            if c and c ~= playerGui and not c:IsA("ScreenGui") then
                for _, desc in ipairs(c:GetDescendants()) do
                    if desc:IsA("TextLabel") and desc.Visible then
                        local t = string.lower((string.gsub(desc.Text or "", "<[^>]+>", "")))
                        if string.find(t, "afk", 1, true)
                            or string.find(t, "idle", 1, true)
                            or string.find(t, "inactive", 1, true)
                            or string.find(t, "still there", 1, true)
                            or string.find(t, "are you there", 1, true)
                            or string.find(t, "masih ada", 1, true)
                            or string.find(t, "masih main", 1, true)
                            or string.find(t, "tertidur", 1, true) then
                            return true
                        end
                    end
                end
            end
        end
        return false
    end

    local function DismissAfkPopupButton(btn)
        ClickGuiButton(btn)
        if VirtualInputManager then
            pcall(function()
                local pos = btn.AbsolutePosition
                local sz = btn.AbsoluteSize
                if pos and sz and sz.X > 0 and sz.Y > 0 then
                    local insetY = 0
                    if GuiService then
                        local okInset, topLeft = pcall(function()
                            return GuiService:GetGuiInset()
                        end)
                        if okInset and topLeft then
                            insetY = topLeft.Y
                        end
                    end
                    local cx = math.floor(pos.X + sz.X * 0.5)
                    local cy = math.floor(pos.Y + sz.Y * 0.5 + insetY)
                    VirtualInputManager:SendMouseMoveEvent(cx, cy, game)
                    task.wait(0.02)
                    VirtualInputManager:SendMouseButtonEvent(cx, cy, 0, true, game, 1)
                    task.wait(0.04)
                    VirtualInputManager:SendMouseButtonEvent(cx, cy, 0, false, game, 1)
                end
            end)
        end
    end

    task.spawn(function()
        local playerGui = localPlayer:WaitForChild("PlayerGui")
        while not IsDestroyed do
            pcall(function()
                for _, obj in ipairs(ProEngine.GetGuiDescendants(playerGui)) do
                    if (obj:IsA("TextButton") or obj:IsA("ImageButton"))
                        and not obj:IsDescendantOf(ScreenGui)
                        and obj.Active
                        and IsInstanceVisible(obj, playerGui) then
                        local txt = ExtractCleanText(obj)
                        local isDirectAfkBtn = (txt == "i'm here" or txt == "im here" or txt == "i am here"
                            or txt == "not afk" or txt == "tidak afk" or txt == "unafk" or txt == "un-afk"
                            or txt == "saya di sini" or txt == "masih di sini" or txt == "masih main"
                            or txt == "aktif" or txt == "hadir"
                            or string.find(txt, "i'm here", 1, true)
                            or string.find(txt, "im here", 1, true)
                            or string.find(txt, "not afk", 1, true)
                            or string.find(txt, "tidak afk", 1, true)
                            or string.find(txt, "masih main", 1, true))

                        local isGenericConfirm = (txt == "ok" or txt == "yes" or txt == "ya"
                            or txt == "confirm" or txt == "continue" or txt == "lanjut"
                            or txt == "stay" or txt == "resume" or txt == "kembali" or txt == "dismiss")

                        if isDirectAfkBtn or (isGenericConfirm and ContainerMentionsAfk(obj, playerGui)) then
                            DismissAfkPopupButton(obj)
                            SetStatus("Anti-AFK: Popup ditutup!", COLORS.ACCENT)
                            break
                        end
                    end
                end
            end)
            task.wait(2.5)
        end
    end)
end

-- // 9E. AUTO-SEAT (OTOMATIS CARI KURSI, FILTER JOIN vs SPECTATE, LEAVE 1 MENIT & AUTO-RESET) //
local function StartAutoSeatLoop()
    local localPlayer = Players.LocalPlayer
    if not localPlayer then return end

    local AvoidTables = {} -- Daftar posisi meja yang baru ditinggalkan (cooldown 50 detik agar tidak balik ke meja yang sama)
    local IsInActiveMatchLock -- Forward declaration agar TryJoinBestFromTableList bisa memanggilnya dengan aman

    local function ContainsSpectateText(rawStr)
        if typeof(rawStr) ~= "string" or #rawStr == 0 then return false end
        local s = string.lower(rawStr)
        return string.find(s, "spectat", 1, true) ~= nil
            or string.find(s, "tonton", 1, true) ~= nil
            or string.find(s, "nonton", 1, true) ~= nil
            or string.find(s, "penonton", 1, true) ~= nil
            or string.find(s, "watch", 1, true) ~= nil
            or string.find(s, "observe", 1, true) ~= nil
            or string.find(s, "view", 1, true) ~= nil
            or string.find(s, "lihat", 1, true) ~= nil
            or string.find(s, "intip", 1, true) ~= nil
    end

    local function IsTableAvoided(pos)
        local now = os.clock()
        for i = #AvoidTables, 1, -1 do
            local item = AvoidTables[i]
            if now >= item.untilTime then
                table.remove(AvoidTables, i)
            elseif (pos - item.pos).Magnitude <= 16 then
                return true
            end
        end
        return false
    end

    local function MarkTableAvoided(pos, duration)
        if not pos then return end
        table.insert(AvoidTables, { pos = pos, untilTime = os.clock() + (duration or 50) })
    end

    local function ContainsDecorativeSeatKeyword(rawStr)
        if typeof(rawStr) ~= "string" or #rawStr == 0 then return false end
        local s = string.lower(rawStr)
        return string.find(s, "swing", 1, true) ~= nil
            or string.find(s, "ayun", 1, true) ~= nil
            or string.find(s, "hammock", 1, true) ~= nil
            or string.find(s, "rope", 1, true) ~= nil
            or string.find(s, "tali", 1, true) ~= nil
            or string.find(s, "gantung", 1, true) ~= nil
            or string.find(s, "water", 1, true) ~= nil
            or string.find(s, "kolam", 1, true) ~= nil
            or string.find(s, "pond", 1, true) ~= nil
            or string.find(s, "pool", 1, true) ~= nil
            or string.find(s, "lake", 1, true) ~= nil
            or string.find(s, "danau", 1, true) ~= nil
            or string.find(s, "river", 1, true) ~= nil
            or string.find(s, "sungai", 1, true) ~= nil
            or string.find(s, "fountain", 1, true) ~= nil
            or string.find(s, "lotus", 1, true) ~= nil
            or string.find(s, "teratai", 1, true) ~= nil
            or string.find(s, "frog", 1, true) ~= nil
            or string.find(s, "kodok", 1, true) ~= nil
            or string.find(s, "katak", 1, true) ~= nil
            or string.find(s, "bench", 1, true) ~= nil
            or string.find(s, "bangku", 1, true) ~= nil
            or string.find(s, "decor", 1, true) ~= nil
            or string.find(s, "dekor", 1, true) ~= nil
            or string.find(s, "lounge", 1, true) ~= nil
            or string.find(s, "relax", 1, true) ~= nil
            or string.find(s, "park", 1, true) ~= nil
            or string.find(s, "taman", 1, true) ~= nil
            or string.find(s, "garden", 1, true) ~= nil
            or string.find(s, "rock", 1, true) ~= nil
            or string.find(s, "batu", 1, true) ~= nil
            or string.find(s, "stone", 1, true) ~= nil
            or string.find(s, "dock", 1, true) ~= nil
            or string.find(s, "pier", 1, true) ~= nil
            or string.find(s, "bridge", 1, true) ~= nil
            or string.find(s, "jembatan", 1, true) ~= nil
            or string.find(s, "sofa", 1, true) ~= nil
            or string.find(s, "couch", 1, true) ~= nil
            or string.find(s, "gazebo", 1, true) ~= nil
            or string.find(s, "picnic", 1, true) ~= nil
            or string.find(s, "arena", 1, true) ~= nil
            or string.find(s, "bamboo", 1, true) ~= nil
            or string.find(s, "bambu", 1, true) ~= nil
            or string.find(s, "clash", 1, true) ~= nil
            or string.find(s, "bleacher", 1, true) ~= nil
            or string.find(s, "tribun", 1, true) ~= nil
            or string.find(s, "audience", 1, true) ~= nil
            or string.find(s, "crowd", 1, true) ~= nil
            or string.find(s, "cushion", 1, true) ~= nil
            or string.find(s, "bantal", 1, true) ~= nil
            or string.find(s, "grandstand", 1, true) ~= nil
            or string.find(s, "stands", 1, true) ~= nil
            or string.find(s, "shop", 1, true) ~= nil
            or string.find(s, "store", 1, true) ~= nil
            or string.find(s, "afk", 1, true) ~= nil
    end

    -- Deteksi ayunan berbasis fisika (kursi tidak di-anchor atau punya Rope/Rod/Spring/Hinge/BallSocketConstraint)
    local function IsSwingOrPhysicsSeat(seat)
        if not seat then return true end
        local okAnch, anchored = pcall(function() return seat.Anchored end)
        if okAnch and anchored == false then
            return true
        end
        local function HasSwingConstraint(container)
            if not container or container == workspace then return false end
            for _, d in ipairs(container:GetDescendants()) do
                if d:IsA("RopeConstraint") or d:IsA("RodConstraint")
                    or d:IsA("SpringConstraint") or d:IsA("HingeConstraint")
                    or d:IsA("BallSocketConstraint") then
                    return true
                end
            end
            return false
        end
        if HasSwingConstraint(seat) then
            return true
        end
        local p = seat.Parent
        if p and p ~= workspace and p:IsA("Model") and HasSwingConstraint(p) then
            return true
        end
        return false
    end

    -- Cache statis objek Map (WaterParts, AllSeats, TableDisplays) agar TIDAK spam workspace:GetDescendants() tiap 2 detik!
    local wsCache = {
        waters = nil, watersAt = 0,
        seats = nil, seatsAt = 0,
        displays = nil, displaysAt = 0,
    }

    local function CollectWaterParts()
        local now = os.clock()
        if wsCache.waters and (now - wsCache.watersAt) < 120 then
            return wsCache.waters
        end
        local waters = {}
        for _, obj in ipairs(workspace:GetDescendants()) do
            if obj:IsA("BasePart") then
                local isWaterMat = (obj.Material == Enum.Material.Water)
                local n = string.lower(obj.Name or "")
                if isWaterMat
                    or string.find(n, "water", 1, true)
                    or string.find(n, "kolam", 1, true)
                    or string.find(n, "pond", 1, true)
                    or string.find(n, "pool", 1, true)
                    or string.find(n, "river", 1, true)
                    or string.find(n, "sungai", 1, true)
                    or string.find(n, "lotus", 1, true)
                    or string.find(n, "teratai", 1, true)
                    or string.find(n, "frog", 1, true)
                    or string.find(n, "kodok", 1, true) then
                    table.insert(waters, obj)
                end
            end
        end
        wsCache.waters = waters
        wsCache.watersAt = now
        return waters
    end

    local function IsSeatNearWater(seat, waterParts)
        if not seat or not waterParts or #waterParts == 0 then return false end
        local pos = seat.Position
        for _, wp in ipairs(waterParts) do
            if wp and wp.Parent then
                local okDist, near = pcall(function()
                    local half = wp.Size * 0.5
                    local dx = math.max(0, math.abs(pos.X - wp.Position.X) - half.X)
                    local dy = math.max(0, math.abs(pos.Y - wp.Position.Y) - half.Y)
                    local dz = math.max(0, math.abs(pos.Z - wp.Position.Z) - half.Z)
                    local dist = math.sqrt(dx * dx + dy * dy + dz * dz)
                    return dist <= 11
                end)
                if okDist and near then
                    return true
                end
            end
        end
        return false
    end

    local function IsValidMatchSeat(seat, ignoreAvoid, waterParts)
        if not seat or not seat.Parent then return false end
        if not (seat:IsA("Seat") or seat:IsA("VehicleSeat")) then return false end
        if seat.Disabled or seat.Occupant ~= nil then return false end
        local pos = seat.Position
        if pos.Y < -50 then return false end
        if not ignoreAvoid and IsTableAvoided(pos) then return false end
        -- KETAT: Tolak ayunan (unanchored / RopeConstraint / nama ayunan) & kursi dekorasi/kolam/air/spectate!
        if IsSwingOrPhysicsSeat(seat) then
            return false
        end
        local fullLower = string.lower(seat:GetFullName())
        if ContainsSpectateText(fullLower) or ContainsDecorativeSeatKeyword(fullLower) then
            return false
        end
        if waterParts and IsSeatNearWater(seat, waterParts) then
            return false
        end
        return true
    end

    local function CollectAllSeats()
        local now = os.clock()
        if wsCache.seats and (now - wsCache.seatsAt) < 45 then
            local valid = {}
            for _, s in ipairs(wsCache.seats) do
                if s and s.Parent and not s.Disabled then
                    table.insert(valid, s)
                end
            end
            if #valid > 0 then
                return valid
            end
        end
        local allSeats = {}
        for _, obj in ipairs(workspace:GetDescendants()) do
            if (obj:IsA("Seat") or obj:IsA("VehicleSeat")) and not obj.Disabled and obj.Position.Y >= -50 then
                table.insert(allSeats, obj)
            end
        end
        wsCache.seats = allSeats
        wsCache.seatsAt = now
        return allSeats
    end

    local function CollectTableDisplays()
        local now = os.clock()
        if wsCache.displays and (now - wsCache.displaysAt) < 30 then
            return wsCache.displays
        end
        local list = {}
        for _, obj in ipairs(workspace:GetDescendants()) do
            if obj:IsA("ProximityPrompt") or obj:IsA("BillboardGui") or obj:IsA("SurfaceGui") then
                table.insert(list, obj)
            end
        end
        wsCache.displays = list
        wsCache.displaysAt = now
        return list
    end

    local function GetSeatTableRoot(seat)
        if not seat or not seat.Parent then return nil end
        local root = seat.Parent
        if root and root.Parent and root.Parent ~= workspace then
            local pName = string.lower(root.Name or "")
            if string.find(pName, "chair", 1, true) or string.find(pName, "seat", 1, true)
                or string.find(pName, "kursi", 1, true) or string.find(pName, "seats", 1, true) then
                root = root.Parent
            end
        end
        if root == workspace then return nil end
        return root
    end

    local function CountNearbyOccupiedSeats(targetSeat, allSeats, radius)
        local occupied = 0
        local totalNearby = 0
        local myChar = localPlayer.Character
        local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")

        -- 1. Utamakan kursi yang berada di dalam MODEL MEJA yang sama (bebas bocor dari meja sebelah!)
        local tableRoot = GetSeatTableRoot(targetSeat)
        if tableRoot then
            local sameModelSeats = 0
            local sameModelOccupied = 0
            for _, other in ipairs(allSeats) do
                if other ~= targetSeat and other:IsDescendantOf(tableRoot) then
                    sameModelSeats += 1
                    if other.Occupant ~= nil and other.Occupant ~= myHum then
                        sameModelOccupied += 1
                    end
                end
            end
            if sameModelSeats >= 1 and sameModelSeats <= 11 then
                return sameModelOccupied, sameModelSeats
            end
        end

        -- 2. Fallback jarak ketat (maks 16 stud) agar tidak pernah menghitung pemain di meja tetangga!
        local tightRadius = math.min(radius or 16, 16)
        for _, other in ipairs(allSeats) do
            if other ~= targetSeat and (other.Position - targetSeat.Position).Magnitude <= tightRadius then
                totalNearby += 1
                if other.Occupant ~= nil and other.Occupant ~= myHum then
                    occupied += 1
                end
            end
        end
        return occupied, totalNearby
    end

    -- Skoring prioritas kapasitas meja:
    -- 1. 1vs1 (2 orang) > 2. Bertiga (3 orang) > 3. Berempat (4 orang) > 4. Meja Tim (2v2) > 5. Meja Besar 8 orang (opsi terakhir!)
    local function GetTablePriorityTier(capacity, isTeamTable)
        if isTeamTable then
            return 4, 110, "Tim"
        end
        if capacity == 2 then
            return 1, 480, "1v1"
        elseif capacity == 3 then
            return 2, 360, "3P"
        elseif capacity == 4 then
            return 3, 240, "4P"
        elseif capacity and capacity >= 5 then
            return 5, 30, "8P"
        end
        return 4, 80, "Meja"
    end

    local function ComputeTablePriorityScore(waitingCount, capacity, isTeamTable, dist)
        local tier, capBonus, tierLabel = GetTablePriorityTier(capacity, isTeamTable)
        local score = 0
        if waitingCount and waitingCount > 0 then
            -- Meja terbuka yang SUDAH ada pemain menunggu selalu diprioritaskan di atas meja kosong 0/x
            score = 1000 + capBonus
            if tier == 1 then
                score += 140 -- 1v1 ada lawan (1/2) = langsung mulai!
            elseif tier == 2 then
                score += math.min(waitingCount, 2) * 40
            elseif tier == 3 then
                score += math.min(waitingCount, 3) * 35
            elseif tier == 4 then
                score += math.min(waitingCount, 3) * 30
            else
                score += math.min(waitingCount, 5) * 12 -- Meja besar 8 orang tetap di bawah 1v1/3P/4P
            end
        else
            -- Meja kosong 0/x: tetap ikuti urutan 1v1 > 3P > 4P > Tim > 8P
            score = 200 + capBonus
        end
        -- Penalti jarak ringan hanya untuk tie-breaker di kelas yang sama (tidak boleh mengalahkan prioritas ukuran meja)
        score -= math.min((dist or 0) * 0.25, 95)
        return score, tier, tierLabel
    end

    -- Deteksi apakah meja dari kursi ini SUDAH MULAI atau TERKONFIRMASI sebagai meja pertandingan (1v1, 3P, 4P, Tim, atau 8P)
    local function InspectTableStatus(seat)
        local inProgress = false
        local waitingCount = 0
        local isOpenLobby = false
        local isConfirmedMatch = false
        local tableCapacity = 0
        local isSpectateOrArena = false
        local isTeamTable = false
        if not seat or not seat.Parent then
            return true, 0, false, false, 0, false, false
        end

        local seatPos = seat.Position
        local tableRoot = GetSeatTableRoot(seat)
        local foundOwnRatio = false

        local fullLower = string.lower(seat:GetFullName())
        if string.find(fullLower, "2v2", 1, true) or string.find(fullLower, "team", 1, true)
            or string.find(fullLower, "tim", 1, true) or string.find(fullLower, "duo", 1, true) then
            isTeamTable = true
        end
        if string.find(fullLower, "match", 1, true)
            or string.find(fullLower, "game", 1, true)
            or string.find(fullLower, "table", 1, true)
            or string.find(fullLower, "meja", 1, true)
            or string.find(fullLower, "2v2", 1, true)
            or string.find(fullLower, "duo", 1, true)
            or string.find(fullLower, "classic", 1, true)
            or string.find(fullLower, "circle", 1, true)
            or string.find(fullLower, "lingkaran", 1, true) then
            isConfirmedMatch = true
        end

        local function CheckTextStatus(rawText)
            if typeof(rawText) ~= "string" or #rawText == 0 then return end
            local stripped = string.gsub(rawText, "<[^>]+>", "")
            local lt = string.lower((string.match(stripped, "^%s*(.-)%s*$") or ""))
            if #lt == 0 then return end

            -- Tolak area Arena Bamboo Clash & papan Spectate penonton!
            if ContainsSpectateText(lt)
                or string.find(lt, "bamboo", 1, true)
                or string.find(lt, "clash", 1, true)
                or string.find(lt, "in the arena", 1, true)
                or string.find(lt, "di arena", 1, true) then
                inProgress = true
                isSpectateOrArena = true
                return
            end

            if string.find(lt, "2v2", 1, true) or string.find(lt, "2 vs 2", 1, true)
                or string.find(lt, "team", 1, true) or string.find(lt, " tim", 1, true)
                or string.find(lt, "tim ", 1, true) or string.find(lt, "duo", 1, true) then
                isTeamTable = true
                isConfirmedMatch = true
            end

            if string.find(lt, "1v1", 1, true) or string.find(lt, "1 vs 1", 1, true)
                or string.find(lt, "join", 1, true)
                or string.find(lt, "gabung", 1, true) or string.find(lt, "match", 1, true)
                or string.find(lt, "pemain", 1, true)
                or string.find(lt, "player", 1, true) then
                isConfirmedMatch = true
                if (string.find(lt, "1v1", 1, true) or string.find(lt, "1 vs 1", 1, true)) and tableCapacity == 0 then
                    tableCapacity = 2
                end
            end

            -- Cek rasio pemain X/Y (contoh: 0/2, 1/2, 1/3, 1/4, 2/2, 0/8)
            local curStr, maxStr = string.match(lt, "(%d+)%s*/%s*(%d+)")
            if curStr and maxStr then
                local curN = tonumber(curStr) or 0
                local maxN = tonumber(maxStr) or 0
                if maxN >= 2 and maxN <= 12 then
                    isConfirmedMatch = true
                    foundOwnRatio = true
                    tableCapacity = math.max(tableCapacity, maxN)
                    if curN >= maxN then
                        inProgress = true
                    elseif curN > 0 then
                        waitingCount = math.max(waitingCount, curN)
                        isOpenLobby = true
                    else
                        isOpenLobby = true
                    end
                end
            end

            -- Cek timer pertandingan berjalan seperti "2:29", "1:15", "0:48" (bukan countdown mulai singkat)
            local minStr, secStr = string.match(lt, "(%d+)%s*:%s*(%d%d)")
            if minStr and secStr then
                local mins = tonumber(minStr) or 0
                local secs = tonumber(secStr) or 0
                local isStartingSoon = string.find(lt, "start", 1, true) or string.find(lt, "mulai", 1, true)
                if not isStartingSoon and (mins >= 1 or secs > 15) then
                    inProgress = true
                end
            end

            if string.find(lt, "in progress", 1, true)
                or string.find(lt, "sedang main", 1, true)
                or string.find(lt, "berlangsung", 1, true)
                or string.find(lt, "playing", 1, true)
                or string.find(lt, "round ", 1, true)
                or string.find(lt, "ronde ", 1, true) then
                inProgress = true
            end
        end

        -- 1. Pindai di dalam model meja itu sendiri
        if tableRoot and tableRoot ~= workspace then
            for _, obj in ipairs(tableRoot:GetDescendants()) do
                if obj:IsA("ProximityPrompt") and obj.Enabled then
                    local pTxt = (obj.ActionText or "") .. " " .. (obj.ObjectText or "") .. " " .. (obj.Name or "")
                    if ContainsSpectateText(pTxt) then
                        inProgress = true
                        isSpectateOrArena = true
                        break
                    end
                elseif obj:IsA("TextLabel") and obj.Visible then
                    CheckTextStatus(obj.Text)
                end
            end
        end

        -- 2. Jika model meja sendiri BELUM punya display rasio X/Y, cek HANYA display/prompt TERDEKAT (anti bocor meja sebelah!)
        if not inProgress and not foundOwnRatio then
            local closestGui = nil
            local closestGuiDist = 18.5
            for _, obj in ipairs(CollectTableDisplays()) do
                if not obj or not obj.Parent then continue end
                if obj:IsA("ProximityPrompt") and obj.Enabled then
                    local parentPart = obj.Parent
                    local pPos = nil
                    if parentPart and parentPart:IsA("BasePart") then
                        pPos = parentPart.Position
                    elseif parentPart and parentPart:IsA("Attachment") then
                        pPos = parentPart.WorldPosition
                    elseif parentPart and parentPart:IsA("Model") and parentPart.PrimaryPart then
                        pPos = parentPart.PrimaryPart.Position
                    end
                    if pPos and (pPos - seatPos).Magnitude <= 11 then
                        local pTxt = (obj.ActionText or "") .. " " .. (obj.ObjectText or "") .. " " .. (obj.Name or "")
                        if ContainsSpectateText(pTxt) then
                            inProgress = true
                            isSpectateOrArena = true
                            break
                        end
                    end
                elseif (obj:IsA("BillboardGui") or obj:IsA("SurfaceGui")) and obj.Enabled then
                    local adornee = obj.Adornee or obj.Parent
                    local gPos = nil
                    if adornee and adornee:IsA("BasePart") then
                        gPos = adornee.Position
                    elseif adornee and adornee:IsA("Attachment") then
                        gPos = adornee.WorldPosition
                    elseif adornee and adornee:IsA("Model") and adornee.PrimaryPart then
                        gPos = adornee.PrimaryPart.Position
                    end
                    if gPos then
                        local d = (gPos - seatPos).Magnitude
                        if d < closestGuiDist then
                            closestGuiDist = d
                            closestGui = obj
                        end
                    end
                end
            end
            if not inProgress and closestGui then
                for _, child in ipairs(closestGui:GetDescendants()) do
                    if child:IsA("TextLabel") and child.Visible then
                        CheckTextStatus(child.Text)
                        if inProgress then break end
                    end
                end
            end
        end

        return inProgress, waitingCount, isOpenLobby, isConfirmedMatch, tableCapacity, isSpectateOrArena, isTeamTable
    end

    local function FindBestAvailableSeat(rootPart, avoidSeat, ignoreAvoid, avoidPos)
        local allSeats = CollectAllSeats()
        local waterParts = CollectWaterParts()
        local maxDist = SleepModeEnabled and 5000 or 650
        local bestSeat = nil
        local bestMeta = nil
        local bestScore = -1e9

        local avoidRoot = avoidSeat and GetSeatTableRoot(avoidSeat) or nil
        for _, seat in ipairs(allSeats) do
            local sameAvoidRoot = (avoidRoot ~= nil) and seat:IsDescendantOf(avoidRoot)
            local tooCloseToAvoid = (avoidPos ~= nil) and ((seat.Position - avoidPos).Magnitude <= 16)
            if seat ~= avoidSeat and not sameAvoidRoot and not tooCloseToAvoid and IsValidMatchSeat(seat, ignoreAvoid, waterParts) then
                local dist = (seat.Position - rootPart.Position).Magnitude
                if dist <= maxDist then
                    -- WAJIB lewati meja yang SUDAH MULAI (ada timer 2:29 / Spectate / Lihat Pertandingan / penuh)!
                    local inProgress, waitingCount, isOpenLobby, isConfirmedMatch, tableCapacity, _, isTeamTable = InspectTableStatus(seat)
                    if not inProgress then
                        local occupiedNeighbors, totalNeighbors = CountNearbyOccupiedSeats(seat, allSeats, 32)
                        -- Klaster kursi 2 / 3 / 4 / 8 orang yang bukan ayunan & bukan area air dianggap meja match valid
                        local isArenaCluster = (totalNeighbors >= 1)
                        if isConfirmedMatch or isOpenLobby or isArenaCluster then
                            local effWaiting = math.max(waitingCount, occupiedNeighbors)
                            local effCap = (tableCapacity > 0) and tableCapacity or (totalNeighbors + 1)
                            if effCap < 2 or effWaiting < effCap then
                                local score, tier, tierLabel = ComputeTablePriorityScore(effWaiting, effCap, isTeamTable, dist)
                                if score > bestScore then
                                    bestScore = score
                                    bestSeat = seat
                                    bestMeta = {
                                        waiting = effWaiting,
                                        capacity = effCap,
                                        isTeam = isTeamTable,
                                        tier = tier,
                                        tierLabel = tierLabel,
                                        label = tierLabel .. " (" .. tostring(effWaiting) .. "/" .. tostring(effCap) .. ")",
                                        score = score,
                                        seat = seat,
                                        fromList = false,
                                    }
                                end
                            end
                        end
                    end
                end
            end
        end

        -- Jika semua meja kosong sedang kena cooldown avoid, lakukan 1 kali fallback agar tidak menganggur
        if not bestSeat and not ignoreAvoid and #AvoidTables > 0 then
            return FindBestAvailableSeat(rootPart, avoidSeat, true, avoidPos)
        end

        return bestSeat, bestMeta, allSeats
    end

    local function GetButtonCombinedText(btn)
        local parts = {}
        if btn:IsA("TextButton") and typeof(btn.Text) == "string" and #btn.Text > 0 then
            table.insert(parts, btn.Text)
        end
        for _, desc in ipairs(btn:GetDescendants()) do
            if (desc:IsA("TextLabel") or desc:IsA("TextButton")) and desc.Visible then
                if typeof(desc.Text) == "string" and #desc.Text > 0 then
                    table.insert(parts, desc.Text)
                end
            end
        end
        local joined = string.lower(table.concat(parts, " "))
        joined = string.gsub(joined, "<[^>]+>", "")
        joined = string.match(joined, "^%s*(.-)%s*$") or ""
        return joined
    end

    local function ClickJoinButton(btn)
        if not btn or not btn.Parent then return false end
        -- 1. Fire semua event sinyal Lua tombol
        ClickGuiButton(btn)
        -- 2. Klik nyata via VirtualInputManager di tengah tombol (untuk game yang memakai InputBegan / TouchTap)
        if VirtualInputManager then
            pcall(function()
                local pos = btn.AbsolutePosition
                local sz = btn.AbsoluteSize
                if pos and sz and sz.X > 0 and sz.Y > 0 then
                    local insetY = 0
                    local ancGui = btn:FindFirstAncestorOfClass("ScreenGui")
                    local ignoreInset = ancGui and ancGui.IgnoreGuiInset == true
                    if not ignoreInset and GuiService then
                        local okInset, topLeft = pcall(function()
                            return GuiService:GetGuiInset()
                        end)
                        if okInset and topLeft then
                            insetY = topLeft.Y
                        end
                    end
                    local cx = math.floor(pos.X + sz.X * 0.5)
                    local cy = math.floor(pos.Y + sz.Y * 0.5 + insetY)
                    VirtualInputManager:SendMouseMoveEvent(cx, cy, game)
                    task.wait(0.02)
                    VirtualInputManager:SendMouseButtonEvent(cx, cy, 0, true, game, 1)
                    task.wait(0.04)
                    VirtualInputManager:SendMouseButtonEvent(cx, cy, 0, false, game, 1)
                end
            end)
        end
        return true
    end

    local function ScoreJoinButton(btn)
        local txt = GetButtonCombinedText(btn)
        local nameLower = string.lower(btn.Name or "")
        local parentName = btn.Parent and string.lower(btn.Parent.Name or "") or ""
        local fullLower = string.lower(btn:GetFullName())

        -- KETAT: Tolak SEMUA tombol menonton / spectate / full / sedang main / keluar / toko / VIP
        if ContainsSpectateText(txt) or ContainsSpectateText(nameLower) or ContainsSpectateText(parentName)
            or string.find(txt, "full", 1, true) or string.find(txt, "penuh", 1, true)
            or string.find(txt, "in progress", 1, true) or string.find(txt, "sedang main", 1, true)
            or string.find(txt, "berlangsung", 1, true)
            or string.find(txt, "leave", 1, true) or string.find(txt, "keluar", 1, true)
            or string.find(txt, "exit", 1, true) or string.find(txt, "cancel", 1, true)
            or string.find(txt, "batal", 1, true) or string.find(txt, "stand", 1, true)
            or string.find(txt, "berdiri", 1, true) or string.find(txt, "shop", 1, true)
            or string.find(txt, "store", 1, true) or string.find(txt, "vip", 1, true)
            or string.find(txt, "group", 1, true) or string.find(txt, "discord", 1, true)
            or string.find(txt, "buy", 1, true) or string.find(txt, "beli", 1, true)
            or string.find(txt, "robux", 1, true)
            or string.find(fullLower, "shop", 1, true) or string.find(fullLower, "store", 1, true)
            or string.find(fullLower, "server", 1, true) then
            return -1
        end

        -- Cocok persis teks tombol Join / Duduk / Sit / Gabung
        if txt == "join" or txt == "duduk" or txt == "sit" or txt == "gabung"
            or txt == "join table" or txt == "join game" or txt == "join match"
            or txt == "join seat" or txt == "masuk" then
            return 130
        end

        if string.find(txt, "join", 1, true) or string.find(txt, "duduk", 1, true)
            or string.find(txt, "gabung", 1, true) or string.find(txt, "sit", 1, true) then
            return 95
        end

        -- Hanya terima berdasarkan nama tombol jika teksnya kosong (misal tombol ikon) & bukan spectate
        if #txt == 0 and (string.find(nameLower, "join", 1, true) or string.find(nameLower, "duduk", 1, true)
            or string.find(nameLower, "sitbtn", 1, true) or nameLower == "sit"
            or string.find(nameLower, "gabung", 1, true)) then
            return 70
        end

        return -1
    end

    local function FindAndClickLeaveButton(playerGui)
        if not playerGui then return false end
        local bestBtn = nil
        local bestScore = -1

        for _, obj in ipairs(ProEngine.GetGuiDescendants(playerGui)) do
            if (obj:IsA("TextButton") or obj:IsA("ImageButton"))
                and not obj:IsDescendantOf(ScreenGui)
                and obj.Active
                and IsInstanceVisible(obj, playerGui) then
                local sz = obj.AbsoluteSize
                if sz.X >= 20 and sz.Y >= 16 then
                    local txt = GetButtonCombinedText(obj)
                    local nameLower = string.lower(obj.Name or "")
                    local sc = -1

                    -- Jangan klik tombol keluar Roblox / menu pengaturan / batal
                    if not string.find(txt, "roblox", 1, true)
                        and not string.find(txt, "cancel", 1, true)
                        and not string.find(txt, "batal", 1, true) then
                        if txt == "leave" or txt == "leave table" or txt == "leave seat"
                            or txt == "leave match" or txt == "keluar" or txt == "berdiri"
                            or txt == "stand" or txt == "stand up" then
                            sc = 120
                        elseif string.find(txt, "leave", 1, true) or string.find(txt, "keluar", 1, true)
                            or string.find(txt, "berdiri", 1, true) or string.find(txt, "stand", 1, true) then
                            sc = 90
                        elseif #txt == 0 and (string.find(nameLower, "leave", 1, true)
                            or string.find(nameLower, "keluar", 1, true)
                            or string.find(nameLower, "stand", 1, true)) then
                            sc = 70
                        end
                    end

                    if sc > bestScore then
                        bestScore = sc
                        bestBtn = obj
                    end
                end
            end
        end

        if bestBtn then
            ClickJoinButton(bestBtn)
            return true
        end
        return false
    end

    local function FindAndClickStopSpectate(playerGui)
        if not playerGui then return false end
        for _, obj in ipairs(ProEngine.GetGuiDescendants(playerGui)) do
            if (obj:IsA("TextButton") or obj:IsA("ImageButton"))
                and not obj:IsDescendantOf(ScreenGui)
                and obj.Active
                and IsInstanceVisible(obj, playerGui) then
                local txt = GetButtonCombinedText(obj)
                if (string.find(txt, "stop", 1, true) or string.find(txt, "exit", 1, true)
                    or string.find(txt, "berhenti", 1, true) or string.find(txt, "keluar", 1, true)
                    or string.find(txt, "leave", 1, true))
                    and ContainsSpectateText(txt) then
                    ClickJoinButton(obj)
                    return true
                end
            end
        end
        return false
    end

    -- // PANEL TABLE LIST KIRI ATAS: BUKA, PINDAI PRIORITAS (1v1 > 3P > 4P > TIM > 8P) & LANGSUNG KLIK JOIN //
    local function FindTableListToggleButton(playerGui)
        if not playerGui then return nil end
        local cam = workspace and workspace.CurrentCamera
        local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
        local bestBtn = nil
        local bestScore = -1

        for _, obj in ipairs(ProEngine.GetGuiDescendants(playerGui)) do
            if (obj:IsA("TextButton") or obj:IsA("ImageButton"))
                and not obj:IsDescendantOf(ScreenGui)
                and obj.Active
                and IsInstanceVisible(obj, playerGui) then
                local sz = obj.AbsoluteSize
                local pos = obj.AbsolutePosition
                if sz.X >= 36 and sz.Y >= 16 and pos.X < vp.X * 0.50 and pos.Y < vp.Y * 0.40 then
                    local txt = GetButtonCombinedText(obj)
                    local nameLower = string.lower(obj.Name or "")
                    local sc = -1
                    if string.find(txt, "table list", 1, true) or string.find(txt, "daftar meja", 1, true)
                        or string.find(txt, "list meja", 1, true) then
                        sc = 150
                    elseif string.find(nameLower, "tablelist", 1, true) or string.find(nameLower, "table_list", 1, true) then
                        sc = 130
                    elseif (string.find(txt, "table", 1, true) or string.find(txt, "meja", 1, true))
                        and not string.find(txt, "leave", 1, true)
                        and not string.find(txt, "join", 1, true)
                        and not ContainsSpectateText(txt) then
                        sc = 95
                    end
                    if sc > bestScore then
                        bestScore = sc
                        bestBtn = obj
                    end
                end
            end
        end
        return bestBtn
    end

    local function FindRowContainerForJoinButton(btn, playerGui)
        local cur = btn.Parent
        local best = cur
        for _ = 1, 5 do
            if not cur or cur == playerGui or cur:IsA("ScreenGui") or cur:IsA("ScrollingFrame") then
                break
            end
            local sz = cur:IsA("GuiObject") and cur.AbsoluteSize or nil
            if sz and sz.Y >= 18 and sz.Y <= 220 and sz.X >= 70 then
                best = cur
                -- Berhenti begitu menemukan baris yang sudah berisi rasio pemain X/Y
                local hasRatio = false
                for _, d in ipairs(cur:GetDescendants()) do
                    if d:IsA("TextLabel") and d.Visible and typeof(d.Text) == "string" then
                        if string.match(d.Text, "%d+%s*/%s*%d+") then
                            hasRatio = true
                            break
                        end
                    end
                end
                if hasRatio then
                    return cur
                end
            end
            cur = cur.Parent
        end
        return best
    end

    -- Deteksi apakah tombol berada di dalam panel "SERVER BETA" (bukan panel Table List meja!)
    local function IsButtonInServerListPanel(btn, playerGui)
        if not btn then return false end
        local fullLower = string.lower(btn:GetFullName())
        if string.find(fullLower, "server", 1, true) then
            return true
        end
        local cur = btn.Parent
        for _ = 1, 4 do
            if not cur or cur == playerGui or cur:IsA("ScreenGui") then
                break
            end
            for _, d in ipairs(cur:GetDescendants()) do
                if (d:IsA("TextLabel") or d:IsA("TextBox")) and d.Visible and typeof(d.Text) == "string" then
                    local lt = string.lower((string.gsub(d.Text, "<[^>]+>", "")))
                    if string.find(lt, "server ", 1, true)
                        or string.find(lt, "search server", 1, true)
                        or string.find(lt, "server available", 1, true)
                        or string.find(lt, "uptime:", 1, true)
                        or string.find(lt, "you are here", 1, true) then
                        return true
                    end
                    local _, maxStr = string.match(lt, "(%d+)%s*/%s*(%d+)")
                    if maxStr and (tonumber(maxStr) or 0) >= 16 then
                        return true
                    end
                end
            end
            cur = cur.Parent
        end
        return false
    end

    local function IsButtonInTableListPanel(btn, playerGui)
        if IsButtonInServerListPanel(btn, playerGui) then
            return false
        end
        local fullLower = string.lower(btn:GetFullName())
        if string.find(fullLower, "tablelist", 1, true) or string.find(fullLower, "table_list", 1, true)
            or string.find(fullLower, "tables", 1, true) or string.find(fullLower, "meja", 1, true) then
            return true
        end
        local row = FindRowContainerForJoinButton(btn, playerGui)
        if row and row ~= playerGui then
            local p = row.Parent
            if p and p:IsA("ScrollingFrame") then
                return true
            end
            for _, d in ipairs(row:GetDescendants()) do
                if d:IsA("TextLabel") and d.Visible and typeof(d.Text) == "string" then
                    local _, maxStr = string.match(d.Text, "(%d+)%s*/%s*(%d+)")
                    if maxStr and (tonumber(maxStr) or 0) <= 12 then
                        return true
                    end
                end
            end
        end
        return false
    end

    local function ScanTableListEntries(playerGui, forceFresh)
        if not playerGui then return nil, false end
        local cam = workspace and workspace.CurrentCamera
        local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
        local bestEntry = nil
        local bestScore = -1e9
        local visibleTableRowCount = 0
        local openJoinableTables = 0

        for _, obj in ipairs(ProEngine.GetGuiDescendants(playerGui, forceFresh == true)) do
            if obj:IsA("TextLabel") and not obj:IsDescendantOf(ScreenGui)
                and IsInstanceVisible(obj, playerGui) and typeof(obj.Text) == "string" then
                local pos = obj.AbsolutePosition
                local lt = string.lower(obj.Text)
                local _, maxStr = string.match(lt, "(%d+)%s*/%s*(%d+)")
                local maxVal = maxStr and (tonumber(maxStr) or 0) or 0
                if pos.X < vp.X * 0.55 and maxVal >= 2 and maxVal <= 12
                    and not string.find(lt, "server", 1, true)
                    and not string.find(lt, "uptime", 1, true)
                    and not string.find(lt, "exp", 1, true) then
                    visibleTableRowCount += 1
                end
            elseif (obj:IsA("TextButton") or obj:IsA("ImageButton"))
                and not obj:IsDescendantOf(ScreenGui)
                and obj.Active
                and IsInstanceVisible(obj, playerGui) then
                local sz = obj.AbsoluteSize
                if sz.X >= 20 and sz.Y >= 14 and ScoreJoinButton(obj) > 0 and IsButtonInTableListPanel(obj, playerGui) then
                    visibleTableRowCount += 1
                    local row = FindRowContainerForJoinButton(obj, playerGui)
                    local rowParts = {}
                    local hasOwnLeaveBtn = false
                    if row and row ~= playerGui then
                        for _, d in ipairs(row:GetDescendants()) do
                            if d:IsA("TextButton") and d ~= obj and d.Visible then
                                local dt = GetButtonCombinedText(d)
                                if string.find(dt, "leave", 1, true) or string.find(dt, "keluar", 1, true) then
                                    hasOwnLeaveBtn = true
                                    break
                                end
                            elseif (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Visible and typeof(d.Text) == "string" then
                                table.insert(rowParts, d.Text)
                            end
                        end
                    end

                    if not hasOwnLeaveBtn then
                        local rowText = string.lower(string.gsub(table.concat(rowParts, " "), "<[^>]+>", ""))
                        local blocked = ContainsSpectateText(rowText)
                            or string.find(rowText, "in progress", 1, true)
                            or string.find(rowText, "playing", 1, true)
                            or string.find(rowText, "sedang main", 1, true)
                            or string.find(rowText, "berlangsung", 1, true)
                            or string.find(rowText, "full", 1, true)
                            or string.find(rowText, "penuh", 1, true)
                            or string.find(rowText, "locked", 1, true)
                            or string.find(rowText, "terkunci", 1, true)
                            or string.find(rowText, "joined", 1, true)
                            or string.find(rowText, "your table", 1, true)
                            or string.find(rowText, "mejamu", 1, true)
                            or string.find(rowText, "bamboo", 1, true)
                            or string.find(rowText, "clash", 1, true)
                            or string.find(rowText, "in the arena", 1, true)
                            or string.find(rowText, "di arena", 1, true)
                            or string.find(rowText, "server", 1, true)
                            or string.find(rowText, "uptime", 1, true)
                            or string.find(rowText, "you are here", 1, true)

                        -- Tolak jika baris punya timer pertandingan aktif M:SS
                        if not blocked then
                            local minStr, secStr = string.match(rowText, "(%d+)%s*:%s*(%d%d)")
                            if minStr and secStr then
                                local mins = tonumber(minStr) or 0
                                local secs = tonumber(secStr) or 0
                                local isStartingSoon = string.find(rowText, "start", 1, true) or string.find(rowText, "mulai", 1, true)
                                if not isStartingSoon and (mins >= 1 or secs > 15) then
                                    blocked = true
                                end
                            end
                        end

                        if not blocked then
                            local curN, maxN = 0, 0
                            local curStr, maxStr = string.match(rowText, "(%d+)%s*/%s*(%d+)")
                            if curStr and maxStr then
                                curN = tonumber(curStr) or 0
                                maxN = tonumber(maxStr) or 0
                            end

                            local isTeam = string.find(rowText, "2v2", 1, true) ~= nil
                                or string.find(rowText, "2 vs 2", 1, true) ~= nil
                                or string.find(rowText, "team", 1, true) ~= nil
                                or string.find(rowText, " tim", 1, true) ~= nil
                                or string.find(rowText, "tim ", 1, true) ~= nil
                                or string.find(rowText, "duo", 1, true) ~= nil

                            if maxN == 0 then
                                if string.find(rowText, "1v1", 1, true) or string.find(rowText, "1 vs 1", 1, true) or string.find(rowText, "duel", 1, true) then
                                    maxN = 2
                                elseif string.find(rowText, "3p", 1, true) or string.find(rowText, "trio", 1, true) or string.find(rowText, "bertiga", 1, true) then
                                    maxN = 3
                                elseif isTeam or string.find(rowText, "4p", 1, true) or string.find(rowText, "berempat", 1, true) then
                                    maxN = 4
                                elseif string.find(rowText, "8p", 1, true) or string.find(rowText, "circle", 1, true) or string.find(rowText, "lingkaran", 1, true) then
                                    maxN = 8
                                end
                            end

                            if maxN > 12 then
                                blocked = true
                            end

                            if not blocked and (maxN < 2 or curN < maxN) then
                                openJoinableTables += 1
                                local score, tier, tierLabel = ComputeTablePriorityScore(curN, maxN, isTeam, 0)
                                if obj.AbsolutePosition.X < vp.X * 0.55 then
                                    score += 15 -- Prioritaskan panel Table List kiri atas
                                end
                                if score > bestScore then
                                    bestScore = score
                                    bestEntry = {
                                        button = obj,
                                        waiting = curN,
                                        capacity = maxN,
                                        isTeam = isTeam,
                                        tier = tier,
                                        tierLabel = tierLabel,
                                        label = tierLabel .. (maxN >= 2 and (" (" .. tostring(curN) .. "/" .. tostring(maxN) .. ")") or ""),
                                        score = score,
                                        fromList = true,
                                    }
                                end
                            end
                        end
                    end
                end
            end
        end

        if visibleTableRowCount > 0 then
            ProEngine.Hop.LastOpenTableCount = openJoinableTables
        end
        return bestEntry, (visibleTableRowCount > 0)
    end

    local lastTableListToggleAt = 0
    local function TryJoinBestFromTableList(playerGui, humanoid, allowOpenPanel, onlyWithPlayers)
        if not playerGui or not humanoid or humanoid.Sit or humanoid.SeatPart ~= nil then
            return false, nil
        end
        if IsInActiveMatchLock(playerGui, false, nil, false) then
            return false, nil
        end

        local bestEntry, isPanelOpen = ScanTableListEntries(playerGui, true)
        if not isPanelOpen and allowOpenPanel and (os.clock() - lastTableListToggleAt) >= 2.0 then
            local toggleBtn = FindTableListToggleButton(playerGui)
            if toggleBtn then
                lastTableListToggleAt = os.clock()
                SetStatus("Table List: buka daftar kiri atas...", COLORS.SEAT_TEXT)
                ClickJoinButton(toggleBtn)
                task.wait(0.38)
                if IsDestroyed or not AutoSeatEnabled or humanoid.Sit then
                    return humanoid.Sit == true, nil
                end
                bestEntry, isPanelOpen = ScanTableListEntries(playerGui, true)
            end
        end

        if bestEntry and bestEntry.button and bestEntry.button.Parent then
            if onlyWithPlayers and bestEntry.waiting <= 0 then
                return false, bestEntry
            end
            SetStatus("Join " .. bestEntry.label .. " (Table List)...", COLORS.SEAT_TEXT)
            ClickJoinButton(bestEntry.button)
            for _ = 1, 6 do
                task.wait(0.15)
                if IsDestroyed or humanoid.Sit or humanoid.SeatPart ~= nil then
                    break
                end
            end
            if humanoid.Sit or humanoid.SeatPart ~= nil then
                SetStatus("Duduk " .. bestEntry.label .. " • Siap main!", COLORS.SEAT_TEXT)
                return true, bestEntry
            end
        end
        return false, bestEntry
    end

    local function FindAndClickJoinButton(playerGui, seat)
        -- Jika sedang tidak terikat kursi 3D tertentu, pilih tombol Join TERBAIK dari Table List (1v1 > 3P > 4P > Tim > 8P)
        if not seat and playerGui then
            local listBest = ScanTableListEntries(playerGui)
            if listBest and listBest.button and listBest.button.Parent then
                ClickJoinButton(listBest.button)
                return true
            end
        end

        local bestBtn = nil
        local bestScore = -1

        -- 1. Pindai tombol Join/Duduk yang muncul di PlayerGui (abaikan baris Table List saat mendekati kursi 3D tertentu)
        if playerGui then
            for _, obj in ipairs(ProEngine.GetGuiDescendants(playerGui)) do
                if (obj:IsA("TextButton") or obj:IsA("ImageButton"))
                    and not obj:IsDescendantOf(ScreenGui)
                    and obj.Active
                    and IsInstanceVisible(obj, playerGui) then
                    local sz = obj.AbsoluteSize
                    if sz.X >= 20 and sz.Y >= 16 and not IsButtonInServerListPanel(obj, playerGui) then
                        if not (seat and IsButtonInTableListPanel(obj, playerGui)) then
                            local sc = ScoreJoinButton(obj)
                            if sc > bestScore then
                                bestScore = sc
                                bestBtn = obj
                            end
                        end
                    end
                end
            end
        end

        -- 2. Pindai juga BillboardGui/SurfaceGui di sekitar kursi/meja (jika tombol Join menempel di meja 3D)
        if not bestBtn and seat and seat.Parent then
            local tableRoot = seat.Parent.Parent or seat.Parent
            if tableRoot and tableRoot ~= workspace then
                for _, obj in ipairs(tableRoot:GetDescendants()) do
                    if (obj:IsA("TextButton") or obj:IsA("ImageButton"))
                        and IsInstanceVisible(obj, tableRoot) then
                        local sc = ScoreJoinButton(obj)
                        if sc > bestScore then
                            bestScore = sc
                            bestBtn = obj
                        end
                    end
                end
            end
        end

        if bestBtn then
            ClickJoinButton(bestBtn)
            return true
        end
        return false
    end

    local function TriggerSeatInteract(seat, rootPart, playerGui)
        local triggered = false

        -- 1. Klik tombol GUI "Join" / "Duduk" / "Sit" / "Gabung" jika muncul di layar
        if FindAndClickJoinButton(playerGui, seat) then
            triggered = true
        end

        -- 2. Picu ProximityPrompt di sekitar kursi / karakter (radius 16 stud) — WAJIB tolak prompt Spectate/Tonton!
        if seat or rootPart then
            local refPos = (seat and seat.Position) or rootPart.Position
            for _, obj in ipairs(workspace:GetDescendants()) do
                if obj:IsA("ProximityPrompt") and obj.Enabled then
                    local promptText = (obj.ActionText or "") .. " " .. (obj.ObjectText or "") .. " " .. (obj.Name or "")
                    if not ContainsSpectateText(promptText) then
                        local parentPart = obj.Parent
                        local pPos = nil
                        if parentPart and parentPart:IsA("BasePart") then
                            pPos = parentPart.Position
                        elseif parentPart and parentPart:IsA("Attachment") then
                            pPos = parentPart.WorldPosition
                        elseif parentPart and parentPart:IsA("Model") and parentPart.PrimaryPart then
                            pPos = parentPart.PrimaryPart.Position
                        end
                        if pPos and (pPos - refPos).Magnitude <= 16 then
                            if typeof(fireproximityprompt) == "function" then
                                pcall(fireproximityprompt, obj)
                                triggered = true
                            end
                            if obj.KeyboardKeyCode and obj.KeyboardKeyCode ~= Enum.KeyCode.Unknown then
                                SendSingleKey(obj.KeyboardKeyCode)
                                triggered = true
                            end
                        end
                    end
                elseif obj:IsA("ClickDetector") and typeof(fireclickdetector) == "function" then
                    local parentPart = obj.Parent
                    if parentPart and parentPart:IsA("BasePart")
                        and not ContainsSpectateText(parentPart:GetFullName())
                        and (parentPart.Position - refPos).Magnitude <= 14 then
                        pcall(fireclickdetector, obj)
                        triggered = true
                    end
                end
            end
        end

        return triggered
    end

    -- Deteksi apakah layar hasil akhir match (ELIMINATED / WINNER / Tap anywhere to close) sedang tampil
    local function IsMatchEndUiVisible(playerGui)
        if not playerGui then return false end
        for _, obj in ipairs(ProEngine.GetGuiDescendants(playerGui)) do
            if (obj:IsA("TextLabel") or obj:IsA("TextButton"))
                and not obj:IsDescendantOf(ScreenGui)
                and IsInstanceVisible(obj, playerGui)
                and typeof(obj.Text) == "string" then
                local raw = string.gsub(obj.Text, "<[^>]+>", "")
                local lt = string.lower((string.match(raw, "^%s*(.-)%s*$") or ""))
                if #lt > 0 and #lt <= 80 then
                    if lt == "eliminated" or lt == "victory" or lt == "defeat" or lt == "game over"
                        or string.find(lt, "tap anywhere to close", 1, true)
                        or string.find(lt, "ketuk di mana saja", 1, true)
                        or string.find(lt, "winning bonus", 1, true)
                        or string.find(lt, "you could have used", 1, true)
                        or string.find(lt, "play again", 1, true)
                        or string.find(lt, "main lagi", 1, true)
                        or string.find(lt, "back to lobby", 1, true)
                        or string.find(lt, "kembali ke lobby", 1, true) then
                        return true
                    end
                end
            end
        end
        return false
    end

    -- Deteksi apakah UI pertandingan AKTIF sedang berjalan di layar (mencegah pindah kursi saat ronde 5/10!)
    local function IsActiveMatchUiVisible(playerGui)
        if not playerGui then return false end
        if IsMatchEndUiVisible(playerGui) then
            return false
        end
        if IsAutoTyping or HasActiveGameInput(playerGui) then
            return true
        end
        if DetectPromptFromPlayerGui(playerGui) ~= nil then
            return true
        end
        for _, obj in ipairs(ProEngine.GetGuiDescendants(playerGui)) do
            if obj:IsA("TextLabel") and not obj:IsDescendantOf(ScreenGui)
                and IsInstanceVisible(obj, playerGui) and typeof(obj.Text) == "string" then
                local raw = string.gsub(obj.Text, "<[^>]+>", "")
                local lt = string.lower((string.match(raw, "^%s*(.-)%s*$") or ""))
                if #lt > 0 and #lt <= 60 then
                    if string.find(lt, "starts with", 1, true)
                        or string.find(lt, "awalan", 1, true)
                        or string.find(lt, "dimulai", 1, true)
                        or string.find(lt, "your turn", 1, true)
                        or string.find(lt, "giliran", 1, true)
                        or string.match(lt, "^round%s*%d+") ~= nil
                        or string.match(lt, "^ronde%s*%d+") ~= nil
                        or string.match(lt, "^babak%s*%d+") ~= nil then
                        return true
                    end
                end
            end
        end
        return false
    end

    -- Kunci keras (Match-Lock): return true jika player sedang dalam pertandingan aktif -> DILARANG pindah kursi / teleport!
    IsInActiveMatchLock = function(playerGui, isSeated, curSeat, matchStartedInSeat)
        if IsMatchEndUiVisible(playerGui) then
            return false
        end
        if IsActiveMatchUiVisible(playerGui) then
            return true
        end
        local recentActivity = (SleepStats.ActiveTurnAt or 0) > 0 and ((os.clock() - SleepStats.ActiveTurnAt) <= 28)
        if recentActivity then
            return true
        end
        if isSeated then
            if matchStartedInSeat or PromptTurnCount > 0 or CurrentMatchRound > 1 or MatchUsedCount > 0 then
                return true
            end
            if curSeat then
                local inProg, _, isOpenLobby = InspectTableStatus(curSeat)
                if inProg and not isOpenLobby then
                    return true
                end
            end
        end
        return false
    end
    ProEngine.Hop.IsMatchLocked = IsInActiveMatchLock

    local function MoveAndSitOnSeat(character, humanoid, rootPart, seat, playerGui)
        if not seat or not seat.Parent or seat.Occupant ~= nil then
            return false
        end
        -- KUNCI ANTI PINDAH KURSI TENGAH GAME: jangan pernah jalan/teleport saat match sedang berlangsung!
        if IsInActiveMatchLock(playerGui, humanoid.Sit or (humanoid.SeatPart ~= nil), humanoid.SeatPart, false) then
            return false
        end

        SetStatus("Menuju kursi...", COLORS.SEAT_TEXT)

        -- Coba jalan natural dengan PathfindingService (fallback langsung MoveTo jika path gagal)
        local waypoints = nil
        if PathfindingService then
            pcall(function()
                local path = PathfindingService:CreatePath({
                    AgentRadius = 2,
                    AgentHeight = 5,
                    AgentCanJump = true,
                })
                path:ComputeAsync(rootPart.Position, seat.Position)
                if path.Status == Enum.PathStatus.Success then
                    waypoints = path:GetWaypoints()
                end
            end)
        end

        local startTime = os.clock()
        if waypoints and #waypoints > 1 then
            for idx = 2, #waypoints do
                if IsDestroyed or not AutoSeatEnabled or humanoid.Sit or seat.Occupant ~= nil
                    or IsActiveMatchUiVisible(playerGui) then
                    break
                end
                local wp = waypoints[idx]
                if wp.Action == Enum.PathWaypointAction.Jump then
                    humanoid.Jump = true
                end
                humanoid:MoveTo(wp.Position)
                local wpStart = os.clock()
                while not IsDestroyed and AutoSeatEnabled and not humanoid.Sit and seat.Occupant == nil do
                    if IsActiveMatchUiVisible(playerGui) then
                        return false
                    end
                    if (rootPart.Position - seat.Position).Magnitude <= 14 then
                        -- Jika tombol Join sudah muncul saat mendekat, langsung klik!
                        if FindAndClickJoinButton(playerGui, seat) then
                            task.wait(0.35)
                            if humanoid.Sit then break end
                        end
                    end
                    if (rootPart.Position - wp.Position).Magnitude <= 4.5 then
                        break
                    end
                    if (os.clock() - wpStart) > 2.2 or (os.clock() - startTime) > 7.5 then
                        break
                    end
                    task.wait(0.15)
                end
            end
        else
            humanoid:MoveTo(seat.Position)
            local lastPos = rootPart.Position
            local stuckTimer = 0
            while not IsDestroyed and AutoSeatEnabled and not humanoid.Sit and seat.Occupant == nil do
                if IsActiveMatchUiVisible(playerGui) then
                    return false
                end
                local dist = (rootPart.Position - seat.Position).Magnitude
                if dist <= 14 then
                    if FindAndClickJoinButton(playerGui, seat) then
                        task.wait(0.35)
                        if humanoid.Sit then break end
                    end
                end
                if dist <= 4.5 then
                    break
                end
                if (os.clock() - startTime) > 6.5 then
                    break
                end
                if (rootPart.Position - lastPos).Magnitude < 0.8 then
                    stuckTimer += 0.2
                    if stuckTimer >= 1.6 then
                        humanoid.Jump = true
                        stuckTimer = 0
                    end
                else
                    lastPos = rootPart.Position
                    stuckTimer = 0
                end
                humanoid:MoveTo(seat.Position)
                task.wait(0.2)
            end
        end

        if IsDestroyed or not AutoSeatEnabled or IsActiveMatchUiVisible(playerGui) then
            return false
        end

        -- Begitu sampai dekat kursi, coba tekan tombol Join / Prompt hingga 3 kali
        for _ = 1, 3 do
            if IsDestroyed or not AutoSeatEnabled or humanoid.Sit or not seat.Parent or seat.Occupant ~= nil
                or IsActiveMatchUiVisible(playerGui) then
                break
            end
            if (rootPart.Position - seat.Position).Magnitude <= 16 then
                SetStatus("Menekan tombol Join...", COLORS.SEAT_TEXT)
                TriggerSeatInteract(seat, rootPart, playerGui)
                humanoid:MoveTo(seat.Position)
                task.wait(0.45)
            else
                break
            end
        end

        -- Cek ulang sebelum teleport/fallback: jika meja keburu mulai atau match sudah aktif, BATAL!
        if IsActiveMatchUiVisible(playerGui) then
            return false
        end
        if not humanoid.Sit and seat.Parent then
            local startedNow = InspectTableStatus(seat)
            if startedNow then
                MarkTableAvoided(seat.Position, 65)
                SetStatus("Meja sudah mulai • Cari meja lain...", COLORS.CUSTOM_TEXT)
                return false
            end
        end

        -- Fallback aman anti-nyangkut: jika terhalang pagar/tembok atau belum duduk, posisikan tepat di kursi lalu tekan Join
        if not humanoid.Sit and seat.Parent and seat.Occupant == nil and not IsActiveMatchUiVisible(playerGui) then
            pcall(function()
                character:PivotTo(seat.CFrame * CFrame.new(0, 2.6, 0))
            end)
            task.wait(0.35)
            TriggerSeatInteract(seat, rootPart, playerGui)
            task.wait(0.45)
        end

        if humanoid.Sit then
            SetStatus("Duduk di kursi • Siap main!", COLORS.SEAT_TEXT)
            return true
        end
        -- Gagal duduk (meja terkunci / sudah mulai) -> hindari meja ini 65 detik agar langsung pindah ke meja lain!
        if seat and seat.Parent then
            MarkTableAvoided(seat.Position, 65)
        end
        return false
    end

    -- Catat hasil Menang / Kalah + Prefix Maut dari layar akhir match
    local function DetectAndRecordMatchOutcome(playerGui)
        if not playerGui then return false end
        local isWin, isLose = false, false
        for _, obj in ipairs(ProEngine.GetGuiDescendants(playerGui)) do
            if (obj:IsA("TextLabel") or obj:IsA("TextButton"))
                and not obj:IsDescendantOf(ScreenGui)
                and IsInstanceVisible(obj, playerGui)
                and typeof(obj.Text) == "string" then
                local raw = string.gsub(obj.Text, "<[^>]+>", "")
                local lt = string.lower((string.match(raw, "^%s*(.-)%s*$") or ""))
                if #lt > 0 and #lt <= 85 then
                    if lt == "eliminated" or lt == "defeat" or lt == "game over"
                        or string.find(lt, "you could have used", 1, true)
                        or string.find(lt, "tereliminasi", 1, true)
                        or string.find(lt, "kamu kalah", 1, true)
                        or string.find(lt, "you lost", 1, true) then
                        isLose = true
                    elseif lt == "victory" or lt == "winner" or lt == "you win" or lt == "menang"
                        or string.find(lt, "winning bonus", 1, true)
                        or string.find(lt, "kamu menang", 1, true)
                        or string.find(lt, "you won", 1, true) then
                        isWin = true
                    end
                end
            end
        end
        if isLose then
            local deadPref = (LastDetectedPrompt and #LastDetectedPrompt > 0) and LastDetectedPrompt or (SearchBox and SearchBox.Text or "")
            if ProEngine.Stats.RecordOutcome(false, deadPref) then
                SetStatus("Kalah (" .. string.upper(deadPref ~= "" and deadPref or "?") .. ") • " .. ProEngine.Stats.GetWinrateText(), COLORS.USED_TEXT)
                if ProEngine.SettingsUI and ProEngine.SettingsUI.Open then pcall(ProEngine.SettingsUI.Refresh) end
            end
            return true
        elseif isWin then
            if ProEngine.Stats.RecordOutcome(true, "") then
                SetStatus("Menang! Streak " .. tostring(SleepStats.Streak) .. " • " .. ProEngine.Stats.GetWinrateText(), COLORS.ACCENT_TEXT)
                if ProEngine.SettingsUI and ProEngine.SettingsUI.Open then pcall(ProEngine.SettingsUI.Refresh) end
            end
            return true
        end
        return false
    end

    -- Auto-Claim Hadiah Quest di lobi (aman: tidak pernah menyentuh tombol Robux/Buy/Restore/Skip)
    local function TryAutoClaimQuestReward(playerGui)
        if not playerGui or not CONFIG.AUTO_CLAIM_QUEST then return false end
        local now = os.clock()
        if (now - (QuestState.LastClaimAttemptAt or 0)) < 35 then
            return false
        end
        QuestState.LastClaimAttemptAt = now

        local function FindAndClickClaimBtn()
            for _, obj in ipairs(ProEngine.GetGuiDescendants(playerGui)) do
                if (obj:IsA("TextButton") or obj:IsA("ImageButton"))
                    and not obj:IsDescendantOf(ScreenGui)
                    and obj.Active
                    and IsInstanceVisible(obj, playerGui) then
                    local txt = GetButtonCombinedText(obj)
                    if (txt == "claim" or txt == "klaim" or txt == "claim reward" or txt == "klaim hadiah"
                        or txt == "claim all" or txt == "klaim semua" or txt == "collect")
                        and not string.find(txt, "robux", 1, true)
                        and not string.find(txt, "buy", 1, true)
                        and not string.find(txt, "beli", 1, true)
                        and not string.find(txt, "skip", 1, true)
                        and not string.find(txt, "restore", 1, true) then
                        -- Pastikan berada di panel Quest / Daily / Reward (bukan Shop/Gamepass)
                        local anc = obj.Parent
                        local safeContext = false
                        local depth = 0
                        while anc and anc ~= playerGui and depth < 5 do
                            local nm = string.lower(anc.Name or "")
                            if string.find(nm, "quest", 1, true) or string.find(nm, "misi", 1, true)
                                or string.find(nm, "daily", 1, true) or string.find(nm, "reward", 1, true)
                                or string.find(nm, "task", 1, true) or string.find(nm, "mission", 1, true) then
                                safeContext = true
                                break
                            end
                            anc = anc.Parent
                            depth += 1
                        end
                        if safeContext then
                            ClickJoinButton(obj)
                            return true
                        end
                    end
                end
            end
            return false
        end

        -- 1. Jika tombol Claim sudah langsung terlihat, klik sekarang!
        if FindAndClickClaimBtn() then
            SetStatus("Quest: hadiah berhasil diklaim!", COLORS.ACCENT_TEXT)
            return true
        end

        -- 2. Jika belum terlihat, coba buka panel Quest sebentar untuk scan quest & klaim jika ada yang selesai
        local questToggle = nil
        for _, obj in ipairs(ProEngine.GetGuiDescendants(playerGui)) do
            if (obj:IsA("TextButton") or obj:IsA("ImageButton"))
                and not obj:IsDescendantOf(ScreenGui)
                and obj.Active
                and IsInstanceVisible(obj, playerGui) then
                local txt = GetButtonCombinedText(obj)
                local nm = string.lower(obj.Name or "")
                if txt == "quests" or txt == "quest" or txt == "misi" or txt == "daily quests"
                    or (string.find(nm, "quest", 1, true) and string.find(nm, "btn", 1, true)) then
                    questToggle = obj
                    break
                end
            end
        end
        if not questToggle then return false end

        ClickJoinButton(questToggle)
        task.wait(0.45)
        if ScanActiveQuestsFromPlayerGui then
            pcall(ScanActiveQuestsFromPlayerGui, playerGui, true)
        end
        local claimed = false
        for _ = 1, 3 do
            if FindAndClickClaimBtn() then
                claimed = true
                SetStatus("Quest: hadiah diklaim otomatis!", COLORS.ACCENT_TEXT)
                task.wait(0.35)
            else
                break
            end
        end
        -- Tutup kembali panel Quest agar tidak menghalangi layar/Table List
        ClickJoinButton(questToggle)
        task.wait(0.25)
        return claimed
    end

    -- Tutup layar hasil pertandingan (Win / Lose / Eliminated) jika muncul agar langsung lanjut cari meja
    -- Sebelum menutup, SERAP dulu 3 kata rekomendasi ("You could have used:") agar jadi amunisi permanen!
    local function DismissMatchEndPopup(playerGui)
        if not playerGui then return false end
        DetectAndRecordMatchOutcome(playerGui)
        if Learned.AbsorbFromEliminatedGui then
            pcall(Learned.AbsorbFromEliminatedGui, playerGui, true)
        end
        local hasTapAnywhere = false
        for _, obj in ipairs(ProEngine.GetGuiDescendants(playerGui)) do
            if obj:IsA("TextLabel") and not obj:IsDescendantOf(ScreenGui) and IsInstanceVisible(obj, playerGui) then
                local lt = string.lower((string.gsub(obj.Text or "", "<[^>]+>", "")))
                if string.find(lt, "tap anywhere to close", 1, true)
                    or string.find(lt, "ketuk di mana saja", 1, true) then
                    hasTapAnywhere = true
                end
            elseif (obj:IsA("TextButton") or obj:IsA("ImageButton"))
                and not obj:IsDescendantOf(ScreenGui)
                and obj.Active
                and IsInstanceVisible(obj, playerGui) then
                local txt = GetButtonCombinedText(obj)
                -- Jangan pernah klik tombol Robux ("Restore Streak?")
                if not string.find(txt, "restore", 1, true) and not string.find(txt, "streak", 1, true)
                    and not string.find(txt, "robux", 1, true) then
                    local isDirectNext = (txt == "play again" or txt == "main lagi"
                        or txt == "back to lobby" or txt == "kembali ke lobby"
                        or txt == "lobby" or txt == "return to lobby")
                    local isOkClose = (txt == "ok" or txt == "continue" or txt == "lanjut"
                        or txt == "close" or txt == "tutup" or txt == "claim" or txt == "klaim")
                    local inResultModal = false
                    if isOkClose then
                        local container = obj.Parent and (obj.Parent.Parent or obj.Parent)
                        if container and container ~= playerGui and not container:IsA("ScreenGui") then
                            for _, desc in ipairs(container:GetDescendants()) do
                                if desc:IsA("TextLabel") and desc.Visible and typeof(desc.Text) == "string" then
                                    local lt = string.lower((string.gsub(desc.Text, "<[^>]+>", "")))
                                    if string.find(lt, "menang", 1, true) or string.find(lt, "kalah", 1, true)
                                        or string.find(lt, "winner", 1, true) or string.find(lt, "victory", 1, true)
                                        or string.find(lt, "defeat", 1, true) or string.find(lt, "eliminat", 1, true)
                                        or string.find(lt, "game over", 1, true) or string.find(lt, "round over", 1, true)
                                        or string.find(lt, "pemenang", 1, true) or string.find(lt, "babak selesai", 1, true) then
                                        inResultModal = true
                                        break
                                    end
                                end
                            end
                        end
                    end
                    if isDirectNext or inResultModal then
                        ClickJoinButton(obj)
                        return true
                    end
                end
            end
        end
        -- Jika layar ELIMINATED memakai "Tap anywhere to close", ketuk area aman di kiri bawah (jauh dari HUD & tombol Restore)
        if hasTapAnywhere and VirtualInputManager then
            pcall(function()
                local cam = workspace and workspace.CurrentCamera
                local vp = cam and cam.ViewportSize or Vector2.new(800, 600)
                local tx = math.floor(vp.X * 0.14)
                local ty = math.floor(vp.Y * 0.72)
                VirtualInputManager:SendMouseMoveEvent(tx, ty, game)
                task.wait(0.02)
                VirtualInputManager:SendMouseButtonEvent(tx, ty, 0, true, game, 1)
                task.wait(0.04)
                VirtualInputManager:SendMouseButtonEvent(tx, ty, 0, false, game, 1)
            end)
            return true
        end
        return false
    end

    -- MODE TIDUR: jika belum ada meja/kursi valid, jelajahi map secara acak sampai menemukan meja kosong
    local function WanderForTables(humanoid, rootPart)
        SetStatus("Cari kursi: jelajah map...", COLORS.SEAT_TEXT)
        local angle = math.random() * math.pi * 2
        local dist = math.random(35, 90)
        local target = rootPart.Position + Vector3.new(math.cos(angle) * dist, 0, math.sin(angle) * dist)
        humanoid:MoveTo(target)

        local startT = os.clock()
        local lastPos = rootPart.Position
        local stuck = 0
        while not IsDestroyed and SleepModeEnabled and AutoSeatEnabled and not humanoid.Sit
            and (os.clock() - startT) < 7 do
            if (rootPart.Position - target).Magnitude < 5 then
                break
            end
            if (rootPart.Position - lastPos).Magnitude < 0.6 then
                stuck += 0.25
                if stuck >= 1.0 then
                    humanoid.Jump = true
                    if stuck >= 2.0 then
                        break
                    end
                end
            else
                lastPos = rootPart.Position
                stuck = 0
            end
            task.wait(0.25)
        end
    end

    -- Deteksi apakah layar sedang dalam fase Starting / Countdown / Voting pemilihan mode kesulitan
    local function IsVotingOrStartingUiVisible(playerGui)
        if not playerGui then return false end
        local hasClassicChoice = false
        local hasOtherDiffChoice = false
        for _, obj in ipairs(ProEngine.GetGuiDescendants(playerGui)) do
            if (obj:IsA("TextLabel") or obj:IsA("TextButton"))
                and not obj:IsDescendantOf(ScreenGui)
                and IsInstanceVisible(obj, playerGui) then
                local raw = string.gsub(obj.Text or "", "<[^>]+>", "")
                local lt = string.lower((string.match(raw, "^%s*(.-)%s*$") or ""))
                if #lt > 0 and #lt <= 60 then
                    if string.find(lt, "voting", 1, true)
                        or string.find(lt, "vote ", 1, true) or lt == "vote"
                        or string.find(lt, "pilih mode", 1, true)
                        or string.find(lt, "pilih kesulitan", 1, true)
                        or string.find(lt, "choose mode", 1, true)
                        or string.find(lt, "choose difficulty", 1, true)
                        or string.find(lt, "select mode", 1, true)
                        or string.find(lt, "select difficulty", 1, true)
                        or string.find(lt, "difficulty", 1, true)
                        or string.find(lt, "kesulitan", 1, true)
                        or string.find(lt, "starting in", 1, true)
                        or string.find(lt, "mulai dalam", 1, true)
                        or string.find(lt, "get ready", 1, true)
                        or string.find(lt, "bersiap", 1, true)
                        or string.find(lt, "game starting", 1, true)
                        or string.find(lt, "match starting", 1, true)
                        or (lt == "starting..." or lt == "starting" or lt == "memulai...") then
                        return true
                    end
                    if lt == "classic" or lt == "klasik" or string.sub(lt, 1, 7) == "classic" or string.sub(lt, 1, 6) == "klasik" then
                        if not string.find(lt, "shop", 1, true) and not string.find(lt, "skin", 1, true) and not string.find(lt, "bundle", 1, true) then
                            hasClassicChoice = true
                        end
                    elseif lt == "brutal" or lt == "hard" or lt == "normal" or lt == "chill"
                        or lt == "insane" or lt == "extreme" or lt == "easy" or lt == "mudah" or lt == "sulit"
                        or string.sub(lt, 1, 6) == "brutal" or string.sub(lt, 1, 6) == "normal"
                        or string.sub(lt, 1, 5) == "chill" or string.sub(lt, 1, 4) == "hard" then
                        if not string.find(lt, "won in", 1, true) and not string.find(lt, "win ", 1, true) then
                            hasOtherDiffChoice = true
                        end
                    end
                end
            end
        end
        return hasClassicChoice and hasOtherDiffChoice
    end

    -- Auto-Vote: saat SEAT atau ZZZ aktif dan muncul voting kesulitan, otomatis pilih "Classic"!
    local lastClassicVoteAt = 0
    local function FindAndClickClassicVote(playerGui, isSeatedNow)
        if not playerGui or (not AutoSeatEnabled and not SleepModeEnabled) then return false end
        local now = os.clock()
        if (now - lastClassicVoteAt) < 3.0 then return false end

        local votingUiOpen = IsVotingOrStartingUiVisible(playerGui)
        if not votingUiOpen and not isSeatedNow then return false end

        local bestBtn = nil
        local bestScore = -1
        for _, obj in ipairs(ProEngine.GetGuiDescendants(playerGui)) do
            if (obj:IsA("TextButton") or obj:IsA("ImageButton"))
                and not obj:IsDescendantOf(ScreenGui)
                and obj.Active
                and IsInstanceVisible(obj, playerGui) then
                local sz = obj.AbsoluteSize
                if sz.X >= 24 and sz.Y >= 18 then
                    local txt = GetButtonCombinedText(obj)
                    local nameLower = string.lower(obj.Name or "")
                    local fullLower = string.lower(obj:GetFullName())
                    -- Tolak semua tombol toko/Robux/spectate/skin
                    if not ContainsSpectateText(txt)
                        and not string.find(txt, "shop", 1, true) and not string.find(fullLower, "shop", 1, true)
                        and not string.find(txt, "store", 1, true) and not string.find(fullLower, "store", 1, true)
                        and not string.find(txt, "buy", 1, true) and not string.find(txt, "beli", 1, true)
                        and not string.find(txt, "robux", 1, true) and not string.find(txt, "vip", 1, true)
                        and not string.find(txt, "bundle", 1, true) and not string.find(txt, "skin", 1, true) then
                        local sc = -1
                        if txt == "classic" or txt == "klasik" or txt == "classic mode" or txt == "mode classic" then
                            sc = 150
                        elseif string.sub(txt, 1, 7) == "classic" or string.sub(txt, 1, 6) == "klasik" then
                            sc = 120
                        elseif votingUiOpen and (string.find(txt, "classic", 1, true) or string.find(txt, "klasik", 1, true)
                            or string.find(nameLower, "classic", 1, true)) then
                            sc = 95
                        end
                        if sc > bestScore then
                            bestScore = sc
                            bestBtn = obj
                        end
                    end
                end
            end
        end

        if bestBtn then
            lastClassicVoteAt = now
            ClickJoinButton(bestBtn)
            SetStatus("Auto-Vote: Memilih Classic!", COLORS.SEAT_TEXT)
            return true
        end
        return false
    end

    -- Auto-Click tombol "PLAY" di layar pembuka saat baru masuk / pindah server (bekerja bahkan sebelum Character spawn!)
    local lastStartPlayClickAt = 0
    local function FindAndClickStartPlayButton(playerGui)
        if not playerGui then return false end
        local now = os.clock()
        if (now - lastStartPlayClickAt) < 1.2 then return false end

        local bestBtn = nil
        local bestScore = -1
        for _, obj in ipairs(ProEngine.GetGuiDescendants(playerGui, true)) do
            if (obj:IsA("TextButton") or obj:IsA("ImageButton"))
                and not obj:IsDescendantOf(ScreenGui)
                and obj.Active
                and IsInstanceVisible(obj, playerGui) then
                local sz = obj.AbsoluteSize
                if sz.X >= 42 and sz.Y >= 20 and not IsButtonInTableListPanel(obj, playerGui) then
                    local txt = GetButtonCombinedText(obj)
                    local cleanTxt = string.gsub(txt, "[!%.%s]+", " ")
                    cleanTxt = string.match(cleanTxt, "^%s*(.-)%s*$") or ""
                    local nameLower = string.lower(obj.Name or "")
                    local fullLower = string.lower(obj:GetFullName())

                    local blocked = ContainsSpectateText(cleanTxt)
                        or string.find(cleanTxt, "play again", 1, true)
                        or string.find(cleanTxt, "main lagi", 1, true)
                        or string.find(cleanTxt, "player", 1, true)
                        or string.find(cleanTxt, "playing", 1, true)
                        or string.find(cleanTxt, "replay", 1, true)
                        or string.find(cleanTxt, "display", 1, true)
                        or string.find(cleanTxt, "playlist", 1, true)
                        or string.find(cleanTxt, "shop", 1, true) or string.find(fullLower, "shop", 1, true)
                        or string.find(cleanTxt, "store", 1, true) or string.find(fullLower, "store", 1, true)
                        or string.find(cleanTxt, "robux", 1, true) or string.find(cleanTxt, "buy", 1, true)
                        or string.find(cleanTxt, "beli", 1, true) or string.find(cleanTxt, "vip", 1, true)
                        or string.find(cleanTxt, "pass", 1, true) or string.find(cleanTxt, "skin", 1, true)
                        or string.find(cleanTxt, "bundle", 1, true) or string.find(cleanTxt, "music", 1, true)
                        or string.find(cleanTxt, "sound", 1, true) or string.find(cleanTxt, "audio", 1, true)
                        or string.find(cleanTxt, "radio", 1, true) or string.find(cleanTxt, "setting", 1, true)
                        or string.find(cleanTxt, "credit", 1, true) or string.find(cleanTxt, "tutorial", 1, true)
                        or string.find(cleanTxt, "leave", 1, true) or string.find(cleanTxt, "keluar", 1, true)
                        or string.find(cleanTxt, "back", 1, true) or string.find(cleanTxt, "close", 1, true)
                        or string.find(cleanTxt, "discord", 1, true) or string.find(cleanTxt, "group", 1, true)
                        or string.find(cleanTxt, "code", 1, true) or string.find(cleanTxt, "redeem", 1, true)
                        or string.find(cleanTxt, "trade", 1, true) or string.find(cleanTxt, "gift", 1, true)
                        or string.find(cleanTxt, "donate", 1, true) or string.find(cleanTxt, "spin", 1, true)
                        or string.find(cleanTxt, "crate", 1, true) or string.find(cleanTxt, "restore", 1, true)
                        or string.find(cleanTxt, "streak", 1, true) or string.find(cleanTxt, "classic", 1, true)
                        or string.find(cleanTxt, "brutal", 1, true)

                    if not blocked then
                        local sc = -1
                        if cleanTxt == "play" or cleanTxt == "play now" or cleanTxt == "tap to play"
                            or cleanTxt == "click to play" or cleanTxt == "press to play"
                            or cleanTxt == "main" or cleanTxt == "mulai" or cleanTxt == "mainkan" then
                            sc = 160
                        elseif #cleanTxt == 0 and (nameLower == "play" or nameLower == "playbtn"
                            or nameLower == "playbutton" or nameLower == "btnplay"
                            or nameLower == "startplay" or nameLower == "mainbtn") then
                            sc = 110
                        end
                        if sc > 0 then
                            if sz.X >= 90 and sz.Y >= 32 then
                                sc += 20
                            end
                            if sc > bestScore then
                                bestScore = sc
                                bestBtn = obj
                            end
                        end
                    end
                end
            end
        end

        if bestBtn then
            lastStartPlayClickAt = now
            ClickJoinButton(bestBtn)
            SetStatus("Layar awal: klik tombol PLAY...", COLORS.ACCENT_TEXT)
            return true
        end
        return false
    end
    ProEngine.Hop.ClickPlayButton = FindAndClickStartPlayButton

    -- Gunakan panel "SERVER BETA" bawaan game (REFRESH -> pilih server paling ramai dengan slot kosong -> klik JOIN merah)
    -- Sangat berguna sebagai cadangan anti-rate-limit jika Roblox Public Server API gagal/429!
    local function TryJoinCrowdedServerViaPanel(playerGui)
        if not playerGui then return false end

        local function FindServerPanelAndRefresh()
            local panelOpen = false
            local refreshBtn = nil
            for _, obj in ipairs(ProEngine.GetGuiDescendants(playerGui, true)) do
                if not obj:IsDescendantOf(ScreenGui) and IsInstanceVisible(obj, playerGui) then
                    if (obj:IsA("TextLabel") or obj:IsA("TextBox")) and typeof(obj.Text) == "string" then
                        local lt = string.lower((string.gsub(obj.Text, "<[^>]+>", "")))
                        if string.find(lt, "search server", 1, true)
                            or string.find(lt, "server available", 1, true)
                            or string.find(lt, "you are here", 1, true)
                            or string.find(lt, "uptime:", 1, true) then
                            panelOpen = true
                        end
                    elseif (obj:IsA("TextButton") or obj:IsA("ImageButton")) and obj.Active then
                        local txt = GetButtonCombinedText(obj)
                        if txt == "refresh" or string.find(txt, "refresh", 1, true) then
                            if IsButtonInServerListPanel(obj, playerGui) then
                                panelOpen = true
                                refreshBtn = obj
                            end
                        end
                    end
                end
            end
            return panelOpen, refreshBtn
        end

        local panelOpen, refreshBtn = FindServerPanelAndRefresh()
        if not panelOpen then
            -- Coba buka tombol toggle panel Server di HUD game
            local toggleBtn = nil
            for _, obj in ipairs(ProEngine.GetGuiDescendants(playerGui, true)) do
                if (obj:IsA("TextButton") or obj:IsA("ImageButton"))
                    and not obj:IsDescendantOf(ScreenGui)
                    and obj.Active
                    and IsInstanceVisible(obj, playerGui) then
                    local txt = GetButtonCombinedText(obj)
                    local nm = string.lower(obj.Name or "")
                    if txt == "server" or txt == "servers" or txt == "server list" or txt == "daftar server"
                        or (string.find(nm, "server", 1, true) and (string.find(nm, "btn", 1, true) or string.find(nm, "button", 1, true) or nm == "server" or nm == "servers")) then
                        if not string.find(txt, "join", 1, true) and not string.find(txt, "refresh", 1, true) then
                            toggleBtn = obj
                            break
                        end
                    end
                end
            end
            if toggleBtn then
                ClickJoinButton(toggleBtn)
                task.wait(0.7)
                panelOpen, refreshBtn = FindServerPanelAndRefresh()
            end
        end

        if not panelOpen then
            return false
        end

        if refreshBtn then
            ClickJoinButton(refreshBtn)
            task.wait(1.0)
        end

        -- Pindai semua baris server di panel SERVER BETA, pilih yang paling ramai tapi belum penuh (min 1-2 slot kosong)
        local bestBtn = nil
        local bestScore = -1e9
        local bestInfo = ""
        for _, obj in ipairs(ProEngine.GetGuiDescendants(playerGui, true)) do
            if (obj:IsA("TextButton") or obj:IsA("ImageButton"))
                and not obj:IsDescendantOf(ScreenGui)
                and obj.Active
                and IsInstanceVisible(obj, playerGui) then
                local txt = GetButtonCombinedText(obj)
                if (txt == "join" or string.find(txt, "join", 1, true))
                    and not string.find(txt, "you are here", 1, true)
                    and IsButtonInServerListPanel(obj, playerGui) then
                    local row = FindRowContainerForJoinButton(obj, playerGui)
                    local rowParts = {}
                    if row and row ~= playerGui then
                        for _, d in ipairs(row:GetDescendants()) do
                            if d:IsA("TextLabel") and d.Visible and typeof(d.Text) == "string" then
                                table.insert(rowParts, d.Text)
                            end
                        end
                    end
                    local rowText = string.lower(string.gsub(table.concat(rowParts, " "), "<[^>]+>", ""))
                    if not string.find(rowText, "you are here", 1, true) then
                        local curStr, maxStr = string.match(rowText, "(%d+)%s*/%s*(%d+)")
                        local curP = curStr and (tonumber(curStr) or 0) or 0
                        local maxP = maxStr and (tonumber(maxStr) or 0) or 0
                        if maxP >= 10 and curP >= 4 and curP <= (maxP - 1) then
                            local freeSlots = maxP - curP
                            local sc = curP * 25 + (freeSlots >= 2 and 180 or 0)
                            if sc > bestScore then
                                bestScore = sc
                                bestBtn = obj
                                bestInfo = tostring(curP) .. "/" .. tostring(maxP)
                            end
                        end
                    end
                end
            end
        end

        if bestBtn then
            SetStatus("Panel SERVER: gabung server ramai (" .. bestInfo .. ")...", COLORS.ACCENT_TEXT)
            ClickJoinButton(bestBtn)
            return true, bestInfo
        end
        return false
    end
    ProEngine.Hop.TryJoinViaServerPanel = TryJoinCrowdedServerViaPanel

    task.spawn(function()
        local playerGui = localPlayer:WaitForChild("PlayerGui")
        local wasSeated = false
        local seatedSince = 0
        local unseatedSince = 0
        local matchStartedInSeat = false
        local lastUpgradeScanAt = 0
        local lastUpgradeHopAt = 0
        local peekedTableListInSeat = false

        while not IsDestroyed do
            local character = localPlayer.Character
            local humanoid = character and character:FindFirstChildOfClass("Humanoid")
            local rootPart = character and character:FindFirstChild("HumanoidRootPart")

            if not (humanoid and rootPart and humanoid.Health > 0) then
                -- Sebelum Character spawn (misal sedang di layar pembuka PLAY) -> tetap klik tombol PLAY otomatis!
                if AutoSeatEnabled or SleepModeEnabled or ProEngine.Hop.PendingAutoResume then
                    if FindAndClickStartPlayButton(playerGui) then
                        task.wait(0.8)
                    end
                end
            else
                local isSeated = humanoid.Sit or (humanoid.SeatPart ~= nil)
                local votingOrStarting = IsVotingOrStartingUiVisible(playerGui)
                local matchEndShown = IsMatchEndUiVisible(playerGui)

                -- Jika layar akhir match (ELIMINATED / WINNER) tampil -> catat Win/Lose & lepas kunci match
                if matchEndShown then
                    SleepStats.ActiveTurnAt = 0
                    DetectAndRecordMatchOutcome(playerGui)
                end

                local matchLocked = IsInActiveMatchLock(playerGui, isSeated, humanoid.SeatPart, matchStartedInSeat)

                if isSeated then
                    if not wasSeated then
                        wasSeated = true
                        seatedSince = os.clock()
                        peekedTableListInSeat = false
                        local activeUiNow = IsActiveMatchUiVisible(playerGui) or votingOrStarting
                        if not activeUiNow then
                            -- Kursi baru untuk menunggu: bersihkan sisa ActiveTurnAt match lama agar tidak salah kunci!
                            SleepStats.ActiveTurnAt = 0
                            matchStartedInSeat = false
                            matchLocked = false
                            CurrentMatchRound = 1
                            PromptTurnCount = 0
                            Attrition.LockedSuffix = ""
                            Attrition.HitCount = 0
                            TableThreat.MaxLevel = 0
                            TableThreat.ProName = ""
                            TableThreat.IsProMatch = false
                        end
                    end

                    -- Jika sedang Voting kesulitan atau Starting countdown -> JANGAN berdiri, dan otomatis vote Classic!
                    if votingOrStarting then
                        matchStartedInSeat = true
                        SleepStats.ActiveTurnAt = os.clock()
                        if AutoSeatEnabled or SleepModeEnabled then
                            FindAndClickClassicVote(playerGui, true)
                        end
                    end

                    -- Kunci matchStartedInSeat HANYA dari sinyal pertandingan nyata (UI aktif / prompt / ronde / kata terpakai)
                    if IsActiveMatchUiVisible(playerGui) or PromptTurnCount > 0 or CurrentMatchRound > 1 or MatchUsedCount > 0 then
                        matchStartedInSeat = true
                    end

                    if matchStartedInSeat or matchLocked or IsAutoTyping then
                        SleepStats.LastMatchAt = os.clock()
                    end

                    -- Jika tanpa sengaja terduduk di ayunan / kursi air / kursi tribun Arena saat jalan -> LANGSUNG berdiri!
                    -- PENTING: DILARANG KERAS berdiri jika matchStartedInSeat / matchLocked / Voting / Starting aktif!
                    if AutoSeatEnabled and not matchStartedInSeat and not matchLocked and not votingOrStarting
                        and not IsAutoTyping and not HasActiveGameInput(playerGui) then
                        local curSeat = humanoid.SeatPart
                        if curSeat then
                            local badSeat = IsSwingOrPhysicsSeat(curSeat)
                                or ContainsSpectateText(curSeat:GetFullName())
                                or ContainsDecorativeSeatKeyword(curSeat:GetFullName())
                                or IsSeatNearWater(curSeat, CollectWaterParts())
                            if not badSeat then
                                local _, _, _, isConfirmedMatch, _, isSpecArena = InspectTableStatus(curSeat)
                                if isSpecArena and not isConfirmedMatch then
                                    badSeat = true
                                end
                            end
                            if badSeat then
                                MarkTableAvoided(curSeat.Position, 180)
                                SetStatus("Bukan kursi match • Berdiri...", COLORS.CUSTOM_TEXT)
                                humanoid.Jump = true
                                humanoid.Sit = false
                                wasSeated = false
                                unseatedSince = os.clock()
                                task.wait(0.5)
                            end
                        end
                    end

                    -- INSTANT TABLE UPGRADE (TANPA TUNGGU 1 MENIT!):
                    -- Jika sedang duduk menunggu (BELUM main, bukan matchLocked/voting) di meja kosong / 4P / Tim / 8P,
                    -- lalu ada meja lain yang terbuka & SUDAH ada orangnya (prioritas 1v1 > 3P > 4P > Tim > 8P),
                    -- LANGSUNG klik Leave & klik Join ke meja tersebut via Table List kiri atas!
                    local didInstantUpgrade = false
                    if AutoSeatEnabled and not matchStartedInSeat and not matchLocked and not votingOrStarting
                        and not IsAutoTyping and not HasActiveGameInput(playerGui)
                        and (humanoid.Sit or humanoid.SeatPart ~= nil)
                        and (os.clock() - seatedSince) >= 1.2
                        and (os.clock() - lastUpgradeHopAt) >= 3.5
                        and (os.clock() - lastUpgradeScanAt) >= 1.0 then
                        lastUpgradeScanAt = os.clock()
                        local curSeat = humanoid.SeatPart
                        local curPos = (curSeat and curSeat.Position) or rootPart.Position
                        local allSeatsNow = CollectAllSeats()
                        local curInProg, curWaiting, curCap, curIsTeam = false, 0, 0, false
                        local curOtherSeated, curNeighbors = 0, 0
                        if curSeat then
                            local _c1, _c2
                            curInProg, curWaiting, _c1, _c2, curCap, _, curIsTeam = InspectTableStatus(curSeat)
                            curOtherSeated, curNeighbors = CountNearbyOccupiedSeats(curSeat, allSeatsNow, 16)
                        end

                        if not curInProg then
                            -- Jika papan meja kita sendiri melaporkan rasio X/Y (mis. 1/4 -> curWaiting=1), gunakan itu agar 100% akurat!
                            local curOthers = (curCap >= 2 and curWaiting >= 1)
                                and math.max(0, curWaiting - 1)
                                or curOtherSeated
                            local curEffCap = (curCap > 0) and curCap or (curNeighbors + 1)
                            local curTier = GetTablePriorityTier(curEffCap, curIsTeam)
                            local waitElapsed = os.clock() - seatedSince

                            -- Jika meja kita SUDAH PENUH (mis. 2/2 di 1v1, 3/3, 4/4), JANGAN keluar — match segera mulai!
                            local curTableFull = (curEffCap >= 2 and (curOthers + 1) >= curEffCap)
                            if not curTableFull and not (curTier == 1 and curOthers >= 1) then
                                local listCand, isListOpen = ScanTableListEntries(playerGui, true)
                                -- Jika sedang menunggu (belum mulai) & panel Table List kiri atas tertutup, buka 1x agar bisa memantau meja terbuka secara real-time!
                                if not isListOpen and not peekedTableListInSeat and waitElapsed >= 1.8 then
                                    local toggleBtn = FindTableListToggleButton(playerGui)
                                    if toggleBtn then
                                        peekedTableListInSeat = true
                                        lastTableListToggleAt = os.clock()
                                        ClickJoinButton(toggleBtn)
                                        task.wait(0.35)
                                        if not IsDestroyed then
                                            listCand, isListOpen = ScanTableListEntries(playerGui, true)
                                        end
                                    end
                                end
                                local worldSeat, worldCand = FindBestAvailableSeat(rootPart, curSeat, false, curPos)
                                local bestCand = nil
                                if listCand and worldCand then
                                    bestCand = (listCand.score >= worldCand.score) and listCand or worldCand
                                else
                                    bestCand = listCand or worldCand
                                end

                                local shouldHop = false
                                if bestCand then
                                    -- 1. Kita duduk SENDIRIAN -> langsung pindah ke meja terbuka mana pun yang SUDAH ada orangnya (1v1/3P/4P/Tim langsung, 8P tunggu 3 dtk)!
                                    if curOthers == 0 and bestCand.waiting >= 1 and (bestCand.tier <= 4 or waitElapsed >= 3.0) then
                                        shouldHop = true
                                    -- 2. Ada meja prioritas LEBIH TINGGI yang sudah ada orangnya (mis. kita di 4P/Tim/8P, muncul 1v1 1/2 atau 3P 1/3-2/3)!
                                    elseif bestCand.waiting >= 1 and bestCand.tier < curTier then
                                        shouldHop = true
                                    -- 3. Di kelas ukuran meja yang sama (mis. kita 1/4 atau 2/4 di 4P), ada meja lain yang LEBIH RAMAI (mis. 2/4 atau 3/4) biar cepat mulai!
                                    elseif bestCand.waiting >= 1 and bestCand.tier == curTier and bestCand.waiting > curOthers then
                                        shouldHop = true
                                    -- 4. Jika kita sendirian di meja besar/4P/Tim >= 5 detik & ada meja kosong 1v1 (0/2), pindah ke 1v1
                                    elseif curOthers == 0 and curTier >= 3 and bestCand.tier == 1 and waitElapsed >= 5.0 then
                                        shouldHop = true
                                    end
                                end

                                if shouldHop and bestCand then
                                    didInstantUpgrade = true
                                    lastUpgradeHopAt = os.clock()
                                    SleepStats.ActiveTurnAt = 0
                                    MarkTableAvoided(curPos, 25)
                                    SetStatus("Upgrade meja -> " .. bestCand.label .. " • Leave...", COLORS.SEAT_TEXT)

                                    local clickedLeave = FindAndClickLeaveButton(playerGui)
                                    for step = 1, 8 do
                                        task.wait(0.15)
                                        if IsDestroyed or (not humanoid.Sit and humanoid.SeatPart == nil) then
                                            break
                                        end
                                        if step == 3 then
                                            if not clickedLeave then
                                                FindAndClickLeaveButton(playerGui)
                                            end
                                            humanoid.Sit = false
                                            humanoid.Jump = true
                                        elseif step == 6 then
                                            humanoid.Sit = false
                                            humanoid.Jump = true
                                        end
                                    end

                                    if not IsDestroyed and AutoSeatEnabled and not humanoid.Sit and humanoid.SeatPart == nil
                                        and not IsInActiveMatchLock(playerGui, false, nil, false) then
                                        wasSeated = false
                                        unseatedSince = os.clock()
                                        task.wait(0.15)
                                        -- Prioritas utama: buka Table List kiri atas & langsung klik Join untuk meja target!
                                        local joinedViaList = TryJoinBestFromTableList(playerGui, humanoid, true, false)
                                        if not joinedViaList and not humanoid.Sit and not IsDestroyed
                                            and not IsInActiveMatchLock(playerGui, false, nil, false) then
                                            local fallbackSeat = (worldSeat and worldSeat.Parent and worldSeat.Occupant == nil)
                                                and worldSeat or FindBestAvailableSeat(rootPart, curSeat, false, curPos)
                                            if fallbackSeat then
                                                MoveAndSitOnSeat(character, humanoid, rootPart, fallbackSeat, playerGui)
                                            end
                                        end
                                    end
                                end
                            end
                        end
                    end

                    -- Jika Auto-Seat aktif & duduk >= 1 menit (60 detik) BELUM MULAI -> klik tombol LEAVE & cari kursi lain!
                    -- DILARANG KERAS jalan saat pertandingan sedang berlangsung (matchStartedInSeat / matchLocked)!
                    if not didInstantUpgrade and AutoSeatEnabled and not matchStartedInSeat and not matchLocked and not votingOrStarting
                        and not IsAutoTyping and not HasActiveGameInput(playerGui)
                        and (os.clock() - seatedSince) >= CONFIG.AUTO_SEAT_WAIT_TIMEOUT then
                        local curSeat = humanoid.SeatPart
                        local curPos = (curSeat and curSeat.Position) or rootPart.Position
                        MarkTableAvoided(curPos, 50)

                        SetStatus("1 menit blm mulai • Leave...", COLORS.CUSTOM_TEXT)
                        local clickedLeave = FindAndClickLeaveButton(playerGui)
                        task.wait(0.6)
                        -- Jika masih duduk (tombol Leave tidak ada atau belum merespons), coba klik lagi + lompat sebagai cadangan
                        if not IsDestroyed and (humanoid.Sit or humanoid.SeatPart ~= nil) then
                            if not clickedLeave then
                                FindAndClickLeaveButton(playerGui)
                            end
                            humanoid.Jump = true
                            task.wait(0.6)
                        end

                        if not IsDestroyed and AutoSeatEnabled and not humanoid.Sit and not IsInActiveMatchLock(playerGui, false, nil, false) then
                            wasSeated = false
                            unseatedSince = os.clock()
                            local joinedViaList = TryJoinBestFromTableList(playerGui, humanoid, true, false)
                            if not joinedViaList and not humanoid.Sit then
                                local nextSeat = FindBestAvailableSeat(rootPart, curSeat, false, curPos)
                                if nextSeat then
                                    MoveAndSitOnSeat(character, humanoid, rootPart, nextSeat, playerGui)
                                elseif SleepModeEnabled then
                                    WanderForTables(humanoid, rootPart)
                                end
                            end
                        else
                            seatedSince = os.clock()
                        end
                    end
                elseif matchLocked and not matchEndShown then
                    -- PERLINDUNGAN TENGAH MATCH (RONDE 5/10+):
                    -- Jika humanoid.Sit sempat kedip false / kursi memakai weld custom saat game sedang berlangsung,
                    -- DIAM DI TEMPAT! JANGAN pindah kursi, JANGAN teleport, JANGAN reset ronde!
                    SleepStats.LastMatchAt = os.clock()
                    if votingOrStarting and (AutoSeatEnabled or SleepModeEnabled) then
                        FindAndClickClassicVote(playerGui, true)
                    end
                else
                    if wasSeated then
                        wasSeated = false
                        SleepStats.ActiveTurnAt = 0
                        if matchStartedInSeat then
                            SleepStats.Matches += 1
                        end
                        matchStartedInSeat = false
                        unseatedSince = os.clock()
                        CurrentMatchRound = 1
                        PromptTurnCount = 0
                        -- Match baru selesai / berdiri dari kursi: JANGAN reset UsedWords (lintas match/Achievement),
                        -- hanya reset MatchUsedWords agar match baru tetap pakai kata-kata baru!
                        if ResetMatchWords then
                            ResetMatchWords("Match selesai • Riwayat kata tetap disimpan")
                        end
                    end

                    -- Jika sedang fase Voting/Starting, tetap klik Classic dan JANGAN lari mencari kursi lain!
                    if votingOrStarting then
                        if AutoSeatEnabled or SleepModeEnabled then
                            FindAndClickClassicVote(playerGui, false)
                        end
                    elseif AutoSeatEnabled and not IsAutoTyping and not HasActiveGameInput(playerGui) then
                        -- Jika layar pembuka tombol PLAY masih tampil di atas karakter -> klik PLAY dulu agar masuk lobi!
                        if FindAndClickStartPlayButton(playerGui) then
                            task.wait(0.8)
                        end

                        -- Jika tanpa sengaja sedang mode Spectate, otomatis keluar dulu
                        if FindAndClickStopSpectate(playerGui) then
                            SetStatus("Keluar mode Spectate...", COLORS.CUSTOM_TEXT)
                            task.wait(0.5)
                        end

                        -- Jika ada popup hasil match (Menang/Kalah/Lobby), tutup otomatis agar lanjut cari meja
                        if DismissMatchEndPopup(playerGui) then
                            SetStatus("Tutup layar hasil match...", COLORS.SEAT_TEXT)
                            task.wait(0.5)
                        end

                        -- Di lobi: cek & klaim hadiah quest otomatis (tiap 35 detik)
                        if CONFIG.AUTO_CLAIM_QUEST and TryAutoClaimQuestReward(playerGui) then
                            task.wait(0.35)
                        end

                        local sinceStand = (unseatedSince > 0) and (os.clock() - unseatedSince) or 99
                        if sinceStand >= 2.0 and not IsInActiveMatchLock(playerGui, false, nil, false) then
                            -- 1. Prioritas utama: buka Table List kiri atas & langsung klik Join untuk meja terbaik (1v1 > 3P > 4P > Tim > 8P)!
                            local joinedViaList = TryJoinBestFromTableList(playerGui, humanoid, true, false)
                            -- 2. Jika belum duduk lewat Table List, cek tombol Join kontekstual lalu cari kursi 3D terbaik
                            if not joinedViaList and not humanoid.Sit and AutoSeatEnabled and not IsDestroyed
                                and not IsInActiveMatchLock(playerGui, false, nil, false) then
                                if FindAndClickJoinButton(playerGui, nil) then
                                    SetStatus("Menekan tombol Join...", COLORS.SEAT_TEXT)
                                    task.wait(0.5)
                                end
                            end
                            if not humanoid.Sit and AutoSeatEnabled and not IsDestroyed
                                and not IsInActiveMatchLock(playerGui, false, nil, false) then
                                SetStatus("Cari kursi (1v1 > 3P > 4P > 8P)...", COLORS.SEAT_TEXT)
                                local targetSeat = FindBestAvailableSeat(rootPart, nil)
                                if targetSeat then
                                    MoveAndSitOnSeat(character, humanoid, rootPart, targetSeat, playerGui)
                                elseif SleepModeEnabled then
                                    WanderForTables(humanoid, rootPart)
                                end
                            end
                        end
                    end
                end
            end

            task.wait(CONFIG.AUTO_SEAT_SCAN_INTERVAL)
        end
    end)
end

LoadBlacklist()
LoadUsedHistory()
UpdateUsedCounter()
LoadDictionary()
StartAutoDetectLoop()
StartUsedWordTrackers()
StartAntiAfk()
StartAutoSeatLoop()
StartSleepWatchdog()

--[=[
    ============================================================================
    [OPSIONAL] CUSTOM PATH AUTO-DETECT VIA DARK DEX
    ============================================================================
    Jika bermain di map Sambung Kata lain yang format UI-nya berbeda, hapus
    tanda komentar blok ini dan ganti path `TargetLabel`.

    task.spawn(function()
        local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
        local ok, TargetLabel = pcall(function()
            return playerGui
                :WaitForChild("SambungKataUI", 10)
                :WaitForChild("MainFrame", 10)
                :WaitForChild("TargetLabel", 10)
        end)
        if not ok or not TargetLabel or not TargetLabel:IsA("TextLabel") then return end

        local function ApplyDetectedText()
            local letters = ExtractShortPrefix(TargetLabel.Text)
            if letters then
                IsProgrammaticSearch = true
                SearchBox.Text = letters
                IsProgrammaticSearch = false
                UpdateSuggestions(letters)
            end
        end

        TrackConnection(TargetLabel:GetPropertyChangedSignal("Text"):Connect(ApplyDetectedText))
        ApplyDetectedText()
    end)
]=]