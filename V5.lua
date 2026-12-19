SCRIPT_VERSION = "6.4"
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local CoreGui = game:GetService("CoreGui")
local HttpService = game:GetService("HttpService")
local TextChatService = game:GetService("TextChatService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local okVRS, VRS = pcall(function()
    return game:GetService("VirtualInputManager")
end)
if not okVRS then VRS = nil end
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local mouse = player:GetMouse()
local Player = player
local SESSION = {dead = false}

if not getgenv then
    pcall(function() getgenv = function() return _G end end)
end
if getgenv then
    if getgenv().OldPos == nil then getgenv().OldPos = nil end
    if getgenv().FPDH == nil then
        pcall(function()
            getgenv().FPDH = workspace.FallenPartsDestroyHeight
        end)
    end
end

FlingActive = false
flingBusy = false
currentFlingTarget = nil
SNOW_TEX = "rbxassetid://12742996459"
SNOW_TEX2 = "rbxassetid://104962231667573"
TREE_TEX = "rbxassetid://11756692076"

pcall(function()
    local old = getgenv().NORMALNIY_SESSION
    if old and type(old) == "table" then old.dead = true end
    getgenv().NORMALNIY_SESSION = SESSION
end)
function Alive() return not SESSION.dead end

pcall(function()
    for _, v in pairs(Lighting:GetChildren()) do
        if v.Name == "NormalniyRealisticShaders"
            or v.Name == "NormalniyMenuBlur" then
            v:Destroy()
        end
    end
    local oldNY = workspace:FindFirstChild("NormalniyNewYear")
    if oldNY then oldNY:Destroy() end
end)

-- [SAVE]
toggleRegistry = {}
keybindRegistry = {}
sliderRegistry = {}
dropdownRegistry = {}
accentRegistry = {}
bgRegistry = {}
locFuncs = {}
debugLabels = {}
SAVE_FILE = "normalniy_mm2_v5_5_final_settings.json"
OLD_SAVE_FILES = {
    "normalniy_mm2_v5_4_2_settings.json",
    "normalniy_mm2_v5_4_1_settings.json",
    "normalniy_mm2_v5_4_settings.json",
    "normalniy_mm2_v5_3_settings.json",
    "normalniy_mm2_v5_5_settings.json",
    "xeno_v5_settings.json",
}
SAVE_TOGGLE_FILE = "normalniy_mm2_save_enabled.txt"

function LoadSaveEnabled()
    local okLoad, result = pcall(function()
        if readfile and isfile and isfile(SAVE_TOGGLE_FILE) then
            local c = readfile(SAVE_TOGGLE_FILE)
            c = c and c:gsub("%s+", "") or ""
            return c == "true"
        end
    end)
    if okLoad and type(result) == "boolean" then return result end
    return true
end
initialSaveEnabled = LoadSaveEnabled()

defaultSettings = {
    Language = "English",
    MenuKey = "F4",
    SeasonMode = "Normal",
    NewYearDecor = true,
    DebugMode = false,
    UseRelay = true,
    RelayURL = "",
    RelayRoom = "normalniy",
    UseChatFallback = false,
    DetectUsers = true,
    BroadcastPresence = true,
    SharedBuilder = true,
    ESP_Murderer = false, ESP_Sheriff = false,
    ESP_Innocent = false, ESP_Gun = false,
    Tracers = false, Chams = false, Fullbright = false,
    AlwaysDay = false, AlwaysNight = false,
    FOV = 70, RealisticShaders = false, ShaderIntensity = 1,
    ShaderPreset = "Sunrise",
    SaveSettings = initialSaveEnabled,
    Fling = false, FlingSheriff = false, FlingMurderer = false,
    FlingMurdererIfDied = false,
    FlingDirection = "Down", FlingSpeed = 500,
    GunAimbot = false, AimbotSmooth = 10, AimbotFOV = 360,
    AutoShoot = false, AutoGrabGun = false,
    AllowRelativeMouse = false,
    MurdererAura = false, KillAuraRange = 20,
    HitboxExpander = false,
    SpeedHack = false, SpeedValue = 25, InfJump = false,
    Noclip = false, Fly = false, FlySpeed = 50,
    Spin = false, SpinSpeed = 30,
    AntiFling = false, CtrlClickTP = false,
    AutoFarmCoins = false, AutoFarmSpeed = 120,
    CoinDwell = 0.05, CoinTimeout = 1.2,
    RemoveDoors = false, WaterWalk = false,
    SheriffAutoKill = false,
    Tornado = false, TornadoIntensity = 1, TornadoRadius = 15,
    ChatSpam = false,
    SpamText = "NORMALNIY MM2 V5.5 dominates this server!",
    FakeLag = false, FakeLagIntensity = 0.3,
    AntiAFK = false,
    PartBuilder = false, PartClickSpawn = false,
    PartCollide = true, PartAnchored = true,
    PartType = "Block", PartColor = "Red",
    PartMaterial = "Plastic", PartSize = 4, PartTransparency = 0,
    AccentColor = "Green", UIScale = 100, UIOpacity = 95,
    MenuBlur = false, Notifications = true,
    WhitelistNames = "", WhitelistShowESP = false,
    FakeKnife = false, FakeKnifeAuto = false,
    FakeKnifeAnim = "", FakeKnifeName = "Knife",
    FakeKnifeHold = true, FakeKnifeStraight = false,
    ArmPitch = -90, ArmYaw = 0, ArmRoll = 0,
    VoteOn = false, VoteDelay = 0.35,
    VoteMapsCSV = "", VoteModesCSV = "",
    VoteMapPriority = {}, VoteModePriority = {},
    VoteKnownMaps = {}, VoteKnownModes = {},
    ThreatOn = false, ThreatTarget = "",
    ThreatDist = 3, ThreatRate = 0.7,
    ThreatFollow = 45, ThreatCam = true,
}

function CopyVal(v)
    if type(v) ~= "table" then return v end
    local t = {}
    for k, x in pairs(v) do t[k] = CopyVal(x) end
    return t
end

function WipeSaveFiles()
    pcall(function()
        if delfile and isfile then
            if isfile(SAVE_FILE) then delfile(SAVE_FILE) end
            for _, f in pairs(OLD_SAVE_FILES) do
                if isfile(f) then delfile(f) end
            end
        end
    end)
end

function LoadSettings()
    local success, result = pcall(function()
        if readfile and isfile then
            if isfile(SAVE_FILE) then
                local data = HttpService:JSONDecode(readfile(SAVE_FILE))
                if type(data) == "table"
                    and data.version == SCRIPT_VERSION then
                    return data
                end
                WipeSaveFiles()
                return nil
            end
            for _, f in pairs(OLD_SAVE_FILES) do
                if isfile(f) then
                    WipeSaveFiles()
                    return nil
                end
            end
        end
    end)
    if success and type(result) == "table" then return result end
    return {}
end

savedData = LoadSettings()
_G.XenoV5 = {}
for key, value in pairs(defaultSettings) do
    if savedData[key] ~= nil then
        _G.XenoV5[key] = savedData[key]
    else
        _G.XenoV5[key] = CopyVal(value)
    end
end
_G.XenoV5.SaveSettings = initialSaveEnabled
_G.IsTeleporting = false

function SaveSettings(force)
    if not force and not _G.XenoV5.SaveSettings then return end
    pcall(function()
        if writefile then
            local data = {}
            for key, _ in pairs(defaultSettings) do
                data[key] = _G.XenoV5[key]
            end
            data.version = SCRIPT_VERSION
            data.keybinds = {}
            for _, entry in pairs(keybindRegistry) do
                if entry.id and entry.key then
                    data.keybinds[entry.id] = {key = entry.key.Name}
                end
            end
            writefile(SAVE_FILE, HttpService:JSONEncode(data))
        end
    end)
end

saveDebounce = false
function RequestSave()
    if saveDebounce then return end
    saveDebounce = true
    task.delay(0.5, function()
        saveDebounce = false
        SaveSettings(false)
    end)
end

function SaveSettingsToggleFile(state)
    pcall(function()
        if writefile then
            writefile(SAVE_TOGGLE_FILE, state and "true" or "false")
        end
    end)
end

function DebugOn() return _G.XenoV5.DebugMode == true end
function Season() return _G.XenoV5.SeasonMode or "Normal" end
function IsNY() return Season() == "NewYear" end
function NYDecorOn()
    return IsNY() and _G.XenoV5.NewYearDecor == true
end
function Deco()
    if NYDecorOn() then return "❄ " end
    return ""
end

-- [LOCALIZATION]
LANG_LIST = {"English", "Русский", "Беларуская", "Español"}
langIndex = 1
TR = {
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
    t_vot={"Vote/Knife","Голос/Нож","Голас/Нож","Voto/Cuchillo"},
    t_inj={"Injects","Инжекты","Інжекты","Injects"},
    s_players={"Players","Игроки","Гульцы","Jugadores"},
    s_items={"Items","Предметы","Прадметы","Objetos"},
    s_env={"Environment","Окружение","Асяроддзе","Entorno"},
    s_murd={"Murderer","Убийца","Забойца","Asesino"},
    s_sher={"Sheriff","Шериф","Шэрыф","Sheriff"},
    s_fling={"General & Fling","Общее и Флинг","Агульнае і Флінг","General y Fling"},
    s_speed={"Speed & Flight","Скорость и Полёт","Хуткасць і Палёт","Velocidad y Vuelo"},
    s_mods={"Modifiers","Модификаторы","Мадыфікатары","Modificadores"},
    s_farm={"Farming","Фарм","Фарм","Farmeo"},
    s_mapex={"Map Exploits","Карта","Мапа","Mapa"},
    s_iface={"Interface","Интерфейс","Інтэрфейс","Interfaz"},
    s_sys={"System","Система","Сістэма","Sistema"},
    s_net={"Network / Relay","Сеть / Релей","Сетка Рэлей","Red / Relay"},
    s_users={"Script users","Со скриптом","Са скрыптам","Con script"},
    s_troll={"Trolling","Троллинг","Тролінг","Troleo"},
    s_mode={"Mode","Режим","Рэжым","Modo"},
    s_pset={"Part Settings","Настройки части","Налады часткі","Ajustes"},
    s_act={"Actions","Действия","Дзеянні","Acciones"},
    s_wl={"Whitelist — full protection","Whitelist — защита","Whitelist — абарона","Whitelist"},
    s_srv={"Players on server","Игроки на сервере","Гульцы на серверы","Jugadores"},
    s_thr={"Threat / Backstab","Угроза / Бэкстаб","Пагроза / Бэкстаб","Amenaza"},
    s_tgt={"Choose target","Выбор цели","Выбар цэлі","Objetivo"},
    s_vote={"Vote Master","Мастер голосования","Майстар галасавання","Votos"},
    s_fk={"Fake Knife","Фейк нож","Фэйк нож","Cuchillo falso"},
    s_ext={"External injects","Внешние инжекты","Знешнія інжекты","Injects"},
    s_chat={"Script chat","Чат скрипта","Чат скрыпта","Chat del script"},
    menu_key={"Menu key","Клавиша меню","Клавіша меню","Tecla menú"},
    key_reserved={"Key reserved for menu","Клавиша занята меню","Клавіша занятая меню","Tecla reservada"},
    relay_url={"Relay URL","URL релея","URL рэлея","URL relay"},
    relay_room={"Room","Комната","Пакой","Sala"},
    use_relay={"Use relay","Использовать релей","Ужываць рэлей","Usar relay"},
    use_chat={"Chat fallback (bad)","Запасной чат-канал","Запасны чат-канал","Chat fallback"},
    chat_send={"Send","Отправить","Адправіць","Enviar"},
    chat_ph={"Message to script users...","Сообщение тем, кто со скриптом...","Паведамленне тым, хто са скрыптам...","Mensaje..."},
    net_status={"Net","Сеть","Сетка","Red"},
    esp_m={"Murderer ESP","ESP Убийца","ESP Забойца","ESP Asesino"},
    esp_s={"Sheriff ESP","ESP Шериф","ESP Шэрыф","ESP Sheriff"},
    esp_i={"Innocent ESP","ESP невиновных","ESP невінаватых","ESP Inocentes"},
    chams={"Player Chams","Chams","Chams","Chams"},
    tracers={"Player Tracers","Трейсеры","Трэйсеры","Tracers"},
    esp_g={"Gun ESP (Dropped)","ESP пушки","ESP зброі","ESP arma"},
    fullb={"Fullbright","Яркость","Яркасць","Brillo"},
    aday={"Always Day","Всегда день","Заўсёды дзень","Día"},
    anight={"Always Night","Всегда ночь","Заўсёды ноч","Noche"},
    shaders={"Realistic Shaders","Шейдеры","Шэйдары","Shaders"},
    sh_preset={"Shader preset","Пресет шейдеров","Прасэт шэйдараў","Preset shader"},
    sh_int={"Shader Intensity","Сила шейдеров","Сіла шэйдараў","Intensidad"},
    fov={"Field of View","Поле зрения","Поле зроку","FOV"},
    aura={"Kill Aura (Knife)","Килл Аура (нож)","Кіл Аўра (нож)","Kill Aura"},
    aura_r={"Kill Aura Range","Радиус Ауры","Радыус Аўры","Rango"},
    fl_s={"Auto Fling Sheriff","Флинг шерифа","Флінг шэрыфа","Fling Sheriff"},
    fl_s1={"Fling Sheriff (1x)","Флинг шерифа","Флінг шэрыфа","Fling Sheriff"},
    aim={"Smart Aimbot","Аимбот","Аімбот","Aimbot"},
    aim_sm={"Aimbot Sharpness","Резкость","Рэзкасць","Precisión"},
    aim_fov={"Aimbot FOV","FOV аима","FOV аіма","FOV aimbot"},
    ashoot={"Auto Shoot","Авто-стрельба","Аўта-стрэльба","Auto disparo"},
    tpm={"TP To Murder","ТП к убийце","ТП да забойцы","TP asesino"},
    fl_m={"Auto Fling Murderer","Флинг убийцы","Флінг забойцы","Fling Asesino"},
    fl_m1={"Fling Murderer (1x)","Флинг убийцы","Флінг забойцы","Fling Asesino"},
    fl_all={"Ultimate Fling (ALL)","Мега-флинг","Мега-флінг","Mega Fling"},
    fl_dir={"Fling Direction","Направление","Кірунак","Dirección"},
    fl_sp={"Fling Speed","Сила","Сіла","Fuerza"},
    fl_died={"Fling If Died","Флинг после смерти","Флінг па смерці","Fling al morir"},
    grab={"Auto Grab Gun","Авто-подбор","Аўта-падбор","Auto arma"},
    hitbox={"Expand Hitboxes","Хитбоксы","Хітбоксы","Hitboxes"},
    grab_btn={"TP to Gun","ТП к пушке","ТП да зброі","TP al arma"},
    speedh={"Speed Hack","Спидхак","Спідхак","Speed Hack"},
    speedv={"Speed Value","Скорость","Хуткасць","Velocidad"},
    fly={"Fly Mode","Полёт","Палёт","Vuelo"},
    flysp={"Fly Speed","Скорость полёта","Хуткасць палёту","Vel. vuelo"},
    infj={"Infinite Jump","Беск. прыжок","Бяск. скачок","Salto infinito"},
    noclip={"Noclip","Noclip","Noclip","Noclip"},
    ctrltp={"Ctrl + Click TP","Ctrl + клик ТП","Ctrl + клік ТП","Ctrl + clic"},
    antif={"Anti-Fling","Анти-флинг","Анты-флінг","Anti-Fling"},
    farm={"Auto Farm Coins","Фарм монет","Фарм манет","Farm monedas"},
    farmsp={"Farm Speed","Скорость фарма","Хуткасць фарму","Vel. farm"},
    dwell={"Dwell on coin","Стоять на монете","Стаяць на манеце","Permanecer"},
    ctimeout={"Max time per coin","Макс. время","Макс. час","Tiempo máx."},
    doors={"Remove Doors","Удалить двери","Выдаліць дзверы","Quitar puertas"},
    water={"Walk on Water","По воде","Па вадзе","Sobre agua"},
    tpl={"TP to Lobby","ТП в лобби","ТП у лобі","TP lobby"},
    tpm2={"TP to Map","ТП на карту","ТП на мапу","TP mapa"},
    season={"Season (paths)","Сезон (пути)","Сезон (шляхі)","Temporada"},
    nydecor={"New Year decor","НГ оформление","НГ афармленне","Decor navideño"},
    debug={"Debug mode","Отладка","Адладка","Depuración"},
    detect={"Detect script users","Искать со скриптом","Шукаць са скрыптам","Detectar"},
    broadcast={"Broadcast presence","Показывать себя","Паказваць сябе","Anunciar"},
    sharedb={"Shared building","Общая стройка","Агульная будоўля","Compartido"},
    saves={"Save Settings","Сохранять","Захоўваць","Guardar"},
    afk={"Anti-AFK","Анти-АФК","Анты-АФК","Anti-AFK"},
    wipe={"Wipe Save Data","Стереть сохранения","Сцерці захаванні","Borrar datos"},
    spin={"Spinbot","Спинбот","Спінбот","Spinbot"},
    spinsp={"Spinbot Speed","Скорость спинбота","Хуткасць спінбота","Vel. spinbot"},
    torn={"Tornado","Торнадо","Тарнада","Tornado"},
    torn_i={"Tornado Intensity","Сила","Сіла","Intensidad"},
    torn_r={"Tornado Radius","Радиус","Радыус","Radio"},
    flloop={"Loop Fling All","Флинг всех","Флінг усіх","Fling todos"},
    flag={"Fake Lag","Фейк-лаг","Фэйк-лаг","Fake Lag"},
    flag_i={"Fake Lag Intensity","Сила лага","Сіла лагу","Intensidad"},
    spam={"Chat Spammer","Спам в чат","Спам у чат","Spam chat"},
    wl_box={"Names / ID","Ники / ID","Нікі / ID","Nombres / ID"},
    wl_esp={"Show in ESP","Показывать в ESP","Паказваць у ESP","Mostrar en ESP"},
    wl_clear={"Clear whitelist","Очистить","Ачысціць","Limpiar"},
    protect={"PROTECT","ЗАЩИТИТЬ","АБАРАНІЦЬ","PROTEGER"},
    protected={"PROTECTED ✓","ЗАЩИЩЁН ✓","АБАРОНЕНЫ ✓","PROTEGIDO ✓"},
    no_pl={"No other players","Нет игроков","Няма гульцоў","Sin jugadores"},
    thr_on={"THREAT MODE","РЕЖИМ УГРОЗЫ","РЭЖЫМ ПАГРОЗЫ","AMENAZA"},
    thr_cam={"Camera on target","Камера на цель","Камера на цэль","Cámara"},
    thr_d={"Distance behind","Дистанция","Дыстанцыя","Distancia"},
    thr_r={"Attack rate","Темп атак","Тэмп атак","Ritmo"},
    thr_f={"Follow speed","Скорость слежения","Хуткасць","Seguimiento"},
    swing_now={"Swing now","Махнуть","Махнуць","Golpear"},
    find_anim={"Find animation","Найти анимацию","Знайсці анімацыю","Buscar anim"},
    select={"SELECT","ВЫБРАТЬ","ВЫБРАЦЬ","ELEGIR"},
    selected={"TARGET ✓","ЦЕЛЬ ✓","ЦЭЛЬ ✓","OBJETIVO ✓"},
    vote_on={"SPAM VOTE","СПАМ ГОЛОСОВ","СПАМ ГАЛАСОЎ","SPAM VOTOS"},
    vote_d={"Delay before death","Задержка","Затрымка","Retardo"},
    vote_csv_m={"Maps (comma)","Карты (запятая)","Мапы (коска)","Mapas (coma)"},
    vote_csv_r={"Modes (comma)","Режимы (запятая)","Рэжымы (коска)","Modos (coma)"},
    show_maps={"Show MAPS","Показать КАРТЫ","Паказаць МАПЫ","Ver MAPAS"},
    show_modes={"Show MODES","Показать РЕЖИМЫ","Паказаць РЭЖЫМЫ","Ver MODOS"},
    refresh={"Refresh lists","Обновить","Абнавіць","Actualizar"},
    reset_pri={"Reset priorities","Сброс приоритетов","Скінуць","Reiniciar"},
    dump={"PAD DUMP (F9)","ДАМП ПАДОВ","ДАМП ПАДАЎ","DUMP"},
    reset_hits={"Reset counter","Сбросить счётчик","Скінуць","Reiniciar"},
    fk_on={"Fake Knife","Фейк нож","Фэйк нож","Cuchillo falso"},
    fk_hold={"Hold in hand","Держать","Трымаць","Sostener"},
    fk_str={"Straight arm","Рука прямо","Рука прама","Brazo recto"},
    fk_auto={"Auto Swing","Авто-замах","Аўта-замах","Auto golpe"},
    fk_name={"Tool name","Имя предмета","Імя прадмета","Nombre"},
    fk_anim={"Animation ID","ID анимации","ID анімацыі","ID anim"},
    accent={"Accent Color","Цвет","Колер","Color"},
    lang={"Language","Язык","Мова","Idioma"},
    uiscale={"UI Scale %","Масштаб %","Маштаб %","Escala %"},
    uiop={"UI Opacity %","Прозрачность %","Празрыстасць %","Opacidad %"},
    blur={"Menu Blur","Размытие","Размыццё","Desenfoque"},
    notif={"Notifications","Уведомления","Апавяшчэнні","Notificaciones"},
    pb_on={"Builder Active","Строитель","Будаўнік","Constructor"},
    pb_click={"Click To Spawn","Клик = создать","Клік = стварыць","Clic crear"},
    pb_col={"Parts Collide","Коллизия","Калізія","Colisión"},
    pb_anch={"Parts Anchored","Закреплены","Замацаваны","Ancladas"},
    pb_type={"Part Type","Тип","Тып","Tipo"},
    pb_color={"Part Color","Цвет","Колер","Color"},
    pb_mat={"Material","Материал","Матэрыял","Material"},
    pb_size={"Part Size","Размер","Памер","Tamaño"},
    pb_tr={"Transparency %","Прозрачность %","Празрыстасць %","Transp. %"},
    pb_spawn={"Spawn At Mouse","Создать у мыши","Стварыць","Crear"},
    pb_grow={"Grow Last","Увеличить","Павялічыць","Agrandar"},
    pb_shrink={"Shrink Last","Уменьшить","Паменшыць","Reducir"},
    pb_paint={"Recolor Last","Перекрасить","Перафарбаваць","Repintar"},
    pb_del={"Delete Last","Удалить","Выдаліць","Borrar"},
    pb_clear={"Clear All","Удалить все","Выдаліць усе","Borrar todo"},
    inj_bot={"Inject Bot","Бот","Бот","Bot"},
    inj_tp={"Tab Teleport","Телепорт","Тэлепорт","Teleport"},
    inj_fl={"Fling Script","Флинг","Флінг","Fling"},
    inj_multi={"MultiTAB","MultiTAB","MultiTAB","MultiTAB"},
    empty_list={"empty — wait voting","пусто — жди","пуста — чакай","vacío"},
    pads={"PADS","ПАДЫ","ПАДЫ","PADS"},
    none={"none","нет","няма","nada"},
    coins={"COINS","МОНЕТ","МАНЕТ","MONEDAS"},
    farm_off={"FARM OFF","ФАРМ ВЫКЛ","ФАРМ ВЫКЛ","FARM OFF"},
    total={"total","всего","усяго","total"},
    per_min={"/min","/мин","/хв","/min"},
    shielded={"PROTECTED","ЗАЩИЩЕНО","АБАРОНЕНА","PROTEGIDOS"},
    wl_empty={"(empty)","(пусто)","(пуста)","(vacío)"},
    off={"OFF","ВЫКЛ","ВЫКЛ","OFF"},
    wait_map={"waiting for map","жду карту","чакаю мапу","esperando"},
    no_pads={"no pads","падов нет","падаў няма","sin pads"},
    respawn={"respawning...","респавн...","рэгесп...","reapareciendo..."},
    voted={"VOTED","ГОЛОС","ГОЛАС","VOTADO"},
    no_det={"no detector","нет детектора","няма дэтэктара","sin detector"},
    pick_target={"CHOOSE TARGET","ВЫБЕРИ ЦЕЛЬ","ВЫБЕРЫ ЦЭЛЬ","ELIGE"},
    in_wl={"IN WHITELIST","В WHITELIST","У WHITELIST","EN WHITELIST"},
    im_dead={"I AM DEAD","Я МЁРТВ","Я МЁРТВЫ","MUERTO"},
    tgt_dead={"TARGET DEAD","ЦЕЛЬ МЕРТВА","ЦЭЛЬ МЁРТВАЯ","MUERTO"},
    behind={"BEHIND","ЗА СПИНОЙ","ЗА СПІНОЙ","DETRÁS"},
    users_none={"nobody detected","никого не найдено","нікога не знойдзена","nadie"},
    loaded={"loaded! Relay sync + chat + avatars.","загружен! Релей + чат + аватарки.","загружаны! Рэлей + чат + аватаркі.","¡cargado! Relay + chat + avatares."},
}
function T(k)
    local row = TR[k]
    if not row then return k end
    return row[langIndex] or row[1]
end
function Loc(fn)
    table.insert(locFuncs, fn)
    fn()
end
function ApplyLanguage()
    for i, name in ipairs(LANG_LIST) do
        if _G.XenoV5.Language == name then langIndex = i end
    end
    for _, fn in ipairs(locFuncs) do pcall(fn) end
end
function ApplyDebugVisibility()
    for _, f in ipairs(debugLabels) do
        pcall(function() f.Visible = DebugOn() end)
    end
end

-- [WHITELIST]
whitelistSet = {}
RefreshWhitelistUI, RefreshThreatUI, RefreshVoteLists = nil, nil, nil
RefreshUsersUI, AppendChatUI = nil, nil

function RebuildWhitelist()
    whitelistSet = {}
    local txt = tostring(_G.XenoV5.WhitelistNames or "")
    for word in string.gmatch(txt, "[^,;]+") do
        local s = word:lower():gsub("^%s+", ""):gsub("%s+$", "")
        if s ~= "" then whitelistSet[s] = true end
    end
end
RebuildWhitelist()

function IsWhitelisted(p)
    if not p then return false end
    if whitelistSet[tostring(p.UserId)] then return true end
    if whitelistSet[p.Name:lower()] then return true end
    local okD, dn = pcall(function()
        return p.DisplayName:lower()
    end)
    if okD and dn and whitelistSet[dn] then return true end
    return false
end
_G.NormalniyIsWhitelisted = IsWhitelisted

function WhitelistEntries()
    local out = {}
    for word in string.gmatch(tostring(_G.XenoV5.WhitelistNames or ""), "[^,;]+") do
        local s = word:gsub("^%s+", ""):gsub("%s+$", "")
        if s ~= "" then table.insert(out, s) end
    end
    return out
end

function SetWhitelisted(p, state)
    if not p then return end
    local keys = {[p.Name:lower()] = true, [tostring(p.UserId)] = true}
    pcall(function() keys[p.DisplayName:lower()] = true end)
    local list = {}
    for _, e in ipairs(WhitelistEntries()) do
        if not keys[e:lower()] then table.insert(list, e) end
    end
    if state then table.insert(list, p.Name) end
    _G.XenoV5.WhitelistNames = table.concat(list, ", ")
    RebuildWhitelist()
    RequestSave()
    if RefreshWhitelistUI then pcall(RefreshWhitelistUI) end
    if RefreshThreatUI then pcall(RefreshThreatUI) end
end

task.spawn(function()
    while Alive() do
        task.wait(0.5)
        RebuildWhitelist()
    end
end)

-- =========================================================
-- [NM TRANSPORT: HTTP RELAY + CHAT FALLBACK]
-- =========================================================
scriptUsers = {}
NM_TAG = "NM2~"
NM = {}
NM.selfId = tostring(player.UserId) .. "_" .. tostring(math.random(1000, 9999))
NM.lastSeq = 0
NM.status = "idle"
NM.httpFn = nil
NM.OnChat = nil
NM.sentCount = 0
NM.recvCount = 0

pcall(function()
    NM.httpFn = request or http_request
        or (syn and syn.request)
        or (fluxus and fluxus.request)
        or (http and http.request)
end)

function NM.Url()
    return tostring(_G.XenoV5.RelayURL or ""):gsub("%s+$", "")
end
function NM.Room()
    return tostring(_G.XenoV5.RelayRoom or "normalniy")
end
function NM.RelayReady()
    return _G.XenoV5.UseRelay == true
        and NM.httpFn ~= nil
        and NM.Url() ~= ""
end

function NM.Dispatch(m)
    if not m then return end
    if m.from == NM.selfId then return end
    NM.recvCount = NM.recvCount + 1
    local nm = m.name or "?"
    local disp = m.disp or nm
    scriptUsers[nm] = {ver = (m.data and m.data.v) or "?", t = tick(), disp = disp}
    if RefreshUsersUI then pcall(RefreshUsersUI) end
    local kind = m.kind
    local d = m.data or {}
    if kind == "C" then
        if AppendChatUI then
            pcall(AppendChatUI, nm, disp, tostring(d.t or ""))
        end
    elseif kind == "B" then
        if _G.XenoV5.SharedBuilder then NM.ApplyBuild(d) end
    end
end

function NM.Send(kind, data)
    if not Alive() then return end
    NM.sentCount = NM.sentCount + 1
    if NM.RelayReady() then
        NM.status = "relay"
        local payload = {
            room = NM.Room(),
            from = NM.selfId,
            name = player.Name,
            disp = player.DisplayName,
            kind = kind,
            data = data,
        }
        local body = HttpService:JSONEncode(payload)
        task.spawn(function()
            pcall(function()
                NM.httpFn({
                    Url = NM.Url(),
                    Method = "POST",
                    Headers = {["Content-Type"] = "application/json"},
                    Body = body,
                })
            end)
        end)
        return
    end
    if _G.XenoV5.UseChatFallback and kind == "C" then
        NM.status = "chat"
        pcall(function()
            local msg = NM_TAG .. tostring(data.t or "")
            if TextChatService and TextChatService.ChatVersion
                == Enum.ChatVersion.TextChatService then
                local ch = TextChatService:FindFirstChild("TextChannels")
                local gen = ch and ch:FindFirstChild("RBXGeneral")
                if gen then gen:SendAsync(msg) return end
            end
            local ce = ReplicatedStorage:FindFirstChild("DefaultChatSystemChatEvents")
            local se = ce and ce:FindFirstChild("SayMessageRequest")
            if se then se:FireServer(msg, "All") end
        end)
        return
    end
    NM.status = "no-transport"
end

task.spawn(function()
    while Alive() do
        task.wait(0.6)
        if NM.RelayReady() then
            NM.status = "relay"
            pcall(function()
                local res = NM.httpFn({
                    Url = NM.Url() .. "?room=" .. NM.Room()
                        .. "&after=" .. tostring(NM.lastSeq),
                    Method = "GET",
                })
                local body = res and (res.Body or res.body)
                if not body then return end
                local d = HttpService:JSONDecode(body)
                for _, m in ipairs(d.msgs or {}) do
                    if (m.seq or 0) > NM.lastSeq then
                        NM.lastSeq = m.seq
                    end
                    NM.Dispatch(m)
                end
            end)
        elseif not _G.XenoV5.UseChatFallback then
            NM.status = "off"
        end
    end
end)

task.spawn(function()
    task.wait(1.5)
    while Alive() do
        if _G.XenoV5.BroadcastPresence then
            NM.Send("H", {v = SCRIPT_VERSION})
        end
        task.wait(15)
    end
end)

function NM.HookChat(p)
    if p == player then return end
    p.Chatted:Connect(function(msg)
        if not Alive() then return end
        if not _G.XenoV5.UseChatFallback then return end
        local txt = msg:match(NM_TAG .. "(.+)$")
        if txt then
            NM.Dispatch({
                from = "chat_" .. p.Name,
                name = p.Name,
                disp = p.DisplayName,
                kind = "C",
                data = {t = txt},
            })
        end
    end)
end
for _, p in pairs(Players:GetPlayers()) do NM.HookChat(p) end
Players.PlayerAdded:Connect(function(p)
    NM.HookChat(p)
    task.wait(1)
    if _G.XenoV5.BroadcastPresence then
        NM.Send("H", {v = SCRIPT_VERSION})
    end
end)
Players.PlayerRemoving:Connect(function(p)
    scriptUsers[p.Name] = nil
    if RefreshUsersUI then pcall(RefreshUsersUI) end
end)

function IsScriptUser(p)
    if not p then return false end
    local e = scriptUsers[p.Name]
    return e ~= nil and (tick() - e.t) < 60
end

-- [SHARED BUILDER]
sharedPartsFolder = nil
sharedPartsById = {}
partIdCounter = 0

PART_TYPE_LIST = {"Block", "Sphere", "Wedge", "Cylinder"}
PART_COLOR_LIST = {"Red", "Blue", "Green", "Yellow", "Purple",
    "Orange", "White", "Black", "Pink", "Cyan"}
PART_MAT_LIST = {"Plastic", "Neon", "Metal", "Glass", "Wood",
    "Concrete", "ForceField"}

function IdxOf(list, val)
    for i, v in ipairs(list) do
        if v == val then return i end
    end
    return 1
end

function GetSharedFolder()
    if sharedPartsFolder and sharedPartsFolder.Parent then
        return sharedPartsFolder
    end
    sharedPartsFolder = workspace:FindFirstChild("NormalniySharedParts")
    if not sharedPartsFolder then
        sharedPartsFolder = Instance.new("Folder")
        sharedPartsFolder.Name = "NormalniySharedParts"
        sharedPartsFolder.Parent = workspace
    end
    return sharedPartsFolder
end

function NM.MakePart(d)
    local folder = GetSharedFolder()
    local id = tostring(d.id)
    local old = sharedPartsById[id]
    if old and old.Parent then pcall(function() old:Destroy() end) end
    local p = Instance.new("Part")
    local pt = PART_TYPE_LIST[d.ti or 1] or "Block"
    if pt == "Sphere" then p.Shape = Enum.PartType.Ball
    elseif pt == "Wedge" then p.Shape = Enum.PartType.Wedge
    elseif pt == "Cylinder" then p.Shape = Enum.PartType.Cylinder
    else p.Shape = Enum.PartType.Block end
    local sz = d.sz or 4
    p.Size = Vector3.new(sz, sz, sz)
    p.Color = PART_COLORS and PART_COLORS[PART_COLOR_LIST[d.ci or 1]]
        or Color3.new(1, 0, 0)
    p.Material = PART_MATERIALS and PART_MATERIALS[PART_MAT_LIST[d.mi or 1]]
        or Enum.Material.Plastic
    p.Transparency = math.clamp((d.tr or 0) / 100, 0, 1)
    p.Anchored = (d.an or 1) == 1
    p.CanCollide = (d.co or 1) == 1
    p.CFrame = CFrame.new(d.x or 0, d.y or 0, d.z or 0)
    p.Name = "P_" .. id
    p.Parent = folder
    sharedPartsById[id] = p
    return p
end

function NM.ApplyBuild(d)
    if not d or not d.op then return end
    if d.op == "s" then
        NM.MakePart(d)
    elseif d.op == "g" or d.op == "k" then
        local p = sharedPartsById[tostring(d.id)]
        if p and p.Parent then
            local m = d.op == "g" and 1.25 or 0.8
            local ns = p.Size * m
            p.Size = Vector3.new(math.clamp(ns.X, 0.5, 60),
                math.clamp(ns.Y, 0.5, 60), math.clamp(ns.Z, 0.5, 60))
        end
    elseif d.op == "p" then
        local p = sharedPartsById[tostring(d.id)]
        if p and p.Parent then
            p.Color = PART_COLORS[PART_COLOR_LIST[d.ci or 1]] or p.Color
            p.Material = PART_MATERIALS[PART_MAT_LIST[d.mi or 1]] or p.Material
            p.Transparency = math.clamp((d.tr or 0) / 100, 0, 1)
        end
    elseif d.op == "d" then
        local p = sharedPartsById[tostring(d.id)]
        if p then pcall(function() p:Destroy() end) end
        sharedPartsById[tostring(d.id)] = nil
    elseif d.op == "c" then
        GetSharedFolder():ClearAllChildren()
        sharedPartsById = {}
    end
end

-- [THEME]
ACCENT_COLORS = {
    Green = Color3.fromRGB(0, 255, 128),
    Blue = Color3.fromRGB(0, 150, 255),
    Red = Color3.fromRGB(255, 70, 70),
    Purple = Color3.fromRGB(170, 80, 255),
    Orange = Color3.fromRGB(255, 150, 0),
    Cyan = Color3.fromRGB(0, 230, 230),
    Pink = Color3.fromRGB(255, 90, 170),
}
function GetAccent()
    return ACCENT_COLORS[_G.XenoV5.AccentColor or "Green"]
        or ACCENT_COLORS.Green
end
function RegisterAccent(i, p)
    table.insert(accentRegistry, {inst = i, prop = p})
end
function RegisterBG(i, b)
    table.insert(bgRegistry, {inst = i, base = b})
end

pages = {}
function RefreshTabColors()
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

function UpdateToggleVisual(flag, state)
    pcall(function()
        for _, data in pairs(toggleRegistry) do
            if data.flag == flag then
                local pos = state and UDim2.new(1, -18, 0.5, -8)
                    or UDim2.new(0, 2, 0.5, -8)
                local col = state and GetAccent()
                    or Color3.fromRGB(50, 50, 50)
                local info = TweenInfo.new(0.25, Enum.EasingStyle.Quad)
                TweenService:Create(data.circle, info, {Position = pos}):Play()
                TweenService:Create(data.btn, info, {BackgroundColor3 = col}):Play()
            end
        end
    end)
end

function ApplyAccent()
    local col = GetAccent()
    for _, e in pairs(accentRegistry) do
        pcall(function() e.inst[e.prop] = col end)
    end
    for _, d in pairs(toggleRegistry) do
        UpdateToggleVisual(d.flag, _G.XenoV5[d.flag])
    end
    RefreshTabColors()
end

function ApplyOpacity()
    local op = math.clamp(_G.XenoV5.UIOpacity or 95, 10, 100) / 100
    for _, e in pairs(bgRegistry) do
        pcall(function()
            e.inst.BackgroundTransparency = math.clamp(e.base + (1 - op), 0, 1)
        end)
    end
end

uiScaleInstance = nil
function ApplyScale()
    if uiScaleInstance then
        uiScaleInstance.Scale = math.clamp(_G.XenoV5.UIScale or 100, 80, 130) / 100
    end
end

menuBlur = nil
function ApplyBlur(state)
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

-- [MOUSE]
function GetScreenCenter()
    if not camera then return Vector2.new(0, 0) end
    return Vector2.new(camera.ViewportSize.X / 2, camera.ViewportSize.Y / 2)
end

function MoveMouseToAbs(x, y)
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
        if VRS and VRS.SendMouseMoveEvent then
            VRS:SendMouseMoveEvent(x, y, game)
            return
        end
        if _G.XenoV5.AllowRelativeMouse and mousemoverel then
            local cur = UserInputService:GetMouseLocation()
            mousemoverel(x - cur.X, y - cur.Y)
        end
    end)
end

function TryActivateTool()
    pcall(function()
        local c = player.Character
        if not c then return end
        local t = c:FindFirstChildOfClass("Tool")
        if t then t:Activate() end
    end)
end

function DoMouseClickAt(x, y)
    pcall(function()
        if x and y then MoveMouseToAbs(x, y) end
        if mouse1click then mouse1click() return end
        if mouse1press and mouse1release then
            mouse1press()
            task.delay(0.03, function() pcall(mouse1release) end)
            return
        end
        if VRS and VRS.SendMouseButtonEvent then
            local cx, cy = x or mouse.X, y or mouse.Y
            if camera then
                local vp = camera.ViewportSize
                cx = math.clamp(cx, 0, vp.X)
                cy = math.clamp(cy, 0, vp.Y)
            end
            cx = math.floor(cx + 0.5)
            cy = math.floor(cy + 0.5)
            VRS:SendMouseButtonEvent(cx, cy, 0, true, game, 0)
            task.delay(0.03, function()
                pcall(function()
                    VRS:SendMouseButtonEvent(cx, cy, 0, false, game, 0)
                end)
            end)
            return
        end
        TryActivateTool()
    end)
end

-- [NOTIFY]
origAmbient = Lighting.Ambient
origBrightness = Lighting.Brightness
function Notify(title, text, duration)
    if _G.XenoV5 and _G.XenoV5.Notifications == false then return end
    pcall(function()
        game.StarterGui:SetCore("SendNotification", {
            Title = "🔥 " .. title, Text = text,
            Duration = duration or 3,
            Icon = "rbxassetid://6023426923"
        })
    end)
end

-- [SHADERS]
function C3(t) return Color3.fromRGB(t[1], t[2], t[3]) end

SHADER_PRESETS = {
    Sunrise = {clock=5.65,lat=35,bright=1.45,amb={22,26,38},out={26,36,58},
        diff=0.65,spec=0.45,soft=0.35,fogS=0,fogE=2500,fog={18,22,30},
        top={70,90,150},bot={255,110,40},stars=2000,moon=12,sun=6,bodies=true,
        aD=0.45,aC={135,150,190},aDec={68,78,105},glare=0.45,haze=3.5,
        ccC=0.22,ccS=0.14,ccB=-0.02,tint={240,244,255},
        blI=0.35,blS=24,blT=2.2,ray=0.12,dof=0.08},
    Day = {clock=14,lat=45,bright=2.2,amb={120,128,140},out={150,165,185},
        diff=1,spec=1,soft=0.2,fogS=0,fogE=6000,fog={175,195,215},
        top={140,180,230},bot={200,215,235},stars=0,moon=8,sun=12,bodies=true,
        aD=0.3,aC={190,210,235},aDec={120,140,170},glare=0.25,haze=1.4,
        ccC=0.1,ccS=0.1,ccB=0.02,tint={255,255,255},
        blI=0.2,blS=20,blT=2.6,ray=0.08,dof=0.04},
    Morning = {clock=7.4,lat=30,bright=1.7,amb={90,86,80},out={130,120,105},
        diff=0.85,spec=0.7,soft=0.5,fogS=0,fogE=3200,fog={205,190,170},
        top={255,190,140},bot={255,150,90},stars=200,moon=6,sun=14,bodies=true,
        aD=0.4,aC={225,200,175},aDec={150,120,95},glare=0.6,haze=4.5,
        ccC=0.16,ccS=0.18,ccB=0.01,tint={255,246,235},
        blI=0.45,blS=28,blT=2.0,ray=0.22,dof=0.1},
    Sunset = {clock=18.1,lat=25,bright=1.35,amb={60,40,45},out={95,55,50},
        diff=0.7,spec=0.6,soft=0.45,fogS=0,fogE=2600,fog={90,50,55},
        top={120,70,140},bot={255,120,50},stars=900,moon=10,sun=16,bodies=true,
        aD=0.5,aC={210,130,120},aDec={90,50,80},glare=0.75,haze=5,
        ccC=0.26,ccS=0.24,ccB=-0.03,tint={255,235,225},
        blI=0.55,blS=32,blT=1.9,ray=0.28,dof=0.12},
    Night = {clock=0,lat=50,bright=0.4,amb={14,16,26},out={18,22,38},
        diff=0.25,spec=0.35,soft=0.6,fogS=0,fogE=1400,fog={8,10,18},
        top={30,40,80},bot={10,12,25},stars=5000,moon=16,sun=0,bodies=true,
        aD=0.35,aC={60,75,120},aDec={20,25,45},glare=0.15,haze=2.5,
        ccC=0.3,ccS=-0.05,ccB=-0.05,tint={215,225,255},
        blI=0.5,blS=30,blT=1.7,ray=0.03,dof=0.14},
    DeepNight = {clock=0,lat=0,bright=0,amb={0,0,0},out={0,0,0},
        diff=0,spec=0,soft=1,fogS=0,fogE=380,fog={0,0,0},
        top={0,0,0},bot={0,0,0},stars=0,moon=0,sun=0,bodies=false,
        aD=0.9,aC={0,0,0},aDec={0,0,0},glare=0,haze=8,
        ccC=0.35,ccS=-0.4,ccB=-0.12,tint={255,255,255},
        blI=0,blS=20,blT=4,ray=0,dof=0.05},
    Storm = {clock=16.5,lat=60,bright=0.85,amb={55,58,62},out={70,74,80},
        diff=0.5,spec=0.55,soft=0.8,fogS=0,fogE=900,fog={60,64,70},
        top={70,74,82},bot={45,48,54},stars=0,moon=0,sun=0,bodies=false,
        aD=0.75,aC={110,116,124},aDec={45,48,55},glare=0.05,haze=9,
        ccC=0.34,ccS=-0.25,ccB=-0.05,tint={225,230,238},
        blI=0.2,blS=26,blT=2.4,ray=0.02,dof=0.16},
    Neon = {clock=0.5,lat=20,bright=1.1,amb={40,10,60},out={20,40,80},
        diff=0.6,spec=0.9,soft=0.3,fogS=0,fogE=1600,fog={25,5,45},
        top={255,40,180},bot={40,220,255},stars=3000,moon=10,sun=0,bodies=true,
        aD=0.5,aC={150,60,200},aDec={30,120,180},glare=0.9,haze=4,
        ccC=0.35,ccS=0.45,ccB=0,tint={245,235,255},
        blI=0.95,blS=36,blT=1.4,ray=0.2,dof=0.12},
    Winter = {clock=9.5,lat=65,bright=1.5,amb={110,120,135},out={145,160,180},
        diff=0.9,spec=0.85,soft=0.65,fogS=0,fogE=1800,fog={200,212,228},
        top={190,215,245},bot={225,235,250},stars=0,moon=6,sun=10,bodies=true,
        aD=0.55,aC={215,228,245},aDec={140,160,190},glare=0.35,haze=6.5,
        ccC=0.14,ccS=-0.08,ccB=0.03,tint={238,246,255},
        blI=0.4,blS=30,blT=2.1,ray=0.14,dof=0.09},
}
SHADER_PRESET_LIST = {"Sunrise","Day","Morning","Sunset",
    "Night","DeepNight","Storm","Neon","Winter"}

shaderFolder, shaderOriginals = nil, nil
function SetLP(p, v) pcall(function() Lighting[p] = v end) end

function ApplyRealisticShaders()
    if shaderFolder then shaderFolder:Destroy() shaderFolder = nil end
    pcall(function()
        for _, v in pairs(Lighting:GetChildren()) do
            if v.Name == "NormalniyRealisticShaders" then v:Destroy() end
        end
    end)
    if not shaderOriginals then
        shaderOriginals = {
            Technology = Lighting.Technology, ClockTime = Lighting.ClockTime,
            GeographicLatitude = Lighting.GeographicLatitude,
            Ambient = Lighting.Ambient, OutdoorAmbient = Lighting.OutdoorAmbient,
            Brightness = Lighting.Brightness, GlobalShadows = Lighting.GlobalShadows,
            EnvironmentDiffuseScale = Lighting.EnvironmentDiffuseScale,
            EnvironmentSpecularScale = Lighting.EnvironmentSpecularScale,
            ShadowSoftness = Lighting.ShadowSoftness,
            FogStart = Lighting.FogStart, FogEnd = Lighting.FogEnd,
            FogColor = Lighting.FogColor,
            ColorShift_Top = Lighting.ColorShift_Top,
            ColorShift_Bottom = Lighting.ColorShift_Bottom
        }
    end
    shaderFolder = Instance.new("Folder")
    shaderFolder.Name = "NormalniyRealisticShaders"
    shaderFolder.Parent = Lighting
    pcall(function() Lighting.Technology = Enum.Technology.Future end)
    local P = SHADER_PRESETS[_G.XenoV5.ShaderPreset or "Sunrise"]
        or SHADER_PRESETS.Sunrise
    local k = math.clamp(_G.XenoV5.ShaderIntensity or 1, 0.1, 2)
    local dark = (P.bright <= 0.01)
    SetLP("ClockTime", P.clock)
    SetLP("GeographicLatitude", P.lat)
    SetLP("GlobalShadows", not dark)
    SetLP("Brightness", P.bright * (dark and 0 or k))
    SetLP("Ambient", C3(P.amb))
    SetLP("OutdoorAmbient", C3(P.out))
    SetLP("EnvironmentDiffuseScale", P.diff * k)
    SetLP("EnvironmentSpecularScale", P.spec * k)
    SetLP("ShadowSoftness", P.soft)
    SetLP("FogStart", P.fogS)
    SetLP("FogEnd", math.max(120, P.fogE / math.max(k, 0.2)))
    SetLP("FogColor", C3(P.fog))
    SetLP("ColorShift_Top", C3(P.top))
    SetLP("ColorShift_Bottom", C3(P.bot))
    local sky = Instance.new("Sky")
    sky.Name = "RealisticSky"
    pcall(function()
        sky.StarCount = math.floor(P.stars * k)
        sky.MoonAngularSize = P.moon
        sky.SunAngularSize = P.sun
        sky.CelestialBodiesShown = P.bodies
    end)
    sky.Parent = shaderFolder
    local at = Instance.new("Atmosphere")
    at.Name = "RealisticAtmosphere"
    at.Density = math.clamp(P.aD * k, 0, 1)
    at.Offset = 0.12
    at.Color = C3(P.aC)
    at.Decay = C3(P.aDec)
    at.Glare = P.glare * k
    at.Haze = math.clamp(P.haze * k, 0, 10)
    at.Parent = shaderFolder
    local cc = Instance.new("ColorCorrectionEffect")
    cc.Name = "RealisticColorCorrection"
    cc.Contrast = P.ccC * k
    cc.Saturation = P.ccS * k
    cc.Brightness = P.ccB * k
    cc.TintColor = C3(P.tint)
    cc.Parent = shaderFolder
    local bl = Instance.new("BloomEffect")
    bl.Name = "RealisticBloom"
    bl.Intensity = P.blI * k
    bl.Size = P.blS
    bl.Threshold = P.blT
    bl.Parent = shaderFolder
    local sr = Instance.new("SunRaysEffect")
    sr.Name = "RealisticSunRays"
    sr.Intensity = P.ray * k
    sr.Spread = 0.85
    sr.Parent = shaderFolder
    local dof = Instance.new("DepthOfFieldEffect")
    dof.Name = "RealisticDepthOfField"
    dof.FarIntensity = P.dof * k
    dof.FocusDistance = 30
    dof.InFocusRadius = 22
    dof.NearIntensity = 0.05 * k
    dof.Parent = shaderFolder
end

function RemoveRealisticShaders()
    if shaderFolder then shaderFolder:Destroy() shaderFolder = nil end
    if shaderOriginals then
        for p, v in pairs(shaderOriginals) do SetLP(p, v) end
        shaderOriginals = nil
    end
    if _G.XenoV5.Fullbright then
        Lighting.Ambient = Color3.new(1, 1, 1)
        Lighting.Brightness = 2
    end
end
if _G.XenoV5.RealisticShaders then ApplyRealisticShaders() end

-- [GUI BASE]
uiName = "NormalniyMM2V5_5"
for _, name in pairs({"XenoV5_Titan_Pro","NormalniyMM2V5_5",
    "NormalniyMM2V4_0","NormalniyMM2V4_1","NormalniyMM2V4_2",
    "NormalniyMM2V4_3","NormalniyMM2V4_4","NormalniyMM2V5_Final",
    "NormalniyMM2V5_1","NormalniyMM2V5_2","NormalniyMM2V5_3",
    "NormalniyMM2V5_4","NormalniyMM2V5_4_1","NormalniyMM2V5_4_2",
    "NormalniyThreat","NormalniyVoteMaster"}) do
    if CoreGui:FindFirstChild(name) then CoreGui[name]:Destroy() end
    if player.PlayerGui:FindFirstChild(name) then
        player.PlayerGui[name]:Destroy()
    end
end
screenGui = Instance.new("ScreenGui")
screenGui.Name = uiName
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
local okParent = pcall(function() screenGui.Parent = CoreGui end)
if not okParent then screenGui.Parent = player.PlayerGui end

main = Instance.new("Frame", screenGui)
main.Size = UDim2.new(0, 700, 0, 500)
main.Position = UDim2.new(0.5, -350, 0.5, -250)
main.BackgroundColor3 = Color3.fromRGB(8, 8, 8)
main.BackgroundTransparency = 0.1
main.BorderSizePixel = 0
main.ClipsDescendants = true
Instance.new("UICorner", main).CornerRadius = UDim.new(0, 12)
RegisterBG(main, 0.1)
uiScaleInstance = Instance.new("UIScale", main)
stroke = Instance.new("UIStroke", main)
stroke.Color = GetAccent()
stroke.Thickness = 2
stroke.Transparency = 0.15
RegisterAccent(stroke, "Color")

topBar = Instance.new("Frame", main)
topBar.Size = UDim2.new(1, 0, 0, 38)
topBar.BackgroundColor3 = Color3.fromRGB(15, 15, 15)
topBar.BackgroundTransparency = 0.15
Instance.new("UICorner", topBar).CornerRadius = UDim.new(0, 12)
RegisterBG(topBar, 0.15)

title = Instance.new("TextLabel", topBar)
title.Size = UDim2.new(1, -50, 1, 0)
title.Position = UDim2.new(0, 15, 0, 0)
title.BackgroundTransparency = 1
title.TextColor3 = GetAccent()
title.Font = Enum.Font.GothamBlack
title.TextSize = 15
title.TextXAlignment = Enum.TextXAlignment.Left
title.ZIndex = 3
RegisterAccent(title, "TextColor3")
Loc(function()
    local mk = tostring(_G.XenoV5.MenuKey or "F4")
    if NYDecorOn() then
        title.Text = "🎄 NORMALNIY MM2 V" .. SCRIPT_VERSION
            .. "  [" .. mk .. "] ❄"
    else
        title.Text = "NORMALNIY MM2 V" .. SCRIPT_VERSION
            .. "  [" .. mk .. "]"
    end
end)

dragging, dragInput, dragStart, startPos = false, nil, nil, nil
topBar.InputBegan:Connect(function(input)
    if not Alive() then return end
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging = true
        dragStart = input.Position
        startPos = main.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                dragging = false
            end
        end)
    end
end)
topBar.InputChanged:Connect(function(input)
    if not Alive() then return end
    if input.UserInputType == Enum.UserInputType.MouseMovement then
        dragInput = input
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if not Alive() then return end
    if input == dragInput and dragging then
        local d = input.Position - dragStart
        main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X,
            startPos.Y.Scale, startPos.Y.Offset + d.Y)
    end
end)

closeBtn = Instance.new("TextButton", topBar)
closeBtn.Size = UDim2.new(0, 38, 0, 38)
closeBtn.Position = UDim2.new(1, -38, 0, 0)
closeBtn.BackgroundTransparency = 1
closeBtn.Text = ""
closeBtn.ZIndex = 4
closeIcon = Instance.new("ImageLabel", closeBtn)
closeIcon.Size = UDim2.new(0, 20, 0, 20)
closeIcon.Position = UDim2.new(0.5, -10, 0.5, -10)
closeIcon.BackgroundTransparency = 1
closeIcon.Image = "rbxassetid://5198838744"
closeIcon.ImageColor3 = Color3.fromRGB(255, 80, 80)
closeIcon.ZIndex = 4
closeBtn.MouseButton1Click:Connect(function()
    if not Alive() then return end
    SaveSettings(false)
    screenGui:Destroy()
end)

sidebar = Instance.new("ScrollingFrame", main)
sidebar.Size = UDim2.new(0, 160, 1, -38)
sidebar.Position = UDim2.new(0, 0, 0, 38)
sidebar.BackgroundColor3 = Color3.fromRGB(12, 12, 12)
sidebar.BackgroundTransparency = 0.2
sidebar.BorderSizePixel = 0
sidebar.ScrollBarThickness = 2
sidebar.CanvasSize = UDim2.new(0, 0, 0, 0)
pcall(function() sidebar.AutomaticCanvasSize = Enum.AutomaticSize.Y end)
RegisterBG(sidebar, 0.2)
content = Instance.new("Frame", main)
content.Size = UDim2.new(1, -160, 1, -38)
content.Position = UDim2.new(0, 160, 0, 38)
content.BackgroundTransparency = 1
tabLayout = Instance.new("UIListLayout", sidebar)
tabLayout.SortOrder = Enum.SortOrder.LayoutOrder
tabLayout.Padding = UDim.new(0, 2)

layoutOrderCounters = setmetatable({}, {__mode = "k"})
function NextOrder(parent)
    local n = (layoutOrderCounters[parent] or 0) + 1
    layoutOrderCounters[parent] = n
    return n
end

-- [NEW YEAR DECOR]
nyFolder, nySnowPart = nil, nil
nyGarland, nyGradient = nil, nil
nyBulbs = {}
nyUiSnow, nyFlakes = nil, {}
nyIceTop, nyIceSide = nil, nil
nyTree, nyTreeGlow, nyTreeImg = nil, nil, nil
nyPulseOn = false

function RemoveNewYear()
    if nyFolder then
        pcall(function() nyFolder:Destroy() end)
        nyFolder = nil
        nySnowPart = nil
    end
    if nyGarland then
        pcall(function() nyGarland:Destroy() end)
        nyGarland = nil
    end
    if nyGradient then
        pcall(function() nyGradient:Destroy() end)
        nyGradient = nil
    end
    if nyUiSnow then
        pcall(function() nyUiSnow:Destroy() end)
        nyUiSnow = nil
    end
    if nyTree then
        pcall(function() nyTree:Destroy() end)
        nyTree = nil
    end
    if nyIceTop then pcall(function() nyIceTop:Destroy() end) nyIceTop = nil end
    if nyIceSide then pcall(function() nyIceSide:Destroy() end) nyIceSide = nil end
    nyBulbs = {}
    nyFlakes = {}
    nyTreeGlow = nil
    nyTreeImg = nil
    nyPulseOn = false
    stroke.Thickness = 2
end

function BuildChristmasTree()
    nyTree = Instance.new("Frame", main)
    nyTree.Name = "NYTree"
    nyTree.Size = UDim2.new(0, 150, 0, 118)
    nyTree.Position = UDim2.new(0, 5, 1, -124)
    nyTree.BackgroundTransparency = 1
    nyTree.ZIndex = 7
    nyTree.Active = false
    nyTreeGlow = Instance.new("Frame", nyTree)
    nyTreeGlow.Size = UDim2.new(0, 118, 0, 106)
    nyTreeGlow.Position = UDim2.new(0.5, -59, 0, 8)
    nyTreeGlow.BackgroundColor3 = Color3.fromRGB(80, 255, 150)
    nyTreeGlow.BackgroundTransparency = 0.88
    nyTreeGlow.BorderSizePixel = 0
    nyTreeGlow.ZIndex = 7
    Instance.new("UICorner", nyTreeGlow).CornerRadius = UDim.new(1, 0)
    local glow2 = Instance.new("Frame", nyTree)
    glow2.Size = UDim2.new(0, 86, 0, 82)
    glow2.Position = UDim2.new(0.5, -43, 0, 20)
    glow2.BackgroundColor3 = Color3.fromRGB(170, 255, 205)
    glow2.BackgroundTransparency = 0.9
    glow2.BorderSizePixel = 0
    glow2.ZIndex = 7
    Instance.new("UICorner", glow2).CornerRadius = UDim.new(1, 0)
    nyTreeImg = Instance.new("ImageLabel", nyTree)
    nyTreeImg.BackgroundTransparency = 1
    nyTreeImg.Image = TREE_TEX
    nyTreeImg.ScaleType = Enum.ScaleType.Fit
    nyTreeImg.Size = UDim2.new(0, 104, 0, 104)
    nyTreeImg.Position = UDim2.new(0.5, -52, 0, 8)
    nyTreeImg.ZIndex = 8
    task.spawn(function()
        local phase = 0
        while Alive() and nyTree and nyTree.Parent do
            phase = phase + 1
            local soft = (phase % 2 == 0)
            if nyTreeGlow and nyTreeGlow.Parent then
                TweenService:Create(nyTreeGlow, TweenInfo.new(1.2), {
                    BackgroundTransparency = soft and 0.93 or 0.8
                }):Play()
            end
            if glow2 and glow2.Parent then
                TweenService:Create(glow2, TweenInfo.new(1.2), {
                    BackgroundTransparency = soft and 0.94 or 0.86
                }):Play()
            end
            if nyTreeImg and nyTreeImg.Parent then
                TweenService:Create(nyTreeImg, TweenInfo.new(1.2), {
                    ImageTransparency = soft and 0.06 or 0
                }):Play()
            end
            task.wait(1.25)
        end
    end)
end

function ApplyNewYear()
    RemoveNewYear()
    if not NYDecorOn() then return end
    nyFolder = Instance.new("Folder")
    nyFolder.Name = "NormalniyNewYear"
    nyFolder.Parent = workspace
    nySnowPart = Instance.new("Part")
    nySnowPart.Name = "SnowCloud"
    nySnowPart.Size = Vector3.new(160, 1, 160)
    nySnowPart.Transparency = 1
    nySnowPart.Anchored = true
    nySnowPart.CanCollide = false
    nySnowPart.CanQuery = false
    nySnowPart.Parent = nyFolder
    local em = Instance.new("ParticleEmitter")
    em.Texture = SNOW_TEX2
    em.Color = ColorSequence.new(Color3.fromRGB(240, 248, 255))
    em.Size = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.34),
        NumberSequenceKeypoint.new(1, 0.2)})
    em.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.08),
        NumberSequenceKeypoint.new(0.8, 0.35),
        NumberSequenceKeypoint.new(1, 1)})
    em.Lifetime = NumberRange.new(8, 12)
    em.Rate = 130
    em.Speed = NumberRange.new(0, 1)
    em.Acceleration = Vector3.new(1.5, -7, 0.8)
    em.Drag = 1.8
    em.Rotation = NumberRange.new(0, 360)
    em.RotSpeed = NumberRange.new(-50, 50)
    em.EmissionDirection = Enum.NormalId.Bottom
    em.SpreadAngle = Vector2.new(180, 180)
    em.LightEmission = 0.45
    em.LightInfluence = 0
    em.Parent = nySnowPart
    local em2 = Instance.new("ParticleEmitter")
    em2.Texture = SNOW_TEX
    em2.Color = ColorSequence.new(Color3.fromRGB(235, 245, 255))
    em2.Size = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.55),
        NumberSequenceKeypoint.new(1, 0.35)})
    em2.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.05),
        NumberSequenceKeypoint.new(0.85, 0.3),
        NumberSequenceKeypoint.new(1, 1)})
    em2.Lifetime = NumberRange.new(9, 14)
    em2.Rate = 45
    em2.Speed = NumberRange.new(0, 0.6)
    em2.Acceleration = Vector3.new(1.2, -5.5, 0.6)
    em2.Drag = 2.2
    em2.Rotation = NumberRange.new(0, 360)
    em2.RotSpeed = NumberRange.new(-70, 70)
    em2.EmissionDirection = Enum.NormalId.Bottom
    em2.SpreadAngle = Vector2.new(180, 180)
    em2.LightEmission = 0.55
    em2.LightInfluence = 0
    em2.Parent = nySnowPart
    nyIceTop = Instance.new("UIGradient", topBar)
    nyIceTop.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(150, 205, 255)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 255, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(120, 180, 235))})
    nyIceTop.Rotation = 90
    nyIceSide = Instance.new("UIGradient", sidebar)
    nyIceSide.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(170, 215, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(90, 130, 175))})
    nyIceSide.Rotation = 90
    nyGarland = Instance.new("Frame", main)
    nyGarland.Name = "NYGarland"
    nyGarland.Size = UDim2.new(1, -20, 0, 8)
    nyGarland.Position = UDim2.new(0, 10, 0, 34)
    nyGarland.BackgroundTransparency = 1
    nyGarland.ZIndex = 5
    local gl = Instance.new("UIListLayout", nyGarland)
    gl.FillDirection = Enum.FillDirection.Horizontal
    gl.HorizontalAlignment = Enum.HorizontalAlignment.Center
    gl.VerticalAlignment = Enum.VerticalAlignment.Center
    gl.Padding = UDim.new(0, 11)
    gl.SortOrder = Enum.SortOrder.LayoutOrder
    for i = 1, 22 do
        local b = Instance.new("Frame", nyGarland)
        b.LayoutOrder = i
        b.Size = UDim2.new(0, 7, 0, 7)
        b.BorderSizePixel = 0
        b.ZIndex = 5
        local m = i % 3
        if m == 0 then
            b.BackgroundColor3 = Color3.fromRGB(255, 55, 55)
        elseif m == 1 then
            b.BackgroundColor3 = Color3.fromRGB(55, 255, 110)
        else
            b.BackgroundColor3 = Color3.fromRGB(255, 215, 70)
        end
        Instance.new("UICorner", b).CornerRadius = UDim.new(1, 0)
        local g = Instance.new("UIGradient", b)
        g.Color = ColorSequence.new(Color3.new(1, 1, 1), b.BackgroundColor3)
        g.Rotation = 90
        table.insert(nyBulbs, b)
    end
    task.spawn(function()
        local phase = 0
        while Alive() and nyGarland and nyGarland.Parent do
            phase = phase + 1
            for i, b in ipairs(nyBulbs) do
                if b.Parent then
                    local on = ((i + phase) % 3) ~= 0
                    TweenService:Create(b, TweenInfo.new(0.4), {
                        BackgroundTransparency = on and 0 or 0.7,
                        Size = on and UDim2.new(0, 8, 0, 8)
                            or UDim2.new(0, 6, 0, 6)
                    }):Play()
                end
            end
            task.wait(0.45)
        end
    end)
    nyUiSnow = Instance.new("Frame", main)
    nyUiSnow.Name = "NYUiSnow"
    nyUiSnow.Size = UDim2.new(1, 0, 1, 0)
    nyUiSnow.BackgroundTransparency = 1
    nyUiSnow.ClipsDescendants = true
    nyUiSnow.ZIndex = 9
    nyUiSnow.Active = false
    for i = 1, 24 do
        local f = Instance.new("ImageLabel", nyUiSnow)
        f.BackgroundTransparency = 1
        f.Image = (i % 2 == 0) and SNOW_TEX or SNOW_TEX2
        f.ImageColor3 = Color3.fromRGB(238, 247, 255)
        f.ImageTransparency = 0.12 + math.random() * 0.35
        f.ScaleType = Enum.ScaleType.Fit
        local sz = math.random(11, 20)
        f.Size = UDim2.new(0, sz, 0, sz)
        f.ZIndex = 9
        f.Rotation = math.random(0, 360)
        table.insert(nyFlakes, {gui = f, x = math.random(), y = math.random(),
            sp = 0.03 + math.random() * 0.07,
            drift = (math.random() - 0.5) * 0.02,
            rot = (math.random() - 0.5) * 40})
    end
    task.spawn(function()
        local last = tick()
        while Alive() and nyUiSnow and nyUiSnow.Parent do
            local now = tick()
            local dt = math.min(now - last, 0.1)
            last = now
            for _, fl in ipairs(nyFlakes) do
                if fl.gui.Parent then
                    fl.y = fl.y + fl.sp * dt
                    fl.x = fl.x + fl.drift * dt
                    if fl.y > 1.05 then fl.y = -0.05 fl.x = math.random() end
                    if fl.x < -0.05 then fl.x = 1.05 end
                    if fl.x > 1.05 then fl.x = -0.05 end
                    fl.gui.Position = UDim2.new(fl.x, 0, fl.y, 0)
                    fl.gui.Rotation = fl.gui.Rotation + fl.rot * dt
                end
            end
            task.wait(0.03)
        end
    end)
    BuildChristmasTree()
    nyGradient = Instance.new("UIGradient", stroke)
    nyGradient.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 55, 55)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 255, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(55, 255, 110))})
    nyGradient.Rotation = 45
    nyPulseOn = true
    task.spawn(function()
        while Alive() and nyGradient and nyGradient.Parent do
            nyGradient.Rotation = (nyGradient.Rotation + 2) % 360
            task.wait(0.05)
        end
    end)
    task.spawn(function()
        while Alive() and nyPulseOn do
            TweenService:Create(stroke, TweenInfo.new(1.1),
                {Thickness = 3.4, Transparency = 0.05}):Play()
            task.wait(1.15)
            if not nyPulseOn then break end
            TweenService:Create(stroke, TweenInfo.new(1.1),
                {Thickness = 1.8, Transparency = 0.3}):Play()
            task.wait(1.15)
        end
    end)
end

-- [TOGGLE CORE]
activeBinding = nil
function SetFlag(flag, value, save)
    if not Alive() then return end
    if _G.XenoV5[flag] == value then return end
    _G.XenoV5[flag] = value
    UpdateToggleVisual(flag, value)
    for _, d in pairs(toggleRegistry) do
        if d.flag == flag and d.callback then pcall(d.callback, value) end
    end
    if save ~= false then RequestSave() end
end

function UpdateKeybindText(entry)
    pcall(function()
        if entry and entry.btn then
            entry.btn.Text = entry.key
                and ("[" .. entry.key.Name .. "]") or "[ None ]"
        end
    end)
end

function StartBinding(entry)
    if activeBinding then UpdateKeybindText(activeBinding) end
    activeBinding = entry
    pcall(function()
        entry.btn.Text = "[ Press ]"
        entry.btn.BackgroundColor3 = Color3.fromRGB(0, 200, 100)
    end)
end

function CancelBinding(entry)
    activeBinding = nil
    pcall(function()
        entry.btn.BackgroundColor3 = Color3.fromRGB(18, 18, 18)
    end)
    UpdateKeybindText(entry)
end

-- [MENU KEY]
menuKeyBinding = false
menuKeyBtn = nil
lastMenuToggle = 0

function GetMenuKeyCode()
    local nm = tostring(_G.XenoV5.MenuKey or "F4")
    local okK, k = pcall(function() return Enum.KeyCode[nm] end)
    if okK and k and k ~= Enum.KeyCode.Unknown then return k end
    return Enum.KeyCode.F4
end

function IsSafeMenuKey(k)
    local n = k.Name
    if n:match("^F%d+$") then return true end
    if n == "RightShift" or n == "LeftShift" then return true end
    if n == "RightControl" or n == "LeftControl" then return true end
    if n == "RightAlt" or n == "LeftAlt" then return true end
    if n == "Insert" or n == "Home" or n == "End" then return true end
    if n == "PageUp" or n == "PageDown" or n == "Tab" then return true end
    if n == "BackQuote" or n == "Backslash" then return true end
    return false
end

function UpdateMenuKeyBtn()
    if menuKeyBtn and menuKeyBtn.Parent then
        menuKeyBtn.Text = "[" .. tostring(_G.XenoV5.MenuKey or "F4") .. "]"
    end
end

function ToggleMenu()
    local now = tick()
    if now - lastMenuToggle < 0.2 then return end
    lastMenuToggle = now
    if not screenGui or not screenGui.Parent then return end
    if not main or not main.Parent then return end
    main.Visible = not main.Visible
    if main.Visible then
        pcall(function()
            local tb = UserInputService:GetFocusedTextBox()
            if tb then tb:ReleaseFocus() end
        end)
    end
end

UserInputService.InputBegan:Connect(function(input, gp)
    if not Alive() then return end
    if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
    local key = input.KeyCode
    if key == Enum.KeyCode.Unknown then return end
    if menuKeyBinding then
        if key == Enum.KeyCode.Escape then
            menuKeyBinding = false
        else
            _G.XenoV5.MenuKey = key.Name
            menuKeyBinding = false
            RequestSave()
            ApplyLanguage()
        end
        pcall(function()
            menuKeyBtn.BackgroundColor3 = Color3.fromRGB(18, 18, 18)
            menuKeyBtn.TextColor3 = GetAccent()
        end)
        UpdateMenuKeyBtn()
        return
    end
    if key ~= GetMenuKeyCode() then return end
    if activeBinding then return end
    local focused = nil
    pcall(function() focused = UserInputService:GetFocusedTextBox() end)
    if focused and not IsSafeMenuKey(key) then return end
    ToggleMenu()
end)

UserInputService.InputBegan:Connect(function(input, gp)
    if not Alive() then return end
    if gp then return end
    if menuKeyBinding then return end
    if input.UserInputType == Enum.UserInputType.Keyboard
        and input.KeyCode == GetMenuKeyCode() then
        return
    end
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
                pcall(function()
                    entry.btn.BackgroundColor3 = Color3.fromRGB(18, 18, 18)
                end)
                UpdateKeybindText(entry)
                RequestSave()
            elseif key == GetMenuKeyCode() then
                Notify("NORMALNIY", T("key_reserved"), 3)
                CancelBinding(entry)
            elseif key ~= Enum.KeyCode.Unknown then
                for _, o in pairs(keybindRegistry) do
                    if o ~= entry and o.key == key then
                        o.key = nil
                        UpdateKeybindText(o)
                    end
                end
                entry.key = key
                activeBinding = nil
                pcall(function()
                    entry.btn.BackgroundColor3 = Color3.fromRGB(18, 18, 18)
                end)
                UpdateKeybindText(entry)
                RequestSave()
            end
        elseif input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.MouseButton2 then
            CancelBinding(activeBinding)
        end
        return
    end
    if input.UserInputType == Enum.UserInputType.Keyboard then
        for _, e in pairs(keybindRegistry) do
            if e.key and input.KeyCode == e.key
                and e.key ~= GetMenuKeyCode() then
                if e.type == "toggle" then
                    SetFlag(e.flag, not _G.XenoV5[e.flag])
                elseif e.type == "action" and e.callback then
                    pcall(e.callback)
                end
            end
        end
    end
    if input.KeyCode == Enum.KeyCode.Space and _G.XenoV5.InfJump then
        local c = player.Character
        if c and c:FindFirstChild("Humanoid") then
            c.Humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
        end
    end
end)

-- [UI BUILDERS]
sectionContainers = {}
function CreateTab(nameKey, icon)
    local btn = Instance.new("TextButton", sidebar)
    btn.LayoutOrder = NextOrder(sidebar)
    btn.Size = UDim2.new(1, -8, 0, 30)
    btn.Position = UDim2.new(0, 4, 0, 0)
    btn.BackgroundColor3 = Color3.fromRGB(18, 18, 18)
    btn.BackgroundTransparency = 0.1
    btn.TextColor3 = Color3.fromRGB(180, 180, 180)
    btn.Font = Enum.Font.GothamSemibold
    btn.TextSize = 12
    btn.TextXAlignment = Enum.TextXAlignment.Left
    btn.BorderSizePixel = 0
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
    Loc(function()
        btn.Text = "  " .. icon .. "  " .. Deco() .. T(nameKey)
    end)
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
        if RefreshWhitelistUI then pcall(RefreshWhitelistUI) end
        if RefreshThreatUI then pcall(RefreshThreatUI) end
        if RefreshVoteLists then pcall(RefreshVoteLists) end
        if RefreshUsersUI then pcall(RefreshUsersUI) end
    end)
    table.insert(pages, {Btn = btn, Page = page, Name = nameKey})
    return page
end

function CreateSection(parent, key)
    local header = Instance.new("TextButton", parent)
    header.LayoutOrder = NextOrder(parent)
    header.Size = UDim2.new(0.95, 0, 0, 26)
    header.BackgroundTransparency = 1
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
    local function setText()
        header.Text = (open and "▼  ◈  " or "▶  ◈  ")
            .. Deco() .. T(key):upper() .. " ◈"
    end
    Loc(setText)
    header.MouseButton1Click:Connect(function()
        if not Alive() then return end
        open = not open
        container.Visible = open
        setText()
    end)
    return container
end

function GetHost(parent)
    return sectionContainers[parent] or parent
end

function CreateToggle(parent, key, flag, callback)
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
    label.TextColor3 = Color3.new(0.95, 0.95, 0.95)
    label.Font = Enum.Font.Gotham
    label.TextSize = 12
    label.TextXAlignment = Enum.TextXAlignment.Left
    Loc(function() label.Text = T(key) end)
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
    btn.BackgroundColor3 = _G.XenoV5[flag] and GetAccent()
        or Color3.fromRGB(50, 50, 50)
    btn.Text = ""
    Instance.new("UICorner", btn).CornerRadius = UDim.new(1, 0)
    local circle = Instance.new("Frame", btn)
    circle.Size = UDim2.new(0, 18, 0, 18)
    circle.Position = _G.XenoV5[flag]
        and UDim2.new(1, -20, 0.5, -9) or UDim2.new(0, 2, 0.5, -9)
    circle.BackgroundColor3 = Color3.new(1, 1, 1)
    Instance.new("UICorner", circle).CornerRadius = UDim.new(1, 0)
    local id = "toggle_" .. flag
    local keyEntry = {type = "toggle", flag = flag, id = id,
        key = nil, btn = keybindBtn}
    if savedData.keybinds and savedData.keybinds[id] then
        local sb = savedData.keybinds[id]
        if sb.key then
            pcall(function() keyEntry.key = Enum.KeyCode[sb.key] end)
        end
    end
    table.insert(keybindRegistry, keyEntry)
    table.insert(toggleRegistry, {flag = flag, btn = btn,
        circle = circle, callback = callback})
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

function CreateButton(parent, key, callback)
    local host = GetHost(parent)
    local ws = (host == parent) and 0.95 or 1
    local btn = Instance.new("TextButton", host)
    btn.LayoutOrder = NextOrder(host)
    btn.Size = UDim2.new(ws, 0, 0, 38)
    btn.BackgroundColor3 = Color3.fromRGB(28, 28, 28)
    btn.BackgroundTransparency = 0.05
    btn.TextColor3 = Color3.new(0.95, 0.95, 0.95)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 12
    btn.BorderSizePixel = 0
    btn.TextXAlignment = Enum.TextXAlignment.Left
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
    RegisterBG(btn, 0.05)
    Loc(function() btn.Text = "   " .. T(key) end)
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
    local id = "button_" .. key
    local keyEntry = {type = "action", callback = callback, id = id,
        key = nil, btn = keybindBtn}
    if savedData.keybinds and savedData.keybinds[id] then
        local sb = savedData.keybinds[id]
        if sb.key then
            pcall(function() keyEntry.key = Enum.KeyCode[sb.key] end)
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

function CreateSlider(parent, key, flag, min, max, default,
    decimals, callback)
    decimals = decimals or 0
    if _G.XenoV5[flag] == nil then _G.XenoV5[flag] = default end
    local step = 1 / math.pow(10, decimals)
    local function fmt(v)
        return string.format("%." .. decimals .. "f", v)
    end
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
    label.TextColor3 = Color3.new(0.95, 0.95, 0.95)
    label.Font = Enum.Font.Gotham
    label.TextSize = 12
    label.TextXAlignment = Enum.TextXAlignment.Left
    Loc(function() label.Text = T(key) end)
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
        local ap = sliderBg.AbsolutePosition.X
        local as = sliderBg.AbsoluteSize.X
        if as <= 0 then return end
        local ratio = math.clamp((x - ap) / as, 0, 1)
        local raw = min + ((max - min) * ratio)
        _G.XenoV5[flag] = math.floor(raw / step + 0.5) * step
        updateVisual()
        if callback then pcall(callback, _G.XenoV5[flag]) end
    end
    sliderBg.InputBegan:Connect(function(input)
        if not Alive() then return end
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            draggingSlider = true
            setInput(input.Position.X)
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if not Alive() then return end
        if draggingSlider and (
            input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch) then
            setInput(input.Position.X)
        end
    end)
    UserInputService.InputEnded:Connect(function(input)
        if not Alive() then return end
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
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

function CreateDropdown(parent, key, flag, options, default, callback)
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
    label.TextColor3 = Color3.new(0.95, 0.95, 0.95)
    label.Font = Enum.Font.Gotham
    label.TextSize = 12
    label.TextXAlignment = Enum.TextXAlignment.Left
    Loc(function() label.Text = T(key) end)
    local dropBtn = Instance.new("TextButton", frame)
    dropBtn.Size = UDim2.new(0, 110, 0, 24)
    dropBtn.Position = UDim2.new(1, -122, 0.5, -12)
    dropBtn.BackgroundColor3 = Color3.fromRGB(18, 18, 18)
    dropBtn.TextColor3 = GetAccent()
    dropBtn.Font = Enum.Font.GothamBold
    dropBtn.TextSize = 11
    dropBtn.BorderSizePixel = 0
    Instance.new("UICorner", dropBtn).CornerRadius = UDim.new(0, 5)
    RegisterAccent(dropBtn, "TextColor3")
    local open = false
    local function refresh()
        dropBtn.Text = "   " .. tostring(_G.XenoV5[flag])
    end
    local function setOpen(state)
        open = state
        if state then
            frame.Size = UDim2.new(ws, 0, 0, 40 + (#options * 26) + 8)
        else
            frame.Size = UDim2.new(ws, 0, 0, 40)
        end
    end
    for i, opt in ipairs(options) do
        local ob = Instance.new("TextButton", frame)
        ob.Position = UDim2.new(0, 8, 0, 40 + ((i - 1) * 26))
        ob.Size = UDim2.new(1, -16, 0, 22)
        ob.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
        ob.Text = "  " .. opt
        ob.TextXAlignment = Enum.TextXAlignment.Left
        ob.TextColor3 = Color3.fromRGB(220, 220, 220)
        ob.Font = Enum.Font.Gotham
        ob.TextSize = 11
        ob.BorderSizePixel = 0
        Instance.new("UICorner", ob).CornerRadius = UDim.new(0, 4)
        ob.MouseButton1Click:Connect(function()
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

function CreateTextBox(parent, key, flag, hint)
    local host = GetHost(parent)
    local ws = (host == parent) and 0.95 or 1
    local frame = Instance.new("Frame", host)
    frame.LayoutOrder = NextOrder(host)
    frame.Size = UDim2.new(ws, 0, 0, 48)
    frame.BackgroundColor3 = Color3.fromRGB(22, 22, 22)
    frame.BackgroundTransparency = 0.05
    frame.BorderSizePixel = 0
    Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 8)
    RegisterBG(frame, 0.05)
    local label = Instance.new("TextLabel", frame)
    label.Size = UDim2.new(1, -20, 0, 16)
    label.Position = UDim2.new(0, 10, 0, 3)
    label.BackgroundTransparency = 1
    label.TextColor3 = Color3.new(0.95, 0.95, 0.95)
    label.Font = Enum.Font.Gotham
    label.TextSize = 11
    label.TextXAlignment = Enum.TextXAlignment.Left
    Loc(function() label.Text = T(key) end)
    local box = Instance.new("TextBox", frame)
    box.Size = UDim2.new(1, -20, 0, 22)
    box.Position = UDim2.new(0, 10, 0, 21)
    box.BackgroundColor3 = Color3.fromRGB(15, 15, 15)
    box.Text = tostring(_G.XenoV5[flag] or "")
    box.PlaceholderText = hint or ""
    box.PlaceholderColor3 = Color3.fromRGB(110, 110, 110)
    box.TextColor3 = GetAccent()
    box.Font = Enum.Font.Gotham
    box.TextSize = 11
    box.ClearTextOnFocus = false
    box.TextXAlignment = Enum.TextXAlignment.Left
    Instance.new("UICorner", box).CornerRadius = UDim.new(0, 5)
    RegisterAccent(box, "TextColor3")
    box.FocusLost:Connect(function()
        if not Alive() then return end
        _G.XenoV5[flag] = box.Text
        RebuildWhitelist()
        RequestSave()
        if RefreshWhitelistUI then pcall(RefreshWhitelistUI) end
        if RefreshVoteLists then pcall(RefreshVoteLists) end
    end)
    return box
end

function CreateInfoLabel(parent, height, debugOnly)
    local host = GetHost(parent)
    local ws = (host == parent) and 0.95 or 1
    local f = Instance.new("TextLabel", host)
    f.LayoutOrder = NextOrder(host)
    f.Size = UDim2.new(ws, 0, 0, height or 46)
    f.BackgroundColor3 = Color3.fromRGB(18, 18, 18)
    f.BackgroundTransparency = 0.1
    f.Text = "---"
    f.TextColor3 = Color3.fromRGB(160, 200, 255)
    f.Font = Enum.Font.Gotham
    f.TextSize = 10
    f.TextWrapped = true
    f.TextYAlignment = Enum.TextYAlignment.Top
    Instance.new("UICorner", f).CornerRadius = UDim.new(0, 6)
    RegisterBG(f, 0.1)
    if debugOnly then
        table.insert(debugLabels, f)
        f.Visible = DebugOn()
    end
    return f
end

function CreateListFrame(parent)
    local host = GetHost(parent)
    local ws = (host == parent) and 0.95 or 1
    local f = Instance.new("Frame", host)
    f.LayoutOrder = NextOrder(host)
    f.Size = UDim2.new(ws, 0, 0, 0)
    f.BackgroundTransparency = 1
    pcall(function() f.AutomaticSize = Enum.AutomaticSize.Y end)
    local l = Instance.new("UIListLayout", f)
    l.Padding = UDim.new(0, 5)
    l.SortOrder = Enum.SortOrder.LayoutOrder
    return f
end

function CreateMenuKeyRow(parent)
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
    label.Size = UDim2.new(1, -140, 1, 0)
    label.Position = UDim2.new(0, 12, 0, 0)
    label.BackgroundTransparency = 1
    label.TextColor3 = Color3.new(0.95, 0.95, 0.95)
    label.Font = Enum.Font.Gotham
    label.TextSize = 12
    label.TextXAlignment = Enum.TextXAlignment.Left
    Loc(function() label.Text = T("menu_key") end)
    menuKeyBtn = Instance.new("TextButton", frame)
    menuKeyBtn.Size = UDim2.new(0, 110, 0, 24)
    menuKeyBtn.Position = UDim2.new(1, -122, 0.5, -12)
    menuKeyBtn.BackgroundColor3 = Color3.fromRGB(18, 18, 18)
    menuKeyBtn.TextColor3 = GetAccent()
    menuKeyBtn.Font = Enum.Font.GothamBold
    menuKeyBtn.TextSize = 10
    menuKeyBtn.BorderSizePixel = 0
    Instance.new("UICorner", menuKeyBtn).CornerRadius = UDim.new(0, 5)
    RegisterAccent(menuKeyBtn, "TextColor3")
    UpdateMenuKeyBtn()
    menuKeyBtn.MouseButton1Click:Connect(function()
        if not Alive() then return end
        menuKeyBinding = true
        menuKeyBtn.Text = "[ Press ]"
        menuKeyBtn.BackgroundColor3 = Color3.fromRGB(0, 200, 100)
        menuKeyBtn.TextColor3 = Color3.new(0, 0, 0)
    end)
    return frame
end

function MakeAvatar(parent, userId, size, x, y)
    local av = Instance.new("ImageLabel", parent)
    av.Size = UDim2.new(0, size, 0, size)
    av.Position = UDim2.new(0, x, 0, y)
    av.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
    av.BorderSizePixel = 0
    av.Image = "rbxthumb://type=AvatarHeadShot&id="
        .. tostring(userId) .. "&w=150&h=150"
    Instance.new("UICorner", av).CornerRadius = UDim.new(1, 0)
    return av
end

function MakeNameBlock(parent, disp, name, x, w, h)
    local d = Instance.new("TextLabel", parent)
    d.Size = UDim2.new(0, w, 0, 15)
    d.Position = UDim2.new(0, x, 0, 4)
    d.BackgroundTransparency = 1
    d.Text = disp
    d.TextColor3 = Color3.new(1, 1, 1)
    d.Font = Enum.Font.GothamBold
    d.TextSize = 11
    d.TextXAlignment = Enum.TextXAlignment.Left
    d.TextTruncate = Enum.TextTruncate.AtEnd
    local u = Instance.new("TextLabel", parent)
    u.Size = UDim2.new(0, w, 0, 13)
    u.Position = UDim2.new(0, x, 0, 19)
    u.BackgroundTransparency = 1
    u.Text = "@" .. name
    u.TextColor3 = Color3.fromRGB(165, 165, 165)
    u.Font = Enum.Font.Gotham
    u.TextSize = 10
    u.TextXAlignment = Enum.TextXAlignment.Left
    u.TextTruncate = Enum.TextTruncate.AtEnd
    return d, u
end

-- [FINDER + SEASON PATHS]
findCache = {}
function FindAny(name, ttl)
    local now = tick()
    local c = findCache[name]
    if c and c.i and c.i.Parent and now - c.t < (ttl or 3) then
        return c.i
    end
    local okF, res = pcall(function()
        return workspace:FindFirstChild(name, true)
    end)
    local inst = nil
    if okF then inst = res end
    findCache[name] = {i = inst, t = now}
    return inst
end

lobbyCache = {t = 0, inst = nil, season = nil}
function GetLobby()
    local now = tick()
    if lobbyCache.inst and lobbyCache.inst.Parent
        and lobbyCache.season == Season() and now - lobbyCache.t < 3 then
        return lobbyCache.inst
    end
    local order
    if IsNY() then
        order = {"Lobby", "RegularLobby"}
    else
        order = {"RegularLobby", "Lobby"}
    end
    local found = nil
    for _, n in ipairs(order) do
        local direct = workspace:FindFirstChild(n)
        if direct then found = direct break end
    end
    if not found then
        for _, n in ipairs(order) do
            local okL, r = pcall(function()
                return workspace:FindFirstChild(n, true)
            end)
            if okL and r then found = r break end
        end
    end
    lobbyCache = {t = now, inst = found, season = Season()}
    return found
end

function GetPads()
    local out = {}
    local lobby = GetLobby()
    local padsFolder = lobby and lobby:FindFirstChild("VotePads")
    if not padsFolder then padsFolder = FindAny("VotePads", 3) end
    local containers = {}
    if IsNY() then
        if padsFolder then table.insert(containers, padsFolder) end
        if lobby then table.insert(containers, lobby) end
    else
        if lobby then table.insert(containers, lobby) end
        if padsFolder then table.insert(containers, padsFolder) end
    end
    table.insert(containers, workspace)
    for _, cont in ipairs(containers) do
        for _, ch in pairs(cont:GetChildren()) do
            local idx = ch.Name:lower():match("^votepad(%d+)$")
            if idx then
                local n = tonumber(idx)
                local dup = false
                for _, e in ipairs(out) do
                    if e.index == n then dup = true break end
                end
                if not dup then
                    table.insert(out, {pad = ch, index = n})
                end
            end
        end
        if #out > 0 then break end
    end
    if #out == 0 then
        for i = 1, 6 do
            local p = FindAny("VotePad" .. i, 3)
            if p then table.insert(out, {pad = p, index = i}) end
        end
    end
    table.sort(out, function(a, b) return a.index < b.index end)
    return out
end

function PadTarget(pad, idx)
    local lobby = GetLobby()
    if lobby then
        local vf = lobby:FindFirstChild("VotePads")
        if vf then
            local d = vf:FindFirstChild("Detector" .. idx, true)
            if d and d:IsA("BasePart") then return d end
        end
    end
    local par = pad.Parent
    if par then
        local d = par:FindFirstChild("Detector" .. idx, true)
        if d and d:IsA("BasePart") then return d end
    end
    local root = FindAny("VotePads", 5)
    if root then
        local d = root:FindFirstChild("Detector" .. idx, true)
        if d and d:IsA("BasePart") then return d end
    end
    local p = pad:FindFirstChild("Pad", true)
    if p and p:IsA("BasePart") then return p end
    if pad:IsA("BasePart") then return pad end
    return pad:FindFirstChildWhichIsA("BasePart", true)
end

-- [ROLES]
function IsFakeTool(t)
    if not t then return false end
    local okA, v = pcall(function()
        return t:GetAttribute("NormalniyFake")
    end)
    return okA and v == true
end

function ClassifyToolName(name)
    local n = tostring(name):lower()
    if n:find("knife") or n:find("murder")
        or n:find("blade") or n:find("killer") then
        return "Murderer"
    end
    if n:find("gun") or n:find("revolver") or n:find("pistol")
        or n:find("sheriff") or n:find("deagle") or n:find("colt")
        or n:find("beretta") or n:find("shoot") or n:find("police") then
        return "Sheriff"
    end
    return nil
end

function GetPlayerRole(p)
    if not p then return "Innocent" end
    local c = p.Character
    if c then
        for _, t in pairs(c:GetChildren()) do
            if t:IsA("Tool") and not IsFakeTool(t) then
                local r = ClassifyToolName(t.Name)
                if r then return r end
            end
        end
    end
    local bp = p:FindFirstChild("Backpack")
    if bp then
        for _, t in pairs(bp:GetChildren()) do
            if t:IsA("Tool") and not IsFakeTool(t) then
                local r = ClassifyToolName(t.Name)
                if r then return r end
            end
        end
    end
    local okA, attr = pcall(function() return p:GetAttribute("Role") end)
    if okA and type(attr) == "string" then
        local a = attr:lower()
        if a:find("murder") or a:find("knife") then return "Murderer" end
        if a:find("sheriff") or a:find("gun") then return "Sheriff" end
    end
    return "Innocent"
end

function IsCharAlive(c)
    if not c or not c.Parent then return false end
    local h = c:FindFirstChild("Humanoid")
    local r = c:FindFirstChild("HumanoidRootPart")
    return h and r and h.Health > 0
end

function GetEquippedRole()
    local c = player.Character
    if not c then return nil end
    for _, t in pairs(c:GetChildren()) do
        if t:IsA("Tool") and not IsFakeTool(t) then
            local r = ClassifyToolName(t.Name)
            if r then return r end
        end
    end
    return nil
end
function HasGunEquipped() return GetEquippedRole() == "Sheriff" end
function HasKnifeEquipped() return GetEquippedRole() == "Murderer" end
function HasGunAnywhere()
    local c = player.Character
    if c then
        for _, t in pairs(c:GetChildren()) do
            if t:IsA("Tool") and not IsFakeTool(t)
                and ClassifyToolName(t.Name) == "Sheriff" then
                return true
            end
        end
    end
    local bp = player:FindFirstChild("Backpack")
    if bp then
        for _, t in pairs(bp:GetChildren()) do
            if t:IsA("Tool") and not IsFakeTool(t)
                and ClassifyToolName(t.Name) == "Sheriff" then
                return true
            end
        end
    end
    return false
end
function IsLocalMurderer()
    return GetPlayerRole(player) == "Murderer"
end
function GetMurderer()
    for _, p in pairs(Players:GetPlayers()) do
        if p ~= player and not IsWhitelisted(p)
            and GetPlayerRole(p) == "Murderer"
            and IsCharAlive(p.Character) then
            return p.Character
        end
    end
    return nil
end
function GetSheriff()
    for _, p in pairs(Players:GetPlayers()) do
        if p ~= player and not IsWhitelisted(p)
            and GetPlayerRole(p) == "Sheriff"
            and IsCharAlive(p.Character) then
            return p.Character
        end
    end
    return nil
end
function GetMurdererPlayer()
    for _, p in pairs(Players:GetPlayers()) do
        if p ~= player and not IsWhitelisted(p)
            and GetPlayerRole(p) == "Murderer"
            and IsCharAlive(p.Character) then
            return p
        end
    end
    return nil
end
function GetSheriffPlayer()
    for _, p in pairs(Players:GetPlayers()) do
        if p ~= player and not IsWhitelisted(p)
            and GetPlayerRole(p) == "Sheriff"
            and IsCharAlive(p.Character) then
            return p
        end
    end
    return nil
end

-- [FLING]
function SkidFling(TargetPlayer)
    if not Alive() or flingBusy then return end
    if IsWhitelisted(TargetPlayer) then return end
    local Character = Player.Character
    local Humanoid = Character and Character:FindFirstChildOfClass("Humanoid")
    local RootPart = Humanoid and Humanoid.RootPart
    if not (Character and Humanoid and RootPart) then return end
    if Humanoid.Health <= 0 then return end
    local TCharacter = TargetPlayer and TargetPlayer.Character
    if not TCharacter then return end
    local THumanoid = TCharacter:FindFirstChildOfClass("Humanoid")
    if not THumanoid or THumanoid.Health <= 0 or THumanoid.Sit then return end
    local targetParts = {}
    local names = {"HumanoidRootPart","Head","Torso","UpperTorso",
        "LowerTorso","Left Arm","Right Arm","Left Leg","Right Leg",
        "LeftHand","RightHand","LeftFoot","RightFoot",
        "LeftLowerArm","RightLowerArm","LeftLowerLeg","RightLowerLeg",
        "LeftUpperArm","RightUpperArm","LeftUpperLeg","RightUpperLeg"}
    for _, n in pairs(names) do
        local p = TCharacter:FindFirstChild(n)
        if p and p:IsA("BasePart") then table.insert(targetParts, p) end
    end
    if #targetParts == 0 then
        local any = TCharacter:FindFirstChildWhichIsA("BasePart")
        if any then table.insert(targetParts, any) else return end
    end
    local function SameChar()
        return Alive() and Player.Character == Character
            and RootPart.Parent and Humanoid.Health > 0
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
    for _, p in pairs(Character:GetDescendants()) do
        if p:IsA("BasePart") then
            savedCollide[p] = p.CanCollide
            p.CanCollide = true
        end
    end
    local savedProps = RootPart.CustomPhysicalProperties
    pcall(function()
        RootPart.CustomPhysicalProperties =
            PhysicalProperties.new(100, 0.3, 0.5, 0, 0)
    end)
    local function GetDir()
        if mode == "Up" then return Vector3.new(0, velMag, 0) end
        if mode == "Side" then
            return RootPart.CFrame.RightVector * (velMag * sideSign)
        end
        return Vector3.new(0, -velMag, 0)
    end
    local function GetOff(off)
        if mode == "Up" then return CFrame.new(0, -off, 0) end
        if mode == "Side" then
            local v = RootPart.CFrame.RightVector * (-sideSign * off)
                + Vector3.new(0, 0.2, 0)
            return CFrame.new(v)
        end
        return CFrame.new(0, off, 0)
    end
    local function GetImpulse(bp)
        if mode == "Up" then return Vector3.new(0, 10000, 0) end
        if mode == "Side" and bp then
            return bp.CFrame.RightVector * (10000 * sideSign)
        end
        return Vector3.new(0, -10000, 0)
    end
    pcall(function() workspace.FallenPartsDestroyHeight = 0 / 0 end)
    local BV, BAV
    pcall(function()
        BV = Instance.new("BodyVelocity")
        BV.MaxForce = Vector3.new(9e9, 9e9, 9e9)
        BV.Velocity = GetDir()
        BV.Parent = RootPart
        BAV = Instance.new("BodyAngularVelocity")
        BAV.MaxTorque = Vector3.new(9e9, 9e9, 9e9)
        BAV.AngularVelocity = Vector3.new(50000, 50000, 50000)
        BAV.Parent = RootPart
        Humanoid:SetStateEnabled(Enum.HumanoidStateType.Seated, false)
        Humanoid.PlatformStand = true
        local function FPos(bp, off, Ang)
            if not SameChar() or not FlingActive then return end
            if not bp or not bp.Parent then return end
            RootPart.CFrame = CFrame.new(bp.Position) * GetOff(off) * Ang
            local d = GetDir()
            RootPart.Velocity = d
            RootPart.RotVelocity = Vector3.new(9e8, 9e8, 9e8)
            if BV then BV.Velocity = d end
            if BAV then
                BAV.AngularVelocity = Vector3.new(50000, 50000, 50000)
            end
            pcall(function()
                bp.Velocity = GetImpulse(bp)
                bp.RotVelocity = Vector3.new(500, 500, 500)
            end)
        end
        local Time = tick()
        local Angle = 0
        local idx = 1
        while Alive() and FlingActive and SameChar()
            and tick() - Time < 2.5 do
            local bp = targetParts[idx]
            idx = (idx % #targetParts) + 1
            if bp and bp.Parent then
                Angle = Angle + 140
                FPos(bp, 0.8, CFrame.Angles(math.rad(90), 0, 0))
                task.wait()
                FPos(bp, 0.15, CFrame.Angles(math.rad(Angle), 0, 0))
                task.wait()
            else
                task.wait()
            end
        end
    end)
    pcall(function() if BV then BV:Destroy() end end)
    pcall(function() if BAV then BAV:Destroy() end end)
    pcall(function()
        Humanoid.PlatformStand = false
        Humanoid:SetStateEnabled(Enum.HumanoidStateType.Seated, true)
    end)
    for p, can in pairs(savedCollide) do
        if p and p.Parent then pcall(function() p.CanCollide = can end) end
    end
    pcall(function() RootPart.CustomPhysicalProperties = savedProps end)
    pcall(function()
        workspace.FallenPartsDestroyHeight = getgenv().FPDH
    end)
    local t0 = tick()
    while SameChar() and tick() - t0 < 3 do
        RootPart.CFrame = oldPos * CFrame.new(0, 0.5, 0)
        pcall(function()
            Character:SetPrimaryPartCFrame(oldPos * CFrame.new(0, 0.5, 0))
        end)
        pcall(function()
            Humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
        end)
        for _, p in pairs(Character:GetChildren()) do
            if p:IsA("BasePart") then
                p.Velocity = Vector3.new()
                p.RotVelocity = Vector3.new()
            end
        end
        if (RootPart.Position - oldPos.Position).Magnitude < 25 then break end
        task.wait()
    end
    flingBusy = false
    currentFlingTarget = nil
    FlingActive = false
end

function PrepareFlingOldPos()
    pcall(function()
        local c = player.Character
        if getgenv and c and c:FindFirstChild("HumanoidRootPart") then
            if not getgenv().OldPos then
                getgenv().OldPos = c.HumanoidRootPart.CFrame
            end
        end
    end)
end

allFlingThreadRunning = false
sheriffFlingThreadRunning = false
murdererFlingThreadRunning = false
manualFlingCount = 0
function RefreshFlingActive()
    FlingActive = flingBusy or manualFlingCount > 0
        or (_G.XenoV5.Fling and allFlingThreadRunning)
        or (_G.XenoV5.FlingSheriff and sheriffFlingThreadRunning)
        or (_G.XenoV5.FlingMurderer and murdererFlingThreadRunning)
end

function OneShotFling(target)
    if not Alive() then return false end
    if IsWhitelisted(target) then
        Notify("NORMALNIY", T("in_wl"), 2)
        return false
    end
    if not target or not IsCharAlive(target.Character) then
        Notify("NORMALNIY", "Target not found!", 2)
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
                                if p ~= player and not IsWhitelisted(p)
                                    and IsCharAlive(p.Character) then
                                    table.insert(targets, p)
                                end
                            end
                            if #targets == 0 then
                                task.wait(0.5)
                            else
                                for _, t in pairs(targets) do
                                    if not _G.XenoV5.Fling or not Alive() then
                                        break
                                    end
                                    if IsCharAlive(player.Character) then
                                        PrepareFlingOldPos()
                                        pcall(function() SkidFling(t) end)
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
                        local t = GetSheriffPlayer()
                        if t and IsCharAlive(t.Character)
                            and IsCharAlive(player.Character) then
                            PrepareFlingOldPos()
                            pcall(function() SkidFling(t) end)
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
                        local t = GetMurdererPlayer()
                        if t and IsCharAlive(t.Character)
                            and IsCharAlive(player.Character) then
                            PrepareFlingOldPos()
                            pcall(function() SkidFling(t) end)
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

deathFlingDebounce = false
connectedDeathChars = setmetatable({}, {__mode = "k"})
function TryFlingMurdererAfterDeath()
    if not _G.XenoV5.FlingMurdererIfDied then return end
    if deathFlingDebounce then return end
    deathFlingDebounce = true
    task.spawn(function()
        pcall(function()
            task.wait(0.25)
            if not _G.XenoV5.FlingMurdererIfDied or not Alive() then return end
            local m = GetMurdererPlayer()
            if not m or not IsCharAlive(m.Character) then return end
            local timeout = tick() + 10
            local c = player.Character
            local h = c and c:FindFirstChildOfClass("Humanoid")
            local r = c and c:FindFirstChild("HumanoidRootPart")
            while tick() < timeout and _G.XenoV5.FlingMurdererIfDied
                and Alive() and (not c or not h or not r or h.Health <= 0) do
                task.wait(0.1)
                c = player.Character
                h = c and c:FindFirstChildOfClass("Humanoid")
                r = c and c:FindFirstChild("HumanoidRootPart")
            end
            if not _G.XenoV5.FlingMurdererIfDied or not Alive() then return end
            if c and h and r and h.Health > 0 then
                m = GetMurdererPlayer()
                if m and IsCharAlive(m.Character) then OneShotFling(m) end
            end
        end)
        deathFlingDebounce = false
    end)
end

function SetupDeathListenerForChar(c)
    if not c then return end
    task.spawn(function()
        local h = c:WaitForChild("Humanoid", 5)
        if h and not connectedDeathChars[c] then
            connectedDeathChars[c] = true
            h.Died:Connect(function()
                if Alive() then TryFlingMurdererAfterDeath() end
            end)
        end
    end)
end

-- [GUN ESP]
function CreateGunESP(gun)
    if not _G.XenoV5.ESP_Gun then return end
    if not gun or not gun.Parent then return end
    if gun:FindFirstChild("GunESP_Highlight") then return end
    local hl = Instance.new("Highlight")
    hl.Name = "GunESP_Highlight"
    hl.Adornee = gun
    hl.FillColor = Color3.fromRGB(170, 120, 255)
    hl.FillTransparency = 0.7
    hl.OutlineTransparency = 0.2
    hl.Parent = gun
    local bb = Instance.new("BillboardGui", gun)
    bb.Name = "GunESP_Text"
    bb.Size = UDim2.new(0, 120, 0, 20)
    bb.StudsOffset = Vector3.new(0, 2, 0)
    bb.AlwaysOnTop = true
    local t = Instance.new("TextLabel", bb)
    t.Size = UDim2.new(1, 0, 1, 0)
    t.BackgroundTransparency = 1
    t.Text = "🔫 Gun Dropped"
    t.TextColor3 = Color3.fromRGB(210, 190, 255)
    t.Font = Enum.Font.GothamBold
    t.TextScaled = true
    t.TextStrokeTransparency = 0
end

cachedGunDrop = nil
gunWatchConnections = {}
function GetGunBase(o)
    if not o then return nil end
    if o:IsA("BasePart") then return o end
    return o:FindFirstChildWhichIsA("BasePart")
end
function SetCachedGun(o)
    local part = GetGunBase(o)
    if part then
        if cachedGunDrop == part then return end
        cachedGunDrop = part
        if _G.XenoV5.ESP_Gun then CreateGunESP(part) end
        part.AncestryChanged:Connect(function()
            if cachedGunDrop == part and not part.Parent then
                cachedGunDrop = nil
            end
        end)
    else
        if o and o.DescendantAdded then
            if gunWatchConnections[o] then return end
            gunWatchConnections[o] = o.DescendantAdded:Connect(function(ch)
                if ch:IsA("BasePart") then SetCachedGun(ch) end
            end)
        end
    end
end

workspace.DescendantAdded:Connect(function(o)
    if not Alive() then return end
    pcall(function()
        if o.Name == "GunDrop" then
            task.defer(function() SetCachedGun(o) end)
        end
        if _G.XenoV5.RemoveDoors
            and (o.Name == "Door" or o.Name == "MapDoor") then
            pcall(function() o:Destroy() end)
        end
    end)
end)
task.defer(function()
    local d = FindAny("GunDrop", 1)
    if d then SetCachedGun(d) end
end)

-- [SPAWNS]
function GetSpawnPart(o)
    if not o then return nil end
    if o:IsA("BasePart") then return o end
    if o:IsA("Model") then
        return o.PrimaryPart or o:FindFirstChildWhichIsA("BasePart")
    end
    return nil
end
function GetSpawnParts(f)
    local list = {}
    if not f then return list end
    for _, c in pairs(f:GetChildren()) do
        if c.Name == "Spawn" or c:IsA("SpawnLocation") then
            local p = GetSpawnPart(c)
            if p then table.insert(list, p) end
        end
    end
    return list
end
function CountPlayersNear(part, radius)
    local n = 0
    for _, p in pairs(Players:GetPlayers()) do
        local c = p.Character
        local r = c and c:FindFirstChild("HumanoidRootPart")
        if r and (r.Position - part.Position).Magnitude <= radius then
            n = n + 1
        end
    end
    return n
end
function IsUnder(inst, ancestor)
    if not inst or not ancestor then return false end
    local p = inst
    while p do
        if p == ancestor then return true end
        p = p.Parent
    end
    return false
end
function FindSpawnsFolder(filter)
    local cand = {}
    local lob = GetLobby()
    for _, d in pairs(workspace:GetDescendants()) do
        if d.Name == "Spawns" and #GetSpawnParts(d) > 0 then
            local par = d.Parent
            local pn = (par and par.Name or ""):lower()
            local gp = par and par.Parent
            local gn = (gp and gp.Name or ""):lower()
            local inLobby = IsUnder(d, lob)
            local isLobby = inLobby or pn:find("lobby") ~= nil
                or gn:find("lobby") ~= nil
            local score = nil
            if filter == "lobby" and isLobby then
                score = 1
                if inLobby then score = score + 3 end
                if pn:find("regular") then score = score + 2 end
                if par and par:FindFirstChild("MainLobby") then
                    score = score + 2
                end
                if IsNY() and par and par:FindFirstChild("Map_Lobby") then
                    score = score + 2
                end
            elseif filter == "map" and not isLobby then
                score = 1
                local cc = par and par:FindFirstChild("CoinContainer")
                if cc then
                    score = score + 2
                    if #cc:GetChildren() > 0 then score = score + 2 end
                end
                if par and par.Parent == workspace then score = score + 1 end
            end
            if score then table.insert(cand, {folder = d, score = score}) end
        end
    end
    if #cand == 0 then return nil end
    table.sort(cand, function(a, b) return a.score > b.score end)
    local top = {}
    for _, c in pairs(cand) do
        if c.score == cand[1].score then table.insert(top, c.folder) end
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
    local my = player.Character
        and player.Character:FindFirstChild("HumanoidRootPart")
    if my then
        local bd = math.huge
        for _, f in pairs(top) do
            local ref = GetSpawnParts(f)[1]
            if ref then
                local d = (ref.Position - my.Position).Magnitude
                if d < bd then bd = d best = f end
            end
        end
        if best then return best end
    end
    return top[1]
end
function TeleportToSpawns(filter, okText, failText)
    if not Alive() then return end
    local c = player.Character
    local hrp = c and c:FindFirstChild("HumanoidRootPart")
    if not hrp then Notify("NORMALNIY", "No character!", 2) return end
    local sp = FindSpawnsFolder(filter)
    local tries = 0
    while not sp and tries < 10 and Alive() do
        task.wait(0.5)
        sp = FindSpawnsFolder(filter)
        tries = tries + 1
    end
    if not sp then Notify("NORMALNIY", failText, 2) return end
    local parts = GetSpawnParts(sp)
    if #parts == 0 then Notify("NORMALNIY", failText, 2) return end
    local t = parts[math.random(1, #parts)]
    hrp.CFrame = t.CFrame + Vector3.new(0, 3, 0)
    Notify("NORMALNIY", okText .. " [" .. Season() .. "]", 2)
end

-- [BUILDER]
PART_COLORS = {
    Red = Color3.fromRGB(255,60,60), Blue = Color3.fromRGB(60,140,255),
    Green = Color3.fromRGB(60,255,140), Yellow = Color3.fromRGB(255,230,60),
    Purple = Color3.fromRGB(170,80,255), Orange = Color3.fromRGB(255,150,40),
    White = Color3.fromRGB(240,240,240), Black = Color3.fromRGB(25,25,25),
    Pink = Color3.fromRGB(255,100,180), Cyan = Color3.fromRGB(60,230,230),
}
PART_MATERIALS = {
    Plastic = Enum.Material.Plastic, Neon = Enum.Material.Neon,
    Metal = Enum.Material.Metal, Glass = Enum.Material.Glass,
    Wood = Enum.Material.WoodPlanks, Concrete = Enum.Material.Concrete,
    ForceField = Enum.Material.ForceField,
}
lastBuiltId = nil

function NewPartId()
    partIdCounter = partIdCounter + 1
    return tostring(player.UserId % 100000) .. "_" .. partIdCounter
end

function SpawnPartAt(pos)
    if not Alive() then return nil end
    if not _G.XenoV5.PartBuilder then
        Notify("NORMALNIY", "Builder OFF!", 1.5)
        return nil
    end
    local size = math.clamp(_G.XenoV5.PartSize or 4, 1, 20)
    local d = {
        op = "s",
        id = NewPartId(),
        x = pos.X, y = pos.Y + size / 2, z = pos.Z,
        ti = IdxOf(PART_TYPE_LIST, _G.XenoV5.PartType or "Block"),
        ci = IdxOf(PART_COLOR_LIST, _G.XenoV5.PartColor or "Red"),
        mi = IdxOf(PART_MAT_LIST, _G.XenoV5.PartMaterial or "Plastic"),
        sz = size,
        tr = math.clamp(_G.XenoV5.PartTransparency or 0, 0, 100),
        an = (_G.XenoV5.PartAnchored ~= false) and 1 or 0,
        co = (_G.XenoV5.PartCollide ~= false) and 1 or 0,
    }
    local part = NM.MakePart(d)
    lastBuiltId = d.id
    if _G.XenoV5.SharedBuilder then NM.Send("B", d) end
    return part
end

function EditLastPart(mode)
    if not Alive() then return end
    if not _G.XenoV5.PartBuilder then return end
    if not lastBuiltId then return end
    local p = sharedPartsById[tostring(lastBuiltId)]
    if not p or not p.Parent then return end
    if mode == "grow" or mode == "shrink" then
        local m = mode == "grow" and 1.25 or 0.8
        local ns = p.Size * m
        p.Size = Vector3.new(math.clamp(ns.X,0.5,60),
            math.clamp(ns.Y,0.5,60), math.clamp(ns.Z,0.5,60))
        if _G.XenoV5.SharedBuilder then
            NM.Send("B", {op = (mode == "grow" and "g" or "k"),
                id = lastBuiltId})
        end
    elseif mode == "paint" then
        local ci = IdxOf(PART_COLOR_LIST, _G.XenoV5.PartColor or "Red")
        local mi = IdxOf(PART_MAT_LIST, _G.XenoV5.PartMaterial or "Plastic")
        local tr = math.clamp(_G.XenoV5.PartTransparency or 0, 0, 100)
        p.Color = PART_COLORS[PART_COLOR_LIST[ci]]
        p.Material = PART_MATERIALS[PART_MAT_LIST[mi]]
        p.Transparency = tr / 100
        if _G.XenoV5.SharedBuilder then
            NM.Send("B", {op = "p", id = lastBuiltId,
                ci = ci, mi = mi, tr = tr})
        end
    elseif mode == "delete" then
        p:Destroy()
        sharedPartsById[tostring(lastBuiltId)] = nil
        if _G.XenoV5.SharedBuilder then
            NM.Send("B", {op = "d", id = lastBuiltId})
        end
        lastBuiltId = nil
    end
end

function ClearAllParts()
    if not Alive() then return end
    GetSharedFolder():ClearAllChildren()
    sharedPartsById = {}
    lastBuiltId = nil
    if _G.XenoV5.SharedBuilder then NM.Send("B", {op = "c"}) end
end

-- [VOTE]
voteInfo, voteDump = nil, nil
voteMapList, voteModeList = nil, nil
voteStatus = "off"
voteHits = 0
voteView = "Maps"

function PadInfo(pad)
    local info = {map = nil, mode = nil, icon = nil, votes = 0, raw = {}}
    if not pad then return info end
    local function attrs(o)
        local okA, a = pcall(function() return o:GetAttributes() end)
        if okA and type(a) == "table" then
            for k, v in pairs(a) do
                if type(v) == "string" and v ~= "" then
                    table.insert(info.raw,
                        "attr " .. o.Name .. "." .. k .. " = " .. v)
                    local kl = k:lower()
                    if kl:find("map") then info.map = info.map or v end
                    if kl:find("mode") then info.mode = info.mode or v end
                end
            end
        end
    end
    attrs(pad)
    local list = pad:GetDescendants()
    for _, d in ipairs(list) do
        attrs(d)
        if d:IsA("TextLabel") or d:IsA("TextButton") then
            local t = d.Text
            if t ~= "" then
                table.insert(info.raw, "text " .. d.Name .. " = " .. t)
                local n = d.Name:lower()
                if n:find("mapname") or n == "map" or n:find("maptitle") then
                    info.map = info.map or t
                elseif n:find("gamemode") or n == "mode" then
                    info.mode = info.mode or t
                elseif n:find("vote") then
                    local num = t:match("%d+")
                    if num then info.votes = tonumber(num) or 0 end
                end
            end
        elseif d:IsA("ImageLabel") or d:IsA("ImageButton") then
            local id = tostring(d.Image):match("%d+")
            if id then
                table.insert(info.raw, "icon " .. d.Name .. " = " .. id)
                info.icon = info.icon or id
            end
        elseif d:IsA("StringValue") and d.Value ~= "" then
            table.insert(info.raw, "value " .. d.Name .. " = " .. d.Value)
            local n = d.Name:lower()
            if n:find("map") then info.map = info.map or d.Value end
            if n:find("mode") then info.mode = info.mode or d.Value end
        end
    end
    if not info.mode then
        for _, d in ipairs(list) do
            if (d:IsA("TextLabel") or d:IsA("TextButton"))
                and d.Text ~= "" then
                local p, under = d, false
                while p and p ~= pad do
                    if p.Name:lower():find("gamemode") then
                        under = true
                        break
                    end
                    p = p.Parent
                end
                if under and not d.Name:lower():find("map") then
                    info.mode = d.Text
                    break
                end
            end
        end
    end
    if not info.map then
        for _, d in ipairs(list) do
            if (d:IsA("TextLabel") or d:IsA("TextButton"))
                and d.Text ~= "" then
                local n = d.Name:lower()
                if not n:find("gamemode") and not n:find("vote")
                    and not tonumber(d.Text) then
                    info.map = d.Text
                    break
                end
            end
        end
    end
    return info
end

function LearnName(list, name)
    if not name or name == "" then return end
    for _, v in ipairs(list) do
        if v == name then return end
    end
    table.insert(list, name)
    RequestSave()
end

function ScanKnownVotes()
    for _, e in ipairs(GetPads()) do
        local i = PadInfo(e.pad)
        LearnName(_G.XenoV5.VoteKnownMaps, i.map)
        LearnName(_G.XenoV5.VoteKnownModes, i.mode)
    end
end

function CsvHas(csv, name)
    if not name then return false end
    local low = name:lower()
    for word in string.gmatch(tostring(csv or ""), "[^,;]+") do
        local s = word:lower():gsub("^%s+", ""):gsub("%s+$", "")
        if s ~= "" and low:find(s, 1, true) then return true end
    end
    return false
end

function BestPad()
    local best, bestScore, bestName = nil, math.huge, nil
    local mp = _G.XenoV5.VoteMapPriority or {}
    local md = _G.XenoV5.VoteModePriority or {}
    local ny = IsNY()
    for _, e in ipairs(GetPads()) do
        local i = PadInfo(e.pad)
        local score, nm = math.huge, nil
        if i.map then
            if CsvHas(_G.XenoV5.VoteMapsCSV, i.map) then
                score = 0.5
                nm = i.map
            else
                local p = mp[i.map] or 0
                if p > 0 and p < score then score = p nm = i.map end
            end
        end
        if ny and i.mode then
            if CsvHas(_G.XenoV5.VoteModesCSV, i.mode) then
                if 0.5 < score then score = 0.5 nm = i.mode end
            else
                local p = md[i.mode] or 0
                if p > 0 and p < score then score = p nm = i.mode end
            end
        end
        if score < bestScore then
            bestScore = score best = e bestName = nm
        end
    end
    return best, bestName
end

task.spawn(function()
    while Alive() do
        task.wait(0.2)
        if not _G.XenoV5.VoteOn then
            voteStatus = T("off")
        else
            pcall(function()
                local pads = GetPads()
                if #pads == 0 then
                    voteStatus = T("no_pads")
                    return
                end
                ScanKnownVotes()
                local e, nm = BestPad()
                if not e then
                    voteStatus = T("wait_map")
                    return
                end
                local target = PadTarget(e.pad, e.index)
                if not target then
                    voteStatus = T("no_det") .. " " .. e.index
                    return
                end
                local c = player.Character
                if not c then return end
                local h = c:FindFirstChildOfClass("Humanoid")
                local r = c:FindFirstChild("HumanoidRootPart")
                if not h or not r or h.Health <= 0 then
                    voteStatus = T("respawn")
                    return
                end
                r.CFrame = target.CFrame + Vector3.new(0, 3, 0)
                r.AssemblyLinearVelocity = Vector3.new()
                task.wait(0.1)
                pcall(function()
                    if firetouchinterest then
                        firetouchinterest(r, target, 0)
                        task.wait()
                        firetouchinterest(r, target, 1)
                    end
                end)
                voteHits = voteHits + 1
                voteStatus = T("voted") .. ": " .. tostring(nm)
                task.wait(math.clamp(_G.XenoV5.VoteDelay or 0.35, 0.1, 3))
                pcall(function() c:BreakJoints() end)
            end)
        end
        if voteInfo and voteInfo.Parent then
            pcall(function()
                local parts = {}
                for _, e in ipairs(GetPads()) do
                    local i = PadInfo(e.pad)
                    table.insert(parts, e.index .. ":"
                        .. tostring(i.map or "?") .. "(" .. i.votes .. ")")
                end
                local head = T("pads") .. ": "
                if #parts == 0 then head = head .. T("none") end
                voteInfo.Text = head .. table.concat(parts, " ")
                    .. "\n" .. voteStatus .. "  hits:" .. voteHits
                    .. "  [" .. Season() .. "/" .. voteView .. "]"
            end)
        end
    end
end)

task.spawn(function()
    while Alive() do
        task.wait(2)
        pcall(ScanKnownVotes)
        if RefreshVoteLists then pcall(RefreshVoteLists) end
    end
end)

-- [FAKE KNIFE]
fakeTool, fakeAnim, fakeTrack = nil, nil, nil
foundAnims = {}
shoulderMotor, shoulderBaseC0 = nil, nil

function FindKnifeAnims()
    local list, seen = {}, {}
    local roots = {ReplicatedStorage}
    for _, p in pairs(Players:GetPlayers()) do
        if p.Character then table.insert(roots, p.Character) end
        local bp = p:FindFirstChild("Backpack")
        if bp then table.insert(roots, bp) end
    end
    for _, root in pairs(roots) do
        pcall(function()
            for _, d in pairs(root:GetDescendants()) do
                if d:IsA("Animation") and d.AnimationId ~= "" then
                    local pn = d.Parent and d.Parent.Name or ""
                    local n = (d.Name .. " " .. pn):lower()
                    local hit = n:find("knife") or n:find("slash")
                        or n:find("swing") or n:find("stab")
                        or n:find("attack") or n:find("murder")
                    if hit and not seen[d.AnimationId] then
                        seen[d.AnimationId] = true
                        table.insert(list, {name = d.Name, id = d.AnimationId})
                    end
                end
            end
        end)
    end
    foundAnims = list
    return list
end

function SwingFake()
    local c = player.Character
    if not c then return end
    local h = c:FindFirstChildOfClass("Humanoid")
    if not h then return end
    local an = h:FindFirstChildOfClass("Animator")
    if not an then
        an = Instance.new("Animator")
        an.Parent = h
    end
    local id = tostring(_G.XenoV5.FakeKnifeAnim or "")
    if id == "" then
        if #foundAnims == 0 then FindKnifeAnims() end
        if foundAnims[1] then id = foundAnims[1].id end
    end
    if id == "" then return end
    if not fakeAnim then fakeAnim = Instance.new("Animation") end
    if fakeAnim.AnimationId ~= id then
        fakeAnim.AnimationId = id
        if fakeTrack then pcall(function() fakeTrack:Stop() end) end
        fakeTrack = nil
    end
    if not fakeTrack then
        local okL, tr = pcall(function() return an:LoadAnimation(fakeAnim) end)
        if okL then fakeTrack = tr end
    end
    if fakeTrack then
        fakeTrack.Priority = Enum.AnimationPriority.Action
        fakeTrack.Looped = false
        fakeTrack:Play(0.05, 1, 1)
    end
end

function CollectFakeTools()
    local equipped, inBag = {}, {}
    local c = player.Character
    local bp = player:FindFirstChild("Backpack")
    local sg = player:FindFirstChild("StarterGear")
    if c then
        for _, t in pairs(c:GetChildren()) do
            if t:IsA("Tool") and IsFakeTool(t) then
                table.insert(equipped, t)
            end
        end
    end
    if bp then
        for _, t in pairs(bp:GetChildren()) do
            if t:IsA("Tool") and IsFakeTool(t) then
                table.insert(inBag, t)
            end
        end
    end
    if sg then
        for _, t in pairs(sg:GetChildren()) do
            if t:IsA("Tool") and IsFakeTool(t) then
                table.insert(inBag, t)
            end
        end
    end
    local all = {}
    for _, t in ipairs(equipped) do table.insert(all, t) end
    for _, t in ipairs(inBag) do table.insert(all, t) end
    return all
end

function HookFakeTool(t)
    local okH, hooked = pcall(function()
        return t:GetAttribute("NormalniyHooked")
    end)
    if okH and hooked == true then return end
    pcall(function() t:SetAttribute("NormalniyHooked", true) end)
    t.Activated:Connect(function()
        if Alive() then SwingFake() end
    end)
end

function GiveFakeKnife(state)
    local existing = CollectFakeTools()
    if not state then
        for _, t in ipairs(existing) do
            pcall(function() t:Destroy() end)
        end
        fakeTool = nil
        if fakeTrack then pcall(function() fakeTrack:Stop() end) end
        fakeTrack = nil
        return
    end
    local desiredName = tostring(_G.XenoV5.FakeKnifeName or "Knife")
    local keep = nil
    for _, t in ipairs(existing) do
        if not keep then
            keep = t
        else
            pcall(function() t:Destroy() end)
        end
    end
    if keep and keep.Parent then
        if keep.Name ~= desiredName then
            pcall(function() keep.Name = desiredName end)
        end
        HookFakeTool(keep)
        fakeTool = keep
        return
    end
    local t = Instance.new("Tool")
    t.Name = desiredName
    t.CanBeDropped = false
    t.ToolTip = "Fake Knife"
    pcall(function() t:SetAttribute("NormalniyFake", true) end)
    if _G.XenoV5.FakeKnifeHold then
        t.RequiresHandle = true
        local h = Instance.new("Part")
        h.Name = "Handle"
        h.Size = Vector3.new(0.2, 0.2, 0.2)
        h.Transparency = 1
        h.CanCollide = false
        h.Massless = true
        h.Parent = t
    else
        t.RequiresHandle = false
    end
    HookFakeTool(t)
    t.Parent = player:FindFirstChild("Backpack") or player.Character
    fakeTool = t
end

function UnequipFakeKnife()
    pcall(function()
        local c = player.Character
        if not c then return end
        if fakeTool and fakeTool.Parent == c then
            local h = c:FindFirstChildOfClass("Humanoid")
            if h then h:UnequipTools() end
        end
    end)
end

function FindShoulder()
    local c = player.Character
    if not c then return nil end
    local torso = c:FindFirstChild("Torso")
    if torso then
        local m = torso:FindFirstChild("Right Shoulder")
        if m and m:IsA("Motor6D") then return m end
    end
    local rua = c:FindFirstChild("RightUpperArm")
    if rua then
        local m = rua:FindFirstChild("RightShoulder")
        if m and m:IsA("Motor6D") then return m end
    end
    return nil
end

function ApplyArmPose()
    local c = player.Character
    local eq = fakeTool and c and fakeTool.Parent == c
    local want = _G.XenoV5.FakeKnife and _G.XenoV5.FakeKnifeStraight and eq
    if want then
        if not shoulderMotor or not shoulderMotor.Parent then
            shoulderMotor = FindShoulder()
            if shoulderMotor then shoulderBaseC0 = shoulderMotor.C0 end
        end
        if shoulderMotor and shoulderBaseC0 then
            shoulderMotor.C0 = shoulderBaseC0 * CFrame.Angles(
                math.rad(_G.XenoV5.ArmPitch or -90),
                math.rad(_G.XenoV5.ArmYaw or 0),
                math.rad(_G.XenoV5.ArmRoll or 0))
        end
    else
        if shoulderMotor and shoulderMotor.Parent and shoulderBaseC0 then
            pcall(function() shoulderMotor.C0 = shoulderBaseC0 end)
        end
        shoulderMotor = nil
        shoulderBaseC0 = nil
    end
end

task.spawn(function()
    while Alive() do
        task.wait(0.5)
        pcall(function()
            GiveFakeKnife(_G.XenoV5.FakeKnife == true)
        end)
    end
end)

task.spawn(function()
    while Alive() do
        task.wait(0.55)
        pcall(function()
            if not _G.XenoV5.FakeKnife then return end
            if not _G.XenoV5.FakeKnifeAuto then return end
            local c = player.Character
            if not c then return end
            local eq = false
            for _, d in pairs(c:GetChildren()) do
                if d == fakeTool then eq = true end
            end
            if eq then SwingFake() end
        end)
    end
end)

-- [THREAT]
threatLastSwing, threatLungeUntil = 0, 0
threatStatus = "IDLE"

function GetThreatTarget()
    local nm = tostring(_G.XenoV5.ThreatTarget or "")
    if nm == "" then return nil end
    for _, p in pairs(Players:GetPlayers()) do
        if p.Name == nm then return p end
    end
    return nil
end

function HandleThreat()
    if not _G.XenoV5.ThreatOn then
        threatStatus = T("off")
        return false
    end
    local target = GetThreatTarget()
    if not target then
        threatStatus = T("pick_target")
        return false
    end
    if IsWhitelisted(target) then
        threatStatus = T("in_wl")
        _G.XenoV5.ThreatOn = false
        UpdateToggleVisual("ThreatOn", false)
        return false
    end
    local myChar = player.Character
    if not IsCharAlive(myChar) then
        threatStatus = T("im_dead")
        return false
    end
    local tChar = target.Character
    if not IsCharAlive(tChar) then
        threatStatus = T("tgt_dead")
        return false
    end
    local myRoot = myChar:FindFirstChild("HumanoidRootPart")
    local tRoot = tChar:FindFirstChild("HumanoidRootPart")
    if not myRoot or not tRoot then return false end
    local myHum = myChar:FindFirstChildOfClass("Humanoid")
    if myHum and myHum.PlatformStand then myHum.PlatformStand = false end
    local now = tick()
    local rate = math.clamp(_G.XenoV5.ThreatRate or 0.7, 0.2, 3)
    if now - threatLastSwing >= rate then
        threatLastSwing = now
        threatLungeUntil = now + 0.16
        SwingFake()
    end
    local stand = math.clamp(_G.XenoV5.ThreatDist or 3, 2, 10)
    local dist = stand
    if now < threatLungeUntil then dist = math.max(1.6, stand * 0.55) end
    local goal = tRoot.CFrame * CFrame.new(0, 0, dist)
    local face = CFrame.lookAt(goal.Position, tRoot.Position)
    local alpha = math.clamp((_G.XenoV5.ThreatFollow or 45) / 100, 0.06, 0.6)
    myRoot.CFrame = myRoot.CFrame:Lerp(face, alpha)
    myRoot.AssemblyLinearVelocity =
        Vector3.new(0, myRoot.AssemblyLinearVelocity.Y, 0)
    if _G.XenoV5.ThreatCam then
        local cam = workspace.CurrentCamera
        if cam then
            local look = CFrame.lookAt(cam.CFrame.Position, tRoot.Position)
            cam.CFrame = cam.CFrame:Lerp(look, 0.15)
        end
    end
    local d = (myRoot.Position - tRoot.Position).Magnitude
    threatStatus = string.format("%s %s  d=%.1f",
        T("behind"), target.DisplayName, d)
    return true
end

-- =========================================================
-- [TABS]
-- =========================================================
local tabVisuals = CreateTab("t_vis", "👁️")
local tabCombat = CreateTab("t_com", "⚔️")
local tabThreat = CreateTab("t_thr", "🔪")
local tabMovement = CreateTab("t_mov", "🏃")
local tabWorld = CreateTab("t_wor", "🌍")
local tabMisc = CreateTab("t_mis", "⚡")
local tabShield = CreateTab("t_shi", "🛡️")
local tabSystem = CreateTab("t_sys", "⚙️")
local tabChat = CreateTab("t_chat", "💬")
local tabBuilder = CreateTab("t_bui", "🏗️")
local tabExtras = CreateTab("t_vot", "🗳️")
local tabInjects = CreateTab("t_inj", "💉")
pages[1].Page.Visible = true
RefreshTabColors()

CreateSection(tabVisuals, "s_players")
CreateToggle(tabVisuals, "esp_m", "ESP_Murderer")
CreateToggle(tabVisuals, "esp_s", "ESP_Sheriff")
CreateToggle(tabVisuals, "esp_i", "ESP_Innocent")
CreateToggle(tabVisuals, "chams", "Chams")
CreateToggle(tabVisuals, "tracers", "Tracers")
CreateSection(tabVisuals, "s_items")
CreateToggle(tabVisuals, "esp_g", "ESP_Gun", function(state)
    if state then
        if cachedGunDrop then
            CreateGunESP(cachedGunDrop)
        else
            local d = FindAny("GunDrop", 1)
            if d then SetCachedGun(d) end
        end
    else
        for _, v in pairs(workspace:GetDescendants()) do
            if v.Name == "GunESP_Highlight" or v.Name == "GunESP_Text" then
                pcall(function() v:Destroy() end)
            end
        end
    end
end)
CreateSection(tabVisuals, "s_env")
CreateToggle(tabVisuals, "fullb", "Fullbright", function(state)
    if state then
        Lighting.Ambient = Color3.new(1, 1, 1)
        Lighting.Brightness = 2
    else
        Lighting.Ambient = origAmbient
        Lighting.Brightness = origBrightness
    end
    if _G.XenoV5.RealisticShaders then ApplyRealisticShaders() end
end)
CreateToggle(tabVisuals, "aday", "AlwaysDay")
CreateToggle(tabVisuals, "anight", "AlwaysNight")
CreateToggle(tabVisuals, "shaders", "RealisticShaders", function(state)
    if state then ApplyRealisticShaders() else RemoveRealisticShaders() end
end)
CreateDropdown(tabVisuals, "sh_preset", "ShaderPreset",
    SHADER_PRESET_LIST, "Sunrise", function()
        if _G.XenoV5.RealisticShaders then ApplyRealisticShaders() end
    end)
CreateSlider(tabVisuals, "sh_int", "ShaderIntensity", 0.1, 2, 1, 1, function()
    if _G.XenoV5.RealisticShaders then ApplyRealisticShaders() end
end)
CreateSlider(tabVisuals, "fov", "FOV", 70, 120, 70, 0)

CreateSection(tabCombat, "s_murd")
CreateToggle(tabCombat, "aura", "MurdererAura")
CreateSlider(tabCombat, "aura_r", "KillAuraRange", 1, 100, 20, 0)
CreateToggle(tabCombat, "fl_s", "FlingSheriff")
CreateButton(tabCombat, "fl_s1", function()
    OneShotFling(GetSheriffPlayer())
end)
CreateSection(tabCombat, "s_sher")
CreateToggle(tabCombat, "aim", "GunAimbot")
CreateSlider(tabCombat, "aim_sm", "AimbotSmooth", 1, 10, 10, 0)
CreateSlider(tabCombat, "aim_fov", "AimbotFOV", 30, 360, 360, 0)
CreateToggle(tabCombat, "ashoot", "AutoShoot")
CreateToggle(tabCombat, "tpm", "SheriffAutoKill")
CreateToggle(tabCombat, "fl_m", "FlingMurderer")
CreateButton(tabCombat, "fl_m1", function()
    OneShotFling(GetMurdererPlayer())
end)
CreateSection(tabCombat, "s_fling")
CreateToggle(tabCombat, "fl_all", "Fling")
CreateDropdown(tabCombat, "fl_dir", "FlingDirection",
    {"Down", "Up", "Side"}, "Down")
CreateSlider(tabCombat, "fl_sp", "FlingSpeed", 50, 2000, 500, 0)
CreateToggle(tabCombat, "fl_died", "FlingMurdererIfDied")
CreateToggle(tabCombat, "grab", "AutoGrabGun")
CreateToggle(tabCombat, "hitbox", "HitboxExpander")
CreateButton(tabCombat, "grab_btn", function()
    if not Alive() then return end
    if IsLocalMurderer() then
        Notify("NORMALNIY", "You are Murderer!", 2)
        return
    end
    local c = player.Character
    local hrp = c and c:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    local go = cachedGunDrop or FindAny("GunDrop", 1)
    local target = GetGunBase(go)
    if not target then Notify("NORMALNIY", "No gun dropped!", 2) return end
    local mdr = GetMurderer()
    if mdr and mdr:FindFirstChild("HumanoidRootPart") then
        local d = (mdr.HumanoidRootPart.Position - target.Position).Magnitude
        if d < 30 then
            Notify("NORMALNIY", "Murderer too close!", 3)
            return
        end
    end
    UnequipFakeKnife()
    local old = hrp.CFrame
    hrp.CFrame = target.CFrame + Vector3.new(0, 2, 0)
    task.wait(0.5)
    hrp.CFrame = old
end)

local threatInfo, threatListBox = nil, nil
CreateSection(tabThreat, "s_thr")
CreateToggle(tabThreat, "thr_on", "ThreatOn", function(state)
    if state then
        local t = GetThreatTarget()
        if not t or IsWhitelisted(t) then
            _G.XenoV5.ThreatOn = false
            UpdateToggleVisual("ThreatOn", false)
            Notify("NORMALNIY", t and T("in_wl") or T("pick_target"), 3)
        end
    end
end)
CreateToggle(tabThreat, "thr_cam", "ThreatCam")
CreateSlider(tabThreat, "thr_d", "ThreatDist", 2, 10, 3, 0)
CreateSlider(tabThreat, "thr_r", "ThreatRate", 0.25, 2, 0.7, 2)
CreateSlider(tabThreat, "thr_f", "ThreatFollow", 10, 100, 45, 0)
threatInfo = CreateInfoLabel(tabThreat, 30, true)
CreateButton(tabThreat, "swing_now", function() SwingFake() end)
CreateButton(tabThreat, "find_anim", function()
    local list = FindKnifeAnims()
    if #list == 0 then Notify("NORMALNIY", "No anims", 3) return end
    _G.XenoV5.FakeKnifeAnim = list[1].id
    RequestSave()
    Notify("NORMALNIY", list[1].name, 4)
end)
CreateSection(tabThreat, "s_tgt")
threatListBox = CreateListFrame(tabThreat)

RefreshThreatUI = function()
    if not Alive() then return end
    if not threatListBox or not threatListBox.Parent then return end
    for _, c in pairs(threatListBox:GetChildren()) do
        if c:IsA("Frame") then c:Destroy() end
    end
    local order = 0
    for _, p in pairs(Players:GetPlayers()) do
        if p ~= player then
            order = order + 1
            local row = Instance.new("Frame", threatListBox)
            row.LayoutOrder = order
            row.Size = UDim2.new(1, 0, 0, 40)
            row.BackgroundColor3 = Color3.fromRGB(22, 22, 22)
            row.BackgroundTransparency = 0.05
            row.BorderSizePixel = 0
            Instance.new("UICorner", row).CornerRadius = UDim.new(0, 6)
            MakeAvatar(row, p.UserId, 30, 6, 5)
            local tag = ""
            if IsWhitelisted(p) then tag = tag .. " 🛡" end
            if IsScriptUser(p) then tag = tag .. " 🧩" end
            MakeNameBlock(row, p.DisplayName .. tag, p.Name, 42, 175, 40)
            local sel = _G.XenoV5.ThreatTarget == p.Name
            local btn = Instance.new("TextButton", row)
            btn.Size = UDim2.new(0, 100, 0, 24)
            btn.Position = UDim2.new(1, -110, 0.5, -12)
            btn.BackgroundColor3 = sel and GetAccent()
                or Color3.fromRGB(45, 45, 45)
            btn.Text = sel and T("selected") or T("select")
            btn.TextColor3 = sel and Color3.new(0, 0, 0) or Color3.new(1, 1, 1)
            btn.Font = Enum.Font.GothamBold
            btn.TextSize = 10
            btn.BorderSizePixel = 0
            Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 5)
            btn.MouseButton1Click:Connect(function()
                if not Alive() then return end
                if IsWhitelisted(p) then
                    Notify("NORMALNIY", T("in_wl"), 2)
                    return
                end
                _G.XenoV5.ThreatTarget = p.Name
                RequestSave()
                if RefreshThreatUI then pcall(RefreshThreatUI) end
            end)
        end
    end
    if order == 0 then
        local row = Instance.new("Frame", threatListBox)
        row.LayoutOrder = 1
        row.Size = UDim2.new(1, 0, 0, 28)
        row.BackgroundTransparency = 1
        local t = Instance.new("TextLabel", row)
        t.Size = UDim2.new(1, 0, 1, 0)
        t.BackgroundTransparency = 1
        t.Text = T("no_pl")
        t.TextColor3 = Color3.fromRGB(150, 150, 150)
        t.Font = Enum.Font.Gotham
        t.TextSize = 11
    end
end

CreateSection(tabMovement, "s_speed")
CreateToggle(tabMovement, "speedh", "SpeedHack", function(state)
    if not state then
        local c = player.Character
        if c and c:FindFirstChild("Humanoid") then
            c.Humanoid.WalkSpeed = 16
        end
    end
end)
CreateSlider(tabMovement, "speedv", "SpeedValue", 16, 100, 25, 0)
CreateToggle(tabMovement, "fly", "Fly")
CreateSlider(tabMovement, "flysp", "FlySpeed", 10, 200, 50, 0)
CreateSection(tabMovement, "s_mods")
CreateToggle(tabMovement, "infj", "InfJump")
CreateToggle(tabMovement, "noclip", "Noclip")
CreateToggle(tabMovement, "ctrltp", "CtrlClickTP")
CreateToggle(tabMovement, "antif", "AntiFling")

local farmLabel = nil
CreateSection(tabWorld, "s_farm")
CreateToggle(tabWorld, "farm", "AutoFarmCoins")
CreateSlider(tabWorld, "farmsp", "AutoFarmSpeed", 20, 300, 120, 0)
CreateSlider(tabWorld, "dwell", "CoinDwell", 0, 1.5, 0.05, 2)
CreateSlider(tabWorld, "ctimeout", "CoinTimeout", 0.3, 5, 1.2, 2)
farmLabel = CreateInfoLabel(tabWorld, 34, true)
CreateSection(tabWorld, "s_mapex")
CreateToggle(tabWorld, "doors", "RemoveDoors")
CreateToggle(tabWorld, "water", "WaterWalk")
CreateButton(tabWorld, "tpl", function()
    TeleportToSpawns("lobby", "Lobby OK", "Lobby not found")
end)
CreateButton(tabWorld, "tpm2", function()
    TeleportToSpawns("map", "Map OK", "Map not found")
end)

CreateSection(tabMisc, "s_troll")
CreateToggle(tabMisc, "spin", "Spin")
CreateSlider(tabMisc, "spinsp", "SpinSpeed", 1, 120, 30, 0)
CreateToggle(tabMisc, "torn", "Tornado")
CreateSlider(tabMisc, "torn_i", "TornadoIntensity", 0.1, 3, 1, 1)
CreateSlider(tabMisc, "torn_r", "TornadoRadius", 5, 50, 15, 0)
CreateToggle(tabMisc, "flloop", "Fling")
CreateToggle(tabMisc, "flag", "FakeLag")
CreateSlider(tabMisc, "flag_i", "FakeLagIntensity", 0.1, 1, 0.3, 2)
CreateToggle(tabMisc, "spam", "ChatSpam")

local wlInfo, wlListBox = nil, nil
CreateSection(tabShield, "s_wl")
CreateTextBox(tabShield, "wl_box", "WhitelistNames", "Friend1, 123456789")
CreateToggle(tabShield, "wl_esp", "WhitelistShowESP")
wlInfo = CreateInfoLabel(tabShield, 46)
CreateButton(tabShield, "wl_clear", function()
    _G.XenoV5.WhitelistNames = ""
    RebuildWhitelist()
    RequestSave()
    if RefreshWhitelistUI then pcall(RefreshWhitelistUI) end
    if RefreshThreatUI then pcall(RefreshThreatUI) end
end)
CreateSection(tabShield, "s_srv")
wlListBox = CreateListFrame(tabShield)

RefreshWhitelistUI = function()
    if not Alive() then return end
    RebuildWhitelist()
    if wlInfo and wlInfo.Parent then
        local list = WhitelistEntries()
        local head = T("shielded") .. ": " .. #list
        if #list == 0 then
            wlInfo.Text = head .. "\n" .. T("wl_empty")
        else
            wlInfo.Text = head .. "\n" .. table.concat(list, ", ")
        end
    end
    if not wlListBox or not wlListBox.Parent then return end
    for _, c in pairs(wlListBox:GetChildren()) do
        if c:IsA("Frame") then c:Destroy() end
    end
    local order = 0
    for _, p in pairs(Players:GetPlayers()) do
        if p ~= player then
            order = order + 1
            local row = Instance.new("Frame", wlListBox)
            row.LayoutOrder = order
            row.Size = UDim2.new(1, 0, 0, 42)
            row.BackgroundColor3 = Color3.fromRGB(22, 22, 22)
            row.BackgroundTransparency = 0.05
            row.BorderSizePixel = 0
            Instance.new("UICorner", row).CornerRadius = UDim.new(0, 6)
            MakeAvatar(row, p.UserId, 32, 6, 5)
            local tag = IsScriptUser(p) and " 🧩" or ""
            MakeNameBlock(row, p.DisplayName .. tag, p.Name, 44, 170, 42)
            local st = IsWhitelisted(p)
            local btn = Instance.new("TextButton", row)
            btn.Size = UDim2.new(0, 100, 0, 24)
            btn.Position = UDim2.new(1, -110, 0.5, -12)
            btn.BackgroundColor3 = st and GetAccent()
                or Color3.fromRGB(45, 45, 45)
            btn.Text = st and T("protected") or T("protect")
            btn.TextColor3 = st and Color3.new(0, 0, 0) or Color3.new(1, 1, 1)
            btn.Font = Enum.Font.GothamBold
            btn.TextSize = 10
            btn.BorderSizePixel = 0
            Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 5)
            btn.MouseButton1Click:Connect(function()
                if not Alive() then return end
                SetWhitelisted(p, not IsWhitelisted(p))
            end)
        end
    end
    if order == 0 then
        local row = Instance.new("Frame", wlListBox)
        row.LayoutOrder = 1
        row.Size = UDim2.new(1, 0, 0, 30)
        row.BackgroundTransparency = 1
        local t = Instance.new("TextLabel", row)
        t.Size = UDim2.new(1, 0, 1, 0)
        t.BackgroundTransparency = 1
        t.Text = T("no_pl")
        t.TextColor3 = Color3.fromRGB(150, 150, 150)
        t.Font = Enum.Font.Gotham
        t.TextSize = 11
    end
end

Players.PlayerAdded:Connect(function()
    task.wait(0.5)
    if RefreshWhitelistUI then pcall(RefreshWhitelistUI) end
    if RefreshThreatUI then pcall(RefreshThreatUI) end
end)
Players.PlayerRemoving:Connect(function(p)
    if _G.XenoV5.ThreatTarget == p.Name then
        _G.XenoV5.ThreatOn = false
        UpdateToggleVisual("ThreatOn", false)
    end
    task.wait(0.2)
    if RefreshWhitelistUI then pcall(RefreshWhitelistUI) end
    if RefreshThreatUI then pcall(RefreshThreatUI) end
end)

local usersInfo, netInfo = nil, nil
CreateSection(tabSystem, "s_iface")
CreateDropdown(tabSystem, "lang", "Language", LANG_LIST, "English",
    function()
        ApplyLanguage()
        RefreshTabColors()
        if RefreshWhitelistUI then pcall(RefreshWhitelistUI) end
        if RefreshThreatUI then pcall(RefreshThreatUI) end
        if RefreshVoteLists then pcall(RefreshVoteLists) end
        if RefreshUsersUI then pcall(RefreshUsersUI) end
    end)
CreateDropdown(tabSystem, "accent", "AccentColor",
    {"Green","Blue","Red","Purple","Orange","Cyan","Pink"},
    "Green", function() ApplyAccent() end)
CreateSlider(tabSystem, "uiscale", "UIScale", 80, 130, 100, 0,
    function() ApplyScale() end)
CreateSlider(tabSystem, "uiop", "UIOpacity", 10, 100, 95, 0,
    function() ApplyOpacity() end)
CreateToggle(tabSystem, "blur", "MenuBlur", function(s) ApplyBlur(s) end)
CreateToggle(tabSystem, "notif", "Notifications")

CreateSection(tabSystem, "s_net")
CreateToggle(tabSystem, "use_relay", "UseRelay")
CreateTextBox(tabSystem, "relay_url", "RelayURL", "http://127.0.0.1:8080")
CreateTextBox(tabSystem, "relay_room", "RelayRoom", "normalniy")
CreateToggle(tabSystem, "use_chat", "UseChatFallback")
CreateToggle(tabSystem, "sharedb", "SharedBuilder")
CreateToggle(tabSystem, "detect", "DetectUsers")
CreateToggle(tabSystem, "broadcast", "BroadcastPresence")
netInfo = CreateInfoLabel(tabSystem, 40)

CreateSection(tabSystem, "s_sys")
CreateMenuKeyRow(tabSystem)
CreateDropdown(tabSystem, "season", "SeasonMode",
    {"Normal", "NewYear"}, "Normal", function(v)
        lobbyCache = {t = 0, inst = nil, season = nil}
        findCache = {}
        if v ~= "NewYear" then voteView = "Maps" end
        ApplyNewYear()
        ApplyLanguage()
        RefreshTabColors()
        if RefreshVoteLists then pcall(RefreshVoteLists) end
        Notify("NORMALNIY", "Season: " .. v, 3)
    end)
CreateToggle(tabSystem, "nydecor", "NewYearDecor", function()
    ApplyNewYear()
    ApplyLanguage()
    RefreshTabColors()
end)
CreateToggle(tabSystem, "debug", "DebugMode", function()
    ApplyDebugVisibility()
end)
CreateToggle(tabSystem, "saves", "SaveSettings", function(state)
    SaveSettingsToggleFile(state)
    if state then SaveSettings(true) end
end)
CreateToggle(tabSystem, "afk", "AntiAFK")
CreateButton(tabSystem, "wipe", function()
    WipeSaveFiles()
    for k, v in pairs(defaultSettings) do _G.XenoV5[k] = CopyVal(v) end
    _G.XenoV5.SaveSettings = initialSaveEnabled
    RebuildWhitelist()
    ApplyNewYear()
    ApplyLanguage()
    ApplyDebugVisibility()
    UpdateMenuKeyBtn()
    for _, d in pairs(toggleRegistry) do
        UpdateToggleVisual(d.flag, _G.XenoV5[d.flag])
    end
    for _, s in pairs(sliderRegistry) do s.update() end
    for _, d in pairs(dropdownRegistry) do d.refresh() end
    ApplyAccent()
    ApplyOpacity()
    ApplyScale()
    ApplyBlur(_G.XenoV5.MenuBlur)
    if _G.XenoV5.RealisticShaders then ApplyRealisticShaders() end
    if RefreshWhitelistUI then pcall(RefreshWhitelistUI) end
    if RefreshThreatUI then pcall(RefreshThreatUI) end
    if RefreshVoteLists then pcall(RefreshVoteLists) end
    if RefreshUsersUI then pcall(RefreshUsersUI) end
end)

CreateSection(tabSystem, "s_users")
usersInfo = CreateInfoLabel(tabSystem, 80)
RefreshUsersUI = function()
    if not Alive() then return end
    if usersInfo and usersInfo.Parent then
        local names = {}
        for _, p in pairs(Players:GetPlayers()) do
            if p ~= player and IsScriptUser(p) then
                local e = scriptUsers[p.Name]
                table.insert(names, "🧩 " .. p.DisplayName
                    .. " (@" .. p.Name .. ")")
            end
        end
        if #names == 0 then
            usersInfo.Text = T("s_users") .. ": " .. T("users_none")
        else
            usersInfo.Text = T("s_users") .. ": " .. #names
                .. "\n" .. table.concat(names, "\n")
        end
    end
    if netInfo and netInfo.Parent then
        local httpOk = NM.httpFn ~= nil
        netInfo.Text = string.format(
            "%s: %s | http=%s | url=%s\nroom=%s  sent=%d  recv=%d  seq=%d",
            T("net_status"), NM.status, tostring(httpOk),
            (NM.Url() == "" and "-" or NM.Url()),
            NM.Room(), NM.sentCount, NM.recvCount, NM.lastSeq)
    end
end
task.spawn(function()
    while Alive() do
        task.wait(1)
        if RefreshUsersUI then pcall(RefreshUsersUI) end
    end
end)

-- [CHAT TAB]
local chatBox, chatInput = nil, nil
CreateSection(tabChat, "s_chat")
do
    local host = GetHost(tabChat)
    chatBox = Instance.new("ScrollingFrame", host)
    chatBox.LayoutOrder = NextOrder(host)
    chatBox.Size = UDim2.new(1, 0, 0, 250)
    chatBox.BackgroundColor3 = Color3.fromRGB(18, 18, 18)
    chatBox.BackgroundTransparency = 0.1
    chatBox.BorderSizePixel = 0
    chatBox.ScrollBarThickness = 3
    chatBox.ScrollBarImageColor3 = GetAccent()
    chatBox.CanvasSize = UDim2.new(0, 0, 0, 0)
    pcall(function() chatBox.AutomaticCanvasSize = Enum.AutomaticSize.Y end)
    Instance.new("UICorner", chatBox).CornerRadius = UDim.new(0, 6)
    RegisterAccent(chatBox, "ScrollBarImageColor3")
    RegisterBG(chatBox, 0.1)
    local cl = Instance.new("UIListLayout", chatBox)
    cl.Padding = UDim.new(0, 6)
    cl.SortOrder = Enum.SortOrder.LayoutOrder
    local cp = Instance.new("UIPadding", chatBox)
    cp.PaddingTop = UDim.new(0, 6)
    cp.PaddingLeft = UDim.new(0, 6)
    cp.PaddingRight = UDim.new(0, 6)
end

chatMsgOrder = 0
AppendChatUI = function(name, disp, text)
    if not Alive() then return end
    if not chatBox or not chatBox.Parent then return end
    chatMsgOrder = chatMsgOrder + 1
    local row = Instance.new("Frame", chatBox)
    row.LayoutOrder = chatMsgOrder
    row.Size = UDim2.new(1, -6, 0, 52)
    row.BackgroundColor3 = Color3.fromRGB(26, 26, 26)
    row.BackgroundTransparency = 0.05
    row.BorderSizePixel = 0
    Instance.new("UICorner", row).CornerRadius = UDim.new(0, 6)
    local uid = 0
    for _, p in pairs(Players:GetPlayers()) do
        if p.Name == name then uid = p.UserId break end
    end
    if uid == 0 and name == player.Name then uid = player.UserId end
    if uid ~= 0 then
        MakeAvatar(row, uid, 30, 6, 6)
    else
        local ph = Instance.new("Frame", row)
        ph.Size = UDim2.new(0, 30, 0, 30)
        ph.Position = UDim2.new(0, 6, 0, 6)
        ph.BackgroundColor3 = Color3.fromRGB(45, 45, 45)
        ph.BorderSizePixel = 0
        Instance.new("UICorner", ph).CornerRadius = UDim.new(1, 0)
    end
    MakeNameBlock(row, disp, name, 42, 200, 52)
    local body = Instance.new("TextLabel", row)
    body.Size = UDim2.new(1, -50, 0, 18)
    body.Position = UDim2.new(0, 42, 0, 32)
    body.BackgroundTransparency = 1
    body.Text = text
    body.TextColor3 = Color3.fromRGB(225, 225, 225)
    body.Font = Enum.Font.Gotham
    body.TextSize = 11
    body.TextXAlignment = Enum.TextXAlignment.Left
    body.TextTruncate = Enum.TextTruncate.AtEnd
    task.defer(function()
        pcall(function()
            chatBox.CanvasPosition = Vector2.new(0,
                math.max(0, chatBox.AbsoluteCanvasSize.Y))
        end)
    end)
end

do
    local host = GetHost(tabChat)
    local row = Instance.new("Frame", host)
    row.LayoutOrder = NextOrder(host)
    row.Size = UDim2.new(1, 0, 0, 40)
    row.BackgroundTransparency = 1
    chatInput = Instance.new("TextBox", row)
    chatInput.Size = UDim2.new(1, -90, 1, 0)
    chatInput.BackgroundColor3 = Color3.fromRGB(15, 15, 15)
    chatInput.Text = ""
    chatInput.TextColor3 = GetAccent()
    chatInput.Font = Enum.Font.Gotham
    chatInput.TextSize = 11
    chatInput.ClearTextOnFocus = false
    chatInput.TextXAlignment = Enum.TextXAlignment.Left
    Instance.new("UICorner", chatInput).CornerRadius = UDim.new(0, 6)
    RegisterAccent(chatInput, "TextColor3")
    Loc(function() chatInput.PlaceholderText = T("chat_ph") end)
    chatInput.PlaceholderColor3 = Color3.fromRGB(110, 110, 110)
    local send = Instance.new("TextButton", row)
    send.Size = UDim2.new(0, 84, 1, 0)
    send.Position = UDim2.new(1, -84, 0, 0)
    send.BackgroundColor3 = GetAccent()
    send.TextColor3 = Color3.new(0, 0, 0)
    send.Font = Enum.Font.GothamBold
    send.TextSize = 11
    Instance.new("UICorner", send).CornerRadius = UDim.new(0, 6)
    RegisterAccent(send, "BackgroundColor3")
    Loc(function() send.Text = T("chat_send") end)
    local function doSend()
        if not Alive() then return end
        local txt = chatInput.Text
        if txt == "" then return end
        chatInput.Text = ""
        NM.Send("C", {t = txt})
        AppendChatUI(player.Name, player.DisplayName, txt)
    end
    send.MouseButton1Click:Connect(doSend)
    chatInput.FocusLost:Connect(function(enter)
        if enter then doSend() end
    end)
end

CreateSection(tabBuilder, "s_mode")
CreateToggle(tabBuilder, "pb_on", "PartBuilder")
CreateToggle(tabBuilder, "pb_click", "PartClickSpawn")
CreateToggle(tabBuilder, "pb_col", "PartCollide")
CreateToggle(tabBuilder, "pb_anch", "PartAnchored")
CreateSection(tabBuilder, "s_pset")
CreateDropdown(tabBuilder, "pb_type", "PartType", PART_TYPE_LIST, "Block")
CreateDropdown(tabBuilder, "pb_color", "PartColor", PART_COLOR_LIST, "Red")
CreateDropdown(tabBuilder, "pb_mat", "PartMaterial", PART_MAT_LIST, "Plastic")
CreateSlider(tabBuilder, "pb_size", "PartSize", 1, 20, 4, 0)
CreateSlider(tabBuilder, "pb_tr", "PartTransparency", 0, 100, 0, 0)
CreateSection(tabBuilder, "s_act")
CreateButton(tabBuilder, "pb_spawn", function()
    if mouse and mouse.Hit then SpawnPartAt(mouse.Hit.Position) end
end)
CreateButton(tabBuilder, "pb_grow", function() EditLastPart("grow") end)
CreateButton(tabBuilder, "pb_shrink", function() EditLastPart("shrink") end)
CreateButton(tabBuilder, "pb_paint", function() EditLastPart("paint") end)
CreateButton(tabBuilder, "pb_del", function() EditLastPart("delete") end)
CreateButton(tabBuilder, "pb_clear", ClearAllParts)

CreateSection(tabExtras, "s_vote")
CreateToggle(tabExtras, "vote_on", "VoteOn")
CreateSlider(tabExtras, "vote_d", "VoteDelay", 0.1, 3, 0.35, 2)
CreateTextBox(tabExtras, "vote_csv_m", "VoteMapsCSV",
    "Christmas in Italy, Factory")
CreateTextBox(tabExtras, "vote_csv_r", "VoteModesCSV", "FREEZE TAG")
voteInfo = CreateInfoLabel(tabExtras, 44)
CreateButton(tabExtras, "show_maps", function()
    voteView = "Maps"
    if RefreshVoteLists then pcall(RefreshVoteLists) end
end)
CreateButton(tabExtras, "show_modes", function()
    if not IsNY() then
        Notify("NORMALNIY", "NewYear only (System)", 3)
        return
    end
    voteView = "Modes"
    if RefreshVoteLists then pcall(RefreshVoteLists) end
end)
CreateButton(tabExtras, "refresh", function()
    lobbyCache = {t = 0, inst = nil, season = nil}
    ScanKnownVotes()
    if RefreshVoteLists then pcall(RefreshVoteLists) end
    Notify("NORMALNIY", T("pads") .. ": " .. #GetPads(), 3)
end)
CreateButton(tabExtras, "reset_pri", function()
    if voteView == "Maps" then
        _G.XenoV5.VoteMapPriority = {}
    else
        _G.XenoV5.VoteModePriority = {}
    end
    RequestSave()
    if RefreshVoteLists then pcall(RefreshVoteLists) end
end)
voteMapList = CreateListFrame(tabExtras)
voteModeList = CreateListFrame(tabExtras)
voteDump = CreateInfoLabel(tabExtras, 110, true)
CreateButton(tabExtras, "dump", function()
    if not DebugOn() then
        Notify("NORMALNIY", "Enable Debug (System)", 3)
        return
    end
    local pads = GetPads()
    if #pads == 0 then
        voteDump.Text = T("no_pads")
        return
    end
    local lines = {}
    for _, e in ipairs(pads) do
        local i = PadInfo(e.pad)
        table.insert(lines, "== PAD " .. e.index
            .. " map=" .. tostring(i.map)
            .. " mode=" .. tostring(i.mode)
            .. " votes=" .. i.votes)
        for _, l in ipairs(i.raw) do table.insert(lines, l) end
    end
    local full = table.concat(lines, "\n")
    voteDump.Text = full
    warn("[NORMALNIY PAD DUMP " .. Season() .. "]\n" .. full)
end)
CreateButton(tabExtras, "reset_hits", function() voteHits = 0 end)

RefreshVoteLists = function()
    if not Alive() then return end
    local function build(box, names, pri, visible)
        if not box or not box.Parent then return end
        box.Visible = visible
        for _, c in pairs(box:GetChildren()) do
            if c:IsA("Frame") then c:Destroy() end
        end
        if not visible then return end
        local sorted = {}
        for _, n in ipairs(names) do table.insert(sorted, n) end
        table.sort(sorted, function(a, b)
            local pa, pb = pri[a] or 0, pri[b] or 0
            if pa == 0 then pa = 99 end
            if pb == 0 then pb = 99 end
            if pa == pb then return a:lower() < b:lower() end
            return pa < pb
        end)
        if #sorted == 0 then
            local row = Instance.new("Frame", box)
            row.LayoutOrder = 1
            row.Size = UDim2.new(1, 0, 0, 26)
            row.BackgroundTransparency = 1
            local t = Instance.new("TextLabel", row)
            t.Size = UDim2.new(1, 0, 1, 0)
            t.BackgroundTransparency = 1
            t.Text = T("empty_list")
            t.TextColor3 = Color3.fromRGB(140, 140, 140)
            t.Font = Enum.Font.Gotham
            t.TextSize = 10
            return
        end
        for i, name in ipairs(sorted) do
            local row = Instance.new("Frame", box)
            row.LayoutOrder = i
            row.Size = UDim2.new(1, 0, 0, 30)
            row.BackgroundColor3 = Color3.fromRGB(28, 28, 28)
            row.BackgroundTransparency = 0.05
            row.BorderSizePixel = 0
            Instance.new("UICorner", row).CornerRadius = UDim.new(0, 6)
            local lbl = Instance.new("TextLabel", row)
            lbl.Size = UDim2.new(1, -70, 1, 0)
            lbl.Position = UDim2.new(0, 10, 0, 0)
            lbl.BackgroundTransparency = 1
            lbl.Text = name
            lbl.TextColor3 = Color3.new(1, 1, 1)
            lbl.Font = Enum.Font.Gotham
            lbl.TextSize = 11
            lbl.TextXAlignment = Enum.TextXAlignment.Left
            lbl.TextTruncate = Enum.TextTruncate.AtEnd
            local p = pri[name] or 0
            local pb = Instance.new("TextButton", row)
            pb.Size = UDim2.new(0, 52, 0, 22)
            pb.Position = UDim2.new(1, -60, 0.5, -11)
            pb.BackgroundColor3 = p > 0 and GetAccent()
                or Color3.fromRGB(50, 50, 50)
            pb.Text = p > 0 and ("P" .. p) or "—"
            pb.TextColor3 = p > 0 and Color3.new(0, 0, 0)
                or Color3.new(1, 1, 1)
            pb.Font = Enum.Font.GothamBold
            pb.TextSize = 10
            pb.BorderSizePixel = 0
            Instance.new("UICorner", pb).CornerRadius = UDim.new(0, 4)
            pb.MouseButton1Click:Connect(function()
                if not Alive() then return end
                local cur = (pri[name] or 0) + 1
                if cur > 9 then cur = 0 end
                pri[name] = cur
                RequestSave()
                if RefreshVoteLists then pcall(RefreshVoteLists) end
            end)
        end
    end
    build(voteMapList, _G.XenoV5.VoteKnownMaps or {},
        _G.XenoV5.VoteMapPriority or {}, voteView == "Maps")
    build(voteModeList, _G.XenoV5.VoteKnownModes or {},
        _G.XenoV5.VoteModePriority or {}, voteView == "Modes")
end

CreateSection(tabExtras, "s_fk")
CreateToggle(tabExtras, "fk_on", "FakeKnife", function(s)
    GiveFakeKnife(s)
end)
CreateToggle(tabExtras, "fk_hold", "FakeKnifeHold", function()
    if fakeTool then
        pcall(function() fakeTool:Destroy() end)
        fakeTool = nil
    end
    GiveFakeKnife(_G.XenoV5.FakeKnife == true)
end)
CreateToggle(tabExtras, "fk_str", "FakeKnifeStraight")
CreateSlider(tabExtras, "Arm Pitch", "ArmPitch", -180, 180, -90, 0)
CreateSlider(tabExtras, "Arm Yaw", "ArmYaw", -180, 180, 0, 0)
CreateSlider(tabExtras, "Arm Roll", "ArmRoll", -180, 180, 0, 0)
CreateToggle(tabExtras, "fk_auto", "FakeKnifeAuto")
CreateDropdown(tabExtras, "fk_name", "FakeKnifeName",
    {"Knife", "FakeKnife", "Swing"}, "Knife", function()
        GiveFakeKnife(_G.XenoV5.FakeKnife == true)
    end)
CreateTextBox(tabExtras, "fk_anim", "FakeKnifeAnim", "rbxassetid://123456")

CreateSection(tabInjects, "s_ext")
CreateButton(tabInjects, "inj_bot", function()
    Notify("NORMALNIY", "Bot Injected!", 3)
    pcall(function()
        loadstring(game:HttpGet('https://raw.githubusercontent.com/doloword-hash/botscr54iptts.lua/refs/heads/main/Inject1.lua'))()
    end)
end)
CreateButton(tabInjects, "inj_tp", function()
    Notify("NORMALNIY", "Tab Teleport Injected!", 3)
    pcall(function()
        loadstring(game:HttpGet('https://raw.githubusercontent.com/doloword-hash/botscr54iptts.lua/refs/heads/main/Inject2.lua'))()
    end)
end)
CreateButton(tabInjects, "inj_fl", function()
    Notify("NORMALNIY", "Fling Injected!", 3)
    pcall(function()
        loadstring(game:HttpGet('https://raw.githubusercontent.com/doloword-hash/botscr54iptts.lua/refs/heads/main/KILASIKFLING.lua'))()
    end)
end)
CreateButton(tabInjects, "inj_multi", function()
    Notify("NORMALNIY", "MultiTAB Injected!", 3)
    pcall(function()
        loadstring(game:HttpGet('https://raw.githubusercontent.com/doloword-hash/botscr54iptts.lua/refs/heads/main/Multi%20inject%203'))()
    end)
end)

ApplyLanguage()
ApplyScale()
ApplyOpacity()
ApplyAccent()
ApplyBlur(_G.XenoV5.MenuBlur == true)
ApplyNewYear()
ApplyDebugVisibility()
UpdateMenuKeyBtn()
pcall(function() GiveFakeKnife(_G.XenoV5.FakeKnife == true) end)
pcall(RefreshWhitelistUI)
pcall(RefreshThreatUI)
pcall(RefreshVoteLists)
pcall(RefreshUsersUI)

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
    local lc = player.Character
    local lr = lc and lc:FindFirstChild("HumanoidRootPart")
    local la = GetTracerAttachment(lr)
    for _, p in pairs(Players:GetPlayers()) do
        if p ~= player then
            local c = p.Character
            local shielded = IsWhitelisted(p)
            if IsCharAlive(c) then
                local root = c:FindFirstChild("HumanoidRootPart")
                local role = GetPlayerRole(p)
                local hl = c:FindFirstChild("XenoESP_HL")
                local beam = c:FindFirstChild("XenoTracer")
                if shielded and not _G.XenoV5.WhitelistShowESP then
                    if hl then hl.Enabled = false end
                    if beam then beam.Enabled = false end
                else
                    if not hl then
                        hl = Instance.new("Highlight")
                        hl.Name = "XenoESP_HL"
                        hl.Parent = c
                    end
                    hl.DepthMode = _G.XenoV5.Chams
                        and Enum.HighlightDepthMode.AlwaysOnTop
                        or Enum.HighlightDepthMode.Occluded
                    if role == "Murderer" then
                        if not shielded then mdrChar = c end
                        hl.Enabled = _G.XenoV5.ESP_Murderer
                        hl.FillColor = Color3.fromRGB(255, 0, 0)
                        hl.OutlineColor = Color3.fromRGB(255, 80, 80)
                    elseif role == "Sheriff" then
                        if not shielded then shfChar = c end
                        hl.Enabled = _G.XenoV5.ESP_Sheriff
                        hl.FillColor = Color3.fromRGB(0, 100, 255)
                        hl.OutlineColor = Color3.fromRGB(120, 180, 255)
                    else
                        hl.Enabled = _G.XenoV5.ESP_Innocent
                        hl.FillColor = Color3.fromRGB(0, 255, 0)
                        hl.OutlineColor = Color3.fromRGB(120, 255, 120)
                    end
                    if _G.XenoV5.Tracers and la and root then
                        local ta = GetTracerAttachment(root)
                        if not beam then
                            beam = Instance.new("Beam")
                            beam.Name = "XenoTracer"
                            beam.Parent = c
                        end
                        beam.Attachment0 = la
                        beam.Attachment1 = ta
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
                end
                if root and not shielded then
                    if _G.XenoV5.HitboxExpander then
                        root.Size = Vector3.new(6, 6, 6)
                        root.Transparency = 0.7
                        root.CanCollide = true
                    else
                        root.Size = Vector3.new(2, 2, 1)
                        root.Transparency = 1
                        if not _G.XenoV5.AntiFling then
                            root.CanCollide = true
                        end
                    end
                end
            end
        end
    end
end

-- [FLY]
local flying = false
local flyBv, flyBg
local function HandleFly()
    local c = player.Character
    if not c or not c:FindFirstChild("HumanoidRootPart") then return end
    local hrp = c.HumanoidRootPart
    local hum = c:FindFirstChild("Humanoid")
    if not hum then return end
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
        local d = Vector3.new(0, 0, 0)
        if UserInputService:IsKeyDown(Enum.KeyCode.W) then
            d = d + camera.CFrame.LookVector
        end
        if UserInputService:IsKeyDown(Enum.KeyCode.S) then
            d = d - camera.CFrame.LookVector
        end
        if UserInputService:IsKeyDown(Enum.KeyCode.A) then
            d = d - camera.CFrame.RightVector
        end
        if UserInputService:IsKeyDown(Enum.KeyCode.D) then
            d = d + camera.CFrame.RightVector
        end
        if UserInputService:IsKeyDown(Enum.KeyCode.Space) then
            d = d + Vector3.new(0, 1, 0)
        end
        if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then
            d = d - Vector3.new(0, 1, 0)
        end
        if d.Magnitude > 0 then
            flyBv.Velocity = d.Unit * _G.XenoV5.FlySpeed
        else
            flyBv.Velocity = Vector3.new(0, 0, 0)
        end
    end
end

local function MakeRayParams(exclude)
    local p = RaycastParams.new()
    p.FilterDescendantsInstances = exclude
    local okF = pcall(function()
        p.FilterType = Enum.RaycastFilterType.Exclude
    end)
    if not okF then p.FilterType = Enum.RaycastFilterType.Blacklist end
    return p
end

local function HandleWaterWalk()
    if not _G.XenoV5.WaterWalk then return end
    local c = player.Character
    if not c then return end
    local hrp = c:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    local okR, res = pcall(function()
        return workspace:Raycast(hrp.Position, Vector3.new(0, -4, 0),
            MakeRayParams({c}))
    end)
    if okR and res then
        local isW = res.Material == Enum.Material.Water
            or res.Instance.Name:lower():find("water") ~= nil
        if isW then
            hrp.CFrame = CFrame.new(hrp.Position.X,
                res.Position.Y + 2.5, hrp.Position.Z)
            hrp.Velocity = Vector3.new(hrp.Velocity.X, 0, hrp.Velocity.Z)
        end
    end
end

-- [AIMBOT]
local lastGunShot, lastSheriffKill, lastAura = 0, 0, 0
local fakeLagBusy, doorsCleaned = false, false
local lastGunSearch, spinAngle = 0, 0
local AUTO_SHOOT_COOLDOWN = 0.16
local aimMemory = {target = nil, lastPos = nil, lastTime = 0,
    smoothVel = Vector3.new(0, 0, 0)}

local function GetSmoothVelocity(part)
    local now, pos = tick(), part.Position
    if aimMemory.target ~= part or not aimMemory.lastPos
        or now - aimMemory.lastTime > 0.25
        or now - aimMemory.lastTime <= 0.0001 then
        aimMemory.target = part
        aimMemory.lastPos = pos
        aimMemory.lastTime = now
        aimMemory.smoothVel = part.AssemblyLinearVelocity
            or part.Velocity or Vector3.new(0, 0, 0)
        return aimMemory.smoothVel
    end
    local dt = now - aimMemory.lastTime
    local iv = (pos - aimMemory.lastPos) / dt
    if iv.Magnitude > 140 then iv = iv.Unit * 140 end
    aimMemory.smoothVel = aimMemory.smoothVel:Lerp(iv, 0.45)
    aimMemory.lastPos = pos
    aimMemory.lastTime = now
    return aimMemory.smoothVel
end

local function IsTargetAirborne(c)
    local okA, air = pcall(function()
        local root = c:FindFirstChild("HumanoidRootPart")
        if not root then return false end
        local f = {c}
        if player.Character then table.insert(f, player.Character) end
        local r = workspace:Raycast(root.Position - Vector3.new(0, 1, 0),
            Vector3.new(0, -4.5, 0), MakeRayParams(f))
        return r == nil
    end)
    return okA and air or false
end

local function GetSmartAimPosition(tc, tp)
    local base = tp.Position
    local vel = GetSmoothVelocity(tp)
    local my = player.Character
        and player.Character:FindFirstChild("HumanoidRootPart")
    local dist = my and (my.Position - base).Magnitude or 60
    local ping = 0
    local okP, pv = pcall(function() return player:GetNetworkPing() end)
    if okP and type(pv) == "number" then ping = pv end
    local pt = math.clamp(0.035 + ping * 1.35 + dist / 1600, 0, 0.22)
    if vel.Magnitude < 2 then pt = math.min(pt, 0.02) end
    local pr = base + vel * pt
    if math.abs(vel.Y) > 6 and IsTargetAirborne(tc) then
        pr = pr - Vector3.new(0, 0.5 * workspace.Gravity * pt * pt, 0)
    end
    if pr ~= pr then pr = base end
    return pr
end

local function AimAndShoot()
    if not Alive() then return end
    if _G.XenoV5.ThreatOn then return end
    camera = workspace.CurrentCamera
    if not camera then return end
    local need = _G.XenoV5.GunAimbot or _G.XenoV5.AutoShoot
        or _G.XenoV5.SheriffAutoKill
    if not need then aimMemory.target = nil return end
    if not HasGunEquipped() then aimMemory.target = nil return end
    local target = mdrChar or GetMurderer()
    if not IsCharAlive(target) then aimMemory.target = nil return end
    local tp = Players:GetPlayerFromCharacter(target)
    if IsWhitelisted(tp) then aimMemory.target = nil return end
    local part = target:FindFirstChild("HumanoidRootPart")
        or target:FindFirstChild("Torso") or target:FindFirstChild("Head")
    if not part then return end
    local fov = _G.XenoV5.AimbotFOV or 360
    local cp, on = camera:WorldToViewportPoint(part.Position)
    if fov < 360 then
        if not on then return end
        local d = (Vector2.new(cp.X, cp.Y) - GetScreenCenter()).Magnitude
        if d > fov then return end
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
    local sp, son = camera:WorldToViewportPoint(aimPos)
    local should = _G.XenoV5.AutoShoot or _G.XenoV5.SheriffAutoKill
    if should and son and tick() - lastGunShot > AUTO_SHOOT_COOLDOWN then
        lastGunShot = tick()
        local sx, sy = sp.X, sp.Y
        task.delay(0.01, function()
            if Alive() then DoMouseClickAt(sx, sy) end
        end)
    end
end

pcall(function() RunService:UnbindFromRenderStep("XenoAimbot") end)
local aimBindOK = pcall(function()
    RunService:BindToRenderStep("XenoAimbot",
        Enum.RenderPriority.Camera.Value + 1, function()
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
        ApplyArmPose()
        if threatInfo and threatInfo.Parent and DebugOn() then
            threatInfo.Text = threatStatus
        end
        if not _G.XenoV5.RealisticShaders then
            if _G.XenoV5.AlwaysDay then Lighting.ClockTime = 12 end
            if _G.XenoV5.AlwaysNight then Lighting.ClockTime = 0 end
        end
        if camera and camera.FieldOfView ~= _G.XenoV5.FOV then
            camera.FieldOfView = _G.XenoV5.FOV
        end
        local c = player.Character
        if not c then return end
        local hrp = c:FindFirstChild("HumanoidRootPart")
        local hum = c:FindFirstChild("Humanoid")
        if not hrp or not hum then return end
        if nySnowPart and nySnowPart.Parent then
            nySnowPart.CFrame = CFrame.new(hrp.Position + Vector3.new(0, 45, 0))
        end
        if _G.XenoV5.SpeedHack then
            hum.WalkSpeed = _G.XenoV5.SpeedValue
        end
        if HandleThreat() then
            if hum.PlatformStand and not flying and not flingBusy then
                hum.PlatformStand = false
            end
            return
        end
        if _G.XenoV5.Spin then
            local sp = math.clamp(_G.XenoV5.SpinSpeed or 30, 1, 120)
            hrp.CFrame = hrp.CFrame * CFrame.Angles(0, math.rad(sp), 0)
        end
        local murderer = mdrChar or GetMurderer()
        if _G.XenoV5.Tornado and IsCharAlive(murderer) then
            local mR = murderer:FindFirstChild("HumanoidRootPart")
            if mR then
                spinAngle = spinAngle
                    + (0.2 * (_G.XenoV5.TornadoIntensity or 1))
                local rad = _G.XenoV5.TornadoRadius or 15
                local orbit = mR.Position + Vector3.new(
                    math.cos(spinAngle) * rad, 5, math.sin(spinAngle) * rad)
                hrp.CFrame = CFrame.lookAt(orbit, mR.Position)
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
        if hum.PlatformStand and not flying and not flingBusy then
            hum.PlatformStand = false
        end
        if _G.XenoV5.SheriffAutoKill and HasGunEquipped()
            and IsCharAlive(murderer) then
            if tick() - lastSheriffKill > 0.25 then
                lastSheriffKill = tick()
                hrp.CFrame = murderer.HumanoidRootPart.CFrame
                    * CFrame.new(0, 5, -12)
            end
        end
    end)
end)

-- [ANTI-FLING]
local antiFlingParts, antiFlingConnections = {}, {}
local function SetupAntiFlingCharacter(c)
    if not c or antiFlingParts[c] then return end
    antiFlingParts[c] = {}
    local function add(p)
        if p:IsA("BasePart") then table.insert(antiFlingParts[c], p) end
    end
    for _, p in pairs(c:GetDescendants()) do add(p) end
    local conn = {}
    conn.DescendantAdded = c.DescendantAdded:Connect(function(p)
        if antiFlingParts[c] then add(p) end
    end)
    conn.AncestryChanged = c.AncestryChanged:Connect(function()
        if not c.Parent then
            antiFlingParts[c] = nil
            if antiFlingConnections[c] then
                pcall(function()
                    antiFlingConnections[c].DescendantAdded:Disconnect()
                end)
                pcall(function()
                    antiFlingConnections[c].AncestryChanged:Disconnect()
                end)
                antiFlingConnections[c] = nil
            end
        end
    end)
    antiFlingConnections[c] = conn
end

RunService.RenderStepped:Connect(function()
    if not Alive() then return end
    if not _G.XenoV5.AntiFling then return end
    pcall(function()
        for _, v in pairs(Players:GetPlayers()) do
            if v ~= player and v.Character and v ~= currentFlingTarget
                and not IsWhitelisted(v) then
                local c = v.Character
                SetupAntiFlingCharacter(c)
                local parts = antiFlingParts[c]
                if parts then
                    for i = #parts, 1, -1 do
                        local p = parts[i]
                        if not p or not p.Parent then
                            table.remove(parts, i)
                        else
                            p.CanCollide = false
                            p.Velocity = Vector3.new(0, 0, 0)
                            p.RotVelocity = Vector3.new(0, 0, 0)
                        end
                    end
                end
            end
        end
    end)
end)

-- [HEARTBEAT]
RunService.Heartbeat:Connect(function()
    if not Alive() then return end
    pcall(function()
        if _G.XenoV5.Noclip and not flingBusy and player.Character then
            for _, p in pairs(player.Character:GetDescendants()) do
                if p:IsA("BasePart") then p.CanCollide = false end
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

mouse.Button1Down:Connect(function()
    if not Alive() then return end
    if _G.XenoV5.CtrlClickTP
        and UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then
        local c = player.Character
        if mouse.Hit and c and c:FindFirstChild("HumanoidRootPart") then
            c.HumanoidRootPart.CFrame =
                CFrame.new(mouse.Hit.Position + Vector3.new(0, 3, 0))
        end
        return
    end
    if _G.XenoV5.PartBuilder and _G.XenoV5.PartClickSpawn
        and not UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then
        if mouse.Hit then SpawnPartAt(mouse.Hit.Position) end
    end
end)

-- [KILL AURA]
task.spawn(function()
    while Alive() do
        task.wait(0.1)
        pcall(function()
            if not _G.XenoV5.MurdererAura then return end
            if _G.XenoV5.ThreatOn then return end
            if not HasKnifeEquipped() then return end
            local c = player.Character
            if not c then return end
            local hrp = c:FindFirstChild("HumanoidRootPart")
            if not hrp then return end
            if tick() - lastAura < 0.15 then return end
            for _, t in pairs(Players:GetPlayers()) do
                if t ~= player and not IsWhitelisted(t)
                    and IsCharAlive(t.Character) then
                    local tr = t.Character:FindFirstChild("HumanoidRootPart")
                    if tr then
                        local d = (hrp.Position - tr.Position).Magnitude
                        if d <= _G.XenoV5.KillAuraRange then
                            hrp.CFrame = tr.CFrame * CFrame.new(0, 0, 1.2)
                            local cen = GetScreenCenter()
                            DoMouseClickAt(cen.X, cen.Y)
                            lastAura = tick()
                            break
                        end
                    end
                end
            end
        end)
    end
end)

-- [COIN FARM]
local cachedCoinContainer, coinScanTime = nil, 0
local coinBlacklist = {}
local coinsCollected, coinsSkipped = 0, 0
local farmStart = tick()

local function GetCoinPart(c)
    if not c then return nil end
    if c:IsA("BasePart") then return c end
    return c:FindFirstChildWhichIsA("BasePart")
end
local function ContainerHasCoins(cont)
    for _, c in pairs(cont:GetChildren()) do
        if c.Name:find("Coin") and GetCoinPart(c) then return true end
    end
    return false
end
local function FindCoinContainer()
    if cachedCoinContainer and cachedCoinContainer.Parent
        and ContainerHasCoins(cachedCoinContainer) then
        return cachedCoinContainer
    end
    if tick() - coinScanTime < 0.5 and cachedCoinContainer
        and cachedCoinContainer.Parent then
        return cachedCoinContainer
    end
    coinScanTime = tick()
    cachedCoinContainer = nil
    local my = player.Character
        and player.Character:FindFirstChild("HumanoidRootPart")
    local best, bestD = nil, math.huge
    for _, d in pairs(workspace:GetDescendants()) do
        if d.Name == "CoinContainer" then
            for _, c in pairs(d:GetChildren()) do
                if c.Name:find("Coin") then
                    local p = GetCoinPart(c)
                    if p then
                        local dd = my
                            and (p.Position - my.Position).Magnitude or 0
                        if dd < bestD then bestD = dd best = d end
                        break
                    end
                end
            end
        end
    end
    cachedCoinContainer = best
    return best
end
local function CheckCashbagFull()
    local okF, full = pcall(function()
        local pg = player:FindFirstChild("PlayerGui")
        local mg = pg and pg:FindFirstChild("MainGUI")
        local gg = mg and mg:FindFirstChild("Game")
        local cb = gg and gg:FindFirstChild("Cashbag")
        if cb then
            local f = cb:FindFirstChild("Full")
            if f and f.Visible then return true end
        end
        return false
    end)
    return okF and full or false
end

task.spawn(function()
    while Alive() do
        task.wait(0.02)
        if not _G.XenoV5.AutoFarmCoins then
            cachedCoinContainer = nil
            if farmLabel and farmLabel.Parent and DebugOn() then
                farmLabel.Text = T("farm_off") .. " | "
                    .. T("total") .. ": " .. coinsCollected
            end
        else
            pcall(function()
                local now = tick()
                for p, exp in pairs(coinBlacklist) do
                    if now > exp or not p.Parent then
                        coinBlacklist[p] = nil
                    end
                end
                local c = player.Character
                if not c then return end
                local hrp = c:FindFirstChild("HumanoidRootPart")
                if not hrp then return end
                local cont = FindCoinContainer()
                if not cont then return end
                local coins = {}
                for _, cc in pairs(cont:GetChildren()) do
                    if cc.Name:find("Coin") then
                        local p = GetCoinPart(cc)
                        if p and not coinBlacklist[p] then
                            table.insert(coins, p)
                        end
                    end
                end
                if #coins == 0 then return end
                table.sort(coins, function(a, b)
                    return (a.Position - hrp.Position).Magnitude
                        < (b.Position - hrp.Position).Magnitude
                end)
                local coin = coins[1]
                local sp = math.clamp(_G.XenoV5.AutoFarmSpeed or 120, 20, 300)
                local dw = math.clamp(_G.XenoV5.CoinDwell or 0.05, 0, 1.5)
                local to = math.clamp(_G.XenoV5.CoinTimeout or 1.2, 0.3, 5)
                local st = tick()
                local reach = nil
                while Alive() and _G.XenoV5.AutoFarmCoins and coin.Parent do
                    if tick() - st > to then break end
                    local target = coin.Position + Vector3.new(0, 1, 0)
                    local delta = target - hrp.Position
                    local dist = delta.Magnitude
                    if dist < 2.5 then
                        if not reach then reach = tick() end
                        if tick() - reach >= dw then break end
                    else
                        local step = math.min(dist, sp * 0.016)
                        hrp.CFrame = hrp.CFrame + delta.Unit * step
                        hrp.Velocity = Vector3.new(0, 0, 0)
                    end
                    task.wait(0.016)
                end
                if not coin.Parent then
                    coinsCollected = coinsCollected + 1
                else
                    coinBlacklist[coin] = tick() + 4
                    coinsSkipped = coinsSkipped + 1
                end
                if CheckCashbagFull() then
                    pcall(function() c:BreakJoints() end)
                    task.wait(0.5)
                end
                if farmLabel and farmLabel.Parent and DebugOn() then
                    local mins = math.max((tick() - farmStart) / 60, 0.01)
                    farmLabel.Text = string.format("%s: %d | %.1f%s | skip: %d",
                        T("coins"), coinsCollected, coinsCollected / mins,
                        T("per_min"), coinsSkipped)
                end
            end)
        end
    end
end)

-- [AUTO GRAB GUN]
task.spawn(function()
    while Alive() do
        task.wait(0.25)
        pcall(function()
            if not _G.XenoV5.AutoGrabGun then return end
            if _G.IsTeleporting then return end
            if IsLocalMurderer() then return end
            if HasGunAnywhere() then return end
            local c = player.Character
            if not c then return end
            local hrp = c:FindFirstChild("HumanoidRootPart")
            if not hrp then return end
            if not cachedGunDrop and tick() - lastGunSearch > 5 then
                lastGunSearch = tick()
                local d = FindAny("GunDrop", 1)
                if d then SetCachedGun(d) end
            end
            if cachedGunDrop and cachedGunDrop.Parent then
                local m = GetMurderer()
                local safe = true
                if m and m:FindFirstChild("HumanoidRootPart") then
                    local d = (m.HumanoidRootPart.Position
                        - cachedGunDrop.Position).Magnitude
                    if d < 10 then safe = false end
                end
                if safe then
                    UnequipFakeKnife()
                    _G.IsTeleporting = true
                    local old = hrp.CFrame
                    hrp.CFrame = cachedGunDrop.CFrame + Vector3.new(0, 2, 0)
                    task.wait(0.25)
                    hrp.CFrame = old
                    task.wait(0.5)
                    _G.IsTeleporting = false
                end
            end
        end)
    end
end)

-- [CHAT SPAM]
task.spawn(function()
    while Alive() do
        if _G.XenoV5.ChatSpam then
            pcall(function()
                local ce = ReplicatedStorage:FindFirstChild("DefaultChatSystemChatEvents")
                if ce then
                    local se = ce:FindFirstChild("SayMessageRequest")
                    if se then se:FireServer(_G.XenoV5.SpamText, "All") end
                end
            end)
        end
        task.wait(2.5)
    end
end)

-- [ANTI-AFK]
task.spawn(function()
    local vu = nil
    pcall(function() vu = game:GetService("VirtualUser") end)
    while Alive() do
        task.wait(45)
        if _G.XenoV5.AntiAFK and vu then
            pcall(function()
                vu:CaptureController()
                vu:ClickButton2(Vector2.new())
            end)
        end
    end
end)
pcall(function()
    player.Idled:Connect(function()
        if not Alive() then return end
        if not _G.XenoV5.AntiAFK then return end
        pcall(function()
            local vu = game:GetService("VirtualUser")
            vu:CaptureController()
            vu:ClickButton2(Vector2.new())
        end)
    end)
end)

-- [RESPAWN]
player.CharacterAdded:Connect(function(c)
    if not Alive() then return end
    getgenv().OldPos = nil
    fakeLagBusy = false
    pcall(function() if flyBv then flyBv:Destroy() end end)
    pcall(function() if flyBg then flyBg:Destroy() end end)
    flyBv, flyBg = nil, nil
    flying = false
    fakeTrack = nil
    fakeTool = nil
    shoulderMotor = nil
    shoulderBaseC0 = nil
    threatLungeUntil = 0
    SetupDeathListenerForChar(c)
    task.wait(0.6)
    pcall(function() GiveFakeKnife(_G.XenoV5.FakeKnife == true) end)
end)
SetupDeathListenerForChar(player.Character)

-- =========================================================
-- [NET + CHAT v2] только для тех, у кого скрипт, через релей
-- МЕНЯЕШЬ ОДНУ СТРОКУ: NM_URL. Комната общая, кодов нет.
-- =========================================================
NM_URL = "https://mm2normalniyhub.pythonanywhere.com/"
NM_ROOM = "normalniy-global"
NM_HTTP = request or http_request or (syn and syn.request)
NM_ID = tostring(player.UserId) .. "_" .. tostring(math.random(1000, 9999))
NM_SEQ = 0
NM_SENT = 0
NM_RECV = 0
NM_USERS = {}
NM_PARTS = {}
NM_ID_BY_PART = {}
NM_PART_N = 0
NM_CHAT_N = 0
NM_STATUS = "init"

if _G.XenoV5.SharedBuilder == nil then _G.XenoV5.SharedBuilder = true end

function NM_Alive()
    if Alive then return Alive() end
    return true
end

function NM_Folder()
    if GetPartsFolder then return GetPartsFolder() end
    local f = workspace:FindFirstChild("NormalniyBuilderParts")
    if not f then
        f = Instance.new("Folder")
        f.Name = "NormalniyBuilderParts"
        f.Parent = workspace
    end
    return f
end

function NM_Post(kind, data)
    if not NM_Alive() then return end
    if not NM_HTTP then NM_STATUS = "no-http" return end
    NM_SENT = NM_SENT + 1
    NM_STATUS = "relay"
    local body = HttpService:JSONEncode({
        room = NM_ROOM, from = NM_ID,
        name = player.Name, disp = player.DisplayName,
        kind = kind, data = data,
    })
    task.spawn(function()
        pcall(function()
            NM_HTTP({
                Url = NM_URL,
                Method = "POST",
                Headers = {["Content-Type"] = "application/json"},
                Body = body,
            })
        end)
    end)
end

function NM_MakePart(d)
    local old = NM_PARTS[tostring(d.id)]
    if old and old.Parent then pcall(function() old:Destroy() end) end
    local p = Instance.new("Part")
    p.Size = Vector3.new(d.sx or 4, d.sy or 4, d.sz or 4)
    p.Color = Color3.fromRGB(d.r or 255, d.g or 60, d.b or 60)
    pcall(function() p.Material = Enum.Material[d.mat] end)
    pcall(function() p.Shape = Enum.PartType[d.shape] end)
    p.Transparency = d.tr or 0
    p.Anchored = (d.an == 1)
    p.CanCollide = (d.co == 1)
    p.CFrame = CFrame.new(d.x or 0, d.y or 0, d.z or 0)
    p.Name = "NMP_" .. tostring(d.id)
    p.Parent = NM_Folder()
    NM_PARTS[tostring(d.id)] = p
    NM_ID_BY_PART[p] = tostring(d.id)
    return p
end

function NM_ApplyBuild(d)
    if not _G.XenoV5.SharedBuilder then return end
    if not d or not d.op then return end
    local id = tostring(d.id)
    if d.op == "s" then
        NM_MakePart(d)
    elseif d.op == "g" or d.op == "k" then
        local p = NM_PARTS[id]
        if p and p.Parent then
            local m = (d.op == "g") and 1.25 or 0.8
            local ns = p.Size * m
            p.Size = Vector3.new(math.clamp(ns.X, 0.5, 60),
                math.clamp(ns.Y, 0.5, 60), math.clamp(ns.Z, 0.5, 60))
        end
    elseif d.op == "p" then
        local p = NM_PARTS[id]
        if p and p.Parent then
            p.Color = Color3.fromRGB(d.r or 255, d.g or 255, d.b or 255)
            pcall(function() p.Material = Enum.Material[d.mat] end)
            p.Transparency = d.tr or 0
        end
    elseif d.op == "d" then
        local p = NM_PARTS[id]
        if p then pcall(function() p:Destroy() end) end
        NM_PARTS[id] = nil
    elseif d.op == "c" then
        NM_Folder():ClearAllChildren()
        NM_PARTS = {}
        NM_ID_BY_PART = {}
    end
end

NM_AddChatRow = nil

function NM_OnMsg(m)
    if not m or m.from == NM_ID then return end
    NM_RECV = NM_RECV + 1
    NM_USERS[tostring(m.name)] = {disp = m.disp, t = tick()}
    if m.kind == "C" then
        if NM_AddChatRow then
            pcall(NM_AddChatRow, m.name, m.disp, tostring(m.data and m.data.t))
        end
    elseif m.kind == "B" then
        pcall(NM_ApplyBuild, m.data)
    end
end

task.spawn(function()
    task.wait(1)
    while NM_Alive() do
        if NM_HTTP then
            NM_STATUS = "relay"
            pcall(function()
                local res = NM_HTTP({
                    Url = NM_URL .. "?room=" .. NM_ROOM
                        .. "&after=" .. tostring(NM_SEQ),
                    Method = "GET",
                })
                local body = res and (res.Body or res.body)
                if body then
                    local d = HttpService:JSONDecode(body)
                    for _, m in ipairs(d.msgs or {}) do
                        if (m.seq or 0) > NM_SEQ then NM_SEQ = m.seq end
                        NM_OnMsg(m)
                    end
                end
            end)
        else
            NM_STATUS = "no-http"
        end
        task.wait(0.6)
    end
end)

task.spawn(function()
    task.wait(2)
    while NM_Alive() do
        NM_Post("H", {v = "hub"})
        task.wait(15)
    end
end)

-- === перехват стройки ===
if SpawnPartAt then
    NM_OrigSpawn = SpawnPartAt
    SpawnPartAt = function(pos)
        local part = NM_OrigSpawn(pos)
        if part and _G.XenoV5.SharedBuilder then
            NM_PART_N = NM_PART_N + 1
            local id = tostring(player.UserId % 100000) .. "_" .. NM_PART_N
            NM_PARTS[id] = part
            NM_ID_BY_PART[part] = id
            local c = part.Color
            NM_Post("B", {op = "s", id = id,
                x = part.Position.X, y = part.Position.Y, z = part.Position.Z,
                sx = part.Size.X, sy = part.Size.Y, sz = part.Size.Z,
                r = math.floor(c.R * 255), g = math.floor(c.G * 255),
                b = math.floor(c.B * 255),
                mat = part.Material.Name, shape = part.Shape.Name,
                tr = part.Transparency,
                an = part.Anchored and 1 or 0,
                co = part.CanCollide and 1 or 0})
        end
        return part
    end
end

if EditLastPart then
    NM_OrigEdit = EditLastPart
    EditLastPart = function(mode)
        local before = lastBuiltPart
        NM_OrigEdit(mode)
        if not _G.XenoV5.SharedBuilder then return end
        local id = before and NM_ID_BY_PART[before]
        if not id then return end
        if mode == "grow" or mode == "shrink" then
            NM_Post("B", {op = (mode == "grow") and "g" or "k", id = id})
        elseif mode == "paint" then
            local p = NM_PARTS[id]
            if p and p.Parent then
                local c = p.Color
                NM_Post("B", {op = "p", id = id,
                    r = math.floor(c.R * 255), g = math.floor(c.G * 255),
                    b = math.floor(c.B * 255),
                    mat = p.Material.Name, tr = p.Transparency})
            end
        elseif mode == "delete" then
            NM_Post("B", {op = "d", id = id})
            NM_PARTS[id] = nil
        end
    end
end

if ClearAllParts then
    NM_OrigClear = ClearAllParts
    ClearAllParts = function()
        NM_OrigClear()
        NM_PARTS = {}
        NM_ID_BY_PART = {}
        if _G.XenoV5.SharedBuilder then NM_Post("B", {op = "c"}) end
    end
end

-- === вкладка CHAT ===
NM_TAB = CreateTab("Chat", "💬")
CreateSection(NM_TAB, "Чат скрипта")
NM_CHATBOX = nil
do
    local host = NM_TAB
    if GetHost then host = GetHost(NM_TAB) or NM_TAB end
    NM_CHATBOX = Instance.new("ScrollingFrame", host)
    NM_CHATBOX.Size = UDim2.new(1, 0, 0, 250)
    NM_CHATBOX.BackgroundColor3 = Color3.fromRGB(18, 18, 18)
    NM_CHATBOX.BackgroundTransparency = 0.1
    NM_CHATBOX.BorderSizePixel = 0
    NM_CHATBOX.ScrollBarThickness = 3
    NM_CHATBOX.CanvasSize = UDim2.new(0, 0, 0, 0)
    pcall(function()
        NM_CHATBOX.AutomaticCanvasSize = Enum.AutomaticSize.Y
    end)
    Instance.new("UICorner", NM_CHATBOX).CornerRadius = UDim.new(0, 6)
    local l = Instance.new("UIListLayout", NM_CHATBOX)
    l.Padding = UDim.new(0, 6)
    l.SortOrder = Enum.SortOrder.LayoutOrder
    local p = Instance.new("UIPadding", NM_CHATBOX)
    p.PaddingTop = UDim.new(0, 6)
    p.PaddingLeft = UDim.new(0, 6)
    p.PaddingRight = UDim.new(0, 6)
end

NM_AddChatRow = function(name, disp, text)
    if not NM_CHATBOX or not NM_CHATBOX.Parent then return end
    NM_CHAT_N = NM_CHAT_N + 1
    local row = Instance.new("Frame", NM_CHATBOX)
    row.LayoutOrder = NM_CHAT_N
    row.Size = UDim2.new(1, -6, 0, 54)
    row.BackgroundColor3 = Color3.fromRGB(26, 26, 26)
    row.BackgroundTransparency = 0.05
    row.BorderSizePixel = 0
    Instance.new("UICorner", row).CornerRadius = UDim.new(0, 6)
    local uid = 0
    for _, p in pairs(Players:GetPlayers()) do
        if p.Name == name then uid = p.UserId break end
    end
    if uid == 0 and name == player.Name then uid = player.UserId end
    local av = Instance.new("ImageLabel", row)
    av.Size = UDim2.new(0, 32, 0, 32)
    av.Position = UDim2.new(0, 6, 0, 6)
    av.BackgroundColor3 = Color3.fromRGB(45, 45, 45)
    av.BorderSizePixel = 0
    if uid ~= 0 then
        av.Image = "rbxthumb://type=AvatarHeadShot&id="
            .. tostring(uid) .. "&w=150&h=150"
    end
    Instance.new("UICorner", av).CornerRadius = UDim.new(1, 0)
    local dn = Instance.new("TextLabel", row)
    dn.Size = UDim2.new(1, -50, 0, 15)
    dn.Position = UDim2.new(0, 44, 0, 5)
    dn.BackgroundTransparency = 1
    dn.Text = tostring(disp or name)
    dn.TextColor3 = Color3.new(1, 1, 1)
    dn.Font = Enum.Font.GothamBold
    dn.TextSize = 11
    dn.TextXAlignment = Enum.TextXAlignment.Left
    dn.TextTruncate = Enum.TextTruncate.AtEnd
    local un = Instance.new("TextLabel", row)
    un.Size = UDim2.new(1, -50, 0, 13)
    un.Position = UDim2.new(0, 44, 0, 20)
    un.BackgroundTransparency = 1
    un.Text = "@" .. tostring(name)
    un.TextColor3 = Color3.fromRGB(165, 165, 165)
    un.Font = Enum.Font.Gotham
    un.TextSize = 10
    un.TextXAlignment = Enum.TextXAlignment.Left
    local body = Instance.new("TextLabel", row)
    body.Size = UDim2.new(1, -50, 0, 18)
    body.Position = UDim2.new(0, 44, 0, 34)
    body.BackgroundTransparency = 1
    body.Text = tostring(text)
    body.TextColor3 = Color3.fromRGB(225, 225, 225)
    body.Font = Enum.Font.Gotham
    body.TextSize = 11
    body.TextXAlignment = Enum.TextXAlignment.Left
    body.TextTruncate = Enum.TextTruncate.AtEnd
    task.defer(function()
        pcall(function()
            NM_CHATBOX.CanvasPosition = Vector2.new(0,
                math.max(0, NM_CHATBOX.AbsoluteCanvasSize.Y))
        end)
    end)
end

do
    local host = NM_TAB
    if GetHost then host = GetHost(NM_TAB) or NM_TAB end
    local row = Instance.new("Frame", host)
    row.Size = UDim2.new(1, 0, 0, 40)
    row.BackgroundTransparency = 1
    NM_INPUT = Instance.new("TextBox", row)
    NM_INPUT.Size = UDim2.new(1, -90, 1, 0)
    NM_INPUT.BackgroundColor3 = Color3.fromRGB(15, 15, 15)
    NM_INPUT.Text = ""
    NM_INPUT.PlaceholderText = "Сообщение всем со скриптом..."
    NM_INPUT.PlaceholderColor3 = Color3.fromRGB(110, 110, 110)
    NM_INPUT.TextColor3 = Color3.fromRGB(0, 255, 128)
    NM_INPUT.Font = Enum.Font.Gotham
    NM_INPUT.TextSize = 11
    NM_INPUT.ClearTextOnFocus = false
    NM_INPUT.TextXAlignment = Enum.TextXAlignment.Left
    Instance.new("UICorner", NM_INPUT).CornerRadius = UDim.new(0, 6)
    local send = Instance.new("TextButton", row)
    send.Size = UDim2.new(0, 84, 1, 0)
    send.Position = UDim2.new(1, -84, 0, 0)
    send.BackgroundColor3 = Color3.fromRGB(0, 255, 128)
    send.Text = "Отправить"
    send.TextColor3 = Color3.new(0, 0, 0)
    send.Font = Enum.Font.GothamBold
    send.TextSize = 11
    Instance.new("UICorner", send).CornerRadius = UDim.new(0, 6)
    NM_DoSend = function()
        if not NM_Alive() then return end
        local txt = NM_INPUT.Text
        if txt == "" then return end
        NM_INPUT.Text = ""
        NM_Post("C", {t = txt})
        NM_AddChatRow(player.Name, player.DisplayName, txt)
    end
    send.MouseButton1Click:Connect(NM_DoSend)
    NM_INPUT.FocusLost:Connect(function(enter)
        if enter then NM_DoSend() end
    end)
end

CreateSection(NM_TAB, "Синхронизация")
CreateToggle(NM_TAB, "Общая стройка (релей)", "SharedBuilder")
NM_NETINFO = nil
if CreateInfoLabel then
    NM_NETINFO = CreateInfoLabel(NM_TAB, 40)
else
    local host = NM_TAB
    if GetHost then host = GetHost(NM_TAB) or NM_TAB end
    NM_NETINFO = Instance.new("TextLabel", host)
    NM_NETINFO.Size = UDim2.new(1, 0, 0, 40)
    NM_NETINFO.BackgroundColor3 = Color3.fromRGB(18, 18, 18)
    NM_NETINFO.BackgroundTransparency = 0.1
    NM_NETINFO.TextColor3 = Color3.fromRGB(160, 200, 255)
    NM_NETINFO.Font = Enum.Font.Gotham
    NM_NETINFO.TextSize = 10
    NM_NETINFO.TextWrapped = true
    Instance.new("UICorner", NM_NETINFO).CornerRadius = UDim.new(0, 6)
end

task.spawn(function()
    while NM_Alive() do
        task.wait(1)
        pcall(function()
            if not NM_NETINFO or not NM_NETINFO.Parent then return end
            local n = 0
            for _, e in pairs(NM_USERS) do
                if tick() - e.t < 60 then n = n + 1 end
            end
            NM_NETINFO.Text = string.format(
                "net=%s  http=%s\nсо скриптом: %d  sent=%d  recv=%d  seq=%d",
                NM_STATUS, tostring(NM_HTTP ~= nil), n,
                NM_SENT, NM_RECV, NM_SEQ)
        end)
    end
end)

print("[NORMALNIY][NET] room=" .. NM_ROOM .. " url=" .. NM_URL
    .. " http=" .. tostring(NM_HTTP ~= nil))

Notify("NORMALNIY MM2", "V" .. SCRIPT_VERSION .. " " .. T("loaded"), 5)
