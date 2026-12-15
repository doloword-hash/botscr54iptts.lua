local SCRIPT_VERSION = "6.0"
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local CoreGui = game:GetService("CoreGui")
local HttpService = game:GetService("HttpService")
local ok, VRS = pcall(function() return game:GetService("VirtualInputManager") end)
if not ok then VRS = nil end

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local mouse = player:GetMouse()
local Player = player

if not getgenv then
    pcall(function() getgenv = function() return _G end end)
end
if getgenv then
    if getgenv().OldPos == nil then getgenv().OldPos = nil end
    if getgenv().FPDH == nil then
        pcall(function() getgenv().FPDH = workspace.FallenPartsDestroyHeight end)
    end
end

local FlingActive = false
local flingBusy = false            -- реально идёт флинг прямо сейчас
local currentFlingTarget = nil     -- кого флингуем (anti-fling его пропускает)

-- [SESSION GUARD]
local SESSION = {dead = false}
pcall(function()
    local old = getgenv().NORMALNIY_SESSION
    if old and type(old) == "table" then old.dead = true end
    getgenv().NORMALNIY_SESSION = SESSION
end)
local function Alive() return not SESSION.dead end

pcall(function()
    for _, v in pairs(Lighting:GetChildren()) do
        if v.Name == "NormalniyRealisticShaders" or v.Name == "NormalniyMenuBlur" then v:Destroy() end
    end
end)

-- [SAVE SYSTEM]
local toggleRegistry = {}
local keybindRegistry = {}
local sliderRegistry = {}
local dropdownRegistry = {}
local accentRegistry = {}
local bgRegistry = {}
local SAVE_FILE = "normalniy_mm2_v4_0_settings.json"
local OLD_SAVE_FILES = {"normalniy_mm2_v5_5_settings.json", "xeno_v5_settings.json"}
local SAVE_TOGGLE_FILE = "normalniy_mm2_save_enabled.txt"

local function LoadSaveEnabled()
    local okLoad, result = pcall(function()
        if readfile and isfile and isfile(SAVE_TOGGLE_FILE) then
            local content = readfile(SAVE_TOGGLE_FILE)
            content = content and content:gsub("%s+", "") or ""
            return content == "true"
        end
    end)
    if okLoad and type(result) == "boolean" then return result end
    return true
end
local initialSaveEnabled = LoadSaveEnabled()

local defaultSettings = {
    ESP_Murderer = false, ESP_Sheriff = false, ESP_Innocent = false, ESP_Gun = false,
    Tracers = false, Chams = false, Fullbright = false, AlwaysDay = false, AlwaysNight = false,
    FOV = 70, RealisticShaders = false, ShaderIntensity = 1, SaveSettings = initialSaveEnabled,
    Fling = false, FlingSheriff = false, FlingMurderer = false, FlingMurdererIfDied = false,
    FlingDirection = "Down", FlingSpeed = 500,
    GunAimbot = false, AimbotSmooth = 10, AimbotFOV = 360, AutoShoot = false,
    AutoGrabGun = false, AllowRelativeMouse = false, MurdererAura = false, KillAuraRange = 20,
    HitboxExpander = false, SpeedHack = false, SpeedValue = 25, InfJump = false, Noclip = false,
    Fly = false, FlySpeed = 50, Spin = false, AntiFling = false, CtrlClickTP = false,
    AutoFarmCoins = false, AutoFarmSpeed = 120, RemoveDoors = false, WaterWalk = false,
    SheriffAutoKill = false, Tornado = false, TornadoIntensity = 1, TornadoRadius = 15,
    ChatSpam = false, SpamText = "NORMALNIY MM2 V4.0 dominates this server!",
    FakeLag = false, FakeLagIntensity = 0.3,
    PartBuilder = false, PartClickSpawn = false, PartCollide = true, PartAnchored = true,
    PartType = "Block", PartColor = "Red", PartMaterial = "Plastic", PartSize = 4, PartTransparency = 0,
    AccentColor = "Green", UIScale = 100, UIOpacity = 95, MenuBlur = false, Notifications = true,
}

local function WipeSaveFiles()
    pcall(function()
        if delfile and isfile then
            if isfile(SAVE_FILE) then delfile(SAVE_FILE) end
            for _, f in pairs(OLD_SAVE_FILES) do
                if isfile(f) then delfile(f) end
            end
        end
    end)
end

local function LoadSettings()
    local success, result = pcall(function()
        if readfile and isfile then
            if isfile(SAVE_FILE) then
                local data = HttpService:JSONDecode(readfile(SAVE_FILE))
                if type(data) == "table" and data.version == SCRIPT_VERSION then return data end
                WipeSaveFiles()
                return nil
            end
            for _, f in pairs(OLD_SAVE_FILES) do
                if isfile(f) then WipeSaveFiles() return nil end
            end
        end
    end)
    if success and type(result) == "table" then return result end
    return {}
end

local savedData = LoadSettings()
_G.XenoV5 = {}
for key, value in pairs(defaultSettings) do
    if savedData[key] ~= nil then _G.XenoV5[key] = savedData[key] else _G.XenoV5[key] = value end
end
_G.XenoV5.SaveSettings = initialSaveEnabled
_G.IsTeleporting = false

local function SaveSettings(force)
    if not force and not _G.XenoV5.SaveSettings then return end
    pcall(function()
        if writefile then
            local data = {}
            for key, _ in pairs(defaultSettings) do data[key] = _G.XenoV5[key] end
            data.version = SCRIPT_VERSION
            data.keybinds = {}
            for _, entry in pairs(keybindRegistry) do
                if entry.id and entry.key then data.keybinds[entry.id] = {key = entry.key.Name} end
            end
            writefile(SAVE_FILE, HttpService:JSONEncode(data))
        end
    end)
end

local saveDebounce = false
local function RequestSave()
    if saveDebounce then return end
    saveDebounce = true
    task.delay(0.5, function()
        saveDebounce = false
        SaveSettings(false)
    end)
end

local function SaveSettingsToggleFile(state)
    pcall(function()
        if writefile then writefile(SAVE_TOGGLE_FILE, state and "true" or "false") end
    end)
end

-- [UI THEME HELPERS]
local ACCENT_COLORS = {
    Green = Color3.fromRGB(0, 255, 128), Blue = Color3.fromRGB(0, 150, 255),
    Red = Color3.fromRGB(255, 70, 70), Purple = Color3.fromRGB(170, 80, 255),
    Orange = Color3.fromRGB(255, 150, 0), Cyan = Color3.fromRGB(0, 230, 230),
    Pink = Color3.fromRGB(255, 90, 170),
}
local function GetAccent()
    return ACCENT_COLORS[_G.XenoV5.AccentColor or "Green"] or ACCENT_COLORS.Green
end
local function RegisterAccent(inst, prop) table.insert(accentRegistry, {inst = inst, prop = prop}) end
local function RegisterBG(inst, base) table.insert(bgRegistry, {inst = inst, base = base}) end

local pages = {}
local function RefreshTabColors()
    for _, p in pairs(pages) do
        if p.Page and p.Page.Visible then
            p.Btn.TextColor3 = GetAccent()
            p.Btn.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
        else
            p.Btn.TextColor3 = Color3.fromRGB(180, 180, 180)
            p.Btn.BackgroundColor3 = Color3.fromRGB(18, 18, 18)
        end
    end
end

local function UpdateToggleVisual(flag, state)
    pcall(function()
        for _, data in pairs(toggleRegistry) do
            if data.flag == flag then
                TweenService:Create(data.circle, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                    Position = state and UDim2.new(1, -18, 0.5, -8) or UDim2.new(0, 2, 0.5, -8)
                }):Play()
                TweenService:Create(data.btn, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                    BackgroundColor3 = state and GetAccent() or Color3.fromRGB(50, 50, 50)
                }):Play()
            end
        end
    end)
end

local function ApplyAccent()
    local col = GetAccent()
    for _, entry in pairs(accentRegistry) do
        pcall(function() entry.inst[entry.prop] = col end)
    end
    for _, data in pairs(toggleRegistry) do UpdateToggleVisual(data.flag, _G.XenoV5[data.flag]) end
    RefreshTabColors()
end

local function ApplyOpacity()
    local op = math.clamp(_G.XenoV5.UIOpacity or 95, 10, 100) / 100
    for _, entry in pairs(bgRegistry) do
        pcall(function()
            entry.inst.BackgroundTransparency = math.clamp(entry.base + (1 - op), 0, 1)
        end)
    end
end

local uiScaleInstance = nil
local function ApplyScale()
    if uiScaleInstance then
        uiScaleInstance.Scale = math.clamp(_G.XenoV5.UIScale or 100, 80, 130) / 100
    end
end

local menuBlur = nil
local function ApplyBlur(state)
    if state then
        if not menuBlur then
            menuBlur = Instance.new("BlurEffect")
            menuBlur.Name = "NormalniyMenuBlur"
            menuBlur.Size = 18
            menuBlur.Parent = Lighting
        end
    else
        if menuBlur then menuBlur:Destroy() menuBlur = nil end
    end
end

-- [CLICK / MOUSE]
local function GetScreenCenter()
    if not camera then return Vector2.new(0, 0) end
    return Vector2.new(camera.ViewportSize.X / 2, camera.ViewportSize.Y / 2)
end

local function MoveMouseToAbs(x, y)
    pcall(function()
        if camera then
            local vp = camera.ViewportSize
            x = math.clamp(x, 0, vp.X)
            y = math.clamp(y, 0, vp.Y)
        end
        x = math.floor(x + 0.5)
        y = math.floor(y + 0.5)
        if mousemoveabs then mousemoveabs(x, y) return end
        if setmouseposition then setmouseposition(x, y) return end
        if VRS and VRS.SendMouseMoveEvent then VRS:SendMouseMoveEvent(x, y, game) return end
        if _G.XenoV5.AllowRelativeMouse and mousemoverel then
            local cur = UserInputService:GetMouseLocation()
            mousemoverel(x - cur.X, y - cur.Y)
        end
    end)
end

local function TryActivateTool()
    pcall(function()
        local char = player.Character
        if not char then return end
        local tool = char:FindFirstChildOfClass("Tool")
        if tool then tool:Activate() end
    end)
end

local function DoMouseClickAt(x, y)
    pcall(function()
        if x and y then MoveMouseToAbs(x, y) end
        if mouse1click then mouse1click() return end
        if mouse1press and mouse1release then
            mouse1press()
            task.delay(0.03, function() pcall(function() mouse1release() end) end)
            return
        end
        if VRS and VRS.SendMouseButtonEvent then
            local clickX = x or mouse.X
            local clickY = y or mouse.Y
            if camera then
                local vp = camera.ViewportSize
                clickX = math.clamp(clickX, 0, vp.X)
                clickY = math.clamp(clickY, 0, vp.Y)
            end
            clickX = math.floor(clickX + 0.5)
            clickY = math.floor(clickY + 0.5)
            VRS:SendMouseButtonEvent(clickX, clickY, 0, true, game, 0)
            task.delay(0.03, function()
                pcall(function() VRS:SendMouseButtonEvent(clickX, clickY, 0, false, game, 0) end)
            end)
            return
        end
        TryActivateTool()
    end)
end

-- [NOTIFY]
local origAmbient = Lighting.Ambient
local origBrightness = Lighting.Brightness
local function Notify(title, text, duration)
    if _G.XenoV5 and _G.XenoV5.Notifications == false then return end
    pcall(function()
        game.StarterGui:SetCore("SendNotification", {
            Title = "🔥 " .. title,
            Text = text,
            Duration = duration or 3,
            Icon = "rbxassetid://6023426923"
        })
    end)
end

-- [REALISTIC SHADERS]
local shaderFolder = nil
local shaderOriginals = nil
local function SetLightingProperty(prop, value)
    pcall(function() Lighting[prop] = value end)
end

local function ApplyRealisticShaders()
    if shaderFolder then shaderFolder:Destroy() shaderFolder = nil end
    pcall(function()
        for _, v in pairs(Lighting:GetChildren()) do
            if v.Name == "NormalniyRealisticShaders" then v:Destroy() end
        end
    end)
    if not shaderOriginals then
        shaderOriginals = {
            Technology = Lighting.Technology, ClockTime = Lighting.ClockTime,
            GeographicLatitude = Lighting.GeographicLatitude, Ambient = Lighting.Ambient,
            OutdoorAmbient = Lighting.OutdoorAmbient, Brightness = Lighting.Brightness,
            GlobalShadows = Lighting.GlobalShadows,
            EnvironmentDiffuseScale = Lighting.EnvironmentDiffuseScale,
            EnvironmentSpecularScale = Lighting.EnvironmentSpecularScale,
            ShadowSoftness = Lighting.ShadowSoftness, FogStart = Lighting.FogStart,
            FogEnd = Lighting.FogEnd, FogColor = Lighting.FogColor,
            ColorShift_Top = Lighting.ColorShift_Top, ColorShift_Bottom = Lighting.ColorShift_Bottom
        }
    end
    shaderFolder = Instance.new("Folder")
    shaderFolder.Name = "NormalniyRealisticShaders"
    shaderFolder.Parent = Lighting
    pcall(function() Lighting.Technology = Enum.Technology.Future end)
    local k = math.clamp(_G.XenoV5.ShaderIntensity or 1, 0.1, 2)
    SetLightingProperty("ClockTime", 5.65)
    SetLightingProperty("GeographicLatitude", 35)
    SetLightingProperty("GlobalShadows", true)
    SetLightingProperty("Brightness", 1.2 + 0.35 * k)
    SetLightingProperty("Ambient", Color3.fromRGB(22, 26, 38):Lerp(Color3.fromRGB(45, 50, 65), (k - 1) * 0.5 + 0.5))
    SetLightingProperty("OutdoorAmbient", Color3.fromRGB(26, 36, 58):Lerp(Color3.fromRGB(50, 62, 90), (k - 1) * 0.5 + 0.5))
    SetLightingProperty("EnvironmentDiffuseScale", 0.65 * k)
    SetLightingProperty("EnvironmentSpecularScale", 0.45 * k)
    SetLightingProperty("ShadowSoftness", 0.35 * k)
    SetLightingProperty("FogStart", 0)
    SetLightingProperty("FogEnd", 1800 + 900 * k)
    SetLightingProperty("FogColor", Color3.fromRGB(18, 22, 30))
    SetLightingProperty("ColorShift_Top", Color3.fromRGB(70, 90, 150))
    SetLightingProperty("ColorShift_Bottom", Color3.fromRGB(255, 110, 40))
    local sky = Instance.new("Sky")
    sky.Name = "RealisticSky"
    pcall(function()
        sky.StarCount = math.floor(2000 * k)
        sky.MoonAngularSize = 12
        sky.SunAngularSize = 6
        sky.CelestialBodiesShown = true
    end)
    sky.Parent = shaderFolder
    local atmosphere = Instance.new("Atmosphere")
    atmosphere.Name = "RealisticAtmosphere"
    atmosphere.Density = 0.45 * k
    atmosphere.Offset = 0.12
    atmosphere.Color = Color3.fromRGB(135, 150, 190)
    atmosphere.Decay = Color3.fromRGB(68, 78, 105)
    atmosphere.Glare = 0.45 * k
    atmosphere.Haze = 3.5 * k
    atmosphere.Parent = shaderFolder
    local cc = Instance.new("ColorCorrectionEffect")
    cc.Name = "RealisticColorCorrection"
    cc.Contrast = 0.22 * k
    cc.Saturation = 0.14 * k
    cc.Brightness = -0.02 * k
    cc.TintColor = Color3.fromRGB(240, 244, 255)
    cc.Enabled = true
    cc.Parent = shaderFolder
    local bloom = Instance.new("BloomEffect")
    bloom.Name = "RealisticBloom"
    bloom.Intensity = 0.35 * k
    bloom.Size = 24
    bloom.Threshold = 2.2
    bloom.Parent = shaderFolder
    local sunRays = Instance.new("SunRaysEffect")
    sunRays.Name = "RealisticSunRays"
    sunRays.Intensity = 0.12 * k
    sunRays.Spread = 0.8
    sunRays.Parent = shaderFolder
    local dof = Instance.new("DepthOfFieldEffect")
    dof.Name = "RealisticDepthOfField"
    dof.FarIntensity = 0.08 * k
    dof.FocusDistance = 30
    dof.InFocusRadius = 22
    dof.NearIntensity = 0.05 * k
    dof.Parent = shaderFolder
end

local function RemoveRealisticShaders()
    if shaderFolder then shaderFolder:Destroy() shaderFolder = nil end
    if shaderOriginals then
        for prop, value in pairs(shaderOriginals) do SetLightingProperty(prop, value) end
        shaderOriginals = nil
    end
    if _G.XenoV5.Fullbright then
        Lighting.Ambient = Color3.new(1, 1, 1)
        Lighting.Brightness = 2
    end
end
if _G.XenoV5.RealisticShaders then ApplyRealisticShaders() end

-- [GUI BASE]
local uiName = "NormalniyMM2V4_0"
for _, name in pairs({"XenoV5_Titan_Pro", "NormalniyMM2V5_5", "NormalniyMM2V4_0"}) do
    if CoreGui:FindFirstChild(name) then CoreGui[name]:Destroy() end
    if player.PlayerGui:FindFirstChild(name) then player.PlayerGui[name]:Destroy() end
end
local screenGui = Instance.new("ScreenGui")
screenGui.Name = uiName
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
local success = pcall(function() screenGui.Parent = CoreGui end)
if not success then screenGui.Parent = player.PlayerGui end

local main = Instance.new("Frame", screenGui)
main.Size = UDim2.new(0, 700, 0, 500)
main.Position = UDim2.new(0.5, -350, 0.5, -250)
main.BackgroundColor3 = Color3.fromRGB(8, 8, 8)
main.BackgroundTransparency = 0.1
main.BorderSizePixel = 0
main.ClipsDescendants = true
Instance.new("UICorner", main).CornerRadius = UDim.new(0, 12)
RegisterBG(main, 0.1)
uiScaleInstance = Instance.new("UIScale", main)
local stroke = Instance.new("UIStroke", main)
stroke.Color = GetAccent()
stroke.Thickness = 2
stroke.Transparency = 0.15
RegisterAccent(stroke, "Color")

local topBar = Instance.new("Frame", main)
topBar.Size = UDim2.new(1, 0, 0, 38)
topBar.BackgroundColor3 = Color3.fromRGB(15, 15, 15)
topBar.BackgroundTransparency = 0.15
Instance.new("UICorner", topBar).CornerRadius = UDim.new(0, 12)
RegisterBG(topBar, 0.15)
local topGrad = Instance.new("UIGradient", topBar)
topGrad.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(160, 160, 160))
topGrad.Rotation = 90

local title = Instance.new("TextLabel", topBar)
title.Size = UDim2.new(1, -50, 1, 0)
title.Position = UDim2.new(0, 15, 0, 0)
title.BackgroundTransparency = 1
title.Text = "NORMALNIY MM2 V" .. SCRIPT_VERSION
title.TextColor3 = GetAccent()
title.Font = Enum.Font.GothamBlack
title.TextSize = 15
title.TextXAlignment = Enum.TextXAlignment.Left
RegisterAccent(title, "TextColor3")

local dragging, dragInput, dragStart, startPos
topBar.InputBegan:Connect(function(input)
    if not Alive() then return end
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging = true
        dragStart = input.Position
        startPos = main.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then dragging = false end
        end)
    end
end)
topBar.InputChanged:Connect(function(input)
    if not Alive() then return end
    if input.UserInputType == Enum.UserInputType.MouseMovement then dragInput = input end
end)
UserInputService.InputChanged:Connect(function(input)
    if not Alive() then return end
    if input == dragInput and dragging then
        local delta = input.Position - dragStart
        main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end
end)

local closeBtn = Instance.new("TextButton", topBar)
closeBtn.Size = UDim2.new(0, 38, 0, 38)
closeBtn.Position = UDim2.new(1, -38, 0, 0)
closeBtn.BackgroundTransparency = 1
closeBtn.Text = ""
local closeIcon = Instance.new("ImageLabel", closeBtn)
closeIcon.Size = UDim2.new(0, 20, 0, 20)
closeIcon.Position = UDim2.new(0.5, -10, 0.5, -10)
closeIcon.BackgroundTransparency = 1
closeIcon.Image = "rbxassetid://5198838744"
closeIcon.ImageColor3 = Color3.fromRGB(255, 80, 80)
closeBtn.MouseButton1Click:Connect(function()
    if not Alive() then return end
    SaveSettings(false)
    screenGui:Destroy()
end)

local sidebar = Instance.new("Frame", main)
sidebar.Size = UDim2.new(0, 160, 1, -38)
sidebar.Position = UDim2.new(0, 0, 0, 38)
sidebar.BackgroundColor3 = Color3.fromRGB(12, 12, 12)
sidebar.BackgroundTransparency = 0.2
sidebar.BorderSizePixel = 0
RegisterBG(sidebar, 0.2)
local content = Instance.new("Frame", main)
content.Size = UDim2.new(1, -160, 1, -38)
content.Position = UDim2.new(0, 160, 0, 38)
content.BackgroundTransparency = 1
local tabLayout = Instance.new("UIListLayout", sidebar)
tabLayout.SortOrder = Enum.SortOrder.LayoutOrder
tabLayout.Padding = UDim.new(0, 2)

-- [FIX #1: LAYOUT ORDER] чтобы секции и элементы не перемешивались
local layoutOrderCounters = setmetatable({}, {__mode = "k"})
local function NextOrder(parent)
    local n = (layoutOrderCounters[parent] or 0) + 1
    layoutOrderCounters[parent] = n
    return n
end

-- [TOGGLE / KEYBIND CORE]
local activeBinding = nil
local function SetFlag(flag, value, save)
    if not Alive() then return end
    if _G.XenoV5[flag] == value then return end
    _G.XenoV5[flag] = value
    UpdateToggleVisual(flag, value)
    for _, data in pairs(toggleRegistry) do
        if data.flag == flag and data.callback then pcall(data.callback, value) end
    end
    if save ~= false then RequestSave() end
end

local function UpdateKeybindText(entry)
    pcall(function()
        if entry and entry.btn then
            entry.btn.Text = entry.key and ("[" .. entry.key.Name .. "]") or "[ None ]"
        end
    end)
end

local function StartBinding(entry)
    if activeBinding then UpdateKeybindText(activeBinding) end
    activeBinding = entry
    pcall(function()
        entry.btn.Text = "[ Press ]"
        entry.btn.BackgroundColor3 = Color3.fromRGB(0, 200, 100)
    end)
end

local function CancelBinding(entry)
    activeBinding = nil
    pcall(function() entry.btn.BackgroundColor3 = Color3.fromRGB(18, 18, 18) end)
    UpdateKeybindText(entry)
end

UserInputService.InputBegan:Connect(function(input, gp)
    if not Alive() then return end
    if gp then return end
    local focused = nil
    pcall(function() focused = UserInputService:GetFocusedTextBox() end)
    if focused then return end
    if activeBinding then
        if input.UserInputType == Enum.UserInputType.Keyboard then
            local entry = activeBinding
            local key = input.KeyCode
            if key == Enum.KeyCode.Escape then
                CancelBinding(entry)
            elseif key == Enum.KeyCode.Backspace then
                entry.key = nil
                activeBinding = nil
                pcall(function() entry.btn.BackgroundColor3 = Color3.fromRGB(18, 18, 18) end)
                UpdateKeybindText(entry)
                RequestSave()
            elseif key ~= Enum.KeyCode.Unknown then
                for _, other in pairs(keybindRegistry) do
                    if other ~= entry and other.key == key then
                        other.key = nil
                        UpdateKeybindText(other)
                    end
                end
                entry.key = key
                activeBinding = nil
                pcall(function() entry.btn.BackgroundColor3 = Color3.fromRGB(18, 18, 18) end)
                UpdateKeybindText(entry)
                RequestSave()
            end
        elseif input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.MouseButton2 then
            CancelBinding(activeBinding)
        end
        return
    end
    local keyHandled = false
    if input.UserInputType == Enum.UserInputType.Keyboard then
        for _, entry in pairs(keybindRegistry) do
            if entry.key and input.KeyCode == entry.key then
                keyHandled = true
                if entry.type == "toggle" then
                    SetFlag(entry.flag, not _G.XenoV5[entry.flag])
                elseif entry.type == "action" and entry.callback then
                    pcall(entry.callback)
                end
            end
        end
    end
    if not keyHandled then
        if input.KeyCode == Enum.KeyCode.RightShift or input.KeyCode == Enum.KeyCode.F4 then
            main.Visible = not main.Visible
        end
    end
    if input.KeyCode == Enum.KeyCode.Space and _G.XenoV5.InfJump then
        if player.Character and player.Character:FindFirstChild("Humanoid") then
            player.Character.Humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
        end
    end
end)

-- [UI FUNCTIONS]
local sectionContainers = {}
local function CreateTab(name, icon)
    local btn = Instance.new("TextButton", sidebar)
    btn.LayoutOrder = NextOrder(sidebar)
    btn.Size = UDim2.new(1, -8, 0, 32)
    btn.Position = UDim2.new(0, 4, 0, 0)
    btn.BackgroundColor3 = Color3.fromRGB(18, 18, 18)
    btn.BackgroundTransparency = 0.1
    btn.Text = "  " .. icon .. "  " .. name
    btn.TextColor3 = Color3.fromRGB(180, 180, 180)
    btn.Font = Enum.Font.GothamSemibold
    btn.TextSize = 12
    btn.TextXAlignment = Enum.TextXAlignment.Left
    btn.BorderSizePixel = 0
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
    local page = Instance.new("ScrollingFrame", content)
    page.Size = UDim2.new(1, 0, 1, 0)
    page.BackgroundTransparency = 1
    page.Visible = false
    page.ScrollBarThickness = 3
    page.ScrollBarImageColor3 = GetAccent()
    RegisterAccent(page, "ScrollBarImageColor3")
    page.CanvasSize = UDim2.new(0, 0, 0, 0)
    pcall(function() page.AutomaticCanvasSize = Enum.AutomaticSize.Y end)
    local layout = Instance.new("UIListLayout", page)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Padding = UDim.new(0, 8)
    layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    local pad = Instance.new("UIPadding", page)
    pad.PaddingTop = UDim.new(0, 14)
    pad.PaddingBottom = UDim.new(0, 14)
    pad.PaddingLeft = UDim.new(0, 6)
    pad.PaddingRight = UDim.new(0, 6)
    btn.MouseButton1Click:Connect(function()
        if not Alive() then return end
        for _, p in pairs(pages) do p.Page.Visible = false end
        page.Visible = true
        RefreshTabColors()
    end)
    table.insert(pages, {Btn = btn, Page = page, Name = name})
    return page
end

local function CreateSection(parent, text)
    local header = Instance.new("TextButton", parent)
    header.LayoutOrder = NextOrder(parent)
    header.Size = UDim2.new(0.95, 0, 0, 26)
    header.BackgroundTransparency = 1
    header.Text = "▼  ◈  " .. text:upper() .. " ◈"
    header.TextColor3 = GetAccent()
    header.Font = Enum.Font.GothamBlack
    header.TextSize = 11
    header.TextXAlignment = Enum.TextXAlignment.Left
    RegisterAccent(header, "TextColor3")
    local container = Instance.new("Frame", parent)
    container.LayoutOrder = NextOrder(parent)
    container.Size = UDim2.new(0.95, 0, 0, 0)
    container.BackgroundTransparency = 1
    pcall(function() container.AutomaticSize = Enum.AutomaticSize.Y end)
    local lay = Instance.new("UIListLayout", container)
    lay.Padding = UDim.new(0, 6)
    lay.SortOrder = Enum.SortOrder.LayoutOrder
    sectionContainers[parent] = container
    local open = true
    header.MouseButton1Click:Connect(function()
        if not Alive() then return end
        open = not open
        container.Visible = open
        header.Text = (open and "▼  ◈  " or "▶  ◈  ") .. text:upper() .. " ◈"
    end)
end

local function GetHost(parent) return sectionContainers[parent] or parent end

local function CreateToggle(parent, text, flag, callback)
    if _G.XenoV5[flag] == nil then _G.XenoV5[flag] = false end
    local host = GetHost(parent)
    local ws = (host == parent) and 0.95 or 1
    local frame = Instance.new("Frame", host)
    frame.LayoutOrder = NextOrder(host)
    frame.Size = UDim2.new(ws, 0, 0, 40)
    frame.BackgroundColor3 = Color3.fromRGB(22, 22, 22)
    frame.BackgroundTransparency = 0.05
    frame.BorderSizePixel = 0
    Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 8)
    RegisterBG(frame, 0.05)
    local label = Instance.new("TextLabel", frame)
    label.Size = UDim2.new(1, -200, 1, 0)
    label.Position = UDim2.new(0, 12, 0, 0)
    label.BackgroundTransparency = 1
    label.Text = text
    label.TextColor3 = Color3.new(0.95, 0.95, 0.95)
    label.Font = Enum.Font.Gotham
    label.TextSize = 12
    label.TextXAlignment = Enum.TextXAlignment.Left
    local keybindBtn = Instance.new("TextButton", frame)
    keybindBtn.Size = UDim2.new(0, 85, 0, 24)
    keybindBtn.Position = UDim2.new(1, -145, 0.5, -12)
    keybindBtn.BackgroundColor3 = Color3.fromRGB(18, 18, 18)
    keybindBtn.Text = "[ None ]"
    keybindBtn.TextColor3 = Color3.fromRGB(180, 180, 180)
    keybindBtn.Font = Enum.Font.GothamBold
    keybindBtn.TextSize = 10
    keybindBtn.BorderSizePixel = 0
    Instance.new("UICorner", keybindBtn).CornerRadius = UDim.new(0, 5)
    local btn = Instance.new("TextButton", frame)
    btn.Size = UDim2.new(0, 44, 0, 22)
    btn.Position = UDim2.new(1, -52, 0.5, -11)
    btn.BackgroundColor3 = _G.XenoV5[flag] and GetAccent() or Color3.fromRGB(50, 50, 50)
    btn.Text = ""
    Instance.new("UICorner", btn).CornerRadius = UDim.new(1, 0)
    local circle = Instance.new("Frame", btn)
    circle.Size = UDim2.new(0, 18, 0, 18)
    circle.Position = _G.XenoV5[flag] and UDim2.new(1, -20, 0.5, -9) or UDim2.new(0, 2, 0.5, -9)
    circle.BackgroundColor3 = Color3.new(1, 1, 1)
    Instance.new("UICorner", circle).CornerRadius = UDim.new(1, 0)
    local id = "toggle_" .. flag
    local keyEntry = {type = "toggle", flag = flag, id = id, key = nil, btn = keybindBtn}
    if savedData.keybinds and savedData.keybinds[id] then
        local savedBind = savedData.keybinds[id]
        if savedBind.key then
            pcall(function() keyEntry.key = Enum.KeyCode[savedBind.key] end)
        end
    end
    table.insert(keybindRegistry, keyEntry)
    table.insert(toggleRegistry, {flag = flag, btn = btn, circle = circle, callback = callback})
    keybindBtn.MouseButton1Click:Connect(function()
        if not Alive() then return end
        StartBinding(keyEntry)
    end)
    btn.MouseButton1Click:Connect(function()
        if not Alive() then return end
        SetFlag(flag, not _G.XenoV5[flag])
    end)
    UpdateToggleVisual(flag, _G.XenoV5[flag])
    UpdateKeybindText(keyEntry)
    return frame
end

local function CreateButton(parent, text, callback)
    local host = GetHost(parent)
    local ws = (host == parent) and 0.95 or 1
    local btn = Instance.new("TextButton", host)
    btn.LayoutOrder = NextOrder(host)
    btn.Size = UDim2.new(ws, 0, 0, 38)
    btn.BackgroundColor3 = Color3.fromRGB(28, 28, 28)
    btn.BackgroundTransparency = 0.05
    btn.Text = "   " .. text
    btn.TextColor3 = Color3.new(0.95, 0.95, 0.95)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 12
    btn.BorderSizePixel = 0
    btn.TextXAlignment = Enum.TextXAlignment.Left
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
    RegisterBG(btn, 0.05)
    local keybindBtn = Instance.new("TextButton", btn)
    keybindBtn.Size = UDim2.new(0, 85, 0, 24)
    keybindBtn.Position = UDim2.new(1, -95, 0.5, -12)
    keybindBtn.BackgroundColor3 = Color3.fromRGB(18, 18, 18)
    keybindBtn.Text = "[ None ]"
    keybindBtn.TextColor3 = Color3.fromRGB(180, 180, 180)
    keybindBtn.Font = Enum.Font.GothamBold
    keybindBtn.TextSize = 10
    keybindBtn.BorderSizePixel = 0
    keybindBtn.ZIndex = 2
    keybindBtn.Active = true
    Instance.new("UICorner", keybindBtn).CornerRadius = UDim.new(0, 5)
    local id = "button_" .. text
    local keyEntry = {type = "action", callback = callback, id = id, key = nil, btn = keybindBtn}
    if savedData.keybinds and savedData.keybinds[id] then
        local savedBind = savedData.keybinds[id]
        if savedBind.key then
            pcall(function() keyEntry.key = Enum.KeyCode[savedBind.key] end)
        end
    end
    table.insert(keybindRegistry, keyEntry)
    keybindBtn.MouseButton1Click:Connect(function()
        if not Alive() then return end
        StartBinding(keyEntry)
    end)
    btn.MouseButton1Click:Connect(function()
        if not Alive() then return end
        if callback then pcall(callback) end
    end)
    UpdateKeybindText(keyEntry)
    return btn
end

local function CreateSlider(parent, text, flag, min, max, default, decimals, callback)
    decimals = decimals or 0
    if _G.XenoV5[flag] == nil then _G.XenoV5[flag] = default end
    local step = 1 / math.pow(10, decimals)
    local function fmt(v) return string.format("%." .. decimals .. "f", v) end
    local host = GetHost(parent)
    local ws = (host == parent) and 0.95 or 1
    local frame = Instance.new("Frame", host)
    frame.LayoutOrder = NextOrder(host)
    frame.Size = UDim2.new(ws, 0, 0, 46)
    frame.BackgroundColor3 = Color3.fromRGB(22, 22, 22)
    frame.BackgroundTransparency = 0.05
    frame.BorderSizePixel = 0
    Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 8)
    RegisterBG(frame, 0.05)
    local label = Instance.new("TextLabel", frame)
    label.Size = UDim2.new(1, -75, 0, 20)
    label.Position = UDim2.new(0, 10, 0, 4)
    label.BackgroundTransparency = 1
    label.Text = text
    label.TextColor3 = Color3.new(0.95, 0.95, 0.95)
    label.Font = Enum.Font.Gotham
    label.TextSize = 12
    label.TextXAlignment = Enum.TextXAlignment.Left
    local valLabel = Instance.new("TextLabel", frame)
    valLabel.Size = UDim2.new(0, 65, 0, 20)
    valLabel.Position = UDim2.new(1, -70, 0, 4)
    valLabel.BackgroundTransparency = 1
    valLabel.Text = fmt(_G.XenoV5[flag])
    valLabel.TextColor3 = GetAccent()
    valLabel.Font = Enum.Font.GothamBold
    valLabel.TextSize = 12
    RegisterAccent(valLabel, "TextColor3")
    local sliderBg = Instance.new("TextButton", frame)
    sliderBg.Size = UDim2.new(1, -22, 0, 12)
    sliderBg.Position = UDim2.new(0, 11, 1, -18)
    sliderBg.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
    sliderBg.BorderSizePixel = 0
    sliderBg.Text = ""
    sliderBg.AutoButtonColor = false
    Instance.new("UICorner", sliderBg).CornerRadius = UDim.new(1, 0)
    local fill = Instance.new("Frame", sliderBg)
    fill.Size = UDim2.new(0, 0, 1, 0)
    fill.BackgroundColor3 = GetAccent()
    fill.BorderSizePixel = 0
    Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)
    RegisterAccent(fill, "BackgroundColor3")
    local knob = Instance.new("Frame", sliderBg)
    knob.Size = UDim2.new(0, 16, 0, 16)
    knob.BackgroundColor3 = Color3.new(1, 1, 1)
    knob.BorderSizePixel = 0
    knob.Position = UDim2.new(0, -8, 0.5, -8)
    Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)
    local draggingSlider = false
    local function updateVisual()
        local val = _G.XenoV5[flag] or default
        local ratio = 0
        if max ~= min then ratio = (val - min) / (max - min) end
        ratio = math.clamp(ratio, 0, 1)
        fill.Size = UDim2.new(ratio, 0, 1, 0)
        knob.Position = UDim2.new(ratio, -8, 0.5, -8)
        valLabel.Text = fmt(val)
    end
    local function setInput(x)
        local absPos = sliderBg.AbsolutePosition.X
        local absSize = sliderBg.AbsoluteSize.X
        if absSize <= 0 then return end
        local ratio = math.clamp((x - absPos) / absSize, 0, 1)
        local raw = min + ((max - min) * ratio)
        local newVal = math.floor(raw / step + 0.5) * step
        _G.XenoV5[flag] = newVal
        updateVisual()
        if callback then pcall(callback, newVal) end
    end
    sliderBg.InputBegan:Connect(function(input)
        if not Alive() then return end
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            draggingSlider = true
            setInput(input.Position.X)
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if not Alive() then return end
        if draggingSlider and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            setInput(input.Position.X)
        end
    end)
    UserInputService.InputEnded:Connect(function(input)
        if not Alive() then return end
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            if draggingSlider then
                draggingSlider = false
                RequestSave()
            end
        end
    end)
    table.insert(sliderRegistry, {flag = flag, update = updateVisual})
    updateVisual()
    return frame
end

local function CreateDropdown(parent, text, flag, options, default, callback)
    if _G.XenoV5[flag] == nil then _G.XenoV5[flag] = default end
    local host = GetHost(parent)
    local ws = (host == parent) and 0.95 or 1
    local frame = Instance.new("Frame", host)
    frame.LayoutOrder = NextOrder(host)
    frame.Size = UDim2.new(ws, 0, 0, 40)
    frame.BackgroundColor3 = Color3.fromRGB(22, 22, 22)
    frame.BackgroundTransparency = 0.05
    frame.BorderSizePixel = 0
    frame.ClipsDescendants = true
    Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 8)
    RegisterBG(frame, 0.05)
    local label = Instance.new("TextLabel", frame)
    label.Size = UDim2.new(1, -160, 1, 0)
    label.Position = UDim2.new(0, 12, 0, 0)
    label.BackgroundTransparency = 1
    label.Text = text
    label.TextColor3 = Color3.new(0.95, 0.95, 0.95)
    label.Font = Enum.Font.Gotham
    label.TextSize = 12
    label.TextXAlignment = Enum.TextXAlignment.Left
    local dropBtn = Instance.new("TextButton", frame)
    dropBtn.Size = UDim2.new(0, 110, 0, 24)
    dropBtn.Position = UDim2.new(1, -122, 0.5, -12)
    dropBtn.BackgroundColor3 = Color3.fromRGB(18, 18, 18)
    dropBtn.Text = "   " .. tostring(_G.XenoV5[flag])
    dropBtn.TextColor3 = GetAccent()
    dropBtn.Font = Enum.Font.GothamBold
    dropBtn.TextSize = 11
    dropBtn.BorderSizePixel = 0
    Instance.new("UICorner", dropBtn).CornerRadius = UDim.new(0, 5)
    RegisterAccent(dropBtn, "TextColor3")
    local open = false
    local function refresh() dropBtn.Text = "   " .. tostring(_G.XenoV5[flag]) end
    local function setOpen(state)
        open = state
        if state then
            frame.Size = UDim2.new(ws, 0, 0, 40 + (#options * 26) + 8)
        else
            frame.Size = UDim2.new(ws, 0, 0, 40)
        end
    end
    for i, opt in ipairs(options) do
        local optBtn = Instance.new("TextButton", frame)
        optBtn.Position = UDim2.new(0, 8, 0, 40 + ((i - 1) * 26))
        optBtn.Size = UDim2.new(1, -16, 0, 22)
        optBtn.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
        optBtn.Text = "  " .. opt
        optBtn.TextXAlignment = Enum.TextXAlignment.Left
        optBtn.TextColor3 = Color3.fromRGB(220, 220, 220)
        optBtn.Font = Enum.Font.Gotham
        optBtn.TextSize = 11
        optBtn.BorderSizePixel = 0
        Instance.new("UICorner", optBtn).CornerRadius = UDim.new(0, 4)
        optBtn.MouseButton1Click:Connect(function()
            if not Alive() then return end
            _G.XenoV5[flag] = opt
            refresh()
            setOpen(false)
            RequestSave()
            if callback then pcall(callback, opt) end
        end)
    end
    dropBtn.MouseButton1Click:Connect(function()
        if not Alive() then return end
        setOpen(not open)
    end)
    table.insert(dropdownRegistry, {flag = flag, refresh = refresh})
    refresh()
    return frame
end

-- [ROLE DETECTION]
local function ClassifyToolName(name)
    local n = tostring(name):lower()
    if n:find("knife") or n:find("murder") or n:find("blade") or n:find("killer") then return "Murderer" end
    if n:find("gun") or n:find("revolver") or n:find("pistol") or n:find("sheriff")
        or n:find("deagle") or n:find("colt") or n:find("beretta") or n:find("shoot")
        or n:find("police") then return "Sheriff" end
    return nil
end

local function GetPlayerRole(p)
    if not p then return "Innocent" end
    local char = p.Character
    if char then
        for _, t in pairs(char:GetChildren()) do
            if t:IsA("Tool") then
                local r = ClassifyToolName(t.Name)
                if r then return r end
            end
        end
    end
    local bp = p:FindFirstChild("Backpack")
    if bp then
        for _, t in pairs(bp:GetChildren()) do
            if t:IsA("Tool") then
                local r = ClassifyToolName(t.Name)
                if r then return r end
            end
        end
    end
    local okAttr, attr = pcall(function() return p:GetAttribute("Role") end)
    if okAttr and type(attr) == "string" then
        local a = attr:lower()
        if a:find("murder") or a:find("knife") then return "Murderer" end
        if a:find("sheriff") or a:find("gun") or a:find("police") then return "Sheriff" end
    end
    local ls = p:FindFirstChild("leaderstats")
    if ls then
        for _, v in pairs(ls:GetChildren()) do
            local okV, val = pcall(function() return tostring(v.Value):lower() end)
            if okV then
                if val:find("murder") then return "Murderer" end
                if val:find("sheriff") or val:find("police") then return "Sheriff" end
            end
        end
    end
    return "Innocent"
end

-- [BASE HELPERS]
local function IsCharAlive(char)
    if not char or not char.Parent then return false end
    local hum = char:FindFirstChild("Humanoid")
    local hrp = char:FindFirstChild("HumanoidRootPart")
    return hum and hrp and hum.Health > 0
end

local function GetEquippedRole()
    local char = player.Character
    if not char then return nil end
    for _, t in pairs(char:GetChildren()) do
        if t:IsA("Tool") then
            local r = ClassifyToolName(t.Name)
            if r then return r end
        end
    end
    return nil
end
local function HasGunEquipped() return GetEquippedRole() == "Sheriff" end
local function HasKnifeEquipped() return GetEquippedRole() == "Murderer" end

local function HasGunAnywhere()
    local char = player.Character
    if char then
        for _, t in pairs(char:GetChildren()) do
            if t:IsA("Tool") and ClassifyToolName(t.Name) == "Sheriff" then return true end
        end
    end
    local backpack = player:FindFirstChild("Backpack")
    if backpack then
        for _, t in pairs(backpack:GetChildren()) do
            if t:IsA("Tool") and ClassifyToolName(t.Name) == "Sheriff" then return true end
        end
    end
    return false
end

local function IsLocalMurderer() return GetPlayerRole(player) == "Murderer" end

local function GetMurderer()
    for _, p in pairs(Players:GetPlayers()) do
        if p ~= player and GetPlayerRole(p) == "Murderer" and IsCharAlive(p.Character) then return p.Character end
    end
    return nil
end
local function GetSheriff()
    for _, p in pairs(Players:GetPlayers()) do
        if p ~= player and GetPlayerRole(p) == "Sheriff" and IsCharAlive(p.Character) then return p.Character end
    end
    return nil
end
local function GetMurdererPlayer()
    for _, p in pairs(Players:GetPlayers()) do
        if p ~= player and GetPlayerRole(p) == "Murderer" and IsCharAlive(p.Character) then return p end
    end
    return nil
end
local function GetSheriffPlayer()
    for _, p in pairs(Players:GetPlayers()) do
        if p ~= player and GetPlayerRole(p) == "Sheriff" and IsCharAlive(p.Character) then return p end
    end
    return nil
end

-- =========================================================
-- [FIX #3: MEGA FLING - RESPAWN SAFE, BOUNDED LOOPS]
-- =========================================================
local function SkidFling(TargetPlayer)
    if not Alive() or flingBusy then return end
    local Character = Player.Character
    local Humanoid = Character and Character:FindFirstChildOfClass("Humanoid")
    local RootPart = Humanoid and Humanoid.RootPart
    if not (Character and Humanoid and RootPart) or Humanoid.Health <= 0 then return end
    local TCharacter = TargetPlayer and TargetPlayer.Character
    if not TCharacter then return end
    local THumanoid = TCharacter:FindFirstChildOfClass("Humanoid")
    if not THumanoid or THumanoid.Health <= 0 or THumanoid.Sit then return end

    local targetParts = {}
    for _, name in pairs({"HumanoidRootPart", "Head", "Torso", "UpperTorso", "LowerTorso",
        "Left Arm", "Right Arm", "Left Leg", "Right Leg", "LeftHand", "RightHand", "LeftFoot",
        "RightFoot", "LeftLowerArm", "RightLowerArm", "LeftLowerLeg", "RightLowerLeg",
        "LeftUpperArm", "RightUpperArm", "LeftUpperLeg", "RightUpperLeg"}) do
        local part = TCharacter:FindFirstChild(name)
        if part and part:IsA("BasePart") then table.insert(targetParts, part) end
    end
    if #targetParts == 0 then
        local any = TCharacter:FindFirstChildWhichIsA("BasePart")
        if any then table.insert(targetParts, any) else return end
    end

    -- персонаж тот же и живой?
    local function SameChar()
        return Alive() and Player.Character == Character and RootPart.Parent and Humanoid.Health > 0
    end

    flingBusy = true
    currentFlingTarget = TargetPlayer
    FlingActive = true

    local oldPos = RootPart.CFrame
    getgenv().OldPos = oldPos

    local mode = _G.XenoV5.FlingDirection or "Down"
    if mode ~= "Up" and mode ~= "Side" then mode = "Down" end
    local speed = math.clamp(_G.XenoV5.FlingSpeed or 500, 50, 2000)
    local velMag = speed * 150000
    local sideSign = math.random() < 0.5 and 1 or -1

    local savedCollide = {}
    for _, part in pairs(Character:GetDescendants()) do
        if part:IsA("BasePart") then
            savedCollide[part] = part.CanCollide
            part.CanCollide = true
        end
    end
    local savedProps = RootPart.CustomPhysicalProperties
    pcall(function() RootPart.CustomPhysicalProperties = PhysicalProperties.new(100, 0.3, 0.5, 0, 0) end)

    local function GetDirectionVector()
        if mode == "Up" then return Vector3.new(0, velMag, 0)
        elseif mode == "Side" then return RootPart.CFrame.RightVector * (velMag * sideSign)
        else return Vector3.new(0, -velMag, 0) end
    end
    local function GetOffsetCFrame(off)
        if mode == "Up" then return CFrame.new(0, -off, 0)
        elseif mode == "Side" then return CFrame.new(RootPart.CFrame.RightVector * (-sideSign * off) + Vector3.new(0, 0.2, 0))
        else return CFrame.new(0, off, 0) end
    end
    local function GetTargetImpulse(basePart)
        if mode == "Up" then return Vector3.new(0, 10000, 0)
        elseif mode == "Side" and basePart then return basePart.CFrame.RightVector * (10000 * sideSign)
        else return Vector3.new(0, -10000, 0) end
    end

    pcall(function() workspace.FallenPartsDestroyHeight = 0 / 0 end)

    local BV, BAV
    pcall(function()
        BV = Instance.new("BodyVelocity")
        BV.MaxForce = Vector3.new(9e9, 9e9, 9e9)
        BV.Velocity = GetDirectionVector()
        BV.Parent = RootPart
        BAV = Instance.new("BodyAngularVelocity")
        BAV.MaxTorque = Vector3.new(9e9, 9e9, 9e9)
        BAV.AngularVelocity = Vector3.new(50000, 50000, 50000)
        BAV.Parent = RootPart
        Humanoid:SetStateEnabled(Enum.HumanoidStateType.Seated, false)
        Humanoid.PlatformStand = true

        local function FPos(BasePart, off, Ang)
            if not SameChar() or not FlingActive then return end
            if not BasePart or not BasePart.Parent then return end
            RootPart.CFrame = CFrame.new(BasePart.Position) * GetOffsetCFrame(off) * Ang
            local dir = GetDirectionVector()
            RootPart.Velocity = dir
            RootPart.RotVelocity = Vector3.new(9e8, 9e8, 9e8)
            if BV then BV.Velocity = dir end
            if BAV then BAV.AngularVelocity = Vector3.new(50000, 50000, 50000) end
            pcall(function()
                BasePart.Velocity = GetTargetImpulse(BasePart)
                BasePart.RotVelocity = Vector3.new(500, 500, 500)
            end)
        end

        local TimeToWait = 2.5
        local Time = tick()
        local Angle = 0
        local idx = 1
        repeat
            if not SameChar() or not FlingActive then break end
            local bp = targetParts[idx]
            idx = (idx % #targetParts) + 1
            if bp and bp.Parent then
                Angle = Angle + 140
                FPos(bp, 0.8, CFrame.Angles(math.rad(90), 0, 0))
                task.wait()
                FPos(bp, 0.15, CFrame.Angles(math.rad(Angle), 0, 0))
                task.wait()
            end
        until (Time + TimeToWait) < tick() or not FlingActive or not SameChar()
    end)

    -- гарантированная очистка
    pcall(function() if BV then BV:Destroy() end end)
    pcall(function() if BAV then BAV:Destroy() end end)
    pcall(function()
        Humanoid.PlatformStand = false
        Humanoid:SetStateEnabled(Enum.HumanoidStateType.Seated, true)
    end)
    for part, can in pairs(savedCollide) do
        if part and part.Parent then pcall(function() part.CanCollide = can end) end
    end
    pcall(function() RootPart.CustomPhysicalProperties = savedProps end)
    pcall(function() workspace.FallenPartsDestroyHeight = getgenv().FPDH end)

    -- возврат на место (ОГРАНИЧЕН по времени, не зависает после смерти)
    local t0 = tick()
    while SameChar() and tick() - t0 < 3 do
        RootPart.CFrame = oldPos * CFrame.new(0, 0.5, 0)
        pcall(function() Character:SetPrimaryPartCFrame(oldPos * CFrame.new(0, 0.5, 0)) end)
        pcall(function() Humanoid:ChangeState(Enum.HumanoidStateType.GettingUp) end)
        for _, part in pairs(Character:GetChildren()) do
            if part:IsA("BasePart") then
                part.Velocity, part.RotVelocity = Vector3.new(), Vector3.new()
            end
        end
        if (RootPart.Position - oldPos.Position).Magnitude < 25 then break end
        task.wait()
    end

    flingBusy = false
    currentFlingTarget = nil
    FlingActive = false
end

local function PrepareFlingOldPos()
    pcall(function()
        if getgenv and player.Character and player.Character:FindFirstChild("HumanoidRootPart") then
            if not getgenv().OldPos then
                getgenv().OldPos = player.Character.HumanoidRootPart.CFrame
            end
        end
    end)
end

-- [FLING MANAGER]
local allFlingThreadRunning = false
local sheriffFlingThreadRunning = false
local murdererFlingThreadRunning = false
local manualFlingCount = 0
local function RefreshFlingActive()
    FlingActive = flingBusy or manualFlingCount > 0
        or (_G.XenoV5.Fling and allFlingThreadRunning)
        or (_G.XenoV5.FlingSheriff and sheriffFlingThreadRunning)
        or (_G.XenoV5.FlingMurderer and murdererFlingThreadRunning)
end

local function OneShotFling(target)
    if not Alive() then return false end
    if not target or not IsCharAlive(target.Character) then
        Notify("NORMALNIY MM2", "Target not found!", 2)
        return false
    end
    if not IsCharAlive(player.Character) then return false end
    PrepareFlingOldPos()
    manualFlingCount = manualFlingCount + 1
    RefreshFlingActive()
    pcall(function() SkidFling(target) end)
    manualFlingCount = math.max(0, manualFlingCount - 1)
    RefreshFlingActive()
    return true
end

task.spawn(function()
    while Alive() do
        task.wait(0.25)
        if _G.XenoV5.Fling and not allFlingThreadRunning then
            allFlingThreadRunning = true
            RefreshFlingActive()
            task.spawn(function()
                pcall(function()
                    while _G.XenoV5.Fling and Alive() do
                        if not IsCharAlive(player.Character) then
                            task.wait(0.5)
                        else
                            local targets = {}
                            for _, p in pairs(Players:GetPlayers()) do
                                if p ~= player and IsCharAlive(p.Character) then table.insert(targets, p) end
                            end
                            if #targets == 0 then
                                task.wait(0.5)
                            else
                                for _, target in pairs(targets) do
                                    if not _G.XenoV5.Fling or not Alive() then break end
                                    if IsCharAlive(player.Character) then
                                        PrepareFlingOldPos()
                                        pcall(function() SkidFling(target) end)
                                    end
                                    task.wait(0.1)
                                end
                                task.wait(0.3)
                            end
                        end
                    end
                end)
                allFlingThreadRunning = false
                RefreshFlingActive()
            end)
        end
        RefreshFlingActive()
    end
end)

task.spawn(function()
    while Alive() do
        task.wait(0.25)
        if _G.XenoV5.FlingSheriff and not sheriffFlingThreadRunning then
            sheriffFlingThreadRunning = true
            RefreshFlingActive()
            task.spawn(function()
                pcall(function()
                    while _G.XenoV5.FlingSheriff and Alive() do
                        local target = GetSheriffPlayer()
                        if target and IsCharAlive(target.Character) and IsCharAlive(player.Character) then
                            PrepareFlingOldPos()
                            pcall(function() SkidFling(target) end)
                            task.wait(0.15)
                        else
                            task.wait(0.5)
                        end
                    end
                end)
                sheriffFlingThreadRunning = false
                RefreshFlingActive()
            end)
        end
        RefreshFlingActive()
    end
end)

task.spawn(function()
    while Alive() do
        task.wait(0.25)
        if _G.XenoV5.FlingMurderer and not murdererFlingThreadRunning then
            murdererFlingThreadRunning = true
            RefreshFlingActive()
            task.spawn(function()
                pcall(function()
                    while _G.XenoV5.FlingMurderer and Alive() do
                        local target = GetMurdererPlayer()
                        if target and IsCharAlive(target.Character) and IsCharAlive(player.Character) then
                            PrepareFlingOldPos()
                            pcall(function() SkidFling(target) end)
                            task.wait(0.15)
                        else
                            task.wait(0.5)
                        end
                    end
                end)
                murdererFlingThreadRunning = false
                RefreshFlingActive()
            end)
        end
        RefreshFlingActive()
    end
end)

-- [FLING MURDERER IF DIED]
local deathFlingDebounce = false
local connectedDeathChars = setmetatable({}, {__mode = "k"})
local function TryFlingMurdererAfterDeath()
    if not _G.XenoV5.FlingMurdererIfDied then return end
    if deathFlingDebounce then return end
    deathFlingDebounce = true
    task.spawn(function()
        pcall(function()
            task.wait(0.25)
            if not _G.XenoV5.FlingMurdererIfDied or not Alive() then return end
            local murderer = GetMurdererPlayer()
            if not murderer or not IsCharAlive(murderer.Character) then return end
            local timeout = tick() + 10
            local char = player.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            while tick() < timeout and _G.XenoV5.FlingMurdererIfDied and Alive() and (not char or not hum or not hrp or hum.Health <= 0) do
                task.wait(0.1)
                char = player.Character
                hum = char and char:FindFirstChildOfClass("Humanoid")
                hrp = char and char:FindFirstChild("HumanoidRootPart")
            end
            if not _G.XenoV5.FlingMurdererIfDied or not Alive() then return end
            if char and hum and hrp and hum.Health > 0 then
                murderer = GetMurdererPlayer()
                if murderer and IsCharAlive(murderer.Character) then OneShotFling(murderer) end
            end
        end)
        deathFlingDebounce = false
    end)
end

local function SetupDeathListenerForChar(char)
    if not char then return end
    task.spawn(function()
        local hum = char:WaitForChild("Humanoid", 5)
        if hum and not connectedDeathChars[char] then
            connectedDeathChars[char] = true
            hum.Died:Connect(function()
                if Alive() then TryFlingMurdererAfterDeath() end
            end)
        end
    end)
end

-- [GUN ESP CACHE]
local function CreateGunESP(gun)
    if not _G.XenoV5.ESP_Gun then return end
    if not gun or not gun.Parent then return end
    if gun:FindFirstChild("GunESP_Highlight") then return end
    local highlight = Instance.new("Highlight")
    highlight.Name = "GunESP_Highlight"
    highlight.Adornee = gun
    highlight.FillColor = Color3.fromRGB(170, 120, 255)
    highlight.FillTransparency = 0.7
    highlight.OutlineTransparency = 0.2
    highlight.Parent = gun
    local billboard = Instance.new("BillboardGui", gun)
    billboard.Name = "GunESP_Text"
    billboard.Size = UDim2.new(0, 120, 0, 20)
    billboard.StudsOffset = Vector3.new(0, 2, 0)
    billboard.AlwaysOnTop = true
    local text = Instance.new("TextLabel", billboard)
    text.Size = UDim2.new(1, 0, 1, 0)
    text.BackgroundTransparency = 1
    text.Text = "🔫 Gun Dropped"
    text.TextColor3 = Color3.fromRGB(210, 190, 255)
    text.Font = Enum.Font.GothamBold
    text.TextScaled = true
    text.TextStrokeTransparency = 0
end

local cachedGunDrop = nil
local gunWatchConnections = {}
local function GetGunBase(obj)
    if not obj then return nil end
    if obj:IsA("BasePart") then return obj end
    return obj:FindFirstChildWhichIsA("BasePart")
end
local function SetCachedGun(obj)
    local part = GetGunBase(obj)
    if part then
        if cachedGunDrop == part then return end
        cachedGunDrop = part
        if _G.XenoV5.ESP_Gun then CreateGunESP(part) end
        part.AncestryChanged:Connect(function()
            if cachedGunDrop == part and not part.Parent then cachedGunDrop = nil end
        end)
    else
        if obj and obj.DescendantAdded then
            if gunWatchConnections[obj] then return end
            gunWatchConnections[obj] = obj.DescendantAdded:Connect(function(child)
                if child:IsA("BasePart") then SetCachedGun(child) end
            end)
        end
    end
end

workspace.DescendantAdded:Connect(function(obj)
    if not Alive() then return end
    pcall(function()
        if obj.Name == "GunDrop" then
            task.defer(function() SetCachedGun(obj) end)
        end
        if _G.XenoV5.RemoveDoors and (obj.Name == "Door" or obj.Name == "MapDoor") then
            pcall(function() obj:Destroy() end)
        end
    end)
end)
task.defer(function()
    local drop = workspace:FindFirstChild("GunDrop", true)
    if drop then SetCachedGun(drop) end
end)

-- [SMART SPAWN FINDER]
local function GetSpawnPart(obj)
    if not obj then return nil end
    if obj:IsA("BasePart") then return obj end
    if obj:IsA("Model") then return obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart") end
    return nil
end
local function GetSpawnParts(spawnsFolder)
    local list = {}
    if not spawnsFolder then return list end
    for _, child in pairs(spawnsFolder:GetChildren()) do
        if child.Name == "Spawn" or child:IsA("SpawnLocation") then
            local part = GetSpawnPart(child)
            if part then table.insert(list, part) end
        end
    end
    return list
end
local function CountPlayersNear(part, radius)
    local n = 0
    for _, p in pairs(Players:GetPlayers()) do
        local c = p.Character
        local r = c and c:FindFirstChild("HumanoidRootPart")
        if r and (r.Position - part.Position).Magnitude <= radius then n = n + 1 end
    end
    return n
end
local function FindSpawnsFolder(filter)
    local candidates = {}
    for _, desc in pairs(workspace:GetDescendants()) do
        if desc.Name == "Spawns" and #GetSpawnParts(desc) > 0 then
            local parent = desc.Parent
            local pname = (parent and parent.Name or ""):lower()
            local isLobby = pname:find("lobby") ~= nil
            local score = nil
            if filter == "lobby" and isLobby then
                score = 1
                if pname:find("regular") then score = score + 2 end
                if parent and parent:FindFirstChild("MainLobby") then score = score + 2 end
            elseif filter == "map" and not isLobby then
                score = 1
                local cc = parent and parent:FindFirstChild("CoinContainer")
                if cc then
                    score = score + 2
                    if #cc:GetChildren() > 0 then score = score + 2 end
                end
            end
            if score then table.insert(candidates, {folder = desc, score = score}) end
        end
    end
    if #candidates == 0 then return nil end
    table.sort(candidates, function(a, b) return a.score > b.score end)
    local top = {}
    for _, c in pairs(candidates) do
        if c.score == candidates[1].score then table.insert(top, c.folder) end
    end
    if #top == 1 then return top[1] end
    local best, bestCount = nil, -1
    for _, f in pairs(top) do
        local ref = GetSpawnParts(f)[1]
        if ref then
            local n = CountPlayersNear(ref, 600)
            if n > bestCount then bestCount = n best = f end
        end
    end
    if best and bestCount > 0 then return best end
    local myRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    if myRoot then
        local bd = math.huge
        for _, f in pairs(top) do
            local ref = GetSpawnParts(f)[1]
            if ref then
                local d = (ref.Position - myRoot.Position).Magnitude
                if d < bd then bd = d best = f end
            end
        end
        if best then return best end
    end
    return top[1]
end
local function TeleportToSpawns(filter, okText, failText)
    if not Alive() then return end
    local char = player.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then Notify("NORMALNIY MM2", "Character not found!", 2) return end
    local spawns = FindSpawnsFolder(filter)
    local tries = 0
    while not spawns and tries < 10 and Alive() do
        task.wait(0.5)
        spawns = FindSpawnsFolder(filter)
        tries = tries + 1
    end
    if not spawns then Notify("NORMALNIY MM2", failText, 2) return end
    local parts = GetSpawnParts(spawns)
    if #parts == 0 then Notify("NORMALNIY MM2", failText, 2) return end
    local target = parts[math.random(1, #parts)]
    hrp.CFrame = target.CFrame + Vector3.new(0, 3, 0)
    Notify("NORMALNIY MM2", okText .. " [" .. (spawns.Parent and spawns.Parent.Name or "?") .. "]", 2)
end

-- [PART BUILDER CORE]
local PART_COLORS = {
    Red = Color3.fromRGB(255, 60, 60), Blue = Color3.fromRGB(60, 140, 255),
    Green = Color3.fromRGB(60, 255, 140), Yellow = Color3.fromRGB(255, 230, 60),
    Purple = Color3.fromRGB(170, 80, 255), Orange = Color3.fromRGB(255, 150, 40),
    White = Color3.fromRGB(240, 240, 240), Black = Color3.fromRGB(25, 25, 25),
    Pink = Color3.fromRGB(255, 100, 180), Cyan = Color3.fromRGB(60, 230, 230),
}
local PART_MATERIALS = {
    Plastic = Enum.Material.Plastic, Neon = Enum.Material.Neon, Metal = Enum.Material.Metal,
    Glass = Enum.Material.Glass, Wood = Enum.Material.WoodPlanks,
    Concrete = Enum.Material.Concrete, ForceField = Enum.Material.ForceField,
}
local partsFolder = nil
local lastBuiltPart = nil
local function GetPartsFolder()
    if partsFolder and partsFolder.Parent then return partsFolder end
    partsFolder = workspace:FindFirstChild("NormalniyBuilderParts")
    if not partsFolder then
        partsFolder = Instance.new("Folder")
        partsFolder.Name = "NormalniyBuilderParts"
        partsFolder.Parent = workspace
    end
    return partsFolder
end
local function GetPartColor() return PART_COLORS[_G.XenoV5.PartColor] or PART_COLORS.Red end
local function GetPartMaterial() return PART_MATERIALS[_G.XenoV5.PartMaterial] or Enum.Material.Plastic end

local function SpawnPartAt(pos)
    if not Alive() then return nil end
    if not _G.XenoV5.PartBuilder then
        Notify("NORMALNIY MM2", "Part Builder is OFF!", 1.5)
        return nil
    end
    local folder = GetPartsFolder()
    local part = Instance.new("Part")
    local size = math.clamp(_G.XenoV5.PartSize or 4, 1, 20)
    local ptype = _G.XenoV5.PartType or "Block"
    if ptype == "Sphere" then part.Shape = Enum.PartType.Ball
    elseif ptype == "Wedge" then part.Shape = Enum.PartType.Wedge
    elseif ptype == "Cylinder" then part.Shape = Enum.PartType.Cylinder
    else part.Shape = Enum.PartType.Block end
    part.Size = Vector3.new(size, size, size)
    part.Color = GetPartColor()
    part.Material = GetPartMaterial()
    part.Transparency = math.clamp((_G.XenoV5.PartTransparency or 0) / 100, 0, 1)
    part.Anchored = _G.XenoV5.PartAnchored ~= false
    part.CanCollide = _G.XenoV5.PartCollide ~= false
    part.CFrame = CFrame.new(pos + Vector3.new(0, size / 2, 0))
    part.Parent = folder
    lastBuiltPart = part
    return part
end

local function EditLastPart(mode)
    if not Alive() then return end
    if not _G.XenoV5.PartBuilder then Notify("NORMALNIY MM2", "Part Builder is OFF!", 1.5) return end
    if not lastBuiltPart or not lastBuiltPart.Parent then Notify("NORMALNIY MM2", "No last part!", 1.5) return end
    if mode == "grow" or mode == "shrink" then
        local mult = mode == "grow" and 1.25 or 0.8
        local ns = lastBuiltPart.Size * mult
        ns = Vector3.new(math.clamp(ns.X, 0.5, 60), math.clamp(ns.Y, 0.5, 60), math.clamp(ns.Z, 0.5, 60))
        lastBuiltPart.Size = ns
    elseif mode == "paint" then
        lastBuiltPart.Color = GetPartColor()
        lastBuiltPart.Material = GetPartMaterial()
        lastBuiltPart.Transparency = math.clamp((_G.XenoV5.PartTransparency or 0) / 100, 0, 1)
    elseif mode == "delete" then
        lastBuiltPart:Destroy()
        lastBuiltPart = nil
    end
end

local function ClearAllParts()
    if not Alive() then return end
    local folder = GetPartsFolder()
    folder:ClearAllChildren()
    lastBuiltPart = nil
    Notify("NORMALNIY MM2", "All builder parts cleared!", 2)
end

-- [TABS]
local tabVisuals = CreateTab("Visuals", "👁️")
local tabCombat = CreateTab("Combat", "⚔️")
local tabMovement = CreateTab("Movement", "🏃")
local tabWorld = CreateTab("World", "🌍")
local tabMisc = CreateTab("Misc", "⚡")
local tabInterface = CreateTab("Interface", "🎨")
local tabBuilder = CreateTab("Builder", "🏗️")
local tabInjects = CreateTab("Injects", "💉")
pages[1].Page.Visible = true
RefreshTabColors()

-- [VISUALS]
CreateSection(tabVisuals, "Players")
CreateToggle(tabVisuals, "Murderer ESP", "ESP_Murderer")
CreateToggle(tabVisuals, "Sheriff ESP", "ESP_Sheriff")
CreateToggle(tabVisuals, "Innocent ESP", "ESP_Innocent")
CreateToggle(tabVisuals, "Player Chams", "Chams")
CreateToggle(tabVisuals, "Player Tracers", "Tracers")
CreateSection(tabVisuals, "Items")
CreateToggle(tabVisuals, "Gun ESP (Dropped)", "ESP_Gun", function(state)
    if state then
        if cachedGunDrop then
            CreateGunESP(cachedGunDrop)
        else
            local drop = workspace:FindFirstChild("GunDrop", true)
            if drop then SetCachedGun(drop) end
        end
    else
        for _, v in pairs(workspace:GetDescendants()) do
            if v.Name == "GunESP_Highlight" or v.Name == "GunESP_Text" then
                pcall(function() v:Destroy() end)
            end
        end
    end
end)
CreateSection(tabVisuals, "Environment")
CreateToggle(tabVisuals, "Fullbright", "Fullbright", function(state)
    if state then
        Lighting.Ambient = Color3.new(1, 1, 1)
        Lighting.Brightness = 2
    else
        Lighting.Ambient = origAmbient
        Lighting.Brightness = origBrightness
    end
    if _G.XenoV5.RealisticShaders then ApplyRealisticShaders() end
end)
CreateToggle(tabVisuals, "Always Day", "AlwaysDay")
CreateToggle(tabVisuals, "Always Night", "AlwaysNight")
CreateToggle(tabVisuals, "Realistic Shaders", "RealisticShaders", function(state)
    if state then ApplyRealisticShaders() else RemoveRealisticShaders() end
end)
CreateSlider(tabVisuals, "Shader Intensity", "ShaderIntensity", 0.1, 2, 1, 1, function()
    if _G.XenoV5.RealisticShaders then ApplyRealisticShaders() end
end)
CreateSlider(tabVisuals, "Field of View", "FOV", 70, 120, 70, 0)

-- [COMBAT]
CreateSection(tabCombat, "Murderer")
CreateToggle(tabCombat, "Kill Aura (Knife Required)", "MurdererAura")
CreateSlider(tabCombat, "Kill Aura Range", "KillAuraRange", 1, 100, 20, 0)
CreateToggle(tabCombat, "Auto Fling Sheriff (Continuous)", "FlingSheriff")
CreateButton(tabCombat, "Fling Sheriff (One-Shot)", function() OneShotFling(GetSheriffPlayer()) end)
CreateSection(tabCombat, "Sheriff")
CreateToggle(tabCombat, "Smart Gun Aimbot (Only In Hands)", "GunAimbot")
CreateSlider(tabCombat, "Aimbot Sharpness (1-10)", "AimbotSmooth", 1, 10, 10, 0)
CreateSlider(tabCombat, "Aimbot FOV Limit", "AimbotFOV", 30, 360, 360, 0)
CreateToggle(tabCombat, "Auto Shoot Murderer", "AutoShoot")
CreateToggle(tabCombat, "TP To Murder", "SheriffAutoKill")
CreateToggle(tabCombat, "Auto Fling Murderer (Continuous)", "FlingMurderer")
CreateButton(tabCombat, "Fling Murderer (One-Shot)", function() OneShotFling(GetMurdererPlayer()) end)
CreateSection(tabCombat, "General & Fling")
CreateToggle(tabCombat, "Ultimate Fling (ALL)", "Fling")
CreateDropdown(tabCombat, "Fling Direction", "FlingDirection", {"Down", "Up", "Side"}, "Down")
CreateSlider(tabCombat, "Fling Speed", "FlingSpeed", 50, 2000, 500, 0)
CreateToggle(tabCombat, "Fling Murderer If Died", "FlingMurdererIfDied")
CreateToggle(tabCombat, "Auto Grab Gun (Safe)", "AutoGrabGun")
CreateToggle(tabCombat, "Expand Hitboxes", "HitboxExpander")
CreateButton(tabCombat, "Safe TP to Dropped Gun", function()
    if not Alive() then return end
    if IsLocalMurderer() then Notify("NORMALNIY MM2", "You are Murderer! Gun grab blocked.", 2) return end
    local char = player.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    local gunObj = cachedGunDrop or workspace:FindFirstChild("GunDrop", true)
    local target = GetGunBase(gunObj)
    if not target then Notify("NORMALNIY MM2", "Gun is not dropped yet!", 2) return end
    local mdr = GetMurderer()
    if mdr and mdr:FindFirstChild("HumanoidRootPart") then
        local dist = (mdr.HumanoidRootPart.Position - target.Position).Magnitude
        if dist < 30 then Notify("NORMALNIY MM2", "Murderer is too close to the gun!", 3) return end
    end
    local originalCFrame = hrp.CFrame
    Notify("NORMALNIY MM2", "Grabbing gun...", 1)
    hrp.CFrame = target.CFrame + Vector3.new(0, 2, 0)
    task.wait(0.5)
    hrp.CFrame = originalCFrame
end)

-- [MOVEMENT]
CreateSection(tabMovement, "Speed & Flight")
CreateToggle(tabMovement, "Speed Hack", "SpeedHack", function(state)
    if not state and player.Character and player.Character:FindFirstChild("Humanoid") then
        player.Character.Humanoid.WalkSpeed = 16
    end
end)
CreateSlider(tabMovement, "Speed Value", "SpeedValue", 16, 100, 25, 0)
CreateToggle(tabMovement, "Fly Mode", "Fly")
CreateSlider(tabMovement, "Fly Speed", "FlySpeed", 10, 200, 50, 0)
CreateSection(tabMovement, "Modifiers")
CreateToggle(tabMovement, "Infinite Jump", "InfJump")
CreateToggle(tabMovement, "Noclip (Walk through walls)", "Noclip")
CreateToggle(tabMovement, "Ctrl + Click TP", "CtrlClickTP")
CreateToggle(tabMovement, "Anti-Fling", "AntiFling")

-- [WORLD]
CreateSection(tabWorld, "Farming")
CreateToggle(tabWorld, "Auto Farm Coins", "AutoFarmCoins")
CreateSlider(tabWorld, "Farm Speed", "AutoFarmSpeed", 20, 300, 120, 0)
CreateSection(tabWorld, "Map Exploits")
CreateToggle(tabWorld, "Remove Doors", "RemoveDoors")
CreateToggle(tabWorld, "Walk on Water", "WaterWalk")
CreateButton(tabWorld, "Teleport to Lobby", function()
    TeleportToSpawns("lobby", "Moved to Lobby Spawn", "Lobby Spawns not found!")
end)
CreateButton(tabWorld, "Teleport to Map Center", function()
    TeleportToSpawns("map", "Moved to Map Spawn", "Map Spawns not found!")
end)

-- [MISC]
CreateSection(tabMisc, "System")
CreateToggle(tabMisc, "Save Settings", "SaveSettings", function(state)
    SaveSettingsToggleFile(state)
    if state then SaveSettings(true) end
end)
CreateButton(tabMisc, "Wipe Save Data (Reset All)", function()
    WipeSaveFiles()
    for key, value in pairs(defaultSettings) do _G.XenoV5[key] = value end
    _G.XenoV5.SaveSettings = initialSaveEnabled
    for _, data in pairs(toggleRegistry) do UpdateToggleVisual(data.flag, _G.XenoV5[data.flag]) end
    for _, s in pairs(sliderRegistry) do s.update() end
    for _, d in pairs(dropdownRegistry) do d.refresh() end
    ApplyAccent()
    ApplyOpacity()
    ApplyScale()
    ApplyBlur(_G.XenoV5.MenuBlur)
    Notify("NORMALNIY MM2", "Save data wiped! All settings reset.", 3)
end)
CreateSection(tabMisc, "Trolling")
CreateToggle(tabMisc, "Spinbot", "Spin")
CreateToggle(tabMisc, "Tornado Mode", "Tornado")
CreateSlider(tabMisc, "Tornado Intensity", "TornadoIntensity", 0.1, 3, 1, 1)
CreateSlider(tabMisc, "Tornado Radius", "TornadoRadius", 5, 50, 15, 0)
CreateToggle(tabMisc, "Loop Fling All", "Fling")
CreateToggle(tabMisc, "Fake Lag (Blink)", "FakeLag")
CreateSlider(tabMisc, "Fake Lag Intensity", "FakeLagIntensity", 0.1, 1, 0.3, 2)
CreateToggle(tabMisc, "Chat Spammer", "ChatSpam")

-- [INTERFACE]
CreateSection(tabInterface, "Theme")
CreateDropdown(tabInterface, "Accent Color", "AccentColor", {"Green", "Blue", "Red", "Purple", "Orange", "Cyan", "Pink"}, "Green", function() ApplyAccent() end)
CreateSlider(tabInterface, "UI Scale %", "UIScale", 80, 130, 100, 0, function() ApplyScale() end)
CreateSlider(tabInterface, "UI Opacity %", "UIOpacity", 10, 100, 95, 0, function() ApplyOpacity() end)
CreateToggle(tabInterface, "Menu Blur", "MenuBlur", function(state) ApplyBlur(state) end)
CreateToggle(tabInterface, "Notifications", "Notifications")

-- [BUILDER]
CreateSection(tabBuilder, "Mode")
CreateToggle(tabBuilder, "Part Builder Active", "PartBuilder")
CreateToggle(tabBuilder, "Click To Spawn Parts", "PartClickSpawn")
CreateToggle(tabBuilder, "Parts Collide", "PartCollide")
CreateToggle(tabBuilder, "Parts Anchored", "PartAnchored")
CreateSection(tabBuilder, "Part Settings")
CreateDropdown(tabBuilder, "Part Type", "PartType", {"Block", "Sphere", "Wedge", "Cylinder"}, "Block")
CreateDropdown(tabBuilder, "Part Color", "PartColor", {"Red", "Blue", "Green", "Yellow", "Purple", "Orange", "White", "Black", "Pink", "Cyan"}, "Red")
CreateDropdown(tabBuilder, "Part Material", "PartMaterial", {"Plastic", "Neon", "Metal", "Glass", "Wood", "Concrete", "ForceField"}, "Plastic")
CreateSlider(tabBuilder, "Part Size", "PartSize", 1, 20, 4, 0)
CreateSlider(tabBuilder, "Part Transparency %", "PartTransparency", 0, 100, 0, 0)
CreateSection(tabBuilder, "Actions")
CreateButton(tabBuilder, "Spawn Part At Mouse", function()
    if mouse and mouse.Hit then SpawnPartAt(mouse.Hit.Position) end
end)
CreateButton(tabBuilder, "Grow Last Part", function() EditLastPart("grow") end)
CreateButton(tabBuilder, "Shrink Last Part", function() EditLastPart("shrink") end)
CreateButton(tabBuilder, "Recolor Last Part", function() EditLastPart("paint") end)
CreateButton(tabBuilder, "Delete Last Part", function() EditLastPart("delete") end)
CreateButton(tabBuilder, "Clear All Parts", ClearAllParts)

-- [INJECTS]
CreateSection(tabInjects, "Main Injects")
CreateButton(tabInjects, "Inject Bot", function()
    Notify("NORMALNIY MM2", "Bot Injected Successfully!", 3)
    pcall(function()
        loadstring(game:HttpGet('https://raw.githubusercontent.com/doloword-hash/botscr54iptts.lua/refs/heads/main/Inject1.lua'))()
    end)
end)
CreateButton(tabInjects, "Tab Teleport", function()
    Notify("NORMALNIY MM2", "Tab Teleport Injected Successfully!", 3)
    pcall(function()
        loadstring(game:HttpGet('https://raw.githubusercontent.com/doloword-hash/botscr54iptts.lua/refs/heads/main/Inject2.lua'))()
    end)
end)
CreateButton(tabInjects, "Fling Script", function()
    Notify("NORMALNIY MM2", "Fling Injected Successfully!", 3)
    pcall(function()
        loadstring(game:HttpGet('https://raw.githubusercontent.com/doloword-hash/botscr54iptts.lua/refs/heads/main/KILASIKFLING.lua'))()
    end)
end)
CreateButton(tabInjects, "MultiTAB", function()
    Notify("NORMALNIY MM2", "MultiTAB Injected Successfully!", 3)
    pcall(function()
        loadstring(game:HttpGet('https://raw.githubusercontent.com/doloword-hash/botscr54iptts.lua/refs/heads/main/Multi%20inject%203'))()
    end)
end)

-- [APPLY SAVED UI SETTINGS]
ApplyScale()
ApplyOpacity()
ApplyAccent()
ApplyBlur(_G.XenoV5.MenuBlur == true)

-- [VISUALS UPDATE]
local mdrChar, shfChar = nil, nil
local function GetTracerAttachment(part)
    if not part then return nil end
    local att = part:FindFirstChild("XenoTracerAttachment")
    if not att then
        att = Instance.new("Attachment")
        att.Name = "XenoTracerAttachment"
        att.Position = Vector3.new(0, 0, 0)
        att.Parent = part
    end
    return att
end

local function UpdateVisuals()
    mdrChar = nil
    shfChar = nil
    local localChar = player.Character
    local localRoot = localChar and localChar:FindFirstChild("HumanoidRootPart")
    local localAttach = GetTracerAttachment(localRoot)
    for _, p in pairs(Players:GetPlayers()) do
        if p ~= player then
            local char = p.Character
            if IsCharAlive(char) then
                local root = char:FindFirstChild("HumanoidRootPart")
                local role = GetPlayerRole(p)
                local hl = char:FindFirstChild("XenoESP_HL")
                if not hl then
                    hl = Instance.new("Highlight")
                    hl.Name = "XenoESP_HL"
                    hl.Parent = char
                end
                hl.DepthMode = _G.XenoV5.Chams and Enum.HighlightDepthMode.AlwaysOnTop or Enum.HighlightDepthMode.Occluded
                if role == "Murderer" then
                    mdrChar = char
                    hl.Enabled = _G.XenoV5.ESP_Murderer
                    hl.FillColor = Color3.fromRGB(255, 0, 0)
                    hl.OutlineColor = Color3.fromRGB(255, 80, 80)
                elseif role == "Sheriff" then
                    shfChar = char
                    hl.Enabled = _G.XenoV5.ESP_Sheriff
                    hl.FillColor = Color3.fromRGB(0, 100, 255)
                    hl.OutlineColor = Color3.fromRGB(120, 180, 255)
                else
                    hl.Enabled = _G.XenoV5.ESP_Innocent
                    hl.FillColor = Color3.fromRGB(0, 255, 0)
                    hl.OutlineColor = Color3.fromRGB(120, 255, 120)
                end
                local beam = char:FindFirstChild("XenoTracer")
                if _G.XenoV5.Tracers and localAttach and root then
                    local targetAttach = GetTracerAttachment(root)
                    if not beam then
                        beam = Instance.new("Beam")
                        beam.Name = "XenoTracer"
                        beam.Parent = char
                    end
                    beam.Attachment0 = localAttach
                    beam.Attachment1 = targetAttach
                    beam.FaceCamera = true
                    beam.Width0 = 0.12
                    beam.Width1 = 0.12
                    beam.LightEmission = 1
                    beam.Transparency = NumberSequence.new(0)
                    beam.Color = ColorSequence.new(hl.FillColor)
                    beam.Enabled = true
                else
                    if beam then beam.Enabled = false end
                end
                if _G.XenoV5.HitboxExpander and root then
                    root.Size = Vector3.new(6, 6, 6)
                    root.Transparency = 0.7
                    root.CanCollide = true
                elseif root then
                    root.Size = Vector3.new(2, 2, 1)
                    root.Transparency = 1
                    if not _G.XenoV5.AntiFling then root.CanCollide = true end
                end
            end
        end
    end
end

-- [FLY - RESPAWN SAFE]
local flying = false
local flyBv, flyBg
local function HandleFly()
    local char = player.Character
    if not char or not char:FindFirstChild("HumanoidRootPart") then return end
    local hrp = char.HumanoidRootPart
    local hum = char:FindFirstChild("Humanoid")
    if not hum then return end
    -- если персонаж сменился (респавн) - сбрасываем старые mover'ы
    if flying and (not flyBv or not flyBv.Parent or flyBv.Parent ~= hrp) then
        pcall(function() if flyBv then flyBv:Destroy() end end)
        pcall(function() if flyBg then flyBg:Destroy() end end)
        flyBv, flyBg = nil, nil
        flying = false
    end
    if _G.XenoV5.Fly and not flying then
        flying = true
        flyBv = Instance.new("BodyVelocity")
        flyBv.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
        flyBv.Velocity = Vector3.new(0, 0, 0)
        flyBv.Parent = hrp
        flyBg = Instance.new("BodyGyro")
        flyBg.MaxTorque = Vector3.new(math.huge, math.huge, math.huge)
        flyBg.D = 50
        flyBg.Parent = hrp
        hum.PlatformStand = true
    elseif not _G.XenoV5.Fly and flying then
        flying = false
        if flyBv then flyBv:Destroy() flyBv = nil end
        if flyBg then flyBg:Destroy() flyBg = nil end
        hum.PlatformStand = false
    end
    if flying and flyBv and flyBg then
        flyBg.CFrame = camera.CFrame
        local dir = Vector3.new(0, 0, 0)
        if UserInputService:IsKeyDown(Enum.KeyCode.W) then dir = dir + camera.CFrame.LookVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.S) then dir = dir - camera.CFrame.LookVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.A) then dir = dir - camera.CFrame.RightVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.D) then dir = dir + camera.CFrame.RightVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.Space) then dir = dir + Vector3.new(0, 1, 0) end
        if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then dir = dir - Vector3.new(0, 1, 0) end
        if dir.Magnitude > 0 then
            flyBv.Velocity = dir.Unit * _G.XenoV5.FlySpeed
        else
            flyBv.Velocity = Vector3.new(0, 0, 0)
        end
    end
end

-- [WATER WALK]
local function MakeRayParams(exclude)
    local params = RaycastParams.new()
    params.FilterDescendantsInstances = exclude
    local filterOK = pcall(function() params.FilterType = Enum.RaycastFilterType.Exclude end)
    if not filterOK then params.FilterType = Enum.RaycastFilterType.Blacklist end
    return params
end

local function HandleWaterWalk()
    if not _G.XenoV5.WaterWalk then return end
    local char = player.Character
    if not char then return end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    local okRay, result = pcall(function()
        return workspace:Raycast(hrp.Position, Vector3.new(0, -4, 0), MakeRayParams({char}))
    end)
    if okRay and result then
        local isWater = result.Material == Enum.Material.Water or result.Instance.Name:lower():find("water") ~= nil
        if isWater then
            hrp.CFrame = CFrame.new(hrp.Position.X, result.Position.Y + 2.5, hrp.Position.Z)
            hrp.Velocity = Vector3.new(hrp.Velocity.X, 0, hrp.Velocity.Z)
        end
    end
end

-- [SMART AIMBOT]
local lastGunShot = 0
local lastSheriffKill = 0
local lastAura = 0
local fakeLagBusy = false
local doorsCleaned = false
local lastGunSearch = 0
local cachedCoinContainer = nil
local spinAngle = 0
local AUTO_SHOOT_COOLDOWN = 0.16
local aimMemory = {target = nil, lastPos = nil, lastTime = 0, smoothVel = Vector3.new(0, 0, 0)}

local function GetSmoothVelocity(part)
    local now = tick()
    local pos = part.Position
    if aimMemory.target ~= part or not aimMemory.lastPos or now - aimMemory.lastTime > 0.25 or now - aimMemory.lastTime <= 0.0001 then
        aimMemory.target = part
        aimMemory.lastPos = pos
        aimMemory.lastTime = now
        aimMemory.smoothVel = part.AssemblyLinearVelocity or part.Velocity or Vector3.new(0, 0, 0)
        return aimMemory.smoothVel
    end
    local dt = now - aimMemory.lastTime
    local instVel = (pos - aimMemory.lastPos) / dt
    if instVel.Magnitude > 140 then instVel = instVel.Unit * 140 end
    aimMemory.smoothVel = aimMemory.smoothVel:Lerp(instVel, 0.45)
    aimMemory.lastPos = pos
    aimMemory.lastTime = now
    return aimMemory.smoothVel
end

local function IsTargetAirborne(char)
    local okAir, airborne = pcall(function()
        local root = char:FindFirstChild("HumanoidRootPart")
        if not root then return false end
        local filters = {char}
        if player.Character then table.insert(filters, player.Character) end
        local result = workspace:Raycast(root.Position - Vector3.new(0, 1, 0), Vector3.new(0, -4.5, 0), MakeRayParams(filters))
        return result == nil
    end)
    return okAir and airborne or false
end

local function GetSmartAimPosition(targetChar, targetPart)
    local basePos = targetPart.Position
    local vel = GetSmoothVelocity(targetPart)
    local myRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    local dist = myRoot and (myRoot.Position - basePos).Magnitude or 60
    local ping = 0
    local pingOK, pingVal = pcall(function() return player:GetNetworkPing() end)
    if pingOK and type(pingVal) == "number" then ping = pingVal end
    local predictTime = math.clamp(0.035 + ping * 1.35 + dist / 1600, 0, 0.22)
    if vel.Magnitude < 2 then predictTime = math.min(predictTime, 0.02) end
    local predicted = basePos + vel * predictTime
    if math.abs(vel.Y) > 6 and IsTargetAirborne(targetChar) then
        predicted = predicted - Vector3.new(0, 0.5 * workspace.Gravity * predictTime * predictTime, 0)
    end
    if predicted ~= predicted then predicted = basePos end
    return predicted
end

local function AimAndShoot()
    if not Alive() then return end
    camera = workspace.CurrentCamera
    if not camera then return end
    local needAim = _G.XenoV5.GunAimbot or _G.XenoV5.AutoShoot or _G.XenoV5.SheriffAutoKill
    if not needAim then aimMemory.target = nil return end
    if not HasGunEquipped() then aimMemory.target = nil return end
    local target = mdrChar or GetMurderer()
    if not IsCharAlive(target) then aimMemory.target = nil return end
    local part = target:FindFirstChild("HumanoidRootPart") or target:FindFirstChild("Torso") or target:FindFirstChild("Head")
    if not part then return end
    local fov = _G.XenoV5.AimbotFOV or 360
    local checkPos, checkOnScreen = camera:WorldToViewportPoint(part.Position)
    if fov < 360 then
        if not checkOnScreen then return end
        local distFromCenter = (Vector2.new(checkPos.X, checkPos.Y) - GetScreenCenter()).Magnitude
        if distFromCenter > fov then return end
    end
    local aimPos = GetSmartAimPosition(target, part)
    if (camera.CFrame.Position - aimPos).Magnitude < 0.1 then return end
    local goal = CFrame.lookAt(camera.CFrame.Position, aimPos)
    local sharp = math.clamp((_G.XenoV5.AimbotSmooth or 10) / 10, 0.05, 1)
    if _G.XenoV5.AutoShoot or _G.XenoV5.SheriffAutoKill or sharp >= 0.95 then
        camera.CFrame = goal
    else
        camera.CFrame = camera.CFrame:Lerp(goal, sharp)
    end
    local shootPos, shootOnScreen = camera:WorldToViewportPoint(aimPos)
    local shouldShoot = _G.XenoV5.AutoShoot or _G.XenoV5.SheriffAutoKill
    if shouldShoot and shootOnScreen and tick() - lastGunShot > AUTO_SHOOT_COOLDOWN then
        lastGunShot = tick()
        local sx, sy = shootPos.X, shootPos.Y
        task.delay(0.01, function()
            if Alive() then DoMouseClickAt(sx, sy) end
        end)
    end
end

pcall(function() RunService:UnbindFromRenderStep("XenoAimbot") end)
local aimBindOK = pcall(function()
    RunService:BindToRenderStep("XenoAimbot", Enum.RenderPriority.Camera.Value + 1, function()
        pcall(AimAndShoot)
    end)
end)
if not aimBindOK then
    RunService.RenderStepped:Connect(function() pcall(AimAndShoot) end)
end

-- [MAIN RENDER]
RunService.RenderStepped:Connect(function()
    if not Alive() then return end
    pcall(function()
        camera = workspace.CurrentCamera
        UpdateVisuals()
        HandleFly()
        HandleWaterWalk()
        if not _G.XenoV5.RealisticShaders then
            if _G.XenoV5.AlwaysDay then Lighting.ClockTime = 12 end
            if _G.XenoV5.AlwaysNight then Lighting.ClockTime = 0 end
        end
        if camera and camera.FieldOfView ~= _G.XenoV5.FOV then
            camera.FieldOfView = _G.XenoV5.FOV
        end
        local char = player.Character
        if not char then return end
        local hrp = char:FindFirstChild("HumanoidRootPart")
        local hum = char:FindFirstChild("Humanoid")
        if not hrp or not hum then return end
        if _G.XenoV5.SpeedHack then hum.WalkSpeed = _G.XenoV5.SpeedValue end
        if _G.XenoV5.Spin then
            hrp.CFrame = hrp.CFrame * CFrame.Angles(0, math.rad(30), 0)
        end
        local murderer = mdrChar or GetMurderer()
        if _G.XenoV5.Tornado and IsCharAlive(murderer) then
            local mRoot = murderer:FindFirstChild("HumanoidRootPart")
            if mRoot then
                spinAngle = spinAngle + (0.2 * (_G.XenoV5.TornadoIntensity or 1))
                local radius = _G.XenoV5.TornadoRadius or 15
                local orbit = mRoot.Position + Vector3.new(math.cos(spinAngle) * radius, 5, math.sin(spinAngle) * radius)
                hrp.CFrame = CFrame.lookAt(orbit, mRoot.Position)
                hrp.Velocity = Vector3.new(0, 0, 0)
            end
        end
        if _G.XenoV5.FakeLag and hrp and not fakeLagBusy then
            local chance = math.floor((_G.XenoV5.FakeLagIntensity or 0.3) * 10)
            if math.random(1, 10) > (10 - chance) then
                fakeLagBusy = true
                hrp.Anchored = true
                task.delay(0.1 * (_G.XenoV5.FakeLagIntensity or 0.3), function()
                    pcall(function()
                        if Alive() then hrp.Anchored = false end
                    end)
                    fakeLagBusy = false
                end)
            end
        end
        local thrust = hrp:FindFirstChild("UltBodyThrust")
        if thrust then thrust:Destroy() end
        local spin = hrp:FindFirstChild("UltAngularVel")
        if spin then spin:Destroy() end
        if hum.PlatformStand and not flying and not flingBusy then
            hum.PlatformStand = false
        end
        if _G.XenoV5.SheriffAutoKill and HasGunEquipped() and IsCharAlive(murderer) then
            if tick() - lastSheriffKill > 0.25 then
                lastSheriffKill = tick()
                hrp.CFrame = murderer.HumanoidRootPart.CFrame * CFrame.new(0, 5, -12)
            end
        end
    end)
end)

-- =========================================================
-- [FIX #2: ANTI-FLING - как в 5.5, но пропускает свою цель]
-- =========================================================
local antiFlingParts = {}
local antiFlingConnections = {}
local function SetupAntiFlingCharacter(char)
    if not char or antiFlingParts[char] then return end
    antiFlingParts[char] = {}
    local function addPart(part)
        if part:IsA("BasePart") then table.insert(antiFlingParts[char], part) end
    end
    for _, part in pairs(char:GetDescendants()) do addPart(part) end
    local conn = {}
    conn.DescendantAdded = char.DescendantAdded:Connect(function(part)
        if antiFlingParts[char] then addPart(part) end
    end)
    conn.AncestryChanged = char.AncestryChanged:Connect(function()
        if not char.Parent then
            antiFlingParts[char] = nil
            if antiFlingConnections[char] then
                pcall(function() antiFlingConnections[char].DescendantAdded:Disconnect() end)
                pcall(function() antiFlingConnections[char].AncestryChanged:Disconnect() end)
                antiFlingConnections[char] = nil
            end
        end
    end)
    antiFlingConnections[char] = conn
end

RunService.RenderStepped:Connect(function()
    if not Alive() then return end
    if not _G.XenoV5.AntiFling then return end
    pcall(function()
        for _, v in pairs(Players:GetPlayers()) do
            if v ~= player and v.Character then
                -- не мешаем своему флингу: пропускаем текущую цель
                if v == currentFlingTarget then continue end
                local char = v.Character
                SetupAntiFlingCharacter(char)
                local parts = antiFlingParts[char]
                if parts then
                    for i = #parts, 1, -1 do
                        local part = parts[i]
                        if not part or not part.Parent then
                            table.remove(parts, i)
                        else
                            part.CanCollide = false
                            part.Velocity = Vector3.new(0, 0, 0)
                            part.RotVelocity = Vector3.new(0, 0, 0)
                        end
                    end
                end
            end
        end
    end)
end)

-- =========================================================
-- [FIX #2: NOCLIP - как в 5.5, блокируется только на момент флинга]
-- =========================================================
RunService.Heartbeat:Connect(function()
    if not Alive() then return end
    pcall(function()
        if _G.XenoV5.Noclip and not flingBusy and player.Character then
            for _, part in pairs(player.Character:GetDescendants()) do
                if part:IsA("BasePart") then part.CanCollide = false end
            end
        end
        if _G.XenoV5.RemoveDoors then
            if not doorsCleaned then
                doorsCleaned = true
                for _, v in pairs(workspace:GetDescendants()) do
                    if v.Name == "Door" or v.Name == "MapDoor" then
                        pcall(function() v:Destroy() end)
                    end
                end
            end
        else
            doorsCleaned = false
        end
    end)
end)

-- [CTRL CLICK TP + PART BUILDER CLICK]
mouse.Button1Down:Connect(function()
    if not Alive() then return end
    if _G.XenoV5.CtrlClickTP and UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then
        if mouse.Hit and player.Character and player.Character:FindFirstChild("HumanoidRootPart") then
            player.Character.HumanoidRootPart.CFrame = CFrame.new(mouse.Hit.Position + Vector3.new(0, 3, 0))
        end
        return
    end
    if _G.XenoV5.PartBuilder and _G.XenoV5.PartClickSpawn and not UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then
        if mouse.Hit then SpawnPartAt(mouse.Hit.Position) end
    end
end)

-- [KILL AURA LOOP]
task.spawn(function()
    while Alive() do
        task.wait(0.1)
        pcall(function()
            if not _G.XenoV5.MurdererAura then return end
            if not HasKnifeEquipped() then return end
            local char = player.Character
            if not char then return end
            local hrp = char:FindFirstChild("HumanoidRootPart")
            if not hrp then return end
            if tick() - lastAura < 0.15 then return end
            for _, target in pairs(Players:GetPlayers()) do
                if target ~= player and IsCharAlive(target.Character) then
                    local targetHrp = target.Character:FindFirstChild("HumanoidRootPart")
                    if targetHrp then
                        local dist = (hrp.Position - targetHrp.Position).Magnitude
                        if dist <= _G.XenoV5.KillAuraRange then
                            hrp.CFrame = targetHrp.CFrame * CFrame.new(0, 0, 1.2)
                            local center = GetScreenCenter()
                            DoMouseClickAt(center.X, center.Y)
                            lastAura = tick()
                            break
                        end
                    end
                end
            end
        end)
    end
end)

-- [AUTO FARM COINS - TURBO]
local coinScanTime = 0
local function GetCoinPart(c)
    if not c then return nil end
    if c:IsA("BasePart") then return c end
    return c:FindFirstChildWhichIsA("BasePart")
end
local function ContainerHasCoins(container)
    for _, c in pairs(container:GetChildren()) do
        if c.Name:find("Coin") and GetCoinPart(c) then return true end
    end
    return false
end
local function FindCoinContainer()
    if cachedCoinContainer and cachedCoinContainer.Parent and ContainerHasCoins(cachedCoinContainer) then
        return cachedCoinContainer
    end
    if tick() - coinScanTime < 0.5 and cachedCoinContainer and cachedCoinContainer.Parent then
        return cachedCoinContainer
    end
    coinScanTime = tick()
    cachedCoinContainer = nil
    local myRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    local best, bestD = nil, math.huge
    for _, desc in pairs(workspace:GetDescendants()) do
        if desc.Name == "CoinContainer" then
            for _, c in pairs(desc:GetChildren()) do
                if c.Name:find("Coin") then
                    local part = GetCoinPart(c)
                    if part then
                        local d = myRoot and (part.Position - myRoot.Position).Magnitude or 0
                        if d < bestD then bestD = d best = desc end
                        break
                    end
                end
            end
        end
    end
    cachedCoinContainer = best
    return best
end
local function CheckCashbagFull(char)
    local okFull, isFull = pcall(function()
        local playerGui = player:FindFirstChild("PlayerGui")
        local mainGui = playerGui and playerGui:FindFirstChild("MainGUI")
        local gameGui = mainGui and mainGui:FindFirstChild("Game")
        local cashbag = gameGui and gameGui:FindFirstChild("Cashbag")
        if cashbag then
            local full = cashbag:FindFirstChild("Full")
            if full and full.Visible then return true end
        end
        return false
    end)
    return okFull and isFull or false
end

task.spawn(function()
    while Alive() do
        task.wait(0.03)
        if _G.XenoV5.AutoFarmCoins then
            pcall(function()
                local char = player.Character
                if not char then return end
                local hrp = char:FindFirstChild("HumanoidRootPart")
                if not hrp then return end
                local container = FindCoinContainer()
                if not container then return end
                local coins = {}
                for _, c in pairs(container:GetChildren()) do
                    if c.Name:find("Coin") then
                        local part = GetCoinPart(c)
                        if part then table.insert(coins, part) end
                    end
                end
                if #coins == 0 then return end
                table.sort(coins, function(a, b)
                    return (a.Position - hrp.Position).Magnitude < (b.Position - hrp.Position).Magnitude
                end)
                local coin = coins[1]
                local speed = math.clamp(_G.XenoV5.AutoFarmSpeed or 120, 20, 300)
                local guard = 0
                while Alive() and _G.XenoV5.AutoFarmCoins and coin.Parent and guard < 900 do
                    guard = guard + 1
                    local target = coin.Position + Vector3.new(0, 1, 0)
                    local delta = target - hrp.Position
                    local dist = delta.Magnitude
                    if dist < 2 then break end
                    local step = math.min(dist, speed * 0.016)
                    hrp.CFrame = hrp.CFrame + delta.Unit * step
                    hrp.Velocity = Vector3.new(0, 0, 0)
                    task.wait(0.016)
                end
                if CheckCashbagFull(char) then
                    pcall(function() char:BreakJoints() end)
                    task.wait(0.5)
                end
            end)
        else
            cachedCoinContainer = nil
        end
    end
end)

-- [AUTO GRAB GUN LOOP]
task.spawn(function()
    while Alive() do
        task.wait(0.25)
        pcall(function()
            if not _G.XenoV5.AutoGrabGun then return end
            if _G.IsTeleporting then return end
            if IsLocalMurderer() then return end
            if HasGunAnywhere() then return end
            local char = player.Character
            if not char then return end
            local hrp = char:FindFirstChild("HumanoidRootPart")
            if not hrp then return end
            if not cachedGunDrop and tick() - lastGunSearch > 5 then
                lastGunSearch = tick()
                local drop = workspace:FindFirstChild("GunDrop", true)
                if drop then SetCachedGun(drop) end
            end
            if cachedGunDrop and cachedGunDrop.Parent then
                local murderer = GetMurderer()
                local isSafe = true
                if murderer and murderer:FindFirstChild("HumanoidRootPart") then
                    local distToGun = (murderer.HumanoidRootPart.Position - cachedGunDrop.Position).Magnitude
                    if distToGun < 10 then isSafe = false end
                end
                if isSafe then
                    _G.IsTeleporting = true
                    local oldPos = hrp.CFrame
                    hrp.CFrame = cachedGunDrop.CFrame + Vector3.new(0, 2, 0)
                    task.wait(0.2)
                    hrp.CFrame = oldPos
                    task.wait(0.5)
                    _G.IsTeleporting = false
                end
            end
        end)
    end
end)

-- [CHAT SPAMMER]
task.spawn(function()
    while Alive() do
        if _G.XenoV5.ChatSpam then
            pcall(function()
                local chatEvents = game:GetService("ReplicatedStorage"):FindFirstChild("DefaultChatSystemChatEvents")
                if chatEvents then
                    local sayEvent = chatEvents:FindFirstChild("SayMessageRequest")
                    if sayEvent then sayEvent:FireServer(_G.XenoV5.SpamText, "All") end
                end
            end)
        end
        task.wait(2.5)
    end
end)

-- =========================================================
-- [FIX #3: RESPAWN HANDLER - сброс OldPos и Fly]
-- =========================================================
player.CharacterAdded:Connect(function(char)
    if not Alive() then return end
    getgenv().OldPos = nil
    fakeLagBusy = false
    pcall(function() if flyBv then flyBv:Destroy() end end)
    pcall(function() if flyBg then flyBg:Destroy() end end)
    flyBv, flyBg = nil, nil
    flying = false
    SetupDeathListenerForChar(char)
end)
SetupDeathListenerForChar(player.Character)

Notify("NORMALNIY MM2", "V" .. SCRIPT_VERSION .. " loaded! Tabs fixed, noclip/anti-fling fixed, respawn-safe fling.", 5)
