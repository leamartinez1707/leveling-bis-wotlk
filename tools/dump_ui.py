#!/usr/bin/env python3
"""Vuelca el estado real de la interfaz (textos y colores) a JSON, para la vista previa."""
import json, sys, lupa.lua51 as lupa
exec(open('test_addon.py', encoding='utf-8').read().split("setctx(\"WARRIOR\", \"Human\", 24)")[0])

setctx("WARRIOR", "Human", 24, lookahead=5, topN=4)
lua.execute('''
local LBIS = LevelingBiS
LBIS.UI:Build(); LevelingBiSFrame:Show()
LevelingBiSFrame:SetWidth(980); LevelingBiSFrame:SetHeight(660)
LevelingBiSFrame.slotName = "TWO"; LBIS.UI:Layout(); LBIS.UI:Refresh()
for _, d in ipairs(LBIS.UI.list or {}) do
  if d.entry and d.entry.kind == "Q" then LBIS.UI.selected = d.entry; break end
end
LBIS.UI:UpdateDetail()
-- armar una lista de deseos de ejemplo con los mejores de algunos slots
for _, sl in ipairs({"HEAD","CHEST","LEGS","TWO","FEET"}) do
  local b = LBIS:SlotSummary(sl, LBIS:GetContext())
  if b then LBIS:GetWish()[sl] = { id = b.id, kind = b.kind } end
end
LBIS.UI:RefreshWish()
''')
out = lua.eval('''
function()
  local LBIS = LevelingBiS
  local ctx = LBIS:GetContext()
  local res = { slots = {}, rows = {}, head = {} }
  res.head.cls = "Guerrero"; res.head.race = "Humano"; res.head.spec = LBIS.L(ctx.spec.en, ctx.spec.es)
  res.head.level = ctx.level; res.head.look = LBIS.db.lookahead
  res.head.mode = LBIS.L(LBIS.MODE_NAMES[ctx.mode][1], LBIS.MODE_NAMES[ctx.mode][2])
  for _, slot in ipairs(LBIS:VisibleSlots(ctx)) do
    local n = LBIS.SLOT_NAMES[slot]
    local best, soon, cur = LBIS:SlotSummary(slot, ctx)
    local pick = best
    if soon and (not best or soon.score > best.score) then pick = soon end
    local e = { name = LBIS.L(n[1], n[2]), sel = (slot == LevelingBiSFrame.slotName) }
    if pick then
      e.item = "item:" .. pick.id; e.q = pick.q; e.soon = pick.soon and pick.avail or nil
      e.gain = cur > 0 and ((pick.score - cur) / cur * 100) or nil
    end
    res.slots[#res.slots + 1] = e
  end
  local det = LevelingBiSFrame.detail
  res.detail = { title = det.title:GetText(), sub = det.sub:GetText(),
                 obj = det.obj:GetText(), who = det.who:GetText(),
                 map = LBIS.UI.detailZone ~= nil }
  res.sel = LBIS.UI.selected and LBIS.UI.selected.id or 0
  res.wish = {}
  for _, e in ipairs(LBIS:WishList(ctx)) do
    local sn = LBIS.SLOT_NAMES[e.slot]
    res.wish[#res.wish+1] = { slot = LBIS.L(sn[1], sn[2]), id = e.id, q = e.q,
      lvl = e.avail, soon = e.soon, eq = e.equipped,
      src = e.src and LBIS:SourceText(e.src, LBIS.items[e.id]):gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","") or "" }
  end
  res.rowsN = LBIS.UI.visible
  local list = LBIS.UI:BuildDisplayList()
  for i, d in ipairs(list) do
    if d.header then
      local sn = LBIS.SRC_NAMES[d.key]
      res.rows[#res.rows + 1] = { kind = "h", key = d.key, title = LBIS.L(sn[1], sn[2]),
        count = d.count, shown = d.shown }
    elseif d.entry then
      local e = d.entry
      local it = LBIS.items[e.id]
      res.rows[#res.rows + 1] = { kind = "i", rank = d.rank, id = e.id, q = e.q,
        src = LBIS:SourceText(e.src, it):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""),
        score = e.score, soon = e.soon and e.avail or nil, boe = e.boe,
        gain = d.cur > 0 and ((e.score - d.cur) / d.cur * 100) or nil }
    else
      res.rows[#res.rows + 1] = { kind = "e" }
    end
  end
  return res
end''')()

def conv(x):
    if hasattr(x, 'items'):
        d = dict(x)
        if all(isinstance(k, int) for k in d) and d:
            return [conv(v) for _, v in sorted(d.items())]
        return {k: conv(v) for k, v in d.items()}
    return x

json.dump(conv(out), open('ui_dump.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
print("volcado ok")
