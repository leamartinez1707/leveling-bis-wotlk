#!/usr/bin/env python3
"""Prueba el addon en Lua 5.1 con una API de WoW simulada.

Uso: python3 -I test_addon.py <carpeta del addon>
"""
import sys
import lupa.lua51 as lupa

addon = sys.argv[1]
lua = lupa.LuaRuntime(unpack_returned_tuples=True)

STUBS = r'''
PRINTED = {}
ERRORS = {}
local NUMGET = { GetStringWidth = 40, GetWidth = 100, GetHeight = 20, GetTextWidth = 40,
                 GetStringHeight = 12, GetAlpha = 1, GetNumPoints = 1 }
local function stubObj(kind)
  local o = {}
  setmetatable(o, { __index = function(t, k)
      local n = NUMGET[k]
      if n then return function() return n end end
      if k == "GetText" then return function(self) return rawget(self, "__text") or "" end end
      if k == "SetText" then return function(self, v) rawset(self, "__text", v) end end
      if type(k) == "string" and k:match("^%u") then return function(self, ...) return self end end
      return nil
  end })
  return o
end
ALL_FRAMES = {}
function CreateFrame(kind, name, parent, tpl)
  local f = {}
  local scripts, props = {}, {}
  setmetatable(f, { __index = function(t, k)
      if type(k) == "string" and k:match("^%u") then return function(self, ...) return self end end
      return nil
  end })
  rawset(f, "__kind", kind); rawset(f, "__name", name); rawset(f, "__tpl", tpl)
  rawset(f, "SetScript", function(self, ev, fn) scripts[ev] = fn end)
  rawset(f, "GetScript", function(self, ev) return scripts[ev] end)
  rawset(f, "HookScript", function(self, ev, fn) scripts["hook_" .. ev] = fn end)
  rawset(f, "RunScript", function(self, ev, ...) if scripts[ev] then return scripts[ev](self, ...) end end)
  rawset(f, "RegisterEvent", function(self, ev)
      local e = rawget(self, "__events") or {}; rawset(self, "__events", e); e[ev] = true end)
  rawset(f, "CreateFontString", function() return stubObj("fs") end)
  rawset(f, "CreateTexture", function() return stubObj("tex") end)
  rawset(f, "IsShown", function(self) return rawget(self, "__shown") and true or false end)
  rawset(f, "Show", function(self) rawset(self, "__shown", true) end)
  rawset(f, "Hide", function(self) rawset(self, "__shown", false) end)
  rawset(f, "SetText", function(self, t) rawset(self, "__text", t) end)
  rawset(f, "GetText", function(self) return rawget(self, "__text") or "" end)
  rawset(f, "GetStringWidth", function() return 40 end)
  rawset(f, "SetWidth", function(self, v) rawset(self, "__w", v) end)
  rawset(f, "SetHeight", function(self, v) rawset(self, "__h", v) end)
  rawset(f, "GetWidth", function(self) return rawget(self, "__w") or 100 end)
  rawset(f, "GetHeight", function(self) return rawget(self, "__h") or 20 end)
  rawset(f, "NumLines", function() return 0 end)
  rawset(f, "GetItem", function() return nil end)
  rawset(f, "GetChecked", function() return true end)
  rawset(f, "GetFrameLevel", function() return 1 end)
  rawset(f, "GetParent", function() return parent end)
  rawset(f, "GetPoint", function() return "CENTER", nil, "CENTER", 0, 0 end)
  rawset(f, "GetCenter", function() return 100, 100 end)
  rawset(f, "GetEffectiveScale", function() return 1 end)
  if name then _G[name] = f end
  ALL_FRAMES[#ALL_FRAMES + 1] = f
  return f
end
function FIRE_EVENT(ev, ...)
  local n = 0
  for _, f in ipairs(ALL_FRAMES) do
    local e = rawget(f, "__events")
    if e and e[ev] then
      local fn = f:GetScript("OnEvent")
      if fn then fn(f, ev, ...); n = n + 1 end
    end
  end
  return n
end
_G.UIParent = CreateFrame("Frame")
_G.Minimap = CreateFrame("Frame", "Minimap")
_G.DEFAULT_CHAT_FRAME = { AddMessage = function(_, m) PRINTED[#PRINTED + 1] = m end }
_G.UISpecialFrames = {}
_G.tinsert = table.insert
GameTooltip = CreateFrame("GameTooltip", "GameTooltip")
ItemRefTooltip = CreateFrame("GameTooltip", "ItemRefTooltip")
function GetLocale() return "esES" end
function UnitClass() return "x", CLASS end
function UnitRace() return "x", RACE end
function UnitLevel() return LEVEL end
function GetNumTalentTabs() return 3 end
function GetTalentTabInfo(i) return "t", "tex", TALENTS[i] or 0 end
function GetInventoryItemLink() return nil end
function GetInventoryItemTexture() return nil end
function GetInventoryItemID(unit, slot) return EQUIPPED_ID and EQUIPPED_ID[slot] or nil end
function GetRealmName() return "UltimoWow" end
function hooksecurefunc(n, fn) HOOKS = HOOKS or {}; HOOKS[n] = fn end
function GetQuestsCompleted(t) for _, id in ipairs(DONE_QUESTS or {}) do t[id] = true end end
-- profesiones del personaje simulado: SKILLS = { {nombre, rango, max}, ... }
function GetNumSkillLines() return SKILLS and #SKILLS or 0 end
function GetSkillLineInfo(i)
    local s = SKILLS and SKILLS[i]
    if not s then return nil end
    return s[1], false, true, s[2], 0, 0, s[3]
end
function GetContainerItemLink(b, s) return BAG_LINK end
function GetMerchantItemLink(i) return nil end
function GetLootSlotLink(i) return nil end
MERCHANT_ITEMS_PER_PAGE = 10
LOOTFRAME_NUMBUTTONS = 4
ContainerFrame_Update = function() end
QuestInfo_Display = function() end
MerchantFrame_UpdateMerchantInfo = function() end
LootFrame_Update = function() end
MerchantFrame = CreateFrame("Frame", "MerchantFrame")
LootFrame = CreateFrame("Frame", "LootFrame")
function UnitName() return "Pepe" end
function GetItemInfo(id) return nil end
function GetItemStats() return nil end
function IsModifiedClick() return false end
function IsEquippedItem() return false end
function GetCursorPosition() return 0, 0 end
function CloseDropDownMenus() end
function GameTooltip_ShowCompareItem() CMP_CALLS = (CMP_CALLS or 0) + 1 end
function GetMapContinents() return "Reinos del Este", "Kalimdor", "Terrallende", "Rasganorte" end
function GetMapZones(c)
  if c == 1 then return "Bosque del Ocaso", "Los Humedales", "Dun Morogh", "Bosque de Elwynn" end
  if c == 2 then return "Vallefresno", "Los Baldíos", "Mulgore" end
  return "Zona"
end
function SetMapZoom(c, z) MAPZOOM = { c, z } end
function ShowUIPanel(f) end
WorldMapFrame = CreateFrame("Frame", "WorldMapFrame")
WorldMapButton = CreateFrame("Frame", "WorldMapButton")
WorldMapButton:SetWidth(1002); WorldMapButton:SetHeight(668)
function GetMapInfo() return CUR_MAPFILE end
function GetRealZoneText() return CUR_ZONE end
function EasyMenu(menu, frame, anchor, x, y, kind) LAST_MENU = menu end
function ChatEdit_InsertLink() end
function GetNumQuestChoices() return 0 end
function GetQuestItemLink() return nil end
DPS_TEMPLATE = "(%s damage per second)"
ARMOR_TEMPLATE = "%s Armor"
SlashCmdList = {}

-- API de dropdowns: guardamos el builder para poder ejecutarlo en las pruebas
DD_BUILDERS = {}
DD_ENTRIES = {}
function UIDropDownMenu_SetWidth(f, w) end
function UIDropDownMenu_Initialize(f, fn) DD_BUILDERS[rawget(f, "__name") or tostring(f)] = fn end
function UIDropDownMenu_SetText(f, t) rawset(f, "__text", t) end
function UIDropDownMenu_CreateInfo() return {} end
function UIDropDownMenu_AddButton(info) DD_ENTRIES[#DD_ENTRIES + 1] = info end

-- FauxScrollFrame
SCROLL_STATE = {}
function FauxScrollFrame_Update(f, n, disp, h) SCROLL_STATE.n = n; SCROLL_STATE.disp = disp end
function FauxScrollFrame_GetOffset(f) return SCROLL_STATE.offset or 0 end
function FauxScrollFrame_OnVerticalScroll(f, off, h, fn) SCROLL_STATE.offset = math.floor(off / h); fn() end

if not bit then
  bit = { band = function(a, b)
    a = a % 4294967296; b = b % 4294967296
    local r, p = 0, 1
    while a > 0 and b > 0 do
      if a % 2 == 1 and b % 2 == 1 then r = r + p end
      a = math.floor(a / 2); b = math.floor(b / 2); p = p * 2
    end
    return r end }
end
'''

lua.execute(STUBS)
g = lua.globals()

toc = [l.strip() for l in open(f"{addon}/LevelingBiS.toc", encoding="utf-8") if l.strip() and not l.startswith("##")]
load = lua.eval('function(src, name) local f, e = loadstring(src, name); if not f then error(e) end return f("LevelingBiS") end')
for fn in toc:
    load(open(f"{addon}/{fn}", encoding="utf-8").read(), fn)
print("archivos cargados:", len(toc))

lua.execute('''
LevelingBiSDB = {}
local LBIS = LevelingBiS
local function cp(d, s) for k, v in pairs(s) do
  if d[k] == nil then if type(v) == "table" then d[k] = {}; cp(d[k], v) else d[k] = v end end end end
cp(LevelingBiSDB, LBIS.defaults)
LBIS.db = LevelingBiSDB
''')
n_items = lua.eval("(function() local n = 0 for _ in pairs(LevelingBiS.items) do n = n + 1 end return n end)()")
print("items cargados en Lua:", n_items)


def reset_db():
    """Vuelve la base de opciones a los valores por defecto del addon.
    Sin esto, un bloque de pruebas hereda los filtros que dejo el anterior."""
    lua.execute("""
      local LBIS = LevelingBiS
      for k in pairs(LBIS.db) do LBIS.db[k] = nil end
      local function cp(d, s) for k, v in pairs(s) do
        if d[k] == nil then if type(v) == "table" then d[k] = {}; cp(d[k], v) else d[k] = v end end end end
      cp(LBIS.db, LBIS.defaults)
      LBIS.activeZone = nil
      LBIS.slotIndex = nil
      LBIS:ClearSkillCache()
    """)


def setctx(class_, race, level, talents=(0, 0, 0), **kw):
    g.CLASS = class_; g.RACE = race; g.LEVEL = level
    g.TALENTS = lua.table_from(list(talents))
    parts = ["LevelingBiS.slotIndex = nil"]
    defaults = dict(levelOverride="nil", classOverride="nil", raceOverride="nil", weaponMode="nil",
                    specAuto="true", spec="nil", lookahead=3, minChance=3, onlyUpgrades="false",
                    useQuests="true", useDungeons="true", useWorld="true", useVendor="true", topN=4)
    defaults.update({k: (f'"{v}"' if isinstance(v, str) else str(v).lower() if isinstance(v, bool) else v)
                     for k, v in kw.items()})
    for k, v in defaults.items():
        parts.append(f"LevelingBiS.db.{k} = {v}")
    lua.execute("\n".join(parts))


def report(title):
    print(lua.eval('''
    function(title)
      local LBIS = LevelingBiS
      local ctx = LBIS:GetContext()
      local out = { string.format("== %s | %s %s %s n%d modo=%s ==", title, ctx.class, ctx.race,
          ctx.spec.key, ctx.level, ctx.mode) }
      for _, slot in ipairs(LBIS:VisibleSlots(ctx)) do
        local sec, cnt, cur = LBIS:RankBySource(slot, ctx)
        local bits = {}
        for _, k in ipairs(LBIS.SRC_ORDER) do
          if cnt[k] > 0 then bits[#bits+1] = string.format("%s=%d", k, cnt[k]) end
        end
        local b = LBIS:SlotSummary(slot, ctx)
        out[#out+1] = string.format("  %-9s %-22s  best=%s", slot, table.concat(bits, " "),
          b and string.format("%d L%d %.1f %s", b.id, b.avail, b.score, b.kind) or "-")
      end
      return table.concat(out, "\\n")
    end''')(title))


setctx("WARRIOR", "Human", 24)
report("guerrero humano 24")
setctx("PALADIN", "BloodElf", 40, spec="RET", specAuto=False)
report("paladin elfo sangre 40 ret")

# la interfaz completa
lua.execute('''
local LBIS = LevelingBiS
LBIS.UI:Build()
LevelingBiSFrame:Show()
LBIS.UI:Refresh()
''')
print("UI Build + Refresh: OK")

# cada dropdown: ejecutar su builder
nb = lua.eval('''
function()
  local n, names = 0, {}
  for name, fn in pairs(DD_BUILDERS) do
    DD_ENTRIES = {}
    fn(_G[name], 1)
    n = n + 1
    names[#names+1] = string.format("%s(%d)", name, #DD_ENTRIES)
  end
  return table.concat(names, " ") .. "  total=" .. n
end''')()
print("dropdowns:", nb)

# recorrer todos los slots y todas las secciones, con scroll
lua.eval('''
function()
  local LBIS = LevelingBiS
  for _, slot in ipairs(LBIS.SLOT_ORDER) do
    LevelingBiSFrame.slotName = slot
    LBIS.UI:Refresh()
    for off = 0, 2 do SCROLL_STATE.offset = off * 6; LBIS.UI:UpdateList() end
    -- seleccionar la primera fila de item y abrir su detalle
    for _, d in ipairs(LBIS.UI.list or {}) do
      if d.entry then LBIS.UI.selected = d.entry; LBIS.UI:UpdateList(); LBIS.UI:UpdateDetail(); break end
    end
  end
  SCROLL_STATE.offset = 0
end''')()
print("recorrido de slots + scroll: OK")

# plegar/desplegar secciones y apagar fuentes
lua.eval('''
function()
  local LBIS = LevelingBiS
  for _, k in ipairs(LBIS.SRC_ORDER) do
    LBIS.db.collapsed[k] = true; LBIS.UI:Refresh()
    LBIS.db.collapsed[k] = nil; LBIS.UI:Refresh()
  end
  LBIS.db.useQuests = false; LBIS.db.useDungeons = false; LBIS.db.useWorld = false; LBIS.db.useVendor = false
  LBIS.UI:Refresh()
  LBIS.db.useQuests = true; LBIS.db.useDungeons = true; LBIS.db.useWorld = true; LBIS.db.useVendor = true
  LBIS.db.onlyUpgrades = true; LBIS.UI:Refresh(); LBIS.db.onlyUpgrades = false
  LBIS.UI:ToggleWeights(); LBIS.UI:RefreshWeights()
end''')()
print("secciones, filtros y panel de pesos: OK")

# comandos
for c in ("", "ayuda", "nivel 30", "adelante 7", "spec prot", "modo dw", "prob 10",
          "mundo", "vendedor", "mejoras", "escala 0.9", "peso str 1.5", "reset", "minimapa"):
    lua.execute(f'SlashCmdList["LEVELINGBIS"]("{c}")')
print("comandos: OK")

# escenario nivel 20 +N
setctx("WARRIOR", "Orc", 20, spec="ARMS", specAuto=False)
print(lua.eval('''
function()
  local LBIS = LevelingBiS
  local out = {}
  for _, look in ipairs({0, 5, 10}) do
    LBIS.db.lookahead = look
    local ctx = LBIS:GetContext()
    local now, soon, bad, mx = 0, 0, 0, 0
    for _, slot in ipairs(LBIS:VisibleSlots(ctx)) do
      local sec = LBIS:RankBySource(slot, ctx)
      for _, k in ipairs(LBIS.SRC_ORDER) do
        for _, e in ipairs(sec[k]) do
          if e.soon then soon = soon + 1 else now = now + 1 end
          if e.avail > 20 + look then bad = bad + 1 end
          if e.avail > mx then mx = e.avail end
        end
      end
    end
    out[#out+1] = string.format("+%2d: ahora=%4d proximos=%4d maxNivel=%d violaciones=%d", look, now, soon, mx, bad)
  end
  return table.concat(out, "\\n")
end''')())

# comparar un item contra lo equipado
lua.execute('''
function GetItemInfo(x)
  local id = tostring(x):match("item:(%d+)") or tostring(x)
  return "Item " .. id, "|cff1eff00|Hitem:" .. id .. "|h[Item " .. id .. "]|h|r", 2, 20, 18,
         "Armor", "Plate", 1, "INVTYPE_CHEST", "Interface\\\\Icons\\\\INV_Chest"
end
local stats = { ["Hitem:1|h"] = { ITEM_MOD_STRENGTH_SHORT = 20, ITEM_MOD_STAMINA_SHORT = 10, RESISTANCE0_NAME = 300 },
                ["Hitem:2|h"] = { ITEM_MOD_STRENGTH_SHORT = 5, ITEM_MOD_STAMINA_SHORT = 5, RESISTANCE0_NAME = 100 } }
function GetItemStats(link) for k, v in pairs(stats) do if link:find(k, 1, true) then return v end end end
function GetInventoryItemLink(unit, slot) if slot == 5 then return "|cffffffff|Hitem:2|h[Old]|h|r" end end
function GetInventoryItemTexture() return "Interface\\\\Icons\\\\INV_Chest" end
''')
print("CompareLink:", lua.eval('''
function()
  local c = LevelingBiS:CompareLink("|cffffffff|Hitem:1|h[New]|h|r")
  return string.format("slot=%s nuevo=%.1f actual=%.1f gain=%.0f%%", c.slot, c.score, c.cur, c.gain)
end''')())

# refresco con items ya cacheados (nombres reales)
lua.eval('function() LevelingBiS.UI:Refresh(); LevelingBiS.UI:UpdateList() end')()
print("refresco con items cacheados: OK")
print("mensajes de chat:", len(list(g.PRINTED.values())))


print("\n===== redimensionado, detalle y mapa =====")
setctx("WARRIOR", "Human", 24, lookahead=5)
lua.execute('LevelingBiSFrame:Show()')   # el comando /lbis la habia ocultado
res = lua.eval('''
function()
  local LBIS = LevelingBiS
  local out = {}
  -- redimensionar
  for _, wh in ipairs({ {820, 470}, {980, 660}, {1400, 1000} }) do
    LevelingBiSFrame:SetWidth(wh[1]); LevelingBiSFrame:SetHeight(wh[2])
    LBIS.UI:Layout(); LBIS.UI:Refresh()
    out[#out+1] = string.format("%dx%d -> %d filas, nombre %dpx, origen %dpx",
      wh[1], wh[2], LBIS.UI.visible or 0, LBIS.UI.nameW or 0, LBIS.UI.srcW or 0)
  end
  -- detalle de cada tipo de fuente
  local seen = {}
  for _, slot in ipairs(LBIS:VisibleSlots(LBIS:GetContext())) do
    LevelingBiSFrame.slotName = slot
    LBIS.UI:Refresh()
    for _, d in ipairs(LBIS.UI.list or {}) do
      if d.entry and not seen[d.entry.kind] then
        seen[d.entry.kind] = true
        LBIS.UI.selected = d.entry
        LBIS.UI:UpdateDetail()
        out[#out+1] = string.format("detalle %s: %s | zona=%s", d.entry.kind,
          tostring(LevelingBiSFrame.detail.title:GetText()):sub(1, 46),
          tostring(LBIS.UI.detailZone))
      end
    end
  end
  -- apagar el panel de detalle
  LBIS.db.showDetail = false; LBIS.UI:Layout(); LBIS.UI:Refresh()
  LBIS.db.showDetail = true; LBIS.UI:Layout(); LBIS.UI:Refresh()
  out[#out+1] = "panel de detalle on/off: OK"
  -- abrir el mapa en una zona conocida
  out[#out+1] = "mapa Bosque del Ocaso: " .. tostring(LBIS:OpenZoneMap(10))
    .. "  CanOpen(10)=" .. tostring(LBIS:CanOpenZone(10))
    .. "  CanOpen(zona inexistente)=" .. tostring(LBIS:CanOpenZone(99999))
  return table.concat(out, "\\n")
end''')()
print(res)
print("llamadas a comparacion automatica:", g.CMP_CALLS or 0)
lua.eval('''function()
  LevelingBiSFrame:SetWidth(1200); LevelingBiSFrame:SetHeight(900)
  LevelingBiS.UI:Layout(); LevelingBiS.UI:Refresh()
  local n = 0
  for _, r in ipairs(LevelingBiSFrame.rows) do
    if r.itemId then n = n + 1; r:RunScript("OnEnter"); r:RunScript("OnLeave") end
  end
  HOVERED = n
end''')()
print("hover sobre", g.HOVERED, "filas con item ->", g.CMP_CALLS or 0, "comparaciones automaticas")
lua.execute('LevelingBiS.db.autoCompare = false')
before = g.CMP_CALLS or 0
lua.eval('function() for _, r in ipairs(LevelingBiSFrame.rows) do if r.itemId then r:RunScript("OnEnter") end end end')()
print("con la opcion apagada, comparaciones extra:", (g.CMP_CALLS or 0) - before)
lua.execute('LevelingBiS.db.autoCompare = true')
for c in ("comparar", "detalle", "tamano 1100 700"):
    lua.execute(f'SlashCmdList["LEVELINGBIS"]("{c}")')
print("comandos nuevos: OK")


print("\n===== lista de deseos =====")
setctx("WARRIOR", "Human", 24, lookahead=5)
lua.execute('LevelingBiSFrame:Show(); LevelingBiS.UI:Refresh()')
print(lua.eval('''
function()
  local LBIS = LevelingBiS
  local out = {}
  local ctx = LBIS:GetContext()
  -- marcar el mejor item de varios slots, usando el boton de la fila
  local marked = 0
  for _, slot in ipairs(LBIS:VisibleSlots(ctx)) do
    LevelingBiSFrame.slotName = slot
    LBIS.UI:Refresh()
    for _, r in ipairs(LevelingBiSFrame.rows) do
      if r.itemId then r.star:RunScript("OnClick"); marked = marked + 1; break end
    end
  end
  out[#out+1] = "items marcados: " .. marked .. "  en la lista: " .. LBIS:WishCount()
  -- un item por slot: marcar otro en el mismo slot lo reemplaza
  LevelingBiSFrame.slotName = "CHEST"; LBIS.UI:Refresh()
  local ids = {}
  for _, r in ipairs(LevelingBiSFrame.rows) do
    if r.itemId and #ids < 2 then ids[#ids+1] = r.itemId end
  end
  local before = LBIS:WishCount()
  for _, r in ipairs(LevelingBiSFrame.rows) do
    if r.itemId == ids[2] then r.star:RunScript("OnClick"); break end
  end
  out[#out+1] = string.format("reemplazo en CHEST: antes=%d despues=%d (debe ser igual), ahora guarda %s",
    before, LBIS:WishCount(), tostring(LBIS:GetWish()["CHEST"].id == ids[2]))
  -- el panel resuelve cada item sin filtros de nivel
  LBIS.UI:RefreshWish()
  local wl = LBIS:WishList(ctx)
  local conSrc, conMapa = 0, 0
  for _, e in ipairs(wl) do
    if e.src then conSrc = conSrc + 1 end
  end
  for _, r in ipairs(LBIS.UI.wish.rows) do
    if r:IsShown() and (r.zone or r.cont) then conMapa = conMapa + 1 end
  end
  out[#out+1] = string.format("panel: %d filas, %d con origen, %d con mapa, alto=%d",
    #wl, conSrc, conMapa, LBIS.UI.wish:GetHeight())
  -- marcar como equipado uno de ellos
  local first = wl[1]
  EQUIPPED_ID = {}
  for _, inv in ipairs(LBIS.SLOT_INV[first.slot]) do EQUIPPED_ID[inv] = first.id end
  LBIS.UI:RefreshWish()
  local e2 = LBIS:ResolveWish(first.slot, LBIS:GetWish()[first.slot], ctx)
  out[#out+1] = "item equipado detectado: " .. tostring(e2.equipped)
  EQUIPPED_ID = nil
  -- modo compacto y quitar con clic derecho
  LBIS.db.wishCompact = true; LBIS.UI:RefreshWish()
  local hC = LBIS.UI.wish:GetHeight()
  LBIS.db.wishCompact = false; LBIS.UI:RefreshWish()
  out[#out+1] = string.format("compacto=%d vs normal=%d", hC, LBIS.UI.wish:GetHeight())
  LBIS.UI.wish.rows[1]:RunScript("OnClick", "RightButton")
  out[#out+1] = "tras clic derecho quedan: " .. LBIS:WishCount()
  -- el panel sigue vivo con la ventana principal cerrada
  LevelingBiSFrame:Hide()
  LBIS.UI:RefreshWish()
  out[#out+1] = "panel visible con la ventana cerrada: " .. tostring(LBIS.UI.wish:IsShown())
  return table.concat(out, "\\n")
end''')())
lua.execute('SlashCmdList["LEVELINGBIS"]("lista")')
lua.execute('SlashCmdList["LEVELINGBIS"]("lista")')
lua.execute('SlashCmdList["LEVELINGBIS"]("limpiarlista")')
print("lista vacia tras limpiar:", lua.eval('function() LevelingBiS.UI:RefreshWish(); return LevelingBiS:WishCount() end')())


print("\n===== 0.6.0: armadura, cadena, minimizar, marcas =====")
setctx("WARRIOR", "Human", 24, lookahead=5)
lua.execute('LevelingBiSFrame:Show(); LevelingBiS.UI:Layout(); LevelingBiS.UI:Refresh()')
print(lua.eval('''
function()
  local LBIS = LevelingBiS
  local out = {}
  -- 1) filtro de armadura
  for _, mode in ipairs({"all", "pref", "plate"}) do
    LBIS.db.armorFilter = mode
    local tot, tipos = 0, {}
    for _, slot in ipairs({"HEAD","CHEST","LEGS","FEET","HANDS"}) do
      local sec = LBIS:RankBySource(slot, LBIS:GetContext())
      for _, k in ipairs(LBIS.SRC_ORDER) do
        for _, e in ipairs(sec[k]) do
          tot = tot + 1
          local it = LBIS.items[e.id]
          tipos[it[LBIS.F.SUB]] = (tipos[it[LBIS.F.SUB]] or 0) + 1
        end
      end
    end
    local parts = {}
    for sub, n in pairs(tipos) do
      local nn = LBIS.ARMOR_SUB_NAMES[sub]
      parts[#parts+1] = (nn and LBIS.L(nn[1], nn[2]) or sub) .. "=" .. n
    end
    table.sort(parts)
    out[#out+1] = string.format("armadura %-6s: %4d items  %s", mode, tot, table.concat(parts, " "))
  end
  LBIS.db.armorFilter = "pref"
  -- a nivel 45 debe preferir placas
  LBIS.db.levelOverride = 45
  local n45, placas = 0, 0
  local sec = LBIS:RankBySource("CHEST", LBIS:GetContext())
  for _, k in ipairs(LBIS.SRC_ORDER) do
    for _, e in ipairs(sec[k]) do
      n45 = n45 + 1
      if LBIS.items[e.id][LBIS.F.SUB] == 4 then placas = placas + 1 end
    end
  end
  out[#out+1] = string.format("nivel 45 pecho: %d items, %d de placa (deben coincidir)", n45, placas)
  -- transicion: a nivel 38 con +5 deben verse malla (ya usable) y placa (a los 40)
  LBIS.db.levelOverride = 38; LBIS.db.lookahead = 5
  local t = {}
  for _, k in ipairs(LBIS.SRC_ORDER) do
    for _, e in ipairs((LBIS:RankBySource("CHEST", LBIS:GetContext()))[k]) do
      t[LBIS.items[e.id][LBIS.F.SUB]] = (t[LBIS.items[e.id][LBIS.F.SUB]] or 0) + 1
    end
  end
  out[#out+1] = string.format("nivel 38 +5 pecho: malla=%d placa=%d cuero=%d tela=%d",
    t[3] or 0, t[4] or 0, t[2] or 0, t[1] or 0)
  LBIS.db.levelOverride = nil; LBIS.db.lookahead = 5
  -- 2) capas y escudos no se filtran
  local capas = 0
  for _, k in ipairs(LBIS.SRC_ORDER) do
    for _, e in ipairs((LBIS:RankBySource("BACK", LBIS:GetContext()))[k]) do capas = capas + 1 end
  end
  out[#out+1] = "capas visibles con filtro de placas activo: " .. capas
  -- 3) cadena de misiones
  LBIS.completed = nil
  local conCadena, maxLen = 0, 0
  for qid in pairs(LBIS.quests) do
    local c = LBIS:QuestChain(qid)
    if #c > 1 then conCadena = conCadena + 1; if #c > maxLen then maxLen = #c end end
  end
  out[#out+1] = string.format("misiones con cadena: %d, cadena mas larga: %d", conCadena, maxLen)
  out[#out+1] = "estado sin datos del cliente: " .. LBIS:QuestStatus(9)
  DONE_QUESTS = {}
  for qid in pairs(LBIS.quests) do
    local c = LBIS:QuestChain(qid)
    if #c >= 3 then for i = 1, #c - 1 do DONE_QUESTS[#DONE_QUESTS+1] = c[i] end
      TEST_Q = qid; break end
  end
  LBIS:RefreshCompleted()
  local p1, n1, k1 = LBIS:ChainPending(TEST_Q)
  out[#out+1] = string.format("con la cadena hecha: faltan=%d de %d pasos, dato confiable=%s", p1, n1, tostring(k1))
  DONE_QUESTS = {}
  LBIS:RefreshCompleted()
  local p2 = LBIS:ChainPending(TEST_Q)
  out[#out+1] = "sin hacer ninguna: faltan=" .. p2
  -- 4) minimizar la lista
  LBIS:GetWish()["CHEST"] = nil
  for _, sl in ipairs({"HEAD","CHEST","LEGS"}) do
    local b = LBIS:SlotSummary(sl, LBIS:GetContext())
    if b then LBIS:GetWish()[sl] = { id = b.id, kind = b.kind } end
  end
  LBIS.db.wishMin = false; LBIS.UI:RefreshWish()
  local hN = LBIS.UI.wish:GetHeight()
  LBIS.db.wishMin = true; LBIS.UI:RefreshWish()
  local hM = LBIS.UI.wish:GetHeight()
  LBIS.db.wishMin = false; LBIS.UI:RefreshWish()
  out[#out+1] = string.format("lista normal=%dpx minimizada=%dpx", hN, hM)
  -- 5) barra de filtros que baja de linea
  for _, wi in ipairs({820, 1000, 1400}) do
    LevelingBiSFrame:SetWidth(wi); LBIS.UI:Layout()
    out[#out+1] = string.format("ancho %d -> barra de %dpx de alto", wi, LevelingBiSFrame.srcBar:GetHeight())
  end
  return table.concat(out, "\\n")
end''')())

# detalle con cadena
lua.execute('LevelingBiS.db.showDetail = true; LevelingBiSFrame:SetWidth(1000); LevelingBiS.UI:Layout(); LevelingBiS.UI:Refresh()')
print(lua.eval('''
function()
  local LBIS = LevelingBiS
  for _, slot in ipairs(LBIS:VisibleSlots(LBIS:GetContext())) do
    LevelingBiSFrame.slotName = slot; LBIS.UI:Refresh()
    for _, d in ipairs(LBIS.UI.list or {}) do
      if d.entry and d.entry.kind == "Q" and #LBIS:QuestChain(d.entry.src.id) > 1 then
        LBIS.UI.selected = d.entry; LBIS.UI:UpdateDetail()
        return "detalle con cadena: " .. tostring(LevelingBiSFrame.detail.chain:GetText()):sub(1, 150)
      end
    end
  end
  return "no encontre un item con cadena"
end''')())

# marcas tipo Pawn
lua.execute('BAG_LINK = "|cffffffff|Hitem:1|h[New]|h|r"')
print(lua.eval('''
function()
  local LBIS = LevelingBiS
  local cf = CreateFrame("Frame", "ContainerFrame1")
  cf:Show(); rawset(cf, "size", 4); rawset(cf, "GetID", function() return 0 end)
  rawset(cf, "GetName", function() return "ContainerFrame1" end)
  for i = 1, 4 do
    local b = CreateFrame("Button", "ContainerFrame1Item" .. i, cf)
    rawset(b, "GetID", function() return i end)
  end
  LBIS.Overlay:ClearCache()
  LBIS.Overlay:UpdateBags()
  local t = ContainerFrame1Item1.lbisTag
  local txt = t and t:GetText() or "(sin etiqueta)"
  LBIS.db.bagTags = false
  LBIS.Overlay:UpdateBags()
  local off = ContainerFrame1Item1.lbisTag:GetText()
  LBIS.db.bagTags = true
  LBIS.Overlay:UpdateQuestRewards(); LBIS.Overlay:UpdateMerchant(); LBIS.Overlay:UpdateLoot()
  return "marca en bolsa: " .. tostring(txt) .. "  | apagada: '" .. tostring(off) ..
         "'  | misiones/vendedor/botin sin error"
end''')())
for c in ("armadura placas", "armadura toda", "armadura mejor", "marcas", "marcas"):
    lua.execute(f'SlashCmdList["LEVELINGBIS"]("{c}")')
print("comandos nuevos: OK")


print("\n===== 0.7.0: misiones hechas, calidad, % de equipo =====")
setctx("WARRIOR", "Human", 24, lookahead=5)
lua.execute('DONE_QUESTS = {}; LevelingBiS:RefreshCompleted()')
lua.execute('LevelingBiSFrame:Show(); LevelingBiS.db.showDetail = true; LevelingBiS.UI:Layout(); LevelingBiS.UI:Refresh()')
print(lua.eval('''
function()
  local LBIS = LevelingBiS
  local out = {}
  -- 1) calidad
  for _, q in ipairs({2, 3, 4}) do
    LBIS.db.minQuality = q
    local tot, porQ = 0, {}
    for _, slot in ipairs(LBIS:VisibleSlots(LBIS:GetContext())) do
      local sec = LBIS:RankBySource(slot, LBIS:GetContext())
      for _, k in ipairs(LBIS.SRC_ORDER) do
        for _, e in ipairs(sec[k]) do tot = tot + 1; porQ[e.q] = (porQ[e.q] or 0) + 1 end
      end
    end
    out[#out+1] = string.format("calidad >=%d: %4d items (verde=%d azul=%d epico=%d)",
      q, tot, porQ[2] or 0, porQ[3] or 0, porQ[4] or 0)
  end
  LBIS.db.minQuality = 2
  -- 2) misiones hechas
  local antes = 0
  for _, slot in ipairs(LBIS:VisibleSlots(LBIS:GetContext())) do
    for _, e in ipairs((LBIS:RankBySource(slot, LBIS:GetContext())).Q) do antes = antes + 1 end
  end
  -- marcar como hechas las misiones de los primeros items
  DONE_QUESTS = {}
  local marcadas = 0
  for _, slot in ipairs(LBIS:VisibleSlots(LBIS:GetContext())) do
    for i, e in ipairs((LBIS:RankBySource(slot, LBIS:GetContext())).Q) do
      if i <= 2 then DONE_QUESTS[#DONE_QUESTS+1] = e.src.id; marcadas = marcadas + 1 end
    end
  end
  LBIS:RefreshCompleted()
  local despues = 0
  for _, slot in ipairs(LBIS:VisibleSlots(LBIS:GetContext())) do
    for _, e in ipairs((LBIS:RankBySource(slot, LBIS:GetContext())).Q) do despues = despues + 1 end
  end
  out[#out+1] = string.format("misiones: %d items antes, marco %d como hechas, quedan %d", antes, marcadas, despues)
  -- mostrarlas marcadas
  LBIS.db.hideDoneQuests = false
  local conMarca, total2 = 0, 0
  for _, slot in ipairs(LBIS:VisibleSlots(LBIS:GetContext())) do
    for _, e in ipairs((LBIS:RankBySource(slot, LBIS:GetContext())).Q) do
      total2 = total2 + 1; if e.done then conMarca = conMarca + 1 end
    end
  end
  out[#out+1] = string.format("mostrando hechas: %d items, %d marcados como hechos", total2, conMarca)
  LBIS.db.hideDoneQuests = true
  DONE_QUESTS = {}; LBIS:RefreshCompleted()
  -- 3) la lista de deseos sigue mostrando el item aunque la mision este hecha
  local b = LBIS:SlotSummary("CHEST", LBIS:GetContext())
  if b then
    LBIS:GetWish()["CHEST"] = { id = b.id, kind = b.kind }
    if b.kind == "Q" then DONE_QUESTS = { b.src.id }; LBIS:RefreshCompleted() end
    local wl = LBIS:WishList(LBIS:GetContext())
    out[#out+1] = "en la lista de deseos sigue visible: " .. tostring(#wl > 0)
    DONE_QUESTS = {}; LBIS:RefreshCompleted()
  end
  -- 4) porcentaje de equipo
  EQUIPPED_ID = nil
  local p0 = LBIS:GearPercent(LBIS:GetContext())
  out[#out+1] = string.format("sin nada equipado: %.0f%%", p0 or -1)
  return table.concat(out, "\\n")
end''')())

# con equipo puesto, el porcentaje tiene que subir
lua.execute('''
local best = {}
for _, slot in ipairs(LevelingBiS:VisibleSlots(LevelingBiS:GetContext())) do
  local b = LevelingBiS:SlotSummary(slot, LevelingBiS:GetContext())
  if b then for _, inv in ipairs(LevelingBiS.SLOT_INV[slot]) do best[inv] = b.id end end
end
BEST_BY_INV = best
function GetInventoryItemLink(unit, slot)
  local id = BEST_BY_INV and BEST_BY_INV[slot]
  if id then return "|cff1eff00|Hitem:" .. id .. "|h[x]|h|r" end
end
function GetItemStats(link)
  local id = tonumber(link:match("item:(%d+)"))
  local it = LevelingBiS.items[id]
  if not it then return nil end
  local out = {}
  local st = it[LevelingBiS.F.STATS]
  local names = { [4]="ITEM_MOD_STRENGTH_SHORT", [7]="ITEM_MOD_STAMINA_SHORT", [3]="ITEM_MOD_AGILITY_SHORT",
                  [5]="ITEM_MOD_INTELLECT_SHORT", [31]="ITEM_MOD_HIT_RATING_SHORT", [32]="ITEM_MOD_CRIT_RATING_SHORT" }
  for i = 1, #st, 2 do if names[st[i]] then out[names[st[i]]] = st[i+1] end end
  out["RESISTANCE0_NAME"] = it[LevelingBiS.F.ARMOR]
  if it[LevelingBiS.F.DPS] > 0 then out["ITEM_MOD_DAMAGE_PER_SECOND_SHORT"] = it[LevelingBiS.F.DPS] end
  return out
end
''')
print("con el mejor equipo puesto:", lua.eval('function() return string.format("%.0f%%", LevelingBiS:GearPercent() or -1) end')())
lua.execute('LevelingBiS.UI:Refresh()')
print("barra de equipo:", lua.eval('function() return LevelingBiSFrame.gearText:GetText() end')())
for c in ("calidad 3", "calidad 2", "hechas", "hechas"):
    lua.execute(f'SlashCmdList["LEVELINGBIS"]("{c}")')
print("comandos: OK")


print("\n===== 0.8.0: pines y filtro por zona =====")
setctx("WARRIOR", "Human", 24, lookahead=5)
lua.execute('CUR_ZONE = "Bosque del Ocaso"; CUR_MAPFILE = "Duskwood"')
lua.execute('LevelingBiSFrame:Show(); LevelingBiS.db.showDetail = true; LevelingBiS.UI:Layout(); LevelingBiS.UI:Refresh()')
print(lua.eval('''
function()
  local LBIS = LevelingBiS
  local out = {}
  local nPins, nZF = 0, 0
  for _ in pairs(LBIS.npcPins) do nPins = nPins + 1 end
  for _ in pairs(LBIS.zoneFile) do nZF = nZF + 1 end
  out[#out+1] = string.format("datos: %d pines, %d zonas con mapa, %d mazmorras con zona",
    nPins, nZF, (function() local n=0 for _ in pairs(LBIS.dungeonZone) do n=n+1 end return n end)())
  -- deteccion de la zona actual
  out[#out+1] = "zona actual detectada: " .. tostring(LBIS:CurrentZoneFile())
  -- filtrar por una zona concreta
  local function contar()
    local t = {}
    for _, slot in ipairs(LBIS:VisibleSlots(LBIS:GetContext())) do
      local sec = LBIS:RankBySource(slot, LBIS:GetContext())
      for _, k in ipairs(LBIS.SRC_ORDER) do t[k] = (t[k] or 0) + #sec[k] end
    end
    return t
  end
  LBIS.db.zoneFilter = nil
  local a = contar()
  LBIS.db.zoneFilter = "Duskwood"
  local b = contar()
  LBIS.db.zoneFilter = "CURRENT"
  local c = contar()
  out[#out+1] = string.format("sin filtro:   Q=%d D=%d W=%d V=%d", a.Q, a.D, a.W, a.V)
  out[#out+1] = string.format("Bosque Ocaso: Q=%d D=%d W=%d V=%d", b.Q, b.D, b.W, b.V)
  out[#out+1] = string.format("donde estoy:   Q=%d D=%d W=%d V=%d (igual que la linea de arriba)", c.Q, c.D, c.W, c.V)
  -- verificar que todo lo filtrado sea realmente de esa zona
  LBIS.db.zoneFilter = "Duskwood"
  local malos, buenos = 0, 0
  for _, slot in ipairs(LBIS:VisibleSlots(LBIS:GetContext())) do
    local sec = LBIS:RankBySource(slot, LBIS:GetContext())
    for _, k in ipairs(LBIS.SRC_ORDER) do
      for _, e in ipairs(sec[k]) do
        if LBIS:SourceZoneFile(e.src) == "Duskwood" then buenos = buenos + 1 else malos = malos + 1 end
      end
    end
  end
  out[#out+1] = string.format("verificacion: %d correctos, %d de otra zona (debe ser 0)", buenos, malos)
  -- probar otra zona (Zul'Drak, como pidio el usuario)
  LBIS.db.levelOverride = 76; LBIS.db.zoneFilter = "ZulDrak"
  local z = contar()
  out[#out+1] = string.format("ZulDrak nivel 76: Q=%d D=%d W=%d V=%d", z.Q, z.D, z.W, z.V)
  LBIS.db.levelOverride = nil; LBIS.db.zoneFilter = nil
  -- la lista de deseos NO se filtra por zona
  LBIS.db.zoneFilter = "ZulDrak"
  local b2 = LBIS:SlotSummary("CHEST", LBIS:GetContext())
  LBIS.db.zoneFilter = nil
  local b3 = LBIS:SlotSummary("CHEST", LBIS:GetContext())
  if b3 then
    LBIS:GetWish()["CHEST"] = { id = b3.id, kind = b3.kind }
    LBIS.db.zoneFilter = "ZulDrak"
    out[#out+1] = "lista de deseos con filtro de zona puesto: " .. #LBIS:WishList(LBIS:GetContext()) .. " items (no debe filtrarse)"
    LBIS.db.zoneFilter = nil
  end
  -- menu de zonas
  LevelingBiSFrame.btnZone:RunScript("OnClick")
  out[#out+1] = "menu de zonas: " .. #LAST_MENU .. " entradas de primer nivel"
  return table.concat(out, "\\n")
end''')())

# pines en el mapa
print(lua.eval('''
function()
  local LBIS = LevelingBiS
  WorldMapFrame:Show()
  CUR_MAPFILE = "Duskwood"
  -- elegir un item de mision de Bosque del Ocaso
  LBIS.db.zoneFilter = "Duskwood"
  LBIS.UI:Refresh()
  for _, d in ipairs(LBIS.UI.list or {}) do
    if d.entry and d.entry.kind == "Q" then LBIS.UI.selected = d.entry; break end
  end
  LBIS.UI:UpdatePins()
  local visibles, fuera = 0, 0
  for _, p in ipairs(LBIS.UI.pins or {}) do
    if p:IsShown() then visibles = visibles + 1 end
  end
  local r = "pines visibles en Bosque del Ocaso: " .. visibles
  CUR_MAPFILE = "Kalimdor"
  LBIS.UI:UpdatePins()
  local v2 = 0
  for _, p in ipairs(LBIS.UI.pins or {}) do if p:IsShown() then v2 = v2 + 1 end end
  r = r .. "  | en otro mapa: " .. v2 .. " (debe ser 0)"
  LBIS.db.showPins = false; CUR_MAPFILE = "Duskwood"; LBIS.UI:UpdatePins()
  local v3 = 0
  for _, p in ipairs(LBIS.UI.pins or {}) do if p:IsShown() then v3 = v3 + 1 end end
  LBIS.db.showPins = true
  LBIS.db.zoneFilter = nil
  return r .. "  | apagados: " .. v3
end''')())
for c in ("zona aca", "zona todas", "pines", "pines"):
    lua.execute(f'SlashCmdList["LEVELINGBIS"]("{c}")')
print("comandos: OK")


print("\n===== 0.8.2: deseleccionar y pines con clic =====")
setctx("WARRIOR", "Human", 24, lookahead=5)
lua.execute('CUR_ZONE = "Bosque del Ocaso"; CUR_MAPFILE = "Duskwood"; WorldMapFrame:Show()')
lua.execute('LevelingBiSFrame:Show(); LevelingBiS.db.showDetail = true; LevelingBiS.UI:Layout(); LevelingBiS.UI:Refresh()')
print(lua.eval('''
function()
  local LBIS = LevelingBiS
  local out = {}
  -- estado limpio: sin seleccion y sin lista
  LBIS.UI.selected = nil
  LBIS.db.wish[LBIS:WishKey()] = {}
  LBIS.UI:Refresh()
  -- deseleccionar haciendo clic de nuevo en la misma fila
  local row
  for _, r in ipairs(LevelingBiSFrame.rows) do if r.itemId then row = r; break end end
  row:RunScript("OnClick")
  local a = LBIS.UI.selected and LBIS.UI.selected.id or 0
  row:RunScript("OnClick")
  local b = LBIS.UI.selected and LBIS.UI.selected.id or 0
  out[#out+1] = string.format("clic en la fila: selecciona item %d, segundo clic deselecciona=%s", a, tostring(b == 0))
  -- otra fila distinta: cambia la seleccion en vez de deseleccionar
  local row2
  for _, r in ipairs(LevelingBiSFrame.rows) do
    if r.itemId and r.itemId ~= row.itemId then row2 = r; break end
  end
  row:RunScript("OnClick"); row2:RunScript("OnClick")
  out[#out+1] = "clic en otra fila cambia la seleccion: " ..
    tostring(LBIS.UI.selected and LBIS.UI.selected.id == row2.itemId)
  -- el pin dorado desaparece al deseleccionar (sin lista de por medio)
  LBIS.UI.selected = nil
  LBIS.db.wish[LBIS:WishKey()] = {}
  LBIS.db.zoneFilter = "Duskwood"; LBIS.UI:Refresh()
  for _, d in ipairs(LBIS.UI.list or {}) do
    if d.entry and d.entry.kind == "Q" then LBIS.UI.selected = d.entry; break end
  end
  LBIS.UI:UpdatePins()
  local conSel = 0
  for _, p in ipairs(LBIS.UI.pins or {}) do if p:IsShown() then conSel = conSel + 1 end end
  -- clic izquierdo en el pin dorado
  local dorado
  for _, p in ipairs(LBIS.UI.pins or {}) do if p:IsShown() and p.gold then dorado = p; break end end
  if dorado then dorado:RunScript("OnClick", "LeftButton") end
  local sinSel = 0
  for _, p in ipairs(LBIS.UI.pins or {}) do if p:IsShown() then sinSel = sinSel + 1 end end
  out[#out+1] = string.format("pines con seleccion=%d, tras clic en el pin=%d, seleccion=%s",
    conSel, sinSel, tostring(LBIS.UI.selected))
  -- clic derecho en un pin de la lista lo saca
  LBIS.db.zoneFilter = nil
  LBIS.db.wish[LBIS:WishKey()] = {}
  LBIS.UI:Refresh()
  local b2 = LBIS:SlotSummary("CHEST", LBIS:GetContext())
  if b2 and b2.kind == "Q" then
    LBIS:GetWish()["CHEST"] = { id = b2.id, kind = b2.kind }
    local z = LBIS:SourceZoneFile(b2.src)
    if z then
      CUR_MAPFILE = z
      LBIS.UI.selected = nil
      LBIS.UI:UpdatePins()
      local azul
      for _, p in ipairs(LBIS.UI.pins or {}) do if p:IsShown() and p.wishSlot then azul = p; break end end
      if azul then
        azul:RunScript("OnClick", "RightButton")
        out[#out+1] = "clic derecho en pin de la lista (habia 1): quedan " .. LBIS:WishCount() .. " (debe ser 0)"
      else
        out[#out+1] = "no habia pin azul para probar"
      end
    end
  end
  return table.concat(out, "\\n")
end''')())
print("titulo del toc:", [l for l in open('/home/claude/out/LevelingBiS/LevelingBiS.toc', encoding='utf-8') if l.startswith('## Title:')][0].strip())

# ===========================================================================
print("\n===== 0.9.0: botin del mundo, cofres y profesiones =====")

print(lua.eval('''function()
  local out = {}
  local LBIS = LevelingBiS
  -- cuantos items hay de cada tipo de fuente en los datos
  local cnt = {}
  for id, it in pairs(LBIS.items) do
    for _, s in ipairs(it[LBIS.F.SRC]) do
      cnt[s[1]] = (cnt[s[1]] or 0) + 1
    end
  end
  local names = {"mision","jefe","mundo","mundo-generico","vendedor","cofre","profesion","mob sin spawn"}
  local parts = {}
  for i = 1, 8 do parts[#parts+1] = names[i] .. "=" .. (cnt[i] or 0) end
  out[#out+1] = "fuentes en los datos: " .. table.concat(parts, " ")
  out[#out+1] = "items totales: " .. (function() local n=0 for _ in pairs(LBIS.items) do n=n+1 end return n end)()
  return table.concat(out, "\\n")
end''')())

# las tres fuentes nuevas aparecen en la lista y su texto no rompe
lua.execute('LEVEL = 76; LevelingBiS.db.levelOverride = nil; LevelingBiS.db.zoneFilter = nil')
lua.execute('SKILLS = { {"Blacksmithing", 350, 450}, {"Herrería", 350, 450} }')
lua.execute('LevelingBiS:ClearSkillCache()')
print(lua.eval('''function()
  local LBIS, out = LevelingBiS, {}
  local ctx = LBIS:GetContext()
  LBIS.db.minChanceWorld = 0.2
  local found, texts = {}, {}
  for _, slot in ipairs(LBIS.SLOT_ORDER) do
    local sections = LBIS:RankBySource(slot, ctx)
    for kind, list in pairs(sections or {}) do
      if #list > 0 and not found[kind] then
        found[kind] = #list
        local ok, txt = pcall(function() return LBIS:SourceText(list[1].src, LBIS.items[list[1].id]) end)
        texts[kind] = ok and txt or ("ERROR: " .. tostring(txt))
      end
    end
  end
  for _, k in ipairs(LBIS.SRC_ORDER) do
    out[#out+1] = string.format("  %s: %s items | %s", k, tostring(found[k] or 0), tostring(texts[k] or "-"))
  end
  return table.concat(out, "\\n")
end''')())

# el panel de detalle de cada fuente nueva no rompe
print(lua.eval('''function()
  local LBIS, UI, out = LevelingBiS, LevelingBiS.UI, {}
  local ctx = LBIS:GetContext()
  for _, kind in ipairs({"C","P","M"}) do
    local hit = nil
    for _, slot in ipairs(LBIS.SLOT_ORDER) do
      local sections = LBIS:RankBySource(slot, ctx)
      local l = sections and sections[kind]
      if l and #l > 0 then hit = l[1]; break end
    end
    if hit then
      UI.selected = hit
      local ok, err = pcall(function() UI:UpdateDetail() end)
      out[#out+1] = "detalle " .. kind .. ": " .. (ok and "OK" or ("ERROR " .. tostring(err)))
    else
      out[#out+1] = "detalle " .. kind .. ": sin item para probar"
    end
  end
  UI.selected = nil
  return table.concat(out, "\\n")
end''')())

# la profesion que el personaje tiene vs una que no
print(lua.eval('''function()
  local LBIS = LevelingBiS
  local r1, m1 = LBIS:SkillRank(164)   -- herreria, el simulado la tiene
  local r2 = LBIS:SkillRank(197)       -- sastreria, no
  return string.format("herreria=%s/%s  sastreria=%s (debe ser nil)",
    tostring(r1), tostring(m1), tostring(r2))
end''')())

# solo mis profesiones
print(lua.eval('''function()
  local LBIS, ctx = LevelingBiS, LevelingBiS:GetContext()
  local function countP()
    local n = 0
    for _, slot in ipairs(LBIS.SLOT_ORDER) do
      local s = LBIS:RankBySource(slot, ctx)
      n = n + ((s and s.P) and #s.P or 0)
    end
    return n
  end
  LBIS.db.onlyMyProf = false; local todas = countP()
  LBIS.db.onlyMyProf = true;  local mias  = countP()
  LBIS.db.onlyMyProf = false
  return string.format("recetas visibles: todas=%d solo mias=%d (mias debe ser menor o igual)", todas, mias)
end''')())

# el filtro de probabilidad del mundo hace algo
print(lua.eval('''function()
  local LBIS, ctx = LevelingBiS, LevelingBiS:GetContext()
  local function countW()
    local n = 0
    for _, slot in ipairs(LBIS.SLOT_ORDER) do
      local s = LBIS:RankBySource(slot, ctx)
      for _, k in ipairs({"W","C","M"}) do n = n + ((s and s[k]) and #s[k] or 0) end
    end
    return n
  end
  LBIS.db.minChanceWorld = 0.1;  local bajo = countW()
  LBIS.db.minChanceWorld = 20;   local alto = countW()
  LBIS.db.minChanceWorld = 0.2
  return string.format("con prob>=0.1%%: %d  con prob>=20%%: %d (debe bajar)", bajo, alto)
end''')())

# apagar cada fuente nueva la saca de la lista
print(lua.eval('''function()
  local LBIS, ctx, out = LevelingBiS, LevelingBiS:GetContext(), {}
  for flag, kind in pairs({useChests="C", useProf="P", useMobs="M"}) do
    local function n()
      local t = 0
      for _, slot in ipairs(LBIS.SLOT_ORDER) do
        local s = LBIS:RankBySource(slot, ctx)
        t = t + ((s and s[kind]) and #s[kind] or 0)
      end
      return t
    end
    LBIS.db[flag] = true;  local on = n()
    LBIS.db[flag] = false; local off = n()
    LBIS.db[flag] = true
    out[#out+1] = string.format("%s: encendido=%d apagado=%d%s", flag, on, off,
      off == 0 and "" or "  <-- MAL, deberia ser 0")
  end
  return table.concat(out, "\\n")
end''')())

# mazmorra: todo lo que quede debe ser de jefe
print(lua.eval('''function()
  local LBIS, ctx = LevelingBiS, LevelingBiS:GetContext()
  local total, nojefe = 0, 0
  for _, slot in ipairs(LBIS.SLOT_ORDER) do
    local s = LBIS:RankBySource(slot, ctx)
    for _, e in ipairs((s and s.D) or {}) do
      total = total + 1
      if not e.src.boss then nojefe = nojefe + 1 end
    end
  end
  return string.format("items de mazmorra: %d, de los cuales no son de jefe: %d", total, nojefe)
end''')())

# los comandos nuevos no rompen
for c in ["cofres", "cofres", "profesion", "profesion", "mobs", "mobs",
          "misprof", "misprof", "probmundo 0.5", "probmundo 0.2"]:
    lua.execute(f'SlashCmdList["LEVELINGBIS"]("{c}")')
print("comandos 0.9.0: OK")

# el toc lista todos los archivos de datos que existen en disco
import os as _os, re as _re
_d = '/home/claude/out/LevelingBiS'
_disk = sorted(f for f in _os.listdir(_d) if _re.match(r'Data_Items_\d+\.lua$', f))
_toc = [l.strip() for l in open(_os.path.join(_d, 'LevelingBiS.toc'), encoding='utf-8')
        if l.strip().startswith('Data_Items_')]
print(f"archivos de datos en disco: {len(_disk)}, en el toc: {len(_toc)}, "
      f"{'coinciden' if _disk == _toc else 'NO COINCIDEN <-- MAL'}")

# ===========================================================================
print("\n===== 0.9.1: panel de ayuda =====")

print(lua.eval('''function()
  local LBIS, UI, out = LevelingBiS, LevelingBiS.UI, {}
  -- partir siempre del mismo estado: cerrado
  UI:BuildHelpPanel()
  local p = LevelingBiSFrame.hpanel
  if not p then return "no se creo el panel <-- MAL" end
  p:Hide()
  local ok, err = pcall(function() UI:ToggleHelp() end)
  out[#out+1] = "abrir: " .. (ok and "OK" or ("ERROR " .. tostring(err)))
  out[#out+1] = "visible tras abrir: " .. tostring(p:IsShown()) .. " (debe ser true)"
  out[#out+1] = "bloques de texto: " .. #(p.lines or {})
  out[#out+1] = "alto del contenido: " .. tostring(p.body and p.body:GetHeight())
  UI:ToggleHelp()
  out[#out+1] = "visible tras cerrar: " .. tostring(p:IsShown()) .. " (debe ser false)"
  -- marca de visto
  out[#out+1] = "seenHelp quedo en: " .. tostring(LBIS.db.seenHelp)
  return table.concat(out, "\\n")
end''')())

# todo comando listado en la ayuda existe de verdad
print(lua.eval('''function()
  local LBIS, UI = LevelingBiS, LevelingBiS.UI
  local p = LevelingBiSFrame.hpanel
  local faltan, total = {}, 0
  for _, blk in ipairs(p.blocks or {}) do
    if blk[1] == "c" then
      local cmd = blk[3]:match("^/lbis%s+(%S+)")
      if cmd then
        total = total + 1
        local ok = pcall(function() SlashCmdList["LEVELINGBIS"](cmd) end)
        if not ok then faltan[#faltan+1] = cmd end
      end
    end
  end
  return string.format("comandos listados en la ayuda: %d, que fallan: %d %s",
    total, #faltan, #faltan > 0 and ("<-- MAL: " .. table.concat(faltan, " ")) or "")
end''')())

# el panel se rehace al cambiar el tamano de la ventana
print(lua.eval('''function()
  local UI = LevelingBiS.UI
  UI:BuildHelpPanel()
  local p = LevelingBiSFrame.hpanel
  p:Hide(); UI:ToggleHelp()           -- asegurar que queda abierto
  LevelingBiSFrame:SetWidth(1400); LevelingBiSFrame:SetHeight(800)
  UI:Layout()
  local ancho = p.body:GetWidth()
  LevelingBiSFrame:SetWidth(820); LevelingBiSFrame:SetHeight(600)
  UI:Layout()
  local angosto = p.body:GetWidth()
  UI:ToggleHelp()
  return string.format("ancho del texto: ventana 1400 -> %s, ventana 820 -> %s (debe achicarse)",
    tostring(ancho), tostring(angosto))
end''')())

# el boton "?" existe en la barra de titulo
print(lua.eval('''function()
  local f = LevelingBiSFrame
  if not f.btnHelp then return "no hay boton de ayuda <-- MAL" end
  f.hpanel:Hide()
  local ok = pcall(function() f.btnHelp:RunScript("OnClick") end)
  local vis = f.hpanel:IsShown()
  if vis then LevelingBiS.UI:ToggleHelp() end
  return "boton ?: " .. (ok and "responde al clic" or "ERROR") .. ", abrio el panel: " .. tostring(vis) .. " (debe ser true)"
end''')())

# /lbis ayuda abre el panel aunque la ventana este cerrada
lua.execute('LevelingBiSFrame:Hide()')
lua.execute('SlashCmdList["LEVELINGBIS"]("ayuda")')
print(lua.eval('''function()
  local f = LevelingBiSFrame
  return string.format("/lbis ayuda con la ventana cerrada: ventana=%s panel=%s",
    tostring(f:IsShown()), tostring(f.hpanel and f.hpanel:IsShown()))
end''')())

# un comando que no existe no rompe
lua.execute('SlashCmdList["LEVELINGBIS"]("berenjena")')
print("comando inexistente: no rompe")

# el recalculo del primer frame corre y se desengancha
print(lua.eval('''function()
  local UI, f = LevelingBiS.UI, LevelingBiSFrame
  UI:BuildHelpPanel()
  local p = f.hpanel
  p:Hide(); UI:ToggleHelp()
  local tiene = p:GetScript("OnUpdate") ~= nil
  if p:GetScript("OnUpdate") then p:RunScript("OnUpdate", 0.1) end
  local sigue = p:GetScript("OnUpdate") ~= nil
  UI:ToggleHelp()
  return string.format("recalculo en el primer frame: enganchado=%s, rehizo=%s, sigue enganchado=%s (debe ser false)",
    tostring(tiene), tostring(p.redone), tostring(sigue))
end''')())

# la version del codigo y la del toc tienen que coincidir
_v_lua = lua.eval('LevelingBiS.version')
_v_toc = [l.split(':', 1)[1].strip() for l in
          open('/home/claude/out/LevelingBiS/LevelingBiS.toc', encoding='utf-8')
          if l.startswith('## Version:')][0]
print(f"version: Core.lua={_v_lua} toc={_v_toc} "
      f"{'coinciden' if _v_lua == _v_toc else 'NO COINCIDEN <-- MAL'}")


# ===========================================================================
print("\n===== 0.10.0: las 10 clases =====")

# una raza valida por clase, segun CLASS_RACES
CLASES = [
    ("WARRIOR", "Orc"), ("PALADIN", "Dwarf"), ("HUNTER", "Troll"), ("ROGUE", "Gnome"),
    ("PRIEST", "NightElf"), ("DEATHKNIGHT", "Human"), ("SHAMAN", "Tauren"),
    ("MAGE", "BloodElf"), ("WARLOCK", "Scourge"), ("DRUID", "NightElf"),
]
# lo que el addon DEBERIA recomendar, escrito a mano aparte del codigo del addon
ARMOR_ESPERADA = {"WARRIOR": 4, "PALADIN": 4, "HUNTER": 3, "ROGUE": 2, "PRIEST": 1,
                  "DEATHKNIGHT": 4, "SHAMAN": 3, "MAGE": 1, "WARLOCK": 1, "DRUID": 2}
CON_ESCUDO = {"WARRIOR", "PALADIN", "SHAMAN"}
RELIQUIA = {"PALADIN": 7, "DRUID": 8, "SHAMAN": 9, "DEATHKNIGHT": 10}
ARMAS = {
    "WARRIOR": {0,1,2,3,4,5,6,7,8,10,13,15,16,18}, "PALADIN": {0,1,4,5,6,7,8},
    "HUNTER": {0,1,2,3,6,7,8,10,13,15,16,18}, "ROGUE": {2,3,4,7,13,15,16,18},
    "PRIEST": {4,10,15,19}, "DEATHKNIGHT": {0,1,4,5,6,7,8},
    "SHAMAN": {0,1,4,5,10,13,15}, "MAGE": {7,10,15,19},
    "WARLOCK": {7,10,15,19}, "DRUID": {4,5,6,10,13,15},
}

lua.execute("SLOT_CUERPO = {[1]=true,[3]=true,[5]=true,[6]=true,[7]=true,[8]=true,[9]=true,[10]=true,[20]=true}")

SWEEP = '''function(cls)
  local LBIS = LevelingBiS
  local specs = LBIS.specs[cls]
  if not specs then return "  " .. cls .. ": SIN SPECS <-- MAL" end
  local problemas, filas, nspec = {}, 0, 0
  local function anota(t) if #problemas < 40 then problemas[#problemas+1] = t end end
  for _, sp in ipairs(specs) do
    nspec = nspec + 1
    LBIS.db.specAuto = false
    LBIS.db.spec = sp.key
    LBIS.db.weaponMode = nil
    local okc, ctx = pcall(function() return LBIS:GetContext() end)
    if not okc then anota(sp.key .. ": GetContext " .. tostring(ctx))
    else
      for _, slot in ipairs(LBIS:VisibleSlots(ctx)) do
        local ok, r = pcall(function() return LBIS:RankBySource(slot, ctx) end)
        if not ok then anota(sp.key .. "/" .. slot .. ": " .. tostring(r))
        else
          for _, k in ipairs(LBIS.SRC_ORDER) do
            for _, e in ipairs((r and r[k]) or {}) do
              filas = filas + 1
              local it = LBIS.items[e.id]
              local icls, isub, inv = it[LBIS.F.CLASS], it[LBIS.F.SUB], it[LBIS.F.INV]
              if bit.band(it[LBIS.F.USABLE], ctx.classBit) == 0 then
                anota(sp.key .. ": item " .. e.id .. " no usable por la clase")
              end
              -- solo slots de armadura del cuerpo: la capa es de tela para
              -- todas las clases, y la mano izq. y la reliquia van aparte
              if icls == 4 and (isub >= 1 and isub <= 4) and SLOT_CUERPO[inv] then
                if isub ~= ESPERO_ARMADURA then
                  anota(string.format("%s: armadura tipo %d (espero %d), item %d",
                        sp.key, isub, ESPERO_ARMADURA, e.id))
                end
              end
              if icls == 4 and isub == 6 and not PUEDE_ESCUDO then
                anota(sp.key .. ": escudo, item " .. e.id)
              end
              if icls == 4 and isub >= 7 and isub <= 10 and isub ~= MI_RELIQUIA then
                anota(string.format("%s: reliquia tipo %d, item %d", sp.key, isub, e.id))
              end
              if icls == 2 and not ARMAS_OK[isub] then
                anota(string.format("%s: arma subclase %d, item %d", sp.key, isub, e.id))
              end
            end
          end
        end
      end
    end
  end
  LBIS.db.specAuto = true; LBIS.db.spec = nil
  local txt = string.format("  %-12s %d specs, %5d filas", cls, nspec, filas)
  if #problemas == 0 then return txt .. "  OK" end
  return txt .. "  " .. #problemas .. " PROBLEMAS <-- MAL\\n     " ..
         table.concat(problemas, "\\n     ", 1, math.min(#problemas, 4))
end'''

for cls, race in CLASES:
    reset_db()
    setctx(cls, race, 70)
    g.ESPERO_ARMADURA = ARMOR_ESPERADA[cls]
    g.PUEDE_ESCUDO = cls in CON_ESCUDO
    g.MI_RELIQUIA = RELIQUIA.get(cls, -1)
    g.ARMAS_OK = lua.eval("function(t) local o={} for _,v in ipairs(t) do o[v]=true end return o end")(
        lua.table_from(sorted(ARMAS[cls])))
    print(lua.eval(SWEEP)(cls))

# el slot de distancia tiene que dar lo que corresponde a cada clase
print("\nslot de distancia / reliquia:")
ESPERADO_RANGED = {
    "WARRIOR": "arco/arma de fuego/ballesta/arrojadiza", "PALADIN": "librito",
    "HUNTER": "arco/arma de fuego/ballesta/arrojadiza", "ROGUE": "arco/arma de fuego/ballesta/arrojadiza",
    "PRIEST": "varita", "DEATHKNIGHT": "", "SHAMAN": "totem",
    "MAGE": "varita", "WARLOCK": "varita", "DRUID": "idolo",
}
SUBNAME = {2: "arco", 3: "arma de fuego", 18: "ballesta", 16: "arrojadiza", 19: "varita",
           7: "librito", 8: "idolo", 9: "totem", 10: "sigilo"}
for cls, race in CLASES:
    reset_db()
    # El caballero de la muerte queda vacio A PROPOSITO: los unicos sigilos con
    # fuente en la base caen de jefes de banda de nivel 83, y las bandas estan
    # fuera de alcance. Vacio es la respuesta correcta, no un bug.
    setctx(cls, race, 80 if cls == "DEATHKNIGHT" else 70)
    got = lua.eval('''function()
      local LBIS, ctx = LevelingBiS, LevelingBiS:GetContext()
      local r = LBIS:RankBySource("RANGED", ctx)
      local vistos, n = {}, 0
      for _, k in ipairs(LBIS.SRC_ORDER) do
        for _, e in ipairs((r and r[k]) or {}) do
          local it = LBIS.items[e.id]
          vistos[it[LBIS.F.SUB]] = true; n = n + 1
        end
      end
      local out = {}
      for s in pairs(vistos) do out[#out+1] = s end
      table.sort(out)
      return table.concat(out, ","), n
    end''')()
    subs = [int(x) for x in got[0].split(",") if x] if got[0] else []
    nombres = "/".join(sorted({SUBNAME.get(s, f"sub{s}") for s in subs}))
    esperado = set(ESPERADO_RANGED[cls].split("/"))
    sobra = {SUBNAME.get(s, f"sub{s}") for s in subs} - esperado
    if ESPERADO_RANGED[cls] == "":
        veredicto = " OK (vacio esperado: solo hay sigilos de banda)" if not subs else " <-- MAL: deberia estar vacio"
    elif sobra:
        veredicto = " <-- MAL sobra: " + ",".join(sorted(sobra))
    elif not subs:
        veredicto = " <-- MAL: vacio"
    else:
        veredicto = " OK"
    print(f"  {cls:12s} {got[1]:3d} items: {nombres or '(ninguno)':42s}{veredicto}")

# el mejor item de cada spec tiene que tener la stat que esa spec quiere
print("\nla mejor pieza de pecho lleva la stat que la spec quiere:")
# spec forzada, porque el personaje de prueba no tiene talentos y la deteccion
# cae en la primera de la lista, que para paladin y sacerdote es la de sanar
FORZAR_SPEC = {"WARRIOR": "ARMS", "PALADIN": "RET", "DEATHKNIGHT": "BLOOD",
               "HUNTER": "MM", "ROGUE": "COMBAT", "PRIEST": "SHADOW",
               "MAGE": "FIRE", "WARLOCK": "DESTRO"}
QUIERE = {  # spec -> stat que NO puede faltar en el mejor pecho
    "WARRIOR": 4, "PALADIN": 4, "DEATHKNIGHT": 4,     # fuerza
    "HUNTER": 3, "ROGUE": 3,                           # agilidad
    "PRIEST": 45, "MAGE": 45, "WARLOCK": 45,           # poder con hechizos
}
for cls, race in CLASES:
    if cls not in QUIERE:
        continue
    reset_db()
    setctx(cls, race, 70, spec=FORZAR_SPEC[cls], specAuto=False)
    g.STAT_QUIERE = QUIERE[cls]
    r = lua.eval('''function()
      local LBIS, ctx = LevelingBiS, LevelingBiS:GetContext()
      local best = LBIS:SlotSummary("CHEST", ctx)
      if not best then return "sin recomendacion <-- MAL" end
      local it = LBIS.items[best.id]
      local stats = it[LBIS.F.STATS]
      local tiene = false
      for i = 1, #stats, 2 do if stats[i] == STAT_QUIERE then tiene = true end end
      local nm = LBIS.STAT_NAMES[STAT_QUIERE]
      return string.format("item %d, %s: %s", best.id, nm and nm[2] or "?",
        tiene and "si" or "NO <-- MAL")
    end''')()
    print(f"  {cls:12s} {r}")

# ===========================================================================
print("\n===== 0.11.0: eleccion de idioma =====")

reset_db()
setctx("WARRIOR", "Orc", 40)
lua.execute("LevelingBiS.UI:Toggle()")   # asegurar ventana armada
print(lua.eval('''function()
  local LBIS, UI, out = LevelingBiS, LevelingBiS.UI, {}
  local f = LevelingBiSFrame
  if not f:IsShown() then UI:Toggle() end
  out[#out+1] = "boton de idioma: " .. (f.btnLang and ("existe, dice " .. f.btnLang.text:GetText()) or "NO EXISTE <-- MAL")
  -- forzar los tres valores y ver que el texto cambie de idioma
  for _, v in ipairs({"es", "en", "auto"}) do
    UI:SetLang(v)
    local etiqueta = f.btnLang.text:GetText()
    local pesos = f.btnWeights and f.btnWeights.text:GetText() or "?"
    local clase = f.ddClass and f.ddClass.label and f.ddClass.label:GetText() or "?"
    local fuente = f.srcButtons and f.srcButtons[1] and f.srcButtons[1].text:GetText() or "?"
    out[#out+1] = string.format("  lang=%-4s boton=%-4s | Pesos=%-8s | ddClase=%-6s | 1a fuente=%s",
      v, etiqueta, pesos, clase, fuente)
  end
  return table.concat(out, "\\n")
end''')())

# el ciclo del boton recorre los tres y vuelve
print(lua.eval('''function()
  local LBIS, UI = LevelingBiS, LevelingBiS.UI
  UI:SetLang("auto")
  local vistos = {}
  for i = 1, 4 do
    vistos[#vistos+1] = LBIS.db.lang
    UI:CycleLang()
  end
  return "ciclo del boton: " .. table.concat(vistos, " -> ") ..
    (vistos[1] == vistos[4] and " (vuelve al inicio)" or " <-- MAL: no vuelve")
end''')())

# el desplegable de clase lista las 10 y con el nombre correcto
print(lua.eval('''function()
  local LBIS, UI = LevelingBiS, LevelingBiS.UI
  UI:SetLang("es")
  local n = 0
  local faltan = {}
  for _, cls in ipairs(LBIS.CLASS_ORDER) do
    local nm = LBIS.CLASS_NAMES[cls]
    if not nm or not nm[1] or not nm[2] then faltan[#faltan+1] = cls else n = n + 1 end
  end
  local muestra = {}
  for i = 1, 4 do
    local nm = LBIS.CLASS_NAMES[LBIS.CLASS_ORDER[i]]
    muestra[#muestra+1] = nm[2]
  end
  return string.format("clases con nombre en los dos idiomas: %d de %d%s | ejemplo: %s",
    n, #LBIS.CLASS_ORDER, #faltan > 0 and (" FALTAN " .. table.concat(faltan, ",")) or "",
    table.concat(muestra, ", "))
end''')())

# el nombre de la clase en la ventana sigue al contexto, no esta cableado
for cls, race in [("DRUID", "Tauren"), ("WARLOCK", "Scourge"), ("DEATHKNIGHT", "Orc")]:
    reset_db()
    setctx(cls, race, 70)
    lua.execute('LevelingBiS.UI:SetLang("es")')
    r = lua.eval('''function()
      local LBIS, UI = LevelingBiS, LevelingBiS.UI
      UI:Refresh()
      local f = LevelingBiSFrame
      local txt = f.ddClass and f.ddClass.dd and f.ddClass.dd.__text or "?"
      local ctx = LBIS:GetContext()
      local esp = LBIS.CLASS_NAMES[ctx.class][2]
      return string.format("%s -> desplegable dice '%s'%s", ctx.class, tostring(txt),
        tostring(txt) == esp and "" or ("  <-- MAL, espero '" .. esp .. "'"))
    end''')()
    print("  " + r)

# el panel de ayuda se regenera en el otro idioma
print(lua.eval('''function()
  local UI, LBIS = LevelingBiS.UI, LevelingBiS
  UI:SetLang("es")
  UI:BuildHelpPanel()
  local p = LevelingBiSFrame.hpanel
  p:Hide(); UI:ToggleHelp()
  local es = p.lines[1]:GetText()
  UI:SetLang("en")
  UI:LayoutHelp()
  local en = p.lines[1]:GetText()
  UI:ToggleHelp(); UI:SetLang("auto")
  return "ayuda en es: " .. es:sub(1, 34) .. "...\\nayuda en en: " .. en:sub(1, 34) .. "..." ..
    (es ~= en and "\\n  cambia de idioma: OK" or "\\n  <-- MAL: no cambio")
end''')())

for c in ["idioma es", "idioma en", "idioma auto", "idioma berenjena"]:
    lua.execute(f'SlashCmdList["LEVELINGBIS"]("{c}")')
print("comandos de idioma: OK")
