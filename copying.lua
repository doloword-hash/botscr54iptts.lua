--==================================================================--
--  M I M I C   //   S H I E L D   C O N S O L E
--  Один скрипт. Workspace -> Script -> RunContext = Client
--  Клонирование • Погоня • Щит (авто при уроне + ручной) • 12 ползунков
--==================================================================--

if type(_G.__MIMIC_CLEANUP) == "function" then pcall(_G.__MIMIC_CLEANUP) end

local Players            = game:GetService("Players")
local RunService         = game:GetService("RunService")
local UserInputService   = game:GetService("UserInputService")
local PathfindingService = game:GetService("PathfindingService")
local TweenService       = game:GetService("TweenService")

local LP = Players.LocalPlayer
if not LP then
	warn("[MIMIC] Выдели скрипт в Workspace и поставь RunContext = Client")
	return
end

local ONLY_FOR = {} -- {} = всем, {"ТвойНик"} = только тебе

if #ONLY_FOR > 0 then
	local ok = false
	for _, v in ipairs(ONLY_FOR) do
		if type(v) == "number" and v == LP.UserId then ok = true end
		if type(v) == "string" and (v:lower() == LP.Name:lower() or v:lower() == LP.DisplayName:lower()) then ok = true end
	end
	if not ok then return end
end

--============================ ПАЛИТРА ============================--
local P = {
	void    = Color3.fromRGB(8, 10, 20),
	deep    = Color3.fromRGB(13, 17, 32),
	panel   = Color3.fromRGB(18, 23, 41),
	surface = Color3.fromRGB(26, 32, 54),
	line    = Color3.fromRGB(42, 51, 82),
	text    = Color3.fromRGB(234, 240, 255),
	dim     = Color3.fromRGB(140, 151, 190),
	white   = Color3.fromRGB(245, 250, 255),
	cyan    = Color3.fromRGB(56, 232, 255),
	violet  = Color3.fromRGB(124, 92, 255),
	magenta = Color3.fromRGB(255, 79, 216),
	amber   = Color3.fromRGB(255, 178, 61),
	green   = Color3.fromRGB(55, 227, 155),
	red     = Color3.fromRGB(255, 77, 106),
}
local HUE = {cyan=P.cyan, violet=P.violet, magenta=P.magenta, amber=P.amber, green=P.green, red=P.red}
local PAIR = {cyan=P.violet, violet=P.magenta, magenta=P.cyan, amber=P.red, green=P.cyan, red=P.amber}

--============================ ХЕЛПЕРЫ ============================--
local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	if parent then o.Parent = parent end
	return o
end
local function corner(r, p) return new("UICorner", {CornerRadius = UDim.new(0, r)}, p) end
local function circle(p) return new("UICorner", {CornerRadius = UDim.new(1, 0)}, p) end
local function stroke(c, t, tr, p) return new("UIStroke", {Color=c, Thickness=t, Transparency=tr or 0}, p) end
local function grad(a, b, rot, p) return new("UIGradient", {Color=ColorSequence.new(a, b), Rotation=rot or 0}, p) end
local function tw(o, t, props, style, dir)
	local i = TweenInfo.new(t, style or Enum.EasingStyle.Quart, dir or Enum.EasingDirection.Out)
	local tween = TweenService:Create(o, i, props); tween:Play(); return tween
end
local function isFinite(n) return type(n) == "number" and n == n and n ~= math.huge and n ~= -math.huge end
local function vecFinite(v) return isFinite(v.X) and isFinite(v.Y) and isFinite(v.Z) end
local function safeVel(v)
	if not vecFinite(v) then return Vector3.zero end
	local m = v.Magnitude
	if m > 1e5 then return v.Unit * 1e5 end
	return v
end
local function fmt(v, dec)
	local a = math.abs(v)
	if a >= 1e9 then return string.format("%.2fB", v/1e9) end
	if a >= 1e6 then return string.format("%.2fM", v/1e6) end
	if a >= 1e4 then return string.format("%.1fk", v/1e3) end
	return string.format("%." .. dec .. "f", v)
end
local function parseNum(txt)
	txt = tostring(txt):lower():gsub("%s", ""):gsub(",", ".")
	local mult, last = 1, txt:sub(-1)
	if last == "k" then mult, txt = 1e3, txt:sub(1, -2)
	elseif last == "m" then mult, txt = 1e6, txt:sub(1, -2)
	elseif last == "b" then mult, txt = 1e9, txt:sub(1, -2) end
	local n = tonumber(txt)
	if not isFinite(n) then return nil end
	return n * mult
end

--======================== НАСТРОЙКИ (ПОЛЗУНКИ) ====================--
local DEFS = {
	{key="Speed",      label="СКОРОСТЬ",                hint="ст/с • погоня и щит • впиши 1e9",  min=0,    max=100000, pow=4, hardMin=0,     hardMax=1e9, dec=1, def=24,   rand={16,300},  c="cyan"},
	{key="Smooth",     label="ТОЧНОСТЬ КОПИИ",          hint="больше = резче повторяет движуху", min=1,    max=500,    pow=2, hardMin=0.1,   hardMax=1e5, dec=0, def=35,   rand={12,140},  c="violet"},
	{key="CopyDist",   label="ДИСТАНЦИЯ КОПИРОВАНИЯ",   hint="насколько сзади цели ты стоишь",   min=0,    max=500,    pow=3, hardMin=0,     hardMax=1e7, dec=1, def=6,    rand={0,22},    c="green"},
	{key="SyncDist",   label="ДИСТАНЦИЯ ПРЕСЛЕДОВАНИЯ", hint="ближе этого - начинается копия",   min=0,    max=1000,   pow=3, hardMin=0,     hardMax=1e7, dec=1, def=12,   rand={6,70},    c="amber"},
	{key="Side",       label="СМЕЩЕНИЕ ВБОК",           hint="- влево / + вправо от цели",       min=-200, max=200,    pow=1, hardMin=-1e6,  hardMax=1e6, dec=1, def=0,    rand={-12,12},  c="magenta"},
	{key="Height",     label="ВЫСОТА КОПИИ",            hint="над / под целью при клонировании", min=-100, max=300,    pow=1, hardMin=-1e6,  hardMax=1e6, dec=1, def=0,    rand={-4,20},   c="cyan"},
	{key="OrbitR",     label="РАДИУС ЩИТА",             hint="на каком кругу крутиться",         min=0,    max=500,    pow=3, hardMin=0,     hardMax=1e7, dec=1, def=7,    rand={4,26},    c="cyan"},
	{key="OrbitSpeed", label="ОБОРОТЫ ЩИТА",            hint="оборотов в секунду",               min=0,    max=20,     pow=2, hardMin=0,     hardMax=1e4, dec=2, def=0.45, rand={0.2,3},   c="magenta"},
	{key="OrbitH",     label="ВЫСОТА ЩИТА",             hint="высота круга над целью",           min=-100, max=300,    pow=1, hardMin=-1e6,  hardMax=1e6, dec=1, def=1.6,  rand={-2,14},   c="violet"},
	{key="Linger",     label="ПАУЗА ПОСЛЕ УРОНА",       hint="секунд до возврата к копии",       min=0,    max=30,     pow=1, hardMin=0,     hardMax=3600,dec=1, def=3,    rand={1,8},     c="amber"},
	{key="DmgThr",     label="ПОРОГ УРОНА",             hint="минимальное падение HP = урон",    min=0,    max=50,     pow=2, hardMin=0,     hardMax=1e5, dec=2, def=0.1,  rand={0.1,3},   c="red"},
	{key="AnimSpeed",  label="СКОРОСТЬ АНИМАЦИЙ",       hint="множитель анимаций цели",          min=0,    max=5,      pow=1, hardMin=0,     hardMax=100, dec=2, def=1,    rand={0.6,2},   c="green"},
}
local TOGGLES = {
	{key="Animations",   label="АНИМАЦИИ ЦЕЛИ",        def=true, c="magenta"},
	{key="TargetSpeed",  label="СКОРОСТЬ ЦЕЛИ (КЛОН)", def=true, c="green"},
	{key="AutoShield",   label="ЩИТ ПРИ УРОНЕ",        def=true, c="cyan"},
	{key="LockControls", label="ЗАБРАТЬ УПРАВЛЕНИЕ",   def=true, c="violet"},
	{key="Neon",         label="НЕОН И ПОДСВЕТКА",     def=true, c="amber"},
}

local S, T = {}, {}
for _, d in ipairs(DEFS) do S[d.key] = d.def end
for _, d in ipairs(TOGGLES) do T[d.key] = d.def end

--============================ СОСТОЯНИЕ ==========================--
local cloneMode, shieldManual = "off", false
local targetName, targetPlayer = "", nil
local myChar, myHRP, myHum, myAnimator
local tChar, tHRP, tHum, tAnimator
local defaultSpeed = 16
local currentOffset = CFrame.new(0, 0, 6)
local syncing = false
local waypoints, wpIndex, computing = nil, 1, false
local lastPathTime, lastPathGoal = 0, nil
local stuckTimer, lastPos = 0, Vector3.zero
local animTracks, animCopyActive = {}, false
local controlsObj, controlsLocked = nil, false
local lastHealth, lastDamageTime, flashUntil = nil, 0, 0
local shieldWasActive, shieldEnterTime = false, 0
local orbitInit, orbitAngle, orbitRadius, orbitHeight = false, 0, 7, 1.6
local shieldTrail, shieldLight, highlight, highlightChar = nil, nil, nil, nil
local statusMsg = "Введи ник и выбери режим"
local lastAuto = false

local MIRROR = {
	[Enum.HumanoidStateType.Jumping] = true,
	[Enum.HumanoidStateType.Freefall] = true,
	[Enum.HumanoidStateType.Swimming] = true,
	[Enum.HumanoidStateType.Climbing] = true,
	[Enum.HumanoidStateType.Seated] = true,
	[Enum.HumanoidStateType.PlatformStanding] = true,
}

local function autoActive(now)
	return cloneMode ~= "off" and T.AutoShield and lastDamageTime > 0
		and (now - lastDamageTime) < S.Linger
end

--============================== GUI ==============================--
local conns = {}
local function bind(sig, fn) local c = sig:Connect(fn); conns[#conns+1] = c; return c end

local gui = new("ScreenGui", {
	Name = "MimicShieldConsole", ResetOnSpawn = false, IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 9999,
}, LP:WaitForChild("PlayerGui"))

local main = new("CanvasGroup", {
	Size = UDim2.new(0, 306, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
	Position = UDim2.new(0, 18, 0, 40), BackgroundColor3 = P.void,
	BorderSizePixel = 0, Active = true, GroupTransparency = 1,
}, gui)
corner(16, main)
local mainStroke = stroke(P.violet, 1.6, 0.25, main)
local uiScale = new("UIScale", {Scale = 1}, main)
new("UIPadding", {PaddingTop=UDim.new(0,9), PaddingBottom=UDim.new(0,10),
	PaddingLeft=UDim.new(0,10), PaddingRight=UDim.new(0,10)}, main)
new("UIListLayout", {Padding = UDim.new(0,6), SortOrder = Enum.SortOrder.LayoutOrder}, main)

-- шапка
local header = new("Frame", {Size=UDim2.new(1,0,0,34), BackgroundColor3=P.panel,
	BorderSizePixel=0, LayoutOrder=1, Active=true}, main)
corner(10, header)
local headerGrad = new("UIGradient", {Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(46,26,92)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(16,52,96)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(70,20,74)),
})}, header)
local titleLbl = new("TextLabel", {Size=UDim2.new(1,-96,1,0), Position=UDim2.new(0,11,0,0),
	BackgroundTransparency=1, Text="MIMIC // SHIELD", TextColor3=P.white, Font=Enum.Font.GothamBold,
	TextSize=14, TextXAlignment=Enum.TextXAlignment.Left}, header)
grad(P.cyan, P.magenta, 0, titleLbl)
new("TextLabel", {Size=UDim2.new(0,84,1,0), Position=UDim2.new(1,-92,0,0), BackgroundTransparency=1,
	Text="RShift окно", TextColor3=P.dim, Font=Enum.Font.Gotham, TextSize=9,
	TextXAlignment=Enum.TextXAlignment.Right}, header)
local liveDot = new("Frame", {Size=UDim2.new(0,7,0,7), Position=UDim2.new(0,0,0.5,-3),
	AnchorPoint=Vector2.new(0,0.5), BackgroundColor3=P.green, BorderSizePixel=0}, header)
liveDot.Position = UDim2.new(0, 152, 0.5, 0)
circle(liveDot)

-- ник
local nickRow = new("Frame", {Size=UDim2.new(1,0,0,34), BackgroundColor3=P.surface,
	BorderSizePixel=0, LayoutOrder=2}, main)
corner(9, nickRow); stroke(P.line, 1, 0.35, nickRow)
new("TextLabel", {Size=UDim2.new(0,30,1,0), Position=UDim2.new(0,9,0,0), BackgroundTransparency=1,
	Text="НИК", TextColor3=P.cyan, Font=Enum.Font.GothamBold, TextSize=9}, nickRow)
local box = new("TextBox", {Size=UDim2.new(1,-48,1,0), Position=UDim2.new(0,42,0,0),
	BackgroundTransparency=1, Text="", PlaceholderText="ник или часть ника...",
	TextColor3=P.text, PlaceholderColor3=P.dim, Font=Enum.Font.Gotham, TextSize=13,
	ClearTextOnFocus=false, TextXAlignment=Enum.TextXAlignment.Left}, nickRow)

-- кнопки режимов
local modeGrid = new("Frame", {Size=UDim2.new(1,0,0,82), BackgroundTransparency=1, LayoutOrder=3}, main)
new("UIGridLayout", {CellSize=UDim2.new(0.5,-3,0,38), CellPadding=UDim2.new(0,6,0,6),
	SortOrder=Enum.SortOrder.LayoutOrder}, modeGrid)

local function pulse(o)
	local s = o:FindFirstChildOfClass("UIScale") or new("UIScale", {Scale=1}, o)
	s.Scale = 0.93
	tw(s, 0.18, {Scale = 1}, Enum.EasingStyle.Back)
end

local function modeButton(text, hueKey, order)
	local col = HUE[hueKey]
	local b = new("TextButton", {BackgroundColor3=P.surface, BorderSizePixel=0, Text="",
		AutoButtonColor=false, LayoutOrder=order}, modeGrid)
	corner(9, b); local st = stroke(P.line, 1, 0.4, b)
	new("Frame", {Size=UDim2.new(0,3,1,-12), Position=UDim2.new(0,7,0,6), BackgroundColor3=col,
		BorderSizePixel=0}, b)
	local lbl = new("TextLabel", {Size=UDim2.new(1,-84,1,0), Position=UDim2.new(0,17,0,0),
		BackgroundTransparency=1, Text=text, TextColor3=P.text, Font=Enum.Font.GothamBold,
		TextSize=11, TextXAlignment=Enum.TextXAlignment.Left}, b)
	local chipBg = new("Frame", {Size=UDim2.new(0,54,0,17), Position=UDim2.new(1,-60,0.5,-8),
		BackgroundColor3=P.deep, BorderSizePixel=0}, b)
	corner(5, chipBg)
	local chip = new("TextLabel", {Size=UDim2.new(1,0,1,0), BackgroundTransparency=1, Text="ВЫКЛ",
		TextColor3=P.dim, Font=Enum.Font.GothamBold, TextSize=9}, chipBg)
	b.MouseEnter:Connect(function() tw(b, 0.14, {BackgroundColor3 = P.surface:Lerp(col, 0.18)}) end)
	b.MouseLeave:Connect(function() tw(b, 0.2, {BackgroundColor3 = P.surface}) end)
	return {btn=b, lbl=lbl, chip=chip, chipBg=chipBg, stroke=st, col=col}
end

local bMimic  = modeButton("ПОВТОРЯТЬ",    "green", 1)
local bChase  = modeButton("ПРЕСЛЕДОВАТЬ", "amber", 2)
local bShield = modeButton("ЩИТ",          "cyan",  3)
local bStop   = modeButton("СТОП",         "red",   4)
bStop.chip.Text = "СБРОС"

-- телеметрия + радар
local tele = new("Frame", {Size=UDim2.new(1,0,0,68), BackgroundColor3=P.deep,
	BorderSizePixel=0, LayoutOrder=4}, main)
corner(10, tele); stroke(P.line, 1, 0.45, tele)

local radar = new("Frame", {Size=UDim2.new(0,56,0,56), Position=UDim2.new(0,7,0,6),
	BackgroundColor3=Color3.fromRGB(10,14,28), BorderSizePixel=0, ClipsDescendants=true}, tele)
circle(radar); stroke(P.line, 1, 0.2, radar)
local sweep = new("Frame", {Size=UDim2.new(0,1,0,26), AnchorPoint=Vector2.new(0.5,1),
	Position=UDim2.new(0.5,0,0.5,0), BackgroundColor3=P.cyan, BackgroundTransparency=0.55,
	BorderSizePixel=0}, radar)
grad(P.cyan, P.void, 90, sweep)
local ring = new("Frame", {AnchorPoint=Vector2.new(0.5,0.5), Position=UDim2.new(0.5,0,0.5,0),
	Size=UDim2.new(0,20,0,20), BackgroundTransparency=1, BorderSizePixel=0}, radar)
circle(ring); local ringStroke = stroke(P.cyan, 1, 0.45, ring)
local centerDot = new("Frame", {Size=UDim2.new(0,6,0,6), AnchorPoint=Vector2.new(0.5,0.5),
	Position=UDim2.new(0.5,0,0.5,0), BackgroundColor3=P.magenta, BorderSizePixel=0}, radar)
circle(centerDot)
local myDot = new("Frame", {Size=UDim2.new(0,7,0,7), AnchorPoint=Vector2.new(0.5,0.5),
	Position=UDim2.new(0.5,0,0.5,0), BackgroundColor3=P.cyan, BorderSizePixel=0, ZIndex=3}, radar)
circle(myDot); stroke(P.white, 1, 0.5, myDot)

local tName = new("TextLabel", {Size=UDim2.new(1,-140,0,14), Position=UDim2.new(0,70,0,5),
	BackgroundTransparency=1, Text="ЦЕЛЬ: —", TextColor3=P.cyan, Font=Enum.Font.GothamBold,
	TextSize=11, TextXAlignment=Enum.TextXAlignment.Left, TextTruncate=Enum.TextTruncate.AtEnd}, tele)
local distLbl = new("TextLabel", {Size=UDim2.new(0,64,0,14), Position=UDim2.new(1,-70,0,5),
	BackgroundTransparency=1, Text="0.0 st", TextColor3=P.dim, Font=Enum.Font.GothamBold,
	TextSize=10, TextXAlignment=Enum.TextXAlignment.Right}, tele)

local function hpBar(y, label, col)
	new("TextLabel", {Size=UDim2.new(0,32,0,10), Position=UDim2.new(0,70,0,y), BackgroundTransparency=1,
		Text=label, TextColor3=P.dim, Font=Enum.Font.GothamBold, TextSize=8,
		TextXAlignment=Enum.TextXAlignment.Left}, tele)
	local track = new("Frame", {Size=UDim2.new(1,-152,0,6), Position=UDim2.new(0,104,0,y+2),
		BackgroundColor3=P.line, BorderSizePixel=0}, tele)
	corner(3, track)
	local fill = new("Frame", {Size=UDim2.new(1,0,1,0), BackgroundColor3=col, BorderSizePixel=0}, track)
	corner(3, fill); grad(col, PAIR[label == "Я" and "green" or "magenta"], 0, fill)
	local val = new("TextLabel", {Size=UDim2.new(0,44,0,10), Position=UDim2.new(1,-50,0,y),
		BackgroundTransparency=1, Text="100", TextColor3=P.text, Font=Enum.Font.Gotham,
		TextSize=9, TextXAlignment=Enum.TextXAlignment.Right}, tele)
	return fill, val
end
local myFill, myVal = hpBar(23, "Я", P.green)
local tFill, tVal   = hpBar(37, "ЦЕЛЬ", P.magenta)

local modeLbl = new("TextLabel", {Size=UDim2.new(1,-80,0,12), Position=UDim2.new(0,70,0,51),
	BackgroundTransparency=1, Text="РЕЖИМ: ВЫКЛ", TextColor3=P.dim, Font=Enum.Font.Gotham,
	TextSize=9, TextXAlignment=Enum.TextXAlignment.Left}, tele)

-- статус + полоска возврата
local status = new("TextLabel", {Size=UDim2.new(1,0,0,26), BackgroundTransparency=1,
	Text=statusMsg, TextColor3=P.dim, Font=Enum.Font.Gotham, TextSize=10, TextWrapped=true,
	LayoutOrder=5, TextXAlignment=Enum.TextXAlignment.Left}, main)
local cdBar = new("Frame", {Size=UDim2.new(1,0,0,4), BackgroundColor3=P.line, BorderSizePixel=0,
	LayoutOrder=6, Visible=false}, main)
corner(2, cdBar)
local cdFill = new("Frame", {Size=UDim2.new(1,0,1,0), BackgroundColor3=P.cyan, BorderSizePixel=0}, cdBar)
corner(2, cdFill); grad(P.cyan, P.magenta, 0, cdFill)

-- утилиты
local utilRow = new("Frame", {Size=UDim2.new(1,0,0,26), BackgroundTransparency=1, LayoutOrder=7}, main)
new("UIListLayout", {FillDirection=Enum.FillDirection.Horizontal, Padding=UDim.new(0,6),
	SortOrder=Enum.SortOrder.LayoutOrder}, utilRow)
local function utilBtn(text, hueKey, order)
	local col = HUE[hueKey]
	local b = new("TextButton", {Size=UDim2.new(1/3,-4,1,0), BackgroundColor3=P.surface,
		BorderSizePixel=0, Text=text, TextColor3=col, Font=Enum.Font.GothamBold, TextSize=10,
		AutoButtonColor=false, LayoutOrder=order}, utilRow)
	corner(7, b); stroke(col, 1, 0.6, b)
	b.MouseEnter:Connect(function() tw(b, 0.14, {BackgroundColor3 = P.surface:Lerp(col, 0.2)}) end)
	b.MouseLeave:Connect(function() tw(b, 0.2, {BackgroundColor3 = P.surface}) end)
	return b
end
local bReset  = utilBtn("СБРОС",  "red",    1)
local bRandom = utilBtn("РАНДОМ", "violet", 2)
local bExport = utilBtn("CFG",    "cyan",   3)

new("TextLabel", {Size=UDim2.new(1,0,0,12), BackgroundTransparency=1, LayoutOrder=8,
	Text="НАСТРОЙКИ • тяни ползунок или впиши число (1e9, 250k)", TextColor3=P.dim,
	Font=Enum.Font.GothamBold, TextSize=9, TextXAlignment=Enum.TextXAlignment.Left}, main)

-- скролл настроек + свой скроллбар
local wrap = new("Frame", {Size=UDim2.new(1,0,0,300), BackgroundTransparency=1, LayoutOrder=9}, main)
local scroll = new("ScrollingFrame", {Size=UDim2.new(1,-10,1,0), BackgroundTransparency=1,
	BorderSizePixel=0, ScrollBarThickness=0, ScrollingDirection=Enum.ScrollingDirection.Y,
	AutomaticCanvasSize=Enum.AutomaticSize.Y, CanvasSize=UDim2.new(0,0,0,0),
	ElasticBehavior=Enum.ElasticBehavior.Never}, wrap)
new("UIListLayout", {Padding=UDim.new(0,6), SortOrder=Enum.SortOrder.LayoutOrder}, scroll)
new("UIPadding", {PaddingRight=UDim.new(0,2), PaddingBottom=UDim.new(0,4)}, scroll)

local sbTrack = new("Frame", {Size=UDim2.new(0,4,1,0), Position=UDim2.new(1,-4,0,0),
	BackgroundColor3=P.line, BackgroundTransparency=0.45, BorderSizePixel=0}, wrap)
corner(2, sbTrack)
local sbThumb = new("Frame", {Size=UDim2.new(1,0,0,40), BackgroundColor3=P.cyan, BorderSizePixel=0}, sbTrack)
corner(2, sbThumb); grad(P.cyan, P.magenta, 90, sbThumb)
local sbHit = new("TextButton", {Size=UDim2.new(1,6,1,0), Position=UDim2.new(0,-3,0,0),
	BackgroundTransparency=1, Text="", AutoButtonColor=false, ZIndex=5}, sbThumb)

--====================== ФАБРИКА ПОЛЗУНКОВ ========================--
local sliders = {}
local function makeSlider(def, order)
	local col, col2 = HUE[def.c], PAIR[def.c]
	local row = new("Frame", {Size=UDim2.new(1,0,0,54), BackgroundColor3=P.panel,
		BorderSizePixel=0, LayoutOrder=order}, scroll)
	corner(9, row); local rst = stroke(P.line, 1, 0.45, row)
	new("TextLabel", {Size=UDim2.new(1,-108,0,13), Position=UDim2.new(0,10,0,4), BackgroundTransparency=1,
		Text=def.label, TextColor3=P.text, Font=Enum.Font.GothamBold, TextSize=10,
		TextXAlignment=Enum.TextXAlignment.Left, TextTruncate=Enum.TextTruncate.AtEnd}, row)
	new("TextLabel", {Size=UDim2.new(1,-20,0,11), Position=UDim2.new(0,10,0,17), BackgroundTransparency=1,
		Text=def.hint, TextColor3=P.dim, Font=Enum.Font.Gotham, TextSize=9,
		TextXAlignment=Enum.TextXAlignment.Left, TextTruncate=Enum.TextTruncate.AtEnd}, row)

	local valBox = new("TextBox", {Size=UDim2.new(0,88,0,18), Position=UDim2.new(1,-98,0,3),
		BackgroundColor3=P.deep, BorderSizePixel=0, Text="", TextColor3=col, Font=Enum.Font.GothamBold,
		TextSize=11, ClearTextOnFocus=false, TextXAlignment=Enum.TextXAlignment.Right}, row)
	corner(6, valBox); stroke(col, 1, 0.7, valBox)
	new("UIPadding", {PaddingRight=UDim.new(0,7)}, valBox)

	local track = new("Frame", {Size=UDim2.new(1,-24,0,6), Position=UDim2.new(0,12,0,37),
		BackgroundColor3=P.line, BorderSizePixel=0}, row)
	corner(3, track)
	local fill = new("Frame", {Size=UDim2.new(0,0,1,0), BackgroundColor3=col, BorderSizePixel=0}, track)
	corner(3, fill); grad(col, col2, 0, fill)
	local knob = new("Frame", {Size=UDim2.new(0,14,0,14), AnchorPoint=Vector2.new(0.5,0.5),
		Position=UDim2.new(0,0,0.5,0), BackgroundColor3=P.white, BorderSizePixel=0, ZIndex=3}, track)
	circle(knob); local kst = stroke(col, 2, 0.1, knob)
	local hit = new("TextButton", {Size=UDim2.new(1,0,0,26), Position=UDim2.new(0,0,0.5,-13),
		BackgroundTransparency=1, Text="", AutoButtonColor=false, ZIndex=4}, track)

	local q = 10 ^ def.dec
	local function snap(v) return math.floor(v * q + 0.5) / q end
	local function fromT(t) return def.min + (def.max - def.min) * (t ^ def.pow) end
	local function toT(v)
		local n = (math.clamp(v, def.min, def.max) - def.min) / (def.max - def.min)
		return n ^ (1 / def.pow)
	end

	local dragging, hovering = false, false
	local function refresh()
		local v = S[def.key]
		local t = toT(v)
		fill.Size = UDim2.new(t, 0, 1, 0)
		knob.Position = UDim2.new(t, 0, 0.5, 0)
		if not valBox:IsFocused() then valBox.Text = fmt(v, def.dec) end
		local over = v > def.max + 1e-9 or v < def.min - 1e-9
		valBox.TextColor3 = over and P.amber or col
		kst.Color = over and P.amber or col
		rst.Color = (dragging or hovering) and col or P.line
		rst.Transparency = (dragging or hovering) and 0.25 or 0.45
	end
	local function setFromX(x)
		local w = track.AbsoluteSize.X
		if w <= 0 then return end
		local t = math.clamp((x - track.AbsolutePosition.X) / w, 0, 1)
		S[def.key] = snap(fromT(t))
		refresh()
	end

	hit.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			tw(knob, 0.12, {Size = UDim2.new(0,18,0,18)})
			setFromX(input.Position.X); refresh()
		end
	end)
	hit.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
			tw(knob, 0.16, {Size = UDim2.new(0,14,0,14)}); refresh()
		end
	end)
	hit.MouseEnter:Connect(function() hovering = true; refresh() end)
	hit.MouseLeave:Connect(function() hovering = false; refresh() end)
	bind(UserInputService.InputChanged, function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			setFromX(input.Position.X)
		elseif hovering and input.UserInputType == Enum.UserInputType.MouseWheel then
			local t = math.clamp(toT(S[def.key]) + input.Position.Z * 0.03, 0, 1)
			S[def.key] = snap(fromT(t)); refresh()
		end
	end)
	bind(UserInputService.InputEnded, function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
			dragging = false
			tw(knob, 0.16, {Size = UDim2.new(0,14,0,14)}); refresh()
		end
	end)
	valBox.Focused:Connect(function()
		valBox.Text = string.format("%.6g", S[def.key])
		tw(valBox, 0.14, {BackgroundColor3 = P.surface})
	end)
	valBox.FocusLost:Connect(function()
		local n = parseNum(valBox.Text)
		if n then S[def.key] = snap(math.clamp(n, def.hardMin, def.hardMax)) end
		tw(valBox, 0.18, {BackgroundColor3 = P.deep})
		refresh()
	end)

	refresh()
	local obj = {def = def, refresh = refresh}
	sliders[#sliders+1] = obj
	return obj
end

for i, def in ipairs(DEFS) do makeSlider(def, i) end

--======================== ФАБРИКА ТУМБЛЕРОВ =======================--
local toggleObjs = {}
local applyToggle
local function makeToggle(def, order)
	local col = HUE[def.c]
	local row = new("TextButton", {Size=UDim2.new(1,0,0,28), BackgroundColor3=P.panel,
		BorderSizePixel=0, Text="", AutoButtonColor=false, LayoutOrder=order}, scroll)
	corner(8, row); stroke(P.line, 1, 0.5, row)
	new("TextLabel", {Size=UDim2.new(1,-60,1,0), Position=UDim2.new(0,10,0,0), BackgroundTransparency=1,
		Text=def.label, TextColor3=P.text, Font=Enum.Font.GothamBold, TextSize=10,
		TextXAlignment=Enum.TextXAlignment.Left}, row)
	local sw = new("Frame", {Size=UDim2.new(0,36,0,18), Position=UDim2.new(1,-46,0.5,-9),
		BackgroundColor3=P.line, BorderSizePixel=0}, row)
	corner(9, sw)
	local kn = new("Frame", {Size=UDim2.new(0,14,0,14), Position=UDim2.new(0,2,0.5,-7),
		BackgroundColor3=P.dim, BorderSizePixel=0}, sw)
	circle(kn)
	local function refresh()
		local on = T[def.key]
		tw(sw, 0.18, {BackgroundColor3 = on and col:Lerp(P.void, 0.55) or P.line})
		tw(kn, 0.18, {Position = on and UDim2.new(1,-16,0.5,-7) or UDim2.new(0,2,0.5,-7),
			BackgroundColor3 = on and P.white or P.dim}, Enum.EasingStyle.Back)
	end
	row.Activated:Connect(function()
		T[def.key] = not T[def.key]
		pulse(row); refresh()
		if applyToggle then applyToggle(def.key) end
	end)
	row.MouseEnter:Connect(function() tw(row, 0.14, {BackgroundColor3 = P.surface}) end)
	row.MouseLeave:Connect(function() tw(row, 0.18, {BackgroundColor3 = P.panel}) end)
	refresh()
	toggleObjs[#toggleObjs+1] = {def = def, refresh = refresh}
end
for i, def in ipairs(TOGGLES) do makeToggle(def, 100 + i) end

--=========================== ДВИЖОК ЛОГИКИ ========================--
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
	if ch ~= tChar then
		tChar, tHRP, tHum, tAnimator = ch, nil, nil, nil
		orbitInit = false
	end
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
	controlsLocked = not enabled
	if not T.LockControls then enabled = true end
	task.spawn(function()
		local c = getControls()
		if c then pcall(function() if enabled then c:Enable() else c:Disable() end end) end
	end)
end

local function setAnimateEnabled(enabled)
	if not myChar then return end
	local a = myChar:FindFirstChild("Animate")
	if a and (a:IsA("LocalScript") or a:IsA("Script")) then a.Disabled = not enabled end
end

local function stopAnimCopies()
	for _, tr in pairs(animTracks) do pcall(function() tr:Stop(0.15); tr:Destroy() end) end
	animTracks = {}
end

local function setAnimCopy(active)
	active = active and T.Animations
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
	local mult = math.clamp(S.AnimSpeed, 0, 100)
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
					mine = track; animTracks[id] = track
					pcall(function()
						mine.Priority = tr.Priority; mine.Looped = tr.Looped
						mine:Play(0.1, 1, math.clamp(tr.Speed * mult, 0, 100))
					end)
				end
			end
			if mine then
				pcall(function()
					mine:AdjustSpeed(math.clamp(tr.Speed * mult, 0, 100))
					if math.abs(mult - 1) < 0.01 and math.abs(mine.TimePosition - tr.TimePosition) > 0.12 then
						mine.TimePosition = tr.TimePosition
					end
					if not mine.IsPlaying then mine:Play(0.1, 1, math.clamp(tr.Speed * mult, 0, 100)) end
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

local function makeShieldFX(hrp)
	local a0 = new("Attachment", {Position = Vector3.new(0, 1.1, 0)}, hrp)
	local a1 = new("Attachment", {Position = Vector3.new(0, -1.1, 0)}, hrp)
	shieldTrail = new("Trail", {
		Attachment0 = a0, Attachment1 = a1, Lifetime = 0.35,
		Color = ColorSequence.new(P.cyan, P.magenta),
		Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1)}),
		LightEmission = 1, FaceCamera = true, Enabled = false,
	}, hrp)
	shieldLight = new("PointLight", {Color = P.cyan, Range = 14, Brightness = 2.4, Shadows = false, Enabled = false}, hrp)
end

local function setShieldVisuals(on)
	on = on and T.Neon
	if shieldTrail and shieldTrail.Parent then shieldTrail.Enabled = on end
	if shieldLight and shieldLight.Parent then shieldLight.Enabled = on end
end

local function updateHighlight(active)
	if highlight and not highlight.Parent then highlight = nil end
	if tChar ~= highlightChar then
		if highlight then highlight:Destroy(); highlight = nil end
		highlightChar = tChar
		if tChar then
			highlight = new("Highlight", {Name="MimicTargetHL", DepthMode=Enum.HighlightDepthMode.AlwaysOnTop,
				FillTransparency=0.88, OutlineTransparency=0.15, Adornee=tChar}, tChar)
		end
	end
	if highlight then
		highlight.Enabled = active and T.Neon
		highlight.FillColor = P.cyan
		highlight.OutlineColor = P.magenta
	end
end

local function noteDamage(h)
	if lastHealth and h < lastHealth - S.DmgThr and h > 0 then
		lastDamageTime = os.clock()
		flashUntil = lastDamageTime + 0.6
	end
	lastHealth = h
end

-- клонирование
local function mimicStep(dt)
	myHum.AutoRotate = false
	local a = 1 - math.exp(-math.clamp(S.Smooth, 0.01, 1e6) * dt)
	currentOffset = currentOffset:Lerp(CFrame.new(S.Side, S.Height, S.CopyDist), 1 - math.exp(-8 * dt))
	local goal = tHRP.CFrame * currentOffset
	if vecFinite(goal.Position) then
		myHRP.CFrame = myHRP.CFrame:Lerp(goal, math.clamp(a, 0, 1))
	end
	pcall(function() myHRP.AssemblyLinearVelocity = safeVel(tHRP.AssemblyLinearVelocity) end)
	myHum.WalkSpeed = T.TargetSpeed and tHum.WalkSpeed or S.Speed
	myHum:Move(tHum.MoveDirection, false)
	local st = tHum:GetState()
	if MIRROR[st] and myHum:GetState() ~= st then myHum:ChangeState(st) end
	if myHum.Sit ~= tHum.Sit then myHum.Sit = tHum.Sit end
end

-- щит
local function enterShield()
	orbitInit = false
	shieldEnterTime = os.clock()
	setAnimCopy(false)
	setMyControls(false)
end

local function exitShield()
	orbitInit = false
	setAnimCopy(false)
	if cloneMode ~= "off" then
		if myHRP and tHRP then currentOffset = tHRP.CFrame:ToObjectSpace(myHRP.CFrame) end
		syncing, waypoints, lastPathGoal = false, nil, nil
	else
		setMyControls(true)
		if myHum then
			myHum.AutoRotate = true
			myHum.WalkSpeed = defaultSpeed
			myHum:Move(Vector3.zero, false)
			if myHRP then myHum:MoveTo(myHRP.Position) end
		end
	end
end

local function orbitStep(dt, now)
	if not orbitInit then
		local rel = myHRP.Position - tHRP.Position
		orbitAngle = math.atan2(rel.Z, rel.X)
		orbitRadius = math.clamp(Vector2.new(rel.X, rel.Z).Magnitude, 0, 1e6)
		orbitHeight = math.clamp(rel.Y, -1e4, 1e4)
		orbitInit = true
	end
	local w = math.clamp(S.OrbitSpeed, 0, 1e4) * 2 * math.pi
	orbitAngle = (orbitAngle + w * dt) % (2 * math.pi)
	local k = 1 - math.exp(-6 * dt)
	orbitRadius += (S.OrbitR - orbitRadius) * k
	orbitHeight += (S.OrbitH - orbitHeight) * k

	local center = tHRP.Position
	local pos = center + Vector3.new(math.cos(orbitAngle) * orbitRadius, orbitHeight, math.sin(orbitAngle) * orbitRadius)
	if not vecFinite(pos) then return end
	local flat = Vector3.new(center.X, pos.Y, center.Z)
	local goal
	if (flat - pos).Magnitude > 1e-3 then
		goal = CFrame.lookAt(pos, flat)
	else
		goal = CFrame.lookAt(pos, pos + tHRP.CFrame.LookVector)
	end

	if now - shieldEnterTime > 0.45 then
		myHRP.CFrame = goal
	else
		myHRP.CFrame = myHRP.CFrame:Lerp(goal, 1 - math.exp(-14 * dt))
	end

	local tangent = Vector3.new(-math.sin(orbitAngle), 0, math.cos(orbitAngle))
	pcall(function()
		myHRP.AssemblyLinearVelocity = safeVel(tHRP.AssemblyLinearVelocity + tangent * (w * orbitRadius))
	end)
	myHum.AutoRotate = false
	if myHum.Sit then myHum.Sit = false end
	myHum.WalkSpeed = math.max(14, S.Speed)
	myHum:Move(tangent, false)
end

-- погоня
local function computePath(goalPos)
	if not myHRP then return end
	computing, lastPathTime, lastPathGoal = true, os.clock(), goalPos
	local startPos = myHRP.Position
	task.spawn(function()
		local path = PathfindingService:CreatePath({AgentRadius=2, AgentHeight=5, AgentCanJump=true,
			AgentCanClimb=true, WaypointSpacing=4})
		local ok = pcall(function() path:ComputeAsync(startPos, goalPos) end)
		if ok and path.Status == Enum.PathStatus.Success then
			local wps = path:GetWaypoints()
			if #wps > 0 then waypoints, wpIndex = wps, math.min(2, #wps) end
		else
			waypoints = nil
		end
		computing = false
		pcall(function() path:Destroy() end)
	end)
end

local function chaseStep(dt, dist)
	myHum.AutoRotate = true
	myHum.WalkSpeed = S.Speed
	if not computing and (os.clock() - lastPathTime) >= 0.35 then
		if not lastPathGoal or (lastPathGoal - tHRP.Position).Magnitude > 5 then
			computePath(tHRP.Position)
		end
	end
	local moved = false
	if waypoints and wpIndex <= #waypoints then
		local wp = waypoints[wpIndex]
		while wp and (myHRP.Position - wp.Position).Magnitude <= 4 do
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

	if dist < 25 and tHum:GetState() == Enum.HumanoidStateType.Jumping
		and myHum.FloorMaterial ~= Enum.Material.Air then
		myHum:ChangeState(Enum.HumanoidStateType.Jumping)
	end

	stuckTimer += dt
	if stuckTimer >= 0.6 then
		if (myHRP.Position - lastPos).Magnitude < 0.7 and S.Speed > 0.5 then
			myHum:ChangeState(Enum.HumanoidStateType.Jumping)
			lastPathGoal = nil
		end
		lastPos, stuckTimer = myHRP.Position, 0
	end
end

--=========================== УПРАВЛЕНИЕ ==========================--
local function updateButtons(now)
	local a = autoActive(now)
	bMimic.chip.Text = cloneMode == "mimic" and "ВКЛ" or "ВЫКЛ"
	bMimic.chip.TextColor3 = cloneMode == "mimic" and P.green or P.dim
	bMimic.stroke.Color = cloneMode == "mimic" and P.green or P.line
	bMimic.stroke.Transparency = cloneMode == "mimic" and 0.2 or 0.4

	bChase.chip.Text = cloneMode == "chase" and "ВКЛ" or "ВЫКЛ"
	bChase.chip.TextColor3 = cloneMode == "chase" and P.amber or P.dim
	bChase.stroke.Color = cloneMode == "chase" and P.amber or P.line
	bChase.stroke.Transparency = cloneMode == "chase" and 0.2 or 0.4

	bShield.chip.Text = shieldManual and "РУЧНОЙ" or (a and "АВТО" or "ВЫКЛ")
	bShield.chip.TextColor3 = (shieldManual or a) and P.cyan or P.dim
	bShield.stroke.Color = (shieldManual or a) and P.cyan or P.line
	bShield.stroke.Transparency = (shieldManual or a) and 0.2 or 0.4
	if shieldManual or a then
		local k = (math.sin(now * (shieldManual and 5 or 8)) + 1) / 2
		bShield.btn.BackgroundColor3 = P.surface:Lerp(P.cyan, 0.1 + k * 0.16)
	end
end

local function startMode(m)
	targetName = box.Text
	local p = findPlayer(targetName)
	if not p then statusMsg = "Игрок не найден: " .. tostring(targetName); return end
	targetPlayer = p
	tChar, tHRP, tHum, tAnimator = nil, nil, nil, nil
	getTarget()
	cloneMode, syncing, waypoints, lastPathGoal = m, false, nil, nil
	currentOffset = (myHRP and tHRP) and tHRP.CFrame:ToObjectSpace(myHRP.CFrame) or CFrame.new(S.Side, S.Height, S.CopyDist)
	copyJumpStats()
	setMyControls(false)
end

local function stopAll()
	cloneMode, shieldManual = "off", false
	lastDamageTime, flashUntil = 0, 0
	setAnimCopy(false)
	waypoints, syncing = nil, false
	if myHum then
		myHum.WalkSpeed = defaultSpeed
		myHum.AutoRotate = true
		myHum:Move(Vector3.zero, false)
		if myHRP then myHum:MoveTo(myHRP.Position) end
	end
	setMyControls(true)
	setShieldVisuals(false)
	updateHighlight(false)
	statusMsg = "Выключено • управление возвращено"
end

local function toggleShield()
	if shieldManual then
		shieldManual = false
		return
	end
	targetName = box.Text
	local p = findPlayer(targetName)
	if not p then statusMsg = "Игрок не найден: " .. tostring(targetName); return end
	targetPlayer = p
	tChar, tHRP, tHum, tAnimator = nil, nil, nil, nil
	shieldManual = true
end

applyToggle = function(key)
	if key == "LockControls" then
		if not T.LockControls then setMyControls(true)
		elseif cloneMode ~= "off" or shieldManual then setMyControls(false) end
	elseif key == "Animations" then
		if not T.Animations then setAnimCopy(false) end
	elseif key == "Neon" then
		if not T.Neon then setShieldVisuals(false); updateHighlight(false) end
	end
end

bMimic.btn.Activated:Connect(function() pulse(bMimic.btn); if cloneMode == "mimic" then stopAll() else startMode("mimic") end end)
bChase.btn.Activated:Connect(function() pulse(bChase.btn); if cloneMode == "chase" then stopAll() else startMode("chase") end end)
bShield.btn.Activated:Connect(function() pulse(bShield.btn); toggleShield() end)
bStop.btn.Activated:Connect(function() pulse(bStop.btn); stopAll() end)

bReset.Activated:Connect(function()
	pulse(bReset)
	for _, s in ipairs(sliders) do S[s.def.key] = s.def.def; s.refresh() end
	for _, t in ipairs(toggleObjs) do T[t.def.key] = t.def.def; t.refresh(); applyToggle(t.def.key) end
	statusMsg = "Настройки сброшены к стандартным"
end)

bRandom.Activated:Connect(function()
	pulse(bRandom)
	for _, s in ipairs(sliders) do
		local d = s.def
		local q = 10 ^ d.dec
		local v = d.rand[1] + math.random() * (d.rand[2] - d.rand[1])
		S[d.key] = math.floor(v * q + 0.5) / q
		s.refresh()
	end
	statusMsg = "Рандомные настройки применены"
end)

bExport.Activated:Connect(function()
	pulse(bExport)
	local parts = {}
	for _, d in ipairs(DEFS) do parts[#parts+1] = d.key .. "=" .. string.format("%.6g", S[d.key]) end
	for _, d in ipairs(TOGGLES) do parts[#parts+1] = d.key .. "=" .. tostring(T[d.key]) end
	local cfg = "MIMIC CFG | " .. table.concat(parts, " | ")
	if type(setclipboard) == "function" then
		pcall(setclipboard, cfg)
		statusMsg = "CFG скопирован в буфер обмена"
	else
		print(cfg)
		statusMsg = "CFG выведен в консоль (F9)"
	end
end)

box.FocusLost:Connect(function()
	targetName = box.Text
	targetPlayer, tChar, tHRP, tHum, tAnimator = nil, nil, nil, nil, nil
	orbitInit = false
end)

bind(UserInputService.InputBegan, function(input, gpe)
	if gpe then return end
	if input.KeyCode == Enum.KeyCode.RightShift then
		gui.Enabled = not gui.Enabled
	elseif input.KeyCode == Enum.KeyCode.RightControl then
		stopAll()
	end
end)

--=========================== ПЕРСОНАЖ ============================--
local function onCharacter(char)
	myChar = char
	myHRP = char:WaitForChild("HumanoidRootPart", 10)
	myHum = char:WaitForChild("Humanoid", 10)
	if not (myHRP and myHum) then return end
	myAnimator = myHum:FindFirstChildOfClass("Animator") or myHum:WaitForChild("Animator", 5)
	animTracks, animCopyActive, waypoints = {}, false, nil
	orbitInit = false
	defaultSpeed = myHum.WalkSpeed
	lastHealth, lastDamageTime = myHum.Health, 0
	bind(myHum.HealthChanged, noteDamage)
	makeShieldFX(myHRP)
	if cloneMode ~= "off" or shieldManual then
		setMyControls(false)
		currentOffset = CFrame.new(S.Side, S.Height, S.CopyDist)
		shieldEnterTime = os.clock()
	end
end
bind(LP.CharacterAdded, function(c) task.spawn(onCharacter, c) end)
if LP.Character then task.spawn(onCharacter, LP.Character) end

--==================== ЛОГИКА КАЖДЫЙ КАДР =========================--
local function stepLogic(dt, now)
	if not (myChar and myChar.Parent and myHRP and myHRP.Parent and myHum and myHum.Parent) then
		statusMsg = "Жду респавн..."
		setShieldVisuals(false)
		return
	end
	if myHum.Health ~= lastHealth then noteDamage(myHum.Health) end
	if myHum.Health <= 0 then
		statusMsg = "Я мёртв • жду респавн..."
		setShieldVisuals(false)
		return
	end

	local a = autoActive(now)
	local shieldActive = shieldManual or a
	if a ~= lastAuto then lastAuto = a end
	if shieldActive and not shieldWasActive then enterShield() end
	if not shieldActive and shieldWasActive then exitShield() end
	shieldWasActive = shieldActive

	local haveTarget = getTarget()
	updateHighlight(haveTarget and (cloneMode ~= "off" or shieldManual))
	setShieldVisuals(haveTarget and shieldActive)

	if shieldActive then
		if not haveTarget then
			statusMsg = "ЩИТ: цель потеряна («" .. targetName .. "»)"
			return
		end
		orbitStep(dt, now)
		if shieldManual then
			statusMsg = ("ЩИТ ручной • %s • R=%.1f • %.2f об/с"):format(targetPlayer.Name, orbitRadius, S.OrbitSpeed)
		else
			statusMsg = ("ЩИТ при уроне! возврат через %.1fс"):format(math.max(0, S.Linger - (now - lastDamageTime)))
		end
		return
	end

	if cloneMode == "off" then
		if now - lastDamageTime < 1.2 and lastDamageTime > 0 then
			statusMsg = "Урон получен • включи режим, чтобы щит работал сам"
		end
		return
	end

	if not haveTarget then
		waypoints = nil
		setAnimCopy(false)
		statusMsg = "Цель потеряна, ищу: " .. targetName
		return
	end

	local dist = (myHRP.Position - tHRP.Position).Magnitude
	local copying = false

	if cloneMode == "mimic" then
		copying = true
		mimicStep(dt)
		statusMsg = ("Клон • %s • %.1f st"):format(targetPlayer.Name, dist)
	else
		local trigger = S.SyncDist
		if dist <= trigger or (syncing and dist <= trigger * 1.5 + 2) then
			if not syncing then
				syncing = true
				currentOffset = tHRP.CFrame:ToObjectSpace(myHRP.CFrame)
			end
			copying = true
			mimicStep(dt)
			statusMsg = ("Догнал %s • копирую • %.1f st"):format(targetPlayer.Name, dist)
		else
			syncing = false
			chaseStep(dt, dist)
			statusMsg = ("Догоняю %s • %.1f st • скорость %.0f"):format(targetPlayer.Name, dist, S.Speed)
		end
	end

	setAnimCopy(copying)
	if animCopyActive then syncAnimations() end
end

--===================== UI-ТИК / РАДАР / СКРОЛЛ ====================--
local function updateScrollbar()
	local sc = uiScale.Scale
	if sc <= 0 then sc = 1 end
	local viewH = scroll.AbsoluteWindowSize.Y / sc
	local contentH = scroll.AbsoluteCanvasSize.Y / sc
	if contentH <= viewH + 1 then
		sbTrack.Visible = false
		return
	end
	sbTrack.Visible = true
	local thumbH = math.max(26, viewH * (viewH / contentH))
	local maxCanvas = math.max(1, contentH - viewH)
	local t = math.clamp(scroll.CanvasPosition.Y / maxCanvas, 0, 1)
	sbThumb.Size = UDim2.new(1, 0, 0, thumbH)
	sbThumb.Position = UDim2.new(0, 0, 0, t * (viewH - thumbH))
end

do
	local dragging, grabOffset = false, 0
	sbHit.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			grabOffset = input.Position.Y - sbThumb.AbsolutePosition.Y
			sbThumb.BackgroundColor3 = P.white
		end
	end)
	bind(UserInputService.InputChanged, function(input)
		if not dragging then return end
		if input.UserInputType ~= Enum.UserInputType.MouseMovement and input.UserInputType ~= Enum.UserInputType.Touch then return end
		local sc = uiScale.Scale; if sc <= 0 then sc = 1 end
		local viewH = scroll.AbsoluteWindowSize.Y / sc
		local contentH = scroll.AbsoluteCanvasSize.Y / sc
		local thumbH = math.max(26, viewH * (viewH / contentH))
		local usable = math.max(1, sbTrack.AbsoluteSize.Y - thumbH * sc)
		local t = math.clamp((input.Position.Y - sbTrack.AbsolutePosition.Y - grabOffset) / usable, 0, 1)
		scroll.CanvasPosition = Vector2.new(0, t * math.max(0, contentH - viewH))
		updateScrollbar()
	end)
	bind(UserInputService.InputEnded, function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			if dragging then dragging = false; sbThumb.BackgroundColor3 = P.cyan end
		end
	end)
end

local function updateTelemetry(now)
	headerGrad.Offset = Vector2.new(math.sin(now * 0.6) * 0.22, 0)
	mainStroke.Color = (now < flashUntil) and P.red or P.violet
	liveDot.BackgroundColor3 = (cloneMode ~= "off" or shieldManual)
		and ((math.sin(now * 6) > 0) and P.green or P.green:Lerp(P.void, 0.6)) or P.dim

	status.Text = statusMsg
	status.TextColor3 = (now < flashUntil) and P.red or P.dim

	local a = autoActive(now)
	if a and not shieldManual then
		cdBar.Visible = true
		cdFill.Size = UDim2.new(math.clamp(1 - (now - lastDamageTime) / math.max(0.01, S.Linger), 0, 1), 0, 1, 0)
	else
		cdBar.Visible = false
	end

	updateButtons(now)

	local modeTxt = shieldManual and "ЩИТ (РУЧНОЙ)" or (a and "ЩИТ (УРОН)"
		or (cloneMode == "mimic" and "КЛОНИРОВАНИЕ" or (cloneMode == "chase" and "ПРЕСЛЕДОВАНИЕ" or "ВЫКЛ")))
	modeLbl.Text = "РЕЖИМ: " .. modeTxt
	modeLbl.TextColor3 = (shieldManual or a) and P.cyan or (cloneMode == "off" and P.dim or P.green)

	if myHum then
		local mx = math.max(1, myHum.MaxHealth)
		myFill.Size = UDim2.new(math.clamp(myHum.Health / mx, 0, 1), 0, 1, 0)
		myVal.Text = string.format("%.0f", myHum.Health)
	end
	local dist = 0
	if tHum and tHum.Parent and tHRP and tHRP.Parent and myHRP and myHRP.Parent then
		local mx = math.max(1, tHum.MaxHealth)
		tFill.Size = UDim2.new(math.clamp(tHum.Health / mx, 0, 1), 0, 1, 0)
		tVal.Text = string.format("%.0f", tHum.Health)
		tName.Text = "ЦЕЛЬ: " .. (targetPlayer and targetPlayer.Name or "—")
		dist = (myHRP.Position - tHRP.Position).Magnitude
		distLbl.Text = fmt(dist, 1) .. " st"
		local rel = myHRP.Position - tHRP.Position
		local maxR = math.max(S.OrbitR, S.SyncDist, dist, 8)
		local k = 25 / maxR
		local px, pz = math.clamp(rel.X * k, -25, 25), math.clamp(rel.Z * k, -25, 25)
		myDot.Position = UDim2.new(0.5, px, 0.5, pz)
		local rs = math.clamp(S.OrbitR * k * 2, 4, 54)
		ring.Size = UDim2.new(0, rs, 0, rs)
		ringStroke.Color = (shieldManual or a) and P.cyan or P.line
		myDot.BackgroundColor3 = (shieldManual or a) and P.cyan or P.green
	else
		tFill.Size = UDim2.new(0, 0, 1, 0)
		tVal.Text = "—"
		tName.Text = "ЦЕЛЬ: —"
		distLbl.Text = "— st"
		myDot.Position = UDim2.new(0.5, 0, 0.5, 0)
		ring.Size = UDim2.new(0, 14, 0, 14)
		ringStroke.Color = P.line
	end
	sweep.Rotation = (now * 70) % 360
	updateScrollbar()
end

--====================== РАЗМЕТКА / АДАПТИВ =======================--
local placed = false
local function clampToScreen()
	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
	local sz = main.AbsoluteSize
	local p = main.Position
	main.Position = UDim2.new(0,
		math.clamp(p.X.Offset, 4, math.max(4, vp.X - sz.X - 4)), 0,
		math.clamp(p.Y.Offset, 4, math.max(4, vp.Y - sz.Y - 4)))
end

local function relayout()
	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
	local sc = math.clamp(math.min(vp.X / 360, vp.Y / 780), 0.6, 1)
	uiScale.Scale = sc
	local h = math.clamp(vp.Y / sc - 388, 130, 430)
	wrap.Size = UDim2.new(1, 0, 0, h)
	task.defer(function()
		if not placed then
			placed = true
			main.Position = UDim2.new(0, 18, 0, math.max(8, (vp.Y - main.AbsoluteSize.Y) / 2))
		end
		clampToScreen()
		updateScrollbar()
	end)
end

do
	local dragging, dragStart, startPos = false, nil, nil
	header.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging, dragStart, startPos = true, input.Position, main.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then dragging = false; clampToScreen() end
			end)
		end
	end)
	bind(UserInputService.InputChanged, function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local d = input.Position - dragStart
			main.Position = UDim2.new(0, startPos.X.Offset + d.X, 0, startPos.Y.Offset + d.Y)
			clampToScreen()
		end
	end)
end

local function hookCamera()
	local cam = workspace.CurrentCamera
	if cam then bind(cam:GetPropertyChangedSignal("ViewportSize"), relayout) end
end
hookCamera()
bind(workspace:GetPropertyChangedSignal("CurrentCamera"), function() hookCamera(); relayout() end)
relayout()

--=========================== ГЛАВНЫЙ ЦИКЛ ========================--
local uiAcc = 0
bind(RunService.Heartbeat, function(dt)
	dt = math.min(dt, 0.1)
	local now = os.clock()
	local ok, err = pcall(stepLogic, dt, now)
	if not ok then statusMsg = "Ошибка: " .. tostring(err):sub(1, 90) end
	uiAcc += dt
	if uiAcc >= 1 / 30 then
		uiAcc = 0
		local ok2, err2 = pcall(updateTelemetry, now)
		if not ok2 then warn("[MIMIC UI] " .. tostring(err2)) end
	end
end)

_G.__MIMIC_CLEANUP = function()
	for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
	pcall(function() setAnimCopy(false) end)
	pcall(function()
		local c = getControls()
		if c then c:Enable() end
	end)
	if highlight then pcall(function() highlight:Destroy() end) end
	if gui then pcall(function() gui:Destroy() end) end
end

tw(main, 0.5, {GroupTransparency = 0})
main.Position = UDim2.new(0, -40, 0, main.Position.Y.Offset)
tw(main, 0.55, {Position = UDim2.new(0, 18, 0, main.Position.Y.Offset)}, Enum.EasingStyle.Quint)
task.delay(0.6, clampToScreen)

print("[MIMIC // SHIELD] Готово • RShift — окно • RCtrl — стоп • 12 ползунков, значения до 1e9")
