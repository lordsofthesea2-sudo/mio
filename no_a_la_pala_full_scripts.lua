
local Env = (function()
    local ok, e = pcall(function() return getgenv() end)
    if ok and type(e) == "table" then return e end
    return _G
end)()

if Env.NoPalaFullScripts and Env.NoPalaFullScripts.Destroy then
    pcall(Env.NoPalaFullScripts.Destroy)
end

local CONFIG = {
    FARM_RANGE             = 600,
    INF_RANGE              = true,
    ZONE_RADIUS            = 600,
    TELEPORT_OFFSET        = Vector3.new(0, 2.5, 0),
    FARM_TICK              = 0.08,
    USE_SKILL_KEYS         = true,
    SKILL_KEYS             = { "Z", "X", "C", "V", "F" },
    SKILL_KEY_EVERY        = 4,
    AUTO_EQUIP             = "",

    QUEST_CHECK_KILLS      = 10,
    QUEST_CHECK_NO_ENEMY   = 8,
    QUEST_MIN_INTERVAL     = 6,
    DIALOG_MAX_CLICKS      = 6,
    USE_REMOTE_FALLBACK    = true,

    STAT_MODES             = { "Melee", "Defense", "Sword", "Gun", "Blox Fruit", "Reparto" },
    BALANCED_STATS         = { "Melee", "Defense", "Blox Fruit" },
    MAX_POINTS_PER_TICK    = 30,

    FRUIT_SCAN_INTERVAL    = 1.0,
    FRUIT_STUCK_LIMIT      = 6,
    AUTO_COLLECT_RADIUS    = 14,
    AUTO_COLLECT_INTERVAL  = 0.8,

    ENEMY_FOLDERS          = { "Enemies", "Enemy", "Enemigos" },
    FRUIT_FOLDERS          = { "Fruits", "Fruit", "Frutas", "Fruta" },
}

local Players     = game:GetService("Players")
local VirtualUser = game:GetService("VirtualUser")
local VIM         = game:GetService("VirtualInputManager")
local UIS         = game:GetService("UserInputService")
local LocalPlayer = Players.LocalPlayer

local State = {
    running            = true,

    farm               = false,
    autoQuest          = true,
    autoStats          = false,
    collect            = false,
    fruit              = false,

    statMode           = 1,
    zoneChoice         = "Auto",

    status             = "Listo",
    kills              = 0,
    killsSinceAccept   = 0,
    needAccept         = true,
    nextQuestAllowed   = 0,
    lastEnemySeenAt    = 0,

    target             = nil,
    targetEngaged      = false,

    givers             = {},
    giverNames         = {},
    lastGiverScan      = 0,
    anchorGiver        = nil,
    anchorPos          = nil,
    anchorName         = nil,

    skillCounter       = 0,
    skillIndex         = 1,
    lastToolCheck      = 0,
    balancedIndex      = 1,
    dialogWorking      = false,

    fruitStuck         = 0,
    lastFruitId        = nil,

    pointsCache        = nil,
    levelCache         = nil,
    lastLevel          = nil,
}
Env.NoPalaFullScripts = { State = State }

local function getCharParts()
    local char = LocalPlayer.Character
    if not char then return nil end
    return char, char:FindFirstChildOfClass("Humanoid"), char:FindFirstChild("HumanoidRootPart")
end

local function getRoot()
    local _, _, hrp = getCharParts()
    return hrp
end

local function teleport(position)
    local _, hum, hrp = getCharParts()
    if not hrp or not hum or hum.Health <= 0 then return false end
    hrp.Velocity = Vector3.zero
    hrp.CFrame = CFrame.new(position)
    return true
end

local function findFolder(names)
    for _, name in ipairs(names) do
        local f = workspace:FindFirstChild(name)
        if f then return f end
    end
    return nil
end

local function getComm()
    local rs = game:GetService("ReplicatedStorage")
    return rs:FindFirstChild("CommF_", true)
end

local function invokeComm(...)
    local c = getComm()
    if not c then return false, nil end
    local args = { ... }
    local ok, res = pcall(function()
        return c:InvokeServer(table.unpack(args))
    end)
    return ok, res
end

local function wordIn(text, word)
    if text == word then return true end
    return string.find(text, "%f[%a]" .. word .. "%f[%A]") ~= nil
end

local function isQuestGiverName(name)
    return string.find(string.lower(name), "quest", 1, true) ~= nil
end

local function hasInteract(inst)
    return inst:FindFirstChildOfClass("Humanoid") ~= nil
        or inst:FindFirstChildWhichIsA("ProximityPrompt", true) ~= nil
        or inst:FindFirstChildWhichIsA("ClickDetector", true) ~= nil
end

local function getModelPos(model)
    if not model or not model.Parent then return nil end
    local ok, p = pcall(function()
        if model:IsA("Model") then return model:GetPivot().Position end
        if model:IsA("BasePart") then return model.Position end
    end)
    if ok and typeof(p) == "Vector3" then return p end
    local hrp = model:FindFirstChild("HumanoidRootPart")
    if hrp and hrp:IsA("BasePart") then return hrp.Position end
    local pp = model.PrimaryPart
    if pp then return pp.Position end
    return nil
end

local function shortGiverName(name)
    if not name or name == "" then return "zona" end
    local lower = string.lower(name)
    local idx = string.find(lower, "quest", 1, true)
    local base = idx and string.sub(name, 1, idx - 1) or name
    base = base:gsub("^%s*(.-)%s*$", "%1")
    base = base:gsub("[Nn][Pp][Cc]$", ""):gsub("^%s*(.-)%s*$", "%1")
    if base == "" then base = name end
    return base
end

local function refreshGivers(force)
    local now = os.clock()
    if not force and now - State.lastGiverScan < 4 then return end
    State.lastGiverScan = now

    local found, seen = {}, {}
    local function check(inst)
        if seen[inst] then return end
        seen[inst] = true
        if inst:IsA("Model") and isQuestGiverName(inst.Name) and hasInteract(inst) then
            local pos = getModelPos(inst)
            if pos then table.insert(found, inst) end
        end
    end

    for _, a in ipairs(workspace:GetChildren()) do
        check(a)
        if a:IsA("Folder") or a:IsA("Model") then
            for _, b in ipairs(a:GetChildren()) do
                check(b)
            end
        end
    end

    table.sort(found, function(x, y) return x.Name < y.Name end)
    State.givers = found

    local names, inList = {}, {}
    for _, g in ipairs(found) do
        if not inList[g.Name] then
            inList[g.Name] = true
            table.insert(names, g.Name)
        end
    end
    State.giverNames = names
end

local function resolveAnchor()
    refreshGivers(false)
    local _, _, hrp = getCharParts()
    local myPos = hrp and hrp.Position or Vector3.zero
    local chosen = nil

    if State.zoneChoice ~= "Auto" then
        for _, g in ipairs(State.givers) do
            if g.Name == State.zoneChoice then chosen = g break end
        end
        if not chosen then State.zoneChoice = "Auto" end
    end

    if not chosen then
        if State.anchorGiver and State.anchorGiver.Parent then
            chosen = State.anchorGiver
        else
            local bestDist = math.huge
            for _, g in ipairs(State.givers) do
                local p = getModelPos(g)
                if p then
                    local d = (p - myPos).Magnitude
                    if d < bestDist then
                        bestDist = d
                        chosen = g
                    end
                end
            end
        end
    end

    if chosen then
        local pos = getModelPos(chosen)
        if pos then return chosen, pos end
    end
    return nil, nil
end

local function firePrompt(prompt)
    if not prompt then return false end
    local fpp = fireproximityprompt
    if type(fpp) == "function" then
        if pcall(fpp, prompt) then return true end
    end
    local ok2 = pcall(function()
        prompt:InputHoldBegin()
        task.wait(math.clamp(prompt.HoldDuration or 0, 0, 1) + 0.05)
        prompt:InputHoldEnd()
    end)
    if ok2 then return true end
    local ok3 = pcall(function()
        VIM:SendKeyEvent(true, "E", false, game)
        task.wait(0.15)
        VIM:SendKeyEvent(false, "E", false, game)
    end)
    return ok3
end

local function fireClickDetector(cd)
    if not cd then return false end
    local fcd = fireclickdetector
    if type(fcd) == "function" then
        if pcall(fcd, cd) then return true end
    end
    return pcall(function()
        VIM:SendKeyEvent(true, "E", false, game)
        task.wait(0.15)
        VIM:SendKeyEvent(false, "E", false, game)
    end)
end

local gui = nil

local function isUnder(inst, ancestor)
    if not ancestor then return false end
    local node = inst
    while node do
        if node == ancestor then return true end
        node = node.Parent
    end
    return false
end

local function isGuiVisible(inst)
    local node = inst
    while node and node ~= game do
        if node:IsA("LayerCollector") then
            if not node.Enabled then return false end
        elseif node:IsA("GuiObject") then
            if not node.Visible then return false end
        end
        node = node.Parent
    end
    return true
end

local ACCEPT_LONG = { "accept", "aceptar", "start", "begin", "complete", "finish", "claim", "reclamar", "completar", "cobrar", "entregar" }
local ACCEPT_WORD = { "yes", "si", "sí", "ok", "dale", "go" }
local QUEST_LONG  = { "quest", "mision", "misión", "siguiente", "next" }
local DENY_LONG   = { "decline", "cancel", "close", "leave", "exit", "later", "back", "salir", "cerrar", "cancelar", "rechazar" }
local DENY_WORD   = { "no", "atras", "atrás", "nope" }

local function scoreDialogButton(text)
    if not text or text == "" then return 0 end
    local t = string.lower(text)
    t = t:gsub("^%s+", ""):gsub("%s+$", "")
    if t == "" or #t > 60 then return 0 end
    for _, w in ipairs(DENY_LONG) do
        if string.find(t, w, 1, true) then return 0 end
    end
    for _, w in ipairs(DENY_WORD) do
        if wordIn(t, w) then return 0 end
    end
    for _, w in ipairs(ACCEPT_LONG) do
        if string.find(t, w, 1, true) then return 10 end
    end
    for _, w in ipairs(ACCEPT_WORD) do
        if wordIn(t, w) then return 8 end
    end
    for _, w in ipairs(QUEST_LONG) do
        if string.find(t, w, 1, true) then return 4 end
    end
    return 0
end

local SCREEN_ALLOW = { "quest", "dialog", "talk", "npc", "mission", "mision", "dialogue" }

local function screenGuiOf(inst)
    local node = inst
    while node do
        if node:IsA("LayerCollector") then return node end
        node = node.Parent
    end
    return nil
end

local function scanDialogCandidates()
    local list = {}
    local pg = LocalPlayer:FindFirstChild("PlayerGui")
    if not pg then return list end
    for _, d in ipairs(pg:GetDescendants()) do
        if (d:IsA("TextButton") or d:IsA("ImageButton"))
            and not isUnder(d, gui)
            and d.Active
            and isGuiVisible(d)
        then
            local text = d:IsA("TextButton") and d.Text or d.Name
            local sc = scoreDialogButton(text)
            if sc > 0 then
                local screenOk = sc >= 8
                if not screenOk then
                    local sg = screenGuiOf(d)
                    local sname = sg and string.lower(sg.Name) or ""
                    for _, key in ipairs(SCREEN_ALLOW) do
                        if string.find(sname, key, 1, true) then
                            screenOk = true
                            break
                        end
                    end
                end
                local abs, sz = d.AbsolutePosition, d.AbsoluteSize
                if screenOk and sz.X > 4 and sz.Y > 4 and abs.X > -100000 then
                    table.insert(list, { btn = d, score = sc, text = text })
                end
            end
        end
    end
    table.sort(list, function(a, b)
        if a.score ~= b.score then return a.score > b.score end
        return #a.text < #b.text
    end)
    return list
end

local function clickGuiButton(btn)
    if not btn then return false end
    local abs, sz = btn.AbsolutePosition, btn.AbsoluteSize
    local x = abs.X + sz.X * 0.5
    local y = abs.Y + sz.Y * 0.5
    local ok = pcall(function()
        VIM:SendMouseButtonEvent(x, y, 0, true, game, 0)
        task.wait(0.04)
        VIM:SendMouseButtonEvent(x, y, 0, false, game, 0)
    end)
    if ok then return true end
    if type(firesignal) == "function" then
        if pcall(firesignal, btn.MouseButton1Click) then return true end
        if pcall(firesignal, btn.Activated) then return true end
    end
    return pcall(function() btn:Activate() end)
end

local function tryAcceptQuestDialog(maxClicks)
    for _ = 1, 10 do
        if #scanDialogCandidates() > 0 then break end
        task.wait(0.15)
    end

    local lastSig, sameCount, clicks = nil, 0, 0
    for _ = 1, maxClicks do
        local cands = scanDialogCandidates()
        if #cands == 0 then
            task.wait(0.18)
            cands = scanDialogCandidates()
            if #cands == 0 then break end
        end
        local best = cands[1]
        local sig = tostring(best.btn) .. "|" .. best.text
        if sig == lastSig then
            sameCount += 1
            if sameCount >= 2 then break end
        else
            lastSig = sig
            sameCount = 0
        end
        clickGuiButton(best.btn)
        clicks += 1
        task.wait(0.22)
    end
    return clicks
end

local function deriveQuestName(giverName)
    local base = shortGiverName(giverName)
    if base == "" or base == giverName then return nil, nil end
    return base .. "Quest", 1
end

local function acceptQuest(giver)
    if not giver or not giver.Parent then return false end
    local gpos = getModelPos(giver)
    if not gpos then return false end

    teleport(gpos + Vector3.new(0, 2, 3))
    task.wait(0.12)

    local prompt = giver:FindFirstChildWhichIsA("ProximityPrompt", true)
    if prompt then
        firePrompt(prompt)
    else
        local cd = giver:FindFirstChildWhichIsA("ClickDetector", true)
        if cd then fireClickDetector(cd) end
    end
    task.wait(0.20)

    local clicks = tryAcceptQuestDialog(CONFIG.DIALOG_MAX_CLICKS)
    if clicks > 0 then
        State.dialogWorking = true
        return true
    end

    if CONFIG.USE_REMOTE_FALLBACK and not State.dialogWorking then
        local qname, qlvl = deriveQuestName(giver.Name)
        if qname then
            local ok = invokeComm("StartQuest", qname, qlvl)
            if ok then
                State.status = "Misión remota · " .. qname
                return true
            end
        end
    end
    return false
end

local function findEnemy(anchorPos)
    local folder = findFolder(CONFIG.ENEMY_FOLDERS)
    if not folder then return nil end
    local _, _, myRoot = getCharParts()
    local myPos = myRoot and myRoot.Position or anchorPos
    if not myPos then return nil end

    local best, bestDist = nil, (CONFIG.INF_RANGE and math.huge) or CONFIG.FARM_RANGE
    for _, enemy in ipairs(folder:GetChildren()) do
        local hum = enemy:FindFirstChildOfClass("Humanoid")
        if hum and hum.Health > 0 then
            local rootPart = enemy:FindFirstChild("HumanoidRootPart") or enemy.PrimaryPart
            if rootPart then
                local pos = rootPart.Position
                local inZone = true
                if anchorPos and not CONFIG.INF_RANGE then
                    inZone = (pos - anchorPos).Magnitude <= CONFIG.ZONE_RADIUS
                end
                if inZone then
                    local d = (pos - myPos).Magnitude
                    if d < bestDist then
                        best, bestDist = enemy, d
                    end
                end
            end
        end
    end
    return best
end

local function pressAttack()
    local ok = pcall(function()
        VirtualUser:CaptureController()
        VirtualUser:ClickButton1(Vector2.new(0, 0))
    end)
    if not ok and type(mouse1click) == "function" then
        pcall(mouse1click)
    end

    if CONFIG.USE_SKILL_KEYS then
        State.skillCounter += 1
        if State.skillCounter % CONFIG.SKILL_KEY_EVERY == 0 then
            local key = CONFIG.SKILL_KEYS[State.skillIndex]
            State.skillIndex = State.skillIndex % #CONFIG.SKILL_KEYS + 1
            pcall(function()
                VIM:SendKeyEvent(true, key, false, game)
                VIM:SendKeyEvent(false, key, false, game)
            end)
        end
    end
end

local function attackEnemy(enemy)
    local rootPart = enemy
        and (enemy:FindFirstChild("HumanoidRootPart") or enemy.PrimaryPart)
    if not rootPart then return end
    teleport(rootPart.Position + CONFIG.TELEPORT_OFFSET)
    pressAttack()
end

local function equipPreferredTool()
    if CONFIG.AUTO_EQUIP == "" then return end
    local char, hum = getCharParts()
    if not char or not hum then return end
    local needle = string.lower(CONFIG.AUTO_EQUIP)
    local function wanted(tool)
        return tool:IsA("Tool")
            and string.find(string.lower(tool.Name), needle, 1, true) ~= nil
    end
    for _, tool in ipairs(char:GetChildren()) do
        if wanted(tool) then return end
    end
    for _, tool in ipairs(LocalPlayer.Backpack:GetChildren()) do
        if wanted(tool) then
            pcall(function() hum:EquipTool(tool) end)
            return
        end
    end
end

local function farmStep()
    local now = os.clock()
    local giver, anchorPos = nil, nil

    if State.autoQuest then
        giver, anchorPos = resolveAnchor()
        State.anchorGiver = giver
        State.anchorPos = anchorPos
        State.anchorName = giver and giver.Name or nil
        if not giver then
            State.status = "Buscando quest giver..."
            return
        end
    end

    local target = State.target
    if target then
        local hum = target.Parent and target:FindFirstChildOfClass("Humanoid") or nil
        if not target.Parent or not hum or hum.Health <= 0 then
            if State.targetEngaged then
                State.kills += 1
                State.killsSinceAccept += 1
            end
            State.target = nil
            State.targetEngaged = false
            target = nil
        end
    end

    if State.autoQuest and now >= State.nextQuestAllowed then
        local due = State.needAccept
        if not due and State.killsSinceAccept >= CONFIG.QUEST_CHECK_KILLS then
            due = true
        elseif not due and (now - State.lastEnemySeenAt) >= CONFIG.QUEST_CHECK_NO_ENEMY then
            due = true
        end
        if due then
            State.needAccept = false
            State.nextQuestAllowed = now + CONFIG.QUEST_MIN_INTERVAL
            State.status = "Aceptando misión..."
            local ok = acceptQuest(giver)
            State.killsSinceAccept = 0
            State.lastEnemySeenAt = now
            State.target = nil
            State.targetEngaged = false
            if ok then
                State.status = "Misión activa · " .. shortGiverName(giver.Name)
            end
            return
        end
    end

    if not State.target then
        local enemy = findEnemy(anchorPos)
        if enemy then
            State.target = enemy
            State.targetEngaged = true
        else
            State.status = State.autoQuest
                and ("Esperando NPCs · " .. shortGiverName(State.anchorName or "zona"))
                or "Buscando NPCs..."
            return
        end
    end

    local tgt = State.target
    if tgt then
        local hum = tgt.Parent and tgt:FindFirstChildOfClass("Humanoid") or nil
        if hum and hum.Health > 0 then
            State.lastEnemySeenAt = now
            local zone = State.autoQuest and shortGiverName(State.anchorName or "zona") or "libre"
            local inf = CONFIG.INF_RANGE and " · INF RANGE" or ""
            State.status = "Farm · " .. zone .. " · kills " .. tostring(State.kills) .. inf
            attackEnemy(tgt)
        end
    end
end

local function findValueInData(names)
    local data = LocalPlayer:FindFirstChild("Data")
    if not data then return nil end
    local queue = { { data, 0 } }
    local head = 1
    while head <= #queue do
        local inst, depth = queue[head][1], queue[head][2]
        head += 1
        if inst:IsA("ValueBase") then
            local n = inst.Name
            for _, target in ipairs(names) do
                if n == target then
                    local ok, v = pcall(function() return inst.Value end)
                    if ok and type(v) == "number" then return v end
                end
            end
        end
        if depth < 3 then
            for _, ch in ipairs(inst:GetChildren()) do
                table.insert(queue, { ch, depth + 1 })
            end
        end
    end
    return nil
end

local function getPoints()
    return findValueInData({ "Points", "StatPoints", "Point", "SkillPoints" })
end

local function getLevel()
    return findValueInData({ "Level", "Lv" })
end

local STAT_NAMES = {
    ["Melee"]      = { "Melee" },
    ["Defense"]    = { "Defense" },
    ["Sword"]      = { "Sword" },
    ["Gun"]        = { "Gun" },
    ["Blox Fruit"] = { "Blox Fruit", "Demon Fruit", "BloxFruit", "Fruit" },
}

local function addStatPoint(stat)
    local names = STAT_NAMES[stat] or { stat }
    local before = getPoints()
    for _, nm in ipairs(names) do
        local ok = invokeComm("AddPoint", nm, 1)
        if ok and before == nil then return true end
        if ok then
            task.wait(0.03)
            local after = getPoints()
            if after ~= nil and after < before then return true end
        end
    end
    return false
end

local function statsStep()
    local points = getPoints()
    local level = getLevel()
    if level and State.lastLevel == nil then State.lastLevel = level end

    if points == nil then
        if level and State.lastLevel and level > State.lastLevel then
            local gained = math.min((level - State.lastLevel) * 3, CONFIG.MAX_POINTS_PER_TICK)
            local mode = CONFIG.STAT_MODES[State.statMode] or "Melee"
            for _ = 1, gained do
                local stat = mode
                if mode == "Reparto" then
                    local list = CONFIG.BALANCED_STATS
                    stat = list[State.balancedIndex]
                    State.balancedIndex = State.balancedIndex % #list + 1
                end
                invokeComm("AddPoint", (STAT_NAMES[stat] or { stat })[1], 1)
                task.wait(0.03)
            end
        end
        if level then State.lastLevel = level end
        return
    end

    if points <= 0 then return end

    local mode = CONFIG.STAT_MODES[State.statMode] or "Melee"
    local limit = math.min(points, CONFIG.MAX_POINTS_PER_TICK)
    local allocated = 0
    while allocated < limit do
        local stat = mode
        if mode == "Reparto" then
            local list = CONFIG.BALANCED_STATS
            stat = list[State.balancedIndex]
            State.balancedIndex = State.balancedIndex % #list + 1
        end
        if not addStatPoint(stat) then break end
        allocated += 1
        task.wait(0.02)
    end
    if allocated > 0 then
        State.status = "Auto Stats +" .. allocated .. " · " .. mode
    end
end

local function findFruit()
    local folder = findFolder(CONFIG.FRUIT_FOLDERS)
    if not folder then return nil end
    for _, fruit in ipairs(folder:GetChildren()) do
        local handle = fruit:FindFirstChild("Handle")
        if not handle and fruit:IsA("BasePart") then handle = fruit end
        if handle and handle:IsA("BasePart") then
            return fruit, handle.Position
        end
    end
    return nil
end

local function collectNearby()
    local root = getRoot()
    if not root then return end
    local origin = root.Position

    local models = {}
    local function consider(m)
        if not m or not m:IsA("Model") then return end
        if m:FindFirstChildOfClass("Humanoid") then return end
        local ok, pivot = pcall(function() return m:GetPivot() end)
        if ok and pivot and (pivot.Position - origin).Magnitude <= CONFIG.AUTO_COLLECT_RADIUS then
            table.insert(models, m)
        end
    end

    local folders = {}
    local fruitFolder = findFolder(CONFIG.FRUIT_FOLDERS)
    if fruitFolder then table.insert(folders, fruitFolder) end
    for _, name in ipairs({ "Chests", "Drops" }) do
        local f = workspace:FindFirstChild(name)
        if f then table.insert(folders, f) end
    end
    for _, folder in ipairs(folders) do
        for _, child in ipairs(folder:GetChildren()) do
            consider(child)
        end
    end
    for _, child in ipairs(workspace:GetChildren()) do
        if child:IsA("Model") and not child:FindFirstChildOfClass("Humanoid") then
            local low = string.lower(child.Name)
            if string.find(low, "chest", 1, true) or string.find(low, "drop", 1, true) then
                consider(child)
            end
        end
    end

    for _, model in ipairs(models) do
        local prompt = model:FindFirstChildWhichIsA("ProximityPrompt", true)
        if prompt and prompt.Enabled then
            local ok, pivot = pcall(function() return model:GetPivot() end)
            if ok and pivot then
                teleport(pivot.Position + CONFIG.TELEPORT_OFFSET)
                task.wait(0.1)
                firePrompt(prompt)
            end
        end
    end
end

local function startWorkers()
    task.spawn(function()
        while State.running do
            if State.farm then
                pcall(farmStep)
                if os.clock() - State.lastToolCheck > 4 then
                    State.lastToolCheck = os.clock()
                    pcall(equipPreferredTool)
                end
                task.wait(CONFIG.FARM_TICK)
            else
                task.wait(0.1)
            end
        end
    end)

    task.spawn(function()
        while State.running do
            if State.autoStats then
                pcall(statsStep)
                task.wait(0.5)
            else
                task.wait(0.2)
            end
        end
    end)

    task.spawn(function()
        while State.running do
            if State.fruit then
                local fruit, pos = findFruit()
                if fruit and pos then
                    local id = fruit.Name
                        .. ":" .. tostring(math.floor(pos.X))
                        .. ":" .. tostring(math.floor(pos.Z))
                    if id == State.lastFruitId then
                        State.fruitStuck += 1
                    else
                        State.lastFruitId = id
                        State.fruitStuck = 0
                    end
                    if State.fruitStuck > CONFIG.FRUIT_STUCK_LIMIT then
                        task.wait(CONFIG.FRUIT_SCAN_INTERVAL)
                    else
                        teleport(pos + CONFIG.TELEPORT_OFFSET)
                        task.wait(0.15)
                        local prompt = fruit:FindFirstChildWhichIsA("ProximityPrompt", true)
                        if prompt then firePrompt(prompt) end
                        task.wait(0.35)
                    end
                else
                    State.lastFruitId = nil
                    State.fruitStuck = 0
                    task.wait(CONFIG.FRUIT_SCAN_INTERVAL)
                end
            else
                State.lastFruitId = nil
                State.fruitStuck = 0
                task.wait(0.2)
            end
        end
    end)

    task.spawn(function()
        while State.running do
            if State.collect then
                pcall(collectNearby)
                task.wait(CONFIG.AUTO_COLLECT_INTERVAL)
            else
                task.wait(0.2)
            end
        end
    end)
end

local C = {
    panel  = Color3.fromRGB(20, 22, 30),
    card   = Color3.fromRGB(27, 29, 39),
    card2  = Color3.fromRGB(34, 37, 50),
    off    = Color3.fromRGB(38, 41, 54),
    on     = Color3.fromRGB(30, 145, 92),
    red    = Color3.fromRGB(228, 32, 36),
    text   = Color3.fromRGB(238, 240, 246),
    sub    = Color3.fromRGB(152, 158, 174),
    stroke = Color3.fromRGB(58, 62, 82),
    dark   = Color3.fromRGB(42, 42, 48),
}

local function createGui()
    local sg = Instance.new("ScreenGui")
    sg.Name = "NoPalaFullScriptsGui"
    sg.ResetOnSpawn = false
    sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    sg.DisplayOrder = 999
    pcall(function()
        if syn and syn.protect_gui then syn.protect_gui(sg) end
    end)
    local parent = nil
    pcall(function()
        if gethui then parent = gethui() end
    end)
    if not parent then
        pcall(function()
            local cg = game:GetService("CoreGui")
            sg.Parent = cg
            if sg.Parent == cg then parent = cg end
        end)
    end
    if not parent then
        parent = LocalPlayer:WaitForChild("PlayerGui")
    end
    sg.Parent = parent
    return sg
end

local function buildLogo(parent, sizePx, alpha, px, py)
    local root = Instance.new("Frame")
    root.Name = "NoPalaLogo"
    root.Size = UDim2.fromOffset(sizePx, sizePx)
    root.AnchorPoint = Vector2.new(0.5, 0.5)
    root.Position = UDim2.fromScale(px or 0.5, py or 0.5)
    root.BackgroundTransparency = 1
    root.BorderSizePixel = 0
    root.Parent = parent

    local z = 1
    local function part(props)
        local f = Instance.new("Frame")
        f.BorderSizePixel = 0
        f.BackgroundTransparency = alpha
        f.ZIndex = z
        z += 1
        for k, v in pairs(props) do
            if k ~= "Corner" and k ~= "Stroke"
                and k ~= "StrokeThickness" and k ~= "StrokeTransparency"
            then
                f[k] = v
            end
        end
        if props.Corner then
            local c = Instance.new("UICorner")
            c.CornerRadius = props.Corner
            c.Parent = f
        end
        if props.Stroke then
            local s = Instance.new("UIStroke")
            s.Color = props.Stroke
            s.Thickness = props.StrokeThickness or 2
            s.Transparency = props.StrokeTransparency or alpha
            s.Parent = f
        end
        f.Parent = root
        return f
    end

    local function sp(x, y) return UDim2.fromScale(x, y) end

    part({
        Size = UDim2.fromScale(0.20, 0.16),
        Position = sp(0.73, 0.27),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Rotation = 45,
        BackgroundTransparency = 1,
        Corner = UDim.new(0.4, 0),
        Stroke = C.dark,
        StrokeThickness = math.max(1.5, sizePx * 0.05),
    })
    part({
        Size = UDim2.fromScale(0.065, 0.64),
        Position = sp(0.5, 0.5),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Rotation = 45,
        BackgroundColor3 = C.dark,
    })
    part({
        Size = UDim2.fromScale(0.25, 0.30),
        Position = sp(0.265, 0.735),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Rotation = 45,
        BackgroundColor3 = C.dark,
        Corner = UDim.new(0.28, 0),
    })
    part({
        Size = UDim2.fromScale(0.86, 0.86),
        Position = sp(0.5, 0.5),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1,
        Corner = UDim.new(0.5, 0),
        Stroke = C.red,
        StrokeThickness = math.max(2, sizePx * 0.08),
    })
    part({
        Size = UDim2.fromScale(1.04, 0.085),
        Position = sp(0.5, 0.5),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Rotation = 45,
        BackgroundColor3 = C.red,
    })
    return root
end

gui = createGui()

local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.Size = UDim2.fromOffset(312, 404)
panel.Position = UDim2.new(0, 14, 0, 60)
panel.BackgroundColor3 = C.panel
panel.BackgroundTransparency = 0.03
panel.BorderSizePixel = 0
panel.ClipsDescendants = true
panel.Active = true
panel.Parent = gui

local pCorner = Instance.new("UICorner")
pCorner.CornerRadius = UDim.new(0, 16)
pCorner.Parent = panel
local pStroke = Instance.new("UIStroke")
pStroke.Color = C.stroke
pStroke.Thickness = 1.2
pStroke.Transparency = 0.35
pStroke.Parent = panel

local wmHolder = Instance.new("Frame")
wmHolder.Size = UDim2.fromScale(1, 1)
wmHolder.BackgroundTransparency = 1
wmHolder.ZIndex = 1
wmHolder.Parent = panel
buildLogo(wmHolder, 238, 0.93, 0.5, 0.55)

local header = Instance.new("Frame")
header.Name = "Header"
header.Size = UDim2.new(1, 0, 0, 60)
header.BackgroundTransparency = 1
header.Active = true
header.ZIndex = 3
header.Parent = panel

local logoBox = Instance.new("Frame")
logoBox.Size = UDim2.fromOffset(44, 44)
logoBox.Position = UDim2.fromOffset(12, 8)
logoBox.BackgroundColor3 = Color3.fromRGB(246, 246, 248)
logoBox.BorderSizePixel = 0
logoBox.ZIndex = 4
logoBox.Parent = header
local logoCorner = Instance.new("UICorner")
logoCorner.CornerRadius = UDim.new(0, 11)
logoCorner.Parent = logoBox
local logoPad = Instance.new("Frame")
logoPad.Size = UDim2.fromScale(0.82, 0.82)
logoPad.Position = UDim2.fromScale(0.5, 0.5)
logoPad.AnchorPoint = Vector2.new(0.5, 0.5)
logoPad.BackgroundTransparency = 1
logoPad.ZIndex = 5
logoPad.Parent = logoBox
buildLogo(logoPad, 35, 0)

local title = Instance.new("TextLabel")
title.Size = UDim2.fromOffset(190, 26)
title.Position = UDim2.fromOffset(62, 9)
title.BackgroundTransparency = 1
title.Text = "no a la pala"
title.Font = Enum.Font.GothamBlack
title.TextSize = 19
title.TextColor3 = C.text
title.TextXAlignment = Enum.TextXAlignment.Left
title.ZIndex = 4
title.Parent = header

local subtitle = Instance.new("TextLabel")
subtitle.Size = UDim2.fromOffset(190, 16)
subtitle.Position = UDim2.fromOffset(63, 33)
subtitle.BackgroundTransparency = 1
subtitle.Text = "FULL SCRIPTS"
subtitle.Font = Enum.Font.GothamBold
subtitle.TextSize = 12
subtitle.TextColor3 = C.red
subtitle.TextXAlignment = Enum.TextXAlignment.Left
subtitle.ZIndex = 4
subtitle.Parent = header

local minBtn = Instance.new("TextButton")
minBtn.Name = "Minimize"
minBtn.Size = UDim2.fromOffset(30, 30)
minBtn.Position = UDim2.new(1, -40, 0, 15)
minBtn.BackgroundColor3 = C.card2
minBtn.BorderSizePixel = 0
minBtn.AutoButtonColor = false
minBtn.Text = "-"
minBtn.TextColor3 = C.text
minBtn.Font = Enum.Font.GothamBold
minBtn.TextSize = 22
minBtn.ZIndex = 5
minBtn.Parent = header
local minCorner = Instance.new("UICorner")
minCorner.CornerRadius = UDim.new(0, 8)
minCorner.Parent = minBtn

local statusBg = Instance.new("Frame")
statusBg.Size = UDim2.new(1, -28, 0, 28)
statusBg.Position = UDim2.fromOffset(14, 66)
statusBg.BackgroundColor3 = C.card
statusBg.BorderSizePixel = 0
statusBg.ZIndex = 3
statusBg.Parent = panel
local sbCorner = Instance.new("UICorner")
sbCorner.CornerRadius = UDim.new(0, 8)
sbCorner.Parent = statusBg

local dot = Instance.new("Frame")
dot.Size = UDim2.fromOffset(8, 8)
dot.Position = UDim2.new(0, 10, 0.5, -4)
dot.BackgroundColor3 = C.red
dot.BorderSizePixel = 0
dot.ZIndex = 4
dot.Parent = statusBg
local dotCorner = Instance.new("UICorner")
dotCorner.CornerRadius = UDim.new(1, 0)
dotCorner.Parent = dot

local statusLabel = Instance.new("TextLabel")
statusLabel.Size = UDim2.new(1, -34, 1, 0)
statusLabel.Position = UDim2.fromOffset(26, 0)
statusLabel.BackgroundTransparency = 1
statusLabel.Text = "Listo"
statusLabel.TextColor3 = C.sub
statusLabel.Font = Enum.Font.Gotham
statusLabel.TextSize = 12
statusLabel.TextXAlignment = Enum.TextXAlignment.Left
statusLabel.TextTruncate = Enum.TextTruncate.AtEnd
statusLabel.ZIndex = 4
statusLabel.Parent = statusBg

local buttonEntries = {}
local refreshUi

local function styleToggle(b, on)
    b.BackgroundColor3 = on and C.on or C.off
    b.TextColor3 = Color3.fromRGB(255, 255, 255)
end

local function makeButton(props)
    local b = Instance.new("TextButton")
    b.Name = props.id or props.text
    b.Size = props.size
    b.Position = props.pos
    b.BackgroundColor3 = C.off
    b.BorderSizePixel = 0
    b.AutoButtonColor = false
    b.Text = props.text
    b.TextColor3 = C.text
    b.Font = Enum.Font.GothamBold
    b.TextSize = props.textSize or 13
    b.TextTruncate = Enum.TextTruncate.AtEnd
    b.ZIndex = 4
    b.Parent = panel
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, props.radius or 10)
    c.Parent = b
    if props.outline then
        local s = Instance.new("UIStroke")
        s.Color = C.stroke
        s.Thickness = 1
        s.Transparency = 0.25
        s.Parent = b
    end
    b.Activated:Connect(function()
        if props.onClick then props.onClick() end
        if refreshUi then refreshUi() end
    end)
    table.insert(buttonEntries, { btn = b, update = props.update })
    return b
end

makeButton({
    id = "AutoFarm",
    text = "AUTO FARM",
    size = UDim2.new(1, -28, 0, 42),
    pos = UDim2.fromOffset(14, 102),
    textSize = 15,
    radius = 12,
    onClick = function()
        State.farm = not State.farm
        if State.farm then
            State.needAccept = true
            State.nextQuestAllowed = 0
            State.lastEnemySeenAt = os.clock()
            State.status = "Auto Farm encendido"
        else
            State.target = nil
            State.targetEngaged = false
            State.status = "Auto Farm apagado"
        end
    end,
    update = function(b)
        b.Text = State.farm and "AUTO FARM  ·  ON" or "AUTO FARM  ·  OFF"
        styleToggle(b, State.farm)
    end,
})

makeButton({
    id = "AutoQuest",
    size = UDim2.fromOffset(138, 38),
    pos = UDim2.fromOffset(14, 152),
    textSize = 12,
    outline = true,
    text = "AUTO QUEST",
    onClick = function()
        State.autoQuest = not State.autoQuest
        State.needAccept = State.autoQuest
        State.nextQuestAllowed = 0
        State.lastEnemySeenAt = os.clock()
        State.killsSinceAccept = 0
        State.target = nil
        State.targetEngaged = false
        State.status = State.autoQuest and "Auto Quest encendido" or "Auto Quest apagado"
    end,
    update = function(b)
        b.Text = State.autoQuest and "AUTO QUEST · ON" or "AUTO QUEST · OFF"
        styleToggle(b, State.autoQuest)
    end,
})

makeButton({
    id = "AutoStats",
    size = UDim2.fromOffset(138, 38),
    pos = UDim2.fromOffset(160, 152),
    textSize = 12,
    outline = true,
    text = "AUTO STATS",
    onClick = function()
        State.autoStats = not State.autoStats
        State.status = State.autoStats and "Auto Stats encendido" or "Auto Stats apagado"
    end,
    update = function(b)
        b.Text = State.autoStats and "AUTO STATS · ON" or "AUTO STATS · OFF"
        styleToggle(b, State.autoStats)
    end,
})

makeButton({
    id = "Zone",
    size = UDim2.new(1, -28, 0, 34),
    pos = UDim2.fromOffset(14, 198),
    textSize = 12,
    outline = true,
    text = "ZONA · Auto   >",
    onClick = function()
        refreshGivers(true)
        local options = { "Auto" }
        for _, n in ipairs(State.giverNames) do
            table.insert(options, n)
        end
        local idx = 1
        for i, n in ipairs(options) do
            if n == State.zoneChoice then idx = i break end
        end
        State.zoneChoice = options[idx % #options + 1]
        State.anchorGiver = nil
        State.anchorPos = nil
        State.needAccept = true
        State.killsSinceAccept = 0
        State.nextQuestAllowed = 0
        State.lastEnemySeenAt = os.clock()
        State.target = nil
        State.targetEngaged = false
        State.status = "Zona: " .. (State.zoneChoice == "Auto" and "Auto" or shortGiverName(State.zoneChoice))
    end,
    update = function(b)
        local label = State.zoneChoice == "Auto" and "Auto" or shortGiverName(State.zoneChoice)
        b.Text = "ZONA · " .. label .. "   >"
    end,
})

makeButton({
    id = "StatMode",
    size = UDim2.new(1, -28, 0, 34),
    pos = UDim2.fromOffset(14, 238),
    textSize = 12,
    outline = true,
    text = "STATS · Melee",
    onClick = function()
        State.statMode = State.statMode % #CONFIG.STAT_MODES + 1
        State.status = "Stat objetivo: " .. CONFIG.STAT_MODES[State.statMode]
    end,
    update = function(b)
        b.Text = "STATS · " .. (CONFIG.STAT_MODES[State.statMode] or "Melee")
    end,
})

makeButton({
    id = "AutoCollect",
    size = UDim2.fromOffset(138, 38),
    pos = UDim2.fromOffset(14, 280),
    textSize = 12,
    outline = true,
    text = "AUTO COLLECT",
    onClick = function()
        State.collect = not State.collect
        State.status = State.collect and "Auto Collect encendido" or "Auto Collect apagado"
    end,
    update = function(b)
        b.Text = State.collect and "COLLECT · ON" or "COLLECT · OFF"
        styleToggle(b, State.collect)
    end,
})

makeButton({
    id = "FruitFinder",
    size = UDim2.fromOffset(138, 38),
    pos = UDim2.fromOffset(160, 280),
    textSize = 12,
    outline = true,
    text = "FRUIT FINDER",
    onClick = function()
        State.fruit = not State.fruit
        State.lastFruitId = nil
        State.fruitStuck = 0
        State.status = State.fruit and "Fruit Finder encendido" or "Fruit Finder apagado"
    end,
    update = function(b)
        b.Text = State.fruit and "FRUIT FINDER · ON" or "FRUIT FINDER · OFF"
        styleToggle(b, State.fruit)
    end,
})

makeButton({
    id = "InfRange",
    size = UDim2.new(1, -28, 0, 34),
    pos = UDim2.fromOffset(14, 326),
    textSize = 12,
    outline = true,
    text = "INF RANGE · ON",
    onClick = function()
        CONFIG.INF_RANGE = not CONFIG.INF_RANGE
        State.target = nil
        State.targetEngaged = false
        State.status = CONFIG.INF_RANGE and "Inf Range encendido" or "Inf Range apagado"
    end,
    update = function(b)
        b.Text = CONFIG.INF_RANGE and "INF RANGE · ON" or "INF RANGE · OFF"
        styleToggle(b, CONFIG.INF_RANGE)
    end,
})

local footer = Instance.new("TextLabel")
footer.Size = UDim2.new(1, -28, 0, 18)
footer.Position = UDim2.fromOffset(14, 372)
footer.BackgroundTransparency = 1
footer.Text = "delta · madium · real"
footer.Font = Enum.Font.Gotham
footer.TextSize = 11
footer.TextColor3 = Color3.fromRGB(118, 124, 142)
footer.TextXAlignment = Enum.TextXAlignment.Center
footer.ZIndex = 3
footer.Parent = panel

refreshUi = function()
    if not State.running then return end
    for _, e in ipairs(buttonEntries) do
        if e.update then e.update(e.btn) end
    end
    statusLabel.Text = State.status
end

local floatBtn = Instance.new("TextButton")
floatBtn.Name = "OpenMenu"
floatBtn.Size = UDim2.fromOffset(52, 52)
floatBtn.Position = UDim2.new(0, 14, 0, 60)
floatBtn.BackgroundColor3 = C.panel
floatBtn.BackgroundTransparency = 0.03
floatBtn.BorderSizePixel = 0
floatBtn.AutoButtonColor = false
floatBtn.Text = ""
floatBtn.Visible = false
floatBtn.ZIndex = 6
floatBtn.Parent = gui

local fc = Instance.new("UICorner")
fc.CornerRadius = UDim.new(0.5, 0)
fc.Parent = floatBtn
local fs = Instance.new("UIStroke")
fs.Color = C.red
fs.Thickness = 2.5
fs.Parent = floatBtn
for i = 1, 3 do
    local bar = Instance.new("Frame")
    bar.Size = UDim2.fromOffset(22, 3)
    bar.AnchorPoint = Vector2.new(0.5, 0.5)
    bar.Position = UDim2.new(0.5, 0, 0.5, (i - 2) * 7)
    bar.BackgroundColor3 = C.text
    bar.BorderSizePixel = 0
    local bc = Instance.new("UICorner")
    bc.CornerRadius = UDim.new(1, 0)
    bc.Parent = bar
    bar.Parent = floatBtn
end

local panelScale = Instance.new("UIScale")
panelScale.Parent = panel
local floatScale = Instance.new("UIScale")
floatScale.Parent = floatBtn

local uiScale = 1
local function updateScale()
    local cam = workspace.CurrentCamera
    local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
    local s = math.min(1, math.min(vp.X / 360, vp.Y / 480))
    s = math.max(0.66, s)
    if s ~= uiScale then
        uiScale = s
        panelScale.Scale = s
        floatScale.Scale = s
    end
end
updateScale()

local function closeMenu()
    panel.Visible = false
    floatBtn.Position = UDim2.new(0, panel.Position.X.Offset, 0, panel.Position.Y.Offset)
    floatBtn.Visible = true
end

local function openMenu()
    panel.Visible = true
    floatBtn.Visible = false
end

minBtn.Activated:Connect(closeMenu)
floatBtn.Activated:Connect(function()
    if floatBtn.Visible then openMenu() end
end)

local function makeDraggable(handle, target, getSize, onTap)
    local dragActive, moved = false, false
    local startInput, startPos = nil, nil

    handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch
        then
            dragActive = true
            moved = false
            startInput = input.Position
            startPos = target.Position
        end
    end)

    UIS.InputChanged:Connect(function(input)
        if not dragActive then return end
        if input.UserInputType ~= Enum.UserInputType.MouseMovement
            and input.UserInputType ~= Enum.UserInputType.Touch
        then return end
        local delta = input.Position - startInput
        if not moved and (math.abs(delta.X) > 6 or math.abs(delta.Y) > 6) then
            moved = true
        end
        if moved then
            local w, h = getSize()
            local cam = workspace.CurrentCamera
            local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
            local px = math.clamp(startPos.X.Offset + delta.X, -w * 0.5, vp.X - w * 0.5)
            local py = math.clamp(startPos.Y.Offset + delta.Y, 0, vp.Y - h * 0.5)
            target.Position = UDim2.new(0, px, 0, py)
        end
    end)

    UIS.InputEnded:Connect(function(input)
        if not dragActive then return end
        if input.UserInputType ~= Enum.UserInputType.MouseButton1
            and input.UserInputType ~= Enum.UserInputType.Touch
        then return end
        dragActive = false
        if not moved and onTap then onTap() end
    end)
end

makeDraggable(header, panel, function()
    return 312 * uiScale, 404 * uiScale
end)

makeDraggable(floatBtn, floatBtn, function()
    return 52 * uiScale, 52 * uiScale
end, openMenu)

LocalPlayer.Idled:Connect(function()
    pcall(function()
        VirtualUser:CaptureController()
        VirtualUser:ClickButton2(Vector2.new())
    end)
end)

Env.NoPalaFullScripts.Destroy = function()
    State.running = false
    State.farm = false
    State.autoStats = false
    State.collect = false
    State.fruit = false
    pcall(function() gui:Destroy() end)
end

startWorkers()
refreshUi()

task.spawn(function()
    while State.running do
        pcall(refreshUi)
        pcall(updateScale)
        task.wait(0.25)
    end
end)

