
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
    STAY_ABOVE             = true,
    FARM_HEIGHT            = 16,
    FARM_TICK              = 0.08,
    USE_SKILL_KEYS         = true,
    SKILL_KEYS             = { "Z", "X", "C", "V", "F" },
    SKILL_KEY_EVERY        = 4,
    AUTO_COMBAT            = true,
    COMBAT_TOOL            = "Combat",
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

    payloadTool        = nil,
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

local function teleport(position, lookAt)
    local _, hum, hrp = getCharParts()
    if not hrp or not hum or hum.Health <= 0 then return false end
    hrp.Velocity = Vector3.zero
    if lookAt then
        local ok = pcall(function()
            hrp.CFrame = CFrame.lookAt(position, lookAt)
        end)
        if ok then return true end
    end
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
    local targetPos = rootPart.Position
    local offset = CONFIG.STAY_ABOVE
        and Vector3.new(0, CONFIG.FARM_HEIGHT, 0)
        or CONFIG.TELEPORT_OFFSET
    teleport(targetPos + offset, targetPos)
    pressAttack()
end

local function equipCombat()
    local char, hum = getCharParts()
    if not char or not hum then return false end

    local function matches(tool, needle)
        return needle ~= ""
            and string.find(string.lower(tool.Name), string.lower(needle), 1, true) ~= nil
    end

    local function wanted(tool)
        if not tool:IsA("Tool") then return false end
        if matches(tool, CONFIG.COMBAT_TOOL) then return true end
        if matches(tool, CONFIG.AUTO_EQUIP) then return true end
        return false
    end

    for _, tool in ipairs(char:GetChildren()) do
        if wanted(tool) then return true end
    end

    local firstTool, preferred = nil, nil
    for _, tool in ipairs(LocalPlayer.Backpack:GetChildren()) do
        if tool:IsA("Tool") then
            firstTool = firstTool or tool
            if not preferred and wanted(tool) then preferred = tool end
        end
    end

    local pick = preferred
    if not pick and CONFIG.AUTO_COMBAT then pick = firstTool end
    if not pick then return false end

    local ok = pcall(function() hum:EquipTool(pick) end)
    if ok then
        State.payloadTool = pick.Name
        State.status = "Combate equipado · " .. pick.Name
    end
    return ok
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
                if os.clock() - State.lastToolCheck > 2.5 then
                    State.lastToolCheck = os.clock()
                    pcall(equipCombat)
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
    panel  = Color3.fromRGB(13, 15, 22),
    panel2 = Color3.fromRGB(23, 27, 39),
    card   = Color3.fromRGB(25, 29, 41),
    card2  = Color3.fromRGB(35, 40, 56),
    off    = Color3.fromRGB(48, 53, 70),
    on     = Color3.fromRGB(40, 196, 125),
    red    = Color3.fromRGB(234, 48, 54),
    coral  = Color3.fromRGB(255, 104, 86),
    text   = Color3.fromRGB(244, 246, 252),
    sub    = Color3.fromRGB(148, 156, 178),
    stroke = Color3.fromRGB(58, 64, 86),
    dark   = Color3.fromRGB(38, 41, 50),
    green  = Color3.fromRGB(52, 211, 153),
    amber  = Color3.fromRGB(245, 181, 68),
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

local TweenService = game:GetService("TweenService")
local PANEL_W, PANEL_H = 336, 584
local uiScale = 1
local refreshUi

local function seq2(c1, c2)
    return ColorSequence.new({
        ColorSequenceKeypoint.new(0, c1),
        ColorSequenceKeypoint.new(1, c2),
    })
end

local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.Size = UDim2.fromOffset(PANEL_W, PANEL_H)
panel.Position = UDim2.new(0, 16, 0, 48)
panel.BackgroundColor3 = C.panel
panel.BorderSizePixel = 0
panel.ClipsDescendants = true
panel.Active = true
panel.Parent = gui

local pCorner = Instance.new("UICorner")
pCorner.CornerRadius = UDim.new(0, 18)
pCorner.Parent = panel
local pStroke = Instance.new("UIStroke")
pStroke.Color = Color3.fromRGB(62, 70, 96)
pStroke.Thickness = 1.2
pStroke.Transparency = 0.25
pStroke.Parent = panel
local pGradient = Instance.new("UIGradient")
pGradient.Rotation = 90
pGradient.Color = seq2(Color3.fromRGB(17, 20, 30), Color3.fromRGB(10, 12, 19))
pGradient.Parent = panel

local wmHolder = Instance.new("Frame")
wmHolder.Size = UDim2.fromScale(1, 1)
wmHolder.BackgroundTransparency = 1
wmHolder.ZIndex = 1
wmHolder.Parent = panel
buildLogo(wmHolder, 286, 0.955, 0.82, 0.8)

local header = Instance.new("Frame")
header.Name = "Header"
header.Size = UDim2.new(1, 0, 0, 66)
header.BackgroundTransparency = 1
header.Active = true
header.ZIndex = 4
header.Parent = panel

local logoBox = Instance.new("Frame")
logoBox.Size = UDim2.fromOffset(44, 44)
logoBox.Position = UDim2.fromOffset(14, 11)
logoBox.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
logoBox.BorderSizePixel = 0
logoBox.ZIndex = 5
logoBox.Parent = header
local logoCorner = Instance.new("UICorner")
logoCorner.CornerRadius = UDim.new(0, 12)
logoCorner.Parent = logoBox
local logoGrad = Instance.new("UIGradient")
logoGrad.Rotation = 90
logoGrad.Color = seq2(Color3.fromRGB(255, 255, 255), Color3.fromRGB(222, 228, 244))
logoGrad.Parent = logoBox
local logoPad = Instance.new("Frame")
logoPad.Size = UDim2.fromScale(0.8, 0.8)
logoPad.Position = UDim2.fromScale(0.5, 0.5)
logoPad.AnchorPoint = Vector2.new(0.5, 0.5)
logoPad.BackgroundTransparency = 1
logoPad.ZIndex = 6
logoPad.Parent = logoBox
buildLogo(logoPad, 34, 0)

local title = Instance.new("TextLabel")
title.Size = UDim2.fromOffset(190, 22)
title.Position = UDim2.fromOffset(68, 12)
title.BackgroundTransparency = 1
title.Text = "NO A LA PALA"
title.Font = Enum.Font.GothamBlack
title.TextSize = 17
title.TextColor3 = C.text
title.TextXAlignment = Enum.TextXAlignment.Left
title.ZIndex = 5
title.Parent = header

local subtitle = Instance.new("TextLabel")
subtitle.Size = UDim2.fromOffset(190, 18)
subtitle.Position = UDim2.fromOffset(69, 34)
subtitle.BackgroundTransparency = 1
subtitle.Text = "FULL SCRIPTS  ·  BLOX FRUITS"
subtitle.Font = Enum.Font.GothamBold
subtitle.TextSize = 10
subtitle.TextColor3 = C.coral
subtitle.TextXAlignment = Enum.TextXAlignment.Left
subtitle.ZIndex = 5
subtitle.Parent = header

local minBtn = Instance.new("TextButton")
minBtn.Name = "Minimize"
minBtn.Size = UDim2.fromOffset(32, 32)
minBtn.Position = UDim2.new(1, -44, 0, 17)
minBtn.BackgroundColor3 = Color3.fromRGB(31, 36, 51)
minBtn.BorderSizePixel = 0
minBtn.AutoButtonColor = false
minBtn.Text = "–"
minBtn.TextColor3 = C.text
minBtn.Font = Enum.Font.GothamBold
minBtn.TextSize = 20
minBtn.ZIndex = 6
minBtn.Parent = header
local minCorner = Instance.new("UICorner")
minCorner.CornerRadius = UDim.new(0, 10)
minCorner.Parent = minBtn
local minStroke = Instance.new("UIStroke")
minStroke.Color = C.stroke
minStroke.Thickness = 1
minStroke.Transparency = 0.35
minStroke.Parent = minBtn

local div1 = Instance.new("Frame")
div1.Size = UDim2.new(1, -28, 0, 1)
div1.Position = UDim2.fromOffset(14, 66)
div1.BackgroundColor3 = Color3.fromRGB(48, 54, 74)
div1.BackgroundTransparency = 0.35
div1.BorderSizePixel = 0
div1.ZIndex = 4
div1.Parent = panel

local refreshList = {}

local function makeSwitch(parent, getter, anchorPos, small)
    local tw, th = small and 38 or 46, small and 22 or 26
    local track = Instance.new("Frame")
    track.Name = "Switch"
    track.Size = UDim2.fromOffset(tw, th)
    track.Position = anchorPos
    track.AnchorPoint = Vector2.new(0, 0.5)
    track.BackgroundColor3 = C.off
    track.BorderSizePixel = 0
    track.ZIndex = 3
    track.Parent = parent
    local tc = Instance.new("UICorner")
    tc.CornerRadius = UDim.new(1, 0)
    tc.Parent = track

    local ks = th - 6
    local knob = Instance.new("Frame")
    knob.Name = "Knob"
    knob.Size = UDim2.fromOffset(ks, ks)
    knob.Position = UDim2.fromOffset(3, 3)
    knob.BackgroundColor3 = Color3.fromRGB(178, 186, 208)
    knob.BorderSizePixel = 0
    knob.ZIndex = 4
    knob.Parent = track
    local kc = Instance.new("UICorner")
    kc.CornerRadius = UDim.new(1, 0)
    kc.Parent = knob

    local current = nil
    local function update(state)
        state = state and true or false
        if state == current then return end
        if current == nil then
            track.BackgroundColor3 = state and C.on or C.off
            knob.BackgroundColor3 = state and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(178, 186, 208)
            knob.Position = state
                and UDim2.new(1, -(ks + 3), 0, 3)
                or UDim2.fromOffset(3, 3)
            current = state
            return
        end
        current = state
        local info = TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
        TweenService:Create(track, info, {
            BackgroundColor3 = state and C.on or C.off,
        }):Play()
        TweenService:Create(knob, info, {
            Position = state and UDim2.new(1, -(ks + 3), 0, 3) or UDim2.fromOffset(3, 3),
            BackgroundColor3 = state and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(178, 186, 208),
        }):Play()
    end

    return { track = track, knob = knob, update = update }
end

local function buildFarmCard()
    local card = Instance.new("TextButton")
    card.Name = "AutoFarm"
    card.Size = UDim2.fromOffset(PANEL_W - 32, 88)
    card.Position = UDim2.fromOffset(16, 76)
    card.BackgroundColor3 = C.card
    card.BorderSizePixel = 0
    card.AutoButtonColor = false
    card.Text = ""
    card.ZIndex = 3
    card.Parent = panel
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 14)
    corner.Parent = card
    local grad = Instance.new("UIGradient")
    grad.Rotation = 20
    grad.Color = seq2(C.card, C.card2)
    grad.Parent = card
    local stroke = Instance.new("UIStroke")
    stroke.Color = C.stroke
    stroke.Thickness = 1
    stroke.Transparency = 0.35
    stroke.Parent = card

    local accent = Instance.new("Frame")
    accent.Size = UDim2.fromOffset(4, 56)
    accent.Position = UDim2.fromOffset(14, 16)
    accent.BackgroundColor3 = C.stroke
    accent.BorderSizePixel = 0
    accent.ZIndex = 4
    accent.Parent = card
    local accentCorner = Instance.new("UICorner")
    accentCorner.CornerRadius = UDim.new(1, 0)
    accentCorner.Parent = accent

    local name = Instance.new("TextLabel")
    name.Size = UDim2.fromOffset(172, 24)
    name.Position = UDim2.fromOffset(28, 14)
    name.BackgroundTransparency = 1
    name.Text = "AUTO FARM"
    name.Font = Enum.Font.GothamBlack
    name.TextSize = 15
    name.TextColor3 = C.text
    name.TextXAlignment = Enum.TextXAlignment.Left
    name.ZIndex = 4
    name.Parent = card

    local sub = Instance.new("TextLabel")
    sub.Size = UDim2.fromOffset(208, 18)
    sub.Position = UDim2.fromOffset(29, 38)
    sub.BackgroundTransparency = 1
    sub.Text = "misiones + INF RANGE"
    sub.Font = Enum.Font.Gotham
    sub.TextSize = 11
    sub.TextColor3 = C.sub
    sub.TextXAlignment = Enum.TextXAlignment.Left
    sub.TextTruncate = Enum.TextTruncate.AtEnd
    sub.ZIndex = 4
    sub.Parent = card

    local modeChip = Instance.new("TextLabel")
    modeChip.Size = UDim2.fromOffset(150, 18)
    modeChip.Position = UDim2.fromOffset(29, 58)
    modeChip.BackgroundTransparency = 1
    modeChip.Text = "arriba del NPC · combate auto"
    modeChip.Font = Enum.Font.Gotham
    modeChip.TextSize = 10
    modeChip.TextColor3 = C.green
    modeChip.TextXAlignment = Enum.TextXAlignment.Left
    modeChip.TextTruncate = Enum.TextTruncate.AtEnd
    modeChip.ZIndex = 4
    modeChip.Parent = card

    local sw = makeSwitch(card, function() return State.farm end, UDim2.new(1, -64, 0.5, 0))

    local wasOn = nil
    card.Activated:Connect(function()
        State.farm = not State.farm
        if State.farm then
            State.needAccept = true
            State.nextQuestAllowed = 0
            State.lastEnemySeenAt = os.clock()
            State.killsSinceAccept = 0
            State.target = nil
            State.targetEngaged = false
            local equipped = equipCombat()
            State.lastToolCheck = os.clock()
            State.status = equipped and "Auto Farm encendido · combate listo" or "Auto Farm encendido · buscando combate"
        else
            State.target = nil
            State.targetEngaged = false
            State.status = "Auto Farm apagado"
        end
        if refreshUi then refreshUi() end
    end)

    table.insert(refreshList, function()
        local on = State.farm
        sw.update(on)
        if on ~= wasOn then
            wasOn = on
            accent.BackgroundColor3 = on and C.on or C.stroke
            stroke.Color = on and Color3.fromRGB(45, 170, 118) or C.stroke
            stroke.Transparency = on and 0.35 or 0.45
            grad.Color = on
                and seq2(Color3.fromRGB(20, 46, 42), Color3.fromRGB(24, 34, 48))
                or seq2(C.card, C.card2)
            if on then
                sub.Text = "misión → caza → recoge · INF RANGE"
                TweenService:Create(name, TweenInfo.new(0.14), { TextColor3 = Color3.fromRGB(240, 255, 250) }):Play()
            else
                sub.Text = "misiones + INF RANGE"
                TweenService:Create(name, TweenInfo.new(0.14), { TextColor3 = C.text }):Play()
            end
        end
        local toolLabel = State.payloadTool or "auto"
        modeChip.Text = string.format("arriba +%d · arma %s", CONFIG.FARM_HEIGHT, toolLabel)
    end)
    return card
end

buildFarmCard()

local statusBg = Instance.new("Frame")
statusBg.Name = "StatusBar"
statusBg.Size = UDim2.fromOffset(PANEL_W - 32, 32)
statusBg.Position = UDim2.fromOffset(16, 172)
statusBg.BackgroundColor3 = Color3.fromRGB(18, 21, 31)
statusBg.BorderSizePixel = 0
statusBg.ZIndex = 3
statusBg.Parent = panel
local sbCorner = Instance.new("UICorner")
sbCorner.CornerRadius = UDim.new(0, 10)
sbCorner.Parent = statusBg
local sbStroke = Instance.new("UIStroke")
sbStroke.Color = C.stroke
sbStroke.Thickness = 1
sbStroke.Transparency = 0.5
sbStroke.Parent = statusBg

local dot = Instance.new("Frame")
dot.Size = UDim2.fromOffset(8, 8)
dot.Position = UDim2.new(0, 12, 0.5, -4)
dot.BackgroundColor3 = C.sub
dot.BorderSizePixel = 0
dot.ZIndex = 4
dot.Parent = statusBg
local dotCorner = Instance.new("UICorner")
dotCorner.CornerRadius = UDim.new(1, 0)
dotCorner.Parent = dot

local statusLabel = Instance.new("TextLabel")
statusLabel.Size = UDim2.new(1, -132, 1, 0)
statusLabel.Position = UDim2.fromOffset(28, 0)
statusLabel.BackgroundTransparency = 1
statusLabel.Text = "Listo"
statusLabel.TextColor3 = Color3.fromRGB(214, 220, 235)
statusLabel.Font = Enum.Font.Gotham
statusLabel.TextSize = 11
statusLabel.TextXAlignment = Enum.TextXAlignment.Left
statusLabel.TextTruncate = Enum.TextTruncate.AtEnd
statusLabel.ZIndex = 4
statusLabel.Parent = statusBg

local killsLabel = Instance.new("TextLabel")
killsLabel.Size = UDim2.fromOffset(94, 32)
killsLabel.Position = UDim2.new(1, -100, 0, 0)
killsLabel.BackgroundTransparency = 1
killsLabel.Text = "KILLS  0"
killsLabel.TextColor3 = C.sub
killsLabel.Font = Enum.Font.Code
killsLabel.TextSize = 12
killsLabel.TextXAlignment = Enum.TextXAlignment.Right
killsLabel.ZIndex = 4
killsLabel.Parent = statusBg

local section = Instance.new("TextLabel")
section.Size = UDim2.fromOffset(180, 16)
section.Position = UDim2.fromOffset(17, 214)
section.BackgroundTransparency = 1
section.Text = "AJUSTES"
section.Font = Enum.Font.GothamBold
section.TextSize = 10
section.TextColor3 = C.sub
section.TextXAlignment = Enum.TextXAlignment.Left
section.ZIndex = 3
section.Parent = panel

local sectionLine = Instance.new("Frame")
sectionLine.Size = UDim2.fromOffset(176, 1)
sectionLine.Position = UDim2.fromOffset(142, 222)
sectionLine.BackgroundColor3 = Color3.fromRGB(52, 58, 78)
sectionLine.BackgroundTransparency = 0.35
sectionLine.BorderSizePixel = 0
sectionLine.ZIndex = 3
sectionLine.Parent = panel

local function buildToggleRow(y, titleText, subtitleText, getter, setter)
    local row = Instance.new("TextButton")
    row.Name = titleText
    row.Size = UDim2.fromOffset(PANEL_W - 32, 46)
    row.Position = UDim2.fromOffset(16, y)
    row.BackgroundColor3 = C.card
    row.BorderSizePixel = 0
    row.AutoButtonColor = false
    row.Text = ""
    row.ZIndex = 3
    row.Parent = panel
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 11)
    corner.Parent = row
    local stroke = Instance.new("UIStroke")
    stroke.Color = C.stroke
    stroke.Thickness = 1
    stroke.Transparency = 0.5
    stroke.Parent = row

    local bar = Instance.new("Frame")
    bar.Size = UDim2.fromOffset(3, 24)
    bar.Position = UDim2.fromOffset(10, 11)
    bar.BackgroundColor3 = C.stroke
    bar.BorderSizePixel = 0
    bar.ZIndex = 4
    bar.Parent = row
    local barCorner = Instance.new("UICorner")
    barCorner.CornerRadius = UDim.new(1, 0)
    barCorner.Parent = bar

    local titleL = Instance.new("TextLabel")
    titleL.Size = UDim2.fromOffset(180, 18)
    titleL.Position = UDim2.fromOffset(22, 6)
    titleL.BackgroundTransparency = 1
    titleL.Text = titleText
    titleL.Font = Enum.Font.GothamBold
    titleL.TextSize = 12
    titleL.TextColor3 = C.text
    titleL.TextXAlignment = Enum.TextXAlignment.Left
    titleL.ZIndex = 4
    titleL.Parent = row

    local subL = Instance.new("TextLabel")
    subL.Size = UDim2.fromOffset(196, 14)
    subL.Position = UDim2.fromOffset(23, 24)
    subL.BackgroundTransparency = 1
    subL.Text = type(subtitleText) == "function" and subtitleText() or subtitleText
    subL.Font = Enum.Font.Gotham
    subL.TextSize = 10
    subL.TextColor3 = C.sub
    subL.TextXAlignment = Enum.TextXAlignment.Left
    subL.TextTruncate = Enum.TextTruncate.AtEnd
    subL.ZIndex = 4
    subL.Parent = row

    local sw = makeSwitch(row, getter, UDim2.new(1, -58, 0.5, 0))

    row.Activated:Connect(function()
        setter(not getter())
        if refreshUi then refreshUi() end
    end)

    table.insert(refreshList, function()
        local on = getter() and true or false
        sw.update(on)
        bar.BackgroundColor3 = on and C.on or C.stroke
        stroke.Color = on and Color3.fromRGB(40, 108, 84) or C.stroke
        stroke.Transparency = on and 0.45 or 0.5
        row.BackgroundColor3 = on and Color3.fromRGB(22, 31, 38) or C.card
        if type(subtitleText) == "function" then
            subL.Text = subtitleText()
        end
    end)
end

local function buildSelectRow(y, titleText, getValue, onCycle, subtitleText)
    local row = Instance.new("TextButton")
    row.Name = titleText
    row.Size = UDim2.fromOffset(PANEL_W - 32, 36)
    row.Position = UDim2.fromOffset(16, y)
    row.BackgroundColor3 = Color3.fromRGB(23, 27, 39)
    row.BorderSizePixel = 0
    row.AutoButtonColor = false
    row.Text = ""
    row.ZIndex = 3
    row.Parent = panel
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 10)
    corner.Parent = row
    local stroke = Instance.new("UIStroke")
    stroke.Color = C.stroke
    stroke.Thickness = 1
    stroke.Transparency = 0.55
    stroke.Parent = row

    local titleL = Instance.new("TextLabel")
    titleL.Size = UDim2.fromOffset(120, 36)
    titleL.Position = UDim2.fromOffset(12, 0)
    titleL.BackgroundTransparency = 1
    titleL.Text = titleText
    titleL.Font = Enum.Font.Gotham
    titleL.TextSize = 11
    titleL.TextColor3 = C.sub
    titleL.TextXAlignment = Enum.TextXAlignment.Left
    titleL.ZIndex = 4
    titleL.Parent = row

    if subtitleText then
        local hint = Instance.new("TextLabel")
        hint.Size = UDim2.fromOffset(74, 36)
        hint.Position = UDim2.new(0.5, -20, 0, 0)
        hint.BackgroundTransparency = 1
        hint.Text = subtitleText
        hint.Font = Enum.Font.Gotham
        hint.TextSize = 10
        hint.TextColor3 = Color3.fromRGB(110, 118, 140)
        hint.TextXAlignment = Enum.TextXAlignment.Left
        hint.ZIndex = 4
        hint.Parent = row
    end

    local valueL = Instance.new("TextLabel")
    valueL.Size = UDim2.fromOffset(142, 36)
    valueL.Position = UDim2.new(1, -156, 0, 0)
    valueL.BackgroundTransparency = 1
    valueL.Text = getValue()
    valueL.Font = Enum.Font.GothamBold
    valueL.TextSize = 11
    valueL.TextColor3 = C.text
    valueL.TextXAlignment = Enum.TextXAlignment.Right
    valueL.TextTruncate = Enum.TextTruncate.AtEnd
    valueL.ZIndex = 4
    valueL.Parent = row

    local arrow = Instance.new("TextLabel")
    arrow.Size = UDim2.fromOffset(16, 36)
    arrow.Position = UDim2.new(1, -24, 0, 0)
    arrow.BackgroundTransparency = 1
    arrow.Text = ">"
    arrow.Font = Enum.Font.GothamBold
    arrow.TextSize = 13
    arrow.TextColor3 = C.coral
    arrow.ZIndex = 4
    arrow.Parent = row

    row.Activated:Connect(function()
        onCycle()
        if refreshUi then refreshUi() end
    end)

    table.insert(refreshList, function()
        valueL.Text = getValue()
    end)
end

buildToggleRow(238, "AUTO QUEST", "acepta misión con el quest giver", function()
    return State.autoQuest
end, function(v)
    State.autoQuest = v
    State.needAccept = v
    State.nextQuestAllowed = 0
    State.lastEnemySeenAt = os.clock()
    State.killsSinceAccept = 0
    State.target = nil
    State.targetEngaged = false
    State.status = v and "Auto Quest encendido" or "Auto Quest apagado"
end)

buildToggleRow(290, "AUTO STATS", "reparte puntos al subir de nivel", function()
    return State.autoStats
end, function(v)
    State.autoStats = v
    State.status = v and "Auto Stats encendido" or "Auto Stats apagado"
end)

buildToggleRow(342, "INF RANGE", "engancha NPCs de todo el mapa", function()
    return CONFIG.INF_RANGE
end, function(v)
    CONFIG.INF_RANGE = v
    State.target = nil
    State.targetEngaged = false
    State.status = v and "Inf Range encendido" or "Inf Range apagado"
end)

buildSelectRow(398, "STAT OBJETIVO", function()
    return CONFIG.STAT_MODES[State.statMode] or "Melee"
end, function()
    State.statMode = State.statMode % #CONFIG.STAT_MODES + 1
    State.status = "Stat objetivo: " .. CONFIG.STAT_MODES[State.statMode]
end, "toca para cambiar")

buildSelectRow(440, "ZONA", function()
    return State.zoneChoice == "Auto" and "Auto" or shortGiverName(State.zoneChoice)
end, function()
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
end, "quest giver")

local function buildTile(x, y, titleText, subtitleText, getter, setter)
    local tile = Instance.new("TextButton")
    tile.Name = titleText
    tile.Size = UDim2.fromOffset(147, 58)
    tile.Position = UDim2.fromOffset(x, y)
    tile.BackgroundColor3 = C.card
    tile.BorderSizePixel = 0
    tile.AutoButtonColor = false
    tile.Text = ""
    tile.ZIndex = 3
    tile.Parent = panel
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 12)
    corner.Parent = tile
    local stroke = Instance.new("UIStroke")
    stroke.Color = C.stroke
    stroke.Thickness = 1
    stroke.Transparency = 0.5
    stroke.Parent = tile

    local headerDot = Instance.new("Frame")
    headerDot.Size = UDim2.fromOffset(6, 6)
    headerDot.Position = UDim2.fromOffset(12, 14)
    headerDot.BackgroundColor3 = C.stroke
    headerDot.BorderSizePixel = 0
    headerDot.ZIndex = 4
    headerDot.Parent = tile
    local hdCorner = Instance.new("UICorner")
    hdCorner.CornerRadius = UDim.new(1, 0)
    hdCorner.Parent = headerDot

    local titleL = Instance.new("TextLabel")
    titleL.Size = UDim2.fromOffset(84, 18)
    titleL.Position = UDim2.fromOffset(22, 7)
    titleL.BackgroundTransparency = 1
    titleL.Text = titleText
    titleL.Font = Enum.Font.GothamBold
    titleL.TextSize = 11
    titleL.TextColor3 = C.text
    titleL.TextXAlignment = Enum.TextXAlignment.Left
    titleL.ZIndex = 4
    titleL.Parent = tile

    local subL = Instance.new("TextLabel")
    subL.Size = UDim2.fromOffset(122, 16)
    subL.Position = UDim2.fromOffset(12, 32)
    subL.BackgroundTransparency = 1
    subL.Text = subtitleText
    subL.Font = Enum.Font.Gotham
    subL.TextSize = 10
    subL.TextColor3 = C.sub
    subL.TextXAlignment = Enum.TextXAlignment.Left
    subL.TextTruncate = Enum.TextTruncate.AtEnd
    subL.ZIndex = 4
    subL.Parent = tile

    local sw = makeSwitch(tile, getter, UDim2.new(1, -50, 0, 17), true)

    tile.Activated:Connect(function()
        setter(not getter())
        if refreshUi then refreshUi() end
    end)

    table.insert(refreshList, function()
        local on = getter() and true or false
        sw.update(on)
        headerDot.BackgroundColor3 = on and C.on or C.stroke
        stroke.Color = on and Color3.fromRGB(40, 108, 84) or C.stroke
        tile.BackgroundColor3 = on and Color3.fromRGB(22, 31, 38) or C.card
    end)
end

buildTile(16, 486, "COLLECT", "cofres y drops", function()
    return State.collect
end, function(v)
    State.collect = v
    State.status = v and "Auto Collect encendido" or "Auto Collect apagado"
end)

buildTile(173, 486, "FRUTAS", "fruit finder", function()
    return State.fruit
end, function(v)
    State.fruit = v
    State.lastFruitId = nil
    State.fruitStuck = 0
    State.status = v and "Fruit Finder encendido" or "Fruit Finder apagado"
end)

local footer = Instance.new("TextLabel")
footer.Size = UDim2.new(1, -32, 0, 16)
footer.Position = UDim2.fromOffset(16, 554)
footer.BackgroundTransparency = 1
footer.Text = "arrastra el encabezado  ·  Delta / Madium / Real"
footer.Font = Enum.Font.Gotham
footer.TextSize = 10
footer.TextColor3 = Color3.fromRGB(108, 116, 138)
footer.TextXAlignment = Enum.TextXAlignment.Center
footer.ZIndex = 3
footer.Parent = panel

local floatBtn = Instance.new("TextButton")
floatBtn.Name = "OpenMenu"
floatBtn.Size = UDim2.fromOffset(54, 54)
floatBtn.Position = panel.Position
floatBtn.BackgroundColor3 = C.panel
floatBtn.BorderSizePixel = 0
floatBtn.AutoButtonColor = false
floatBtn.Text = ""
floatBtn.Visible = false
floatBtn.ZIndex = 8
floatBtn.Parent = gui
local fc = Instance.new("UICorner")
fc.CornerRadius = UDim.new(0, 16)
fc.Parent = floatBtn
local fs = Instance.new("UIStroke")
fs.Color = C.red
fs.Thickness = 2.5
fs.Parent = floatBtn
local fgrad = Instance.new("UIGradient")
fgrad.Rotation = 90
fgrad.Color = seq2(Color3.fromRGB(22, 25, 38), Color3.fromRGB(11, 13, 20))
fgrad.Parent = floatBtn
local floatTile = Instance.new("Frame")
floatTile.Size = UDim2.fromOffset(40, 40)
floatTile.Position = UDim2.fromScale(0.5, 0.5)
floatTile.AnchorPoint = Vector2.new(0.5, 0.5)
floatTile.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
floatTile.BorderSizePixel = 0
floatTile.ZIndex = 9
floatTile.Active = false
floatTile.Parent = floatBtn
local ftCorner = Instance.new("UICorner")
ftCorner.CornerRadius = UDim.new(0, 10)
ftCorner.Parent = floatTile
local ftGrad = Instance.new("UIGradient")
ftGrad.Rotation = 90
ftGrad.Color = seq2(Color3.fromRGB(255, 255, 255), Color3.fromRGB(222, 228, 244))
ftGrad.Parent = floatTile
local floatPad = Instance.new("Frame")
floatPad.Size = UDim2.fromScale(0.8, 0.8)
floatPad.Position = UDim2.fromScale(0.5, 0.5)
floatPad.AnchorPoint = Vector2.new(0.5, 0.5)
floatPad.BackgroundTransparency = 1
floatPad.ZIndex = 10
floatPad.Parent = floatTile
buildLogo(floatPad, 31, 0)

local panelScale = Instance.new("UIScale")
panelScale.Parent = panel
local floatScale = Instance.new("UIScale")
floatScale.Parent = floatBtn

local function updateScale()
    local cam = workspace.CurrentCamera
    local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
    local s = math.min(1, math.min(vp.X / 390, vp.Y / 640))
    s = math.max(0.56, s)
    if s ~= uiScale then
        uiScale = s
        panelScale.Scale = s
        floatScale.Scale = s
    end
end
updateScale()

local function closeMenu()
    panel.Visible = false
    floatBtn.Position = panel.Position
    floatBtn.Visible = true
end

local function openMenu()
    panel.Visible = true
    floatBtn.Visible = false
end

minBtn.Activated:Connect(closeMenu)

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
    return PANEL_W * uiScale, PANEL_H * uiScale
end)

makeDraggable(floatBtn, floatBtn, function()
    return 54 * uiScale, 54 * uiScale
end, openMenu)

refreshUi = function()
    if not State.running then return end
    for _, fn in ipairs(refreshList) do
        pcall(fn)
    end
    statusLabel.Text = State.status
    killsLabel.Text = string.format("KILLS  %d", State.kills or 0)
    local active = State.farm or State.autoQuest or State.autoStats or State.collect or State.fruit
    if State.farm then
        dot.BackgroundColor3 = C.green
    elseif active then
        dot.BackgroundColor3 = C.amber
    else
        dot.BackgroundColor3 = C.sub
    end
end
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
