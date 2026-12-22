local genv = (function()
    local ok, e = pcall(function() return getgenv() end)
    if ok and type(e) == "table" then return e end
    return _G
end)()

if genv.NoPalaSeniorCleanup then
    pcall(genv.NoPalaSeniorCleanup)
end

local Services = {
    Players = game:GetService("Players"),
    RunService = game:GetService("RunService"),
    TweenService = game:GetService("TweenService"),
    UserInputService = game:GetService("UserInputService"),
    VirtualInputManager = game:GetService("VirtualInputManager"),
    VirtualUser = game:GetService("VirtualUser"),
    ReplicatedStorage = game:GetService("ReplicatedStorage"),
    TeleportService = game:GetService("TeleportService"),
    HttpService = game:GetService("HttpService"),
    TextChatService = game:GetService("TextChatService"),
    GuiService = game:GetService("GuiService"),
}
local Players, RunService, TweenService, UIS, VIM, VirtualUser =
    Services.Players, Services.RunService, Services.TweenService,
    Services.UserInputService, Services.VirtualInputManager, Services.VirtualUser
local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

local GameData = {
    PlaceId = 2753915549,
    RemoteName = "CommF_",
    EnemyFolders = { "Enemies", "Enemy", "Enemigos" },
    FruitFolders = { "Fruits", "Fruit", "Frutas" },
    ChestFolders = { "Chests" },
    BossFolders = { "Bosses", "Boss", "BossDrops" },
    BoatFolders = { "Boats", "Boat", "BoatsSpawner" },
    MaterialFolders = { "Materials", "Nodes", "Resources" },
    MaterialNames = { "Tree", "Rock", "Ore", "Barrel", "Crate" },
    IslandCenters = {
        ["Jungle"] = Vector3.new(-1610, 37, 150),
        ["Pirate Village"] = Vector3.new(-1140, 5, 4352),
        ["Desert"] = Vector3.new(930, 7, 4156),
        ["Snow Island"] = Vector3.new(1150, 42, -1220),
        ["Marine Ford"] = Vector3.new(-4740, 22, 5690),
        ["Sky Island"] = Vector3.new(-500, 700, -850),
        ["Fountain City"] = Vector3.new(5400, 27, 2240),
        ["Colosseum"] = Vector3.new(-1440, -140, 1620),
        ["Prison"] = Vector3.new(4850, 7, 730),
        ["Three Towers"] = Vector3.new(1360, 27, -1150),
        ["Castle on the Sea"] = Vector3.new(-1850, 22, -1680),
        ["Haunted Castle"] = Vector3.new(-9500, 182, 6500),
        ["Great Tree"] = Vector3.new(730, 132, -1070),
        ["Floating Turtle"] = Vector3.new(56000, 802, 31000),
        ["Hydra Island"] = Vector3.new(5770, 702, 1250),
    },
    FruitRarities = {
        Rocket = 1, Spin = 1, Blade = 1, Spring = 1, Bomb = 1, Smoke = 1,
        Spike = 1, Flame = 2, Falcon = 2, Ice = 2, Sand = 2, Dark = 2,
        Diamond = 2, Light = 3, Rubber = 3, Barrier = 3, Ghost = 3,
        Magma = 3, Quake = 4, Buddha = 4, Portal = 4, Rumble = 4,
        Pain = 4, Blizzard = 4, Gravity = 4, Mammoth = 5, Gas = 5,
        Shadow = 5, ["T-Rex"] = 5, Dough = 5, Sanguine = 5, Kitsune = 5,
        Leopard = 6, Dragon = 6, Control = 6, Venom = 6, Spirit = 6,
    },
    Remotes = {
        StartQuest = "StartQuest",
        StoreFruit = "StoreFruit",
        FruitBuy = "PurchaseRawFruit",
        FruitEat = "FruitEat",
        Raid = "Raids",
        ClaimDaily = "DailyReward",
        ClaimChest = "Colors",
    },
    Keys = { Parry = "G", Dodge = "Q" },
    TradeAcceptWords = { "accept", "aceptar", "confirm", "confirmar" },
    TradeDeclineWords = { "decline", "rechazar", "cancel", "cancelar" },
    RecruitTime = 30,
}

local DEFAULT_CONFIG = {
    Farm = {
        AutoFarm = false, Island = "Auto", Mode = "Money", Route = "Nearest", AutoQuest = true, AutoFruitFarm = false,
        FruitRarity = 2, FruitAction = "Store", AutoRaid = false, PartyOnly = false,
        AutoMaterials = false, AutoBounty = false, Height = 16, INF_RANGE = true,
        Range = 600, Delay = 0.1, QuestInterval = 5,
    },
    Combat = {
        Aimbot = false, AimbotFOV = 120, AimbotSmooth = 0.18, Prediction = 0.12,
        KillAura = false, KillAuraRange = 20, Dodge = false, Parry = false,
        AutoSkill = false, SkillInterval = 0.35, Combo = false, ComboKeys = "ZXCVF",
        Priority = "Nearest",
    },
    Movement = { Speed = false, SpeedValue = 60, Fly = false, FlySpeed = 80, Noclip = false },
    Visuals = {
        Enabled = false, Players = false, Fruits = false, Chests = false, NPCs = false,
        Bosses = false, Boats = false, Tracers = true, Boxes = true,
        Health = true, Names = true, MaxDist = 2000, Waypoints = {},
    },
    Utility = {
        AutoRejoin = false, AntiAFK = true, TradeMode = "Off", AutoTrade = false,
        AutoChat = false, ChatText = "farm and trade", ChatInterval = 15, Claim = false,
        HUD = true, AutoRejoinDelay = 8, ServerHop = false,
    },
    Server = { MinPlayers = 1, Region = "" },
    UI = { Pos = nil, Size = nil, LogFilter = "", Visible = true },
    Keybinds = { Panic = "P", Speed = "V", Fly = "F", Noclip = "N", Aimbot = "E", KillAura = "R" },
    Profiles = {},
}

local function isTable(v) return type(v) == "table" end
local function deepCopy(v, seen)
    if not isTable(v) then return v end
    seen = seen or {}
    if seen[v] then return seen[v] end
    local o = {}
    seen[v] = o
    for k, x in pairs(v) do o[k] = deepCopy(x, seen) end
    return o
end
local function deepMerge(dst, src)
    if not isTable(src) then return dst end
    for k, v in pairs(src) do
        if isTable(v) and isTable(dst[k]) then
            deepMerge(dst[k], v)
        elseif isTable(v) then
            dst[k] = deepCopy(v)
        else
            dst[k] = v
        end
    end
    return dst
end

local Config = deepCopy(DEFAULT_CONFIG)
local FileOk = type(writefile) == "function" and type(readfile) == "function"
local function configPath(profile)
    return "nopala_senior_" .. tostring(profile or "default") .. ".json"
end
local function saveProfile(profile)
    profile = profile or "default"
    local ok, encoded = pcall(function() return Services.HttpService:JSONEncode(Config) end)
    if not ok then return false, "JSON encode falló" end
    if FileOk then
        local w = pcall(writefile, configPath(profile), encoded)
        if w then return true, "Guardado en disco" end
    end
    genv.NoPalaMemoryConfig = encoded
    return true, "Guardado en memoria"
end
local function loadProfile(profile)
    profile = profile or "default"
    local raw
    if FileOk and type(isfile) == "function" then
        if isfile(configPath(profile)) then
            local ok, data = pcall(readfile, configPath(profile))
            if ok then raw = data end
        end
    end
    raw = raw or genv.NoPalaMemoryConfig
    if not raw then return false, "Sin configuración guardada" end
    local ok, decoded = pcall(function() return Services.HttpService:JSONDecode(raw) end)
    if not ok or not isTable(decoded) then return false, "Config corrupta" end
    for k in pairs(Config) do Config[k] = nil end
    deepMerge(Config, deepCopy(DEFAULT_CONFIG))
    deepMerge(Config, decoded)
    return true, "Config cargada"
end
pcall(loadProfile, "default")
Config.UI.Visible = true

local State = {
    running = true,
    startedAt = os.clock(),
    fps = 0,
    ping = 0,
    frameSamples = 0,
    frameTimeSum = 0,
    lastFps = os.clock(),
    kills = 0,
    killWindow = {},
    moneyStart = nil,
    moneyWindowStart = os.clock(),
    targetName = "ninguno",
    targetPart = nil,
    status = "Idle",
    capture = nil,
    espPool = {},
    espGui = nil,
    gui = nil,
    toastGui = nil,
    connections = {},
    activeLoops = 0,
    lastDeath = 0,
    rejoinBackoff = 1,
    noclipConnection = nil,
    chatThread = nil,
    claimThread = nil,
    tradeThread = nil,
    rejoinThread = nil,
    profileName = "default",
    logEntries = {},
    logFilter = Config.UI.LogFilter or "",
}
genv.NoPalaSeniorRunning = true
genv.NoPalaSeniorState = State
print("[No Pala Senior] iniciando UI...")

local function addConnection(conn)
    table.insert(State.connections, conn)
    return conn
end

local LogFrame
local function log(level, msg)
    local tag = string.upper(tostring(level or "info"))
    local stamp = os.date("%H:%M:%S")
    local entry = { text = string.format("[%s] [%s] %s", stamp, tag, tostring(msg)), level = level or "info", stamp = stamp }
    table.insert(State.logEntries, entry)
    if #State.logEntries > 160 then table.remove(State.logEntries, 1) end
    if LogFrame then
        local passFilter = State.logFilter == nil or State.logFilter == ""
            or string.find(string.lower(entry.text), string.lower(State.logFilter), 1, true) ~= nil
        if not passFilter then return end
        local ok = pcall(function()
            local label = Instance.new("TextLabel")
            label.Size = UDim2.new(1, -8, 0, 18)
            label.BackgroundTransparency = 1
            label.Text = entry.text
            label.Font = Enum.Font.Code
            label.TextSize = 11
            label.TextXAlignment = Enum.TextXAlignment.Left
            label.TextColor3 = level == "error" and Color3.fromRGB(255, 95, 95)
                or level == "ok" and Color3.fromRGB(72, 220, 150)
                or level == "warn" and Color3.fromRGB(250, 190, 80)
                or Color3.fromRGB(170, 178, 198)
            label.LayoutOrder = #LogFrame:GetChildren()
            label.Parent = LogFrame
            LogFrame.CanvasSize = UDim2.new(0, 0, 0, #LogFrame:GetChildren() * 18 + 6)
            task.defer(function() if LogFrame then pcall(function() LogFrame.CanvasPosition = Vector2.new(0, math.huge) end) end end)
        end)
        if not ok then end
    end
end

local function notify(title, text, color)
    local parent = State.toastGui
    if not parent then return end
    pcall(function()
        local card = Instance.new("Frame")
        card.Size = UDim2.fromOffset(260, 48)
        card.Position = UDim2.new(1, 274, 0, 14 + (#parent:GetChildren()) * 56)
        card.BackgroundColor3 = Color3.fromRGB(16, 19, 28)
        card.BorderSizePixel = 0
        card.Parent = parent
        local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 10); c.Parent = card
        local s = Instance.new("UIStroke"); s.Color = color or Color3.fromRGB(95, 105, 140); s.Thickness = 1.2; s.Parent = card
        local bar = Instance.new("Frame"); bar.Size = UDim2.new(0, 4, 1, -14); bar.Position = UDim2.fromOffset(8, 7)
        bar.BackgroundColor3 = color or Color3.fromRGB(234, 48, 54); bar.BorderSizePixel = 0; bar.Parent = card
        local cc = Instance.new("UICorner"); cc.CornerRadius = UDim.new(1, 0); cc.Parent = bar
        local t = Instance.new("TextLabel"); t.Size = UDim2.new(1, -24, 0, 18); t.Position = UDim2.fromOffset(18, 6)
        t.BackgroundTransparency = 1; t.Text = title; t.Font = Enum.Font.GothamBold; t.TextSize = 12
        t.TextColor3 = Color3.fromRGB(245, 247, 252); t.TextXAlignment = Enum.TextXAlignment.Left; t.Parent = card
        local d = Instance.new("TextLabel"); d.Size = UDim2.new(1, -24, 0, 16); d.Position = UDim2.fromOffset(18, 24)
        d.BackgroundTransparency = 1; d.Text = text or ""; d.Font = Enum.Font.Gotham; d.TextSize = 11
        d.TextColor3 = Color3.fromRGB(160, 168, 190); d.TextXAlignment = Enum.TextXAlignment.Left; d.TextTruncate = Enum.TextTruncate.AtEnd; d.Parent = card
        TweenService:Create(card, TweenInfo.new(0.22), { Position = UDim2.new(1, -274, 0, card.Position.Y.Offset) }):Play()
        task.delay(3.2, function()
            if card and card.Parent then
                TweenService:Create(card, TweenInfo.new(0.2), { Position = UDim2.new(1, 274, 0, card.Position.Y.Offset) }):Play()
                task.delay(0.25, function() pcall(function() card:Destroy() end) end)
            end
        end)
    end)
end

local function getParts()
    local char = LocalPlayer.Character
    if not char then return nil end
    return char, char:FindFirstChildOfClass("Humanoid"), char:FindFirstChild("HumanoidRootPart")
end
local function getRoot()
    local _, _, hrp = getParts(); return hrp
end
local function alive()
    local _, hum, hrp = getParts()
    return hum ~= nil and hum.Health > 0 and hrp ~= nil
end
local function tpAbove(pos, height, faceAt)
    local _, hum, hrp = getParts()
    if not hrp or not hum or hum.Health <= 0 then return false end
    local dest = pos + Vector3.new(0, height or 16, 0)
    hrp.Velocity = Vector3.zero
    local ok = false
    if faceAt then
        ok = pcall(function() hrp.CFrame = CFrame.lookAt(dest, faceAt) end)
    end
    if not ok then ok = pcall(function() hrp.CFrame = CFrame.new(dest) end) end
    return ok
end
local function findFolder(names)
    for _, n in ipairs(names) do
        local f = workspace:FindFirstChild(n)
        if f then return f end
    end
    return nil
end
local function getCharPos()
    local hrp = getRoot(); return hrp and hrp.Position or Vector3.zero
end
local function getComm()
    return Services.ReplicatedStorage:FindFirstChild(GameData.RemoteName, true)
end
local function invokeComm(...)
    local c = getComm()
    if not c then return false, nil end
    local args = { ... }
    local ok, res = pcall(function() return c:InvokeServer(table.unpack(args)) end)
    return ok, res
end
local function getLeaderValue(name)
    local ls = LocalPlayer:FindFirstChild("leaderstats")
    local v = ls and ls:FindFirstChild(name)
    if v then return v.Value end
    return nil
end
local function getDataValue(names)
    local data = LocalPlayer:FindFirstChild("Data")
    if not data then return nil end
    for _, n in ipairs(names) do
        local v = data:FindFirstChild(n, true)
        if v and v:IsA("ValueBase") then return v.Value end
    end
    return nil
end
local function wordMatch(text, words)
    local t = string.lower(tostring(text or ""))
    for _, w in ipairs(words) do
        if string.find(t, string.lower(w), 1, true) then return true end
    end
    return false
end
local function pressKey(key)
    pcall(function()
        VIM:SendKeyEvent(true, key, false, game)
        VIM:SendKeyEvent(false, key, false, game)
    end)
end
local function attackClick()
    local ok = pcall(function()
        VirtualUser:CaptureController()
        VirtualUser:ClickButton1(Vector2.new(0, 0))
    end)
    if not ok and type(mouse1click) == "function" then pcall(mouse1click) end
end
local function firePrompt(prompt)
    if not prompt then return false end
    local fpp = fireproximityprompt
    if type(fpp) == "function" then
        if pcall(fpp, prompt) then return true end
    end
    local ok = pcall(function()
        prompt:InputHoldBegin()
        task.wait(math.clamp(prompt.HoldDuration or 0, 0, 0.8) + 0.04)
        prompt:InputHoldEnd()
    end)
    if ok then return true end
    pressKey("E")
    return true
end
local function clickButton(btn)
    if not btn then return false end
    local abs, sz = btn.AbsolutePosition, btn.AbsoluteSize
    local x, y = abs.X + sz.X * 0.5, abs.Y + sz.Y * 0.5
    local ok = pcall(function()
        VIM:SendMouseButtonEvent(x, y, 0, true, game, 0)
        task.wait(0.03)
        VIM:SendMouseButtonEvent(x, y, 0, false, game, 0)
    end)
    if ok then return true end
    return pcall(function() btn:Activate() end)
end

local Features = {}
local FeatureList = {}
local SyncUI = function() end

local function cfgGet(section, key)
    return Config[section] and Config[section][key]
end
local function cfgSet(section, key, value)
    if Config[section] then Config[section][key] = value end
end

local function defineFeature(def)
    def.on = false
    def.lastRun = 0
    def.tick = def.tick or 0.2
    Features[def.name] = def
    table.insert(FeatureList, def)
    return def
end

local function setFeature(name, on, silent)
    local def = Features[name]
    if not def then return end
    on = on and true or false
    if def.on == on then return end
    def.on = on
    if def.cfg then cfgSet(def.cfg[1], def.cfg[2], on) end
    if on then
        if def.start then
            local ok, err = pcall(def.start)
            if not ok then log("error", def.name .. " start: " .. tostring(err)) end
        end
        if not silent then log("ok", def.name .. " activado") end
        State.status = def.name .. " ON"
    else
        if def.stop then
            local ok, err = pcall(def.stop)
            if not ok then log("error", def.name .. " stop: " .. tostring(err)) end
        end
        if not silent then log("info", def.name .. " desactivado") end
    end
    SyncUI()
end

local function equipCombat()
    local char, hum = getParts()
    if not char or not hum then return false end
    local function wanted(tool)
        if not tool:IsA("Tool") then return false end
        local n = string.lower(tool.Name)
        return string.find(n, "combat", 1, true) ~= nil
            or string.find(n, "fighting", 1, true) ~= nil
    end
    for _, t in ipairs(char:GetChildren()) do
        if wanted(t) then return true end
    end
    local first
    local prefer
    for _, t in ipairs(LocalPlayer.Backpack:GetChildren()) do
        if t:IsA("Tool") then
            first = first or t
            if wanted(t) and not prefer then prefer = t end
        end
    end
    local pick = prefer or first
    if not pick then return false end
    return (pcall(function() hum:EquipTool(pick) end))
end

local function getGiverModel(needle)
    local found = {}
    for _, a in ipairs(workspace:GetChildren()) do
        local function consider(inst)
            if inst:IsA("Model") and string.find(string.lower(inst.Name), "quest", 1, true) then
                if not needle or string.find(string.lower(inst.Name), string.lower(needle), 1, true) then
                    local ok, pos = pcall(function()
                        return inst:GetPivot().Position
                    end)
                    if ok and pos then table.insert(found, { model = inst, pos = pos, name = inst.Name }) end
                end
            end
        end
        consider(a)
        if a:IsA("Folder") or a:IsA("Model") then
            for _, b in ipairs(a:GetChildren()) do consider(b) end
        end
    end
    if #found == 0 then return nil end
    local me = getCharPos()
    table.sort(found, function(x, y)
        return (x.pos - me).Magnitude < (y.pos - me).Magnitude
    end)
    return found[1]
end

local function scanDialogButtons()
    local list = {}
    local pg = LocalPlayer:FindFirstChild("PlayerGui")
    if not pg then return list end
    local acceptWords = { "accept", "aceptar", "start", "begin", "complete", "finish", "claim", "yes", "dale", "ok" }
    local denyWords = { "decline", "cancel", "close", "exit", "back", "leave", "salir", "cerrar", "rechazar" }
    for _, d in ipairs(pg:GetDescendants()) do
        if (d:IsA("TextButton") or d:IsA("ImageButton")) and d.Active then
            local sg = d
            local visible = true
            while sg and sg ~= game do
                if sg:IsA("ScreenGui") or sg:IsA("BillboardGui") then visible = visible and sg.Enabled end
                if sg:IsA("GuiObject") then visible = visible and sg.Visible end
                sg = sg.Parent
            end
            if visible and d:IsA("GuiObject") and d.Visible then
                local text = d:IsA("TextButton") and d.Text or d.Name
                local low = string.lower(tostring(text))
                if low ~= "" and not wordMatch(low, denyWords) and wordMatch(low, acceptWords) then
                    local abs, sz = d.AbsolutePosition, d.AbsoluteSize
                    if sz.X > 6 and sz.Y > 6 and abs.X > -10000 then
                        table.insert(list, { btn = d, text = text, score = #low })
                    end
                end
            end
        end
    end
    table.sort(list, function(a, b) return a.score < b.score end)
    return list
end

local function acceptQuestAt(giver)
    if not giver or not giver.model or not giver.model.Parent then return false end
    tpAbove(giver.pos + Vector3.new(0, 0, 2), 3, giver.pos)
    task.wait(0.12)
    local prompt = giver.model:FindFirstChildWhichIsA("ProximityPrompt", true)
    if prompt then firePrompt(prompt) end
    task.wait(0.22)
    for _ = 1, 8 do
        local buttons = scanDialogButtons()
        if #buttons > 0 then
            for _ = 1, 4 do
                local b = scanDialogButtons()
                if #b == 0 then break end
                clickButton(b[1].btn)
                task.wait(0.22)
            end
            return true
        end
        task.wait(0.15)
    end
    local base = giver.name:gsub("Quest.*$", ""):gsub("%s+", "")
    if base ~= "" and invokeComm(GameData.Remotes.StartQuest, base .. "Quest", 1) then
        return true
    end
    return false
end

local function resolveAnchor()
    local island = Config.Farm.Island or "Auto"
    local giver
    if island ~= "Auto" then
        giver = getGiverModel((island:gsub("%s+", "")))
        if not giver then
            giver = getGiverModel(island)
        end
    end
    if not giver then giver = getGiverModel(nil) end
    local center = giver and giver.pos or GameData.IslandCenters[island] or nil
    return giver, center
end

local function listEnemies(anchorPos)
    local out = {}
    local folder = findFolder(GameData.EnemyFolders)
    local zone = Config.Farm.Island ~= "Auto"
    local range = (Config.Farm.INF_RANGE or zone == false) and math.huge or (Config.Farm.Range or 600)
    local myPos = getCharPos()
    local meLevel = tonumber(getDataValue({ "Level", "Lv" })) or 1
    local function add(enemy)
        local hum = enemy:FindFirstChildOfClass("Humanoid")
        if not hum or hum.Health <= 0 then return end
        local root = enemy:FindFirstChild("HumanoidRootPart") or enemy.PrimaryPart
        if not root then return end
        local pos = root.Position
        local okRange = true
        if anchorPos and not Config.Farm.INF_RANGE and zone then
            okRange = (pos - anchorPos).Magnitude <= (Config.Farm.Range or 600) * 1.5
        end
        if okRange then
            local d = (pos - myPos).Magnitude
            if zone and not Config.Farm.INF_RANGE then
                okRange = d <= (Config.Farm.Range or 600)
            end
        end
        if okRange then
            local levelOk = true
            if Config.Farm.Mode == "Level" then
                local lv = hum:FindFirstChild("Level")
                if lv and type(lv.Value) == "number" and lv.Value > meLevel + 20 then levelOk = false end
            end
            if levelOk then
                table.insert(out, { model = enemy, hum = hum, root = root, pos = pos, dist = (pos - myPos).Magnitude })
            end
        end
    end
    if folder then
        for _, e in ipairs(folder:GetChildren()) do add(e) end
    end
    if not folder or #out == 0 then
        for _, e in ipairs(workspace:GetChildren()) do
            if e:IsA("Model") and e:FindFirstChildOfClass("Humanoid") then
                local nm = string.lower(e.Name)
                if string.find(nm, "bandit", 1, true) or string.find(nm, "pirate", 1, true)
                    or string.find(nm, "soldier", 1, true) or string.find(nm, "brute", 1, true)
                then add(e) end
            end
        end
    end
    return out
end

local function listPlayerTargets(maxDist)
    local out = {}
    local myPos = getCharPos()
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and plr.Character then
            local hum = plr.Character:FindFirstChildOfClass("Humanoid")
            local hrp = plr.Character:FindFirstChild("HumanoidRootPart")
            if hum and hum.Health > 0 and hrp then
                local d = (hrp.Position - myPos).Magnitude
                if d <= (maxDist or math.huge) then
                    table.insert(out, {
                        model = plr.Character, hum = hum, root = hrp, pos = hrp.Position,
                        dist = d, plr = plr, vel = hrp.AssemblyLinearVelocity,
                    })
                end
            end
        end
    end
    return out
end

local function bestTarget(priority, includePlayers, maxDist)
    local list = listEnemies(State.anchorPos)
    if includePlayers then
        for _, t in ipairs(listPlayerTargets(maxDist)) do table.insert(list, t) end
    end
    if priority == "PlayersOnly" then
        local p = {}
        for _, t in ipairs(list) do if t.plr then table.insert(p, t) end end
        list = p
    end
    if #list == 0 then return nil end
    local best = list[1]
    for i = 2, #list do
        local t = list[i]
        if priority == "LowestHP" then
            if t.hum.Health < best.hum.Health then best = t end
        elseif priority == "Nearest" or true then
            if t.dist < best.dist then best = t end
        end
    end
    return best
end

local function equipAndAttackSkill(now)
    if now - State.lastEquip > 3 then
        State.lastEquip = now
        equipCombat()
    end
end

local FarmState = {
    lastQuest = 0, lastAttack = 0, lastKill = 0, targetKey = nil,
    lastNotify = 0, lastMaterial = 0, lastFruit = 0, lastRaid = 0,
    lastBounty = 0, lastDodge = 0, lastParry = 0, lastSkill = 0,
    lastCombo = 0, skillIndex = 1, comboIndex = 1, fruitBusy = false,
}
State.FarmState = FarmState

local function farmAttackTick(now)
    local prio = Config.Farm.Route or Config.Combat.Priority
    if prio == "PlayersOnly" then prio = "Nearest" end
    local target = bestTarget(prio, Config.Farm.Mode == "Bounty", math.huge)
    if not target then
        State.targetName = "buscando..."
        State.targetPart = nil
        return false
    end
    State.targetName = target.plr and target.plr.Name or target.model.Name
    State.targetPart = target.root
    local offset = Config.Farm.Height or 16
    tpAbove(target.pos, offset, target.pos)
    if now - (State.lastEquip or 0) > 3 then
        State.lastEquip = now
        equipCombat()
    end
    local rate = math.clamp(tonumber(Config.Farm.Delay) or 0.1, 0.04, 1)
    if now - FarmState.lastAttack >= rate then
        FarmState.lastAttack = now + math.random() * 0.02
        attackClick()
        if now - FarmState.lastSkill > 0.45 then
            FarmState.lastSkill = now
            pressKey(GameData.Keys.Dodge)
        end
    end
    local key = tostring(target.model)
    if FarmState.targetKey and FarmState.targetKey ~= key then
        State.kills += 1
        table.insert(State.killWindow, now)
        local n = State.kills
        if n % 25 == 0 and now - FarmState.lastNotify > 4 then
            FarmState.lastNotify = now
            notify("Farm", string.format("%d kills · %s", n, State.targetName), Color3.fromRGB(48, 200, 130))
            log("ok", string.format("Farm: %d kills acumuladas", n))
        end
    end
    FarmState.targetKey = key
    return true
end

defineFeature({
    name = "AutoFarm", cfg = { "Farm", "AutoFarm" }, tick = 0.05,
    update = function(now)
        if not alive() then
            if State.lastDeath == 0 or now - State.lastDeath > 2 then
                State.lastDeath = now
                log("warn", "Personaje muerto: AutoFarm detenido")
                notify("Failsafe", "Moriste; AutoFarm detenido", Color3.fromRGB(240, 176, 64))
                setFeature("AutoFarm", false)
            end
            return
        end
        local giver, center = resolveAnchor()
        State.anchorGiver, State.anchorPos = giver, center
        if Features.AutoQuest.on and now - FarmState.lastQuest >= (Config.Farm.QuestInterval or 5) then
            FarmState.lastQuest = now
            if giver and acceptQuestAt(giver) then
                log("info", "Misión aceptada: " .. giver.name)
            end
        end
        local ok = farmAttackTick(now)
        if not ok then
            State.status = "Farm: esperando NPCs"
        else
            State.status = "Farm: " .. State.targetName
        end
    end,
})

defineFeature({
    name = "AutoQuest", cfg = { "Farm", "AutoQuest" }, default = true, tick = 0.2,
    update = function(now)
        if now - FarmState.lastQuest < (Config.Farm.QuestInterval or 5) then return end
        if not alive() then return end
        FarmState.lastQuest = now
        local giver = resolveAnchor()
        if not giver then
            State.status = "Quest: buscando giver"
            return
        end
        State.status = "Quest: " .. giver.name
        task.spawn(function()
            local ok = acceptQuestAt(giver)
            if ok then log("ok", "Quest gestionada con " .. giver.name) end
        end)
    end,
})

defineFeature({
    name = "AutoFruitFarm", cfg = { "Farm", "AutoFruitFarm" }, tick = 0.5,
    start = function() FarmState.lastFruit = 0 end,
    update = function(now)
        if now - FarmState.lastFruit < 0.6 then return end
        FarmState.lastFruit = now
        if FarmState.fruitBusy then return end
        FarmState.fruitBusy = true
        task.spawn(function()
            local function done() FarmState.fruitBusy = false end
            local ok, err = pcall(function()
                local minRarity = tonumber(Config.Farm.FruitRarity) or 2
                local action = Config.Farm.FruitAction or "Store"
                local backpack = LocalPlayer:FindFirstChild("Backpack")
                local char = LocalPlayer.Character
                local targets = {}
                local function scan(container)
                    if not container then return end
                    for _, item in ipairs(container:GetChildren()) do
                        if item:IsA("Tool") then
                            for name, rarity in pairs(GameData.FruitRarities) do
                                if string.find(string.lower(item.Name), string.lower(name), 1, true) then
                                    table.insert(targets, { tool = item, name = name, rarity = rarity })
                                    break
                                end
                            end
                        end
                    end
                end
                scan(backpack); scan(char)
                for _, f in ipairs(targets) do
                    if f.rarity >= minRarity then
                        local invName = f.tool.Name:gsub("%s*%[.*%]$", "")
                        if action == "Eat" then
                            local ok1 = invokeComm(GameData.Remotes.FruitEat, invName)
                            if not ok1 then invokeComm("EatFruit", invName) end
                            log("ok", "Fruta comida: " .. f.name)
                        else
                            local ok1 = invokeComm(GameData.Remotes.StoreFruit, invName, 1)
                            if not ok1 then invokeComm("StoreFruit", invName) end
                            log("ok", "Fruta guardada: " .. f.name)
                        end
                        notify("AutoFruitFarm", f.name .. (action == "Eat" and " comida" or " guardada"), Color3.fromRGB(48, 200, 130))
                        task.wait(math.random(35, 70) / 100)
                    end
                end
                local okStock, stock = invokeComm("GetFruits")
                if okStock and type(stock) == "table" then
                    for _, entry in ipairs(stock) do
                        local fruitName = type(entry) == "string" and entry or (type(entry) == "table" and (entry[1] or entry.Name))
                        if type(fruitName) == "string" then
                            local rarity = GameData.FruitRarities[fruitName]
                            if rarity and rarity >= minRarity + 1 then
                                invokeComm(GameData.Remotes.FruitBuy, fruitName)
                                log("info", "Compra intentada: " .. fruitName)
                                task.wait(math.random(40, 90) / 100)
                            end
                        end
                    end
                end
            end)
            if not ok then log("error", "AutoFruitFarm: " .. tostring(err)) end
            done()
        end)
    end,
})

defineFeature({
    name = "AutoRaid", cfg = { "Farm", "AutoRaid" }, tick = 1,
    update = function(now)
        if now - FarmState.lastRaid < 6 then return end
        FarmState.lastRaid = now
        if Config.Farm.PartyOnly and #Players:GetPlayers() < 2 then
            State.status = "Raid: esperando party"
            return
        end
        local chips = {}
        local function scan(container)
            if not container then return end
            for _, it in ipairs(container:GetChildren()) do
                if it:IsA("Tool") and string.find(string.lower(it.Name), "chip", 1, true) then
                    table.insert(chips, it)
                end
            end
        end
        scan(LocalPlayer:FindFirstChild("Backpack")); scan(LocalPlayer.Character)
        local ok, res = invokeComm(GameData.Remotes.Raid)
        if ok then
            State.status = "Raid: " .. (#chips > 0 and "chip lista" or "buscando chip")
            log("info", "AutoRaid invocó " .. tostring(GameData.Remotes.Raid) .. " · chips=" .. #chips)
            if res ~= nil then log("ok", "Raid respuesta: " .. tostring(res)) end
        else
            log("warn", "AutoRaid: remoto no disponible")
        end
    end,
})

defineFeature({
    name = "AutoMaterials", cfg = { "Farm", "AutoMaterials" }, tick = 0.2,
    update = function(now)
        if now - FarmState.lastMaterial < 0.35 then return end
        FarmState.lastMaterial = now
        if not alive() then return end
        local folder = findFolder(GameData.MaterialFolders)
        local myPos = getCharPos()
        local best, bestD
        local folders = folder and { folder } or { workspace }
        local wanted = {}
        for _, n in ipairs(GameData.MaterialNames) do wanted[string.lower(n)] = true end
        for _, f in ipairs(folders) do
            for _, it in ipairs(f:GetChildren()) do
                if it:IsA("Model") or it:IsA("BasePart") then
                    local nm = string.lower(it.Name)
                    local match = false
                    for key in pairs(wanted) do
                        if string.find(nm, key, 1, true) then match = true break end
                    end
                    if match then
                        local pivot = it:IsA("Model") and it:GetPivot().Position or it.Position
                        local d = (pivot - myPos).Magnitude
                        if d < (Config.Farm.Range or 600) and (not bestD or d < bestD) then
                            best, bestD = { model = it, pos = pivot }, d
                        end
                    end
                end
            end
        end
        if not best then
            State.status = "Materials: buscando nodos"
            return
        end
        State.targetName = best.model.Name
        tpAbove(best.pos, Config.Farm.Height or 16, best.pos)
        attackClick()
        State.status = "Materials: " .. best.model.Name
    end,
})

defineFeature({
    name = "AutoBounty", cfg = { "Farm", "AutoBounty" }, tick = 0.1,
    update = function(now)
        if not alive() then return end
        if now - FarmState.lastBounty < 0.15 then return end
        FarmState.lastBounty = now
        local list = listPlayerTargets(math.huge)
        local best
        for _, t in ipairs(list) do
            local bounty = t.plr:FindFirstChild("leaderstats") and t.plr.leaderstats:FindFirstChild("Bounty")
            t.bounty = bounty and tonumber(bounty.Value) or 0
            if not best or t.bounty > best.bounty or (t.bounty == best.bounty and t.dist < best.dist) then
                best = t
            end
        end
        if not best then
            State.status = "Bounty: sin objetivo"
            return
        end
        State.targetName = best.plr.Name .. " (" .. best.bounty .. ")"
        State.targetPart = best.root
        tpAbove(best.pos, Config.Farm.Height or 16, best.pos)
        equipCombat()
        attackClick()
        State.status = "Bounty: " .. State.targetName
    end,
})

defineFeature({
    name = "Aimbot", cfg = { "Combat", "Aimbot" }, tick = 0,
    update = function(now)
        local target = bestTarget(Config.Combat.Priority, true, 600)
        if not target then return end
        local root = getRoot()
        if not root then return end
        local pred = target.pos + (target.vel or Vector3.zero) * (Config.Combat.Prediction or 0)
        local cam = workspace.CurrentCamera
        local center = cam.ViewportSize * 0.5
        local sp, on = cam:WorldToViewportPoint(pred)
        local fov = Config.Combat.AimbotFOV or 120
        if not on then return end
        local dx, dy = sp.X - center.X, sp.Y - center.Y
        if math.sqrt(dx * dx + dy * dy) > fov then return end
        local look = CFrame.lookAt(root.Position + Vector3.new(0, 2, 0), pred)
        local alpha = math.clamp(tonumber(Config.Combat.AimbotSmooth) or 0.18, 0.02, 1)
        cam.CFrame = cam.CFrame:Lerp(look, alpha)
        if now - (FarmState.lastAimClick or 0) > 0.12 then
            FarmState.lastAimClick = now
            attackClick()
        end
    end,
})

defineFeature({
    name = "KillAura", cfg = { "Combat", "KillAura" }, tick = 0.1,
    update = function(now)
        if now - (FarmState.lastAura or 0) < 0.12 then return end
        FarmState.lastAura = now
        local range = Config.Combat.KillAuraRange or 20
        local list = listEnemies(State.anchorPos)
        for _, t in ipairs(listPlayerTargets(range)) do table.insert(list, t) end
        local hit = false
        for _, t in ipairs(list) do
            if t.dist <= range then
                tpAbove(t.pos, Config.Farm.Height or 16, t.pos)
                attackClick()
                hit = true
                State.targetName = t.plr and t.plr.Name or t.model.Name
                break
            end
        end
        State.status = hit and ("KillAura: " .. State.targetName) or "KillAura: esperando"
    end,
})

defineFeature({
    name = "AutoDodge", cfg = { "Combat", "Dodge" }, tick = 0.05,
    start = function() FarmState.lastDodge = 0 end,
    update = function(now)
        if now - FarmState.lastDodge < 0.8 then return end
        local root, hum = getRoot(), select(2, getParts())
        if not root or not hum then return end
        local danger
        for _, t in ipairs(listPlayerTargets(18)) do
            if t.hum.MoveDirection.Magnitude > 0.1 and t.vel.Magnitude > 2 then danger = t break end
        end
        if not danger then
            for _, e in ipairs(listEnemies(State.anchorPos)) do
                if e.dist < 12 then danger = e break end
            end
        end
        if not danger then return end
        FarmState.lastDodge = now
        local dir = (root.Position - danger.pos)
        if dir.Magnitude < 0.1 then dir = Vector3.new(1, 0, 0) end
        dir = dir.Unit
        local dest = root.Position + dir * 14 + Vector3.new(0, 4, 0)
        pcall(function() root.CFrame = CFrame.new(dest, danger.pos) end)
        pressKey(GameData.Keys.Dodge)
        State.status = "Dodge"
    end,
})

defineFeature({
    name = "AutoParry", cfg = { "Combat", "Parry" }, tick = 0.1,
    start = function() FarmState.lastParry = 0 end,
    update = function(now)
        if now - FarmState.lastParry < 0.28 then return end
        FarmState.lastParry = now
        equipCombat()
        local near = false
        for _, e in ipairs(listEnemies(State.anchorPos)) do
            if e.dist < 16 then near = true break end
        end
        if not near then
            for _, t in ipairs(listPlayerTargets(16)) do
                if t.hum.MoveDirection.Magnitude > 0.1 then near = true break end
            end
        end
        if near then
            pressKey(GameData.Keys.Parry)
            attackClick()
            State.status = "Parry activo"
        end
    end,
})

defineFeature({
    name = "AutoSkill", cfg = { "Combat", "AutoSkill" }, tick = 0.05,
    start = function() FarmState.lastSkill = 0 end,
    update = function(now)
        local target = bestTarget(Config.Combat.Priority, true, 80)
        if not target or target.dist > 80 then return end
        if now - FarmState.lastSkill < (Config.Combat.SkillInterval or 0.35) then return end
        FarmState.lastSkill = now
        equipCombat()
        tpAbove(target.pos, Config.Farm.Height or 16, target.pos)
        local keys = { "Z", "X", "C", "V", "F" }
        pressKey(keys[FarmState.skillIndex])
        FarmState.skillIndex = FarmState.skillIndex % #keys + 1
        State.targetName = target.plr and target.plr.Name or target.model.Name
        State.status = "AutoSkill: " .. State.targetName
    end,
})

defineFeature({
    name = "AutoCombo", cfg = { "Combat", "Combo" }, tick = 0.05,
    start = function() FarmState.lastCombo = 0; FarmState.comboIndex = 1 end,
    update = function(now)
        local target = bestTarget(Config.Combat.Priority, true, 60)
        if not target or target.dist > 60 then return end
        if now - FarmState.lastCombo < 0.3 then return end
        FarmState.lastCombo = now
        local keys = Config.Combat.ComboKeys or "ZXCVF"
        if #keys == 0 then return end
        equipCombat()
        tpAbove(target.pos, Config.Farm.Height or 16, target.pos)
        local i = (FarmState.comboIndex - 1) % #keys + 1
        pressKey(string.sub(keys, i, i))
        FarmState.comboIndex = i == #keys and 1 or i + 1
        attackClick()
        State.status = "Combo: " .. target.model.Name
    end,
})

local function chatSend(text)
    local ok = pcall(function()
        local ev = Services.ReplicatedStorage:FindFirstChild("DefaultChatSystemChatEvents")
        if ev then
            local say = ev:FindFirstChild("SayMessageRequest")
            if say then say:FireServer(text, "All"); return true end
        end
        local cmds = Services.TextChatService:FindFirstChild("TextChatCommands")
        if cmds then return true end
        return false
    end)
    if ok then return true end
    local o2 = pcall(function()
        Services.TextChatService.ChatVersion = Enum.ChatVersion.TextChatService
        local channels = Services.TextChatService:FindFirstChild("TextChannels")
        if channels then
            local rb = channels:FindFirstChild("RBXGeneral")
            if rb then rb:SendAsync(text); return true end
        end
    end)
    return o2
end

local function teleportToObject(model)
    if not model or not model.Parent then return false end
    local ok, pos = pcall(function()
        if model:IsA("Model") then
            local root = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
            if root then return root.Position end
            return model:GetPivot().Position
        elseif model:IsA("BasePart") then return model.Position end
    end)
    if not ok or not pos then return false end
    local _, hum, hrp = getParts()
    if not hrp or not hum or hum.Health <= 0 then return false end
    hrp.Velocity = Vector3.zero
    pcall(function() hrp.CFrame = CFrame.new(pos + Vector3.new(0, 4, 0)) end)
    return true
end

local function findTeleportTarget(kind, query)
    query = string.lower(tostring(query or ""))
    local function match(name)
        return query == "" or string.find(string.lower(name), query, 1, true) ~= nil
    end
    if kind == "Island" then
        for name, pos in pairs(GameData.IslandCenters) do
            if string.lower(name) == query or (query ~= "" and string.find(string.lower(name), query, 1, true)) then
                return { Name = name, Pos = pos }
            end
        end
        return nil
    end
    local folders = kind == "Fruit" and GameData.FruitFolders
        or kind == "Chest" and GameData.ChestFolders
        or kind == "Boss" and GameData.BossFolders
        or kind == "Boat" and GameData.BoatFolders
        or GameData.EnemyFolders
    local best, bestD
    local me = getCharPos()
    local function consider(model)
        if not match(model.Name) then return end
        local ok, pos = pcall(function()
            if model:IsA("Model") then
                local h = model:FindFirstChild("Handle") or model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
                if h then return h.Position end
                return model:GetPivot().Position
            elseif model:IsA("BasePart") then return model.Position end
        end)
        if ok and pos then
            local d = (pos - me).Magnitude
            if not bestD or d < bestD then best, bestD = { Name = model.Name, Model = model, Pos = pos }, d end
        end
    end
    for _, fname in ipairs(folders) do
        local f = workspace:FindFirstChild(fname)
        if f then
            for _, it in ipairs(f:GetChildren()) do consider(it) end
        end
    end
    if kind == "NPC" and not best then
        local f = findFolder(GameData.EnemyFolders)
        if f then for _, it in ipairs(f:GetChildren()) do consider(it) end end
    end
    return best
end

local function doTeleport(kind, query)
    local t = findTeleportTarget(kind, query or "")
    if not t then log("warn", "Teleport: no se encontró " .. tostring(kind) .. " " .. tostring(query)) return false end
    if kind == "Island" then
        local ok = tpAbove(t.Pos, 5, nil)
        if ok then
            log("ok", "TP isla: " .. t.Name)
            notify("Teleport", t.Name, Color3.fromRGB(84, 164, 255))
        end
        return ok
    end
    local ok = teleportToObject(t.Model) or tpAbove(t.Pos, 4, nil)
    if ok then
        log("ok", "TP " .. kind .. ": " .. t.Name)
        notify("Teleport", kind .. " · " .. t.Name, Color3.fromRGB(84, 164, 255))
    end
    return ok
end

local function hopServer(minPlayers, region)
    local ok, servers = pcall(function()
        local url = string.format(
            "https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100",
            GameData.PlaceId)
        local raw = game:HttpGet(url)
        return Services.HttpService:JSONDecode(raw)
    end)
    if not ok or type(servers) ~= "table" then
        log("error", "ServerHop: no se pudo leer la lista de servidores")
        return false
    end
    local list = servers.data or servers.servers or servers
    local choice
    for _, s in ipairs(list) do
        local id = s.id or s.Id or s.guid
        local playing = tonumber(s.playing or s.Playing or s.players or 0) or 0
        local maxp = tonumber(s.maxPlayers or s.MaxPlayers or 10) or 10
        local reg = string.lower(tostring(s.region or s.Region or ""))
        local regOk = region == nil or region == "" or string.find(reg, string.lower(region), 1, true) ~= nil
        if id and id ~= game.JobId and playing >= (minPlayers or 1) and playing < maxp and regOk then
            choice = id
            break
        end
    end
    if not choice then
        log("warn", "ServerHop: ningún servidor cumple filtro")
        notify("ServerHop", "Sin servidores con ese filtro", Color3.fromRGB(240, 176, 64))
        return false
    end
    log("info", "ServerHop → " .. tostring(choice))
    notify("ServerHop", "Saltando de servidor...", Color3.fromRGB(84, 164, 255))
    local okTp = pcall(function()
        Services.TeleportService:TeleportToPlaceInstance(GameData.PlaceId, choice, LocalPlayer)
    end)
    if not okTp then pcall(function() Services.TeleportService:Teleport(GameData.PlaceId, LocalPlayer) end) end
    return okTp
end

defineFeature({
    name = "Speed", cfg = { "Movement", "Speed" }, tick = 0.25,
    start = function()
        local _, hum = getParts()
        if hum then hum.WalkSpeed = tonumber(Config.Movement.SpeedValue) or 60 end
    end,
    update = function()
        local _, hum = getParts()
        if hum and hum.WalkSpeed ~= (tonumber(Config.Movement.SpeedValue) or 60) then
            hum.WalkSpeed = tonumber(Config.Movement.SpeedValue) or 60
        end
    end,
    stop = function()
        local _, hum = getParts()
        if hum then hum.WalkSpeed = 16 end
    end,
})

defineFeature({
    name = "Fly", cfg = { "Movement", "Fly" }, tick = 0,
    start = function()
        local char, hum = getParts()
        if hum then pcall(function() hum.PlatformStand = true end) end
        log("info", "Fly activo · usa WASD + Espacio/Shift")
    end,
    update = function(now, dt)
        local char, hum, hrp = getParts()
        if not hrp or not hum then return end
        local cam = workspace.CurrentCamera
        local speed = tonumber(Config.Movement.FlySpeed) or 80
        local move = Vector3.zero
        local cf = cam.CFrame
        local look = cf.LookVector
        local right = cf.RightVector
        if UIS:IsKeyDown(Enum.KeyCode.W) then move += look end
        if UIS:IsKeyDown(Enum.KeyCode.S) then move -= look end
        if UIS:IsKeyDown(Enum.KeyCode.D) then move += right end
        if UIS:IsKeyDown(Enum.KeyCode.A) then move -= right end
        if UIS:IsKeyDown(Enum.KeyCode.Space) then move += Vector3.new(0, 1, 0) end
        if UIS:IsKeyDown(Enum.KeyCode.LeftShift) then move -= Vector3.new(0, 1, 0) end
        pcall(function() hum.PlatformStand = true end)
        hrp.Velocity = Vector3.zero
        if move.Magnitude > 0 then
            local dest = hrp.CFrame.Position + move.Unit * speed * dt
            pcall(function() hrp.CFrame = CFrame.new(dest, dest + look) end)
        end
        State.status = "Fly"
    end,
    stop = function()
        local _, hum, hrp = getParts()
        if hum then pcall(function() hum.PlatformStand = false end) end
        if hrp then pcall(function() hrp.Velocity = Vector3.zero end) end
    end,
})

defineFeature({
    name = "Noclip", cfg = { "Movement", "Noclip" }, tick = 0,
    start = function()
        if State.noclipConnection then return end
        State.noclipConnection = RunService.Stepped:Connect(function()
            local char = LocalPlayer.Character
            if not char then return end
            for _, p in ipairs(char:GetDescendants()) do
                if p:IsA("BasePart") and p.CanCollide then p.CanCollide = false end
            end
        end)
    end,
    stop = function()
        if State.noclipConnection then
            State.noclipConnection:Disconnect()
            State.noclipConnection = nil
        end
        local char = LocalPlayer.Character
        if char then
            for _, p in ipairs(char:GetDescendants()) do
                if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" and p.Name ~= "Head" then
                    pcall(function() p.CanCollide = true end)
                end
            end
        end
    end,
})

defineFeature({
    name = "ServerHop", cfg = { "Utility", "ServerHop" }, tick = 1,
    start = function()
        task.spawn(function()
            task.wait(0.2)
            hopServer(tonumber(Config.Server.MinPlayers) or 1, Config.Server.Region or "")
            setFeature("ServerHop", false, true)
        end)
    end,
})

local ESP_COLORS = {
    Player = Color3.fromRGB(255, 92, 92), Fruit = Color3.fromRGB(165, 110, 255),
    Chest = Color3.fromRGB(255, 200, 70), NPC = Color3.fromRGB(90, 220, 140),
    Boss = Color3.fromRGB(255, 120, 50), Boat = Color3.fromRGB(90, 190, 255),
    Waypoint = Color3.fromRGB(255, 255, 255),
}

local function ensureEspGui()
    if State.espGui and State.espGui.Parent then return State.espGui end
    local sg = Instance.new("ScreenGui")
    sg.Name = "NoPalaEsp"
    sg.ResetOnSpawn = false
    sg.IgnoreGuiInset = true
    sg.DisplayOrder = 5
    local parent
    pcall(function() if gethui then parent = gethui() end end)
    if not parent then pcall(function()
        parent = game:GetService("CoreGui")
        sg.Parent = parent
    end) end
    if not parent or not sg.Parent then parent = LocalPlayer:WaitForChild("PlayerGui"); sg.Parent = parent end
    State.espGui = sg
    return sg
end

local function espClear()
    for _, rec in pairs(State.espPool) do
        pcall(function() rec.box:Destroy() end)
        if rec.line then pcall(function() rec.line:Destroy() end) end
        if rec.label then pcall(function() rec.label:Destroy() end) end
        if rec.hp then pcall(function() rec.hp:Destroy() end) end
    end
    State.espPool = {}
end

local function createEspRec(part, color)
    local esp = ensureEspGui()
    local box = Instance.new("Frame")
    box.BackgroundTransparency = 1
    box.BorderSizePixel = 0
    box.ZIndex = 2
    box.Parent = esp
    local stroke = Instance.new("UIStroke")
    stroke.Color = color
    stroke.Thickness = 1.4
    stroke.Transparency = 0.1
    stroke.Parent = box
    local label = Instance.new("TextLabel")
    label.BackgroundTransparency = 1
    label.Font = Enum.Font.Code
    label.TextSize = 11
    label.TextColor3 = Color3.fromRGB(245, 247, 252)
    label.TextStrokeTransparency = 0.3
    label.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
    label.TextXAlignment = Enum.TextXAlignment.Center
    label.ZIndex = 3
    label.Size = UDim2.new(0, 240, 0, 14)
    label.AnchorPoint = Vector2.new(0.5, 1)
    label.Parent = esp
    local hp = Instance.new("Frame")
    hp.BackgroundColor3 = Color3.fromRGB(60, 230, 130)
    hp.BorderSizePixel = 0
    hp.ZIndex = 3
    hp.Parent = esp
    local line = Instance.new("Frame")
    line.BackgroundColor3 = color
    line.BackgroundTransparency = 0.45
    line.BorderSizePixel = 0
    line.AnchorPoint = Vector2.new(0.5, 0.5)
    line.ZIndex = 1
    line.Parent = esp
    return { box = box, label = label, hp = hp, line = line, stroke = stroke, part = part, color = color, key = tostring(part) }
end

local function espCollect()
    local out = {}
    local vis = Config.Visuals
    local function push(part, label, color, hum, dist)
        if part and part:IsA("BasePart") then
            table.insert(out, { part = part, label = label, color = color, hum = hum, dist = dist })
        end
    end
    local me = getCharPos()
    local maxD = tonumber(vis.MaxDist) or 2000
    local function gather(container, kind)
        if not container then return end
        for _, m in ipairs(container:GetChildren()) do
            local part, hum
            if m:IsA("Model") then
                part = m:FindFirstChild("Handle") or m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart
                hum = m:FindFirstChildOfClass("Humanoid")
            elseif m:IsA("BasePart") then part = m end
            if part then
                local d = (part.Position - me).Magnitude
                if d <= maxD then push(part, m.Name, ESP_COLORS[kind], hum, d) end
            end
        end
    end
    if vis.Players then
        local pl = findFolder({ "Players" })
        local list = pl and pl:GetChildren() or {}
        if #list == 0 then
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= LocalPlayer and p.Character then list = list or {}; table.insert(list, p) end
            end
            for _, p in ipairs(list) do
                local hrp = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
                local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
                if hrp and hum then
                    local d = (hrp.Position - me).Magnitude
                    if d <= maxD then push(hrp, p.Name, ESP_COLORS.Player, hum, d) end
                end
            end
        else
            gather(pl, "Player")
        end
    end
    if vis.Fruits then gather(findFolder(GameData.FruitFolders), "Fruit") end
    if vis.Chests then gather(findFolder(GameData.ChestFolders), "Chest") end
    if vis.NPCs then gather(findFolder(GameData.EnemyFolders), "NPC") end
    if vis.Bosses then gather(findFolder(GameData.BossFolders), "Boss") end
    if vis.Boats then gather(findFolder(GameData.BoatFolders), "Boat") end
    for _, wp in ipairs(vis.Waypoints or {}) do
        local pos = wp.Pos
        if type(pos) == "table" and pos.X then
            table.insert(out, { part = nil, pos = Vector3.new(pos.X, pos.Y, pos.Z), label = "WP " .. tostring(wp.Name), color = ESP_COLORS.Waypoint, dist = (Vector3.new(pos.X, pos.Y, pos.Z) - me).Magnitude })
        end
    end
    return out
end

local ESPState = { last = 0 }
local function renderESP(now)
    local vis = Config.Visuals
    local cam = workspace.CurrentCamera
    if not cam then return end
    local vp = cam.ViewportSize
    local data = espCollect()
    local seen = {}
    local maxD = tonumber(vis.MaxDist) or 2000
    for _, item in ipairs(data) do
        local key = item.part and tostring(item.part) or (item.label .. tostring(item.pos))
        if not seen[key] then
            seen[key] = true
            local screen, on = Vector3.zero, false
            if item.part then screen, on = cam:WorldToViewportPoint(item.part.Position)
            else screen, on = cam:WorldToViewportPoint(item.pos) end
            if on and screen.Z > 0 and item.dist <= maxD then
                local rec = State.espPool[key]
                if not rec then
                    rec = createEspRec(item.part, item.color)
                    State.espPool[key] = rec
                end
                rec.key = key
                local scale = 1600 / math.max(screen.Z, 4)
                local w = math.clamp(scale * 0.55, 18, 150)
                local h = math.clamp(scale * 1.1, 30, 230)
                local x, y = screen.X - w * 0.5, screen.Y - h * 0.5
                local inView = screen.X > -w and screen.X < vp.X + w and screen.Y > -h and screen.Y < vp.Y + h
                rec.box.Visible = inView and vis.Boxes ~= false
                rec.box.Size = UDim2.fromOffset(w, h)
                rec.box.Position = UDim2.fromOffset(x, y)
                rec.stroke.Color = item.color
                rec.label.Visible = inView and vis.Names ~= false
                rec.label.Text = string.format("%s  [%dm]", item.label, math.floor(item.dist))
                rec.label.Position = UDim2.fromOffset(screen.X, y - 2)
                rec.hp.Visible = inView and vis.Health ~= false and item.hum ~= nil
                if item.hum and item.hum.MaxHealth > 0 then
                    local ratio = math.clamp(item.hum.Health / item.hum.MaxHealth, 0, 1)
                    rec.hp.Size = UDim2.fromOffset(3, math.max(1, (h - 2) * ratio))
                    rec.hp.Position = UDim2.fromOffset(x + w + 3, y + (h - 2) * (1 - ratio) + 1)
                    rec.hp.BackgroundColor3 = ratio > 0.5 and Color3.fromRGB(70, 225, 135) or ratio > 0.25 and Color3.fromRGB(250, 190, 70) or Color3.fromRGB(240, 70, 70)
                end
                rec.line.Visible = inView and vis.Tracers ~= false
                if rec.line.Visible then
                    local sx, sy = vp.X * 0.5, vp.Y
                    local ex, ey = screen.X, y + h
                    local dx, dy = ex - sx, ey - sy
                    local len = math.sqrt(dx * dx + dy * dy)
                    rec.line.Size = UDim2.fromOffset(len, 1)
                    rec.line.Position = UDim2.fromOffset((sx + ex) * 0.5, (sy + ey) * 0.5)
                    rec.line.Rotation = math.deg(math.atan2(dy, dx))
                    rec.line.BackgroundColor3 = item.color
                end
            end
        end
    end
    for key, rec in pairs(State.espPool) do
        if not seen[key] then
            pcall(function() rec.box:Destroy(); rec.label:Destroy(); rec.hp:Destroy(); rec.line:Destroy() end)
            State.espPool[key] = nil
        end
    end
end

defineFeature({
    name = "ESP", cfg = { "Visuals", "Enabled" }, tick = 0,
    start = function() ensureEspGui() end,
    update = function(now)
        if now - ESPState.last < 0.05 then return end
        ESPState.last = now
        renderESP(now)
    end,
    stop = function() espClear() end,
})

local UtilityState = { lastRejoin = 0, rejoinBusy = false, lastClaim = 0, lastChat = 0, lastTrade = 0, lastStats = 0 }

defineFeature({
    name = "AutoRejoin", cfg = { "Utility", "AutoRejoin" }, tick = 0.5,
    start = function() State.rejoinBackoff = 1 end,
    update = function(now)
        if UtilityState.rejoinBusy then return end
        local char = LocalPlayer.Character
        local bad = not char or not alive()
        if bad and State.lastDeath == 0 then State.lastDeath = now end
        if bad and now - State.lastDeath >= (tonumber(Config.Utility.AutoRejoinDelay) or 8) then
            UtilityState.rejoinBusy = true
            State.lastDeath = 0
            task.spawn(function()
                local delay = State.rejoinBackoff
                log("warn", string.format("AutoRejoin en %.1fs (backoff)", delay))
                task.wait(delay)
                local ok = pcall(function() Services.TeleportService:Teleport(GameData.PlaceId, LocalPlayer) end)
                if ok then
                    State.rejoinBackoff = 1
                    log("ok", "AutoRejoin enviado")
                else
                    State.rejoinBackoff = math.min(60, State.rejoinBackoff * 2)
                    log("error", "AutoRejoin falló; backoff " .. State.rejoinBackoff)
                end
                UtilityState.rejoinBusy = false
            end)
        end
    end,
})

defineFeature({
    name = "AntiAFK", cfg = { "Utility", "AntiAFK" }, default = true, tick = 99999,
})

defineFeature({
    name = "AutoClaim", cfg = { "Utility", "Claim" }, tick = 2,
    update = function(now)
        if now - UtilityState.lastClaim < 60 then return end
        UtilityState.lastClaim = now
        local ok, res = invokeComm(GameData.Remotes.ClaimDaily)
        if ok then
            State.status = "AutoClaim: recompensa diaria"
            log("ok", "AutoClaim: " .. tostring(res or "ok"))
        else
            local ok2 = invokeComm(GameData.Remotes.ClaimChest)
            if ok2 then log("info", "AutoClaim alternativo ejecutado") end
        end
    end,
})

defineFeature({
    name = "AutoChat", cfg = { "Utility", "AutoChat" }, tick = 1,
    start = function() UtilityState.lastChat = 0 end,
    update = function(now)
        if now - UtilityState.lastChat < (tonumber(Config.Utility.ChatInterval) or 15) then return end
        UtilityState.lastChat = now
        local text = tostring(Config.Utility.ChatText or "farm and trade")
        if text ~= "" then chatSend(text) end
    end,
})

defineFeature({
    name = "AutoTrade", cfg = { "Utility", "AutoTrade" }, tick = 0.5,
    update = function(now)
        local mode = Config.Utility.TradeMode or "Off"
        if mode == "Off" then return end
        if now - UtilityState.lastTrade < 0.7 then return end
        UtilityState.lastTrade = now
        local pg = LocalPlayer:FindFirstChild("PlayerGui")
        if not pg then return end
        local function visible(ch)
            local p = ch
            while p and p ~= game do
                if p:IsA("GuiObject") and not p.Visible then return false end
                if p:IsA("ScreenGui") and not p.Enabled then return false end
                p = p.Parent
            end
            return true
        end
        for _, d in ipairs(pg:GetDescendants()) do
            if (d:IsA("TextButton") or d:IsA("ImageButton")) and d.Active and visible(d) then
                local text = d:IsA("TextButton") and d.Text or d.Name
                if mode == "Accept" or mode == "Smart" then
                    if wordMatch(text, GameData.TradeAcceptWords) and not wordMatch(text, { "trade", "cancel", "decline" }) then
                        if not (string.find(string.lower(text), "trade", 1, true) and not string.find(string.lower(text), "accept", 1, true)) then
                            clickButton(d)
                            log("ok", "Trade aceptado: " .. tostring(text))
                            notify("AutoTrade", "Trade aceptado", Color3.fromRGB(60, 210, 140))
                            return
                        end
                    end
                end
                if mode == "Decline" or mode == "Smart" then
                    if wordMatch(text, GameData.TradeDeclineWords) then
                        clickButton(d)
                        log("info", "Trade rechazado: " .. tostring(text))
                        return
                    end
                end
            end
        end
    end,
})

local function applyWaypointsToEsp()
    local any = false
    local vis = Config.Visuals
    for _, k in ipairs({ "Players", "Fruits", "Chests", "NPCs", "Bosses", "Boats" }) do
        if vis[k] then any = true break end
    end
    if #(vis.Waypoints or {}) > 0 then any = true end
    if any ~= Features.ESP.on then setFeature("ESP", any, true) end
end

local UI = { sync = {}, tabs = {}, activeTab = "Farm", logFrame = nil, logFilter = "" }
local C = {
    bg = Color3.fromRGB(13, 15, 22), panel = Color3.fromRGB(17, 20, 29),
    card = Color3.fromRGB(25, 29, 41), card2 = Color3.fromRGB(34, 39, 54),
    stroke = Color3.fromRGB(58, 65, 88), text = Color3.fromRGB(244, 246, 252),
    sub = Color3.fromRGB(148, 157, 180), accent = Color3.fromRGB(234, 48, 54),
    coral = Color3.fromRGB(255, 110, 92), green = Color3.fromRGB(52, 205, 135),
    amber = Color3.fromRGB(245, 184, 76), blue = Color3.fromRGB(86, 165, 255),
    off = Color3.fromRGB(47, 52, 69), dim = Color3.fromRGB(26, 30, 43),
}
local function addCorner(obj, r)
    local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, r or 8); c.Parent = obj; return c
end
local function addStroke(obj, color, thick, transp)
    local s = Instance.new("UIStroke"); s.Color = color or C.stroke
    s.Thickness = thick or 1; s.Transparency = transp or 0.35; s.Parent = obj; return s
end
local function mk(className, props, parent)
    local o = Instance.new(className)
    for k, v in pairs(props or {}) do o[k] = v end
    if parent then o.Parent = parent end
    return o
end
local function label(parent, text, size, color, font)
    return mk("TextLabel", {
        BackgroundTransparency = 1, Text = text or "", TextSize = size or 11,
        TextColor3 = color or C.text, Font = font or Enum.Font.Gotham,
        TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
    }, parent)
end
local function findGuiParent(sg)
    local p
    pcall(function() if gethui then p = gethui() end end)
    if p then
        local ok = pcall(function() sg.Parent = p end)
        if ok and sg.Parent then return p end
        p = nil
    end
    pcall(function()
        local cg = game:GetService("CoreGui")
        sg.Parent = cg
        if sg.Parent then p = cg end
    end)
    if not p then
        p = LocalPlayer:WaitForChild("PlayerGui")
        sg.Parent = p
    end
    return p
end

local screen = mk("ScreenGui", {
    Name = "NoPalaSeniorUI", ResetOnSpawn = false, IgnoreGuiInset = true,
    DisplayOrder = 50, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, nil)
pcall(function() if syn and syn.protect_gui then syn.protect_gui(screen) end end)
findGuiParent(screen)
State.gui = screen

local toastGui = mk("ScreenGui", {
    Name = "NoPalaSeniorToasts", ResetOnSpawn = false, IgnoreGuiInset = true,
    DisplayOrder = 70, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, nil)
local toastParentOk = pcall(function()
    if gethui then toastGui.Parent = gethui() end
end)
if not toastParentOk or not toastGui.Parent then
    pcall(function() toastGui.Parent = game:GetService("CoreGui") end)
end
if not toastGui.Parent then toastGui.Parent = screen end
State.toastGui = toastGui

local win = mk("Frame", {
    Name = "Window", Size = UDim2.fromOffset(520, 420), Position = UDim2.new(0.5, -260, 0.5, -210),
    BackgroundColor3 = C.panel, BorderSizePixel = 0, ClipsDescendants = true, Active = true,
}, screen)
addCorner(win, 16)
local winStroke = addStroke(win, C.stroke, 1.2, 0.25)
local winGrad = mk("UIGradient", {
    Rotation = 90,
    Color = ColorSequence.new(Color3.fromRGB(20, 24, 35), Color3.fromRGB(11, 13, 20)),
}, win)

local header = mk("Frame", {
    Name = "Header", Size = UDim2.new(1, 0, 0, 44), BackgroundColor3 = Color3.fromRGB(20, 24, 35),
    BorderSizePixel = 0, Active = true,
}, win)
local headerLine = mk("Frame", { Size = UDim2.new(1, 0, 0, 1), Position = UDim2.new(0, 0, 0, 44),
    BackgroundColor3 = C.stroke, BackgroundTransparency = 0.3, BorderSizePixel = 0 }, win)
local logoTile = mk("Frame", { Size = UDim2.fromOffset(30, 30), Position = UDim2.fromOffset(12, 7),
    BackgroundColor3 = Color3.fromRGB(250, 250, 252), BorderSizePixel = 0 }, header)
addCorner(logoTile, 9)
local logoSlash = mk("Frame", { Size = UDim2.fromOffset(24, 4), AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5), Rotation = 45, BackgroundColor3 = C.accent,
    BorderSizePixel = 0 }, logoTile)
addCorner(logoSlash, 2)
local logoRing = mk("Frame", { Size = UDim2.fromScale(0.78, 0.78), AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, BorderSizePixel = 0 }, logoTile)
addCorner(logoRing, 100)
addStroke(logoRing, C.accent, 2.5, 0)
local titleL = label(header, "NO PALA · SENIOR SUITE", 14, C.text, Enum.Font.GothamBlack)
titleL.Size = UDim2.fromOffset(190, 20); titleL.Position = UDim2.fromOffset(50, 5)
local verL = label(header, "v2.0  ·  Blox Fruits", 10, C.sub, Enum.Font.GothamBold)
verL.Size = UDim2.fromOffset(150, 14); verL.Position = UDim2.fromOffset(51, 23)

local statePill = mk("Frame", { Size = UDim2.fromOffset(104, 22), Position = UDim2.fromOffset(212, 11),
    BackgroundColor3 = C.dim, BorderSizePixel = 0 }, header)
addCorner(statePill, 11)
local stateDot = mk("Frame", { Size = UDim2.fromOffset(6, 6), Position = UDim2.new(0, 9, 0.5, -3),
    BackgroundColor3 = C.sub, BorderSizePixel = 0 }, statePill)
addCorner(stateDot, 100)
local stateL = label(statePill, "Idle", 10, C.sub, Enum.Font.GothamBold)
stateL.Size = UDim2.new(1, -22, 1, 0); stateL.Position = UDim2.fromOffset(19, 0)
stateL.TextTruncate = Enum.TextTruncate.AtEnd

local fpsL = label(header, "FPS 0", 10, C.sub, Enum.Font.Code)
fpsL.Size = UDim2.fromOffset(52, 20); fpsL.Position = UDim2.new(1, -182, 0, 12); fpsL.TextXAlignment = Enum.TextXAlignment.Right
local pingL = label(header, "PING 0", 10, C.sub, Enum.Font.Code)
pingL.Size = UDim2.fromOffset(56, 20); pingL.Position = UDim2.new(1, -126, 0, 12); pingL.TextXAlignment = Enum.TextXAlignment.Right

local minBtn = mk("TextButton", {
    Name = "CloseMenu", Size = UDim2.fromOffset(26, 26), Position = UDim2.new(1, -34, 0, 9),
    BackgroundColor3 = C.accent, BorderSizePixel = 0, AutoButtonColor = false,
    Text = "X", TextColor3 = Color3.fromRGB(255, 255, 255), Font = Enum.Font.GothamBlack, TextSize = 13,
}, header)
addCorner(minBtn, 8)

local tabBar = mk("Frame", { Size = UDim2.new(1, -20, 0, 32), Position = UDim2.fromOffset(10, 49),
    BackgroundTransparency = 1 }, win)
local tabLayout = mk("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal,
    Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center }, tabBar)
local tabNames = { "Farm", "Combat", "Movement", "Visuals", "Utility", "Config" }
for i, name in ipairs(tabNames) do
    local tb = mk("TextButton", {
        Name = "Tab_" .. name, Size = UDim2.fromOffset(80, 28), LayoutOrder = i,
        BackgroundColor3 = C.card, BorderSizePixel = 0, AutoButtonColor = false,
        Text = name, TextColor3 = C.sub, Font = Enum.Font.GothamBold, TextSize = 11,
    }, tabBar)
    addCorner(tb, 7)
    UI.tabs[name] = { btn = tb, frame = nil }
end

local content = mk("Frame", { Size = UDim2.new(1, 0, 0, 264), Position = UDim2.fromOffset(0, 85),
    BackgroundTransparency = 1, ClipsDescendants = true }, win)
for _, name in ipairs(tabNames) do
    local sf = mk("ScrollingFrame", {
        Name = "TabFrame_" .. name, Size = UDim2.fromScale(1, 1), Position = UDim2.fromOffset(2, 0),
        BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.new(0, 0, 0, 0),
        ScrollBarThickness = 4, ScrollBarImageColor3 = C.stroke, ScrollBarImageTransparency = 0.25,
        AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y,
        Visible = (name == "Farm"), ClipsDescendants = true,
    }, content)
    local lay = mk("UIListLayout", { FillDirection = Enum.FillDirection.Vertical,
        Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, sf)
    local pad = mk("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 12),
        PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 10) }, sf)
    UI.tabs[name].frame = sf
end
local function selectTab(name)
    UI.activeTab = name
    for n, t in pairs(UI.tabs) do
        t.frame.Visible = (n == name)
        t.btn.BackgroundColor3 = n == name and C.accent or C.card
        t.btn.TextColor3 = n == name and Color3.fromRGB(255, 255, 255) or C.sub
    end
end
for name, t in pairs(UI.tabs) do
    local tabName = name
    t.btn.Activated:Connect(function() selectTab(tabName) end)
end
selectTab("Farm")

local logPanel = mk("Frame", { Name = "LogPanel", Size = UDim2.new(1, -20, 0, 68), Position = UDim2.fromOffset(10, 348),
    BackgroundColor3 = Color3.fromRGB(12, 14, 21), BorderSizePixel = 0 }, win)
addCorner(logPanel, 10)
addStroke(logPanel, C.stroke, 1, 0.45)
local logTitle = label(logPanel, "LOG", 9, C.sub, Enum.Font.GothamBold)
logTitle.Size = UDim2.fromOffset(40, 14); logTitle.Position = UDim2.fromOffset(8, 4)
local logScroll = mk("ScrollingFrame", {
    Name = "LogScroll", Size = UDim2.new(1, -115, 1, -16), Position = UDim2.fromOffset(7, 16),
    BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.new(0, 0, 0, 0),
    ScrollBarThickness = 3, ScrollBarImageColor3 = C.stroke, AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, logPanel)
local logLayout = mk("UIListLayout", { FillDirection = Enum.FillDirection.Vertical, SortOrder = Enum.SortOrder.LayoutOrder }, logScroll)
local logFilter = mk("TextBox", {
    Size = UDim2.fromOffset(98, 22), Position = UDim2.new(1, -104, 0, 5),
    BackgroundColor3 = C.card, BorderSizePixel = 0, Text = State.logFilter or "",
    PlaceholderText = "filtrar log...", PlaceholderColor3 = C.sub, TextColor3 = C.text,
    Font = Enum.Font.Gotham, TextSize = 10, ClearTextOnFocus = false,
}, logPanel)
addCorner(logFilter, 6)
addStroke(logFilter, C.stroke, 1, 0.45)
LogFrame = logScroll
UI.logFrame = logScroll

local function rebuildLog()
    for _, c in ipairs(logScroll:GetChildren()) do
        if c:IsA("TextLabel") then c:Destroy() end
    end
    local idx = 0
    local needle = string.lower(State.logFilter or "")
    for _, e in ipairs(State.logEntries) do
        if needle == "" or string.find(string.lower(e.text), needle, 1, true) then
            idx += 1
            local lb = mk("TextLabel", {
                Size = UDim2.new(1, -4, 0, 16), LayoutOrder = idx, BackgroundTransparency = 1,
                Text = e.text, Font = Enum.Font.Code, TextSize = 10,
                TextXAlignment = Enum.TextXAlignment.Left, TextColor3 =
                    e.level == "error" and Color3.fromRGB(255, 95, 95)
                    or e.level == "ok" and Color3.fromRGB(72, 220, 150)
                    or e.level == "warn" and Color3.fromRGB(250, 190, 80)
                    or Color3.fromRGB(170, 178, 198),
            }, logScroll)
            lb.RichText = false
        end
    end
    logScroll.CanvasSize = UDim2.new(0, 0, 0, idx * 16 + 4)
    task.defer(function() pcall(function() logScroll.CanvasPosition = Vector2.new(0, math.huge) end) end)
end
logFilter:GetPropertyChangedSignal("Text"):Connect(function()
    State.logFilter = logFilter.Text or ""
    Config.UI.LogFilter = State.logFilter
    rebuildLog()
end)

local floatBtn = mk("TextButton", {
    Name = "MenuFloat", Size = UDim2.fromOffset(110, 38), Position = UDim2.new(0, 16, 0, 16),
    BackgroundColor3 = C.accent, BorderSizePixel = 0, AutoButtonColor = false, Visible = false,
    Text = "ABRIR MENÚ", TextColor3 = Color3.fromRGB(255, 255, 255), Font = Enum.Font.GothamBlack, TextSize = 12,
}, screen)
addCorner(floatBtn, 12)
addStroke(floatBtn, C.accent, 1.6, 0.1)

local hud = mk("Frame", {
    Name = "HUD", Size = UDim2.fromOffset(236, 54), Position = UDim2.new(0, 12, 1, -66),
    BackgroundColor3 = Color3.fromRGB(14, 17, 25), BackgroundTransparency = 0.06,
    BorderSizePixel = 0, Visible = true,
}, screen)
addCorner(hud, 10)
addStroke(hud, C.stroke, 1, 0.3)
local hudTitle = label(hud, "NO PALA · HUD", 10, C.coral, Enum.Font.GothamBold)
hudTitle.Size = UDim2.new(1, -16, 0, 15); hudTitle.Position = UDim2.fromOffset(8, 4)
local hudBody = label(hud, "Idle", 10, C.sub, Enum.Font.Code)
hudBody.Size = UDim2.new(1, -16, 0, 14); hudBody.Position = UDim2.fromOffset(8, 19)
local hudBody2 = label(hud, "", 10, C.sub, Enum.Font.Code)
hudBody2.Size = UDim2.new(1, -16, 0, 14); hudBody2.Position = UDim2.fromOffset(8, 33)

local function updateWindowVisibility()
    local visible = Config.UI.Visible ~= false
    win.Visible = visible
    floatBtn.Visible = not visible
end
minBtn.Activated:Connect(function()
    Config.UI.Visible = false
    updateWindowVisibility()
end)
floatBtn.Activated:Connect(function()
    Config.UI.Visible = true
    updateWindowVisibility()
end)

local saveTimer
local function queueSave()
    if saveTimer then return end
    saveTimer = task.delay(1.5, function()
        saveTimer = nil
        saveProfile(State.profileName)
    end)
end
local function saveWindowLayout()
    Config.UI.Pos = { X = win.Position.X.Offset, Y = win.Position.Y.Offset }
    Config.UI.Size = { W = win.Size.X.Offset, H = win.Size.Y.Offset }
    queueSave()
end

local dragActive, dragStart, dragOrigin = false, nil, nil
header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragActive = true
        dragStart = input.Position
        dragOrigin = win.Position
    end
end)
UIS.InputChanged:Connect(function(input)
    if not dragActive then return end
    if input.UserInputType ~= Enum.UserInputType.MouseMovement and input.UserInputType ~= Enum.UserInputType.Touch then return end
    local d = input.Position - dragStart
    local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
    local w, h = win.Size.X.Offset, win.Size.Y.Offset
    local x = math.clamp(dragOrigin.X.Offset + d.X, -w + 80, vp.X - 80)
    local y = math.clamp(dragOrigin.Y.Offset + d.Y, 0, vp.Y - 44)
    win.Position = UDim2.fromOffset(x, y)
end)
UIS.InputEnded:Connect(function(input)
    if dragActive and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
        dragActive = false
        saveWindowLayout()
    end
end)

local resizeActive, resizeStart, resizeOrigin = false, nil, nil
local resizeGrip = mk("Frame", {
    Size = UDim2.fromOffset(16, 16), Position = UDim2.new(1, -16, 1, -16),
    BackgroundColor3 = C.stroke, BackgroundTransparency = 0.45, BorderSizePixel = 0, Active = true,
}, win)
resizeGrip.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        resizeActive = true
        resizeStart = input.Position
        resizeOrigin = win.Size
    end
end)
UIS.InputChanged:Connect(function(input)
    if not resizeActive then return end
    if input.UserInputType ~= Enum.UserInputType.MouseMovement and input.UserInputType ~= Enum.UserInputType.Touch then return end
    local d = input.Position - resizeStart
    local w = math.clamp(resizeOrigin.X.Offset + d.X, 420, 860)
    local h = math.clamp(resizeOrigin.Y.Offset + d.Y, 340, 680)
    win.Size = UDim2.fromOffset(w, h)
    logPanel.Position = UDim2.fromOffset(10, h - 72)
    content.Size = UDim2.new(1, 0, 0, h - 156)
end)
UIS.InputEnded:Connect(function(input)
    if resizeActive and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
        resizeActive = false
        saveWindowLayout()
    end
end)

if isTable(Config.UI.Pos) and type(Config.UI.Pos.X) == "number" then
    win.Position = UDim2.fromOffset(Config.UI.Pos.X, Config.UI.Pos.Y)
end
if isTable(Config.UI.Size) and type(Config.UI.Size.W) == "number" then
    local w = math.clamp(Config.UI.Size.W, 420, 860)
    local h = math.clamp(Config.UI.Size.H, 340, 680)
    win.Size = UDim2.fromOffset(w, h)
    logPanel.Position = UDim2.fromOffset(10, h - 72)
    content.Size = UDim2.new(1, 0, 0, h - 156)
end
updateWindowVisibility()

local rowOrder = {}
local function nextOrders(frame)
    rowOrder[frame] = (rowOrder[frame] or 0) + 1
    return rowOrder[frame]
end
local function addSection(frame, title)
    return mk("TextLabel", {
        Size = UDim2.new(1, -4, 0, 22), LayoutOrder = nextOrders(frame), BackgroundTransparency = 1,
        Text = string.upper(title), Font = Enum.Font.GothamBold, TextSize = 10,
        TextColor3 = C.coral, TextXAlignment = Enum.TextXAlignment.Left,
    }, frame)
end
local function addRow(frame, height)
    return mk("Frame", {
        Size = UDim2.new(1, -4, 0, height), LayoutOrder = nextOrders(frame),
        BackgroundColor3 = C.card, BorderSizePixel = 0,
    }, frame)
end
local function addCornerStroke(row, radius)
    addCorner(row, radius or 9); return addStroke(row, C.stroke, 1, 0.5)
end

local function addClickRow(frame, height)
    local row = mk("TextButton", {
        Size = UDim2.new(1, -4, 0, height), LayoutOrder = nextOrders(frame),
        BackgroundColor3 = C.card, BorderSizePixel = 0, AutoButtonColor = false, Text = "",
    }, frame)
    addCorner(row, 9)
    addStroke(row, C.stroke, 1, 0.5)
    return row
end

local function toggleSync(row, track, knob, getter)
    local current = nil
    local function apply(on, animate)
        on = on and true or false
        if on == current then return end
        local first = current == nil
        current = on
        local targetColor = on and C.green or C.off
        local targetPos = on and UDim2.new(1, -22, 0, 3) or UDim2.fromOffset(3, 3)
        track.BackgroundColor3 = targetColor
        if animate and not first then
            TweenService:Create(knob, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = targetPos }):Play()
        else
            knob.Position = targetPos
        end
        knob.BackgroundColor3 = on and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(182, 190, 210)
        row.BackgroundColor3 = on and Color3.fromRGB(22, 31, 40) or C.card
    end
    return function()
        apply(getter())
    end, apply
end

local function makeToggle(frame, title, subtitle, getter, setter, bindKey)
    local row = addClickRow(frame, 44)
    local tl = label(row, title, 12, C.text, Enum.Font.GothamBold)
    tl.Size = UDim2.new(1, -(bindKey and 126 or 76), 0, 17); tl.Position = UDim2.fromOffset(12, 5)
    local sl = label(row, subtitle or "", 10, C.sub, Enum.Font.Gotham)
    sl.Size = UDim2.new(1, -(bindKey and 126 or 76), 0, 14); sl.Position = UDim2.fromOffset(12, 23)
    local syncFn
    if bindKey then
        local chip = mk("TextButton", {
            Size = UDim2.fromOffset(42, 20), Position = UDim2.new(1, -98, 0.5, -10),
            BackgroundColor3 = C.card2, BorderSizePixel = 0, AutoButtonColor = false,
            Text = Config.Keybinds[bindKey] or "—", TextColor3 = C.sub, Font = Enum.Font.Code, TextSize = 10,
        }, row)
        addCorner(chip, 5); addStroke(chip, C.stroke, 1, 0.4)
        chip.Activated:Connect(function()
            State.capture = { key = bindKey, chip = chip }
            State.status = "Presiona una tecla para " .. bindKey
        end)
        table.insert(UI.sync, function()
            chip.Text = Config.Keybinds[bindKey] or "—"
            chip.TextColor3 = State.capture and State.capture.key == bindKey and C.blue or C.sub
        end)
    end
    local track = mk("Frame", {
        Size = UDim2.fromOffset(40, 22), Position = UDim2.new(1, -50, 0.5, -11),
        BackgroundColor3 = C.off, BorderSizePixel = 0,
    }, row)
    addCorner(track, 11)
    local knob = mk("Frame", {
        Size = UDim2.fromOffset(16, 16), Position = UDim2.fromOffset(3, 3),
        BackgroundColor3 = Color3.fromRGB(182, 190, 210), BorderSizePixel = 0,
    }, track)
    addCorner(knob, 8)
    local refresh, apply = toggleSync(row, track, knob, getter)
    refresh()
    row.Activated:Connect(function()
        setter(not getter())
        refresh()
        SyncUI()
    end)
    table.insert(UI.sync, refresh)
    return row
end

local function makeSlider(frame, title, minV, maxV, step, getter, setter, fmt)
    local row = addRow(frame, 46)
    addCorner(row, 9); addStroke(row, C.stroke, 1, 0.5)
    local tl = label(row, title, 11, C.text, Enum.Font.GothamBold)
    tl.Size = UDim2.new(1, -95, 0, 16); tl.Position = UDim2.fromOffset(12, 5)
    local vl = label(row, "", 11, C.coral, Enum.Font.Code)
    vl.Size = UDim2.fromOffset(80, 16); vl.Position = UDim2.new(1, -90, 0, 5)
    vl.TextXAlignment = Enum.TextXAlignment.Right
    local track = mk("Frame", {
        Size = UDim2.new(1, -24, 0, 6), Position = UDim2.fromOffset(12, 30),
        BackgroundColor3 = C.off, BorderSizePixel = 0, Active = true,
    }, row)
    addCorner(track, 3)
    local fill = mk("Frame", {
        Size = UDim2.new(0.5, 0, 1, 0), BackgroundColor3 = C.accent, BorderSizePixel = 0,
    }, track)
    addCorner(fill, 3)
    local knob = mk("Frame", {
        Size = UDim2.fromOffset(12, 12), AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0.5, 0), BackgroundColor3 = Color3.fromRGB(255, 255, 255),
        BorderSizePixel = 0, ZIndex = 3,
    }, track)
    addCorner(knob, 6)
    local dragging = false
    local lastPainted = nil
    local function paint(v)
        v = tonumber(v) or minV
        if v == lastPainted then return end
        lastPainted = v
        local ratio = math.clamp((v - minV) / (maxV - minV), 0, 1)
        fill.Size = UDim2.new(ratio, 0, 1, 0)
        knob.Position = UDim2.new(ratio, 0, 0.5, 0)
        vl.Text = fmt and fmt(v) or tostring(v)
    end
    local function setFromX(x)
        local ap, asz = track.AbsolutePosition, track.AbsoluteSize
        local ratio = math.clamp((x - ap.X) / math.max(asz.X, 1), 0, 1)
        local raw = minV + ratio * (maxV - minV)
        if step and step > 0 then
            raw = math.floor((raw - minV) / step + 0.5) * step + minV
        end
        raw = math.clamp(raw, minV, maxV)
        if step and step < 1 then raw = math.floor(raw * 100 + 0.5) / 100 end
        setter(raw)
        paint(raw)
    end
    track.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            setFromX(input.Position.X)
        end
    end)
    UIS.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            setFromX(input.Position.X)
        end
    end)
    UIS.InputEnded:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
            dragging = false
            SyncUI()
        end
    end)
    table.insert(UI.sync, function() paint(getter()) end)
    paint(getter())
    return row
end

local function makeDropdown(frame, title, options, getter, setter)
    local row = addRow(frame, 36)
    addCorner(row, 9); local rowStroke = addStroke(row, C.stroke, 1, 0.5)
    local btn = mk("TextButton", {
        Size = UDim2.new(1, 0, 0, 36), BackgroundTransparency = 1, BorderSizePixel = 0,
        AutoButtonColor = false, Text = "",
    }, row)
    local tl = label(btn, title, 11, C.sub, Enum.Font.Gotham)
    tl.Size = UDim2.fromOffset(150, 36); tl.Position = UDim2.fromOffset(12, 0)
    local vl = label(btn, "—", 11, C.text, Enum.Font.GothamBold)
    vl.Size = UDim2.fromOffset(240, 36); vl.Position = UDim2.new(1, -282, 0, 0)
    vl.TextXAlignment = Enum.TextXAlignment.Right
    local arrow = label(btn, "v", 11, C.coral, Enum.Font.GothamBold)
    arrow.Size = UDim2.fromOffset(16, 36); arrow.Position = UDim2.new(1, -24, 0, 0)
    arrow.TextXAlignment = Enum.TextXAlignment.Right
    local open = false
    local optionH = 26
    local optsFrame = mk("ScrollingFrame", {
        Size = UDim2.new(1, -16, 0, 0), Position = UDim2.fromOffset(8, 38),
        BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.new(0, 0, 0, #options * optionH + 4),
        ScrollBarThickness = 3, ScrollBarImageColor3 = C.stroke, Visible = false,
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
    }, row)
    local optsLayout = mk("UIListLayout", { FillDirection = Enum.FillDirection.Vertical,
        Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }, optsFrame)
    local function refresh()
        local t = tostring(getter())
        if vl.Text ~= t then vl.Text = t end
    end
    local function setOpen(state)
        open = state
        local shownH = math.min(#options * (optionH + 2), 134)
        optsFrame.Visible = open
        optsFrame.Size = UDim2.new(1, -16, 0, open and shownH or 0)
        row.Size = UDim2.new(1, -4, 0, 36 + (open and (shownH + 8) or 0))
        arrow.Text = open and "^" or "v"
        rowStroke.Transparency = open and 0.1 or 0.5
    end
    for i, opt in ipairs(options) do
        local ob = mk("TextButton", {
            Size = UDim2.new(1, -4, 0, optionH), LayoutOrder = i, BackgroundColor3 = C.card2,
            BorderSizePixel = 0, AutoButtonColor = false, Text = tostring(opt),
            TextColor3 = C.text, Font = Enum.Font.Gotham, TextSize = 11,
        }, optsFrame)
        addCorner(ob, 5)
        ob.Activated:Connect(function()
            setter(opt)
            refresh()
            setOpen(false)
            SyncUI()
        end)
    end
    btn.Activated:Connect(function()
        setOpen(not open)
    end)
    table.insert(UI.sync, refresh)
    refresh()
    return row
end

local function makeButton(frame, text, callback, accentColor)
    local btn = mk("TextButton", {
        Size = UDim2.new(1, -4, 0, 32), LayoutOrder = nextOrders(frame),
        BackgroundColor3 = accentColor or C.card2, BorderSizePixel = 0, AutoButtonColor = false,
        Text = text, TextColor3 = C.text, Font = Enum.Font.GothamBold, TextSize = 11,
    }, frame)
    addCorner(btn, 8); addStroke(btn, accentColor and Color3.fromRGB(255, 255, 255) or C.stroke, 1, accentColor and 0.75 or 0.35)
    btn.Activated:Connect(function() callback() SyncUI() end)
    return btn
end

local function makeTextBox(frame, title, placeholder, getter, setter)
    local row = addRow(frame, 38)
    addCorner(row, 9); addStroke(row, C.stroke, 1, 0.5)
    local tl = label(row, title, 11, C.sub, Enum.Font.Gotham)
    tl.Size = UDim2.fromOffset(150, 38); tl.Position = UDim2.fromOffset(12, 0)
    local box = mk("TextBox", {
        Size = UDim2.new(0, 240, 0, 24), Position = UDim2.new(1, -250, 0.5, -12),
        BackgroundColor3 = C.card2, BorderSizePixel = 0, Text = tostring(getter() or ""),
        PlaceholderText = placeholder or "", PlaceholderColor3 = C.sub, TextColor3 = C.text,
        Font = Enum.Font.Code, TextSize = 11, ClearTextOnFocus = false,
    }, row)
    addCorner(box, 6); addStroke(box, C.stroke, 1, 0.4)
    box.FocusLost:Connect(function()
        setter(box.Text or "")
        SyncUI()
    end)
    table.insert(UI.sync, function()
        if not box:IsFocused() then
            local want = tostring(getter() or "")
            if box.Text ~= want then box.Text = want end
        end
    end)
    return row
end

local function makeActionRow(frame, title, buttonText, callback)
    local row = addRow(frame, 38)
    addCorner(row, 9); addStroke(row, C.stroke, 1, 0.5)
    local tl = label(row, title, 11, C.text, Enum.Font.GothamBold)
    tl.Size = UDim2.new(1, -160, 0, 38); tl.Position = UDim2.fromOffset(12, 0)
    local btn = mk("TextButton", {
        Size = UDim2.fromOffset(130, 24), Position = UDim2.new(1, -138, 0.5, -12),
        BackgroundColor3 = C.accent, BorderSizePixel = 0, AutoButtonColor = false,
        Text = buttonText, TextColor3 = C.text, Font = Enum.Font.GothamBold, TextSize = 10,
    }, row)
    addCorner(btn, 6)
    btn.Activated:Connect(function() callback() SyncUI() end)
    return row
end

local function makeKeybindChip(parent, key, xOffset)
    local chip = mk("TextButton", {
        Size = UDim2.fromOffset(48, 24), Position = UDim2.new(1, xOffset or -60, 0.5, -12),
        BackgroundColor3 = C.card2, BorderSizePixel = 0, AutoButtonColor = false,
        Text = Config.Keybinds[key] or "—", TextColor3 = C.text, Font = Enum.Font.Code, TextSize = 11,
    }, parent)
    addCorner(chip, 6); addStroke(chip, C.stroke, 1, 0.4)
    chip.Activated:Connect(function()
        State.capture = { key = key, chip = chip }
        State.status = "Presiona tecla para " .. key
    end)
    return chip
end

local function makeKeybindRow(frame, title, key)
    local row = addRow(frame, 38)
    addCorner(row, 9); addStroke(row, C.stroke, 1, 0.5)
    local tl = label(row, title, 11, C.text, Enum.Font.GothamBold)
    tl.Size = UDim2.new(1, -110, 0, 38); tl.Position = UDim2.fromOffset(12, 0)
    local chip = makeKeybindChip(row, key)
    table.insert(UI.sync, function()
        chip.Text = Config.Keybinds[key] or "—"
        chip.TextColor3 = State.capture and State.capture.key == key and C.blue or C.text
    end)
    return row, chip
end

local farmTab = UI.tabs.Farm.frame
addSection(farmTab, "Auto Farm · misiones")
makeToggle(farmTab, "Auto Farm", "mata NPCs arriba de ellos y completa misiones",
    function() return Features.AutoFarm.on end,
    function(v) setFeature("AutoFarm", v) end, nil)
makeToggle(farmTab, "Auto Quest", "acepta y entrega misiones con el quest giver",
    function() return Features.AutoQuest.on end,
    function(v) setFeature("AutoQuest", v) end, nil)
makeDropdown(farmTab, "Isla", (function()
    local list = { "Auto" }
    local names = {}
    for name in pairs(GameData.IslandCenters) do table.insert(names, name) end
    table.sort(names)
    for _, n in ipairs(names) do table.insert(list, n) end
    return list
end)(), function() return Config.Farm.Island end, function(v)
    Config.Farm.Island = v
    log("info", "Isla objetivo: " .. tostring(v))
end)
makeDropdown(farmTab, "Modo", { "Money", "Mastery", "Level", "Bounty" },
    function() return Config.Farm.Mode end, function(v)
        Config.Farm.Mode = v
        log("info", "Farm mode: " .. tostring(v))
    end)
makeDropdown(farmTab, "Ruta", { "Nearest", "LowestHP" },
    function() return Config.Farm.Route end, function(v)
        Config.Farm.Route = v
        log("info", "Ruta de farm: " .. tostring(v))
    end)
makeSlider(farmTab, "Altura sobre el NPC", 4, 40, 1,
    function() return Config.Farm.Height end, function(v) Config.Farm.Height = v end,
    function(v) return string.format("%d studs", v) end)
makeSlider(farmTab, "Rango de farm", 100, 2000, 50,
    function() return Config.Farm.Range end, function(v) Config.Farm.Range = v end,
    function(v) return string.format("%d studs", v) end)
makeToggle(farmTab, "Inf Range", "ignora rango y zona, engancha todo el mapa",
    function() return Config.Farm.INF_RANGE end, function(v)
        Config.Farm.INF_RANGE = v
        State.targetKey = nil
    end, nil)
makeSlider(farmTab, "Delay de ataque", 0.04, 0.5, 0.02,
    function() return Config.Farm.Delay end, function(v) Config.Farm.Delay = v end,
    function(v) return string.format("%.2fs", v) end)
makeSlider(farmTab, "Intervalo de misión", 3, 15, 1,
    function() return Config.Farm.QuestInterval end, function(v) Config.Farm.QuestInterval = v end,
    function(v) return string.format("%ds", v) end)

addSection(farmTab, "Extras de farm")
makeToggle(farmTab, "Auto Fruit Farm", "guarda o come frutas por rareza",
    function() return Features.AutoFruitFarm.on end,
    function(v) setFeature("AutoFruitFarm", v) end, nil)
makeDropdown(farmTab, "Acción de fruta", { "Store", "Eat" },
    function() return Config.Farm.FruitAction end, function(v) Config.Farm.FruitAction = v end)
makeSlider(farmTab, "Rareza mínima", 1, 6, 1,
    function() return Config.Farm.FruitRarity end, function(v) Config.Farm.FruitRarity = v end,
    function(v) return string.format("rareza %d+", v) end)
makeToggle(farmTab, "Auto Raid", "invoca raids y revisa chips en mochila",
    function() return Features.AutoRaid.on end,
    function(v) setFeature("AutoRaid", v) end, nil)
makeToggle(farmTab, "Solo con party", "Auto Raid espera hasta que haya 2+ jugadores",
    function() return Config.Farm.PartyOnly end, function(v) Config.Farm.PartyOnly = v end, nil)
makeToggle(farmTab, "Auto Materials", "tala troncos y minerales del mapa",
    function() return Features.AutoMaterials.on end,
    function(v) setFeature("AutoMaterials", v) end, nil)
makeToggle(farmTab, "Auto Bounty", "caza jugadores con bounty",
    function() return Features.AutoBounty.on end,
    function(v) setFeature("AutoBounty", v) end, nil)

local combatTab = UI.tabs.Combat.frame
addSection(combatTab, "Aimbot")
makeToggle(combatTab, "Aimbot", "fija la cámara y ataca con FOV y smoothing",
    function() return Features.Aimbot.on end,
    function(v) setFeature("Aimbot", v) end, "Aimbot")
makeSlider(combatTab, "FOV", 20, 300, 5,
    function() return Config.Combat.AimbotFOV end, function(v) Config.Combat.AimbotFOV = v end,
    function(v) return string.format("%d px", v) end)
makeSlider(combatTab, "Smoothing", 0.03, 1, 0.01,
    function() return Config.Combat.AimbotSmooth end, function(v) Config.Combat.AimbotSmooth = v end,
    function(v) return string.format("%.2f", v) end)
makeSlider(combatTab, "Predicción", 0, 0.4, 0.01,
    function() return Config.Combat.Prediction end, function(v) Config.Combat.Prediction = v end,
    function(v) return string.format("%.2fs", v) end)
makeDropdown(combatTab, "Prioridad de objetivo", { "Nearest", "LowestHP", "PlayersOnly" },
    function() return Config.Combat.Priority end, function(v) Config.Combat.Priority = v end)

addSection(combatTab, "Aura · defensa · skills")
makeToggle(combatTab, "Kill Aura", "ataca objetivos dentro del rango",
    function() return Features.KillAura.on end,
    function(v) setFeature("KillAura", v) end, "KillAura")
makeSlider(combatTab, "Kill Aura range", 5, 100, 1,
    function() return Config.Combat.KillAuraRange end, function(v) Config.Combat.KillAuraRange = v end,
    function(v) return string.format("%d studs", v) end)
makeToggle(combatTab, "Auto Dodge", "esquiva hacia atrás cuando se acercan",
    function() return Features.AutoDodge.on end,
    function(v) setFeature("AutoDodge", v) end, nil)
makeToggle(combatTab, "Auto Parry", "parry automático contra amenazas cercanas",
    function() return Features.AutoParry.on end,
    function(v) setFeature("AutoParry", v) end, nil)
makeToggle(combatTab, "Auto Skill", "rota Z X C V F según distancia y cooldown",
    function() return Features.AutoSkill.on end,
    function(v) setFeature("AutoSkill", v) end, nil)
makeSlider(combatTab, "Intervalo de skills", 0.15, 1.5, 0.05,
    function() return Config.Combat.SkillInterval end, function(v) Config.Combat.SkillInterval = v end,
    function(v) return string.format("%.2fs", v) end)
makeToggle(combatTab, "Auto Combo", "secuencia de teclas configurable",
    function() return Features.AutoCombo.on end,
    function(v) setFeature("AutoCombo", v) end, nil)
makeTextBox(combatTab, "Teclas del combo", "ZXCVF",
    function() return Config.Combat.ComboKeys end, function(v)
        local clean = (tostring(v or ""):gsub("[^%w]", "")):upper()
        if clean == "" then clean = "ZXCVF" end
        Config.Combat.ComboKeys = string.sub(clean, 1, 12)
    end)

local moveTab = UI.tabs.Movement.frame
addSection(moveTab, "Movimiento")
makeToggle(moveTab, "Speed", "velocidad de caminado personalizada",
    function() return Features.Speed.on end,
    function(v) setFeature("Speed", v) end, "Speed")
makeSlider(moveTab, "WalkSpeed", 16, 250, 2,
    function() return Config.Movement.SpeedValue end, function(v)
        Config.Movement.SpeedValue = v
        if Features.Speed.on then
            local _, hum = getParts()
            if hum then hum.WalkSpeed = v end
        end
    end, function(v) return string.format("%d", v) end)
makeToggle(moveTab, "Fly", "WASD vuela · Espacio sube · Shift baja",
    function() return Features.Fly.on end,
    function(v) setFeature("Fly", v) end, "Fly")
makeSlider(moveTab, "Velocidad de vuelo", 20, 300, 5,
    function() return Config.Movement.FlySpeed end, function(v) Config.Movement.FlySpeed = v end,
    function(v) return string.format("%d", v) end)
makeToggle(moveTab, "Noclip", "atraviesa paredes y geometría",
    function() return Features.Noclip.on end,
    function(v) setFeature("Noclip", v) end, "Noclip")

addSection(moveTab, "Teleport")
local tpKind = "Island"
local tpQuery = ""
makeDropdown(moveTab, "Tipo de destino", { "Island", "NPC", "Boss", "Fruit", "Chest" },
    function() return tpKind end, function(v) tpKind = v end)
makeTextBox(moveTab, "Buscar nombre", "vacío = más cercano",
    function() return tpQuery end, function(v) tpQuery = v end)
makeButton(moveTab, "TELETRANSPORTAR", function()
    doTeleport(tpKind, tpQuery)
end, C.accent)

addSection(moveTab, "Server Hop")
makeSlider(moveTab, "Mínimo de jugadores", 1, 12, 1,
    function() return Config.Server.MinPlayers end, function(v) Config.Server.MinPlayers = v end,
    function(v) return string.format("%d jugadores", v) end)
makeTextBox(moveTab, "Región", "ej: us, eu, sg (vacío = cualquiera)",
    function() return Config.Server.Region end, function(v) Config.Server.Region = tostring(v or "") end)
makeButton(moveTab, "HOP SERVER", function()
    hopServer(tonumber(Config.Server.MinPlayers) or 1, Config.Server.Region or "")
end, C.card2)
makeButton(moveTab, "HOP A SERVIDOR CON JUGADORES", function()
    hopServer(math.max(2, tonumber(Config.Server.MinPlayers) or 1), Config.Server.Region or "")
end, C.card2)

local function findCurrentFruit()
    local function scan(container)
        if not container then return nil end
        for _, item in ipairs(container:GetChildren()) do
            if item:IsA("Tool") then
                for name in pairs(GameData.FruitRarities) do
                    if string.find(string.lower(item.Name), string.lower(name), 1, true) then
                        return item.Name:gsub("%s*%[.*%]$", "")
                    end
                end
            end
        end
        return nil
    end
    return scan(LocalPlayer.Character) or scan(LocalPlayer:FindFirstChild("Backpack")) or "ninguna"
end

local function getMoney()
    local v = getLeaderValue("Money") or getLeaderValue("Beli") or getLeaderValue("Dollars")
    if v ~= nil then return tonumber(v) or 0 end
    return tonumber(getDataValue({ "Money", "Beli", "Dollars" })) or 0
end

local function applyConfigToRuntime()
    for _, def in ipairs(FeatureList) do
        if def.cfg then
            local v = cfgGet(def.cfg[1], def.cfg[2])
            if type(v) == "boolean" and v ~= def.on then
                setFeature(def.name, v, true)
            end
        end
    end
    if Features.AutoTrade then
        setFeature("AutoTrade", (Config.Utility.TradeMode or "Off") ~= "Off", true)
    end
    local any = false
    local vis = Config.Visuals
    for _, k in ipairs({ "Players", "Fruits", "Chests", "NPCs", "Bosses", "Boats" }) do
        if vis[k] then any = true break end
    end
    if #(vis.Waypoints or {}) > 0 then any = true end
    any = any or Config.Visuals.Enabled == true
    if any ~= Features.ESP.on then setFeature("ESP", any, true) end
end

local visTab = UI.tabs.Visuals.frame
addSection(visTab, "ESP · cajas y tracers")
makeToggle(visTab, "ESP master", "dibuja cajas, nombres, vida y tracers",
    function() return Features.ESP.on end,
    function(v) setFeature("ESP", v) end, nil)
local function catToggle(key, title, subtitle)
    makeToggle(visTab, title, subtitle, function() return Config.Visuals[key] end, function(v)
        Config.Visuals[key] = v
        if v then
            setFeature("ESP", true, true)
        else
            applyWaypointsToEsp()
        end
    end, nil)
end
catToggle("Players", "Jugadores", "ESP en otros jugadores")
catToggle("Fruits", "Frutas", "ESP en frutas del suelo")
catToggle("Chests", "Cofres", "ESP en cofres")
catToggle("NPCs", "NPCs", "ESP en enemigos comunes")
catToggle("Bosses", "Bosses", "ESP en jefes")
catToggle("Boats", "Barcos", "ESP en barcos")

addSection(visTab, "Estilo visual")
makeToggle(visTab, "Cajas", "rectángulo alrededor del objetivo",
    function() return Config.Visuals.Boxes end, function(v) Config.Visuals.Boxes = v end, nil)
makeToggle(visTab, "Tracers", "líneas desde tu personaje al objetivo",
    function() return Config.Visuals.Tracers end, function(v) Config.Visuals.Tracers = v end, nil)
makeToggle(visTab, "Barras de vida", "vida restante del objetivo",
    function() return Config.Visuals.Health end, function(v) Config.Visuals.Health = v end, nil)
makeToggle(visTab, "Nombres", "nombre y distancia en metros",
    function() return Config.Visuals.Names end, function(v) Config.Visuals.Names = v end, nil)
makeSlider(visTab, "Distancia máxima", 200, 5000, 100,
    function() return Config.Visuals.MaxDist end, function(v) Config.Visuals.MaxDist = v end,
    function(v) return string.format("%dm", v) end)

addSection(visTab, "Waypoints custom")
local wpName = ""
local wpNameBox
local renderWaypoints
local wpContainer = mk("Frame", {
    Size = UDim2.new(1, -4, 0, 0), LayoutOrder = nextOrders(visTab), BackgroundTransparency = 1,
}, visTab)
makeTextBox(visTab, "Nombre del waypoint", "ej: Boss / isla / casa",
    function() return wpName end, function(v) wpName = tostring(v or "") end)
makeButton(visTab, "AÑADIR WAYPOINT EN MI POSICIÓN", function()
    local pos = getCharPos()
    local list = Config.Visuals.Waypoints or {}
    Config.Visuals.Waypoints = list
    if #list >= 8 then
        notify("Waypoints", "Máximo 8 waypoints", Color3.fromRGB(245, 184, 76))
        return
    end
    table.insert(list, {
        Name = wpName ~= "" and string.sub(wpName, 1, 18) or ("WP" .. (#list + 1)),
        Pos = { X = math.floor(pos.X * 10) / 10, Y = math.floor(pos.Y * 10) / 10, Z = math.floor(pos.Z * 10) / 10 },
    })
    log("ok", "Waypoint agregado: " .. list[#list].Name)
    if renderWaypoints then renderWaypoints() end
    applyWaypointsToEsp()
end, C.accent)
makeButton(visTab, "BORRAR TODOS LOS WAYPOINTS", function()
    Config.Visuals.Waypoints = {}
    if renderWaypoints then renderWaypoints() end
    applyWaypointsToEsp()
    log("info", "Waypoints borrados")
end, C.card2)

renderWaypoints = function()
    for _, c in ipairs(wpContainer:GetChildren()) do c:Destroy() end
    local list = Config.Visuals.Waypoints or {}
    wpContainer.Size = UDim2.new(1, -4, 0, #list * 30)
    for i, wp in ipairs(list) do
        local row = mk("Frame", {
            Size = UDim2.new(1, 0, 0, 26), Position = UDim2.fromOffset(0, (i - 1) * 30),
            BackgroundColor3 = C.card2, BorderSizePixel = 0,
        }, wpContainer)
        addCorner(row, 6)
        local btn = mk("TextButton", {
            Size = UDim2.new(1, -32, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0,
            AutoButtonColor = false, Text = string.format("%s  ·  TP", tostring(wp.Name)),
            TextColor3 = C.text, Font = Enum.Font.Gotham, TextSize = 11,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, row)
        btn.Position = UDim2.fromOffset(8, 0)
        btn.Activated:Connect(function()
            if type(wp.Pos) == "table" and wp.Pos.X then
                local dest = Vector3.new(tonumber(wp.Pos.X) or 0, tonumber(wp.Pos.Y) or 0, tonumber(wp.Pos.Z) or 0)
                tpAbove(dest, 4, nil)
                log("ok", "TP waypoint: " .. tostring(wp.Name))
                notify("Waypoint", tostring(wp.Name), Color3.fromRGB(255, 255, 255))
            end
        end)
        local del = mk("TextButton", {
            Size = UDim2.fromOffset(24, 24), Position = UDim2.new(1, -28, 0, 1),
            BackgroundColor3 = C.card, BorderSizePixel = 0, AutoButtonColor = false,
            Text = "X", TextColor3 = C.coral, Font = Enum.Font.GothamBold, TextSize = 11,
        }, row)
        addCorner(del, 6)
        del.Activated:Connect(function()
            table.remove(Config.Visuals.Waypoints, i)
            renderWaypoints()
            applyWaypointsToEsp()
            queueSave()
        end)
    end
end
renderWaypoints()

local utilTab = UI.tabs.Utility.frame
addSection(utilTab, "Sesión y utilities")
makeToggle(utilTab, "Auto Rejoin", "reconecta con backoff si morís o te desconectás",
    function() return Features.AutoRejoin.on end,
    function(v) setFeature("AutoRejoin", v) end, nil)
makeSlider(utilTab, "Delay de rejoin", 3, 30, 1,
    function() return Config.Utility.AutoRejoinDelay end, function(v) Config.Utility.AutoRejoinDelay = v end,
    function(v) return string.format("%ds", v) end)
makeToggle(utilTab, "Anti AFK", "evita el kick por inactividad",
    function() return Features.AntiAFK.on end,
    function(v) setFeature("AntiAFK", v) end, nil)
makeToggle(utilTab, "Auto Claim", "reclama recompensa diaria y cofres",
    function() return Features.AutoClaim.on end,
    function(v) setFeature("AutoClaim", v) end, nil)
makeDropdown(utilTab, "Auto Trade", { "Off", "Accept", "Decline", "Smart" },
    function() return Config.Utility.TradeMode or "Off" end, function(v)
        Config.Utility.TradeMode = v
        setFeature("AutoTrade", v ~= "Off")
        log("info", "AutoTrade: " .. tostring(v))
    end)
makeToggle(utilTab, "Auto Chat", "manda un mensaje cada cierto intervalo",
    function() return Features.AutoChat.on end,
    function(v) setFeature("AutoChat", v) end, nil)
makeTextBox(utilTab, "Texto de chat", "farm and trade",
    function() return Config.Utility.ChatText end, function(v) Config.Utility.ChatText = tostring(v or "") end)
makeSlider(utilTab, "Intervalo de chat", 5, 60, 1,
    function() return Config.Utility.ChatInterval or 15 end, function(v) Config.Utility.ChatInterval = v end,
    function(v) return string.format("%ds", v) end)
makeToggle(utilTab, "HUD flotante", "panel compacto con feature activa y dinero/hora",
    function() return Config.Utility.HUD end, function(v)
        Config.Utility.HUD = v
        hud.Visible = v
    end, nil)

addSection(utilTab, "Stats en vivo")
local function statRow(title, getter)
    local row = addRow(utilTab, 26)
    addCorner(row, 7)
    local tl = label(row, title, 11, C.sub, Enum.Font.Gotham)
    tl.Size = UDim2.fromOffset(150, 26); tl.Position = UDim2.fromOffset(10, 0)
    local vl = label(row, "—", 11, C.text, Enum.Font.Code)
    vl.Size = UDim2.new(1, -170, 0, 26); vl.Position = UDim2.new(1, -160, 0, 0)
    vl.TextXAlignment = Enum.TextXAlignment.Right
    table.insert(UI.sync, function()
        local t = tostring(getter() or "—")
        if vl.Text ~= t then vl.Text = t end
    end)
    return vl
end
statRow("Nivel / Mastery", function()
    local lv = getDataValue({ "Level", "Lv" }) or "?"
    local mas = getDataValue({ "Experience", "Mastery", "Exp" })
    return tostring(lv) .. " · " .. tostring(mas or 0)
end)
statRow("Dinero", function()
    local m = getMoney()
    return string.format("%d", m)
end)
statRow("Fruta actual", findCurrentFruit)
statRow("Servidor", function() return string.sub(tostring(game.JobId or "?"), 1, 18) end)
statRow("Kills / hora", function()
    local now = os.clock()
    while #State.killWindow > 0 and now - State.killWindow[1] > 3600 do table.remove(State.killWindow, 1) end
    return tostring(#State.killWindow)
end)
statRow("Dinero / hora", function()
    local m = getMoney()
    if State.moneyStart == nil then State.moneyStart = m; State.moneyWindowStart = os.clock() end
    local elapsed = os.clock() - State.moneyWindowStart
    if elapsed < 5 then return "calculando..." end
    return string.format("%d/h", math.floor(math.max(0, m - State.moneyStart) * 3600 / elapsed))
end)

addSection(utilTab, "Config · perfiles")
makeTextBox(utilTab, "Perfil", "default",
    function() return State.profileName or "default" end, function(v)
        local clean = (tostring(v or "default"):gsub("[^%w_%-]", ""))
        State.profileName = clean ~= "" and clean or "default"
    end)
makeButton(utilTab, "GUARDAR PERFIL", function()
    local ok, msg = saveProfile(State.profileName)
    log(ok and "ok" or "error", "Perfil " .. State.profileName .. ": " .. msg)
    notify("Config", msg, ok and Color3.fromRGB(52, 205, 135) or Color3.fromRGB(234, 48, 54))
end, C.card2)
makeButton(utilTab, "CARGAR PERFIL", function()
    local ok, msg = loadProfile(State.profileName)
    if ok then
        applyConfigToRuntime()
        rebuildLog()
        log("ok", "Perfil cargado: " .. State.profileName)
    else
        log("warn", "Perfil: " .. msg)
    end
    SyncUI()
end, C.card2)
makeButton(utilTab, "RESET PERFIL", function()
    for k in pairs(Config) do Config[k] = nil end
    deepMerge(Config, deepCopy(DEFAULT_CONFIG))
    saveProfile(State.profileName)
    applyConfigToRuntime()
    rebuildLog()
    SyncUI()
    log("info", "Perfil restaurado a defaults")
end, C.card2)

local function panicAll()
    log("warn", "PANIC: apagando todos los toggles")
    for _, def in ipairs(FeatureList) do
        if def.on then setFeature(def.name, false, true) end
    end
    State.status = "Panic ejecutado"
    notify("Panic", "Todas las features apagadas", Color3.fromRGB(234, 48, 54))
    SyncUI()
end

local function centerWindow()
    local cam = workspace.CurrentCamera
    local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
    local w, h = win.Size.X.Offset, win.Size.Y.Offset
    win.Position = UDim2.fromOffset(math.max(0, (vp.X - w) / 2), math.max(0, (vp.Y - h) / 2))
    saveWindowLayout()
end

local function resetWindowSize()
    win.Size = UDim2.fromOffset(520, 420)
    logPanel.Position = UDim2.fromOffset(10, 348)
    content.Size = UDim2.new(1, 0, 0, 264)
    saveWindowLayout()
end

local renderKb
local kbModal
local cfgTab = UI.tabs.Config.frame
addSection(cfgTab, "Configuración global")
local cfgNote = label(cfgTab, "Todo se guarda en JSON (writefile) o memoria si el executor no lo permite.", 10, C.sub, Enum.Font.Gotham)
cfgNote.Size = UDim2.new(1, -4, 0, 18); cfgNote.LayoutOrder = nextOrders(cfgTab)
makeButton(cfgTab, "GUARDAR CONFIG COMPLETA", function()
    local ok, msg = saveProfile(State.profileName)
    log(ok and "ok" or "error", "Config: " .. msg)
    notify("Config", msg, ok and Color3.fromRGB(52, 205, 135) or Color3.fromRGB(234, 48, 54))
end, C.green)
makeButton(cfgTab, "CARGAR CONFIG COMPLETA", function()
    local ok, msg = loadProfile(State.profileName)
    if ok then applyConfigToRuntime(); rebuildLog(); log("ok", "Config recargada") else log("warn", "Config: " .. msg) end
    SyncUI()
end, C.card2)
makeButton(cfgTab, "RESET A DEFAULTS", function()
    for k in pairs(Config) do Config[k] = nil end
    deepMerge(Config, deepCopy(DEFAULT_CONFIG))
    saveProfile(State.profileName)
    applyConfigToRuntime()
    rebuildLog()
    SyncUI()
    log("info", "Config restaurada a defaults")
end, C.accent)

addSection(cfgTab, "Ventana y keybinds")
makeButton(cfgTab, "CENTRAR VENTANA", centerWindow, C.card2)
makeButton(cfgTab, "RESET TAMAÑO DE VENTANA", resetWindowSize, C.card2)
makeKeybindRow(cfgTab, "PANIC KEY · apaga todo", "Panic")
makeButton(cfgTab, "GESTOR DE KEYBINDS", function()
    kbModal.Visible = true
    renderKb()
end, C.card2)
makeButton(cfgTab, "APAGAR TODO AHORA (PANIC)", panicAll, C.accent)
local cfgInfo = label(cfgTab, "Delta · Fluxus · Xeno · UI nativa sin librerías externas", 10, C.sub, Enum.Font.Gotham)
cfgInfo.Size = UDim2.new(1, -4, 0, 18); cfgInfo.LayoutOrder = nextOrders(cfgTab)

kbModal = mk("Frame", {
    Name = "KeybindManager", Size = UDim2.fromOffset(340, 312), Position = UDim2.new(0.5, -170, 0.5, -156),
    BackgroundColor3 = C.panel, BorderSizePixel = 0, Visible = false, ZIndex = 100, Active = true,
}, screen)
addCorner(kbModal, 12); addStroke(kbModal, C.stroke, 1.2, 0.2)
local kbTitle = label(kbModal, "GESTOR DE KEYBINDS", 12, C.text, Enum.Font.GothamBold)
kbTitle.Size = UDim2.new(1, -60, 0, 24); kbTitle.Position = UDim2.fromOffset(12, 8); kbTitle.ZIndex = 101
local kbStatus = label(kbModal, "Toca una tecla para reasignar", 10, C.sub, Enum.Font.Gotham)
kbStatus.Size = UDim2.new(1, -24, 0, 16); kbStatus.Position = UDim2.fromOffset(12, 30); kbStatus.ZIndex = 101
local kbClose = mk("TextButton", {
    Size = UDim2.fromOffset(24, 24), Position = UDim2.new(1, -34, 0, 8),
    BackgroundColor3 = C.card2, BorderSizePixel = 0, AutoButtonColor = false,
    Text = "X", TextColor3 = C.text, Font = Enum.Font.GothamBold, TextSize = 11, ZIndex = 102,
}, kbModal)
addCorner(kbClose, 6)
local kbScroll = mk("ScrollingFrame", {
    Size = UDim2.new(1, -24, 0, 236), Position = UDim2.fromOffset(12, 52),
    BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.new(0, 0, 0, 0),
    ScrollBarThickness = 3, ScrollBarImageColor3 = C.stroke, AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 101,
}, kbModal)
mk("UIListLayout", { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, kbScroll)

local bindOrder = {
    { "Panic", "Panic · apagar todo" }, { "Speed", "Speed" }, { "Fly", "Fly" },
    { "Noclip", "Noclip" }, { "Aimbot", "Aimbot" }, { "KillAura", "Kill Aura" },
}
renderKb = function()
    for _, c in ipairs(kbScroll:GetChildren()) do
        if c:IsA("Frame") then c:Destroy() end
    end
    for i, entry in ipairs(bindOrder) do
        local row = mk("Frame", {
            Size = UDim2.new(1, -6, 0, 26), LayoutOrder = i, BackgroundColor3 = C.card,
            BorderSizePixel = 0, ZIndex = 102,
        }, kbScroll)
        addCorner(row, 6)
        local tl = label(row, entry[2], 11, C.text, Enum.Font.Gotham)
        tl.Size = UDim2.new(1, -70, 1, 0); tl.Position = UDim2.fromOffset(10, 0); tl.ZIndex = 103
        local chip = mk("TextButton", {
            Size = UDim2.fromOffset(52, 20), Position = UDim2.new(1, -58, 0.5, -10),
            BackgroundColor3 = C.card2, BorderSizePixel = 0, AutoButtonColor = false,
            Text = Config.Keybinds[entry[1]] or "—", TextColor3 = C.text,
            Font = Enum.Font.Code, TextSize = 11, ZIndex = 104,
        }, row)
        addCorner(chip, 5)
        chip.Activated:Connect(function()
            State.capture = { key = entry[1] }
            kbStatus.Text = "Presioná la tecla para " .. entry[1] .. " (Escape cancela)"
        end)
    end
end
kbClose.Activated:Connect(function() kbModal.Visible = false end)

local inputConn = UIS.InputBegan:Connect(function(input, gameProcessed)
    if not State.running then return end
    if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
    local keyCode = input.KeyCode
    if State.capture then
        local cap = State.capture
        if keyCode == Enum.KeyCode.Escape then
            State.capture = nil
            kbStatus.Text = "Captura cancelada"
            log("info", "Keybind cancelado")
            return
        end
        if keyCode == Enum.KeyCode.Unknown then return end
        State.capture = nil
        Config.Keybinds[cap.key] = keyCode.Name
        saveProfile(State.profileName)
        kbStatus.Text = string.format("%s = %s", cap.key, keyCode.Name)
        log("ok", "Keybind " .. cap.key .. " → " .. keyCode.Name)
        notify("Keybind", cap.key .. " = " .. keyCode.Name, Color3.fromRGB(86, 165, 255))
        renderKb()
        SyncUI()
        return
    end
    if gameProcessed then return end
    local focused = false
    pcall(function() focused = UIS:GetFocusedTextBox() ~= nil end)
    if focused then return end
    local keyName = keyCode.Name
    if keyName == tostring(Config.Keybinds.Panic or "P") then
        panicAll()
        return
    end
    for featureName, bindKey in pairs({ Speed = "Speed", Fly = "Fly", Noclip = "Noclip", Aimbot = "Aimbot", KillAura = "KillAura" }) do
        if keyName == tostring(Config.Keybinds[bindKey]) then
            local def = Features[featureName]
            if def then setFeature(featureName, not def.on) end
        end
    end
end)
addConnection(inputConn)

local function computePing()
    local ok, p = pcall(function() return LocalPlayer:GetNetworkPing() end)
    if ok and type(p) == "number" then return math.floor(p * 1000 + 0.5) end
    local ok2, q = pcall(function()
        local stats = game:GetService("Stats")
        local item = stats and stats.Network and stats.Network.ServerStatsItem and stats.Network.ServerStatsItem["Data Ping"]
        return item and item:GetValue() or 0
    end)
    if ok2 then return math.floor(tonumber(q) or 0) end
    return 0
end

local lastPing = 0
local lastPingAt = 0
SyncUI = function()
    if not State.running then return end
    for _, fn in ipairs(UI.sync) do pcall(fn) end
    local now = os.clock()
    if now - lastPingAt > 1 then
        lastPingAt = now
        lastPing = computePing()
        State.ping = lastPing
    end
    if stateL.Text ~= tostring(State.status or "Idle") then
        stateL.Text = tostring(State.status or "Idle")
    end
    local stColor = Features.AutoFarm.on and C.green
        or (State.capture and C.blue)
        or (Features.ESP.on or Features.AutoQuest.on or Features.AutoStats and C.amber)
        or C.sub
    stateDot.BackgroundColor3 = C.sub
    if Features.AutoFarm.on then stateDot.BackgroundColor3 = C.green
    elseif State.capture then stateDot.BackgroundColor3 = C.blue
    elseif Features.ESP.on or Features.AutoQuest.on or Features.AutoRejoin.on or Features.AutoTrade.on then stateDot.BackgroundColor3 = C.amber end
    local _ = stColor
    local fpsText = string.format("FPS %d", math.floor(State.fps or 0))
    if fpsL.Text ~= fpsText then fpsL.Text = fpsText end
    local pingText = string.format("PING %d", lastPing or 0)
    if pingL.Text ~= pingText then pingL.Text = pingText end
    win.Visible = Config.UI.Visible ~= false
    floatBtn.Visible = not win.Visible
    hud.Visible = Config.Utility.HUD ~= false
    if hud.Visible then
        local activeName = "ninguna"
        for _, def in ipairs(FeatureList) do
            if def.on then activeName = def.name break end
        end
        local ht = "NO PALA · " .. tostring(Config.Farm.Mode or "Money") .. " · " .. tostring(State.status or "Idle")
        if hudTitle.Text ~= ht then hudTitle.Text = ht end
        local hb = string.format("Activa: %s  ·  Target: %s  ·  Kills: %d", activeName, tostring(State.targetName), State.kills)
        if hudBody.Text ~= hb then hudBody.Text = hb end
        local m = getMoney()
        if State.moneyStart == nil then State.moneyStart = m; State.moneyWindowStart = now end
        local elapsed = now - State.moneyWindowStart
        local rate = elapsed > 5 and math.floor(math.max(0, m - State.moneyStart) * 3600 / elapsed) or 0
        local hb2 = string.format("Dinero: %d  ·  %d/h", m, rate)
        if hudBody2.Text ~= hb2 then hudBody2.Text = hb2 end
    end
    if kbModal.Visible then
        for _, row in ipairs(kbScroll:GetChildren()) do
            if row:IsA("Frame") then
                for _, ch in ipairs(row:GetChildren()) do
                    if ch:IsA("TextButton") and ch ~= nil then
                        local t = row:FindFirstChildOfClass("TextLabel")
                        if t then
                            for _, e in ipairs(bindOrder) do
                                if t.Text == e[2] then ch.Text = Config.Keybinds[e[1]] or "—" end
                            end
                        end
                    end
                end
            end
        end
    end
end

local heartbeatConn = RunService.Heartbeat:Connect(function(dt)
    if not State.running then return end
    State.frameSamples += 1
    State.frameTimeSum += dt
    local now = os.clock()
    if now - State.lastFps >= 0.5 then
        local fps = State.frameSamples / math.max(State.frameTimeSum, 0.0001)
        State.fps = math.floor(fps + 0.5)
        State.frameSamples = 0
        State.frameTimeSum = 0
        State.lastFps = now
        while #State.killWindow > 0 and now - State.killWindow[1] > 3600 do table.remove(State.killWindow, 1) end
    end
    for _, def in ipairs(FeatureList) do
        if def.on then
            local tick = tonumber(def.tick) or 0.2
            if now - def.lastRun >= tick then
                def.lastRun = now
                if def.update then
                    local ok, err = pcall(def.update, now, dt)
                    if not ok then
                        if now - (def.lastError or 0) > 3 then
                            def.lastError = now
                            log("error", def.name .. ": " .. tostring(err))
                        end
                    end
                end
            end
        end
    end
end)
addConnection(heartbeatConn)

local idleConn = LocalPlayer.Idled:Connect(function()
    if Features.AntiAFK and Features.AntiAFK.on then
        pcall(function()
            VirtualUser:CaptureController()
            VirtualUser:ClickButton2(Vector2.new())
        end)
    end
end)
addConnection(idleConn)

applyConfigToRuntime()
State.moneyStart = getMoney()
State.moneyWindowStart = os.clock()
updateWindowVisibility = function()
    win.Visible = Config.UI.Visible ~= false
    floatBtn.Visible = not win.Visible
end
updateWindowVisibility()
rebuildLog()
SyncUI()
log("ok", "No Pala Senior Suite iniciada · Delta/Fluxus/Xeno")
log("info", string.format("Perfil %s · %s", State.profileName, FileOk and "JSON en disco" or "memoria"))
if Config.Utility.HUD ~= false then
    notify("No Pala Senior", "UI lista · Cerrar: X · Abrir: botón rojo · Panic: " .. tostring(Config.Keybinds.Panic or "P"), Color3.fromRGB(234, 48, 54))
end
print("[No Pala Senior] lista · UI abierta · cerrar con X · reabrir con botón ABRIR MENÚ")

local function cleanup()
    if not State.running then return end
    State.running = false
    for _, def in ipairs(FeatureList) do
        if def.on then
            if def.stop then pcall(def.stop) end
            def.on = false
        end
    end
    for name, conn in pairs(State.connections) do pcall(function() conn:Disconnect() end) end
    State.connections = {}
    if State.noclipConnection then pcall(function() State.noclipConnection:Disconnect() end); State.noclipConnection = nil end
    pcall(espClear)
    if saveTimer then pcall(function() saveTimer:Cancel() end) end
    pcall(function() saveProfile(State.profileName) end)
    pcall(function() screen:Destroy(); toastGui:Destroy() end)
    genv.NoPalaSeniorRunning = false
    genv.NoPalaSeniorCleanup = nil
end
genv.NoPalaSeniorCleanup = cleanup

task.spawn(function()
    while State.running do
        pcall(SyncUI)
        task.wait(0.25)
    end
end)

return "No Pala Senior Suite cargado"

