--[[
    ============================================================================
    SambungKataKiller — Compact 2-Word Floating HUD & Auto-Detect (KBBI Edition)
    Target Executor : Delta Executor (Roblox Luau - Mobile & PC)
    Theme           : Modern Dark Slate + Emerald Green (#10B981)
    ============================================================================
]]

-- // 0. ANTI-DUPLICATE & MEMORY LEAK CLEANUP //
if _G.SambungKataKillerCleanup then
    pcall(_G.SambungKataKillerCleanup)
end

local Players = game:GetService("Players")
local CoreGui = game:GetService("CoreGui")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local okVim, VirtualInputManager = pcall(function()
    return game:GetService("VirtualInputManager")
end)
if not okVim then
    VirtualInputManager = nil
end
local okTcs, TextChatService = pcall(function()
    return game:GetService("TextChatService")
end)
if not okTcs then
    TextChatService = nil
end

local GUI_NAME = "SambungKataKillerGUI"

local function GetGuiParent()
    local ok, parent = pcall(function()
        return CoreGui
    end)
    if ok and parent then
        return parent
    end
    if typeof(gethui) == "function" then
        return gethui()
    end
    return Players.LocalPlayer:WaitForChild("PlayerGui")
end

local GuiParent = GetGuiParent()
local existingGui = GuiParent:FindFirstChild(GUI_NAME)
if existingGui then
    existingGui:Destroy()
end

-- // 1. KONFIGURASI //
local CONFIG = {
    DICTIONARY_URL = "https://raw.githubusercontent.com/erwinnanda147258-cmd/sambungkata-kbbi/refs/heads/main/kbbi.txt",
    MAX_RESULTS = 15,
    WINDOW_WIDTH = 368,
    HEADER_HEIGHT = 36,
    QUICKBAR_HEIGHT = 48,
    COMPACT_HEIGHT = 86,       -- Mode default: Header + 2 kata mengambang di atas
    EXPANDED_HEIGHT = 395,     -- Mode expand (+): Menampilkan full 15 rekomendasi
    AUTO_DETECT_INTERVAL = 0.3,
    -- Kecepatan Auto-Type (detik per huruf, ada sedikit variasi acak agar natural)
    TYPE_SPEEDS = {
        [1] = { name = "NRM", label = "Normal", minDelay = 0.11, maxDelay = 0.17 },
        [2] = { name = "FST", label = "Cepat",  minDelay = 0.06, maxDelay = 0.095 },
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
    TIER2_BG      = Color3.fromRGB(19, 78, 74),    -- #134E4A
    TIER2_TEXT    = Color3.fromRGB(94, 234, 212),  -- #5EEAD4
    USED_BG       = Color3.fromRGB(69, 10, 10),    -- #450A0A (Merah Redup)
    USED_STROKE   = Color3.fromRGB(153, 27, 27),   -- #991B1B
    USED_TEXT     = Color3.fromRGB(248, 113, 113), -- #F87171
    TEXT_PRIMARY  = Color3.fromRGB(248, 250, 252), -- #F8FAFC
    TEXT_MUTED    = Color3.fromRGB(148, 163, 184), -- #94A3B8
    DANGER        = Color3.fromRGB(239, 68, 68),   -- #EF4444
}

-- // 2. STATE & CONNECTION TRACKING //
local Connections = {}
local WordsByFirstChar = {}
local WordSet = {}          -- Lookup cepat O(1): WordSet[word] = true (untuk auto-track kata pemain lain)
local UsedWords = {}
local UsedCount = 0
local TotalWordsLoaded = 0
local IsDictionaryLoaded = false
local IsExpanded = false -- Default: mode ringkas 2 kata mengambang di atas!
local IsDestroyed = false
local IsProgrammaticSearch = false
local IsAutoTyping = false
local AutoDetectEnabled = true
local AutoTypeMode = 0   -- 0 = OFF, 1 = Normal (NRM), 2 = Sedikit Lebih Cepat (FST)
local TypingSessionId = 0
local LastDetectedPrompt = ""
local LastAutoTypedPrompt = ""
local CurrentTopResults = {}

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

-- // 3. SISTEM SKORING AKHIRAN MEMATIKAN (GetKillerScore) //
local PRIORITY_1_SUFFIXES = {
    { suffix = "ks", score = 115 },
    { suffix = "ps", score = 114 },
    { suffix = "kh", score = 113 },
    { suffix = "lm", score = 112 },
    { suffix = "ns", score = 111 },
    { suffix = "rn", score = 110 },
    { suffix = "rt", score = 109 },
    { suffix = "x",  score = 108 },
    { suffix = "q",  score = 107 },
    { suffix = "z",  score = 106 },
    { suffix = "v",  score = 104 },
    { suffix = "f",  score = 100 },
}

-- Bonus kluster konsonan & huruf akhir sulit (di bawah Prioritas 1, di atas Prioritas 2)
local BONUS_KILLER_SUFFIXES = {
    "sk", "sp", "st", "kt", "nt", "pt", "lt", "lf", "lk", "lp",
    "rk", "rm", "rs", "rf", "rg", "rb", "rd", "rp",
    "nd", "nk", "mp", "mb", "sy", "ny", "w", "y", "j", "c",
}

local PRIORITY_2_SUFFIXES = {
    { suffix = "ang", score = 62 },
    { suffix = "ing", score = 61 },
    { suffix = "ung", score = 60 },
    { suffix = "eng", score = 59 },
    { suffix = "ong", score = 58 },
    { suffix = "eo",  score = 57 },
    { suffix = "io",  score = 56 },
    { suffix = "ua",  score = 55 },
    { suffix = "ia",  score = 54 },
    { suffix = "eu",  score = 53 },
    { suffix = "oe",  score = 53 },
    { suffix = "ue",  score = 53 },
    { suffix = "oi",  score = 52 },
    { suffix = "ui",  score = 52 },
    { suffix = "ea",  score = 51 },
    { suffix = "oa",  score = 51 },
    { suffix = "ie",  score = 51 },
    { suffix = "ai",  score = 50 },
    { suffix = "au",  score = 50 },
    { suffix = "ng",  score = 48 },
}

-- Prioritas 3: Akhiran konsonan keras & tajam (-ik, -uk, -ok, -ek, -is)
local PRIORITY_3_SUFFIXES = {
    "ik", "uk", "ok", "ek", "is",
}

local function EndsWith(str, suffix)
    local strLen = #str
    local sufLen = #suffix
    if strLen < sufLen then
        return false
    end
    return string.sub(str, strLen - sufLen + 1) == suffix
end

local function GetKillerScore(word)
    for _, rule in ipairs(PRIORITY_1_SUFFIXES) do
        if EndsWith(word, rule.suffix) then
            return rule.score, 1, rule.suffix
        end
    end
    for _, suffix in ipairs(BONUS_KILLER_SUFFIXES) do
        if EndsWith(word, suffix) then
            return 75, 1, suffix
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

-- // 4. PEMBUATAN FLOATING HUD MODERN (DEFAULT: 2 KATA MENGAMBANG DI ATAS) //
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = GUI_NAME
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.DisplayOrder = 999
ScreenGui.Parent = GuiParent

local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Size = UDim2.new(0, CONFIG.WINDOW_WIDTH, 0, CONFIG.COMPACT_HEIGHT)
MainFrame.Position = UDim2.new(0.5, -math.floor(CONFIG.WINDOW_WIDTH / 2), 0, 12)
MainFrame.BackgroundColor3 = COLORS.BG_MAIN
MainFrame.BackgroundTransparency = 0.06
MainFrame.BorderSizePixel = 0
MainFrame.ClipsDescendants = true
MainFrame.Parent = ScreenGui

local MainCorner = Instance.new("UICorner")
MainCorner.CornerRadius = UDim.new(0, 11)
MainCorner.Parent = MainFrame

local MainStroke = Instance.new("UIStroke")
MainStroke.Color = COLORS.BORDER
MainStroke.Thickness = 1.2
MainStroke.Transparency = 0.25
MainStroke.Parent = MainFrame

local TopAccentBar = Instance.new("Frame")
TopAccentBar.Name = "TopAccentBar"
TopAccentBar.Size = UDim2.new(1, 0, 0, 2)
TopAccentBar.Position = UDim2.new(0, 0, 0, 0)
TopAccentBar.BackgroundColor3 = COLORS.ACCENT
TopAccentBar.BorderSizePixel = 0
TopAccentBar.ZIndex = 5
TopAccentBar.Parent = MainFrame

-- Header Bar (Area Drag + Mini SearchBox + Tombol Kontrol)
local Header = Instance.new("Frame")
Header.Name = "Header"
Header.Size = UDim2.new(1, 0, 0, CONFIG.HEADER_HEIGHT)
Header.Position = UDim2.new(0, 0, 0, 0)
Header.BackgroundColor3 = COLORS.BG_HEADER
Header.BorderSizePixel = 0
Header.Active = true
Header.Parent = MainFrame

local HeaderDivider = Instance.new("Frame")
HeaderDivider.Size = UDim2.new(1, 0, 0, 1)
HeaderDivider.Position = UDim2.new(0, 0, 1, -1)
HeaderDivider.BackgroundColor3 = COLORS.BORDER
HeaderDivider.BackgroundTransparency = 0.55
HeaderDivider.BorderSizePixel = 0
HeaderDivider.Parent = Header

local StatusDot = Instance.new("Frame")
StatusDot.Name = "StatusDot"
StatusDot.Size = UDim2.new(0, 8, 0, 8)
StatusDot.Position = UDim2.new(0, 10, 0.5, -4)
StatusDot.BackgroundColor3 = COLORS.ACCENT
StatusDot.BorderSizePixel = 0
StatusDot.Parent = Header

local DotCorner = Instance.new("UICorner")
DotCorner.CornerRadius = UDim.new(1, 0)
DotCorner.Parent = StatusDot

-- Inline SearchBox langsung di header (praktis untuk manual maupun lihat hasil auto-detect)
local SearchContainer = Instance.new("Frame")
SearchContainer.Name = "SearchContainer"
SearchContainer.Size = UDim2.new(1, -214, 0, 24)
SearchContainer.Position = UDim2.new(0, 24, 0.5, -12)
SearchContainer.BackgroundColor3 = COLORS.BG_SURFACE
SearchContainer.BorderSizePixel = 0
SearchContainer.Parent = Header

local SearchCorner = Instance.new("UICorner")
SearchCorner.CornerRadius = UDim.new(0, 6)
SearchCorner.Parent = SearchContainer

local SearchStroke = Instance.new("UIStroke")
SearchStroke.Color = COLORS.BORDER
SearchStroke.Thickness = 1
SearchStroke.Parent = SearchContainer

local SearchBox = Instance.new("TextBox")
SearchBox.Name = "SearchBox"
SearchBox.Size = UDim2.new(1, -24, 1, 0)
SearchBox.Position = UDim2.new(0, 7, 0, 0)
SearchBox.BackgroundTransparency = 1
SearchBox.Font = Enum.Font.GothamBold
SearchBox.PlaceholderText = "Awalan (auto)..."
SearchBox.PlaceholderColor3 = COLORS.TEXT_MUTED
SearchBox.Text = ""
SearchBox.TextColor3 = COLORS.TEXT_PRIMARY
SearchBox.TextSize = 12
SearchBox.TextXAlignment = Enum.TextXAlignment.Left
SearchBox.ClearTextOnFocus = false
SearchBox.Parent = SearchContainer

local ClearSearchBtn = Instance.new("TextButton")
ClearSearchBtn.Name = "ClearSearchBtn"
ClearSearchBtn.Size = UDim2.new(0, 20, 0, 20)
ClearSearchBtn.Position = UDim2.new(1, -22, 0.5, -10)
ClearSearchBtn.BackgroundTransparency = 1
ClearSearchBtn.BorderSizePixel = 0
ClearSearchBtn.Font = Enum.Font.GothamBold
ClearSearchBtn.Text = "×"
ClearSearchBtn.TextColor3 = COLORS.TEXT_MUTED
ClearSearchBtn.TextSize = 14
ClearSearchBtn.Visible = false
ClearSearchBtn.Parent = SearchContainer

local function CreateHeaderButton(name, text, width, rightOffset, bgColor, textColor)
    local btn = Instance.new("TextButton")
    btn.Name = name
    btn.Size = UDim2.new(0, width, 0, 24)
    btn.Position = UDim2.new(1, rightOffset, 0.5, -12)
    btn.BackgroundColor3 = bgColor
    btn.BorderSizePixel = 0
    btn.AutoButtonColor = false
    btn.Font = Enum.Font.GothamBold
    btn.Text = text
    btn.TextColor3 = textColor
    btn.TextSize = 10
    btn.Parent = Header

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 6)
    corner.Parent = btn

    return btn
end

local AutoBtn = CreateHeaderButton("AutoBtn", "AUTO", 38, -184, COLORS.ACCENT_DARK, COLORS.ACCENT_TEXT)
local TypeBtn = CreateHeaderButton("TypeBtn", "OFF", 40, -142, COLORS.BG_SURFACE, COLORS.TEXT_MUTED)
local ResetBtn = CreateHeaderButton("ResetBtn", "RST", 34, -98, COLORS.BG_SURFACE, COLORS.ACCENT_TEXT)
local ExpandBtn = CreateHeaderButton("ExpandBtn", "+", 24, -60, COLORS.BG_SURFACE, COLORS.TEXT_PRIMARY)
local CloseBtn = CreateHeaderButton("CloseBtn", "X", 24, -32, Color3.fromRGB(69, 10, 10), COLORS.USED_TEXT)

-- // 4B. BAR 2 KATA MENGAMBANG (SELALU TAMPIL DI ATAS) //
local QuickBar = Instance.new("Frame")
QuickBar.Name = "QuickBar"
QuickBar.Size = UDim2.new(1, -16, 0, CONFIG.QUICKBAR_HEIGHT - 8)
QuickBar.Position = UDim2.new(0, 8, 0, CONFIG.HEADER_HEIGHT + 5)
QuickBar.BackgroundTransparency = 1
QuickBar.Parent = MainFrame

local QuickEmptyLabel = Instance.new("TextLabel")
QuickEmptyLabel.Name = "QuickEmptyLabel"
QuickEmptyLabel.Size = UDim2.new(1, 0, 1, 0)
QuickEmptyLabel.BackgroundTransparency = 1
QuickEmptyLabel.Font = Enum.Font.GothamMedium
QuickEmptyLabel.Text = "Memuat database kamus KBBI..."
QuickEmptyLabel.TextColor3 = COLORS.TEXT_MUTED
QuickEmptyLabel.TextSize = 11
QuickEmptyLabel.TextTruncate = Enum.TextTruncate.AtEnd
QuickEmptyLabel.Parent = QuickBar

local QuickSlots = {}

local function CreateQuickSlot(index)
    local btn = Instance.new("TextButton")
    btn.Name = "QuickWord_" .. tostring(index)
    btn.Size = UDim2.new(0.5, -3, 1, 0)
    btn.Position = index == 1 and UDim2.new(0, 0, 0, 0) or UDim2.new(0.5, 3, 0, 0)
    btn.BackgroundColor3 = COLORS.BG_SURFACE
    btn.BorderSizePixel = 0
    btn.AutoButtonColor = false
    btn.Text = ""
    btn.Visible = false
    btn.Parent = QuickBar

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 8)
    corner.Parent = btn

    local stroke = Instance.new("UIStroke")
    stroke.Color = COLORS.ACCENT
    stroke.Thickness = 1.2
    stroke.Transparency = 0.35
    stroke.Parent = btn

    local wordLbl = Instance.new("TextLabel")
    wordLbl.Name = "WordLabel"
    wordLbl.Size = UDim2.new(1, -52, 1, 0)
    wordLbl.Position = UDim2.new(0, 9, 0, 0)
    wordLbl.BackgroundTransparency = 1
    wordLbl.Font = Enum.Font.GothamBold
    wordLbl.Text = ""
    wordLbl.TextColor3 = COLORS.TEXT_PRIMARY
    wordLbl.TextSize = 14
    wordLbl.TextXAlignment = Enum.TextXAlignment.Left
    wordLbl.TextTruncate = Enum.TextTruncate.AtEnd
    wordLbl.Parent = btn

    local badge = Instance.new("TextLabel")
    badge.Name = "Badge"
    badge.Size = UDim2.new(0, 40, 0, 18)
    badge.Position = UDim2.new(1, -46, 0.5, -9)
    badge.BackgroundColor3 = COLORS.ACCENT_DARK
    badge.BorderSizePixel = 0
    badge.Font = Enum.Font.GothamBold
    badge.Text = ""
    badge.TextColor3 = COLORS.ACCENT_TEXT
    badge.TextSize = 9
    badge.Parent = btn

    local badgeCorner = Instance.new("UICorner")
    badgeCorner.CornerRadius = UDim.new(0, 5)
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

-- // 4C. EXPANDED BODY (OPSIONAL SAAT TEKAN '+': FULL 15 KATA + FOOTER) //
local ExpandedBody = Instance.new("Frame")
ExpandedBody.Name = "ExpandedBody"
ExpandedBody.Size = UDim2.new(1, 0, 1, -(CONFIG.HEADER_HEIGHT + CONFIG.QUICKBAR_HEIGHT))
ExpandedBody.Position = UDim2.new(0, 0, 0, CONFIG.HEADER_HEIGHT + CONFIG.QUICKBAR_HEIGHT)
ExpandedBody.BackgroundTransparency = 1
ExpandedBody.Visible = false
ExpandedBody.Parent = MainFrame

local ExpandDivider = Instance.new("Frame")
ExpandDivider.Size = UDim2.new(1, -16, 0, 1)
ExpandDivider.Position = UDim2.new(0, 8, 0, 0)
ExpandDivider.BackgroundColor3 = COLORS.BORDER
ExpandDivider.BackgroundTransparency = 0.55
ExpandDivider.BorderSizePixel = 0
ExpandDivider.Parent = ExpandedBody

local HintLabel = Instance.new("TextLabel")
HintLabel.Name = "HintLabel"
HintLabel.Size = UDim2.new(1, -20, 0, 16)
HintLabel.Position = UDim2.new(0, 10, 0, 5)
HintLabel.BackgroundTransparency = 1
HintLabel.Font = Enum.Font.Gotham
HintLabel.Text = "Top 15 Rekomendasi • Tap kata untuk salin & tandai terpakai"
HintLabel.TextColor3 = COLORS.TEXT_MUTED
HintLabel.TextSize = 10
HintLabel.TextXAlignment = Enum.TextXAlignment.Left
HintLabel.Parent = ExpandedBody

local ResultScroll = Instance.new("ScrollingFrame")
ResultScroll.Name = "ResultScroll"
ResultScroll.Size = UDim2.new(1, -16, 1, -54)
ResultScroll.Position = UDim2.new(0, 8, 0, 24)
ResultScroll.BackgroundTransparency = 1
ResultScroll.BorderSizePixel = 0
ResultScroll.ScrollBarThickness = 4
ResultScroll.ScrollBarImageColor3 = COLORS.ACCENT
ResultScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
ResultScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
ResultScroll.Parent = ExpandedBody

local ResultLayout = Instance.new("UIListLayout")
ResultLayout.SortOrder = Enum.SortOrder.LayoutOrder
ResultLayout.Padding = UDim.new(0, 4)
ResultLayout.Parent = ResultScroll

local ResultPadding = Instance.new("UIPadding")
ResultPadding.PaddingRight = UDim.new(0, 6)
ResultPadding.PaddingBottom = UDim.new(0, 4)
ResultPadding.Parent = ResultScroll

local RetryBtn = Instance.new("TextButton")
RetryBtn.Name = "RetryBtn"
RetryBtn.Size = UDim2.new(0, 120, 0, 26)
RetryBtn.Position = UDim2.new(0.5, -60, 0.5, -13)
RetryBtn.BackgroundColor3 = COLORS.ACCENT
RetryBtn.BorderSizePixel = 0
RetryBtn.Font = Enum.Font.GothamBold
RetryBtn.Text = "Coba Muat Ulang"
RetryBtn.TextColor3 = COLORS.BG_MAIN
RetryBtn.TextSize = 11
RetryBtn.Visible = false
RetryBtn.ZIndex = 6
RetryBtn.Parent = QuickBar

local RetryCorner = Instance.new("UICorner")
RetryCorner.CornerRadius = UDim.new(0, 6)
RetryCorner.Parent = RetryBtn

-- Footer Status Bar (tampil saat mode Expanded)
local Footer = Instance.new("Frame")
Footer.Name = "Footer"
Footer.Size = UDim2.new(1, 0, 0, 26)
Footer.Position = UDim2.new(0, 0, 1, -26)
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

local StatusLabel = Instance.new("TextLabel")
StatusLabel.Name = "StatusLabel"
StatusLabel.Size = UDim2.new(1, -96, 1, 0)
StatusLabel.Position = UDim2.new(0, 10, 0, 0)
StatusLabel.BackgroundTransparency = 1
StatusLabel.Font = Enum.Font.GothamMedium
StatusLabel.Text = "Memuat KBBI..."
StatusLabel.TextColor3 = COLORS.TEXT_MUTED
StatusLabel.TextSize = 11
StatusLabel.TextXAlignment = Enum.TextXAlignment.Left
StatusLabel.TextTruncate = Enum.TextTruncate.AtEnd
StatusLabel.Parent = Footer

local UsedCounterLabel = Instance.new("TextLabel")
UsedCounterLabel.Name = "UsedCounterLabel"
UsedCounterLabel.Size = UDim2.new(0, 84, 1, 0)
UsedCounterLabel.Position = UDim2.new(1, -92, 0, 0)
UsedCounterLabel.BackgroundTransparency = 1
UsedCounterLabel.Font = Enum.Font.GothamBold
UsedCounterLabel.Text = "Terpakai: 0"
UsedCounterLabel.TextColor3 = COLORS.ACCENT
UsedCounterLabel.TextSize = 11
UsedCounterLabel.TextXAlignment = Enum.TextXAlignment.Right
UsedCounterLabel.Parent = Footer

-- // 5. HELPER UI & DRAG SYSTEM (PC + MOBILE TOUCH) //
local function SetStatus(text, color)
    if IsDestroyed then return end
    StatusLabel.Text = text
    StatusLabel.TextColor3 = color or COLORS.TEXT_MUTED
end

local function UpdateUsedCounter()
    if IsDestroyed then return end
    UsedCounterLabel.Text = "Terpakai: " .. tostring(UsedCount)
    ResetBtn.Text = UsedCount > 0 and ("R:" .. tostring(UsedCount)) or "RST"
end

-- Dragging support untuk Mouse & Touch (Delta Android / iOS / PC)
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
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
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
        end
    end))
end

TrackConnection(SearchBox.Focused:Connect(function()
    TweenService:Create(SearchStroke, TweenInfo.new(0.15), { Color = COLORS.ACCENT }):Play()
end))

TrackConnection(SearchBox.FocusLost:Connect(function()
    TweenService:Create(SearchStroke, TweenInfo.new(0.15), { Color = COLORS.BORDER }):Play()
end))

-- // 6. LOGIKA RENDER 2 KATA MENGAMBANG + LIST 15 KATA //
local function StyleQuickSlot(slot, entry, isUsed)
    if isUsed then
        slot.Button.BackgroundColor3 = COLORS.USED_BG
        slot.Stroke.Color = COLORS.USED_STROKE
        slot.Stroke.Transparency = 0.25
        slot.WordLabel.TextColor3 = COLORS.USED_TEXT
        slot.Badge.BackgroundColor3 = Color3.fromRGB(127, 29, 29)
        slot.Badge.TextColor3 = COLORS.USED_TEXT
        slot.Badge.Text = "USED"
    else
        slot.Button.BackgroundColor3 = COLORS.BG_SURFACE
        slot.WordLabel.TextColor3 = COLORS.TEXT_PRIMARY
        if entry.tier == 1 then
            slot.Stroke.Color = COLORS.ACCENT
            slot.Stroke.Transparency = 0.3
            slot.Badge.BackgroundColor3 = COLORS.ACCENT_DARK
            slot.Badge.TextColor3 = COLORS.ACCENT_TEXT
            slot.Badge.Text = "-" .. string.upper(entry.suffix)
        elseif entry.tier == 2 then
            slot.Stroke.Color = COLORS.BORDER
            slot.Stroke.Transparency = 0.45
            slot.Badge.BackgroundColor3 = COLORS.TIER2_BG
            slot.Badge.TextColor3 = COLORS.TIER2_TEXT
            slot.Badge.Text = "-" .. string.upper(entry.suffix)
        else
            slot.Stroke.Color = COLORS.BORDER
            slot.Stroke.Transparency = 0.6
            slot.Badge.BackgroundColor3 = COLORS.BG_MAIN
            slot.Badge.TextColor3 = COLORS.TEXT_MUTED
            slot.Badge.Text = tostring(#entry.word) .. "H"
        end
    end
end

local AutoTypeWord -- Forward declaration (didefinisikan di bagian 9B)

local function MarkWordAsUsed(word)
    local copied = CopyToClipboard(word)
    if not UsedWords[word] then
        UsedWords[word] = true
        UsedCount += 1
        UpdateUsedCounter()
    end

    if copied then
        SetStatus("Disalin: " .. word, COLORS.ACCENT)
    else
        SetStatus("Ditandai terpakai: " .. word, COLORS.USED_TEXT)
    end
end

-- Hubungkan klik pada 2 tombol cepat mengambang
for _, slot in ipairs(QuickSlots) do
    TrackConnection(slot.Button.MouseButton1Click:Connect(function()
        if not slot.Entry then return end
        local word = slot.Entry.word
        MarkWordAsUsed(word)
        StyleQuickSlot(slot, slot.Entry, true)

        -- Sinkronkan warna jika kata yang sama juga ada di list expanded
        local listBtn = ResultScroll:FindFirstChild("Word_" .. word)
        if listBtn and listBtn:IsA("TextButton") then
            listBtn.BackgroundColor3 = COLORS.USED_BG
        end

        -- Jika Auto-Type aktif (NRM / FST), langsung ketikkan kata yang dipilih
        if AutoTypeMode > 0 and AutoTypeWord then
            local activePrefix = string.lower(string.gsub(SearchBox.Text or "", "[^%a]", ""))
            AutoTypeWord(word, activePrefix, false)
        end
    end))
end

local function ClearResultButtons()
    for _, child in ipairs(ResultScroll:GetChildren()) do
        if child:IsA("TextButton") then
            child:Destroy()
        end
    end
end

local function CreateWordButton(entry, rank)
    local word = entry.word
    local isUsed = UsedWords[word] == true

    local itemBtn = Instance.new("TextButton")
    itemBtn.Name = "Word_" .. word
    itemBtn.LayoutOrder = rank
    itemBtn.Size = UDim2.new(1, 0, 0, 32)
    itemBtn.BackgroundColor3 = isUsed and COLORS.USED_BG or COLORS.BG_SURFACE
    itemBtn.BorderSizePixel = 0
    itemBtn.AutoButtonColor = false
    itemBtn.Text = ""
    itemBtn.Parent = ResultScroll

    local itemCorner = Instance.new("UICorner")
    itemCorner.CornerRadius = UDim.new(0, 7)
    itemCorner.Parent = itemBtn

    local itemStroke = Instance.new("UIStroke")
    itemStroke.Color = isUsed and COLORS.USED_STROKE
        or (entry.tier == 1 and COLORS.ACCENT or COLORS.BORDER)
    itemStroke.Thickness = (entry.tier == 1 and not isUsed) and 1.2 or 1
    itemStroke.Transparency = (entry.tier == 1 and not isUsed) and 0.35 or 0.55
    itemStroke.Parent = itemBtn

    local rankLbl = Instance.new("TextLabel")
    rankLbl.Size = UDim2.new(0, 22, 1, 0)
    rankLbl.Position = UDim2.new(0, 8, 0, 0)
    rankLbl.BackgroundTransparency = 1
    rankLbl.Font = Enum.Font.GothamBold
    rankLbl.Text = tostring(rank) .. "."
    rankLbl.TextColor3 = isUsed and COLORS.USED_TEXT or COLORS.TEXT_MUTED
    rankLbl.TextSize = 11
    rankLbl.TextXAlignment = Enum.TextXAlignment.Left
    rankLbl.Parent = itemBtn

    local wordLbl = Instance.new("TextLabel")
    wordLbl.Size = UDim2.new(1, -108, 1, 0)
    wordLbl.Position = UDim2.new(0, 30, 0, 0)
    wordLbl.BackgroundTransparency = 1
    wordLbl.Font = Enum.Font.GothamBold
    wordLbl.Text = word
    wordLbl.TextColor3 = isUsed and COLORS.USED_TEXT or COLORS.TEXT_PRIMARY
    wordLbl.TextSize = 13
    wordLbl.TextXAlignment = Enum.TextXAlignment.Left
    wordLbl.TextTruncate = Enum.TextTruncate.AtEnd
    wordLbl.Parent = itemBtn

    local badge = Instance.new("TextLabel")
    badge.Size = UDim2.new(0, 64, 0, 18)
    badge.Position = UDim2.new(1, -72, 0.5, -9)
    badge.BorderSizePixel = 0
    badge.Font = Enum.Font.GothamBold
    badge.TextSize = 10
    badge.Parent = itemBtn

    local badgeCorner = Instance.new("UICorner")
    badgeCorner.CornerRadius = UDim.new(0, 5)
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
        else
            itemBtn.BackgroundColor3 = COLORS.BG_SURFACE
            if entry.tier == 1 then
                itemStroke.Color = COLORS.ACCENT
                itemStroke.Transparency = 0.35
                badge.BackgroundColor3 = COLORS.ACCENT_DARK
                badge.TextColor3 = COLORS.ACCENT_TEXT
                badge.Text = "P1 -" .. string.upper(entry.suffix)
            elseif entry.tier == 2 then
                itemStroke.Color = COLORS.BORDER
                itemStroke.Transparency = 0.5
                badge.BackgroundColor3 = COLORS.TIER2_BG
                badge.TextColor3 = COLORS.TIER2_TEXT
                badge.Text = "P2 -" .. string.upper(entry.suffix)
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
        if not UsedWords[word] then
            TweenService:Create(itemBtn, TweenInfo.new(0.1), { BackgroundColor3 = COLORS.BG_HOVER }):Play()
        end
    end)

    itemBtn.MouseLeave:Connect(function()
        if not UsedWords[word] then
            TweenService:Create(itemBtn, TweenInfo.new(0.1), { BackgroundColor3 = COLORS.BG_SURFACE }):Play()
        end
    end)

    itemBtn.MouseButton1Click:Connect(function()
        MarkWordAsUsed(word)
        ApplyVisualState(true)

        -- Sinkronkan warna jika kata yang sama sedang tampil di 2 tombol cepat atas
        for _, slot in ipairs(QuickSlots) do
            if slot.Entry and slot.Entry.word == word then
                StyleQuickSlot(slot, slot.Entry, true)
            end
        end

        if AutoTypeMode > 0 and AutoTypeWord then
            local activePrefix = string.lower(string.gsub(SearchBox.Text or "", "[^%a]", ""))
            AutoTypeWord(word, activePrefix, false)
        end
    end)
end

local function HideQuickSlots(message)
    CurrentTopResults = {}
    for _, slot in ipairs(QuickSlots) do
        slot.Entry = nil
        slot.Button.Visible = false
    end
    QuickEmptyLabel.Visible = true
    QuickEmptyLabel.Text = message
end

local function UpdateSuggestions(rawQuery)
    if IsDestroyed then return end

    ClearResultButtons()
    ResultScroll.CanvasPosition = Vector2.new(0, 0)

    local cleaned = string.lower(string.gsub(rawQuery or "", "[^%a]", ""))
    ClearSearchBtn.Visible = #(rawQuery or "") > 0

    if not IsDictionaryLoaded then
        HideQuickSlots("Database KBBI belum dimuat...")
        return
    end

    if #cleaned == 0 then
        HideQuickSlots("Menunggu huruf awalan (AUTO) atau ketik manual...")
        return
    end

    local firstChar = string.sub(cleaned, 1, 1)
    local bucket = WordsByFirstChar[firstChar]
    if not bucket then
        HideQuickSlots("Tidak ada kata KBBI dengan awalan \"" .. string.upper(cleaned) .. "\"")
        return
    end

    local prefixLen = #cleaned
    local results = {}

    for i = 1, #bucket do
        local entry = bucket[i]
        if not UsedWords[entry.word] then
            -- Pastikan kata benar-benar kelanjutan (lebih panjang dari awalan jika awalan >= 2 huruf)
            local validLength = (prefixLen == 1) or (#entry.word > prefixLen)
            if validLength and (prefixLen == 1 or string.sub(entry.word, 1, prefixLen) == cleaned) then
                table.insert(results, entry)
                if #results >= CONFIG.MAX_RESULTS then
                    break
                end
            end
        end
    end

    if #results == 0 then
        HideQuickSlots("Tidak ada kata tersisa untuk \"" .. string.upper(cleaned) .. "\" (tekan RST)")
        return
    end

    CurrentTopResults = results

    -- Tampilkan Top 2 kata di Floating QuickBar atas!
    QuickEmptyLabel.Visible = false
    for idx = 1, 2 do
        local slot = QuickSlots[idx]
        local entry = results[idx]
        if entry then
            slot.Entry = entry
            slot.WordLabel.Text = entry.word
            slot.Button.Size = (#results == 1) and UDim2.new(1, 0, 1, 0) or UDim2.new(0.5, -3, 1, 0)
            StyleQuickSlot(slot, entry, UsedWords[entry.word] == true)
            slot.Button.Visible = true
        else
            slot.Entry = nil
            slot.Button.Visible = false
        end
    end

    -- Render daftar lengkap (maksimal 15 kata) untuk mode Expand (+)
    for rank, entry in ipairs(results) do
        CreateWordButton(entry, rank)
    end

    return results
end

-- // 7. DOWNLOAD & PARSING KAMUS KBBI VIA game:HttpGet //
local function LoadDictionary()
    if IsDestroyed then return end

    IsDictionaryLoaded = false
    RetryBtn.Visible = false
    HideQuickSlots("Mengunduh database KBBI dari GitHub...")
    StatusDot.BackgroundColor3 = Color3.fromRGB(245, 158, 11)
    SetStatus("Mengunduh kbbi.txt...", COLORS.TEXT_MUTED)

    task.spawn(function()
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

        table.clear(WordsByFirstChar)
        table.clear(WordSet)
        local count = 0

        for line in string.gmatch(response, "[^\r\n]+") do
            local word = string.lower(string.gsub(line, "%s+", ""))
            -- Wajib minimal 3 huruf, alfabetis murni, dan punya minimal 1 huruf vokal
            -- (otomatis membuang singkatan seperti pns, kdrt, bps, mrt, sks, tv)
            if #word >= 3 and not WordSet[word] and string.match(word, "^%a+$") and string.match(word, "[aiueo]") then
                WordSet[word] = true
                count += 1

                local firstChar = string.sub(word, 1, 1)
                local bucket = WordsByFirstChar[firstChar]
                if not bucket then
                    bucket = {}
                    WordsByFirstChar[firstChar] = bucket
                end

                local score, tier, suffix = GetKillerScore(word)
                table.insert(bucket, {
                    word = word,
                    score = score,
                    tier = tier,
                    suffix = suffix,
                })
            end
        end

        for _, bucket in pairs(WordsByFirstChar) do
            table.sort(bucket, function(a, b)
                if a.score ~= b.score then
                    return a.score > b.score
                end
                -- Prioritaskan kata baku 4+ huruf di atas kata 3 huruf yang sering ditolak game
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
        end

        if IsDestroyed then return end

        TotalWordsLoaded = count
        IsDictionaryLoaded = count > 0

        if IsDictionaryLoaded then
            StatusDot.BackgroundColor3 = COLORS.ACCENT
            SetStatus("Siap • " .. tostring(TotalWordsLoaded) .. " kata KBBI", COLORS.ACCENT)
            UpdateSuggestions(SearchBox.Text)
        else
            StatusDot.BackgroundColor3 = COLORS.DANGER
            HideQuickSlots("")
            RetryBtn.Visible = true
            SetStatus("Error: 0 kata dimuat", COLORS.USED_TEXT)
        end
    end)
end

-- // 8. EVENT HANDLERS //
TrackConnection(SearchBox:GetPropertyChangedSignal("Text"):Connect(function()
    if IsProgrammaticSearch then
        return
    end
    UpdateSuggestions(SearchBox.Text)
end))

TrackConnection(ClearSearchBtn.MouseButton1Click:Connect(function()
    SearchBox.Text = ""
    LastDetectedPrompt = ""
    LastAutoTypedPrompt = ""
    SearchBox:CaptureFocus()
end))

TrackConnection(RetryBtn.MouseButton1Click:Connect(function()
    LoadDictionary()
end))

-- Toggle Auto-Detect Soal (1-4 huruf awalan)
TrackConnection(AutoBtn.MouseButton1Click:Connect(function()
    AutoDetectEnabled = not AutoDetectEnabled
    if AutoDetectEnabled then
        AutoBtn.BackgroundColor3 = COLORS.ACCENT_DARK
        AutoBtn.TextColor3 = COLORS.ACCENT_TEXT
        LastDetectedPrompt = ""
        SetStatus("Auto-Detect: AKTIF", COLORS.ACCENT)
    else
        AutoBtn.BackgroundColor3 = COLORS.BG_SURFACE
        AutoBtn.TextColor3 = COLORS.TEXT_MUTED
        SetStatus("Auto-Detect: NONAKTIF (manual)", COLORS.TEXT_MUTED)
    end
end))

-- Toggle Auto-Type & 2 Mode Kecepatan: OFF -> NRM (Normal) -> FST (Sedikit Lebih Cepat)
TrackConnection(TypeBtn.MouseButton1Click:Connect(function()
    AutoTypeMode = (AutoTypeMode + 1) % 3
    if AutoTypeMode == 0 then
        TypingSessionId += 1 -- Hentikan ketikan yang sedang berjalan
        IsAutoTyping = false
        LastAutoTypedPrompt = ""
        TypeBtn.Text = "OFF"
        TypeBtn.BackgroundColor3 = COLORS.BG_SURFACE
        TypeBtn.TextColor3 = COLORS.TEXT_MUTED
        SetStatus("Auto-Type: NONAKTIF", COLORS.TEXT_MUTED)
    elseif AutoTypeMode == 1 then
        LastAutoTypedPrompt = ""
        TypeBtn.Text = "NRM"
        TypeBtn.BackgroundColor3 = COLORS.ACCENT_DARK
        TypeBtn.TextColor3 = COLORS.ACCENT_TEXT
        SetStatus("Auto-Type: NORMAL (natural)", COLORS.ACCENT)
    else
        LastAutoTypedPrompt = ""
        TypeBtn.Text = "FST"
        TypeBtn.BackgroundColor3 = Color3.fromRGB(120, 53, 15) -- Amber gelap
        TypeBtn.TextColor3 = Color3.fromRGB(252, 211, 77)      -- Amber terang
        SetStatus("Auto-Type: SEDIKIT LEBIH CEPAT", Color3.fromRGB(252, 211, 77))
    end
end))

-- Reset Riwayat Kata Terpakai
TrackConnection(ResetBtn.MouseButton1Click:Connect(function()
    table.clear(UsedWords)
    UsedCount = 0
    LastDetectedPrompt = ""
    LastAutoTypedPrompt = ""
    UpdateUsedCounter()
    SetStatus("Riwayat kata terpakai direset!", COLORS.ACCENT)
    UpdateSuggestions(SearchBox.Text)
end))

-- Toggle Compact (2 kata mengambang) <-> Expanded (full 15 kata)
TrackConnection(ExpandBtn.MouseButton1Click:Connect(function()
    IsExpanded = not IsExpanded
    ExpandBtn.Text = IsExpanded and "-" or "+"
    ExpandedBody.Visible = IsExpanded

    local targetHeight = IsExpanded and CONFIG.EXPANDED_HEIGHT or CONFIG.COMPACT_HEIGHT
    TweenService:Create(MainFrame, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        Size = UDim2.new(0, CONFIG.WINDOW_WIDTH, 0, targetHeight),
    }):Play()
end))

-- Cleanup Global (mencegah memory leak saat ditutup atau dijalankan ulang)
local function Cleanup()
    if IsDestroyed then return end
    IsDestroyed = true
    TypingSessionId += 1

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
local function IsInstanceVisible(inst, stopAt)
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

local IGNORED_UI_TOKENS = {
    vip = true, wpm = true, fps = true, ping = true, afk = true,
    new = true, max = true, top = true, off = true, nrm = true,
    fst = true, rst = true, auto = true, used = true, pro = true,
    lvl = true, exp = true, win = true, lose = true, rank = true,
    shop = true, play = true, mute = true, chat = true, menu = true,
}

local function ExtractShortPrefix(rawText)
    if typeof(rawText) ~= "string" then
        return nil
    end
    local stripped = string.gsub(rawText, "<[^>]+>", "")
    local trimmed = string.match(stripped, "^%s*(.-)%s*$") or ""
    local lower = string.lower(trimmed)
    -- Mendukung 1 sampai 4 huruf awalan (misal: N, LA, KI, KSE, ANG) & abaikan label UI
    if #lower >= 1 and #lower <= 4 and string.match(lower, "^%a+$") and not IGNORED_UI_TOKENS[lower] then
        return lower
    end
    return nil
end

local function DetectPromptFromPlayerGui(playerGui)
    for _, obj in ipairs(playerGui:GetDescendants()) do
        if obj:IsA("TextLabel") and IsInstanceVisible(obj, playerGui) then
            local raw = string.gsub(obj.Text or "", "<[^>]+>", "")
            local lowerText = string.lower(raw)

            if string.find(lowerText, "starts with", 1, true)
                or string.find(lowerText, "awalan", 1, true)
                or string.find(lowerText, "dimulai", 1, true) then
                -- Kasus 1: Teks menyatu (misal "Starts with: KSE")
                local inline = string.match(lowerText, "starts%s+with%s*:?%s*(%a+)")
                    or string.match(lowerText, "awalan%s*:?%s*(%a+)")
                    or string.match(lowerText, "dimulai%s*:?%s*(%a+)")
                if inline and #inline >= 1 and #inline <= 4 and not IGNORED_UI_TOKENS[inline] then
                    return inline
                end

                -- Kasus 2: Huruf di TextLabel badge terpisah di samping "Starts with:"
                -- Hanya cek saudara yang posisinya dekat secara fisik (<= 220px) agar tidak salah tangkap label lain!
                local originPos = obj.AbsolutePosition
                local containers = { obj.Parent, obj.Parent and obj.Parent.Parent }
                for _, container in ipairs(containers) do
                    if container and container ~= playerGui then
                        for _, sibling in ipairs(container:GetDescendants()) do
                            if sibling ~= obj and sibling:IsA("TextLabel") and IsInstanceVisible(sibling, playerGui) then
                                local dist = (sibling.AbsolutePosition - originPos).Magnitude
                                if dist <= 220 then
                                    local found = ExtractShortPrefix(sibling.Text)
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

local function DetectPromptFromHeadBillboard(character)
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

-- // 9B. AUTO-TYPE ENGINE (AKURAT 100% SESUAI REKOMENDASI & ANTI DOUBLE-PREFIX) //
local function FindGameTextBox()
    -- Prioritas 1: TextBox yang sedang difokuskan oleh game (bukan SearchBox milik kita)
    local focused = UserInputService:GetFocusedTextBox()
    if focused and focused ~= SearchBox and not focused:IsDescendantOf(ScreenGui) and focused.TextEditable then
        local fullName = string.lower(focused:GetFullName())
        if not string.find(fullName, "chat", 1, true) then
            return focused
        end
    end

    -- Prioritas 2: Cari TextBox aktif & terlihat di PlayerGui (abaikan GUI chat / search UI)
    local localPlayer = Players.LocalPlayer
    local playerGui = localPlayer and localPlayer:FindFirstChild("PlayerGui")
    if not playerGui then
        return nil
    end

    for _, obj in ipairs(playerGui:GetDescendants()) do
        if obj:IsA("TextBox") and obj ~= SearchBox and not obj:IsDescendantOf(ScreenGui)
            and obj.TextEditable and IsInstanceVisible(obj, playerGui) then
            local fullName = string.lower(obj:GetFullName())
            if not string.find(fullName, "chat", 1, true)
                and not string.find(fullName, "search", 1, true) then
                return obj
            end
        end
    end

    return nil
end

local function SendSingleKey(keyCode)
    if not VirtualInputManager then return end
    pcall(function()
        VirtualInputManager:SendKeyEvent(true, keyCode, false, game)
        task.wait(0.025)
        VirtualInputManager:SendKeyEvent(false, keyCode, false, game)
    end)
end

AutoTypeWord = function(word, expectedPrefix, withReactionDelay)
    if IsDestroyed or AutoTypeMode == 0 or typeof(word) ~= "string" or #word == 0 then
        return
    end

    -- Verifikasi ketat: kata WAJIB cocok dengan huruf awalan saat ini!
    local cleanPrefix = string.lower(string.gsub(expectedPrefix or "", "[^%a]", ""))
    if #cleanPrefix > 0 and string.sub(word, 1, #cleanPrefix) ~= cleanPrefix then
        SetStatus("Dibatalkan: kata tidak cocok awalan " .. string.upper(cleanPrefix), COLORS.USED_TEXT)
        return
    end

    TypingSessionId += 1
    local mySession = TypingSessionId
    local speed = CONFIG.TYPE_SPEEDS[AutoTypeMode] or CONFIG.TYPE_SPEEDS[1]

    task.spawn(function()
        -- Jeda reaksi natural singkat saat dipicu otomatis oleh Auto-Detect
        if withReactionDelay then
            local reactTime = (AutoTypeMode == 1) and (0.35 + math.random() * 0.2) or (0.18 + math.random() * 0.12)
            task.wait(reactTime)
            if IsDestroyed or mySession ~= TypingSessionId or AutoTypeMode == 0 then
                return
            end
        end

        -- Pastikan kolom ketik game benar-benar terbuka (berarti benar giliran kamu!)
        local targetBox = FindGameTextBox()
        if not targetBox and withReactionDelay then
            -- Tunggu sebentar jika kolom ketik game sedang animasi muncul
            for _ = 1, 8 do
                task.wait(0.1)
                if IsDestroyed or mySession ~= TypingSessionId or AutoTypeMode == 0 then
                    return
                end
                targetBox = FindGameTextBox()
                if targetBox then
                    break
                end
            end
        end

        -- JANGAN mengetik ngawur jika kolom ketik game tidak terbuka (bukan giliran kamu)
        if not targetBox then
            if not withReactionDelay then
                SetStatus("Disalin (buka kolom ketik game dulu): " .. word, COLORS.USED_TEXT)
            end
            return
        end

        IsAutoTyping = true

        -- Tandai kata sebagai terpakai hanya setelah kolom ketik game dipastikan terbuka!
        MarkWordAsUsed(word)
        for _, slot in ipairs(QuickSlots) do
            if slot.Entry and slot.Entry.word == word then
                StyleQuickSlot(slot, slot.Entry, true)
            end
        end

        SetStatus("Mengetik (" .. speed.label .. "): " .. word, COLORS.ACCENT)

        pcall(function()
            targetBox:CaptureFocus()
        end)
        task.wait(0.05)

        if IsDestroyed or mySession ~= TypingSessionId or AutoTypeMode == 0 or not targetBox.Parent then
            IsAutoTyping = false
            return
        end

        -- Tentukan apakah game sudah mengisi huruf awalan atau meminta ketik lanjutan saja
        local existingRaw = targetBox.Text or ""
        local existingClean = string.lower(string.gsub(existingRaw, "%s+", ""))
        local textToType = word
        local typedBuffer = ""

        if #existingClean > 0 and string.sub(word, 1, #existingClean) == existingClean then
            -- Kolom game sudah terisi awalan (misal "N" atau "LA"), cukup lanjutkan sisa hurufnya!
            typedBuffer = existingRaw
            textToType = string.sub(word, #existingClean + 1)
        else
            local phLower = string.lower(targetBox.PlaceholderText or "")
            local isContinuationHint = string.find(phLower, "lanjut", 1, true)
                or string.find(phLower, "sisa", 1, true)
                or string.find(phLower, "continue", 1, true)
                or string.find(phLower, "rest", 1, true)

            if isContinuationHint and #cleanPrefix > 0 and string.sub(word, 1, #cleanPrefix) == cleanPrefix then
                targetBox.Text = ""
                typedBuffer = ""
                textToType = string.sub(word, #cleanPrefix + 1)
            else
                targetBox.Text = ""
                typedBuffer = ""
                textToType = word
            end
        end

        -- Ketik huruf demi huruf dengan buffer deterministik (anti huruf meleset/dobel)
        local checkedAutoPrepend = (#existingClean > 0)
        local idx = 1
        while idx <= #textToType do
            if IsDestroyed or mySession ~= TypingSessionId or AutoTypeMode == 0 then
                IsAutoTyping = false
                return
            end
            if not targetBox or not targetBox.Parent or not IsInstanceVisible(targetBox, Players.LocalPlayer.PlayerGui) then
                IsAutoTyping = false
                return
            end

            local ch = string.sub(textToType, idx, idx)
            typedBuffer = typedBuffer .. ch
            targetBox.Text = typedBuffer

            -- Deteksi dini pada huruf pertama: jika game otomatis menggandakan awalan (misal "n" jadi "nn"),
            -- langsung koreksi ke mode ketik kelanjutan saja!
            if not checkedAutoPrepend and idx == 1 and #cleanPrefix > 0 then
                checkedAutoPrepend = true
                task.wait(0.03)
                local actualAfterFirst = string.lower(targetBox.Text or "")
                if actualAfterFirst == (cleanPrefix .. ch) then
                    local remainder = string.sub(word, #cleanPrefix + 1)
                    typedBuffer = ""
                    targetBox.Text = ""
                    textToType = remainder
                    idx = 1
                    continue
                end
            end

            idx += 1
            local delayTime = speed.minDelay + math.random() * (speed.maxDelay - speed.minDelay)
            task.wait(delayTime)
        end

        if IsDestroyed or mySession ~= TypingSessionId or AutoTypeMode == 0 then
            IsAutoTyping = false
            return
        end

        -- Jeda natural singkat sebelum submit Enter
        task.wait(0.1 + math.random() * 0.08)
        SendSingleKey(Enum.KeyCode.Return)
        pcall(function()
            targetBox:ReleaseFocus(true)
        end)

        IsAutoTyping = false
        SetStatus("Terkirim: " .. word, COLORS.ACCENT)
    end)
end

local function StartAutoDetectLoop()
    task.spawn(function()
        local localPlayer = Players.LocalPlayer
        local playerGui = localPlayer:WaitForChild("PlayerGui")

        while not IsDestroyed do
            if AutoDetectEnabled and IsDictionaryLoaded then
                local ok, detected = pcall(function()
                    return DetectPromptFromPlayerGui(playerGui)
                        or DetectPromptFromHeadBillboard(localPlayer.Character)
                end)

                if ok and detected then
                    if detected ~= LastDetectedPrompt then
                        LastDetectedPrompt = detected
                        LastAutoTypedPrompt = ""
                        TypingSessionId += 1
                        IsAutoTyping = false

                        -- Perbarui SearchBox & rekomendasi SECARA SINKRON agar CurrentTopResults
                        -- dan QuickSlots[1] 100% sinkron sebelum Auto-Type membaca katanya!
                        IsProgrammaticSearch = true
                        SearchBox.Text = detected
                        IsProgrammaticSearch = false
                        UpdateSuggestions(detected)
                        SetStatus("Auto-Detect: " .. string.upper(detected), COLORS.ACCENT)
                    end

                    -- Jalankan Auto-Type HANYA jika giliran kamu (kolom ketik game aktif),
                    -- belum mengetik untuk giliran ini, dan ambil PERSIS kata dari QuickSlots[1]!
                    local gameBox = FindGameTextBox()
                    if not gameBox then
                        -- Jika kolom ketik game menghilang (giliran selesai), reset kunci giliran
                        LastAutoTypedPrompt = ""
                    elseif AutoTypeMode > 0 and not IsAutoTyping and LastAutoTypedPrompt ~= detected then
                        local topSlot = QuickSlots[1]
                        local topWord = topSlot and topSlot.Entry and topSlot.Entry.word
                        if topWord and not UsedWords[topWord] and string.sub(topWord, 1, #detected) == detected then
                            LastAutoTypedPrompt = detected
                            AutoTypeWord(topWord, detected, true)
                        end
                    end
                end
            end
            task.wait(CONFIG.AUTO_DETECT_INTERVAL)
        end
    end)
end

-- // 9C. AUTO-TRACK KATA TERPAKAI (DIRI SENDIRI & PEMAIN LAIN) //
local function ExtractSingleValidWord(rawText)
    if typeof(rawText) ~= "string" then
        return nil
    end
    local stripped = string.gsub(rawText, "<[^>]+>", "")
    local trimmed = string.match(stripped, "^%s*(.-)%s*$") or ""
    local lower = string.lower(trimmed)
    -- Minimal 3 huruf & terdaftar di database KBBI agar tidak salah tandai awalan 1-2 huruf / teks UI
    if #lower >= 3 and string.match(lower, "^%a+$") and WordSet[lower] then
        return lower
    end
    return nil
end

local function MarkExternalWordUsed(word, sourceName)
    if IsDestroyed or not IsDictionaryLoaded or not word then
        return
    end
    if UsedWords[word] or not WordSet[word] then
        return
    end

    UsedWords[word] = true
    UsedCount += 1
    UpdateUsedCounter()

    local tag = sourceName and (" (" .. sourceName .. ")") or ""
    SetStatus("Terpakai" .. tag .. ": " .. word, COLORS.USED_TEXT)

    -- Jika kata yang baru dipakai orang lain sedang tampil di 2 rekomendasi atas,
    -- langsung refresh supaya diganti kata segar yang belum terpakai!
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

local function ResolveManualTypedWord(rawText)
    if typeof(rawText) ~= "string" then
        return nil
    end
    local stripped = string.gsub(rawText, "<[^>]+>", "")
    local trimmed = string.lower(string.match(stripped, "^%s*(.-)%s*$") or "")
    if #trimmed == 0 or not string.match(trimmed, "^%a+$") then
        return nil
    end

    -- Cek 1: Jika user mengetik kata lengkap (misal "lateks")
    if #trimmed >= 3 and WordSet[trimmed] then
        return trimmed
    end

    -- Cek 2: Jika game hanya meminta ketik kelanjutannya (misal awalan "la", user ketik "faz" -> "lafaz")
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

local function StartUsedWordTrackers()
    -- 1. Tangkap kata yang diketik MANUAL oleh kamu di TextBox game
    --    (melacak live setiap ketikan agar tetap tertangkap walau game langsung mengosongkan TextBox saat Enter!)
    local activeBoxConn = nil
    local lastTypedBuffer = ""

    local function CommitManualBuffer(textBox)
        if IsAutoTyping then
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
        if IsDestroyed or IsAutoTyping or not textBox or textBox == SearchBox or textBox:IsDescendantOf(ScreenGui) then
            return
        end

        if activeBoxConn and activeBoxConn.Connected then
            activeBoxConn:Disconnect()
        end
        lastTypedBuffer = textBox.Text or ""

        activeBoxConn = TrackConnection(textBox:GetPropertyChangedSignal("Text"):Connect(function()
            if IsDestroyed or IsAutoTyping then return end
            local current = textBox.Text or ""
            if #current > 0 then
                lastTypedBuffer = current
            elseif #lastTypedBuffer > 0 then
                -- TextBox tiba-tiba kosong saat Enter ditekan -> simpan kata terakhir yang diketik!
                CommitManualBuffer(nil)
            end
        end))
    end))

    TrackConnection(UserInputService.TextBoxFocusReleased:Connect(function(textBox)
        if IsDestroyed or not textBox or textBox == SearchBox or textBox:IsDescendantOf(ScreenGui) then
            return
        end
        CommitManualBuffer(textBox)
        if activeBoxConn and activeBoxConn.Connected then
            activeBoxConn:Disconnect()
            activeBoxConn = nil
        end
    end))

    -- 2. Tangkap kata dari Chat Modern (TextChatService)
    if TextChatService then
        pcall(function()
            TrackConnection(TextChatService.MessageReceived:Connect(function(message)
                if IsDestroyed or not message then return end
                local word = ExtractSingleValidWord(message.Text)
                if word then
                    local sender = (message.TextSource and message.TextSource.Name) or "Chat"
                    MarkExternalWordUsed(word, sender)
                end
            end))
        end)
    end

    -- 3. Tangkap kata dari Chat Legacy (player.Chatted) untuk semua pemain
    local function HookPlayerChat(plr)
        TrackConnection(plr.Chatted:Connect(function(msg)
            if IsDestroyed then return end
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

    -- 4. Tangkap kata dari BillboardGui di atas kepala SEMUA pemain (diri sendiri & lawan di meja)
    task.spawn(function()
        -- Weak-key table agar TextLabel yang sudah dihancurkan otomatis di-GC (bebas memory leak)
        local labelState = setmetatable({}, { __mode = "k" })

        while not IsDestroyed do
            if IsDictionaryLoaded then
                for _, plr in ipairs(Players:GetPlayers()) do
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

                                        -- Abaikan label nama pemain sendiri
                                        if curr ~= plrNameLower and curr ~= displayLower then
                                            local state = labelState[child]
                                            if not state then
                                                labelState[child] = { text = curr, ticks = 0 }
                                            else
                                                local prev = state.text
                                                if curr ~= prev then
                                                    -- Jika teks sebelumnya valid KBBI dan sekarang berubah/kosong
                                                    -- (bukan kelanjutan ketikan), berarti kata sebelumnya sudah dikirim!
                                                    if #prev >= 3 and WordSet[prev] then
                                                        local isStillTypingSame = (#curr > #prev and string.sub(curr, 1, #prev) == prev)
                                                        if not isStillTypingSame then
                                                            MarkExternalWordUsed(prev, plr.Name)
                                                        end
                                                    end
                                                    state.text = curr
                                                    state.ticks = 0
                                                else
                                                    -- Jika kata valid bertahan stabil >= 2 siklus (~0.7 detik), tandai terpakai
                                                    if #curr >= 3 and WordSet[curr] and not UsedWords[curr] then
                                                        state.ticks += 1
                                                        if state.ticks >= 2 then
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
            task.wait(0.35)
        end
    end)
end

LoadDictionary()
StartAutoDetectLoop()
StartUsedWordTrackers()

--[=[
    ============================================================================
    [OPSIONAL] CUSTOM PATH AUTO-DETECT VIA DARK DEX
    ============================================================================
    Jika suatu saat kamu bermain di map Sambung Kata lain yang format UI-nya
    berbeda, hapus tanda komentar di blok ini dan ganti path `TargetLabel`.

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
                SearchBox.Text = letters
            end
        end

        TrackConnection(TargetLabel:GetPropertyChangedSignal("Text"):Connect(ApplyDetectedText))
        ApplyDetectedText()
    end)
]=]
