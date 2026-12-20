SCRIPT_VERSION = "6.4"
local Players=game:GetService("Players")
local RS=game:GetService("RunService")
local UIS=game:GetService("UserInputService")
local Tween=game:GetService("TweenService")
local Lighting=game:GetService("Lighting")
local CoreGui=game:GetService("CoreGui")
local Http=game:GetService("HttpService")
local TCS=game:GetService("TextChatService")
local RepS=game:GetService("ReplicatedStorage")
local LogS=game:GetService("LogService")
local okV,VRS=pcall(function() return game:GetService("VirtualInputManager") end)
if not okV then VRS=nil end
local player=Players.LocalPlayer
local camera=workspace.CurrentCamera
local mouse=player:GetMouse()

-- ==== МЕНЯЕШЬ ТОЛЬКО ЭТО ====
NM_RELAY_URL="https://mm2normalniyhub.pythonanywhere.com/"
NM_RELAY_ROOM="normalniy-global"
-- ===========================

SNOW_TEX="rbxassetid://12742996459"
SNOW_TEX2="rbxassetid://104962231667573"
TREE_TEX="rbxassetid://11756692076"

if not getgenv then pcall(function() getgenv=function() return _G end end) end
pcall(function()
  if getgenv().FPDH==nil then getgenv().FPDH=workspace.FallenPartsDestroyHeight end
  if getgenv().OldPos==nil then getgenv().OldPos=nil end
end)
local SESSION={dead=false}
pcall(function()
  local o=getgenv().NORMALNIY_SESSION
  if type(o)=="table" then o.dead=true end
  getgenv().NORMALNIY_SESSION=SESSION
end)
function Alive() return not SESSION.dead end
FlingActive=false flingBusy=false currentFlingTarget=nil

-- [LOG]
LOG={buf={},max=400,seq=0,listeners={}}
function Log(lvl,cat,msg)
  LOG.seq=LOG.seq+1
  local e={id=LOG.seq,t=os.date("%H:%M:%S"),lvl=lvl,cat=cat,msg=tostring(msg)}
  table.insert(LOG.buf,e)
  if #LOG.buf>LOG.max then table.remove(LOG.buf,1) end
  local s="["..e.t.."]["..lvl.."]["..cat.."] "..e.msg
  if lvl=="ERR" then warn(s) else print(s) end
  for _,f in ipairs(LOG.listeners) do pcall(f,e) end
end
function Safe(cat,fn,...)
  local ok,err=pcall(fn,...)
  if not ok then Log("ERR",cat,err) end
  return ok,err
end
Log("OK","BOOT","NORMALNIY HUB v"..SCRIPT_VERSION)
pcall(function()
  LogS.MessageOut:Connect(function(m,t)
    local n=tostring(t)
    Log(n:find("Error") and "ERR" or (n:find("Warning") and "WARN" or "INFO"),"GAME",m)
  end)
end)

-- [SAVE]
toggleReg={} bindReg={} bindMap={} sliderReg={} dropReg={} accentReg={} bgReg={} locFns={} dbgLabels={}
SAVE_FILE="normalniy_mm2_v6_4.json"
SAVE_TOGGLE="normalniy_mm2_save_enabled.txt"
OLD_SAVES={"normalniy_mm2_v5_6_settings.json","normalniy_mm2_v5_5_final_settings.json",
  "normalniy_mm2_v5_4_2_settings.json","normalniy_mm2_v5_5_settings.json","xeno_v5_settings.json"}

function LoadSaveEnabled()
  local ok,r=pcall(function()
    if readfile and isfile and isfile(SAVE_TOGGLE) then
      return (readfile(SAVE_TOGGLE):gsub("%s+",""))=="true"
    end
  end)
  if ok and type(r)=="boolean" then return r end
  return true
end
initSave=LoadSaveEnabled()

defaults={
  Language="English",MenuKey="F4",SeasonMode="Normal",NewYearDecor=true,DebugMode=false,
  UseRelay=true,SharedBuilder=true,BroadcastPresence=true,
  ESP_Murderer=false,ESP_Sheriff=false,ESP_Innocent=false,ESP_Gun=false,
  Tracers=false,Chams=false,Fullbright=false,AlwaysDay=false,AlwaysNight=false,
  FOV=70,RealisticShaders=false,ShaderIntensity=1,ShaderPreset="Sunrise",
  SaveSettings=initSave,
  Fling=false,FlingSheriff=false,FlingMurderer=false,FlingMurdererIfDied=false,
  FlingDirection="Down",FlingSpeed=500,
  GunAimbot=false,AimbotSmooth=10,AimbotFOV=360,AutoShoot=false,AutoGrabGun=false,
  MurdererAura=false,KillAuraRange=20,HitboxExpander=false,
  SpeedHack=false,SpeedValue=25,InfJump=false,Noclip=false,NoclipFull=false,NoclipKey="V",
  Fly=false,FlySpeed=50,Spin=false,SpinSpeed=30,AntiFling=false,CtrlClickTP=false,
  AutoFarmCoins=false,AutoFarmSpeed=120,CoinDwell=0.05,CoinTimeout=1.2,
  RemoveDoors=false,WaterWalk=false,SheriffAutoKill=false,
  Tornado=false,TornadoIntensity=1,TornadoRadius=15,
  ChatSpam=false,SpamText="NORMALNIY MM2 V6.4",FakeLag=false,FakeLagIntensity=0.3,AntiAFK=false,
  PartBuilder=false,PartClickSpawn=false,PartCollide=true,PartAnchored=true,
  PartType="Block",PartColor="Red",PartMaterial="Plastic",PartSize=4,PartTransparency=0,
  AccentColor="Green",UIScale=100,UIOpacity=95,MenuBlur=false,Notifications=true,
  WhitelistNames="",WhitelistShowESP=false,
  FakeKnife=false,FakeKnifeAuto=false,FakeKnifeAnim="",FakeKnifeName="Knife",
  FakeKnifeHold=true,FakeKnifeStraight=false,ArmPitch=-90,ArmYaw=0,ArmRoll=0,
  VoteOn=false,VoteDelay=0.35,VoteMapsCSV="",VoteModesCSV="",
  VoteMapPriority={},VoteModePriority={},VoteKnownMaps={},VoteKnownModes={},
  ThreatOn=false,ThreatTarget="",ThreatDist=3,ThreatRate=0.7,ThreatFollow=45,ThreatCam=true,
}
function Copy(v)
  if type(v)~="table" then return v end
  local t={} for k,x in pairs(v) do t[k]=Copy(x) end return t
end
function WipeSaves()
  pcall(function()
    if delfile and isfile then
      if isfile(SAVE_FILE) then delfile(SAVE_FILE) end
      for _,f in pairs(OLD_SAVES) do if isfile(f) then delfile(f) end end
    end
  end)
end
function LoadSettings()
  local ok,r=pcall(function()
    if readfile and isfile and isfile(SAVE_FILE) then
      local d=Http:JSONDecode(readfile(SAVE_FILE))
      if type(d)=="table" and d.version==SCRIPT_VERSION then return d end
      WipeSaves()
    end
  end)
  if ok and type(r)=="table" then return r end
  return {}
end
saved=LoadSettings()
_G.XenoV5={}
for k,v in pairs(defaults) do
  _G.XenoV5[k]=(saved[k]~=nil) and saved[k] or Copy(v)
end
_G.XenoV5.SaveSettings=initSave
_G.IsTeleporting=false

function SaveSettings(force)
  if not force and not _G.XenoV5.SaveSettings then return end
  Safe("SAVE",function()
    if not writefile then return end
    local d={}
    for k in pairs(defaults) do d[k]=_G.XenoV5[k] end
    d.version=SCRIPT_VERSION
    d.keybinds={}
    for _,e in pairs(bindReg) do
      if e.id and e.key then d.keybinds[e.id]={key=e.key.Name} end
    end
    writefile(SAVE_FILE,Http:JSONEncode(d))
  end)
end
saveDeb=false
function RequestSave()
  if saveDeb then return end
  saveDeb=true
  task.delay(0.5,function() saveDeb=false SaveSettings(false) end)
end

-- [LANG]
LANGS={"English","Русский","Беларуская","Español"}
langIdx=1
TR={
 t_vis={"Visuals","Визуал","Візуал","Visuales"},
 t_com={"Combat","Бой","Бой","Combate"},
 t_thr={"Threat","Угроза","Пагроза","Amenaza"},
 t_mov={"Movement","Движение","Рух","Movimiento"},
 t_wor={"World","Мир","Свет","Mundo"},
 t_mis={"Misc","Разное","Рознае","Varios"},
 t_shi={"Shield","Щит","Шчыт","Escudo"},
 t_sys={"System","Система","Сістэма","Sistema"},
 t_chat={"Chat","Чат","Чат","Chat"},
 t_bui={"Builder","Строитель","Будаўнік","Constructor"},
 t_vote={"Vote/Knife","Голос/Нож","Голас/Нож","Voto/Navaja"},
 t_log={"Logs","Логи","Логі","Logs"},
 t_inj={"Injects","Инжекты","Інжекты","Injects"},
 s_pl={"Players","Игроки","Гульцы","Jugadores"},
 s_it={"Items","Предметы","Прадметы","Objetos"},
 s_env={"Environment","Окружение","Асяроддзе","Entorno"},
 s_mur={"Murderer","Убийца","Забойца","Asesino"},
 s_she={"Sheriff","Шериф","Шэрыф","Sheriff"},
 s_gen={"General","Общее","Агульнае","General"},
 s_spd={"Speed & Flight","Скорость и полёт","Хуткасць і палёт","Velocidad"},
 s_mod={"Modifiers","Модификаторы","Мадыфікатары","Modificadores"},
 s_farm={"Farming","Фарм","Фарм","Farmeo"},
 s_map={"Map","Карта","Мапа","Mapa"},
 s_if={"Interface","Интерфейс","Інтэрфейс","Interfaz"},
 s_sys={"System","Система","Сістэма","Sistema"},
 s_net={"Network","Сеть","Сетка","Red"},
 s_usr={"Script users","Со скриптом","Са скрыптам","Con script"},
 s_troll={"Trolling","Троллинг","Тролінг","Troleo"},
 s_mode={"Mode","Режим","Рэжым","Modo"},
 s_set={"Settings","Настройки","Налады","Ajustes"},
 s_act={"Actions","Действия","Дзеянні","Acciones"},
 s_wl={"Whitelist","Whitelist","Whitelist","Whitelist"},
 s_srv={"Server players","Игроки сервера","Гульцы сервера","Jugadores"},
 s_thr={"Threat / Backstab","Угроза / Бэкстаб","Пагроза / Бэкстаб","Amenaza"},
 s_tgt={"Target","Цель","Цэль","Objetivo"},
 s_vote={"Vote Master","Голосование","Галасаванне","Votos"},
 s_fk={"Fake Knife","Фейк нож","Фэйк нож","Navaja falsa"},
 s_chat={"Script chat","Чат скрипта","Чат скрыпта","Chat"},
 s_log={"Console","Консоль","Кансоль","Consola"},
 s_inj={"External","Внешние","Знешнія","Externos"},
 menukey={"Menu key","Клавиша меню","Клавіша меню","Tecla menú"},
 reserved={"Key reserved for menu","Клавиша занята меню","Клавіша занятая","Tecla reservada"},
 lang={"Language","Язык","Мова","Idioma"},
 accent={"Accent","Акцент","Акцэнт","Acento"},
 scale={"UI Scale %","Масштаб %","Маштаб %","Escala %"},
 opac={"UI Opacity %","Прозрачность %","Празрыстасць %","Opacidad %"},
 blur={"Menu Blur","Размытие","Размыццё","Desenfoque"},
 notif={"Notifications","Уведомления","Апавяшчэнні","Notificaciones"},
 season={"Season (paths)","Сезон (пути)","Сезон (шляхі)","Temporada"},
 nydec={"New Year decor","НГ оформление","НГ афармленне","Decoración"},
 debug={"Debug mode","Отладка","Адладка","Depuración"},
 saves={"Save settings","Сохранять","Захоўваць","Guardar"},
 afk={"Anti-AFK","Анти-АФК","Анты-АФК","Anti-AFK"},
 wipe={"Wipe save","Стереть сейв","Сцерці сейв","Borrar"},
 relay={"Use relay","Использовать релей","Ужываць рэлей","Usar relay"},
 shared={"Shared building","Общая стройка","Агульная будоўля","Compartido"},
 broad={"Broadcast presence","Показывать себя","Паказваць сябе","Anunciar"},
 send={"Send","Отправить","Адправіць","Enviar"},
 chatph={"Message to script users...","Сообщение всем со скриптом...","Паведамленне...","Mensaje..."},
 maps={"MAPS","КАРТЫ","МАПЫ","MAPAS"},
 modes={"MODES","РЕЖИМЫ","РЭЖЫМЫ","MODOS"},
 search={"Search...","Поиск...","Пошук...","Buscar..."},
 refresh={"Refresh","Обновить","Абнавіць","Actualizar"},
 resetp={"Reset priorities","Сброс приоритетов","Скінуць","Reiniciar"},
 csvm={"Maps (comma)","Карты (запятая)","Мапы (коска)","Mapas (coma)"},
 csvr={"Modes (comma)","Режимы (запятая)","Рэжымы (коска)","Modos (coma)"},
 clear={"Clear","Очистить","Ачысціць","Limpiar"},
 copy={"Copy","Копировать","Капіяваць","Copiar"},
 nocl={"Noclip (smart)","Noclip (умный)","Noclip (разумны)","Noclip"},
 nfull={"Full noclip","Полный noclip","Поўны noclip","Noclip total"},
 nkey={"Noclip hold key","Клавиша noclip","Клавіша noclip","Tecla noclip"},
 protect={"PROTECT","ЗАЩИТИТЬ","АБАРАНІЦЬ","PROTEGER"},
 protected={"SHIELDED ✓","ЗАЩИЩЁН ✓","АБАРОНЕНЫ ✓","PROTEGIDO ✓"},
 select={"SELECT","ВЫБРАТЬ","ВЫБРАЦЬ","ELEGIR"},
 selected={"TARGET ✓","ЦЕЛЬ ✓","ЦЭЛЬ ✓","OBJETIVO ✓"},
 nouser={"none","нет","няма","nadie"},
 empty={"empty","пусто","пуста","vacío"},
}
function T(k) local r=TR[k] if not r then return k end return r[langIdx] or r[1] end
function Loc(f) table.insert(locFns,f) f() end
function ApplyLang()
  for i,n in ipairs(LANGS) do if _G.XenoV5.Language==n then langIdx=i end end
  for _,f in ipairs(locFns) do pcall(f) end
end

-- [THEME]
ACCENTS={Green=Color3.fromRGB(0,255,128),Blue=Color3.fromRGB(0,150,255),
 Red=Color3.fromRGB(255,70,70),Purple=Color3.fromRGB(170,80,255),
 Orange=Color3.fromRGB(255,150,0),Cyan=Color3.fromRGB(0,230,230),Pink=Color3.fromRGB(255,90,170)}
function Accent() return ACCENTS[_G.XenoV5.AccentColor or "Green"] or ACCENTS.Green end
function RegA(i,p) table.insert(accentReg,{i=i,p=p}) end
function RegB(i,b) table.insert(bgReg,{i=i,b=b}) end
pages={}
function TabColors()
  for _,p in pairs(pages) do
    if p.Page and p.Page.Parent then
      local on=p.Page.Visible
      p.Btn.TextColor3=on and Accent() or Color3.fromRGB(180,180,180)
      p.Btn.BackgroundColor3=on and Color3.fromRGB(25,25,25) or Color3.fromRGB(18,18,18)
    end
  end
end
function ToggleVis(flag,st)
  pcall(function()
    for _,d in pairs(toggleReg) do
      if d.flag==flag then
        local ti=TweenInfo.new(0.2,Enum.EasingStyle.Quad)
        Tween:Create(d.circle,ti,{Position=st and UDim2.new(1,-20,0.5,-9) or UDim2.new(0,2,0.5,-9)}):Play()
        Tween:Create(d.btn,ti,{BackgroundColor3=st and Accent() or Color3.fromRGB(50,50,50)}):Play()
      end
    end
  end)
end
function ApplyAccent()
  local c=Accent()
  for _,e in pairs(accentReg) do pcall(function() e.i[e.p]=c end) end
  for _,d in pairs(toggleReg) do ToggleVis(d.flag,_G.XenoV5[d.flag]) end
  TabColors()
end
function ApplyOpacity()
  local o=math.clamp(_G.XenoV5.UIOpacity or 95,10,100)/100
  for _,e in pairs(bgReg) do
    pcall(function() e.i.BackgroundTransparency=math.clamp(e.b+(1-o),0,1) end)
  end
end
uiScale=nil
function ApplyScale() if uiScale then uiScale.Scale=math.clamp(_G.XenoV5.UIScale or 100,80,130)/100 end end
mBlur=nil
function ApplyBlur(s)
  if s then
    if not mBlur then mBlur=Instance.new("BlurEffect") mBlur.Name="NormalniyMenuBlur" mBlur.Size=18 mBlur.Parent=Lighting end
  elseif mBlur then mBlur:Destroy() mBlur=nil end
end
function ApplyDbg() for _,f in ipairs(dbgLabels) do pcall(function() f.Visible=_G.XenoV5.DebugMode end) end end

-- [MOUSE]
function Center()
  if not camera then return Vector2.new(0,0) end
  return Vector2.new(camera.ViewportSize.X/2,camera.ViewportSize.Y/2)
end
function MoveMouse(x,y)
  pcall(function()
    if camera then local v=camera.ViewportSize x=math.clamp(x,0,v.X) y=math.clamp(y,0,v.Y) end
    x=math.floor(x+0.5) y=math.floor(y+0.5)
    if mousemoveabs then mousemoveabs(x,y) return end
    if setmouseposition then setmouseposition(x,y) return end
    if VRS and VRS.SendMouseMoveEvent then VRS:SendMouseMoveEvent(x,y,game) end
  end)
end
function Click(x,y)
  pcall(function()
    if x then MoveMouse(x,y) end
    if mouse1click then mouse1click() return end
    if mouse1press and mouse1release then
      mouse1press() task.delay(0.03,function() pcall(mouse1release) end) return
    end
    if VRS and VRS.SendMouseButtonEvent then
      local cx,cy=x or mouse.X,y or mouse.Y
      VRS:SendMouseButtonEvent(cx,cy,0,true,game,0)
      task.delay(0.03,function() pcall(function() VRS:SendMouseButtonEvent(cx,cy,0,false,game,0) end) end)
      return
    end
    local c=player.Character
    local t=c and c:FindFirstChildOfClass("Tool")
    if t then t:Activate() end
  end)
end
origAmb,origBri=Lighting.Ambient,Lighting.Brightness
function Notify(t,x,d)
  if _G.XenoV5.Notifications==false then return end
  pcall(function()
    game.StarterGui:SetCore("SendNotification",{Title="🔥 "..t,Text=x,Duration=d or 3,Icon="rbxassetid://6023426923"})
  end)
end

-- [SHADERS]
function C3(t) return Color3.fromRGB(t[1],t[2],t[3]) end
PRESETS={
 Sunrise={c=5.65,l=35,b=1.45,a={22,26,38},o={26,36,58},d=.65,s=.45,f=2500,fg={18,22,30},t={70,90,150},bo={255,110,40},st=2000,gl=.45,hz=3.5,cc=.22,sa=.14,br=-.02,ti={240,244,255},bl=.35,ry=.12},
 Day={c=14,l=45,b=2.2,a={120,128,140},o={150,165,185},d=1,s=1,f=6000,fg={175,195,215},t={140,180,230},bo={200,215,235},st=0,gl=.25,hz=1.4,cc=.1,sa=.1,br=.02,ti={255,255,255},bl=.2,ry=.08},
 Morning={c=7.4,l=30,b=1.7,a={90,86,80},o={130,120,105},d=.85,s=.7,f=3200,fg={205,190,170},t={255,190,140},bo={255,150,90},st=200,gl=.6,hz=4.5,cc=.16,sa=.18,br=.01,ti={255,246,235},bl=.45,ry=.22},
 Sunset={c=18.1,l=25,b=1.35,a={60,40,45},o={95,55,50},d=.7,s=.6,f=2600,fg={90,50,55},t={120,70,140},bo={255,120,50},st=900,gl=.75,hz=5,cc=.26,sa=.24,br=-.03,ti={255,235,225},bl=.55,ry=.28},
 Night={c=0,l=50,b=.4,a={14,16,26},o={18,22,38},d=.25,s=.35,f=1400,fg={8,10,18},t={30,40,80},bo={10,12,25},st=5000,gl=.15,hz=2.5,cc=.3,sa=-.05,br=-.05,ti={215,225,255},bl=.5,ry=.03},
 DeepNight={c=0,l=0,b=0,a={0,0,0},o={0,0,0},d=0,s=0,f=380,fg={0,0,0},t={0,0,0},bo={0,0,0},st=0,gl=0,hz=8,cc=.35,sa=-.4,br=-.12,ti={255,255,255},bl=0,ry=0},
 Storm={c=16.5,l=60,b=.85,a={55,58,62},o={70,74,80},d=.5,s=.55,f=900,fg={60,64,70},t={70,74,82},bo={45,48,54},st=0,gl=.05,hz=9,cc=.34,sa=-.25,br=-.05,ti={225,230,238},bl=.2,ry=.02},
 Neon={c=.5,l=20,b=1.1,a={40,10,60},o={20,40,80},d=.6,s=.9,f=1600,fg={25,5,45},t={255,40,180},bo={40,220,255},st=3000,gl=.9,hz=4,cc=.35,sa=.45,br=0,ti={245,235,255},bl=.95,ry=.2},
 Winter={c=9.5,l=65,b=1.5,a={110,120,135},o={145,160,180},d=.9,s=.85,f=1800,fg={200,212,228},t={190,215,245},bo={225,235,250},st=0,gl=.35,hz=6.5,cc=.14,sa=-.08,br=.03,ti={238,246,255},bl=.4,ry=.14},
}
PRESET_LIST={"Sunrise","Day","Morning","Sunset","Night","DeepNight","Storm","Neon","Winter"}
shFolder,shOrig=nil,nil
function SetLP(p,v) pcall(function() Lighting[p]=v end) end
function ApplyShaders()
  if shFolder then shFolder:Destroy() shFolder=nil end
  if not shOrig then
    shOrig={}
    for _,p in ipairs({"Technology","ClockTime","GeographicLatitude","Ambient","OutdoorAmbient",
      "Brightness","GlobalShadows","EnvironmentDiffuseScale","EnvironmentSpecularScale",
      "ShadowSoftness","FogStart","FogEnd","FogColor","ColorShift_Top","ColorShift_Bottom"}) do
      shOrig[p]=Lighting[p]
    end
  end
  shFolder=Instance.new("Folder") shFolder.Name="NormalniyRealisticShaders" shFolder.Parent=Lighting
  pcall(function() Lighting.Technology=Enum.Technology.Future end)
  local P=PRESETS[_G.XenoV5.ShaderPreset or "Sunrise"] or PRESETS.Sunrise
  local k=math.clamp(_G.XenoV5.ShaderIntensity or 1,0.1,2)
  local dark=P.b<=0.01
  SetLP("ClockTime",P.c) SetLP("GeographicLatitude",P.l)
  SetLP("GlobalShadows",not dark)
  SetLP("Brightness",dark and 0 or P.b*k)
  SetLP("Ambient",C3(P.a)) SetLP("OutdoorAmbient",C3(P.o))
  SetLP("EnvironmentDiffuseScale",P.d*k) SetLP("EnvironmentSpecularScale",P.s*k)
  SetLP("ShadowSoftness",0.4) SetLP("FogStart",0)
  SetLP("FogEnd",math.max(120,P.f/math.max(k,0.2))) SetLP("FogColor",C3(P.fg))
  SetLP("ColorShift_Top",C3(P.t)) SetLP("ColorShift_Bottom",C3(P.bo))
  local sky=Instance.new("Sky")
  pcall(function()
    sky.StarCount=math.floor(P.st*k) sky.CelestialBodiesShown=not dark
    sky.MoonAngularSize=12 sky.SunAngularSize=6
  end)
  sky.Parent=shFolder
  local at=Instance.new("Atmosphere")
  at.Density=math.clamp(0.45*k,0,1) at.Offset=0.12
  at.Color=C3(P.o) at.Decay=C3(P.fg) at.Glare=P.gl*k at.Haze=math.clamp(P.hz*k,0,10)
  at.Parent=shFolder
  local cc=Instance.new("ColorCorrectionEffect")
  cc.Contrast=P.cc*k cc.Saturation=P.sa*k cc.Brightness=P.br*k cc.TintColor=C3(P.ti)
  cc.Parent=shFolder
  local bl=Instance.new("BloomEffect")
  bl.Intensity=P.bl*k bl.Size=26 bl.Threshold=2.1 bl.Parent=shFolder
  local sr=Instance.new("SunRaysEffect")
  sr.Intensity=P.ry*k sr.Spread=0.85 sr.Parent=shFolder
end
function RemoveShaders()
  if shFolder then shFolder:Destroy() shFolder=nil end
  if shOrig then for p,v in pairs(shOrig) do SetLP(p,v) end shOrig=nil end
  if _G.XenoV5.Fullbright then Lighting.Ambient=Color3.new(1,1,1) Lighting.Brightness=2 end
end
if _G.XenoV5.RealisticShaders then Safe("SHADER",ApplyShaders) end

-- [GUI]
for _,n in pairs({"NormalniyMM2V6_4","NormalniyMM2V5_5","NormalniyMM2V5_4","XenoV5_Titan_Pro",
  "NormalniyThreat","NormalniyVoteMaster","NormalniyFallbackLog"}) do
  pcall(function() if CoreGui:FindFirstChild(n) then CoreGui[n]:Destroy() end end)
  pcall(function() if player.PlayerGui:FindFirstChild(n) then player.PlayerGui[n]:Destroy() end end)
end
screenGui=Instance.new("ScreenGui")
screenGui.Name="NormalniyMM2V6_4"
screenGui.ResetOnSpawn=false
screenGui.DisplayOrder=999998
screenGui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
if not pcall(function() screenGui.Parent=CoreGui end) or not screenGui.Parent then
  screenGui.Parent=player:WaitForChild("PlayerGui")
end
main=Instance.new("Frame",screenGui)
main.Size=UDim2.new(0,700,0,500)
main.Position=UDim2.new(0.5,-350,0.5,-250)
main.BackgroundColor3=Color3.fromRGB(8,8,8)
main.BackgroundTransparency=0.1
main.BorderSizePixel=0
main.ClipsDescendants=true
Instance.new("UICorner",main).CornerRadius=UDim.new(0,12)
RegB(main,0.1)
uiScale=Instance.new("UIScale",main)
stroke=Instance.new("UIStroke",main)
stroke.Color=Accent() stroke.Thickness=2 stroke.Transparency=0.15
RegA(stroke,"Color")
topBar=Instance.new("Frame",main)
topBar.Size=UDim2.new(1,0,0,38)
topBar.BackgroundColor3=Color3.fromRGB(15,15,15)
topBar.BackgroundTransparency=0.15
Instance.new("UICorner",topBar).CornerRadius=UDim.new(0,12)
RegB(topBar,0.15)
titleLbl=Instance.new("TextLabel",topBar)
titleLbl.Size=UDim2.new(1,-50,1,0)
titleLbl.Position=UDim2.new(0,15,0,0)
titleLbl.BackgroundTransparency=1
titleLbl.TextColor3=Accent()
titleLbl.Font=Enum.Font.GothamBlack
titleLbl.TextSize=15
titleLbl.TextXAlignment=Enum.TextXAlignment.Left
titleLbl.ZIndex=3
RegA(titleLbl,"TextColor3")
function IsNY() return _G.XenoV5.SeasonMode=="NewYear" end
function NYOn() return IsNY() and _G.XenoV5.NewYearDecor end
function Deco() return NYOn() and "❄ " or "" end
Loc(function()
  local mk=tostring(_G.XenoV5.MenuKey or "F4")
  titleLbl.Text=(NYOn() and "🎄 " or "").."NORMALNIY MM2 V"..SCRIPT_VERSION.."  ["..mk.."]"..(NYOn() and " ❄" or "")
end)
do
  local drag,di,ds,sp=false,nil,nil,nil
  topBar.InputBegan:Connect(function(i)
    if not Alive() then return end
    if i.UserInputType==Enum.UserInputType.MouseButton1 then
      drag=true ds=i.Position sp=main.Position
      i.Changed:Connect(function()
        if i.UserInputState==Enum.UserInputState.End then drag=false end
      end)
    end
  end)
  topBar.InputChanged:Connect(function(i)
    if i.UserInputType==Enum.UserInputType.MouseMovement then di=i end
  end)
  UIS.InputChanged:Connect(function(i)
    if not Alive() then return end
    if i==di and drag and ds and sp then
      local d=i.Position-ds
      main.Position=UDim2.new(sp.X.Scale,sp.X.Offset+d.X,sp.Y.Scale,sp.Y.Offset+d.Y)
    end
  end)
end
closeBtn=Instance.new("TextButton",topBar)
closeBtn.Size=UDim2.new(0,38,0,38)
closeBtn.Position=UDim2.new(1,-38,0,0)
closeBtn.BackgroundTransparency=1
closeBtn.Text=""
closeBtn.ZIndex=4
local ci=Instance.new("ImageLabel",closeBtn)
ci.Size=UDim2.new(0,20,0,20) ci.Position=UDim2.new(0.5,-10,0.5,-10)
ci.BackgroundTransparency=1 ci.Image="rbxassetid://5198838744"
ci.ImageColor3=Color3.fromRGB(255,80,80) ci.ZIndex=4
closeBtn.MouseButton1Click:Connect(function()
  if not Alive() then return end
  SaveSettings(false) screenGui:Destroy()
end)
sidebar=Instance.new("ScrollingFrame",main)
sidebar.Size=UDim2.new(0,160,1,-38)
sidebar.Position=UDim2.new(0,0,0,38)
sidebar.BackgroundColor3=Color3.fromRGB(12,12,12)
sidebar.BackgroundTransparency=0.2
sidebar.BorderSizePixel=0
sidebar.ScrollBarThickness=2
sidebar.CanvasSize=UDim2.new(0,0,0,0)
pcall(function() sidebar.AutomaticCanvasSize=Enum.AutomaticSize.Y end)
RegB(sidebar,0.2)
content=Instance.new("Frame",main)
content.Size=UDim2.new(1,-160,1,-38)
content.Position=UDim2.new(0,160,0,38)
content.BackgroundTransparency=1
local tl=Instance.new("UIListLayout",sidebar)
tl.SortOrder=Enum.SortOrder.LayoutOrder tl.Padding=UDim.new(0,2)
ordCount=setmetatable({},{__mode="k"})
function NextOrder(p)
  local n=(ordCount[p] or 0)+1 ordCount[p]=n return n
end

-- =========================================================
-- [HOTKEYS — FIXED]
-- =========================================================
activeBind=nil
menuBinding=false
menuKeyBtn=nil
keyDebounce={}
lastToggle=0

function MenuKey()
  local ok,k=pcall(function() return Enum.KeyCode[tostring(_G.XenoV5.MenuKey or "F4")] end)
  if ok and k and k~=Enum.KeyCode.Unknown then return k end
  return Enum.KeyCode.F4
end
function SafeKey(k)
  local n=k.Name
  if n:match("^F%d+$") then return true end
  for _,x in ipairs({"RightShift","LeftShift","RightControl","LeftControl","RightAlt","LeftAlt",
    "Insert","Home","End","PageUp","PageDown","Tab","BackQuote","Backslash"}) do
    if n==x then return true end
  end
  return false
end
function RebuildBindMap()
  bindMap={}
  for _,e in pairs(bindReg) do
    if e.key then bindMap[e.key]=e end
  end
end
function BindText(e)
  pcall(function() if e.btn then e.btn.Text=e.key and ("["..e.key.Name.."]") or "[ None ]" end end)
end
function StartBind(e)
  if activeBind then BindText(activeBind) end
  activeBind=e
  pcall(function() e.btn.Text="[ Press ]" e.btn.BackgroundColor3=Color3.fromRGB(0,200,100) end)
end
function CancelBind(e)
  activeBind=nil
  pcall(function() e.btn.BackgroundColor3=Color3.fromRGB(18,18,18) end)
  BindText(e)
end
function SetFlag(flag,val,save)
  if not Alive() then return end
  if _G.XenoV5[flag]==val then return end
  _G.XenoV5[flag]=val
  ToggleVis(flag,val)
  for _,d in pairs(toggleReg) do
    if d.flag==flag and d.cb then pcall(d.cb,val) end
  end
  if save~=false then RequestSave() end
end
function ToggleMenu()
  local now=tick()
  if now-lastToggle<0.2 then return end
  lastToggle=now
  if not main or not main.Parent then return end
  main.Visible=not main.Visible
  if main.Visible then
    pcall(function() local tb=UIS:GetFocusedTextBox() if tb then tb:ReleaseFocus() end end)
  end
end
function UpdateMenuBtn()
  if menuKeyBtn and menuKeyBtn.Parent then
    menuKeyBtn.Text="["..tostring(_G.XenoV5.MenuKey or "F4").."]"
  end
end

UIS.InputBegan:Connect(function(input,gp)
  if not Alive() then return end
  local ut=input.UserInputType
  if ut~=Enum.UserInputType.Keyboard then
    if activeBind and (ut==Enum.UserInputType.MouseButton1 or ut==Enum.UserInputType.MouseButton2) then
      CancelBind(activeBind)
    end
    return
  end
  local key=input.KeyCode
  if key==Enum.KeyCode.Unknown then return end
  local now=tick()
  if (keyDebounce[key] or 0)>now-0.15 then return end
  keyDebounce[key]=now

  if menuBinding then
    if key~=Enum.KeyCode.Escape then
      _G.XenoV5.MenuKey=key.Name
      RequestSave() ApplyLang()
    end
    menuBinding=false
    pcall(function()
      menuKeyBtn.BackgroundColor3=Color3.fromRGB(18,18,18)
      menuKeyBtn.TextColor3=Accent()
    end)
    UpdateMenuBtn()
    return
  end

  if activeBind then
    if key==Enum.KeyCode.Escape then
      CancelBind(activeBind)
    elseif key==Enum.KeyCode.Backspace then
      activeBind.key=nil CancelBind(activeBind) RebuildBindMap() RequestSave()
    elseif key==MenuKey() then
      Notify("NORMALNIY",T("reserved"),3) CancelBind(activeBind)
    else
      for _,o in pairs(bindReg) do
        if o~=activeBind and o.key==key then o.key=nil BindText(o) end
      end
      activeBind.key=key
      CancelBind(activeBind) RebuildBindMap() RequestSave()
    end
    return
  end

  if key==MenuKey() then
    local focused=UIS:GetFocusedTextBox()
    if focused and not SafeKey(key) then return end
    ToggleMenu()
    return
  end

  if gp then return end
  if UIS:GetFocusedTextBox() then return end

  local e=bindMap[key]
  if e then
    if e.type=="toggle" then
      SetFlag(e.flag,not _G.XenoV5[e.flag])
    elseif e.type=="action" and e.cb then
      pcall(e.cb)
    end
    return
  end
  if key==Enum.KeyCode.Space and _G.XenoV5.InfJump then
    local c=player.Character
    local h=c and c:FindFirstChildOfClass("Humanoid")
    if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end
  end
end)

-- [UI BUILDERS]
secHost={}
function CreateTab(key,icon)
  local btn=Instance.new("TextButton",sidebar)
  btn.LayoutOrder=NextOrder(sidebar)
  btn.Size=UDim2.new(1,-8,0,30)
  btn.BackgroundColor3=Color3.fromRGB(18,18,18)
  btn.BackgroundTransparency=0.1
  btn.TextColor3=Color3.fromRGB(180,180,180)
  btn.Font=Enum.Font.GothamSemibold
  btn.TextSize=12
  btn.TextXAlignment=Enum.TextXAlignment.Left
  btn.BorderSizePixel=0
  Instance.new("UICorner",btn).CornerRadius=UDim.new(0,6)
  Loc(function() btn.Text="  "..icon.."  "..Deco()..T(key) end)
  local page=Instance.new("ScrollingFrame",content)
  page.Size=UDim2.new(1,0,1,0)
  page.BackgroundTransparency=1
  page.Visible=false
  page.ScrollBarThickness=3
  page.ScrollBarImageColor3=Accent()
  RegA(page,"ScrollBarImageColor3")
  page.CanvasSize=UDim2.new(0,0,0,0)
  pcall(function() page.AutomaticCanvasSize=Enum.AutomaticSize.Y end)
  local l=Instance.new("UIListLayout",page)
  l.SortOrder=Enum.SortOrder.LayoutOrder
  l.Padding=UDim.new(0,8)
  l.HorizontalAlignment=Enum.HorizontalAlignment.Center
  local p=Instance.new("UIPadding",page)
  p.PaddingTop=UDim.new(0,14) p.PaddingBottom=UDim.new(0,14)
  p.PaddingLeft=UDim.new(0,6) p.PaddingRight=UDim.new(0,6)
  btn.MouseButton1Click:Connect(function()
    if not Alive() then return end
    for _,x in pairs(pages) do if x.Page.Parent then x.Page.Visible=false end end
    page.Visible=true
    TabColors()
    if RefreshWL then pcall(RefreshWL) end
    if RefreshThreat then pcall(RefreshThreat) end
    if RefreshUsers then pcall(RefreshUsers) end
  end)
  table.insert(pages,{Btn=btn,Page=page,Name=key})
  return page
end
function CreateSection(parent,key)
  local h=Instance.new("TextButton",parent)
  h.LayoutOrder=NextOrder(parent)
  h.Size=UDim2.new(0.95,0,0,26)
  h.BackgroundTransparency=1
  h.TextColor3=Accent()
  h.Font=Enum.Font.GothamBlack
  h.TextSize=11
  h.TextXAlignment=Enum.TextXAlignment.Left
  RegA(h,"TextColor3")
  local c=Instance.new("Frame",parent)
  c.LayoutOrder=NextOrder(parent)
  c.Size=UDim2.new(0.95,0,0,0)
  c.BackgroundTransparency=1
  pcall(function() c.AutomaticSize=Enum.AutomaticSize.Y end)
  local l=Instance.new("UIListLayout",c)
  l.Padding=UDim.new(0,6) l.SortOrder=Enum.SortOrder.LayoutOrder
  secHost[parent]=c
  local open=true
  local function st()
    h.Text=(open and "▼  ◈  " or "▶  ◈  ")..Deco()..T(key):upper().." ◈"
  end
  Loc(st)
  h.MouseButton1Click:Connect(function()
    if not Alive() then return end
    open=not open c.Visible=open st()
  end)
  return c
end
function Host(p) return secHost[p] or p end
function NewRow(parent,h)
  local host=Host(parent)
  local ws=(host==parent) and 0.95 or 1
  local f=Instance.new("Frame",host)
  f.LayoutOrder=NextOrder(host)
  f.Size=UDim2.new(ws,0,0,h)
  f.BackgroundColor3=Color3.fromRGB(22,22,22)
  f.BackgroundTransparency=0.05
  f.BorderSizePixel=0
  Instance.new("UICorner",f).CornerRadius=UDim.new(0,8)
  RegB(f,0.05)
  return f,ws
end
function RowLabel(f,textKey,w)
  local l=Instance.new("TextLabel",f)
  l.Size=UDim2.new(1,w or -200,1,0)
  l.Position=UDim2.new(0,12,0,0)
  l.BackgroundTransparency=1
  l.TextColor3=Color3.new(0.95,0.95,0.95)
  l.Font=Enum.Font.Gotham
  l.TextSize=12
  l.TextXAlignment=Enum.TextXAlignment.Left
  l.TextTruncate=Enum.TextTruncate.AtEnd
  if textKey then Loc(function() l.Text=T(textKey) end) end
  return l
end
function BindBtn(parent,id,type_,flag,cb)
  local b=Instance.new("TextButton",parent)
  b.Size=UDim2.new(0,85,0,24)
  b.Position=UDim2.new(1,-145,0.5,-12)
  b.BackgroundColor3=Color3.fromRGB(18,18,18)
  b.Text="[ None ]"
  b.TextColor3=Color3.fromRGB(180,180,180)
  b.Font=Enum.Font.GothamBold
  b.TextSize=10
  b.BorderSizePixel=0
  b.ZIndex=3
  Instance.new("UICorner",b).CornerRadius=UDim.new(0,5)
  local e={type=type_,flag=flag,cb=cb,id=id,key=nil,btn=b}
  if saved.keybinds and saved.keybinds[id] and saved.keybinds[id].key then
    pcall(function() e.key=Enum.KeyCode[saved.keybinds[id].key] end)
    if e.key==MenuKey() then e.key=nil end
  end
  table.insert(bindReg,e)
  b.MouseButton1Click:Connect(function() if Alive() then StartBind(e) end end)
  BindText(e)
  return b
end
function CreateToggle(parent,key,flag,cb)
  if _G.XenoV5[flag]==nil then _G.XenoV5[flag]=false end
  local f=NewRow(parent,40)
  RowLabel(f,key)
  BindBtn(f,"t_"..flag,"toggle",flag,nil)
  local b=Instance.new("TextButton",f)
  b.Size=UDim2.new(0,44,0,22)
  b.Position=UDim2.new(1,-52,0.5,-11)
  b.BackgroundColor3=_G.XenoV5[flag] and Accent() or Color3.fromRGB(50,50,50)
  b.Text=""
  Instance.new("UICorner",b).CornerRadius=UDim.new(1,0)
  local c=Instance.new("Frame",b)
  c.Size=UDim2.new(0,18,0,18)
  c.Position=_G.XenoV5[flag] and UDim2.new(1,-20,0.5,-9) or UDim2.new(0,2,0.5,-9)
  c.BackgroundColor3=Color3.new(1,1,1)
  Instance.new("UICorner",c).CornerRadius=UDim.new(1,0)
  table.insert(toggleReg,{flag=flag,btn=b,circle=c,cb=cb})
  b.MouseButton1Click:Connect(function()
    if Alive() then SetFlag(flag,not _G.XenoV5[flag]) end
  end)
  ToggleVis(flag,_G.XenoV5[flag])
  return f
end
function CreateButton(parent,key,cb)
  local f=NewRow(parent,38)
  local l=RowLabel(f,key,-110)
  l.Font=Enum.Font.GothamBold
  local hit=Instance.new("TextButton",f)
  hit.Size=UDim2.new(1,0,1,0)
  hit.BackgroundTransparency=1
  hit.Text=""
  hit.MouseButton1Click:Connect(function() if Alive() and cb then pcall(cb) end end)
  local bb=BindBtn(f,"b_"..tostring(key),"action",nil,cb)
  bb.Position=UDim2.new(1,-95,0.5,-12)
  return f
end
function CreateSlider(parent,key,flag,min,max,def,dec,cb)
  dec=dec or 0
  if _G.XenoV5[flag]==nil then _G.XenoV5[flag]=def end
  local step=1/math.pow(10,dec)
  local f=NewRow(parent,46)
  local l=RowLabel(f,key,-75)
  l.Size=UDim2.new(1,-75,0,20) l.Position=UDim2.new(0,10,0,4)
  local v=Instance.new("TextLabel",f)
  v.Size=UDim2.new(0,65,0,20) v.Position=UDim2.new(1,-70,0,4)
  v.BackgroundTransparency=1 v.TextColor3=Accent()
  v.Font=Enum.Font.GothamBold v.TextSize=12
  RegA(v,"TextColor3")
  local bg=Instance.new("TextButton",f)
  bg.Size=UDim2.new(1,-22,0,12) bg.Position=UDim2.new(0,11,1,-18)
  bg.BackgroundColor3=Color3.fromRGB(40,40,40) bg.BorderSizePixel=0
  bg.Text="" bg.AutoButtonColor=false
  Instance.new("UICorner",bg).CornerRadius=UDim.new(1,0)
  local fill=Instance.new("Frame",bg)
  fill.Size=UDim2.new(0,0,1,0) fill.BackgroundColor3=Accent() fill.BorderSizePixel=0
  Instance.new("UICorner",fill).CornerRadius=UDim.new(1,0)
  RegA(fill,"BackgroundColor3")
  local knob=Instance.new("Frame",bg)
  knob.Size=UDim2.new(0,16,0,16) knob.BackgroundColor3=Color3.new(1,1,1)
  knob.BorderSizePixel=0 knob.Position=UDim2.new(0,-8,0.5,-8)
  Instance.new("UICorner",knob).CornerRadius=UDim.new(1,0)
  local function fmt(x) return string.format("%."..dec.."f",x) end
  local function upd()
    local val=_G.XenoV5[flag] or def
    local r=(max~=min) and math.clamp((val-min)/(max-min),0,1) or 0
    fill.Size=UDim2.new(r,0,1,0)
    knob.Position=UDim2.new(r,-8,0.5,-8)
    v.Text=fmt(val)
  end
  local drag=false
  local function set(x)
    local ap,as=bg.AbsolutePosition.X,bg.AbsoluteSize.X
    if as<=0 then return end
    local r=math.clamp((x-ap)/as,0,1)
    _G.XenoV5[flag]=math.floor((min+(max-min)*r)/step+0.5)*step
    upd()
    if cb then pcall(cb,_G.XenoV5[flag]) end
  end
  bg.InputBegan:Connect(function(i)
    if not Alive() then return end
    if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then
      drag=true set(i.Position.X)
    end
  end)
  UIS.InputChanged:Connect(function(i)
    if not Alive() or not drag then return end
    if i.UserInputType==Enum.UserInputType.MouseMovement or i.UserInputType==Enum.UserInputType.Touch then
      set(i.Position.X)
    end
  end)
  UIS.InputEnded:Connect(function(i)
    if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then
      if drag then drag=false RequestSave() end
    end
  end)
  table.insert(sliderReg,{flag=flag,upd=upd})
  upd()
  return f
end
function CreateDropdown(parent,key,flag,opts,def,cb)
  if _G.XenoV5[flag]==nil then _G.XenoV5[flag]=def end
  local f,ws=NewRow(parent,40)
  f.ClipsDescendants=true
  RowLabel(f,key,-160)
  local db=Instance.new("TextButton",f)
  db.Size=UDim2.new(0,110,0,24) db.Position=UDim2.new(1,-122,0.5,-12)
  db.BackgroundColor3=Color3.fromRGB(18,18,18)
  db.TextColor3=Accent() db.Font=Enum.Font.GothamBold db.TextSize=11 db.BorderSizePixel=0
  Instance.new("UICorner",db).CornerRadius=UDim.new(0,5)
  RegA(db,"TextColor3")
  local open=false
  local function refresh() db.Text="   "..tostring(_G.XenoV5[flag]) end
  local function set(o)
    open=o
    f.Size=UDim2.new(ws,0,0,o and (40+#opts*26+8) or 40)
  end
  for i,opt in ipairs(opts) do
    local ob=Instance.new("TextButton",f)
    ob.Position=UDim2.new(0,8,0,40+(i-1)*26)
    ob.Size=UDim2.new(1,-16,0,22)
    ob.BackgroundColor3=Color3.fromRGB(25,25,25)
    ob.Text="  "..opt
    ob.TextXAlignment=Enum.TextXAlignment.Left
    ob.TextColor3=Color3.fromRGB(220,220,220)
    ob.Font=Enum.Font.Gotham ob.TextSize=11 ob.BorderSizePixel=0
    Instance.new("UICorner",ob).CornerRadius=UDim.new(0,4)
    ob.MouseButton1Click:Connect(function()
      if not Alive() then return end
      _G.XenoV5[flag]=opt refresh() set(false) RequestSave()
      if cb then pcall(cb,opt) end
    end)
  end
  db.MouseButton1Click:Connect(function() if Alive() then set(not open) end end)
  table.insert(dropReg,{flag=flag,refresh=refresh})
  refresh()
  return f
end
function CreateTextBox(parent,key,flag,hint)
  local f,ws=NewRow(parent,48)
  local l=RowLabel(f,key,-20)
  l.Size=UDim2.new(1,-20,0,16) l.Position=UDim2.new(0,10,0,3) l.TextSize=11
  local box=Instance.new("TextBox",f)
  box.Size=UDim2.new(1,-20,0,22) box.Position=UDim2.new(0,10,0,21)
  box.BackgroundColor3=Color3.fromRGB(15,15,15)
  box.Text=tostring(_G.XenoV5[flag] or "")
  box.PlaceholderText=hint or ""
  box.PlaceholderColor3=Color3.fromRGB(110,110,110)
  box.TextColor3=Accent() box.Font=Enum.Font.Gotham box.TextSize=11
  box.ClearTextOnFocus=false box.TextXAlignment=Enum.TextXAlignment.Left
  Instance.new("UICorner",box).CornerRadius=UDim.new(0,5)
  RegA(box,"TextColor3")
  box.FocusLost:Connect(function()
    if not Alive() then return end
    _G.XenoV5[flag]=box.Text
    RebuildWL() RequestSave()
    if RefreshWL then pcall(RefreshWL) end
  end)
  return box
end
function CreateInfo(parent,h,dbg)
  local f=NewRow(parent,h or 40)
  local l=Instance.new("TextLabel",f)
  l.Size=UDim2.new(1,-16,1,-8) l.Position=UDim2.new(0,8,0,4)
  l.BackgroundTransparency=1
  l.Text="---"
  l.TextColor3=Color3.fromRGB(160,200,255)
  l.Font=Enum.Font.Gotham l.TextSize=10
  l.TextWrapped=true l.TextYAlignment=Enum.TextYAlignment.Top
  if dbg then table.insert(dbgLabels,f) f.Visible=_G.XenoV5.DebugMode end
  return l,f
end
function CreateList(parent)
  local host=Host(parent)
  local ws=(host==parent) and 0.95 or 1
  local f=Instance.new("Frame",host)
  f.LayoutOrder=NextOrder(host)
  f.Size=UDim2.new(ws,0,0,0)
  f.BackgroundTransparency=1
  pcall(function() f.AutomaticSize=Enum.AutomaticSize.Y end)
  local l=Instance.new("UIListLayout",f)
  l.Padding=UDim.new(0,5) l.SortOrder=Enum.SortOrder.LayoutOrder
  return f
end
function Avatar(parent,uid,size,x,y)
  local a=Instance.new("ImageLabel",parent)
  a.Size=UDim2.new(0,size,0,size) a.Position=UDim2.new(0,x,0,y)
  a.BackgroundColor3=Color3.fromRGB(40,40,40) a.BorderSizePixel=0
  a.Image="rbxthumb://type=AvatarHeadShot&id="..tostring(uid).."&w=150&h=150"
  Instance.new("UICorner",a).CornerRadius=UDim.new(1,0)
  return a
end
function NameBlock(parent,disp,name,x,w)
  local d=Instance.new("TextLabel",parent)
  d.Size=UDim2.new(0,w,0,15) d.Position=UDim2.new(0,x,0,4)
  d.BackgroundTransparency=1 d.Text=disp
  d.TextColor3=Color3.new(1,1,1) d.Font=Enum.Font.GothamBold d.TextSize=11
  d.TextXAlignment=Enum.TextXAlignment.Left d.TextTruncate=Enum.TextTruncate.AtEnd
  local u=Instance.new("TextLabel",parent)
  u.Size=UDim2.new(0,w,0,13) u.Position=UDim2.new(0,x,0,19)
  u.BackgroundTransparency=1 u.Text="@"..name
  u.TextColor3=Color3.fromRGB(165,165,165) u.Font=Enum.Font.Gotham u.TextSize=10
  u.TextXAlignment=Enum.TextXAlignment.Left u.TextTruncate=Enum.TextTruncate.AtEnd
  return d,u
end
function MenuKeyRow(parent)
  local f=NewRow(parent,40)
  RowLabel(f,"menukey",-140)
  menuKeyBtn=Instance.new("TextButton",f)
  menuKeyBtn.Size=UDim2.new(0,110,0,24)
  menuKeyBtn.Position=UDim2.new(1,-122,0.5,-12)
  menuKeyBtn.BackgroundColor3=Color3.fromRGB(18,18,18)
  menuKeyBtn.TextColor3=Accent()
  menuKeyBtn.Font=Enum.Font.GothamBold menuKeyBtn.TextSize=10 menuKeyBtn.BorderSizePixel=0
  Instance.new("UICorner",menuKeyBtn).CornerRadius=UDim.new(0,5)
  RegA(menuKeyBtn,"TextColor3")
  UpdateMenuBtn()
  menuKeyBtn.MouseButton1Click:Connect(function()
    if not Alive() then return end
    menuBinding=true
    menuKeyBtn.Text="[ Press ]"
    menuKeyBtn.BackgroundColor3=Color3.fromRGB(0,200,100)
    menuKeyBtn.TextColor3=Color3.new(0,0,0)
  end)
  return f
end

-- =========================================================
-- [VOTE LIST: свёрнутый + свой скролл]
-- =========================================================
function CreateVoteList(parent,titleKey,getNames,getPri)
  local host=Host(parent)
  local ws=(host==parent) and 0.95 or 1
  local wrap=Instance.new("Frame",host)
  wrap.LayoutOrder=NextOrder(host)
  wrap.Size=UDim2.new(ws,0,0,32)
  wrap.BackgroundColor3=Color3.fromRGB(20,20,20)
  wrap.BackgroundTransparency=0.05
  wrap.BorderSizePixel=0
  wrap.ClipsDescendants=true
  Instance.new("UICorner",wrap).CornerRadius=UDim.new(0,8)
  RegB(wrap,0.05)
  local hdr=Instance.new("TextButton",wrap)
  hdr.Size=UDim2.new(1,0,0,32)
  hdr.BackgroundTransparency=1
  hdr.TextColor3=Accent()
  hdr.Font=Enum.Font.GothamBlack hdr.TextSize=11
  hdr.TextXAlignment=Enum.TextXAlignment.Left
  RegA(hdr,"TextColor3")
  local body=Instance.new("Frame",wrap)
  body.Position=UDim2.new(0,8,0,34)
  body.Size=UDim2.new(1,-16,0,232)
  body.BackgroundTransparency=1
  body.Visible=false
  local search=Instance.new("TextBox",body)
  search.Size=UDim2.new(1,0,0,24)
  search.BackgroundColor3=Color3.fromRGB(14,14,14)
  search.Text=""
  search.TextColor3=Accent()
  search.Font=Enum.Font.Gotham search.TextSize=11
  search.ClearTextOnFocus=false
  search.TextXAlignment=Enum.TextXAlignment.Left
  Instance.new("UICorner",search).CornerRadius=UDim.new(0,5)
  RegA(search,"TextColor3")
  Loc(function() search.PlaceholderText=T("search") end)
  search.PlaceholderColor3=Color3.fromRGB(110,110,110)
  local sf=Instance.new("ScrollingFrame",body)
  sf.Position=UDim2.new(0,0,0,28)
  sf.Size=UDim2.new(1,0,0,204)
  sf.BackgroundColor3=Color3.fromRGB(14,14,14)
  sf.BackgroundTransparency=0.05
  sf.BorderSizePixel=0
  sf.ScrollBarThickness=5
  sf.ScrollBarImageColor3=Accent()
  sf.ScrollingDirection=Enum.ScrollingDirection.Y
  sf.CanvasSize=UDim2.new(0,0,0,0)
  pcall(function() sf.AutomaticCanvasSize=Enum.AutomaticSize.Y end)
  Instance.new("UICorner",sf).CornerRadius=UDim.new(0,5)
  RegA(sf,"ScrollBarImageColor3")
  RegB(sf,0.05)
  local sl=Instance.new("UIListLayout",sf)
  sl.Padding=UDim.new(0,4) sl.SortOrder=Enum.SortOrder.LayoutOrder
  local sp=Instance.new("UIPadding",sf)
  sp.PaddingTop=UDim.new(0,4) sp.PaddingLeft=UDim.new(0,4) sp.PaddingRight=UDim.new(0,8)
  local open=false
  local api={}
  local function header()
    local n=#getNames()
    hdr.Text="  "..(open and "▼  " or "▶  ")..T(titleKey).."  ("..n..")"
  end
  local function render()
    header()
    if not open then return end
    for _,c in pairs(sf:GetChildren()) do
      if c:IsA("Frame") then c:Destroy() end
    end
    local q=search.Text:lower()
    local names={}
    for _,n in ipairs(getNames()) do
      if q=="" or n:lower():find(q,1,true) then table.insert(names,n) end
    end
    local pri=getPri()
    table.sort(names,function(a,b)
      local pa,pb=pri[a] or 0,pri[b] or 0
      if pa==0 then pa=99 end
      if pb==0 then pb=99 end
      if pa==pb then return a:lower()<b:lower() end
      return pa<pb
    end)
    if #names==0 then
      local e=Instance.new("Frame",sf)
      e.LayoutOrder=1 e.Size=UDim2.new(1,-6,0,26) e.BackgroundTransparency=1
      local t=Instance.new("TextLabel",e)
      t.Size=UDim2.new(1,0,1,0) t.BackgroundTransparency=1
      t.Text=T("empty") t.TextColor3=Color3.fromRGB(140,140,140)
      t.Font=Enum.Font.Gotham t.TextSize=10
      return
    end
    for i,name in ipairs(names) do
      local row=Instance.new("Frame",sf)
      row.LayoutOrder=i
      row.Size=UDim2.new(1,-6,0,28)
      row.BackgroundColor3=Color3.fromRGB(30,30,30)
      row.BackgroundTransparency=0.05
      row.BorderSizePixel=0
      Instance.new("UICorner",row).CornerRadius=UDim.new(0,5)
      local l=Instance.new("TextLabel",row)
      l.Size=UDim2.new(1,-66,1,0) l.Position=UDim2.new(0,8,0,0)
      l.BackgroundTransparency=1 l.Text=name
      l.TextColor3=Color3.new(1,1,1) l.Font=Enum.Font.Gotham l.TextSize=11
      l.TextXAlignment=Enum.TextXAlignment.Left l.TextTruncate=Enum.TextTruncate.AtEnd
      local p=pri[name] or 0
      local pb=Instance.new("TextButton",row)
      pb.Size=UDim2.new(0,50,0,20) pb.Position=UDim2.new(1,-56,0.5,-10)
      pb.BackgroundColor3=p>0 and Accent() or Color3.fromRGB(50,50,50)
      pb.Text=p>0 and ("P"..p) or "—"
      pb.TextColor3=p>0 and Color3.new(0,0,0) or Color3.new(1,1,1)
      pb.Font=Enum.Font.GothamBold pb.TextSize=10 pb.BorderSizePixel=0
      Instance.new("UICorner",pb).CornerRadius=UDim.new(0,4)
      pb.MouseButton1Click:Connect(function()
        if not Alive() then return end
        local cur=(pri[name] or 0)+1
        if cur>9 then cur=0 end
        pri[name]=cur
        RequestSave() render()
      end)
    end
  end
  hdr.MouseButton1Click:Connect(function()
    if not Alive() then return end
    open=not open
    body.Visible=open
    wrap.Size=UDim2.new(ws,0,0,open and 272 or 32)
    render()
  end)
  search:GetPropertyChangedSignal("Text"):Connect(function()
    if open then render() end
  end)
  api.refresh=render
  api.header=header
  Loc(header)
  header()
  return api
end

-- [WHITELIST]
wlSet={}
RefreshWL=nil RefreshThreat=nil RefreshUsers=nil
function RebuildWL()
  wlSet={}
  for w in string.gmatch(tostring(_G.XenoV5.WhitelistNames or ""),"[^,;]+") do
    local s=w:lower():gsub("^%s+",""):gsub("%s+$","")
    if s~="" then wlSet[s]=true end
  end
end
RebuildWL()
function Shielded(p)
  if not p then return false end
  if wlSet[tostring(p.UserId)] or wlSet[p.Name:lower()] then return true end
  local ok,d=pcall(function() return p.DisplayName:lower() end)
  return ok and d and wlSet[d] or false
end
function WLEntries()
  local o={}
  for w in string.gmatch(tostring(_G.XenoV5.WhitelistNames or ""),"[^,;]+") do
    local s=w:gsub("^%s+",""):gsub("%s+$","")
    if s~="" then table.insert(o,s) end
  end
  return o
end
function SetWL(p,state)
  if not p then return end
  local keys={[p.Name:lower()]=true,[tostring(p.UserId)]=true}
  pcall(function() keys[p.DisplayName:lower()]=true end)
  local list={}
  for _,e in ipairs(WLEntries()) do if not keys[e:lower()] then table.insert(list,e) end end
  if state then table.insert(list,p.Name) end
  _G.XenoV5.WhitelistNames=table.concat(list,", ")
  RebuildWL() RequestSave()
  if RefreshWL then pcall(RefreshWL) end
  if RefreshThreat then pcall(RefreshThreat) end
end
task.spawn(function() while Alive() do task.wait(1) RebuildWL() end end)

-- [ROLES]
function IsFake(t)
  local ok,v=pcall(function() return t:GetAttribute("NormalniyFake") end)
  return ok and v==true
end
function Classify(n)
  n=tostring(n):lower()
  if n:find("knife") or n:find("murder") or n:find("blade") or n:find("killer") then return "Murderer" end
  if n:find("gun") or n:find("revolver") or n:find("pistol") or n:find("sheriff")
    or n:find("deagle") or n:find("colt") or n:find("beretta") or n:find("police") then return "Sheriff" end
  return nil
end
function Role(p)
  if not p then return "Innocent" end
  local c=p.Character
  if c then
    for _,t in pairs(c:GetChildren()) do
      if t:IsA("Tool") and not IsFake(t) then
        local r=Classify(t.Name) if r then return r end
      end
    end
  end
  local bp=p:FindFirstChild("Backpack")
  if bp then
    for _,t in pairs(bp:GetChildren()) do
      if t:IsA("Tool") and not IsFake(t) then
        local r=Classify(t.Name) if r then return r end
      end
    end
  end
  local ok,a=pcall(function() return p:GetAttribute("Role") end)
  if ok and type(a)=="string" then
    a=a:lower()
    if a:find("murder") then return "Murderer" end
    if a:find("sheriff") then return "Sheriff" end
  end
  return "Innocent"
end
function CharAlive(c)
  if not c or not c.Parent then return false end
  local h=c:FindFirstChildOfClass("Humanoid")
  local r=c:FindFirstChild("HumanoidRootPart")
  return h and r and h.Health>0
end
function Equipped()
  local c=player.Character
  if not c then return nil end
  for _,t in pairs(c:GetChildren()) do
    if t:IsA("Tool") and not IsFake(t) then
      local r=Classify(t.Name) if r then return r end
    end
  end
  return nil
end
function HasGun() return Equipped()=="Sheriff" end
function HasKnife() return Equipped()=="Murderer" end
function GunAnywhere()
  local c=player.Character
  if c then
    for _,t in pairs(c:GetChildren()) do
      if t:IsA("Tool") and not IsFake(t) and Classify(t.Name)=="Sheriff" then return true end
    end
  end
  local bp=player:FindFirstChild("Backpack")
  if bp then
    for _,t in pairs(bp:GetChildren()) do
      if t:IsA("Tool") and not IsFake(t) and Classify(t.Name)=="Sheriff" then return true end
    end
  end
  return false
end
function AmMurderer() return Role(player)=="Murderer" end
function FindRole(role)
  for _,p in pairs(Players:GetPlayers()) do
    if p~=player and not Shielded(p) and Role(p)==role and CharAlive(p.Character) then return p end
  end
  return nil
end
function Murderer() local p=FindRole("Murderer") return p and p.Character end
function Sheriff() local p=FindRole("Sheriff") return p and p.Character end

-- [FLING]
function SkidFling(tp)
  if not Alive() or flingBusy or Shielded(tp) then return end
  local C=player.Character
  local H=C and C:FindFirstChildOfClass("Humanoid")
  local R=H and H.RootPart
  if not (C and H and R) or H.Health<=0 then return end
  local TC=tp and tp.Character
  if not TC then return end
  local TH=TC:FindFirstChildOfClass("Humanoid")
  if not TH or TH.Health<=0 or TH.Sit then return end
  local parts={}
  for _,n in ipairs({"HumanoidRootPart","Head","Torso","UpperTorso","LowerTorso",
    "Left Arm","Right Arm","Left Leg","Right Leg","LeftHand","RightHand",
    "LeftFoot","RightFoot","LeftUpperArm","RightUpperArm","LeftUpperLeg","RightUpperLeg"}) do
    local p=TC:FindFirstChild(n)
    if p and p:IsA("BasePart") then table.insert(parts,p) end
  end
  if #parts==0 then
    local a=TC:FindFirstChildWhichIsA("BasePart")
    if a then table.insert(parts,a) else return end
  end
  local function same() return Alive() and player.Character==C and R.Parent and H.Health>0 end
  flingBusy=true currentFlingTarget=tp FlingActive=true
  local old=R.CFrame
  getgenv().OldPos=old
  local mode=_G.XenoV5.FlingDirection or "Down"
  if mode~="Up" and mode~="Side" then mode="Down" end
  local vm=math.clamp(_G.XenoV5.FlingSpeed or 500,50,2000)*150000
  local sign=math.random()<0.5 and 1 or -1
  local saved={}
  for _,p in pairs(C:GetDescendants()) do
    if p:IsA("BasePart") then saved[p]=p.CanCollide p.CanCollide=true end
  end
  local sp=R.CustomPhysicalProperties
  pcall(function() R.CustomPhysicalProperties=PhysicalProperties.new(100,0.3,0.5,0,0) end)
  local function dir()
    if mode=="Up" then return Vector3.new(0,vm,0) end
    if mode=="Side" then return R.CFrame.RightVector*(vm*sign) end
    return Vector3.new(0,-vm,0)
  end
  local function off(o)
    if mode=="Up" then return CFrame.new(0,-o,0) end
    if mode=="Side" then return CFrame.new(R.CFrame.RightVector*(-sign*o)+Vector3.new(0,0.2,0)) end
    return CFrame.new(0,o,0)
  end
  local function imp(b)
    if mode=="Up" then return Vector3.new(0,10000,0) end
    if mode=="Side" and b then return b.CFrame.RightVector*(10000*sign) end
    return Vector3.new(0,-10000,0)
  end
  pcall(function() workspace.FallenPartsDestroyHeight=0/0 end)
  local BV,BAV
  Safe("FLING",function()
    BV=Instance.new("BodyVelocity")
    BV.MaxForce=Vector3.new(9e9,9e9,9e9) BV.Velocity=dir() BV.Parent=R
    BAV=Instance.new("BodyAngularVelocity")
    BAV.MaxTorque=Vector3.new(9e9,9e9,9e9)
    BAV.AngularVelocity=Vector3.new(50000,50000,50000) BAV.Parent=R
    H:SetStateEnabled(Enum.HumanoidStateType.Seated,false)
    H.PlatformStand=true
    local function FPos(b,o,a)
      if not same() or not FlingActive or not b or not b.Parent then return end
      R.CFrame=CFrame.new(b.Position)*off(o)*a
      local d=dir()
      R.Velocity=d R.RotVelocity=Vector3.new(9e8,9e8,9e8)
      if BV then BV.Velocity=d end
      pcall(function() b.Velocity=imp(b) b.RotVelocity=Vector3.new(500,500,500) end)
    end
    local t0,ang,i=tick(),0,1
    while Alive() and FlingActive and same() and tick()-t0<2.5 do
      local b=parts[i] i=(i%#parts)+1
      if b and b.Parent then
        ang=ang+140
        FPos(b,0.8,CFrame.Angles(math.rad(90),0,0)) task.wait()
        FPos(b,0.15,CFrame.Angles(math.rad(ang),0,0)) task.wait()
      else task.wait() end
    end
  end)
  pcall(function() if BV then BV:Destroy() end end)
  pcall(function() if BAV then BAV:Destroy() end end)
  pcall(function()
    H.PlatformStand=false
    H:SetStateEnabled(Enum.HumanoidStateType.Seated,true)
  end)
  for p,c in pairs(saved) do if p.Parent then pcall(function() p.CanCollide=c end) end end
  pcall(function() R.CustomPhysicalProperties=sp end)
  pcall(function() workspace.FallenPartsDestroyHeight=getgenv().FPDH end)
  local t0=tick()
  while same() and tick()-t0<3 do
    R.CFrame=old*CFrame.new(0,0.5,0)
    pcall(function() C:SetPrimaryPartCFrame(old*CFrame.new(0,0.5,0)) end)
    pcall(function() H:ChangeState(Enum.HumanoidStateType.GettingUp) end)
    for _,p in pairs(C:GetChildren()) do
      if p:IsA("BasePart") then p.Velocity=Vector3.new() p.RotVelocity=Vector3.new() end
    end
    if (R.Position-old.Position).Magnitude<25 then break end
    task.wait()
  end
  flingBusy=false currentFlingTarget=nil FlingActive=false
end
function PrepOld()
  pcall(function()
    local c=player.Character
    local r=c and c:FindFirstChild("HumanoidRootPart")
    if r and not getgenv().OldPos then getgenv().OldPos=r.CFrame end
  end)
end
function OneFling(t)
  if not Alive() then return end
  if Shielded(t) then Notify("NORMALNIY","WHITELIST",2) return end
  if not t or not CharAlive(t.Character) then Notify("NORMALNIY","Target not found",2) return end
  if not CharAlive(player.Character) then return end
  PrepOld() Safe("ONEFLING",function() SkidFling(t) end)
end
function FlingLoop(flagName,getter)
  local running=false
  task.spawn(function()
    while Alive() do
      task.wait(0.25)
      if _G.XenoV5[flagName] and not running then
        running=true FlingActive=true
        task.spawn(function()
          Safe("FLINGLOOP",function()
            while _G.XenoV5[flagName] and Alive() do
              local list={}
              if getter then
                local t=getter()
                if t then list={t} end
              else
                for _,p in pairs(Players:GetPlayers()) do
                  if p~=player and not Shielded(p) and CharAlive(p.Character) then table.insert(list,p) end
                end
              end
              if #list==0 then task.wait(0.5)
              else
                for _,t in pairs(list) do
                  if not _G.XenoV5[flagName] or not Alive() then break end
                  if CharAlive(player.Character) then PrepOld() SkidFling(t) end
                  task.wait(0.12)
                end
                task.wait(0.3)
              end
            end
          end)
          running=false FlingActive=flingBusy
        end)
      end
    end
  end)
end
FlingLoop("Fling",nil)
FlingLoop("FlingSheriff",function() return FindRole("Sheriff") end)
FlingLoop("FlingMurderer",function() return FindRole("Murderer") end)
deathDeb=false
deathChars=setmetatable({},{__mode="k"})
function DeathFling()
  if not _G.XenoV5.FlingMurdererIfDied or deathDeb then return end
  deathDeb=true
  task.spawn(function()
    Safe("DEATHFLING",function()
      task.wait(0.3)
      local t0=tick()+10
      while tick()<t0 and Alive() and _G.XenoV5.FlingMurdererIfDied and not CharAlive(player.Character) do
        task.wait(0.15)
      end
      if not Alive() or not _G.XenoV5.FlingMurdererIfDied then return end
      if CharAlive(player.Character) then
        local m=FindRole("Murderer")
        if m then OneFling(m) end
      end
    end)
    deathDeb=false
  end)
end
function HookDeath(c)
  if not c then return end
  task.spawn(function()
    local h=c:WaitForChild("Humanoid",5)
    if h and not deathChars[c] then
      deathChars[c]=true
      h.Died:Connect(function() if Alive() then DeathFling() end end)
    end
  end)
end

-- [GUN ESP]
cachedGun=nil
function GunESP(g)
  if not _G.XenoV5.ESP_Gun or not g or not g.Parent then return end
  if g:FindFirstChild("GunESP_Highlight") then return end
  local h=Instance.new("Highlight")
  h.Name="GunESP_Highlight" h.Adornee=g
  h.FillColor=Color3.fromRGB(170,120,255) h.FillTransparency=0.7 h.Parent=g
  local b=Instance.new("BillboardGui",g)
  b.Name="GunESP_Text" b.Size=UDim2.new(0,120,0,20)
  b.StudsOffset=Vector3.new(0,2,0) b.AlwaysOnTop=true
  local t=Instance.new("TextLabel",b)
  t.Size=UDim2.new(1,0,1,0) t.BackgroundTransparency=1
  t.Text="🔫 Gun" t.TextColor3=Color3.fromRGB(210,190,255)
  t.Font=Enum.Font.GothamBold t.TextScaled=true t.TextStrokeTransparency=0
end
function GunBase(o)
  if not o then return nil end
  if o:IsA("BasePart") then return o end
  return o:FindFirstChildWhichIsA("BasePart")
end
function SetGun(o)
  local p=GunBase(o)
  if not p or cachedGun==p then return end
  cachedGun=p
  if _G.XenoV5.ESP_Gun then GunESP(p) end
  p.AncestryChanged:Connect(function()
    if cachedGun==p and not p.Parent then cachedGun=nil end
  end)
end
findCache = {}
function FindAny(name, ttl)
  local now = tick()
  local c = findCache[name]
  if c and c.i and c.i.Parent and now - c.t < (ttl or 3) then return c.i end
  local ok, r = pcall(function() return workspace:FindFirstChild(name, true) end)
  local i = ok and r or nil
  findCache[name] = {i = i, t = now}
  return i
end
workspace.DescendantAdded:Connect(function(o)
  if not Alive() then return end
  pcall(function()
    if o.Name=="GunDrop" then task.defer(function() SetGun(o) end) end
    if _G.XenoV5.RemoveDoors and (o.Name=="Door" or o.Name=="MapDoor") then o:Destroy() end
  end)
end)
task.defer(function() local d=FindAny("GunDrop",1) if d then SetGun(d) end end)

-- [SPAWNS / SEASON]
function Season() return _G.XenoV5.SeasonMode or "Normal" end
function SpawnPart(o)
  if not o then return nil end
  if o:IsA("BasePart") then return o end
  if o:IsA("Model") then return o.PrimaryPart or o:FindFirstChildWhichIsA("BasePart") end
end
function SpawnParts(f)
  local l={}
  if not f then return l end
  for _,c in pairs(f:GetChildren()) do
    if c.Name=="Spawn" or c:IsA("SpawnLocation") then
      local p=SpawnPart(c) if p then table.insert(l,p) end
    end
  end
  return l
end
function Under(i,a)
  if not i or not a then return false end
  while i do if i==a then return true end i=i.Parent end
  return false
end
lobbyCache={t=0,i=nil,s=nil}
function GetLobby()
  local now=tick()
  if lobbyCache.i and lobbyCache.i.Parent and lobbyCache.s==Season() and now-lobbyCache.t<3 then
    return lobbyCache.i
  end
  local order=IsNY() and {"Lobby","RegularLobby"} or {"RegularLobby","Lobby"}
  local f
  for _,n in ipairs(order) do
    f=workspace:FindFirstChild(n)
    if f then break end
  end
  if not f then
    for _,n in ipairs(order) do f=FindAny(n,3) if f then break end end
  end
  lobbyCache={t=now,i=f,s=Season()}
  return f
end
function TPSpawns(filter)
  local c=player.Character
  local r=c and c:FindFirstChild("HumanoidRootPart")
  if not r then return end
  local lob=GetLobby()
  local best,bestScore=nil,-1
  for _,d in pairs(workspace:GetDescendants()) do
    if d.Name=="Spawns" and #SpawnParts(d)>0 then
      local inL=Under(d,lob)
      local sc=0
      if filter=="lobby" and inL then sc=3 elseif filter=="map" and not inL then
        sc=2
        local par=d.Parent
        if par and par:FindFirstChild("CoinContainer") then sc=sc+2 end
      end
      if sc>bestScore then bestScore=sc best=d end
    end
  end
  if not best then Notify("NORMALNIY","Spawns not found",2) return end
  local parts=SpawnParts(best)
  if #parts==0 then return end
  r.CFrame=parts[math.random(1,#parts)].CFrame+Vector3.new(0,3,0)
  Notify("NORMALNIY","TP "..filter.." ["..Season().."]",2)
end

-- [VOTE]
voteStatus="off" voteHits=0 voteView="Maps"
voteInfo=nil voteMapsAPI=nil voteModesAPI=nil
function GetPads()
  local out={}
  local lob=GetLobby()
  local vf=lob and lob:FindFirstChild("VotePads") or FindAny("VotePads",3)
  local conts={}
  if IsNY() then
    if vf then table.insert(conts,vf) end
    if lob then table.insert(conts,lob) end
  else
    if lob then table.insert(conts,lob) end
    if vf then table.insert(conts,vf) end
  end
  table.insert(conts,workspace)
  for _,ct in ipairs(conts) do
    for _,ch in pairs(ct:GetChildren()) do
      local idx=ch.Name:lower():match("^votepad(%d+)$")
      if idx then
        local n=tonumber(idx)
        local dup=false
        for _,e in ipairs(out) do if e.index==n then dup=true end end
        if not dup then table.insert(out,{pad=ch,index=n}) end
      end
    end
    if #out>0 then break end
  end
  table.sort(out,function(a,b) return a.index<b.index end)
  return out
end
function PadInfo(pad)
  local info={map=nil,mode=nil,votes=0}
  if not pad then return info end
  local function attrs(o)
    local ok,a=pcall(function() return o:GetAttributes() end)
    if ok and type(a)=="table" then
      for k,v in pairs(a) do
        if type(v)=="string" and v~="" then
          local kl=k:lower()
          if kl:find("map") then info.map=info.map or v end
          if kl:find("mode") then info.mode=info.mode or v end
        end
      end
    end
  end
  attrs(pad)
  for _,d in ipairs(pad:GetDescendants()) do
    attrs(d)
    if d:IsA("TextLabel") or d:IsA("TextButton") then
      local t=d.Text
      if t~="" then
        local n=d.Name:lower()
        if n:find("mapname") or n=="map" then info.map=info.map or t
        elseif n:find("gamemode") or n=="mode" then info.mode=info.mode or t
        elseif n:find("vote") then
          local num=t:match("%d+")
          if num then info.votes=tonumber(num) or 0 end
        end
      end
    elseif d:IsA("StringValue") and d.Value~="" then
      local n=d.Name:lower()
      if n:find("map") then info.map=info.map or d.Value end
      if n:find("mode") then info.mode=info.mode or d.Value end
    end
  end
  return info
end
function PadTarget(pad,idx)
  local lob=GetLobby()
  if lob then
    local vf=lob:FindFirstChild("VotePads")
    if vf then
      local d=vf:FindFirstChild("Detector"..idx,true)
      if d and d:IsA("BasePart") then return d end
    end
  end
  local par=pad.Parent
  if par then
    local d=par:FindFirstChild("Detector"..idx,true)
    if d and d:IsA("BasePart") then return d end
  end
  local p=pad:FindFirstChild("Pad",true)
  if p and p:IsA("BasePart") then return p end
  if pad:IsA("BasePart") then return pad end
  return pad:FindFirstChildWhichIsA("BasePart",true)
end
function Learn(list,name)
  if not name or name=="" then return end
  for _,v in ipairs(list) do if v==name then return end end
  table.insert(list,name) RequestSave()
end
function ScanVotes()
  for _,e in ipairs(GetPads()) do
    local i=PadInfo(e.pad)
    Learn(_G.XenoV5.VoteKnownMaps,i.map)
    Learn(_G.XenoV5.VoteKnownModes,i.mode)
  end
end
function CsvHas(csv,name)
  if not name then return false end
  local low=name:lower()
  for w in string.gmatch(tostring(csv or ""),"[^,;]+") do
    local s=w:lower():gsub("^%s+",""):gsub("%s+$","")
    if s~="" and low:find(s,1,true) then return true end
  end
  return false
end
function BestPad()
  local best,bs,bn=nil,math.huge,nil
  local mp=_G.XenoV5.VoteMapPriority or {}
  local md=_G.XenoV5.VoteModePriority or {}
  for _,e in ipairs(GetPads()) do
    local i=PadInfo(e.pad)
    local sc,nm=math.huge,nil
    if i.map then
      if CsvHas(_G.XenoV5.VoteMapsCSV,i.map) then sc=0.5 nm=i.map
      else
        local p=mp[i.map] or 0
        if p>0 and p<sc then sc=p nm=i.map end
      end
    end
    if IsNY() and i.mode then
      if CsvHas(_G.XenoV5.VoteModesCSV,i.mode) then
        if 0.5<sc then sc=0.5 nm=i.mode end
      else
        local p=md[i.mode] or 0
        if p>0 and p<sc then sc=p nm=i.mode end
      end
    end
    if sc<bs then bs=sc best=e bn=nm end
  end
  return best,bn
end
task.spawn(function()
  while Alive() do
    task.wait(0.25)
    if not _G.XenoV5.VoteOn then voteStatus="off"
    else
      Safe("VOTE",function()
        local pads=GetPads()
        if #pads==0 then voteStatus="no pads" return end
        ScanVotes()
        local e,nm=BestPad()
        if not e then voteStatus="waiting for map" return end
        local t=PadTarget(e.pad,e.index)
        if not t then voteStatus="no detector" return end
        local c=player.Character
        local h=c and c:FindFirstChildOfClass("Humanoid")
        local r=c and c:FindFirstChild("HumanoidRootPart")
        if not h or not r or h.Health<=0 then voteStatus="respawn..." return end
        r.CFrame=t.CFrame+Vector3.new(0,3,0)
        r.AssemblyLinearVelocity=Vector3.new()
        task.wait(0.1)
        pcall(function()
          if firetouchinterest then
            firetouchinterest(r,t,0) task.wait() firetouchinterest(r,t,1)
          end
        end)
        voteHits=voteHits+1
        voteStatus="VOTED: "..tostring(nm)
        task.wait(math.clamp(_G.XenoV5.VoteDelay or 0.35,0.1,3))
        pcall(function() c:BreakJoints() end)
      end)
    end
    if voteInfo and voteInfo.Parent then
      pcall(function()
        local s={}
        for _,e in ipairs(GetPads()) do
          local i=PadInfo(e.pad)
          table.insert(s,e.index..":"..tostring(i.map or "?").."("..i.votes..")")
        end
        voteInfo.Text="PADS: "..(#s>0 and table.concat(s," ") or "none")
          .."\n"..voteStatus.."  hits:"..voteHits.."  ["..Season().."]"
      end)
    end
  end
end)
task.spawn(function()
  while Alive() do
    task.wait(2.5)
    pcall(ScanVotes)
    if voteMapsAPI then pcall(voteMapsAPI.header) end
    if voteModesAPI then pcall(voteModesAPI.header) end
  end
end)

-- [RELAY + CHAT + SHARED BUILD]
NM_HTTP=request or http_request or (syn and syn.request)
NM_ID=tostring(player.UserId).."_"..tostring(math.random(1000,9999))
NM_SEQ=0 NM_SENT=0 NM_RECV=0 NM_USERS={} NM_STATUS="init"
NM_PARTS={} NM_ID_BY_PART={} NM_PART_N=0 NM_CHAT_N=0
NM_AddChat=nil
function NM_Url() return tostring(NM_RELAY_URL):gsub("%s+$","") end
function NM_Ready() return _G.XenoV5.UseRelay and NM_HTTP~=nil and NM_Url()~="" end
function NM_Post(kind,data)
  if not Alive() then return end
  if not NM_Ready() then NM_STATUS="no-http" return end
  NM_SENT=NM_SENT+1 NM_STATUS="relay"
  local body=Http:JSONEncode({room=NM_RELAY_ROOM,from=NM_ID,name=player.Name,
    disp=player.DisplayName,kind=kind,data=data})
  task.spawn(function()
    pcall(function()
      NM_HTTP({Url=NM_Url(),Method="POST",
        Headers={["Content-Type"]="application/json"},Body=body})
    end)
  end)
end
function PartFolder()
  local f=workspace:FindFirstChild("NormalniyBuilderParts")
  if not f then
    f=Instance.new("Folder") f.Name="NormalniyBuilderParts" f.Parent=workspace
  end
  return f
end
PTYPES={"Block","Sphere","Wedge","Cylinder"}
PCOLORS={"Red","Blue","Green","Yellow","Purple","Orange","White","Black","Pink","Cyan"}
PMATS={"Plastic","Neon","Metal","Glass","Wood","Concrete","ForceField"}
PCOLOR3={Red=Color3.fromRGB(255,60,60),Blue=Color3.fromRGB(60,140,255),
 Green=Color3.fromRGB(60,255,140),Yellow=Color3.fromRGB(255,230,60),
 Purple=Color3.fromRGB(170,80,255),Orange=Color3.fromRGB(255,150,40),
 White=Color3.fromRGB(240,240,240),Black=Color3.fromRGB(25,25,25),
 Pink=Color3.fromRGB(255,100,180),Cyan=Color3.fromRGB(60,230,230)}
PMATENUM={Plastic=Enum.Material.Plastic,Neon=Enum.Material.Neon,Metal=Enum.Material.Metal,
 Glass=Enum.Material.Glass,Wood=Enum.Material.WoodPlanks,Concrete=Enum.Material.Concrete,
 ForceField=Enum.Material.ForceField}
function Idx(l,v) for i,x in ipairs(l) do if x==v then return i end end return 1 end
function MakePart(d)
  local id=tostring(d.id)
  local old=NM_PARTS[id]
  if old and old.Parent then pcall(function() old:Destroy() end) end
  local p=Instance.new("Part")
  local pt=PTYPES[d.ti or 1] or "Block"
  if pt=="Sphere" then p.Shape=Enum.PartType.Ball
  elseif pt=="Wedge" then p.Shape=Enum.PartType.Wedge
  elseif pt=="Cylinder" then p.Shape=Enum.PartType.Cylinder end
  local sz=d.sz or 4
  p.Size=Vector3.new(sz,sz,sz)
  p.Color=PCOLOR3[PCOLORS[d.ci or 1]] or PCOLOR3.Red
  p.Material=PMATENUM[PMATS[d.mi or 1]] or Enum.Material.Plastic
  p.Transparency=math.clamp((d.tr or 0)/100,0,1)
  p.Anchored=(d.an==1) p.CanCollide=(d.co==1)
  p.CFrame=CFrame.new(d.x or 0,d.y or 0,d.z or 0)
  p.Name="NMP_"..id
  p.Parent=PartFolder()
  NM_PARTS[id]=p NM_ID_BY_PART[p]=id
  return p
end
function ApplyBuild(d)
  if not _G.XenoV5.SharedBuilder or not d or not d.op then return end
  local id=tostring(d.id)
  if d.op=="s" then MakePart(d)
  elseif d.op=="g" or d.op=="k" then
    local p=NM_PARTS[id]
    if p and p.Parent then
      local m=(d.op=="g") and 1.25 or 0.8
      local ns=p.Size*m
      p.Size=Vector3.new(math.clamp(ns.X,.5,60),math.clamp(ns.Y,.5,60),math.clamp(ns.Z,.5,60))
    end
  elseif d.op=="p" then
    local p=NM_PARTS[id]
    if p and p.Parent then
      p.Color=PCOLOR3[PCOLORS[d.ci or 1]] or p.Color
      p.Material=PMATENUM[PMATS[d.mi or 1]] or p.Material
      p.Transparency=math.clamp((d.tr or 0)/100,0,1)
    end
  elseif d.op=="d" then
    local p=NM_PARTS[id]
    if p then pcall(function() p:Destroy() end) end
    NM_PARTS[id]=nil
  elseif d.op=="c" then
    PartFolder():ClearAllChildren() NM_PARTS={} NM_ID_BY_PART={}
  end
end
function NM_OnMsg(m)
  if not m or m.from==NM_ID then return end
  NM_RECV=NM_RECV+1
  NM_USERS[tostring(m.name)]={disp=m.disp,t=tick()}
  if m.kind=="C" then
    if NM_AddChat then pcall(NM_AddChat,m.name,m.disp,tostring(m.data and m.data.t)) end
  elseif m.kind=="B" then
    pcall(ApplyBuild,m.data)
  end
end
task.spawn(function()
  task.wait(1)
  while Alive() do
    if NM_Ready() then
      NM_STATUS="relay"
      pcall(function()
        local res=NM_HTTP({Url=NM_Url().."?room="..NM_RELAY_ROOM.."&after="..NM_SEQ,Method="GET"})
        local body=res and (res.Body or res.body)
        if body then
          local d=Http:JSONDecode(body)
          for _,m in ipairs(d.msgs or {}) do
            if (m.seq or 0)>NM_SEQ then NM_SEQ=m.seq end
            NM_OnMsg(m)
          end
        end
      end)
    else NM_STATUS=NM_HTTP and "off" or "no-http" end
    task.wait(0.6)
  end
end)
task.spawn(function()
  task.wait(2)
  while Alive() do
    if _G.XenoV5.BroadcastPresence then NM_Post("H",{v=SCRIPT_VERSION}) end
    task.wait(15)
  end
end)
function IsUser(p)
  local e=p and NM_USERS[p.Name]
  return e~=nil and tick()-e.t<60
end
lastBuilt=nil
function SpawnPartAt(pos)
  if not Alive() then return end
  if not _G.XenoV5.PartBuilder then Notify("NORMALNIY","Builder OFF",1.5) return end
  local sz=math.clamp(_G.XenoV5.PartSize or 4,1,20)
  NM_PART_N=NM_PART_N+1
  local id=tostring(player.UserId%100000).."_"..NM_PART_N
  local d={op="s",id=id,x=pos.X,y=pos.Y+sz/2,z=pos.Z,sz=sz,
    ti=Idx(PTYPES,_G.XenoV5.PartType or "Block"),
    ci=Idx(PCOLORS,_G.XenoV5.PartColor or "Red"),
    mi=Idx(PMATS,_G.XenoV5.PartMaterial or "Plastic"),
    tr=math.clamp(_G.XenoV5.PartTransparency or 0,0,100),
    an=(_G.XenoV5.PartAnchored~=false) and 1 or 0,
    co=(_G.XenoV5.PartCollide~=false) and 1 or 0}
  lastBuilt=MakePart(d)
  if _G.XenoV5.SharedBuilder then NM_Post("B",d) end
  return lastBuilt
end
function EditPart(mode)
  if not Alive() or not _G.XenoV5.PartBuilder then return end
  if not lastBuilt or not lastBuilt.Parent then Notify("NORMALNIY","No last part",1.5) return end
  local id=NM_ID_BY_PART[lastBuilt]
  if not id then return end
  if mode=="grow" or mode=="shrink" then
    local m=(mode=="grow") and 1.25 or 0.8
    local ns=lastBuilt.Size*m
    lastBuilt.Size=Vector3.new(math.clamp(ns.X,.5,60),math.clamp(ns.Y,.5,60),math.clamp(ns.Z,.5,60))
    if _G.XenoV5.SharedBuilder then NM_Post("B",{op=(mode=="grow") and "g" or "k",id=id}) end
  elseif mode=="paint" then
    local ci=Idx(PCOLORS,_G.XenoV5.PartColor or "Red")
    local mi=Idx(PMATS,_G.XenoV5.PartMaterial or "Plastic")
    local tr=math.clamp(_G.XenoV5.PartTransparency or 0,0,100)
    lastBuilt.Color=PCOLOR3[PCOLORS[ci]]
    lastBuilt.Material=PMATENUM[PMATS[mi]]
    lastBuilt.Transparency=tr/100
    if _G.XenoV5.SharedBuilder then NM_Post("B",{op="p",id=id,ci=ci,mi=mi,tr=tr}) end
  elseif mode=="delete" then
    lastBuilt:Destroy() NM_PARTS[id]=nil
    if _G.XenoV5.SharedBuilder then NM_Post("B",{op="d",id=id}) end
    lastBuilt=nil
  end
end
function ClearParts()
  if not Alive() then return end
  PartFolder():ClearAllChildren()
  NM_PARTS={} NM_ID_BY_PART={} lastBuilt=nil
  if _G.XenoV5.SharedBuilder then NM_Post("B",{op="c"}) end
end

-- [FAKE KNIFE]
fakeTool,fakeAnim,fakeTrack=nil,nil,nil
foundAnims={}
shoulder,shoulderC0=nil,nil
function FindAnims()
  local list,seen={},{}
  local roots={RepS}
  for _,p in pairs(Players:GetPlayers()) do
    if p.Character then table.insert(roots,p.Character) end
    local bp=p:FindFirstChild("Backpack")
    if bp then table.insert(roots,bp) end
  end
  for _,r in pairs(roots) do
    pcall(function()
      for _,d in pairs(r:GetDescendants()) do
        if d:IsA("Animation") and d.AnimationId~="" then
          local n=(d.Name.." "..(d.Parent and d.Parent.Name or "")):lower()
          if (n:find("knife") or n:find("slash") or n:find("swing") or n:find("stab")
            or n:find("attack")) and not seen[d.AnimationId] then
            seen[d.AnimationId]=true
            table.insert(list,{name=d.Name,id=d.AnimationId})
          end
        end
      end
    end)
  end
  foundAnims=list
  return list
end
function Swing()
  local c=player.Character
  local h=c and c:FindFirstChildOfClass("Humanoid")
  if not h then return end
  local an=h:FindFirstChildOfClass("Animator")
  if not an then an=Instance.new("Animator") an.Parent=h end
  local id=tostring(_G.XenoV5.FakeKnifeAnim or "")
  if id=="" then
    if #foundAnims==0 then FindAnims() end
    if foundAnims[1] then id=foundAnims[1].id end
  end
  if id=="" then return end
  if not fakeAnim then fakeAnim=Instance.new("Animation") end
  if fakeAnim.AnimationId~=id then
    fakeAnim.AnimationId=id
    if fakeTrack then pcall(function() fakeTrack:Stop() end) end
    fakeTrack=nil
  end
  if not fakeTrack then
    local ok,t=pcall(function() return an:LoadAnimation(fakeAnim) end)
    if ok then fakeTrack=t end
  end
  if fakeTrack then
    fakeTrack.Priority=Enum.AnimationPriority.Action
    fakeTrack.Looped=false
    fakeTrack:Play(0.05,1,1)
  end
end
function CollectFake()
  local out={}
  for _,ct in ipairs({player.Character,player:FindFirstChild("Backpack"),player:FindFirstChild("StarterGear")}) do
    if ct then
      for _,t in pairs(ct:GetChildren()) do
        if t:IsA("Tool") and IsFake(t) then table.insert(out,t) end
      end
    end
  end
  return out
end
function HookFake(t)
  local ok,h=pcall(function() return t:GetAttribute("NormalniyHooked") end)
  if ok and h then return end
  pcall(function() t:SetAttribute("NormalniyHooked",true) end)
  t.Activated:Connect(function() if Alive() then Swing() end end)
end
function GiveFake(state)
  local ex=CollectFake()
  if not state then
    for _,t in ipairs(ex) do pcall(function() t:Destroy() end) end
    fakeTool=nil
    if fakeTrack then pcall(function() fakeTrack:Stop() end) end
    fakeTrack=nil
    return
  end
  local keep
  for _,t in ipairs(ex) do
    if not keep then keep=t else pcall(function() t:Destroy() end) end
  end
  local want=tostring(_G.XenoV5.FakeKnifeName or "Knife")
  if keep and keep.Parent then
    if keep.Name~=want then pcall(function() keep.Name=want end) end
    HookFake(keep) fakeTool=keep return
  end
  local t=Instance.new("Tool")
  t.Name=want t.CanBeDropped=false t.ToolTip="Fake Knife"
  pcall(function() t:SetAttribute("NormalniyFake",true) end)
  if _G.XenoV5.FakeKnifeHold then
    t.RequiresHandle=true
    local h=Instance.new("Part")
    h.Name="Handle" h.Size=Vector3.new(0.2,0.2,0.2)
    h.Transparency=1 h.CanCollide=false h.Massless=true h.Parent=t
  else t.RequiresHandle=false end
  HookFake(t)
  t.Parent=player:FindFirstChild("Backpack") or player.Character
  fakeTool=t
end
function UnequipFake()
  pcall(function()
    local c=player.Character
    if c and fakeTool and fakeTool.Parent==c then
      local h=c:FindFirstChildOfClass("Humanoid")
      if h then h:UnequipTools() end
    end
  end)
end
function ArmPose()
  local c=player.Character
  local eq=fakeTool and c and fakeTool.Parent==c
  local want=_G.XenoV5.FakeKnife and _G.XenoV5.FakeKnifeStraight and eq
  if want then
    if not shoulder or not shoulder.Parent then
      local torso=c and c:FindFirstChild("Torso")
      shoulder=torso and torso:FindFirstChild("Right Shoulder")
      if not shoulder then
        local rua=c and c:FindFirstChild("RightUpperArm")
        shoulder=rua and rua:FindFirstChild("RightShoulder")
      end
      if shoulder then shoulderC0=shoulder.C0 end
    end
    if shoulder and shoulderC0 then
      shoulder.C0=shoulderC0*CFrame.Angles(
        math.rad(_G.XenoV5.ArmPitch or -90),
        math.rad(_G.XenoV5.ArmYaw or 0),
        math.rad(_G.XenoV5.ArmRoll or 0))
    end
  else
    if shoulder and shoulder.Parent and shoulderC0 then
      pcall(function() shoulder.C0=shoulderC0 end)
    end
    shoulder=nil shoulderC0=nil
  end
end
task.spawn(function()
  while Alive() do task.wait(0.6) pcall(function() GiveFake(_G.XenoV5.FakeKnife==true) end) end
end)
task.spawn(function()
  while Alive() do
    task.wait(0.55)
    pcall(function()
      if not _G.XenoV5.FakeKnife or not _G.XenoV5.FakeKnifeAuto then return end
      local c=player.Character
      if c and fakeTool and fakeTool.Parent==c then Swing() end
    end)
  end
end)

-- [THREAT]
thLast,thLunge,thStatus=0,0,"off"
function ThreatTarget()
  local n=tostring(_G.XenoV5.ThreatTarget or "")
  if n=="" then return nil end
  for _,p in pairs(Players:GetPlayers()) do if p.Name==n then return p end end
end
function HandleThreat()
  if not _G.XenoV5.ThreatOn then thStatus="off" return false end
  local t=ThreatTarget()
  if not t then thStatus="pick target" return false end
  if Shielded(t) then
    thStatus="whitelist" _G.XenoV5.ThreatOn=false ToggleVis("ThreatOn",false) return false
  end
  if not CharAlive(player.Character) then thStatus="dead" return false end
  if not CharAlive(t.Character) then thStatus="target dead" return false end
  local mr=player.Character:FindFirstChild("HumanoidRootPart")
  local tr=t.Character:FindFirstChild("HumanoidRootPart")
  if not mr or not tr then return false end
  local now=tick()
  local rate=math.clamp(_G.XenoV5.ThreatRate or 0.7,0.2,3)
  if now-thLast>=rate then thLast=now thLunge=now+0.16 Swing() end
  local stand=math.clamp(_G.XenoV5.ThreatDist or 3,2,10)
  local d=(now<thLunge) and math.max(1.6,stand*0.55) or stand
  local goal=tr.CFrame*CFrame.new(0,0,d)
  mr.CFrame=mr.CFrame:Lerp(CFrame.lookAt(goal.Position,tr.Position),
    math.clamp((_G.XenoV5.ThreatFollow or 45)/100,0.06,0.6))
  mr.AssemblyLinearVelocity=Vector3.new(0,mr.AssemblyLinearVelocity.Y,0)
  if _G.XenoV5.ThreatCam and camera then
    camera.CFrame=camera.CFrame:Lerp(CFrame.lookAt(camera.CFrame.Position,tr.Position),0.15)
  end
  thStatus="behind "..t.DisplayName
  return true
end

-- [NEW YEAR]
nyFolder,nySnow,nyGarland,nyGrad,nyUi,nyTree=nil,nil,nil,nil,nil,nil
nyBulbs,nyFlakes={},{}
function RemoveNY()
  for _,o in ipairs({nyFolder,nyGarland,nyUi,nyTree}) do
    if o then pcall(function() o:Destroy() end) end
  end
  if nyGrad then pcall(function() nyGrad:Destroy() end) end
  nyFolder,nySnow,nyGarland,nyGrad,nyUi,nyTree=nil,nil,nil,nil,nil,nil
  nyBulbs={} nyFlakes={}
  stroke.Thickness=2
end
function ApplyNY()
  RemoveNY()
  if not NYOn() then return end
  nyFolder=Instance.new("Folder") nyFolder.Name="NormalniyNewYear" nyFolder.Parent=workspace
  nySnow=Instance.new("Part")
  nySnow.Size=Vector3.new(160,1,160) nySnow.Transparency=1
  nySnow.Anchored=true nySnow.CanCollide=false nySnow.CanQuery=false
  nySnow.Parent=nyFolder
  for _,tex in ipairs({SNOW_TEX2,SNOW_TEX}) do
    local e=Instance.new("ParticleEmitter")
    e.Texture=tex
    e.Color=ColorSequence.new(Color3.fromRGB(240,248,255))
    e.Size=NumberSequence.new(0.35,0.2)
    e.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0.1),
      NumberSequenceKeypoint.new(0.8,0.35),NumberSequenceKeypoint.new(1,1)})
    e.Lifetime=NumberRange.new(8,12) e.Rate=90
    e.Speed=NumberRange.new(0,1)
    e.Acceleration=Vector3.new(1.5,-7,0.8) e.Drag=1.8
    e.Rotation=NumberRange.new(0,360) e.RotSpeed=NumberRange.new(-50,50)
    e.EmissionDirection=Enum.NormalId.Bottom
    e.SpreadAngle=Vector2.new(180,180)
    e.LightEmission=0.45 e.LightInfluence=0
    e.Parent=nySnow
  end
  nyGarland=Instance.new("Frame",main)
  nyGarland.Size=UDim2.new(1,-20,0,8) nyGarland.Position=UDim2.new(0,10,0,34)
  nyGarland.BackgroundTransparency=1 nyGarland.ZIndex=5
  local gl=Instance.new("UIListLayout",nyGarland)
  gl.FillDirection=Enum.FillDirection.Horizontal
  gl.HorizontalAlignment=Enum.HorizontalAlignment.Center
  gl.Padding=UDim.new(0,11) gl.SortOrder=Enum.SortOrder.LayoutOrder
  for i=1,22 do
    local b=Instance.new("Frame",nyGarland)
    b.LayoutOrder=i b.Size=UDim2.new(0,7,0,7) b.BorderSizePixel=0 b.ZIndex=5
    local m=i%3
    b.BackgroundColor3=(m==0) and Color3.fromRGB(255,55,55)
      or (m==1) and Color3.fromRGB(55,255,110) or Color3.fromRGB(255,215,70)
    Instance.new("UICorner",b).CornerRadius=UDim.new(1,0)
    table.insert(nyBulbs,b)
  end
  task.spawn(function()
    local ph=0
    while Alive() and nyGarland and nyGarland.Parent do
      ph=ph+1
      for i,b in ipairs(nyBulbs) do
        if b.Parent then
          local on=((i+ph)%3)~=0
          Tween:Create(b,TweenInfo.new(0.4),{BackgroundTransparency=on and 0 or 0.7}):Play()
        end
      end
      task.wait(0.45)
    end
  end)
  nyUi=Instance.new("Frame",main)
  nyUi.Size=UDim2.new(1,0,1,0) nyUi.BackgroundTransparency=1
  nyUi.ClipsDescendants=true nyUi.ZIndex=9 nyUi.Active=false
  for i=1,22 do
    local f=Instance.new("ImageLabel",nyUi)
    f.BackgroundTransparency=1
    f.Image=(i%2==0) and SNOW_TEX or SNOW_TEX2
    f.ImageColor3=Color3.fromRGB(238,247,255)
    f.ImageTransparency=0.15+math.random()*0.35
    f.ScaleType=Enum.ScaleType.Fit
    local sz=math.random(11,20)
    f.Size=UDim2.new(0,sz,0,sz) f.ZIndex=9 f.Rotation=math.random(0,360)
    table.insert(nyFlakes,{g=f,x=math.random(),y=math.random(),
      s=0.03+math.random()*0.07,d=(math.random()-0.5)*0.02,r=(math.random()-0.5)*40})
  end
  task.spawn(function()
    local last=tick()
    while Alive() and nyUi and nyUi.Parent do
      local now=tick() local dt=math.min(now-last,0.1) last=now
      for _,fl in ipairs(nyFlakes) do
        if fl.g.Parent then
          fl.y=fl.y+fl.s*dt fl.x=fl.x+fl.d*dt
          if fl.y>1.05 then fl.y=-0.05 fl.x=math.random() end
          if fl.x<-0.05 then fl.x=1.05 elseif fl.x>1.05 then fl.x=-0.05 end
          fl.g.Position=UDim2.new(fl.x,0,fl.y,0)
          fl.g.Rotation=fl.g.Rotation+fl.r*dt
        end
      end
      task.wait(0.03)
    end
  end)
  nyTree=Instance.new("Frame",main)
  nyTree.Size=UDim2.new(0,150,0,118) nyTree.Position=UDim2.new(0,5,1,-124)
  nyTree.BackgroundTransparency=1 nyTree.ZIndex=7 nyTree.Active=false
  local glow=Instance.new("Frame",nyTree)
  glow.Size=UDim2.new(0,118,0,106) glow.Position=UDim2.new(0.5,-59,0,8)
  glow.BackgroundColor3=Color3.fromRGB(80,255,150)
  glow.BackgroundTransparency=0.88 glow.BorderSizePixel=0 glow.ZIndex=7
  Instance.new("UICorner",glow).CornerRadius=UDim.new(1,0)
  local img=Instance.new("ImageLabel",nyTree)
  img.BackgroundTransparency=1 img.Image=TREE_TEX
  img.ScaleType=Enum.ScaleType.Fit
  img.Size=UDim2.new(0,104,0,104) img.Position=UDim2.new(0.5,-52,0,8) img.ZIndex=8
  task.spawn(function()
    local ph=0
    while Alive() and nyTree and nyTree.Parent do
      ph=ph+1 local soft=(ph%2==0)
      Tween:Create(glow,TweenInfo.new(1.2),{BackgroundTransparency=soft and 0.93 or 0.8}):Play()
      Tween:Create(img,TweenInfo.new(1.2),{ImageTransparency=soft and 0.06 or 0}):Play()
      task.wait(1.25)
    end
  end)
  nyGrad=Instance.new("UIGradient",stroke)
  nyGrad.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,Color3.fromRGB(255,55,55)),
    ColorSequenceKeypoint.new(0.5,Color3.new(1,1,1)),
    ColorSequenceKeypoint.new(1,Color3.fromRGB(55,255,110))})
  task.spawn(function()
    while Alive() and nyGrad and nyGrad.Parent do
      nyGrad.Rotation=(nyGrad.Rotation+2)%360
      task.wait(0.05)
    end
  end)
end

-- =========================================================
-- [TABS]
-- =========================================================
local tabVis=CreateTab("t_vis","👁️")
local tabCom=CreateTab("t_com","⚔️")
local tabThr=CreateTab("t_thr","🔪")
local tabMov=CreateTab("t_mov","🏃")
local tabWor=CreateTab("t_wor","🌍")
local tabMis=CreateTab("t_mis","⚡")
local tabShi=CreateTab("t_shi","🛡️")
local tabSys=CreateTab("t_sys","⚙️")
local tabChat=CreateTab("t_chat","💬")
local tabBui=CreateTab("t_bui","🏗️")
local tabVote=CreateTab("t_vote","🗳️")
local tabLog=CreateTab("t_log","🧾")
local tabInj=CreateTab("t_inj","💉")
pages[1].Page.Visible=true
TabColors()

CreateSection(tabVis,"s_pl")
CreateToggle(tabVis,"Murderer ESP","ESP_Murderer")
CreateToggle(tabVis,"Sheriff ESP","ESP_Sheriff")
CreateToggle(tabVis,"Innocent ESP","ESP_Innocent")
CreateToggle(tabVis,"Chams","Chams")
CreateToggle(tabVis,"Tracers","Tracers")
CreateToggle(tabVis,"Expand Hitboxes","HitboxExpander")
CreateSection(tabVis,"s_it")
CreateToggle(tabVis,"Gun ESP","ESP_Gun",function(s)
  if s then
    if cachedGun then GunESP(cachedGun) else local d=FindAny("GunDrop",1) if d then SetGun(d) end end
  else
    for _,v in pairs(workspace:GetDescendants()) do
      if v.Name=="GunESP_Highlight" or v.Name=="GunESP_Text" then pcall(function() v:Destroy() end) end
    end
  end
end)
CreateSection(tabVis,"s_env")
CreateToggle(tabVis,"Fullbright","Fullbright",function(s)
  if s then Lighting.Ambient=Color3.new(1,1,1) Lighting.Brightness=2
  else Lighting.Ambient=origAmb Lighting.Brightness=origBri end
  if _G.XenoV5.RealisticShaders then ApplyShaders() end
end)
CreateToggle(tabVis,"Always Day","AlwaysDay")
CreateToggle(tabVis,"Always Night","AlwaysNight")
CreateToggle(tabVis,"Shaders","RealisticShaders",function(s)
  if s then ApplyShaders() else RemoveShaders() end
end)
CreateDropdown(tabVis,"Shader preset","ShaderPreset",PRESET_LIST,"Sunrise",function()
  if _G.XenoV5.RealisticShaders then ApplyShaders() end
end)
CreateSlider(tabVis,"Shader intensity","ShaderIntensity",0.1,2,1,1,function()
  if _G.XenoV5.RealisticShaders then ApplyShaders() end
end)
CreateSlider(tabVis,"FOV","FOV",70,120,70,0)

CreateSection(tabCom,"s_mur")
CreateToggle(tabCom,"Kill Aura","MurdererAura")
CreateSlider(tabCom,"Aura range","KillAuraRange",1,100,20,0)
CreateToggle(tabCom,"Fling Sheriff (loop)","FlingSheriff")
CreateButton(tabCom,"Fling Sheriff (1x)",function() OneFling(FindRole("Sheriff")) end)
CreateSection(tabCom,"s_she")
CreateToggle(tabCom,"Gun Aimbot","GunAimbot")
CreateSlider(tabCom,"Aim sharpness","AimbotSmooth",1,10,10,0)
CreateSlider(tabCom,"Aim FOV","AimbotFOV",30,360,360,0)
CreateToggle(tabCom,"Auto Shoot","AutoShoot")
CreateToggle(tabCom,"TP To Murder","SheriffAutoKill")
CreateToggle(tabCom,"Fling Murderer (loop)","FlingMurderer")
CreateButton(tabCom,"Fling Murderer (1x)",function() OneFling(FindRole("Murderer")) end)
CreateSection(tabCom,"s_gen")
CreateToggle(tabCom,"Fling ALL","Fling")
CreateDropdown(tabCom,"Fling direction","FlingDirection",{"Down","Up","Side"},"Down")
CreateSlider(tabCom,"Fling speed","FlingSpeed",50,2000,500,0)
CreateToggle(tabCom,"Fling Murderer if died","FlingMurdererIfDied")
CreateToggle(tabCom,"Auto Grab Gun","AutoGrabGun")
CreateButton(tabCom,"TP to dropped gun",function()
  if AmMurderer() then Notify("NORMALNIY","You are Murderer",2) return end
  local c=player.Character
  local r=c and c:FindFirstChild("HumanoidRootPart")
  if not r then return end
  local g=GunBase(cachedGun or FindAny("GunDrop",1))
  if not g then Notify("NORMALNIY","No gun",2) return end
  UnequipFake()
  local old=r.CFrame
  r.CFrame=g.CFrame+Vector3.new(0,2,0)
  task.wait(0.4)
  r.CFrame=old
end)

local thInfo
CreateSection(tabThr,"s_thr")
CreateToggle(tabThr,"THREAT MODE","ThreatOn",function(s)
  if s then
    local t=ThreatTarget()
    if not t or Shielded(t) then
      _G.XenoV5.ThreatOn=false ToggleVis("ThreatOn",false)
      Notify("NORMALNIY","Pick target / whitelist",3)
    end
  end
end)
CreateToggle(tabThr,"Camera on target","ThreatCam")
CreateSlider(tabThr,"Distance behind","ThreatDist",2,10,3,0)
CreateSlider(tabThr,"Attack rate (s)","ThreatRate",0.25,2,0.7,2)
CreateSlider(tabThr,"Follow speed","ThreatFollow",10,100,45,0)
thInfo=CreateInfo(tabThr,26,true)
CreateButton(tabThr,"Swing now",function() Swing() end)
CreateButton(tabThr,"Find animation",function()
  local l=FindAnims()
  if #l==0 then Notify("NORMALNIY","No anims",3) return end
  _G.XenoV5.FakeKnifeAnim=l[1].id RequestSave()
  Notify("NORMALNIY",l[1].name,4)
end)
CreateSection(tabThr,"s_tgt")
local thList=CreateList(tabThr)
RefreshThreat=function()
  if not Alive() or not thList.Parent then return end
  for _,c in pairs(thList:GetChildren()) do if c:IsA("Frame") then c:Destroy() end end
  local n=0
  for _,p in pairs(Players:GetPlayers()) do
    if p~=player then
      n=n+1
      local row=Instance.new("Frame",thList)
      row.LayoutOrder=n row.Size=UDim2.new(1,0,0,40)
      row.BackgroundColor3=Color3.fromRGB(22,22,22)
      row.BackgroundTransparency=0.05 row.BorderSizePixel=0
      Instance.new("UICorner",row).CornerRadius=UDim.new(0,6)
      Avatar(row,p.UserId,30,6,5)
      local tag=(Shielded(p) and " 🛡" or "")..(IsUser(p) and " 🧩" or "")
      NameBlock(row,p.DisplayName..tag,p.Name,42,170)
      local sel=_G.XenoV5.ThreatTarget==p.Name
      local b=Instance.new("TextButton",row)
      b.Size=UDim2.new(0,100,0,24) b.Position=UDim2.new(1,-110,0.5,-12)
      b.BackgroundColor3=sel and Accent() or Color3.fromRGB(45,45,45)
      b.Text=sel and T("selected") or T("select")
      b.TextColor3=sel and Color3.new(0,0,0) or Color3.new(1,1,1)
      b.Font=Enum.Font.GothamBold b.TextSize=10 b.BorderSizePixel=0
      Instance.new("UICorner",b).CornerRadius=UDim.new(0,5)
      b.MouseButton1Click:Connect(function()
        if not Alive() then return end
        if Shielded(p) then Notify("NORMALNIY","WHITELIST",2) return end
        _G.XenoV5.ThreatTarget=p.Name RequestSave()
        if RefreshThreat then pcall(RefreshThreat) end
      end)
    end
  end
end

CreateSection(tabMov,"s_spd")
CreateToggle(tabMov,"Speed Hack","SpeedHack",function(s)
  if not s then
    local c=player.Character
    local h=c and c:FindFirstChildOfClass("Humanoid")
    if h then h.WalkSpeed=16 end
  end
end)
CreateSlider(tabMov,"Speed","SpeedValue",16,100,25,0)
CreateToggle(tabMov,"Fly","Fly")
CreateSlider(tabMov,"Fly speed","FlySpeed",10,200,50,0)
CreateSection(tabMov,"s_mod")
CreateToggle(tabMov,"Infinite Jump","InfJump")
CreateToggle(tabMov,"nocl","Noclip")
CreateToggle(tabMov,"nfull","NoclipFull")
CreateDropdown(tabMov,"nkey","NoclipKey",{"V","C","X","B","LeftAlt","LeftControl","None"},"V")
CreateToggle(tabMov,"Ctrl + Click TP","CtrlClickTP")
CreateToggle(tabMov,"Anti-Fling","AntiFling")

local farmInfo
CreateSection(tabWor,"s_farm")
CreateToggle(tabWor,"Auto Farm Coins","AutoFarmCoins")
CreateSlider(tabWor,"Farm speed","AutoFarmSpeed",20,300,120,0)
CreateSlider(tabWor,"Dwell on coin (s)","CoinDwell",0,1.5,0.05,2)
CreateSlider(tabWor,"Max time per coin","CoinTimeout",0.3,5,1.2,2)
farmInfo=CreateInfo(tabWor,26,true)
CreateSection(tabWor,"s_map")
CreateToggle(tabWor,"Remove Doors","RemoveDoors")
CreateToggle(tabWor,"Walk on Water","WaterWalk")
CreateButton(tabWor,"TP to Lobby",function() TPSpawns("lobby") end)
CreateButton(tabWor,"TP to Map",function() TPSpawns("map") end)

CreateSection(tabMis,"s_troll")
CreateToggle(tabMis,"Spinbot","Spin")
CreateSlider(tabMis,"Spin speed","SpinSpeed",1,120,30,0)
CreateToggle(tabMis,"Tornado","Tornado")
CreateSlider(tabMis,"Tornado intensity","TornadoIntensity",0.1,3,1,1)
CreateSlider(tabMis,"Tornado radius","TornadoRadius",5,50,15,0)
CreateToggle(tabMis,"Fake Lag","FakeLag")
CreateSlider(tabMis,"Fake lag intensity","FakeLagIntensity",0.1,1,0.3,2)
CreateToggle(tabMis,"Chat Spammer","ChatSpam")

local wlInfo,wlList
CreateSection(tabShi,"s_wl")
CreateTextBox(tabShi,"Names / ID","WhitelistNames","Friend1, 123456789")
CreateToggle(tabShi,"Show shielded in ESP","WhitelistShowESP")
wlInfo=CreateInfo(tabShi,40)
CreateButton(tabShi,"clear",function()
  _G.XenoV5.WhitelistNames="" RebuildWL() RequestSave()
  if RefreshWL then pcall(RefreshWL) end
  if RefreshThreat then pcall(RefreshThreat) end
end)
CreateSection(tabShi,"s_srv")
wlList=CreateList(tabShi)
RefreshWL=function()
  if not Alive() then return end
  RebuildWL()
  if wlInfo and wlInfo.Parent then
    local l=WLEntries()
    wlInfo.Text="SHIELDED: "..#l..(#l>0 and ("\n"..table.concat(l,", ")) or "")
  end
  if not wlList.Parent then return end
  for _,c in pairs(wlList:GetChildren()) do if c:IsA("Frame") then c:Destroy() end end
  local n=0
  for _,p in pairs(Players:GetPlayers()) do
    if p~=player then
      n=n+1
      local row=Instance.new("Frame",wlList)
      row.LayoutOrder=n row.Size=UDim2.new(1,0,0,42)
      row.BackgroundColor3=Color3.fromRGB(22,22,22)
      row.BackgroundTransparency=0.05 row.BorderSizePixel=0
      Instance.new("UICorner",row).CornerRadius=UDim.new(0,6)
      Avatar(row,p.UserId,32,6,5)
      NameBlock(row,p.DisplayName..(IsUser(p) and " 🧩" or ""),p.Name,44,165)
      local st=Shielded(p)
      local b=Instance.new("TextButton",row)
      b.Size=UDim2.new(0,100,0,24) b.Position=UDim2.new(1,-110,0.5,-12)
      b.BackgroundColor3=st and Accent() or Color3.fromRGB(45,45,45)
      b.Text=st and T("protected") or T("protect")
      b.TextColor3=st and Color3.new(0,0,0) or Color3.new(1,1,1)
      b.Font=Enum.Font.GothamBold b.TextSize=10 b.BorderSizePixel=0
      Instance.new("UICorner",b).CornerRadius=UDim.new(0,5)
      b.MouseButton1Click:Connect(function()
        if Alive() then SetWL(p,not Shielded(p)) end
      end)
    end
  end
end
Players.PlayerAdded:Connect(function()
  task.wait(0.5)
  if RefreshWL then pcall(RefreshWL) end
  if RefreshThreat then pcall(RefreshThreat) end
end)
Players.PlayerRemoving:Connect(function(p)
  NM_USERS[p.Name]=nil
  if _G.XenoV5.ThreatTarget==p.Name then
    _G.XenoV5.ThreatOn=false ToggleVis("ThreatOn",false)
  end
  task.wait(0.2)
  if RefreshWL then pcall(RefreshWL) end
  if RefreshThreat then pcall(RefreshThreat) end
end)

local netInfo,usersInfo
CreateSection(tabSys,"s_if")
CreateDropdown(tabSys,"lang","Language",LANGS,"English",function()
  ApplyLang() TabColors()
  if RefreshWL then pcall(RefreshWL) end
  if RefreshThreat then pcall(RefreshThreat) end
  if RefreshUsers then pcall(RefreshUsers) end
end)
CreateDropdown(tabSys,"accent","AccentColor",{"Green","Blue","Red","Purple","Orange","Cyan","Pink"},
  "Green",function() ApplyAccent() end)
CreateSlider(tabSys,"scale","UIScale",80,130,100,0,function() ApplyScale() end)
CreateSlider(tabSys,"opac","UIOpacity",10,100,95,0,function() ApplyOpacity() end)
CreateToggle(tabSys,"blur","MenuBlur",function(s) ApplyBlur(s) end)
CreateToggle(tabSys,"notif","Notifications")
CreateSection(tabSys,"s_net")
CreateToggle(tabSys,"relay","UseRelay")
CreateToggle(tabSys,"shared","SharedBuilder")
CreateToggle(tabSys,"broad","BroadcastPresence")
netInfo=CreateInfo(tabSys,40)
CreateSection(tabSys,"s_sys")
MenuKeyRow(tabSys)
CreateDropdown(tabSys,"season","SeasonMode",{"Normal","NewYear"},"Normal",function(v)
  lobbyCache={t=0,i=nil,s=nil} findCache={}
  if v~="NewYear" then voteView="Maps" end
  ApplyNY() ApplyLang() TabColors()
end)
CreateToggle(tabSys,"nydec","NewYearDecor",function() ApplyNY() ApplyLang() TabColors() end)
CreateToggle(tabSys,"debug","DebugMode",function() ApplyDbg() end)
CreateToggle(tabSys,"saves","SaveSettings",function(s)
  pcall(function() if writefile then writefile(SAVE_TOGGLE,s and "true" or "false") end end)
  if s then SaveSettings(true) end
end)
CreateToggle(tabSys,"afk","AntiAFK")
CreateButton(tabSys,"wipe",function()
  WipeSaves()
  for k,v in pairs(defaults) do _G.XenoV5[k]=Copy(v) end
  _G.XenoV5.SaveSettings=initSave
  RebuildWL() ApplyNY() ApplyLang() ApplyDbg() UpdateMenuBtn()
  for _,d in pairs(toggleReg) do ToggleVis(d.flag,_G.XenoV5[d.flag]) end
  for _,s in pairs(sliderReg) do s.upd() end
  for _,d in pairs(dropReg) do d.refresh() end
  ApplyAccent() ApplyOpacity() ApplyScale() ApplyBlur(_G.XenoV5.MenuBlur)
  if _G.XenoV5.RealisticShaders then ApplyShaders() end
  if RefreshWL then pcall(RefreshWL) end
end)
CreateSection(tabSys,"s_usr")
usersInfo=CreateInfo(tabSys,70)
RefreshUsers=function()
  if not Alive() then return end
  if usersInfo and usersInfo.Parent then
    local n={}
    for _,p in pairs(Players:GetPlayers()) do
      if p~=player and IsUser(p) then table.insert(n,"🧩 "..p.DisplayName.." (@"..p.Name..")") end
    end
    usersInfo.Text="SCRIPT USERS: "..#n..(#n>0 and ("\n"..table.concat(n,"\n")) or ("  "..T("nouser")))
  end
  if netInfo and netInfo.Parent then
    netInfo.Text=string.format("net=%s http=%s\nsent=%d recv=%d seq=%d room=%s",
      NM_STATUS,tostring(NM_HTTP~=nil),NM_SENT,NM_RECV,NM_SEQ,NM_RELAY_ROOM)
  end
end
task.spawn(function()
  while Alive() do task.wait(1) if RefreshUsers then pcall(RefreshUsers) end end
end)

local chatBox,chatInput
CreateSection(tabChat,"s_chat")
do
  local host=Host(tabChat)
  chatBox=Instance.new("ScrollingFrame",host)
  chatBox.LayoutOrder=NextOrder(host)
  chatBox.Size=UDim2.new(1,0,0,250)
  chatBox.BackgroundColor3=Color3.fromRGB(16,16,16)
  chatBox.BackgroundTransparency=0.05
  chatBox.BorderSizePixel=0
  chatBox.ScrollBarThickness=4
  chatBox.ScrollBarImageColor3=Accent()
  chatBox.CanvasSize=UDim2.new(0,0,0,0)
  pcall(function() chatBox.AutomaticCanvasSize=Enum.AutomaticSize.Y end)
  Instance.new("UICorner",chatBox).CornerRadius=UDim.new(0,6)
  RegA(chatBox,"ScrollBarImageColor3") RegB(chatBox,0.05)
  local l=Instance.new("UIListLayout",chatBox)
  l.Padding=UDim.new(0,6) l.SortOrder=Enum.SortOrder.LayoutOrder
  local p=Instance.new("UIPadding",chatBox)
  p.PaddingTop=UDim.new(0,6) p.PaddingLeft=UDim.new(0,6) p.PaddingRight=UDim.new(0,8)
end
NM_AddChat=function(name,disp,text)
  if not Alive() or not chatBox or not chatBox.Parent then return end
  NM_CHAT_N=NM_CHAT_N+1
  local row=Instance.new("Frame",chatBox)
  row.LayoutOrder=NM_CHAT_N row.Size=UDim2.new(1,-6,0,54)
  row.BackgroundColor3=Color3.fromRGB(26,26,26)
  row.BackgroundTransparency=0.05 row.BorderSizePixel=0
  Instance.new("UICorner",row).CornerRadius=UDim.new(0,6)
  local uid=0
  for _,p in pairs(Players:GetPlayers()) do if p.Name==name then uid=p.UserId end end
  if uid==0 and name==player.Name then uid=player.UserId end
  if uid~=0 then Avatar(row,uid,32,6,6) end
  NameBlock(row,disp or name,name,44,200)
  local b=Instance.new("TextLabel",row)
  b.Size=UDim2.new(1,-52,0,18) b.Position=UDim2.new(0,44,0,33)
  b.BackgroundTransparency=1 b.Text=text
  b.TextColor3=Color3.fromRGB(225,225,225)
  b.Font=Enum.Font.Gotham b.TextSize=11
  b.TextXAlignment=Enum.TextXAlignment.Left b.TextTruncate=Enum.TextTruncate.AtEnd
  task.defer(function()
    pcall(function() chatBox.CanvasPosition=Vector2.new(0,math.max(0,chatBox.AbsoluteCanvasSize.Y)) end)
  end)
end
do
  local host=Host(tabChat)
  local row=Instance.new("Frame",host)
  row.LayoutOrder=NextOrder(host)
  row.Size=UDim2.new(1,0,0,40) row.BackgroundTransparency=1
  chatInput=Instance.new("TextBox",row)
  chatInput.Size=UDim2.new(1,-90,1,0)
  chatInput.BackgroundColor3=Color3.fromRGB(15,15,15)
  chatInput.Text="" chatInput.TextColor3=Accent()
  chatInput.Font=Enum.Font.Gotham chatInput.TextSize=11
  chatInput.ClearTextOnFocus=false chatInput.TextXAlignment=Enum.TextXAlignment.Left
  Instance.new("UICorner",chatInput).CornerRadius=UDim.new(0,6)
  RegA(chatInput,"TextColor3")
  Loc(function() chatInput.PlaceholderText=T("chatph") end)
  chatInput.PlaceholderColor3=Color3.fromRGB(110,110,110)
  local send=Instance.new("TextButton",row)
  send.Size=UDim2.new(0,84,1,0) send.Position=UDim2.new(1,-84,0,0)
  send.BackgroundColor3=Accent() send.TextColor3=Color3.new(0,0,0)
  send.Font=Enum.Font.GothamBold send.TextSize=11
  Instance.new("UICorner",send).CornerRadius=UDim.new(0,6)
  RegA(send,"BackgroundColor3")
  Loc(function() send.Text=T("send") end)
  local function doSend()
    if not Alive() then return end
    local t=chatInput.Text
    if t=="" then return end
    chatInput.Text=""
    NM_Post("C",{t=t})
    NM_AddChat(player.Name,player.DisplayName,t)
  end
  send.MouseButton1Click:Connect(doSend)
  chatInput.FocusLost:Connect(function(e) if e then doSend() end end)
end

CreateSection(tabBui,"s_mode")
CreateToggle(tabBui,"Builder Active","PartBuilder")
CreateToggle(tabBui,"Click To Spawn","PartClickSpawn")
CreateToggle(tabBui,"Parts Collide","PartCollide")
CreateToggle(tabBui,"Parts Anchored","PartAnchored")
CreateSection(tabBui,"s_set")
CreateDropdown(tabBui,"Type","PartType",PTYPES,"Block")
CreateDropdown(tabBui,"Color","PartColor",PCOLORS,"Red")
CreateDropdown(tabBui,"Material","PartMaterial",PMATS,"Plastic")
CreateSlider(tabBui,"Size","PartSize",1,20,4,0)
CreateSlider(tabBui,"Transparency %","PartTransparency",0,100,0,0)
CreateSection(tabBui,"s_act")
CreateButton(tabBui,"Spawn At Mouse",function()
  if mouse and mouse.Hit then SpawnPartAt(mouse.Hit.Position) end
end)
CreateButton(tabBui,"Grow Last",function() EditPart("grow") end)
CreateButton(tabBui,"Shrink Last",function() EditPart("shrink") end)
CreateButton(tabBui,"Recolor Last",function() EditPart("paint") end)
CreateButton(tabBui,"Delete Last",function() EditPart("delete") end)
CreateButton(tabBui,"Clear All",ClearParts)

CreateSection(tabVote,"s_vote")
CreateToggle(tabVote,"SPAM VOTE","VoteOn")
CreateSlider(tabVote,"Delay before death","VoteDelay",0.1,3,0.35,2)
CreateTextBox(tabVote,"csvm","VoteMapsCSV","Christmas in Italy, Factory")
CreateTextBox(tabVote,"csvr","VoteModesCSV","FREEZE TAG")
voteInfo=CreateInfo(tabVote,40)
CreateButton(tabVote,"refresh",function()
  lobbyCache={t=0,i=nil,s=nil} findCache={}
  ScanVotes()
  if voteMapsAPI then voteMapsAPI.refresh() end
  if voteModesAPI then voteModesAPI.refresh() end
  Notify("NORMALNIY","Pads: "..#GetPads(),3)
end)
CreateButton(tabVote,"resetp",function()
  _G.XenoV5.VoteMapPriority={} _G.XenoV5.VoteModePriority={}
  RequestSave()
  if voteMapsAPI then voteMapsAPI.refresh() end
  if voteModesAPI then voteModesAPI.refresh() end
end)
voteMapsAPI=CreateVoteList(tabVote,"maps",
  function() return _G.XenoV5.VoteKnownMaps or {} end,
  function() return _G.XenoV5.VoteMapPriority end)
voteModesAPI=CreateVoteList(tabVote,"modes",
  function() return _G.XenoV5.VoteKnownModes or {} end,
  function() return _G.XenoV5.VoteModePriority end)
CreateSection(tabVote,"s_fk")
CreateToggle(tabVote,"Fake Knife","FakeKnife",function(s) GiveFake(s) end)
CreateToggle(tabVote,"Hold in hand","FakeKnifeHold",function()
  if fakeTool then pcall(function() fakeTool:Destroy() end) fakeTool=nil end
  GiveFake(_G.XenoV5.FakeKnife==true)
end)
CreateToggle(tabVote,"Straight arm","FakeKnifeStraight")
CreateSlider(tabVote,"Arm Pitch","ArmPitch",-180,180,-90,0)
CreateSlider(tabVote,"Arm Yaw","ArmYaw",-180,180,0,0)
CreateSlider(tabVote,"Arm Roll","ArmRoll",-180,180,0,0)
CreateToggle(tabVote,"Auto Swing","FakeKnifeAuto")
CreateDropdown(tabVote,"Tool name","FakeKnifeName",{"Knife","FakeKnife","Swing"},"Knife",function()
  GiveFake(_G.XenoV5.FakeKnife==true)
end)
CreateTextBox(tabVote,"Animation ID","FakeKnifeAnim","rbxassetid://123456")

local logBox
CreateSection(tabLog,"s_log")
do
  local host=Host(tabLog)
  logBox=Instance.new("ScrollingFrame",host)
  logBox.LayoutOrder=NextOrder(host)
  logBox.Size=UDim2.new(1,0,0,300)
  logBox.BackgroundColor3=Color3.fromRGB(12,12,12)
  logBox.BackgroundTransparency=0.05
  logBox.BorderSizePixel=0
  logBox.ScrollBarThickness=4
  logBox.ScrollBarImageColor3=Accent()
  logBox.CanvasSize=UDim2.new(0,0,0,0)
  pcall(function() logBox.AutomaticCanvasSize=Enum.AutomaticSize.Y end)
  Instance.new("UICorner",logBox).CornerRadius=UDim.new(0,6)
  RegA(logBox,"ScrollBarImageColor3") RegB(logBox,0.05)
  local l=Instance.new("UIListLayout",logBox)
  l.Padding=UDim.new(0,1) l.SortOrder=Enum.SortOrder.LayoutOrder
  local p=Instance.new("UIPadding",logBox)
  p.PaddingTop=UDim.new(0,4) p.PaddingLeft=UDim.new(0,6) p.PaddingRight=UDim.new(0,8)
end
local LOGCOL={OK=Color3.fromRGB(90,255,150),INFO=Color3.fromRGB(200,215,230),
  WARN=Color3.fromRGB(255,205,90),ERR=Color3.fromRGB(255,95,95)}
table.insert(LOG.listeners,function(e)
  if not logBox or not logBox.Parent then return end
  local t=Instance.new("TextLabel",logBox)
  t.LayoutOrder=e.id t.Size=UDim2.new(1,-8,0,13)
  t.BackgroundTransparency=1 t.Font=Enum.Font.Code t.TextSize=11
  t.TextXAlignment=Enum.TextXAlignment.Left t.TextTruncate=Enum.TextTruncate.AtEnd
  t.TextColor3=LOGCOL[e.lvl] or LOGCOL.INFO
  t.Text=e.t.." ["..e.lvl.."]["..e.cat.."] "..e.msg
  task.defer(function()
    pcall(function() logBox.CanvasPosition=Vector2.new(0,math.max(0,logBox.AbsoluteCanvasSize.Y)) end)
  end)
end)
CreateButton(tabLog,"clear",function()
  LOG.buf={} LOG.seq=0
  for _,c in pairs(logBox:GetChildren()) do if c:IsA("TextLabel") then c:Destroy() end end
  Log("INFO","LOG","cleared")
end)
CreateButton(tabLog,"copy",function()
  local l={}
  for _,e in ipairs(LOG.buf) do table.insert(l,e.t.." ["..e.lvl.."]["..e.cat.."] "..e.msg) end
  local txt=table.concat(l,"\n")
  if setclipboard then setclipboard(txt) Notify("NORMALNIY","Copied "..#l.." lines",3)
  else warn(txt) end
end)
CreateButton(tabLog,"Test error",function()
  Safe("SELFTEST",function() error("test error - log works") end)
end)

CreateSection(tabInj,"s_inj")
CreateButton(tabInj,"Inject Bot",function()
  Notify("NORMALNIY","Bot injected",3)
  Safe("INJ1",function()
    loadstring(game:HttpGet('https://raw.githubusercontent.com/doloword-hash/botscr54iptts.lua/refs/heads/main/Inject1.lua'))()
  end)
end)
CreateButton(tabInj,"Tab Teleport",function()
  Notify("NORMALNIY","Teleport injected",3)
  Safe("INJ2",function()
    loadstring(game:HttpGet('https://raw.githubusercontent.com/doloword-hash/botscr54iptts.lua/refs/heads/main/Inject2.lua'))()
  end)
end)

RebuildBindMap()
ApplyLang() ApplyScale() ApplyOpacity() ApplyAccent()
ApplyBlur(_G.XenoV5.MenuBlur==true)
ApplyNY() ApplyDbg() UpdateMenuBtn()
pcall(function() GiveFake(_G.XenoV5.FakeKnife==true) end)
pcall(RefreshWL) pcall(RefreshThreat) pcall(RefreshUsers)
Log("OK","BOOT","UI ready. Menu key: "..tostring(_G.XenoV5.MenuKey))

-- =========================================================
-- [RUNTIME]
-- =========================================================
local mdr,shf=nil,nil
local function TracerAtt(part)
  if not part then return nil end
  local a=part:FindFirstChild("XenoTracerAttachment")
  if not a then
    a=Instance.new("Attachment") a.Name="XenoTracerAttachment" a.Parent=part
  end
  return a
end
local function UpdateVisuals()
  mdr,shf=nil,nil
  local lc=player.Character
  local lr=lc and lc:FindFirstChild("HumanoidRootPart")
  local la=TracerAtt(lr)
  for _,p in pairs(Players:GetPlayers()) do
    if p~=player then
      local c=p.Character
      local sh=Shielded(p)
      if CharAlive(c) then
        local root=c:FindFirstChild("HumanoidRootPart")
        local role=Role(p)
        local hl=c:FindFirstChild("XenoESP_HL")
        local beam=c:FindFirstChild("XenoTracer")
        if sh and not _G.XenoV5.WhitelistShowESP then
          if hl then hl.Enabled=false end
          if beam then beam.Enabled=false end
        else
          if not hl then
            hl=Instance.new("Highlight") hl.Name="XenoESP_HL" hl.Parent=c
          end
          hl.DepthMode=_G.XenoV5.Chams and Enum.HighlightDepthMode.AlwaysOnTop
            or Enum.HighlightDepthMode.Occluded
          if role=="Murderer" then
            if not sh then mdr=c end
            hl.Enabled=_G.XenoV5.ESP_Murderer
            hl.FillColor=Color3.fromRGB(255,0,0) hl.OutlineColor=Color3.fromRGB(255,80,80)
          elseif role=="Sheriff" then
            if not sh then shf=c end
            hl.Enabled=_G.XenoV5.ESP_Sheriff
            hl.FillColor=Color3.fromRGB(0,100,255) hl.OutlineColor=Color3.fromRGB(120,180,255)
          else
            hl.Enabled=_G.XenoV5.ESP_Innocent
            hl.FillColor=Color3.fromRGB(0,255,0) hl.OutlineColor=Color3.fromRGB(120,255,120)
          end
          if _G.XenoV5.Tracers and la and root then
            if not beam then beam=Instance.new("Beam") beam.Name="XenoTracer" beam.Parent=c end
            beam.Attachment0=la beam.Attachment1=TracerAtt(root)
            beam.FaceCamera=true beam.Width0=0.12 beam.Width1=0.12
            beam.LightEmission=1 beam.Transparency=NumberSequence.new(0)
            beam.Color=ColorSequence.new(hl.FillColor) beam.Enabled=true
          elseif beam then beam.Enabled=false end
        end
        if root and not sh then
          if _G.XenoV5.HitboxExpander then
            root.Size=Vector3.new(6,6,6) root.Transparency=0.7 root.CanCollide=true
          else
            root.Size=Vector3.new(2,2,1) root.Transparency=1
            if not _G.XenoV5.AntiFling then root.CanCollide=true end
          end
        end
      end
    end
  end
end

local flying,flyBv,flyBg=false,nil,nil
local function HandleFly()
  local c=player.Character
  if not c then return end
  local hrp=c:FindFirstChild("HumanoidRootPart")
  local hum=c:FindFirstChildOfClass("Humanoid")
  if not hrp or not hum then return end
  if flying and (not flyBv or flyBv.Parent~=hrp) then
    pcall(function() if flyBv then flyBv:Destroy() end end)
    pcall(function() if flyBg then flyBg:Destroy() end end)
    flyBv,flyBg,flying=nil,nil,false
  end
  if _G.XenoV5.Fly and not flying then
    flying=true
    flyBv=Instance.new("BodyVelocity")
    flyBv.MaxForce=Vector3.new(math.huge,math.huge,math.huge)
    flyBv.Velocity=Vector3.new() flyBv.Parent=hrp
    flyBg=Instance.new("BodyGyro")
    flyBg.MaxTorque=Vector3.new(math.huge,math.huge,math.huge)
    flyBg.D=50 flyBg.Parent=hrp
    hum.PlatformStand=true
  elseif not _G.XenoV5.Fly and flying then
    flying=false
    if flyBv then flyBv:Destroy() flyBv=nil end
    if flyBg then flyBg:Destroy() flyBg=nil end
    hum.PlatformStand=false
  end
  if flying and flyBv and flyBg and camera then
    flyBg.CFrame=camera.CFrame
    local d=Vector3.new()
    if UIS:IsKeyDown(Enum.KeyCode.W) then d=d+camera.CFrame.LookVector end
    if UIS:IsKeyDown(Enum.KeyCode.S) then d=d-camera.CFrame.LookVector end
    if UIS:IsKeyDown(Enum.KeyCode.A) then d=d-camera.CFrame.RightVector end
    if UIS:IsKeyDown(Enum.KeyCode.D) then d=d+camera.CFrame.RightVector end
    if UIS:IsKeyDown(Enum.KeyCode.Space) then d=d+Vector3.new(0,1,0) end
    if UIS:IsKeyDown(Enum.KeyCode.LeftShift) then d=d-Vector3.new(0,1,0) end
    flyBv.Velocity=(d.Magnitude>0) and d.Unit*_G.XenoV5.FlySpeed or Vector3.new()
  end
end
local function RayParams(ex)
  local p=RaycastParams.new()
  p.FilterDescendantsInstances=ex
  pcall(function() p.FilterType=Enum.RaycastFilterType.Exclude end)
  return p
end
local function WaterWalk()
  if not _G.XenoV5.WaterWalk then return end
  local c=player.Character
  local r=c and c:FindFirstChild("HumanoidRootPart")
  if not r then return end
  local ok,res=pcall(function()
    return workspace:Raycast(r.Position,Vector3.new(0,-4,0),RayParams({c}))
  end)
  if ok and res then
    if res.Material==Enum.Material.Water or res.Instance.Name:lower():find("water") then
      r.CFrame=CFrame.new(r.Position.X,res.Position.Y+2.5,r.Position.Z)
      r.Velocity=Vector3.new(r.Velocity.X,0,r.Velocity.Z)
    end
  end
end

local lastShot,lastKill,lastAura=0,0,0
local lagBusy,doorsDone=false,false
local lastGunSearch,spinAng=0,0
local aimMem={t=nil,p=nil,time=0,v=Vector3.new()}
local function SmoothVel(part)
  local now,pos=tick(),part.Position
  if aimMem.t~=part or not aimMem.p or now-aimMem.time>0.25 or now-aimMem.time<=0.0001 then
    aimMem.t,aimMem.p,aimMem.time=part,pos,now
    aimMem.v=part.AssemblyLinearVelocity or Vector3.new()
    return aimMem.v
  end
  local iv=(pos-aimMem.p)/(now-aimMem.time)
  if iv.Magnitude>140 then iv=iv.Unit*140 end
  aimMem.v=aimMem.v:Lerp(iv,0.45)
  aimMem.p,aimMem.time=pos,now
  return aimMem.v
end
local function AimPos(tc,tp)
  local base=tp.Position
  local vel=SmoothVel(tp)
  local my=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
  local dist=my and (my.Position-base).Magnitude or 60
  local ping=0
  local ok,pv=pcall(function() return player:GetNetworkPing() end)
  if ok and type(pv)=="number" then ping=pv end
  local pt=math.clamp(0.035+ping*1.35+dist/1600,0,0.22)
  if vel.Magnitude<2 then pt=math.min(pt,0.02) end
  local pr=base+vel*pt
  if pr~=pr then pr=base end
  return pr
end
local function AimShoot()
  if not Alive() or _G.XenoV5.ThreatOn then return end
  camera=workspace.CurrentCamera
  if not camera then return end
  if not (_G.XenoV5.GunAimbot or _G.XenoV5.AutoShoot or _G.XenoV5.SheriffAutoKill) then return end
  if not HasGun() then return end
  local target=mdr or Murderer()
  if not CharAlive(target) then return end
  local tp=Players:GetPlayerFromCharacter(target)
  if Shielded(tp) then return end
  local part=target:FindFirstChild("HumanoidRootPart") or target:FindFirstChild("Head")
  if not part then return end
  local fov=_G.XenoV5.AimbotFOV or 360
  local cp,on=camera:WorldToViewportPoint(part.Position)
  if fov<360 then
    if not on then return end
    if (Vector2.new(cp.X,cp.Y)-Center()).Magnitude>fov then return end
  end
  local ap=AimPos(target,part)
  if (camera.CFrame.Position-ap).Magnitude<0.1 then return end
  local goal=CFrame.lookAt(camera.CFrame.Position,ap)
  local sharp=math.clamp((_G.XenoV5.AimbotSmooth or 10)/10,0.05,1)
  if _G.XenoV5.AutoShoot or _G.XenoV5.SheriffAutoKill or sharp>=0.95 then camera.CFrame=goal
  else camera.CFrame=camera.CFrame:Lerp(goal,sharp) end
  local sp,son=camera:WorldToViewportPoint(ap)
  if (_G.XenoV5.AutoShoot or _G.XenoV5.SheriffAutoKill) and son and tick()-lastShot>0.16 then
    lastShot=tick()
    local sx,sy=sp.X,sp.Y
    task.delay(0.01,function() if Alive() then Click(sx,sy) end end)
  end
end
pcall(function() RS:UnbindFromRenderStep("XenoAimbot") end)
if not pcall(function()
  RS:BindToRenderStep("XenoAimbot",Enum.RenderPriority.Camera.Value+1,function() pcall(AimShoot) end)
end) then
  RS.RenderStepped:Connect(function() pcall(AimShoot) end)
end

RS.RenderStepped:Connect(function()
  if not Alive() then return end
  Safe("RENDER",function()
    camera=workspace.CurrentCamera
    UpdateVisuals() HandleFly() WaterWalk() ArmPose()
    if thInfo and thInfo.Parent and _G.XenoV5.DebugMode then thInfo.Text=thStatus end
    if not _G.XenoV5.RealisticShaders then
      if _G.XenoV5.AlwaysDay then Lighting.ClockTime=12 end
      if _G.XenoV5.AlwaysNight then Lighting.ClockTime=0 end
    end
    if camera and camera.FieldOfView~=_G.XenoV5.FOV then camera.FieldOfView=_G.XenoV5.FOV end
    local c=player.Character
    if not c then return end
    local hrp=c:FindFirstChild("HumanoidRootPart")
    local hum=c:FindFirstChildOfClass("Humanoid")
    if not hrp or not hum then return end
    if nySnow and nySnow.Parent then
      nySnow.CFrame=CFrame.new(hrp.Position+Vector3.new(0,45,0))
    end
    if _G.XenoV5.SpeedHack then hum.WalkSpeed=_G.XenoV5.SpeedValue end
    if HandleThreat() then
      if hum.PlatformStand and not flying and not flingBusy then hum.PlatformStand=false end
      return
    end
    if _G.XenoV5.Spin then
      hrp.CFrame=hrp.CFrame*CFrame.Angles(0,math.rad(math.clamp(_G.XenoV5.SpinSpeed or 30,1,120)),0)
    end
    local m=mdr or Murderer()
    if _G.XenoV5.Tornado and CharAlive(m) then
      local mr=m:FindFirstChild("HumanoidRootPart")
      if mr then
        spinAng=spinAng+0.2*(_G.XenoV5.TornadoIntensity or 1)
        local rad=_G.XenoV5.TornadoRadius or 15
        local o=mr.Position+Vector3.new(math.cos(spinAng)*rad,5,math.sin(spinAng)*rad)
        hrp.CFrame=CFrame.lookAt(o,mr.Position)
        hrp.Velocity=Vector3.new()
      end
    end
    if _G.XenoV5.FakeLag and not lagBusy then
      local ch=math.floor((_G.XenoV5.FakeLagIntensity or 0.3)*10)
      if math.random(1,10)>(10-ch) then
        lagBusy=true hrp.Anchored=true
        task.delay(0.1*(_G.XenoV5.FakeLagIntensity or 0.3),function()
          pcall(function() if Alive() then hrp.Anchored=false end end)
          lagBusy=false
        end)
      end
    end
    if hum.PlatformStand and not flying and not flingBusy then hum.PlatformStand=false end
    if _G.XenoV5.SheriffAutoKill and HasGun() and CharAlive(m) then
      if tick()-lastKill>0.25 then
        lastKill=tick()
        hrp.CFrame=m.HumanoidRootPart.CFrame*CFrame.new(0,5,-12)
      end
    end
  end)
end)

-- [SMART NOCLIP]
local function WallAhead(hrp,hum)
  local d=hum.MoveDirection
  if d.Magnitude<0.15 then
    local v=hrp.AssemblyLinearVelocity
    d=Vector3.new(v.X,0,v.Z)
    if d.Magnitude<0.5 then return false end
    d=d.Unit
  end
  local rp=RayParams({player.Character})
  for _,oy in ipairs({-1.0,0.5,1.6}) do
    local hit=workspace:Raycast(hrp.Position+Vector3.new(0,oy,0),d*2.6,rp)
    if hit and math.abs(hit.Normal.Y)<0.55 and d:Dot(-hit.Normal)>0.25 then return true end
  end
  return false
end
RS.Heartbeat:Connect(function()
  if not Alive() then return end
  Safe("HEARTBEAT",function()
    local c=player.Character
    if c and not flingBusy then
      local hrp=c:FindFirstChild("HumanoidRootPart")
      local hum=c:FindFirstChildOfClass("Humanoid")
      if hrp and hum then
        local phase=false
        if _G.XenoV5.Noclip then
          if _G.XenoV5.NoclipFull then phase=true
          else
            local k=_G.XenoV5.NoclipKey or "V"
            local held=false
            if k~="None" then
              local ok,code=pcall(function() return Enum.KeyCode[k] end)
              if ok and code then held=UIS:IsKeyDown(code) end
            end
            phase=held or WallAhead(hrp,hum)
          end
        end
        for _,p in pairs(c:GetDescendants()) do
          if p:IsA("BasePart") and not (p.Parent and p.Parent:IsA("Accessory")) then
            local want=(p==hrp) and false or (not phase)
            if p.CanCollide~=want then p.CanCollide=want end
          end
        end
      end
    end
    if _G.XenoV5.RemoveDoors then
      if not doorsDone then
        doorsDone=true
        for _,v in pairs(workspace:GetDescendants()) do
          if v.Name=="Door" or v.Name=="MapDoor" then pcall(function() v:Destroy() end) end
        end
      end
    else doorsDone=false end
  end)
end)

-- [ANTI-FLING]
local afParts,afConn={},{}
local function SetupAF(c)
  if not c or afParts[c] then return end
  afParts[c]={}
  local function add(p) if p:IsA("BasePart") then table.insert(afParts[c],p) end end
  for _,p in pairs(c:GetDescendants()) do add(p) end
  local cn={}
  cn.a=c.DescendantAdded:Connect(function(p) if afParts[c] then add(p) end end)
  cn.b=c.AncestryChanged:Connect(function()
    if not c.Parent then
      afParts[c]=nil
      if afConn[c] then
        pcall(function() afConn[c].a:Disconnect() end)
        pcall(function() afConn[c].b:Disconnect() end)
        afConn[c]=nil
      end
    end
  end)
  afConn[c]=cn
end
RS.RenderStepped:Connect(function()
  if not Alive() or not _G.XenoV5.AntiFling then return end
  Safe("ANTIFLING",function()
    for _,v in pairs(Players:GetPlayers()) do
      if v~=player and v.Character and v~=currentFlingTarget and not Shielded(v) then
        SetupAF(v.Character)
        local parts=afParts[v.Character]
        if parts then
          for i=#parts,1,-1 do
            local p=parts[i]
            if not p or not p.Parent then table.remove(parts,i)
            else
              p.CanCollide=false
              p.Velocity=Vector3.new() p.RotVelocity=Vector3.new()
            end
          end
        end
      end
    end
  end)
end)

mouse.Button1Down:Connect(function()
  if not Alive() then return end
  if _G.XenoV5.CtrlClickTP and UIS:IsKeyDown(Enum.KeyCode.LeftControl) then
    local c=player.Character
    if mouse.Hit and c and c:FindFirstChild("HumanoidRootPart") then
      c.HumanoidRootPart.CFrame=CFrame.new(mouse.Hit.Position+Vector3.new(0,3,0))
    end
    return
  end
  if _G.XenoV5.PartBuilder and _G.XenoV5.PartClickSpawn
    and not UIS:IsKeyDown(Enum.KeyCode.LeftControl) then
    if mouse.Hit then SpawnPartAt(mouse.Hit.Position) end
  end
end)

task.spawn(function()
  while Alive() do
    task.wait(0.1)
    Safe("AURA",function()
      if not _G.XenoV5.MurdererAura or _G.XenoV5.ThreatOn or not HasKnife() then return end
      local c=player.Character
      local hrp=c and c:FindFirstChild("HumanoidRootPart")
      if not hrp or tick()-lastAura<0.15 then return end
      for _,t in pairs(Players:GetPlayers()) do
        if t~=player and not Shielded(t) and CharAlive(t.Character) then
          local tr=t.Character:FindFirstChild("HumanoidRootPart")
          if tr and (hrp.Position-tr.Position).Magnitude<=_G.XenoV5.KillAuraRange then
            hrp.CFrame=tr.CFrame*CFrame.new(0,0,1.2)
            local cen=Center()
            Click(cen.X,cen.Y)
            lastAura=tick()
            break
          end
        end
      end
    end)
  end
end)

-- [COIN FARM]
local coinCont,coinScan=nil,0
local coinBan={}
local got,skipped=0,0
local farmT0=tick()
local function CoinPart(c)
  if not c then return nil end
  if c:IsA("BasePart") then return c end
  return c:FindFirstChildWhichIsA("BasePart")
end
local function HasCoins(ct)
  for _,c in pairs(ct:GetChildren()) do
    if c.Name:find("Coin") and CoinPart(c) then return true end
  end
  return false
end
local function FindCoins()
  if coinCont and coinCont.Parent and HasCoins(coinCont) then return coinCont end
  if tick()-coinScan<0.5 and coinCont and coinCont.Parent then return coinCont end
  coinScan=tick() coinCont=nil
  local my=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
  local best,bd=nil,math.huge
  for _,d in pairs(workspace:GetDescendants()) do
    if d.Name=="CoinContainer" then
      for _,c in pairs(d:GetChildren()) do
        if c.Name:find("Coin") then
          local p=CoinPart(c)
          if p then
            local dd=my and (p.Position-my.Position).Magnitude or 0
            if dd<bd then bd=dd best=d end
            break
          end
        end
      end
    end
  end
  coinCont=best
  return best
end
local function BagFull()
  local ok,f=pcall(function()
    local pg=player:FindFirstChild("PlayerGui")
    local mg=pg and pg:FindFirstChild("MainGUI")
    local gg=mg and mg:FindFirstChild("Game")
    local cb=gg and gg:FindFirstChild("Cashbag")
    local full=cb and cb:FindFirstChild("Full")
    return full and full.Visible
  end)
  return ok and f or false
end
task.spawn(function()
  while Alive() do
    task.wait(0.02)
    if not _G.XenoV5.AutoFarmCoins then
      coinCont=nil
      if farmInfo and farmInfo.Parent and _G.XenoV5.DebugMode then
        farmInfo.Text="FARM OFF | total: "..got
      end
    else
      Safe("FARM",function()
        local now=tick()
        for p,e in pairs(coinBan) do
          if now>e or not p.Parent then coinBan[p]=nil end
        end
        local c=player.Character
        local hrp=c and c:FindFirstChild("HumanoidRootPart")
        if not hrp then return end
        local ct=FindCoins()
        if not ct then return end
        local coins={}
        for _,cc in pairs(ct:GetChildren()) do
          if cc.Name:find("Coin") then
            local p=CoinPart(cc)
            if p and not coinBan[p] then table.insert(coins,p) end
          end
        end
        if #coins==0 then return end
        table.sort(coins,function(a,b)
          return (a.Position-hrp.Position).Magnitude<(b.Position-hrp.Position).Magnitude
        end)
        local coin=coins[1]
        local sp=math.clamp(_G.XenoV5.AutoFarmSpeed or 120,20,300)
        local dw=math.clamp(_G.XenoV5.CoinDwell or 0.05,0,1.5)
        local to=math.clamp(_G.XenoV5.CoinTimeout or 1.2,0.3,5)
        local t0,reach=tick(),nil
        while Alive() and _G.XenoV5.AutoFarmCoins and coin.Parent do
          if tick()-t0>to then break end
          local delta=(coin.Position+Vector3.new(0,1,0))-hrp.Position
          local d=delta.Magnitude
          if d<2.5 then
            if not reach then reach=tick() end
            if tick()-reach>=dw then break end
          else
            hrp.CFrame=hrp.CFrame+delta.Unit*math.min(d,sp*0.016)
            hrp.Velocity=Vector3.new()
          end
          task.wait(0.016)
        end
        if not coin.Parent then got=got+1
        else coinBan[coin]=tick()+4 skipped=skipped+1 end
        if BagFull() then pcall(function() c:BreakJoints() end) task.wait(0.5) end
        if farmInfo and farmInfo.Parent and _G.XenoV5.DebugMode then
          local mins=math.max((tick()-farmT0)/60,0.01)
          farmInfo.Text=string.format("COINS: %d | %.1f/min | skip: %d",got,got/mins,skipped)
        end
      end)
    end
  end
end)

task.spawn(function()
  while Alive() do
    task.wait(0.25)
    Safe("AUTOGRAB",function()
      if not _G.XenoV5.AutoGrabGun or _G.IsTeleporting then return end
      if AmMurderer() or GunAnywhere() then return end
      local c=player.Character
      local hrp=c and c:FindFirstChild("HumanoidRootPart")
      if not hrp then return end
      if not cachedGun and tick()-lastGunSearch>5 then
        lastGunSearch=tick()
        local d=FindAny("GunDrop",1)
        if d then SetGun(d) end
      end
      if cachedGun and cachedGun.Parent then
        local m=Murderer()
        local safe=true
        if m and m:FindFirstChild("HumanoidRootPart") then
          if (m.HumanoidRootPart.Position-cachedGun.Position).Magnitude<10 then safe=false end
        end
        if safe then
          UnequipFake()
          _G.IsTeleporting=true
          local old=hrp.CFrame
          hrp.CFrame=cachedGun.CFrame+Vector3.new(0,2,0)
          task.wait(0.25)
          hrp.CFrame=old
          task.wait(0.5)
          _G.IsTeleporting=false
        end
      end
    end)
  end
end)

task.spawn(function()
  while Alive() do
    if _G.XenoV5.ChatSpam then
      pcall(function()
        local ce=RepS:FindFirstChild("DefaultChatSystemChatEvents")
        local se=ce and ce:FindFirstChild("SayMessageRequest")
        if se then se:FireServer(_G.XenoV5.SpamText,"All") end
      end)
    end
    task.wait(2.5)
  end
end)

task.spawn(function()
  local vu
  pcall(function() vu=game:GetService("VirtualUser") end)
  while Alive() do
    task.wait(45)
    if _G.XenoV5.AntiAFK and vu then
      pcall(function() vu:CaptureController() vu:ClickButton2(Vector2.new()) end)
    end
  end
end)
pcall(function()
  player.Idled:Connect(function()
    if not Alive() or not _G.XenoV5.AntiAFK then return end
    pcall(function()
      local vu=game:GetService("VirtualUser")
      vu:CaptureController() vu:ClickButton2(Vector2.new())
    end)
  end)
end)

player.CharacterAdded:Connect(function(c)
  if not Alive() then return end
  getgenv().OldPos=nil
  lagBusy=false
  pcall(function() if flyBv then flyBv:Destroy() end end)
  pcall(function() if flyBg then flyBg:Destroy() end end)
  flyBv,flyBg,flying=nil,nil,false
  fakeTrack,fakeTool,shoulder,shoulderC0=nil,nil,nil,nil
  thLunge=0
  HookDeath(c)
  task.wait(0.6)
  pcall(function() GiveFake(_G.XenoV5.FakeKnife==true) end)
end)
HookDeath(player.Character)

Notify("NORMALNIY MM2","V"..SCRIPT_VERSION.." loaded. Menu: "..tostring(_G.XenoV5.MenuKey),5)
Log("OK","BOOT","fully loaded")

-- =========================================================
-- [DEBUG GATE] тишина по умолчанию, всё по тумблеру
-- =========================================================
if _G.XenoV5.DebugMode == nil then _G.XenoV5.DebugMode = false end

function Log(lvl, cat, msg)
    local dbg = (_G.XenoV5 and _G.XenoV5.DebugMode == true)
    if cat == "GAME" and not dbg then return end
    LOG.seq = LOG.seq + 1
    local e = {id = LOG.seq, t = os.date("%H:%M:%S"),
        lvl = tostring(lvl), cat = tostring(cat), msg = tostring(msg)}
    table.insert(LOG.buf, e)
    if #LOG.buf > LOG.max then table.remove(LOG.buf, 1) end
    if dbg then
        local s = "[" .. e.t .. "][" .. e.lvl .. "][" .. e.cat .. "] " .. e.msg
        if e.lvl == "ERR" then warn(s) else print(s) end
        for _, f in ipairs(LOG.listeners) do pcall(f, e) end
    end
    return e
end

NM_LogPage = nil
for _, p in pairs(pages) do
    if p.Name == "t_log" then NM_LogPage = p end
    if not NM_LogPage and p.Btn then
        local t = tostring(p.Btn.Text):lower()
        if t:find("logs") or t:find("лог") then NM_LogPage = p end
    end
end

if netInfo and netInfo.Parent then table.insert(dbgLabels, netInfo.Parent) end

function ApplyDebugGate()
    local on = (_G.XenoV5.DebugMode == true)
    if NM_LogPage then
        pcall(function() NM_LogPage.Btn.Visible = on end)
        if not on then pcall(function() NM_LogPage.Page.Visible = false end) end
    end
    if ApplyDbg then pcall(ApplyDbg) end
    if on and logBox and logBox.Parent then
        for _, c in pairs(logBox:GetChildren()) do
            if c:IsA("TextLabel") then c:Destroy() end
        end
        local from = math.max(1, #LOG.buf - 250)
        for i = from, #LOG.buf do
            for _, f in ipairs(LOG.listeners) do pcall(f, LOG.buf[i]) end
        end
    end
end

do
    local last = nil
    task.spawn(function()
        while Alive() do
            local cur = (_G.XenoV5.DebugMode == true)
            if cur ~= last then
                last = cur
                pcall(ApplyDebugGate)
            end
            task.wait(0.3)
        end
    end)
end

pcall(ApplyDebugGate)
