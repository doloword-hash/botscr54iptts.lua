--==================================================================--
--  M I M I C   G U I  —  один скрипт, кладётся в Workspace
--  ОБЯЗАТЕЛЬНО: Properties скрипта -> RunContext = Client
--  Кнопки: ПОВТОРЯТЬ / ПРЕСЛЕДОВАТЬ / СТОП + поле ника
--==================================================================--

local CONFIG = {
	Offset          = CFrame.new(0, 0, 6), -- где стоять относительно цели (6 сзади)
	FollowSmooth    = 35,                  -- точность копии: больше = резче (100 = почти 1:1)
	SyncDistance    = 12,                  -- в режиме погони: ближе этого -> начинаем копировать
	ChaseSpeed      = 24,                  -- скорость догона
	RepathInterval  = 0.35,                -- как часто перестраивать маршрут
	WaypointReach   = 4,
	CopyAnimations  = true,                -- копировать чужие анимации
	DisableControls = true,                -- забрать управление у тебя, пока режим включён
	ToggleGuiKey    = Enum.KeyCode.RightShift,
	OnlyFor         = {},                  -- {} = GUI всем; {"ТвойНик"} или {1234567} = только тебе
}

--============================ СЕРВИСЫ ============================--
local Players            = game:GetService("Players")
local RunService         = game:GetService("RunService")
local UserInputService   = game:GetService("UserInputService")
local PathfindingService = game:GetService("PathfindingService")

local LP = Players.LocalPlayer
if not LP then
	warn("[MIMIC] Выдели скрипт в Workspace и поставь свойство RunContext = Client!")
	return
end

if #CONFIG.OnlyFor > 0 then
	local allowed = false
	for _, v in ipairs(CONFIG.OnlyFor) do
		if type(v) == "number" and v == LP.UserId then allowed = true end
		if type(v) == "string" and (v:lower() == LP.Name:lower() or v:lower() == LP.DisplayName:lower()) then allowed = true end
	end
	if not allowed then return end
end

--============================== GUI ==============================--
local C = {
	bg = Color3.fromRGB(24,24,30), bg2 = Color3.fromRGB(36,36,46),
	text = Color3.fromRGB(235,235,245), dim = Color3.fromRGB(150,150,165),
	green = Color3.fromRGB(45,170,90), orange = Color3.fromRGB(215,140,45),
	red = Color3.fromRGB(190,60,60), accent = Color3.fromRGB(120,100,255),
}

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	if parent then o.Parent = parent end
	return o
end

local gui = new("ScreenGui", {
	Name = "MimicGui", ResetOnSpawn = false, IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 9999,
}, LP:WaitForChild("PlayerGui"))

local main = new("Frame", {
	Size = UDim2.new(0, 270, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
	Position = UDim2.new(0, 24, 0.5, -140), BackgroundColor3 = C.bg,
	BorderSizePixel = 0, Active = true,
}, gui)
new("UICorner", {CornerRadius = UDim.new(0,12)}, main)
new("UIStroke", {Color = C.accent, Thickness = 1.5, Transparency = 0.35}, main)
new("UIPadding", {PaddingTop = UDim.new(0,8), PaddingBottom = UDim.new(0,10),
	PaddingLeft = UDim.new(0,10), PaddingRight = UDim.new(0,10)}, main)
new("UIListLayout", {Padding = UDim.new(0,6), SortOrder = Enum.SortOrder.LayoutOrder}, main)

local title = new("Frame", {Size = UDim2.new(1,0,0,28), BackgroundColor3 = C.bg2,
	BorderSizePixel = 0, LayoutOrder = 1, Active = true}, main)
new("UICorner", {CornerRadius = UDim.new(0,8)}, title)
new("TextLabel", {Size = UDim2.new(1,-12,1,0), Position = UDim2.new(0,10,0,0),
	BackgroundTransparency = 1, Text = "MIMIC  (тяни за шапку)", TextColor3 = C.text,
	Font = Enum.Font.GothamBold, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left}, title)

local box = new("TextBox", {
	Size = UDim2.new(1,0,0,34), BackgroundColor3 = C.bg2, BorderSizePixel = 0,
	Text = "", PlaceholderText = "Ник игрока (можно часть ника)",
	TextColor3 = C.text, PlaceholderColor3 = C.dim, Font = Enum.Font.Gotham,
	TextSize = 14, ClearTextOnFocus = false, LayoutOrder = 2,
}, main)
new("UICorner", {CornerRadius = UDim.new(0,8)}, box)
new("UIPadding", {PaddingLeft = UDim.new(0,10)}, box)

local function makeButton(text, color, order)
	local b = new("TextButton", {Size = UDim2.new(1,0,0,36), BackgroundColor3 = color,
		BorderSizePixel = 0, Text = text, TextColor3 = C.text, Font = Enum.Font.GothamBold,
		TextSize = 14, LayoutOrder = order}, main)
	new("UICorner", {CornerRadius = UDim.new(0,8)}, b)
	return b
end

local btnMimic = makeButton("ПОВТОРЯТЬ: ВЫКЛ",      C.bg2, 3)
local btnChase = makeButton("ПРЕСЛЕДОВАТЬ: ВЫКЛ",   C.bg2, 4)
local btnStop  = makeButton("СТОП / СБРОС",         C.red, 5)

local status = new("TextLabel", {Size = UDim2.new(1,0,0,30), BackgroundTransparency = 1,
	Text = "Введи ник и нажми кнопку", TextColor3 = C.dim, Font = Enum.Font.Gotham,
	TextSize = 12, TextWrapped = true, LayoutOrder = 6}, main)

-- перетаскивание окна
do
	local dragging, dragStart, startPos = false, nil, nil
	title.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging, dragStart, startPos = true, input.Position, main.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then dragging = false end
			end)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local d = input.Position - dragStart
			main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end)
end

--============================ СОСТОЯНИЕ ==========================--
local mode = "off"                      -- off | mimic | chase
local targetName, targetPlayer = "", nil
local myChar, myHRP, myHum, myAnimator
local tChar, tHRP, tHum, tAnimator
local defaultSpeed = 16
local currentOffset = CONFIG.Offset
local syncing = false
local waypoints, wpIndex, computing = nil, 1, false
local lastPathTime, lastPathGoal = 0, nil
local stuckTimer, lastPos = 0, Vector3.zero
local animTracks, animCopyActive = {}, false
local controlsObj = nil

local MIRROR_STATES = {
	[Enum.HumanoidStateType.Jumping]         = true,
	[Enum.HumanoidStateType.Freefall]        = true,
	[Enum.HumanoidStateType.Swimming]        = true,
	[Enum.HumanoidStateType.Climbing]        = true,
	[Enum.HumanoidStateType.Seated]          = true,
	[Enum.HumanoidStateType.PlatformStanding]= true,
}

--============================ ХЕЛПЕРЫ ============================--
local function findPlayer(query)
	query = tostring(query or ""):lower():gsub("^%s+",""):gsub("%s+$","")
	if query == "" then return nil end
	local list = Players:GetPlayers()
	for _, p in ipairs(list) do
		if p ~= LP and (p.Name:lower() == query or p.DisplayName:lower() == query) then return p end
	end
	for _, p in ipairs(list) do
		if p ~= LP and (p.Name:lower():find(query,1,true) or p.DisplayName:lower():find(query,1,true)) then return p end
	end
	return nil
end

local function getTarget()
	if targetPlayer and targetPlayer.Parent ~= Players then
		targetPlayer, tChar, tHRP, tHum, tAnimator = nil, nil, nil, nil, nil
	end
	if not targetPlayer then
		targetPlayer = findPlayer(targetName)
		tChar, tHRP, tHum, tAnimator = nil, nil, nil, nil
	end
	if not targetPlayer then return false end

	local ch = targetPlayer.Character
	if ch ~= tChar then tChar, tHRP, tHum, tAnimator = ch, nil, nil, nil end
	if not ch then return false end
	if not (tHRP and tHRP.Parent) then tHRP = ch:FindFirstChild("HumanoidRootPart") end
	if not (tHum and tHum.Parent) then
		tHum = ch:FindFirstChildOfClass("Humanoid")
		tAnimator = tHum and tHum:FindFirstChildOfClass("Animator") or nil
	end
	return (tHRP and tHum and tHRP.Parent and tHum.Parent and tHum.Health > 0) and true or false
end

local function getControls()
	if controlsObj then return controlsObj end
	local ok, res = pcall(function()
		return require(LP:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule")):GetControls()
	end)
	if ok then controlsObj = res end
	return controlsObj
end

local function setMyControls(enabled)
	if not CONFIG.DisableControls then return end
	task.spawn(function()
		local c = getControls()
		if c then pcall(function() if enabled then c:Enable() else c:Disable() end end) end
	end)
end

local function setAnimateEnabled(enabled)
	if not (CONFIG.CopyAnimations and myChar) then return end
	local a = myChar:FindFirstChild("Animate")
	if a and (a:IsA("LocalScript") or a:IsA("Script")) then a.Disabled = not enabled end
end

local function stopAnimCopies()
	for _, tr in pairs(animTracks) do pcall(function() tr:Stop(0.15); tr:Destroy() end) end
	animTracks = {}
end

local function setAnimCopy(active)
	active = active and CONFIG.CopyAnimations
	if active == animCopyActive then return end
	animCopyActive = active
	if active then
		setAnimateEnabled(false)
		if myAnimator then
			for _, tr in ipairs(myAnimator:GetPlayingAnimationTracks()) do tr:Stop(0.1) end
		end
	else
		stopAnimCopies()
		setAnimateEnabled(true)
	end
end

local function syncAnimations()
	if not (myAnimator and tAnimator) then return end
	local ok, tracks = pcall(function() return tAnimator:GetPlayingAnimationTracks() end)
	if not ok then return end
	local seen = {}
	for _, tr in ipairs(tracks) do
		local id = tr.Animation and tr.Animation.AnimationId
		if id and id ~= "" then
			seen[id] = true
			local mine = animTracks[id]
			if not mine then
				local a = Instance.new("Animation"); a.AnimationId = id
				local loaded, track = pcall(function() return myAnimator:LoadAnimation(a) end)
				if loaded and track then
					mine = track
					animTracks[id] = track
					pcall(function()
						mine.Priority = tr.Priority
						mine.Looped = tr.Looped
						mine:Play(0.1, 1, tr.Speed)
					end)
				end
			end
			if mine then
				pcall(function()
					mine:AdjustSpeed(tr.Speed)
					if math.abs(mine.TimePosition - tr.TimePosition) > 0.12 then
						mine.TimePosition = tr.TimePosition
					end
					if not mine.IsPlaying then mine:Play(0.1, 1, tr.Speed) end
				end)
			end
		end
	end
	for id, tr in pairs(animTracks) do
		if not seen[id] then
			pcall(function() tr:Stop(0.1); tr:Destroy() end)
			animTracks[id] = nil
		end
	end
end

local function copyJumpStats()
	if not (myHum and tHum) then return end
	pcall(function()
		myHum.UseJumpPower = tHum.UseJumpPower
		if tHum.UseJumpPower then myHum.JumpPower = tHum.JumpPower else myHum.JumpHeight = tHum.JumpHeight end
	end)
end

--===================== КОПИРОВАНИЕ ДВИЖЕНИЙ ======================--
local function mimicStep(dt)
	local a = 1 - math.exp(-CONFIG.FollowSmooth * dt)
	currentOffset = currentOffset:Lerp(CONFIG.Offset, a)

	local goal = tHRP.CFrame * currentOffset
	myHRP.CFrame = myHRP.CFrame:Lerp(goal, a)                       -- позиция + поворот 1:1
	pcall(function() myHRP.AssemblyLinearVelocity = tHRP.AssemblyLinearVelocity end)

	myHum.WalkSpeed = tHum.WalkSpeed
	myHum:Move(tHum.MoveDirection, false)                           -- чтобы играла анимация бега

	local st = tHum:GetState()                                      -- прыжок, падение, плавание...
	if MIRROR_STATES[st] and myHum:GetState() ~= st then
		myHum:ChangeState(st)
	end
	if myHum.Sit ~= tHum.Sit then myHum.Sit = tHum.Sit end
end

--============================ ПОГОНЯ =============================--
local function computePath(goalPos)
	if not myHRP then return end
	computing, lastPathTime, lastPathGoal = true, os.clock(), goalPos
	local startPos = myHRP.Position
	task.spawn(function()
		local path = PathfindingService:CreatePath({
			AgentRadius = 2, AgentHeight = 5, AgentCanJump = true, AgentCanClimb = true, WaypointSpacing = 4,
		})
		local ok = pcall(function() path:ComputeAsync(startPos, goalPos) end)
		if ok and path.Status == Enum.PathStatus.Success then
			local wps = path:GetWaypoints()
			if #wps > 0 then waypoints, wpIndex = wps, math.min(2, #wps) end
		else
			waypoints = nil
		end
		computing = false
		path:Destroy()
	end)
end

local function chaseStep(dt, dist)
	myHum.WalkSpeed = math.max(CONFIG.ChaseSpeed, tHum.WalkSpeed)

	if not computing and (os.clock() - lastPathTime) >= CONFIG.RepathInterval then
		if not lastPathGoal or (lastPathGoal - tHRP.Position).Magnitude > 5 then
			computePath(tHRP.Position)
		end
	end

	local moved = false
	if waypoints and wpIndex <= #waypoints then
		local wp = waypoints[wpIndex]
		while wp and (myHRP.Position - wp.Position).Magnitude <= CONFIG.WaypointReach do
			wpIndex += 1
			wp = waypoints[wpIndex]
		end
		if wp then
			myHum:MoveTo(wp.Position)
			if wp.Action == Enum.PathWaypointAction.Jump and myHum.FloorMaterial ~= Enum.Material.Air then
				myHum:ChangeState(Enum.HumanoidStateType.Jumping)
			end
			moved = true
		end
	end
	if not moved then myHum:MoveTo(tHRP.Position) end

	-- цель прыгнула рядом — прыгаем следом
	if dist < 25 and tHum:GetState() == Enum.HumanoidStateType.Jumping
		and myHum.FloorMaterial ~= Enum.Material.Air then
		myHum:ChangeState(Enum.HumanoidStateType.Jumping)
	end

	-- антизастревание
	stuckTimer += dt
	if stuckTimer >= 0.6 then
		if (myHRP.Position - lastPos).Magnitude < 0.7 then
			myHum:ChangeState(Enum.HumanoidStateType.Jumping)
			lastPathGoal = nil
		end
		lastPos, stuckTimer = myHRP.Position, 0
	end
end

--=========================== УПРАВЛЕНИЕ ==========================--
local function updateUI()
	btnMimic.Text = "ПОВТОРЯТЬ: " .. (mode == "mimic" and "ВКЛ" or "ВЫКЛ")
	btnMimic.BackgroundColor3 = (mode == "mimic") and C.green or C.bg2
	btnChase.Text = "ПРЕСЛЕДОВАТЬ: " .. (mode == "chase" and "ВКЛ" or "ВЫКЛ")
	btnChase.BackgroundColor3 = (mode == "chase") and C.orange or C.bg2
end

local function startMode(m)
	targetName = box.Text
	local p = findPlayer(targetName)
	if not p then
		status.Text = "Игрок не найден: " .. tostring(targetName)
		return
	end
	targetPlayer = p
	tChar, tHRP, tHum, tAnimator = nil, nil, nil, nil
	getTarget()

	mode, syncing, waypoints, lastPathGoal = m, false, nil, nil
	currentOffset = (myHRP and tHRP) and tHRP.CFrame:ToObjectSpace(myHRP.CFrame) or CONFIG.Offset
	copyJumpStats()
	setMyControls(false)
	updateUI()
end

local function stopAll()
	mode = "off"
	setAnimCopy(false)
	waypoints = nil
	if myHum then
		myHum.WalkSpeed = defaultSpeed
		myHum:Move(Vector3.zero, false)
		if myHRP then myHum:MoveTo(myHRP.Position) end
	end
	setMyControls(true)
	updateUI()
	status.Text = "Выключено, управление возвращено."
end

btnMimic.Activated:Connect(function() if mode == "mimic" then stopAll() else startMode("mimic") end end)
btnChase.Activated:Connect(function() if mode == "chase" then stopAll() else startMode("chase") end end)
btnStop.Activated:Connect(stopAll)

box.FocusLost:Connect(function()
	targetName = box.Text
	targetPlayer, tChar, tHRP, tHum, tAnimator = nil, nil, nil, nil, nil
end)

UserInputService.InputBegan:Connect(function(input, gpe)
	if gpe then return end
	if input.KeyCode == CONFIG.ToggleGuiKey then gui.Enabled = not gui.Enabled end
end)

--=========================== ПЕРСОНАЖ ============================--
local function onCharacter(char)
	myChar = char
	myHRP  = char:WaitForChild("HumanoidRootPart", 10)
	myHum  = char:WaitForChild("Humanoid", 10)
	myAnimator = myHum and (myHum:FindFirstChildOfClass("Animator") or myHum:WaitForChild("Animator", 5))
	animTracks, animCopyActive, waypoints = {}, false, nil
	if myHum then defaultSpeed = myHum.WalkSpeed end
	if mode ~= "off" then
		setMyControls(false)
		currentOffset = CONFIG.Offset
	end
end
LP.CharacterAdded:Connect(function(c) task.spawn(onCharacter, c) end)
if LP.Character then task.spawn(onCharacter, LP.Character) end

--=========================== ГЛАВНЫЙ ЦИКЛ ========================--
RunService.Heartbeat:Connect(function(dt)
	if mode == "off" then return end

	if not (myChar and myChar.Parent and myHRP and myHRP.Parent and myHum and myHum.Parent) then
		status.Text = "Жду респавн..." return
	end
	if myHum.Health <= 0 then status.Text = "Я мёртв, жду респавн..." return end
	if not getTarget() then
		waypoints = nil
		setAnimCopy(false)
		status.Text = "Цель потеряна, ищу: " .. targetName
		return
	end

	local dist = (myHRP.Position - tHRP.Position).Magnitude
	local copying = false

	if mode == "mimic" then
		copying = true
		mimicStep(dt)
		status.Text = ("Повторяю %s | дист %.1f"):format(targetPlayer.Name, dist)
	else
		if dist <= CONFIG.SyncDistance or (syncing and dist <= CONFIG.SyncDistance * 1.5) then
			if not syncing then
				syncing = true
				currentOffset = tHRP.CFrame:ToObjectSpace(myHRP.CFrame)
			end
			copying = true
			mimicStep(dt)
			status.Text = ("Догнал %s — копирую | %.1f"):format(targetPlayer.Name, dist)
		else
			syncing = false
			chaseStep(dt, dist)
			status.Text = ("Догоняю %s | %.1f"):format(targetPlayer.Name, dist)
		end
	end

	setAnimCopy(copying)
	if animCopyActive then syncAnimations() end
end)

updateUI()
print("[MIMIC] GUI готов. RightShift — скрыть/показать.")
