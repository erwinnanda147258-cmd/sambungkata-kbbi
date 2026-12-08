--[[
    ============================================================================
    SambungKataKiller — Word Suggester & Auto-Copy Helper (KBBI Edition)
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

local GUI_NAME = "SambungKataKillerGUI"

-- Hapus sisa UI lama jika ada di CoreGui atau gethui()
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
    -- Ganti USERNAME dan REPO dengan milik GitHub kamu setelah upload kbbi.txt
    DICTIONARY_URL = "https://raw.githubusercontent.com/erwinnanda147258-cmd/sambungkata-kbbi/refs/heads/main/kbbi.txt",
    MAX_RESULTS = 15,
    WINDOW_WIDTH = 310,
    WINDOW_HEIGHT = 415,
    HEADER_HEIGHT = 42,
    AUTO_DETECT_INTERVAL = 0.35, -- Interval cek otomatis (detik)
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
local WordsByFirstChar = {} -- Indeks huruf pertama -> array { word, score, tier, suffix } (sudah tersortir)
local UsedWords = {}        -- Dictionary: UsedWords[word] = true
local UsedCount = 0
local TotalWordsLoaded = 0
local IsDictionaryLoaded = false
local IsMinimized = false
local IsDestroyed = false
local AutoDetectEnabled = true
local LastDetectedPrompt = ""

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
-- Urutan pengecekan: akhiran lebih panjang dicek terlebih dahulu dalam tier yang sama
local PRIORITY_1_SUFFIXES = {
    { suffix = "ks", score = 110 },
    { suffix = "ps", score = 109 },
    { suffix = "kh", score = 108 },
    { suffix = "lm", score = 107 },
    { suffix = "ns", score = 106 },
    { suffix = "rn", score = 105 },
    { suffix = "rt", score = 104 },
    { suffix = "z",  score = 103 },
    { suffix = "f",  score = 100 },
}

local PRIORITY_2_SUFFIXES = {
    { suffix = "ang", score = 60 },
    { suffix = "ing", score = 59 },
    { suffix = "ung", score = 58 },
    { suffix = "eo",  score = 56 },
    { suffix = "io",  score = 55 },
    { suffix = "ua",  score = 54 },
    { suffix = "ia",  score = 53 },
    { suffix = "ng",  score = 50 },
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
    -- Prioritas 1: Akhiran paling mematikan
    for _, rule in ipairs(PRIORITY_1_SUFFIXES) do
        if EndsWith(word, rule.suffix) then
            return rule.score, 1, rule.suffix
        end
    end

    -- Prioritas 2: Akhiran mematikan tingkat kedua
    for _, rule in ipairs(PRIORITY_2_SUFFIXES) do
        if EndsWith(word, rule.suffix) then
            return rule.score, 2, rule.suffix
        end
    end

    return 0, 0, nil
end

-- // 4. PEMBUATAN FLOATING GUI MODERN //
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = GUI_NAME
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.DisplayOrder = 999
ScreenGui.Parent = GuiParent

local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Size = UDim2.new(0, CONFIG.WINDOW_WIDTH, 0, CONFIG.WINDOW_HEIGHT)
MainFrame.Position = UDim2.new(1, -(CONFIG.WINDOW_WIDTH + 20), 0.5, -math.floor(CONFIG.WINDOW_HEIGHT / 2))
MainFrame.BackgroundColor3 = COLORS.BG_MAIN
MainFrame.BorderSizePixel = 0
MainFrame.ClipsDescendants = true
MainFrame.Parent = ScreenGui

local MainCorner = Instance.new("UICorner")
MainCorner.CornerRadius = UDim.new(0, 12)
MainCorner.Parent = MainFrame

local MainStroke = Instance.new("UIStroke")
MainStroke.Color = COLORS.BORDER
MainStroke.Thickness = 1.2
MainStroke.Transparency = 0.25
MainStroke.Parent = MainFrame

-- Garis aksen Emerald tipis di bagian paling atas frame
local TopAccentBar = Instance.new("Frame")
TopAccentBar.Name = "TopAccentBar"
TopAccentBar.Size = UDim2.new(1, 0, 0, 2)
TopAccentBar.Position = UDim2.new(0, 0, 0, 0)
TopAccentBar.BackgroundColor3 = COLORS.ACCENT
TopAccentBar.BorderSizePixel = 0
TopAccentBar.ZIndex = 5
TopAccentBar.Parent = MainFrame

-- Header Bar (Area Drag)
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
HeaderDivider.BackgroundTransparency = 0.5
HeaderDivider.BorderSizePixel = 0
HeaderDivider.Parent = Header

local StatusDot = Instance.new("Frame")
StatusDot.Name = "StatusDot"
StatusDot.Size = UDim2.new(0, 8, 0, 8)
StatusDot.Position = UDim2.new(0, 12, 0.5, -4)
StatusDot.BackgroundColor3 = COLORS.ACCENT
StatusDot.BorderSizePixel = 0
StatusDot.Parent = Header

local DotCorner = Instance.new("UICorner")
DotCorner.CornerRadius = UDim.new(1, 0)
DotCorner.Parent = StatusDot

local TitleLabel = Instance.new("TextLabel")
TitleLabel.Name = "TitleLabel"
TitleLabel.Size = UDim2.new(1, -172, 1, 0)
TitleLabel.Position = UDim2.new(0, 24, 0, 0)
TitleLabel.BackgroundTransparency = 1
TitleLabel.Font = Enum.Font.GothamBold
TitleLabel.Text = "SambungKataKiller"
TitleLabel.TextColor3 = COLORS.TEXT_PRIMARY
TitleLabel.TextSize = 12
TitleLabel.TextXAlignment = Enum.TextXAlignment.Left
TitleLabel.TextTruncate = Enum.TextTruncate.AtEnd
TitleLabel.Parent = Header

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

local AutoBtn = CreateHeaderButton("AutoBtn", "AUTO", 40, -142, COLORS.ACCENT_DARK, COLORS.ACCENT_TEXT)
local ResetBtn = CreateHeaderButton("ResetBtn", "RST", 34, -98, COLORS.BG_SURFACE, COLORS.ACCENT_TEXT)
local MinimizeBtn = CreateHeaderButton("MinimizeBtn", "-", 24, -60, COLORS.BG_SURFACE, COLORS.TEXT_PRIMARY)
local CloseBtn = CreateHeaderButton("CloseBtn", "X", 24, -32, Color3.fromRGB(69, 10, 10), COLORS.USED_TEXT)

-- Body Container
local BodyFrame = Instance.new("Frame")
BodyFrame.Name = "BodyFrame"
BodyFrame.Size = UDim2.new(1, 0, 1, -CONFIG.HEADER_HEIGHT)
BodyFrame.Position = UDim2.new(0, 0, 0, CONFIG.HEADER_HEIGHT)
BodyFrame.BackgroundTransparency = 1
BodyFrame.Parent = MainFrame

-- Search Container
local SearchContainer = Instance.new("Frame")
SearchContainer.Name = "SearchContainer"
SearchContainer.Size = UDim2.new(1, -20, 0, 36)
SearchContainer.Position = UDim2.new(0, 10, 0, 10)
SearchContainer.BackgroundColor3 = COLORS.BG_SURFACE
SearchContainer.BorderSizePixel = 0
SearchContainer.Parent = BodyFrame

local SearchCorner = Instance.new("UICorner")
SearchCorner.CornerRadius = UDim.new(0, 8)
SearchCorner.Parent = SearchContainer

local SearchStroke = Instance.new("UIStroke")
SearchStroke.Color = COLORS.BORDER
SearchStroke.Thickness = 1.2
SearchStroke.Parent = SearchContainer

local SearchBox = Instance.new("TextBox")
SearchBox.Name = "SearchBox"
SearchBox.Size = UDim2.new(1, -40, 1, 0)
SearchBox.Position = UDim2.new(0, 10, 0, 0)
SearchBox.BackgroundTransparency = 1
SearchBox.Font = Enum.Font.GothamMedium
SearchBox.PlaceholderText = "Ketik 1-3 huruf awalan (mis: ka, pr)..."
SearchBox.PlaceholderColor3 = COLORS.TEXT_MUTED
SearchBox.Text = ""
SearchBox.TextColor3 = COLORS.TEXT_PRIMARY
SearchBox.TextSize = 13
SearchBox.TextXAlignment = Enum.TextXAlignment.Left
SearchBox.ClearTextOnFocus = false
SearchBox.Parent = SearchContainer

local ClearSearchBtn = Instance.new("TextButton")
ClearSearchBtn.Name = "ClearSearchBtn"
ClearSearchBtn.Size = UDim2.new(0, 26, 0, 26)
ClearSearchBtn.Position = UDim2.new(1, -31, 0.5, -13)
ClearSearchBtn.BackgroundColor3 = COLORS.BG_MAIN
ClearSearchBtn.BackgroundTransparency = 0.4
ClearSearchBtn.BorderSizePixel = 0
ClearSearchBtn.Font = Enum.Font.GothamBold
ClearSearchBtn.Text = "×"
ClearSearchBtn.TextColor3 = COLORS.TEXT_MUTED
ClearSearchBtn.TextSize = 15
ClearSearchBtn.Visible = false
ClearSearchBtn.Parent = SearchContainer

local ClearCorner = Instance.new("UICorner")
ClearCorner.CornerRadius = UDim.new(0, 6)
ClearCorner.Parent = ClearSearchBtn

-- Info / Filter Hint Row
local HintLabel = Instance.new("TextLabel")
HintLabel.Name = "HintLabel"
HintLabel.Size = UDim2.new(1, -20, 0, 16)
HintLabel.Position = UDim2.new(0, 12, 0, 50)
HintLabel.BackgroundTransparency = 1
HintLabel.Font = Enum.Font.Gotham
HintLabel.Text = "Top 15 Kata • Prioritas akhiran mematikan di atas"
HintLabel.TextColor3 = COLORS.TEXT_MUTED
HintLabel.TextSize = 10
HintLabel.TextXAlignment = Enum.TextXAlignment.Left
HintLabel.Parent = BodyFrame

-- ScrollingFrame Rekomendasi Kata
local ResultScroll = Instance.new("ScrollingFrame")
ResultScroll.Name = "ResultScroll"
ResultScroll.Size = UDim2.new(1, -20, 1, -104)
ResultScroll.Position = UDim2.new(0, 10, 0, 70)
ResultScroll.BackgroundTransparency = 1
ResultScroll.BorderSizePixel = 0
ResultScroll.ScrollBarThickness = 4
ResultScroll.ScrollBarImageColor3 = COLORS.ACCENT
ResultScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
ResultScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
ResultScroll.Parent = BodyFrame

local ResultLayout = Instance.new("UIListLayout")
ResultLayout.SortOrder = Enum.SortOrder.LayoutOrder
ResultLayout.Padding = UDim.new(0, 5)
ResultLayout.Parent = ResultScroll

local ResultPadding = Instance.new("UIPadding")
ResultPadding.PaddingRight = UDim.new(0, 6)
ResultPadding.PaddingBottom = UDim.new(0, 4)
ResultPadding.Parent = ResultScroll

-- Placeholder State (saat kosong / loading / tidak ketemu)
local EmptyStateLabel = Instance.new("TextLabel")
EmptyStateLabel.Name = "EmptyStateLabel"
EmptyStateLabel.Size = UDim2.new(1, -20, 0, 70)
EmptyStateLabel.Position = UDim2.new(0, 10, 0, 120)
EmptyStateLabel.BackgroundTransparency = 1
EmptyStateLabel.Font = Enum.Font.GothamMedium
EmptyStateLabel.Text = "Memuat database kamus KBBI..."
EmptyStateLabel.TextColor3 = COLORS.TEXT_MUTED
EmptyStateLabel.TextSize = 12
EmptyStateLabel.TextWrapped = true
EmptyStateLabel.Parent = BodyFrame

-- Tombol Retry (muncul hanya jika HttpGet gagal)
local RetryBtn = Instance.new("TextButton")
RetryBtn.Name = "RetryBtn"
RetryBtn.Size = UDim2.new(0, 130, 0, 30)
RetryBtn.Position = UDim2.new(0.5, -65, 0, 195)
RetryBtn.BackgroundColor3 = COLORS.ACCENT
RetryBtn.BorderSizePixel = 0
RetryBtn.Font = Enum.Font.GothamBold
RetryBtn.Text = "Coba Muat Ulang"
RetryBtn.TextColor3 = COLORS.BG_MAIN
RetryBtn.TextSize = 12
RetryBtn.Visible = false
RetryBtn.Parent = BodyFrame

local RetryCorner = Instance.new("UICorner")
RetryCorner.CornerRadius = UDim.new(0, 8)
RetryCorner.Parent = RetryBtn

-- Footer Status Bar
local Footer = Instance.new("Frame")
Footer.Name = "Footer"
Footer.Size = UDim2.new(1, 0, 0, 28)
Footer.Position = UDim2.new(0, 0, 1, -28)
Footer.BackgroundColor3 = COLORS.BG_HEADER
Footer.BorderSizePixel = 0
Footer.Parent = BodyFrame

local FooterDivider = Instance.new("Frame")
FooterDivider.Size = UDim2.new(1, 0, 0, 1)
FooterDivider.Position = UDim2.new(0, 0, 0, 0)
FooterDivider.BackgroundColor3 = COLORS.BORDER
FooterDivider.BackgroundTransparency = 0.5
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

-- Fokus visual SearchBox
TrackConnection(SearchBox.Focused:Connect(function()
    TweenService:Create(SearchStroke, TweenInfo.new(0.15), { Color = COLORS.ACCENT }):Play()
end))

TrackConnection(SearchBox.FocusLost:Connect(function()
    TweenService:Create(SearchStroke, TweenInfo.new(0.15), { Color = COLORS.BORDER }):Play()
end))

-- // 6. LOGIKA RENDER & PENCARIAN KATA //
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
    itemBtn.Size = UDim2.new(1, 0, 0, 34)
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
    rankLbl.Size = UDim2.new(0, 24, 1, 0)
    rankLbl.Position = UDim2.new(0, 8, 0, 0)
    rankLbl.BackgroundTransparency = 1
    rankLbl.Font = Enum.Font.GothamBold
    rankLbl.Text = tostring(rank) .. "."
    rankLbl.TextColor3 = isUsed and COLORS.USED_TEXT or COLORS.TEXT_MUTED
    rankLbl.TextSize = 11
    rankLbl.TextXAlignment = Enum.TextXAlignment.Left
    rankLbl.Parent = itemBtn

    local wordLbl = Instance.new("TextLabel")
    wordLbl.Size = UDim2.new(1, -112, 1, 0)
    wordLbl.Position = UDim2.new(0, 32, 0, 0)
    wordLbl.BackgroundTransparency = 1
    wordLbl.Font = Enum.Font.GothamBold
    wordLbl.Text = word
    wordLbl.TextColor3 = isUsed and COLORS.USED_TEXT or COLORS.TEXT_PRIMARY
    wordLbl.TextSize = 13
    wordLbl.TextXAlignment = Enum.TextXAlignment.Left
    wordLbl.TextTruncate = Enum.TextTruncate.AtEnd
    wordLbl.Parent = itemBtn

    -- Badge Prioritas / Status Terpakai
    local badge = Instance.new("TextLabel")
    badge.Size = UDim2.new(0, 66, 0, 20)
    badge.Position = UDim2.new(1, -74, 0.5, -10)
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

    -- Hover Effect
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

    -- Klik: Auto-Copy ke Clipboard + Tandai UsedWords (merah redup)
    itemBtn.MouseButton1Click:Connect(function()
        local copied = CopyToClipboard(word)

        if not UsedWords[word] then
            UsedWords[word] = true
            UsedCount += 1
            UpdateUsedCounter()
        end

        ApplyVisualState(true)

        if copied then
            SetStatus("Disalin: " .. word, COLORS.ACCENT)
        else
            SetStatus("Terpakai (clipboard tidak didukung): " .. word, COLORS.USED_TEXT)
        end
    end)
end

local function UpdateSuggestions(rawQuery)
    if IsDestroyed then return end

    ClearResultButtons()
    ResultScroll.CanvasPosition = Vector2.new(0, 0)

    local cleaned = string.lower(string.gsub(rawQuery or "", "[^%a]", ""))
    ClearSearchBtn.Visible = #(rawQuery or "") > 0

    if not IsDictionaryLoaded then
        EmptyStateLabel.Visible = true
        EmptyStateLabel.Text = "Database KBBI belum dimuat."
        return
    end

    if #cleaned == 0 then
        EmptyStateLabel.Visible = true
        EmptyStateLabel.Text = "Ketik 1, 2, atau 3 huruf awalan\nuntuk melihat 15 kata paling mematikan."
        return
    end

    local firstChar = string.sub(cleaned, 1, 1)
    local bucket = WordsByFirstChar[firstChar]
    if not bucket then
        EmptyStateLabel.Visible = true
        EmptyStateLabel.Text = "Tidak ada kata dengan awalan \"" .. cleaned .. "\"."
        return
    end

    local prefixLen = #cleaned
    local results = {}

    -- Karena setiap bucket sudah terurut berdasarkan GetKillerScore menurun,
    -- kita cukup ambil 15 kecocokan pertama yang belum ada di UsedWords!
    for i = 1, #bucket do
        local entry = bucket[i]
        if not UsedWords[entry.word] then
            if prefixLen == 1 or string.sub(entry.word, 1, prefixLen) == cleaned then
                table.insert(results, entry)
                if #results >= CONFIG.MAX_RESULTS then
                    break
                end
            end
        end
    end

    if #results == 0 then
        EmptyStateLabel.Visible = true
        EmptyStateLabel.Text = "Semua kata awalan \"" .. cleaned .. "\" tidak ditemukan\natau sudah terpakai. Tekan RST untuk reset."
        return
    end

    EmptyStateLabel.Visible = false
    for rank, entry in ipairs(results) do
        CreateWordButton(entry, rank)
    end
end

-- // 7. DOWNLOAD & PARSING KAMUS KBBI VIA game:HttpGet //
local function LoadDictionary()
    if IsDestroyed then return end

    IsDictionaryLoaded = false
    RetryBtn.Visible = false
    EmptyStateLabel.Visible = true
    EmptyStateLabel.Text = "Mengunduh database KBBI dari GitHub..."
    StatusDot.BackgroundColor3 = Color3.fromRGB(245, 158, 11) -- Amber saat loading
    SetStatus("Mengunduh kbbi.txt...", COLORS.TEXT_MUTED)

    task.spawn(function()
        local success, response = pcall(function()
            return game:HttpGet(CONFIG.DICTIONARY_URL)
        end)

        if IsDestroyed then return end

        if not success or typeof(response) ~= "string" or #response == 0 then
            StatusDot.BackgroundColor3 = COLORS.DANGER
            EmptyStateLabel.Text = "Gagal mengunduh kbbi.txt!\nPeriksa koneksi internet atau URL GitHub Raw."
            RetryBtn.Visible = true
            SetStatus("Error HttpGet: gagal memuat kamus", COLORS.USED_TEXT)
            return
        end

        -- Validasi agar tidak mem-parsing halaman error HTML / 404 GitHub
        if string.sub(response, 1, 1) == "<" or string.find(response, "404: Not Found", 1, true) then
            StatusDot.BackgroundColor3 = COLORS.DANGER
            EmptyStateLabel.Text = "URL kbbi.txt mengembalikan 404 / HTML!\nPastikan link adalah GitHub Raw yang benar."
            RetryBtn.Visible = true
            SetStatus("Error: URL bukan file teks Raw valid", COLORS.USED_TEXT)
            return
        end

        -- Reset indeks
        table.clear(WordsByFirstChar)
        local seen = {}
        local count = 0

        for line in string.gmatch(response, "[^\r\n]+") do
            local word = string.lower(string.gsub(line, "%s+", ""))
            if #word >= 2 and not seen[word] and string.match(word, "^%a+$") then
                seen[word] = true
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

        -- Urutkan setiap bucket berdasarkan skor mematikan tertinggi -> alfabetis
        for _, bucket in pairs(WordsByFirstChar) do
            table.sort(bucket, function(a, b)
                if a.score ~= b.score then
                    return a.score > b.score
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
            EmptyStateLabel.Text = "File kbbi.txt kosong atau format tidak valid."
            RetryBtn.Visible = true
            SetStatus("Error: 0 kata dimuat", COLORS.USED_TEXT)
        end
    end)
end

-- // 8. EVENT HANDLERS //
TrackConnection(SearchBox:GetPropertyChangedSignal("Text"):Connect(function()
    UpdateSuggestions(SearchBox.Text)
end))

TrackConnection(ClearSearchBtn.MouseButton1Click:Connect(function()
    SearchBox.Text = ""
    SearchBox:CaptureFocus()
end))

TrackConnection(RetryBtn.MouseButton1Click:Connect(function()
    LoadDictionary()
end))

-- Toggle Auto-Detect Soal (Starts with: / BillboardGui di atas kepala)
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

-- Reset Riwayat Kata Terpakai
TrackConnection(ResetBtn.MouseButton1Click:Connect(function()
    table.clear(UsedWords)
    UsedCount = 0
    LastDetectedPrompt = ""
    UpdateUsedCounter()
    SetStatus("Riwayat kata terpakai direset!", COLORS.ACCENT)
    UpdateSuggestions(SearchBox.Text)
end))

-- Minimize / Expand Window
TrackConnection(MinimizeBtn.MouseButton1Click:Connect(function()
    IsMinimized = not IsMinimized
    MinimizeBtn.Text = IsMinimized and "+" or "-"

    local targetSize = IsMinimized
        and UDim2.new(0, CONFIG.WINDOW_WIDTH, 0, CONFIG.HEADER_HEIGHT)
        or UDim2.new(0, CONFIG.WINDOW_WIDTH, 0, CONFIG.WINDOW_HEIGHT)

    BodyFrame.Visible = not IsMinimized
    TweenService:Create(MainFrame, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        Size = targetSize,
    }):Play()
end))

-- Fungsi Cleanup Global (mencegah memory leak saat ditutup atau dijalankan ulang)
local function Cleanup()
    if IsDestroyed then return end
    IsDestroyed = true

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

-- // 9. AUTO-DETECT OTOMATIS (Starts with: & BillboardGui di atas kepala) //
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

local function ExtractShortPrefix(rawText)
    if typeof(rawText) ~= "string" then
        return nil
    end
    -- Hapus tag RichText (misal <b>N</b>) dan spasi
    local stripped = string.gsub(rawText, "<[^>]+>", "")
    local trimmed = string.match(stripped, "^%s*(.-)%s*$") or ""
    if #trimmed >= 1 and #trimmed <= 3 and string.match(trimmed, "^%a+$") then
        return string.lower(trimmed)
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
                -- Kasus 1: Teks awalan menyatu dalam 1 TextLabel (misal "Starts with: KA")
                local inline = string.match(lowerText, "starts%s+with%s*:?%s*(%a+)")
                    or string.match(lowerText, "awalan%s*:?%s*(%a+)")
                    or string.match(lowerText, "dimulai%s*:?%s*(%a+)")
                if inline and #inline >= 1 and #inline <= 3 then
                    return inline
                end

                -- Kasus 2: Huruf berada di TextLabel terpisah (badge di samping "Starts with:")
                local containers = { obj.Parent, obj.Parent and obj.Parent.Parent }
                for _, container in ipairs(containers) do
                    if container and container ~= playerGui then
                        for _, sibling in ipairs(container:GetDescendants()) do
                            if sibling ~= obj and sibling:IsA("TextLabel") and IsInstanceVisible(sibling, playerGui) then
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

                if ok and detected and detected ~= LastDetectedPrompt then
                    LastDetectedPrompt = detected
                    SearchBox.Text = detected
                    SetStatus("Auto-Detect: " .. string.upper(detected), COLORS.ACCENT)
                end
            end
            task.wait(CONFIG.AUTO_DETECT_INTERVAL)
        end
    end)
end

-- Mulai unduh kamus KBBI & jalankan Auto-Detect
LoadDictionary()
StartAutoDetectLoop()

--[=[
    ============================================================================
    [OPSIONAL] AUTO-DETECT SOAL DARI PlayerGui (VIA DARK DEX)
    ============================================================================
    Jika kamu sudah menemukan path TextLabel soal di dalam game menggunakan
    Dark Dex, hapus tanda pembuka komentar di atas dan penutup di paling bawah,
    lalu sesuaikan path `TargetLabel`-nya.

    Contoh cara kerja:
    Saat teks soal di GUI game berubah (misalnya menampilkan "Kata berikutnya: KA"
    atau langsung "KA"), script akan otomatis mengekstrak huruf awalan dan
    mengisi SearchBox secara real-time!
    ============================================================================

    task.spawn(function()
        local localPlayer = Players.LocalPlayer
        local playerGui = localPlayer:WaitForChild("PlayerGui")

        -- GANTI PATH DI BAWAH INI SESUAI HASIL INSPEKSI DARK DEX:
        -- Contoh: playerGui:WaitForChild("MainGameGui"):WaitForChild("Board"):WaitForChild("PromptLabel")
        local ok, TargetLabel = pcall(function()
            return playerGui
                :WaitForChild("SambungKataUI", 10)
                :WaitForChild("MainFrame", 10)
                :WaitForChild("TargetLabel", 10)
        end)

        if not ok or not TargetLabel or not TargetLabel:IsA("TextLabel") then
            SetStatus("Auto-Detect: Path TargetLabel tidak ditemukan", COLORS.USED_TEXT)
            return
        end

        local function ApplyDetectedText()
            local rawText = TargetLabel.Text or ""
            -- Contoh 1: Jika TargetLabel langsung berisi awalan huruf (misal: "KA" atau "PR")
            local letters = string.lower(string.gsub(rawText, "[^%a]", ""))

            -- Contoh 2: Jika TargetLabel berisi kalimat lengkap seperti "Sambung dari: KOMPLEKS"
            -- dan kamu ingin mengambil 2 huruf terakhirnya, ubah baris di atas menjadi:
            -- local lastWord = string.match(string.lower(rawText), "(%a+)%s*$") or ""
            -- local letters = string.sub(lastWord, -2) -- ambil 2 huruf terakhir (atau -1 / -3)

            if #letters >= 1 and #letters <= 3 then
                SearchBox.Text = letters
                SetStatus("Auto-Detect: " .. string.upper(letters), COLORS.ACCENT)
            end
        end

        -- Daftarkan ke TrackConnection agar ikut ter-disconnect (bebas memory leak)
        TrackConnection(TargetLabel:GetPropertyChangedSignal("Text"):Connect(ApplyDetectedText))
        ApplyDetectedText()
    end)
]=]
