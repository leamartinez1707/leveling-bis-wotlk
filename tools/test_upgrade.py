#!/usr/bin/env python3
"""Prueba de instalacion limpia y de actualizacion desde 0.8.2.

Carga el addon en un estado Lua nuevo, con las opciones guardadas que tendria
alguien que viene de la version anterior, y dispara ADDON_LOADED de verdad en
vez de copiar los defaults a mano como hace test_addon.py. Asi se verifica el
camino real: Core.lua tiene que rellenar las claves nuevas.
"""
import sys

addon = sys.argv[1] if len(sys.argv) > 1 else "/home/claude/out/LevelingBiS"

# Las claves que existian en 0.8.2, con valores cambiados por el usuario para
# que se note si algo las pisa.
DB_0_8_2 = """
LevelingBiSDB = {
  levelOverride = 42, classOverride = "PALADIN", raceOverride = "Dwarf",
  specAuto = false, spec = "PALADIN_RET", weaponMode = "1H_SHIELD",
  lookahead = 7, minChance = 9,
  useQuests = true, useDungeons = false, useWorld = true, useVendor = true,
  dungeonSlack = 2, topN = 6, onlyUpgrades = true,
  collapsed = { W = true }, weights = { PALADIN_RET = { [3] = 0.77 } },
  questHint = false, tooltip = true, minimap = true, minimapAngle = 130,
  scale = 1.2, width = 1100, height = 700, autoCompare = false,
  showDetail = true, wish = { ["Pal-UltimoWow"] = { CHEST = { id = 10763, kind = "D" } } },
  wishShown = true, wishCompact = true, wishMin = false,
  armorFilter = "pref", bagTags = false, hideDoneQuests = false,
  minQuality = 3, zoneFilter = "Tanaris", showPins = false, useZoneFilter = true,
}
"""


def run(label, seed_db):
    """Carga todo de cero y devuelve el informe de ese escenario."""
    import lupa.lua51 as lupa
    lua = lupa.LuaRuntime(unpack_returned_tuples=True)

    src = open("/home/claude/lbis-build/test_addon.py", encoding="utf-8").read()
    stubs = src.split("STUBS = ", 1)[1]
    stubs = stubs.split("'''", 2)[1]
    lua.execute(stubs)
    lua.execute("LEVEL = 42; CLASS = 'PALADIN'; RACE = 'Dwarf'; TALENTS = {0,0,0}")

    toc = [l.strip() for l in open(f"{addon}/LevelingBiS.toc", encoding="utf-8")
           if l.strip().endswith(".lua")]
    for fn in toc:
        lua.execute(f'LBIS_FILE = "{fn}"')
        chunk = open(f"{addon}/{fn}", encoding="utf-8").read()
        lua.eval("function(src, name) return assert(loadstring(src, name))() end")(chunk, fn)

    # el estado guardado del escenario, ANTES de que corra el loader
    lua.execute(seed_db)
    n = lua.eval("FIRE_EVENT('ADDON_LOADED', 'LevelingBiS')")

    out = [f"--- {label} ---",
           f"marcos que atendieron ADDON_LOADED: {n}"]

    # claves nuevas rellenadas
    missing = lua.eval("""(function()
      local faltan = {}
      for k in pairs(LevelingBiS.defaults) do
        if LevelingBiSDB[k] == nil then faltan[#faltan+1] = k end
      end
      table.sort(faltan)
      return table.concat(faltan, " ")
    end)()""")
    out.append(f"claves de defaults sin rellenar: '{missing}' (debe estar vacio)")

    # valores del usuario respetados
    kept = lua.eval("""(function()
      local db = LevelingBiSDB
      return string.format("nivel=%s minChance=%s mazmorras=%s escala=%s calidad=%s",
        tostring(db.levelOverride), tostring(db.minChance), tostring(db.useDungeons),
        tostring(db.scale), tostring(db.minQuality))
    end)()""")
    out.append("lo que el usuario habia puesto: " + kept)

    newk = lua.eval("""(function()
      local db = LevelingBiSDB
      return string.format("probMundo=%s cofres=%s prof=%s mobs=%s misProf=%s vistoAyuda=%s",
        tostring(db.minChanceWorld), tostring(db.useChests), tostring(db.useProf),
        tostring(db.useMobs), tostring(db.onlyMyProf), tostring(db.seenHelp))
    end)()""")
    out.append("claves nuevas: " + newk)

    # abrir la ventana y recorrer todo, que es donde reventaria
    steps = [
        ("abrir ventana", "LevelingBiS.UI:Toggle()"),
        ("refrescar", "LevelingBiS.UI:Refresh()"),
        ("panel de ayuda", "LevelingBiS.UI:ToggleHelp()"),
        ("lista de deseos", "LevelingBiS.UI:RefreshWish()"),
        ("pines", "LevelingBiS.UI:UpdatePins()"),
        ("panel de pesos", "LevelingBiS.UI:ToggleWeights()"),
    ]
    for name, code in steps:
        r = lua.eval("""function(c)
              local ok, err = pcall(assert(loadstring(c)))
              if ok then return "OK" end
              return "ERROR " .. tostring(err)
            end""")(code)
        out.append(f"  {name}: {r}")

    # recorrer todos los slots con todas las fuentes encendidas
    res = lua.eval("""function()
      local LBIS = LevelingBiS
      local ctx = LBIS:GetContext()
      local tot, err = 0, nil
      for _, slot in ipairs(LBIS.SLOT_ORDER) do
        local ok, r = pcall(function() return LBIS:RankBySource(slot, ctx) end)
        if not ok then err = r; break end
        for _, k in ipairs(LBIS.SRC_ORDER) do tot = tot + ((r and r[k]) and #r[k] or 0) end
      end
      if err then return "ERROR " .. tostring(err) end
      return "recorrido de slots: OK, " .. tot .. " filas"
    end""")()
    out.append("  " + res)

    errs = lua.eval("""(function()
      local n = 0
      for _, m in ipairs(PRINTED or {}) do
        if tostring(m):find("rror") then n = n + 1 end
      end
      return n
    end)()""")
    out.append(f"  mensajes con 'error' en el chat: {errs} (debe ser 0)")
    return "\n".join(out)


print(run("instalacion limpia (sin opciones guardadas)", "LevelingBiSDB = nil"))
print()
print(run("actualizacion desde 0.8.2", DB_0_8_2))
