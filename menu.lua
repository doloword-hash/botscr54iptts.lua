--==================================================================--
--   N E O N : // C T R L   ·   v8.0 RELEASE
--   velocity · fly · vfly · smart mini panel · usage analytics · config
--   RightShift окно · M мини · V velocity · F полёт · B VFLY · G блинк · H разморозка
--==================================================================--

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local StarterGui = game:GetService("StarterGui")
local HttpService = game:GetService("HttpService")

local plr = Players.LocalPlayer
if not plr then
	warn("[NEON] Нужен клиентский запуск: executor или LocalScript")
	return
end

local ID, TAG, INF = "NEON_CTRL_V8", "NeonV8", math.huge
local ENV = (getgenv and getgenv()) or _G

for _, key in ipairs({"QwenSpeedJumpGui", "NEON_CTRL_V3", "NEON_CTRL_V4", "NEON_CTRL_V5", "NEON_CTRL_V6", "NEON_CTRL_V7", ID}) do
	local old = ENV[key]
	if type(old) == "table" then
		if old.unload then pcall(old.unload) end
		if old.conns then
			for _, c in ipairs(old.conns) do pcall(function() c:Disconnect() end) end
		end
		if old.gui then pcall(function() old.gui:Destroy() end) end
	end
	ENV[key] = nil
end

----------------------------------------------------------------
-- STATE
----------------------------------------------------------------
local DEFAULTS = {
	WalkSpeed = 16, JumpPower = 50, HipHeight = 0, HipTouched = false,
	Gravity = 196.2, LockGravity = false, Loop = true, InfJump = false, AntiVoid = true,

	VelMode = "off", VelSpeed = 60, Accel = 0.2,
	Fly = false, FlySpeed = 60, FlyVertical = 45,
	Noclip = false, BreakJoints = true, BlinkDist = 25,

	VFly = false, VFlyMode = "auto", VFlySpeed = 90, VFlyVertical = 60,
	VFlyBoost = 2.5, VFlyAccel = 0.15, VFlyTurn = true, VFlyLevel = false,
	VFlyAuto = false, VFlyNoclip = false,

	HideGui = false, AutoHideNew = false,
	CoreChat = true, CoreBackpack = true, CoreList = true, CoreHealth = true,

	FOV = 70, KeepCam = true, ZoomMax = 128, FirstPerson = false,

	Hue = 0.33, Glow = 1, Alpha = 0.05, Scale = 1,
	Scan = true, Grid = true, Sound = true, Volume = 0.4,

	MiniShow = true, MiniLock = false, MiniFold = false,
	MiniScale = 1, MiniAlpha = 0.06, MiniW = 244, MiniX = 24, MiniY = 150,
	MiniMode = "auto", MiniCount = 8,
	MiniItems = {"walkspeed", "jumppower", "velmode", "velspeed", "fly", "flyspeed", "vfly", "noclip"},
	MiniPins = {},

	AutoSave = true, AutoLoad = true,

	KeyToggle = Enum.KeyCode.RightShift, KeyMini = Enum.KeyCode.M, KeyVel = Enum.KeyCode.V,
	KeyFly = Enum.KeyCode.F, KeyVFly = Enum.KeyCode.B, KeyBlink = Enum.KeyCode.G,
	KeyUnfreeze = Enum.KeyCode.H,
}

local S = {}
for k, v in pairs(DEFAULTS) do
	if type(v) == "table" then
		local copy = {}
		for i, x in ipairs(v) do copy[i] = x end
		S[k] = copy
	else
		S[k] = v
	end
end

local PLAIN, KEYFIELDS, LISTFIELDS = {}, {}, {}
for k, v in pairs(DEFAULTS) do
	local ty = typeof(v)
	if ty == "EnumItem" then
		table.insert(KEYFIELDS, k)
	elseif ty == "table" then
		table.insert(LISTFIELDS, k)
	else
		table.insert(PLAIN, k)
	end
end
table.sort(PLAIN)
table.sort(KEYFIELDS)
table.sort(LISTFIELDS)

local W, H = 680, 540
local HEAD, FOOT, RAIL = 44, 26, 146
local MH = {slider = 40, toggle = 28, cycle = 28, button = 28}

local T, REG = {}, {paints = {}, glows = {}, grads = {}}
local CH, MV, VH, STAT = {}, {}, {}, {}
local UI, PAGES, ACT = {}, {}, {}
local RT = {
	conns = {}, syncs = {}, registry = {}, readouts = {}, orders = {},
	presets = {}, uses = {}, bumpAt = {}, capturing = nil,
	opened = true, activeTab = "move", searching = false, refreshing = false,
	winOff = {x = 0, y = 0}, dirty = false, saved = nil, lastSave = "—",
	toastN = 0, reported = {}, dragging = false,
	miniSel = {}, miniSet = {}, miniSig = "", miniDirty = true, miniBuildAt = 0,
	maxUses = 1, editorFilter = "all",
}

CH.char, CH.hum, CH.root, CH.att, CH.lv = nil, nil, nil, nil, nil
MV.method, MV.lastMode, MV.stuck, MV.idle, MV.lastPos, MV.cur = "velocity", "auto", 0, 0, nil, Vector3.zero
VH.root, VH.bv, VH.bg, VH.vel, VH.collide = nil, nil, nil, Vector3.zero, {}
VH.method, VH.stuck, VH.idle, VH.lastPos, VH.speed, VH.ownCd = "force", 0, 0, nil, 0, 0
STAT.real, STAT.lastPos, STAT.safe, STAT.voidCd = 0, nil, nil, 0
STAT.t, STAT.frames, STAT.fpsAcc, STAT.fps = 0, 0, 0, 60
STAT.statAcc, STAT.slowAcc, STAT.cfgAcc, STAT.autoAcc = 0, 0, 0, 0

local refresh, toast, applyAll, fitScale, layoutMini, setMiniOpen
local renderPresets, syncHeader, setTab, setOpen, unload
local rebuildMini, miniSelection, requestMini

local function bind(sig, fn)
	local c = sig:Connect(fn)
	table.insert(RT.conns, c)
	return c
end

local function guard(fn)
	return function(...)
		local ok, err = pcall(fn, ...)
		if not ok then
			local msg = tostring(err)
			if not RT.reported[msg] then
				RT.reported[msg] = true
				warn("[NEON] " .. msg)
			end
		end
	end
end

local function bump(id)
	local now = os.clock()
	local last = RT.bumpAt[id]
	if last and now - last < 0.35 then return end
	RT.bumpAt[id] = now
	RT.uses[id] = (RT.uses[id] or 0) + 1
	RT.miniDirty = true
end

----------------------------------------------------------------
-- HELPERS
----------------------------------------------------------------
local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	if parent then o.Parent = parent end
	return o
end

local function corner(o, r)
	return new("UICorner", {CornerRadius = UDim.new(0, r)}, o)
end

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
	table.insert(REG.paints, {o = o, p = prop, r = role})
	pcall(function() o[prop] = T[role] end)
	return o
end

local function stroke(o, th, role, tr)
	local s = new("UIStroke", {
		Thickness = th, Transparency = tr or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, o)
	paint(s, "Color", role)
	return s
end

local function grad(o, r1, r2, rot)
	local g = new("UIGradient", {Rotation = rot or 0}, o)
	g.Color = ColorSequence.new(T[r1], T[r2])
	table.insert(REG.grads, {g = g, a = r1, b = r2})
	return g
end

local function halo(o, pad, tr, radius, z)
	local f = new("Frame", {
		Size = UDim2.new(1, pad * 2, 1, pad * 2),
		Position = UDim2.fromOffset(-pad, -pad),
		BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = z or 1,
	}, o)
	corner(f, (radius or 8) + pad)
	local s = new("UIStroke", {
		Thickness = 2, Transparency = tr,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, f)
	paint(s, "Color", "neon")
	table.insert(REG.glows, {s = s, base = tr})
	return f
end

local function applyTheme()
	rebuildTheme()
	local keep = {}
	for _, e in ipairs(REG.paints) do
		if e.o and e.o.Parent then
			pcall(function() e.o[e.p] = T[e.r] end)
			table.insert(keep, e)
		end
	end
	REG.paints = keep
	local kg = {}
	for _, g in ipairs(REG.glows) do
		if g.s and g.s.Parent then
			g.s.Transparency = math.clamp(g.base - (S.Glow - 1) * 0.3, 0.02, 1)
			table.insert(kg, g)
		end
	end
	REG.glows = kg
	local kd = {}
	for _, g in ipairs(REG.grads) do
		if g.g and g.g.Parent then
			g.g.Color = ColorSequence.new(T[g.a], T[g.b])
			table.insert(kd, g)
		end
	end
	REG.grads = kd
end

local function tw(o, t, props, style)
	local x = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad), props)
	x:Play()
	return x
end

local function lower(s)
	s = string.lower(tostring(s))
	s = s:gsub("([\208\209])([\128-\191])", function(a, b)
		local A, B = a:byte(), b:byte()
		if A == 208 and B >= 144 and B <= 159 then return string.char(208, B + 32) end
		if A == 208 and B >= 160 and B <= 175 then return string.char(209, B - 32) end
		if A == 208 and B == 129 then return string.char(209, 145) end
		return a .. b
	end)
	return s
end

local function fmt(v, step)
	if step < 0.1 then return string.format("%.2f", v) end
	if step < 1 then return string.format("%.1f", v) end
	return tostring(math.floor(v + 0.5))
end

local function viewport()
	local cam = workspace.CurrentCamera
	if cam then return cam.ViewportSize end
	return Vector2.new(1280, 720)
end

local function scrollStyle(sf, thick)
	sf.ScrollBarThickness = thick or 4
	sf.ScrollBarImageTransparency = 0.15
	sf.BorderSizePixel = 0
	sf.ElasticBehavior = Enum.ElasticBehavior.Never
	sf.ScrollingDirection = Enum.ScrollingDirection.Y
	paint(sf, "ScrollBarImageColor3", "neon")
	return sf
end

----------------------------------------------------------------
-- GUI ROOT
----------------------------------------------------------------
local function bestGuiParent()
	local tries = {}
	if gethui then table.insert(tries, gethui) end
	table.insert(tries, function() return game:GetService("CoreGui") end)
	table.insert(tries, function() return plr:WaitForChild("PlayerGui") end)
	for _, f in ipairs(tries) do
		local ok, parent = pcall(f)
		if ok and parent then
			local probe = Instance.new("Folder")
			local ok2 = pcall(function() probe.Parent = parent end)
			probe:Destroy()
			if ok2 then return parent end
		end
	end
	return plr:WaitForChild("PlayerGui")
end

local guiParent = bestGuiParent()
for _, v in ipairs(guiParent:GetChildren()) do
	local n = v.Name
	if n == ID or n:find("NEON_CTRL", 1, true) or n == "QwenSpeedJumpGui" then
		pcall(function() v:Destroy() end)
	end
end

local screen = new("ScreenGui", {
	Name = ID, ResetOnSpawn = false, IgnoreGuiInset = true,
	DisplayOrder = 9999, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, guiParent)
pcall(function()
	if protectgui then protectgui(screen)
	elseif syn and syn.protect_gui then syn.protect_gui(screen) end
end)

----------------------------------------------------------------
-- SOUND
----------------------------------------------------------------
do
	local defs = {
		on = {"rbxasset://sounds/electronicpingshort.wav", 1.5, 0.30},
		off = {"rbxasset://sounds/electronicpingshort.wav", 0.85, 0.25},
		click = {"rbxasset://sounds/clickfast.wav", 1.2, 0.30},
		tab = {"rbxasset://sounds/swoosh.wav", 1.6, 0.20},
	}
	UI.sounds, UI.sndDefs = {}, defs
	for k, d in pairs(defs) do
		UI.sounds[k] = new("Sound", {SoundId = d[1], PlaybackSpeed = d[2], Volume = d[3]}, screen)
	end
end

local function syncSounds()
	local m = math.clamp(S.Volume * 2, 0, 2)
	for k, d in pairs(UI.sndDefs) do
		UI.sounds[k].Volume = math.clamp(d[3] * m, 0, 1)
	end
end

local function blip(kind)
	if not S.Sound then return end
	local s = UI.sounds[kind] or UI.sounds.click
	pcall(function()
		s.TimePosition = 0
		s:Play()
	end)
end

----------------------------------------------------------------
-- CHARACTER CORE
----------------------------------------------------------------
local function bindChar(c)
	CH.char = c
	CH.hum = c:FindFirstChildOfClass("Humanoid") or c:WaitForChild("Humanoid", 10)
	CH.root = c:FindFirstChild("HumanoidRootPart") or c:WaitForChild("HumanoidRootPart", 10)
	CH.att, CH.lv = nil, nil
	MV.lastPos, MV.stuck, MV.idle, MV.cur = nil, 0, 0, Vector3.zero
	if CH.hum and not S.HipTouched then S.HipHeight = CH.hum.HipHeight end
end
if plr.Character then bindChar(plr.Character) end

local function apply()
	local hum = CH.hum
	if not hum or not hum.Parent then return end
	pcall(function()
		hum.WalkSpeed = S.WalkSpeed
		hum.UseJumpPower = true
		hum.JumpPower = S.JumpPower
		hum.JumpHeight = S.JumpPower * 0.144
		if S.HipTouched then hum.HipHeight = S.HipHeight end
	end)
	if S.LockGravity then pcall(function() workspace.Gravity = S.Gravity end) end
end

local function configure()
	local lv = CH.lv
	if not lv then return end
	pcall(function()
		lv.RelativeTo = Enum.ActuatorRelativeTo.World
		lv.ForceLimitMode = Enum.ForceLimitMode.PerAxis
		lv.MaxAxesForce = Vector3.new(INF, INF, INF)
		lv.MaxPlanarAxesForce = Vector2.new(INF, INF)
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
	local root = CH.root
	if not root or not root.Parent then return end
	if not CH.att or CH.att.Parent ~= root then
		CH.att = new("Attachment", {Name = TAG .. "Att"}, root)
	end
	if not CH.lv or CH.lv.Parent ~= root then
		CH.lv = new("LinearVelocity", {
			Name = TAG .. "LV", Attachment0 = CH.att,
			VectorVelocity = Vector3.zero, Enabled = false,
		}, root)
		configure()
	end
end

local function unfreeze()
	local char, hum = CH.char, CH.hum
	if not char then return end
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
	local char = CH.char
	if not char then return end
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
	if not CH.char then return end
	for _, p in ipairs(CH.char:GetDescendants()) do
		if p:IsA("BasePart") and p.Name ~= "Handle" then
			pcall(function() p.CanCollide = not on end)
		end
	end
end

local function getMoveDir()
	local d = Vector3.zero
	if CH.hum then d = CH.hum.MoveDirection end
	if d.Magnitude < 0.05 then
		local cam = workspace.CurrentCamera
		local cf = cam and cam.CFrame or CFrame.new()
		local look = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
		local right = Vector3.new(cf.RightVector.X, 0, cf.RightVector.Z)
		if look.Magnitude > 0 then look = look.Unit end
		if right.Magnitude > 0 then right = right.Unit end
		if UIS:IsKeyDown(Enum.KeyCode.W) or UIS:IsKeyDown(Enum.KeyCode.Up) then d = d + look end
		if UIS:IsKeyDown(Enum.KeyCode.S) or UIS:IsKeyDown(Enum.KeyCode.Down) then d = d - look end
		if UIS:IsKeyDown(Enum.KeyCode.D) or UIS:IsKeyDown(Enum.KeyCode.Right) then d = d + right end
		if UIS:IsKeyDown(Enum.KeyCode.A) or UIS:IsKeyDown(Enum.KeyCode.Left) then d = d - right end
	end
	d = Vector3.new(d.X, 0, d.Z)
	if d.Magnitude > 1 then d = d.Unit end
	return d
end

local function setMode(m)
	S.VelMode = m
	if m ~= "off" then MV.lastMode = m end
	MV.method = (m == "cframe") and "cframe" or "velocity"
	MV.stuck, MV.idle, MV.lastPos, MV.cur = 0, 0, nil, Vector3.zero
	configure()
	if CH.lv then
		CH.lv.Enabled = false
		CH.lv.VectorVelocity = Vector3.zero
	end
	if refresh then refresh() end
end

local function movementStep(dt)
	local root = CH.root
	if not CH.char or not root or not root.Parent then
		if CH.lv then CH.lv.Enabled = false end
		return
	end
	if S.VFly and VH.root then
		if CH.lv then CH.lv.Enabled = false end
		return
	end
	if S.VelMode == "off" and not S.Fly then
		if CH.lv then CH.lv.Enabled = false end
		return
	end

	unfreeze()

	local mode = S.VelMode
	if mode == "off" then mode = "velocity" end

	local dir, up = getMoveDir(), 0
	if S.Fly then
		if UIS:IsKeyDown(Enum.KeyCode.Space) then up = up + 1 end
		if UIS:IsKeyDown(Enum.KeyCode.LeftControl) or UIS:IsKeyDown(Enum.KeyCode.C) then up = up - 1 end
	end

	local hs = S.Fly and S.FlySpeed or S.VelSpeed
	local target = dir * hs + Vector3.new(0, up * S.FlyVertical, 0)
	local moving = target.Magnitude > 0.05
	MV.cur = MV.cur:Lerp(target, math.clamp(1 - S.Accel, 0.05, 1))

	if mode == "auto" then
		local pos = root.Position
		if MV.lastPos and moving then
			if (pos - MV.lastPos).Magnitude < hs * dt * 0.2 then
				MV.stuck = MV.stuck + dt
			else
				MV.stuck = 0
			end
			if MV.stuck > 0.25 then MV.method = "cframe" end
		end
		if moving then
			MV.idle = 0
		else
			MV.idle = MV.idle + dt
			if MV.idle > 1.5 then MV.method, MV.stuck = "velocity", 0 end
		end
		MV.lastPos = pos
	end

	local use = MV.method
	if mode == "cframe" then use = "cframe"
	elseif mode == "velocity" then use = "velocity" end

	if use == "cframe" then
		if CH.lv then CH.lv.Enabled = false end
		if moving and MV.cur.Magnitude > 0.05 then
			local delta = MV.cur * dt
			local ok = pcall(function() CH.char:PivotTo(CH.char:GetPivot() + delta) end)
			if not ok then pcall(function() root.CFrame = root.CFrame + delta end) end
		end
	else
		ensureVel()
		local lv = CH.lv
		if not lv then return end
		if S.Fly then
			lv.Enabled = true
			pcall(function() lv.VectorVelocity = MV.cur end)
		elseif moving then
			lv.Enabled = true
			local ok = pcall(function() lv.PlaneVelocity = Vector2.new(MV.cur.X, MV.cur.Z) end)
			if not ok then
				pcall(function()
					lv.VectorVelocity = Vector3.new(MV.cur.X, root.AssemblyLinearVelocity.Y, MV.cur.Z)
				end)
			end
		else
			lv.Enabled = false
		end
	end
end

----------------------------------------------------------------
-- VFLY
----------------------------------------------------------------
local function isSeated()
	local hum = CH.hum
	if not hum or not hum.Parent then return false end
	local ok, sit = pcall(function() return hum.Sit end)
	if not ok or not sit then return false end
	local ok2, seat = pcall(function() return hum.SeatPart end)
	if not ok2 or not seat or not seat:IsA("BasePart") then return false end
	return true
end

local function vehicleRoot()
	if not isSeated() then return nil end
	local seat = CH.hum.SeatPart
	local r = nil
	pcall(function() r = seat.AssemblyRootPart end)
	if not r or not r:IsA("BasePart") then r = seat end
	return r
end

local function destroyVehMovers()
	if VH.bv then pcall(function() VH.bv:Destroy() end) end
	if VH.bg then pcall(function() VH.bg:Destroy() end) end
	VH.bv, VH.bg = nil, nil
end

local function restoreVehCollide()
	for part, val in pairs(VH.collide) do
		if part and part.Parent then pcall(function() part.CanCollide = val end) end
	end
	VH.collide = {}
end

local function vehNoclip()
	local root = VH.root
	if not root or not root.Parent then return end
	local scope = root:FindFirstAncestorOfClass("Model") or root
	if scope:IsA("BasePart") then
		if VH.collide[scope] == nil then VH.collide[scope] = scope.CanCollide end
		pcall(function() scope.CanCollide = false end)
	end
	for _, p in ipairs(scope:GetDescendants()) do
		if p:IsA("BasePart") then
			if VH.collide[p] == nil then VH.collide[p] = p.CanCollide end
			pcall(function() p.CanCollide = false end)
		end
	end
end

local function grabOwnership()
	pcall(function() if sethiddenproperty then sethiddenproperty(plr, "SimulationRadius", INF) end end)
	pcall(function() if setsimulationradius then setsimulationradius(INF, INF) end end)
	if VH.root then
		pcall(function() VH.root:SetNetworkOwner(plr) end)
		pcall(function() if VH.root.Anchored then VH.root.Anchored = false end end)
	end
end

local function ensureVeh()
	local r = vehicleRoot()
	if r ~= VH.root then
		destroyVehMovers()
		restoreVehCollide()
		VH.root = r
		VH.vel = Vector3.zero
		VH.stuck, VH.idle, VH.lastPos = 0, 0, nil
	end
	if not VH.root or not VH.root.Parent then return false end
	if not VH.bv or VH.bv.Parent ~= VH.root or not VH.bg or VH.bg.Parent ~= VH.root then
		destroyVehMovers()
		VH.bv = new("BodyVelocity", {
			Name = TAG .. "VehBV", MaxForce = Vector3.new(INF, INF, INF),
			P = 1e4, Velocity = Vector3.zero,
		}, VH.root)
		VH.bg = new("BodyGyro", {
			Name = TAG .. "VehBG", MaxTorque = Vector3.new(INF, INF, INF),
			P = 3e4, D = 500, CFrame = VH.root.CFrame,
		}, VH.root)
	end
	return true
end

local function vehPivot(delta)
	local root = VH.root
	if not root or not root.Parent then return false end
	local scope = root:FindFirstAncestorOfClass("Model")
	if scope then
		local ok = pcall(function() scope:PivotTo(scope:GetPivot() + delta) end)
		if ok then return true end
	end
	return pcall(function() root.CFrame = root.CFrame + delta end)
end

local function vehLevel()
	local root = VH.root
	if not root or not root.Parent then return end
	local scope = root:FindFirstAncestorOfClass("Model")
	local pv = scope and scope:GetPivot() or root.CFrame
	local _, ry = pv:ToEulerAnglesYXZ()
	local target = CFrame.new(pv.Position) * CFrame.Angles(0, ry, 0)
	if scope then
		pcall(function() scope:PivotTo(target) end)
	else
		pcall(function() root.CFrame = target end)
	end
end

local function setVFly(v)
	S.VFly = v and true or false
	if not S.VFly then
		destroyVehMovers()
		restoreVehCollide()
		VH.root, VH.vel, VH.speed = nil, Vector3.zero, 0
	end
	VH.stuck, VH.idle, VH.lastPos = 0, 0, nil
	if refresh then refresh() end
end

local function vflyStep(dt)
	if not S.VFly then
		if VH.bv then
			destroyVehMovers()
			restoreVehCollide()
			VH.root = nil
		end
		VH.speed = 0
		return
	end
	if not ensureVeh() then
		VH.speed = 0
		return
	end

	VH.ownCd = math.max(0, VH.ownCd - dt)
	if VH.ownCd == 0 then
		VH.ownCd = 0.5
		grabOwnership()
	end

	local cam = workspace.CurrentCamera
	local cf = cam and cam.CFrame or CFrame.new()
	local move = Vector3.zero
	if UIS:IsKeyDown(Enum.KeyCode.W) or UIS:IsKeyDown(Enum.KeyCode.Up) then move = move + cf.LookVector end
	if UIS:IsKeyDown(Enum.KeyCode.S) or UIS:IsKeyDown(Enum.KeyCode.Down) then move = move - cf.LookVector end
	if UIS:IsKeyDown(Enum.KeyCode.D) or UIS:IsKeyDown(Enum.KeyCode.Right) then move = move + cf.RightVector end
	if UIS:IsKeyDown(Enum.KeyCode.A) or UIS:IsKeyDown(Enum.KeyCode.Left) then move = move - cf.RightVector end
	if move.Magnitude > 1 then move = move.Unit end

	local up = 0
	if UIS:IsKeyDown(Enum.KeyCode.Space) then up = 1 end
	if UIS:IsKeyDown(Enum.KeyCode.LeftControl) or UIS:IsKeyDown(Enum.KeyCode.C) then up = -1 end

	local boost = UIS:IsKeyDown(Enum.KeyCode.LeftShift) and S.VFlyBoost or 1
	local target = move * (S.VFlySpeed * boost) + Vector3.new(0, up * S.VFlyVertical * boost, 0)
	local moving = target.Magnitude > 0.05
	VH.vel = VH.vel:Lerp(target, math.clamp(1 - S.VFlyAccel, 0.05, 1))

	local mode = S.VFlyMode
	if mode == "auto" then
		local pos = VH.root.Position
		if VH.lastPos and moving then
			if (pos - VH.lastPos).Magnitude < S.VFlySpeed * dt * 0.2 then
				VH.stuck = VH.stuck + dt
			else
				VH.stuck = 0
			end
			if VH.stuck > 0.3 then VH.method = "cframe" end
		end
		if moving then
			VH.idle = 0
		else
			VH.idle = VH.idle + dt
			if VH.idle > 1.5 then VH.method, VH.stuck = "force", 0 end
		end
		VH.lastPos = pos
	elseif mode == "cframe" then
		VH.method = "cframe"
	else
		VH.method = "force"
	end

	if VH.method == "cframe" then
		if VH.bv then
			pcall(function()
				VH.bv.Velocity = Vector3.zero
				VH.bv.MaxForce = Vector3.zero
			end)
		end
		if moving and VH.vel.Magnitude > 0.05 then vehPivot(VH.vel * dt) end
	else
		if VH.bv then
			pcall(function()
				VH.bv.MaxForce = Vector3.new(INF, INF, INF)
				VH.bv.Velocity = VH.vel
			end)
		end
	end

	if VH.bg then
		pcall(function()
			if S.VFlyTurn then
				VH.bg.MaxTorque = Vector3.new(INF, INF, INF)
				VH.bg.CFrame = CFrame.new(VH.root.Position) * (cf - cf.Position)
			elseif S.VFlyLevel then
				VH.bg.MaxTorque = Vector3.new(INF, INF, INF)
				local _, ry = VH.root.CFrame:ToEulerAnglesYXZ()
				VH.bg.CFrame = CFrame.new(VH.root.Position) * CFrame.Angles(0, ry, 0)
			else
				VH.bg.MaxTorque = Vector3.zero
			end
		end)
	end

	if S.VFlyNoclip then vehNoclip() end

	local ok, v = pcall(function() return VH.root.AssemblyLinearVelocity.Magnitude end)
	VH.speed = ok and v or 0
end

local function blink()
	local root, char = CH.root, CH.char
	if not char or not root then
		toast("Нет персонажа", "danger")
		return
	end
	local cam = workspace.CurrentCamera
	local look = cam and cam.CFrame.LookVector or root.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < 0.01 then
		flat = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	end
	if flat.Magnitude < 0.01 then return end
	if S.VFly and isSeated() and ensureVeh() then
		vehPivot(flat.Unit * S.BlinkDist)
	else
		pcall(function() char:PivotTo(char:GetPivot() + flat.Unit * S.BlinkDist) end)
	end
	blip("tab")
end

----------------------------------------------------------------
-- GUI CLEANER / CAMERA
----------------------------------------------------------------
local function isMine(g) return g == screen or g.Name == ID end

local function hideGuis()
	local pg = plr:FindFirstChildOfClass("PlayerGui")
	if not pg then return end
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
			if not isMine(g) then pcall(function() g:Destroy() end) end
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
	if not cam then return end
	pcall(function()
		if CH.hum and CH.hum.Parent then cam.CameraSubject = CH.hum end
		cam.CameraType = Enum.CameraType.Custom
	end)
end

local function resetCamera()
	local oldCam = workspace.CurrentCamera
	local nc = Instance.new("Camera")
	nc.Name = "Camera"
	nc.FieldOfView = S.FOV
	if oldCam then nc.CFrame = oldCam.CFrame end
	nc.Parent = workspace
	nc.CameraType = Enum.CameraType.Custom
	nc.CameraSubject = CH.hum
	workspace.CurrentCamera = nc
	if oldCam then pcall(function() oldCam:Destroy() end) end
	pcall(function()
		plr.CameraMode = S.FirstPerson and Enum.CameraMode.LockFirstPerson or Enum.CameraMode.Classic
		plr.CameraMinZoomDistance = 0.5
		plr.CameraMaxZoomDistance = S.ZoomMax
	end)
	UIS.MouseBehavior = Enum.MouseBehavior.Default
	UIS.MouseIconEnabled = true
end

----------------------------------------------------------------
-- ACTION REGISTRY (единый источник для окна и мини-панели)
----------------------------------------------------------------
do
	local prio = 0
	local function def(id, t)
		prio = prio + 1
		t.id, t.prio = id, prio
		ACT[id] = t
		return t
	end

	def("walkspeed", {kind = "slider", group = "ХОДЬБА", label = "WalkSpeed", min = 0, max = 500, step = 1,
		get = function() return S.WalkSpeed end,
		set = function(v) S.WalkSpeed = v apply() end})
	def("jumppower", {kind = "slider", group = "ХОДЬБА", label = "JumpPower", min = 0, max = 500, step = 1,
		get = function() return S.JumpPower end,
		set = function(v) S.JumpPower = v apply() end})
	def("hipheight", {kind = "slider", group = "ХОДЬБА", label = "HipHeight (рост)", min = -2, max = 12, step = 0.1,
		get = function() return S.HipHeight end,
		set = function(v) S.HipHeight = v S.HipTouched = true apply() end})
	def("loop", {kind = "toggle", group = "ХОДЬБА", label = "Ставить каждый кадр",
		get = function() return S.Loop end, set = function(v) S.Loop = v end})
	def("infjump", {kind = "toggle", group = "ХОДЬБА", label = "Бесконечный прыжок",
		get = function() return S.InfJump end, set = function(v) S.InfJump = v end})
	def("antivoid", {kind = "toggle", group = "ХОДЬБА", label = "Анти-войд",
		get = function() return S.AntiVoid end, set = function(v) S.AntiVoid = v end})
	def("gravity", {kind = "slider", group = "ХОДЬБА", label = "Gravity", min = 0, max = 400, step = 0.5,
		get = function() return S.Gravity end,
		set = function(v) S.Gravity = v pcall(function() workspace.Gravity = v end) end})
	def("lockgravity", {kind = "toggle", group = "ХОДЬБА", label = "Держать гравитацию",
		get = function() return S.LockGravity end, set = function(v) S.LockGravity = v end})

	def("velmode", {kind = "cycle", group = "VELOCITY", label = "РЕЖИМ",
		options = {{"OFF", "off"}, {"VELOCITY", "velocity"}, {"CFRAME", "cframe"}, {"AUTO", "auto"}},
		get = function() return S.VelMode end, set = function(v) setMode(v) end})
	def("velspeed", {kind = "slider", group = "VELOCITY", label = "VelSpeed", min = 0, max = 500, step = 1,
		get = function() return S.VelSpeed end, set = function(v) S.VelSpeed = v end})
	def("accel", {kind = "slider", group = "VELOCITY", label = "Accel (плавность)", min = 0, max = 0.95, step = 0.05,
		get = function() return S.Accel end, set = function(v) S.Accel = v end})
	def("fly", {kind = "toggle", group = "VELOCITY", label = "ПОЛЁТ (F)",
		get = function() return S.Fly end,
		set = function(v)
			S.Fly = v
			configure()
			if CH.lv and not v then CH.lv.Enabled = false end
		end})
	def("flyspeed", {kind = "slider", group = "VELOCITY", label = "FlySpeed", min = 5, max = 400, step = 1,
		get = function() return S.FlySpeed end, set = function(v) S.FlySpeed = v end})
	def("flyvertical", {kind = "slider", group = "VELOCITY", label = "FlyVertical", min = 5, max = 300, step = 1,
		get = function() return S.FlyVertical end, set = function(v) S.FlyVertical = v end})
	def("noclip", {kind = "toggle", group = "VELOCITY", label = "NOCLIP",
		get = function() return S.Noclip end,
		set = function(v) S.Noclip = v if not v then setNoclip(false) end end})
	def("breakjoints", {kind = "toggle", group = "VELOCITY", label = "Ломать фиксаторы",
		get = function() return S.BreakJoints end, set = function(v) S.BreakJoints = v end})
	def("blinkdist", {kind = "slider", group = "VELOCITY", label = "Дистанция блинка", min = 5, max = 200, step = 1,
		get = function() return S.BlinkDist end, set = function(v) S.BlinkDist = v end})
	def("blink", {kind = "button", group = "VELOCITY", label = "БЛИНК ВПЕРЁД (G)", role = "neon",
		fn = function() blink() end})
	def("unfreeze", {kind = "button", group = "VELOCITY", label = "РАЗМОРОЗКА (H)", role = "warn",
		fn = function()
			unfreeze()
			clearForeign()
			toast("Анкор и чужие констрейнты сняты", "warn")
		end})

	def("vfly", {kind = "toggle", group = "VFLY", label = "VFLY (B)",
		get = function() return S.VFly end, set = function(v) setVFly(v) end})
	def("vflymode", {kind = "cycle", group = "VFLY", label = "ПОДЪЁМ",
		options = {{"FORCE", "force"}, {"CFRAME", "cframe"}, {"AUTO", "auto"}},
		get = function() return S.VFlyMode end,
		set = function(v)
			S.VFlyMode = v
			VH.stuck, VH.idle, VH.lastPos = 0, 0, nil
		end})
	def("vflyspeed", {kind = "slider", group = "VFLY", label = "VFlySpeed", min = 5, max = 600, step = 1,
		get = function() return S.VFlySpeed end, set = function(v) S.VFlySpeed = v end})
	def("vflyvertical", {kind = "slider", group = "VFLY", label = "VFlyVertical", min = 5, max = 400, step = 1,
		get = function() return S.VFlyVertical end, set = function(v) S.VFlyVertical = v end})
	def("vflyboost", {kind = "slider", group = "VFLY", label = "VFlyBoost (Shift ×)", min = 1, max = 6, step = 0.1,
		get = function() return S.VFlyBoost end, set = function(v) S.VFlyBoost = v end})
	def("vflyaccel", {kind = "slider", group = "VFLY", label = "VFlyAccel", min = 0, max = 0.95, step = 0.05,
		get = function() return S.VFlyAccel end, set = function(v) S.VFlyAccel = v end})
	def("vflyturn", {kind = "toggle", group = "VFLY", label = "Поворот за камерой",
		get = function() return S.VFlyTurn end, set = function(v) S.VFlyTurn = v end})
	def("vflylevel", {kind = "toggle", group = "VFLY", label = "Держать горизонт",
		get = function() return S.VFlyLevel end, set = function(v) S.VFlyLevel = v end})
	def("vflyauto", {kind = "toggle", group = "VFLY", label = "Авто при посадке",
		get = function() return S.VFlyAuto end, set = function(v) S.VFlyAuto = v end})
	def("vflynoclip", {kind = "toggle", group = "VFLY", label = "Noclip машины",
		get = function() return S.VFlyNoclip end,
		set = function(v) S.VFlyNoclip = v if not v then restoreVehCollide() end end})
	def("vehlift", {kind = "button", group = "VFLY", label = "ПОДБРОСИТЬ МАШИНУ", role = "neon",
		fn = function()
			if not ensureVeh() then toast("Сначала сядь в машину", "warn") return end
			vehPivot(Vector3.new(0, 15, 0))
			toast("Машина подброшена", "neon")
		end})
	def("vehlevel", {kind = "button", group = "VFLY", label = "ВЫРОВНЯТЬ МАШИНУ", role = "info",
		fn = function()
			if not ensureVeh() then toast("Сначала сядь в машину", "warn") return end
			vehLevel()
			toast("Машина выровнена", "info")
		end})
	def("vehown", {kind = "button", group = "VFLY", label = "ЗАБРАТЬ ВЛАДЕНИЕ", role = "warn",
		fn = function()
			if not ensureVeh() then toast("Сначала сядь в машину", "warn") return end
			grabOwnership()
			toast("Запрошено владение симуляцией", "warn")
		end})

	def("hidegui", {kind = "toggle", group = "GUI", label = "СКРЫТЬ ЧУЖИЕ GUI",
		get = function() return S.HideGui end,
		set = function(v) S.HideGui = v if not v then showGuis() end end})
	def("autohide", {kind = "toggle", group = "GUI", label = "Гасить новые GUI",
		get = function() return S.AutoHideNew end,
		set = function(v) S.AutoHideNew = v if v then hideGuis() end end})
	def("guishow", {kind = "button", group = "GUI", label = "ПОКАЗАТЬ GUI ОБРАТНО", role = "info",
		fn = function()
			showGuis()
			syncCore()
			toast("Видимость GUI восстановлена", "info")
		end})

	def("fov", {kind = "slider", group = "КАМЕРА", label = "FieldOfView", min = 30, max = 120, step = 1,
		get = function() return S.FOV end,
		set = function(v) S.FOV = v pcall(function() workspace.CurrentCamera.FieldOfView = v end) end})
	def("keepcam", {kind = "toggle", group = "КАМЕРА", label = "Держать камеру",
		get = function() return S.KeepCam end, set = function(v) S.KeepCam = v end})
	def("firstperson", {kind = "cycle", group = "КАМЕРА", label = "КАМЕРА",
		options = {{"CLASSIC", false}, {"FIRST PERSON", true}},
		get = function() return S.FirstPerson end,
		set = function(v)
			S.FirstPerson = v
			pcall(function()
				plr.CameraMode = v and Enum.CameraMode.LockFirstPerson or Enum.CameraMode.Classic
			end)
		end})
	def("zoom", {kind = "slider", group = "КАМЕРА", label = "Макс. зум", min = 10, max = 500, step = 1,
		get = function() return S.ZoomMax end,
		set = function(v) S.ZoomMax = v pcall(function() plr.CameraMaxZoomDistance = v end) end})
	def("resetcam", {kind = "button", group = "КАМЕРА", label = "СБРОС КАМЕРЫ", role = "info",
		fn = function()
			bindChar(plr.Character or plr.CharacterAdded:Wait())
			resetCamera()
			toast("Камера пересоздана", "info")
		end})

	def("resetstats", {kind = "button", group = "СИСТЕМА", label = "СБРОС 16 / 50", role = "muted",
		fn = function()
			S.WalkSpeed, S.JumpPower = 16, 50
			apply()
			toast("Скорость и прыжок сброшены", "info")
		end})
	def("savecfg", {kind = "button", group = "СИСТЕМА", label = "СОХРАНИТЬ КОНФИГ", role = "neon",
		fn = function() end})

	for id, a in pairs(ACT) do
		if a.set then
			local raw = a.set
			a.set = function(v)
				bump(id)
				raw(v)
			end
		end
		if a.fn then
			local raw = a.fn
			a.fn = function(btn)
				bump(id)
				raw(btn)
			end
		end
	end
end

miniSelection = function()
	local out, seen = {}, {}
	for _, id in ipairs(S.MiniPins) do
		if ACT[id] and not seen[id] then
			out[#out + 1] = id
			seen[id] = true
		end
	end
	if S.MiniMode == "manual" then
		for _, id in ipairs(S.MiniItems) do
			if ACT[id] and not seen[id] then
				out[#out + 1] = id
				seen[id] = true
			end
		end
	else
		local arr = {}
		for id, a in pairs(ACT) do
			if not seen[id] then
				arr[#arr + 1] = {id = id, n = RT.uses[id] or 0, p = a.prio}
			end
		end
		table.sort(arr, function(a, b)
			if a.n ~= b.n then return a.n > b.n end
			return a.p < b.p
		end)
		for _, e in ipairs(arr) do
			if #out >= S.MiniCount then break end
			out[#out + 1] = e.id
			seen[e.id] = true
		end
	end
	return out
end

requestMini = function()
	RT.miniDirty = true
end

----------------------------------------------------------------
-- CONFIG STORAGE
----------------------------------------------------------------
local FS = {
	write = writefile, read = readfile, isfile = isfile,
	del = delfile, mkdir = makefolder, isfolder = isfolder,
	folder = "NeonCtrl", path = "NeonCtrl/config.json",
}
FS.ok = (type(FS.write) == "function" and type(FS.read) == "function")

local function fingerprint()
	local parts = {}
	for _, k in ipairs(PLAIN) do table.insert(parts, k .. "=" .. tostring(S[k])) end
	for _, k in ipairs(KEYFIELDS) do table.insert(parts, k .. "=" .. S[k].Name) end
	for _, k in ipairs(LISTFIELDS) do table.insert(parts, k .. "=" .. table.concat(S[k], ",")) end
	local uk = {}
	for id in pairs(RT.uses) do table.insert(uk, id) end
	table.sort(uk)
	for _, id in ipairs(uk) do table.insert(parts, "u:" .. id .. "=" .. RT.uses[id]) end
	table.insert(parts, "N=" .. #RT.presets)
	for i, p in ipairs(RT.presets) do
		table.insert(parts, i .. ":" .. tostring(p.name) .. "|" .. tostring(p.ws) .. "|" .. tostring(p.jp) .. "|" .. tostring(p.vel) .. "|" .. tostring(p.fly) .. "|" .. tostring(p.vfly) .. "|" .. tostring(p.vs))
	end
	return table.concat(parts, ";")
end

local function serialize()
	local data = {version = 8}
	for _, k in ipairs(PLAIN) do data[k] = S[k] end
	for _, k in ipairs(KEYFIELDS) do data[k] = S[k].Name end
	for _, k in ipairs(LISTFIELDS) do
		local arr = {}
		for i, v in ipairs(S[k]) do arr[i] = v end
		data[k] = arr
	end
	local uses = {}
	for id, n in pairs(RT.uses) do uses[id] = n end
	data.uses = uses
	local arr = {}
	for _, p in ipairs(RT.presets) do
		table.insert(arr, {
			name = p.name, ws = p.ws, jp = p.jp, vel = p.vel,
			fly = p.fly, noclip = p.noclip, vfly = p.vfly, vs = p.vs,
		})
	end
	data.presets = arr
	return data
end

local function deserialize(data)
	if type(data) ~= "table" then return false end
	for _, k in ipairs(PLAIN) do
		local v = data[k]
		if v ~= nil and S[k] ~= nil and type(v) == type(S[k]) then S[k] = v end
	end
	for _, k in ipairs(KEYFIELDS) do
		local v = data[k]
		if type(v) == "string" then
			local ok, kc = pcall(function() return Enum.KeyCode[v] end)
			if ok and kc then S[k] = kc end
		end
	end
	for _, k in ipairs(LISTFIELDS) do
		local v = data[k]
		if type(v) == "table" then
			local clean = {}
			for _, id in ipairs(v) do
				if type(id) == "string" and ACT[id] then table.insert(clean, id) end
			end
			S[k] = clean
		end
	end
	if type(data.uses) == "table" then
		local clean = {}
		for id, n in pairs(data.uses) do
			if type(id) == "string" and type(n) == "number" and ACT[id] then
				clean[id] = math.floor(n)
			end
		end
		RT.uses = clean
	end
	if type(data.presets) == "table" then
		local clean = {}
		for _, p in ipairs(data.presets) do
			if type(p) == "table" and type(p.name) == "string" then
				table.insert(clean, {
					name = p.name,
					ws = tonumber(p.ws) or 16,
					jp = tonumber(p.jp) or 50,
					vel = tostring(p.vel or "off"),
					fly = p.fly and true or false,
					noclip = p.noclip and true or false,
					vfly = p.vfly and true or false,
					vs = tonumber(p.vs) or 90,
				})
			end
		end
		RT.presets = clean
	end
	return true
end

local function saveConfig(silent)
	local ok, txt = pcall(function() return HttpService:JSONEncode(serialize()) end)
	if not ok then
		if not silent then toast("Не удалось сериализовать", "danger") end
		return false
	end
	local wrote = false
	if FS.ok then
		if type(FS.mkdir) == "function" and type(FS.isfolder) == "function" then
			pcall(function()
				if not FS.isfolder(FS.folder) then FS.mkdir(FS.folder) end
			end)
		end
		wrote = pcall(function() FS.write(FS.path, txt) end)
	else
		ENV.NEON_CFG_MEM = txt
		wrote = true
	end
	if wrote then
		RT.saved = fingerprint()
		RT.dirty = false
		local okd, d = pcall(os.date, "%H:%M:%S")
		RT.lastSave = okd and d or "сейчас"
		if not silent then
			blip("on")
			toast(FS.ok and ("Сохранено: " .. FS.path) or "Сохранено в память сессии", FS.ok and "neon" or "warn")
		end
	else
		if not silent then toast("Запись файла не удалась", "danger") end
	end
	return wrote
end

local function loadConfig(silent)
	local txt = nil
	if FS.ok and type(FS.isfile) == "function" then
		local okf, has = pcall(function() return FS.isfile(FS.path) end)
		if okf and has then
			local okr, r = pcall(function() return FS.read(FS.path) end)
			if okr and type(r) == "string" and r ~= "" then txt = r end
		end
	end
	if not txt and type(ENV.NEON_CFG_MEM) == "string" then txt = ENV.NEON_CFG_MEM end
	if not txt then
		if not silent then toast("Сохранённый конфиг не найден", "warn") end
		return false
	end
	local okd, data = pcall(function() return HttpService:JSONDecode(txt) end)
	if not okd or type(data) ~= "table" then
		if not silent then toast("Конфиг повреждён", "danger") end
		return false
	end
	deserialize(data)
	RT.saved = fingerprint()
	RT.dirty = false
	if not silent then
		if applyAll then applyAll() end
		blip("on")
		toast("Настройки загружены", "neon")
	end
	return true
end

local function deleteConfig()
	local ok = false
	if FS.ok and type(FS.del) == "function" and type(FS.isfile) == "function" then
		local okf, has = pcall(function() return FS.isfile(FS.path) end)
		if okf and has then ok = pcall(function() FS.del(FS.path) end) end
	end
	ENV.NEON_CFG_MEM = nil
	RT.saved, RT.lastSave, RT.dirty = nil, "—", true
	blip("off")
	toast(ok and "Файл конфига удалён" or "Файл не найден, память очищена", ok and "danger" or "warn")
end

ACT.savecfg.fn = function()
	bump("savecfg")
	saveConfig(false)
end

----------------------------------------------------------------
-- WINDOW SHELL
----------------------------------------------------------------
local win = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(W, H),
	BackgroundColor3 = T.panel, BackgroundTransparency = S.Alpha,
	BorderSizePixel = 0, ZIndex = 1,
}, screen)
UI.win = win
paint(win, "BackgroundColor3", "panel")
corner(win, 12)
grad(win, "panel", "bg", 90)
UI.winStroke = stroke(win, 1.5, "neon", 0.28)
halo(win, 5, 0.74, 12, 1)
halo(win, 12, 0.88, 12, 1)
UI.winScale = new("UIScale", {Scale = 1}, win)

do
	local fx = new("Frame", {
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
		ClipsDescendants = true, ZIndex = 1,
	}, win)
	corner(fx, 12)

	local grid = new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 1}, fx)
	UI.grid = grid
	for x = 0, W, 40 do
		paint(new("Frame", {
			Position = UDim2.fromOffset(x, 0), Size = UDim2.new(0, 1, 1, 0),
			BackgroundColor3 = T.line, BackgroundTransparency = 0.76,
			BorderSizePixel = 0, ZIndex = 1,
		}, grid), "BackgroundColor3", "line")
	end
	for y = HEAD, H, 40 do
		paint(new("Frame", {
			Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, 1),
			BackgroundColor3 = T.line, BackgroundTransparency = 0.76,
			BorderSizePixel = 0, ZIndex = 1,
		}, grid), "BackgroundColor3", "line")
	end

	local scan = new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 2}, fx)
	UI.scan = scan
	for y = 0, H, 12 do
		paint(new("Frame", {
			Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, 1),
			BackgroundColor3 = T.neon, BackgroundTransparency = 0.965,
			BorderSizePixel = 0, ZIndex = 1,
		}, scan), "BackgroundColor3", "neon")
	end
	local sweep = new("Frame", {
		Size = UDim2.new(1, 0, 0, 110), BackgroundColor3 = T.neon,
		BorderSizePixel = 0, ZIndex = 2,
	}, scan)
	UI.sweep = sweep
	paint(sweep, "BackgroundColor3", "neon")
	new("UIGradient", {
		Rotation = 90,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5, 0.93),
			NumberSequenceKeypoint.new(1, 1),
		}),
	}, sweep)
end

do
	local head = new("Frame", {
		Size = UDim2.new(1, 0, 0, HEAD), BackgroundColor3 = T.bg,
		BackgroundTransparency = 0.2, BorderSizePixel = 0, Active = true, ZIndex = 3,
	}, win)
	UI.head = head
	paint(head, "BackgroundColor3", "bg")
	corner(head, 12)
	paint(new("Frame", {
		Position = UDim2.new(0, 0, 1, -12), Size = UDim2.new(1, 0, 0, 12),
		BackgroundColor3 = T.bg, BackgroundTransparency = 0.2, BorderSizePixel = 0, ZIndex = 1,
	}, head), "BackgroundColor3", "bg")
	grad(new("Frame", {
		Position = UDim2.new(0, 0, 1, -1), Size = UDim2.new(1, 0, 0, 1),
		BackgroundColor3 = T.neon, BorderSizePixel = 0, ZIndex = 2,
	}, head), "neon", "neon2", 0)

	local logo = new("Frame", {
		Position = UDim2.fromOffset(12, 8), Size = UDim2.fromOffset(28, 28),
		BackgroundColor3 = T.deep, BorderSizePixel = 0, ZIndex = 2,
	}, head)
	paint(logo, "BackgroundColor3", "deep")
	corner(logo, 8)
	UI.logoStroke = stroke(logo, 1.5, "neon", 0.25)
	paint(new("TextLabel", {
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "//",
		Font = Enum.Font.Code, TextSize = 16, ZIndex = 2,
	}, logo), "TextColor3", "neon")

	paint(new("TextLabel", {
		Position = UDim2.fromOffset(50, 6), Size = UDim2.fromOffset(260, 18),
		BackgroundTransparency = 1, Text = "NEON://CTRL", Font = Enum.Font.Code,
		TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2,
	}, head), "TextColor3", "text")
	paint(new("TextLabel", {
		Position = UDim2.fromOffset(51, 25), Size = UDim2.fromOffset(320, 12),
		BackgroundTransparency = 1, Text = "v8.0 RELEASE  ·  SMART MINI  ·  " .. lower(plr.Name),
		Font = Enum.Font.Gotham, TextSize = 10,
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2,
	}, head), "TextColor3", "muted")

	local function headButton(text, w, xoff, role)
		local b = new("TextButton", {
			AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, xoff, 0, 9),
			Size = UDim2.fromOffset(w, 26), BackgroundColor3 = T.surface,
			Text = text, Font = Enum.Font.Code, TextSize = 11,
			AutoButtonColor = false, BorderSizePixel = 0, ZIndex = 3,
		}, head)
		paint(b, "BackgroundColor3", "surface")
		paint(b, "TextColor3", role)
		corner(b, 6)
		local st = stroke(b, 1, role, 0.45)
		b.MouseEnter:Connect(function() st.Transparency = 0.08 end)
		b.MouseLeave:Connect(function() st.Transparency = 0.45 end)
		return b
	end

	UI.btnSound = headButton("SND ON", 58, -12, "neon")
	UI.btnCenter = headButton("ЦЕНТР", 52, -76, "info")
	UI.btnMini = headButton("MINI", 46, -134, "neon")
	UI.btnMin = headButton("-", 26, -166, "muted")
	UI.btnClose = headButton("X", 26, -198, "danger")
end

do
	local rail = new("Frame", {
		Position = UDim2.fromOffset(0, HEAD),
		Size = UDim2.new(0, RAIL, 0, H - HEAD - FOOT),
		BackgroundColor3 = T.bg, BackgroundTransparency = 0.35,
		BorderSizePixel = 0, ZIndex = 3,
	}, win)
	UI.rail = rail
	paint(rail, "BackgroundColor3", "bg")
	paint(new("Frame", {
		Position = UDim2.new(1, -1, 0, 0), Size = UDim2.new(0, 1, 1, 0),
		BackgroundColor3 = T.line, BorderSizePixel = 0, ZIndex = 1,
	}, rail), "BackgroundColor3", "line")

	local ind = new("Frame", {
		Position = UDim2.fromOffset(2, 14), Size = UDim2.fromOffset(3, 24),
		BackgroundColor3 = T.neon, BorderSizePixel = 0, ZIndex = 4,
	}, rail)
	UI.indicator = ind
	paint(ind, "BackgroundColor3", "neon")
	corner(ind, 2)
end

do
	local content = new("Frame", {
		Position = UDim2.fromOffset(RAIL, HEAD),
		Size = UDim2.new(0, W - RAIL, 0, H - HEAD - FOOT),
		BackgroundTransparency = 1, ZIndex = 3,
	}, win)

	local bar = new("Frame", {
		Position = UDim2.fromOffset(10, 6), Size = UDim2.new(1, -20, 0, 26),
		BackgroundColor3 = T.surface, BorderSizePixel = 0, ZIndex = 1,
	}, content)
	paint(bar, "BackgroundColor3", "surface")
	corner(bar, 8)
	UI.searchStroke = stroke(bar, 1, "line", 0.25)
	paint(new("TextLabel", {
		Position = UDim2.fromOffset(9, 0), Size = UDim2.fromOffset(20, 26),
		BackgroundTransparency = 1, Text = "//", Font = Enum.Font.Code, TextSize = 12, ZIndex = 2,
	}, bar), "TextColor3", "neon")
	local box = new("TextBox", {
		Position = UDim2.fromOffset(30, 0), Size = UDim2.new(1, -62, 1, 0),
		BackgroundTransparency = 1, Text = "", PlaceholderText = "поиск по всем настройкам...",
		Font = Enum.Font.Gotham, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false, ZIndex = 2,
	}, bar)
	UI.searchBox = box
	paint(box, "TextColor3", "text")
	paint(box, "PlaceholderColor3", "muted")
	local clr = new("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0),
		Size = UDim2.fromOffset(20, 20), BackgroundTransparency = 1, Text = "X",
		Font = Enum.Font.Code, TextSize = 12, ZIndex = 2,
	}, bar)
	paint(clr, "TextColor3", "muted")
	clr.MouseButton1Click:Connect(function()
		box.Text = ""
		blip("off")
	end)

	UI.holder = new("Frame", {
		Position = UDim2.fromOffset(10, 38), Size = UDim2.new(1, -20, 1, -44),
		BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 1,
	}, content)
end

do
	local foot = new("Frame", {
		Position = UDim2.new(0, 0, 1, -FOOT), Size = UDim2.new(1, 0, 0, FOOT),
		BackgroundColor3 = T.bg, BackgroundTransparency = 0.15,
		BorderSizePixel = 0, ZIndex = 3,
	}, win)
	paint(foot, "BackgroundColor3", "bg")
	paint(new("Frame", {
		Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = T.line,
		BorderSizePixel = 0, ZIndex = 1,
	}, foot), "BackgroundColor3", "line")

	local dot = new("Frame", {
		Position = UDim2.fromOffset(12, 10), Size = UDim2.fromOffset(6, 6),
		BackgroundColor3 = T.neon, BorderSizePixel = 0, ZIndex = 2,
	}, foot)
	paint(dot, "BackgroundColor3", "neon")
	corner(dot, 3)
	UI.dotStroke = stroke(dot, 2, "neon", 0.6)

	local function fl(x, w, role)
		local l = new("TextLabel", {
			Position = UDim2.fromOffset(x, 0), Size = UDim2.fromOffset(w, FOOT),
			BackgroundTransparency = 1, Text = "-", Font = Enum.Font.Code, TextSize = 10,
			TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2,
		}, foot)
		paint(l, "TextColor3", role)
		return l
	end
	UI.fState = fl(26, 74, "neon")
	UI.fMode = fl(102, 190, "muted")
	UI.fReal = fl(296, 118, "text")
	UI.fFps = fl(418, 66, "muted")
	UI.fPing = fl(488, 90, "muted")
	UI.fHint = fl(582, 90, "line")
end

----------------------------------------------------------------
-- TOASTS
----------------------------------------------------------------
do
	local box = new("Frame", {
		AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -12, 1, -FOOT - 12),
		Size = UDim2.fromOffset(266, 210), BackgroundTransparency = 1, ZIndex = 8,
	}, win)
	UI.toastBox = box
	new("UIListLayout", {
		Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder,
		VerticalAlignment = Enum.VerticalAlignment.Bottom,
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
	}, box)
end

toast = function(text, role, actionText, actionFn)
	role = role or "neon"
	RT.toastN = RT.toastN + 1
	local outer = new("Frame", {
		Size = UDim2.fromOffset(266, 44), BackgroundTransparency = 1,
		LayoutOrder = RT.toastN, ZIndex = 1,
	}, UI.toastBox)
	local inner = new("Frame", {
		Position = UDim2.fromOffset(30, 0), Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = T.panel, BackgroundTransparency = 1,
		BorderSizePixel = 0, ZIndex = 1,
	}, outer)
	paint(inner, "BackgroundColor3", "panel")
	corner(inner, 8)
	stroke(inner, 1, role, 0.35)
	paint(new("Frame", {
		Position = UDim2.fromOffset(0, 8), Size = UDim2.fromOffset(3, 28),
		BackgroundColor3 = T[role], BorderSizePixel = 0, ZIndex = 2,
	}, inner), "BackgroundColor3", role)
	paint(new("TextLabel", {
		Position = UDim2.fromOffset(12, 0),
		Size = UDim2.new(1, actionText and -84 or -22, 1, 0),
		BackgroundTransparency = 1, Text = text, Font = Enum.Font.Gotham, TextSize = 11,
		TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2,
	}, inner), "TextColor3", "text")
	if actionText then
		local ab = new("TextButton", {
			AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0),
			Size = UDim2.fromOffset(66, 24), BackgroundColor3 = T.deep, Text = actionText,
			Font = Enum.Font.Code, TextSize = 11, AutoButtonColor = false,
			BorderSizePixel = 0, ZIndex = 3,
		}, inner)
		paint(ab, "BackgroundColor3", "deep")
		paint(ab, "TextColor3", role)
		corner(ab, 6)
		stroke(ab, 1, role, 0.4)
		ab.MouseButton1Click:Connect(function()
			blip("on")
			if actionFn then actionFn() end
			outer:Destroy()
		end)
	end
	tw(inner, 0.22, {Position = UDim2.fromOffset(0, 0), BackgroundTransparency = 0.05})
	local count = 0
	for _, c in ipairs(UI.toastBox:GetChildren()) do
		if c:IsA("Frame") then count = count + 1 end
	end
	if count > 4 then
		for _, c in ipairs(UI.toastBox:GetChildren()) do
			if c:IsA("Frame") and c ~= outer then
				c:Destroy()
				break
			end
		end
	end
	task.delay(3.6, function()
		if not outer.Parent then return end
		tw(inner, 0.25, {Position = UDim2.fromOffset(30, 0), BackgroundTransparency = 1})
		task.delay(0.28, function()
			if outer.Parent then outer:Destroy() end
		end)
	end)
end

----------------------------------------------------------------
-- UI KIT
----------------------------------------------------------------
local function ord(parent)
	RT.orders[parent] = (RT.orders[parent] or 0) + 1
	return RT.orders[parent]
end

local function reg(row, parent, key, sync)
	table.insert(RT.syncs, {fn = sync, row = row})
	if parent:IsDescendantOf(UI.holder) then
		table.insert(RT.registry, {row = row, home = parent, order = row.LayoutOrder, key = lower(key)})
	end
end

local function rowBase(parent, h, compact)
	return new("Frame", {
		Size = UDim2.new(1, compact and 0 or -6, 0, h),
		BackgroundTransparency = 1, BorderSizePixel = 0,
		LayoutOrder = ord(parent), ZIndex = 2,
	}, parent)
end

local function uiSection(parent, text)
	local row = rowBase(parent, 24)
	paint(new("TextLabel", {
		Size = UDim2.new(0, 200, 1, 0), BackgroundTransparency = 1,
		Text = "// " .. text, Font = Enum.Font.Code, TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2,
	}, row), "TextColor3", "neon")
	grad(new("Frame", {
		Position = UDim2.new(0, 206, 0.5, 0), Size = UDim2.new(1, -210, 0, 1),
		BackgroundColor3 = T.line, BorderSizePixel = 0, ZIndex = 2,
	}, row), "line", "deep", 0)
	reg(row, parent, text, function() end)
end

local function uiHint(parent, text)
	local row = rowBase(parent, 32)
	paint(new("TextLabel", {
		Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = text,
		Font = Enum.Font.Gotham, TextSize = 11, TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2,
	}, row), "TextColor3", "muted")
	reg(row, parent, text, function() end)
end

local function uiSlider(parent, label, min, max, step, get, set, compact)
	local rowH = compact and MH.slider or 46
	local fs = compact and 11 or 13
	local bw = compact and 42 or 64
	local sw = compact and 18 or 20
	local row = rowBase(parent, rowH, compact)
	local conns = {}

	paint(new("TextLabel", {
		Size = UDim2.new(1, -(bw + sw * 2 + 24), 0, 16), BackgroundTransparency = 1,
		Text = label, Font = Enum.Font.Gotham, TextSize = fs,
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2,
	}, row), "TextColor3", "text")

	local box = new("TextBox", {
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -(sw * 2 + 4), 0, 0),
		Size = UDim2.fromOffset(bw, 18), BackgroundColor3 = T.surface, Text = "0",
		Font = Enum.Font.Code, TextSize = compact and 11 or 12,
		ClearTextOnFocus = false, BorderSizePixel = 0, ZIndex = 3,
	}, row)
	paint(box, "BackgroundColor3", "surface")
	paint(box, "TextColor3", "neon")
	corner(box, 5)
	stroke(box, 1, "line", 0.25)

	local function stepButton(txt, xoff)
		local b = new("TextButton", {
			AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, xoff, 0, 0),
			Size = UDim2.fromOffset(sw, 18), BackgroundColor3 = T.surface, Text = txt,
			Font = Enum.Font.Code, TextSize = 12, AutoButtonColor = false,
			BorderSizePixel = 0, ZIndex = 3,
		}, row)
		paint(b, "BackgroundColor3", "surface")
		paint(b, "TextColor3", "muted")
		corner(b, 5)
		stroke(b, 1, "line", 0.3)
		b.MouseEnter:Connect(function() b.TextColor3 = T.neon end)
		b.MouseLeave:Connect(function() b.TextColor3 = T.muted end)
		return b
	end
	local minus = stepButton("-", -(sw + 2))
	local plus = stepButton("+", 0)

	local track = new("Frame", {
		Position = UDim2.new(0, 0, 0, compact and 24 or 27),
		Size = UDim2.new(1, -2, 0, compact and 6 or 8),
		BackgroundColor3 = T.surface, BorderSizePixel = 0, ZIndex = 2,
	}, row)
	paint(track, "BackgroundColor3", "surface")
	corner(track, 4)
	stroke(track, 1, "line", 0.25)

	local fill = new("Frame", {
		Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = T.neon,
		BorderSizePixel = 0, ZIndex = 2,
	}, track)
	corner(fill, 4)
	grad(fill, "neon", "neon2", 0)

	local ks = compact and 11 or 14
	local knob = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 0, 0.5, 0),
		Size = UDim2.fromOffset(ks, ks), BackgroundColor3 = T.neon,
		BorderSizePixel = 0, ZIndex = 4,
	}, track)
	paint(knob, "BackgroundColor3", "neon")
	corner(knob, ks)
	stroke(knob, 1.5, "bg", 0)

	local hit = new("TextButton", {
		Position = UDim2.new(0, -4, 0, compact and 18 or 18),
		Size = UDim2.new(1, 8, 0, 24), BackgroundTransparency = 1, Text = "",
		AutoButtonColor = false, ZIndex = 5,
	}, row)

	local sync
	sync = function()
		local v = math.clamp(get(), min, max)
		local a = (v - min) / (max - min)
		fill.Size = UDim2.new(a, 0, 1, 0)
		knob.Position = UDim2.new(a, 0, 0.5, 0)
		if not box:IsFocused() then box.Text = fmt(v, step) end
	end

	local function commit(v)
		set(math.clamp(v, min, max))
		if refresh then refresh() else sync() end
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
			RT.dragging = true
			tw(knob, 0.12, {Size = UDim2.fromOffset(ks + 4, ks + 4)})
			fromX(i.Position.X)
		end
	end)
	conns[#conns + 1] = UIS.InputChanged:Connect(function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			fromX(i.Position.X)
		end
	end)
	conns[#conns + 1] = UIS.InputEnded:Connect(function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then
			dragging = false
			RT.dragging = false
			tw(knob, 0.15, {Size = UDim2.fromOffset(ks, ks)})
			blip("click")
		end
	end)
	row.Destroying:Connect(function()
		dragging = false
		RT.dragging = false
		for _, c in ipairs(conns) do c:Disconnect() end
	end)
	box.FocusLost:Connect(function()
		local n = tonumber((box.Text:gsub(",", ".")))
		if n and n == n then commit(n) else sync() end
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
	reg(row, parent, label, sync)
	return sync
end

local function uiToggle(parent, label, get, set, compact)
	local h = compact and MH.toggle or 32
	local row = new("TextButton", {
		Size = UDim2.new(1, compact and 0 or -6, 0, h),
		BackgroundColor3 = T.surface, BackgroundTransparency = compact and 0.35 or 1,
		Text = "", AutoButtonColor = false, BorderSizePixel = 0,
		LayoutOrder = ord(parent), ZIndex = 2,
	}, parent)
	paint(row, "BackgroundColor3", "surface")
	corner(row, compact and 6 or 8)
	local rst = stroke(row, 1, "line", compact and 0.6 or 0.85)

	local lbl = paint(new("TextLabel", {
		Position = UDim2.fromOffset(compact and 8 or 10, 0),
		Size = UDim2.new(1, compact and -50 or -110, 1, 0),
		BackgroundTransparency = 1, Text = label, Font = Enum.Font.Gotham,
		TextSize = compact and 11 or 13, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2,
	}, row), "TextColor3", "text")

	local state
	if not compact then
		state = new("TextLabel", {
			AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -60, 0.5, 0),
			Size = UDim2.fromOffset(30, 16), BackgroundTransparency = 1, Text = "OFF",
			Font = Enum.Font.Code, TextSize = 10,
			TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 2,
		}, row)
	end

	local pw, ph = compact and 34 or 46, compact and 17 or 22
	local kd = compact and 13 or 16
	local pill = new("Frame", {
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, compact and -6 or -8, 0.5, 0),
		Size = UDim2.fromOffset(pw, ph), BackgroundColor3 = T.surface,
		BorderSizePixel = 0, ZIndex = 2,
	}, row)
	corner(pill, ph)
	local pst = stroke(pill, 1, "line", 0.3)
	local knob = new("Frame", {
		AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 2, 0.5, 0),
		Size = UDim2.fromOffset(kd, kd), BackgroundColor3 = T.muted,
		BorderSizePixel = 0, ZIndex = 3,
	}, pill)
	corner(knob, kd)

	local last = nil
	local sync
	sync = function()
		local on = get() and true or false
		if last == on then return end
		last = on
		if state then
			state.Text = on and "ON" or "OFF"
			state.TextColor3 = on and T.neon or T.muted
		end
		pill.BackgroundColor3 = on and T.deep or T.surface
		pst.Color = on and T.neon or T.line
		pst.Transparency = on and 0.15 or 0.35
		knob.BackgroundColor3 = on and T.neon or T.muted
		lbl.TextColor3 = (on or not compact) and T.text or T.muted
		if compact then row.BackgroundTransparency = on and 0.15 or 0.35 end
		tw(knob, 0.15, {Position = on and UDim2.new(1, -(kd + 2), 0.5, 0) or UDim2.new(0, 2, 0.5, 0)})
	end

	row.MouseEnter:Connect(function() rst.Transparency = 0.25 end)
	row.MouseLeave:Connect(function() rst.Transparency = compact and 0.6 or 0.85 end)
	row.MouseButton1Click:Connect(function()
		local nv = not get()
		set(nv)
		blip(nv and "on" or "off")
		if refresh then refresh() else sync() end
	end)

	sync()
	reg(row, parent, label, sync)
	return function(v)
		set(v)
		sync()
	end
end

local function uiButton(parent, label, role, fn, compact)
	local b = new("TextButton", {
		Size = UDim2.new(1, compact and 0 or -6, 0, compact and MH.button or 32),
		BackgroundColor3 = T.surface, Text = label, Font = Enum.Font.GothamBold,
		TextSize = compact and 11 or 12, AutoButtonColor = false, BorderSizePixel = 0,
		LayoutOrder = ord(parent), ZIndex = 2,
	}, parent)
	paint(b, "BackgroundColor3", "surface")
	paint(b, "TextColor3", role)
	corner(b, compact and 6 or 8)
	local st = stroke(b, 1, role, 0.4)
	b.MouseEnter:Connect(function()
		tw(b, 0.12, {BackgroundColor3 = T.raised})
		st.Transparency = 0.05
	end)
	b.MouseLeave:Connect(function()
		tw(b, 0.15, {BackgroundColor3 = T.surface})
		st.Transparency = 0.4
	end)
	b.MouseButton1Click:Connect(function()
		blip("click")
		if fn then fn(b) end
		if refresh then refresh() end
	end)
	reg(b, parent, label, function() end)
	return b
end

local function uiCycle(parent, label, options, get, set, compact)
	local b = new("TextButton", {
		Size = UDim2.new(1, compact and 0 or -6, 0, compact and MH.cycle or 32),
		BackgroundColor3 = T.deep, Text = "", Font = Enum.Font.Code,
		TextSize = compact and 11 or 12, AutoButtonColor = false, BorderSizePixel = 0,
		LayoutOrder = ord(parent), ZIndex = 2,
	}, parent)
	paint(b, "BackgroundColor3", "deep")
	corner(b, compact and 6 or 8)
	local st = stroke(b, 1, "neon", 0.3)

	local function display(v)
		for _, o in ipairs(options) do
			if o[2] == v then return o[1] end
		end
		return tostring(v)
	end
	local sync
	sync = function()
		local cur = get()
		b.Text = label .. ": " .. display(cur)
		local off = (cur == "off" or cur == false)
		b.BackgroundColor3 = off and T.surface or T.deep
		b.TextColor3 = off and T.muted or T.neon
		st.Color = off and T.line or T.neon
	end
	local function shift(dir)
		local cur, idx = get(), 1
		for i, o in ipairs(options) do
			if o[2] == cur then idx = i end
		end
		local ni = ((idx - 1 + dir) % #options) + 1
		set(options[ni][2])
		blip("on")
		if refresh then refresh() else sync() end
	end
	b.MouseButton1Click:Connect(function() shift(1) end)
	b.MouseButton2Click:Connect(function() shift(-1) end)
	b.MouseEnter:Connect(function() st.Transparency = 0.05 end)
	b.MouseLeave:Connect(function() st.Transparency = 0.3 end)
	sync()
	reg(b, parent, label, sync)
	return sync
end

local function uiSegment(parent, label, options, get, set)
	local row = rowBase(parent, 52)
	paint(new("TextLabel", {
		Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1, Text = label,
		Font = Enum.Font.Gotham, TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2,
	}, row), "TextColor3", "text")
	local n = #options
	local btns = {}
	local sync
	for i, opt in ipairs(options) do
		local b = new("TextButton", {
			Position = UDim2.new((i - 1) / n, 2, 0, 22),
			Size = UDim2.new(1 / n, -4, 0, 26), BackgroundColor3 = T.surface,
			Text = opt[1], Font = Enum.Font.Code, TextSize = 11,
			AutoButtonColor = false, BorderSizePixel = 0, ZIndex = 3,
		}, row)
		paint(b, "BackgroundColor3", "surface")
		corner(b, 6)
		local st = stroke(b, 1, "line", 0.35)
		table.insert(btns, {b = b, st = st, v = opt[2]})
		b.MouseButton1Click:Connect(function()
			set(opt[2])
			blip("on")
			if refresh then refresh() else sync() end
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
	reg(row, parent, label, sync)
	return sync
end

local function uiChips(parent, label, values, set)
	local row = rowBase(parent, 26)
	local n = #values
	for i, v in ipairs(values) do
		local b = new("TextButton", {
			Position = UDim2.new((i - 1) / n, 2, 0, 0),
			Size = UDim2.new(1 / n, -4, 1, 0), BackgroundColor3 = T.surface,
			Text = tostring(v), Font = Enum.Font.Code, TextSize = 11,
			AutoButtonColor = false, BorderSizePixel = 0, ZIndex = 3,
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
			refresh()
		end)
	end
	reg(row, parent, label, function() end)
end

local function uiReadout(parent, label, fn)
	local row = rowBase(parent, 22)
	paint(new("TextLabel", {
		Size = UDim2.new(0.55, 0, 1, 0), BackgroundTransparency = 1, Text = label,
		Font = Enum.Font.Gotham, TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2,
	}, row), "TextColor3", "muted")
	local val = paint(new("TextLabel", {
		Position = UDim2.new(0.55, 0, 0, 0), Size = UDim2.new(0.45, -4, 1, 0),
		BackgroundTransparency = 1, Text = "-", Font = Enum.Font.Code, TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 2,
	}, row), "TextColor3", "neon")
	table.insert(RT.readouts, {lbl = val, fn = fn})
	reg(row, parent, label, function() end)
end

local function uiAct(parent, id, compact)
	local a = ACT[id]
	if not a then return end
	if a.kind == "slider" then
		uiSlider(parent, a.label, a.min, a.max, a.step, a.get, a.set, compact)
	elseif a.kind == "toggle" then
		uiToggle(parent, a.label, a.get, a.set, compact)
	elseif a.kind == "cycle" then
		uiCycle(parent, a.label, a.options, a.get, a.set, compact)
	elseif a.kind == "button" then
		uiButton(parent, a.label, a.role or "neon", a.fn, compact)
	end
end

----------------------------------------------------------------
-- PAGES
----------------------------------------------------------------
local function makePage(id)
	local p = scrollStyle(new("ScrollingFrame", {
		Name = id, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Visible = false, ZIndex = 1,
	}, UI.holder), 4)
	new("UIListLayout", {Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder}, p)
	new("UIPadding", {
		PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 12),
		PaddingRight = UDim.new(0, 8),
	}, p)
	PAGES[id] = p
	return p
end

do
	local p = makePage("move")
	uiSection(p, "СКОРОСТЬ")
	uiAct(p, "walkspeed")
	uiChips(p, "walkspeed пресеты", {16, 50, 100, 250, 500}, ACT.walkspeed.set)
	uiAct(p, "jumppower")
	uiChips(p, "jumppower прыжок", {50, 100, 200, 350}, ACT.jumppower.set)
	uiAct(p, "hipheight")
	uiSection(p, "ПОВЕДЕНИЕ")
	uiAct(p, "loop")
	uiAct(p, "infjump")
	uiAct(p, "antivoid")
	uiSection(p, "ГРАВИТАЦИЯ")
	uiAct(p, "gravity")
	uiAct(p, "lockgravity")
	uiButton(p, ">> СБРОС 16 / 50 / 196.2", "info", function()
		S.WalkSpeed, S.JumpPower, S.Gravity = 16, 50, 196.2
		S.HipTouched = false
		if CH.hum then S.HipHeight = CH.hum.HipHeight end
		pcall(function() workspace.Gravity = 196.2 end)
		apply()
		toast("Значения сброшены", "info")
	end)
	uiReadout(p, "реальная скорость", function() return string.format("%.1f st/s", STAT.real) end)
	uiReadout(p, "состояние", function()
		if not CH.hum then return "нет персонажа" end
		return (tostring(CH.hum:GetState()):gsub("Enum.HumanoidStateType.", ""))
	end)
end

do
	local p = makePage("fly")
	uiSection(p, "РЕЖИМ ДВИЖЕНИЯ")
	uiSegment(p, "Способ движения", ACT.velmode.options, ACT.velmode.get, ACT.velmode.set)
	uiHint(p, "VELOCITY — LinearVelocity с бесконечной силой. CFRAME — телепорт каждый кадр, работает даже в анкоре. AUTO — сам переключится, если тебя держат.")
	uiAct(p, "velspeed")
	uiAct(p, "accel")
	uiSection(p, "ПОЛЁТ ПЕРСОНАЖА")
	uiAct(p, "fly")
	uiAct(p, "flyspeed")
	uiChips(p, "flyspeed полёт", {30, 60, 120, 250}, ACT.flyspeed.set)
	uiAct(p, "flyvertical")
	uiHint(p, "Space — вверх, LeftCtrl или C — вниз. Полёт работает даже при VelMode = OFF.")
	uiAct(p, "noclip")
	uiAct(p, "breakjoints")
	uiAct(p, "unfreeze")
	uiSection(p, "БЛИНК")
	uiAct(p, "blinkdist")
	uiAct(p, "blink")
	uiReadout(p, "активный метод", function()
		if S.VelMode == "off" and not S.Fly then return "выключено" end
		return MV.method
	end)
end

do
	local p = makePage("vfly")
	uiSection(p, "ПОЛЁТ В МАШИНЕ")
	uiAct(p, "vfly")
	uiHint(p, "Сядь в машину и включи VFLY. WASD — по камере, Space вверх, LeftCtrl/C вниз, LeftShift — ускорение.")
	uiSegment(p, "Способ подъёма машины", ACT.vflymode.options, ACT.vflymode.get, ACT.vflymode.set)
	uiAct(p, "vflyspeed")
	uiChips(p, "vflyspeed машина", {50, 90, 180, 350}, ACT.vflyspeed.set)
	uiAct(p, "vflyvertical")
	uiAct(p, "vflyboost")
	uiAct(p, "vflyaccel")
	uiSection(p, "ПОВЕДЕНИЕ МАШИНЫ")
	uiAct(p, "vflyturn")
	uiAct(p, "vflylevel")
	uiAct(p, "vflyauto")
	uiAct(p, "vflynoclip")
	uiAct(p, "vehlift")
	uiAct(p, "vehlevel")
	uiAct(p, "vehown")
	uiReadout(p, "сиденье", function()
		if not isSeated() then return "не в машине" end
		return tostring(CH.hum.SeatPart.Name)
	end)
	uiReadout(p, "корпус машины", function()
		if VH.root and VH.root.Parent then return tostring(VH.root.Name) end
		return "—"
	end)
	uiReadout(p, "метод подъёма", function()
		if not S.VFly then return "выключено" end
		return VH.method
	end)
	uiReadout(p, "скорость машины", function() return string.format("%.1f st/s", VH.speed) end)
end

do
	local p = makePage("gui")
	uiSection(p, "ЧУЖИЕ ИНТЕРФЕЙСЫ")
	uiAct(p, "hidegui")
	uiAct(p, "autohide")
	local armed = false
	uiButton(p, ">> УДАЛИТЬ ВСЕ GUI", "danger", function(b)
		if not armed then
			armed = true
			b.Text = "!! ТОЧНО? ЖМИ ЕЩЁ РАЗ"
			task.delay(3, function()
				armed = false
				if b.Parent then b.Text = ">> УДАЛИТЬ ВСЕ GUI" end
			end)
		else
			armed = false
			b.Text = ">> УДАЛИТЬ ВСЕ GUI"
			nukeGuis()
			toast("Все GUI удалены (необратимо)", "danger")
		end
	end)
	uiAct(p, "guishow")
	uiSection(p, "СТАНДАРТНЫЕ ЭЛЕМЕНТЫ")
	uiToggle(p, "Чат", function() return S.CoreChat end, function(v) S.CoreChat = v syncCore() end)
	uiToggle(p, "Бэкпак", function() return S.CoreBackpack end, function(v) S.CoreBackpack = v syncCore() end)
	uiToggle(p, "Список игроков", function() return S.CoreList end, function(v) S.CoreList = v syncCore() end)
	uiToggle(p, "Здоровье", function() return S.CoreHealth end, function(v) S.CoreHealth = v syncCore() end)
	uiReadout(p, "чужих ScreenGui", function()
		local pg, n = plr:FindFirstChildOfClass("PlayerGui"), 0
		if pg then
			for _, g in ipairs(pg:GetChildren()) do
				if g:IsA("ScreenGui") and not isMine(g) then n = n + 1 end
			end
		end
		return tostring(n)
	end)
end

do
	local p = makePage("cam")
	uiSection(p, "ОБЗОР")
	uiAct(p, "fov")
	uiAct(p, "keepcam")
	uiAct(p, "firstperson")
	uiAct(p, "zoom")
	uiAct(p, "resetcam")
	uiButton(p, ">> ЦЕНТРИРОВАТЬ ОКНО", "neon", function()
		RT.winOff.x, RT.winOff.y = 0, 0
		tw(UI.win, 0.3, {Position = UDim2.fromScale(0.5, 0.5)}, Enum.EasingStyle.Back)
	end)
	uiReadout(p, "тип камеры", function()
		local c = workspace.CurrentCamera
		if not c then return "нет" end
		return (tostring(c.CameraType):gsub("Enum.CameraType.", ""))
	end)
end

---------------- 06 MINI EDITOR ----------------
do
	local p = makePage("mini")
	uiSection(p, "РЕЖИМ СОСТАВА")
	uiSegment(p, "Как собирать мини-панель",
		{{"AUTO · ПО ЧАСТОТЕ", "auto"}, {"MANUAL · ВРУЧНУЮ", "manual"}},
		function() return S.MiniMode end,
		function(v)
			S.MiniMode = v
			if v == "manual" and #S.MiniItems == 0 then
				for _, id in ipairs(miniSelection()) do table.insert(S.MiniItems, id) end
			end
			rebuildMini()
			toast(v == "auto" and "AUTO: панель сама выносит частые функции" or "MANUAL: состав задаёшь ты", "neon")
		end)
	uiHint(p, "AUTO считает каждое нажатие любой функции и держит в мини-панели самые используемые. Закреплённые (PIN) остаются всегда.")
	uiSlider(p, "Сколько функций в AUTO", 3, 16, 1,
		function() return S.MiniCount end,
		function(v) S.MiniCount = v rebuildMini() end)
	uiToggle(p, "Показывать мини-панель", function() return S.MiniShow end, function(v) setMiniOpen(v) end)
	uiToggle(p, "Свернуть в заголовок", function() return S.MiniFold end,
		function(v) S.MiniFold = v layoutMini() end)
	uiToggle(p, "Заблокировать перемещение", function() return S.MiniLock end,
		function(v) S.MiniLock = v layoutMini() end)

	uiSection(p, "БЫСТРЫЕ ДЕЙСТВИЯ")
	uiButton(p, ">> ПЕРЕСОБРАТЬ ПАНЕЛЬ", "neon", function()
		rebuildMini()
		toast("Мини-панель пересобрана", "neon")
	end)
	uiButton(p, ">> ЗАПОЛНИТЬ MANUAL ИЗ ТОП", "info", function()
		local top = {}
		local arr = {}
		for id, a in pairs(ACT) do
			arr[#arr + 1] = {id = id, n = RT.uses[id] or 0, p = a.prio}
		end
		table.sort(arr, function(a, b)
			if a.n ~= b.n then return a.n > b.n end
			return a.p < b.p
		end)
		for i = 1, math.min(#arr, S.MiniCount) do top[i] = arr[i].id end
		S.MiniItems = top
		S.MiniMode = "manual"
		rebuildMini()
		toast("Топ перенесён в MANUAL — правь список ниже", "info")
	end)
	uiButton(p, ">> ОЧИСТИТЬ СПИСОК MANUAL", "warn", function()
		S.MiniItems = {}
		S.MiniMode = "manual"
		rebuildMini()
		toast("Список очищен — добавляй кнопкой +", "warn")
	end)
	local statArmed = false
	uiButton(p, ">> СБРОС СТАТИСТИКИ ЧАСТОТЫ", "danger", function(b)
		if not statArmed then
			statArmed = true
			b.Text = "!! ТОЧНО? ЖМИ ЕЩЁ РАЗ"
			task.delay(3, function()
				statArmed = false
				if b.Parent then b.Text = ">> СБРОС СТАТИСТИКИ ЧАСТОТЫ" end
			end)
		else
			statArmed = false
			b.Text = ">> СБРОС СТАТИСТИКИ ЧАСТОТЫ"
			RT.uses = {}
			rebuildMini()
			toast("Статистика обнулена", "danger")
		end
	end)
	uiReadout(p, "всего действий", function()
		local n = 0
		for _, v in pairs(RT.uses) do n = n + v end
		return tostring(n)
	end)
	uiReadout(p, "лидер частоты", function()
		local best, bn = nil, -1
		for id, v in pairs(RT.uses) do
			if v > bn and ACT[id] then best, bn = id, v end
		end
		if not best then return "пока нет данных" end
		return ACT[best].label .. " ×" .. bn
	end)
	uiReadout(p, "сейчас в панели", function() return tostring(#RT.miniSel) .. " элем." end)
	uiReadout(p, "закреплено", function() return tostring(#S.MiniPins) end)

	uiSection(p, "СОСТАВ ПАНЕЛИ")
	uiCycle(p, "ФИЛЬТР", {{"ВСЕ", "all"}, {"ТОЛЬКО В МИНИ", "active"}, {"ТОП-10", "top"}},
		function() return RT.editorFilter end,
		function(v)
			RT.editorFilter = v
			if UI.rebuildEditor then UI.rebuildEditor() end
		end)

	local listBox = new("Frame", {
		Size = UDim2.new(1, -6, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1, LayoutOrder = ord(p), ZIndex = 2,
	}, p)
	new("UIListLayout", {Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder}, listBox)

	UI.rebuildEditor = function()
		for _, c in ipairs(listBox:GetChildren()) do
			if c:IsA("GuiObject") then c:Destroy() end
		end
		local mx = 1
		for _, v in pairs(RT.uses) do
			if v > mx then mx = v end
		end
		RT.maxUses = mx

		local arr = {}
		for id, a in pairs(ACT) do
			arr[#arr + 1] = {id = id, a = a, n = RT.uses[id] or 0}
		end
		table.sort(arr, function(x, y)
			if x.n ~= y.n then return x.n > y.n end
			return x.a.prio < y.a.prio
		end)

		local shown = 0
		for _, e in ipairs(arr) do
			local id, a = e.id, e.a
			local pass = true
			if RT.editorFilter == "active" then pass = RT.miniSet[id] == true end
			if RT.editorFilter == "top" then pass = shown < 10 end
			if pass then
				shown = shown + 1
				local row = new("Frame", {
					Size = UDim2.new(1, 0, 0, 56), BackgroundColor3 = T.surface,
					BorderSizePixel = 0, LayoutOrder = shown, ZIndex = 2,
				}, listBox)
				paint(row, "BackgroundColor3", "surface")
				corner(row, 8)
				local rst = stroke(row, 1, "line", 0.5)

				paint(new("TextLabel", {
					Position = UDim2.fromOffset(10, 5), Size = UDim2.new(1, -150, 0, 16),
					BackgroundTransparency = 1, Text = a.label, Font = Enum.Font.GothamBold,
					TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3,
				}, row), "TextColor3", "text")
				paint(new("TextLabel", {
					Position = UDim2.fromOffset(10, 22), Size = UDim2.new(1, -150, 0, 12),
					BackgroundTransparency = 1,
					Text = a.group .. " · " .. string.upper(a.kind),
					Font = Enum.Font.Code, TextSize = 9,
					TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3,
				}, row), "TextColor3", "muted")

				local usesLbl = paint(new("TextLabel", {
					AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 5),
					Size = UDim2.fromOffset(70, 16), BackgroundTransparency = 1,
					Text = "×0", Font = Enum.Font.Code, TextSize = 12,
					TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 3,
				}, row), "TextColor3", "neon")

				local bar = new("Frame", {
					Position = UDim2.fromOffset(10, 40), Size = UDim2.new(1, -160, 0, 5),
					BackgroundColor3 = T.bg, BorderSizePixel = 0, ZIndex = 3,
				}, row)
				paint(bar, "BackgroundColor3", "bg")
				corner(bar, 3)
				local barFill = new("Frame", {
					Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = T.neon,
					BorderSizePixel = 0, ZIndex = 2,
				}, bar)
				corner(barFill, 3)
				grad(barFill, "neon", "neon2", 0)

				local function small(txt, xoff, w, role)
					local b = new("TextButton", {
						AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, xoff, 0, 26),
						Size = UDim2.fromOffset(w, 24), BackgroundColor3 = T.bg, Text = txt,
						Font = Enum.Font.Code, TextSize = 11, AutoButtonColor = false,
						BorderSizePixel = 0, ZIndex = 4,
					}, row)
					paint(b, "BackgroundColor3", "bg")
					paint(b, "TextColor3", role)
					corner(b, 5)
					local st = stroke(b, 1, role, 0.45)
					b.MouseEnter:Connect(function() st.Transparency = 0.05 end)
					b.MouseLeave:Connect(function() st.Transparency = 0.45 end)
					return b, st
				end

				local downBtn = small("v", -8, 22, "muted")
				local upBtn = small("^", -32, 22, "muted")
				local addBtn, addSt = small("+", -56, 26, "neon")
				local pinBtn, pinSt = small("PIN", -84, 32, "warn")

				local function isPinned()
					for _, x in ipairs(S.MiniPins) do
						if x == id then return true end
					end
					return false
				end
				local function listIndex()
					for i, x in ipairs(S.MiniItems) do
						if x == id then return i end
					end
					return nil
				end

				pinBtn.MouseButton1Click:Connect(function()
					blip("on")
					local idx = nil
					for i, x in ipairs(S.MiniPins) do
						if x == id then idx = i end
					end
					if idx then
						table.remove(S.MiniPins, idx)
						toast("Откреплено: " .. a.label, "muted")
					else
						table.insert(S.MiniPins, id)
						toast("Закреплено в мини: " .. a.label, "warn")
					end
					rebuildMini()
				end)

				addBtn.MouseButton1Click:Connect(function()
					blip("on")
					if S.MiniMode ~= "manual" then
						S.MiniMode = "manual"
						local keep = {}
						for _, x in ipairs(RT.miniSel) do keep[#keep + 1] = x end
						S.MiniItems = keep
						toast("Режим переключён на MANUAL", "info")
					end
					local idx = listIndex()
					if idx then
						table.remove(S.MiniItems, idx)
					else
						table.insert(S.MiniItems, id)
					end
					rebuildMini()
				end)

				local function move(dir)
					if S.MiniMode ~= "manual" then
						toast("Порядок доступен в режиме MANUAL", "warn")
						return
					end
					local idx = listIndex()
					if not idx then
						toast("Сначала добавь функцию кнопкой +", "warn")
						return
					end
					local ni = math.clamp(idx + dir, 1, #S.MiniItems)
					if ni == idx then return end
					table.remove(S.MiniItems, idx)
					table.insert(S.MiniItems, ni, id)
					blip("click")
					rebuildMini()
					UI.rebuildEditor()
				end
				upBtn.MouseButton1Click:Connect(function() move(-1) end)
				downBtn.MouseButton1Click:Connect(function() move(1) end)

				local sync = function()
					local n = RT.uses[id] or 0
					usesLbl.Text = "×" .. n
					local mx2 = math.max(RT.maxUses, 1)
					barFill.Size = UDim2.new(math.clamp(n / mx2, 0, 1), 0, 1, 0)
					local inMini = RT.miniSet[id] == true
					rst.Color = inMini and T.neon or T.line
					rst.Transparency = inMini and 0.2 or 0.6
					local pin = isPinned()
					pinBtn.BackgroundColor3 = pin and T.warn or T.bg
					pinBtn.TextColor3 = pin and T.bg or T.warn
					pinSt.Color = T.warn
					local listed = listIndex() ~= nil
					addBtn.Text = listed and "-" or "+"
					addBtn.TextColor3 = listed and T.danger or T.neon
					addSt.Color = listed and T.danger or T.neon
				end
				sync()
				table.insert(RT.syncs, {fn = sync, row = row})
			end
		end
		if shown == 0 then
			paint(new("TextLabel", {
				Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1,
				Text = "фильтр пуст — переключи ФИЛЬТР на ВСЕ",
				Font = Enum.Font.Gotham, TextSize = 11, LayoutOrder = 1, ZIndex = 2,
			}, listBox), "TextColor3", "muted")
		end
	end
	UI.rebuildEditor()
end

do
	local p = makePage("ui")
	uiSection(p, "НЕОН")
	uiSlider(p, "Оттенок", 0, 1, 0.01,
		function() return S.Hue end, function(v) S.Hue = v applyTheme() end)
	uiSlider(p, "Сила свечения", 0, 1.5, 0.05,
		function() return S.Glow end, function(v) S.Glow = v applyTheme() end)
	uiSlider(p, "Прозрачность панели", 0, 0.6, 0.02,
		function() return S.Alpha end, function(v) S.Alpha = v UI.win.BackgroundTransparency = v end)
	uiSlider(p, "Масштаб окна", 0.6, 1.4, 0.05,
		function() return S.Scale end, function(v) S.Scale = v fitScale() end)
	uiToggle(p, "Скан-линии", function() return S.Scan end,
		function(v) S.Scan = v UI.scan.Visible = v end)
	uiToggle(p, "Сетка на фоне", function() return S.Grid end,
		function(v) S.Grid = v UI.grid.Visible = v end)
	uiButton(p, ">> СЛУЧАЙНАЯ ТЕМА", "info", function()
		S.Hue = math.random()
		S.Glow = 0.6 + math.random() * 0.8
		S.Alpha = 0.02 + math.random() * 0.12
		applyTheme()
		UI.win.BackgroundTransparency = S.Alpha
		toast("Случайная тема применена", "info")
	end)

	uiSection(p, "ЗВУК")
	uiToggle(p, "Звуки интерфейса", function() return S.Sound end,
		function(v) S.Sound = v syncHeader() end)
	uiSlider(p, "Громкость", 0, 1, 0.05,
		function() return S.Volume end, function(v) S.Volume = v syncSounds() end)

	uiSection(p, "ВНЕШНИЙ ВИД МИНИ")
	uiSlider(p, "Масштаб мини", 0.6, 1.5, 0.05,
		function() return S.MiniScale end, function(v) S.MiniScale = v layoutMini() end)
	uiSlider(p, "Прозрачность мини", 0, 0.7, 0.02,
		function() return S.MiniAlpha end, function(v) S.MiniAlpha = v layoutMini() end)
	uiSlider(p, "Ширина мини", 200, 340, 2,
		function() return S.MiniW end, function(v) S.MiniW = v layoutMini() end)
	uiButton(p, ">> СБРОС ПОЗИЦИИ МИНИ", "info", function()
		S.MiniX, S.MiniY, S.MiniLock = 24, 150, false
		layoutMini()
		toast("Мини-панель возвращена на место", "info")
	end)

	uiSection(p, "КЛАВИШИ")
	uiHint(p, "Клик по строке → нажми нужную клавишу. ESC — отмена.")
	local function keyRow(label, field)
		local row = new("TextButton", {
			Size = UDim2.new(1, -6, 0, 34), BackgroundColor3 = T.surface,
			BackgroundTransparency = 1, Text = "", AutoButtonColor = false,
			BorderSizePixel = 0, LayoutOrder = ord(p), ZIndex = 2,
		}, p)
		paint(row, "BackgroundColor3", "surface")
		corner(row, 8)
		local st = stroke(row, 1, "line", 0.8)
		paint(new("TextLabel", {
			Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -140, 1, 0),
			BackgroundTransparency = 1, Text = label, Font = Enum.Font.Gotham, TextSize = 13,
			TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2,
		}, row), "TextColor3", "text")
		local chip = new("TextLabel", {
			AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0),
			Size = UDim2.fromOffset(112, 22), BackgroundColor3 = T.deep, Text = S[field].Name,
			Font = Enum.Font.Code, TextSize = 11, BorderSizePixel = 0, ZIndex = 3,
		}, row)
		paint(chip, "BackgroundColor3", "deep")
		corner(chip, 6)
		stroke(chip, 1, "neon", 0.35)
		local sync = function()
			if RT.capturing == field then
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
			RT.capturing = field
			blip("on")
			refresh()
		end)
		reg(row, p, label .. " клавиша бинд", sync)
		sync()
	end
	keyRow("Показать / скрыть панель", "KeyToggle")
	keyRow("Мини-панель вкл / выкл", "KeyMini")
	keyRow("Velocity вкл / выкл", "KeyVel")
	keyRow("Полёт вкл / выкл", "KeyFly")
	keyRow("VFLY вкл / выкл", "KeyVFly")
	keyRow("Блинк вперёд", "KeyBlink")
	keyRow("Разморозка", "KeyUnfreeze")
	uiButton(p, ">> СБРОС КЛАВИШ", "info", function()
		for _, k in ipairs(KEYFIELDS) do S[k] = DEFAULTS[k] end
		RT.capturing = nil
		toast("Клавиши сброшены", "info")
	end)
	uiButton(p, ">> СБРОС ТЕМЫ", "neon", function()
		S.Hue, S.Glow, S.Alpha, S.Scale = 0.33, 1, 0.05, 1
		S.Scan, S.Grid = true, true
		UI.scan.Visible, UI.grid.Visible = true, true
		UI.win.BackgroundTransparency = S.Alpha
		applyTheme()
		fitScale()
		toast("Тема сброшена", "neon")
	end)
end

do
	local p = makePage("cfg")
	uiSection(p, "ХРАНИЛИЩЕ")
	uiReadout(p, "файловый API", function() return FS.ok and "ДОСТУПЕН" or "ПАМЯТЬ СЕССИИ" end)
	uiReadout(p, "путь", function() return FS.ok and FS.path or "getgenv" end)
	uiReadout(p, "последнее сохранение", function() return RT.lastSave end)
	uiReadout(p, "состояние", function() return RT.dirty and "ЕСТЬ ИЗМЕНЕНИЯ" or "СОХРАНЕНО" end)
	uiToggle(p, "Авто-сохранение изменений", function() return S.AutoSave end,
		function(v) S.AutoSave = v if v then saveConfig(true) end end)
	uiToggle(p, "Загружать при запуске", function() return S.AutoLoad end,
		function(v) S.AutoLoad = v end)
	uiButton(p, ">> СОХРАНИТЬ СЕЙЧАС", "neon", function() saveConfig(false) end)
	uiButton(p, ">> ЗАГРУЗИТЬ ИЗ ФАЙЛА", "info", function() loadConfig(false) end)
	local delArmed = false
	uiButton(p, ">> УДАЛИТЬ СОХРАНЕНИЕ", "danger", function(b)
		if not delArmed then
			delArmed = true
			b.Text = "!! ТОЧНО? ЖМИ ЕЩЁ РАЗ"
			task.delay(3, function()
				delArmed = false
				if b.Parent then b.Text = ">> УДАЛИТЬ СОХРАНЕНИЕ" end
			end)
		else
			delArmed = false
			b.Text = ">> УДАЛИТЬ СОХРАНЕНИЕ"
			deleteConfig()
		end
	end)

	uiSection(p, "ПОЛНЫЙ СБРОС")
	local resetArmed = false
	uiButton(p, ">> СБРОСИТЬ ВСЕ НАСТРОЙКИ", "danger", function(b)
		if not resetArmed then
			resetArmed = true
			b.Text = "!! ТОЧНО? ЖМИ ЕЩЁ РАЗ"
			task.delay(3, function()
				resetArmed = false
				if b.Parent then b.Text = ">> СБРОСИТЬ ВСЕ НАСТРОЙКИ" end
			end)
		else
			resetArmed = false
			b.Text = ">> СБРОСИТЬ ВСЕ НАСТРОЙКИ"
			setVFly(false)
			setMode("off")
			for k, v in pairs(DEFAULTS) do
				if type(v) == "table" then
					local copy = {}
					for i, x in ipairs(v) do copy[i] = x end
					S[k] = copy
				else
					S[k] = v
				end
			end
			S.HipTouched = false
			pcall(function() workspace.Gravity = 196.2 end)
			setNoclip(false)
			applyAll()
			saveConfig(true)
			toast("Все настройки сброшены", "danger")
		end
	end)

	uiSection(p, "JSON")
	local jsonBox = new("TextBox", {
		Size = UDim2.new(1, -6, 0, 74), BackgroundColor3 = T.surface, Text = "",
		PlaceholderText = "сюда можно вставить JSON конфига...", Font = Enum.Font.Code,
		TextSize = 10, MultiLine = true, TextWrapped = true, ClearTextOnFocus = false,
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
		BorderSizePixel = 0, LayoutOrder = ord(p), ZIndex = 2,
	}, p)
	paint(jsonBox, "BackgroundColor3", "surface")
	paint(jsonBox, "TextColor3", "text")
	paint(jsonBox, "PlaceholderColor3", "muted")
	corner(jsonBox, 8)
	stroke(jsonBox, 1, "line", 0.3)
	new("UIPadding", {
		PaddingLeft = UDim.new(0, 8), PaddingTop = UDim.new(0, 6), PaddingRight = UDim.new(0, 8),
	}, jsonBox)
	reg(jsonBox, p, "json экспорт импорт", function() end)

	uiButton(p, ">> ВЫВЕСТИ / СКОПИРОВАТЬ JSON", "info", function()
		local ok, txt = pcall(function() return HttpService:JSONEncode(serialize()) end)
		if not ok then toast("Не удалось сериализовать", "danger") return end
		jsonBox.Text = txt
		if setclipboard then
			pcall(setclipboard, txt)
			toast("JSON скопирован в буфер", "info")
		else
			toast("JSON в поле — выдели и скопируй", "info")
		end
	end)
	uiButton(p, ">> ПРИМЕНИТЬ JSON ИЗ ПОЛЯ", "warn", function()
		local ok, data = pcall(function() return HttpService:JSONDecode(jsonBox.Text) end)
		if not ok or type(data) ~= "table" then
			toast("Некорректный JSON", "danger")
			return
		end
		deserialize(data)
		applyAll()
		saveConfig(true)
		toast("Конфиг применён и сохранён", "warn")
	end)
end

do
	local p = makePage("pre")
	if #RT.presets == 0 then
		table.insert(RT.presets, {name = "ПРОГУЛКА", ws = 16, jp = 50, vel = "off", fly = false, noclip = false, vfly = false, vs = 90})
		table.insert(RT.presets, {name = "СПРИНТ", ws = 90, jp = 90, vel = "off", fly = false, noclip = false, vfly = false, vs = 90})
		table.insert(RT.presets, {name = "ВЕЛО-ТЕСТ", ws = 16, jp = 50, vel = "auto", fly = false, noclip = false, vfly = false, vs = 90})
		table.insert(RT.presets, {name = "ПОЛЁТ", ws = 16, jp = 50, vel = "velocity", fly = true, noclip = true, vfly = false, vs = 90})
		table.insert(RT.presets, {name = "ВНЕДОРОЖНИК", ws = 16, jp = 50, vel = "off", fly = false, noclip = false, vfly = true, vs = 140})
	end

	uiSection(p, "СОХРАНИТЬ ТЕКУЩИЕ")
	local nameRow = rowBase(p, 32)
	local nameBox = new("TextBox", {
		Size = UDim2.new(1, -104, 1, 0), BackgroundColor3 = T.surface, Text = "",
		PlaceholderText = "имя пресета...", Font = Enum.Font.Gotham, TextSize = 12,
		ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left,
		BorderSizePixel = 0, ZIndex = 2,
	}, nameRow)
	paint(nameBox, "BackgroundColor3", "surface")
	paint(nameBox, "TextColor3", "text")
	paint(nameBox, "PlaceholderColor3", "muted")
	corner(nameBox, 8)
	stroke(nameBox, 1, "line", 0.3)
	new("UIPadding", {PaddingLeft = UDim.new(0, 10)}, nameBox)
	local saveBtn = new("TextButton", {
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0),
		Size = UDim2.fromOffset(98, 32), BackgroundColor3 = T.deep, Text = "СОХРАНИТЬ",
		Font = Enum.Font.GothamBold, TextSize = 11, AutoButtonColor = false,
		BorderSizePixel = 0, ZIndex = 3,
	}, nameRow)
	paint(saveBtn, "BackgroundColor3", "deep")
	paint(saveBtn, "TextColor3", "neon")
	corner(saveBtn, 8)
	stroke(saveBtn, 1, "neon", 0.3)
	reg(nameRow, p, "имя пресета сохранить", function() end)

	uiSection(p, "БИБЛИОТЕКА")
	local listBox = new("Frame", {
		Size = UDim2.new(1, -6, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1, LayoutOrder = ord(p), ZIndex = 2,
	}, p)
	new("UIListLayout", {Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder}, listBox)

	local function loadPreset(pr)
		S.WalkSpeed = pr.ws or 16
		S.JumpPower = pr.jp or 50
		S.Fly = pr.fly and true or false
		S.Noclip = pr.noclip and true or false
		S.VFlySpeed = pr.vs or S.VFlySpeed
		setMode(pr.vel or "off")
		setVFly(pr.vfly and true or false)
		configure()
		setNoclip(S.Noclip)
		apply()
		toast("Пресет «" .. pr.name .. "» загружен", "neon")
	end

	renderPresets = function()
		for _, c in ipairs(listBox:GetChildren()) do
			if c:IsA("GuiObject") then c:Destroy() end
		end
		if #RT.presets == 0 then
			paint(new("TextLabel", {
				Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1,
				Text = "библиотека пуста — сохрани текущие настройки",
				Font = Enum.Font.Gotham, TextSize = 11, LayoutOrder = 1, ZIndex = 2,
			}, listBox), "TextColor3", "muted")
			return
		end
		for i, pr in ipairs(RT.presets) do
			local row = new("Frame", {
				Size = UDim2.new(1, 0, 0, 44), BackgroundColor3 = T.surface,
				BorderSizePixel = 0, LayoutOrder = i, ZIndex = 2,
			}, listBox)
			paint(row, "BackgroundColor3", "surface")
			corner(row, 8)
			stroke(row, 1, "line", 0.35)
			paint(new("TextLabel", {
				Position = UDim2.fromOffset(10, 5), Size = UDim2.new(1, -110, 0, 16),
				BackgroundTransparency = 1, Text = pr.name, Font = Enum.Font.Code, TextSize = 13,
				TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3,
			}, row), "TextColor3", "neon")
			local tag = ""
			if pr.vfly then tag = " · VFLY " .. tostring(pr.vs)
			elseif pr.fly then tag = " · FLY" end
			paint(new("TextLabel", {
				Position = UDim2.fromOffset(10, 23), Size = UDim2.new(1, -110, 0, 14),
				BackgroundTransparency = 1,
				Text = "WS " .. tostring(pr.ws) .. " · JP " .. tostring(pr.jp) .. " · " .. string.upper(tostring(pr.vel)) .. tag,
				Font = Enum.Font.Gotham, TextSize = 10,
				TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3,
			}, row), "TextColor3", "muted")
			local lb = new("TextButton", {
				AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -34, 0.5, 0),
				Size = UDim2.fromOffset(56, 24), BackgroundColor3 = T.deep, Text = "LOAD",
				Font = Enum.Font.Code, TextSize = 11, AutoButtonColor = false,
				BorderSizePixel = 0, ZIndex = 4,
			}, row)
			paint(lb, "BackgroundColor3", "deep")
			paint(lb, "TextColor3", "neon")
			corner(lb, 6)
			stroke(lb, 1, "neon", 0.35)
			lb.MouseButton1Click:Connect(function()
				blip("on")
				loadPreset(pr)
			end)
			local db = new("TextButton", {
				AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0),
				Size = UDim2.fromOffset(24, 24), BackgroundColor3 = T.surface, Text = "X",
				Font = Enum.Font.Code, TextSize = 12, AutoButtonColor = false,
				BorderSizePixel = 0, ZIndex = 4,
			}, row)
			paint(db, "BackgroundColor3", "surface")
			paint(db, "TextColor3", "danger")
			corner(db, 6)
			stroke(db, 1, "danger", 0.45)
			db.MouseButton1Click:Connect(function()
				blip("off")
				local idx = i
				local removed = table.remove(RT.presets, idx)
				renderPresets()
				toast("Удалён «" .. removed.name .. "»", "danger", "ВЕРНУТЬ", function()
					table.insert(RT.presets, idx, removed)
					renderPresets()
				end)
			end)
		end
	end

	saveBtn.MouseButton1Click:Connect(function()
		blip("on")
		local nm = nameBox.Text
		if nm == "" then nm = "ПРЕСЕТ " .. tostring(#RT.presets + 1) end
		table.insert(RT.presets, {
			name = string.upper(nm), ws = S.WalkSpeed, jp = S.JumpPower,
			vel = S.VelMode, fly = S.Fly, noclip = S.Noclip,
			vfly = S.VFly, vs = S.VFlySpeed,
		})
		nameBox.Text = ""
		renderPresets()
		saveConfig(true)
		toast("Пресет сохранён", "neon")
	end)
	renderPresets()
end

----------------------------------------------------------------
-- MINI PANEL
----------------------------------------------------------------
local function clampMini()
	if not UI.mini then return end
	local vp = viewport()
	local w, h = UI.mini.AbsoluteSize.X, UI.mini.AbsoluteSize.Y
	S.MiniX = math.clamp(S.MiniX, 4, math.max(4, vp.X - w - 4))
	S.MiniY = math.clamp(S.MiniY, 4, math.max(4, vp.Y - h - 4))
	UI.mini.Position = UDim2.fromOffset(S.MiniX, S.MiniY)
end

do
	local mini = new("Frame", {
		Name = "MiniPanel", Position = UDim2.fromOffset(S.MiniX, S.MiniY),
		Size = UDim2.fromOffset(S.MiniW, 200),
		BackgroundColor3 = T.panel, BackgroundTransparency = S.MiniAlpha,
		BorderSizePixel = 0, ClipsDescendants = false, ZIndex = 5,
	}, screen)
	UI.mini = mini
	paint(mini, "BackgroundColor3", "panel")
	corner(mini, 10)
	grad(mini, "panel", "bg", 90)
	UI.miniStroke = stroke(mini, 1.5, "neon", 0.22)
	local glow = stroke(mini, 6, "neon", 0.86)
	table.insert(REG.glows, {s = glow, base = 0.86})
	UI.miniScale = new("UIScale", {Scale = 1}, mini)

	local head = new("Frame", {
		Position = UDim2.fromOffset(0, 0), Size = UDim2.new(1, 0, 0, 30),
		BackgroundColor3 = T.bg, BackgroundTransparency = 0.15,
		BorderSizePixel = 0, Active = true, ZIndex = 2,
	}, mini)
	UI.miniHead = head
	paint(head, "BackgroundColor3", "bg")
	corner(head, 10)
	paint(new("Frame", {
		Position = UDim2.new(0, 0, 1, -10), Size = UDim2.new(1, 0, 0, 10),
		BackgroundColor3 = T.bg, BackgroundTransparency = 0.15, BorderSizePixel = 0, ZIndex = 1,
	}, head), "BackgroundColor3", "bg")
	grad(new("Frame", {
		Position = UDim2.new(0, 0, 1, -1), Size = UDim2.new(1, 0, 0, 1),
		BackgroundColor3 = T.neon, BorderSizePixel = 0, ZIndex = 2,
	}, head), "neon", "neon2", 0)

	local dot = new("Frame", {
		Position = UDim2.fromOffset(9, 12), Size = UDim2.fromOffset(6, 6),
		BackgroundColor3 = T.neon, BorderSizePixel = 0, ZIndex = 3,
	}, head)
	paint(dot, "BackgroundColor3", "neon")
	corner(dot, 3)
	UI.miniDotStroke = stroke(dot, 2, "neon", 0.6)
	UI.miniTitle = paint(new("TextLabel", {
		Position = UDim2.fromOffset(22, 0), Size = UDim2.new(1, -118, 1, 0),
		BackgroundTransparency = 1, Text = "// MINI", Font = Enum.Font.Code, TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3,
	}, head), "TextColor3", "text")

	local function miniHeadButton(txt, xoff, role)
		local b = new("TextButton", {
			AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, xoff, 0.5, 0),
			Size = UDim2.fromOffset(20, 20), BackgroundColor3 = T.surface, Text = txt,
			Font = Enum.Font.Code, TextSize = 12, AutoButtonColor = false,
			BorderSizePixel = 0, ZIndex = 4,
		}, head)
		paint(b, "BackgroundColor3", "surface")
		paint(b, "TextColor3", role)
		corner(b, 5)
		local st = stroke(b, 1, role, 0.45)
		b.MouseEnter:Connect(function() st.Transparency = 0.08 end)
		b.MouseLeave:Connect(function() st.Transparency = 0.45 end)
		return b
	end

	local hideBtn = miniHeadButton("X", -5, "danger")
	local lockBtn = miniHeadButton("U", -28, "muted")
	local foldBtn = miniHeadButton("-", -51, "neon")
	local editBtn = miniHeadButton("E", -74, "info")
	UI.miniLockBtn, UI.miniFoldBtn = lockBtn, foldBtn

	local body = scrollStyle(new("ScrollingFrame", {
		Position = UDim2.fromOffset(6, 30), Size = UDim2.new(1, -12, 0, 200),
		BackgroundTransparency = 1, CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.None, ZIndex = 2,
	}, mini), 4)
	UI.miniBody = body
	UI.miniList = new("UIListLayout", {
		Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder,
	}, body)
	new("UIPadding", {
		PaddingTop = UDim.new(0, 7), PaddingBottom = UDim.new(0, 8),
		PaddingRight = UDim.new(0, 6), PaddingLeft = UDim.new(0, 2),
	}, body)

	local foot = new("Frame", {
		Position = UDim2.new(0, 0, 1, -20), Size = UDim2.new(1, 0, 0, 20),
		BackgroundColor3 = T.bg, BackgroundTransparency = 0.2,
		BorderSizePixel = 0, ZIndex = 2,
	}, mini)
	UI.miniFoot = foot
	paint(foot, "BackgroundColor3", "bg")
	paint(new("Frame", {
		Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = T.line,
		BorderSizePixel = 0, ZIndex = 1,
	}, foot), "BackgroundColor3", "line")
	UI.miniMode = paint(new("TextLabel", {
		Position = UDim2.fromOffset(8, 0), Size = UDim2.new(0.62, -8, 1, 0),
		BackgroundTransparency = 1, Text = "MODE OFF", Font = Enum.Font.Code, TextSize = 9,
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2,
	}, foot), "TextColor3", "muted")
	UI.miniSpeed = paint(new("TextLabel", {
		Position = UDim2.new(0.62, 0, 0, 0), Size = UDim2.new(0.38, -8, 1, 0),
		BackgroundTransparency = 1, Text = "0.0 st/s", Font = Enum.Font.Code, TextSize = 9,
		TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 2,
	}, foot), "TextColor3", "neon")

	layoutMini = function()
		if not UI.mini then return end
		local vp = viewport()
		local fit = math.clamp(math.min(vp.X / 1000, vp.Y / 780), 0.55, 1)
		local sc = math.clamp(S.MiniScale * fit, 0.45, 1.6)
		UI.miniScale.Scale = sc
		UI.mini.BackgroundTransparency = S.MiniAlpha

		local content = UI.miniList.AbsoluteContentSize.Y + 15
		if content < 40 then content = 40 end
		local maxBody = math.clamp(vp.Y / sc - 150, 110, 560)
		local bodyH = math.min(content, maxBody)
		if S.MiniFold then bodyH = 0 end

		UI.miniBody.Visible = not S.MiniFold
		UI.miniFoot.Visible = not S.MiniFold
		UI.miniBody.Size = UDim2.new(1, -12, 0, bodyH)
		UI.miniBody.CanvasSize = UDim2.fromOffset(0, content)
		UI.mini.Size = UDim2.fromOffset(S.MiniW, 30 + bodyH + (S.MiniFold and 0 or 20))
		UI.miniFoldBtn.Text = S.MiniFold and "+" or "-"
		UI.miniLockBtn.Text = S.MiniLock and "L" or "U"
		UI.miniLockBtn.TextColor3 = S.MiniLock and T.warn or T.muted
		UI.miniTitle.Text = "// MINI · " .. (S.MiniMode == "auto" and "AUTO" or "MAN")
		clampMini()
	end

	rebuildMini = function()
		local body = UI.miniBody
		if not body then return end
		local keepY = body.CanvasPosition.Y
		for _, c in ipairs(body:GetChildren()) do
			if c:IsA("GuiObject") then c:Destroy() end
		end
		RT.orders[body] = 0

		local sel = miniSelection()
		RT.miniSel = sel
		RT.miniSet = {}
		for _, id in ipairs(sel) do RT.miniSet[id] = true end
		RT.miniSig = table.concat(sel, ",")
		RT.miniDirty = false
		RT.miniBuildAt = os.clock()

		if #sel == 0 then
			local lbl = paint(new("TextLabel", {
				Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1,
				Text = "панель пуста — выбери функции", Font = Enum.Font.Gotham,
				TextSize = 11, TextWrapped = true, LayoutOrder = 1, ZIndex = 2,
			}, body), "TextColor3", "muted")
			uiButton(body, "НАСТРОИТЬ СОСТАВ", "neon", function()
				setOpen(true)
				setTab("mini")
			end, true)
		else
			for _, id in ipairs(sel) do
				uiAct(body, id, true)
			end
		end

		local content = 15
		for _, c in ipairs(body:GetChildren()) do
			if c:IsA("GuiObject") then content = content + c.Size.Y.Offset + 5 end
		end
		body.CanvasSize = UDim2.fromOffset(0, content)
		layoutMini()
		local maxY = math.max(0, content - body.AbsoluteSize.Y)
		body.CanvasPosition = Vector2.new(0, math.clamp(keepY, 0, maxY))
		if refresh then refresh() end
	end

	setMiniOpen = function(v)
		S.MiniShow = v and true or false
		UI.mini.Visible = S.MiniShow
		if S.MiniShow then
			layoutMini()
			local target = UI.miniScale.Scale
			UI.miniScale.Scale = target * 0.94
			tw(UI.miniScale, 0.24, {Scale = target}, Enum.EasingStyle.Back)
			blip("tab")
		else
			blip("off")
		end
		if syncHeader then syncHeader() end
		if refresh then refresh() end
	end

	foldBtn.MouseButton1Click:Connect(function()
		S.MiniFold = not S.MiniFold
		layoutMini()
		blip("click")
		refresh()
	end)
	lockBtn.MouseButton1Click:Connect(function()
		S.MiniLock = not S.MiniLock
		layoutMini()
		blip("click")
		toast(S.MiniLock and "Мини-панель закреплена" or "Мини-панель можно двигать", S.MiniLock and "warn" or "neon")
		refresh()
	end)
	hideBtn.MouseButton1Click:Connect(function() setMiniOpen(false) end)
	editBtn.MouseButton1Click:Connect(function()
		setOpen(true)
		setTab("mini")
		toast("Редактор состава мини-панели", "info")
	end)

	do
		local dragging, startPos, startXY = false, nil, nil
		head.InputBegan:Connect(function(i)
			if S.MiniLock then return end
			if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				startPos = i.Position
				startXY = {x = S.MiniX, y = S.MiniY}
				UI.miniStroke.Transparency = 0.05
			end
		end)
		bind(UIS.InputEnded, function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
				if dragging then UI.miniStroke.Transparency = 0.22 end
				dragging = false
			end
		end)
		bind(UIS.InputChanged, function(i)
			if not dragging then return end
			if i.UserInputType ~= Enum.UserInputType.MouseMovement and i.UserInputType ~= Enum.UserInputType.Touch then return end
			local sc = math.max(UI.miniScale.Scale, 0.2)
			local d = i.Position - startPos
			S.MiniX = startXY.x + d.X / sc
			S.MiniY = startXY.y + d.Y / sc
			clampMini()
		end)
	end

	bind(UI.miniList:GetPropertyChangedSignal("AbsoluteContentSize"), function()
		layoutMini()
	end)
end

----------------------------------------------------------------
-- TABS
----------------------------------------------------------------
do
	local TABS = {
		{"move", "01", "ХОДЬБА"},
		{"fly", "02", "VELOCITY"},
		{"vfly", "03", "VFLY"},
		{"gui", "04", "GUI"},
		{"cam", "05", "КАМЕРА"},
		{"mini", "06", "МИНИ"},
		{"ui", "07", "ИНТЕРФЕЙС"},
		{"cfg", "08", "КОНФИГ"},
		{"pre", "09", "ПРЕСЕТЫ"},
	}
	UI.tabs = {}

	local function paintTabs()
		for _, t in ipairs(UI.tabs) do
			local on = (t.id == RT.activeTab) and not RT.searching
			t.b.BackgroundTransparency = on and 0 or 1
			t.b.BackgroundColor3 = on and T.deep or T.surface
			t.st.Color = on and T.neon or T.line
			t.st.Transparency = on and 0.2 or 0.85
			t.badge.TextColor3 = on and T.neon or T.muted
			t.lbl.TextColor3 = on and T.text or T.muted
		end
	end
	UI.paintTabs = paintTabs

	setTab = function(id, silent)
		RT.activeTab = id
		for k, p in pairs(PAGES) do p.Visible = (k == id) and not RT.searching end
		if PAGES.find then PAGES.find.Visible = RT.searching end
		paintTabs()
		if not RT.searching then
			for i, t in ipairs(UI.tabs) do
				if t.id == id then
					tw(UI.indicator, 0.25, {Position = UDim2.fromOffset(2, 8 + (i - 1) * 40 + 6)}, Enum.EasingStyle.Back)
				end
			end
			local p = PAGES[id]
			if p then
				p.Position = UDim2.fromOffset(16, 0)
				tw(p, 0.24, {Position = UDim2.fromOffset(0, 0)})
			end
			if not silent then blip("tab") end
		end
	end

	for i, t in ipairs(TABS) do
		local b = new("TextButton", {
			Position = UDim2.fromOffset(8, 8 + (i - 1) * 40),
			Size = UDim2.new(1, -16, 0, 36), BackgroundColor3 = T.surface,
			BackgroundTransparency = 1, Text = "", AutoButtonColor = false,
			BorderSizePixel = 0, ZIndex = 2,
		}, UI.rail)
		paint(b, "BackgroundColor3", "surface")
		corner(b, 8)
		local st = stroke(b, 1, "line", 0.85)
		local badge = paint(new("TextLabel", {
			Position = UDim2.fromOffset(10, 0), Size = UDim2.fromOffset(24, 36),
			BackgroundTransparency = 1, Text = t[2], Font = Enum.Font.Code, TextSize = 11, ZIndex = 2,
		}, b), "TextColor3", "muted")
		local lbl = paint(new("TextLabel", {
			Position = UDim2.fromOffset(38, 0), Size = UDim2.new(1, -44, 1, 0),
			BackgroundTransparency = 1, Text = t[3], Font = Enum.Font.GothamBold, TextSize = 12,
			TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2,
		}, b), "TextColor3", "muted")
		local entry = {id = t[1], b = b, st = st, badge = badge, lbl = lbl}
		table.insert(UI.tabs, entry)
		b.MouseEnter:Connect(function()
			if RT.activeTab ~= entry.id or RT.searching then
				tw(b, 0.12, {BackgroundTransparency = 0.55})
				st.Transparency = 0.5
			end
		end)
		b.MouseLeave:Connect(function()
			if RT.activeTab ~= entry.id or RT.searching then
				tw(b, 0.15, {BackgroundTransparency = 1})
				st.Transparency = 0.85
			end
		end)
		b.MouseButton1Click:Connect(function()
			if RT.searching then UI.searchBox.Text = "" end
			setTab(entry.id)
		end)
	end

	local ub = new("TextButton", {
		Position = UDim2.new(0, 8, 1, -40), Size = UDim2.new(1, -16, 0, 30),
		BackgroundColor3 = T.surface, Text = "ВЫГРУЗИТЬ", Font = Enum.Font.GothamBold,
		TextSize = 11, AutoButtonColor = false, BorderSizePixel = 0, ZIndex = 2,
	}, UI.rail)
	UI.unloadBtn = ub
	paint(ub, "BackgroundColor3", "surface")
	paint(ub, "TextColor3", "danger")
	corner(ub, 8)
	stroke(ub, 1, "danger", 0.45)
end

PAGES.find = scrollStyle(new("ScrollingFrame", {
	Name = "find", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
	CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
	Visible = false, ZIndex = 1,
}, UI.holder), 4)
new("UIListLayout", {Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder}, PAGES.find)
new("UIPadding", {PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 12), PaddingRight = UDim.new(0, 8)}, PAGES.find)

local function applySearch(q)
	q = lower(q)
	RT.searching = (q ~= "")
	for i = #RT.registry, 1, -1 do
		local e = RT.registry[i]
		if not e.row or not e.row.Parent then
			table.remove(RT.registry, i)
		else
			e.row.Parent = e.home
			e.row.LayoutOrder = e.order
		end
	end
	for _, c in ipairs(PAGES.find:GetChildren()) do
		if c:IsA("TextLabel") then c:Destroy() end
	end
	if RT.searching then
		local found = 0
		for _, e in ipairs(RT.registry) do
			if e.row and string.find(e.key, q, 1, true) then
				e.row.Parent = PAGES.find
				e.row.LayoutOrder = e.order
				found = found + 1
			end
		end
		if found == 0 then
			paint(new("TextLabel", {
				Size = UDim2.new(1, -6, 0, 40), BackgroundTransparency = 1,
				Text = "ничего не найдено", Font = Enum.Font.Gotham, TextSize = 12,
				LayoutOrder = 0, ZIndex = 2,
			}, PAGES.find), "TextColor3", "muted")
		end
		UI.searchStroke.Color = T.neon
		UI.searchStroke.Transparency = 0.15
	else
		UI.searchStroke.Color = T.line
		UI.searchStroke.Transparency = 0.25
	end
	for k, p in pairs(PAGES) do p.Visible = (k == RT.activeTab) and not RT.searching end
	PAGES.find.Visible = RT.searching
	UI.paintTabs()
end
bind(UI.searchBox:GetPropertyChangedSignal("Text"), function()
	applySearch(UI.searchBox.Text)
end)

refresh = function()
	if RT.refreshing then return end
	RT.refreshing = true
	for i = #RT.syncs, 1, -1 do
		local e = RT.syncs[i]
		if e.row and not e.row.Parent then
			table.remove(RT.syncs, i)
		else
			pcall(e.fn)
		end
	end
	for i = #RT.readouts, 1, -1 do
		if not RT.readouts[i].lbl.Parent then table.remove(RT.readouts, i) end
	end
	if UI.paintTabs then UI.paintTabs() end
	if syncHeader then pcall(syncHeader) end
	RT.refreshing = false
end

----------------------------------------------------------------
-- SCALE / DRAG / ORB
----------------------------------------------------------------
do
	local orb = new("TextButton", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.92, 0),
		Size = UDim2.fromOffset(54, 54), BackgroundColor3 = T.panel, Text = "//",
		Font = Enum.Font.Code, TextSize = 20, AutoButtonColor = false,
		BorderSizePixel = 0, Visible = false, ZIndex = 6,
	}, screen)
	UI.orb = orb
	paint(orb, "BackgroundColor3", "panel")
	paint(orb, "TextColor3", "neon")
	corner(orb, 27)
	stroke(orb, 2, "neon", 0.15)
	orb.MouseButton1Click:Connect(function() setOpen(true) end)
end

fitScale = function()
	local vp = viewport()
	local s = math.clamp(math.min(vp.X / (W + 50), vp.Y / (H + 50)), 0.42, 1.3) * S.Scale
	UI.winScale.Scale = s
	if layoutMini then layoutMini() end
	return s
end

setOpen = function(v)
	RT.opened = v
	UI.win.Visible = v
	UI.orb.Visible = not v
	if v then
		local target = fitScale()
		UI.winScale.Scale = target * 0.94
		tw(UI.winScale, 0.28, {Scale = target}, Enum.EasingStyle.Back)
		blip("tab")
	else
		blip("off")
	end
end

do
	local dragging, startPos, startOff = false, nil, nil
	UI.head.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			startPos = i.Position
			startOff = {x = RT.winOff.x, y = RT.winOff.y}
		end
	end)
	bind(UIS.InputEnded, function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
	bind(UIS.InputChanged, function(i)
		if not dragging then return end
		if i.UserInputType ~= Enum.UserInputType.MouseMovement and i.UserInputType ~= Enum.UserInputType.Touch then return end
		local vp = viewport()
		local sc = math.max(UI.winScale.Scale, 0.2)
		local mx = math.max(0, (vp.X / 2 - UI.win.AbsoluteSize.X / 2 - 6) / sc)
		local my = math.max(0, (vp.Y / 2 - UI.win.AbsoluteSize.Y / 2 - 6) / sc)
		local d = i.Position - startPos
		RT.winOff.x = math.clamp(startOff.x + d.X / sc, -mx, mx)
		RT.winOff.y = math.clamp(startOff.y + d.Y / sc, -my, my)
		UI.win.Position = UDim2.new(0.5, RT.winOff.x, 0.5, RT.winOff.y)
	end)
end

syncHeader = function()
	if S.Sound then
		UI.btnSound.Text = "SND ON"
		UI.btnSound.TextColor3 = T.neon
	else
		UI.btnSound.Text = "SND OFF"
		UI.btnSound.TextColor3 = T.muted
	end
	UI.btnMini.TextColor3 = S.MiniShow and T.neon or T.muted
end

UI.btnSound.MouseButton1Click:Connect(function()
	S.Sound = not S.Sound
	syncHeader()
	refresh()
	if S.Sound then blip("on") end
end)
UI.btnCenter.MouseButton1Click:Connect(function()
	RT.winOff.x, RT.winOff.y = 0, 0
	tw(UI.win, 0.32, {Position = UDim2.fromScale(0.5, 0.5)}, Enum.EasingStyle.Back)
	blip("click")
end)
UI.btnMini.MouseButton1Click:Connect(function() setMiniOpen(not S.MiniShow) end)
UI.btnMin.MouseButton1Click:Connect(function() setOpen(false) end)

----------------------------------------------------------------
-- APPLY ALL
----------------------------------------------------------------
applyAll = function()
	applyTheme()
	syncSounds()
	syncCore()
	UI.scan.Visible = S.Scan
	UI.grid.Visible = S.Grid
	UI.win.BackgroundTransparency = S.Alpha
	setMode(S.VelMode)
	configure()
	if CH.lv and not S.Fly then CH.lv.Enabled = false end
	setNoclip(S.Noclip)
	if not S.VFly then
		destroyVehMovers()
		restoreVehCollide()
	end
	if S.LockGravity then pcall(function() workspace.Gravity = S.Gravity end) end
	pcall(function() workspace.CurrentCamera.FieldOfView = S.FOV end)
	pcall(function()
		plr.CameraMode = S.FirstPerson and Enum.CameraMode.LockFirstPerson or Enum.CameraMode.Classic
		plr.CameraMaxZoomDistance = S.ZoomMax
	end)
	apply()
	fitScale()
	UI.mini.Visible = S.MiniShow
	rebuildMini()
	if UI.rebuildEditor then UI.rebuildEditor() end
	renderPresets()
	refresh()
	syncHeader()
end

----------------------------------------------------------------
-- UNLOAD
----------------------------------------------------------------
unload = function()
	if S.AutoSave then pcall(saveConfig, true) end
	for _, c in ipairs(RT.conns) do pcall(function() c:Disconnect() end) end
	RT.conns = {}
	pcall(function() if CH.lv then CH.lv:Destroy() end end)
	pcall(function() if CH.att then CH.att:Destroy() end end)
	destroyVehMovers()
	restoreVehCollide()
	pcall(function()
		if CH.hum then
			CH.hum.WalkSpeed = 16
			CH.hum.UseJumpPower = true
			CH.hum.JumpPower = 50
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

do
	local armed = false
	UI.btnClose.MouseButton1Click:Connect(function()
		if not armed then
			armed = true
			toast("Выгрузить полностью? Нажми X ещё раз", "danger")
			task.delay(3, function() armed = false end)
		else
			unload()
		end
	end)
	local armed2 = false
	UI.unloadBtn.MouseButton1Click:Connect(function()
		blip("off")
		if not armed2 then
			armed2 = true
			UI.unloadBtn.Text = "ТОЧНО?"
			task.delay(3, function()
				armed2 = false
				if UI.unloadBtn.Parent then UI.unloadBtn.Text = "ВЫГРУЗИТЬ" end
			end)
		else
			unload()
		end
	end)
end

----------------------------------------------------------------
-- HOTKEYS
----------------------------------------------------------------
bind(UIS.InputBegan, function(input, gpe)
	if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
	if RT.capturing then
		if input.KeyCode ~= Enum.KeyCode.Unknown then
			if input.KeyCode ~= Enum.KeyCode.Escape then
				S[RT.capturing] = input.KeyCode
				toast("Назначено: " .. input.KeyCode.Name, "neon")
			end
			RT.capturing = nil
			refresh()
			blip("on")
		end
		return
	end
	if UIS:GetFocusedTextBox() then return end
	local k = input.KeyCode
	if k == S.KeyToggle then
		setOpen(not RT.opened)
		return
	end
	if gpe then return end
	if k == S.KeyMini then
		setMiniOpen(not S.MiniShow)
	elseif k == S.KeyVel then
		bump("velmode")
		setMode(S.VelMode == "off" and MV.lastMode or "off")
		toast("Движение: " .. string.upper(S.VelMode), "neon")
	elseif k == S.KeyFly then
		bump("fly")
		ACT.fly.set(not S.Fly)
		refresh()
		toast("Полёт: " .. (S.Fly and "ON" or "OFF"), "neon")
	elseif k == S.KeyVFly then
		bump("vfly")
		setVFly(not S.VFly)
		if S.VFly and not isSeated() then
			toast("VFLY включён — сядь в машину", "warn")
		else
			toast("VFLY: " .. (S.VFly and "ON" or "OFF"), "neon")
		end
	elseif k == S.KeyBlink then
		bump("blink")
		blink()
	elseif k == S.KeyUnfreeze then
		bump("unfreeze")
		unfreeze()
		clearForeign()
		toast("Персонаж разморожен", "warn")
	end
end)

bind(UIS.JumpRequest, function()
	if S.InfJump and CH.hum then
		pcall(function() CH.hum:ChangeState(Enum.HumanoidStateType.Jumping) end)
	end
end)

----------------------------------------------------------------
-- EVENTS
----------------------------------------------------------------
do
	local pg = plr:FindFirstChildOfClass("PlayerGui")
	if pg then
		bind(pg.ChildAdded, function(g)
			if S.AutoHideNew and not isMine(g) and g:IsA("ScreenGui") then
				task.wait(0.05)
				pcall(function() g.Enabled = false end)
			end
		end)
	end
end

bind(plr.CharacterAdded, function(c)
	destroyVehMovers()
	restoreVehCollide()
	VH.root = nil
	bindChar(c)
	task.wait(0.15)
	apply()
	if S.Noclip then setNoclip(true) end
	fixCamera()
	refresh()
	toast("Респавн — значения восстановлены", "info")
end)

local function hookCamera()
	local cam = workspace.CurrentCamera
	if not cam then return end
	bind(cam:GetPropertyChangedSignal("ViewportSize"), function() fitScale() end)
end
bind(workspace:GetPropertyChangedSignal("CurrentCamera"), function()
	fitScale()
	fixCamera()
	hookCamera()
end)
hookCamera()

----------------------------------------------------------------
-- LOOPS
----------------------------------------------------------------
bind(RunService.Stepped, guard(function(_, dt)
	local d = math.min(dt, 0.1)
	movementStep(d)
	vflyStep(d)
end))

bind(RunService.Heartbeat, guard(function(dt)
	dt = dt or 0.016
	if S.Loop then apply() end

	local seated = isSeated()
	local root = CH.root
	if root and root.Parent then
		if STAT.lastPos then
			local d = root.Position - STAT.lastPos
			local sp = Vector2.new(d.X, d.Z).Magnitude / math.max(dt, 0.001)
			STAT.real = STAT.real + (sp - STAT.real) * 0.25
		end
		STAT.lastPos = root.Position
		if CH.hum and CH.hum.FloorMaterial ~= Enum.Material.Air and root.Position.Y > -50 then
			STAT.safe = root.Position
		end
		STAT.voidCd = math.max(0, STAT.voidCd - dt)
		if S.AntiVoid and not seated and root.Position.Y < -200 and STAT.safe and STAT.voidCd == 0 then
			STAT.voidCd = 3
			pcall(function() CH.char:PivotTo(CFrame.new(STAT.safe + Vector3.new(0, 6, 0))) end)
			toast("Анти-войд: вернул на безопасную точку", "warn")
		end
	else
		STAT.lastPos, STAT.real = nil, 0
	end

	STAT.slowAcc = STAT.slowAcc + dt
	if STAT.slowAcc >= 0.15 then
		STAT.slowAcc = 0
		if S.HideGui then hideGuis() end
		if S.Noclip then setNoclip(true) end
		if S.BreakJoints and (S.VelMode ~= "off" or S.Fly) and not seated then clearForeign() end
		if S.KeepCam then fixCamera() end
		if S.VFlyAuto then
			if seated and not S.VFly then setVFly(true)
			elseif not seated and S.VFly then setVFly(false) end
		end
		pcall(function() workspace.CurrentCamera.FieldOfView = S.FOV end)
	end

	STAT.autoAcc = STAT.autoAcc + dt
	if STAT.autoAcc >= 2 then
		STAT.autoAcc = 0
		if S.MiniMode == "auto" and RT.miniDirty and not RT.dragging and S.MiniShow then
			local sel = miniSelection()
			if table.concat(sel, ",") ~= RT.miniSig then
				rebuildMini()
				if UI.rebuildEditor then UI.rebuildEditor() end
			else
				RT.miniDirty = false
			end
		end
	end

	STAT.cfgAcc = STAT.cfgAcc + dt
	if STAT.cfgAcc >= 2 then
		STAT.cfgAcc = 0
		local fp = fingerprint()
		RT.dirty = (RT.saved == nil) or (fp ~= RT.saved)
		if RT.dirty and S.AutoSave then saveConfig(true) end
	end
end))

bind(RunService.RenderStepped, guard(function(dt)
	STAT.t = STAT.t + dt
	STAT.frames = STAT.frames + 1
	STAT.fpsAcc = STAT.fpsAcc + dt
	if STAT.fpsAcc >= 0.5 then
		STAT.fps = math.floor(STAT.frames / STAT.fpsAcc + 0.5)
		STAT.frames, STAT.fpsAcc = 0, 0
	end

	if UI.win.Visible then
		if S.Scan then
			UI.sweep.Position = UDim2.fromOffset(0, ((STAT.t * 70) % (H + 140)) - 140)
		end
		UI.logoStroke.Transparency = 0.22 + math.sin(STAT.t * 3) * 0.18
		UI.dotStroke.Transparency = 0.5 + math.sin(STAT.t * 4) * 0.3
		UI.winStroke.Transparency = 0.26 + math.sin(STAT.t * 1.6) * 0.08
	end
	if UI.mini.Visible then
		UI.miniDotStroke.Transparency = 0.5 + math.sin(STAT.t * 4) * 0.3
	end

	STAT.statAcc = STAT.statAcc + dt
	if STAT.statAcc >= 0.2 then
		STAT.statAcc = 0
		local active = (S.VelMode ~= "off") or S.Fly or S.VFly
		UI.fState.Text = active and "АКТИВЕН" or "ГОТОВ"
		UI.fState.TextColor3 = active and T.neon or T.muted
		local mt = "MODE " .. string.upper(S.VelMode)
		if S.Fly then mt = mt .. " +FLY" end
		if S.VFly then mt = mt .. " +VFLY" end
		UI.fMode.Text = mt
		UI.fReal.Text = string.format("REAL %.1f st/s", STAT.real)
		UI.fFps.Text = "FPS " .. tostring(STAT.fps)
		local ok, ping = pcall(function() return math.floor(plr:GetNetworkPing() * 1000) end)
		UI.fPing.Text = ok and ("PING " .. ping .. "ms") or "PING -"
		UI.fHint.Text = S.KeyToggle.Name
		UI.miniMode.Text = (S.MiniMode == "auto" and "AUTO" or "MAN") .. " · " .. #RT.miniSel .. " · " .. string.upper(S.VelMode)
		UI.miniSpeed.Text = string.format("%.1f st/s", STAT.real)
		for _, r in ipairs(RT.readouts) do
			if r.lbl and r.lbl.Parent then
				local ok2, v = pcall(r.fn)
				if ok2 then r.lbl.Text = tostring(v) end
			end
		end
	end
end))

----------------------------------------------------------------
-- BOOT
----------------------------------------------------------------
local hadSave = false
if S.AutoLoad then hadSave = loadConfig(true) end
applyAll()
fixCamera()
setTab("move", true)
do
	local target = fitScale()
	UI.winScale.Scale = target * 0.9
	tw(UI.winScale, 0.45, {Scale = target}, Enum.EasingStyle.Back)
end
refresh()
task.defer(function()
	rebuildMini()
	layoutMini()
end)
if not hadSave then
	RT.saved = fingerprint()
	if S.AutoSave then saveConfig(true) end
end

task.delay(0.35, function()
	blip("tab")
	toast("v8 READY · " .. S.KeyMini.Name .. " — мини · вкладка 06 МИНИ — состав", "neon")
end)

ENV[ID] = {
	gui = screen, mini = UI.mini, conns = RT.conns, settings = S, uses = RT.uses,
	unload = unload, save = saveConfig, load = loadConfig,
	rebuildMini = rebuildMini,
	toggleMini = function() setMiniOpen(not S.MiniShow) end,
}

print("[NEON v8] RShift окно · M мини · V velocity · F полёт · B VFLY · G блинк · H разморозка · вкладка 06 МИНИ = редактор состава")
