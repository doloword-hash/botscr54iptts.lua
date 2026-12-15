-- =========================================================
-- INJECT 1 : BOT v7 "ESCORT / GRAB-FIX" (SYNCED HUB 4.0)
-- Fixes: no stall when murderer leaves gun, no "invisible wall"
-- at pickups, innocent escorts sheriff (never blocks him),
-- leaves when murderer closes on sheriff.
-- =========================================================
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local player = Players.LocalPlayer
while not player do player = Players.LocalPlayer task.wait() end

if not getgenv then pcall(function() getgenv = function() return _G end end) end
local SESSION = {dead = false}
pcall(function()
    local old = getgenv().NORMALNIY_BOT_SESSION
    if old and type(old) == "table" then old.dead = true end
    getgenv().NORMALNIY_BOT_SESSION = SESSION
end)
local function Alive() return not SESSION.dead end
_G.BotInjected = true

-- === HUB BRIDGE ===
local ACCENT_COLORS = {
    Green = Color3.fromRGB(0,255,128), Blue = Color3.fromRGB(0,150,255),
    Red = Color3.fromRGB(255,70,70), Purple = Color3.fromRGB(170,80,255),
    Orange = Color3.fromRGB(255,150,0), Cyan = Color3.fromRGB(0,230,230),
    Pink = Color3.fromRGB(255,90,170),
}
local function Hub() return _G.XenoV5 end
local function GetSetting(k,d)
    local h = Hub()
    if h and h[k] ~= nil then return h[k] end
    return d
end
local function GetAccent() return ACCENT_COLORS[GetSetting("AccentColor","Green")] or ACCENT_COLORS.Green end
local function OpOffset() return 1 - math.clamp(tonumber(GetSetting("UIOpacity",95)) or 95,10,100)/100 end
local accentT, bgT = {}, {}
local function RegA(i,p) table.insert(accentT,{inst=i,prop=p}) end
local function RegB(i,b) table.insert(bgT,{inst=i,base=b}) end
local function ApplyTheme()
    local c = GetAccent()
    for _,e in pairs(accentT) do pcall(function() e.inst[e.prop]=c end) end
end
local function ApplyOpacity()
    local o = OpOffset()
    for _,e in pairs(bgT) do pcall(function() e.inst.BackgroundTransparency=math.clamp(e.base+o,0,1) end) end
end
local function BGT(b) return math.clamp(b+OpOffset(),0,1) end

-- === ROLES / WEAPONS ===
local function classify(n)
    n = tostring(n):lower()
    if n:find("knife") or n:find("murder") or n:find("blade") or n:find("killer") then return "Murderer" end
    if n:find("gun") or n:find("revolver") or n:find("pistol") or n:find("sheriff")
        or n:find("deagle") or n:find("colt") or n:find("beretta") or n:find("shoot")
        or n:find("police") then return "Sheriff" end
    return nil
end
local function toolIn(c,r)
    if not c then return nil end
    for _,t in pairs(c:GetChildren()) do
        if t:IsA("Tool") and classify(t.Name)==r then return t end
    end
    return nil
end
local function LocalRole()
    local c = player.Character
    if c then
        for _,t in pairs(c:GetChildren()) do
            if t:IsA("Tool") then local r=classify(t.Name) if r then return r end end
        end
    end
    local bp = player:FindFirstChild("Backpack")
    if bp then
        if toolIn(bp,"Murderer") then return "Murderer" end
        if toolIn(bp,"Sheriff") then return "Sheriff" end
    end
    return "Innocent"
end
local function EquipRole(r)
    local c = player.Character
    local h = c and c:FindFirstChildOfClass("Humanoid")
    if not h then return end
    if c then
        for _,t in pairs(c:GetChildren()) do
            if t:IsA("Tool") and classify(t.Name)==r then return end
        end
    end
    local t = toolIn(player:FindFirstChild("Backpack"), r)
    if t then pcall(function() h:EquipTool(t) end) end
end
local function HasEquipped(r)
    local c = player.Character
    if not c then return false end
    for _,t in pairs(c:GetChildren()) do
        if t:IsA("Tool") and classify(t.Name)==r then return true end
    end
    return false
end
local function AliveChar(c)
    if not c or not c.Parent then return false end
    local h=c:FindFirstChildOfClass("Humanoid")
    local r=c:FindFirstChild("HumanoidRootPart")
    return h and r and h.Health>0
end
local function GetMurderer()
    for _,p in pairs(Players:GetPlayers()) do
        if p~=player and AliveChar(p.Character) then
            if toolIn(p.Character,"Murderer") or toolIn(p:FindFirstChild("Backpack"),"Murderer") then return p.Character end
        end
    end
    return nil
end
local function GetSheriff()
    for _,p in pairs(Players:GetPlayers()) do
        if p~=player and AliveChar(p.Character) then
            if toolIn(p.Character,"Sheriff") or toolIn(p:FindFirstChild("Backpack"),"Sheriff") then return p.Character end
        end
    end
    return nil
end
local function NearestEnemy()
    local best,bd=nil,math.huge
    local my=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    if not my then return nil end
    for _,p in pairs(Players:GetPlayers()) do
        if p~=player and AliveChar(p.Character) then
            local r=p.Character:FindFirstChild("HumanoidRootPart")
            local d=(r.Position-my.Position).Magnitude
            if d<bd then bd=d best=p.Character end
        end
    end
    return best
end

-- === CACHES ===
local gunDrop, coinCont = nil, nil
local function GetBase(o)
    if not o then return nil end
    if o:IsA("BasePart") then return o end
    return o:FindFirstChildWhichIsA("BasePart")
end
local function RefreshCaches()
    if not gunDrop or not gunDrop.Parent then gunDrop = GetBase(workspace:FindFirstChild("GunDrop",true)) end
    if not coinCont or not coinCont.Parent then coinCont = workspace:FindFirstChild("CoinContainer",true) end
end
local function NearestCoin(pos)
    if not coinCont then return nil end
    local best,bd=nil,math.huge
    for _,c in pairs(coinCont:GetChildren()) do
        if c.Name:find("Coin") then
            local p=GetBase(c)
            if p then local d=(p.Position-pos).Magnitude if d<bd then bd=d best=p end end
        end
    end
    return best
end

-- === CLICK / PREDICT / LOS ===
local okV,VRS = pcall(function() return game:GetService("VirtualInputManager") end)
if not okV then VRS=nil end
local function ClickAt(x,y)
    pcall(function()
        if mousemoveabs then mousemoveabs(x,y) end
        if mouse1click then mouse1click() return end
        if mouse1press and mouse1release then
            mouse1press()
            task.delay(0.03,function() pcall(mouse1release) end)
            return
        end
        if VRS then
            VRS:SendMouseButtonEvent(x,y,0,true,game,0)
            task.delay(0.03,function() pcall(function() VRS:SendMouseButtonEvent(x,y,0,false,game,0) end) end)
            return
        end
        local t=player.Character and player.Character:FindFirstChildOfClass("Tool")
        if t then t:Activate() end
    end)
end
local aimMem={part=nil,pos=nil,t=0,vel=Vector3.new()}
local function SmoothVel(p)
    local now,pos=tick(),p.Position
    if aimMem.part~=p or not aimMem.pos or now-aimMem.t>0.25 or now-aimMem.t<=0.0001 then
        aimMem.part,aimMem.pos,aimMem.t=p,pos,now
        aimMem.vel=p.AssemblyLinearVelocity or Vector3.new()
        return aimMem.vel
    end
    local dt=now-aimMem.t
    local iv=(pos-aimMem.pos)/dt
    if iv.Magnitude>140 then iv=iv.Unit*140 end
    aimMem.vel=aimMem.vel:Lerp(iv,0.45)
    aimMem.pos,aimMem.t=pos,now
    return aimMem.vel
end
local function PredictPos(p)
    local base=p.Position
    local vel=SmoothVel(p)
    local my=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    local dist=my and (my.Position-base).Magnitude or 60
    local ping=0
    local okP,pv=pcall(function() return player:GetNetworkPing() end)
    if okP and type(pv)=="number" then ping=pv end
    local pt=math.clamp(0.035+ping*1.35+dist/1600,0,0.22)
    if vel.Magnitude<2 then pt=math.min(pt,0.02) end
    local pr=base+vel*pt
    if math.abs(vel.Y)>6 then pr=pr-Vector3.new(0,0.5*workspace.Gravity*pt*pt,0) end
    if pr~=pr then pr=base end
    return pr
end

-- === SOLID-AWARE RAYS (pickups are NOT walls!) ===
local char, hum, hrp
local rig = Instance.new("Part")
rig.Name="BotSensorRig"
rig.Size=Vector3.new(0.2,0.2,0.2)
rig.Transparency=1
rig.Anchored=true
rig.CanCollide=false
rig.CanQuery=false
rig.Parent=workspace

local function isCharPart(inst)
    local m = inst:FindFirstAncestorOfClass("Model")
    return m ~= nil and m:FindFirstChildOfClass("Humanoid") ~= nil
end
local function isClimbable(inst)
    if inst:IsA("TrussPart") then return true end
    local n = inst.Name:lower()
    return n:find("ladder") ~= nil or n:find("truss") ~= nil or n:find("vine") ~= nil
end
local function isPickup(inst)
    local n = inst.Name:lower()
    if n:find("gundrop") or n:find("coin") or n:find("pickup") or n:find("drop") or n:find("cash") then return true end
    local m = inst:FindFirstAncestorOfClass("Model")
    if m then
        local mn = m.Name:lower()
        if mn:find("gundrop") or mn:find("coin") or mn:find("pickup") then return true end
    end
    return false
end
local function isSolid(inst)
    if inst == rig then return false end
    if not inst:IsA("BasePart") then return false end
    if isCharPart(inst) then return false end
    if isPickup(inst) then return false end
    return inst.CanCollide == true
end
local function baseIgnore()
    local t={rig}
    for _,p in pairs(Players:GetPlayers()) do
        if p.Character then table.insert(t,p.Character) end
    end
    return t
end
local function castSolid(origin, direction)
    local params = RaycastParams.new()
    params.FilterDescendantsInstances = baseIgnore()
    pcall(function() params.FilterType = Enum.RaycastFilterType.Exclude end)
    params.IgnoreWater = true
    for _=1,10 do
        local res = workspace:Raycast(origin, direction, params)
        if not res then return nil end
        if isSolid(res.Instance) or isClimbable(res.Instance) then return res end
        local list = params.FilterDescendantsInstances
        table.insert(list, res.Instance)
        params.FilterDescendantsInstances = list
    end
    return nil
end
local function hasLOS(a,b)
    local d=b-a
    if d.Magnitude<0.1 then return true end
    return castSolid(a,d)==nil
end

-- === STATE ===
local botEnabled, cameraAuto, showRays = false, true, false
local speed = math.clamp(tonumber(GetSetting("SpeedValue",25)) or 25,16,100)
local combatRing = 22
local escortRadius = 10
local mode="IDLE"
local dir=Vector3.new(0,0,1)
local orbitSign, orbitT = 1, 0
local escortSign, escortT = 1, 0
local zigSign, zigT = 1, 0
local wanderDir, wanderT, wanderInt = Vector3.new(0,0,1), 0, 3
local lastPos, stuckT = Vector3.new(), 0
local progPos, progT = Vector3.new(), 0
local kickUntil, kickDir = 0, Vector3.new()
local hopT = 0
local jumpCd, shootCd, attackCd = 0,0,0
local grabSide = 1
local flankLock, flankT = nil, 0
local escPhase, escUntil, escDir, wallNormal = 0, 0, Vector3.new(), Vector3.new(0,0,1)
local allowDrop = false

local function onChar(c)
    char=c
    hum=c:WaitForChild("Humanoid",5)
    hrp=c:WaitForChild("HumanoidRootPart",5)
    if hrp then dir=hrp.CFrame.LookVector lastPos=hrp.Position progPos=hrp.Position end
    escPhase=0 flankLock=nil kickUntil=0
end
player.CharacterAdded:Connect(function(c) if Alive() then onChar(c) end end)
if player.Character then onChar(player.Character) end

-- === HELPERS ===
local function horiz(v) return Vector3.new(v.X,0,v.Z) end
local function safeUnit(v,fb)
    local h=horiz(v)
    if h.Magnitude<0.001 then return fb or dir end
    return h.Unit
end
local function rotY(v,deg)
    return (CFrame.new(Vector3.zero,v)*CFrame.Angles(0,math.rad(deg),0)).LookVector
end
local function tryJump()
    if tick()-jumpCd<0.32 then return end
    if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) jumpCd=tick() end
end
local function feetY() return hrp.Position.Y-3 end
local function deepDropAhead(dist)
    local hit = castSolid(hrp.Position+Vector3.new(0,0.5,0)+dir*dist, Vector3.new(0,-40,0))
    if not hit then return true end
    return (feetY()-hit.Position.Y) > 14
end
local function openingDown(dist)
    local near = castSolid(hrp.Position+Vector3.new(0,0.5,0)+dir*dist, Vector3.new(0,-16,0))
    if near then return nil end
    local deep = castSolid(hrp.Position+Vector3.new(0,1,0)+dir*dist, Vector3.new(0,-40,0))
    if deep and deep.Position.Y < feetY()-5 then return deep end
    return nil
end
local function ceilingClear()
    return castSolid(hrp.Position+Vector3.new(0,2,0), Vector3.new(0,6,0)) == nil
end
local function distToSegment(p, a, b)
    local ab = b-a
    local t = math.clamp((p-a):Dot(ab)/math.max(ab.MagnitudeSquared,0.001), 0, 1)
    return (p-(a+ab*t)).Magnitude
end
local function rageOf(mDist)
    if mDist==math.huge then return 0 end
    return math.clamp((42-mDist)/42,0,1)
end

-- === LASERS ===
local beams={}
local function getBeam(name)
    local b=beams[name]
    if not b or not b.Parent then
        b=Instance.new("Beam")
        b.Name=name
        b.Width0,b.Width1=0.045,0.045
        b.FaceCamera=true
        b.Texture="rbxassetid://4034441"
        b.TextureSpeed=0
        local a0=Instance.new("Attachment",rig)
        local a1=Instance.new("Attachment",rig)
        b.Attachment0,b.Attachment1=a0,a1
        b.Parent=rig
        beams[name]=b
    end
    return b
end
local function setBeam(name,a,bpos,color)
    local b=getBeam(name)
    b.Enabled=showRays
    b.Color=ColorSequence.new(color)
    if b.Attachment0 then b.Attachment0.Position=a-rig.Position end
    if b.Attachment1 then b.Attachment1.Position=bpos-rig.Position end
end
local function hideBeams()
    for _,b in pairs(beams) do pcall(function() b.Enabled=false end) end
end

-- === STEERING (noGuard = final approach / kick) ===
local FAN=16
local function steer(goalDir, urgency, noGuard)
    goalDir=safeUnit(goalDir)
    local origin=rig.Position
    local best,bestScore=goalDir,-1
    local centerFree=1
    for i=0,FAN-1 do
        local ang=-180+i*(360/FAN)
        local d=rotY(goalDir,ang)
        local hit=castSolid(origin,d*11)
        local free=hit and math.clamp(hit.Distance/11,0,1) or 1
        local align=(d:Dot(goalDir)+1)/2
        local smooth=(d:Dot(dir)+1)/2
        local score=free*0.62+align*0.23+smooth*0.15
        if ang==0 then centerFree=free end
        if score>bestScore then bestScore=score best=d end
        if showRays then
            setBeam("Fan"..i, origin, hit and hit.Position or origin+d*11, hit and Color3.new(1,0,0) or Color3.new(0,1,0))
        end
    end
    local up=Vector3.new(0,1,0)
    local probes={
        {n="Up", d=up*7},
        {n="UpF30", d=(dir*math.cos(math.rad(30))+up*math.sin(math.rad(30)))*8},
        {n="UpF60", d=(dir*math.cos(math.rad(60))+up*math.sin(math.rad(60)))*8},
        {n="Down", d=-up*14},
        {n="DownF30", d=(dir*math.cos(math.rad(30))-up*math.sin(math.rad(30)))*10},
        {n="DownF60", d=(dir*math.cos(math.rad(60))-up*math.sin(math.rad(60)))*10},
    }
    for _,pr in pairs(probes) do
        local hit=castSolid(origin,pr.d)
        if showRays then
            setBeam(pr.n, origin, hit and hit.Position or origin+pr.d, hit and Color3.new(1,0.6,0) or Color3.new(0,0.4,1))
        end
    end
    local chosen
    if centerFree>0.75 then chosen=goalDir else chosen=best end
    -- edge guard ONLY for real deadly drops, never near pickup approach
    if not noGuard and not allowDrop and deepDropAhead(4) then
        local l=castSolid(origin,rotY(dir,90)*8)
        local r=castSolid(origin,rotY(dir,-90)*8)
        local lf=l and l.Distance or 99
        local rf=r and r.Distance or 99
        chosen=rotY(dir, lf>rf and 70 or -70)
    end
    if not noGuard then
        local lc=castSolid(origin,rotY(dir,90)*5)
        local rc=castSolid(origin,rotY(dir,-90)*5)
        if lc and lc.Distance<2.5 then chosen=safeUnit(chosen+rotY(dir,-90)*0.7,chosen) end
        if rc and rc.Distance<2.5 then chosen=safeUnit(chosen+rotY(dir,90)*0.7,chosen) end
    else
        -- final approach: hop over low blockers instead of refusing
        local front=castSolid(origin, dir*3)
        if front and (front.Position.Y-feetY())<3 then tryJump() end
    end
    dir=safeUnit(dir:Lerp(chosen,0.16+urgency*0.24),chosen)
    return centerFree
end

-- === CLIMB / STEP ===
local function handleVertical()
    local origin=hrp.Position
    local front=castSolid(origin+Vector3.new(0,-1.5,0), dir*4.5)
    if front and isClimbable(front.Instance) then
        pcall(function() hum:ChangeState(Enum.HumanoidStateType.Climbing) end)
        hrp.AssemblyLinearVelocity=Vector3.new(dir.X*speed*0.7, speed*0.9, dir.Z*speed*0.7)
        hrp.CFrame=hrp.CFrame:Lerp(CFrame.lookAt(hrp.Position,hrp.Position+dir),0.2)
        if showRays then setBeam("Climb", origin, front.Position, Color3.new(0,1,1)) end
        return true
    end
    local knee=castSolid(origin+Vector3.new(0,-2,0), dir*4)
    local head=castSolid(origin+Vector3.new(0,1.8,0), dir*4)
    if knee and not head then
        local stepH=knee.Position.Y-feetY()
        if stepH<=2.6 then tryJump() end
    end
    local af=castSolid(hrp.Position+Vector3.new(0,0.5,0)+dir*3, Vector3.new(0,-16,0))
    if af and af.Position.Y>feetY()+1.1 and af.Position.Y<feetY()+2.7 then tryJump() end
    return false
end

-- === ESCAPE MACHINE ===
local function updateEscape(mRoot, mDist, centerFree)
    local now=tick()
    local stuck=false
    if now-stuckT>0.5 then
        if (hrp.Position-lastPos).Magnitude<1.1 then stuck=true end
        lastPos=hrp.Position
        stuckT=now
    end
    local frontHit=castSolid(hrp.Position+Vector3.new(0,0.5,0), dir*3.5)
    local threatened=mRoot and mDist<25
    if escPhase==0 then
        if threatened and (stuck or (frontHit and centerFree<0.3)) then
            escPhase=1
            escUntil=now+0.32
            wallNormal=frontHit and frontHit.Normal or -dir
            local tangent=safeUnit(Vector3.new(-wallNormal.Z,0,wallNormal.X))
            local away=safeUnit(hrp.Position-mRoot.Position)
            if tangent:Dot(away)<0 then tangent=-tangent end
            escDir=tangent
            tryJump()
        end
        return false
    end
    if now>escUntil then
        if escPhase==1 then
            escPhase=2
            escUntil=now+0.45
            local away=safeUnit(hrp.Position-mRoot.Position)
            escDir=safeUnit(-wallNormal*0.8+away*0.6)
            tryJump()
        elseif escPhase==2 then
            escPhase=3
            escUntil=now+0.55
            local hole=openingDown(4)
            if hole and ceilingClear() then
                allowDrop=true
                escDir=safeUnit(hole.Position-hrp.Position)
            else
                allowDrop=false
                escDir=rotY(dir,180)
            end
            tryJump()
        else
            escPhase=0
            allowDrop=false
        end
    end
    if escPhase==3 and openingDown(3) then allowDrop=true else allowDrop=allowDrop and escPhase==3 end
    return escPhase>0
end

-- === GRAB GOAL (flank clears the moment threat leaves) ===
local function grabGoal(mRoot, mDist)
    local gunPos=gunDrop.Position
    local toGun=safeUnit(gunPos-hrp.Position)
    local gDist=(gunPos-hrp.Position).Magnitude
    if gDist<14 then flankLock=nil return gunPos, true end
    local onLine=mRoot and distToSegment(mRoot.Position, hrp.Position, gunPos)<9
    local mNearGun=mRoot and ((gunPos-mRoot.Position).Magnitude<16)
    if onLine or mNearGun or mDist<20 then
        local now=tick()
        if flankLock and (horiz(flankLock-hrp.Position)).Magnitude>3 and now-flankT<2.5 then
            return flankLock, false
        end
        local mid=(horiz(hrp.Position)+horiz(gunPos))/2
        local perp=safeUnit(Vector3.new(-toGun.Z,0,toGun.X))*grabSide
        if mRoot then
            local away=safeUnit(mid-mRoot.Position)
            if perp:Dot(away)<0 then perp=-perp grabSide=-grabSide end
        end
        flankLock=mid+perp*13
        flankT=now
        return flankLock, false
    end
    flankLock=nil
    return gunPos, true
end

-- === ESCORT (stay near sheriff, never in his aim lane) ===
local function escortGoal(sRoot)
    local sLook=safeUnit(sRoot.CFrame.LookVector)
    local perp=safeUnit(Vector3.new(-sLook.Z,0,sLook.X))
    if tick()-escortT>3 then escortSign=-escortSign escortT=tick() end
    local desired=sRoot.Position + (-sLook*7) + perp*(escortSign*escortRadius)
    local toDesired=desired-hrp.Position
    if horiz(toDesired).Magnitude<3 then
        return perp*escortSign, desired
    end
    -- never stand in front of his gun lane
    local fromSheriff=safeUnit(hrp.Position-sRoot.Position)
    if fromSheriff:Dot(sLook)>0.35 then
        return safeUnit((-sLook*1.2)+perp*escortSign), desired
    end
    return safeUnit(toDesired), desired
end

-- === CAMERA / COMBAT ===
local function updateCamera(tp,aim)
    if not cameraAuto then return end
    local cam=workspace.CurrentCamera
    if not cam then return end
    if aim and tp then
        local p=PredictPos(tp)
        cam.CFrame=cam.CFrame:Lerp(CFrame.lookAt(cam.CFrame.Position,p),0.35)
    else
        cam.CFrame=cam.CFrame:Lerp(CFrame.lookAt(cam.CFrame.Position,cam.CFrame.Position+dir),0.12)
    end
end
local function tryShoot(tc,tp)
    if tick()-shootCd<0.18 then return end
    local cam=workspace.CurrentCamera
    if not cam then return end
    local aim=PredictPos(tp)
    local my=hrp.Position+Vector3.new(0,1.5,0)
    if (aim-my).Magnitude>90 then return end
    if not hasLOS(my,aim) then return end
    local sp,on=cam:WorldToViewportPoint(aim)
    if not on then return end
    shootCd=tick()
    ClickAt(sp.X,sp.Y)
end
local function tryMelee(tc,tp)
    if tick()-attackCd<0.3 then return end
    if (tp.Position-hrp.Position).Magnitude>7 then return end
    local my=hrp.Position+Vector3.new(0,1.5,0)
    if not hasLOS(my,tp.Position) then return end
    attackCd=tick()
    local cam=workspace.CurrentCamera
    if cam then
        local sp,on=cam:WorldToViewportPoint(tp.Position)
        if on then ClickAt(sp.X,sp.Y) return end
    end
    ClickAt(cam and cam.ViewportSize.X/2 or 0, cam and cam.ViewportSize.Y/2 or 0)
end

-- === GUI ===
local gui=Instance.new("ScreenGui")
gui.Name="Bot_Escort_v7"
gui.ResetOnSpawn=false
gui.DisplayOrder=999998
pcall(function()
    local pg=player:FindFirstChildOfClass("PlayerGui")
    if pg then local o=pg:FindFirstChild("Bot_Escort_v7") if o then o:Destroy() end end
end)
local parented=pcall(function() gui.Parent=game:GetService("CoreGui") end)
if not parented or not gui.Parent then gui.Parent=player:WaitForChild("PlayerGui") end
local main=Instance.new("Frame",gui)
main.Size=UDim2.new(0,215,0,290)
main.Position=UDim2.new(1,-235,0.35,0)
main.BackgroundColor3=Color3.fromRGB(15,15,15)
main.BackgroundTransparency=BGT(0.05)
main.BorderSizePixel=0
main.Active=true
Instance.new("UICorner",main).CornerRadius=UDim.new(0,10)
RegB(main,0.05)
local uiScale=Instance.new("UIScale",main)
local function ApplyScale()
    uiScale.Scale=math.clamp(tonumber(GetSetting("UIScale",100)) or 100,80,130)/100
end
local stroke=Instance.new("UIStroke",main)
stroke.Color=GetAccent()
stroke.Thickness=2
RegA(stroke,"Color")
local lay=Instance.new("UIListLayout",main)
lay.Padding=UDim.new(0,5)
lay.HorizontalAlignment=Enum.HorizontalAlignment.Center
lay.SortOrder=Enum.SortOrder.LayoutOrder
local pad=Instance.new("UIPadding",main)
pad.PaddingTop=UDim.new(0,8)
local title=Instance.new("TextLabel",main)
title.LayoutOrder=1
title.Size=UDim2.new(0.9,0,0,18)
title.BackgroundTransparency=1
title.Text="BOT v7 ESCORT"
title.TextColor3=GetAccent()
title.Font=Enum.Font.GothamBlack
title.TextSize=13
RegA(title,"TextColor3")
local status=Instance.new("TextLabel",main)
status.LayoutOrder=2
status.Size=UDim2.new(0.9,0,0,16)
status.BackgroundTransparency=1
status.Text="MODE: IDLE"
status.TextColor3=Color3.fromRGB(200,200,200)
status.Font=Enum.Font.GothamBold
status.TextSize=10
local function makeBtn(t,o)
    local b=Instance.new("TextButton",main)
    b.LayoutOrder=o
    b.Size=UDim2.new(0.9,0,0,28)
    b.BackgroundColor3=Color3.fromRGB(40,40,40)
    b.BackgroundTransparency=BGT(0)
    b.Text=t
    b.TextColor3=Color3.new(1,1,1)
    b.Font=Enum.Font.GothamBold
    b.TextSize=11
    Instance.new("UICorner",b).CornerRadius=UDim.new(0,6)
    RegB(b,0)
    return b
end
local botBtn=makeBtn("БОТ: OFF",3)
local camBtn=makeBtn("КАМЕРА: ON",4)
local rayBtn=makeBtn("ЛАЗЕРЫ: OFF",5)
local delBtn=makeBtn("УДАЛИТЬ",6)
delBtn.BackgroundColor3=Color3.fromRGB(150,40,40)
local function makeSlider(name,o,min,max,default,cb)
    local box=Instance.new("Frame",main)
    box.LayoutOrder=o
    box.Size=UDim2.new(0.9,0,0,32)
    box.BackgroundTransparency=1
    local lbl=Instance.new("TextLabel",box)
    lbl.Size=UDim2.new(1,0,0,13)
    lbl.BackgroundTransparency=1
    lbl.Text=name..": "..default
    lbl.TextColor3=Color3.new(1,1,1)
    lbl.Font=Enum.Font.GothamBold
    lbl.TextSize=10
    lbl.TextXAlignment=Enum.TextXAlignment.Left
    local bg=Instance.new("TextButton",box)
    bg.Size=UDim2.new(1,0,0,8)
    bg.Position=UDim2.new(0,0,0,18)
    bg.BackgroundColor3=Color3.fromRGB(45,45,45)
    bg.Text=""
    bg.AutoButtonColor=false
    Instance.new("UICorner",bg).CornerRadius=UDim.new(1,0)
    local fill=Instance.new("Frame",bg)
    fill.BackgroundColor3=GetAccent()
    fill.Size=UDim2.new((default-min)/(max-min),0,1,0)
    Instance.new("UICorner",fill).CornerRadius=UDim.new(1,0)
    RegA(fill,"BackgroundColor3")
    local drag=false
    local function set(x)
        local r=math.clamp((x-bg.AbsolutePosition.X)/math.max(bg.AbsoluteSize.X,1),0,1)
        local v=math.floor(min+r*(max-min)+0.5)
        fill.Size=UDim2.new(r,0,1,0)
        lbl.Text=name..": "..v
        cb(v)
    end
    bg.InputBegan:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then drag=true set(i.Position.X) end
    end)
    UIS.InputChanged:Connect(function(i)
        if drag and (i.UserInputType==Enum.UserInputType.MouseMovement or i.UserInputType==Enum.UserInputType.Touch) then set(i.Position.X) end
    end)
    UIS.InputEnded:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then drag=false end
    end)
end
makeSlider("БАЗА СКОРОСТИ",7,16,100,speed,function(v) speed=v end)
makeSlider("ДИСТАНЦИЯ ШЕРИФА",8,16,40,combatRing,function(v) combatRing=v end)
makeSlider("РАДИУС ЭСКОРТА",9,6,20,escortRadius,function(v) escortRadius=v end)

-- === MAIN LOOP ===
RunService.Heartbeat:Connect(function()
    if not Alive() or not botEnabled then return end
    if not char or not hum or not hrp or hum.Health<=0 then return end
    rig.CFrame=CFrame.new(hrp.Position+Vector3.new(0,1.2,0))
    pcall(function()
        local role=LocalRole()
        if role=="Murderer" then EquipRole("Murderer")
        elseif role=="Sheriff" then EquipRole("Sheriff") end
        local murderer=GetMurderer()
        local mRoot=murderer and murderer:FindFirstChild("HumanoidRootPart")
        local mDist=mRoot and (mRoot.Position-hrp.Position).Magnitude or math.huge
        local sheriff=GetSheriff()
        local sRoot=sheriff and sheriff:FindFirstChild("HumanoidRootPart")
        local threatNearSheriff = mRoot and sRoot and ((mRoot.Position-sRoot.Position).Magnitude<26)
        local threatNearUs = mRoot and mDist<22
        local rage=rageOf(mDist)
        local goalDir=dir
        local urgency=rage*0.6
        local speedNow=speed
        local noGuard=false
        if role~="Murderer" and mRoot then
            speedNow=speed+math.clamp((45-mDist)*1.6,0,60)
        end
        local zigInt=0.5-0.38*rage
        local zigAmp=20+55*rage
        local hopInt=1.5-1.15*rage

        local gunUsable = gunDrop and gunDrop.Parent and role~="Murderer" and not HasEquipped("Sheriff")
        local gDist = gunUsable and (gunDrop.Position-hrp.Position).Magnitude or math.huge
        local mGun = (gunUsable and mRoot) and (mRoot.Position-gunDrop.Position).Magnitude or math.huge
        local grabSafe = gunUsable and ((not mRoot) or mGun>14 or gDist<mGun-4)

        if role=="Murderer" then
            mode="MURDER"
            local t=GetSheriff() or NearestEnemy()
            local tr=t and t:FindFirstChild("HumanoidRootPart")
            if tr then
                goalDir=safeUnit(tr.Position-hrp.Position)
                updateCamera(tr,true)
                tryMelee(t,tr)
            else
                if tick()-wanderT>wanderInt then
                    wanderDir=rotY(Vector3.new(0,0,1),math.random(0,359))
                    wanderT=tick() wanderInt=2.2+math.random()*1.6
                end
                goalDir=wanderDir
                updateCamera(nil,false)
            end
        elseif role=="Sheriff" and HasEquipped("Sheriff") and mRoot then
            mode="HUNT"
            local toM=safeUnit(mRoot.Position-hrp.Position)
            local tangent=safeUnit(Vector3.new(-toM.Z,0,toM.X)*orbitSign)
            if tick()-orbitT>2.2 then orbitSign=-orbitSign orbitT=tick() end
            local minR=math.max(14,combatRing-6)
            if mDist<minR then
                goalDir=-toM
                urgency=0.7
                speedNow=speed+math.clamp((minR-mDist)*2.2,0,50)
            elseif mDist>combatRing+10 then
                goalDir=toM
            else
                goalDir=tangent
                local my=hrp.Position+Vector3.new(0,1.5,0)
                if not hasLOS(my,mRoot.Position) then
                    goalDir=safeUnit(tangent+toM*0.35)
                end
            end
            if mDist<combatRing+6 then
                if tick()-zigT>zigInt then zigSign=-zigSign zigT=tick() end
                goalDir=rotY(goalDir,zigSign*(14+30*rage))
            end
            if tick()-hopT>hopInt+0.4 then tryJump() hopT=tick() end
            updateCamera(mRoot,true)
            tryShoot(murderer,mRoot)
        elseif grabSafe then
            mode="GRAB"
            local gp, direct = grabGoal(mRoot,mDist)
            goalDir=safeUnit(gp-hrp.Position)
            noGuard = direct and gDist<14
            if gDist<4 then
                goalDir=rotY(safeUnit(gunDrop.Position-hrp.Position), math.sin(tick()*6)*70)
                if tick()-hopT>0.3 then tryJump() hopT=tick() end
            end
            if mRoot and mDist<18 then
                urgency=0.4+rage*0.3
                if tick()-zigT>zigInt then zigSign=-zigSign zigT=tick() grabSide=-grabSide flankLock=nil end
                goalDir=rotY(goalDir,zigSign*zigAmp*0.6)
            end
            if tick()-hopT>hopInt then tryJump() hopT=tick() end
            updateCamera(nil,false)
        elseif threatNearUs or threatNearSheriff then
            mode="EVADE"
            local awayFrom = mRoot
            if threatNearSheriff and sRoot and not threatNearUs then
                awayFrom = sRoot
            end
            goalDir=safeUnit(hrp.Position-awayFrom.Position)
            urgency=rage
            if tick()-zigT>zigInt then zigSign=-zigSign zigT=tick() end
            goalDir=rotY(goalDir,zigSign*zigAmp)
            if tick()-hopT>hopInt then tryJump() hopT=tick() end
            allowDrop = mDist<14
            flankLock=nil
            updateCamera(nil,false)
        elseif role=="Innocent" and sRoot then
            mode="ESCORT"
            local g, desired = escortGoal(sRoot)
            goalDir=g
            if tick()-hopT>1.2 then tryJump() hopT=tick() end
            if showRays then
                setBeam("Escort", rig.Position, desired+Vector3.new(0,1,0), Color3.new(0,1,0.6))
            end
            updateCamera(nil,false)
        else
            if GetSetting("AutoFarmCoins",false) then
                local c=NearestCoin(hrp.Position)
                if c then mode="FARM" goalDir=safeUnit(c.Position-hrp.Position)
                else mode="ROAM" end
            else mode="ROAM" end
            if mode=="ROAM" then
                if tick()-wanderT>wanderInt then
                    wanderDir=rotY(Vector3.new(0,0,1),math.random(0,359))
                    wanderT=tick() wanderInt=2.2+math.random()*1.6
                end
                goalDir=wanderDir
            end
            if role=="Innocent" then
                goalDir=rotY(goalDir, math.sin(tick()*2.2)*18)
                if tick()-hopT>1.4 then tryJump() hopT=tick() end
            end
            updateCamera(nil,false)
        end
        if mode~="EVADE" then allowDrop=false end

        local now=tick()
        local kicking = now<kickUntil
        local centerFree = steer(goalDir, urgency, noGuard or kicking)
        local escaping = updateEscape(mRoot, mDist, centerFree)
        if escaping then
            goalDir=escDir
            centerFree = steer(goalDir, 0.6, false)
            mode="ESCAPE!"
        end

        -- NEVER-IDLE watchdog
        if now-progT>1.0 then
            local moved=(horiz(hrp.Position-progPos)).Magnitude
            if moved<2.0 then
                kickUntil=now+0.5
                kickDir=rotY(dir,(math.random()<0.5 and 1 or -1)*(60+math.random()*80))
                tryJump()
                flankLock=nil
            end
            progPos=hrp.Position
            progT=now
        end
        if now<kickUntil then dir=safeUnit(kickDir,dir) end

        if not handleVertical() then
            hrp.AssemblyLinearVelocity=Vector3.new(dir.X*speedNow, hrp.AssemblyLinearVelocity.Y, dir.Z*speedNow)
            hrp.CFrame=hrp.CFrame:Lerp(CFrame.lookAt(hrp.Position,hrp.Position+dir),0.2)
        end

        if showRays and escPhase>0 then
            setBeam("Esc", rig.Position, rig.Position+escDir*8, Color3.new(1,0,1))
        end
        status.Text="MODE: "..mode.."  |  "..role..(mRoot and ("  M:"..math.floor(mDist)) or "")
        status.TextColor3=(mode=="ESCAPE!" and Color3.fromRGB(255,0,255))
            or (mode=="EVADE" and Color3.fromRGB(255,90,90))
            or (mode=="MURDER" and Color3.fromRGB(255,60,60))
            or (mode=="HUNT" and GetAccent())
            or (mode=="GRAB" and Color3.fromRGB(255,200,60))
            or (mode=="ESCORT" and Color3.fromRGB(0,255,160))
            or Color3.fromRGB(200,200,200)
        if not showRays then hideBeams() end
    end)
end)

-- === BUTTONS / DRAG / F3 / SYNC ===
botBtn.MouseButton1Click:Connect(function()
    botEnabled=not botEnabled
    botBtn.Text=botEnabled and "БОТ: ON" or "БОТ: OFF"
    botBtn.BackgroundColor3=botEnabled and GetAccent() or Color3.fromRGB(40,40,40)
    botBtn.TextColor3=botEnabled and Color3.new(0,0,0) or Color3.new(1,1,1)
    if not botEnabled then hideBeams() end
end)
camBtn.MouseButton1Click:Connect(function()
    cameraAuto=not cameraAuto
    camBtn.Text=cameraAuto and "КАМЕРА: ON" or "КАМЕРА: OFF"
end)
rayBtn.MouseButton1Click:Connect(function()
    showRays=not showRays
    rayBtn.Text=showRays and "ЛАЗЕРЫ: ON" or "ЛАЗЕРЫ: OFF"
    if not showRays then hideBeams() end
end)
delBtn.MouseButton1Click:Connect(function()
    botEnabled=false
    SESSION.dead=true
    _G.BotInjected=false
    hideBeams()
    pcall(function() rig:Destroy() end)
    gui:Destroy()
end)
local dragging,dragStart,startPos=false,nil,nil
main.InputBegan:Connect(function(i)
    if i.UserInputType==Enum.UserInputType.MouseButton1 then dragging=true dragStart=i.Position startPos=main.Position end
end)
UIS.InputChanged:Connect(function(i)
    if dragging and dragStart and startPos and i.UserInputType==Enum.UserInputType.MouseMovement then
        local d=i.Position-dragStart
        main.Position=UDim2.new(startPos.X.Scale,startPos.X.Offset+d.X,startPos.Y.Scale,startPos.Y.Offset+d.Y)
    end
end)
UIS.InputEnded:Connect(function(i)
    if i.UserInputType==Enum.UserInputType.MouseButton1 then dragging=false end
end)
UIS.InputBegan:Connect(function(i,gp)
    if gp then return end
    if i.KeyCode==Enum.KeyCode.F3 then main.Visible=not main.Visible end
end)
task.spawn(function()
    while Alive() and gui.Parent do
        task.wait(0.4)
        ApplyTheme() ApplyOpacity() ApplyScale() RefreshCaches()
    end
end)
ApplyTheme() ApplyOpacity() ApplyScale() RefreshCaches()
pcall(function()
    if GetSetting("Notifications",true)~=false then
        game.StarterGui:SetCore("SendNotification",{
            Title="🛡 BOT v7 ESCORT",
            Text=Hub() and "Synced! Grab fixed, pickups not walls, sheriff escort." or "Standalone mode.",
            Duration=3,
            Icon="rbxassetid://6023426923"
        })
    end
end)
