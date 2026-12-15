-- =========================================================
-- INJECT 2 : TELEPORT MENU (SYNCED WITH NORMALNIY HUB 4.0)
-- Тянет настройки из _G.XenoV5: AccentColor, UIScale, UIOpacity,
-- Noclip, ESP_*, Chams, Notifications. Без хаба - standalone.
-- =========================================================
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local player = Players.LocalPlayer

-- === ПАЛИТРА ХАБА ===
local ACCENT_COLORS = {
    Green = Color3.fromRGB(0, 255, 128),
    Blue = Color3.fromRGB(0, 150, 255),
    Red = Color3.fromRGB(255, 70, 70),
    Purple = Color3.fromRGB(170, 80, 255),
    Orange = Color3.fromRGB(255, 150, 0),
    Cyan = Color3.fromRGB(0, 230, 230),
    Pink = Color3.fromRGB(255, 90, 170),
}
local CLOSE_COLOR = Color3.fromRGB(200, 50, 50)
local SECONDARY_TEXT = Color3.fromRGB(180, 180, 180)

-- === МОСТ К ХАБУ ===
local function Hub() return _G.XenoV5 end
local function GetSetting(key, default)
    local h = Hub()
    if h and h[key] ~= nil then return h[key] end
    return default
end
local function GetAccent()
    return ACCENT_COLORS[GetSetting("AccentColor", "Green")] or ACCENT_COLORS.Green
end
local function GetOpacityOffset()
    local op = math.clamp(tonumber(GetSetting("UIOpacity", 95)) or 95, 10, 100) / 100
    return 1 - op
end

local accentTargets = {}
local bgTargets = {}
local function RegAccent(inst, prop) table.insert(accentTargets, {inst = inst, prop = prop}) end
local function RegBG(inst, base) table.insert(bgTargets, {inst = inst, base = base}) end

local function ApplyTheme()
    local col = GetAccent()
    for _, e in pairs(accentTargets) do
        pcall(function() e.inst[e.prop] = col end)
    end
end
local function ApplyOpacity()
    local off = GetOpacityOffset()
    for _, e in pairs(bgTargets) do
        pcall(function()
            e.inst.BackgroundTransparency = math.clamp(e.base + off, 0, 1)
        end)
    end
end
local function BGTransparency(base)
    return math.clamp(base + GetOpacityOffset(), 0, 1)
end

_G.TabInjected = true

-- === GUI ===
local sg = Instance.new("ScreenGui")
sg.Name = "TeleportMenuSystem"
sg.ResetOnSpawn = false
sg.IgnoreGuiInset = true
sg.DisplayOrder = 999999

pcall(function()
    local playerGui = player:FindFirstChildOfClass("PlayerGui")
    if playerGui then
        local old = playerGui:FindFirstChild("TeleportMenuSystem")
        if old then old:Destroy() end
    end
end)
local function cleanAndParent(parent)
    pcall(function()
        local old = parent:FindFirstChild("TeleportMenuSystem")
        if old then old:Destroy() end
    end)
    pcall(function() sg.Parent = parent end)
end
local coreSuccess, coreGui = pcall(function() return game:GetService("CoreGui") end)
if coreSuccess and coreGui then cleanAndParent(coreGui) end
if not sg.Parent then cleanAndParent(player:WaitForChild("PlayerGui")) end

local function isAlive()
    return _G.TabInjected and sg ~= nil and sg.Parent ~= nil
end

-- === ГЛАВНОЕ ОКНО ===
local frame = Instance.new("Frame")
frame.Name = "MainFrame"
frame.Size = UDim2.new(0, 280, 0, 450)
frame.Position = UDim2.new(0.5, -140, 0.5, -225)
frame.BackgroundColor3 = Color3.fromRGB(15, 15, 15)
frame.BackgroundTransparency = BGTransparency(0)
frame.BorderSizePixel = 0
frame.Active = true
frame.Parent = sg
Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 10)
RegBG(frame, 0)

local uiScale = Instance.new("UIScale", frame)
local function ApplyScale()
    uiScale.Scale = math.clamp(tonumber(GetSetting("UIScale", 100)) or 100, 80, 130) / 100
end

local stroke = Instance.new("UIStroke", frame)
stroke.Color = GetAccent()
stroke.Thickness = 2
RegAccent(stroke, "Color")

local closeBtn = Instance.new("TextButton")
closeBtn.Name = "CloseButton"
closeBtn.Size = UDim2.new(0, 30, 0, 30)
closeBtn.Position = UDim2.new(1, -35, 0, 5)
closeBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
closeBtn.BackgroundTransparency = BGTransparency(0)
closeBtn.Text = "×"
closeBtn.TextColor3 = Color3.new(1, 1, 1)
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 20
closeBtn.Parent = frame
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 6)
RegBG(closeBtn, 0)
closeBtn.MouseEnter:Connect(function() closeBtn.TextColor3 = CLOSE_COLOR end)
closeBtn.MouseLeave:Connect(function() closeBtn.TextColor3 = Color3.new(1, 1, 1) end)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -40, 0, 40)
title.Position = UDim2.new(0, 15, 0, 0)
title.BackgroundTransparency = 1
title.Text = "TELEPORT (F2)"
title.TextColor3 = GetAccent()
title.Font = Enum.Font.GothamBold
title.TextSize = 14
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = frame
RegAccent(title, "TextColor3")

-- === ПОИСК ===
local searchQuery = ""
local searchBar = Instance.new("TextBox")
searchBar.Size = UDim2.new(1, -20, 0, 30)
searchBar.Position = UDim2.new(0, 10, 0, 40)
searchBar.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
searchBar.BackgroundTransparency = BGTransparency(0)
searchBar.PlaceholderText = "Search Player..."
searchBar.PlaceholderColor3 = SECONDARY_TEXT
searchBar.Text = ""
searchBar.TextColor3 = Color3.new(1, 1, 1)
searchBar.Font = Enum.Font.Gotham
searchBar.TextSize = 13
searchBar.ClearTextOnFocus = false
searchBar.Parent = frame
Instance.new("UICorner", searchBar).CornerRadius = UDim.new(0, 6)
RegBG(searchBar, 0)

-- === СПИСОК ===
local scroll = Instance.new("ScrollingFrame")
scroll.Size = UDim2.new(1, -20, 1, -135)
scroll.Position = UDim2.new(0, 10, 0, 80)
scroll.BackgroundTransparency = 1
scroll.BorderSizePixel = 0
scroll.ScrollBarThickness = 2
scroll.ScrollBarImageColor3 = GetAccent()
scroll.Parent = frame
RegAccent(scroll, "ScrollBarImageColor3")
local layout = Instance.new("UIListLayout", scroll)
layout.Padding = UDim.new(0, 6)
layout.SortOrder = Enum.SortOrder.LayoutOrder

-- === СОСТОЯНИЕ ===
local isNoclip = false
local isESP = false
local spectating = nil
local hubWasPresent = false

local highlightSupported = false
pcall(function()
    local test = Instance.new("Highlight")
    highlightSupported = true
    test:Destroy()
end)

local function noclipOn()
    local h = Hub()
    if h then return h.Noclip == true end
    return isNoclip
end
local function espOn()
    local h = Hub()
    if h then
        return h.ESP_Murderer == true or h.ESP_Sheriff == true or h.ESP_Innocent == true
    end
    return isESP
end

-- === КАМЕРА / ТЕЛЕПОРТ / КОЛЛИЗИИ ===
local function resetCamera()
    local cam = workspace.CurrentCamera
    local char = player.Character
    if cam and char then
        local hum = char:FindFirstChildOfClass("Humanoid")
        if hum then cam.CameraSubject = hum end
    end
    spectating = nil
end
local function spectatePlayer(targetPlayer)
    local cam = workspace.CurrentCamera
    local targetChar = targetPlayer and targetPlayer.Character
    if not cam or not targetChar then return end
    local hum = targetChar:FindFirstChildOfClass("Humanoid")
    if hum then
        cam.CameraSubject = hum
        spectating = targetPlayer
    end
end
local function teleportToPlayer(targetPlayer)
    local myChar = player.Character
    local targetChar = targetPlayer and targetPlayer.Character
    if not myChar or not targetChar then return end
    local targetRoot = targetChar:FindFirstChild("HumanoidRootPart")
    if not targetRoot then return end
    local goal = targetRoot.CFrame * CFrame.new(0, 0, 3)
    if myChar.PrimaryPart then
        local ok = pcall(function() myChar:SetPrimaryPartCFrame(goal) end)
        if ok then return end
    end
    local myRoot = myChar:FindFirstChild("HumanoidRootPart")
    if myRoot then myRoot.CFrame = goal end
end
local function setCharacterCollision(enabled)
    local char = player.Character
    if not char then return end
    for _, part in pairs(char:GetDescendants()) do
        if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
            if part.Parent and not part.Parent:IsA("Accessory") then
                part.CanCollide = enabled
            end
        end
    end
end
local function clearAllESP()
    for _, p in pairs(Players:GetPlayers()) do
        if p.Character then
            local h = p.Character:FindFirstChild("CombinedESP_Highlight")
            if h then h:Destroy() end
        end
    end
end

-- === РОЛИ (КАК В ХАБЕ) ===
local function classify(name)
    local n = tostring(name):lower()
    if n:find("knife") or n:find("murder") or n:find("blade") or n:find("killer") then return "MURDERER" end
    if n:find("gun") or n:find("revolver") or n:find("pistol") or n:find("sheriff")
        or n:find("deagle") or n:find("colt") or n:find("beretta") or n:find("shoot")
        or n:find("police") then return "SHERIFF" end
    return nil
end
local function getRoleInfo(p)
    local role = "[INNOCENT]"
    local color = Color3.fromRGB(0, 255, 0)
    local found = nil
    if p.Character then
        for _, t in pairs(p.Character:GetChildren()) do
            if t:IsA("Tool") then
                local r = classify(t.Name)
                if r then found = r break end
            end
        end
        if not found then
            local backpack = p:FindFirstChild("Backpack")
            if backpack then
                for _, t in pairs(backpack:GetChildren()) do
                    if t:IsA("Tool") then
                        local r = classify(t.Name)
                        if r then found = r break end
                    end
                end
            end
        end
    end
    if found == "MURDERER" then
        role = "[MURDERER]"
        color = Color3.fromRGB(255, 0, 0)
    elseif found == "SHERIFF" then
        role = "[SHERIFF]"
        color = Color3.fromRGB(0, 100, 255)
    end
    return role, color
end

-- === ОБНОВЛЕНИЕ СПИСКА ===
local orderCounter = 0
local function refresh()
    if not isAlive() then return end
    for _, v in pairs(scroll:GetChildren()) do
        if v:IsA("GuiObject") then v:Destroy() end
    end
    orderCounter = 0
    local query = string.lower(searchQuery)
    for _, p in pairs(Players:GetPlayers()) do
        if p ~= player then
            local lowerName = string.lower(p.Name)
            local lowerDisplay = string.lower(p.DisplayName)
            local visible = query == ""
                or string.find(lowerName, query, 1, true) ~= nil
                or string.find(lowerDisplay, query, 1, true) ~= nil
            if visible then
                orderCounter = orderCounter + 1
                local card = Instance.new("Frame")
                card.Name = p.Name
                card.LayoutOrder = orderCounter
                card.Size = UDim2.new(1, -5, 0, 56)
                card.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
                card.BackgroundTransparency = BGTransparency(0)
                card.Parent = scroll
                Instance.new("UICorner", card).CornerRadius = UDim.new(0, 6)
                RegBG(card, 0)

                local avatar = Instance.new("ImageLabel")
                avatar.Size = UDim2.new(0, 40, 0, 40)
                avatar.Position = UDim2.new(0, 6, 0.5, -20)
                avatar.BackgroundColor3 = Color3.fromRGB(45, 45, 45)
                avatar.Image = "rbxthumb://type=AvatarHeadShot&id=" .. p.UserId .. "&w=150&h=150"
                avatar.Parent = card
                Instance.new("UICorner", avatar).CornerRadius = UDim.new(1, 0)

                local dName = Instance.new("TextLabel")
                dName.Size = UDim2.new(1, -145, 0, 16)
                dName.Position = UDim2.new(0, 54, 0, 6)
                dName.BackgroundTransparency = 1
                dName.Text = p.DisplayName
                dName.TextColor3 = Color3.new(1, 1, 1)
                dName.Font = Enum.Font.GothamBold
                dName.TextSize = 13
                dName.TextXAlignment = Enum.TextXAlignment.Left
                dName.TextTruncate = Enum.TextTruncate.AtEnd
                dName.Parent = card

                local roleText, roleColor = getRoleInfo(p)
                local roleLabel = Instance.new("TextLabel")
                roleLabel.Name = "RoleLabel"
                roleLabel.Size = UDim2.new(1, -145, 0, 14)
                roleLabel.Position = UDim2.new(0, 54, 0, 23)
                roleLabel.BackgroundTransparency = 1
                roleLabel.Text = roleText
                roleLabel.TextColor3 = roleColor
                roleLabel.Font = Enum.Font.GothamBold
                roleLabel.TextSize = 11
                roleLabel.TextXAlignment = Enum.TextXAlignment.Left
                roleLabel.TextTruncate = Enum.TextTruncate.AtEnd
                roleLabel.Parent = card

                local uName = Instance.new("TextLabel")
                uName.Size = UDim2.new(1, -145, 0, 12)
                uName.Position = UDim2.new(0, 54, 0, 38)
                uName.BackgroundTransparency = 1
                uName.Text = "@" .. p.Name
                uName.TextColor3 = SECONDARY_TEXT
                uName.Font = Enum.Font.Gotham
                uName.TextSize = 10
                uName.TextXAlignment = Enum.TextXAlignment.Left
                uName.TextTruncate = Enum.TextTruncate.AtEnd
                uName.Parent = card

                local tpBtn = Instance.new("TextButton")
                tpBtn.Size = UDim2.new(0, 34, 0, 30)
                tpBtn.Position = UDim2.new(1, -80, 0.5, -15)
                tpBtn.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
                tpBtn.BackgroundTransparency = BGTransparency(0)
                tpBtn.Text = "TP"
                tpBtn.TextColor3 = GetAccent()
                tpBtn.Font = Enum.Font.GothamBold
                tpBtn.TextSize = 12
                tpBtn.Parent = card
                Instance.new("UICorner", tpBtn).CornerRadius = UDim.new(0, 6)
                RegBG(tpBtn, 0)
                RegAccent(tpBtn, "TextColor3")
                tpBtn.MouseButton1Click:Connect(function() teleportToPlayer(p) end)

                local specBtn = Instance.new("TextButton")
                specBtn.Size = UDim2.new(0, 34, 0, 30)
                specBtn.Position = UDim2.new(1, -41, 0.5, -15)
                specBtn.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
                specBtn.BackgroundTransparency = BGTransparency(0)
                specBtn.Text = "👁"
                specBtn.TextColor3 = Color3.new(1, 1, 1)
                specBtn.Font = Enum.Font.GothamBold
                specBtn.TextSize = 14
                specBtn.Parent = card
                Instance.new("UICorner", specBtn).CornerRadius = UDim.new(0, 6)
                RegBG(specBtn, 0)
                specBtn.MouseButton1Click:Connect(function() spectatePlayer(p) end)
            end
        end
    end
    scroll.CanvasSize = UDim2.new(0, 0, 0, layout.AbsoluteContentSize.Y + 5)
end

-- === НИЖНЯЯ ПАНЕЛЬ ===
local utilityFrame = Instance.new("Frame")
utilityFrame.Size = UDim2.new(1, -20, 0, 45)
utilityFrame.Position = UDim2.new(0, 10, 1, -52)
utilityFrame.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
utilityFrame.BackgroundTransparency = BGTransparency(0)
utilityFrame.Parent = frame
Instance.new("UICorner", utilityFrame).CornerRadius = UDim.new(0, 6)
RegBG(utilityFrame, 0)
local uLayout = Instance.new("UIListLayout", utilityFrame)
uLayout.FillDirection = Enum.FillDirection.Horizontal
uLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
uLayout.VerticalAlignment = Enum.VerticalAlignment.Center
uLayout.Padding = UDim.new(0, 10)

local function createUtilBtn(text)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0, 75, 0, 30)
    btn.BackgroundColor3 = Color3.fromRGB(45, 45, 45)
    btn.BackgroundTransparency = BGTransparency(0)
    btn.Text = text
    btn.TextColor3 = Color3.new(1, 1, 1)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 12
    btn.Parent = utilityFrame
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
    RegBG(btn, 0)
    return btn
end
local noclipBtn = createUtilBtn("NOCLIP")
local espBtn = createUtilBtn("ESP")
local unspecBtn = createUtilBtn("UN-SPEC")

local function updateUtilColors()
    local col = GetAccent()
    noclipBtn.TextColor3 = noclipOn() and col or Color3.new(1, 1, 1)
    espBtn.TextColor3 = espOn() and col or Color3.new(1, 1, 1)
end

unspecBtn.MouseButton1Click:Connect(function() resetCamera() end)

-- === NOCLIP (ОБЩИЙ ФЛАГ С ХАБОМ) ===
noclipBtn.MouseButton1Click:Connect(function()
    local h = Hub()
    if h then
        h.Noclip = not (h.Noclip == true)
        isNoclip = h.Noclip == true
    else
        isNoclip = not isNoclip
    end
    if not noclipOn() then setCharacterCollision(true) end
    updateUtilColors()
end)

-- === ESP (ЕСЛИ ХАБ ЕСТЬ - УПРАВЛЯЕМ ЕГО ФЛАГАМИ) ===
espBtn.MouseButton1Click:Connect(function()
    local h = Hub()
    if h then
        local newState = not espOn()
        h.ESP_Murderer = newState
        h.ESP_Sheriff = newState
        h.ESP_Innocent = newState
        isESP = newState
        clearAllESP()
    else
        if not highlightSupported then return end
        isESP = not isESP
        if not isESP then clearAllESP() end
    end
    updateUtilColors()
end)

-- === ЗАКРЫТИЕ ===
closeBtn.MouseButton1Click:Connect(function()
    _G.TabInjected = false
    resetCamera()
    clearAllESP()
    if not Hub() then
        if isNoclip then setCharacterCollision(true) end
    end
    sg:Destroy()
end)

-- === NOCLIP LOOP ===
RunService.Stepped:Connect(function()
    if not isAlive() then return end
    if not noclipOn() then return end
    local char = player.Character
    if not char then return end
    for _, part in pairs(char:GetDescendants()) do
        if part:IsA("BasePart") then part.CanCollide = false end
    end
end)

-- === ESP LOOP (ТОЛЬКО БЕЗ ХАБА) ===
RunService.RenderStepped:Connect(function()
    if not isAlive() then return end
    if Hub() then return end -- хаб сам рисует ESP
    if not isESP or not highlightSupported then return end
    local chams = GetSetting("Chams", false) == true
    for _, p in pairs(Players:GetPlayers()) do
        if p ~= player and p.Character then
            local h = p.Character:FindFirstChild("CombinedESP_Highlight")
            if not h then
                h = Instance.new("Highlight")
                h.Name = "CombinedESP_Highlight"
                h.FillTransparency = 0.5
                h.OutlineColor = Color3.new(1, 1, 1)
                h.Parent = p.Character
            end
            local _, roleColor = getRoleInfo(p)
            h.FillColor = roleColor
            h.DepthMode = chams and Enum.HighlightDepthMode.AlwaysOnTop or Enum.HighlightDepthMode.Occluded
            h.Adornee = p.Character
        end
    end
end)

-- === СИНХРОНИЗАЦИЯ С ХАБОМ (ТЕМА + ФЛАГИ) ===
task.spawn(function()
    while isAlive() do
        task.wait(0.4)
        if not isAlive() then break end
        ApplyTheme()
        ApplyOpacity()
        ApplyScale()
        local h = Hub()
        if h then
            if not hubWasPresent then
                hubWasPresent = true
                clearAllESP()
            end
            isNoclip = h.Noclip == true
            isESP = espOn()
        end
        updateUtilColors()
        if not scroll or not scroll.Parent then break end
        if spectating and (
            not spectating.Parent
            or not spectating.Character
            or not spectating.Character:FindFirstChildOfClass("Humanoid")
        ) then
            resetCamera()
        end
        for _, p in pairs(Players:GetPlayers()) do
            if p ~= player then
                local card = scroll:FindFirstChild(p.Name)
                local roleLabel = card and card:FindFirstChild("RoleLabel")
                if roleLabel then
                    local roleText, roleColor = getRoleInfo(p)
                    roleLabel.Text = roleText
                    roleLabel.TextColor3 = roleColor
                end
            end
        end
    end
end)

-- === ПОИСК ===
searchBar:GetPropertyChangedSignal("Text"):Connect(function()
    if not isAlive() then return end
    searchQuery = searchBar.Text
    refresh()
end)

-- === F2 ===
UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if not isAlive() then return end
    if gameProcessed then return end
    if input.KeyCode == Enum.KeyCode.F2 then
        frame.Visible = not frame.Visible
    end
end)

-- === ПЕРЕТАСКИВАНИЕ ===
local dragging = false
local dragStart = nil
local startPos = nil
frame.InputBegan:Connect(function(input)
    if not isAlive() then return end
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging = true
        dragStart = input.Position
        startPos = frame.Position
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if not isAlive() then return end
    if dragging and dragStart and startPos and input.UserInputType == Enum.UserInputType.MouseMovement then
        local delta = input.Position - dragStart
        frame.Position = UDim2.new(
            startPos.X.Scale, startPos.X.Offset + delta.X,
            startPos.Y.Scale, startPos.Y.Offset + delta.Y
        )
    end
end)
UserInputService.InputEnded:Connect(function(input)
    if not isAlive() then return end
    if input.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
end)

-- === ИВЕНТЫ ИГРОКОВ ===
Players.PlayerAdded:Connect(function()
    if not isAlive() then return end
    refresh()
end)
Players.PlayerRemoving:Connect(function(p)
    if not isAlive() then return end
    if p.Character then
        local h = p.Character:FindFirstChild("CombinedESP_Highlight")
        if h then h:Destroy() end
    end
    if spectating == p then resetCamera() end
    refresh()
end)

-- === СТАРТ ===
ApplyTheme()
ApplyOpacity()
ApplyScale()
updateUtilColors()
refresh()
pcall(function()
    if GetSetting("Notifications", true) ~= false then
        game.StarterGui:SetCore("SendNotification", {
            Title = "🔥 TELEPORT MENU",
            Text = Hub() and "Synced with NORMALNIY HUB 4.0!" or "Standalone mode (hub not loaded).",
            Duration = 3,
            Icon = "rbxassetid://6023426923"
        })
    end
end)
