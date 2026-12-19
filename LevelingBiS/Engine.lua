-- LevelingBiS: motor de recomendaciones (sin interfaz)
local LBIS = LevelingBiS
local F = LBIS.F
local band = bit.band

---------------------------------------------------------------------------
-- Slots
---------------------------------------------------------------------------
LBIS.SLOT_ORDER = { "HEAD", "NECK", "SHOULDER", "BACK", "CHEST", "WRIST", "HANDS", "WAIST", "LEGS", "FEET",
                    "FINGER", "TRINKET", "MAIN", "OFF", "TWO", "RANGED" }

LBIS.SLOT_NAMES = {
    HEAD = { "Head", "Cabeza" }, NECK = { "Neck", "Cuello" }, SHOULDER = { "Shoulders", "Hombros" },
    BACK = { "Back", "Capa" }, CHEST = { "Chest", "Pecho" }, WRIST = { "Wrist", "Muñeca" },
    HANDS = { "Hands", "Manos" }, WAIST = { "Waist", "Cintura" }, LEGS = { "Legs", "Piernas" },
    FEET = { "Feet", "Pies" }, FINGER = { "Rings", "Anillos" }, TRINKET = { "Trinkets", "Abalorios" },
    MAIN = { "Main", "Mano der." }, OFF = { "Off hand", "Mano izq." },
    TWO = { "2-hand", "2 manos" }, RANGED = { "Ranged", "Distancia" },
}

-- InventoryType -> slots de la lista
local INV_SLOTS = {
    [1] = { "HEAD" }, [2] = { "NECK" }, [3] = { "SHOULDER" }, [5] = { "CHEST" }, [20] = { "CHEST" },
    [6] = { "WAIST" }, [7] = { "LEGS" }, [8] = { "FEET" }, [9] = { "WRIST" }, [10] = { "HANDS" },
    [11] = { "FINGER" }, [12] = { "TRINKET" }, [16] = { "BACK" },
    [13] = { "MAIN", "OFF" }, [21] = { "MAIN" }, [22] = { "OFF" }, [14] = { "OFF" }, [23] = { "OFF" },
    [17] = { "TWO" }, [15] = { "RANGED" }, [25] = { "RANGED" }, [26] = { "RANGED" }, [28] = { "RANGED" },
}

-- slots de inventario del personaje donde va cada slot de la lista
local SLOT_INV = {
    HEAD = { 1 }, NECK = { 2 }, SHOULDER = { 3 }, BACK = { 15 }, CHEST = { 5 }, WRIST = { 9 }, HANDS = { 10 },
    WAIST = { 6 }, LEGS = { 7 }, FEET = { 8 }, FINGER = { 11, 12 }, TRINKET = { 13, 14 },
    MAIN = { 16 }, OFF = { 17 }, TWO = { 16, 17 }, RANGED = { 18 },
}

-- INVTYPE_* del juego -> slot de la lista (para tooltips y recompensas de misión)
local EQUIPLOC_SLOT = {
    INVTYPE_HEAD = "HEAD", INVTYPE_NECK = "NECK", INVTYPE_SHOULDER = "SHOULDER", INVTYPE_CLOAK = "BACK",
    INVTYPE_CHEST = "CHEST", INVTYPE_ROBE = "CHEST", INVTYPE_WRIST = "WRIST", INVTYPE_HAND = "HANDS",
    INVTYPE_WAIST = "WAIST", INVTYPE_LEGS = "LEGS", INVTYPE_FEET = "FEET", INVTYPE_FINGER = "FINGER",
    INVTYPE_TRINKET = "TRINKET", INVTYPE_WEAPON = "MAIN", INVTYPE_WEAPONMAINHAND = "MAIN",
    INVTYPE_WEAPONOFFHAND = "OFF", INVTYPE_SHIELD = "OFF", INVTYPE_HOLDABLE = "OFF",
    INVTYPE_2HWEAPON = "TWO", INVTYPE_RANGED = "RANGED", INVTYPE_RANGEDRIGHT = "RANGED",
    INVTYPE_THROWN = "RANGED", INVTYPE_RELIC = "RANGED",
}

-- multiplicador del DPS del arma según slot
local DPS_MULT = { MAIN = 1, OFF = 0.8, TWO = 1, RANGED = 0.35 }

-- Reliquia: librito (paladín), ídolo (druida), tótem (chamán), sigilo
-- (caballero de la muerte). Van en el slot de distancia y su efecto es un
-- hechizo, no stats, así que el addon no las puede puntuar.
local function isRelic(it)
    return it[F.CLASS] == 4 and it[F.INV] == 28 and it[F.SUB] >= 7 and it[F.SUB] <= 10
end
LBIS.IsRelic = isRelic

-- stat key de GetItemStats -> id normalizado
local STATKEY = {
    ITEM_MOD_AGILITY_SHORT = 3, ITEM_MOD_STRENGTH_SHORT = 4, ITEM_MOD_INTELLECT_SHORT = 5,
    ITEM_MOD_SPIRIT_SHORT = 6, ITEM_MOD_STAMINA_SHORT = 7,
    ITEM_MOD_DEFENSE_SKILL_RATING_SHORT = 12, ITEM_MOD_DODGE_RATING_SHORT = 13,
    ITEM_MOD_PARRY_RATING_SHORT = 14, ITEM_MOD_BLOCK_RATING_SHORT = 15,
    ITEM_MOD_HIT_RATING_SHORT = 31, ITEM_MOD_HIT_MELEE_RATING_SHORT = 31,
    ITEM_MOD_HIT_RANGED_RATING_SHORT = 31, ITEM_MOD_HIT_SPELL_RATING_SHORT = 31,
    ITEM_MOD_CRIT_RATING_SHORT = 32, ITEM_MOD_CRIT_MELEE_RATING_SHORT = 32,
    ITEM_MOD_CRIT_RANGED_RATING_SHORT = 32, ITEM_MOD_CRIT_SPELL_RATING_SHORT = 32,
    ITEM_MOD_RESILIENCE_RATING_SHORT = 35,
    ITEM_MOD_HASTE_RATING_SHORT = 36, ITEM_MOD_HASTE_MELEE_RATING_SHORT = 36,
    ITEM_MOD_HASTE_RANGED_RATING_SHORT = 36, ITEM_MOD_HASTE_SPELL_RATING_SHORT = 36,
    ITEM_MOD_EXPERTISE_RATING_SHORT = 37,
    ITEM_MOD_ATTACK_POWER_SHORT = 38, ITEM_MOD_MELEE_ATTACK_POWER_SHORT = 38,
    ITEM_MOD_MANA_REGENERATION_SHORT = 43, ITEM_MOD_ARMOR_PENETRATION_RATING_SHORT = 44,
    ITEM_MOD_SPELL_POWER_SHORT = 45, ITEM_MOD_SPELL_DAMAGE_DONE_SHORT = 45,
    ITEM_MOD_SPELL_HEALING_DONE_SHORT = 45, ITEM_MOD_BLOCK_VALUE_SHORT = 48,
    RESISTANCE0_NAME = 100, ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 101,
}

LBIS.RACE_BIT = { Human = 1, Orc = 2, Dwarf = 4, NightElf = 8, Scourge = 16, Tauren = 32, Gnome = 64,
                  Troll = 128, BloodElf = 512, Draenei = 1024 }
LBIS.RACE_NAMES = {
    Human = { "Human", "Humano" }, Dwarf = { "Dwarf", "Enano" }, NightElf = { "Night Elf", "Elfo de la noche" },
    Gnome = { "Gnome", "Gnomo" }, Draenei = { "Draenei", "Draenei" }, Orc = { "Orc", "Orco" },
    Scourge = { "Undead", "No-muerto" }, Tauren = { "Tauren", "Tauren" }, Troll = { "Troll", "Trol" },
    BloodElf = { "Blood Elf", "Elfo de sangre" },
}
LBIS.RACES_BY_SIDE = {
    A = { "Human", "Dwarf", "NightElf", "Gnome", "Draenei" },
    H = { "Orc", "Scourge", "Tauren", "Troll", "BloodElf" },
}
LBIS.CLASS_NAMES = {
    WARRIOR = { "Warrior", "Guerrero" },
    PALADIN = { "Paladin", "Paladín" },
    HUNTER = { "Hunter", "Cazador" },
    ROGUE = { "Rogue", "Pícaro" },
    PRIEST = { "Priest", "Sacerdote" },
    DEATHKNIGHT = { "Death Knight", "Caballero de la Muerte" },
    SHAMAN = { "Shaman", "Chamán" },
    MAGE = { "Mage", "Mago" },
    WARLOCK = { "Warlock", "Brujo" },
    DRUID = { "Druid", "Druida" },
}
-- en el orden en que los muestra el juego
LBIS.CLASS_ORDER = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST",
                     "DEATHKNIGHT", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }

-- Razas que pueden ser de cada clase en 3.3.5a. Varias combinaciones que hoy
-- existen llegaron recién en Cataclismo y acá no van: humano cazador, gnomo
-- sacerdote, orco sacerdote, tauren pícaro, enano chamán, trol brujo.
LBIS.CLASS_RACES = {
    WARRIOR = { Human = true, Dwarf = true, NightElf = true, Gnome = true, Draenei = true,
                Orc = true, Scourge = true, Tauren = true, Troll = true },
    PALADIN = { Human = true, Dwarf = true, Draenei = true, BloodElf = true },
    HUNTER  = { Dwarf = true, NightElf = true, Draenei = true,
                Orc = true, Tauren = true, Troll = true, BloodElf = true },
    ROGUE   = { Human = true, Dwarf = true, NightElf = true, Gnome = true,
                Orc = true, Scourge = true, Troll = true, BloodElf = true },
    PRIEST  = { Human = true, Dwarf = true, NightElf = true, Draenei = true,
                Scourge = true, Troll = true, BloodElf = true },
    DEATHKNIGHT = { Human = true, Dwarf = true, NightElf = true, Gnome = true, Draenei = true,
                    Orc = true, Scourge = true, Tauren = true, Troll = true, BloodElf = true },
    SHAMAN  = { Draenei = true, Orc = true, Tauren = true, Troll = true },
    MAGE    = { Human = true, Gnome = true, Draenei = true,
                Scourge = true, Troll = true, BloodElf = true },
    WARLOCK = { Human = true, Gnome = true, Orc = true, Scourge = true, BloodElf = true },
    DRUID   = { NightElf = true, Tauren = true },
}
local ALLIANCE_MASK = 1101

-- tipos de fuente
LBIS.SRC_ORDER = { "Q", "D", "W", "C", "P", "M", "V" }
LBIS.SRC_NAMES = {
    Q = { "Quest", "Misión" }, D = { "Dungeon boss", "Jefe de mazmorra" },
    W = { "World / BoE", "Mundo / BoE" }, V = { "Vendor", "Vendedor" },
    C = { "Chest", "Cofre" }, P = { "Profession", "Profesión" },
    M = { "Mob (no location)", "Mob (sin ubicación)" },
}
LBIS.SRC_COLOR = { Q = "ffffd100", D = "ff69ccf0", W = "ff9d9d9d", V = "ff40c057",
                   C = "ffd9a441", P = "ffb07cd9", M = "ff8f8f8f" }

---------------------------------------------------------------------------
-- Contexto del jugador
---------------------------------------------------------------------------
function LBIS:GetSpecList(class)
    return self.specs[class or select(2, UnitClass("player"))] or {}
end

function LBIS:FindSpec(class, key)
    for _, s in ipairs(self.specs[class] or {}) do
        if s.key == key then return s end
    end
end

-- spec detectada por talentos (la rama con más puntos), o nil si no hay puntos
function LBIS:DetectSpec(class)
    local best, bestPts = nil, 0
    if GetNumTalentTabs then
        for i = 1, (GetNumTalentTabs() or 0) do
            local _, _, pts = GetTalentTabInfo(i)
            if pts and pts > bestPts then best, bestPts = i, pts end
        end
    end
    if not best then return nil end
    for _, s in ipairs(self.specs[class] or {}) do
        if s.tab == best then return s end
    end
end

function LBIS:SideOfRace(raceFile)
    return (band(ALLIANCE_MASK, self.RACE_BIT[raceFile] or 0) ~= 0) and "A" or "H"
end

function LBIS:GetContext()
    local _, realClass = UnitClass("player")
    local _, realRace = UnitRace("player")
    local db = self.db or self.defaults
    local realLevel = UnitLevel("player") or 1

    local class = db.classOverride or realClass
    if not self.specs[class] then class = realClass end
    local race = db.raceOverride or realRace
    if not (self.CLASS_RACES[class] and self.CLASS_RACES[class][race]) then
        race = (self.CLASS_RACES[class] and self.CLASS_RACES[class][realRace]) and realRace or nil
        if not race then
            for _, r in ipairs(self.RACES_BY_SIDE[self:SideOfRace(realRace)]) do
                if self.CLASS_RACES[class] and self.CLASS_RACES[class][r] then race = r; break end
            end
        end
        race = race or realRace
    end

    local level = db.levelOverride or realLevel
    local raceBit = self.RACE_BIT[race] or 0
    local ctx = {
        class = class, realClass = realClass, race = race, realRace = realRace,
        classBit = self.CLASS_BIT[class] or 0, realLevel = realLevel, level = level,
        raceBit = raceBit, side = self:SideOfRace(race),
        supported = self.specs[class] ~= nil,
        simulated = (class ~= realClass) or (race ~= realRace) or (level ~= realLevel),
    }
    if not ctx.supported then return ctx end

    local spec
    if db.specAuto and class == realClass then spec = self:DetectSpec(class) end
    if not spec then spec = self:FindSpec(class, db.spec) end
    if not spec then spec = self.specs[class][1] end
    ctx.spec = spec

    local mode = db.weaponMode or spec.mode
    local ok = false
    for _, m in ipairs(self.modes[class]) do if m == mode then ok = true end end
    if not ok then mode = spec.mode end
    -- Dos armas no lo tiene cualquiera, y no desde el nivel 1.
    if mode == "DW" and level < (self.DW_LEVEL[class] or 99) then
        mode = (self.modes[class][1] ~= "DW") and self.modes[class][1] or "2H"
    end
    ctx.mode = mode

    local w = {}
    for k, v in pairs(spec.w) do w[k] = v end
    local over = db.weights and db.weights[spec.key]
    if over then for k, v in pairs(over) do w[k] = v end end
    ctx.w = w
    ctx.dpsMult = spec.dpsMult
    return ctx
end

---------------------------------------------------------------------------
-- Puntaje
---------------------------------------------------------------------------
local function scoreFlat(stats, armor, dps, w, dpsMult)
    local s = 0
    for i = 1, #stats, 2 do
        local wt = w[stats[i]]
        if wt then s = s + wt * stats[i + 1] end
    end
    if armor and armor > 0 then s = s + (w[100] or 0) * armor end
    if dps and dps > 0 then s = s + (w[101] or 0) * dps * (dpsMult or 1) end
    return s
end

-- dpsMult: cuánto pesa el DPS del arma en cada slot. Por defecto el arma
-- principal manda y la de distancia casi no, que es lo correcto para un
-- guerrero. Para un cazador es al revés, y cada spec puede dar el suyo.
function LBIS:DpsMult(slot, over)
    if over and over[slot] then return over[slot] end
    return DPS_MULT[slot] or 1
end

function LBIS:ScoreDBItem(it, w, slot, dpsMult)
    return scoreFlat(it[F.STATS], it[F.ARMOR], it[F.DPS], w, self:DpsMult(slot, dpsMult))
end

local scanTip
local function getScanTip()
    if not scanTip then
        scanTip = CreateFrame("GameTooltip", "LevelingBiSScanTip", nil, "GameTooltipTemplate")
        scanTip:SetOwner(UIParent, "ANCHOR_NONE")
    end
    return scanTip
end

local function tipText(link)
    local t = getScanTip()
    t:ClearLines()
    t:SetOwner(UIParent, "ANCHOR_NONE")
    t:SetHyperlink(link)
    local out = {}
    for i = 1, t:NumLines() do
        local fs = _G["LevelingBiSScanTipTextLeft" .. i]
        local fr = _G["LevelingBiSScanTipTextRight" .. i]
        if fs and fs:GetText() then out[#out + 1] = fs:GetText() end
        if fr and fr:GetText() then out[#out + 1] = fr:GetText() end
    end
    return out
end

local function patternFromTemplate(tpl)
    if not tpl then return nil end
    tpl = tpl:gsub("([%(%)%.%%%+%-%*%?%[%^%$])", "%%%1")
    return (tpl:gsub("%%%%s", "([%%d%%.,]+)"):gsub("%%%%d", "([%%d%%.,]+)"))
end

function LBIS:ScoreLink(link, w, slot, dpsMult)
    if not link then return 0 end
    local stats = GetItemStats and GetItemStats(link) or nil
    local s, armor, dps = 0, 0, 0
    if stats then
        for key, val in pairs(stats) do
            local id = STATKEY[key]
            if id == 100 then armor = val
            elseif id == 101 then dps = val
            elseif id and w[id] then s = s + w[id] * val end
        end
    end
    if dps == 0 and slot and DPS_MULT[slot] and (w[101] or 0) > 0 then
        local pat = patternFromTemplate(DPS_TEMPLATE)
        if pat then
            for _, line in ipairs(tipText(link)) do
                local n = line:match(pat)
                if n then dps = tonumber((n:gsub(",", "."))) or 0; break end
            end
        end
    end
    if armor == 0 and (w[100] or 0) > 0 then
        local pat = patternFromTemplate(ARMOR_TEMPLATE)
        if pat then
            for _, line in ipairs(tipText(link)) do
                local n = line:match(pat)
                if n then armor = tonumber((n:gsub(",", ""))) or 0; break end
            end
        end
    end
    s = s + (w[100] or 0) * armor + (w[101] or 0) * dps * self:DpsMult(slot, dpsMult)
    return s
end

function LBIS:EquippedScore(slot, ctx)
    local ids = SLOT_INV[slot]
    local function sc(invSlot)
        local link = GetInventoryItemLink("player", invSlot)
        if not link then return 0 end
        local kind = (invSlot == 16 and (slot == "TWO" and "TWO" or "MAIN"))
            or (invSlot == 17 and "OFF") or (invSlot == 18 and "RANGED") or nil
        return self:ScoreLink(link, ctx.w, kind, ctx.dpsMult)
    end
    if slot == "FINGER" or slot == "TRINKET" then
        return math.min(sc(ids[1]), sc(ids[2]))
    elseif slot == "TWO" then
        return sc(16) + sc(17)
    end
    return sc(ids[1])
end

---------------------------------------------------------------------------
-- Fuentes
---------------------------------------------------------------------------
-- QuestSortID negativo = categoría de misión de clase
local CLASS_SORT = { [-81] = 1, [-141] = 2, [-261] = 4, [-162] = 8, [-262] = 16, [-82] = 64, [-161] = 128,
                     [-61] = 256, [-263] = 1024 }

function LBIS:QuestAvailable(q, ctx)
    local races, qcls = q[6], q[8]
    local sortBit = CLASS_SORT[q[5]]
    if sortBit and sortBit ~= ctx.classBit then return false end
    if races and races ~= 0 and band(races, ctx.raceBit) == 0 then return false end
    if qcls and qcls ~= 0 and band(qcls, ctx.classBit) == 0 then return false end
    if (not races or races == 0) then
        local side = self.zoneSide[q[5]]
        if side and side ~= ctx.side then return false end
    end
    return true
end

---------------------------------------------------------------------------
-- Profesiones del jugador
---------------------------------------------------------------------------
-- La API de 3.3.5a da el nombre de la habilidad, no su id, y viene traducido.
-- Por eso LBIS.skills guarda nombre en inglés y en español de cada profesión.
local skillCache = nil

function LBIS:ClearSkillCache()
    skillCache = nil
end

function LBIS:SkillRank(skillId)
    if not skillCache then
        skillCache = {}
        local n = GetNumSkillLines and GetNumSkillLines() or 0
        for i = 1, n do
            local name, isHeader, _, rank, _, _, maxRank = GetSkillLineInfo(i)
            if name and not isHeader then
                skillCache[name] = { rank or 0, maxRank or 0 }
            end
        end
    end
    local s = self.skills and self.skills[skillId]
    if not s then return nil, nil end
    local e = skillCache[s[1]] or skillCache[s[2]]
    if not e then return nil, nil end
    return e[1], e[2]
end

-- Devuelve una tabla kind -> mejor fuente de ese tipo, con el nivel que pide.
-- kinds: "Q" misión, "D" mazmorra, "W" mundo/BoE, "V" vendedor
-- db.useZoneFilter decide si se aplica el filtro de zona (la lista de deseos no lo usa)
function LBIS:SourcesByKind(it, ctx, db, maxLevel)
    local out = nil
    local zoneWanted = db.useZoneFilter and self.activeZone or nil
    local function put(kind, cand)
        if zoneWanted and self:SourceZoneFile(cand) ~= zoneWanted then return end
        out = out or {}
        local cur = out[kind]
        if not cur or cand.need < cur.need
            or (cand.need == cur.need and (cand.chance or 0) > (cur.chance or 0)) then
            out[kind] = cand
        end
    end
    for _, s in ipairs(it[F.SRC]) do
        local t = s[1]
        if t == 1 and db.useQuests then
            local q = self.quests[s[2]]
            if q and self:QuestAvailable(q, ctx) and q[3] <= maxLevel then
                local done = (self:QuestStatus(s[2]) == "done")
                if not (done and db.hideDoneQuests) then
                    put("Q", { kind = "Q", need = q[3], id = s[2], quest = q, done = done })
                end
            end
        elseif t == 2 and db.useDungeons then
            local d = self.dungeons[s[2]]
            local chance = s[4] / 10
            if d and chance >= db.minChance and (d[3] - db.dungeonSlack) <= maxLevel then
                put("D", { kind = "D", need = math.max(1, d[3] - db.dungeonSlack), map = s[2],
                           npc = s[3], chance = chance, boss = (s[5] or 0) >= 1 })
            end
        elseif t == 3 and db.useWorld then
            local chance = s[4] / 10
            if s[5] <= maxLevel and chance >= db.minChanceWorld then
                put("W", { kind = "W", need = s[5], npc = s[2], cont = s[3], chance = chance,
                           lo = s[5], hi = s[6], boss = (s[7] or 0) == 1 })
            end
        elseif t == 4 and db.useWorld then
            if s[5] <= maxLevel then
                put("W", { kind = "W", need = s[5], mobs = s[2], cont = s[3], lo = s[5], hi = s[6] })
            end
        elseif t == 5 and db.useVendor then
            if s[4] == "" or s[4] == ctx.side then
                put("V", { kind = "V", need = 1, npc = s[2], cont = s[3], side = s[4] })
            end
        elseif t == 6 and db.useChests then
            local chance = s[4] / 10
            if chance >= db.minChanceWorld then
                put("C", { kind = "C", need = 1, obj = s[2], cont = s[3], chance = chance })
            end
        elseif t == 7 and db.useProf then
            local have, cap = self:SkillRank(s[3])
            if not (db.onlyMyProf and not have) then
                put("P", { kind = "P", need = 1, recipe = s[2], skill = s[3], rank = s[4],
                           have = have, cap = cap })
            end
        elseif t == 8 and db.useMobs then
            local chance = s[3] / 10
            if s[4] <= maxLevel and chance >= db.minChanceWorld then
                put("M", { kind = "M", need = s[4], npc = s[2], chance = chance,
                           lo = s[4], hi = s[5] })
            end
        end
    end
    return out
end

-- Formato de probabilidad: con un decimal si es chica, para que un 0,2%
-- no se muestre como 0%.
local function pct(c)
    if not c then return "" end
    if c <= 0 then return "<0.01%" end
    if c < 0.1 then return string.format("%.2f%%", c) end
    if c < 10 then return string.format("%.1f%%", c) end
    return string.format("%.0f%%", c)
end
LBIS.Pct = pct

function LBIS:SourceText(src, it)
    local L = self.L
    if src.kind == "Q" then
        local q = src.quest
        local giver = q[7] ~= 0 and self.npcs[q[7]]
        local txt = L(q[1], q[2])
        local extra = {}
        if giver then extra[#extra + 1] = L(giver[1], giver[2]) end
        local zname = self:ZoneFileName(self:SourceZoneFile(src))
        if not zname then
            local zone = self.zones[q[5]]
            zname = zone and L(zone[1], zone[2]) or nil
        end
        if zname then extra[#extra + 1] = zname end
        if #extra > 0 then txt = txt .. " (" .. table.concat(extra, ", ") .. ")" end
        return txt
    elseif src.kind == "D" then
        local d = self.dungeons[src.map]
        local n = self.npcs[src.npc]
        local npcName = n and L(n[1], n[2]) or ("NPC " .. src.npc)
        return string.format("%s - %s  %s", d and L(d[1], d[2]) or "?", npcName, pct(src.chance))
    elseif src.kind == "W" then
        local cont = self.continents[src.cont]
        local where = cont and L(cont[1], cont[2]) or ""
        if src.npc then
            local n = self.npcs[src.npc]
            local nm = n and L(n[1], n[2]) or ("NPC " .. src.npc)
            if src.boss then
                nm = nm .. L(" [world boss]", " [jefe del mundo]")
            end
            return string.format("%s  %s  (%s)", nm, pct(src.chance), where)
        end
        return string.format(L("World drop - mobs level %d-%d (%s)", "Drop del mundo - mobs nivel %d-%d (%s)"),
            src.lo, src.hi, where)
    elseif src.kind == "C" then
        local o = self.npcs[-src.obj]
        local cont = self.continents[src.cont]
        local txt = o and L(o[1], o[2]) or ("Objeto " .. src.obj)
        return string.format("%s  %s  (%s)", txt, pct(src.chance),
            cont and L(cont[1], cont[2]) or "")
    elseif src.kind == "P" then
        local sk = self.skills[src.skill]
        local rec = self.recipes and self.recipes[src.recipe]
        local txt = string.format("%s %d", sk and L(sk[1], sk[2]) or "?", src.rank)
        if src.have then
            local col = (src.have >= src.rank) and "|cff40c057" or "|cffff8040"
            txt = txt .. string.format("  %s(%d)|r", col, src.have)
        end
        if rec then txt = txt .. " - " .. L(rec[1], rec[2]) end
        return txt
    elseif src.kind == "M" then
        local n = self.npcs[src.npc]
        return string.format("%s  %s  %s", n and L(n[1], n[2]) or ("NPC " .. src.npc),
            pct(src.chance),
            L("(location not in the database)", "(ubicación no registrada)"))
    else
        local n = self.npcs[src.npc]
        local cont = self.continents[src.cont]
        local txt = n and L(n[1], n[2]) or ("NPC " .. src.npc)
        if cont then txt = txt .. " (" .. L(cont[1], cont[2]) .. ")" end
        if it and it[F.REP] and it[F.REP] > 0 then
            local fac = self.factions[it[F.REP]]
            txt = txt .. " |cffff8040[" .. (fac and L(fac[1], fac[2]) or L("reputation", "reputación")) .. "]|r"
        end
        return txt
    end
end

---------------------------------------------------------------------------
-- Candidatos por slot
---------------------------------------------------------------------------
function LBIS:BuildIndex()
    if self.slotIndex then return end
    local idx = {}
    for _, slot in ipairs(self.SLOT_ORDER) do idx[slot] = {} end
    for id, it in pairs(self.items) do
        local slots = INV_SLOTS[it[F.INV]]
        if slots then
            for _, s in ipairs(slots) do
                local t = idx[s]
                t[#t + 1] = id
            end
        end
    end
    self.slotIndex = idx
end

local function modeAllows(slot, inv, mode)
    if slot == "TWO" then return mode == "2H" end
    if slot == "MAIN" then return mode ~= "2H" end
    if slot == "OFF" then
        if mode == "2H" then return false end
        -- inv 14 = escudo, 23 = objeto de mano izquierda, 13/22 = arma de una mano
        if mode == "1H_SHIELD" then return inv == 14 or inv == 23 end
        if mode == "1H_OFF" then return inv == 23 end
        return inv == 13 or inv == 22
    end
    return true
end

function LBIS:VisibleSlots(ctx)
    local out = {}
    for _, s in ipairs(self.SLOT_ORDER) do
        if s == "TWO" then
            if ctx.mode == "2H" then out[#out + 1] = s end
        elseif s == "MAIN" or s == "OFF" then
            if ctx.mode ~= "2H" then out[#out + 1] = s end
        else
            out[#out + 1] = s
        end
    end
    return out
end

-- Devuelve: sections (kind -> lista ordenada), counts (kind -> total usable), equipped score, mejor global
function LBIS:RankBySource(slot, ctx)
    self:BuildIndex()
    local db = self.db or self.defaults
    self.activeZone = self:ActiveZone()
    local lvl = ctx.level
    local maxLevel = math.min(80, lvl + (db.lookahead or 0))
    local sections, counts = {}, {}
    for _, k in ipairs(self.SRC_ORDER) do sections[k] = {}; counts[k] = 0 end

    for _, id in ipairs(self.slotIndex[slot] or {}) do
        local it = self.items[id]
        local inv = it[F.INV]
        if band(it[F.USABLE], ctx.classBit) ~= 0 and modeAllows(slot, inv, ctx.mode) then
            local ok = true
            -- la armadura pesada de cada clase se desbloquea a cierto nivel
            local ap = self:ArmorPref(ctx.class)
            if it[F.CLASS] == 4 and it[F.SUB] == ap[2] and ap[2] ~= ap[1]
               and maxLevel < ap[3] then ok = false end
            local ac, ar = it[F.ACLASS], it[F.ARACE]
            if ac and ac > 0 and band(ac, ctx.classBit) == 0 then ok = false end
            if ar and ar > 0 and band(ar, ctx.raceBit) == 0 then ok = false end
            if ok and not self:ArmorAllowed(it, lvl, maxLevel, ctx.class) then ok = false end
            if ok and it[F.QUALITY] < (db.minQuality or 2) then ok = false end
            if ok and it[F.LEVEL] <= maxLevel then
                local byKind = self:SourcesByKind(it, ctx, db, maxLevel)
                if byKind then
                    local score = self:ScoreDBItem(it, ctx.w, slot, ctx.dpsMult)
                    -- Las reliquias (librito, ídolo, tótem, sigilo) no llevan stats
                    -- normales: su efecto es un hechizo, así que puntúan 0. Si se
                    -- exigiera puntaje mayor que cero no se vería ninguna.
                    if score > 0 or isRelic(it) then
                        for kind, src in pairs(byKind) do
                            local avail = math.max(it[F.LEVEL], src.need)
                            if avail <= maxLevel then
                                local t = sections[kind]
                                t[#t + 1] = { id = id, score = score, avail = avail, src = src, kind = kind,
                                              soon = avail > lvl, rnd = it[F.RANDOM] == 1, q = it[F.QUALITY],
                                              boe = it[F.BOE] == 1, rep = it[F.REP], done = src.done }
                            end
                        end
                    end
                end
            end
        end
    end

    local cur = self:EquippedScore(slot, ctx)
    local best = 0
    for _, k in ipairs(self.SRC_ORDER) do
        local t = sections[k]
        table.sort(t, function(a, b)
            if a.score ~= b.score then return a.score > b.score end
            -- empatadas en 0 (reliquias): primero la mejor calidad y el nivel
            -- más alto, que es lo más parecido a "la más nueva"
            if a.q ~= b.q then return a.q > b.q end
            if a.avail ~= b.avail then return a.avail > b.avail end
            return a.id < b.id
        end)
        counts[k] = #t
        if t[1] and t[1].score > best then best = t[1].score end
    end
    return sections, counts, cur, best
end

function LBIS:GainPct(score, cur)
    if cur <= 0 then return nil end
    return (score - cur) / cur * 100
end

-- Resumen rápido de un slot, sin ordenar listas (para la columna izquierda)
function LBIS:SlotSummary(slot, ctx)
    self:BuildIndex()
    local db = self.db or self.defaults
    self.activeZone = self:ActiveZone()
    local lvl = ctx.level
    local maxLevel = math.min(80, lvl + (db.lookahead or 0))
    local best, bestSoon
    for _, id in ipairs(self.slotIndex[slot] or {}) do
        local it = self.items[id]
        if band(it[F.USABLE], ctx.classBit) ~= 0 and modeAllows(slot, it[F.INV], ctx.mode) then
            local ok = true
            -- la armadura pesada de cada clase se desbloquea a cierto nivel
            local ap = self:ArmorPref(ctx.class)
            if it[F.CLASS] == 4 and it[F.SUB] == ap[2] and ap[2] ~= ap[1]
               and maxLevel < ap[3] then ok = false end
            local ac, ar = it[F.ACLASS], it[F.ARACE]
            if ac and ac > 0 and band(ac, ctx.classBit) == 0 then ok = false end
            if ar and ar > 0 and band(ar, ctx.raceBit) == 0 then ok = false end
            if ok and not self:ArmorAllowed(it, lvl, maxLevel, ctx.class) then ok = false end
            if ok and it[F.QUALITY] < (db.minQuality or 2) then ok = false end
            if ok and it[F.LEVEL] <= maxLevel then
                local score = self:ScoreDBItem(it, ctx.w, slot, ctx.dpsMult)
                if score <= 0 then
                    -- una reliquia puntúa 0 y aun así es lo único que entra en
                    -- ese slot: se ordenan por calidad y nivel
                    score = isRelic(it) and (it[F.QUALITY] * 100 + it[F.LEVEL]) or nil
                end
                local needBetter = score and ((not best) or score > best.score)
                local needBetterSoon = score and ((not bestSoon) or score > bestSoon.score)
                if needBetter or needBetterSoon then
                    local byKind = self:SourcesByKind(it, ctx, db, maxLevel)
                    if byKind then
                        for kind, src in pairs(byKind) do
                            local avail = math.max(it[F.LEVEL], src.need)
                            if avail <= maxLevel then
                                local e = { id = id, score = score, avail = avail, src = src, kind = kind,
                                            soon = avail > lvl, q = it[F.QUALITY],
                                            relic = isRelic(it) }
                                if e.soon then
                                    if needBetterSoon then bestSoon = e end
                                elseif needBetter then
                                    best = e
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    return best, bestSoon, self:EquippedScore(slot, ctx)
end

---------------------------------------------------------------------------
-- Comparación de un item cualquiera contra lo equipado
---------------------------------------------------------------------------
function LBIS:CompareLink(link)
    local ctx = self:GetContext()
    if not ctx.supported then return nil end
    local _, _, quality, _, minLevel, _, _, _, equipLoc = GetItemInfo(link)
    if not equipLoc then return nil end
    local slot = EQUIPLOC_SLOT[equipLoc]
    if not slot then return nil end
    if slot == "MAIN" and equipLoc == "INVTYPE_WEAPON" and ctx.mode == "DW" then
        local m = self:EquippedScore("MAIN", ctx)
        local o = self:EquippedScore("OFF", ctx)
        slot = (m <= o) and "MAIN" or "OFF"
    end
    local s = self:ScoreLink(link, ctx.w, slot, ctx.dpsMult)
    local cur = self:EquippedScore(slot, ctx)
    return { slot = slot, score = s, cur = cur, gain = self:GainPct(s, cur), minLevel = minLevel,
             tooHigh = (minLevel or 0) > ctx.realLevel, ctx = ctx }
end

LBIS.EQUIPLOC_SLOT = EQUIPLOC_SLOT
LBIS.SLOT_INV = SLOT_INV
LBIS.INV_SLOTS = INV_SLOTS

---------------------------------------------------------------------------
-- Abrir el mapa del mundo en una zona
-- En 3.3.5a no hay forma de convertir coordenadas del mundo a posición en el
-- mapa sin WorldMapArea.dbc, pero sí podemos abrir el mapa en la zona correcta
-- buscando su nombre entre los que el propio cliente conoce.
---------------------------------------------------------------------------
local zoneIndex

local function buildZoneIndex()
    if zoneIndex then return zoneIndex end
    zoneIndex = {}
    if not GetMapContinents then return zoneIndex end
    local conts = { GetMapContinents() }
    for c = 1, #conts do
        local zones = { GetMapZones(c) }
        for z = 1, #zones do
            local n = zones[z]
            if n and n ~= "" then zoneIndex[n:lower()] = { c, z } end
        end
    end
    return zoneIndex
end

-- Devuelve true si pudo abrir el mapa en esa zona
function LBIS:OpenZoneMap(zoneId)
    if not zoneId or zoneId <= 0 then return false end
    local z = self.zones[zoneId]
    if not z then return false end
    local idx = buildZoneIndex()
    local hit = idx[(z[2] or ""):lower()] or idx[(z[1] or ""):lower()]
    if not hit then return false end
    if WorldMapFrame and not WorldMapFrame:IsShown() then ShowUIPanel(WorldMapFrame) end
    SetMapZoom(hit[1], hit[2])
    return true
end

function LBIS:CanOpenZone(zoneId)
    if not zoneId or zoneId <= 0 or not self.zones[zoneId] then return false end
    local idx = buildZoneIndex()
    local z = self.zones[zoneId]
    return (idx[(z[2] or ""):lower()] or idx[(z[1] or ""):lower()]) ~= nil
end

-- Abre el mapa en un continente entero (para drops del mundo).
-- El código interno 0..3 coincide con el orden de GetMapContinents en 3.3.5a.
function LBIS:OpenContinentMap(cont)
    if not cont or cont < 0 or cont > 3 or not GetMapContinents then return false end
    local conts = { GetMapContinents() }
    if not conts[cont + 1] then return false end
    if WorldMapFrame and not WorldMapFrame:IsShown() then ShowUIPanel(WorldMapFrame) end
    SetMapZoom(cont + 1, 0)
    return true
end

function LBIS:CanOpenContinent(cont)
    if not cont or cont < 0 or cont > 3 or not GetMapContinents then return false end
    local conts = { GetMapContinents() }
    return conts[cont + 1] ~= nil
end

-- Zona asociada a una fuente (para el botón del mapa)
function LBIS:SourceZone(src)
    if src.kind == "Q" then return src.quest[5] end
    return nil
end

---------------------------------------------------------------------------
-- Lista de deseos: un item por slot, guardada por personaje
---------------------------------------------------------------------------
function LBIS:WishKey()
    local n = UnitName("player") or "?"
    local r = (GetRealmName and GetRealmName()) or ""
    return n .. "-" .. r
end

function LBIS:GetWish()
    local db = self.db
    db.wish = db.wish or {}
    local k = self:WishKey()
    db.wish[k] = db.wish[k] or {}
    return db.wish[k]
end

function LBIS:IsWished(slot, id)
    local w = self:GetWish()[slot]
    return w ~= nil and w.id == id
end

-- Devuelve true si quedó marcado, false si se quitó
function LBIS:ToggleWish(slot, entry)
    local wl = self:GetWish()
    local cur = wl[slot]
    if cur and cur.id == entry.id then
        wl[slot] = nil
        return false
    end
    wl[slot] = { id = entry.id, kind = entry.kind }
    return true
end

function LBIS:ClearWish(slot)
    self:GetWish()[slot] = nil
end

function LBIS:WishCount()
    local n = 0
    for _ in pairs(self:GetWish()) do n = n + 1 end
    return n
end

-- ¿Ya lo tenés puesto?
function LBIS:IsEquippedItem(slot, id)
    if not GetInventoryItemID then return false end
    for _, invId in ipairs(SLOT_INV[slot] or {}) do
        if GetInventoryItemID("player", invId) == id then return true end
    end
    return false
end

-- Resuelve un item de la lista sin aplicar los filtros de nivel ni de fuente:
-- es un objetivo, así que se muestra aunque todavía te falten niveles.
-- La lista de deseos no aplica ningún filtro: lo que pusiste ahí se ve siempre.
local WISH_DB = { useQuests = true, useDungeons = true, useWorld = true, useVendor = true,
                  useChests = true, useProf = true, useMobs = true, onlyMyProf = false,
                  minChance = 0, minChanceWorld = 0, dungeonSlack = 0, lookahead = 0,
                  hideDoneQuests = false, minQuality = 0 }

function LBIS:ResolveWish(slot, w, ctx)
    local it = self.items[w.id]
    if not it then return nil end
    local byKind = self:SourcesByKind(it, ctx, WISH_DB, 80)
    local src = byKind and byKind[w.kind]
    if byKind and not src then
        for _, k in ipairs(self.SRC_ORDER) do
            if byKind[k] then src = byKind[k]; break end
        end
    end
    local need = it[F.LEVEL]
    if src then need = math.max(need, src.need) end
    if it[F.CLASS] == 4 and it[F.SUB] == 4 then need = math.max(need, 40) end
    return {
        id = w.id, kind = src and src.kind or w.kind, src = src, avail = need,
        soon = need > ctx.level, q = it[F.QUALITY], boe = it[F.BOE] == 1, rep = it[F.REP],
        score = self:ScoreDBItem(it, ctx.w, slot, ctx.dpsMult),
        equipped = self:IsEquippedItem(slot, w.id),
    }
end

-- Lista completa, en el orden de los slots
function LBIS:WishList(ctx)
    local wl = self:GetWish()
    local out = {}
    for _, slot in ipairs(self.SLOT_ORDER) do
        local w = wl[slot]
        if w then
            local e = self:ResolveWish(slot, w, ctx)
            if e then e.slot = slot; out[#out + 1] = e end
        end
    end
    return out
end

---------------------------------------------------------------------------
-- Filtro por tipo de armadura
-- Solo se aplica a las piezas que tienen tipo (cabeza, pecho, piernas...).
-- Capas, escudos, joyas y armas quedan siempre fuera del filtro, porque la
-- capa es "tela" en los datos del juego y filtrarla las haría desaparecer.
---------------------------------------------------------------------------
local BODY_INV = { [1] = true, [3] = true, [5] = true, [6] = true, [7] = true,
                   [8] = true, [9] = true, [10] = true, [20] = true }
local ARMOR_SUB = { [1] = true, [2] = true, [3] = true, [4] = true }

LBIS.ARMOR_MODES = { "all", "pref", "plate" }
LBIS.ARMOR_NAMES = {
    all   = { "All armor", "Toda la armadura" },
    pref  = { "Best I can wear", "La mejor que puedo usar" },
    plate = { "Plate only", "Solo placas" },
}
LBIS.ARMOR_SUB_NAMES = {
    [1] = { "Cloth", "Tela" }, [2] = { "Leather", "Cuero" },
    [3] = { "Mail", "Malla" }, [4] = { "Plate", "Placas" },
}

-- El tipo que conviene a guerrero/paladín según el nivel: placas desde 40, malla antes.
function LBIS:ArmorPref(class)
    return self.ARMOR_PREF[class] or { 1, 1, 1 }
end

function LBIS:PreferredArmor(level, class)
    local p = self:ArmorPref(class)
    return (level >= p[3]) and p[2] or p[1]
end

-- level = tu nivel actual, maxLevel = incluyendo "mirar adelante".
-- En la transición (nivel 40 para casi todos) se permiten las dos: la que ya
-- podés usar y la que se desbloquea dentro de la ventana de "mirar adelante".
-- El filtro "plate" quiere decir "solo la mejor que me corresponde", que para
-- un pícaro es cuero y para un mago tela.
function LBIS:ArmorAllowed(it, level, maxLevel, class)
    if it[F.CLASS] ~= 4 then return true end
    if not BODY_INV[it[F.INV]] then return true end
    local sub = it[F.SUB]
    if not ARMOR_SUB[sub] then return true end
    local mode = (self.db and self.db.armorFilter) or "pref"
    if mode == "all" then return true end
    local p = self:ArmorPref(class)
    if mode == "plate" then return sub == p[2] end
    if sub == p[2] and p[2] ~= p[1] then return maxLevel >= p[3] end
    return sub == self:PreferredArmor(level, class)
end

---------------------------------------------------------------------------
-- Misiones: cadena de previas y cuáles ya hiciste
---------------------------------------------------------------------------
LBIS.completed = nil

function LBIS:RefreshCompleted()
    if GetQuestsCompleted then
        local t = {}
        local ok = pcall(GetQuestsCompleted, t)
        if ok then self.completed = t; return true end
    end
    return false
end

-- "done" ya la hiciste | "todo" falta | "unknown" el cliente no lo informa
function LBIS:QuestStatus(qid)
    if self.completed then
        return self.completed[qid] and "done" or "todo"
    end
    if IsQuestFlaggedCompleted then
        local ok, res = pcall(IsQuestFlaggedCompleted, qid)
        if ok then return res and "done" or "todo" end
    end
    return "unknown"
end

-- Cadena desde la primera misión hasta la que da el item (máximo 8 pasos)
function LBIS:QuestChain(qid)
    local chain, seen = {}, {}
    local cur = qid
    while cur and self.quests[cur] and not seen[cur] and #chain < 8 do
        seen[cur] = true
        table.insert(chain, 1, cur)
        cur = self.quests[cur][11]
        if cur == 0 then cur = nil end
    end
    return chain
end

-- ¿Falta alguna previa? Devuelve nº de pasos pendientes y si el dato es confiable
function LBIS:ChainPending(qid)
    local chain = self:QuestChain(qid)
    if #chain <= 1 then return 0, #chain, true end
    local pending, known = 0, true
    for i = 1, #chain - 1 do
        local st = self:QuestStatus(chain[i])
        if st == "unknown" then known = false
        elseif st == "todo" then pending = pending + 1 end
    end
    return pending, #chain, known
end

---------------------------------------------------------------------------
-- Aviso de tipo de armadura para un item suelto (tooltip, recompensas)
-- Devuelve: tipoPorDebajo (bool), armaduraPerdida (nº), nombreDelTipo
---------------------------------------------------------------------------
local function armorOf(link)
    if not link or not GetItemStats then return nil end
    local st = GetItemStats(link)
    if not st then return nil end
    return st["RESISTANCE0_NAME"] or 0
end

function LBIS:ArmorNote(link, slot)
    if not link or not slot then return false, 0, nil end
    local id = tonumber(link:match("item:(%d+)") or "")
    local it = id and self.items[id]
    local below, subName = false, nil
    if it then
        if it[F.CLASS] ~= 4 or not BODY_INV[it[F.INV]] then return false, 0, nil end
        local sub = it[F.SUB]
        if not ARMOR_SUB[sub] then return false, 0, nil end
        local ctx = self:GetContext()
        local pref = self:PreferredArmor(ctx.level, ctx.class)
        below = sub < pref
        local n = self.ARMOR_SUB_NAMES[sub]
        subName = n and self.L(n[1], n[2]) or nil
    end
    -- cuánta armadura perdés respecto a lo que llevás puesto
    local newA = armorOf(link) or 0
    local curA = 0
    for _, invId in ipairs(SLOT_INV[slot] or {}) do
        local el = GetInventoryItemLink("player", invId)
        if el then
            local a = armorOf(el) or 0
            if a > curA then curA = a end
        end
    end
    local lost = curA - newA
    if not it then
        -- item que no está en la base: solo avisamos si la caída es grande
        below = (lost > 0 and curA > 0 and lost / curA >= 0.25)
    end
    return below, lost, subName
end

---------------------------------------------------------------------------
-- Qué tan bien equipado estás: compara lo que llevás puesto contra lo mejor
-- que podrías tener a tu nivel, slot por slot.
---------------------------------------------------------------------------
function LBIS:GearPercent(ctx)
    ctx = ctx or self:GetContext()
    if not ctx.supported then return nil end
    local slots = self:VisibleSlots(ctx)
    local sum, count = 0, 0
    local per = {}
    for _, slot in ipairs(slots) do
        local best = self:SlotSummary(slot, ctx)
        local cur = self:EquippedScore(slot, ctx)
        -- el slot de reliquia no entra en el porcentaje: el addon no sabe
        -- puntuar el efecto de una reliquia, así que contarla mentiría
        if best and best.score > 0 and not best.relic then
            local p = cur / best.score
            if p > 1 then p = 1 end
            if p < 0 then p = 0 end
            per[slot] = p
            sum = sum + p
            count = count + 1
        elseif cur > 0 then
            per[slot] = 1
            sum = sum + 1
            count = count + 1
        end
    end
    if count == 0 then return nil end
    return (sum / count) * 100, per, count
end

---------------------------------------------------------------------------
-- Zonas: en cuál está cada fuente, y en cuál estás vos
---------------------------------------------------------------------------
function LBIS:SourceZoneFile(src)
    if not src then return nil end
    if src.kind == "Q" then
        local giver = src.quest[7]
        local p = giver ~= 0 and self.npcPins[giver]
        if p then return p[1] end
        local zf = self.zoneFile[src.quest[5]]
        return zf and zf[1] or nil
    elseif src.kind == "D" then
        local z = self.dungeonZone[src.map]
        local zf = z and self.zoneFile[z]
        return zf and zf[1] or nil
    elseif src.kind == "W" then
        if src.npc then
            local p = self.npcPins[src.npc]
            if p then return p[1] end
        end
        return nil      -- drop del mundo genérico: no tiene zona
    elseif src.kind == "V" then
        local p = self.npcPins[src.npc]
        return p and p[1] or nil
    elseif src.kind == "C" then
        local p = self.npcPins[-src.obj]      -- los objetos usan clave negativa
        return p and p[1] or nil
    end
    -- "P" (profesión) y "M" (mob sin spawn) no tienen zona conocida
    return nil
end

-- Zona donde estás, como nombre de archivo de mapa
function LBIS:CurrentZoneFile()
    local n = GetRealZoneText and GetRealZoneText()
    if not n or n == "" then return nil end
    local ln = n:lower()
    for zid, z in pairs(self.zones) do
        if (z[1] and z[1]:lower() == ln) or (z[2] and z[2]:lower() == ln) then
            local zf = self.zoneFile[zid]
            if zf then return zf[1], zid end
        end
    end
    return nil
end

-- El filtro activo ya resuelto (nil = sin filtro)
function LBIS:ActiveZone()
    local f = self.db and self.db.zoneFilter
    if not f then return nil end
    if f == "CURRENT" then return (self:CurrentZoneFile()) end
    return f
end

-- Nombre lindo de una zona a partir de su archivo de mapa
local fileNames
function LBIS:ZoneFileName(file)
    if not file then return nil end
    if not fileNames then
        fileNames = {}
        for zid, zf in pairs(self.zoneFile) do
            local z = self.zones[zid]
            if z then fileNames[zf[1]] = self.L(z[1], z[2]) end
        end
    end
    return fileNames[file] or file
end

-- Búsqueda inversa: del nombre de archivo del mapa al id de zona.
local fileIds = nil
function LBIS:ZoneIdByFile(file)
    if not file then return nil end
    if not fileIds then
        fileIds = {}
        for zid, zf in pairs(self.zoneFile) do
            if not fileIds[zf[1]] then fileIds[zf[1]] = zid end
        end
    end
    return fileIds[file]
end

-- Lista de zonas agrupadas por continente, para el menú
function LBIS:ZonesByContinent()
    local out = {}
    for zid, zf in pairs(self.zoneFile) do
        local z = self.zones[zid]
        if z then
            out[zf[2]] = out[zf[2]] or {}
            table.insert(out[zf[2]], { file = zf[1], name = self.L(z[1], z[2]) })
        end
    end
    for _, t in pairs(out) do
        table.sort(t, function(a, b) return a.name < b.name end)
    end
    return out
end
