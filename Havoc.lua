-- Havoc
-- by ky2f & deepseek

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local LocalPlayer = Players.LocalPlayer

local EXECUTOR = "Unknown"
pcall(function() if identifyexecutor then EXECUTOR = identifyexecutor() end end)

local function getGenvSafe()
    local ok, env
    pcall(function() env = getgenv() end)
    return ok and type(env) == "table" and env or nil
end
local GENV = getGenvSafe()

local function hasFileIO()
    local a, b, c = false, false, false
    pcall(function() a = type(writefile) == "function" end)
    pcall(function() b = type(readfile) == "function" end)
    pcall(function() c = type(isfile) == "function" end)
    return a and b and c
end
local FILE_IO = hasFileIO()

local function safeParent(inst)
    local ok, hui = pcall(function() return gethui and gethui() end)
    if ok and typeof(hui) == "Instance" then
        inst.Parent = hui
        return
    end
    local ok2, cg = pcall(function() return game:GetService("CoreGui") end)
    if ok2 and cg then inst.Parent = cg end
end

local KEY_MAP = {
    RightClick = Enum.UserInputType.MouseButton2,
    RightShift = Enum.KeyCode.RightShift,
    RightControl = Enum.KeyCode.RightControl,
    Insert = Enum.KeyCode.Insert,
    Home = Enum.KeyCode.Home,
    F2 = Enum.KeyCode.F2,
    F3 = Enum.KeyCode.F3,
    Delete = Enum.KeyCode.Delete,
}

if GENV and GENV.HavocSession then
    for _, c in ipairs(GENV.HavocSession) do pcall(function() c:Disconnect() end) end
    GENV.HavocSession = nil
end
if GENV and GENV.HavocOriginalParts then
    for part, color in pairs(GENV.HavocOriginalParts) do
        if part and part.Parent then pcall(function() part.Color = color end) end
    end
    GENV.HavocOriginalParts = nil
end
if GENV and GENV.HavocOriginalMaterials then
    for part, mat in pairs(GENV.HavocOriginalMaterials) do
        if part and part.Parent then pcall(function() part.Material = mat end) end
    end
    GENV.HavocOriginalMaterials = nil
end
if GENV and GENV.HavocHighlights then
    for _, h in ipairs(GENV.HavocHighlights) do
        if h and h.Parent then pcall(function() h:Destroy() end) end
    end
    GENV.HavocHighlights = nil
end
if GENV and GENV.HavocGuis then
    for _, sg in ipairs(GENV.HavocGuis) do
        if sg and sg.Parent then pcall(function() sg:Destroy() end) end
    end
    GENV.HavocGuis = nil
end
if GENV and GENV.HavocToast and GENV.HavocToast.Parent then
    pcall(function() GENV.HavocToast:Destroy() end)
    GENV.HavocToast = nil
end

local SESSION = {}
if GENV then GENV.HavocSession = SESSION end

local SESSION_TOKEN = {}
if GENV then GENV.HavocSessionToken = SESSION_TOKEN end

local function track(signal, fn)
    local c = signal:Connect(fn)
    table.insert(SESSION, c)
    return c
end

local CACHE_VERSION = "v1"
local LIB_CACHE_FILE = "Havoc_Library_" .. CACHE_VERSION .. ".lua"
local TM_CACHE_FILE = "Havoc_ThemeManager_" .. CACHE_VERSION .. ".lua"
local LOAD_STATUS = {}

local function loadCached(url, cacheFile)
    if GENV and GENV.HavocCache and GENV.HavocCache[cacheFile] then
        LOAD_STATUS[cacheFile] = "memory"
        return GENV.HavocCache[cacheFile], "memory"
    end

    local source, sourceType
    if FILE_IO and isfile(cacheFile) then
        local ok, content = pcall(readfile, cacheFile)
        if ok and content and #content > 100 then
            source = content
            sourceType = "disk"
        end
    end

    if not source then
        local ok, content = pcall(function() return game:HttpGet(url) end)
        if ok and content and #content > 100 then
            source = content
            sourceType = "network"
            if FILE_IO then pcall(writefile, cacheFile, source) end
        end
    end

    if not source then return nil, "failed" end

    local fn = loadstring(source)
    if not fn then
        local ok, content = pcall(function() return game:HttpGet(url) end)
        if ok and content then
            fn = loadstring(content)
            sourceType = "network-recovered"
            if fn and FILE_IO then pcall(writefile, cacheFile, content) end
        end
    end

    if not fn then return nil, "compile-failed" end

    if GENV then
        GENV.HavocCache = GENV.HavocCache or {}
        GENV.HavocCache[cacheFile] = fn
    end
    LOAD_STATUS[cacheFile] = sourceType
    return fn, sourceType
end

local LOCALE_NAMES = { "English", "Svenska", "Norsk", "Русский", "Deutsch" }

local LOCALES = {
    English = {
        title = "Havoc", footer_suffix = "Auto-saved • Right-Click = menu",
        tab_visuals = "Visuals", tab_settings = "Settings", tab_info = "Info",
        group_rainbow = "Rainbow", group_material = "Material",
        group_quick_info = "Quick Info", group_controls = "Controls",
        group_details = "Details", group_language = "Language",
        toggle_rainbow = "Rainbow Character", toggle_teammates = "Include Teammates",
        slider_speed = "Speed", toggle_highlight = "Use Highlight",
        toggle_material_enabled = "Change Material", dropdown_material = "Material",
        quick_open_hide = "Open/Hide: %s", quick_rig = "Rig: Replicated.*",
        quick_autosave = "Auto-save: On", quick_autoload = "Auto-load: On",
        toggle_autohide = "Auto Hide", toggle_toast = 'Show "Loaded!" Toast',
        btn_trigger_toast = 'Trigger "Loaded!"', btn_refresh_cache = "Refresh Cache (re-inject to apply)",
        dropdown_hide_key = "Hide / Open Key", dropdown_language = "Language",
        toast_loaded = "Loaded!",
        info_executor_title = "Executor", info_rig_title = "Rig Target",
        info_rig_desc = "Workspace.Replicated.<PlayerName>, with workspace fallback when teleporting between lobby and arena.",
        info_autosave_title = "Auto Save / Load",
        info_autosave_desc = "All settings, keybinds and theme colors save automatically and reload after teleport.",
        info_teleport_title = "Teleport Recovery",
        info_teleport_desc = "Saves on teleport, listens for Replicated rebuilds and rescans workspace automatically.",
        info_autohide_title = "Auto Hide + Loaded!",
        info_autohide_desc = "Starts hidden with a minimal 'Loaded!' notification. Right-click (or click toast) to open.",
        info_team_title = "Teammate Detection",
        info_team_desc = "Reads Player attribute 'team' first, then Player.Team.",
        info_cache_title = "Script Cache",
        info_cache_desc = "Libraries load from disk cache after first inject. Refresh Cache clears it (re-inject to apply).",
    },
    Svenska = {
        title = "Havoc", footer_suffix = "Autosparad • Högerklick = meny",
        tab_visuals = "Visuellt", tab_settings = "Inställningar", tab_info = "Info",
        group_rainbow = "Regnbåge", group_material = "Material",
        group_quick_info = "Snabbinfo", group_controls = "Kontroller",
        group_details = "Detaljer", group_language = "Språk",
        toggle_rainbow = "Regnbågskaraktär", toggle_teammates = "Inkludera lagkamrater",
        slider_speed = "Hastighet", toggle_highlight = "Använd Highlight",
        toggle_material_enabled = "Byt material", dropdown_material = "Material",
        quick_open_hide = "Öppna/Dölj: %s", quick_rig = "Rigg: Replicated.*",
        quick_autosave = "Autospara: På", quick_autoload = "Autoladda: På",
        toggle_autohide = "Dölj automatiskt", toggle_toast = 'Visa "Loaded!"-notis',
        btn_trigger_toast = 'Utlös "Loaded!"', btn_refresh_cache = "Uppdatera cache (kör igen)",
        dropdown_hide_key = "Dölj / Öppna-nyckel", dropdown_language = "Språk",
        toast_loaded = "Laddad!",
        info_executor_title = "Executor", info_rig_title = "Riggmål",
        info_rig_desc = "Workspace.Replicated.<Spelare>, med reservsökning i workspace vid teleportering mellan lobby och arena.",
        info_autosave_title = "Autospara / Autoladda",
        info_autosave_desc = "Alla inställningar, tangenter och temafärger sparas automatiskt och laddas vid teleport.",
        info_teleport_title = "Teleport-återhämtning",
        info_teleport_desc = "Sparar vid teleport, lyssnar på Replicated-ombyggnad och söker av workspace automatiskt.",
        info_autohide_title = "Dölj automatiskt + Loaded!",
        info_autohide_desc = "Startar dold med en minimal 'Laddad!'-notis. Högerklicka (eller klicka på notisen) för att öppna.",
        info_team_title = "Lagkamratdetektering",
        info_team_desc = "Läser spelarattributet 'team' först, sedan Player.Team.",
        info_cache_title = "Skriptcache",
        info_cache_desc = "Bibliotek laddas från diskcache efter första körning. Uppdatera cache rensar den (kör igen).",
    },
    Norsk = {
        title = "Havoc", footer_suffix = "Autolagret • Høyreklikk = meny",
        tab_visuals = "Visuelt", tab_settings = "Innstillinger", tab_info = "Info",
        group_rainbow = "Regnbue", group_material = "Materiale",
        group_quick_info = "Hurtiginfo", group_controls = "Kontroller",
        group_details = "Detaljer", group_language = "Språk",
        toggle_rainbow = "Regnbuekarakter", toggle_teammates = "Inkluder lagkamerater",
        slider_speed = "Hastighet", toggle_highlight = "Bruk Highlight",
        toggle_material_enabled = "Bytt materiale", dropdown_material = "Materiale",
        quick_open_hide = "Åpne/Skjul: %s", quick_rig = "Rig: Replicated.*",
        quick_autosave = "Autolagring: På", quick_autoload = "Autolasting: På",
        toggle_autohide = "Skjul automatisk", toggle_toast = 'Vis "Loaded!"-varsel',
        btn_trigger_toast = 'Utløs "Loaded!"', btn_refresh_cache = "Oppdater buffer (kjør igjen)",
        dropdown_hide_key = "Skjul / Åpne-nøkkel", dropdown_language = "Språk",
        toast_loaded = "Ladet!",
        info_executor_title = "Executor", info_rig_title = "Rig-mål",
        info_rig_desc = "Workspace.Replicated.<Spiller>, med reservesøk i workspace ved teleportering mellom lobby og arena.",
        info_autosave_title = "Autolagring / Autolasting",
        info_autosave_desc = "Alle innstillinger, taster og temafarger lagres automatisk og lastes ved teleport.",
        info_teleport_title = "Teleport-gjenoppretting",
        info_teleport_desc = "Lagrer ved teleport, lytter etter Replicated-ombygging og skanner workspace automatisk.",
        info_autohide_title = "Skjul automatisk + Loaded!",
        info_autohide_desc = "Starter skjult med et minimalt 'Ladet!'-varsel. Høyreklikk (eller klikk på varselet) for å åpne.",
        info_team_title = "Lagkameratdeteksjon",
        info_team_desc = "Leser spillerattributtet 'team' først, deretter Player.Team.",
        info_cache_title = "Skriptbuffer",
        info_cache_desc = "Biblioteker lastes fra diskbuffer etter første kjøring. Oppdater buffer tømmer den (kjør igjen).",
    },
    ["Русский"] = {
        title = "Havoc", footer_suffix = "Автосохранение • ПКМ = меню",
        tab_visuals = "Визуал", tab_settings = "Настройки", tab_info = "Инфо",
        group_rainbow = "Радуга", group_material = "Материал",
        group_quick_info = "Кратко", group_controls = "Управление",
        group_details = "Детали", group_language = "Язык",
        toggle_rainbow = "Радужный персонаж", toggle_teammates = "Включить союзников",
        slider_speed = "Скорость", toggle_highlight = "Использовать подсветку",
        toggle_material_enabled = "Сменить материал", dropdown_material = "Материал",
        quick_open_hide = "Открыть/Скрыть: %s", quick_rig = "Риг: Replicated.*",
        quick_autosave = "Автосохранение: Вкл", quick_autoload = "Автозагрузка: Вкл",
        toggle_autohide = "Автоскрытие", toggle_toast = 'Показывать уведомление "Loaded!"',
        btn_trigger_toast = 'Показать "Loaded!"', btn_refresh_cache = "Обновить кэш (перезапустить)",
        dropdown_hide_key = "Клавиша скрытия / открытия", dropdown_language = "Язык",
        toast_loaded = "Загружено!",
        info_executor_title = "Исполнитель", info_rig_title = "Цель рига",
        info_rig_desc = "Workspace.Replicated.<Игрок>, с резервным поиском по workspace при телепортации между лобби и ареной.",
        info_autosave_title = "Автосохранение / Автозагрузка",
        info_autosave_desc = "Все настройки, клавиши и цвета темы сохраняются автоматически и загружаются после телепорта.",
        info_teleport_title = "Восстановление после телепорта",
        info_teleport_desc = "Сохраняет при телепорте, отслеживает пересоздание Replicated и автоматически сканирует workspace.",
        info_autohide_title = "Автоскрытие + Loaded!",
        info_autohide_desc = "Запускается скрытым с минимальным уведомлением 'Загружено!'. ПКМ (или клик по уведомлению) открывает меню.",
        info_team_title = "Определение союзников",
        info_team_desc = "Сначала читает атрибут игрока 'team', затем Player.Team.",
        info_cache_title = "Кэш скрипта",
        info_cache_desc = "Библиотеки загружаются из кэша после первого запуска. Обновить кэш очищает его (перезапустите).",
    },
    Deutsch = {
        title = "Havoc", footer_suffix = "Auto-gespeichert • Rechtsklick = Menü",
        tab_visuals = "Visuell", tab_settings = "Einstellungen", tab_info = "Info",
        group_rainbow = "Regenbogen", group_material = "Material",
        group_quick_info = "Kurzinfo", group_controls = "Steuerung",
        group_details = "Details", group_language = "Sprache",
        toggle_rainbow = "Regenbogen-Charakter", toggle_teammates = "Teamkollegen einschließen",
        slider_speed = "Geschwindigkeit", toggle_highlight = "Hervorhebung verwenden",
        toggle_material_enabled = "Material ändern", dropdown_material = "Material",
        quick_open_hide = "Öffnen/Verstecken: %s", quick_rig = "Rig: Replicated.*",
        quick_autosave = "Autom. Speichern: An", quick_autoload = "Autom. Laden: An",
        toggle_autohide = "Automatisch verstecken", toggle_toast = '"Loaded!"-Hinweis anzeigen',
        btn_trigger_toast = '"Loaded!" auslösen', btn_refresh_cache = "Cache aktualisieren (neu starten)",
        dropdown_hide_key = "Verstecken / Öffnen-Taste", dropdown_language = "Sprache",
        toast_loaded = "Geladen!",
        info_executor_title = "Executor", info_rig_title = "Rig-Ziel",
        info_rig_desc = "Workspace.Replicated.<Spieler>, mit Workspace-Fallback beim Teleport zwischen Lobby und Arena.",
        info_autosave_title = "Autom. Speichern / Laden",
        info_autosave_desc = "Alle Einstellungen, Tasten und Themenfarben werden automatisch gespeichert und nach Teleport geladen.",
        info_teleport_title = "Teleport-Wiederherstellung",
        info_teleport_desc = "Speichert bei Teleport, überwacht Replicated-Neuaufbau und scannt Workspace automatisch.",
        info_autohide_title = "Autom. Verstecken + Loaded!",
        info_autohide_desc = "Startet versteckt mit minimaler 'Geladen!'-Benachrichtigung. Rechtsklick (oder Klick auf Hinweis) öffnet das Menü.",
        info_team_title = "Teamkollegen-Erkennung",
        info_team_desc = "Liest zuerst das Spieler-Attribut 'team', dann Player.Team.",
        info_cache_title = "Skript-Cache",
        info_cache_desc = "Bibliotheken laden nach dem ersten Start aus dem Festplatten-Cache. Cache aktualisieren leert ihn (neu starten).",
    },
}

local MATERIAL_OPTIONS = {
    "Plastic", "SmoothPlastic", "Neon", "Glass", "ForceField",
    "Foil", "Metal", "Marble", "Ice", "Grass",
    "Sand", "Wood", "WoodPlanks", "Concrete", "Brick",
    "Granite", "Slate", "Fabric", "CorrodedMetal", "DiamondPlate",
}

local function getGuiContainers()
    local list, seen = {}, {}
    local function add(inst)
        if inst and typeof(inst) == "Instance" and not seen[inst] then
            seen[inst] = true
            table.insert(list, inst)
        end
    end
    local okHui, hui = pcall(function() return gethui and gethui() end)
    if okHui then add(hui) end
    local okCg, cg = pcall(function() return game:GetService("CoreGui") end)
    if okCg then add(cg) end
    if LocalPlayer then
        local pg = LocalPlayer:FindFirstChild("PlayerGui")
        if pg then add(pg) end
    end
    return list
end

local function snapshotScreenGuis()
    local set = {}
    for _, container in ipairs(getGuiContainers()) do
        pcall(function()
            for _, d in ipairs(container:GetDescendants()) do
                if d:IsA("ScreenGui") then set[d] = true end
            end
        end)
    end
    return set
end

local beforeGuis = snapshotScreenGuis()

local repo = "https://raw.githubusercontent.com/deividcomsono/Obsidian/main/"
local libFn, libStatus = loadCached(repo .. "Library.lua", LIB_CACHE_FILE)
if not libFn then
    warn("[Havoc] Obsidian failed to load (" .. tostring(libStatus) .. ")")
    return
end
local Library = libFn()
Library.ToggleKeybind = Enum.KeyCode.Unknown

local tmFn, tmStatus = loadCached(repo .. "addons/ThemeManager.lua", TM_CACHE_FILE)

local SAVE_FILE = "Havoc_Cosmetics.json"

local state = {
    enabled = false,
    speed = 1.0,
    useHighlight = false,
    includeTeammates = true,
    autoHide = true,
    showLoadedToast = true,
    hideKeyName = "RightClick",
    language = "English",
    materialEnabled = false,
    materialName = "Neon",
    hue = 0,
    originals = {},
    originalMaterials = {},
    highlights = {},
    targets = {},
    targetParts = {},
    lastPrune = 0,
    lastTargetRefresh = 0,
    lastBroadScan = 0,
    forceRefresh = true,
    forceBroadScan = true,
    savedScheme = nil,
}

state.originals = (GENV and GENV.HavocOriginalParts) or {}
if GENV then GENV.HavocOriginalParts = state.originals end
state.originalMaterials = (GENV and GENV.HavocOriginalMaterials) or {}
if GENV then GENV.HavocOriginalMaterials = state.originalMaterials end

local function L(key)
    local loc = LOCALES[state.language] or LOCALES.English
    return loc[key] or LOCALES.English[key] or key
end

local function colorToTable(c)
    if typeof(c) == "Color3" then
        return {
            r = math.floor(c.R * 1000 + 0.5) / 1000,
            g = math.floor(c.G * 1000 + 0.5) / 1000,
            b = math.floor(c.B * 1000 + 0.5) / 1000,
        }
    end
end

local function tableToColor(t)
    if type(t) == "table" and type(t.r) == "number" and type(t.g) == "number" and type(t.b) == "number" then
        return Color3.new(t.r, t.g, t.b)
    end
end

local function captureScheme()
    local out = { Scheme = {} }
    if Library.Scheme then
        for k, v in pairs(Library.Scheme) do
            if typeof(v) == "Color3" then out.Scheme[k] = colorToTable(v) end
        end
    end
    return out
end

local function applyCapturedScheme(saved)
    if type(saved) ~= "table" then return false end
    if type(saved.Scheme) ~= "table" or not Library.Scheme then return false end
    for k, t in pairs(saved.Scheme) do
        local c = tableToColor(t)
        if c then pcall(function() Library.Scheme[k] = c end) end
    end
    if Library.UpdateColorsUsingRegistry then
        pcall(function() Library:UpdateColorsUsingRegistry() end)
    end
    return true
end

local function getSchemeSignature()
    local cap = captureScheme()
    local parts = {}
    for k, t in pairs(cap.Scheme) do
        parts[#parts + 1] = string.format("%s:%.3f,%.3f,%.3f", k, t.r, t.g, t.b)
    end
    table.sort(parts)
    return table.concat(parts, "|")
end

local sessionCache = GENV and GENV.HavocCosmetics or nil

local function loadSettings()
    local data
    if FILE_IO then
        local ok, content = pcall(function()
            if isfile(SAVE_FILE) then return readfile(SAVE_FILE) end
        end)
        if ok and content and content ~= "" then
            local dOk, decoded = pcall(function() return HttpService:JSONDecode(content) end)
            if dOk and type(decoded) == "table" then data = decoded end
        end
    end
    if not data and type(sessionCache) == "table" then data = sessionCache end
    if not data then return end

    if type(data.enabled) == "boolean" then state.enabled = data.enabled end
    if type(data.speed) == "number" then state.speed = math.clamp(data.speed, 0.1, 3) end
    if type(data.useHighlight) == "boolean" then state.useHighlight = data.useHighlight end
    if type(data.includeTeammates) == "boolean" then state.includeTeammates = data.includeTeammates end
    if type(data.autoHide) == "boolean" then state.autoHide = data.autoHide end
    if type(data.showLoadedToast) == "boolean" then state.showLoadedToast = data.showLoadedToast end
    if type(data.hideKeyName) == "string" and KEY_MAP[data.hideKeyName] then
        state.hideKeyName = data.hideKeyName
    end
    if type(data.language) == "string" and LOCALES[data.language] then state.language = data.language end
    if type(data.materialEnabled) == "boolean" then state.materialEnabled = data.materialEnabled end
    if type(data.materialName) == "string" and Enum.Material[data.materialName] then
        state.materialName = data.materialName
    end
    if type(data.scheme) == "table" then state.savedScheme = data.scheme end
end

local function doSave()
    local data = {
        enabled = state.enabled,
        speed = state.speed,
        useHighlight = state.useHighlight,
        includeTeammates = state.includeTeammates,
        autoHide = state.autoHide,
        showLoadedToast = state.showLoadedToast,
        hideKeyName = state.hideKeyName,
        language = state.language,
        materialEnabled = state.materialEnabled,
        materialName = state.materialName,
        scheme = captureScheme(),
    }
    if GENV then pcall(function() GENV.HavocCosmetics = data end) end
    if FILE_IO then
        local ok, encoded = pcall(function() return HttpService:JSONEncode(data) end)
        if ok and encoded then pcall(writefile, SAVE_FILE, encoded) end
    end
end

local saveToken = 0
local function saveSettings(immediate)
    if immediate then doSave() return end
    saveToken += 1
    local myToken = saveToken
    task.delay(0.4, function()
        if myToken ~= saveToken then return end
        doSave()
    end)
end

loadSettings()
if state.savedScheme then applyCapturedScheme(state.savedScheme) end

local ThemeManager
if tmFn then
    local ok, tm = pcall(tmFn)
    if ok and tm then
        ThemeManager = tm
        pcall(function()
            ThemeManager:SetLibrary(Library)
            ThemeManager:SetFolder("Havoc")
            local redBlack = {
                Main = Color3.fromRGB(18, 18, 20),
                Outline = Color3.fromRGB(90, 25, 25),
                Accent = Color3.fromRGB(230, 45, 45),
                Text = Color3.fromRGB(240, 240, 240),
                SubText = Color3.fromRGB(170, 170, 170),
                Placeholder = Color3.fromRGB(110, 110, 110),
            }
            if type(ThemeManager.Themes) == "table" then
                ThemeManager.Themes["Red Black"] = redBlack
            end
            pcall(function() ThemeManager:SaveCustomTheme("Red Black", redBlack) end)
            if not state.savedScheme then
                pcall(function() ThemeManager:SetDefaultTheme("Red Black") end)
            end
        end)
    end
end

local CLICK_SOUND_ID = "rbxassetid://6895079853"
local clickSound = SoundService:FindFirstChild("HavocClick")
if not clickSound then
    clickSound = Instance.new("Sound")
    clickSound.Name = "HavocClick"
    clickSound.SoundId = CLICK_SOUND_ID
    clickSound.Volume = 0.4
    clickSound.Parent = SoundService
end

local soundsReady = false
task.delay(0.35, function() soundsReady = true end)

local function playClick(pitch)
    if not soundsReady then return end
    clickSound:Stop()
    clickSound.PlaybackSpeed = pitch or 1
    clickSound:Play()
end

local toastGui = Instance.new("ScreenGui")
toastGui.Name = "HavocToast"
toastGui.ResetOnSpawn = false
toastGui.DisplayOrder = 2147483647
safeParent(toastGui)
if GENV then GENV.HavocToast = toastGui end

local toastBtn = Instance.new("TextButton")
toastBtn.Size = UDim2.fromOffset(104, 30)
toastBtn.Position = UDim2.new(1, -116, 0, 12)
toastBtn.BackgroundColor3 = Color3.fromRGB(18, 18, 20)
toastBtn.BackgroundTransparency = 0.1
toastBtn.BorderSizePixel = 0
toastBtn.Text = L("toast_loaded")
toastBtn.TextColor3 = Color3.fromRGB(240, 240, 240)
toastBtn.Font = Enum.Font.GothamBold
toastBtn.TextSize = 13
toastBtn.AutoButtonColor = false
toastBtn.Visible = false
toastBtn.Parent = toastGui

local toastCorner = Instance.new("UICorner")
toastCorner.CornerRadius = UDim.new(0, 6)
toastCorner.Parent = toastBtn

local toastStroke = Instance.new("UIStroke")
toastStroke.Color = Color3.fromRGB(230, 45, 45)
toastStroke.Thickness = 1
toastStroke.Parent = toastBtn

local toastToken = 0
local function showLoadedToast()
    if not state.showLoadedToast then return end
    toastToken += 1
    local myToken = toastToken
    toastBtn.Text = L("toast_loaded")
    toastBtn.Visible = true
    toastBtn.BackgroundTransparency = 0.1
    toastBtn.TextTransparency = 0
    toastBtn.Position = UDim2.new(1, -116, 0, 12)
    local fadeInfo = TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
    task.delay(2.4, function()
        if toastToken ~= myToken or not toastBtn.Visible then return end
        local t1 = TweenService:Create(toastBtn, fadeInfo, { BackgroundTransparency = 1 })
        local t2 = TweenService:Create(toastBtn, fadeInfo, { TextTransparency = 1 })
        t1:Play()
        t2:Play()
        t1.Completed:Connect(function()
            if toastToken == myToken then toastBtn.Visible = false end
        end)
    end)
end

local ourGuis = {}
local uiVisible = true
if GENV then GENV.HavocGuis = ourGuis end

local function setUIVisible(v)
    uiVisible = v
    for _, sg in ipairs(ourGuis) do
        pcall(function() sg.Enabled = v end)
    end
end

toastBtn.MouseButton1Click:Connect(function()
    playClick(1.08)
    toastBtn.Visible = false
    if not uiVisible then setUIVisible(true) end
end)

local function hasSearchUI(sg)
    local ok, found = pcall(function()
        for _, d in ipairs(sg:GetDescendants()) do
            if d:IsA("TextBox") and (d.PlaceholderText == "Search" or d.Name == "Search") then
                return true
            end
        end
        return false
    end)
    return ok and found
end

local function discoverOurScreenGuis()
    local found, seen = {}, {}
    local function consider(sg)
        if sg and sg:IsA("ScreenGui") and not seen[sg] then
            seen[sg] = true
            local hasMain = sg:FindFirstChild("MainFrame", true) ~= nil
            local isNamed = sg.Name:lower():find("obsidian") ~= nil
            if hasMain or isNamed or hasSearchUI(sg) then
                table.insert(found, sg)
            end
        end
    end
    if Library.ScreenGui and typeof(Library.ScreenGui) == "Instance" then
        consider(Library.ScreenGui)
    end
    if Library.MainFrame then
        local sg = Library.MainFrame:FindFirstAncestorOfClass("ScreenGui")
        if sg then consider(sg) end
    end
    for _, container in ipairs(getGuiContainers()) do
        pcall(function()
            for _, d in ipairs(container:GetDescendants()) do
                if d:IsA("ScreenGui") and not beforeGuis[d] then
                    local hasMain = d:FindFirstChild("MainFrame", true) ~= nil
                    local isNamed = d.Name:lower():find("obsidian") ~= nil
                    if hasMain or isNamed or hasSearchUI(d) then consider(d) end
                end
            end
        end)
    end
    return found
end

local function toggleMenu()
    if not uiVisible then
        toastBtn.Visible = false
        setUIVisible(true)
    else
        setUIVisible(false)
    end
    playClick(1.05)
end

track(UserInputService.InputBegan, function(input)
    if UserInputService:GetFocusedTextBox() ~= nil then return end
    if input.UserInputType == Enum.UserInputType.MouseButton2 then
        if not uiVisible or state.hideKeyName == "RightClick" then toggleMenu() end
        return
    end
    local mapped = KEY_MAP[state.hideKeyName]
    if mapped and input.KeyCode == mapped then toggleMenu() end
end)

local function getTeamKey(plr)
    local attr = plr:GetAttribute("team")
    if attr ~= nil then return "attr:" .. tostring(attr) end
    if plr.Team ~= nil then return "team:" .. plr.Team.Name end
    return nil
end

local function getTeammateNames()
    local result = {}
    local myKey = getTeamKey(LocalPlayer)
    if not myKey then return result end
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and getTeamKey(plr) == myKey then
            result[plr.Name] = true
        end
    end
    return result
end

local trackedCache = { [LocalPlayer.Name] = true }
local function refreshTrackedCache()
    trackedCache = { [LocalPlayer.Name] = true }
    if state.includeTeammates then
        for name in pairs(getTeammateNames()) do trackedCache[name] = true end
    end
    state.forceRefresh = true
    state.forceBroadScan = true
end

for _, plr in ipairs(Players:GetPlayers()) do
    pcall(function()
        track(plr:GetAttributeChangedSignal("team"), refreshTrackedCache)
    end)
end
track(Players.PlayerAdded, function(plr)
    pcall(function()
        track(plr:GetAttributeChangedSignal("team"), refreshTrackedCache)
    end)
    refreshTrackedCache()
end)
track(Players.PlayerRemoving, refreshTrackedCache)
pcall(function()
    track(LocalPlayer:GetAttributeChangedSignal("team"), refreshTrackedCache)
end)
refreshTrackedCache()

local function findRigsInWorkspace(names)
    local result = {}
    if next(names) == nil then return result end
    for _, d in ipairs(workspace:GetDescendants()) do
        if d:IsA("Model") and names[d.Name] then
            result[d.Name] = d
        end
    end
    return result
end

local function computeTargetModels(broad)
    local models = {}
    local missing = {}
    local rep = workspace:FindFirstChild("Replicated")
    for name in pairs(trackedCache) do
        local m = rep and rep:FindFirstChild(name)
        if m and m:IsA("Model") then
            models[m] = true
        else
            missing[name] = true
        end
    end
    if broad and next(missing) then
        local found = findRigsInWorkspace(missing)
        for _, m in pairs(found) do models[m] = true end
    end
    return models
end

local function getPartsForModel(model)
    local parts = state.targetParts[model]
    if parts then return parts end
    parts = {}
    for _, d in ipairs(model:GetDescendants()) do
        if d:IsA("BasePart") then parts[#parts + 1] = d end
    end
    state.targetParts[model] = parts
    return parts
end

local function clearModel(model)
    local h = state.highlights[model]
    if h then
        pcall(function() h:Destroy() end)
        state.highlights[model] = nil
    end
    local parts = state.targetParts[model]
    if parts then
        for _, part in ipairs(parts) do
            if part.Parent then
                if state.originals[part] ~= nil then
                    pcall(function() part.Color = state.originals[part] end)
                    state.originals[part] = nil
                end
                if state.originalMaterials[part] ~= nil then
                    pcall(function() part.Material = state.originalMaterials[part] end)
                    state.originalMaterials[part] = nil
                end
            end
        end
        state.targetParts[model] = nil
    end
end

local function restoreColorsForAllTargets()
    for _, parts in pairs(state.targetParts) do
        for _, part in ipairs(parts) do
            if part.Parent and state.originals[part] ~= nil then
                pcall(function() part.Color = state.originals[part] end)
                state.originals[part] = nil
            end
        end
    end
    for _, h in pairs(state.highlights) do
        pcall(function() h:Destroy() end)
    end
    state.highlights = {}
end

local function restoreMaterialsForAllTargets()
    for _, parts in pairs(state.targetParts) do
        for _, part in ipairs(parts) do
            if part.Parent and state.originalMaterials[part] ~= nil then
                pcall(function() part.Material = state.originalMaterials[part] end)
                state.originalMaterials[part] = nil
            end
        end
    end
end

local function fullClearAll()
    restoreColorsForAllTargets()
    restoreMaterialsForAllTargets()
    state.targets = {}
    state.targetParts = {}
    state.forceRefresh = true
end

pcall(function()
    track(LocalPlayer.OnTeleport, function(teleportState)
        if teleportState == Enum.TeleportState.Started then saveSettings(true) end
    end)
end)

track(workspace.ChildAdded, function(child)
    if child.Name == "Replicated" then
        state.forceRefresh = true
        state.forceBroadScan = true
    end
end)

track(workspace.ChildRemoved, function(child)
    if child.Name == "Replicated" then state.forceRefresh = true end
end)

track(workspace.DescendantAdded, function(desc)
    if desc:IsA("BasePart") then
        local p = desc.Parent
        local m = nil
        if p and p:IsA("Model") and trackedCache[p.Name] then
            m = p
        elseif p and p.Parent and p.Parent:IsA("Model") and trackedCache[p.Parent.Name] then
            m = p.Parent
        end
        if m then
            state.targetParts[m] = nil
            state.forceRefresh = true
        end
    elseif desc:IsA("Model") and trackedCache[desc.Name] then
        state.forceRefresh = true
        state.forceBroadScan = true
    end
end)

pcall(function()
    track(LocalPlayer.CharacterAdded, function()
        task.wait(0.5)
        refreshTrackedCache()
    end)
end)

track(RunService.Heartbeat, function(dt)
    if (next(state.originals) or next(state.originalMaterials)) and (os.clock() - state.lastPrune) > 3 then
        state.lastPrune = os.clock()
        for part in pairs(state.originals) do
            if not part.Parent then state.originals[part] = nil end
        end
        for part in pairs(state.originalMaterials) do
            if not part.Parent then state.originalMaterials[part] = nil end
        end
    end

    local now = os.clock()
    if state.forceRefresh or (now - state.lastTargetRefresh) > 0.2 then
        state.lastTargetRefresh = now
        state.forceRefresh = false
        local broad = state.forceBroadScan or (now - state.lastBroadScan) > 1.0
        if broad then
            state.lastBroadScan = now
            state.forceBroadScan = false
        end
        local newTargets = computeTargetModels(broad)
        for m in pairs(state.targets) do
            if not newTargets[m] or not m.Parent then clearModel(m) end
        end
        state.targets = newTargets
    end

    for m in pairs(state.targets) do
        if not m.Parent then
            clearModel(m)
            state.targets[m] = nil
        end
    end

    if not state.enabled and not state.materialEnabled then return end
    if next(state.targets) == nil then return end

    if state.enabled then
        state.hue = (state.hue + dt * state.speed * 0.15) % 1
    end
    local color = Color3.fromHSV(state.hue, 1, 1)
    local material = state.materialEnabled and Enum.Material[state.materialName] or nil

    for m in pairs(state.targets) do
        local parts = getPartsForModel(m)
        if state.enabled then
            if state.useHighlight then
                local h = state.highlights[m]
                if not h or not h.Parent then
                    h = Instance.new("Highlight")
                    h.Name = "HavocHighlight"
                    h.FillTransparency = 0.25
                    h.OutlineTransparency = 1
                    h.Adornee = m
                    h.Parent = m
                    state.highlights[m] = h
                    if GENV then
                        GENV.HavocHighlights = GENV.HavocHighlights or {}
                        table.insert(GENV.HavocHighlights, h)
                    end
                end
                h.FillColor = color
            else
                for _, part in ipairs(parts) do
                    if part.Parent then
                        if state.originals[part] == nil then
                            state.originals[part] = part.Color
                        end
                        part.Color = color
                    end
                end
            end
        end
        if material then
            for _, part in ipairs(parts) do
                if part.Parent then
                    if state.originalMaterials[part] == nil then
                        state.originalMaterials[part] = part.Material
                    end
                    part.Material = material
                end
            end
        end
    end
end)

local lastSchemeSig = getSchemeSignature()
local quickHideLabel
local rebuildUI

local function buildUI()
    local Window = Library:CreateWindow({
        Title = L("title"),
        Footer = EXECUTOR .. " • " .. L("footer_suffix"),
    })

    local VisualsTab = Window:AddTab(L("tab_visuals"))
    local SettingsTab = Window:AddTab(L("tab_settings"))
    local InfoTab = Window:AddTab(L("tab_info"))

    local RainbowGroup = VisualsTab:AddLeftGroupbox(L("group_rainbow"))
    local MaterialGroup = VisualsTab:AddLeftGroupbox(L("group_material"))
    local InfoQuickGroup = VisualsTab:AddRightGroupbox(L("group_quick_info"))
    local ControlsGroup = SettingsTab:AddLeftGroupbox(L("group_controls"))
    local LanguageGroup = SettingsTab:AddRightGroupbox(L("group_language"))
    local InfoGroup = InfoTab:AddLeftGroupbox(L("group_details"))

    Library.ToggleKeybind = Enum.KeyCode.Unknown

    if state.savedScheme then applyCapturedScheme(state.savedScheme) end

    RainbowGroup:AddToggle("RainbowEnabled", {
        Text = L("toggle_rainbow"),
        Default = state.enabled,
        Callback = function(v)
            playClick(v and 1.0 or 0.92)
            state.enabled = v
            if not v then
                restoreColorsForAllTargets()
                if not state.materialEnabled then fullClearAll() end
            end
            saveSettings()
        end,
    })

    RainbowGroup:AddToggle("IncludeTeammates", {
        Text = L("toggle_teammates"),
        Default = state.includeTeammates,
        Callback = function(v)
            playClick(v and 1.0 or 0.92)
            state.includeTeammates = v
            refreshTrackedCache()
            fullClearAll()
            saveSettings()
        end,
    })

    RainbowGroup:AddSlider("RainbowSpeed", {
        Text = L("slider_speed"),
        Default = state.speed,
        Min = 0.1,
        Max = 3,
        Rounding = 1,
        Callback = function(v)
            state.speed = v
            saveSettings()
        end,
    })

    RainbowGroup:AddToggle("UseHighlight", {
        Text = L("toggle_highlight"),
        Default = state.useHighlight,
        Callback = function(v)
            playClick(v and 1.0 or 0.92)
            state.useHighlight = v
            restoreColorsForAllTargets()
            saveSettings()
        end,
    })

    MaterialGroup:AddToggle("MaterialEnabled", {
        Text = L("toggle_material_enabled"),
        Default = state.materialEnabled,
        Callback = function(v)
            playClick(v and 1.0 or 0.92)
            state.materialEnabled = v
            if not v then
                restoreMaterialsForAllTargets()
                if not state.enabled then fullClearAll() end
            end
            saveSettings()
        end,
    })

    MaterialGroup:AddDropdown("MaterialDropdown", {
        Text = L("dropdown_material"),
        Default = state.materialName,
        Options = MATERIAL_OPTIONS,
        Callback = function(v)
            state.materialName = v
            saveSettings()
        end,
    })

    quickHideLabel = nil
    pcall(function()
        quickHideLabel = InfoQuickGroup:AddLabel(string.format(L("quick_open_hide"), state.hideKeyName))
    end)
    InfoQuickGroup:AddLabel(L("quick_rig"))
    InfoQuickGroup:AddLabel(L("quick_autosave"))
    InfoQuickGroup:AddLabel(L("quick_autoload"))

    ControlsGroup:AddToggle("AutoHide", {
        Text = L("toggle_autohide"),
        Default = state.autoHide,
        Callback = function(v)
            playClick(v and 1.0 or 0.92)
            state.autoHide = v
            saveSettings()
        end,
    })

    ControlsGroup:AddToggle("ShowLoadedToast", {
        Text = L("toggle_toast"),
        Default = state.showLoadedToast,
        Callback = function(v)
            playClick(v and 1.0 or 0.92)
            state.showLoadedToast = v
            saveSettings()
            if v then showLoadedToast() end
        end,
    })

    ControlsGroup:AddButton({
        Text = L("btn_trigger_toast"),
        Func = function()
            playClick(1.08)
            local old = state.showLoadedToast
            state.showLoadedToast = true
            showLoadedToast()
            state.showLoadedToast = old
        end,
    })

    ControlsGroup:AddDropdown("HideKeyDropdown", {
        Text = L("dropdown_hide_key"),
        Default = state.hideKeyName,
        Options = { "RightClick", "RightShift", "RightControl", "Insert", "Home", "F2", "F3", "Delete" },
        Callback = function(v)
            state.hideKeyName = v
            if quickHideLabel then
                local text = string.format(L("quick_open_hide"), v)
                pcall(function()
                    if quickHideLabel.SetText then quickHideLabel:SetText(text)
                    else quickHideLabel.Text = text end
                end)
            end
            saveSettings()
        end,
    })

    ControlsGroup:AddButton({
        Text = L("btn_refresh_cache"),
        Func = function()
            playClick(1.08)
            if FILE_IO then
                pcall(function() if isfile(LIB_CACHE_FILE) then delfile(LIB_CACHE_FILE) end end)
                pcall(function() if isfile(TM_CACHE_FILE) then delfile(TM_CACHE_FILE) end end)
            end
            if GENV then GENV.HavocCache = nil end
            toastBtn.Text = "Cache cleared"
            toastBtn.Visible = true
            toastBtn.BackgroundTransparency = 0.1
            toastBtn.TextTransparency = 0
            task.delay(1.5, function() toastBtn.Visible = false end)
        end,
    })

    LanguageGroup:AddDropdown("LanguageDropdown", {
        Text = L("dropdown_language"),
        Default = state.language,
        Options = LOCALE_NAMES,
        Callback = function(v)
            if v == state.language or not LOCALES[v] then return end
            playClick(1.05)
            state.language = v
            state.savedScheme = captureScheme()
            saveSettings()
            toastBtn.Text = L("toast_loaded")
            task.defer(function() if rebuildUI then rebuildUI() end end)
        end,
    })

    if ThemeManager then
        pcall(function() ThemeManager:ApplyToTab(SettingsTab) end)
    end
    if state.savedScheme then applyCapturedScheme(state.savedScheme) end

    InfoGroup:AddParagraph(L("info_executor_title"), EXECUTOR)
    InfoGroup:AddParagraph(L("info_rig_title"), L("info_rig_desc"))
    InfoGroup:AddParagraph(L("info_autosave_title"), L("info_autosave_desc"))
    InfoGroup:AddParagraph(L("info_teleport_title"), L("info_teleport_desc"))
    InfoGroup:AddParagraph(L("info_autohide_title"), L("info_autohide_desc"))
    InfoGroup:AddParagraph(L("info_team_title"), L("info_team_desc"))
    InfoGroup:AddParagraph(L("info_cache_title"),
        L("info_cache_desc") .. "\nLib: " .. tostring(libStatus) .. " | TM: " .. tostring(tmStatus))
end

rebuildUI = function()
    local wasVisible = uiVisible
    state.savedScheme = captureScheme()
    for _, sg in ipairs(ourGuis) do pcall(function() sg:Destroy() end) end
    ourGuis = {}
    if GENV then GENV.HavocGuis = ourGuis end
    Library.ScreenGui = nil
    Library.MainFrame = nil
    buildUI()
    ourGuis = discoverOurScreenGuis()
    if GENV then GENV.HavocGuis = ourGuis end
    if state.savedScheme then applyCapturedScheme(state.savedScheme) end
    setUIVisible(wasVisible)
    lastSchemeSig = getSchemeSignature()
end

buildUI()
ourGuis = discoverOurScreenGuis()
if GENV then GENV.HavocGuis = ourGuis end

task.spawn(function()
    while true do
        task.wait(0.45)
        if GENV and GENV.HavocSessionToken ~= SESSION_TOKEN then return end
        local sig = getSchemeSignature()
        if sig ~= lastSchemeSig then
            lastSchemeSig = sig
            saveSettings()
        end
    end
end)

task.delay(0.1, function()
    ourGuis = discoverOurScreenGuis()
    if GENV then GENV.HavocGuis = ourGuis end
    setUIVisible(not state.autoHide)
    toastBtn.Text = L("toast_loaded")
    showLoadedToast()
end)
