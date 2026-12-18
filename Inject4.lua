-- =========================================================
-- INJECT 4 : THREAT / BACKSTAB (SYNCED WITH HUB)
-- Держится за спиной цели на дистанции удара,
-- делает выпад + замах ножом. Урона нет.
-- =========================================================
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local player = Players.LocalPlayer
while not player do
    player = Players.LocalPlayer
    task.wait()
end

if not getgenv then
    pcall(function() getgenv = function() return _G end end)
end
local S = {dead = false}
pcall(function()
    local old = getgenv().NORMALNIY_THREAT
    if type(old) == "table" then old.dead = true end
    getgenv().NORMALNIY_THREAT = S
end)
local function Alive() return not S.dead end

-- === МОСТ К ХАБУ ===
local ACCENT = {
    Green = Color3.fromRGB(0,255,128),
    Blue = Color3.fromRGB(0,150,255),
    Red = Color3.fromRGB(255,70,70),
    Purple = Color3.fromRGB(170,80,255),
    Orange = Color3.fromRGB(255,150,0),
    Cyan = Color3.fromRGB(0,230,230),
    Pink = Color3.fromRGB(255,90,170),
}
local function Hub() return _G.XenoV5 end
local function Set(k, d)
    local h = Hub()
    if h and h[k] ~= nil then return h[k] end
    return d
end
local function Accent()
    return ACCENT[Set("AccentColor","Green")] or ACCENT.Green
end
local function OpOff()
    local v = math.clamp(tonumber(Set("UIOpacity",95)) or 95,10,100)
    return 1 - v/100
end

local function Shielded(p)
    if not p then return true end
    local f = _G.NormalniyIsWhitelisted
    if type(f) == "function" then
        local ok, res = pcall(f, p)
        if ok and res then return true end
    end
    local txt = tostring(Set("WhitelistNames","")):lower()
    if txt == "" then return false end
    if txt:find(p.Name:lower(), 1, true) then return true end
    if txt:find(tostring(p.UserId), 1, true) then return true end
    local okD, dn = pcall(function()
        return p.DisplayName:lower()
    end)
    if okD and dn and txt:find(dn, 1, true) then return true end
    return false
end

local function AliveChar(c)
    if not c or not c.Parent then return false end
    local h = c:FindFirstChildOfClass("Humanoid")
    local r = c:FindFirstChild("HumanoidRootPart")
    if not h or not r then return false end
    return h.Health > 0
end

-- === СОСТОЯНИЕ ===
local enabled = false
local target = nil
local standOff = 3
local rate = 0.7
local followSpeed = 45
local autoCam = true
local lastSwing = 0
local lungeUntil = 0
local swingAnim = nil
local swingTrack = nil
local status = "IDLE"

-- === АНИМАЦИЯ ЗАМАХА ===
local function FindSwingId()
    local id = tostring(Set("FakeKnifeAnim",""))
    if id ~= "" then return id end
    local roots = {game:GetService("ReplicatedStorage")}
    for _, p in pairs(Players:GetPlayers()) do
        if p.Character then table.insert(roots, p.Character) end
        local bp = p:FindFirstChild("Backpack")
        if bp then table.insert(roots, bp) end
    end
    for _, root in pairs(roots) do
        local found = nil
        pcall(function()
            for _, d in pairs(root:GetDescendants()) do
                if found then return end
                if d:IsA("Animation") and d.AnimationId ~= "" then
                    local pn = d.Parent and d.Parent.Name or ""
                    local n = (d.Name .. " " .. pn):lower()
                    if n:find("slash") or n:find("swing")
                        or n:find("stab") or n:find("knife")
                        or n:find("attack") then
                        found = d.AnimationId
                    end
                end
            end
        end)
        if found then return found end
    end
    return nil
end

local function DoSwing()
    local c = player.Character
    if not c then return end
    local hum = c:FindFirstChildOfClass("Humanoid")
    if not hum then return end
    local anim = hum:FindFirstChildOfClass("Animator")
    if not anim then
        anim = Instance.new("Animator")
        anim.Parent = hum
    end
    local id = FindSwingId()
    if not id then
        status = "NO ANIM ID"
        return
    end
    if not swingAnim then swingAnim = Instance.new("Animation") end
    if swingAnim.AnimationId ~= id then
        swingAnim.AnimationId = id
        if swingTrack then
            pcall(function() swingTrack:Stop() end)
        end
        swingTrack = nil
    end
    if not swingTrack then
        local ok, tr = pcall(function()
            return anim:LoadAnimation(swingAnim)
        end)
        if ok then swingTrack = tr end
    end
    if swingTrack then
        swingTrack.Priority = Enum.AnimationPriority.Action
        swingTrack.Looped = false
        swingTrack:Play(0.05, 1, 1)
    end
end

-- === GUI ===
local gui = Instance.new("ScreenGui")
gui.Name = "NormalniyThreat"
gui.ResetOnSpawn = false
gui.DisplayOrder = 999997
local par = pcall(function()
    gui.Parent = game:GetService("CoreGui")
end)
if not par or not gui.Parent then
    gui.Parent = player:WaitForChild("PlayerGui")
end

local main = Instance.new("Frame", gui)
main.Size = UDim2.new(0, 230, 0, 330)
main.Position = UDim2.new(1, -250, 0.28, 0)
main.BackgroundColor3 = Color3.fromRGB(15,15,15)
main.BackgroundTransparency = math.clamp(0.05 + OpOff(), 0, 1)
main.BorderSizePixel = 0
main.Active = true
Instance.new("UICorner", main).CornerRadius = UDim.new(0,10)
local uiScale = Instance.new("UIScale", main)
local stroke = Instance.new("UIStroke", main)
stroke.Thickness = 2
stroke.Color = Accent()
local lay = Instance.new("UIListLayout", main)
lay.Padding = UDim.new(0,4)
lay.HorizontalAlignment = Enum.HorizontalAlignment.Center
lay.SortOrder = Enum.SortOrder.LayoutOrder
local pad = Instance.new("UIPadding", main)
pad.PaddingTop = UDim.new(0,8)

local title = Instance.new("TextLabel", main)
title.LayoutOrder = 1
title.Size = UDim2.new(0.92,0,0,18)
title.BackgroundTransparency = 1
title.Text = "THREAT / BACKSTAB"
title.TextColor3 = Accent()
title.Font = Enum.Font.GothamBlack
title.TextSize = 13

local st = Instance.new("TextLabel", main)
st.LayoutOrder = 2
st.Size = UDim2.new(0.92,0,0,16)
st.BackgroundTransparency = 1
st.Text = "IDLE"
st.TextColor3 = Color3.fromRGB(190,190,190)
st.Font = Enum.Font.GothamBold
st.TextSize = 10

local function btn(txt, order)
    local b = Instance.new("TextButton", main)
    b.LayoutOrder = order
    b.Size = UDim2.new(0.92,0,0,26)
    b.BackgroundColor3 = Color3.fromRGB(40,40,40)
    b.Text = txt
    b.TextColor3 = Color3.new(1,1,1)
    b.Font = Enum.Font.GothamBold
    b.TextSize = 11
    Instance.new("UICorner", b).CornerRadius = UDim.new(0,6)
    return b
end
local onBtn = btn("THREAT: OFF", 3)
local camBtn = btn("КАМЕРА: ON", 4)
local delBtn = btn("УДАЛИТЬ", 5)
delBtn.BackgroundColor3 = Color3.fromRGB(150,40,40)

local function slider(name, order, min, max, def, cb)
    local box = Instance.new("Frame", main)
    box.LayoutOrder = order
    box.Size = UDim2.new(0.92,0,0,30)
    box.BackgroundTransparency = 1
    local lbl = Instance.new("TextLabel", box)
    lbl.Size = UDim2.new(1,0,0,13)
    lbl.BackgroundTransparency = 1
    lbl.Text = name .. ": " .. def
    lbl.TextColor3 = Color3.new(1,1,1)
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 10
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    local bg = Instance.new("TextButton", box)
    bg.Size = UDim2.new(1,0,0,8)
    bg.Position = UDim2.new(0,0,0,17)
    bg.BackgroundColor3 = Color3.fromRGB(45,45,45)
    bg.Text = ""
    bg.AutoButtonColor = false
    Instance.new("UICorner", bg).CornerRadius = UDim.new(1,0)
    local fill = Instance.new("Frame", bg)
    fill.BackgroundColor3 = Accent()
    fill.Size = UDim2.new((def-min)/(max-min),0,1,0)
    Instance.new("UICorner", fill).CornerRadius = UDim.new(1,0)
    local drag = false
    local function set(x)
        local w = math.max(bg.AbsoluteSize.X, 1)
        local r = math.clamp((x - bg.AbsolutePosition.X)/w, 0, 1)
        local v = min + r*(max-min)
        if name == "ТЕМП АТАК (сек)" then
            v = math.floor(v*100 + 0.5)/100
        else
            v = math.floor(v + 0.5)
        end
        fill.Size = UDim2.new(r,0,1,0)
        lbl.Text = name .. ": " .. v
        cb(v)
    end
    bg.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1
            or i.UserInputType == Enum.UserInputType.Touch then
            drag = true
            set(i.Position.X)
        end
    end)
    UIS.InputChanged:Connect(function(i)
        if not drag then return end
        if i.UserInputType == Enum.UserInputType.MouseMovement
            or i.UserInputType == Enum.UserInputType.Touch then
            set(i.Position.X)
        end
    end)
    UIS.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1
            or i.UserInputType == Enum.UserInputType.Touch then
            drag = false
        end
    end)
end
slider("ДИСТАНЦИЯ", 6, 2, 8, standOff, function(v) standOff = v end)
slider("ТЕМП АТАК (сек)", 7, 0.25, 2, rate, function(v) rate = v end)
slider("СКОРОСТЬ СЛЕЖЕНИЯ", 8, 10, 100, followSpeed,
    function(v) followSpeed = v end)

local listTitle = Instance.new("TextLabel", main)
listTitle.LayoutOrder = 9
listTitle.Size = UDim2.new(0.92,0,0,14)
listTitle.BackgroundTransparency = 1
listTitle.Text = "ВЫБЕРИ ЦЕЛЬ:"
listTitle.TextColor3 = Color3.fromRGB(160,160,160)
listTitle.Font = Enum.Font.GothamBold
listTitle.TextSize = 9
listTitle.TextXAlignment = Enum.TextXAlignment.Left

local list = Instance.new("ScrollingFrame", main)
list.LayoutOrder = 10
list.Size = UDim2.new(0.92,0,0,96)
list.BackgroundColor3 = Color3.fromRGB(20,20,20)
list.BorderSizePixel = 0
list.ScrollBarThickness = 3
list.CanvasSize = UDim2.new(0,0,0,0)
pcall(function()
    list.AutomaticCanvasSize = Enum.AutomaticSize.Y
end)
Instance.new("UICorner", list).CornerRadius = UDim.new(0,6)
local ll = Instance.new("UIListLayout", list)
ll.Padding = UDim.new(0,3)
ll.SortOrder = Enum.SortOrder.LayoutOrder

local function refreshList()
    for _, c in pairs(list:GetChildren()) do
        if c:IsA("TextButton") then c:Destroy() end
    end
    local n = 0
    for _, p in pairs(Players:GetPlayers()) do
        if p ~= player then
            n = n + 1
            local b = Instance.new("TextButton", list)
            b.LayoutOrder = n
            b.Size = UDim2.new(1,-6,0,22)
            b.BackgroundColor3 = (target == p) and Accent()
                or Color3.fromRGB(38,38,38)
            b.TextColor3 = (target == p) and Color3.new(0,0,0)
                or Color3.new(1,1,1)
            local tag = Shielded(p) and " [ЩИТ]" or ""
            b.Text = " " .. p.DisplayName .. tag
            b.TextXAlignment = Enum.TextXAlignment.Left
            b.Font = Enum.Font.Gotham
            b.TextSize = 10
            Instance.new("UICorner", b).CornerRadius = UDim.new(0,4)
            b.MouseButton1Click:Connect(function()
                if Shielded(p) then
                    status = "ЦЕЛЬ В WHITELIST"
                    return
                end
                target = p
                refreshList()
            end)
        end
    end
    if n == 0 then
        local b = Instance.new("TextButton", list)
        b.LayoutOrder = 1
        b.Size = UDim2.new(1,-6,0,22)
        b.BackgroundTransparency = 1
        b.Text = " нет игроков"
        b.TextColor3 = Color3.fromRGB(140,140,140)
        b.Font = Enum.Font.Gotham
        b.TextSize = 10
    end
end
refreshList()

onBtn.MouseButton1Click:Connect(function()
    if not enabled then
        if not target then
            status = "ВЫБЕРИ ЦЕЛЬ"
            return
        end
        if Shielded(target) then
            status = "ЦЕЛЬ В WHITELIST"
            return
        end
    end
    enabled = not enabled
    onBtn.Text = enabled and "THREAT: ON" or "THREAT: OFF"
    onBtn.BackgroundColor3 = enabled and Accent()
        or Color3.fromRGB(40,40,40)
    onBtn.TextColor3 = enabled and Color3.new(0,0,0)
        or Color3.new(1,1,1)
end)
camBtn.MouseButton1Click:Connect(function()
    autoCam = not autoCam
    camBtn.Text = autoCam and "КАМЕРА: ON" or "КАМЕРА: OFF"
end)
delBtn.MouseButton1Click:Connect(function()
    enabled = false
    S.dead = true
    if swingTrack then pcall(function() swingTrack:Stop() end) end
    gui:Destroy()
end)

Players.PlayerAdded:Connect(function()
    task.wait(0.4)
    if Alive() then refreshList() end
end)
Players.PlayerRemoving:Connect(function(p)
    if target == p then
        target = nil
        enabled = false
        onBtn.Text = "THREAT: OFF"
        onBtn.BackgroundColor3 = Color3.fromRGB(40,40,40)
        onBtn.TextColor3 = Color3.new(1,1,1)
    end
    task.wait(0.2)
    if Alive() then refreshList() end
end)

player.CharacterAdded:Connect(function()
    swingTrack = nil
    lungeUntil = 0
end)

-- === DRAG / F6 ===
local dragging, dStart, sPos = false, nil, nil
main.InputBegan:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging = true
        dStart = i.Position
        sPos = main.Position
    end
end)
UIS.InputChanged:Connect(function(i)
    if not dragging or not dStart or not sPos then return end
    if i.UserInputType ~= Enum.UserInputType.MouseMovement then
        return
    end
    local d = i.Position - dStart
    main.Position = UDim2.new(sPos.X.Scale, sPos.X.Offset + d.X,
        sPos.Y.Scale, sPos.Y.Offset + d.Y)
end)
UIS.InputEnded:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging = false
    end
end)
UIS.InputBegan:Connect(function(i, gp)
    if gp then return end
    if i.KeyCode == Enum.KeyCode.F6 then
        main.Visible = not main.Visible
    end
end)

-- === ГЛАВНЫЙ ЦИКЛ ===
RunService.Heartbeat:Connect(function()
    if not Alive() then return end
    st.Text = status
    if not enabled then return end
    local ok = pcall(function()
        local now = tick()
        local myChar = player.Character
        if not AliveChar(myChar) then
            status = "Я МЁРТВ"
            return
        end
        if not target or not target.Parent then
            enabled = false
            status = "ЦЕЛЬ УШЛА"
            return
        end
        if Shielded(target) then
            enabled = false
            status = "ЦЕЛЬ В WHITELIST"
            return
        end
        local tChar = target.Character
        if not AliveChar(tChar) then
            status = "ЦЕЛЬ МЕРТВА — ЖДУ"
            return
        end
        local myRoot = myChar:FindFirstChild("HumanoidRootPart")
        local tRoot = tChar:FindFirstChild("HumanoidRootPart")
        if not myRoot or not tRoot then return end
        local myHum = myChar:FindFirstChildOfClass("Humanoid")
        if myHum and myHum.PlatformStand then
            myHum.PlatformStand = false
        end

        -- цикл выпада: шаг вперёд + замах, потом назад
        if now - lastSwing >= rate then
            lastSwing = now
            lungeUntil = now + 0.16
            DoSwing()
        end
        local dist = standOff
        if now < lungeUntil then
            dist = math.max(1.6, standOff * 0.55)
        end

        -- +Z = за спиной цели
        local goal = tRoot.CFrame * CFrame.new(0, 0, dist)
        local face = CFrame.lookAt(goal.Position, tRoot.Position)
        local alpha = math.clamp(followSpeed / 100, 0.06, 0.6)
        myRoot.CFrame = myRoot.CFrame:Lerp(face, alpha)
        myRoot.AssemblyLinearVelocity = Vector3.new(0,
            myRoot.AssemblyLinearVelocity.Y, 0)

        if autoCam then
            local cam = workspace.CurrentCamera
            if cam then
                local look = CFrame.lookAt(cam.CFrame.Position,
                    tRoot.Position)
                cam.CFrame = cam.CFrame:Lerp(look, 0.15)
            end
        end

        local d = (myRoot.Position - tRoot.Position).Magnitude
        status = string.format("ЗА СПИНОЙ %s  d=%.1f",
            target.DisplayName, d)
    end)
    if not ok then
        status = "ERR (см. консоль)"
    end
end)

-- === СИНХРОНИЗАЦИЯ ТЕМЫ ===
task.spawn(function()
    while Alive() and gui.Parent do
        task.wait(0.5)
        stroke.Color = Accent()
        title.TextColor3 = Accent()
        uiScale.Scale = math.clamp(
            tonumber(Set("UIScale",100)) or 100, 80, 130) / 100
        main.BackgroundTransparency =
            math.clamp(0.05 + OpOff(), 0, 1)
    end
end)
