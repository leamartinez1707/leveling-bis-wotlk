-- LevelingBiS: núcleo (namespace global, opciones guardadas, utilidades)
-- En 3.3.5a los addons NO comparten tabla por "..." (eso llegó en Cataclysm),
-- por eso el namespace es un global.
LevelingBiS = LevelingBiS or {}
local LBIS = LevelingBiS

LBIS.version = "0.11.0"
LBIS.items = {}

-- Índices de los campos de cada item (ver build_data.py)
LBIS.F = { LEVEL = 1, QUALITY = 2, INV = 3, CLASS = 4, SUB = 5, ARMOR = 6, DPS = 7, SPEED = 8,
           USABLE = 9, ACLASS = 10, ARACE = 11, RANDOM = 12, BOE = 13, REP = 14, REPRANK = 15,
           STATS = 16, SRC = 17 }

function LBIS.AddItems(t)
    local items = LBIS.items
    for id, v in pairs(t) do items[id] = v end
end

local locale = GetLocale()
LBIS.clientEs = (locale == "esES" or locale == "esMX")
LBIS.isEs = LBIS.clientEs

-- Idioma: "auto" sigue al cliente, "es" y "en" lo fuerzan. Hace falta forzarlo
-- porque mucha gente juega con el cliente en inglés y prefiere leer en español,
-- o al revés.
function LBIS:ApplyLang()
    local pick = (self.db and self.db.lang) or "auto"
    if pick == "es" then
        self.isEs = true
    elseif pick == "en" then
        self.isEs = false
    else
        self.isEs = self.clientEs
    end
    return self.isEs
end

-- Devuelve el texto en español o en inglés, según el idioma elegido.
function LBIS.L(en, es)
    if LBIS.isEs and es and es ~= "" then return es end
    return en
end

LBIS.defaults = {
    levelOverride = nil,     -- nivel simulado (nil = tu nivel real)
    classOverride = nil,     -- clase simulada
    raceOverride = nil,      -- raza simulada
    specAuto = true,         -- detectar spec por talentos
    spec = nil,              -- clave de spec manual
    weaponMode = nil,        -- "2H" | "1H_SHIELD" | "DW" (nil = el de la spec)
    lookahead = 3,           -- cuántos niveles mirar hacia adelante (0-10)
    minChance = 3,           -- % mínimo de drop para un item de jefe de mazmorra
    minChanceWorld = 0.2,    -- % mínimo para drops del mundo, cofres y mobs sueltos
    useQuests = true,
    useDungeons = true,
    useWorld = true,
    useVendor = true,
    useChests = true,        -- cofres del mundo
    useProf = true,          -- items que se craftean con una profesión
    useMobs = true,          -- mobs sin ubicación registrada en la base
    onlyMyProf = false,      -- solo recetas de profesiones que el personaje tiene
    dungeonSlack = 0,        -- niveles de margen para entrar a una mazmorra
    topN = 4,                -- items por sección
    onlyUpgrades = false,    -- ocultar lo que no mejora lo equipado
    collapsed = {},          -- secciones plegadas por tipo de fuente
    weights = {},            -- ajustes de peso por spec: weights[specKey][statId] = valor
    questHint = true,        -- avisar la mejor recompensa al completar una misión
    tooltip = true,          -- agregar línea al tooltip de items
    minimap = true,          -- botón en el minimapa
    minimapAngle = 225,
    scale = 1,
    width = 980,             -- tamaño de la ventana (se puede arrastrar la esquina)
    height = 660,
    autoCompare = true,      -- mostrar el tooltip de comparación sin tener que apretar Shift
    showDetail = true,       -- panel de detalle al pie
    wish = {},               -- lista de deseos por personaje: wish[nombre-reino][slot]
    wishShown = true,        -- panel flotante de la lista
    wishPoint = nil,         -- posición guardada del panel
    wishCompact = false,     -- una sola línea por item
    wishMin = false,         -- minimizada: solo el cartel
    armorFilter = "pref",    -- "all" | "pref" (la mejor que podés usar) | "plate"
    bagTags = true,          -- marcar mejoras en bolsas, misiones y vendedores
    hideDoneQuests = true,   -- ocultar items de misiones que ya hiciste (ya no se pueden conseguir)
    minQuality = 2,          -- 2 verde, 3 azul, 4 épico
    zoneFilter = nil,        -- nil todas | "CURRENT" mi zona | nombre de mapa
    showPins = true,         -- pines en el mapa del mundo
    useZoneFilter = true,    -- el filtro de zona aplica a la lista principal
    seenHelp = false,        -- el panel de ayuda se abre solo la primera vez
    lang = "auto",           -- "auto" sigue al cliente, "es" o "en" lo fuerzan
}

local function copyDefaults(dst, src)
    for k, v in pairs(src) do
        if dst[k] == nil then
            if type(v) == "table" then
                dst[k] = {}
                copyDefaults(dst[k], v)
            else
                dst[k] = v
            end
        end
    end
end

function LBIS.Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cff33ccffLevelingBiS|r: " .. tostring(msg))
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:SetScript("OnEvent", function(self, event, name)
    if name ~= "LevelingBiS" then return end
    LevelingBiSDB = LevelingBiSDB or {}
    copyDefaults(LevelingBiSDB, LBIS.defaults)
    LBIS.db = LevelingBiSDB
    LBIS:ApplyLang()          -- antes de que nada arme textos
    self:UnregisterEvent("ADDON_LOADED")
    if LBIS.OnLoaded then LBIS.OnLoaded() end
end)
