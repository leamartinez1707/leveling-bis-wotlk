#!/usr/bin/env python3
"""Genera los archivos Lua de datos del addon LevelingBiS a partir de ac.sqlite.

Uso: python3 -I build_data.py <ac.sqlite> <carpeta_destino_addon>
"""
import re
import json
import os
import sqlite3
import sys
from collections import defaultdict

CLASS_BIT = {
    "WARRIOR": 1, "PALADIN": 2, "HUNTER": 4, "ROGUE": 8, "PRIEST": 16,
    "DEATHKNIGHT": 32, "SHAMAN": 64, "MAGE": 128, "WARLOCK": 256, "DRUID": 1024,
}

# ---------------------------------------------------------------- mazmorras
# mapId: (en, es, nivel mínimo aproximado de entrada, nivel máximo recomendado)
DUNGEONS = {
    389: ("Ragefire Chasm", "Sima de Ragefire", 13, 18),
    36: ("The Deadmines", "Las Minas de la Muerte", 15, 22),
    43: ("Wailing Caverns", "Cuevas de los Lamentos", 15, 25),
    33: ("Shadowfang Keep", "Castillo de Colmillo Oscuro", 17, 26),
    48: ("Blackfathom Deeps", "Cavernas de Brazanegra", 20, 30),
    34: ("The Stockade", "Las Mazmorras de Ventormenta", 22, 30),
    90: ("Gnomeregan", "Gnomeregan", 24, 33),
    47: ("Razorfen Kraul", "Horado Rajacieno", 29, 38),
    189: ("Scarlet Monastery", "Monasterio Escarlata", 28, 40),
    129: ("Razorfen Downs", "Zahúrda Rojocieno", 37, 46),
    70: ("Uldaman", "Uldaman", 41, 51),
    209: ("Zul'Farrak", "Zul'Farrak", 44, 54),
    349: ("Maraudon", "Maraudon", 47, 55),
    109: ("Sunken Temple", "El Templo de Atal'Hakkar", 50, 60),
    230: ("Blackrock Depths", "Profundidades de Roca Negra", 52, 60),
    229: ("Blackrock Spire", "Cumbre de Roca Negra", 55, 60),
    429: ("Dire Maul", "La Masacre", 58, 60),
    289: ("Scholomance", "Scholomance", 58, 60),
    329: ("Stratholme", "Stratholme", 58, 60),
    543: ("Hellfire Ramparts", "Murallas del Fuego Infernal", 60, 62),
    542: ("The Blood Furnace", "El Horno de Sangre", 61, 63),
    547: ("The Slave Pens", "Recinto de los Esclavos", 62, 64),
    546: ("The Underbog", "La Sotiénaga", 63, 65),
    557: ("Mana-Tombs", "Tumbas de Maná", 64, 66),
    558: ("Auchenai Crypts", "Criptas Auchenai", 65, 67),
    560: ("Old Hillsbrad Foothills", "Antiguas Laderas de Trabalomas", 66, 68),
    556: ("Sethekk Halls", "Salas Sethekk", 67, 69),
    555: ("Shadow Labyrinth", "Laberinto de las Sombras", 70, 70),
    554: ("The Mechanar", "El Mechanar", 69, 70),
    553: ("The Botanica", "El Invernáculo", 70, 70),
    552: ("The Arcatraz", "El Arcatraz", 70, 70),
    545: ("The Steamvault", "La Cámara de Vapor", 70, 70),
    540: ("The Shattered Halls", "Salas Arrasadas", 70, 70),
    585: ("Magisters' Terrace", "Bancal del Magister", 70, 70),
    574: ("Utgarde Keep", "Fortaleza de Utgarde", 68, 72),
    576: ("The Nexus", "El Nexo", 69, 73),
    601: ("Azjol-Nerub", "Azjol-Nerub", 70, 74),
    619: ("Ahn'kahet: The Old Kingdom", "Ahn'kahet: El Antiguo Reino", 71, 75),
    600: ("Drak'Tharon Keep", "Fortaleza de Drak'Tharon", 72, 76),
    608: ("The Violet Hold", "El Bastión Violeta", 73, 77),
    604: ("Gundrak", "Gundrak", 74, 78),
    599: ("Halls of Stone", "Cámaras de Piedra", 75, 79),
    602: ("Halls of Lightning", "Cámaras de Relámpagos", 77, 80),
    578: ("The Oculus", "El Oculus", 77, 80),
    575: ("Utgarde Pinnacle", "Pináculo de Utgarde", 77, 80),
    595: ("The Culling of Stratholme", "La Matanza de Stratholme", 77, 80),
    650: ("Trial of the Champion", "Prueba del Campeón", 78, 80),
    632: ("The Forge of Souls", "La Forja de Almas", 78, 80),
    658: ("Pit of Saron", "Foso de Saron", 78, 80),
    668: ("Halls of Reflection", "Cámaras de Reflexión", 78, 80),
}

# mazmorra -> zona que la contiene (areaId de ZONES)
DUNGEON_ZONE = {
    389: 14, 36: 40, 43: 17, 33: 130, 48: 148, 34: 12, 90: 1, 47: 17, 189: 85, 129: 17,
    70: 3, 209: 440, 349: 405, 109: 15, 230: 46, 229: 46, 429: 357, 289: 28, 329: 139,
    543: 3483, 542: 3483, 547: 3521, 546: 3521, 557: 3519, 558: 3519, 560: 267, 556: 3519,
    555: 3519, 554: 3523, 553: 3523, 552: 3523, 545: 3521, 540: 3483, 585: 4080,
    574: 495, 576: 3537, 601: 66, 619: 66, 600: 394, 608: 2817, 604: 66, 599: 67, 602: 67,
    578: 2817, 575: 495, 595: 28, 650: 210, 632: 210, 658: 210, 668: 210,
}

# ---------------------------------------------------------------- zonas (areaId -> en, es)
ZONES = {
    1: ("Dun Morogh", "Dun Morogh"), 3: ("Badlands", "Tierras Inhóspitas"),
    4: ("Blasted Lands", "Las Tierras Malditas"), 8: ("Swamp of Sorrows", "Pantano de las Penas"),
    10: ("Duskwood", "Bosque del Ocaso"), 11: ("Wetlands", "Los Humedales"),
    12: ("Elwynn Forest", "Bosque de Elwynn"), 14: ("Durotar", "Durotar"),
    15: ("Dustwallow Marsh", "Marjal Revolcafango"), 16: ("Azshara", "Azshara"),
    17: ("The Barrens", "Los Baldíos"), 28: ("Western Plaguelands", "Tierras de la Peste del Oeste"),
    33: ("Stranglethorn Vale", "Vega de Tuercespina"), 36: ("Alterac Mountains", "Montañas de Alterac"),
    38: ("Loch Modan", "Loch Modan"), 40: ("Westfall", "Páramos de Poniente"),
    41: ("Deadwind Pass", "Paso de la Muerte"), 44: ("Redridge Mountains", "Montañas Crestagrana"),
    45: ("Arathi Highlands", "Tierras Altas de Arathi"), 46: ("Burning Steppes", "Las Estepas Ardientes"),
    47: ("The Hinterlands", "Las Tierras del Interior"), 51: ("Searing Gorge", "La Garganta de Fuego"),
    85: ("Tirisfal Glades", "Claros de Tirisfal"), 130: ("Silverpine Forest", "Bosque de Argénteos"),
    139: ("Eastern Plaguelands", "Tierras de la Peste del Este"), 141: ("Teldrassil", "Teldrassil"),
    148: ("Darkshore", "Costa Oscura"), 215: ("Mulgore", "Mulgore"),
    267: ("Hillsbrad Foothills", "Laderas de Trabalomas"), 331: ("Ashenvale", "Vallefresno"),
    357: ("Feralas", "Feralas"), 361: ("Felwood", "Frondavil"), 400: ("Thousand Needles", "Las Mil Agujas"),
    405: ("Desolace", "Desolace"), 406: ("Stonetalon Mountains", "Sierra Espolón"),
    440: ("Tanaris", "Tanaris"), 490: ("Un'Goro Crater", "Cráter de Un'Goro"),
    493: ("Moonglade", "Claro de la Luna"), 618: ("Winterspring", "Cuna del Invierno"),
    1377: ("Silithus", "Silithus"), 3430: ("Eversong Woods", "Bosque Canción Eterna"),
    3433: ("Ghostlands", "Tierras Fantasma"), 3483: ("Hellfire Peninsula", "Península del Fuego Infernal"),
    3518: ("Nagrand", "Nagrand"), 3519: ("Terokkar Forest", "Bosque de Terokkar"),
    3520: ("Shadowmoon Valley", "Valle Sombraluna"), 3521: ("Zangarmarsh", "Marisma de Zangar"),
    3522: ("Blade's Edge Mountains", "Montañas Filospada"), 3523: ("Netherstorm", "Tormenta Abisal"),
    3524: ("Azuremyst Isle", "Isla Bruma Azur"), 3525: ("Bloodmyst Isle", "Isla Bruma de Sangre"),
    3537: ("Borean Tundra", "Tundra Boreal"), 495: ("Howling Fjord", "Fiordo Aquilonal"),
    65: ("Dragonblight", "Cementerio de Dragones"), 394: ("Grizzly Hills", "Colinas Pardas"),
    66: ("Zul'Drak", "Zul'Drak"), 3711: ("Sholazar Basin", "Cuenca de Sholazar"),
    67: ("The Storm Peaks", "Las Cumbres Tormentosas"), 210: ("Icecrown", "Corona de Hielo"),
    2817: ("Crystalsong Forest", "Bosque Canto de Cristal"), 4197: ("Wintergrasp", "Conquista del Invierno"),
    4080: ("Isle of Quel'Danas", "Isla de Quel'Danas"),
}

# QuestSortID negativos: eventos, profesiones, PvP y misiones especiales que no se recomiendan
SKIP_SORTS = {-21, -22, -41, -284, -364, -365, -366, -367, -368, -369, -370, -371, -372, -373, -374, -375, -376,
              -221, -241, -344, -25, -24, -101, -121, -181, -182, -201, -264, -304, -324, -1}

ZONE_SIDE = {1: "A", 12: "A", 141: "A", 3524: "A", 3525: "A", 40: "A", 38: "A", 44: "A", 148: "A", 11: "A", 10: "A",
             14: "H", 215: "H", 85: "H", 3430: "H", 3433: "H", 130: "H", 17: "H"}

# ---------------------------------------------------------------- mundo
WORLD_MAPS = {0: 0, 1: 1, 530: 2, 571: 3, 609: 0}   # mapa -> código de continente

# profesiones que crean armas o armadura (id de SkillLine)
SKILLS = {
    164: ("Blacksmithing", "Herrería"),
    165: ("Leatherworking", "Peletería"),
    197: ("Tailoring", "Sastrería"),
    202: ("Engineering", "Ingeniería"),
    333: ("Enchanting", "Encantamiento"),
    755: ("Jewelcrafting", "Joyería"),
    773: ("Inscription", "Inscripción"),
    171: ("Alchemy", "Alquimia"),
}
CONTINENTS = {
    0: ("Eastern Kingdoms", "Reinos del Este"),
    1: ("Kalimdor", "Kalimdor"),
    2: ("Outland", "Terrallende"),
    3: ("Northrend", "Rasganorte"),
    4: ("Several continents", "Varios continentes"),
}
# facciones con reputación relevantes mientras se sube (id -> en, es)
FACTIONS = {
    21: ("Booty Bay", "Bahía del Botín"), 69: ("Darnassus", "Darnassus"),
    47: ("Ironforge", "Forjaz"), 72: ("Stormwind", "Ventormenta"),
    54: ("Gnomeregan Exiles", "Exiliados de Gnomeregan"), 930: ("Exodar", "Exodar"),
    76: ("Orgrimmar", "Orgrimmar"), 81: ("Thunder Bluff", "Cima del Trueno"),
    68: ("Undercity", "Entrañas"), 530: ("Darkspear Trolls", "Trols Lanza Negra"),
    911: ("Silvermoon City", "Lunargenta"), 576: ("Timbermaw Hold", "Cubil Fauces de Madera"),
    270: ("Zandalar Tribe", "Tribu Zandalar"), 529: ("Argent Dawn", "Alba Argenta"),
    87: ("Bloodsail Buccaneers", "Bucaneros Velasangre"), 92: ("Gelkis Clan Centaur", "Centauros Gelkis"),
    93: ("Magram Clan Centaur", "Centauros Magram"), 349: ("Ravenholdt", "Ravenholdt"),
    589: ("Wintersaber Trainers", "Domadores de sables"), 470: ("Ratchet", "Trinquete"),
    59: ("Thorium Brotherhood", "Hermandad del Torio"), 609: ("Cenarion Circle", "Círculo Cenarion"),
    910: ("Brood of Nozdormu", "Linaje de Nozdormu"), 749: ("Hydraxian Waterlords", "Señores del Agua"),
    946: ("Honor Hold", "Bastión del Honor"), 947: ("Thrallmar", "Thrallmar"),
    942: ("Cenarion Expedition", "Expedición Cenarion"), 933: ("The Consortium", "El Consorcio"),
    989: ("Keepers of Time", "Guardianes del Tiempo"), 978: ("Sha'tar", "Sha'tar"),
    1011: ("Lower City", "Ciudad Baja"), 935: ("The Sha'tar", "Los Sha'tar"),
    1031: ("Sha'tari Skyguard", "Guardia Celeste Sha'tari"), 1038: ("Ogri'la", "Ogri'la"),
    1077: ("Shattered Sun Offensive", "Ofensiva del Sol Devastado"),
    1037: ("Alliance Vanguard", "Vanguardia de la Alianza"), 1052: ("Horde Expedition", "Expedición de la Horda"),
    1106: ("Argent Crusade", "Cruzada Argenta"), 1090: ("Kirin Tor", "Kirin Tor"),
    1098: ("Knights of the Ebon Blade", "Caballeros de la Espada de Ébano"),
    1091: ("The Wyrmrest Accord", "Acuerdo del Reposo del Dragón"),
    1094: ("The Silver Covenant", "Alianza de Plata"), 1124: ("The Sunreavers", "Devoradores del Sol"),
    1073: ("The Kalu'ak", "Los Kalu'ak"), 1104: ("Frenzyheart Tribe", "Tribu Corazón Frenético"),
    1105: ("The Oracles", "Los Oráculos"), 1119: ("The Sons of Hodir", "Los Hijos de Hodir"),
}

# ---------------------------------------------------------------- stats
# stat_type de item_template -> id normalizado (mismo id que usa el addon)
STAT_NORM = {
    3: 3, 4: 4, 5: 5, 6: 6, 7: 7,
    12: 12, 13: 13, 14: 14, 15: 15,
    16: 31, 17: 31, 18: 31, 31: 31,
    19: 32, 20: 32, 21: 32, 32: 32,
    28: 36, 29: 36, 30: 36, 36: 36,
    35: 35, 37: 37, 38: 38, 41: 45, 42: 45, 43: 43, 44: 44, 45: 45, 48: 48,
}
# ids extra del addon: 100 = armadura, 101 = dps del arma

# Subclases de arma: 0 hacha 1M, 1 hacha 2M, 2 arco, 3 arma de fuego, 4 maza 1M,
# 5 maza 2M, 6 asta, 7 espada 1M, 8 espada 2M, 10 bastón, 13 puño, 15 daga,
# 16 arrojadiza, 18 ballesta, 19 varita.
# Verificado contra warcraft.wiki.gg y las guías de clase de WotLK: el chamán usa
# armas de puño y no astas, el caballero de la muerte usa mazas y no escudos, el
# pícaro no usa hachas, el cazador no usa mazas, el druida usa astas en WotLK.
WEAPON_OK = {
    "WARRIOR":     {0, 1, 2, 3, 4, 5, 6, 7, 8, 10, 13, 15, 16, 18},
    "PALADIN":     {0, 1, 4, 5, 6, 7, 8},
    "HUNTER":      {0, 1, 2, 3, 6, 7, 8, 10, 13, 15, 16, 18},
    "ROGUE":       {2, 3, 4, 7, 13, 15, 16, 18},
    "PRIEST":      {4, 10, 15, 19},
    "DEATHKNIGHT": {0, 1, 4, 5, 6, 7, 8},
    "SHAMAN":      {0, 1, 4, 5, 10, 13, 15},
    "MAGE":        {7, 10, 15, 19},
    "WARLOCK":     {7, 10, 15, 19},
    "DRUID":       {4, 5, 6, 10, 13, 15},
}
# Subclases de armadura: 1 tela, 2 cuero, 3 malla, 4 placas, 6 escudo,
# 7 librito (paladín), 8 ídolo (druida), 9 tótem (chamán), 10 sigilo (caballero).
# Solo guerrero, paladín y chamán pueden usar escudo.
ARMOR_OK = {
    "WARRIOR":     {1, 2, 3, 4, 6},
    "PALADIN":     {1, 2, 3, 4, 6, 7},
    "HUNTER":      {1, 2, 3},
    "ROGUE":       {1, 2},
    "PRIEST":      {1},
    "DEATHKNIGHT": {1, 2, 3, 4, 10},
    "SHAMAN":      {1, 2, 3, 6, 9},
    "MAGE":        {1},
    "WARLOCK":     {1},
    "DRUID":       {1, 2, 8},
}
RELIC_SUB = {7, 8, 9, 10}          # solo van en el slot de reliquia (inv 28)
# InventoryType permitidos (sin camisa 4, tabardo 19, bolsas 18, munición 24, carcaj 27)
INV_OK = {1, 2, 3, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 20, 21, 22, 23, 25, 26, 28}


def f1(x):
    return round(x, 1)


def lua_str(s):
    s = s.replace("\\", "\\\\").replace('"', '\\"').replace("\n", " ").replace("\r", "")
    return '"' + s + '"'


# ---------------------------------------------------------------- mapas
# Coordenadas en el mapa, a partir de WorldMapArea.dbc del cliente.
# Formula de TrinityCore: el eje horizontal del mapa es la Y del mundo y el
# vertical es la X, por eso van cruzadas.
def load_map_areas(path="wma.json"):
    if not os.path.exists(path):
        print("sin wma.json: no se generan pines")
        return {}
    rows = json.load(open(path, encoding="utf-8"))
    by_map = {}
    for z in rows:
        if z["area"] <= 0 or (z["ll"] - z["lr"]) <= 0:
            continue
        z["w"] = z["ll"] - z["lr"]
        z["h"] = z["lt"] - z["lb"]
        by_map.setdefault(z["map"], []).append(z)
    for m in by_map:
        by_map[m].sort(key=lambda z: z["w"] * z["h"])   # la zona más chica primero
    return by_map


def zone_candidates(by_map, mapid, wx, wy):
    """Zonas cuya caja contiene el punto. Las cajas son rectángulos y las zonas
    reales no lo son, así que en los bordes el punto cae en varias a la vez."""
    out = []
    for z in by_map.get(mapid, []):
        mx = (wy - z["ll"]) / (z["lr"] - z["ll"])
        my = (wx - z["lt"]) / (z["lb"] - z["lt"])
        if 0 <= mx <= 1 and 0 <= my <= 1:
            out.append((z, mx * 100, my * 100, min(mx, 1 - mx, my, 1 - my)))
    return out


def locate(by_map, mapid, wx, wy, prefer=None):
    """prefer: nombre de zona que sabemos por otra vía (zoneId o la misión).
    Sin eso, gana la zona donde el punto queda más lejos del borde: con cajas
    superpuestas eso acierta el 97% de las veces, contra el 73% de quedarse
    siempre con la caja más chica."""
    cands = zone_candidates(by_map, mapid, wx, wy)
    if not cands:
        return None, None, None
    if prefer:
        for z, mx, my, _ in cands:
            if z["name"] == prefer:
                return z["name"], mx, my
    z, mx, my, _ = max(cands, key=lambda c: c[3])
    return z["name"], mx, my


def main(dbpath, outdir):
    db = sqlite3.connect(dbpath)
    db.row_factory = sqlite3.Row
    q = lambda sql, *a: db.execute(sql, a).fetchall()

    # ------------------------------------------------ loot expansion
    def load_loot(table):
        d = defaultdict(list)
        for r in q(f'SELECT Entry,Item,Reference,Chance,QuestRequired,LootMode,GroupId,MinCount,MaxCount FROM {table}'):
            if r["QuestRequired"] or not (int(r["LootMode"]) & 1):
                continue
            d[r["Entry"]].append(r)
        return d

    creature_loot = load_loot("creature_loot_template")
    ref_loot = load_loot("reference_loot_template")

    def expand(rows, mult=1.0, depth=0, acc=None):
        """Devuelve {item: prob}. rows = lista de filas de un Entry."""
        if acc is None:
            acc = {}
        groups = defaultdict(list)
        for r in rows:
            groups[r["GroupId"]].append(r)
        for gid, grp in groups.items():
            if gid == 0:
                shares = [(r, float(r["Chance"]) / 100.0) for r in grp]
            else:
                s = sum(float(r["Chance"]) for r in grp if float(r["Chance"]) > 0)
                zeros = [r for r in grp if float(r["Chance"]) <= 0]
                zshare = max(0.0, 100.0 - s) / len(zeros) if zeros else 0.0
                shares = [(r, (float(r["Chance"]) if float(r["Chance"]) > 0 else zshare) / 100.0) for r in grp]
            for r, p in shares:
                if p <= 0:
                    continue
                if int(r["Reference"]) > 0:
                    if depth >= 3:
                        continue
                    sub = ref_loot.get(int(r["Reference"]), [])
                    rolls = max(1, int(r["MaxCount"]) or 1)
                    # prob. de que el puntero se active * tiradas
                    expand(sub, mult * p * 1.0, depth + 1, acc) if rolls == 1 else _multi(sub, mult * p, rolls, depth + 1, acc)
                else:
                    pe = min(1.0, mult * p)
                    it = int(r["Item"])
                    acc[it] = 1 - (1 - acc.get(it, 0.0)) * (1 - pe)
        return acc

    def _multi(sub, mult, rolls, depth, acc):
        tmp = expand(sub, 1.0, depth, {})
        for it, p in tmp.items():
            pe = 1 - (1 - min(1.0, p)) ** rolls
            pe = min(1.0, mult * pe)
            acc[it] = 1 - (1 - acc.get(it, 0.0)) * (1 - pe)

    # ------------------------------------------------ nombres
    def loc_map(table, keycol, namecol):
        out = {}
        for r in q(f'SELECT {keycol} k, locale, {namecol} n FROM {table} WHERE locale IN ("esES","esMX")'):
            if not r["n"]:
                continue
            cur = out.get(r["k"])
            if cur is None or r["locale"] == "esES":
                out[r["k"]] = r["n"]
        return out

    npc_es = loc_map("creature_template_locale", "entry", "Name")
    quest_es = loc_map("quest_template_locale", "ID", "Title")
    obj_es = loc_map("quest_template_locale", "ID", "Objectives")
    enders = {}
    for r in q("SELECT id, quest FROM creature_questender"):
        enders.setdefault(r["quest"], r["id"])
    npc_en = {r["entry"]: r["name"] for r in q("SELECT entry,name,lootid,rank FROM creature_template")}
    npc_info = {r["entry"]: (r["lootid"], r["rank"]) for r in q("SELECT entry,lootid,rank FROM creature_template")}

    # ------------------------------------------------ items candidatos
    items = {}
    rows = q(
        """SELECT * FROM item_template
           WHERE Quality BETWEEN 2 AND 4 AND class IN (2,4)
             AND ScalingStatDistribution = 0 AND InventoryType IN (%s)
             AND RequiredLevel <= 80
             AND requiredhonorrank = 0 AND RequiredCityRank = 0"""
        % ",".join(map(str, sorted(INV_OK)))
    )
    for r in rows:
        cls, sub, inv = r["class"], r["subclass"], r["InventoryType"]
        usable = 0
        for name, bit in CLASS_BIT.items():
            ac = r["AllowableClass"]
            if ac != -1 and ac != 0 and not (ac & bit):
                continue
            if cls == 2:
                if sub in WEAPON_OK[name] and inv in (13, 15, 17, 21, 22, 25, 26):
                    usable |= bit
            else:
                if sub == 0 and inv in (2, 11, 12, 23):
                    usable |= bit
                elif sub == 1 and inv == 16:
                    usable |= bit
                elif sub in ARMOR_OK[name] and inv in (1, 3, 5, 6, 7, 8, 9, 10, 14, 20, 28):
                    # Las reliquias (librito, ídolo, tótem, sigilo) solo van en el
                    # slot de reliquia, y ese slot no acepta otra cosa. El escudo
                    # solo en la mano izquierda.
                    if sub in RELIC_SUB:
                        if inv != 28:
                            continue
                    elif inv == 28:
                        continue
                    if sub == 6 and inv != 14:
                        continue
                    usable |= bit
        if not usable:
            continue
        st = []
        seen = defaultdict(int)
        for i in range(1, 11):
            t, v = r[f"stat_type{i}"], r[f"stat_value{i}"]
            if v and t in STAT_NORM:
                seen[STAT_NORM[t]] += v
        for k in sorted(seen):
            st += [k, seen[k]]
        if r["block"]:
            seen_b = r["block"]
            st += [48, seen_b]
        dps = 0.0
        spd = 0.0
        if cls == 2 and r["delay"]:
            avg = (r["dmg_min1"] + r["dmg_max1"]) / 2.0
            dps = avg / (r["delay"] / 1000.0)
            spd = r["delay"] / 1000.0
        items[r["entry"]] = dict(
            id=r["entry"], rl=r["RequiredLevel"], q=r["Quality"], inv=inv, cls=cls, sub=sub,
            armor=r["armor"], dps=f1(dps), spd=round(spd, 1), st=st, u=usable,
            ac=r["AllowableClass"], ar=r["AllowableRace"], rnd=1 if (r["RandomProperty"] or r["RandomSuffix"]) else 0,
            il=r["ItemLevel"], bond=r["bonding"],
            boe=1 if r["bonding"] == 2 else 0,
            rep=r["RequiredReputationFaction"] or 0,
            reprank=r["RequiredReputationRank"] or 0,
        )
    print("items candidatos:", len(items))

    # ------------------------------------------------ fuentes: misiones
    quests_out = {}
    item_src = defaultdict(list)  # item -> [(tipo, ...)]
    starters = defaultdict(list)
    for r in q("SELECT id, quest FROM creature_queststarter"):
        starters[r["quest"]].append(r["id"])

    def spawn_zone(npc):
        r = q("SELECT zoneId FROM creature WHERE id1=? AND zoneId>0 LIMIT 1", npc)
        return r[0]["zoneId"] if r else 0

    qrows = q(
        """SELECT t.*, a.AllowableClasses, a.RequiredMinRepFaction, a.RequiredMinRepValue, a.PrevQuestID
           FROM quest_template t LEFT JOIN quest_template_addon a ON a.ID=t.ID"""
    )
    chain_src = {}   # id -> (titulo, titulo_es, minLevel, zona, dador, prev)
    for r in qrows:
        if r["Flags"] & (0x1000 | 0x8000):  # diaria / semanal
            continue
        title = (r["LogTitle"] or "").strip()
        up = title.upper()
        if (not title or up.startswith(("<TXT>", "DESTROY", "[", "TEST", "ZZ", "<", "DEPRECATED", "DNT"))
                or "UNUSED" in up or "DEPRECATED" in up):
            continue
        if r["QuestSortID"] in SKIP_SORTS:
            continue
        if (r["RequiredMinRepFaction"] or 0) and (r["RequiredMinRepValue"] or 0) > 0:
            continue
        rew = []
        for i in range(1, 5):
            if r[f"RewardItem{i}"]:
                rew.append((r[f"RewardItem{i}"], 0))
        for i in range(1, 7):
            if r[f"RewardChoiceItemID{i}"]:
                rew.append((r[f"RewardChoiceItemID{i}"], 1))
        rew = [(i, c) for i, c in rew if i in items]
        minl = r["MinLevel"] or max(1, (r["QuestLevel"] if r["QuestLevel"] > 0 else 1) - 6)
        if minl > 80:  # misiones de prueba / eventos internos
            continue
        giver = starters.get(r["ID"], [0])[0]
        if r["QuestSortID"] != 0:
            zone = r["QuestSortID"]          # >0 zona, <0 categoría (misión de clase)
        else:
            zone = spawn_zone(giver) if giver else 0
        qc = r["AllowableClasses"] or 0
        obj = (obj_es.get(r["ID"]) or r["LogDescription"] or "").strip()
        if len(obj) > 220:
            obj = obj[:217] + "..."
        quests_out[r["ID"]] = dict(
            id=r["ID"], n=r["LogTitle"] or "", e=quest_es.get(r["ID"], ""), min=minl,
            lvl=r["QuestLevel"], zone=zone, races=r["AllowableRaces"] or 0, giver=giver, qcls=qc,
            obj=obj, ender=enders.get(r["ID"], 0), prev=abs(r["PrevQuestID"] or 0),
        )
        if rew:
            for iid, choice in rew:
                item_src[iid].append(("Q", r["ID"], minl, qc, r["AllowableRaces"] or 0))

    # ------------------------------------------------ zonas y pines
    # Hay que saber la zona ANTES de compactar las fuentes: si no, al quedarse
    # con las de mayor probabilidad se pierden las zonas donde el jugador esta
    # parado. Un mob de Terrallende al 19% no debe tapar al de Zul'Drak al 2%.
    by_map = load_map_areas()
    area_file = {}
    for mp, zs in by_map.items():
        for z in zs:
            area_file[z["area"]] = (z["name"], WORLD_MAPS.get(mp, 4))
    spawns = defaultdict(list)
    for r in q("SELECT id1, map, position_x, position_y, zoneId FROM creature WHERE id1>0"):
        if len(spawns[r["id1"]]) < 6:
            spawns[r["id1"]].append((r["map"], r["position_x"], r["position_y"], r["zoneId"]))
    npc_zone_hint = {}
    for qid, d in quests_out.items():
        g, z = d["giver"], d["zone"]
        if g and z > 0 and z in area_file:
            prev = npc_zone_hint.get(g, "")
            nm = area_file[z][0]
            npc_zone_hint[g] = nm if prev in ("", nm) else None

    pin_memo = {}

    def pin_of(key):
        """key>0: criatura. key<0: objeto del mundo. Devuelve (zona, x, y) o None."""
        if key in pin_memo:
            return pin_memo[key]
        res = None
        if not by_map:
            pin_memo[key] = None
            return None
        if key < 0:
            sp = go_spawn.get(-key)
            if sp:
                mp, wx, wy, zid = sp
                prefer = area_file[zid][0] if (zid and zid in area_file) else None
                name, mx, my = locate(by_map, mp, wx, wy, prefer)
                if name:
                    res = (name, round(mx, 1), round(my, 1))
        else:
            for mp, wx, wy, zid in spawns.get(key, []):
                prefer = None
                if zid and zid in area_file:
                    prefer = area_file[zid][0]      # el servidor ya sabe la zona
                elif npc_zone_hint.get(key):
                    prefer = npc_zone_hint[key]     # la zona de sus misiones
                name, mx, my = locate(by_map, mp, wx, wy, prefer)
                if name:
                    res = (name, round(mx, 1), round(my, 1))
                    break
        pin_memo[key] = res
        return res

    def zone_of(key):
        p = pin_of(key)
        return p[0] if p else None

    # ------------------------------------------------ fuentes: mazmorras (SOLO jefes)
    # Un jefe es un elite con spawn unico en ese mapa. Validado contra
    # instance_encounters: atrapa el 100% de los jefes conocidos (241/241).
    # El trash de mazmorra queda fuera a proposito: para mazmorra solo
    # interesan misiones y jefes.
    dmaps = ",".join(map(str, DUNGEONS))
    bosses = set()
    for r in q(f"""SELECT c.id1, c.map FROM creature c
                   JOIN creature_template t ON t.entry = c.id1
                   WHERE c.map IN ({dmaps}) AND c.id1 > 0 AND t.rank >= 1
                   GROUP BY c.id1, c.map HAVING COUNT(*) = 1"""):
        bosses.add((r["map"], r["id1"]))
    for r in q(f"""SELECT DISTINCT c.map, c.id1 FROM creature c
                   JOIN instance_encounters e ON e.creditEntry = c.id1 AND e.creditType = 0
                   WHERE c.map IN ({dmaps}) AND c.id1 > 0"""):
        bosses.add((r["map"], r["id1"]))
    print("jefes de mazmorra:", len(bosses))
    boss_npcs = {n for _, n in bosses}
    for mp, npc in bosses:
        lootid, rank = npc_info.get(npc, (0, 0))
        if not lootid or lootid not in creature_loot:
            continue
        probs = expand(creature_loot[lootid])
        for iid, p in probs.items():
            if iid in items and p >= 0.0005:
                item_src[iid].append(("D", mp, npc, p, rank))

    # ------------------------------------------------ fuentes: mundo (fuera de instancias)
    wmaps = ",".join(map(str, WORLD_MAPS))
    npc_world = defaultdict(set)   # npc -> continentes donde aparece
    for r in q(f"SELECT DISTINCT map, id1 FROM creature WHERE map IN ({wmaps}) AND id1>0"):
        npc_world[r["id1"]].add(WORLD_MAPS[r["map"]])

    lvl_rank = {r["entry"]: (r["minlevel"], r["maxlevel"], r["rank"])
                for r in q("SELECT entry,minlevel,maxlevel,rank FROM creature_template")}

    # cache por lootid: muchos NPCs comparten tabla de botín
    loot_cache = {}

    def probs_for(lootid):
        v = loot_cache.get(lootid)
        if v is None:
            v = {i: p for i, p in expand(creature_loot[lootid]).items() if i in items and p >= 0.00001}
            loot_cache[lootid] = v
        return v

    # agregado por item: nº de mobs, niveles, continentes, mejor probabilidad y mejor mob
    # wbest guarda, ademas, el mejor mob de CADA zona. Sin eso el filtro por
    # zona queda vacio: un mob de Terrallende al 19% tapa al de Zul'Drak al 2%.
    wagg = {}
    wbest = defaultdict(dict)      # item -> zona -> (prob, npc, cont, lo, hi)
    for npc, conts in npc_world.items():
        lootid, rank = npc_info.get(npc, (0, 0))
        if not lootid or lootid not in creature_loot:
            continue
        lo, hi, rk = lvl_rank.get(npc, (0, 0, 0))
        if lo <= 0 or lo > 83:
            continue
        if rank == 3:
            # jefe del mundo: fuente con nombre propia, no entra en el
            # agregado generico (inflaria la cuenta de "cae de varios mobs")
            for iid, pr in probs_for(lootid).items():
                cw = next(iter(conts)) if len(conts) == 1 else 4
                item_src[iid].append(("W", npc, cw, pr, lo, hi, 1))
            continue
        cont = next(iter(conts)) if len(conts) == 1 else 4
        zname = zone_of(npc)
        for iid, pr in probs_for(lootid).items():
            e = wagg.get(iid)
            if e is None:
                e = wagg[iid] = {"n": 0, "lo": [], "hi": [], "c": set(), "best": 0.0, "bnpc": 0,
                                 "bcont": cont, "blo": lo, "bhi": hi}
            e["n"] += 1
            if len(e["lo"]) < 400:
                e["lo"].append(lo); e["hi"].append(hi)
            e["c"].add(cont)
            if pr > e["best"]:
                e["best"], e["bnpc"], e["bcont"], e["blo"], e["bhi"] = pr, npc, cont, lo, hi
            if zname and pr >= 0.0001:
                cur = wbest[iid].get(zname)
                if not cur or pr > cur[0]:
                    wbest[iid][zname] = (pr, npc, cont, lo, hi)

    for iid, e in wagg.items():
        cont = next(iter(e["c"])) if len(e["c"]) == 1 else 4
        lows = sorted(e["lo"]); highs = sorted(e["hi"])
        lo = lows[len(lows) // 10]                # percentil 10: evita un mob suelto raro
        hi = max(lo, min(highs[(len(highs) * 7) // 10], lo + 18))
        if e["n"] >= 3:
            item_src[iid].append(("WG", e["n"], cont, e["best"], lo, min(hi, 83)))
        # un mob con nombre por zona, para que el filtro de zona tenga con que
        for z, (pr, npc, ct, zlo, zhi) in wbest.get(iid, {}).items():
            item_src[iid].append(("W", npc, ct, pr, zlo, zhi, 0))
        if not wbest.get(iid) and e["best"] >= 0.0001:
            item_src[iid].append(("W", e["bnpc"], e["bcont"], e["best"], e["blo"], e["bhi"], 0))

    # ------------------------------------------------ fuentes: mobs sin spawn
    # Muchos mobs los invoca un script y no figuran en la tabla `creature`.
    # Sin spawn no hay mapa ni zona, pero el item igual existe y cae.
    # Solo elites (rank>=1): un mob con nombre vale la pena, el trash anonimo no.
    spawned_npcs = {r["id1"] for r in q("SELECT DISTINCT id1 FROM creature WHERE id1>0")}
    # Solo se saltan las tablas de botin que YA produjeron una fuente (un jefe
    # de mazmorra o un mob del mundo). Mirar nada mas si el lootid lo comparte
    # algun mob con spawn dejaba afuera cosas como Shadowfang: lo comparte un
    # mob de mazmorra que no es jefe, asi que nadie lo cubria.
    loot_spawned = set()
    for mp, n in bosses:
        lid = npc_info.get(n, (0, 0))[0]
        if lid:
            loot_spawned.add(lid)
    for n in npc_world:
        lid = npc_info.get(n, (0, 0))[0]
        if lid:
            loot_spawned.add(lid)
    n_unsp = 0
    for npc, (lootid, rank) in npc_info.items():
        if not lootid or npc in spawned_npcs or lootid not in creature_loot:
            continue
        if lootid in loot_spawned:
            continue          # la misma tabla ya la cubre un mob con spawn
        if rank < 1:
            continue
        lo, hi, _ = lvl_rank.get(npc, (0, 0, 0))
        if lo <= 0 or lo > 83:
            continue
        for iid, pr in probs_for(lootid).items():
            if pr >= 0.0001:
                # umbral muy bajo a proposito: el dato tiene que estar completo.
                # Lo que se muestra lo decide db.minChanceWorld en la interfaz.
                item_src[iid].append(("M", npc, pr, lo, hi))
                n_unsp += 1
    print("fuentes de mobs sin spawn:", n_unsp)

    # ------------------------------------------------ fuentes: cofres del mundo
    # Solo cofres en mapas del mundo: los de mazmorra son botin de mazmorra.
    go_tpl = {r["entry"]: (r["type"], r["Data1"], r["name"])
              for r in q("SELECT entry,type,Data1,name FROM gameobject_template")}
    go_loot = defaultdict(list)
    for r in q("SELECT Entry,Item,Reference,Chance,GroupId,MaxCount FROM gameobject_loot_template"):
        go_loot[r["Entry"]].append(r)
    go_spawn = {}
    for r in q(f"SELECT id, map, position_x, position_y, zoneId FROM gameobject WHERE map IN ({wmaps})"):
        go_spawn.setdefault(r["id"], (r["map"], r["position_x"], r["position_y"], r["zoneId"]))
    go_cache = {}
    n_chest = 0
    for ge, sp in go_spawn.items():
        t = go_tpl.get(ge)
        if not t or t[0] != 3 or not t[1]:
            continue                     # type 3 = cofre, Data1 = tabla de botin
        lid = t[1]
        if lid not in go_loot:
            continue
        if lid not in go_cache:
            go_cache[lid] = {i: p for i, p in expand(go_loot[lid]).items()
                             if i in items and p >= 0.0001}
        cont = WORLD_MAPS.get(sp[0], 4)
        for iid, pr in go_cache[lid].items():
            item_src[iid].append(("C", ge, cont, pr))
            n_chest += 1
    print("fuentes de cofres:", n_chest)
    go_es = {}
    for r in q("""SELECT entry, name, locale FROM gameobject_template_locale
                  WHERE locale IN ('esES','esMX')"""):
        if r["name"] and (r["entry"] not in go_es or r["locale"] == "esES"):
            go_es[r["entry"]] = r["name"]

    # ------------------------------------------------ fuentes: profesiones
    # La base no trae el vinculo hechizo->item creado (vive en Spell.dbc del
    # cliente), pero el item de receta se llama "Pattern: <item>", asi que el
    # nombre lo resuelve. Cubre las recetas que existen como objeto; las que
    # ensena un maestro no tienen objeto y quedan fuera.
    rec_pfx = re.compile(
        r"^(Plans|Pattern|Schematic|Formula|Recipe|Manual|Technique|Design)\s*:\s*(.+)$", re.I)
    by_name = defaultdict(list)
    for r in q("SELECT entry,name,class FROM item_template WHERE class IN (2,4)"):
        by_name[r["name"].strip().lower()].append(r["entry"])
    n_craft = 0
    recipes_used = {}
    for r in q("""SELECT entry,name,RequiredSkill,RequiredSkillRank
                  FROM item_template WHERE class = 9 AND RequiredSkill > 0"""):
        m = rec_pfx.match(r["name"].strip())
        if not m:
            continue
        for tgt in by_name.get(m.group(2).strip().lower(), []):
            if tgt in items:
                item_src[tgt].append(("P", r["entry"], r["RequiredSkill"], r["RequiredSkillRank"]))
                recipes_used[r["entry"]] = r["name"]
                n_craft += 1
    print("fuentes de profesion:", n_craft)
    recipe_es = {}
    for r in q("""SELECT ID, Name, locale FROM item_template_locale
                  WHERE locale IN ('esES','esMX')"""):
        if r["Name"] and (r["ID"] not in recipe_es or r["locale"] == "esES"):
            recipe_es[r["ID"]] = r["Name"]

    # ------------------------------------------------ fuentes: vendedores (con oro)
    side_of = {}
    for r in q("SELECT ID, FactionGroup FROM factiontemplate_dbc"):
        g = r["FactionGroup"]
        side_of[r["ID"]] = "A" if (g & 2) else ("H" if (g & 4) else "")
    vendor_faction = {r["entry"]: r["faction"] for r in q("SELECT entry,faction FROM creature_template")}
    vendor_map = {}
    for r in q(f"SELECT id1, map FROM creature WHERE map IN ({wmaps}) AND id1>0"):
        vendor_map.setdefault(r["id1"], WORLD_MAPS[r["map"]])

    nv = 0
    for r in q("SELECT entry, item FROM npc_vendor WHERE ExtendedCost = 0"):
        iid = r["item"]
        if iid not in items:
            continue
        npc = r["entry"]
        side = side_of.get(vendor_faction.get(npc, 0), "")
        item_src[iid].append(("V", npc, vendor_map.get(npc, 4), side))
        nv += 1
    print("filas de vendedor relevantes:", nv)

    # ------------------------------------------------ filtro final de items con fuente
    final = {}
    for iid, it in items.items():
        srcs = item_src.get(iid)
        if not srcs:
            continue
        # nivel efectivo del item
        rl = it["rl"]
        if rl == 0:
            cands = []
            for s in srcs:
                if s[0] == "Q":
                    cands.append(s[2])
                elif s[0] == "D":
                    cands.append(DUNGEONS[s[1]][2])
                elif s[0] == "W":
                    cands.append(s[4])
                elif s[0] == "WG":
                    cands.append(s[4])
                elif s[0] == "M":
                    cands.append(s[3])
            rl = min(cands) if cands else 1
            if it["il"] <= 80:   # solo vanilla: ilvl ~ nivel + 12
                rl = max(rl, it["il"] - 12)
        it["rl_eff"] = min(80, max(1, rl))

        # compactar: 3 misiones (menor nivel), 3 mazmorras y 3 mundo (mayor prob.), 2 vendedores
        out = sorted([s for s in srcs if s[0] == "Q"], key=lambda s: s[2])[:3]
        # mazmorras: el mejor jefe de CADA mazmorra, hasta 4 mazmorras
        ds = {}
        for s in srcs:
            if s[0] == "D":
                if s[1] not in ds or s[3] > ds[s[1]][3]:
                    ds[s[1]] = s
        out += sorted(ds.values(), key=lambda s: -s[3])[:4]
        # mundo: lo generico, mas el mejor mob de CADA zona (hasta 6 zonas).
        # Guardar por zona es lo que hace util el filtro de zona.
        out += sorted([s for s in srcs if s[0] == "WG"], key=lambda s: -s[3])[:2]
        wz = {}
        for s in srcs:
            if s[0] != "W":
                continue
            z = zone_of(s[1]) or ("npc%d" % s[1])
            if z not in wz or s[3] > wz[z][3]:
                wz[z] = s
        out += sorted(wz.values(), key=lambda s: -s[3])[:6]
        # mobs sin spawn: los 2 de mayor probabilidad (no tienen zona)
        ms = {}
        for s in srcs:
            if s[0] == "M" and (s[1] not in ms or s[2] > ms[s[1]][2]):
                ms[s[1]] = s
        out += sorted(ms.values(), key=lambda s: -s[2])[:2]
        # cofres: el mejor de cada zona, hasta 4
        cz = {}
        for s in srcs:
            if s[0] != "C":
                continue
            z = zone_of(-s[1]) or ("obj%d" % s[1])
            if z not in cz or s[3] > cz[z][3]:
                cz[z] = s
        out += sorted(cz.values(), key=lambda s: -s[3])[:4]
        # profesion: la receta de menor nivel de habilidad
        ps = sorted([s for s in srcs if s[0] == "P"], key=lambda s: s[3])
        out += ps[:1]
        vs = {}
        for s in srcs:
            if s[0] == "V" and s[1] not in vs:
                vs[s[1]] = s
        # preferir un vendedor de cada bando
        vlist = list(vs.values())
        pick, seen_side = [], set()
        for s in sorted(vlist, key=lambda s: (s[3] == "", s[1])):
            if s[3] not in seen_side or len(pick) < 2:
                pick.append(s); seen_side.add(s[3])
            if len(pick) >= 2:
                break
        out += pick
        it["src"] = out
        final[iid] = it
    print("items con fuente:", len(final))
    kinds = defaultdict(int)
    for it in final.values():
        for s in it["src"]:
            kinds[s[0]] += 1
    print("fuentes por tipo:", dict(kinds))

    # ------------------------------------------------ npcs usados
    npcs_used = set()
    quests_used = set()
    recipes_kept = set()
    for it in final.values():
        for s in it["src"]:
            if s[0] == "D":
                npcs_used.add(s[2])
            elif s[0] == "W":
                npcs_used.add(s[1])
            elif s[0] == "V":
                npcs_used.add(s[1])
            elif s[0] == "M":
                npcs_used.add(s[1])
            elif s[0] == "C":
                npcs_used.add(-s[1])      # clave negativa = objeto, no criatura
            elif s[0] == "P":
                recipes_kept.add(s[1])
            elif s[0] == "Q":
                quests_used.add(s[1])
    # subir por la cadena de misiones previas (hasta 8 pasos)
    pending = list(quests_used)
    seen_chain = set(pending)
    steps = 0
    while pending and steps < 8:
        nxt = []
        for qid in pending:
            d = quests_out.get(qid)
            pv = d and d["prev"] or 0
            if pv and pv in quests_out and pv not in seen_chain:
                seen_chain.add(pv); nxt.append(pv)
        pending = nxt
        steps += 1
    quests_used = seen_chain

    for qid in quests_used:
        for key in ("giver", "ender"):
            n = quests_out[qid][key]
            if n:
                npcs_used.add(n)

    # ------------------------------------------------ pines en el mapa
    # Las zonas ya se calcularon arriba (hacen falta para compactar); aca solo
    # se recogen las de los npcs y objetos que quedaron en los datos.
    pins = {}
    for n in npcs_used:
        p = pin_of(n)
        if p:
            pins[n] = p
    print(f"pines calculados: {len(pins)} de {len(npcs_used)} npcs/objetos")

    # ------------------------------------------------ escribir archivos Lua
    os.makedirs(outdir, exist_ok=True)

    def item_lua(it):
        stats = ",".join(str(x) for x in it["st"])
        srcs = []
        for s in it["src"]:
            if s[0] == "Q":
                srcs.append("{1,%d}" % s[1])
            elif s[0] == "D":
                srcs.append("{2,%d,%d,%.0f,%d}" % (s[1], s[2], s[3] * 1000, s[4]))
            elif s[0] == "W":
                srcs.append("{3,%d,%d,%.0f,%d,%d}" % (s[1], s[2], s[3] * 1000, s[4], s[5]))
            elif s[0] == "WG":
                srcs.append("{4,%d,%d,%.0f,%d,%d}" % (s[1], s[2], s[3] * 1000, s[4], s[5]))
            elif s[0] == "V":
                srcs.append('{5,%d,%d,"%s"}' % (s[1], s[2], s[3]))
            elif s[0] == "C":
                srcs.append("{6,%d,%d,%.0f}" % (s[1], s[2], s[3] * 1000))
            elif s[0] == "P":
                srcs.append("{7,%d,%d,%d}" % (s[1], s[2], s[3]))
            elif s[0] == "M":
                srcs.append("{8,%d,%.0f,%d,%d}" % (s[1], s[2] * 1000, s[3], s[4]))
        # l,q,inv,cls,sub,armor,dps,spd,usable,aclass,arace,random,boe,rep,reprank,{stats},{src}
        return "[%d]={%d,%d,%d,%d,%d,%d,%s,%s,%d,%d,%d,%d,%d,%d,%d,{%s},{%s}}" % (
            it["id"], it["rl_eff"], it["q"], it["inv"], it["cls"], it["sub"], it["armor"],
            it["dps"], it["spd"], it["u"], it["ac"], it["ar"], it["rnd"], it["boe"],
            it["rep"], it["reprank"], stats, ",".join(srcs))

    ids = sorted(final)
    chunk = 1200
    nfiles = 0
    for i in range(0, len(ids), chunk):
        nfiles += 1
        with open(os.path.join(outdir, f"Data_Items_{nfiles:02d}.lua"), "w", encoding="utf-8") as f:
            f.write("-- Generado automáticamente (build_data.py). No editar a mano.\n")
            f.write("local LBIS = LevelingBiS\nLBIS.AddItems({\n")
            for iid in ids[i:i + chunk]:
                f.write(item_lua(final[iid]) + ",\n")
            f.write("})\n")

    with open(os.path.join(outdir, "Data_Meta.lua"), "w", encoding="utf-8") as f:
        f.write("-- Generado automáticamente (build_data.py). No editar a mano.\n")
        f.write("local LBIS = LevelingBiS\n")
        f.write("LBIS.dungeons = {\n")
        for m, (en, es, lo, hi) in DUNGEONS.items():
            f.write(f"[{m}]={{{lua_str(en)},{lua_str(es)},{lo},{hi}}},\n")
        f.write("}\nLBIS.zones = {\n")
        for z, (en, es) in ZONES.items():
            f.write(f"[{z}]={{{lua_str(en)},{lua_str(es)}}},\n")
        f.write("}\nLBIS.continents = {\n")
        for c, (en, es) in CONTINENTS.items():
            f.write(f"[{c}]={{{lua_str(en)},{lua_str(es)}}},\n")
        f.write("}\nLBIS.factions = {\n")
        for fid, (en, es) in sorted(FACTIONS.items()):
            f.write(f"[{fid}]={{{lua_str(en)},{lua_str(es)}}},\n")
        f.write("}\nLBIS.zoneSide = {\n")
        for z, sd in ZONE_SIDE.items():
            f.write(f'[{z}]="{sd}",\n')
        f.write("}\nLBIS.dungeonZone = {\n")
        for m, z in sorted(DUNGEON_ZONE.items()):
            f.write(f"[{m}]={z},\n")
        f.write("}\nLBIS.zoneFile = {\n")
        for a in sorted(area_file):
            if a in ZONES:
                nm, ct = area_file[a]
                f.write(f"[{a}]={{{lua_str(nm)},{ct}}},\n")
        f.write("}\nLBIS.npcPins = {\n")
        for n in sorted(pins):
            nm, mx, my = pins[n]
            f.write(f"[{n}]={{{lua_str(nm)},{mx},{my}}},\n")
        f.write("}\nLBIS.npcs = {\n")
        for n in sorted(npcs_used):
            if n < 0:                       # objeto del mundo (cofre)
                en = go_tpl.get(-n, (0, 0, ""))[2]
                es = go_es.get(-n, "")
                if es == en:
                    es = ""
            else:
                en = npc_en.get(n, "")
                es = npc_es.get(n, "")
                if es == en:
                    es = ""
            f.write(f"[{n}]={{{lua_str(en)},{lua_str(es)}}},\n")
        f.write("}\nLBIS.recipes = {\n")
        for re_id in sorted(recipes_kept):
            en = recipes_used.get(re_id, "")
            es = recipe_es.get(re_id, "")
            if es == en:
                es = ""
            f.write(f"[{re_id}]={{{lua_str(en)},{lua_str(es)}}},\n")
        f.write("}\nLBIS.skills = {\n")
        for sid, (en, es) in sorted(SKILLS.items()):
            f.write(f"[{sid}]={{{lua_str(en)},{lua_str(es)}}},\n")
        f.write("}\n")

    nq = 0
    with open(os.path.join(outdir, "Data_Quests.lua"), "w", encoding="utf-8") as f:
        f.write("-- Generado automáticamente (build_data.py). No editar a mano.\n")
        f.write("local LBIS = LevelingBiS\nLBIS.quests = {\n")
        for qid in sorted(quests_used):
            d = quests_out[qid]
            es = d["e"] if d["e"] != d["n"] else ""
            f.write("[%d]={%s,%s,%d,%d,%d,%d,%d,%d,%s,%d,%d},\n" % (
                qid, lua_str(d["n"]), lua_str(es), d["min"], d["lvl"], d["zone"], d["races"],
                d["giver"], d["qcls"], lua_str(d["obj"]), d["ender"], d["prev"]))
            nq += 1
        f.write("}\n")
    print(f"escritos: {nfiles} archivos de items, {nq} quests, {len(npcs_used)} npcs")

    # ------------------------------------------------ sincronizar el .toc
    # El numero de archivos de items cambia con los datos; que lo escriba el
    # build evita que el .toc quede corto y falten items sin que se note.
    toc_path = os.path.join(outdir, "LevelingBiS.toc")
    if os.path.exists(toc_path):
        with open(toc_path, encoding="utf-8") as f:
            lines = [l.rstrip("\n") for l in f]
        head = [l for l in lines if not l.startswith("Data_Items_")]
        try:
            at = next(i for i, l in enumerate(head) if l == "Data_Quests.lua") + 1
        except StopIteration:
            at = len(head)
        body = [f"Data_Items_{i:02d}.lua" for i in range(1, nfiles + 1)]
        out_lines = head[:at] + body + head[at:]
        with open(toc_path, "w", encoding="utf-8") as f:
            f.write("\n".join(out_lines).rstrip("\n") + "\n")
        print(f"toc sincronizado: {nfiles} archivos de items")
    # limpiar sobrantes de un build anterior mas grande
    extra = nfiles + 1
    while os.path.exists(os.path.join(outdir, f"Data_Items_{extra:02d}.lua")):
        os.remove(os.path.join(outdir, f"Data_Items_{extra:02d}.lua"))
        print(f"borrado sobrante Data_Items_{extra:02d}.lua")
        extra += 1

    # resumen por nivel
    by_lvl = defaultdict(int)
    for it in final.values():
        by_lvl[it["rl_eff"] // 10 * 10] += 1
    print("items por banda de nivel:", dict(sorted(by_lvl.items())))


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
