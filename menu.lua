--==================================================================--
--  N E O N : // C T R L   v4   ·   green / black
--  RightShift окно · V velocity · F полёт · G блинк · H разморозка
--==================================================================--

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local StarterGui = game:GetService("StarterGui")

local plr = Players.LocalPlayer
if not plr then
	warn("[NEON] нужен клиентский запуск")
	return
end

local ID, TAG = "NEON_CTRL_V4", "NeonV4"
local ENV = (getgenv and getgenv()) or _G
if ENV[ID] then
	pcall(function() ENV[ID].unload() end)
	ENV[ID] = nil
end

local W, H = 640, 432
local HEAD, FOOT, RAIL = 44, 26, 138

local S = {
	WalkSpeed = 16,
	JumpPower = 50,
	HipHeight = 0,
	HipTouched = false,
	Gravity = 196.2,
	LockGravity = false,
	Loop = true,
	InfJump = false,
	AntiVoid = true,

	VelMode = "off",
	VelSpeed = 60,
	Accel = 0.2,
	Fly = false,
	FlySpeed = 60,
	FlyVertical = 45,
	Noclip = false,
	BreakJoints = true,
	BlinkDist = 25,

	HideGui = false,
	AutoHideNew = false,
	CoreChat = true,
	CoreBackpack = true,
	CoreList = true,
	CoreHealth = true,

	FOV = 70,
	KeepCam = true,
	ZoomMax = 128,
	FirstPerson = false,

	Hue = 0.33,
	Glow = 1,
	Alpha = 0.05,
	Scale = 1,
	Scan = true,
	Sound = true,
	Volume = 0.4,

	KeyToggle = Enum.KeyCode.RightShift,
	KeyVel = Enum.KeyCode.V,
	KeyFly = Enum.KeyCode.F,
	KeyBlink = Enum.KeyCode.G,
	KeyUnfreeze = Enum.KeyCode.H,
}

local conns = {}
local function bind(sig, fn)
	local c = sig:Connect(fn)
	table.insert(conns, c)
	return c
end

local refreshUI, toast, fitScale, syncMute, setOpen, setTab
local char, hum, root, att, lv
local win, winScale
local winOff = {x = 0, y = 0}

----------------------------------------------------------------
-- HELPERS
----------------------------------------------------------------
local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do
		o[k] = v
	end
	if parent then
		o.Parent = parent
	end
	return o
end

local function corner(o, r)
	return new("UICorner", {CornerRadius = UDim.new(0, r)}, o)
end

local T = {}
local paints, glows, grads = {}, {}, {}

local function rebuildTheme()
	local h = S.Hue
	T.neon = Color3.fromHSV(h, 0.85, 1)
	T.neon2 = Color3.fromHSV((h + 0.08) % 1, 0.8, 1)
	T.deep = Color3.fromHSV(h, 0.8, 0.25)
	T.line = Color3.fromHSV(h, 0.5, 0.3)
	T.bg = Color3.fromRGB(3, 6, 4)
	T.panel = Color3.fromRGB(7, 12, 9)
	T.surface = Color3.fromRGB(14, 22, 16)
	T.raised = Color3.fromRGB(22, 34, 25)
	T.text = Color3.fromRGB(220, 255, 230)
	T.muted = Color3.fromRGB(110, 148, 120)
	T.danger = Color3.fromRGB(255, 60, 90)
	T.warn = Color3.fromRGB(255, 195, 60)
	T.info = Color3.fromRGB(40, 220, 255)
end
rebuildTheme()

local function paint(o, prop, role)
	table.insert(paints, {o = o, p = prop, r = role})
	pcall(function() o[prop] = T[role] end)
	return o
end

local function stroke(o, th, role, tr)
	local s = new("UIStroke", {
		Thickness = th,
		Transparency = tr or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, o)
	paint(s, "Color", role)
	return s
end

local function grad(o, r1, r2, rot)
	local g = new("UIGradient", {Rotation = rot or 0}, o)
	g.Color = ColorSequence.new(T[r1], T[r2])
	table.insert(grads, {g = g, a = r1, b = r2})
	return g
end

local function halo(o, pad, tr, radius, z)
	local f = new("Frame", {
		Size = UDim2.new(1, pad * 2, 1, pad * 2),
		Position = UDim2.fromOffset(-pad, -pad),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = z or 1,
	}, o)
	corner(f, (radius or 8) + pad)
	local s = new("UIStroke", {
		Thickness = 2,
		Transparency = tr,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, f)
	paint(s, "Color", "neon")
	table.insert(glows, {s = s, base = tr})
	return f
end

local function applyTheme()
	rebuildTheme()
	local keep = {}
	for _, e in ipairs(paints) do
		if e.o and e.o.Parent then
			pcall(function() e.o[e.p] = T[e.r] end)
			table.insert(keep, e)
		end
	end
	paints = keep
	local kg = {}
	for _, g in ipairs(glows) do
		if g.s and g.s.Parent then
			g.s.Transparency = math.clamp(g.base - (S.Glow - 1) * 0.3, 0.02, 1)
			table.insert(kg, g)
		end
	end
	glows = kg
	local kd = {}
	for _, g in ipairs(grads) do
		if g.g and g.g.Parent then
			g.g.Color = ColorSequence.new(T[g.a], T[g.b])
			table.insert(kd, g)
		end
	end
	grads = kd
end

local function tw(o, t, props, style)
	local info = TweenInfo.new(t, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local x = TweenService:Create(o, info, props)
	x:Play()
	return x
end

local function lower(s)
	s = string.lower(tostring(s))
	s = s:gsub("([\208\209])([\128-\191])", function(a, b)
		local A, B = a:byte(), b:byte()
		if A == 208 and B >= 144 and B <= 159 then
			return string.char(208, B + 32)
		end
		if A == 208 and B >= 160 and B <= 175 then
			return string.char(209, B - 32)
		end
		if A == 208 and B == 129 then
			return string.char(209, 145)
		end
		return a .. b
	end)
	return s
end

local function fmt(v, step)
	if step < 0.1 then
		return string.format("%.2f", v)
	end
	if step < 1 then
		return string.format("%.1f", v)
	end
	return tostring(math.floor(v + 0.5))
end

----------------------------------------------------------------
-- GUI ROOT
----------------------------------------------------------------
local function bestGuiParent()
	local tries = {}
	if gethui then
		table.insert(tries, gethui)
	end
	table.insert(tries, function() return game:GetService("CoreGui") end)
	table.insert(tries, function() return plr:WaitForChild("PlayerGui") end)
	for _, f in ipairs(tries) do
		local ok, parent = pcall(f)
		if ok and parent then
			local probe = Instance.new("Folder")
			local ok2 = pcall(function() probe.Parent = parent end)
			probe:Destroy()
			if ok2 then
				return parent
			end
		end
	end
	return plr:WaitForChild("PlayerGui")
end

local guiParent = bestGuiParent()
for _, v in ipairs(guiParent:GetChildren()) do
	if v.Name == ID then
		v:Destroy()
	end
end

local screen = new("ScreenGui", {
	Name = ID,
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	DisplayOrder = 9999,
	ZIndexBehavior = Enum.ZIndexBehavior.Global,
}, guiParent)
pcall(function()
	if protectgui then
		protectgui(screen)
	elseif syn and syn.protect_gui then
		syn.protect_gui(screen)
	end
end)

----------------------------------------------------------------
-- SOUND
----------------------------------------------------------------
local sndOn = new("Sound", {SoundId = "rbxasset://sounds/electronicpingshort.wav", PlaybackSpeed = 1.5}, screen)
local sndOff = new("Sound", {SoundId = "rbxasset://sounds/electronicpingshort.wav", PlaybackSpeed = 0.85}, screen)
local sndClick = new("Sound", {SoundId = "rbxasset://sounds/clickfast.wav", PlaybackSpeed = 1.2}, screen)
local sndTab = new("Sound", {SoundId = "rbxasset://sounds/swoosh.wav", PlaybackSpeed = 1.6}, screen)

local function syncSounds()
	local v = math.clamp(S.Volume * 2, 0, 2)
	sndOn.Volume = 0.30 * v
	sndOff.Volume = 0.25 * v
	sndClick.Volume = 0.30 * v
	sndTab.Volume = 0.20 * v
end
syncSounds()

local function blip(kind)
	if not S.Sound then
		return
	end
	local s = sndClick
	if kind == "on" then s = sndOn end
	if kind == "off" then s = sndOff end
	if kind == "tab" then s = sndTab end
	pcall(function()
		s.TimePosition = 0
		s:Play()
	end)
end

----------------------------------------------------------------
-- CHARACTER LOGIC
----------------------------------------------------------------
local method, lastMode = "velocity", "auto"
local stuck, idle, lastPos = 0, 0, nil
local curVel = Vector3.zero
local realSpeed, lastRootPos, lastSafe, voidCd = 0, nil, nil, 0

local function bindChar(c)
	char = c
	hum = c:FindFirstChildOfClass("Humanoid") or c:WaitForChild("Humanoid", 10)
	root = c:FindFirstChild("HumanoidRootPart") or c:WaitForChild("HumanoidRootPart", 10)
	att, lv = nil, nil
	lastPos, stuck, idle, curVel = nil, 0, 0, Vector3.zero
	if hum and not S.HipTouched then
		S.HipHeight = hum.HipHeight
	end
end
if plr.Character then
	bindChar(plr.Character)
end

local function apply()
	if not hum or not hum.Parent then
		return
	end
	pcall(function()
		hum.WalkSpeed = S.WalkSpeed
		hum.UseJumpPower = true
		hum.JumpPower = S.JumpPower
		hum.JumpHeight = S.JumpPower * 0.144
		if S.HipTouched then
			hum.HipHeight = S.HipHeight
		end
	end)
	if S.LockGravity then
		pcall(function() workspace.Gravity = S.Gravity end)
	end
end

local function configure()
	if not lv then
		return
	end
	pcall(function()
		lv.RelativeTo = Enum.ActuatorRelativeTo.World
		lv.ForceLimitMode = Enum.ForceLimitMode.PerAxis
		lv.MaxAxesForce = Vector3.new(math.huge, math.huge, math.huge)
		lv.MaxPlanarAxesForce = Vector2.new(math.huge, math.huge)
		if S.Fly then
			lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
		else
			lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
			lv.PrimaryTangentAxis = Vector3.new(1, 0, 0)
			lv.SecondaryTangentAxis = Vector3.new(0, 0, 1)
		end
	end)
end

local function ensureVel()
	if not root or not root.Parent then
		return
	end
	if not att or att.Parent ~= root then
		att = new("Attachment", {Name = TAG .. "Att"}, root)
	end
	if not lv or lv.Parent ~= root then
		lv = new("LinearVelocity", {
			Name = TAG .. "LV",
			Attachment0 = att,
			VectorVelocity = Vector3.zero,
			Enabled = false,
		}, root)
		configure()
	end
end

local function unfreeze()
	if not char then
		return
	end
	if hum then
		pcall(function()
			if hum.PlatformStand then hum.PlatformStand = false end
			if hum.Sit then hum.Sit = false end
			local st = hum:GetState()
			if st == Enum.HumanoidStateType.Physics
			or st == Enum.HumanoidStateType.Ragdoll
			or st == Enum.HumanoidStateType.FallingDown then
				hum:ChangeState(Enum.HumanoidStateType.GettingUp)
			end
		end)
	end
	for _, p in ipairs(char:GetDescendants()) do
		if p:IsA("BasePart") and p.Anchored then
			pcall(function() p.Anchored = false end)
		end
	end
end

local function clearForeign()
	if not char then
		return
	end
	for _, o in ipairs(char:GetDescendants()) do
		if not string.find(o.Name, TAG, 1, true) then
			if o:IsA("BodyMover") or o:IsA("Constraint") then
				pcall(function() o:Destroy() end)
			elseif o:IsA("Weld") or o:IsA("WeldConstraint") then
				local a, b = o.Part0, o.Part1
				if a and b and (not a:IsDescendantOf(char) or not b:IsDescendantOf(char)) then
					pcall(function() o:Destroy() end)
				end
			end
		end
	end
end

local function setNoclip(on)
	if not char then
		return
	end
	for _, p in ipairs(char:GetDescendants()) do
		if p:IsA("BasePart") and p.Name ~= "Handle" then
			pcall(function() p.CanCollide = not on end)
		end
	end
end

local function getMoveDir()
	local d = Vector3.zero
	if hum then
		d = hum.MoveDirection
	end
	if d.Magnitude < 0.05 then
		local cam = workspace.CurrentCamera
		local cf = CFrame.new()
		if cam then
			cf = cam.CFrame
		end
		local look = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
		local right = Vector3.new(cf.RightVector.X, 0, cf.RightVector.Z)
		if look.Magnitude > 0 then look = look.Unit end
		if right.Magnitude > 0 then right = right.Unit end
		if UIS:IsKeyDown(Enum.KeyCode.W) or UIS:IsKeyDown(Enum.KeyCode.Up) then
			d = d + look
		end
		if UIS:IsKeyDown(Enum.KeyCode.S) or UIS:IsKeyDown(Enum.KeyCode.Down) then
			d = d - look
		end
		if UIS:IsKeyDown(Enum.KeyCode.D) or UIS:IsKeyDown(Enum.KeyCode.Right) then
			d = d + right
		end
		if UIS:IsKeyDown(Enum.KeyCode.A) or UIS:IsKeyDown(Enum.KeyCode.Left) then
			d = d - right
		end
	end
	d = Vector3.new(d.X, 0, d.Z)
	if d.Magnitude > 1 then
		d = d.Unit
	end
	return d
end

local function setMode(m)
	S.VelMode = m
	if m ~= "off" then
		lastMode = m
	end
	method = "velocity"
	if m == "cframe" then
		method = "cframe"
	end
	stuck, idle, lastPos, curVel = 0, 0, nil, Vector3.zero
	configure()
	if lv then
		lv.Enabled = false
		lv.VectorVelocity = Vector3.zero
	end
	if refreshUI then
		refreshUI()
	end
end

local function movementStep(dt)
	if not char or not root or not root.Parent then
		if lv then lv.Enabled = false end
		return
	end
	if S.VelMode == "off" and not S.Fly then
		if lv then lv.Enabled = false end
		return
	end

	unfreeze()

	local mode = S.VelMode
	if mode == "off" then
		mode = "velocity"
	end

	local dir = getMoveDir()
	local up = 0
	if S.Fly then
		if UIS:IsKeyDown(Enum.KeyCode.Space) then
			up = up + 1
		end
		if UIS:IsKeyDown(Enum.KeyCode.LeftControl) or UIS:IsKeyDown(Enum.KeyCode.C) then
			up = up - 1
		end
	end

	local hs = S.VelSpeed
	if S.Fly then
		hs = S.FlySpeed
	end
	local target = dir * hs + Vector3.new(0, up * S.FlyVertical, 0)
	local moving = target.Magnitude > 0.05
	curVel = curVel:Lerp(target, math.clamp(1 - S.Accel, 0.05, 1))

	if mode == "auto" then
		local pos = root.Position
		if lastPos and moving then
			if (pos - lastPos).Magnitude < hs * dt * 0.2 then
				stuck = stuck + dt
			else
				stuck = 0
			end
			if stuck > 0.25 then
				method = "cframe"
			end
		end
		if moving then
			idle = 0
		else
			idle = idle + dt
			if idle > 1.5 then
				method, stuck = "velocity", 0
			end
		end
		lastPos = pos
	end

	local use = method
	if mode == "cframe" then
		use = "cframe"
	elseif mode == "velocity" then
		use = "velocity"
	end

	if use == "cframe" then
		if lv then lv.Enabled = false end
		if moving and curVel.Magnitude > 0.05 then
			local delta = curVel * dt
			local ok = pcall(function() char:PivotTo(char:GetPivot() + delta) end)
			if not ok then
				pcall(function() root.CFrame = root.CFrame + delta end)
			end
		end
	else
		ensureVel()
		if not lv then
			return
		end
		if S.Fly then
			lv.Enabled = true
			pcall(function() lv.VectorVelocity = curVel end)
		elseif moving then
			lv.Enabled = true
			local ok = pcall(function()
				lv.PlaneVelocity = Vector2.new(curVel.X, curVel.Z)
			end)
			if not ok then
				pcall(function()
					lv.VectorVelocity = Vector3.new(curVel.X, root.AssemblyLinearVelocity.Y, curVel.Z)
				end)
			end
		else
			lv.Enabled = false
		end
	end
end

local function blink()
	if not char or not root then
		toast("Нет персонажа", "danger")
		return
	end
	local cam = workspace.CurrentCamera
	local look = root.CFrame.LookVector
	if cam then
		look = cam.CFrame.LookVector
	end
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < 0.01 then
		flat = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	end
	if flat.Magnitude < 0.01 then
		return
	end
	pcall(function() char:PivotTo(char:GetPivot() + flat.Unit * S.BlinkDist) end)
	blip("tab")
end

----------------------------------------------------------------
-- GUI CLEANER / CAMERA
----------------------------------------------------------------
local function isMine(g)
	return g == screen or g.Name == ID
end

local function hideGuis()
	local pg = plr:FindFirstChildOfClass("PlayerGui")
	if not pg then
		return
	end
	for _, g in ipairs(pg:GetChildren()) do
		if not isMine(g) and (g:IsA("ScreenGui") or g:IsA("BillboardGui") or g:IsA("SurfaceGui")) then
			pcall(function() g.Enabled = false end)
		end
	end
end

local function showGuis()
	local pg = plr:FindFirstChildOfClass("PlayerGui")
	if pg then
		for _, g in ipairs(pg:GetChildren()) do
			if g:IsA("ScreenGui") or g:IsA("BillboardGui") or g:IsA("SurfaceGui") then
				pcall(function() g.Enabled = true end)
			end
		end
	end
end

local function nukeGuis()
	local pg = plr:FindFirstChildOfClass("PlayerGui")
	if pg then
		for _, g in ipairs(pg:GetChildren()) do
			if not isMine(g) then
				pcall(function() g:Destroy() end)
			end
		end
	end
	pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, false) end)
end

local function syncCore()
	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, S.CoreChat)
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, S.CoreBackpack)
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, S.CoreList)
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, S.CoreHealth)
	end)
end

local function fixCamera()
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	pcall(function()
		if hum and hum.Parent then
			cam.CameraSubject = hum
		end
		cam.CameraType = Enum.CameraType.Custom
	end)
end

local function resetCamera()
	local oldCam = workspace.CurrentCamera
	local nc = Instance.new("Camera")
	nc.Name = "Camera"
	nc.FieldOfView = S.FOV
	if oldCam then
		nc.CFrame = oldCam.CFrame
	end
	nc.Parent = workspace
	nc.CameraType = Enum.CameraType.Custom
	nc.CameraSubject = hum
	workspace.CurrentCamera = nc
	if oldCam then
		pcall(function() oldCam:Destroy() end)
	end
	pcall(function()
		if S.FirstPerson then
			plr.CameraMode = Enum.CameraMode.LockFirstPerson
		else
			plr.CameraMode = Enum.CameraMode.Classic
		end
		plr.CameraMinZoomDistance = 0.5
		plr.CameraMaxZoomDistance = S.ZoomMax
	end)
	UIS.MouseBehavior = Enum.MouseBehavior.Default
	UIS.MouseIconEnabled = true
end

----------------------------------------------------------------
-- WINDOW
----------------------------------------------------------------
win = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(W, H),
	BackgroundColor3 = T.panel,
	BackgroundTransparency = S.Alpha,
	BorderSizePixel = 0,
	ZIndex = 10,
}, screen)
paint(win, "BackgroundColor3", "panel")
corner(win, 12)
local winStroke = stroke(win, 1.5, "neon", 0.28)
halo(win, 5, 0.74, 12, 9)
halo(win, 12, 0.88, 12, 8)
winScale = new("UIScale", {Scale = 1}, win)

local fx = new("Frame", {
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	ClipsDescendants = true,
	ZIndex = 11,
}, win)
corner(fx, 12)

local gridBox = new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 11}, fx)
for x = 0, W, 40 do
	local l = new("Frame", {
		Position = UDim2.fromOffset(x, 0),
		Size = UDim2.new(0, 1, 1, 0),
		BackgroundColor3 = T.line,
		BackgroundTransparency = 0.75,
		BorderSizePixel = 0,
		ZIndex = 11,
	}, gridBox)
	paint(l, "BackgroundColor3", "line")
end
for y = HEAD, H, 40 do
	local l = new("Frame", {
		Position = UDim2.fromOffset(0, y),
		Size = UDim2.new(1, 0, 0, 1),
		BackgroundColor3 = T.line,
		BackgroundTransparency = 0.75,
		BorderSizePixel = 0,
		ZIndex = 11,
	}, gridBox)
	paint(l, "BackgroundColor3", "line")
end

local scanBox = new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 12}, fx)
for y = 0, H, 12 do
	local l = new("Frame", {
		Position = UDim2.fromOffset(0, y),
		Size = UDim2.new(1, 0, 0, 1),
		BackgroundColor3 = T.neon,
		BackgroundTransparency = 0.965,
		BorderSizePixel = 0,
		ZIndex = 12,
	}, scanBox)
	paint(l, "BackgroundColor3", "neon")
end
local sweep = new("Frame", {
	Size = UDim2.new(1, 0, 0, 110),
	BackgroundColor3 = T.neon,
	BorderSizePixel = 0,
	ZIndex = 13,
}, scanBox)
paint(sweep, "BackgroundColor3", "neon")
new("UIGradient", {
	Rotation = 90,
	Transparency = NumberSequence.new(0.94, 1),
}, sweep)

local head = new("Frame", {
	Size = UDim2.new(1, 0, 0, HEAD),
	BackgroundColor3 = T.bg,
	BackgroundTransparency = 0.2,
	BorderSizePixel = 0,
	Active = true,
	ZIndex = 20,
}, win)
paint(head, "BackgroundColor3", "bg")
corner(head, 12)
local headPatch = new("Frame", {
	Position = UDim2.new(0, 0, 1, -12),
	Size = UDim2.new(1, 0, 0, 12),
	BackgroundColor3 = T.bg,
	BackgroundTransparency = 0.2,
	BorderSizePixel = 0,
	ZIndex = 20,
}, head)
paint(headPatch, "BackgroundColor3", "bg")
local headLine = new("Frame", {
	Position = UDim2.new(0, 0, 1, -1),
	Size = UDim2.new(1, 0, 0, 1),
	BackgroundColor3 = T.neon,
	BorderSizePixel = 0,
	ZIndex = 21,
}, head)
grad(headLine, "neon", "neon2", 0)

local logo = new("Frame", {
	Position = UDim2.fromOffset(12, 8),
	Size = UDim2.fromOffset(28, 28),
	BackgroundColor3 = T.deep,
	BorderSizePixel = 0,
	ZIndex = 22,
}, head)
paint(logo, "BackgroundColor3", "deep")
corner(logo, 8)
local logoStroke = stroke(logo, 1.5, "neon", 0.25)
halo(logo, 4, 0.7, 8, 21)
local logoTxt = new("TextLabel", {
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	Text = "//",
	Font = Enum.Font.Code,
	TextSize = 16,
	ZIndex = 23,
}, logo)
paint(logoTxt, "TextColor3", "neon")

local title = new("TextLabel", {
	Position = UDim2.fromOffset(50, 7),
	Size = UDim2.fromOffset(240, 18),
	BackgroundTransparency = 1,
	Text = "NEON://CTRL",
	Font = Enum.Font.Code,
	TextSize = 16,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 22,
}, head)
paint(title, "TextColor3", "text")

local sub = new("TextLabel", {
	Position = UDim2.fromOffset(51, 25),
	Size = UDim2.fromOffset(260, 12),
	BackgroundTransparency = 1,
	Text = "v4.0  ·  CLIENT  ·  " .. lower(plr.Name),
	Font = Enum.Font.Gotham,
	TextSize = 10,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 22,
}, head)
paint(sub, "TextColor3", "muted")

local function headBtn(text, w, xoff, role)
	local b = new("TextButton", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, xoff, 0, 9),
		Size = UDim2.fromOffset(w, 26),
		BackgroundColor3 = T.surface,
		Text = text,
		Font = Enum.Font.Code,
		TextSize = 11,
		AutoButtonColor = false,
		BorderSizePixel = 0,
		ZIndex = 23,
	}, head)
	paint(b, "BackgroundColor3", "surface")
	paint(b, "TextColor3", role)
	corner(b, 6)
	local st = stroke(b, 1, role, 0.45)
	b.MouseEnter:Connect(function() st.Transparency = 0.1 end)
	b.MouseLeave:Connect(function() st.Transparency = 0.45 end)
	return b
end

local muteBtn = headBtn("SND ON", 58, -12, "neon")
local ctrBtn = headBtn("ЦЕНТР", 52, -76, "info")
local minBtn = headBtn("-", 26, -134, "muted")
local clsBtn = headBtn("X", 26, -166, "danger")

local rail = new("Frame", {
	Position = UDim2.fromOffset(0, HEAD),
	Size = UDim2.new(0, RAIL, 0, H - HEAD - FOOT),
	BackgroundColor3 = T.bg,
	BackgroundTransparency = 0.35,
	BorderSizePixel = 0,
	ZIndex = 20,
}, win)
paint(rail, "BackgroundColor3", "bg")
local railLine = new("Frame", {
	Position = UDim2.new(1, -1, 0, 0),
	Size = UDim2.new(0, 1, 1, 0),
	BackgroundColor3 = T.line,
	BorderSizePixel = 0,
	ZIndex = 21,
}, rail)
paint(railLine, "BackgroundColor3", "line")

local indicator = new("Frame", {
	Position = UDim2.fromOffset(2, 18),
	Size = UDim2.fromOffset(3, 24),
	BackgroundColor3 = T.neon,
	BorderSizePixel = 0,
	ZIndex = 24,
}, rail)
paint(indicator, "BackgroundColor3", "neon")
corner(indicator, 2)
halo(indicator, 3, 0.6, 2, 23)

local content = new("Frame", {
	Position = UDim2.fromOffset(RAIL, HEAD),
	Size = UDim2.new(0, W - RAIL, 0, H - HEAD - FOOT),
	BackgroundTransparency = 1,
	ZIndex = 20,
}, win)

local searchBar = new("Frame", {
	Position = UDim2.fromOffset(10, 6),
	Size = UDim2.new(1, -20, 0, 26),
	BackgroundColor3 = T.surface,
	BorderSizePixel = 0,
	ZIndex = 22,
}, content)
paint(searchBar, "BackgroundColor3", "surface")
corner(searchBar, 8)
local searchStroke = stroke(searchBar, 1, "line", 0.25)
local searchIcon = new("TextLabel", {
	Position = UDim2.fromOffset(9, 0),
	Size = UDim2.fromOffset(20, 26),
	BackgroundTransparency = 1,
	Text = "//",
	Font = Enum.Font.Code,
	TextSize = 12,
	ZIndex = 23,
}, searchBar)
paint(searchIcon, "TextColor3", "neon")
local searchBox = new("TextBox", {
	Position = UDim2.fromOffset(30, 0),
	Size = UDim2.new(1, -62, 1, 0),
	BackgroundTransparency = 1,
	Text = "",
	PlaceholderText = "поиск по всем настройкам...",
	Font = Enum.Font.Gotham,
	TextSize = 12,
	TextXAlignment = Enum.TextXAlignment.Left,
	ClearTextOnFocus = false,
	ZIndex = 23,
}, searchBar)
paint(searchBox, "TextColor3", "text")
paint(searchBox, "PlaceholderColor3", "muted")
local searchClear = new("TextButton", {
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -8, 0.5, 0),
	Size = UDim2.fromOffset(20, 20),
	BackgroundTransparency = 1,
	Text = "X",
	Font = Enum.Font.Code,
	TextSize = 12,
	ZIndex = 23,
}, searchBar)
paint(searchClear, "TextColor3", "muted")

local pagesHolder = new("Frame", {
	Position = UDim2.fromOffset(10, 38),
	Size = UDim2.new(1, -20, 1, -44),
	BackgroundTransparency = 1,
	ClipsDescendants = true,
	ZIndex = 22,
}, content)

local foot = new("Frame", {
	Position = UDim2.new(0, 0, 1, -FOOT),
	Size = UDim2.new(1, 0, 0, FOOT),
	BackgroundColor3 = T.bg,
	BackgroundTransparency = 0.15,
	BorderSizePixel = 0,
	ZIndex = 20,
}, win)
paint(foot, "BackgroundColor3", "bg")
local footLine = new("Frame", {
	Size = UDim2.new(1, 0, 0, 1),
	BackgroundColor3 = T.line,
	BorderSizePixel = 0,
	ZIndex = 21,
}, foot)
paint(footLine, "BackgroundColor3", "line")

local statusDot = new("Frame", {
	Position = UDim2.fromOffset(12, 10),
	Size = UDim2.fromOffset(6, 6),
	BackgroundColor3 = T.neon,
	BorderSizePixel = 0,
	ZIndex = 22,
}, foot)
paint(statusDot, "BackgroundColor3", "neon")
corner(statusDot, 3)
local dotStroke = stroke(statusDot, 2, "neon", 0.6)

local function footLbl(x, w, role)
	local l = new("TextLabel", {
		Position = UDim2.fromOffset(x, 0),
		Size = UDim2.fromOffset(w, FOOT),
		BackgroundTransparency = 1,
		Text = "-",
		Font = Enum.Font.Code,
		TextSize = 10,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 22,
	}, foot)
	paint(l, "TextColor3", role)
	return l
end

local fState = footLbl(26, 74, "neon")
local fMode = footLbl(102, 168, "muted")
local fReal = footLbl(274, 118, "text")
local fFps = footLbl(396, 66, "muted")
local fPing = footLbl(466, 90, "muted")
local fHint = footLbl(560, 74, "line")
fHint.Text = "RSHIFT"

----------------------------------------------------------------
-- TOASTS
----------------------------------------------------------------
local toastBox = new("Frame", {
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -12, 1, -FOOT - 12),
	Size = UDim2.fromOffset(266, 210),
	BackgroundTransparency = 1,
	ZIndex = 100,
}, win)
new("UIListLayout", {
	Padding = UDim.new(0, 6),
	SortOrder = Enum.SortOrder.LayoutOrder,
	VerticalAlignment = Enum.VerticalAlignment.Bottom,
	HorizontalAlignment = Enum.HorizontalAlignment.Right,
}, toastBox)

local toastN = 0
toast = function(text, role, actionText, actionFn)
	role = role or "neon"
	toastN = toastN + 1
	local outer = new("Frame", {
		Size = UDim2.fromOffset(266, 44),
		BackgroundTransparency = 1,
		LayoutOrder = toastN,
		ZIndex = 100,
	}, toastBox)
	local inner = new("Frame", {
		Position = UDim2.fromOffset(30, 0),
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = T.panel,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 100,
	}, outer)
	paint(inner, "BackgroundColor3", "panel")
	corner(inner, 8)
	stroke(inner, 1, role, 0.35)
	local bar = new("Frame", {
		Position = UDim2.fromOffset(0, 8),
		Size = UDim2.fromOffset(3, 28),
		BackgroundColor3 = T[role],
		BorderSizePixel = 0,
		ZIndex = 101,
	}, inner)
	paint(bar, "BackgroundColor3", role)
	local tw2 = -22
	if actionText then
		tw2 = -84
	end
	local lbl = new("TextLabel", {
		Position = UDim2.fromOffset(12, 0),
		Size = UDim2.new(1, tw2, 1, 0),
		BackgroundTransparency = 1,
		Text = text,
		Font = Enum.Font.Gotham,
		TextSize = 11,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 101,
	}, inner)
	paint(lbl, "TextColor3", "text")
	if actionText then
		local ab = new("TextButton", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -8, 0.5, 0),
			Size = UDim2.fromOffset(66, 24),
			BackgroundColor3 = T.deep,
			Text = actionText,
			Font = Enum.Font.Code,
			TextSize = 11,
			AutoButtonColor = false,
			BorderSizePixel = 0,
			ZIndex = 102,
		}, inner)
		paint(ab, "BackgroundColor3", "deep")
		paint(ab, "TextColor3", role)
		corner(ab, 6)
		stroke(ab, 1, role, 0.4)
		ab.MouseButton1Click:Connect(function()
			blip("on")
			if actionFn then
				actionFn()
			end
			outer:Destroy()
		end)
	end
	tw(inner, 0.22, {Position = UDim2.fromOffset(0, 0), BackgroundTransparency = 0.05})
	local count = 0
	for _, c in ipairs(toastBox:GetChildren()) do
		if c:IsA("Frame") then
			count = count + 1
		end
	end
	if count > 4 then
		for _, c in ipairs(toastBox:GetChildren()) do
			if c:IsA("Frame") and c ~= outer then
				c:Destroy()
				break
			end
		end
	end
	task.delay(3.6, function()
		if not outer.Parent then
			return
		end
		tw(inner, 0.25, {Position = UDim2.fromOffset(30, 0), BackgroundTransparency = 1})
		task.delay(0.28, function()
			if outer.Parent then
				outer:Destroy()
			end
		end)
	end)
end

----------------------------------------------------------------
-- CONTROL FACTORY
----------------------------------------------------------------
local registry, readouts, orders = {}, {}, {}

local function rowBase(page, h, key)
	orders[page] = (orders[page] or 0) + 1
	return new("Frame", {
		Size = UDim2.new(1, -6, 0, h),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		LayoutOrder = orders[page],
		ZIndex = 23,
	}, page)
end

local function reg(row, page, key, sync)
	table.insert(registry, {row = row, home = page, order = row.LayoutOrder, key = lower(key), sync = sync})
end

local function section(page, text)
	local row = rowBase(page, 24, text)
	local l = new("TextLabel", {
		Size = UDim2.new(0, 180, 1, 0),
		BackgroundTransparency = 1,
		Text = "// " .. text,
		Font = Enum.Font.Code,
		TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 23,
	}, row)
	paint(l, "TextColor3", "neon")
	local ln = new("Frame", {
		Position = UDim2.new(0, 186, 0.5, 0),
		Size = UDim2.new(1, -190, 0, 1),
		BackgroundColor3 = T.line,
		BorderSizePixel = 0,
		ZIndex = 23,
	}, row)
	grad(ln, "line", "deep", 0)
	reg(row, page, text, function() end)
	return row
end

local function hint(page, text)
	local row = rowBase(page, 30, text)
	local l = new("TextLabel", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		Text = text,
		Font = Enum.Font.Gotham,
		TextSize = 11,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 23,
	}, row)
	paint(l, "TextColor3", "muted")
	reg(row, page, text, function() end)
	return row
end

local function slider(page, label, min, max, step, get, set)
	local row = rowBase(page, 46, label)
	local lbl = new("TextLabel", {
		Size = UDim2.new(1, -150, 0, 18),
		BackgroundTransparency = 1,
		Text = label,
		Font = Enum.Font.Gotham,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 23,
	}, row)
	paint(lbl, "TextColor3", "text")

	local box = new("TextBox", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -46, 0, 0),
		Size = UDim2.fromOffset(64, 20),
		BackgroundColor3 = T.surface,
		Text = "0",
		Font = Enum.Font.Code,
		TextSize = 12,
		ClearTextOnFocus = false,
		BorderSizePixel = 0,
		ZIndex = 24,
	}, row)
	paint(box, "BackgroundColor3", "surface")
	paint(box, "TextColor3", "neon")
	corner(box, 6)
	stroke(box, 1, "line", 0.25)

	local function stepBtn(txt, xoff)
		local b = new("TextButton", {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, xoff, 0, 0),
			Size = UDim2.fromOffset(20, 20),
			BackgroundColor3 = T.surface,
			Text = txt,
			Font = Enum.Font.Code,
			TextSize = 13,
			AutoButtonColor = false,
			BorderSizePixel = 0,
			ZIndex = 24,
		}, row)
		paint(b, "BackgroundColor3", "surface")
		paint(b, "TextColor3", "muted")
		corner(b, 6)
		stroke(b, 1, "line", 0.3)
		return b
	end
	local minus = stepBtn("-", -22)
	local plus = stepBtn("+", 0)

	local track = new("Frame", {
		Position = UDim2.new(0, 0, 0, 27),
		Size = UDim2.new(1, -2, 0, 8),
		BackgroundColor3 = T.surface,
		BorderSizePixel = 0,
		ZIndex = 23,
	}, row)
	paint(track, "BackgroundColor3", "surface")
	corner(track, 4)
	stroke(track, 1, "line", 0.25)

	local fill = new("Frame", {
		Size = UDim2.new(0, 0, 1, 0),
		BackgroundColor3 = T.neon,
		BorderSizePixel = 0,
		ZIndex = 24,
	}, track)
	corner(fill, 4)
	grad(fill, "neon", "neon2", 0)

	local knob = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 0, 0.5, 0),
		Size = UDim2.fromOffset(14, 14),
		BackgroundColor3 = T.neon,
		BorderSizePixel = 0,
		ZIndex = 26,
	}, track)
	paint(knob, "BackgroundColor3", "neon")
	corner(knob, 7)
	stroke(knob, 2, "bg", 0)
	halo(knob, 4, 0.55, 7, 25)

	local hit = new("TextButton", {
		Position = UDim2.new(0, -4, 0, 18),
		Size = UDim2.new(1, 8, 0, 26),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		ZIndex = 27,
	}, row)

	local sync
	sync = function()
		local v = math.clamp(get(), min, max)
		local a = (v - min) / (max - min)
		fill.Size = UDim2.new(a, 0, 1, 0)
		knob.Position = UDim2.new(a, 0, 0.5, 0)
		if not box:IsFocused() then
			box.Text = fmt(v, step)
		end
	end

	local function commit(v)
		v = math.clamp(v, min, max)
		set(v)
		sync()
	end

	local function fromX(x)
		local a = math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
		local v = min + (max - min) * a
		commit(math.floor(v / step + 0.5) * step)
	end

	local dragging = false
	hit.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			tw(knob, 0.12, {Size = UDim2.fromOffset(18, 18)})
			fromX(i.Position.X)
		end
	end)
	bind(UIS.InputChanged, function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			fromX(i.Position.X)
		end
	end)
	bind(UIS.InputEnded, function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then
			dragging = false
			tw(knob, 0.15, {Size = UDim2.fromOffset(14, 14)})
			blip("click")
		end
	end)
	box.FocusLost:Connect(function()
		local n = tonumber((box.Text:gsub(",", ".")))
		if n and n == n then
			commit(n)
		else
			sync()
		end
	end)
	minus.MouseButton1Click:Connect(function()
		commit(get() - step)
		blip("off")
	end)
	plus.MouseButton1Click:Connect(function()
		commit(get() + step)
		blip("on")
	end)

	sync()
	reg(row, page, label, sync)
	return sync
end

local function toggle(page, label, get, set)
	orders[page] = (orders[page] or 0) + 1
	local row = new("TextButton", {
		Size = UDim2.new(1, -6, 0, 32),
		BackgroundColor3 = T.surface,
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		BorderSizePixel = 0,
		LayoutOrder = orders[page],
		ZIndex = 23,
	}, page)
	paint(row, "BackgroundColor3", "surface")
	corner(row, 8)
	local rst = stroke(row, 1, "line", 0.85)

	local lbl = new("TextLabel", {
		Position = UDim2.fromOffset(10, 0),
		Size = UDim2.new(1, -110, 1, 0),
		BackgroundTransparency = 1,
		Text = label,
		Font = Enum.Font.Gotham,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 24,
	}, row)
	paint(lbl, "TextColor3", "text")

	local state = new("TextLabel", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -60, 0.5, 0),
		Size = UDim2.fromOffset(30, 16),
		BackgroundTransparency = 1,
		Text = "OFF",
		Font = Enum.Font.Code,
		TextSize = 10,
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 24,
	}, row)

	local pill = new("Frame", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -8, 0.5, 0),
		Size = UDim2.fromOffset(46, 22),
		BackgroundColor3 = T.surface,
		BorderSizePixel = 0,
		ZIndex = 24,
	}, row)
	corner(pill, 11)
	local pst = stroke(pill, 1, "line", 0.3)

	local knob = new("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 3, 0.5, 0),
		Size = UDim2.fromOffset(16, 16),
		BackgroundColor3 = T.muted,
		BorderSizePixel = 0,
		ZIndex = 25,
	}, pill)
	corner(knob, 8)

	local sync
	sync = function()
		local on = get() and true or false
		state.Text = on and "ON" or "OFF"
		if on then
			state.TextColor3 = T.neon
			pill.BackgroundColor3 = T.deep
			pst.Color = T.neon
			pst.Transparency = 0.15
			knob.BackgroundColor3 = T.neon
			tw(knob, 0.16, {Position = UDim2.new(1, -19, 0.5, 0)})
		else
			state.TextColor3 = T.muted
			pill.BackgroundColor3 = T.surface
			pst.Color = T.line
			pst.Transparency = 0.35
			knob.BackgroundColor3 = T.muted
			tw(knob, 0.16, {Position = UDim2.new(0, 3, 0.5, 0)})
		end
	end

	row.MouseEnter:Connect(function()
		tw(row, 0.12, {BackgroundTransparency = 0.55})
		rst.Transparency = 0.5
	end)
	row.MouseLeave:Connect(function()
		tw(row, 0.15, {BackgroundTransparency = 1})
		rst.Transparency = 0.85
	end)
	row.MouseButton1Click:Connect(function()
		local nv = not get()
		set(nv)
		sync()
		blip(nv and "on" or "off")
	end)

	sync()
	reg(row, page, label, sync)
	return function(v)
		set(v)
		sync()
	end
end

local function button(page, label, role, fn)
	orders[page] = (orders[page] or 0) + 1
	local b = new("TextButton", {
		Size = UDim2.new(1, -6, 0, 32),
		BackgroundColor3 = T.surface,
		Text = label,
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		AutoButtonColor = false,
		BorderSizePixel = 0,
		LayoutOrder = orders[page],
		ZIndex = 23,
	}, page)
	paint(b, "BackgroundColor3", "surface")
	paint(b, "TextColor3", role)
	corner(b, 8)
	local st = stroke(b, 1, role, 0.4)
	b.MouseEnter:Connect(function()
		tw(b, 0.12, {BackgroundColor3 = T.raised})
		st.Transparency = 0.05
	end)
	b.MouseLeave:Connect(function()
		tw(b, 0.16, {BackgroundColor3 = T.surface})
		st.Transparency = 0.4
	end)
	b.MouseButton1Click:Connect(function()
		blip("click")
		if fn then
			fn(b)
		end
	end)
	reg(b, page, label, function() end)
	return b
end

local function segment(page, label, options, get, set)
	local row = rowBase(page, 52, label)
	local lbl = new("TextLabel", {
		Size = UDim2.new(1, 0, 0, 16),
		BackgroundTransparency = 1,
		Text = label,
		Font = Enum.Font.Gotham,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 23,
	}, row)
	paint(lbl, "TextColor3", "text")

	local n = #options
	local btns = {}
	local sync
	for i, opt in ipairs(options) do
		local b = new("TextButton", {
			Position = UDim2.new((i - 1) / n, 2, 0, 22),
			Size = UDim2.new(1 / n, -4, 0, 26),
			BackgroundColor3 = T.surface,
			Text = opt[1],
			Font = Enum.Font.Code,
			TextSize = 11,
			AutoButtonColor = false,
			BorderSizePixel = 0,
			ZIndex = 24,
		}, row)
		paint(b, "BackgroundColor3", "surface")
		corner(b, 6)
		local st = stroke(b, 1, "line", 0.35)
		table.insert(btns, {b = b, st = st, v = opt[2]})
		b.MouseButton1Click:Connect(function()
			set(opt[2])
			sync()
			blip("on")
		end)
	end
	sync = function()
		local cur = get()
		for _, e in ipairs(btns) do
			local on = (e.v == cur)
			e.b.BackgroundColor3 = on and T.deep or T.surface
			e.b.TextColor3 = on and T.neon or T.muted
			e.st.Color = on and T.neon or T.line
			e.st.Transparency = on and 0.1 or 0.4
		end
	end
	sync()
	reg(row, page, label, sync)
	return sync
end

local function chips(page, label, values, set)
	local row = rowBase(page, 26, label)
	local n = #values
	for i, v in ipairs(values) do
		local b = new("TextButton", {
			Position = UDim2.new((i - 1) / n, 2, 0, 0),
			Size = UDim2.new(1 / n, -4, 1, 0),
			BackgroundColor3 = T.surface,
			Text = tostring(v),
			Font = Enum.Font.Code,
			TextSize = 11,
			AutoButtonColor = false,
			BorderSizePixel = 0,
			ZIndex = 24,
		}, row)
		paint(b, "BackgroundColor3", "surface")
		paint(b, "TextColor3", "muted")
		corner(b, 6)
		local st = stroke(b, 1, "line", 0.35)
		b.MouseEnter:Connect(function()
			b.TextColor3 = T.neon
			st.Color = T.neon
		end)
		b.MouseLeave:Connect(function()
			b.TextColor3 = T.muted
			st.Color = T.line
		end)
		b.MouseButton1Click:Connect(function()
			set(v)
			blip("on")
			refreshUI()
		end)
	end
	reg(row, page, label, function() end)
	return row
end

local function readout(page, label, fn)
	local row = rowBase(page, 22, label)
	local l = new("TextLabel", {
		Size = UDim2.new(0.6, 0, 1, 0),
		BackgroundTransparency = 1,
		Text = label,
		Font = Enum.Font.Gotham,
		TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 23,
	}, row)
	paint(l, "TextColor3", "muted")
	local val = new("TextLabel", {
		Position = UDim2.new(0.6, 0, 0, 0),
		Size = UDim2.new(0.4, -4, 1, 0),
		BackgroundTransparency = 1,
		Text = "-",
		Font = Enum.Font.Code,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 23,
	}, row)
	paint(val, "TextColor3", "neon")
	table.insert(readouts, {lbl = val, fn = fn})
	reg(row, page, label, function() end)
	return row
end

----------------------------------------------------------------
-- PAGES
----------------------------------------------------------------
local pages = {}
local function makePage(id)
	local p = new("ScrollingFrame", {
		Name = id,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 3,
		ScrollBarImageTransparency = 0.25,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ElasticBehavior = Enum.ElasticBehavior.Never,
		Visible = false,
		ZIndex = 22,
	}, pagesHolder)
	paint(p, "ScrollBarImageColor3", "neon")
	new("UIListLayout", {Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder}, p)
	new("UIPadding", {PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 12), PaddingRight = UDim.new(0, 6)}, p)
	pages[id] = p
	return p
end

local pMove = makePage("move")
local pFly = makePage("fly")
local pGui = makePage("gui")
local pCam = makePage("cam")
local pUI = makePage("ui")
local pPre = makePage("pre")
local pFind = makePage("find")

---------------- 01 ХОДЬБА ----------------
section(pMove, "СКОРОСТЬ")
slider(pMove, "WalkSpeed", 0, 500, 1,
	function() return S.WalkSpeed end,
	function(v) S.WalkSpeed = v apply() end)
chips(pMove, "walkspeed пресеты", {16, 50, 100, 250, 500}, function(v) S.WalkSpeed = v apply() end)
slider(pMove, "JumpPower", 0, 500, 1,
	function() return S.JumpPower end,
	function(v) S.JumpPower = v apply() end)
chips(pMove, "jumppower прыжок пресеты", {50, 100, 200, 350}, function(v) S.JumpPower = v apply() end)
slider(pMove, "HipHeight (рост)", -2, 12, 0.1,
	function() return S.HipHeight end,
	function(v) S.HipHeight = v S.HipTouched = true apply() end)

section(pMove, "ПОВЕДЕНИЕ")
toggle(pMove, "Ставить значения каждый кадр",
	function() return S.Loop end,
	function(v) S.Loop = v end)
toggle(pMove, "Бесконечный прыжок",
	function() return S.InfJump end,
	function(v) S.InfJump = v end)
toggle(pMove, "Анти-войд (спасать из бездны)",
	function() return S.AntiVoid end,
	function(v) S.AntiVoid = v end)

section(pMove, "ГРАВИТАЦИЯ")
slider(pMove, "Gravity", 0, 400, 0.5,
	function() return S.Gravity end,
	function(v) S.Gravity = v pcall(function() workspace.Gravity = v end) end)
toggle(pMove, "Держать гравитацию",
	function() return S.LockGravity end,
	function(v) S.LockGravity = v end)
button(pMove, ">> СБРОС 16 / 50 / 196.2", "info", function()
	S.WalkSpeed = 16
	S.JumpPower = 50
	S.Gravity = 196.2
	S.HipTouched = false
	if hum then
		S.HipHeight = hum.HipHeight
	end
	pcall(function() workspace.Gravity = 196.2 end)
	apply()
	refreshUI()
	toast("Значения сброшены", "info")
end)
readout(pMove, "реальная скорость", function() return string.format("%.1f st/s", realSpeed) end)
readout(pMove, "состояние", function()
	if not hum then
		return "нет персонажа"
	end
	local s = tostring(hum:GetState())
	return (s:gsub("Enum.HumanoidStateType.", ""))
end)

---------------- 02 VELOCITY / ПОЛЁТ ----------------
section(pFly, "РЕЖИМ ДВИЖЕНИЯ")
segment(pFly, "Способ движения", {{"OFF", "off"}, {"VELOCITY", "velocity"}, {"CFRAME", "cframe"}, {"AUTO", "auto"}},
	function() return S.VelMode end,
	function(v) setMode(v) end)
hint(pFly, "VELOCITY — LinearVelocity с бесконечной силой. CFRAME — телепорт каждый кадр, работает даже в анкоре. AUTO — сам переключится, если тебя держат.")
slider(pFly, "VelSpeed (ходьба)", 0, 500, 1,
	function() return S.VelSpeed end,
	function(v) S.VelSpeed = v end)
slider(pFly, "Accel (плавность разгона)", 0, 0.95, 0.05,
	function() return S.Accel end,
	function(v) S.Accel = v end)

section(pFly, "ПОЛЁТ")
local flyToggle = toggle(pFly, "Полёт  (F)",
	function() return S.Fly end,
	function(v)
		S.Fly = v
		configure()
		if lv and not v then
			lv.Enabled = false
		end
	end)
slider(pFly, "FlySpeed (горизонталь)", 5, 400, 1,
	function() return S.FlySpeed end,
	function(v) S.FlySpeed = v end)
chips(pFly, "flyspeed пресеты полёт", {30, 60, 120, 250}, function(v) S.FlySpeed = v end)
slider(pFly, "FlyVertical (вверх / вниз)", 5, 300, 1,
	function() return S.FlyVertical end,
	function(v) S.FlyVertical = v end)
hint(pFly, "Space — вверх, LeftCtrl или C — вниз. Полёт работает даже при VelMode = OFF.")
toggle(pFly, "Noclip (сквозь стены)",
	function() return S.Noclip end,
	function(v)
		S.Noclip = v
		if not v then
			setNoclip(false)
		end
	end)
toggle(pFly, "Ломать чужие фиксаторы",
	function() return S.BreakJoints end,
	function(v) S.BreakJoints = v end)
button(pFly, ">> РАЗМОРОЗИТЬ СЕЙЧАС (H)", "warn", function()
	unfreeze()
	clearForeign()
	toast("Анкор и чужие констрейнты сняты", "warn")
end)

section(pFly, "БЛИНК")
slider(pFly, "Дистанция блинка", 5, 200, 1,
	function() return S.BlinkDist end,
	function(v) S.BlinkDist = v end)
button(pFly, ">> БЛИНК ВПЕРЁД (G)", "neon", function() blink() end)
readout(pFly, "активный метод", function()
	if S.VelMode == "off" and not S.Fly then
		return "выключено"
	end
	return method
end)
readout(pFly, "реальная скорость", function() return string.format("%.1f st/s", realSpeed) end)

---------------- 03 GUI ----------------
section(pGui, "ЧУЖИЕ ИНТЕРФЕЙСЫ")
toggle(pGui, "Гасить все чужие GUI",
	function() return S.HideGui end,
	function(v)
		S.HideGui = v
		if not v then
			showGuis()
		end
	end)
toggle(pGui, "Гасить новые GUI автоматически",
	function() return S.AutoHideNew end,
	function(v)
		S.AutoHideNew = v
		if v then
			hideGuis()
		end
	end)
local nukeArmed = false
button(pGui, ">> УДАЛИТЬ ВСЕ GUI", "danger", function(b)
	if not nukeArmed then
		nukeArmed = true
		b.Text = "!! ТОЧНО? ЖМИ ЕЩЁ РАЗ"
		task.delay(3, function()
			nukeArmed = false
			if b.Parent then
				b.Text = ">> УДАЛИТЬ ВСЕ GUI"
			end
		end)
	else
		nukeArmed = false
		b.Text = ">> УДАЛИТЬ ВСЕ GUI"
		nukeGuis()
		toast("Все GUI удалены (необратимо)", "danger")
	end
end)
button(pGui, ">> ПОКАЗАТЬ GUI ОБРАТНО", "info", function()
	showGuis()
	syncCore()
	toast("Видимость GUI восстановлена", "info")
end)

section(pGui, "СТАНДАРТНЫЕ ЭЛЕМЕНТЫ")
toggle(pGui, "Чат", function() return S.CoreChat end, function(v) S.CoreChat = v syncCore() end)
toggle(pGui, "Бэкпак", function() return S.CoreBackpack end, function(v) S.CoreBackpack = v syncCore() end)
toggle(pGui, "Список игроков", function() return S.CoreList end, function(v) S.CoreList = v syncCore() end)
toggle(pGui, "Здоровье", function() return S.CoreHealth end, function(v) S.CoreHealth = v syncCore() end)
readout(pGui, "чужих ScreenGui", function()
	local pg = plr:FindFirstChildOfClass("PlayerGui")
	local n = 0
	if pg then
		for _, g in ipairs(pg:GetChildren()) do
			if g:IsA("ScreenGui") and not isMine(g) then
				n = n + 1
			end
		end
	end
	return tostring(n)
end)

---------------- 04 КАМЕРА ----------------
section(pCam, "ОБЗОР")
slider(pCam, "FieldOfView", 30, 120, 1,
	function() return S.FOV end,
	function(v) S.FOV = v pcall(function() workspace.CurrentCamera.FieldOfView = v end) end)
toggle(pCam, "Держать камеру на персонаже",
	function() return S.KeepCam end,
	function(v) S.KeepCam = v end)
segment(pCam, "Режим камеры", {{"CLASSIC", false}, {"FIRST PERSON", true}},
	function() return S.FirstPerson end,
	function(v)
		S.FirstPerson = v
		pcall(function()
			if v then
				plr.CameraMode = Enum.CameraMode.LockFirstPerson
			else
				plr.CameraMode = Enum.CameraMode.Classic
			end
		end)
	end)
slider(pCam, "Макс. зум", 10, 500, 1,
	function() return S.ZoomMax end,
	function(v) S.ZoomMax = v pcall(function() plr.CameraMaxZoomDistance = v end) end)
button(pCam, ">> ПЕРЕСОЗДАТЬ КАМЕРУ", "info", function()
	bindChar(plr.Character or plr.CharacterAdded:Wait())
	resetCamera()
	toast("Камера пересоздана", "info")
end)
button(pCam, ">> ЦЕНТРИРОВАТЬ ОКНО", "neon", function()
	winOff.x = 0
	winOff.y = 0
	tw(win, 0.3, {Position = UDim2.fromScale(0.5, 0.5)}, Enum.EasingStyle.Back)
end)
readout(pCam, "тип камеры", function()
	local c = workspace.CurrentCamera
	if not c then
		return "нет"
	end
	return (tostring(c.CameraType):gsub("Enum.CameraType.", ""))
end)

---------------- 05 ИНТЕРФЕЙС ----------------
section(pUI, "НЕОН")
slider(pUI, "Оттенок", 0, 1, 0.01,
	function() return S.Hue end,
	function(v) S.Hue = v applyTheme() end)
slider(pUI, "Сила свечения", 0, 1.5, 0.05,
	function() return S.Glow end,
	function(v) S.Glow = v applyTheme() end)
slider(pUI, "Прозрачность панели", 0, 0.6, 0.02,
	function() return S.Alpha end,
	function(v) S.Alpha = v win.BackgroundTransparency = v end)
slider(pUI, "Масштаб окна", 0.6, 1.4, 0.05,
	function() return S.Scale end,
	function(v) S.Scale = v fitScale() end)
toggle(pUI, "Скан-линии", function() return S.Scan end, function(v) S.Scan = v scanBox.Visible = v end)

section(pUI, "ЗВУК")
toggle(pUI, "Звуки интерфейса",
	function() return S.Sound end,
	function(v) S.Sound = v syncMute() end)
slider(pUI, "Громкость", 0, 1, 0.05,
	function() return S.Volume end,
	function(v) S.Volume = v syncSounds() end)

section(pUI, "КЛАВИШИ")
hint(pUI, "Клик по строке → нажми нужную клавишу. ESC — отмена.")
local capturing = nil
local keySyncs = {}
local function keyRow(label, field)
	orders[pUI] = (orders[pUI] or 0) + 1
	local row = new("TextButton", {
		Size = UDim2.new(1, -6, 0, 34),
		BackgroundColor3 = T.surface,
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		BorderSizePixel = 0,
		LayoutOrder = orders[pUI],
		ZIndex = 23,
	}, pUI)
	paint(row, "BackgroundColor3", "surface")
	corner(row, 8)
	local st = stroke(row, 1, "line", 0.8)
	local lbl = new("TextLabel", {
		Position = UDim2.fromOffset(10, 0),
		Size = UDim2.new(1, -140, 1, 0),
		BackgroundTransparency = 1,
		Text = label,
		Font = Enum.Font.Gotham,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 24,
	}, row)
	paint(lbl, "TextColor3", "text")
	local chip = new("TextLabel", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -8, 0.5, 0),
		Size = UDim2.fromOffset(112, 22),
		BackgroundColor3 = T.deep,
		Text = S[field].Name,
		Font = Enum.Font.Code,
		TextSize = 11,
		BorderSizePixel = 0,
		ZIndex = 24,
	}, row)
	paint(chip, "BackgroundColor3", "deep")
	corner(chip, 6)
	stroke(chip, 1, "neon", 0.35)
	local sync
	sync = function()
		if capturing and capturing.field == field then
			chip.Text = "НАЖМИ..."
			chip.TextColor3 = T.warn
		else
			chip.Text = S[field].Name
			chip.TextColor3 = T.neon
		end
	end
	row.MouseEnter:Connect(function()
		tw(row, 0.12, {BackgroundTransparency = 0.55})
		st.Transparency = 0.4
	end)
	row.MouseLeave:Connect(function()
		tw(row, 0.15, {BackgroundTransparency = 1})
		st.Transparency = 0.8
	end)
	row.MouseButton1Click:Connect(function()
		capturing = {field = field}
		blip("on")
		refreshUI()
	end)
	table.insert(keySyncs, sync)
	reg(row, pUI, label .. " клавиша", sync)
	sync()
end
keyRow("Показать / скрыть панель", "KeyToggle")
keyRow("Velocity вкл/выкл", "KeyVel")
keyRow("Полёт вкл/выкл", "KeyFly")
keyRow("Блинк вперёд", "KeyBlink")
keyRow("Разморозка", "KeyUnfreeze")
button(pUI, ">> СБРОС КЛАВИШ", "info", function()
	S.KeyToggle = Enum.KeyCode.RightShift
	S.KeyVel = Enum.KeyCode.V
	S.KeyFly = Enum.KeyCode.F
	S.KeyBlink = Enum.KeyCode.G
	S.KeyUnfreeze = Enum.KeyCode.H
	capturing = nil
	refreshUI()
	toast("Клавиши сброшены", "info")
end)
button(pUI, ">> СБРОС ТЕМЫ", "neon", function()
	S.Hue = 0.33
	S.Glow = 1
	S.Alpha = 0.05
	S.Scale = 1
	S.Scan = true
	scanBox.Visible = true
	win.BackgroundTransparency = S.Alpha
	applyTheme()
	fitScale()
	refreshUI()
	toast("Тема сброшена к зелёному неону", "neon")
end)

---------------- 06 ПРЕСЕТЫ ----------------
local presets = ENV.NEON_PRESETS_V4
if type(presets) ~= "table" then
	presets = {}
	table.insert(presets, {name = "ПРОГУЛКА", ws = 16, jp = 50, vel = "off", fly = false, noclip = false})
	table.insert(presets, {name = "СПРИНТ", ws = 90, jp = 90, vel = "off", fly = false, noclip = false})
	table.insert(presets, {name = "ВЕЛО-ТЕСТ", ws = 16, jp = 50, vel = "auto", fly = false, noclip = false})
	table.insert(presets, {name = "ПОЛЁТ", ws = 16, jp = 50, vel = "velocity", fly = true, noclip = true})
end
ENV.NEON_PRESETS_V4 = presets

section(pPre, "СОХРАНИТЬ ТЕКУЩИЕ")
local nameRow = rowBase(pPre, 32, "имя пресета сохранить")
local nameBox = new("TextBox", {
	Size = UDim2.new(1, -104, 1, 0),
	BackgroundColor3 = T.surface,
	Text = "",
	PlaceholderText = "имя пресета...",
	Font = Enum.Font.Gotham,
	TextSize = 12,
	ClearTextOnFocus = false,
	TextXAlignment = Enum.TextXAlignment.Left,
	BorderSizePixel = 0,
	ZIndex = 24,
}, nameRow)
paint(nameBox, "BackgroundColor3", "surface")
paint(nameBox, "TextColor3", "text")
paint(nameBox, "PlaceholderColor3", "muted")
corner(nameBox, 8)
stroke(nameBox, 1, "line", 0.3)
new("UIPadding", {PaddingLeft = UDim.new(0, 10)}, nameBox)
local saveBtn = new("TextButton", {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, 0, 0, 0),
	Size = UDim2.fromOffset(98, 32),
	BackgroundColor3 = T.deep,
	Text = "СОХРАНИТЬ",
	Font = Enum.Font.GothamBold,
	TextSize = 11,
	AutoButtonColor = false,
	BorderSizePixel = 0,
	ZIndex = 24,
}, nameRow)
paint(saveBtn, "BackgroundColor3", "deep")
paint(saveBtn, "TextColor3", "neon")
corner(saveBtn, 8)
stroke(saveBtn, 1, "neon", 0.3)
reg(nameRow, pPre, "имя пресета сохранить", function() end)

section(pPre, "БИБЛИОТЕКА")
orders[pPre] = (orders[pPre] or 0) + 1
local listBox = new("Frame", {
	Size = UDim2.new(1, -6, 0, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	BackgroundTransparency = 1,
	LayoutOrder = orders[pPre],
	ZIndex = 23,
}, pPre)
new("UIListLayout", {Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder}, listBox)

local function loadPreset(p)
	S.WalkSpeed = p.ws or 16
	S.JumpPower = p.jp or 50
	S.Fly = p.fly and true or false
	S.Noclip = p.noclip and true or false
	setMode(p.vel or "off")
	configure()
	setNoclip(S.Noclip)
	apply()
	refreshUI()
	toast("Пресет «" .. p.name .. "» загружен", "neon")
end

local renderPresets
renderPresets = function()
	for _, c in ipairs(listBox:GetChildren()) do
		if c:IsA("Frame") then
			c:Destroy()
		end
	end
	for i, p in ipairs(presets) do
		local row = new("Frame", {
			Size = UDim2.new(1, 0, 0, 44),
			BackgroundColor3 = T.surface,
			BorderSizePixel = 0,
			LayoutOrder = i,
			ZIndex = 24,
		}, listBox)
		paint(row, "BackgroundColor3", "surface")
		corner(row, 8)
		stroke(row, 1, "line", 0.35)
		local nm = new("TextLabel", {
			Position = UDim2.fromOffset(10, 5),
			Size = UDim2.new(1, -110, 0, 16),
			BackgroundTransparency = 1,
			Text = p.name,
			Font = Enum.Font.Code,
			TextSize = 13,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 25,
		}, row)
		paint(nm, "TextColor3", "neon")
		local info = new("TextLabel", {
			Position = UDim2.fromOffset(10, 23),
			Size = UDim2.new(1, -110, 0, 14),
			BackgroundTransparency = 1,
			Text = "WS " .. tostring(p.ws) .. " · JP " .. tostring(p.jp) .. " · " .. string.upper(tostring(p.vel)),
			Font = Enum.Font.Gotham,
			TextSize = 10,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 25,
		}, row)
		paint(info, "TextColor3", "muted")
		local lb = new("TextButton", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -34, 0.5, 0),
			Size = UDim2.fromOffset(56, 24),
			BackgroundColor3 = T.deep,
			Text = "LOAD",
			Font = Enum.Font.Code,
			TextSize = 11,
			AutoButtonColor = false,
			BorderSizePixel = 0,
			ZIndex = 26,
		}, row)
		paint(lb, "BackgroundColor3", "deep")
		paint(lb, "TextColor3", "neon")
		corner(lb, 6)
		stroke(lb, 1, "neon", 0.35)
		lb.MouseButton1Click:Connect(function()
			blip("on")
			loadPreset(p)
		end)
		local db = new("TextButton", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -6, 0.5, 0),
			Size = UDim2.fromOffset(24, 24),
			BackgroundColor3 = T.surface,
			Text = "X",
			Font = Enum.Font.Code,
			TextSize = 12,
			AutoButtonColor = false,
			BorderSizePixel = 0,
			ZIndex = 26,
		}, row)
		paint(db, "BackgroundColor3", "surface")
		paint(db, "TextColor3", "danger")
		corner(db, 6)
		stroke(db, 1, "danger", 0.45)
		db.MouseButton1Click:Connect(function()
			blip("off")
			local idx = i
			local removed = table.remove(presets, idx)
			renderPresets()
			toast("Удалён «" .. removed.name .. "»", "danger", "ВЕРНУТЬ", function()
				table.insert(presets, idx, removed)
				renderPresets()
			end)
		end)
	end
end

saveBtn.MouseButton1Click:Connect(function()
	blip("on")
	local nm = nameBox.Text
	if nm == "" then
		nm = "ПРЕСЕТ " .. tostring(#presets + 1)
	end
	table.insert(presets, {
		name = string.upper(nm),
		ws = S.WalkSpeed,
		jp = S.JumpPower,
		vel = S.VelMode,
		fly = S.Fly,
		noclip = S.Noclip,
	})
	nameBox.Text = ""
	renderPresets()
	toast("Пресет сохранён", "neon")
end)
renderPresets()

----------------------------------------------------------------
-- TABS
----------------------------------------------------------------
local TABS = {
	{"move", "01", "ХОДЬБА"},
	{"fly", "02", "VELOCITY"},
	{"gui", "03", "GUI"},
	{"cam", "04", "КАМЕРА"},
	{"ui", "05", "ИНТЕРФЕЙС"},
	{"pre", "06", "ПРЕСЕТЫ"},
}
local tabBtns = {}
local activeTab = "move"
local searching = false

local function paintTabs()
	for _, t in ipairs(tabBtns) do
		local on = (t.id == activeTab) and not searching
		t.b.BackgroundTransparency = on and 0 or 1
		t.b.BackgroundColor3 = on and T.deep or T.surface
		t.st.Color = on and T.neon or T.line
		t.st.Transparency = on and 0.2 or 0.85
		t.badge.TextColor3 = on and T.neon or T.muted
		t.lbl.TextColor3 = on and T.text or T.muted
	end
end

setTab = function(id, silent)
	activeTab = id
	for k, p in pairs(pages) do
		p.Visible = (k == id) and not searching
	end
	pages.find.Visible = searching
	paintTabs()
	if not searching then
		for i, t in ipairs(tabBtns) do
			if t.id == id then
				tw(indicator, 0.25, {Position = UDim2.fromOffset(2, 10 + (i - 1) * 44 + 8)}, Enum.EasingStyle.Back)
			end
		end
		local p = pages[id]
		p.Position = UDim2.fromOffset(16, 0)
		tw(p, 0.24, {Position = UDim2.fromOffset(0, 0)})
		if not silent then
			blip("tab")
		end
	end
end

for i, t in ipairs(TABS) do
	local b = new("TextButton", {
		Position = UDim2.fromOffset(8, 10 + (i - 1) * 44),
		Size = UDim2.new(1, -16, 0, 40),
		BackgroundColor3 = T.surface,
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		BorderSizePixel = 0,
		ZIndex = 23,
	}, rail)
	paint(b, "BackgroundColor3", "surface")
	corner(b, 8)
	local st = stroke(b, 1, "line", 0.85)
	local badge = new("TextLabel", {
		Position = UDim2.fromOffset(10, 0),
		Size = UDim2.fromOffset(24, 40),
		BackgroundTransparency = 1,
		Text = t[2],
		Font = Enum.Font.Code,
		TextSize = 11,
		ZIndex = 24,
	}, b)
	paint(badge, "TextColor3", "muted")
	local lbl = new("TextLabel", {
		Position = UDim2.fromOffset(38, 0),
		Size = UDim2.new(1, -44, 1, 0),
		BackgroundTransparency = 1,
		Text = t[3],
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 24,
	}, b)
	paint(lbl, "TextColor3", "muted")
	local entry = {id = t[1], b = b, st = st, badge = badge, lbl = lbl}
	table.insert(tabBtns, entry)
	b.MouseEnter:Connect(function()
		if activeTab ~= entry.id or searching then
			tw(b, 0.12, {BackgroundTransparency = 0.55})
			st.Transparency = 0.5
		end
	end)
	b.MouseLeave:Connect(function()
		if activeTab ~= entry.id or searching then
			tw(b, 0.15, {BackgroundTransparency = 1})
			st.Transparency = 0.85
		end
	end)
	b.MouseButton1Click:Connect(function()
		if searching then
			searchBox.Text = ""
		end
		setTab(entry.id)
	end)
end

local unloadBtn = new("TextButton", {
	Position = UDim2.new(0, 8, 1, -40),
	Size = UDim2.new(1, -16, 0, 30),
	BackgroundColor3 = T.surface,
	Text = "ВЫГРУЗИТЬ",
	Font = Enum.Font.GothamBold,
	TextSize = 11,
	AutoButtonColor = false,
	BorderSizePixel = 0,
	ZIndex = 23,
}, rail)
paint(unloadBtn, "BackgroundColor3", "surface")
paint(unloadBtn, "TextColor3", "danger")
corner(unloadBtn, 8)
stroke(unloadBtn, 1, "danger", 0.45)

----------------------------------------------------------------
-- SEARCH
----------------------------------------------------------------
local function applySearch(q)
	q = lower(q)
	searching = (q ~= "")
	if searching then
		local found = 0
		for _, e in ipairs(registry) do
			if e.row and e.row.Parent and string.find(e.key, q, 1, true) then
				e.row.Parent = pages.find
				e.row.LayoutOrder = e.order
				found = found + 1
			end
		end
		if found == 0 then
			local nf = new("TextLabel", {
				Size = UDim2.new(1, -6, 0, 40),
				BackgroundTransparency = 1,
				Text = "ничего не найдено",
				Font = Enum.Font.Gotham,
				TextSize = 12,
				LayoutOrder = 0,
				ZIndex = 23,
			}, pages.find)
			paint(nf, "TextColor3", "muted")
		end
		searchStroke.Color = T.neon
		searchStroke.Transparency = 0.15
	else
		for _, e in ipairs(registry) do
			if e.row and e.row.Parent then
				e.row.Parent = e.home
				e.row.LayoutOrder = e.order
			end
		end
		for _, c in ipairs(pages.find:GetChildren()) do
			if c:IsA("TextLabel") then
				c:Destroy()
			end
		end
		searchStroke.Color = T.line
		searchStroke.Transparency = 0.25
	end
	for k, p in pairs(pages) do
		p.Visible = (k == activeTab) and not searching
	end
	pages.find.Visible = searching
	paintTabs()
end
searchBox:GetPropertyChangedSignal("Text"):Connect(function()
	applySearch(searchBox.Text)
end)
searchClear.MouseButton1Click:Connect(function()
	searchBox.Text = ""
	blip("off")
end)

refreshUI = function()
	for _, e in ipairs(registry) do
		if e.sync and e.row and e.row.Parent then
			pcall(e.sync)
		end
	end
	paintTabs()
end

----------------------------------------------------------------
-- SCALE / DRAG / MINIMIZE
----------------------------------------------------------------
local orb = new("TextButton", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 0.9, 0),
	Size = UDim2.fromOffset(54, 54),
	BackgroundColor3 = T.panel,
	Text = "//",
	Font = Enum.Font.Code,
	TextSize = 20,
	AutoButtonColor = false,
	BorderSizePixel = 0,
	Visible = false,
	ZIndex = 60,
}, screen)
paint(orb, "BackgroundColor3", "panel")
paint(orb, "TextColor3", "neon")
corner(orb, 27)
stroke(orb, 2, "neon", 0.15)
halo(orb, 6, 0.6, 27, 59)
halo(orb, 13, 0.85, 27, 58)

fitScale = function()
	local cam = workspace.CurrentCamera
	local vp = Vector2.new(1280, 720)
	if cam then
		vp = cam.ViewportSize
	end
	local s = math.clamp(math.min(vp.X / (W + 50), vp.Y / (H + 50)), 0.42, 1.3) * S.Scale
	winScale.Scale = s
	return s
end

local opened = true
setOpen = function(v)
	opened = v
	win.Visible = v
	orb.Visible = not v
	if v then
		local target = fitScale()
		winScale.Scale = target * 0.94
		tw(winScale, 0.28, {Scale = target}, Enum.EasingStyle.Back)
		blip("tab")
	else
		blip("off")
	end
end
minBtn.MouseButton1Click:Connect(function() setOpen(false) end)
orb.MouseButton1Click:Connect(function() setOpen(true) end)

do
	local dragging, startPos, startOff = false, nil, nil
	head.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			startPos = i.Position
			startOff = {x = winOff.x, y = winOff.y}
		end
	end)
	bind(UIS.InputEnded, function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
	bind(UIS.InputChanged, function(i)
		if not dragging then
			return
		end
		if i.UserInputType ~= Enum.UserInputType.MouseMovement and i.UserInputType ~= Enum.UserInputType.Touch then
			return
		end
		local cam = workspace.CurrentCamera
		local vp = Vector2.new(1280, 720)
		if cam then
			vp = cam.ViewportSize
		end
		local mx = math.max(0, vp.X / 2 - win.AbsoluteSize.X / 2 - 6)
		local my = math.max(0, vp.Y / 2 - win.AbsoluteSize.Y / 2 - 6)
		local d = i.Position - startPos
		winOff.x = math.clamp(startOff.x + d.X, -mx, mx)
		winOff.y = math.clamp(startOff.y + d.Y, -my, my)
		win.Position = UDim2.new(0.5, winOff.x, 0.5, winOff.y)
	end)
end

syncMute = function()
	if S.Sound then
		muteBtn.Text = "SND ON"
		muteBtn.TextColor3 = T.neon
	else
		muteBtn.Text = "SND OFF"
		muteBtn.TextColor3 = T.muted
	end
end
muteBtn.MouseButton1Click:Connect(function()
	S.Sound = not S.Sound
	syncMute()
	refreshUI()
	if S.Sound then
		blip("on")
	end
end)
ctrBtn.MouseButton1Click:Connect(function()
	winOff.x = 0
	winOff.y = 0
	tw(win, 0.32, {Position = UDim2.fromScale(0.5, 0.5)}, Enum.EasingStyle.Back)
	blip("click")
end)

----------------------------------------------------------------
-- UNLOAD
----------------------------------------------------------------
local function unload()
	for _, c in ipairs(conns) do
		pcall(function() c:Disconnect() end)
	end
	conns = {}
	pcall(function() if lv then lv:Destroy() end end)
	pcall(function() if att then att:Destroy() end end)
	pcall(function()
		if hum then
			hum.WalkSpeed = 16
			hum.UseJumpPower = true
			hum.JumpPower = 50
		end
	end)
	pcall(function() workspace.Gravity = 196.2 end)
	setNoclip(false)
	showGuis()
	pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, true) end)
	pcall(function() workspace.CurrentCamera.FieldOfView = 70 end)
	pcall(function() screen:Destroy() end)
	ENV[ID] = nil
end

local clsArmed = false
clsBtn.MouseButton1Click:Connect(function()
	if not clsArmed then
		clsArmed = true
		toast("Выгрузить полностью? Нажми X ещё раз", "danger")
		task.delay(3, function() clsArmed = false end)
	else
		unload()
	end
end)
local unloadArmed = false
unloadBtn.MouseButton1Click:Connect(function()
	blip("off")
	if not unloadArmed then
		unloadArmed = true
		unloadBtn.Text = "ТОЧНО?"
		task.delay(3, function()
			unloadArmed = false
			if unloadBtn.Parent then
				unloadBtn.Text = "ВЫГРУЗИТЬ"
			end
		end)
	else
		unload()
	end
end)

----------------------------------------------------------------
-- HOTKEYS
----------------------------------------------------------------
bind(UIS.InputBegan, function(input, gpe)
	if input.UserInputType ~= Enum.UserInputType.Keyboard then
		return
	end
	if capturing then
		if input.KeyCode ~= Enum.KeyCode.Unknown then
			if input.KeyCode ~= Enum.KeyCode.Escape then
				S[capturing.field] = input.KeyCode
				toast("Назначено: " .. input.KeyCode.Name, "neon")
			end
			capturing = nil
			refreshUI()
			blip("on")
		end
		return
	end
	if UIS:GetFocusedTextBox() then
		return
	end
	local k = input.KeyCode
	if k == S.KeyToggle then
		setOpen(not opened)
		return
	end
	if gpe then
		return
	end
	if k == S.KeyVel then
		if S.VelMode == "off" then
			setMode(lastMode)
		else
			setMode("off")
		end
		toast("Движение: " .. string.upper(S.VelMode), "neon")
	elseif k == S.KeyFly then
		flyToggle(not S.Fly)
		toast("Полёт: " .. (S.Fly and "ON" or "OFF"), "neon")
	elseif k == S.KeyBlink then
		blink()
	elseif k == S.KeyUnfreeze then
		unfreeze()
		clearForeign()
		toast("Персонаж разморожен", "warn")
	end
end)

bind(UIS.JumpRequest, function()
	if S.InfJump and hum then
		pcall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end)
	end
end)

----------------------------------------------------------------
-- EVENTS
----------------------------------------------------------------
local pg = plr:FindFirstChildOfClass("PlayerGui")
if pg then
	bind(pg.ChildAdded, function(g)
		if S.AutoHideNew and not isMine(g) and g:IsA("ScreenGui") then
			task.wait(0.05)
			pcall(function() g.Enabled = false end)
		end
	end)
end

bind(plr.CharacterAdded, function(c)
	bindChar(c)
	task.wait(0.15)
	apply()
	if S.Noclip then
		setNoclip(true)
	end
	fixCamera()
	refreshUI()
	toast("Респавн — значения восстановлены", "info")
end)

bind(workspace:GetPropertyChangedSignal("CurrentCamera"), function()
	fitScale()
	fixCamera()
end)

----------------------------------------------------------------
-- LOOPS
----------------------------------------------------------------
local slowAcc = 0
bind(RunService.Stepped, function(_, dt)
	movementStep(math.min(dt, 0.1))
end)

bind(RunService.Heartbeat, function(dt)
	dt = dt or 0.016
	if S.Loop then
		apply()
	end
	if root and root.Parent then
		if lastRootPos then
			local d = root.Position - lastRootPos
			local sp = Vector2.new(d.X, d.Z).Magnitude / math.max(dt, 0.001)
			realSpeed = realSpeed + (sp - realSpeed) * 0.25
		end
		lastRootPos = root.Position
		if hum and hum.FloorMaterial ~= Enum.Material.Air and root.Position.Y > -50 then
			lastSafe = root.Position
		end
		voidCd = math.max(0, voidCd - dt)
		if S.AntiVoid and root.Position.Y < -200 and lastSafe and voidCd == 0 then
			voidCd = 3
			pcall(function() char:PivotTo(CFrame.new(lastSafe + Vector3.new(0, 6, 0))) end)
			toast("Анти-войд: вернул на безопасную точку", "warn")
		end
	else
		lastRootPos = nil
		realSpeed = 0
	end

	slowAcc = slowAcc + dt
	if slowAcc >= 0.15 then
		slowAcc = 0
		if S.HideGui then
			hideGuis()
		end
		if S.Noclip then
			setNoclip(true)
		end
		if S.BreakJoints and (S.VelMode ~= "off" or S.Fly) then
			clearForeign()
		end
		if S.KeepCam then
			fixCamera()
		end
		pcall(function() workspace.CurrentCamera.FieldOfView = S.FOV end)
	end
end)

local t, frames, fpsAcc, fps, statAcc = 0, 0, 0, 60, 0
bind(RunService.RenderStepped, function(dt)
	t = t + dt
	frames = frames + 1
	fpsAcc = fpsAcc + dt
	if fpsAcc >= 0.5 then
		fps = math.floor(frames / fpsAcc + 0.5)
		frames = 0
		fpsAcc = 0
	end

	if win.Visible then
		if S.Scan then
			sweep.Position = UDim2.fromOffset(0, ((t * 70) % (H + 140)) - 140)
		end
		logoStroke.Transparency = 0.22 + math.sin(t * 3) * 0.18
		dotStroke.Transparency = 0.5 + math.sin(t * 4) * 0.3
		winStroke.Transparency = 0.26 + math.sin(t * 1.6) * 0.08
	end

	statAcc = statAcc + dt
	if statAcc >= 0.2 then
		statAcc = 0
		local active = (S.VelMode ~= "off") or S.Fly
		fState.Text = active and "АКТИВЕН" or "ГОТОВ"
		fState.TextColor3 = active and T.neon or T.muted
		fMode.Text = "MODE " .. string.upper(S.VelMode) .. (S.Fly and " +FLY" or "")
		fReal.Text = string.format("REAL %.1f st/s", realSpeed)
		fFps.Text = "FPS " .. tostring(fps)
		local ok, ping = pcall(function() return math.floor(plr:GetNetworkPing() * 1000) end)
		fPing.Text = ok and ("PING " .. ping .. "ms") or "PING -"
		fHint.Text = S.KeyToggle.Name
		for _, r in ipairs(readouts) do
			if r.lbl and r.lbl.Parent then
				local ok2, v = pcall(r.fn)
				if ok2 then
					r.lbl.Text = tostring(v)
				end
			end
		end
	end
end)

----------------------------------------------------------------
-- BOOT
----------------------------------------------------------------
applyTheme()
syncMute()
syncCore()
setTab("move", true)
setMode("off")
apply()
fixCamera()
local target = fitScale()
winScale.Scale = target * 0.9
tw(winScale, 0.45, {Scale = target}, Enum.EasingStyle.Back)
refreshUI()

task.delay(0.35, function()
	blip("tab")
	toast("NEON://CTRL v4 загружен · " .. S.KeyToggle.Name, "neon")
end)

ENV[ID] = {gui = screen, conns = conns, unload = unload, settings = S}
print("[NEON v4] RShift окно · V velocity · F полёт · G блинк · H разморозка")
