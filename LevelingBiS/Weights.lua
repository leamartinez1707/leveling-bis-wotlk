-- LevelingBiS: pesos de stats por spec.
-- Los pesos son una aproximación PARA LEVELEAR (no para raid). Unidad: 1.0 = un punto de
-- la stat principal. Se pueden ajustar en el juego con:  /lbis peso <stat> <valor>
local LBIS = LevelingBiS

-- ids normalizados de stats (los mismos que usa Data_Items)
LBIS.STAT = {
    AGI = 3, STR = 4, INT = 5, SPI = 6, STA = 7,
    DEF = 12, DODGE = 13, PARRY = 14, BLOCKR = 15,
    HIT = 31, CRIT = 32, RESIL = 35, HASTE = 36, EXP = 37, AP = 38,
    MP5 = 43, ARP = 44, SP = 45, BLOCKV = 48,
    ARMOR = 100,  -- puntos de armadura del item
    DPS = 101,    -- daño por segundo del arma
}
local S = LBIS.STAT

-- nombres para mostrar (es, en) y para /lbis peso
LBIS.STAT_NAMES = {
    [3] = { "Agility", "Agilidad" }, [4] = { "Strength", "Fuerza" }, [5] = { "Intellect", "Intelecto" },
    [6] = { "Spirit", "Espíritu" }, [7] = { "Stamina", "Aguante" }, [12] = { "Defense", "Defensa" },
    [13] = { "Dodge", "Esquivar" }, [14] = { "Parry", "Parar" }, [15] = { "Block rating", "Bloqueo" },
    [31] = { "Hit", "Índice de golpe" }, [32] = { "Crit", "Crítico" }, [35] = { "Resilience", "Temple" },
    [36] = { "Haste", "Celeridad" }, [37] = { "Expertise", "Pericia" }, [38] = { "Attack power", "Poder de ataque" },
    [43] = { "MP5", "Maná/5s" }, [44] = { "Armor pen", "Pen. de armadura" }, [45] = { "Spell power", "Poder con hechizos" },
    [48] = { "Block value", "Valor de bloqueo" }, [100] = { "Armor", "Armadura" }, [101] = { "Weapon DPS", "DPS del arma" },
}
-- alias de texto -> id (para el comando /lbis peso)
LBIS.STAT_ALIAS = {
    agi = 3, agilidad = 3, str = 4, fue = 4, fuerza = 4, int = 5, intelecto = 5, spi = 6, esp = 6,
    sta = 7, aguante = 7, def = 12, defensa = 12, dodge = 13, esquivar = 13, parry = 14, parar = 14,
    block = 15, bloqueo = 15, hit = 31, golpe = 31, crit = 32, critico = 32, resil = 35, temple = 35,
    haste = 36, celeridad = 36, exp = 37, pericia = 37, ap = 38, poderataque = 38, mp5 = 43,
    arp = 44, penarmadura = 44, sp = 45, spellpower = 45, poderhechizos = 45, blockvalue = 48,
    valorbloqueo = 48, armor = 100, armadura = 100, dps = 101,
}

-- Modos de armas:
--   2H         = arma a dos manos
--   1H_SHIELD  = arma de una mano + escudo
--   DW         = dos armas de una mano
--   1H_OFF     = una mano + objeto de mano izquierda (lanzadores sin escudo)
--
-- Nota sobre los lanzadores: acá el poder con hechizos es la stat principal
-- (1.0) y el intelecto va por debajo, porque en WotLK el daño y la sanación
-- salen del poder con hechizos. El intelecto igual pesa bastante mientras
-- leveleás, porque la reserva de maná es la que te deja seguir sin sentarte.
--
-- Las specs de tanque de caballero de la muerte y la de oso llevan tab = 0 o
-- comparten tab con otra: la detección automática agarra la primera que
-- coincide, el resto se elige a mano con /lbis spec.
LBIS.specs = {
    WARRIOR = {
        { key = "ARMS", tab = 1, en = "Arms", es = "Armas", mode = "2H", w = {
            [S.STR] = 1.0, [S.AGI] = 0.55, [S.STA] = 0.35, [S.AP] = 0.5, [S.CRIT] = 0.7, [S.HIT] = 0.8,
            [S.EXP] = 0.7, [S.HASTE] = 0.45, [S.ARP] = 0.6, [S.ARMOR] = 0.045, [S.DPS] = 7 } },
        { key = "FURY", tab = 2, en = "Fury", es = "Furia", mode = "DW", w = {
            [S.STR] = 1.0, [S.AGI] = 0.6, [S.STA] = 0.35, [S.AP] = 0.5, [S.CRIT] = 0.8, [S.HIT] = 0.9,
            [S.EXP] = 0.7, [S.HASTE] = 0.5, [S.ARP] = 0.5, [S.ARMOR] = 0.045, [S.DPS] = 5.5 } },
        { key = "PROT", tab = 3, en = "Protection", es = "Protección", mode = "1H_SHIELD", w = {
            [S.STA] = 1.0, [S.ARMOR] = 0.09, [S.DEF] = 0.9, [S.DODGE] = 0.8, [S.PARRY] = 0.8, [S.BLOCKR] = 0.6,
            [S.BLOCKV] = 0.4, [S.STR] = 0.4, [S.AGI] = 0.5, [S.EXP] = 0.6, [S.HIT] = 0.4, [S.AP] = 0.15,
            [S.CRIT] = 0.3, [S.RESIL] = 0.1, [S.DPS] = 2 } },
    },
    PALADIN = {
        { key = "HOLY", tab = 1, en = "Holy", es = "Sagrado", mode = "1H_SHIELD", w = {
            [S.INT] = 1.0, [S.SP] = 0.85, [S.CRIT] = 0.5, [S.HASTE] = 0.55, [S.MP5] = 0.6, [S.SPI] = 0.15,
            [S.STA] = 0.25, [S.ARMOR] = 0.02, [S.STR] = 0.05, [S.DPS] = 0.2 } },
        { key = "PROT", tab = 2, en = "Protection", es = "Protección", mode = "1H_SHIELD", w = {
            [S.STA] = 1.0, [S.ARMOR] = 0.09, [S.DEF] = 0.9, [S.DODGE] = 0.8, [S.PARRY] = 0.8, [S.BLOCKR] = 0.6,
            [S.BLOCKV] = 0.4, [S.STR] = 0.45, [S.AGI] = 0.5, [S.SP] = 0.3, [S.INT] = 0.1, [S.EXP] = 0.5,
            [S.HIT] = 0.4, [S.AP] = 0.1, [S.CRIT] = 0.2, [S.HASTE] = 0.3, [S.DPS] = 1.5 } },
        { key = "RET", tab = 3, en = "Retribution", es = "Reprensión", mode = "2H", w = {
            [S.STR] = 1.0, [S.AGI] = 0.4, [S.STA] = 0.3, [S.INT] = 0.3, [S.AP] = 0.5, [S.SP] = 0.35,
            [S.CRIT] = 0.8, [S.HIT] = 0.9, [S.EXP] = 0.8, [S.HASTE] = 0.5, [S.ARP] = 0.5, [S.MP5] = 0.1,
            [S.ARMOR] = 0.045, [S.DPS] = 7 } },
    },

    -- El arma cuerpo a cuerpo del cazador es solo un portador de stats: el daño
    -- sale del arma a distancia. Por eso el dpsMult da vuelta el reparto.
    HUNTER = {
        { key = "BM", tab = 1, en = "Beast Mastery", es = "Bestias", mode = "2H",
          dpsMult = { MAIN = 0.05, OFF = 0.05, TWO = 0.05, RANGED = 1 }, w = {
            [S.AGI] = 1.0, [S.STA] = 0.3, [S.INT] = 0.2, [S.AP] = 0.5, [S.CRIT] = 0.65,
            [S.HIT] = 0.9, [S.HASTE] = 0.45, [S.ARP] = 0.4, [S.ARMOR] = 0.03, [S.DPS] = 7 } },
        { key = "MM", tab = 2, en = "Marksmanship", es = "Puntería", mode = "2H",
          dpsMult = { MAIN = 0.05, OFF = 0.05, TWO = 0.05, RANGED = 1 }, w = {
            [S.AGI] = 1.0, [S.STA] = 0.3, [S.INT] = 0.2, [S.AP] = 0.5, [S.CRIT] = 0.7,
            [S.HIT] = 0.95, [S.HASTE] = 0.5, [S.ARP] = 0.5, [S.ARMOR] = 0.03, [S.DPS] = 7 } },
        { key = "SV", tab = 3, en = "Survival", es = "Supervivencia", mode = "2H",
          dpsMult = { MAIN = 0.05, OFF = 0.05, TWO = 0.05, RANGED = 1 }, w = {
            [S.AGI] = 1.0, [S.STA] = 0.3, [S.INT] = 0.2, [S.AP] = 0.5, [S.CRIT] = 0.7,
            [S.HIT] = 0.95, [S.HASTE] = 0.5, [S.ARP] = 0.4, [S.ARMOR] = 0.03, [S.DPS] = 7 } },
    },

    ROGUE = {
        { key = "ASSA", tab = 1, en = "Assassination", es = "Asesinato", mode = "DW", w = {
            [S.AGI] = 1.0, [S.STR] = 0.4, [S.STA] = 0.3, [S.AP] = 0.5, [S.CRIT] = 0.7,
            [S.HIT] = 0.9, [S.EXP] = 0.7, [S.HASTE] = 0.45, [S.ARP] = 0.5,
            [S.ARMOR] = 0.03, [S.DPS] = 5.5 } },
        { key = "COMBAT", tab = 2, en = "Combat", es = "Combate", mode = "DW", w = {
            [S.AGI] = 1.0, [S.STR] = 0.4, [S.STA] = 0.3, [S.AP] = 0.5, [S.CRIT] = 0.7,
            [S.HIT] = 0.95, [S.EXP] = 0.8, [S.HASTE] = 0.5, [S.ARP] = 0.55,
            [S.ARMOR] = 0.03, [S.DPS] = 6 } },
        { key = "SUB", tab = 3, en = "Subtlety", es = "Sutileza", mode = "DW", w = {
            [S.AGI] = 1.0, [S.STR] = 0.4, [S.STA] = 0.3, [S.AP] = 0.5, [S.CRIT] = 0.7,
            [S.HIT] = 0.9, [S.EXP] = 0.7, [S.HASTE] = 0.45, [S.ARP] = 0.45,
            [S.ARMOR] = 0.03, [S.DPS] = 5.5 } },
    },

    DEATHKNIGHT = {
        { key = "BLOOD", tab = 1, en = "Blood", es = "Sangre", mode = "2H", w = {
            [S.STR] = 1.0, [S.AGI] = 0.3, [S.STA] = 0.35, [S.AP] = 0.5, [S.CRIT] = 0.65,
            [S.HIT] = 0.9, [S.EXP] = 0.8, [S.HASTE] = 0.5, [S.ARP] = 0.5,
            [S.ARMOR] = 0.045, [S.DPS] = 7 } },
        { key = "FROST", tab = 2, en = "Frost", es = "Escarcha", mode = "DW", w = {
            [S.STR] = 1.0, [S.AGI] = 0.35, [S.STA] = 0.35, [S.AP] = 0.5, [S.CRIT] = 0.7,
            [S.HIT] = 0.95, [S.EXP] = 0.8, [S.HASTE] = 0.55, [S.ARP] = 0.45,
            [S.ARMOR] = 0.045, [S.DPS] = 5.5 } },
        { key = "UNHOLY", tab = 3, en = "Unholy", es = "Profano", mode = "2H", w = {
            [S.STR] = 1.0, [S.AGI] = 0.3, [S.STA] = 0.35, [S.AP] = 0.5, [S.CRIT] = 0.7,
            [S.HIT] = 0.9, [S.EXP] = 0.8, [S.HASTE] = 0.6, [S.ARP] = 0.5,
            [S.ARMOR] = 0.045, [S.DPS] = 7 } },
        -- En 3.3.5a cualquiera de las tres ramas puede tanquear, así que esta va
        -- aparte y se elige a mano. Sin bloqueo: el caballero no usa escudo.
        { key = "TANK", tab = 0, en = "Tank (any tree)", es = "Tanque (cualquier rama)",
          mode = "2H", w = {
            [S.STA] = 1.0, [S.ARMOR] = 0.09, [S.DEF] = 0.9, [S.DODGE] = 0.8, [S.PARRY] = 0.8,
            [S.STR] = 0.45, [S.AGI] = 0.4, [S.EXP] = 0.6, [S.HIT] = 0.4, [S.AP] = 0.15,
            [S.CRIT] = 0.25, [S.RESIL] = 0.1, [S.DPS] = 2 } },
    },

    SHAMAN = {
        { key = "ELEM", tab = 1, en = "Elemental", es = "Elemental", mode = "1H_SHIELD", w = {
            [S.SP] = 1.0, [S.INT] = 0.5, [S.HIT] = 0.9, [S.CRIT] = 0.55, [S.HASTE] = 0.6,
            [S.SPI] = 0.2, [S.STA] = 0.25, [S.MP5] = 0.2, [S.ARMOR] = 0.02, [S.DPS] = 0.2 } },
        { key = "ENH", tab = 2, en = "Enhancement", es = "Mejora", mode = "DW", w = {
            [S.AGI] = 1.0, [S.STR] = 0.5, [S.STA] = 0.3, [S.INT] = 0.25, [S.AP] = 0.5,
            [S.SP] = 0.3, [S.CRIT] = 0.65, [S.HIT] = 0.95, [S.EXP] = 0.7, [S.HASTE] = 0.55,
            [S.ARP] = 0.4, [S.ARMOR] = 0.035, [S.DPS] = 5.5 } },
        { key = "RESTO", tab = 3, en = "Restoration", es = "Restauración", mode = "1H_SHIELD", w = {
            [S.SP] = 1.0, [S.INT] = 0.55, [S.MP5] = 0.5, [S.HASTE] = 0.55, [S.CRIT] = 0.4,
            [S.SPI] = 0.25, [S.STA] = 0.3, [S.ARMOR] = 0.02, [S.DPS] = 0.2 } },
    },

    DRUID = {
        { key = "BALANCE", tab = 1, en = "Balance", es = "Equilibrio", mode = "1H_OFF", w = {
            [S.SP] = 1.0, [S.INT] = 0.5, [S.HIT] = 0.9, [S.CRIT] = 0.55, [S.HASTE] = 0.6,
            [S.SPI] = 0.3, [S.STA] = 0.25, [S.MP5] = 0.15, [S.ARMOR] = 0.02, [S.DPS] = 0.2 } },
        { key = "FERAL_CAT", tab = 2, en = "Feral - cat", es = "Feral - gato", mode = "2H", w = {
            [S.AGI] = 1.0, [S.STR] = 0.7, [S.STA] = 0.3, [S.AP] = 0.5, [S.CRIT] = 0.7,
            [S.HIT] = 0.85, [S.EXP] = 0.7, [S.HASTE] = 0.35, [S.ARP] = 0.5,
            [S.ARMOR] = 0.035, [S.DPS] = 7 } },
        -- El oso no para ni bloquea: la agilidad le da esquiva y armadura.
        { key = "FERAL_BEAR", tab = 2, en = "Feral - bear", es = "Feral - oso", mode = "2H", w = {
            [S.STA] = 1.0, [S.AGI] = 0.7, [S.ARMOR] = 0.09, [S.DODGE] = 0.8, [S.DEF] = 0.7,
            [S.STR] = 0.45, [S.EXP] = 0.5, [S.HIT] = 0.35, [S.AP] = 0.15, [S.CRIT] = 0.25,
            [S.RESIL] = 0.1, [S.DPS] = 2 } },
        { key = "RESTO", tab = 3, en = "Restoration", es = "Restauración", mode = "1H_OFF", w = {
            [S.SP] = 1.0, [S.INT] = 0.55, [S.MP5] = 0.5, [S.HASTE] = 0.5, [S.CRIT] = 0.4,
            [S.SPI] = 0.3, [S.STA] = 0.3, [S.ARMOR] = 0.02, [S.DPS] = 0.2 } },
    },

    PRIEST = {
        { key = "DISC", tab = 1, en = "Discipline", es = "Disciplina", mode = "1H_OFF", w = {
            [S.SP] = 1.0, [S.INT] = 0.5, [S.MP5] = 0.5, [S.HASTE] = 0.5, [S.CRIT] = 0.45,
            [S.SPI] = 0.3, [S.STA] = 0.3, [S.ARMOR] = 0.01, [S.DPS] = 0.2 } },
        { key = "HOLY", tab = 2, en = "Holy", es = "Sagrado", mode = "1H_OFF", w = {
            [S.SP] = 1.0, [S.INT] = 0.5, [S.MP5] = 0.5, [S.HASTE] = 0.45, [S.CRIT] = 0.45,
            [S.SPI] = 0.45, [S.STA] = 0.3, [S.ARMOR] = 0.01, [S.DPS] = 0.2 } },
        { key = "SHADOW", tab = 3, en = "Shadow", es = "Sombras", mode = "1H_OFF", w = {
            [S.SP] = 1.0, [S.INT] = 0.4, [S.SPI] = 0.4, [S.HIT] = 0.85, [S.CRIT] = 0.55,
            [S.HASTE] = 0.6, [S.STA] = 0.25, [S.MP5] = 0.1, [S.ARMOR] = 0.01, [S.DPS] = 0.2 } },
    },

    MAGE = {
        { key = "ARCANE", tab = 1, en = "Arcane", es = "Arcano", mode = "1H_OFF", w = {
            [S.SP] = 1.0, [S.INT] = 0.5, [S.HIT] = 0.9, [S.CRIT] = 0.5, [S.HASTE] = 0.6,
            [S.SPI] = 0.15, [S.STA] = 0.25, [S.MP5] = 0.15, [S.ARMOR] = 0.01, [S.DPS] = 0.2 } },
        { key = "FIRE", tab = 2, en = "Fire", es = "Fuego", mode = "1H_OFF", w = {
            [S.SP] = 1.0, [S.INT] = 0.4, [S.HIT] = 0.9, [S.CRIT] = 0.65, [S.HASTE] = 0.6,
            [S.SPI] = 0.15, [S.STA] = 0.25, [S.ARMOR] = 0.01, [S.DPS] = 0.2 } },
        { key = "FROST", tab = 3, en = "Frost", es = "Escarcha", mode = "1H_OFF", w = {
            [S.SP] = 1.0, [S.INT] = 0.45, [S.HIT] = 0.9, [S.CRIT] = 0.6, [S.HASTE] = 0.55,
            [S.SPI] = 0.15, [S.STA] = 0.25, [S.ARMOR] = 0.01, [S.DPS] = 0.2 } },
    },

    WARLOCK = {
        { key = "AFFLI", tab = 1, en = "Affliction", es = "Aflicción", mode = "1H_OFF", w = {
            [S.SP] = 1.0, [S.INT] = 0.4, [S.HIT] = 0.9, [S.CRIT] = 0.5, [S.HASTE] = 0.6,
            [S.SPI] = 0.25, [S.STA] = 0.3, [S.ARMOR] = 0.01, [S.DPS] = 0.2 } },
        { key = "DEMO", tab = 2, en = "Demonology", es = "Demonología", mode = "1H_OFF", w = {
            [S.SP] = 1.0, [S.INT] = 0.4, [S.HIT] = 0.9, [S.CRIT] = 0.55, [S.HASTE] = 0.55,
            [S.SPI] = 0.2, [S.STA] = 0.3, [S.ARMOR] = 0.01, [S.DPS] = 0.2 } },
        { key = "DESTRO", tab = 3, en = "Destruction", es = "Destrucción", mode = "1H_OFF", w = {
            [S.SP] = 1.0, [S.INT] = 0.4, [S.HIT] = 0.9, [S.CRIT] = 0.65, [S.HASTE] = 0.55,
            [S.SPI] = 0.15, [S.STA] = 0.3, [S.ARMOR] = 0.01, [S.DPS] = 0.2 } },
    },
}

LBIS.CLASS_BIT = {
    WARRIOR = 1, PALADIN = 2, HUNTER = 4, ROGUE = 8, PRIEST = 16,
    DEATHKNIGHT = 32, SHAMAN = 64, MAGE = 128, WARLOCK = 256, DRUID = 1024,
}

-- Armadura: {la de abajo, la de arriba, nivel en que se desbloquea la de arriba}
-- 1 tela, 2 cuero, 3 malla, 4 placas.
LBIS.ARMOR_PREF = {
    WARRIOR     = { 3, 4, 40 },
    PALADIN     = { 3, 4, 40 },
    HUNTER      = { 2, 3, 40 },
    SHAMAN      = { 2, 3, 40 },
    DEATHKNIGHT = { 4, 4, 1 },     -- empieza en nivel 55, ya con placas
    ROGUE       = { 2, 2, 1 },
    DRUID       = { 2, 2, 1 },
    PRIEST      = { 1, 1, 1 },
    MAGE        = { 1, 1, 1 },
    WARLOCK     = { 1, 1, 1 },
}

-- Nivel al que cada clase puede llevar dos armas. Las que no están acá no pueden.
LBIS.DW_LEVEL = {
    ROGUE = 1, WARRIOR = 20, HUNTER = 20, SHAMAN = 20, DEATHKNIGHT = 55,
}

-- modos de armas disponibles por clase
LBIS.modes = {
    WARRIOR     = { "2H", "1H_SHIELD", "DW" },
    PALADIN     = { "2H", "1H_SHIELD" },
    DEATHKNIGHT = { "2H", "DW" },          -- sin escudo
    HUNTER      = { "2H", "DW" },
    ROGUE       = { "DW" },                -- el pícaro no usa armas a dos manos
    SHAMAN      = { "2H", "1H_SHIELD", "DW" },
    DRUID       = { "2H", "1H_OFF" },
    PRIEST      = { "2H", "1H_OFF" },
    MAGE        = { "2H", "1H_OFF" },
    WARLOCK     = { "2H", "1H_OFF" },
}
LBIS.MODE_NAMES = {
    ["2H"] = { "Two-handed", "Dos manos" },
    ["1H_SHIELD"] = { "One-hand + shield", "Una mano + escudo" },
    ["1H_OFF"] = { "One-hand + off-hand", "Una mano + mano izq." },
    ["DW"] = { "Dual wield", "Dos armas" },
}
