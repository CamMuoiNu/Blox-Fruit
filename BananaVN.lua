--[[
=====================================================================
  🍌 BANANA VN HUB  v1.0.0  —  Full chức năng · Tiếng Việt · Mobile
---------------------------------------------------------------------
  • Farm : Auto Farm theo quest, Auto nhận quest, Auto skill, Fast Attack
  • Trái : ESP trái rơi, Fruit Sniper (theo danh sách / tất cả)
  • ESP  : Người chơi, Quái, Trái, Rương (khung + tên + khoảng cách)
  • Nhân vật: Tốc độ, Nhảy, Noclip, Auto Buso/Ken, Anti AFK, TP nhanh
  • Khác : Low Graphics, FPS, Lưu/Nạp cấu hình, Rejoin, Ẩn/Hiện UI

  Ghi chú: BẢNG QUEST nằm ở ngay dưới đây. Game đổi tên NPC / thứ tự
  quest thì sửa lại mấy dòng trong QuestDB là farm chạy tiếp.
=====================================================================
]]

if rawget(_G, "BananaVN_Unload") then pcall(rawget(_G, "BananaVN_Unload")) end

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace         = game:GetService("Workspace")
local TweenService      = game:GetService("TweenService")
local RunService        = game:GetService("RunService")
local VirtualUser       = game:GetService("VirtualUser")
local VIM               = game:GetService("VirtualInputManager")
local UserInputService  = game:GetService("UserInputService")
local CoreGui           = game:GetService("CoreGui")
local Lighting          = game:GetService("Lighting")
local TeleportService   = game:GetService("TeleportService")

local LP       = Players.LocalPlayer
local ENV      = (typeof(getgenv) == "function" and getgenv()) or _G
local IS_MOBILE = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local VERSION  = "1.0.0"

--== BẢNG QUEST (lvMin, lvMax, tên quái, tên NPC quest, id quest) ==--
local QuestDB = {
	{ 1,   15,  "Bandit",        "Bandit",         1 },
	{ 15,  30,  "Brute",         "Brute",          1 },
	{ 30,  45,  "Pirate",        "Pirate",         1 },
	{ 45,  60,  "Desert Bandit", "Desert Bandit",  1 },
	{ 60,  75,  "Frozen Pirate", "Frozen Pirate",  1 },
	{ 75,  90,  "Marine",        "Marine",         1 },
	{ 90,  100, "Sky Bandit",    "Sky Bandit",     1 },
	{ 100, 120, "Fallen",        "Fallen",         1 },
	{ 120, 140, "Gladiator",     "Gladiator",      1 },
	{ 140, 160, "Mercenary",     "Mercenary",      1 },
	{ 160, 190, "Galley Pirate", "Galley Pirate",  1 },
	{ 190, 210, "Raider",        "Raider",         1 },
	{ 210, 240, "Mercenary",     "Mercenary",      2 },
	{ 240, 275, "Sky Bandit",    "Sky Bandit",     2 },
	{ 275, 300, "Fallen",        "Fallen",         2 },
	{ 300, 330, "Marine Hero",   "Marine Hero",    1 },
	{ 330, 375, "Pirate Hero",   "Pirate Hero",    1 },
	{ 375, 420, "Tank",          "Tank",           1 },
	{ 420, 450, "Marine Officer",  "Marine Officer",  1 },
	{ 450, 480, "Marine Captain",  "Marine Captain",  1 },
	{ 480, 520, "Marine Commodore", "Marine Commodore", 1 },
	{ 520, 560, "Marine Vice Admiral", "Marine Vice Admiral", 1 },
}

--== CẤU HÌNH ==--
local CFG_FILE = "BananaVN_config.json"
local Config = {
	-- Farm
	AutoFarm      = false,
	AutoQuest     = true,
	FarmAll       = false,
	AutoSkill     = true,
	FastAttack    = true,
	FarmDelay     = 0.12,
	AttackBurst   = 3,
	SafeTP        = true,
	-- Trái
	FruitSniper   = false,
	FruitAll      = false,
	FruitESP      = false,
	FruitList     = {},
	-- ESP
	ESPPlayers    = false,
	ESPEnemies    = false,
	ESPChests     = false,
	ESPName       = true,
	-- Nhân vật
	WalkSpeed     = 16,
	JumpPower     = 50,
	SpeedHack     = false,
	Noclip        = false,
	AntiAFK       = false,
	AutoBuso      = false,
	AutoKen       = false,
	-- Khác
	LowGraphics   = false,
	LoopESP       = 0.5,
}

--== BẢNG MÀU ==--
local Theme = {
	bg     = Color3.fromRGB(18, 19, 24),
	panel  = Color3.fromRGB(26, 28, 35),
	panel2 = Color3.fromRGB(33, 36, 45),
	accent = Color3.fromRGB(255, 208, 66),
	text   = Color3.fromRGB(238, 240, 245),
	dim    = Color3.fromRGB(150, 156, 170),
	off    = Color3.fromRGB(64, 68, 80),
	on     = Color3.fromRGB(70, 200, 120),
	red    = Color3.fromRGB(240, 90, 90),
}

--== TIỆN ÍCH ==--
local function deepCopy(t)
	local out = {}
	for k, v in pairs(t) do
		if type(v) == "table" then out[k] = deepCopy(v) else out[k] = v end
	end
	return out
end

local function notify(text, color)
	local gui = Instance.new("ScreenGui")
	gui.Name = "BVN_Notify"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 9999
	pcall(function() gui.Parent = CoreGui end)
	if not gui.Parent then gui.Parent = LP:WaitForChild("PlayerGui") end

	local f = Instance.new("Frame")
	f.Size = UDim2.new(0, 260, 0, 40)
	f.Position = UDim2.new(0.5, -130, 0, -50)
	f.BackgroundColor3 = Color3.fromRGB(26, 28, 35)
	f.BorderSizePixel = 0
	f.Parent = gui
	local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 10); c.Parent = f
	local s = Instance.new("UIStroke"); s.Color = color or Color3.fromRGB(255, 208, 66); s.Thickness = 1.5; s.Parent = f

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, -16, 1, 0)
	lbl.Position = UDim2.new(0, 8, 0, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = text
	lbl.TextColor3 = Color3.fromRGB(238, 240, 245)
	lbl.Font = Enum.Font.GothamMedium
	lbl.TextSize = 14
	lbl.TextWrapped = true
	lbl.Parent = f

	TweenService:Create(f, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{Position = UDim2.new(0.5, -130, 0, 18)}):Play()

	task.delay(2.4, function()
		TweenService:Create(f, TweenInfo.new(0.25), {Position = UDim2.new(0.5, -130, 0, -50)}):Play()
		task.wait(0.3)
		pcall(function() gui:Destroy() end)
	end)
end

local function getChar()
	local ch = LP.Character
	if ch and ch:FindFirstChild("HumanoidRootPart") then return ch end
end

local function getHRP()
	local ch = LP.Character
	return ch and ch:FindFirstChild("HumanoidRootPart")
end

local function getHum()
	local ch = LP.Character
	return ch and ch:FindFirstChildOfClass("Humanoid")
end

local function getLevel()
	local lvl = 1
	pcall(function()
		if LP:FindFirstChild("leaderstats") and LP.leaderstats:FindFirstChild("Level") then
			lvl = LP.leaderstats.Level.Value
		end
	end)
	if lvl == 1 then
		pcall(function() lvl = LP.Data.Level.Value end)
	end
	return lvl or 1
end

local function findQuestEntry(lvl)
	for _, e in ipairs(QuestDB) do
		if lvl >= e[1] and lvl < e[2] then
			return { mob = e[3], npc = e[4], id = e[5] or 1 }
		end
	end
	return nil
end

local function tpDirect(pos, offset)
	local hrp = getHRP()
	if not hrp or not pos then return end
	hrp.CFrame = CFrame.new(pos + (offset or Vector3.new(0, 3, 0)))
end

local function safeTP(pos, offset)
	if not pos then return end
	local target = pos + (offset or Vector3.new(0, 3, 0))
	if not Config.SafeTP then
		tpDirect(pos, offset)
		return
	end
	local hrp = getHRP()
	if not hrp then return end
	local start = hrp.Position
	local total = (target - start).Magnitude
	local steps = math.clamp(math.floor(total / 30), 0, 25)
	if steps <= 1 then
		hrp.CFrame = CFrame.new(target)
		return
	end
	local unit = (target - start).Unit
	for i = 1, steps do
		local h = getHRP()
		if not h then return end
		h.CFrame = CFrame.new(start + unit * (i * (total / (steps + 1))))
		task.wait(0.04)
	end
	tpDirect(pos, offset)
end

local function getRootOf(model)
	return model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart")
end

local function nameMatch(modelName, target)
	if not target or target == "" then return true end
	local a = modelName:lower()
	local b = target:lower()
	if a == b then return true end
	if a == b .. "s" then return true end
	if a .. "s" == b then return true end
	return a:find(b, 1, true) ~= nil
end

local function enemyFolder()
	return Workspace:FindFirstChild("Enemies") or Workspace
end

local function nearestEnemy(targetName, anyName)
	local folder = enemyFolder()
	local hrp = getHRP()
	if not hrp then return nil end
	local best, bestDist = nil, math.huge
	for _, m in ipairs(folder:GetChildren()) do
		local hum = m:FindFirstChildOfClass("Humanoid")
		local root = getRootOf(m)
		if hum and hum.Health > 0 and root then
			if (anyName or not targetName or targetName == "") or nameMatch(m.Name, targetName) then
				local d = (root.Position - hrp.Position).Magnitude
				if d < bestDist then best, bestDist = m, d end
			end
		end
	end
	return best, bestDist
end

local function findNPC(name)
	if not name then return nil end
	local ok, inst = pcall(function()
		return Workspace:FindFirstChild(name, true)
	end)
	if ok and inst then
		local root = getRootOf(inst)
		if root then return inst, root.Position end
	end
	return nil
end

local function findChest()
	local hrp = getHRP()
	if not hrp then return nil end
	local best, bestDist = nil, math.huge
	for _, v in ipairs(Workspace:GetChildren()) do
		if v.Name:lower():find("chest") then
			local root = getRootOf(v)
			if root then
				local d = (root.Position - hrp.Position).Magnitude
				if d < bestDist then best, bestDist = v, d end
			end
		end
	end
	return best, bestDist
end

--== TRÁI ==--
local function isFruitObject(v)
	if v:IsA("Tool") and (v.Name:lower():find("fruit")) then return true end
	if v.Name == "Fruit" then return true end
	if v:IsA("Model") and v.Name:lower():find("fruit") then return true end
	return false
end

local function fruitNameOf(obj)
	local n = obj.Name
	if n == "Fruit" then
		local ok, real = pcall(function() return obj:GetAttribute("FruitName") end)
		if ok and real then return tostring(real) end
		return "Fruit"
	end
	return (n:gsub("%s*Fruit$", ""))
end

local function listFruits()
	local out = {}
	for _, v in ipairs(Workspace:GetChildren()) do
		if isFruitObject(v) then
			local root = getRootOf(v)
			if root then
				out[#out + 1] = { obj = v, pos = root.Position, name = fruitNameOf(v) }
			end
		end
	end
	return out
end

local function nearestFruit()
	local hrp = getHRP()
	if not hrp then return nil end
	local best, bestDist = nil, math.huge
	for _, f in ipairs(listFruits()) do
		if Config.FruitAll or Config.FruitList[f.name] or next(Config.FruitList) == nil then
			local d = (f.pos - hrp.Position).Magnitude
			if d < bestDist then best, bestDist = f, d end
		end
	end
	return best
end

--== ĐÁNH / KỸ NĂNG ==--
local function attack()
	pcall(function()
		VirtualUser:CaptureController()
		VirtualUser:ClickButton1(Vector2.new(0, 0))
	end)
end

local function pressKey(keyCode, waitTime)
	pcall(function()
		VIM:SendKeyEvent(true, keyCode, false, game)
		task.wait(waitTime or 0.05)
		VIM:SendKeyEvent(false, keyCode, false, game)
	end)
end

local SKILL_KEYS = { Enum.KeyCode.Z, Enum.KeyCode.X, Enum.KeyCode.C, Enum.KeyCode.V }
local skillIndex = 0
local function castSkills()
	skillIndex = skillIndex % #SKILL_KEYS + 1
	pressKey(SKILL_KEYS[skillIndex], 0.06)
end

--== QUEST ==--
local function tryStartQuest(entry)
	pcall(function()
		local remotes = ReplicatedStorage:FindFirstChild("Remotes")
		if remotes then
			local cf = remotes:FindFirstChild("CommF_")
			if cf then
				cf:InvokeServer("StartQuest", entry.npc or entry.mob, entry.id or 1)
			end
		end
	end)
end

local function questInfo()
	local visible, title = false, nil
	pcall(function()
		local q = LP.PlayerGui.Main.Quest
		visible = q.Visible
		if visible then
			title = q.Container.QuestTitle.Title.Text
		end
	end)
	local mob = nil
	if title then
		local m = title:match("[Dd]efeat %d+ (.-)$") or title:match("%d+ (.-)$") or title
		mob = (m or ""):gsub("%s+$", "")
	end
	return visible, mob
end

--== FARM ==--
local function farmStep()
	local ch = getChar()
	if not ch then return end
	local hum = getHum()
	local hrp = getHRP()
	if not hum or not hrp or hum.Health <= 0 then return end

	local lvl = getLevel()
	local qVisible, qMob = questInfo()

	if not qVisible then
		if Config.AutoQuest then
			local entry = findQuestEntry(lvl)
			if entry then
				local _, npcPos = findNPC(entry.npc)
				if npcPos then
					safeTP(npcPos, Vector3.new(0, 4, 0))
					task.wait(0.2)
				end
				tryStartQuest(entry)
			end
		end
		return
	end

	local mobName = qMob
	if not mobName or mobName == "" then
		local entry = findQuestEntry(lvl)
		mobName = entry and entry.mob or nil
	end

	local enemy = nearestEnemy(mobName, Config.FarmAll)
	if not enemy then
		local _, npcPos = findNPC(mobName)
		if npcPos then safeTP(npcPos, Vector3.new(0, 4, 0)) end
		return
	end

	local root = getRootOf(enemy)
	if not root then return end
	safeTP(root.Position, Vector3.new(0, 3, 0))

	for _ = 1, tonumber(Config.AttackBurst) or 3 do
		attack()
		if Config.AutoSkill then castSkills() end
		task.wait(0.05)
	end
end

--== ESP ==--
local espTrack = setmetatable({}, { __mode = "k" })
local espSeen = {}

local function espAdd(obj, color, label)
	espSeen[obj] = true
	local rec = espTrack[obj]
	if not rec or not rec.hl or not rec.hl.Parent then
		local h = Instance.new("Highlight")
		h.Name = "BVN_ESP"
		h.FillTransparency = 0.65
		h.OutlineTransparency = 0
		h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		h.Adornee = obj
		h.Parent = obj

		local bb, tl = nil, nil
		if label then
			bb = Instance.new("BillboardGui")
			bb.Name = "BVN_Tag"
			bb.Size = UDim2.fromOffset(160, 28)
			bb.StudsOffsetWorldSpace = Vector3.new(0, 2.5, 0)
			bb.AlwaysOnTop = true
			bb.Adornee = obj
			bb.Parent = obj

			tl = Instance.new("TextLabel")
			tl.Size = UDim2.new(1, 0, 1, 0)
			tl.BackgroundTransparency = 1
			tl.Font = Enum.Font.GothamBold
			tl.TextSize = 13
			tl.TextStrokeTransparency = 0.35
			tl.TextColor3 = color
			tl.Parent = bb
		end
		rec = { hl = h, bb = bb, tl = tl }
		espTrack[obj] = rec
	else
		rec.hl.FillColor = color
		rec.hl.OutlineColor = color
		if rec.tl and label and Config.ESPName then
			rec.tl.Text = label
			rec.tl.TextColor3 = color
		end
	end
	rec.hl.FillColor = color
	rec.hl.OutlineColor = color
	if rec.tl then
		rec.tl.Visible = Config.ESPName and true or false
		if label then rec.tl.Text = label end
	end
end

local function espTick()
	for k in pairs(espSeen) do espSeen[k] = nil end
	local hrp = getHRP()

	-- Người chơi
	if Config.ESPPlayers then
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= LP and p.Character then
				local root = p.Character:FindFirstChild("HumanoidRootPart")
				if root then
					local dist = hrp and math.floor((root.Position - hrp.Position).Magnitude) or 0
					espAdd(p.Character, Color3.fromRGB(120, 190, 255),
						p.Name .. " [" .. dist .. "m]")
				end
			end
		end
	end

	-- Quái
	if Config.ESPEnemies then
		local count = 0
		for _, m in ipairs(enemyFolder():GetChildren()) do
			if count >= 40 then break end
			local hum = m:FindFirstChildOfClass("Humanoid")
			local root = getRootOf(m)
			if hum and root and hum.Health > 0 then
				local dist = hrp and math.floor((root.Position - hrp.Position).Magnitude) or 0
				espAdd(m, Color3.fromRGB(255, 95, 95), m.Name .. " [" .. dist .. "m]")
				count = count + 1
			end
		end
	end

	-- Trái rơi
	if Config.FruitESP then
		for _, f in ipairs(listFruits()) do
			local root = getRootOf(f.obj)
			if root then
				local dist = hrp and math.floor((root.Position - hrp.Position).Magnitude) or 0
				espAdd(f.obj, Color3.fromRGB(255, 208, 66), f.name .. " [" .. dist .. "m]")
			end
		end
	end

	-- Rương
	if Config.ESPChests then
		for _, v in ipairs(Workspace:GetChildren()) do
			if v.Name:lower():find("chest") then
				local root = getRootOf(v)
				if root then
					local dist = hrp and math.floor((root.Position - hrp.Position).Magnitude) or 0
					espAdd(v, Color3.fromRGB(90, 220, 130), "Rương [" .. dist .. "m]")
				end
			end
		end
	end

	-- Dọn cái không còn dùng
	for obj, rec in pairs(espTrack) do
		if not espSeen[obj] then
			pcall(function()
				if rec.hl then rec.hl:Destroy() end
				if rec.bb then rec.bb:Destroy() end
			end)
			espTrack[obj] = nil
		end
	end
end

--== UI ==--
local function mkCorner(parent, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r or 8)
	c.Parent = parent
	return c
end

local function mkStroke(parent, color, thick)
	local s = Instance.new("UIStroke")
	s.Color = color or Theme.panel2
	s.Thickness = thick or 1
	s.Parent = parent
	return s
end

local UIState = {}       -- key -> hàm đồng bộ UI khi nạp config
local Pages = {}
local CurrentPage = nil
local Root -- ScreenGui

local vp = Workspace.CurrentCamera and Workspace.CurrentCamera.ViewportSize or Vector2.new(800, 600)
local UI_W = math.clamp(vp.X - 50, 280, 400)
local UI_H = math.clamp(vp.Y - 150, 320, 540)

local main -- Frame chính
local FPSLabel -- nhãn FPS trên thanh tiêu đề

local function drag(obj, handle)
	handle = handle or obj
	local dragging, dragStart, startPos = false, nil, nil
	handle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = obj.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
				end
			end)
		end
	end)
	handle.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
		or input.UserInputType == Enum.UserInputType.Touch) then
			local d = input.Position - dragStart
			obj.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X,
				startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end)
end

local function newPage(name)
	local sc = Instance.new("ScrollingFrame")
	sc.Name = name
	sc.Size = UDim2.new(1, 0, 1, 0)
	sc.Position = UDim2.new(0, 0, 0, 0)
	sc.BackgroundTransparency = 1
	sc.BorderSizePixel = 0
	sc.ScrollBarThickness = 4
	sc.ScrollBarImageColor3 = Theme.accent
	sc.CanvasSize = UDim2.new(0, 0, 0, 0)
	pcall(function() sc.AutomaticCanvasSize = Enum.AutomaticSize.Y end)
	sc.ClipsDescendants = true
	sc.Visible = false

	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 10)
	pad.PaddingRight = UDim.new(0, 10)
	pad.PaddingTop = UDim.new(0, 8)
	pad.PaddingBottom = UDim.new(0, 14)
	pad.Parent = sc

	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, 8)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.HorizontalAlignment = Enum.HorizontalAlignment.Left
	list.Parent = sc

	sc.Parent = main.Content
	Pages[name] = sc
	return sc
end

local function section(page, title)
	local f = Instance.new("Frame")
	f.Size = UDim2.new(1, 0, 0, 26)
	f.BackgroundTransparency = 1
	f.Parent = page

	local l = Instance.new("TextLabel")
	l.Size = UDim2.new(1, 0, 1, 0)
	l.BackgroundTransparency = 1
	l.Text = "▎" .. title
	l.TextColor3 = Theme.accent
	l.Font = Enum.Font.GothamBold
	l.TextSize = 13
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Parent = f
	return f
end

local function newToggle(page, label, key, onChange)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, 0, 0, 42)
	row.BackgroundColor3 = Theme.panel2
	row.BorderSizePixel = 0
	row.Parent = page
	mkCorner(row, 9)

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, -74, 1, 0)
	lbl.Position = UDim2.new(0, 12, 0, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = label
	lbl.TextColor3 = Theme.text
	lbl.Font = Enum.Font.GothamMedium
	lbl.TextSize = 14
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Parent = row

	local sw = Instance.new("Frame")
	sw.Size = UDim2.fromOffset(48, 26)
	sw.Position = UDim2.new(1, -58, 0.5, -13)
	sw.BackgroundColor3 = Config[key] and Theme.on or Theme.off
	sw.BorderSizePixel = 0
	sw.Parent = row
	mkCorner(sw, 13)

	local knob = Instance.new("Frame")
	knob.Size = UDim2.fromOffset(20, 20)
	knob.Position = Config[key] and UDim2.new(1, -23, 0.5, -10) or UDim2.new(0, 3, 0.5, -10)
	knob.BackgroundColor3 = Theme.text
	knob.BorderSizePixel = 0
	knob.Parent = sw
	mkCorner(knob, 10)

	local state = Config[key] and true or false
	local function render()
		TweenService:Create(sw, TweenInfo.new(0.15), {
			BackgroundColor3 = state and Theme.on or Theme.off }):Play()
		TweenService:Create(knob, TweenInfo.new(0.15), {
			Position = state and UDim2.new(1, -23, 0.5, -10) or UDim2.new(0, 3, 0.5, -10) }):Play()
	end

	local btn = Instance.new("TextButton")
	btn.Text = ""
	btn.BackgroundTransparency = 1
	btn.Size = UDim2.new(1, 0, 1, 0)
	btn.Parent = row
	btn.MouseButton1Click:Connect(function()
		state = not state
		Config[key] = state
		render()
		if onChange then pcall(onChange, state) end
	end)

	UIState[key] = function(v)
		state = v and true or false
		render()
	end
	return row
end

local function newButton(page, label, onClick, color)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(1, 0, 0, 42)
	b.BackgroundColor3 = color or Theme.panel2
	b.BorderSizePixel = 0
	b.AutoButtonColor = true
	b.Text = label
	b.TextColor3 = Theme.text
	b.Font = Enum.Font.GothamBold
	b.TextSize = 14
	b.Parent = page
	mkCorner(b, 9)
	b.MouseButton1Click:Connect(function()
		if onClick then pcall(onClick) end
	end)
	return b
end

local function newSlider(page, label, key, min, max, onChange, step)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, 0, 0, 56)
	row.BackgroundColor3 = Theme.panel2
	row.BorderSizePixel = 0
	row.Parent = page
	mkCorner(row, 9)

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, -20, 0, 24)
	lbl.Position = UDim2.new(0, 12, 0, 4)
	lbl.BackgroundTransparency = 1
	lbl.Text = label .. ": " .. tostring(Config[key])
	lbl.TextColor3 = Theme.text
	lbl.Font = Enum.Font.GothamMedium
	lbl.TextSize = 14
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Parent = row

	local bar = Instance.new("Frame")
	bar.Size = UDim2.new(1, -24, 0, 10)
	bar.Position = UDim2.new(0, 12, 0, 34)
	bar.BackgroundColor3 = Theme.off
	bar.BorderSizePixel = 0
	bar.Parent = row
	mkCorner(bar, 5)

	local fill = Instance.new("Frame")
	fill.BackgroundColor3 = Theme.accent
	fill.BorderSizePixel = 0
	fill.Size = UDim2.new(0, 0, 1, 0)
	fill.Parent = bar
	mkCorner(fill, 5)

	step = tonumber(step) or 1

	local function fmt(v)
		if step < 1 then return string.format("%.2f", v) end
		return tostring(math.floor(v))
	end

	local function render(v)
		local alpha = (v - min) / (max - min)
		alpha = math.clamp(alpha, 0, 1)
		fill.Size = UDim2.new(alpha, 0, 1, 0)
		lbl.Text = label .. ": " .. fmt(v)
	end

	local value = tonumber(Config[key]) or min
	render(value)

	local function setFromX(x)
		local absX = bar.AbsolutePosition.X
		local w = bar.AbsoluteSize.X
		if w <= 0 then return end
		local alpha = math.clamp((x - absX) / w, 0, 1)
		local raw = min + (max - min) * alpha
		local v = min + math.floor((raw - min) / step + 0.5) * step
		if v > max then v = max end
		v = tonumber(string.format("%.3f", v))
		value = v
		Config[key] = v
		render(v)
		if onChange then pcall(onChange, v) end
	end

	local dragging = false
	bar.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1
		or i.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			setFromX(i.Position.X)
		end
	end)
	bar.InputChanged:Connect(function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement
		or i.UserInputType == Enum.UserInputType.Touch) then
			setFromX(i.Position.X)
		end
	end)
	UserInputService.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1
		or i.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)

	UIState[key] = function(v)
		value = tonumber(v) or min
		render(value)
	end
	return row
end

local function newTextBox(page, placeholder, defaultText, onSubmit)
	local tb = Instance.new("TextBox")
	tb.Size = UDim2.new(1, 0, 0, 42)
	tb.BackgroundColor3 = Theme.panel2
	tb.BorderSizePixel = 0
	tb.PlaceholderText = placeholder
	tb.Text = defaultText or ""
	tb.TextColor3 = Theme.text
	tb.PlaceholderColor3 = Theme.dim
	tb.Font = Enum.Font.GothamMedium
	tb.TextSize = 14
	tb.ClearTextOnFocus = false
	tb.Parent = page
	mkCorner(tb, 9)
	tb.FocusLost:Connect(function(enter)
		if onSubmit then pcall(onSubmit, tb.Text, enter) end
	end)
	return tb
end

--== DỰNG GIAO DIỆN ==--
do
	Root = Instance.new("ScreenGui")
	Root.Name = "BananaVN_Hub"
	Root.ResetOnSpawn = false
	Root.IgnoreGuiInset = true
	Root.DisplayOrder = 999
	pcall(function() Root.Parent = CoreGui end)
	if not Root.Parent then Root.Parent = LP:WaitForChild("PlayerGui") end

	-- Nút nổi 🍌
	local floatBtn = Instance.new("TextButton")
	floatBtn.Size = UDim2.fromOffset(56, 56)
	floatBtn.Position = UDim2.new(0, 14, 0, 110)
	floatBtn.BackgroundColor3 = Theme.accent
	floatBtn.BorderSizePixel = 0
	floatBtn.Text = "🍌"
	floatBtn.TextSize = 26
	floatBtn.Font = Enum.Font.GothamBold
	floatBtn.TextColor3 = Theme.bg
	floatBtn.AutoButtonColor = true
	floatBtn.Parent = Root
	mkCorner(floatBtn, 28)
	mkStroke(floatBtn, Theme.bg, 2)
	drag(floatBtn)

	-- Frame chính
	main = Instance.new("Frame")
	main.Size = UDim2.new(0, UI_W, 0, UI_H)
	main.Position = UDim2.new(0.5, -UI_W / 2, 0.5, -UI_H / 2)
	main.BackgroundColor3 = Theme.bg
	main.BorderSizePixel = 0
	main.Parent = Root
	mkCorner(main, 14)
	mkStroke(main, Theme.panel2, 1.5)
	main.Visible = false

	-- Thanh tiêu đề
	local top = Instance.new("Frame")
	top.Size = UDim2.new(1, 0, 0, 44)
	top.BackgroundColor3 = Theme.panel
	top.BorderSizePixel = 0
	top.Parent = main
	mkCorner(top, 14)

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -110, 1, 0)
	title.Position = UDim2.new(0, 14, 0, 0)
	title.BackgroundTransparency = 1
	title.Text = "🍌 BananaVN  v" .. VERSION
	title.TextColor3 = Theme.accent
	title.Font = Enum.Font.GothamBold
	title.TextSize = 15
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Parent = top

	local fpsLbl = Instance.new("TextLabel")
	fpsLbl.Size = UDim2.fromOffset(52, 44)
	fpsLbl.Position = UDim2.new(1, -104, 0, 0)
	fpsLbl.BackgroundTransparency = 1
	fpsLbl.Text = "FPS"
	fpsLbl.TextColor3 = Theme.dim
	fpsLbl.Font = Enum.Font.GothamMedium
	fpsLbl.TextSize = 11
	fpsLbl.Parent = top
	FPSLabel = fpsLbl

	local minBtn = Instance.new("TextButton")
	minBtn.Size = UDim2.fromOffset(34, 34)
	minBtn.Position = UDim2.new(1, -48, 0, 5)
	minBtn.BackgroundColor3 = Theme.panel2
	minBtn.BorderSizePixel = 0
	minBtn.Text = "–"
	minBtn.TextColor3 = Theme.text
	minBtn.Font = Enum.Font.GothamBold
	minBtn.TextSize = 18
	minBtn.Parent = top
	mkCorner(minBtn, 8)
	minBtn.MouseButton1Click:Connect(function()
		main.Visible = false
	end)

	drag(main, top)

	-- Thanh tab
	local tabBar = Instance.new("ScrollingFrame")
	tabBar.Size = UDim2.new(1, -12, 0, 46)
	tabBar.Position = UDim2.new(0, 6, 0, 48)
	tabBar.BackgroundTransparency = 1
	tabBar.BorderSizePixel = 0
	tabBar.ScrollBarThickness = 0
	tabBar.CanvasSize = UDim2.new(0, 0, 0, 0)
	pcall(function() tabBar.AutomaticCanvasSize = Enum.AutomaticSize.X end)
	tabBar.ScrollingDirection = Enum.ScrollingDirection.X
	tabBar.Parent = main
	do
		local l = Instance.new("UIListLayout")
		l.FillDirection = Enum.FillDirection.Horizontal
		l.Padding = UDim.new(0, 6)
		l.SortOrder = Enum.SortOrder.LayoutOrder
		l.Parent = tabBar
	end

	-- Nội dung
	local content = Instance.new("Frame")
	content.Name = "Content"
	content.Size = UDim2.new(1, -8, 1, -100)
	content.Position = UDim2.new(0, 4, 0, 96)
	content.BackgroundTransparency = 1
	content.Parent = main

	-- Các trang
	local pageFarm    = newPage("Farm")
	local pageFruit   = newPage("Trái")
	local pageESP     = newPage("ESP")
	local pageChar    = newPage("Nhân vật")
	local pageMisc    = newPage("Khác")

	local tabButtons = {}
	local function makeTab(btn, page)
		tabButtons[btn] = page
		btn.MouseButton1Click:Connect(function()
			for b, p in pairs(tabButtons) do
				p.Visible = (p == page)
				b.BackgroundColor3 = (p == page) and Theme.accent or Theme.panel2
				b.TextColor3 = (p == page) and Theme.bg or Theme.text
			end
			CurrentPage = page
		end)
	end

	local tabNames = {
		{ "Farm", pageFarm },
		{ "Trái", pageFruit },
		{ "ESP", pageESP },
		{ "Nhân vật", pageChar },
		{ "Khác", pageMisc },
	}
	for i, t in ipairs(tabNames) do
		local b = Instance.new("TextButton")
		b.Size = UDim2.fromOffset(84, 40)
		b.BackgroundColor3 = (i == 1) and Theme.accent or Theme.panel2
		b.BorderSizePixel = 0
		b.Text = t[1]
		b.TextColor3 = (i == 1) and Theme.bg or Theme.text
		b.Font = Enum.Font.GothamBold
		b.TextSize = 14
		b.LayoutOrder = i
		b.Parent = tabBar
		mkCorner(b, 9)
		makeTab(b, t[2])
	end

	floatBtn.MouseButton1Click:Connect(function()
		main.Visible = not main.Visible
	end)

	--### TRANG FARM ###
	section(pageFarm, "TỰ ĐỘNG FARM")
	newToggle(pageFarm, "Auto Farm quái", "AutoFarm", function(on)
		notify(on and "Bắt đầu farm 🔥" or "Đã dừng farm", Theme.accent)
	end)
	newToggle(pageFarm, "Tự nhận quest", "AutoQuest")
	newToggle(pageFarm, "Farm mọi loại quái", "FarmAll")
	newToggle(pageFarm, "Auto bấm kỹ năng (Z X C V)", "AutoSkill")
	newToggle(pageFarm, "Đánh nhanh", "FastAttack")
	newToggle(pageFarm, "Dịch chuyển an toàn (né flag)", "SafeTP")
	newSlider(pageFarm, "Tốc độ vòng lặp (giây)", "FarmDelay", 0.05, 0.5, nil, 0.05)
	newSlider(pageFarm, "Số cú đánh mỗi lượt", "AttackBurst", 1, 8, nil)

	section(pageFarm, "THAO TÁC NHANH")
	newButton(pageFarm, "📍 Tới NPC quest", function()
		local entry = findQuestEntry(getLevel())
		if entry then
			local _, pos = findNPC(entry.npc)
			if pos then safeTP(pos, Vector3.new(0, 4, 0)) notify("Đã tới NPC quest: " .. entry.npc) end
		end
	end)
	newButton(pageFarm, "👹 Tới quái gần nhất", function()
		local e = nearestEnemy(nil, true)
		if e then
			local root = getRootOf(e)
			if root then safeTP(root.Position) notify("Đã tới quái: " .. e.Name) end
		end
	end)

	--### TRANG TRÁI ###
	section(pageFruit, "SNIPER TRÁI")
	newToggle(pageFruit, "Bật Fruit Sniper", "FruitSniper", function(on)
		notify(on and "Đang săn trái 🍇" or "Đã tắt sniper", Theme.accent)
	end)
	newToggle(pageFruit, "Bắt tất cả trái (bỏ qua danh sách)", "FruitAll")
	newToggle(pageFruit, "ESP trái rơi", "FruitESP")
	newButton(pageFruit, "🍉 Tới trái gần nhất", function()
		local f = nearestFruit()
		if f then safeTP(f.pos) notify("Tới trái: " .. f.name) else notify("Không thấy trái nào", Theme.red) end
	end)

	section(pageFruit, "DANH SÁCH TRÁI ƯU TIÊN")
	newTextBox(pageFruit, "Nhập tên trái rồi Enter (vd: Dough)", "", function(text)
		text = tostring(text or ""):gsub("^%s+", ""):gsub("%s+$", "")
		if text ~= "" then
			Config.FruitList[text] = true
			notify("Đã thêm: " .. text)
		end
	end)
	newButton(pageFruit, "🧹 Xoá hết danh sách", function()
		Config.FruitList = {}
		notify("Đã xoá danh sách trái")
	end)
	local listLbl = Instance.new("TextLabel")
	listLbl.Size = UDim2.new(1, 0, 0, 90)
	listLbl.BackgroundColor3 = Theme.panel2
	listLbl.BorderSizePixel = 0
	listLbl.TextColor3 = Theme.dim
	listLbl.Font = Enum.Font.Gotham
	listLbl.TextSize = 12
	listLbl.TextWrapped = true
	listLbl.Text = ""
	listLbl.Parent = pageFruit
	mkCorner(listLbl, 9)
	local function refreshFruitListLabel()
		local names = {}
		for k in pairs(Config.FruitList) do names[#names + 1] = k end
		table.sort(names)
		listLbl.Text = #names > 0 and ("Đang ưu tiên: " .. table.concat(names, ", ")) or "Chưa có trái nào trong danh sách"
	end
	refreshFruitListLabel()
	task.spawn(function()
		while true do refreshFruitListLabel(); task.wait(1) end
	end)

	--### TRANG ESP ###
	section(pageESP, "HIỂN THỊ")
	newToggle(pageESP, "ESP người chơi", "ESPPlayers")
	newToggle(pageESP, "ESP quái", "ESPEnemies")
	newToggle(pageESP, "ESP rương", "ESPChests")
	newToggle(pageESP, "Hiện tên + khoảng cách", "ESPName")
	newSlider(pageESP, "Tốc độ cập nhật (giây)", "LoopESP", 0.2, 2, nil, 0.1)

	--### TRANG NHÂN VẬT ###
	section(pageChar, "CHỈ SỐ")
	newToggle(pageChar, "Bật hack tốc độ", "SpeedHack")
	newSlider(pageChar, "Tốc độ chạy", "WalkSpeed", 16, 300, nil)
	newSlider(pageChar, "Lực nhảy", "JumpPower", 50, 500, nil)
	newToggle(pageChar, "Noclip (xuyên tường)", "Noclip")
	newToggle(pageChar, "Anti AFK", "AntiAFK")
	newToggle(pageChar, "Auto Buso Haki (phím Z)", "AutoBuso")
	newToggle(pageChar, "Auto Ken Haki (phím J)", "AutoKen")

	section(pageChar, "DỊCH CHUYỂN")
	newButton(pageChar, "🧰 Tới rương gần nhất", function()
		local c, d = findChest()
		local root = c and getRootOf(c)
		if root then safeTP(root.Position) notify("Tới rương (" .. math.floor(d) .. "m)") end
	end)
	newButton(pageChar, "🍉 Tới trái gần nhất", function()
		local f = nearestFruit()
		if f then safeTP(f.pos) notify("Tới trái: " .. f.name) end
	end)
	local playerListHolder = Instance.new("Frame")
	playerListHolder.Size = UDim2.new(1, 0, 0, 0)
	playerListHolder.AutomaticSize = Enum.AutomaticSize.Y
	playerListHolder.BackgroundTransparency = 1
	playerListHolder.Parent = pageChar
	do
		local l = Instance.new("UIListLayout")
		l.Padding = UDim.new(0, 8)
		l.SortOrder = Enum.SortOrder.LayoutOrder
		l.Parent = playerListHolder
	end
	local function refreshPlayers()
		for _, c in ipairs(playerListHolder:GetChildren()) do
			if c:IsA("TextButton") or c:IsA("TextLabel") and c.Name == "NoPlayer" then c:Destroy() end
		end
		local n = 0
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= LP and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
				n = n + 1
				local b = Instance.new("TextButton")
				b.Size = UDim2.new(1, 0, 0, 40)
				b.BackgroundColor3 = Theme.panel2
				b.BorderSizePixel = 0
				b.Text = "✈ Tới " .. p.Name
				b.TextColor3 = Theme.text
				b.Font = Enum.Font.GothamMedium
				b.TextSize = 14
				b.Parent = playerListHolder
				mkCorner(b, 9)
				b.MouseButton1Click:Connect(function()
					local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
					if root then safeTP(root.Position) notify("Tới " .. p.Name) end
				end)
			end
		end
		if n == 0 then
			local l = Instance.new("TextLabel")
			l.Name = "NoPlayer"
			l.Size = UDim2.new(1, 0, 0, 40)
			l.BackgroundColor3 = Theme.panel2
			l.BorderSizePixel = 0
			l.Text = "Không có người chơi nào khác"
			l.TextColor3 = Theme.dim
			l.Font = Enum.Font.GothamMedium
			l.TextSize = 13
			l.Parent = playerListHolder
			mkCorner(l, 9)
		end
	end
	newButton(pageChar, "🔄 Nạp danh sách người chơi", refreshPlayers)

	--### TRANG KHÁC ###
	section(pageMisc, "ĐỒ HOẠ")
	newToggle(pageMisc, "Low Graphics (mượt hơn)", "LowGraphics", function(on)
		pcall(function()
			if on then
				Lighting.GlobalShadows = false
				Lighting.FogEnd = 9e9
				pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)
			else
				Lighting.GlobalShadows = true
				pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Automatic end)
			end
		end)
	end)

	section(pageMisc, "CẤU HÌNH")
	newButton(pageMisc, "💾 Lưu cấu hình", function()
		if typeof(writefile) ~= "function" then
			notify("Executor không hỗ trợ lưu file", Theme.red)
			return
		end
		local ok = pcall(function()
			writefile(CFG_FILE, game:GetService("HttpService"):JSONEncode(Config))
		end)
		notify(ok and "Đã lưu cấu hình ✅" or "Lưu thất bại", ok and Theme.on or Theme.red)
	end)
	newButton(pageMisc, "📂 Nạp cấu hình", function()
		if typeof(readfile) ~= "function" or typeof(isfile) ~= "function" then
			notify("Executor không hỗ trợ đọc file", Theme.red)
			return
		end
		local ok = pcall(function()
			if isfile(CFG_FILE) then
				local data = game:GetService("HttpService"):JSONDecode(readfile(CFG_FILE))
				for k, v in pairs(data) do
					Config[k] = v
					if UIState[k] then UIState[k](v) end
				end
			end
		end)
		notify(ok and "Đã nạp cấu hình ✅" or "Nạp thất bại", ok and Theme.on or Theme.red)
	end)
	newButton(pageMisc, "🔁 Rejoin server", function()
		pcall(function()
			TeleportService:Teleport(game.PlaceId, LP)
		end)
	end)
	newButton(pageMisc, "❌ Tắt Hub (Unload)", function()
		if rawget(_G, "BananaVN_Unload") then rawget(_G, "BananaVN_Unload")() end
	end)
	newButton(pageMisc, "🐞 Thông tin", function()
		notify("BananaVN v" .. VERSION .. " · Mobile: " .. tostring(IS_MOBILE), Theme.accent)
	end)

	-- Hiện trang đầu
	pageFarm.Visible = true
	CurrentPage = pageFarm
end

--== VÒNG LẶP CHỨC NĂNG ==--
local connections = {}
local threads = {}

do
	local function addConn(c) connections[#connections + 1] = c end

	-- Auto farm
	table.insert(threads, task.spawn(function()
		while true do
			if Config.AutoFarm and getChar() then
				pcall(farmStep)
				task.wait(Config.FastAttack and math.max(0.05, Config.FarmDelay / 2) or Config.FarmDelay)
			else
				task.wait(0.15)
			end
		end
	end))

	-- Fruit sniper
	table.insert(threads, task.spawn(function()
		local lastTarget, lastNotify = nil, 0
		while true do
			if Config.FruitSniper then
				local f = nearestFruit()
				if f then
					safeTP(f.pos, Vector3.new(0, 2, 0))
					if f.name ~= lastTarget or (os.clock() - lastNotify) > 5 then
						notify("Bắt trái: " .. f.name, Theme.accent)
						lastTarget = f.name
						lastNotify = os.clock()
					end
					task.wait(0.6)
				end
			end
			task.wait(0.4)
		end
	end))

	-- ESP
	table.insert(threads, task.spawn(function()
		while true do
			pcall(espTick)
			task.wait(tonumber(Config.LoopESP) or 0.5)
		end
	end))

	-- Tốc độ / nhảy / noclip
	table.insert(threads, task.spawn(function()
		while true do
			local hum = getHum()
			if hum then
				if Config.SpeedHack then
					hum.WalkSpeed = tonumber(Config.WalkSpeed) or 16
				elseif hum.WalkSpeed > 16 then
					hum.WalkSpeed = 16
				end
				if hum.UseJumpPower then
					hum.JumpPower = tonumber(Config.JumpPower) or 50
				else
					hum.JumpHeight = tonumber(Config.JumpPower) or 50
				end
			end
			if Config.Noclip then
				local ch = LP.Character
				if ch then
					for _, part in ipairs(ch:GetDescendants()) do
						if part:IsA("BasePart") and part.CanCollide then
							part.CanCollide = false
						end
					end
				end
			end
			task.wait(0.2)
		end
	end))

	-- Anti AFK
	table.insert(threads, task.spawn(function()
		while true do
			if Config.AntiAFK then
				pcall(function()
					VirtualUser:CaptureController()
					VirtualUser:ClickButton1(Vector2.new(0, 0))
				end)
				task.wait(45)
			else
				task.wait(2)
			end
		end
	end))

	-- Auto haki
	table.insert(threads, task.spawn(function()
		while true do
			if Config.AutoBuso then pressKey(Enum.KeyCode.Z, 0.05) end
			if Config.AutoKen then pressKey(Enum.KeyCode.J, 0.05) end
			task.wait(0.55)
		end
	end))

	-- FPS
	table.insert(threads, task.spawn(function()
		local frames, last = 0, os.clock()
		while true do
			frames = frames + 1
			local now = os.clock()
			if now - last >= 1 then
				local fps = math.floor(frames / (now - last))
				frames = 0
				last = now
				if FPSLabel then
					pcall(function() FPSLabel.Text = fps .. " FPS" end)
				end
			end
			task.wait(0.25)
		end
	end))
end

--== UNLOAD ==--
local function unload()
	for _, c in ipairs(connections) do pcall(function() c:Disconnect() end) end
	for _, t in ipairs(threads) do pcall(function() task.cancel(t) end) end
	for obj, rec in pairs(espTrack) do
		pcall(function()
			if rec.hl then rec.hl:Destroy() end
			if rec.bb then rec.bb:Destroy() end
		end)
	end
	pcall(function() if Root then Root:Destroy() end end)
	ENV.BananaVN_Unload = nil
end
ENV.BananaVN_Unload = unload

notify("🍌 BananaVN Hub v" .. VERSION .. " đã sẵn sàng", Theme.accent)
