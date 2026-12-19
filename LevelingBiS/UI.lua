-- LevelingBiS: interfaz (tema oscuro), comandos, tooltips y aviso de recompensas
local LBIS = LevelingBiS
local L = LBIS.L

local UI = {}
LBIS.UI = UI

local LEFT_W = 236
local SLOT_H = 25
local ROW_H = 23
local MAXROWS = 60
local DETAIL_H = 118
local TOP_BASE = 26 + 50 + 4        -- título + controles
local BAR_ROW = 22
local MIN_W, MIN_H = 820, 470
local frame

---------------------------------------------------------------------------
-- Temporizador propio (3.3.5a no tiene C_Timer)
---------------------------------------------------------------------------
local timers = {}
local timerFrame = CreateFrame("Frame")
timerFrame:Hide()
timerFrame:SetScript("OnUpdate", function(self, elapsed)
    for i = #timers, 1, -1 do
        local t = timers[i]
        t.left = t.left - elapsed
        if t.left <= 0 then
            table.remove(timers, i)
            t.fn()
        end
    end
    if #timers == 0 then self:Hide() end
end)

function LBIS.After(delay, fn)
    timers[#timers + 1] = { left = delay, fn = fn }
    timerFrame:Show()
end

---------------------------------------------------------------------------
-- Paleta y utilidades de estilo
---------------------------------------------------------------------------
local SOLID = "Interface\\Buttons\\WHITE8X8"
local C = {
    bg       = { 0.055, 0.060, 0.075, 0.96 },
    panel    = { 0.085, 0.092, 0.110, 0.95 },
    panelAlt = { 0.115, 0.124, 0.145, 0.95 },
    border   = { 0.22, 0.24, 0.30, 1 },
    head     = { 0.14, 0.15, 0.18, 1 },
    sel      = { 0.20, 0.34, 0.50, 0.85 },
    gold     = { 1, 0.82, 0.18 },
}
local QUALITY_RGB = { [1] = { 1, 1, 1 }, [2] = { 0.12, 1, 0 }, [3] = { 0, 0.44, 0.87 }, [4] = { 0.64, 0.21, 0.93 } }
local QUALITY_HEX = { [1] = "ffffffff", [2] = "ff1eff00", [3] = "ff0070dd", [4] = "ffa335ee" }
local UNKNOWN_ICON = "Interface\\Icons\\INV_Misc_QuestionMark"
local EMPTY_SLOT = "Interface\\PaperDoll\\UI-Backpack-EmptySlot"

local function panel(parent, col, bordered)
    local f = CreateFrame("Frame", nil, parent)
    f:SetBackdrop({ bgFile = SOLID, edgeFile = bordered and SOLID or nil, edgeSize = bordered and 1 or 0 })
    col = col or C.panel
    f:SetBackdropColor(col[1], col[2], col[3], col[4] or 1)
    if bordered then f:SetBackdropBorderColor(C.border[1], C.border[2], C.border[3], 1) end
    return f
end

local function fs(parent, template, justify)
    local t = parent:CreateFontString(nil, "ARTWORK", template or "GameFontHighlightSmall")
    t:SetJustifyH(justify or "LEFT")
    return t
end

local function flatButton(parent, w, h, text)
    local b = CreateFrame("Button", nil, parent)
    b:SetWidth(w); b:SetHeight(h)
    b:SetBackdrop({ bgFile = SOLID, edgeFile = SOLID, edgeSize = 1 })
    b:SetBackdropColor(0.16, 0.17, 0.21, 1)
    b:SetBackdropBorderColor(C.border[1], C.border[2], C.border[3], 1)
    b.text = fs(b, "GameFontNormalSmall", "CENTER")
    b.text:SetPoint("CENTER")
    b.text:SetText(text or "")
    b:SetScript("OnEnter", function(self)
        self:SetBackdropColor(0.24, 0.26, 0.32, 1)
        if self.tipTitle then
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(self.tipTitle)
            if self.tipBody then GameTooltip:AddLine(self.tipBody, 1, 1, 1, 1) end
            GameTooltip:Show()
        end
    end)
    b:SetScript("OnLeave", function(self)
        self:SetBackdropColor(self.on and 0.22 or 0.16, self.on and 0.30 or 0.17, self.on and 0.42 or 0.21, 1)
        GameTooltip:Hide()
    end)
    b.SetOn = function(self, on)
        self.on = on
        self:SetBackdropColor(on and 0.22 or 0.16, on and 0.30 or 0.17, on and 0.42 or 0.21, 1)
        self:SetBackdropBorderColor(on and 0.35 or C.border[1], on and 0.55 or C.border[2], on and 0.80 or C.border[3], 1)
        self.text:SetTextColor(on and 1 or 0.78, on and 0.9 or 0.78, on and 0.6 or 0.80)
    end
    b:SetOn(false)
    return b
end

local function tip(w, title, body)
    w.tipTitle, w.tipBody = title, body
    if not w:GetScript("OnEnter") then
        w:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(self.tipTitle)
            if self.tipBody then GameTooltip:AddLine(self.tipBody, 1, 1, 1, 1) end
            GameTooltip:Show()
        end)
        w:SetScript("OnLeave", function() GameTooltip:Hide() end)
    end
end

---------------------------------------------------------------------------
-- Truncado de texto: en 3.3.5a un FontString con ancho fijo parte en varias
-- líneas, así que recortamos a mano y agregamos puntos suspensivos.
---------------------------------------------------------------------------
local measure
local function fitText(plain, maxW, template)
    if not plain or plain == "" or maxW <= 0 then return plain or "" end
    if not measure then
        measure = UIParent:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
        measure:Hide()
    end
    local fo = _G[template or "GameFontHighlightSmall"]
    if fo then measure:SetFontObject(fo) end
    measure:SetText(plain)
    if measure:GetStringWidth() <= maxW then return plain end
    local function safe(n)
        while n > 1 do
            local b = plain:byte(n + 1)
            if not b or b < 128 or b >= 192 then break end
            n = n - 1
        end
        return n
    end
    local lo, hi = 1, #plain
    while lo < hi do
        local mid = math.floor((lo + hi + 1) / 2)
        measure:SetText(plain:sub(1, safe(mid)) .. "...")
        if measure:GetStringWidth() <= maxW then lo = mid else hi = mid - 1 end
    end
    return plain:sub(1, safe(lo)) .. "..."
end
LBIS.FitText = fitText

local function stripColors(s)
    return (s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
end

---------------------------------------------------------------------------
-- Items todavía no cacheados por el cliente
---------------------------------------------------------------------------
local primeTip
local function prime(id)
    if not primeTip then
        primeTip = CreateFrame("GameTooltip", "LevelingBiSPrimeTip", nil, "GameTooltipTemplate")
    end
    primeTip:SetOwner(UIParent, "ANCHOR_NONE")
    primeTip:SetHyperlink("item:" .. id)
end

local function itemDisplay(id)
    local name, link, quality, _, _, _, _, _, _, tex = GetItemInfo(id)
    if name then return name, link, quality, tex, true end
    prime(id)
    local it = LBIS.items[id]
    return "item:" .. id, nil, it and it[LBIS.F.QUALITY] or 2, UNKNOWN_ICON, false
end

local function pctText(gain)
    if not gain then return "|cff66ccff" .. L("new", "nuevo") .. "|r" end
    if gain >= 0.5 then return string.format("|cff40d050+%.0f%%|r", gain) end
    if gain <= -0.5 then return string.format("|cffcc4444%.0f%%|r", gain) end
    return "|cff777777=|r"
end

local SHORT = {
    [3] = { "Agi", "Agi" }, [4] = { "Str", "Fue" }, [5] = { "Int", "Int" }, [6] = { "Spi", "Esp" },
    [7] = { "Sta", "Agu" }, [12] = { "Def", "Def" }, [13] = { "Dge", "Esq" }, [14] = { "Par", "Par" },
    [15] = { "Blk", "Bloq" }, [31] = { "Hit", "Gol" }, [32] = { "Crit", "Crít" }, [35] = { "Res", "Tem" },
    [36] = { "Hst", "Cel" }, [37] = { "Exp", "Per" }, [38] = { "AP", "PA" }, [43] = { "MP5", "MP5" },
    [44] = { "ArP", "PenA" }, [45] = { "SP", "PH" }, [48] = { "BV", "VB" },
}

local function statSummary(id, w, maxN, longName)
    local it = LBIS.items[id]
    if not it then return "" end
    local st = it[LBIS.F.STATS]
    local list = {}
    for i = 1, #st, 2 do
        local sid, val = st[i], st[i + 1]
        if SHORT[sid] then list[#list + 1] = { sid = sid, val = val, rank = (w[sid] or 0) * val } end
    end
    table.sort(list, function(a, b) return a.rank > b.rank end)
    local parts = {}
    for i = 1, math.min(maxN or 3, #list) do
        local n = longName and LBIS.STAT_NAMES[list[i].sid] or SHORT[list[i].sid]
        parts[#parts + 1] = string.format("%d %s", list[i].val, L(n[1], n[2]))
    end
    local dps, armor = it[LBIS.F.DPS], it[LBIS.F.ARMOR]
    if dps and dps > 0 then table.insert(parts, 1, string.format("%.1f dps", dps)) end
    if longName and armor and armor > 0 then
        parts[#parts + 1] = string.format("%d %s", armor, L("armor", "armadura"))
    end
    return table.concat(parts, ", ")
end

---------------------------------------------------------------------------
-- Menús desplegables
---------------------------------------------------------------------------
local ddCount = 0
local function makeDropdown(parent, width, label, builder)
    ddCount = ddCount + 1
    local holder = CreateFrame("Frame", nil, parent)
    holder:SetWidth(width + 20); holder:SetHeight(42)
    local cap = fs(holder, "GameFontNormalSmall")
    cap:SetPoint("TOPLEFT", 20, 0)
    -- label puede venir como texto ya traducido o como par {en, es}; el par deja
    -- volver a escribirlo si se cambia el idioma sin recargar
    if type(label) == "table" then
        holder.pair = label
        cap:SetText(L(label[1], label[2]))
    else
        cap:SetText(label)
    end
    holder.label = cap
    cap:SetTextColor(0.62, 0.66, 0.74)
    local dd = CreateFrame("Frame", "LevelingBiSDD" .. ddCount, holder, "UIDropDownMenuTemplate")
    dd:SetPoint("TOPLEFT", 0, -13)
    UIDropDownMenu_SetWidth(dd, width)
    UIDropDownMenu_Initialize(dd, builder)
    holder.dd = dd
    return holder
end

local function ddEntry(text, checked, fn)
    local info = UIDropDownMenu_CreateInfo()
    info.text = text
    info.checked = checked
    info.func = fn
    UIDropDownMenu_AddButton(info)
end

---------------------------------------------------------------------------
-- Filas
---------------------------------------------------------------------------
local function buildSlotRow(parent, i)
    local b = CreateFrame("Button", nil, parent)
    b:SetWidth(LEFT_W - 12); b:SetHeight(SLOT_H - 1)
    b:SetPoint("TOPLEFT", 6, -24 - (i - 1) * SLOT_H)
    b.bg = b:CreateTexture(nil, "BACKGROUND")
    b.bg:SetAllPoints(); b.bg:SetTexture(SOLID)
    b.bg:SetVertexColor(C.sel[1], C.sel[2], C.sel[3], C.sel[4]); b.bg:Hide()
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints(); hl:SetTexture(SOLID); hl:SetVertexColor(1, 1, 1, 0.07)
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetWidth(18); b.icon:SetHeight(18)
    b.icon:SetPoint("LEFT", 2, 0)
    b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    b.slotText = fs(b, "GameFontDisableSmall")
    b.slotText:SetPoint("LEFT", b.icon, "RIGHT", 5, 0)
    b.slotText:SetWidth(62)
    b.name = fs(b, "GameFontHighlightSmall")
    b.name:SetPoint("LEFT", b.slotText, "RIGHT", 2, 0)
    b.name:SetWidth(110)
    b.mark = fs(b, "GameFontNormalSmall", "RIGHT")
    b.mark:SetPoint("RIGHT", -3, 0)
    return b
end

local function buildListRow(parent, i)
    local r = CreateFrame("Button", nil, parent)
    r:SetHeight(ROW_H)
    r:SetPoint("TOPLEFT", 1, -1 - (i - 1) * ROW_H)
    r:SetPoint("RIGHT", -1, 0)
    r.bg = r:CreateTexture(nil, "BACKGROUND")
    r.bg:SetAllPoints(); r.bg:SetTexture(SOLID)
    r.hl = r:CreateTexture(nil, "HIGHLIGHT")
    r.hl:SetAllPoints(); r.hl:SetTexture(SOLID); r.hl:SetVertexColor(1, 1, 1, 0.07)
    r.rank = fs(r, "GameFontDisableSmall", "RIGHT")
    r.rank:SetPoint("LEFT", 4, 0); r.rank:SetWidth(14)
    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetWidth(16); r.icon:SetHeight(16)
    r.icon:SetPoint("LEFT", 22, 0)
    r.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    r.name = fs(r, "GameFontHighlightSmall")
    r.name:SetPoint("LEFT", 42, 0)
    r.src = fs(r, "GameFontDisableSmall")
    r.gain = fs(r, "GameFontNormalSmall", "RIGHT")
    r.gain:SetPoint("RIGHT", -72, 0); r.gain:SetWidth(46)
    r.score = fs(r, "GameFontHighlightSmall", "RIGHT")
    r.score:SetPoint("RIGHT", -24, 0); r.score:SetWidth(44)
    -- botón de "mi lista"
    r.star = CreateFrame("Button", nil, r)
    r.star:SetWidth(16); r.star:SetHeight(16)
    r.star:SetPoint("RIGHT", -4, 0)
    r.star:SetBackdrop({ bgFile = SOLID, edgeFile = SOLID, edgeSize = 1 })
    r.star:SetBackdropColor(0.12, 0.13, 0.16, 1)
    r.star:SetBackdropBorderColor(0.30, 0.33, 0.40, 1)
    r.star.check = r.star:CreateTexture(nil, "ARTWORK")
    r.star.check:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
    r.star.check:SetAllPoints()
    r.star.check:Hide()
    r.star:SetScript("OnClick", function(self)
        local e = self:GetParent().entry
        if not e then return end
        local on = LBIS:ToggleWish(LevelingBiSFrame.slotName, e)
        UI:Refresh(); UI:RefreshWish()
        local nm = itemDisplay(e.id)
        LBIS.Print(on and (L("Added to your list: ", "Agregado a tu lista: ") .. nm)
                      or (L("Removed from your list: ", "Quitado de tu lista: ") .. nm))
    end)
    r.star:SetScript("OnEnter", function(self)
        self:SetBackdropColor(0.22, 0.30, 0.42, 1)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText(L("My list", "Mi lista"))
        GameTooltip:AddLine(L("One item per slot. It stays on screen with where to get it.",
            "Un item por slot. Queda en pantalla con el lugar donde conseguirlo."), 1, 1, 1, 1)
        GameTooltip:Show()
    end)
    r.star:SetScript("OnLeave", function(self)
        self:SetBackdropColor(0.12, 0.13, 0.16, 1); GameTooltip:Hide()
    end)
    r.hTitle = fs(r, "GameFontNormalSmall")
    r.hTitle:SetPoint("LEFT", 8, 0)
    r.hCount = fs(r, "GameFontDisableSmall")
    r.hToggle = fs(r, "GameFontNormalSmall", "RIGHT")
    r.hToggle:SetPoint("RIGHT", -8, 0)

    r:SetScript("OnEnter", function(self)
        if self.itemId then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetHyperlink("item:" .. self.itemId)
            GameTooltip:Show()
            -- comparación automática: sin esto hay que mantener Shift apretado
            if LBIS.db.autoCompare and GameTooltip_ShowCompareItem then
                pcall(GameTooltip_ShowCompareItem)
            end
        end
    end)
    r:SetScript("OnLeave", function() GameTooltip:Hide() end)
    r:SetScript("OnClick", function(self)
        if self.headerKey then
            local col = LBIS.db.collapsed
            col[self.headerKey] = not col[self.headerKey] or nil
            UI:Refresh()
        elseif self.itemId then
            if IsModifiedClick("CHATLINK") then
                local _, link = GetItemInfo(self.itemId)
                if link then ChatEdit_InsertLink(link) end
            else
                -- volver a hacer clic en la misma fila la deselecciona y saca su marca del mapa
                local cur = UI.selected
                if cur and cur.id == self.entry.id and cur.kind == self.entry.kind then
                    UI.selected = nil
                else
                    UI.selected = self.entry
                end
                UI:UpdateList()
                UI:UpdateDetail()
                UI:UpdatePins()
            end
        end
    end)
    return r
end

---------------------------------------------------------------------------
-- Construcción
---------------------------------------------------------------------------
function UI:Build()
    if frame then return end
    local db = LBIS.db

    frame = CreateFrame("Frame", "LevelingBiSFrame", UIParent)
    frame:SetWidth(db.width or 980); frame:SetHeight(db.height or 660)
    frame:SetPoint("CENTER")
    frame:SetFrameStrata("HIGH")
    frame:SetScale(db.scale or 1)
    frame:SetMovable(true); frame:EnableMouse(true)
    frame:SetResizable(true)
    if frame.SetMinResize then frame:SetMinResize(MIN_W, MIN_H) end
    if frame.SetMaxResize then frame:SetMaxResize(1800, 1200) end
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    frame:SetBackdrop({ bgFile = SOLID, edgeFile = SOLID, edgeSize = 1 })
    frame:SetBackdropColor(C.bg[1], C.bg[2], C.bg[3], C.bg[4])
    frame:SetBackdropBorderColor(0.30, 0.33, 0.40, 1)
    frame:Hide()
    tinsert(UISpecialFrames, "LevelingBiSFrame")

    -- barra de título
    local tb = panel(frame, C.head)
    tb:SetPoint("TOPLEFT", 1, -1); tb:SetPoint("TOPRIGHT", -1, -1); tb:SetHeight(26)
    local tIcon = tb:CreateTexture(nil, "ARTWORK")
    tIcon:SetTexture("Interface\\Icons\\INV_Chest_Plate07")
    tIcon:SetWidth(16); tIcon:SetHeight(16); tIcon:SetPoint("LEFT", 8, 0)
    tIcon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    local tt = fs(tb, "GameFontNormal")
    tt:SetPoint("LEFT", tIcon, "RIGHT", 6, 0)
    tt:SetText("LevelingBiS")
    tt:SetTextColor(C.gold[1], C.gold[2], C.gold[3])
    local ver = fs(tb, "GameFontDisableSmall")
    ver:SetPoint("LEFT", tt, "RIGHT", 6, -1)
    ver:SetText("v" .. LBIS.version)

    local closeB = flatButton(tb, 22, 18, "X")
    closeB:SetPoint("RIGHT", -4, 0)
    closeB:SetScript("OnClick", function() frame:Hide() end)
    local langB = flatButton(tb, 40, 18, ({ auto = "AUTO", es = "ES", en = "EN" })[LBIS.db.lang] or "AUTO")
    langB:SetPoint("RIGHT", closeB, "LEFT", -4, 0)
    langB:SetScript("OnClick", function() UI:CycleLang() end)
    tip(langB, L("Language", "Idioma"),
        L("Switch between Spanish and English, or follow the game client.",
          "Cambiar entre español e inglés, o seguir al cliente del juego."))
    frame.btnLang = langB

    local hB = flatButton(tb, 22, 18, "?")
    hB:SetPoint("RIGHT", langB, "LEFT", -4, 0)
    hB:SetScript("OnClick", function() UI:ToggleHelp() end)
    tip(hB, L("How to use it", "Cómo se usa"),
        L("What each column means, the filters, and every command.",
          "Qué significa cada columna, los filtros y todos los comandos."))
    frame.btnHelp = hB

    local wB = flatButton(tb, 70, 18, L("Weights", "Pesos"))
    wB:SetPoint("RIGHT", hB, "LEFT", -4, 0)
    frame.btnWeights = wB
    wB:SetScript("OnClick", function() UI:ToggleWeights() end)
    tip(wB, L("Stat weights", "Pesos de stats"))
    local lB = flatButton(tb, 76, 18, L("My list", "Mi lista"))
    frame.btnList = lB
    lB:SetPoint("RIGHT", wB, "LEFT", -4, 0)
    lB:SetScript("OnClick", function() UI:ToggleWish() end)
    tip(lB, L("My list", "Mi lista"),
        L("A floating panel with one item per slot and where to get it.",
          "Un panel flotante con un item por slot y dónde conseguirlo."))
    frame.btnWish = lB

    local dB = flatButton(tb, 70, 18, L("Detail", "Detalle"))
    dB:SetPoint("RIGHT", lB, "LEFT", -4, 0)
    dB:SetScript("OnClick", function()
        LBIS.db.showDetail = not LBIS.db.showDetail
        UI:Layout(); UI:Refresh()
    end)
    tip(dB, L("Detail panel", "Panel de detalle"),
        L("Shows the full quest or drop info for the selected row.",
          "Muestra la misión o el drop completo de la fila elegida."))
    frame.btnDetail = dB

    -- controles
    local ctrl = panel(frame, C.panel, true)
    ctrl:SetPoint("TOPLEFT", 6, -31); ctrl:SetPoint("TOPRIGHT", -6, -31); ctrl:SetHeight(50)

    frame.ddClass = makeDropdown(ctrl, 92, {"Class", "Clase"}, function()
        local ctx = LBIS:GetContext()
        for _, cls in ipairs(LBIS.CLASS_ORDER) do
            local n = LBIS.CLASS_NAMES[cls]
            ddEntry(L(n[1], n[2]),
                ctx.class == cls, function()
                    LBIS.db.classOverride = (cls ~= ctx.realClass) and cls or nil
                    LBIS.db.spec = nil; LBIS.db.weaponMode = nil; LBIS.db.raceOverride = nil
                    CloseDropDownMenus(); UI:Refresh()
                end)
        end
    end)
    frame.ddClass:SetPoint("TOPLEFT", 6, -4)

    frame.ddRace = makeDropdown(ctrl, 108, {"Race", "Raza"}, function()
        local ctx = LBIS:GetContext()
        for _, side in ipairs({ "A", "H" }) do
            for _, rc in ipairs(LBIS.RACES_BY_SIDE[side]) do
                if LBIS.CLASS_RACES[ctx.class] and LBIS.CLASS_RACES[ctx.class][rc] then
                    local n = LBIS.RACE_NAMES[rc]
                    ddEntry(L(n[1], n[2]), ctx.race == rc, function()
                        LBIS.db.raceOverride = (rc ~= ctx.realRace) and rc or nil
                        CloseDropDownMenus(); UI:Refresh()
                    end)
                end
            end
        end
    end)
    frame.ddRace:SetPoint("LEFT", frame.ddClass, "RIGHT", -6, 0)

    frame.ddSpec = makeDropdown(ctrl, 108, {"Talent spec", "Spec"}, function()
        local ctx = LBIS:GetContext()
        if ctx.class == ctx.realClass then
            ddEntry(L("Auto (talents)", "Auto (talentos)"), LBIS.db.specAuto, function()
                LBIS.db.specAuto = true; LBIS.db.spec = nil; LBIS.db.weaponMode = nil
                CloseDropDownMenus(); UI:Refresh()
            end)
        end
        for _, s in ipairs(LBIS:GetSpecList(ctx.class)) do
            ddEntry(L(s.en, s.es), (not LBIS.db.specAuto) and ctx.spec.key == s.key, function()
                LBIS.db.specAuto = false; LBIS.db.spec = s.key; LBIS.db.weaponMode = nil
                CloseDropDownMenus(); UI:Refresh()
            end)
        end
    end)
    frame.ddSpec:SetPoint("LEFT", frame.ddRace, "RIGHT", -6, 0)

    frame.ddLevel = makeDropdown(ctrl, 86, {"Level", "Nivel"}, function()
        local ctx = LBIS:GetContext()
        local real = ctx.realLevel
        ddEntry(string.format(L("%d (you)", "%d (tú)"), real), LBIS.db.levelOverride == nil, function()
            LBIS.db.levelOverride = nil; CloseDropDownMenus(); UI:Refresh()
        end)
        for lv = 80, 1, -1 do
            if lv ~= real and (lv % 5 == 0 or math.abs(lv - real) <= 3) then
                ddEntry(tostring(lv), LBIS.db.levelOverride == lv, function()
                    LBIS.db.levelOverride = lv; CloseDropDownMenus(); UI:Refresh()
                end)
            end
        end
    end)
    frame.ddLevel:SetPoint("LEFT", frame.ddSpec, "RIGHT", -6, 0)

    local eb = CreateFrame("EditBox", "LevelingBiSLevelBox", ctrl, "InputBoxTemplate")
    eb:SetWidth(28); eb:SetHeight(18)
    eb:SetPoint("LEFT", frame.ddLevel, "RIGHT", -4, -6)
    eb:SetAutoFocus(false); eb:SetNumeric(true); eb:SetMaxLetters(2); eb:SetJustifyH("CENTER")
    eb:SetScript("OnEnterPressed", function(self)
        local n = tonumber(self:GetText()); self:ClearFocus()
        if n then UI:SetLevel(n) end
    end)
    eb:SetScript("OnEscapePressed", function(self) self:ClearFocus(); UI:Refresh() end)
    tip(eb, L("Exact level", "Nivel exacto"), L("Type a level and press Enter.", "Escribí un nivel y pulsá Enter."))
    frame.levelBox = eb

    frame.ddMode = makeDropdown(ctrl, 118, {"Weapons", "Armas"}, function()
        local ctx = LBIS:GetContext()
        for _, m in ipairs(LBIS.modes[ctx.class]) do
            local n = LBIS.MODE_NAMES[m]
            ddEntry(L(n[1], n[2]), ctx.mode == m, function()
                LBIS.db.weaponMode = m; CloseDropDownMenus(); UI:Refresh()
            end)
        end
    end)
    frame.ddMode:SetPoint("LEFT", eb, "RIGHT", 6, 6)

    frame.ddLook = makeDropdown(ctrl, 104, {"Look ahead", "Mirar adelante"}, function()
        for i = 0, 10 do
            ddEntry(i == 0 and L("Only my level", "Solo mi nivel") or ("+" .. i), LBIS.db.lookahead == i, function()
                LBIS.db.lookahead = i; CloseDropDownMenus(); UI:Refresh()
            end)
        end
    end)
    frame.ddLook:SetPoint("LEFT", frame.ddMode, "RIGHT", -6, 0)

    -- barra de fuentes y filtros
    local srcBar = CreateFrame("Frame", nil, frame)
    srcBar:SetPoint("TOPLEFT", ctrl, "BOTTOMLEFT", 0, -4)
    srcBar:SetPoint("RIGHT", ctrl, "RIGHT", 0, 0)
    srcBar:SetHeight(22)
    frame.srcBar = srcBar
    frame.srcButtons = {}
    frame.barItems = {}
    for _, k in ipairs(LBIS.SRC_ORDER) do
        local n = LBIS.SRC_NAMES[k]
        local b = flatButton(srcBar, 100, 20, L(n[1], n[2]))
        b.key = k
        frame.barItems[#frame.barItems + 1] = { b = b, w = 100 }
        b:SetScript("OnClick", function(self)
            local f = { Q = "useQuests", D = "useDungeons", W = "useWorld", V = "useVendor",
                        C = "useChests", P = "useProf", M = "useMobs" }
            LBIS.db[f[self.key]] = not LBIS.db[f[self.key]]
            UI:Refresh()
        end)
        frame.srcButtons[#frame.srcButtons + 1] = b
    end

    local zoneMenu = CreateFrame("Frame", "LevelingBiSZoneMenu", UIParent, "UIDropDownMenuTemplate")
    local zoneBtn = flatButton(srcBar, 150, 20, "")
    zoneBtn:SetScript("OnClick", function(self)
        local menu = {
            { text = L("Zone", "Zona"), isTitle = true, notCheckable = true },
            { text = L("All zones", "Todas las zonas"), notCheckable = true,
              func = function() LBIS.db.zoneFilter = nil; UI:Refresh() end },
            { text = L("Where I am now", "Donde estoy ahora"), notCheckable = true,
              func = function() LBIS.db.zoneFilter = "CURRENT"; UI:Refresh() end },
        }
        local byCont = LBIS:ZonesByContinent()
        for _, c in ipairs({ 0, 1, 2, 3 }) do
            local list = byCont[c]
            if list and #list > 0 then
                local sub = {}
                for _, z in ipairs(list) do
                    sub[#sub + 1] = { text = z.name, notCheckable = true,
                        func = function() LBIS.db.zoneFilter = z.file; UI:Refresh() end }
                end
                local cn = LBIS.continents[c]
                menu[#menu + 1] = { text = cn and L(cn[1], cn[2]) or ("#" .. c),
                                    notCheckable = true, hasArrow = true, menuList = sub }
            end
        end
        EasyMenu(menu, zoneMenu, self, 0, 0, "MENU", 2)
    end)
    tip(zoneBtn, L("Filter by zone", "Filtrar por zona"),
        L("Show only what you can get in one zone. Generic world drops have no zone and are hidden.",
          "Muestra solo lo que podés conseguir en una zona. Los drops del mundo genéricos no tienen zona y se ocultan."))
    frame.btnZone = zoneBtn

    local qual = flatButton(srcBar, 96, 20, "")
    qual:SetScript("OnClick", function()
        local list = { 2, 3, 4 }
        local nxt = list[1]
        for i, v in ipairs(list) do if v == LBIS.db.minQuality then nxt = list[(i % #list) + 1] end end
        LBIS.db.minQuality = nxt; UI:Refresh()
    end)
    tip(qual, L("Minimum quality", "Calidad mínima"),
        L("Green, blue or epic and above.", "Verde, azul o épico para arriba."))
    frame.btnQual = qual

    local doneq = flatButton(srcBar, 118, 20, L("Hide done quests", "Ocultar hechas"))
    doneq:SetScript("OnClick", function()
        LBIS.db.hideDoneQuests = not LBIS.db.hideDoneQuests; UI:Refresh()
    end)
    tip(doneq, L("Quests you already did", "Misiones que ya hiciste"),
        L("Their reward can't be obtained again. Off: they show marked as done.",
          "Su recompensa ya no se puede conseguir. Apagado: se muestran marcadas."))
    frame.btnDone = doneq

    local armor = flatButton(srcBar, 128, 20, "")
    armor:SetScript("OnClick", function()
        local cur, nxt = LBIS.db.armorFilter, LBIS.ARMOR_MODES[1]
        for i, v in ipairs(LBIS.ARMOR_MODES) do
            if v == cur then nxt = LBIS.ARMOR_MODES[(i % #LBIS.ARMOR_MODES) + 1] end
        end
        LBIS.db.armorFilter = nxt; UI:Refresh()
    end)
    frame.btnArmor = armor
    frame.barItems[#frame.barItems + 1] = { b = armor, w = 128, gap = 14 }
    frame.barItems[#frame.barItems + 1] = { b = zoneBtn, w = 150 }
    frame.barItems[#frame.barItems + 1] = { b = qual, w = 96 }
    frame.barItems[#frame.barItems + 1] = { b = doneq, w = 118 }

    local upg = flatButton(srcBar, 100, 20, L("Upgrades only", "Solo mejoras"))
    upg:SetScript("OnClick", function() LBIS.db.onlyUpgrades = not LBIS.db.onlyUpgrades; UI:Refresh() end)
    frame.btnUpg = upg
    frame.barItems[#frame.barItems + 1] = { b = upg, w = 100 }

    local chance = flatButton(srcBar, 90, 20, "")
    chance:SetScript("OnClick", function()
        local list = { 1, 3, 5, 10, 20, 35 }
        local nxt = list[1]
        for i, v in ipairs(list) do if v == LBIS.db.minChance then nxt = list[(i % #list) + 1] end end
        LBIS.db.minChance = nxt; UI:Refresh()
    end)
    tip(chance, L("Minimum drop chance", "Probabilidad mínima de drop"),
        L("Hides dungeon drops below this chance.", "Oculta drops de mazmorra por debajo de esta probabilidad."))
    frame.btnChance = chance
    frame.barItems[#frame.barItems + 1] = { b = chance, w = 90 }

    local topb = flatButton(srcBar, 74, 20, "")
    topb:SetScript("OnClick", function()
        local list = { 3, 4, 6, 10, 15 }
        local nxt = list[1]
        for i, v in ipairs(list) do if v == LBIS.db.topN then nxt = list[(i % #list) + 1] end end
        LBIS.db.topN = nxt; UI:Refresh()
    end)
    tip(topb, L("Items per section", "Items por sección"))
    frame.btnTop = topb
    frame.barItems[#frame.barItems + 1] = { b = topb, w = 74 }

    local cmp = flatButton(srcBar, 104, 20, L("Auto compare", "Comparar solo"))
    cmp:SetScript("OnClick", function() LBIS.db.autoCompare = not LBIS.db.autoCompare; UI:Refresh() end)
    tip(cmp, L("Automatic comparison", "Comparación automática"),
        L("Shows the comparison tooltip without holding Shift.",
          "Muestra el tooltip de comparación sin tener que apretar Shift."))
    frame.btnCmp = cmp
    frame.barItems[#frame.barItems + 1] = { b = cmp, w = 104 }

    tip(frame.btnArmor, L("Armor type", "Tipo de armadura"),
        L("Plate from level 40, mail before that. Click to allow every type or only plate.",
          "Placas desde nivel 40, malla antes. Clic para permitir todos los tipos o solo placas."))

    -- columna de slots
    local left = panel(frame, C.panel, true)
    left:SetPoint("TOPLEFT", srcBar, "BOTTOMLEFT", 0, -4)
    left:SetWidth(LEFT_W)
    frame.leftExtra = 18
    frame.left = left
    local gh = panel(left, C.head)
    gh:SetPoint("TOPLEFT", 1, -1); gh:SetPoint("TOPRIGHT", -1, -1); gh:SetHeight(19)
    frame.gearText = fs(gh, "GameFontNormalSmall")
    frame.gearText:SetPoint("LEFT", 5, 0)
    frame.gearBarBg = gh:CreateTexture(nil, "ARTWORK")
    frame.gearBarBg:SetTexture(SOLID)
    frame.gearBarBg:SetVertexColor(0.08, 0.09, 0.11, 1)
    frame.gearBarBg:SetPoint("RIGHT", -5, 0)
    frame.gearBarBg:SetWidth(84); frame.gearBarBg:SetHeight(9)
    frame.gearBar = gh:CreateTexture(nil, "OVERLAY")
    frame.gearBar:SetTexture(SOLID)
    frame.gearBar:SetPoint("LEFT", frame.gearBarBg, "LEFT", 0, 0)
    frame.gearBar:SetHeight(9)
    local ghBtn = CreateFrame("Button", nil, gh)
    ghBtn:SetAllPoints()
    tip(ghBtn, L("How geared you are", "Qué tan bien equipado estás"),
        L("Your gear compared with the best you could have at this level, slot by slot.",
          "Tu equipo comparado con lo mejor que podrías tener a este nivel, slot por slot."))

    frame.slotRows = {}
    for i = 1, #LBIS.SLOT_ORDER do
        local b = buildSlotRow(left, i)
        b:SetScript("OnClick", function(self)
            frame.slotName = self.slotKey; UI.selected = nil; UI:Refresh()
        end)
        frame.slotRows[i] = b
    end

    -- panel de resultados
    local right = panel(frame, C.panel, true)
    right:SetPoint("TOPLEFT", left, "TOPRIGHT", 6, 0)
    right:SetPoint("RIGHT", ctrl, "RIGHT", 0, 0)
    frame.right = right

    local rh = panel(right, C.head)
    rh:SetPoint("TOPLEFT", 1, -1); rh:SetPoint("TOPRIGHT", -1, -1); rh:SetHeight(24)
    frame.slotTitle = fs(rh, "GameFontNormal")
    frame.slotTitle:SetPoint("LEFT", 8, 0)
    frame.slotTitle:SetTextColor(C.gold[1], C.gold[2], C.gold[3])
    frame.equipped = fs(rh, "GameFontHighlightSmall", "RIGHT")
    frame.equipped:SetPoint("RIGHT", -8, 0)
    frame.equipped:SetWidth(420)

    local scroll = CreateFrame("ScrollFrame", "LevelingBiSScroll", right, "FauxScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 0, -25)
    scroll:SetPoint("BOTTOMRIGHT", -24, 2)
    scroll:SetScript("OnVerticalScroll", function(self, offset)
        FauxScrollFrame_OnVerticalScroll(self, offset, ROW_H, function() UI:UpdateList() end)
    end)
    frame.scroll = scroll

    local holder = CreateFrame("Frame", nil, right)
    holder:SetPoint("TOPLEFT", 0, -25)
    holder:SetPoint("BOTTOMRIGHT", -24, 2)
    frame.holder = holder
    frame.rows = {}

    -- panel de detalle
    local det = panel(frame, C.panelAlt, true)
    det:SetPoint("BOTTOMLEFT", 6, 22); det:SetPoint("BOTTOMRIGHT", -6, 22)
    det:SetHeight(DETAIL_H)
    frame.detail = det
    det.title = fs(det, "GameFontNormal")
    det.title:SetPoint("TOPLEFT", 10, -7)
    -- columna izquierda: de dónde sale
    det.obj = fs(det, "GameFontHighlightSmall")
    det.obj:SetPoint("TOPLEFT", 10, -26)
    det.objText = fs(det, "GameFontHighlightSmall")
    det.objText:SetPoint("TOPLEFT", 10, -40)
    det.objText:SetJustifyV("TOP")
    det.chain = fs(det, "GameFontDisableSmall")
    det.chain:SetPoint("TOPLEFT", 10, -70)
    det.who = fs(det, "GameFontDisableSmall")
    det.who:SetPoint("BOTTOMLEFT", 10, 9)
    -- columna derecha: el item
    det.sub = fs(det, "GameFontHighlightSmall")
    det.sub:SetPoint("TOPRIGHT", -10, -26)
    det.sub:SetJustifyH("RIGHT"); det.sub:SetJustifyV("TOP")
    det.vs = fs(det, "GameFontNormalSmall", "RIGHT")
    det.vs:SetPoint("TOPRIGHT", -10, -58)
    det.wishBtn = flatButton(det, 134, 20, L("Add to my list", "Agregar a mi lista"))
    det.wishBtn:SetPoint("BOTTOMRIGHT", -10, 8)
    det.wishBtn:SetScript("OnClick", function()
        local e = UI.selected
        if not e then return end
        LBIS:ToggleWish(frame.slotName, e)
        UI:Refresh(); UI:RefreshWish()
    end)
    det.mapBtn = flatButton(det, 120, 20, L("Show on map", "Ver en el mapa"))
    det.mapBtn:SetPoint("BOTTOMRIGHT", det.wishBtn, "BOTTOMLEFT", -4, 0)
    det.mapBtn:SetScript("OnClick", function()
        if UI.detailZone then LBIS:OpenZoneMap(UI.detailZone)
        elseif UI.detailCont then LBIS:OpenContinentMap(UI.detailCont) end
        LBIS.After(0.1, function() UI:UpdatePins() end)
    end)
    det.mapBtn:Hide()

    frame.foot = fs(frame, "GameFontDisableSmall")
    frame.foot:SetPoint("BOTTOMLEFT", 10, 7)

    -- agarre para redimensionar
    local grip = CreateFrame("Button", nil, frame)
    grip:SetWidth(16); grip:SetHeight(16)
    grip:SetPoint("BOTTOMRIGHT", -2, 2)
    grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
    grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
    grip:SetScript("OnMouseDown", function() frame:StartSizing("BOTTOMRIGHT") end)
    grip:SetScript("OnMouseUp", function()
        frame:StopMovingOrSizing()
        LBIS.db.width = math.floor(frame:GetWidth() + 0.5)
        LBIS.db.height = math.floor(frame:GetHeight() + 0.5)
        UI:Layout(); UI:Refresh()
    end)
    tip(grip, L("Resize", "Redimensionar"), L("Drag to resize the window.", "Arrastrá para cambiar el tamaño."))

    frame:SetScript("OnSizeChanged", function() UI:Layout() end)

    UI:BuildWeightsPanel()
    UI:Layout()
end

---------------------------------------------------------------------------
-- Disposición: se recalcula al redimensionar
---------------------------------------------------------------------------
function UI:Layout()
    if not frame then return end
    local db = LBIS.db
    local h = frame:GetHeight()
    local w = frame:GetWidth()

    -- la barra de filtros se acomoda sola y baja de línea si no entra
    local avail = w - 12
    local x, y, rows = 0, 0, 1
    for _, it in ipairs(frame.barItems) do
        local gap = it.gap or 3
        if x > 0 and x + gap + it.w > avail then
            x = 0; y = y + BAR_ROW; rows = rows + 1
            gap = 0
        elseif x > 0 then
            x = x + gap
        end
        it.b:ClearAllPoints()
        it.b:SetPoint("TOPLEFT", frame.srcBar, "TOPLEFT", x, -y)
        x = x + it.w
    end
    frame.srcBar:SetHeight(rows * BAR_ROW)
    local TOP_H = TOP_BASE + rows * BAR_ROW
    local detH = db.showDetail and DETAIL_H or 0
    frame.detail:SetHeight(DETAIL_H)
    if db.showDetail then frame.detail:Show() else frame.detail:Hide() end
    frame.btnDetail:SetOn(db.showDetail)

    -- la columna de slots también crece con la ventana
    local leftW = math.max(LEFT_W, math.min(340, math.floor(w * 0.26)))
    frame.left:SetWidth(leftW)
    for _, b in ipairs(frame.slotRows) do
        b:SetWidth(leftW - 12)
        b.name:SetWidth(leftW - 126)
    end
    self.slotNameW = leftW - 126

    local bodyH = h - TOP_H - detH - 30
    if bodyH < 120 then bodyH = 120 end
    frame.left:SetHeight(bodyH)
    frame.right:SetHeight(bodyH)
    frame.foot:SetWidth(w - 150)

    -- cuántas filas entran
    local vis = math.floor((bodyH - 28) / ROW_H)
    if vis < 3 then vis = 3 end
    if vis > MAXROWS then vis = MAXROWS end
    self.visible = vis
    for i = 1, vis do
        if not frame.rows[i] then frame.rows[i] = buildListRow(frame.holder, i) end
    end
    for i = vis + 1, #frame.rows do frame.rows[i]:Hide() end

    -- columnas: el ancho sobrante va al origen
    local rw = w - 12 - leftW - 6 - 26
    local nameW = math.max(140, math.min(300, math.floor(rw * 0.30)))
    local srcX = 42 + nameW + 10
    local srcW = math.max(90, rw - srcX - 118)
    self.nameW, self.srcW = nameW, srcW
    for i = 1, vis do
        local r = frame.rows[i]
        r.name:SetWidth(nameW)
        r.src:ClearAllPoints()
        r.src:SetPoint("LEFT", srcX, 0)
        r.src:SetWidth(srcW)
    end
    local dw = w - 32
    local dRight = math.max(170, math.min(300, math.floor(dw * 0.30)))
    local dLeft = dw - dRight - 16
    frame.detail.title:SetWidth(dw)
    frame.detail.obj:SetWidth(dLeft)
    frame.detail.objText:SetWidth(dLeft); frame.detail.objText:SetHeight(28)
    frame.detail.chain:SetWidth(dLeft)
    frame.detail.who:SetWidth(dLeft)
    frame.detail.sub:SetWidth(dRight); frame.detail.sub:SetHeight(30)
    frame.detail.vs:SetWidth(dRight)
    self.dLeft = dLeft
    frame.equipped:SetWidth(math.max(180, rw - 160))
    -- el texto de la ayuda se reparte según el ancho, así que hay que rehacerlo
    if frame.hpanel and frame.hpanel:IsShown() then self:LayoutHelp() end
end

---------------------------------------------------------------------------
-- Panel de pesos
---------------------------------------------------------------------------
---------------------------------------------------------------------------
-- Panel de ayuda
---------------------------------------------------------------------------
-- Cada bloque es {tipo, inglés, español}. Tipos: "h" título de sección,
-- "p" párrafo, "k" línea de clave: valor, "c" comando.
local function helpBlocks()
    local b = {}
    local function add(k, en, es) b[#b + 1] = { k, en, es } end

    add("p", "This addon shows the best gear you can actually get AT YOUR LEVEL, instead of the level 80 BiS that every other addon shows. Everything it knows comes from the server database, so the drop chances are the real ones.",
           "Este addon te muestra el mejor equipo que podés conseguir A TU NIVEL, en vez del BiS de nivel 80 que muestran todos los demás. Todo lo que sabe sale de la base del servidor, así que las probabilidades son las reales.")

    add("h", "Reading the list", "Cómo leer la lista")
    add("p", "The left column is one row per slot with the single best option. Click a slot to see every option for it, grouped by where it comes from.",
           "La columna de la izquierda tiene una fila por slot con la mejor opción. Hacé clic en un slot para ver todas las opciones de ese slot, agrupadas por dónde salen.")
    add("k", "The number after the item", "El número después del item")
    add("p", "How much better it is than what you have equipped, in points of score. Points, not percent: a percentage between two different slots is not comparable.",
           "Cuánto mejor es que lo que tenés puesto, en puntos de puntaje. Puntos y no porcentaje: un porcentaje entre dos slots distintos no se puede comparar.")
    add("k", "A level in orange", "Un nivel en naranja")
    add("p", "You cannot get it yet. It is there because of the \"Look ahead\" selector.",
           "Todavía no lo podés conseguir. Aparece por el selector \"Mirar adelante\".")
    add("k", "Your gear: NN%", "Tu equipo: NN%")
    add("p", "How close what you are wearing is to the best you could be wearing right now.",
           "Qué tan cerca está lo que tenés puesto de lo mejor que podrías tener puesto ahora mismo.")

    add("h", "Where things come from", "De dónde sale cada cosa")
    add("k", "Quest", "Misión")
    add("p", "Filtered by your race, faction and class. The detail panel shows the whole quest chain you need to do first.",
           "Filtradas por tu raza, bando y clase. El panel de detalle te muestra la cadena de misiones que hay que hacer antes.")
    add("k", "Dungeon boss", "Jefe de mazmorra")
    add("p", "Only bosses. Dungeon trash is left out on purpose: from a dungeon what matters is the quests and the bosses.",
           "Solo jefes. El trash de mazmorra queda afuera a propósito: de una mazmorra lo que importa son las misiones y los jefes.")
    add("k", "World / BoE", "Mundo / BoE")
    add("p", "A named mob with its drop chance, or a generic drop from many mobs of a level range. The generic ones are usually cheaper at the auction house.",
           "Un mob con nombre y su probabilidad, o un drop genérico de muchos mobs de un rango de nivel. Los genéricos suelen salir más baratos en la casa de subastas.")
    add("k", "Chest", "Cofre")
    add("p", "World chests. They respawn, so it is worth doing a lap.",
           "Cofres del mundo. Reaparecen, así que conviene dar una vuelta.")
    add("k", "Profession", "Profesión")
    add("p", "Which profession and what skill level it needs. If you have that profession it also shows your own skill, green when you can already craft it. Recipes taught by a trainer are not in the server database, so those are missing.",
           "Qué profesión y qué nivel de habilidad pide. Si tenés esa profesión te muestra además tu habilidad, en verde cuando ya lo podés craftear. Las recetas que enseña un maestro no están en la base del servidor, así que esas faltan.")
    add("k", "Mob (no location)", "Mob (sin ubicación)")
    add("p", "A script summons this mob, so the database has no spawn point for it and it cannot be put on the map. The item still drops.",
           "A este mob lo invoca un script, así que la base no tiene punto de aparición y no se puede marcar en el mapa. El item igual cae.")
    add("k", "Vendor", "Vendedor")
    add("p", "Only vendors that charge gold, filtered by faction. If it needs reputation, it says so.",
           "Solo vendedores que cobran con oro, filtrados por bando. Si pide reputación, te lo avisa.")

    add("h", "The controls on top", "Los controles de arriba")
    add("p", "Class, race, level and spec are detected from your character; change them to plan ahead or for an alt. \"Look ahead\" (+0 to +10) adds what unlocks in the next levels. \"Weapons\" switches between two-hand, one-hand with shield and dual wield.",
           "Clase, raza, nivel y spec se detectan de tu personaje; cambialos para planear o para un alt. \"Mirar adelante\" (+0 a +10) agrega lo que se desbloquea en los próximos niveles. \"Armas\" cambia entre dos manos, una mano con escudo y dos armas.")

    add("h", "Filters", "Filtros")
    add("k", "Armor", "Armadura")
    add("p", "By default it only recommends the armor type your class should wear. Leather on a warrior may score higher, but you lose a lot of armor; the tooltip warns you.",
           "Por defecto solo recomienda el tipo de armadura que te corresponde. El cuero en un guerrero puede puntuar más alto, pero perdés mucha armadura; el tooltip te avisa.")
    add("k", "Zone", "Zona")
    add("p", "Shows only what you can get in one zone. Good for when you arrive somewhere and want to know what is worth doing there.",
           "Muestra solo lo que podés conseguir en una zona. Sirve para cuando llegás a un lado y querés saber qué conviene hacer ahí.")
    add("k", "Drop >= N%", "Drop >= N%")
    add("p", "Minimum chance for a boss drop. There is a separate one for the world: very rare drops are in the data but hidden by default. Use /lbis probmundo 0 to see all of them.",
           "Probabilidad mínima para un drop de jefe. Para el mundo hay otro aparte: los drops muy raros están en los datos pero ocultos por defecto. Con /lbis probmundo 0 los ves todos.")
    add("k", "Only upgrades", "Solo mejoras")
    add("p", "Hides anything that is not better than what you are wearing.",
           "Esconde todo lo que no sea mejor que lo que tenés puesto.")

    add("h", "My list", "Mi lista")
    add("p", "Click the star on a row to pin one item per slot. The floating panel keeps them in view with where to get each one, and you can minimize it to just the title. Items on the list ignore every filter: if you pinned it, you see it.",
           "Hacé clic en la estrella de una fila para fijar un item por slot. El panel flotante los deja a la vista con dónde conseguir cada uno, y lo podés minimizar a solo el título. Los items de la lista ignoran todos los filtros: si lo fijaste, lo ves.")

    add("h", "The map", "El mapa")
    add("p", "A gold pin is the row you have selected. Blue pins are your list. Left click a gold pin to deselect it; right click a blue pin to take that item off the list.",
           "El pin dorado es la fila que tenés seleccionada. Los azules son tu lista. Clic izquierdo en el dorado lo deselecciona; clic derecho en un azul saca ese item de la lista.")

    add("h", "Tags on your bags", "Marcas en las bolsas")
    add("p", "Like Pawn: items in your bags, on a quest reward or at a vendor get a green tag when they are an upgrade for you. Turn it off with /lbis marcas.",
           "Tipo Pawn: los items de tus bolsas, de una recompensa de misión o de un vendedor llevan una marca verde cuando son mejora para vos. Se apaga con /lbis marcas.")

    add("h", "Stat weights", "Pesos de stats")
    add("p", "How much each stat is worth for your spec, which is what decides the ordering. 1.0 is the main stat. The \"Weights\" button lets you change them if you do not agree, and restore them later.",
           "Cuánto vale cada stat para tu spec, que es lo que decide el orden. 1.0 es la stat principal. El botón \"Pesos\" te deja cambiarlos si no estás de acuerdo, y restaurarlos después.")

    add("h", "Commands", "Comandos")
    local cmds = {
        { "/lbis", "open / close", "abrir / cerrar" },
        { "/lbis ayuda", "this panel", "este panel" },
        { "/lbis idioma <auto|es|en>", "language", "idioma" },
        { "/lbis nivel <N>", "simulate level N", "simular nivel N" },
        { "/lbis adelante <0-10>", "look-ahead levels", "niveles a mirar adelante" },
        { "/lbis spec <auto|clave>", "spec", "spec" },
        { "/lbis modo <2h|1h|dw>", "weapon setup", "tipo de armas" },
        { "/lbis prob <N>", "minimum boss drop chance", "prob. mínima de drop de jefe" },
        { "/lbis probmundo <N>", "minimum world drop chance", "prob. mínima de drop del mundo" },
        { "/lbis misiones", "show / hide quests", "mostrar u ocultar misiones" },
        { "/lbis mazmorras", "show / hide dungeon bosses", "mostrar u ocultar jefes de mazmorra" },
        { "/lbis mundo", "show / hide world drops", "mostrar u ocultar drops del mundo" },
        { "/lbis cofres", "show / hide chests", "mostrar u ocultar cofres" },
        { "/lbis profesion", "show / hide professions", "mostrar u ocultar profesiones" },
        { "/lbis misprof", "only professions you have", "solo las profesiones que tenés" },
        { "/lbis mobs", "show / hide mobs with no location", "mostrar u ocultar mobs sin ubicación" },
        { "/lbis vendedor", "show / hide vendors", "mostrar u ocultar vendedores" },
        { "/lbis armadura <toda|mejor|placas>", "armor filter", "filtro de armadura" },
        { "/lbis calidad <2|3|4>", "minimum quality", "calidad mínima" },
        { "/lbis zona <todas|aca>", "filter by zone", "filtrar por zona" },
        { "/lbis pines", "map pins", "pines en el mapa" },
        { "/lbis hechas", "hide / show done quests", "ocultar o mostrar misiones hechas" },
        { "/lbis mejoras", "upgrades only", "solo mejoras" },
        { "/lbis marcas", "upgrade tags on bags and quests", "marcas de mejora en bolsas y misiones" },
        { "/lbis comparar", "compare without holding Shift", "comparar sin apretar Shift" },
        { "/lbis detalle", "detail panel", "panel de detalle" },
        { "/lbis lista", "show / hide my list", "mostrar u ocultar mi lista" },
        { "/lbis limpiarlista", "empty my list", "vaciar mi lista" },
        { "/lbis tamano <ancho> <alto>", "window size", "tamaño de la ventana" },
        { "/lbis escala <0.6-1.4>", "window scale", "escala de la ventana" },
        { "/lbis minimapa", "minimap button", "botón del minimapa" },
        { "/lbis peso <stat> <valor>", "set one stat weight", "poner el peso de una stat" },
        { "/lbis pesos", "weights panel", "panel de pesos" },
        { "/lbis reset", "restore default weights", "restaurar los pesos por defecto" },
    }
    for _, c in ipairs(cmds) do
        add("c", c[1] .. "  |cff8a8f99" .. c[2] .. "|r", c[1] .. "  |cff8a8f99" .. c[3] .. "|r")
    end

    add("h", "Language", "Idioma")
    add("p", "The button next to \"?\" cycles between AUTO, ES and EN. AUTO follows your game client. Item, quest and NPC names come from the server, so those appear in whatever language your server has them in, which is usually English even on a Spanish client.",
           "El botón al lado de \"?\" rota entre AUTO, ES e EN. AUTO sigue a tu cliente del juego. Los nombres de items, misiones y NPCs los pone el servidor, así que esos salen en el idioma que los tenga tu servidor, que suele ser inglés aunque el cliente esté en español.")

    add("h", "Relics", "Reliquias")
    add("p", "Librams, idols, totems and sigils do their work through a spell, not through stats, so there is nothing to score. They are listed by quality and level, without an upgrade number, and they are left out of the \"Your gear\" percentage, because counting something it cannot judge would be lying to you.",
           "Los libritos, ídolos, tótems y sigilos hacen lo suyo con un hechizo, no con stats, así que no hay nada que puntuar. Se listan por calidad y nivel, sin número de mejora, y quedan fuera del porcentaje de \"Tu equipo\", porque contar algo que no sabe juzgar sería mentirte.")

    add("h", "What it does not cover", "Lo que no cubre")
    add("p", "No raids. No PvP sets: the database has 31 items with resilience in total, all level 40 and up, so a PvP mode would have nothing to show. Recipes taught by a trainer are missing. It is made for 3.3.5a private servers and reads the server database, so a server with custom items will not show those.",
           "Sin bandas. Sin sets de PvP: la base tiene 31 items con temple en total, todos de nivel 40 para arriba, así que un modo PvP no tendría nada que mostrar. Faltan las recetas que enseña un maestro. Está hecho para servidores privados de 3.3.5a y lee la base del servidor, así que un servidor con items propios no los va a mostrar.")
    add("p", "The stat weights for the 32 specs are a starting point, not gospel: they come from the usual WotLK stat priorities, and nobody has played every spec to tune them. If one looks wrong to you, the \"Weights\" button fixes it in ten seconds.",
           "Los pesos de stats de las 32 specs son un punto de partida, no la verdad revelada: salen de las prioridades conocidas de WotLK y nadie jugó cada spec para afinarlos. Si alguno te parece mal, el botón \"Pesos\" lo arregla en diez segundos.")
    return b
end

function UI:BuildHelpPanel()
    if frame.hpanel then return end
    local p = panel(frame, C.panelAlt, true)
    p:SetPoint("TOPLEFT", frame, "TOPLEFT", 40, -50)
    p:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -40, 40)
    p:SetFrameLevel(frame:GetFrameLevel() + 30)
    p:EnableMouse(true)
    p:Hide()

    local head = fs(p, "GameFontNormal")
    head:SetPoint("TOPLEFT", 12, -9)
    head:SetTextColor(C.gold[1], C.gold[2], C.gold[3])
    head:SetText(L("How to use LevelingBiS", "Cómo se usa LevelingBiS"))

    local cb = flatButton(p, 22, 18, "X")
    cb:SetPoint("TOPRIGHT", -8, -8)
    cb:SetScript("OnClick", function() p:Hide() end)

    local sf = CreateFrame("ScrollFrame", "LevelingBiSHelpScroll", p, "UIPanelScrollFrameTemplate")
    sf:SetPoint("TOPLEFT", 12, -32)
    sf:SetPoint("BOTTOMRIGHT", -30, 12)
    local body = CreateFrame("Frame", nil, sf)
    body:SetWidth(10); body:SetHeight(10)
    sf:SetScrollChild(body)
    -- la rueda del mouse no viene dada por el template en 3.3.5a
    sf:EnableMouseWheel(true)
    sf:SetScript("OnMouseWheel", function(self, delta)
        local cur = self:GetVerticalScroll() or 0
        local max = self:GetVerticalScrollRange() or 0
        local nxt = cur - (delta or 0) * 40
        if nxt < 0 then nxt = 0 elseif nxt > max then nxt = max end
        self:SetVerticalScroll(nxt)
    end)
    p.scroll, p.body, p.lines = sf, body, {}
    frame.hpanel = p
    self:LayoutHelp()
end

-- El texto se mide después de ponerlo, porque 3.3.5a no da la altura de un
-- FontString hasta que tiene contenido y ancho.
function UI:LayoutHelp()
    local p = frame and frame.hpanel
    if not p then return end
    -- El ancho sale del marco padre y no del panel: con anclas TOPLEFT +
    -- BOTTOMRIGHT, el panel todavía no tiene ancho propio la primera vez.
    -- 80 son los márgenes laterales del panel y 56 el borde interno más la
    -- barra de scroll.
    local w = math.max(220, (frame:GetWidth() or 980) - 80 - 56)
    p.body:SetWidth(w)
    local blocks = p.blocks
    if not blocks then
        blocks = helpBlocks()
        p.blocks = blocks
    end
    local y = 0
    for i, blk in ipairs(blocks) do
        local line = p.lines[i]
        if not line then
            line = p.body:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
            line:SetJustifyH("LEFT")
            p.lines[i] = line
        end
        local kind = blk[1]
        local txt = L(blk[2], blk[3])
        if kind == "h" then
            y = y + (i > 1 and 12 or 0)
            line:SetTextColor(C.gold[1], C.gold[2], C.gold[3])
            txt = txt:upper()
        elseif kind == "k" then
            line:SetTextColor(0.65, 0.80, 0.95)
        elseif kind == "c" then
            line:SetTextColor(0.85, 0.87, 0.92)
        else
            line:SetTextColor(0.78, 0.80, 0.84)
        end
        line:SetWidth(kind == "c" and (w - 8) or w)
        line:SetText(txt)
        line:ClearAllPoints()
        line:SetPoint("TOPLEFT", p.body, "TOPLEFT", kind == "c" and 8 or 0, -y)
        local h = line:GetStringHeight() or 12
        if type(h) ~= "number" or h < 10 then h = 12 end
        y = y + h + (kind == "c" and 2 or 4)
    end
    p.body:SetHeight(math.max(y, 10))
end

function UI:ToggleHelp()
    self:BuildHelpPanel()
    local p = frame.hpanel
    if p:IsShown() then
        p:Hide()
    else
        self:LayoutHelp()
        if p.scroll and p.scroll.SetVerticalScroll then p.scroll:SetVerticalScroll(0) end
        p:Show()
        LBIS.db.seenHelp = true
        -- La altura de un texto que se parte en varias líneas no es confiable
        -- hasta que el marco se dibujó, así que se recalcula en el primer
        -- frame; si no, el contenido queda cortado abajo.
        p.redone = false
        p:SetScript("OnUpdate", function(self)
            if not self.redone then
                self.redone = true
                UI:LayoutHelp()
            end
            self:SetScript("OnUpdate", nil)
        end)
    end
end

---------------------------------------------------------------------------
-- Idioma
---------------------------------------------------------------------------
local LANG_ORDER = { "auto", "es", "en" }
local LANG_LABEL = { auto = "AUTO", es = "ES", en = "EN" }

-- Los textos que se escriben una sola vez al armar la ventana hay que volver a
-- escribirlos; el resto se rehace solo en Refresh().
function UI:RelabelStatic()
    if not frame then return end
    local b = frame
    local function set(btn, en, es)
        if btn and btn.text then btn.text:SetText(L(en, es)) end
    end
    set(b.btnWeights, "Weights", "Pesos")
    set(b.btnList, "My list", "Mi lista")
    set(b.btnDetail, "Detail", "Detalle")
    for _, dd in ipairs({ b.ddClass, b.ddRace, b.ddSpec, b.ddLevel, b.ddMode, b.ddLook }) do
        if dd and dd.label and dd.pair then dd.label:SetText(L(dd.pair[1], dd.pair[2])) end
    end
    for _, sb in ipairs(b.srcButtons or {}) do
        local n = LBIS.SRC_NAMES[sb.key]
        if n and sb.text then sb.text:SetText(L(n[1], n[2])) end
    end
    if b.hpanel then
        b.hpanel.blocks = nil          -- la ayuda se regenera en el otro idioma
        if b.hpanel.head then
            b.hpanel.head:SetText(L("How to use LevelingBiS", "Cómo se usa LevelingBiS"))
        end
        if b.hpanel:IsShown() then self:LayoutHelp() end
    end
end

function UI:SetLang(v)
    LBIS.db.lang = v
    LBIS:ApplyLang()
    if frame and frame.btnLang then
        frame.btnLang.text:SetText(LANG_LABEL[v] or "AUTO")
    end
    self:RelabelStatic()
    if frame and frame:IsShown() then self:Layout(); self:Refresh() end
    if self.wishFrame then self:BuildWish(); self:RefreshWish() end
    LBIS.Print(L("Language: ", "Idioma: ") .. (LANG_LABEL[v] or "AUTO") ..
        L(" - if any text stays in the old language, /reload fixes it.",
          " - si algún texto queda en el idioma anterior, con /reload se acomoda."))
end

function UI:CycleLang()
    local cur = LBIS.db.lang or "auto"
    local i = 1
    for n, v in ipairs(LANG_ORDER) do if v == cur then i = n end end
    self:SetLang(LANG_ORDER[(i % #LANG_ORDER) + 1])
end

-- Para /lbis ayuda: abre la ventana si estaba cerrada y muestra el panel.
function UI:ShowHelp()
    self:Build()
    if frame and not frame:IsShown() then frame:Show(); self:Refresh() end
    self:BuildHelpPanel()
    if frame.hpanel:IsShown() then frame.hpanel:Hide() end
    self:ToggleHelp()
end

function UI:BuildWeightsPanel()
    if frame.wpanel then return end
    local p = panel(frame, C.panelAlt, true)
    p:SetWidth(300); p:SetHeight(330)
    p:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -8, -58)
    p:SetFrameLevel(frame:GetFrameLevel() + 20)
    p:EnableMouse(true)
    p:Hide()
    p.header = fs(p, "GameFontNormal")
    p.header:SetPoint("TOPLEFT", 10, -8)
    p.header:SetTextColor(C.gold[1], C.gold[2], C.gold[3])
    local cb = flatButton(p, 20, 16, "X")
    cb:SetPoint("TOPRIGHT", -6, -6)
    cb:SetScript("OnClick", function() p:Hide() end)
    local info = fs(p, "GameFontDisableSmall")
    info:SetPoint("TOPLEFT", 10, -26)
    info:SetWidth(280)
    info:SetText(L("Higher value = the stat matters more. 1.0 is the main stat.",
        "Más valor = la stat pesa más. 1.0 es la stat principal."))
    p.rows = {}
    for i = 1, 11 do
        local row = CreateFrame("Frame", nil, p)
        row:SetWidth(280); row:SetHeight(20)
        row:SetPoint("TOPLEFT", 10, -46 - (i - 1) * 21)
        row.label = fs(row, "GameFontHighlightSmall")
        row.label:SetPoint("LEFT", 0, 0); row.label:SetWidth(130)
        local box = CreateFrame("EditBox", nil, row, "InputBoxTemplate")
        box:SetWidth(46); box:SetHeight(17)
        box:SetPoint("LEFT", 140, 0)
        box:SetAutoFocus(false); box:SetJustifyH("CENTER"); box:SetMaxLetters(5)
        box:SetScript("OnEnterPressed", function(self)
            local v = tonumber(self:GetText())
            self:ClearFocus()
            if v and row.statId then
                local ctx = LBIS:GetContext()
                LBIS.db.weights[ctx.spec.key] = LBIS.db.weights[ctx.spec.key] or {}
                LBIS.db.weights[ctx.spec.key][row.statId] = v
                UI:Refresh()
            end
        end)
        box:SetScript("OnEscapePressed", function(self) self:ClearFocus(); UI:RefreshWeights() end)
        row.box = box
        p.rows[i] = row
    end
    local rst = flatButton(p, 130, 20, L("Restore defaults", "Restaurar por defecto"))
    rst:SetPoint("BOTTOMLEFT", 10, 10)
    rst:SetScript("OnClick", function()
        LBIS.db.weights[LBIS:GetContext().spec.key] = nil
        UI:Refresh()
    end)
    frame.wpanel = p
end

function UI:ToggleWeights()
    if frame.wpanel:IsShown() then frame.wpanel:Hide() else frame.wpanel:Show(); self:RefreshWeights() end
end

function UI:RefreshWeights()
    local p = frame.wpanel
    if not p or not p:IsShown() then return end
    local ctx = LBIS:GetContext()
    if not ctx.supported then return end
    p.header:SetText(L("Stat weights", "Pesos de stats") .. " - " .. L(ctx.spec.en, ctx.spec.es))
    local ids = {}
    for id in pairs(ctx.w) do ids[#ids + 1] = id end
    table.sort(ids, function(a, b)
        if ctx.w[a] ~= ctx.w[b] then return ctx.w[a] > ctx.w[b] end
        return a < b
    end)
    for i, row in ipairs(p.rows) do
        local id = ids[i]
        if id then
            row:Show(); row.statId = id
            local n = LBIS.STAT_NAMES[id]
            row.label:SetText(n and L(n[1], n[2]) or ("#" .. id))
            row.box:SetText(tostring(ctx.w[id]))
        else
            row:Hide(); row.statId = nil
        end
    end
end

---------------------------------------------------------------------------
-- Acciones
---------------------------------------------------------------------------
function UI:SetLevel(n)
    n = math.max(1, math.min(80, n))
    LBIS.db.levelOverride = (n == UnitLevel("player")) and nil or n
    self:Refresh()
end

---------------------------------------------------------------------------
-- Lista
---------------------------------------------------------------------------
function UI:BuildDisplayList()
    local db = LBIS.db
    local ctx = LBIS:GetContext()
    local slot = frame.slotName
    local sections, counts, cur = LBIS:RankBySource(slot, ctx)
    local list = {}
    local eqLinks = {}
    for _, invId in ipairs(LBIS.SLOT_INV[slot]) do
        local link = GetInventoryItemLink("player", invId)
        if link then eqLinks[#eqLinks + 1] = link end
    end
    local active = { Q = db.useQuests, D = db.useDungeons, W = db.useWorld, V = db.useVendor,
                     C = db.useChests, P = db.useProf, M = db.useMobs }
    for _, k in ipairs(LBIS.SRC_ORDER) do
        if active[k] then
            local shown = {}
            for _, e in ipairs(sections[k]) do
                if (not db.onlyUpgrades) or cur <= 0 or e.score > cur * 1.005 then
                    shown[#shown + 1] = e
                    if #shown >= db.topN then break end
                end
            end
            list[#list + 1] = { header = true, key = k, count = counts[k], shown = #shown }
            if not db.collapsed[k] then
                for i, e in ipairs(shown) do
                    list[#list + 1] = { entry = e, rank = i, cur = cur }
                end
                if #shown == 0 then list[#list + 1] = { emptyFor = k } end
            end
        end
    end
    return list, cur, ctx, eqLinks
end

function UI:UpdateList()
    local list = self.list
    if not list then return end
    local db = LBIS.db
    local ctx = self.ctx
    local vis = self.visible or 10
    FauxScrollFrame_Update(frame.scroll, #list, vis, ROW_H)
    local offset = FauxScrollFrame_GetOffset(frame.scroll)
    local missing = false
    local sel = self.selected

    for i = 1, vis do
        local row = frame.rows[i]
        if not row then break end
        local d = list[i + offset]
        row.itemId = nil; row.headerKey = nil; row.entry = nil
        if not d then
            row:Hide()
        else
            row:Show()
            if d.header then
                local n = LBIS.SRC_NAMES[d.key]
                row.headerKey = d.key
                row.bg:SetVertexColor(0.16, 0.17, 0.21, 1)
                row.hTitle:Show(); row.hCount:Show(); row.hToggle:Show()
                row.rank:SetText(""); row.icon:SetTexture(nil); row.name:SetText("")
                row.src:SetText(""); row.gain:SetText(""); row.score:SetText("")
                row.star:Hide()
                row.hTitle:SetText("|c" .. LBIS.SRC_COLOR[d.key] .. L(n[1], n[2]) .. "|r")
                local cnt = (d.count == 0) and L("nothing available", "nada disponible")
                    or string.format(L("top %d of %d usable", "mejores %d de %d usables"), d.shown, d.count)
                row.hCount:SetText("|cff8a8f99" .. cnt .. "|r")
                row.hCount:ClearAllPoints()
                row.hCount:SetPoint("LEFT", row.hTitle, "RIGHT", 10, 0)
                row.hToggle:SetText(db.collapsed[d.key] and "+" or "-")
            elseif d.emptyFor then
                row.bg:SetVertexColor(0, 0, 0, 0)
                row.hTitle:Hide(); row.hCount:Hide(); row.hToggle:Hide()
                row.rank:SetText(""); row.icon:SetTexture(nil)
                local hint = L("- nothing here -", "- nada acá -")
                if db.armorFilter ~= "all" then
                    hint = hint .. L("  (try 'Armor: All')", "  (probá 'Armadura: Toda')")
                end
                row.name:SetText("|cff666666" .. hint .. "|r")
                row.src:SetText(""); row.gain:SetText(""); row.score:SetText("")
                row.star:Hide()
            else
                local e = d.entry
                row.hTitle:Hide(); row.hCount:Hide(); row.hToggle:Hide()
                if sel and sel.id == e.id and sel.kind == e.kind then
                    row.bg:SetVertexColor(C.sel[1], C.sel[2], C.sel[3], 0.75)
                else
                    row.bg:SetVertexColor(1, 1, 1, (i % 2 == 0) and 0.022 or 0)
                end
                row.itemId = e.id; row.entry = e
                local name, _, quality, tex, ok = itemDisplay(e.id)
                if not ok then missing = true end
                row.rank:SetText(tostring(d.rank))
                row.icon:SetTexture(tex)
                local q = quality or e.q or 2
                local tags = ""
                if e.soon then tags = tags .. " |cffffd100[" .. e.avail .. "]|r" end
                if e.boe then tags = tags .. " |cff8a8f99[BoE]|r" end
                if e.done then tags = tags .. " |cffcc7744[" .. L("done", "ya hecha") .. "]|r" end
                local budget = (self.nameW or 180) - 13 * (e.soon and 1 or 0) - 24 * (e.boe and 1 or 0)
                    - 52 * (e.done and 1 or 0)
                row.name:SetText("|c" .. (QUALITY_HEX[q] or "ffffffff") .. fitText(name, budget) .. "|r" .. tags)
                local it = LBIS.items[e.id]
                local srcTxt = LBIS:SourceText(e.src, it)
                local stats = statSummary(e.id, ctx.w, 2)
                if stats ~= "" then srcTxt = srcTxt .. "  |cff5c6370" .. stats .. "|r" end
                row.src:SetText(srcTxt)
                if row.src:GetStringWidth() > (self.srcW or 200) then
                    row.src:SetText(fitText(stripColors(srcTxt), self.srcW or 200, "GameFontDisableSmall"))
                end
                row.gain:SetText(pctText(LBIS:GainPct(e.score, d.cur)))
                row.score:SetText(string.format("|cffbfc6d4%.1f|r", e.score))
                row.star:Show()
                if LBIS:IsWished(frame.slotName, e.id) then
                    row.star.check:Show()
                    row.star:SetBackdropBorderColor(0.85, 0.70, 0.20, 1)
                else
                    row.star.check:Hide()
                    row.star:SetBackdropBorderColor(0.30, 0.33, 0.40, 1)
                end
            end
        end
    end

    if missing and not UI.retrying then
        UI.retrying = true
        LBIS.After(1.0, function() UI.retrying = false; UI:Refresh() end)
    end
end

---------------------------------------------------------------------------
-- Panel de detalle
---------------------------------------------------------------------------
function UI:UpdateDetail()
    local det = frame.detail
    if not LBIS.db.showDetail or not det:IsShown() then return end
    local e = self.selected
    self.detailZone, self.detailCont = nil, nil
    det.mapBtn:Hide()
    local function blank()
        det.obj:SetText(""); det.objText:SetText(""); det.chain:SetText("")
        det.who:SetText(""); det.sub:SetText(""); det.vs:SetText("")
    end
    if not e then
        det.title:SetText("|cff8a8f99" .. L("Click a row to see the full detail",
            "Hacé clic en una fila para ver el detalle") .. "|r")
        blank()
        det.wishBtn:Hide()
        return
    end
    det.wishBtn:Show()
    local inList = LBIS:IsWished(frame.slotName, e.id)
    det.wishBtn.text:SetText(inList and L("Remove from list", "Quitar de la lista")
                                     or L("Add to my list", "Agregar a mi lista"))
    det.wishBtn:SetOn(inList)

    local name, _, quality = itemDisplay(e.id)
    local q = quality or e.q or 2
    local it = LBIS.items[e.id]
    local head = "|c" .. (QUALITY_HEX[q] or "ffffffff") .. name .. "|r"
    head = head .. string.format("  |cff8a8f99%s %d|r", L("level", "nivel"), e.avail)
    if e.soon then head = head .. "  |cffffd100" .. L("(not yet)", "(todavía no)") .. "|r" end
    if e.boe then head = head .. "  |cff8a8f99[BoE]|r" end
    if it and it[LBIS.F.CLASS] == 4 then
        local an = LBIS.ARMOR_SUB_NAMES[it[LBIS.F.SUB]]
        if an then head = head .. "  |cff7b8291" .. L(an[1], an[2]) .. "|r" end
    end
    det.title:SetText(head)

    -- columna derecha: stats y comparación
    det.sub:SetText("|cff9ea5b2" .. statSummary(e.id, self.ctx.w, 6, true) .. "|r")
    local cur = LBIS:EquippedScore(frame.slotName, self.ctx)
    local g = LBIS:GainPct(e.score, cur)
    if cur <= 0 then
        det.vs:SetText("|cff66ccff" .. L("fills an empty slot", "ocupa un slot vacío") .. "|r")
    else
        det.vs:SetText(string.format("%s %s", pctText(g), L("vs equipped", "vs lo equipado")))
    end

    det.chain:SetText("")
    local src = e.src
    if src.kind == "Q" then
        local qd = src.quest
        local lvlTxt
        if qd[4] and qd[4] > 0 then
            lvlTxt = string.format(L("needs level %d, quest level %d", "pide nivel %d, misión de nivel %d"),
                qd[3], qd[4])
        else
            lvlTxt = string.format(L("needs level %d", "pide nivel %d"), qd[3])
        end
        local doneTag = src.done and ("  |cffcc7744" ..
            L("you already did this quest: the reward is gone", "ya hiciste esta misión: la recompensa ya no está") .. "|r") or ""
        det.obj:SetText(string.format("|cffffd100%s|r  |cff8a8f99(%s)|r%s", L(qd[1], qd[2]), lvlTxt, doneTag))
        det.objText:SetText(qd[9] ~= "" and qd[9] or "")
        -- cadena de misiones previas
        local chain = LBIS:QuestChain(src.id)
        if #chain > 1 then
            local pending, _, known = LBIS:ChainPending(src.id)
            local parts = {}
            local from = math.max(1, #chain - 4)
            if from > 1 then parts[#parts + 1] = "..." end
            for i = from, #chain do
                local cq = LBIS.quests[chain[i]]
                local nm2 = cq and L(cq[1], cq[2]) or ("#" .. chain[i])
                if i == #chain then
                    parts[#parts + 1] = "|cffffd100" .. nm2 .. "|r"
                else
                    local st = LBIS:QuestStatus(chain[i])
                    local col = (st == "done") and "ff40d050" or (st == "todo") and "ffcc7744" or "ff8a8f99"
                    parts[#parts + 1] = "|c" .. col .. nm2 .. "|r"
                end
            end
            local label
            if not known then
                label = L("Chain (can't tell which you did): ", "Cadena (no puedo saber cuáles hiciste): ")
            elseif pending > 0 then
                label = string.format(L("|cffcc7744%d quest(s) missing first:|r ", "|cffcc7744te faltan %d misión(es) antes:|r "), pending)
            else
                label = L("|cff40d050Chain done:|r ", "|cff40d050Cadena hecha:|r ")
            end
            det.chain:SetText(label .. table.concat(parts, " > "))
        end
        local giver = qd[7] ~= 0 and LBIS.npcs[qd[7]]
        local ender = qd[10] ~= 0 and LBIS.npcs[qd[10]]
        local zname = LBIS:ZoneFileName(LBIS:SourceZoneFile(src))
        if not zname then
            local zone = LBIS.zones[qd[5]]
            zname = zone and L(zone[1], zone[2]) or nil
        end
        local bits = {}
        if giver then bits[#bits + 1] = L("Given by: ", "Te la da: ") .. L(giver[1], giver[2]) end
        if zname then bits[#bits + 1] = zname end
        if ender and qd[10] ~= qd[7] then
            bits[#bits + 1] = L("turn in to: ", "entregás a: ") .. L(ender[1], ender[2])
        end
        det.who:SetText(table.concat(bits, "  -  "))
        local openZone = qd[5]
        local pz = qd[7] ~= 0 and LBIS.npcPins[qd[7]]
        if pz then
            for zid, zfe in pairs(LBIS.zoneFile) do
                if zfe[1] == pz[1] then openZone = zid; break end
            end
        end
        if LBIS:CanOpenZone(openZone) then
            self.detailZone = openZone
            det.mapBtn.text:SetText(L("Show on map", "Ver en el mapa"))
            det.mapBtn:Show()
        end
    elseif src.kind == "D" then
        local d = LBIS.dungeons[src.map]
        local n = LBIS.npcs[src.npc]
        det.obj:SetText(string.format("|cff69ccf0%s|r  |cff8a8f99(%s %d-%d)|r",
            d and L(d[1], d[2]) or "?", L("levels", "niveles"), d and d[3] or 0, d and d[4] or 0))
        det.objText:SetText(string.format(L("Drops from %s, about %s of the time.",
            "Lo suelta %s, alrededor del %s de las veces."), n and L(n[1], n[2]) or "?",
            LBIS.Pct(src.chance)))
        det.who:SetText(L("Boss", "Jefe"))
    elseif src.kind == "W" then
        local cont = LBIS.continents[src.cont]
        det.obj:SetText("|cff9d9d9d" .. L("World drop", "Drop del mundo") .. "|r")
        if src.npc then
            local n = LBIS.npcs[src.npc]
            det.objText:SetText(string.format(L("Drops from %s (level %d-%d), about %s.",
                "Lo suelta %s (nivel %d-%d), alrededor del %s."),
                n and L(n[1], n[2]) or "?", src.lo, src.hi, LBIS.Pct(src.chance)))
        else
            det.objText:SetText(string.format(L("Drops from many mobs of level %d-%d. Often cheaper at the auction house.",
                "Lo sueltan muchos mobs de nivel %d-%d. Suele salir más barato en la casa de subastas."),
                src.lo, src.hi))
        end
        det.who:SetText(cont and L(cont[1], cont[2]) or "")
        if LBIS:CanOpenContinent(src.cont) then
            self.detailCont = src.cont
            det.mapBtn.text:SetText(L("Show continent", "Ver el continente"))
            det.mapBtn:Show()
        end
    elseif src.kind == "C" then
        local o = LBIS.npcs[-src.obj]
        local zf = LBIS:SourceZoneFile(src)
        det.obj:SetText("|cffd9a441" .. L("Chest", "Cofre") .. "|r  " ..
            (o and L(o[1], o[2]) or ""))
        det.objText:SetText(string.format(L("Found in a chest, about %s per open. Chests respawn, so it is worth a lap.",
            "Sale de un cofre, alrededor del %s por apertura. Los cofres reaparecen, así que conviene dar una vuelta."),
            LBIS.Pct(src.chance)))
        det.who:SetText(LBIS:ZoneFileName(zf) or "")
        local z = LBIS:ZoneIdByFile(zf)
        if z and LBIS:CanOpenZone(z) then
            self.detailZone = z
            det.mapBtn.text:SetText(L("Show on map", "Ver en el mapa"))
            det.mapBtn:Show()
        end
    elseif src.kind == "P" then
        local sk = LBIS.skills[src.skill]
        local rec = LBIS.recipes and LBIS.recipes[src.recipe]
        det.obj:SetText("|cffb07cd9" .. (sk and L(sk[1], sk[2]) or "?") .. "|r  " ..
            string.format(L("skill %d", "habilidad %d"), src.rank))
        if src.have then
            if src.have >= src.rank then
                det.objText:SetText(string.format(L("You can craft it: your skill is %d.",
                    "Lo podés craftear: tu habilidad es %d."), src.have))
            else
                det.objText:SetText(string.format(L("You have %d of %d skill, %d to go.",
                    "Tenés %d de %d de habilidad, te faltan %d."),
                    src.have, src.rank, src.rank - src.have))
            end
        else
            det.objText:SetText(L("You do not have this profession. Someone else can craft it for you.",
                "No tenés esta profesión. Te lo puede craftear otra persona."))
        end
        det.who:SetText(rec and L(rec[1], rec[2]) or "")
    elseif src.kind == "M" then
        local n = LBIS.npcs[src.npc]
        det.obj:SetText("|cff8f8f8f" .. L("Mob drop", "Lo suelta un mob") .. "|r")
        det.objText:SetText(string.format(L("Drops from %s (level %d-%d), about %s. The database has no spawn point for this mob, usually because a script summons it, so it cannot be put on the map.",
            "Lo suelta %s (nivel %d-%d), alrededor del %s. La base no tiene punto de aparición para este mob, casi siempre porque lo invoca un script, así que no se puede marcar en el mapa."),
            n and L(n[1], n[2]) or "?", src.lo, src.hi, LBIS.Pct(src.chance)))
        det.who:SetText(L("Location unknown", "Ubicación desconocida"))
    else
        local n = LBIS.npcs[src.npc]
        local cont = LBIS.continents[src.cont]
        det.obj:SetText("|cff40c057" .. L("Vendor", "Vendedor") .. "|r")
        local rep = ""
        if it and it[LBIS.F.REP] and it[LBIS.F.REP] > 0 then
            local fac = LBIS.factions[it[LBIS.F.REP]]
            rep = "  |cffff8040" .. L("requires reputation with ", "pide reputación con ")
                .. (fac and L(fac[1], fac[2]) or "?") .. "|r"
        end
        det.objText:SetText(string.format(L("Sold by %s for gold.", "Lo vende %s por oro."),
            n and L(n[1], n[2]) or "?") .. rep)
        det.who:SetText(cont and L(cont[1], cont[2]) or "")
    end
end

---------------------------------------------------------------------------
-- Refresco completo
---------------------------------------------------------------------------
function UI:Refresh()
    if not frame or not frame:IsShown() then return end
    local db = LBIS.db
    local ctx = LBIS:GetContext()
    self.ctx = ctx

    if not ctx.supported then
        frame.slotTitle:SetText(L("This class is not supported", "Esta clase no está soportada"))
        for _, r in ipairs(frame.rows) do r:Hide() end
        for _, b in ipairs(frame.slotRows) do b:Hide() end
        return
    end

    local cn = LBIS.CLASS_NAMES[ctx.class]
    UIDropDownMenu_SetText(frame.ddClass.dd, cn and L(cn[1], cn[2]) or ctx.class)
    local rn = LBIS.RACE_NAMES[ctx.race]
    UIDropDownMenu_SetText(frame.ddRace.dd, rn and L(rn[1], rn[2]) or ctx.race)
    UIDropDownMenu_SetText(frame.ddSpec.dd,
        (db.specAuto and ctx.class == ctx.realClass and "* " or "") .. L(ctx.spec.en, ctx.spec.es))
    UIDropDownMenu_SetText(frame.ddLevel.dd,
        ctx.level == ctx.realLevel and string.format(L("%d (you)", "%d (tú)"), ctx.level) or tostring(ctx.level))
    UIDropDownMenu_SetText(frame.ddMode.dd, L(LBIS.MODE_NAMES[ctx.mode][1], LBIS.MODE_NAMES[ctx.mode][2]))
    UIDropDownMenu_SetText(frame.ddLook.dd,
        db.lookahead == 0 and L("Only my level", "Solo mi nivel") or ("+" .. db.lookahead))
    frame.levelBox:SetText(tostring(ctx.level))

    local flagOf = { Q = db.useQuests, D = db.useDungeons, W = db.useWorld, V = db.useVendor,
                     C = db.useChests, P = db.useProf, M = db.useMobs }
    for _, b in ipairs(frame.srcButtons) do b:SetOn(flagOf[b.key] and true or false) end
    frame.btnUpg:SetOn(db.onlyUpgrades)
    frame.btnCmp:SetOn(db.autoCompare)
    frame.btnDetail:SetOn(db.showDetail)
    frame.btnChance.text:SetText(string.format(L("Drop >= %d%%", "Drop >= %d%%"), db.minChance))
    frame.btnTop.text:SetText(string.format(L("Top %d", "Top %d"), db.topN))
    local am = LBIS.ARMOR_NAMES[db.armorFilter] or LBIS.ARMOR_NAMES.pref
    -- "Placas" ya no sirve de etiqueta fija: para un pícaro es cuero y para un
    -- mago tela. Se muestra el nombre de la armadura que le toca a esta clase.
    local heavySub = LBIS:ArmorPref(ctx.class)[2]
    local prefSub = LBIS:PreferredArmor(math.min(80, ctx.level + db.lookahead), ctx.class)
    local function subName(sub)
        local n = LBIS.ARMOR_SUB_NAMES[sub]
        return n and L(n[1], n[2]) or "?"
    end
    local amShort = db.armorFilter == "all" and L("All", "Toda")
        or db.armorFilter == "plate" and subName(heavySub)
        or subName(prefSub)
    frame.btnArmor.text:SetText(L("Armor: ", "Armadura: ") .. amShort)
    frame.btnArmor:SetOn(db.armorFilter ~= "all")
    local qn = { [2] = L("Green+", "Verde+"), [3] = L("Blue+", "Azul+"), [4] = L("Epic", "Épico") }
    frame.btnQual.text:SetText(L("Quality: ", "Calidad: ") .. (qn[db.minQuality] or "?"))
    frame.btnQual:SetOn(db.minQuality > 2)
    frame.btnDone:SetOn(db.hideDoneQuests)
    local az = LBIS:ActiveZone()
    if not db.zoneFilter then
        frame.btnZone.text:SetText(L("Zone: all", "Zona: todas"))
    elseif db.zoneFilter == "CURRENT" then
        frame.btnZone.text:SetText(L("Zone: here", "Zona: acá") ..
            (az and (" (" .. fitText(LBIS:ZoneFileName(az), 70) .. ")") or " (?)"))
    else
        frame.btnZone.text:SetText(L("Zone: ", "Zona: ") .. fitText(LBIS:ZoneFileName(db.zoneFilter), 96))
    end
    frame.btnZone:SetOn(db.zoneFilter ~= nil)
    frame.btnDone.text:SetText(db.hideDoneQuests and L("Hide done quests", "Ocultar hechas")
                                                  or L("Show done quests", "Mostrar hechas"))

    -- barra de "qué tan bien equipado estás"
    local pct, _, nslots = LBIS:GearPercent(ctx)
    if pct then
        local r, g2, b2 = 0.85, 0.25, 0.25
        if pct >= 80 then r, g2, b2 = 0.25, 0.82, 0.31
        elseif pct >= 55 then r, g2, b2 = 0.85, 0.72, 0.20
        elseif pct >= 30 then r, g2, b2 = 0.90, 0.50, 0.18 end
        frame.gearText:SetText(string.format(L("Your gear: |cffffffff%d%%|r", "Tu equipo: |cffffffff%d%%|r"), pct))
        frame.gearBar:SetWidth(math.max(1, 84 * pct / 100))
        frame.gearBar:SetVertexColor(r, g2, b2, 1)
        frame.gearBar:Show(); frame.gearBarBg:Show()
    else
        frame.gearText:SetText(L("Your gear: -", "Tu equipo: -"))
        frame.gearBar:Hide()
    end

    local slots = LBIS:VisibleSlots(ctx)
    local valid = false
    for _, s in ipairs(slots) do if s == frame.slotName then valid = true end end
    if not valid then frame.slotName = slots[1]; self.selected = nil end

    for i, b in ipairs(frame.slotRows) do
        local key = slots[i]
        if not key then
            b:Hide()
        else
            b:Show()
            b.slotKey = key
            local names = LBIS.SLOT_NAMES[key]
            b.slotText:SetText(L(names[1], names[2]))
            b.icon:SetTexture(GetInventoryItemTexture("player", LBIS.SLOT_INV[key][1]) or EMPTY_SLOT)
            local best, bestSoon, cur = LBIS:SlotSummary(key, ctx)
            local pick = best
            if bestSoon and (not best or bestSoon.score > best.score) then pick = bestSoon end
            if pick then
                local nmx, _, q = itemDisplay(pick.id)
                b.name:SetText("|c" .. (QUALITY_HEX[q or pick.q] or "ffffffff")
                    .. fitText(nmx, self.slotNameW or 110) .. "|r")
                if cur > 0 and best and best.score <= cur * 1.005 and not (bestSoon and bestSoon.score > cur * 1.005) then
                    b.mark:SetText("|cff40d050ok|r")
                elseif pick.soon then
                    b.mark:SetText("|cffffd100" .. pick.avail .. "|r")
                else
                    b.mark:SetText(pctText(LBIS:GainPct(pick.score, cur)))
                end
            else
                b.name:SetText("|cff555555" .. L("- none -", "- nada -") .. "|r")
                b.mark:SetText("")
            end
            if key == frame.slotName then b.bg:Show() else b.bg:Hide() end
        end
    end

    local names = LBIS.SLOT_NAMES[frame.slotName]
    frame.slotTitle:SetText(L(names[1], names[2]))
    local list, cur, _, eqLinks = self:BuildDisplayList()
    self.list = list
    if #eqLinks == 0 then
        frame.equipped:SetText("|cff666666" .. L("nothing equipped", "nada equipado") .. "|r")
    else
        frame.equipped:SetText(L("Equipped: ", "Equipado: ") .. table.concat(eqLinks, " "))
    end
    -- la selección puede haber dejado de existir
    if self.selected then
        local still = false
        for _, d in ipairs(list) do
            if d.entry and d.entry.id == self.selected.id and d.entry.kind == self.selected.kind then
                self.selected = d.entry; still = true; break
            end
        end
        if not still then self.selected = nil end
    end
    self:UpdateList()
    self:UpdateDetail()
    self:RefreshWeights()
    self:RefreshWish()
    if LBIS.Overlay then LBIS.Overlay:ClearCache(); LBIS.Overlay:UpdateAll() end
    self:UpdatePins()

    local extra = ctx.simulated and ("  |cffffd100" .. L("simulated", "simulado") .. "|r") or ""
    frame.foot:SetText(string.format(
        L("Level %d, +%d ahead (up to %d). AzerothCore 3.3.5a data: quests, 5-man dungeons, world/BoE drops and gold vendors.%s",
          "Nivel %d, +%d adelante (hasta %d). Datos de AzerothCore 3.3.5a: misiones, mazmorras de 5, drops del mundo/BoE y vendedores con oro.%s"),
        ctx.level, db.lookahead, math.min(80, ctx.level + db.lookahead), extra))
end

function UI:Toggle()
    self:Build()
    LBIS:RefreshCompleted()
    if frame:IsShown() then
        frame:Hide()
    else
        frame:Show(); self:Layout(); self:Refresh()
        -- la primera vez que se abre, mostrar cómo se usa
        if not LBIS.db.seenHelp then self:ToggleHelp() end
    end
end

---------------------------------------------------------------------------
-- Panel flotante "Mi lista": vive fuera de la ventana principal, así queda
-- en pantalla aunque la cierres.
---------------------------------------------------------------------------
local WISH_W = 296
local WISH_ROW = 30
local WISH_ROW_C = 18

local function buildWishRow(parent, i)
    local r = CreateFrame("Button", nil, parent)
    r:SetWidth(WISH_W - 10); r:SetHeight(WISH_ROW)
    r:SetPoint("TOPLEFT", 5, -22 - (i - 1) * WISH_ROW)
    r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    local hl = r:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints(); hl:SetTexture(SOLID); hl:SetVertexColor(1, 1, 1, 0.07)
    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetWidth(18); r.icon:SetHeight(18)
    r.icon:SetPoint("TOPLEFT", 1, -1)
    r.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    r.slot = fs(r, "GameFontDisableSmall")
    r.slot:SetPoint("TOPLEFT", 23, -1)
    r.slot:SetWidth(56)
    r.name = fs(r, "GameFontHighlightSmall")
    r.name:SetPoint("TOPLEFT", 81, -1)
    r.name:SetWidth(WISH_W - 130)
    r.lvl = fs(r, "GameFontNormalSmall", "RIGHT")
    r.lvl:SetPoint("TOPRIGHT", -4, -1)
    r.lvl:SetWidth(42)
    r.src = fs(r, "GameFontDisableSmall")
    r.src:SetPoint("TOPLEFT", 23, -15)
    r.src:SetWidth(WISH_W - 32)
    r:SetScript("OnEnter", function(self)
        if not self.itemId then return end
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetHyperlink("item:" .. self.itemId)
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(L("Left click: show on map.  Right click: remove.",
            "Clic izquierdo: ver en el mapa.  Clic derecho: quitar."), 0.6, 0.7, 0.9)
        GameTooltip:Show()
    end)
    r:SetScript("OnLeave", function() GameTooltip:Hide() end)
    r:SetScript("OnClick", function(self, button)
        if not self.slotKey then return end
        if button == "RightButton" then
            LBIS:ClearWish(self.slotKey)
            UI:RefreshWish(); UI:Refresh()
        elseif IsModifiedClick("CHATLINK") then
            local _, link = GetItemInfo(self.itemId)
            if link then ChatEdit_InsertLink(link) end
        elseif self.zone then
            LBIS:OpenZoneMap(self.zone)
        elseif self.cont then
            LBIS:OpenContinentMap(self.cont)
        end
    end)
    return r
end

function UI:BuildWish()
    if self.wish then return end
    local f = CreateFrame("Frame", "LevelingBiSWish", UIParent)
    f:SetWidth(WISH_W); f:SetHeight(120)
    f:SetFrameStrata("MEDIUM")
    f:SetMovable(true); f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local point, _, rel, x, y = self:GetPoint()
        LBIS.db.wishPoint = { point, rel, x, y }
    end)
    f:SetBackdrop({ bgFile = SOLID, edgeFile = SOLID, edgeSize = 1 })
    f:SetBackdropColor(C.bg[1], C.bg[2], C.bg[3], 0.92)
    f:SetBackdropBorderColor(0.30, 0.33, 0.40, 1)
    local p = LBIS.db.wishPoint
    if p then f:SetPoint(p[1], UIParent, p[2], p[3], p[4]) else f:SetPoint("RIGHT", -20, 60) end

    local hdr = panel(f, C.head)
    hdr:SetPoint("TOPLEFT", 1, -1); hdr:SetPoint("TOPRIGHT", -1, -1); hdr:SetHeight(20)
    f.title = fs(hdr, "GameFontNormalSmall")
    f.title:SetPoint("LEFT", 6, 0)
    f.title:SetTextColor(C.gold[1], C.gold[2], C.gold[3])
    local cb = flatButton(hdr, 18, 15, "X")
    cb:SetPoint("RIGHT", -3, 0)
    cb:SetScript("OnClick", function() LBIS.db.wishShown = false; f:Hide() end)
    local kb = flatButton(hdr, 18, 15, "=")
    kb:SetPoint("RIGHT", cb, "LEFT", -3, 0)
    kb:SetScript("OnClick", function()
        LBIS.db.wishCompact = not LBIS.db.wishCompact
        UI:RefreshWish()
    end)
    tip(kb, L("Compact", "Compacto"), L("One line per item.", "Una sola línea por item."))
    local mb = flatButton(hdr, 18, 15, "_")
    mb:SetPoint("RIGHT", kb, "LEFT", -3, 0)
    mb:SetScript("OnClick", function()
        LBIS.db.wishMin = not LBIS.db.wishMin
        UI:RefreshWish()
    end)
    tip(mb, L("Minimize", "Minimizar"), L("Leave only the title bar.", "Dejar solo el cartel."))
    f.btnMin = mb
    f.empty = fs(f, "GameFontDisableSmall")
    f.empty:SetPoint("TOPLEFT", 10, -28)
    f.empty:SetWidth(WISH_W - 20)
    f.rows = {}
    self.wish = f
    if LBIS.db.wishShown then f:Show() else f:Hide() end
end

function UI:RefreshWish()
    self:BuildWish()
    local f = self.wish
    if not f:IsShown() then return end
    local ctx = LBIS:GetContext()
    if not ctx.supported then f.title:SetText(L("My list", "Mi lista")); return end
    local compact = LBIS.db.wishCompact
    local rowH = compact and WISH_ROW_C or WISH_ROW
    local list = LBIS:WishList(ctx)
    f.title:SetText(string.format("%s (%d)", L("My list", "Mi lista"), #list))
    f.btnMin.text:SetText(LBIS.db.wishMin and "+" or "_")

    -- minimizada: solo el cartel
    if LBIS.db.wishMin then
        for _, r in ipairs(f.rows) do r:Hide() end
        f.empty:Hide()
        f:SetHeight(22)
        return
    end

    for i, e in ipairs(list) do
        local r = f.rows[i]
        if not r then r = buildWishRow(f, i); f.rows[i] = r end
        r:SetHeight(rowH)
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", 5, -22 - (i - 1) * rowH)
        r:Show()
        r.itemId = e.id; r.slotKey = e.slot
        r.zone, r.cont = nil, nil
        if e.src then
            if e.src.kind == "Q" and LBIS:CanOpenZone(e.src.quest[5]) then r.zone = e.src.quest[5]
            elseif e.src.kind == "W" and LBIS:CanOpenContinent(e.src.cont) then r.cont = e.src.cont
            elseif e.src.kind == "C" then
                local z = LBIS:ZoneIdByFile(LBIS:SourceZoneFile(e.src))
                if z and LBIS:CanOpenZone(z) then r.zone = z end
            end
        end
        local name, _, quality, tex = itemDisplay(e.id)
        r.icon:SetTexture(tex)
        local sn = LBIS.SLOT_NAMES[e.slot]
        r.slot:SetText(L(sn[1], sn[2]))
        local col = QUALITY_HEX[quality or e.q] or "ffffffff"
        r.name:SetText("|c" .. col .. fitText(name, WISH_W - 134) .. "|r")
        if e.equipped then
            r.lvl:SetText("|cff40d050" .. L("done", "listo") .. "|r")
        elseif e.soon then
            r.lvl:SetText("|cffffd100" .. e.avail .. "|r")
        else
            r.lvl:SetText("|cff8a8f99" .. e.avail .. "|r")
        end
        if compact then
            r.src:Hide()
        else
            r.src:Show()
            local txt = e.src and LBIS:SourceText(e.src, LBIS.items[e.id])
                or L("source unknown", "origen desconocido")
            r.src:SetText("|cff7b8291" .. fitText(stripColors(txt), WISH_W - 36, "GameFontDisableSmall") .. "|r")
        end
        r:SetAlpha(e.equipped and 0.55 or 1)
    end
    for i = #list + 1, #f.rows do f.rows[i]:Hide() end

    if #list == 0 then
        f.empty:Show()
        f.empty:SetText(L("Empty. In the main window, click the box at the right of a row to add it here.",
            "Vacía. En la ventana principal, hacé clic en el cuadrito a la derecha de una fila para agregarla."))
        f:SetHeight(64)
    else
        f.empty:Hide()
        f:SetHeight(26 + #list * rowH)
    end
end

function UI:ToggleWish()
    self:BuildWish()
    LBIS.db.wishShown = not LBIS.db.wishShown
    if LBIS.db.wishShown then self.wish:Show(); self:RefreshWish() else self.wish:Hide() end
end

---------------------------------------------------------------------------
-- Pines en el mapa del mundo
---------------------------------------------------------------------------
local PIN_GOLD = { 1, 0.82, 0.18 }
local PIN_BLUE = { 0.35, 0.65, 1 }

local function makePin(i)
    local p = CreateFrame("Button", nil, WorldMapButton)
    p:SetWidth(12); p:SetHeight(12)
    p:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    p:SetFrameStrata("HIGH")
    p:SetBackdrop({ bgFile = SOLID, edgeFile = SOLID, edgeSize = 1 })
    p:SetBackdropBorderColor(0, 0, 0, 1)
    p:SetScript("OnEnter", function(self)
        if not self.label then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(self.label)
        if self.sub then GameTooltip:AddLine(self.sub, 1, 1, 1, 1) end
        if self.gold then
            GameTooltip:AddLine(L("Click: remove this mark", "Clic: sacar esta marca"), 0.6, 0.7, 0.9)
        elseif self.wishSlot then
            GameTooltip:AddLine(L("Right click: remove from my list", "Clic derecho: quitar de mi lista"), 0.6, 0.7, 0.9)
        end
        GameTooltip:Show()
    end)
    p:SetScript("OnLeave", function() GameTooltip:Hide() end)
    p:SetScript("OnClick", function(self, button)
        if button == "RightButton" then
            if self.wishSlot then
                LBIS:ClearWish(self.wishSlot)
                UI:RefreshWish(); UI:Refresh()
            end
        else
            -- clic izquierdo: saca la marca dorada
            if self.gold then
                UI.selected = nil
                UI:UpdateList(); UI:UpdateDetail(); UI:UpdatePins()
            end
        end
    end)
    return p
end

function UI:UpdatePins()
    if not WorldMapButton or not WorldMapFrame then return end
    self.pins = self.pins or {}
    local function hideAll()
        for _, p in ipairs(self.pins) do p:Hide() end
    end
    if not LBIS.db or not LBIS.db.showPins or not WorldMapFrame:IsShown() then return hideAll() end
    local mapFile = GetMapInfo and GetMapInfo()
    if not mapFile then return hideAll() end

    -- qué NPCs marcar: el item elegido y todo lo que tengas en tu lista
    local want = {}
    local function add(npc, label, sub, gold, wishSlot)
        if not npc or npc == 0 then return end
        local pin = LBIS.npcPins[npc]
        if not pin or pin[1] ~= mapFile then return end
        want[#want + 1] = { x = pin[2], y = pin[3], label = label, sub = sub,
                            gold = gold, wishSlot = wishSlot }
    end
    local function npcName(n)
        local e = LBIS.npcs[n]
        return e and L(e[1], e[2]) or ("NPC " .. n)
    end
    local function addSource(src, itemName, gold, wishSlot)
        if not src then return end
        if src.kind == "Q" then
            local q = src.quest
            add(q[7], npcName(q[7]), L("Gives: ", "Da: ") .. L(q[1], q[2]), gold, wishSlot)
            if q[10] ~= 0 and q[10] ~= q[7] then
                add(q[10], npcName(q[10]), L("Turn in: ", "Entregás: ") .. L(q[1], q[2]), gold, wishSlot)
            end
        elseif src.kind == "V" then
            add(src.npc, npcName(src.npc), L("Sells: ", "Vende: ") .. itemName, gold, wishSlot)
        elseif src.kind == "W" and src.npc then
            add(src.npc, npcName(src.npc), L("Drops: ", "Suelta: ") .. itemName, gold, wishSlot)
        elseif src.kind == "C" then
            add(-src.obj, npcName(-src.obj), L("Inside: ", "Adentro: ") .. itemName, gold, wishSlot)
        end
        -- "P" (profesión) y "M" (mob sin spawn) no tienen punto en el mapa
    end

    local sel = self.selected
    if sel then addSource(sel.src, (itemDisplay(sel.id)), true) end
    local ctx = self.ctx or LBIS:GetContext()
    if ctx.supported then
        for _, e in ipairs(LBIS:WishList(ctx)) do
            if not sel or e.id ~= sel.id then
                addSource(e.src, (itemDisplay(e.id)), false, e.slot)
            end
        end
    end

    local w, h = WorldMapButton:GetWidth(), WorldMapButton:GetHeight()
    for i, d in ipairs(want) do
        local p = self.pins[i]
        if not p then p = makePin(i); self.pins[i] = p end
        local col = d.gold and PIN_GOLD or PIN_BLUE
        p:SetBackdropColor(col[1], col[2], col[3], 1)
        p.label, p.sub, p.gold, p.wishSlot = d.label, d.sub, d.gold, d.wishSlot
        p:ClearAllPoints()
        p:SetPoint("CENTER", WorldMapButton, "TOPLEFT", d.x / 100 * w, -d.y / 100 * h)
        p:Show()
    end
    for i = #want + 1, #self.pins do self.pins[i]:Hide() end
end

local mapEv = CreateFrame("Frame")
mapEv:RegisterEvent("WORLD_MAP_UPDATE")
mapEv:SetScript("OnEvent", function() if LBIS.db then UI:UpdatePins() end end)
if WorldMapFrame then
    WorldMapFrame:HookScript("OnShow", function() if LBIS.db then UI:UpdatePins() end end)
    WorldMapFrame:HookScript("OnSizeChanged", function() if LBIS.db then UI:UpdatePins() end end)
end

---------------------------------------------------------------------------
-- Botón del minimapa
---------------------------------------------------------------------------
local function placeMinimapButton(btn)
    local angle = math.rad(LBIS.db.minimapAngle or 225)
    btn:ClearAllPoints()
    btn:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * 80, math.sin(angle) * 80)
end

function UI:BuildMinimapButton()
    if self.mmButton or not Minimap then return end
    local b = CreateFrame("Button", "LevelingBiSMinimapButton", Minimap)
    b:SetWidth(31); b:SetHeight(31)
    b:SetFrameStrata("MEDIUM"); b:SetFrameLevel(8)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:RegisterForDrag("LeftButton")
    local icon = b:CreateTexture(nil, "BACKGROUND")
    icon:SetTexture("Interface\\Icons\\INV_Chest_Plate07")
    icon:SetWidth(20); icon:SetHeight(20)
    icon:SetPoint("CENTER", 0, 1)
    icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    local border = b:CreateTexture(nil, "OVERLAY")
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    border:SetWidth(52); border:SetHeight(52)
    border:SetPoint("TOPLEFT")
    b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    b:SetScript("OnClick", function() UI:Toggle() end)
    b:SetScript("OnDragStart", function(self)
        self:SetScript("OnUpdate", function(s)
            local mx, my = Minimap:GetCenter()
            local px, py = GetCursorPosition()
            local sc = Minimap:GetEffectiveScale()
            LBIS.db.minimapAngle = math.deg(math.atan2(py / sc - my, px / sc - mx))
            placeMinimapButton(s)
        end)
    end)
    b:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
    tip(b, "LevelingBiS", L("Click: open / close.  Drag: move.", "Clic: abrir / cerrar.  Arrastrar: mover."))
    self.mmButton = b
    placeMinimapButton(b)
    if LBIS.db.minimap then b:Show() else b:Hide() end
end

---------------------------------------------------------------------------
-- Tooltip de items
---------------------------------------------------------------------------
local function addTooltipLine(tooltip)
    if not LBIS.db or not LBIS.db.tooltip then return end
    local _, link = tooltip:GetItem()
    if not link then return end
    if IsEquippedItem and IsEquippedItem(link) then return end
    local c = LBIS:CompareLink(link)
    if not c then return end
    local slotName = L(LBIS.SLOT_NAMES[c.slot][1], LBIS.SLOT_NAMES[c.slot][2])
    local text
    if c.cur <= 0 then
        text = L("LevelingBiS: fills an empty slot", "LevelingBiS: ocupa un slot vacío")
    elseif c.gain and c.gain >= 0.5 then
        text = string.format("LevelingBiS: |cff40d050+%.0f%%|r %s (%s)", c.gain, L("vs equipped", "vs equipado"), slotName)
    elseif c.gain and c.gain <= -0.5 then
        text = string.format("LevelingBiS: |cffcc4444%.0f%%|r %s (%s)", c.gain, L("vs equipped", "vs equipado"), slotName)
    else
        text = string.format("LevelingBiS: = %s (%s)", L("same as equipped", "igual a lo equipado"), slotName)
    end
    tooltip:AddLine(text, 0.2, 0.8, 1)
    -- advertencia de tipo de armadura: se muestra, no se oculta la recomendación
    local below, lost, subName = LBIS:ArmorNote(link, c.slot)
    if below then
        local warn
        if subName and lost > 0 then
            warn = string.format(L("  careful: %s, you lose %d armor", "  ojo: %s, perdés %d de armadura"),
                subName, lost)
        elseif subName then
            warn = string.format(L("  careful: %s, below your armor type", "  ojo: %s, por debajo de tu tipo de armadura"),
                subName)
        else
            warn = string.format(L("  careful: you lose %d armor", "  ojo: perdés %d de armadura"), lost)
        end
        tooltip:AddLine(warn, 1, 0.62, 0.25)
    end
    tooltip:Show()
end

GameTooltip:HookScript("OnTooltipSetItem", addTooltipLine)
ItemRefTooltip:HookScript("OnTooltipSetItem", addTooltipLine)

---------------------------------------------------------------------------
-- Aviso de la mejor recompensa de misión
---------------------------------------------------------------------------
local function questHint()
    if not LBIS.db or not LBIS.db.questHint then return end
    local n = GetNumQuestChoices and GetNumQuestChoices() or 0
    if n < 2 then return end
    -- Comparamos por PUNTOS ganados, no por porcentaje: cada recompensa se mide
    -- contra una pieza equipada distinta, así que los % no son comparables entre sí.
    local best, second, pending = nil, nil, false
    for i = 1, n do
        local link = GetQuestItemLink("choice", i)
        if link then
            local c = LBIS:CompareLink(link)
            if c then
                local absGain = c.score - c.cur
                local cand = { i = i, link = link, abs = absGain, pct = c.gain, slot = c.slot,
                               empty = c.cur <= 0 }
                if not best or absGain > best.abs then second = best; best = cand
                elseif not second or absGain > second.abs then second = cand end
            elseif not GetItemInfo(link) then
                pending = true
            end
        end
    end
    if pending and not UI.questRetry then
        UI.questRetry = true
        LBIS.After(0.7, function() UI.questRetry = false; questHint() end)
        return
    end
    if not best then return end
    if best.abs <= 0 then
        LBIS.Print(L("No reward improves your gear: pick the one that sells for the most.",
            "Ninguna recompensa mejora tu equipo: elegí la que más se vende."))
        return
    end
    local slotName = LBIS.SLOT_NAMES[best.slot] and L(LBIS.SLOT_NAMES[best.slot][1], LBIS.SLOT_NAMES[best.slot][2]) or ""
    local pctTxt = best.empty and L("empty slot", "slot vacío")
        or (best.pct and string.format("+%.0f%%", best.pct) or "")
    LBIS.Print(string.format(L("Best quest reward: %s (%s, %s, +%.0f pts)",
        "Mejor recompensa: %s (%s, %s, +%.0f ptos)"), best.link, slotName, pctTxt, best.abs))
    -- si están parejas, decirlo: el % puede engañar porque cada una se compara contra otra pieza
    if second and second.abs > 0 and (best.abs - second.abs) / best.abs < 0.15 then
        LBIS.Print(string.format(L("  close call: %s is almost the same (+%.0f pts). Pick by what you prefer.",
            "  están parejas: %s da casi lo mismo (+%.0f ptos). Elegí por lo que prefieras."),
            second.link, second.abs))
    end
    -- advertencia de tipo de armadura sobre la elegida
    local below, lost, subName = LBIS:ArmorNote(best.link, best.slot)
    if below then
        if subName and lost > 0 then
            LBIS.Print(string.format(L("  but it is %s: you lose %d armor.", "  pero es %s: perdés %d de armadura."),
                subName, lost))
        elseif lost > 0 then
            LBIS.Print(string.format(L("  but you lose %d armor.", "  pero perdés %d de armadura."), lost))
        end
    end
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("QUEST_COMPLETE")
ev:RegisterEvent("QUEST_DETAIL")
ev:SetScript("OnEvent", function() questHint() end)

-- Al subir una profesión cambia qué podés craftear
local skillEv = CreateFrame("Frame")
skillEv:RegisterEvent("SKILL_LINES_CHANGED")
skillEv:RegisterEvent("PLAYER_ENTERING_WORLD")
skillEv:SetScript("OnEvent", function()
    LBIS:ClearSkillCache()
    if UI.frame and UI.frame:IsShown() then UI:Refresh() end
end)

---------------------------------------------------------------------------
-- Comandos
---------------------------------------------------------------------------
local function boolWord(v) return v and L("on", "activado") or L("off", "desactivado") end


SLASH_LEVELINGBIS1 = "/lbis"
SLASH_LEVELINGBIS2 = "/levelingbis"
SlashCmdList["LEVELINGBIS"] = function(msg)
    msg = (msg or ""):lower()
    local cmd, rest = msg:match("^(%S*)%s*(.-)$")
    local db = LBIS.db
    if cmd == "" then
        UI:Toggle()
    elseif cmd == "ayuda" or cmd == "help" or cmd == "?" then
        UI:ShowHelp()
    elseif cmd == "nivel" or cmd == "level" then
        local n = tonumber(rest)
        if n then UI:SetLevel(n) else db.levelOverride = nil; UI:Refresh() end
        LBIS.Print(L("Level: ", "Nivel: ") .. LBIS:GetContext().level)
    elseif cmd == "adelante" or cmd == "lookahead" then
        local n = tonumber(rest)
        if n then db.lookahead = math.max(0, math.min(10, math.floor(n))); UI:Refresh() end
        LBIS.Print(string.format(L("Look ahead: +%d", "Mirar adelante: +%d"), db.lookahead))
    elseif cmd == "spec" then
        local ctx = LBIS:GetContext()
        if rest == "auto" or rest == "" then
            db.specAuto = true; db.spec = nil
        else
            local found
            for _, s in ipairs(LBIS:GetSpecList(ctx.class)) do
                if s.key:lower() == rest or s.en:lower() == rest or s.es:lower() == rest then found = s end
            end
            if found then db.specAuto = false; db.spec = found.key; db.weaponMode = nil
            else LBIS.Print(L("Unknown spec.", "Spec desconocida.")); return end
        end
        UI:Refresh()
        LBIS.Print("Spec: " .. L(LBIS:GetContext().spec.en, LBIS:GetContext().spec.es))
    elseif cmd == "modo" or cmd == "mode" then
        db.weaponMode = ({ ["2h"] = "2H", ["1h"] = "1H_SHIELD", ["escudo"] = "1H_SHIELD", ["dw"] = "DW" })[rest]
        UI:Refresh()
    elseif cmd == "prob" then
        local n = tonumber(rest)
        if n then db.minChance = math.max(0, math.min(100, n)); UI:Refresh() end
        LBIS.Print(string.format(L("Min. drop chance: %d%%", "Prob. mínima: %d%%"), db.minChance))
    elseif cmd == "misiones" or cmd == "quests" then
        db.useQuests = not db.useQuests; UI:Refresh()
        LBIS.Print(L("Quests: ", "Misiones: ") .. boolWord(db.useQuests))
    elseif cmd == "mazmorras" or cmd == "dungeons" then
        db.useDungeons = not db.useDungeons; UI:Refresh()
        LBIS.Print(L("Dungeons: ", "Mazmorras: ") .. boolWord(db.useDungeons))
    elseif cmd == "mundo" or cmd == "world" then
        db.useWorld = not db.useWorld; UI:Refresh()
        LBIS.Print(L("World/BoE: ", "Mundo/BoE: ") .. boolWord(db.useWorld))
    elseif cmd == "vendedor" or cmd == "vendor" then
        db.useVendor = not db.useVendor; UI:Refresh()
        LBIS.Print(L("Vendors: ", "Vendedores: ") .. boolWord(db.useVendor))
    elseif cmd == "idioma" or cmd == "lang" or cmd == "language" then
        local v = rest and rest:lower()
        if v == "es" or v == "en" or v == "auto" then
            UI:SetLang(v)
        else
            LBIS.Print(L("Use: /lbis idioma auto | es | en", "Usá: /lbis idioma auto | es | en"))
        end
    elseif cmd == "cofres" or cmd == "chests" then
        db.useChests = not db.useChests; UI:Refresh()
        LBIS.Print(L("Chests: ", "Cofres: ") .. boolWord(db.useChests))
    elseif cmd == "profesion" or cmd == "profesiones" or cmd == "prof" then
        db.useProf = not db.useProf; UI:Refresh()
        LBIS.Print(L("Professions: ", "Profesiones: ") .. boolWord(db.useProf))
    elseif cmd == "misprof" or cmd == "myprof" then
        db.onlyMyProf = not db.onlyMyProf; UI:Refresh()
        LBIS.Print(L("Only my professions: ", "Solo mis profesiones: ") .. boolWord(db.onlyMyProf))
    elseif cmd == "mobs" then
        db.useMobs = not db.useMobs; UI:Refresh()
        LBIS.Print(L("Mobs without location: ", "Mobs sin ubicación: ") .. boolWord(db.useMobs))
    elseif cmd == "probmundo" or cmd == "worldchance" then
        local v = tonumber(rest)
        if v and v >= 0 and v <= 100 then
            db.minChanceWorld = v; UI:Refresh()
        end
        LBIS.Print(string.format(L("Minimum world drop chance: %.1f%%",
            "Probabilidad mínima en el mundo: %.1f%%"), db.minChanceWorld))
    elseif cmd == "mejoras" or cmd == "upgrades" then
        db.onlyUpgrades = not db.onlyUpgrades; UI:Refresh()
        LBIS.Print(L("Upgrades only: ", "Solo mejoras: ") .. boolWord(db.onlyUpgrades))
    elseif cmd == "comparar" or cmd == "compare" then
        db.autoCompare = not db.autoCompare; UI:Refresh()
        LBIS.Print(L("Auto comparison: ", "Comparación automática: ") .. boolWord(db.autoCompare))
    elseif cmd == "armadura" or cmd == "armor" then
        local map = { toda = "all", all = "all", mejor = "pref", pref = "pref",
                      placas = "plate", plate = "plate" }
        if map[rest] then db.armorFilter = map[rest]; UI:Refresh() end
        LBIS.Print(L("Armor: ", "Armadura: ") ..
            L(LBIS.ARMOR_NAMES[db.armorFilter][1], LBIS.ARMOR_NAMES[db.armorFilter][2]))
    elseif cmd == "zona" or cmd == "zone" then
        if rest == "" or rest == "todas" or rest == "all" then db.zoneFilter = nil
        elseif rest == "aca" or rest == "acá" or rest == "here" then db.zoneFilter = "CURRENT" end
        UI:Refresh()
        local az = LBIS:ActiveZone()
        LBIS.Print(L("Zone: ", "Zona: ") .. (az and LBIS:ZoneFileName(az) or L("all", "todas")))
    elseif cmd == "pines" or cmd == "pins" then
        db.showPins = not db.showPins
        UI:UpdatePins()
        LBIS.Print(L("Map pins: ", "Pines en el mapa: ") .. boolWord(db.showPins))
    elseif cmd == "calidad" or cmd == "quality" then
        local n = tonumber(rest)
        if n and n >= 2 and n <= 4 then db.minQuality = n; UI:Refresh() end
        LBIS.Print(L("Min. quality: ", "Calidad mínima: ") .. db.minQuality)
    elseif cmd == "hechas" or cmd == "done" then
        db.hideDoneQuests = not db.hideDoneQuests; UI:Refresh()
        LBIS.Print(L("Hide done quests: ", "Ocultar misiones hechas: ") .. boolWord(db.hideDoneQuests))
    elseif cmd == "marcas" or cmd == "tags" then
        db.bagTags = not db.bagTags
        if LBIS.Overlay then LBIS.Overlay:UpdateAll() end
        LBIS.Print(L("Bag/quest tags: ", "Marcas en bolsas y misiones: ") .. boolWord(db.bagTags))
    elseif cmd == "lista" or cmd == "list" then
        UI:ToggleWish()
        LBIS.Print(L("My list: ", "Mi lista: ") .. boolWord(db.wishShown))
    elseif cmd == "limpiarlista" or cmd == "clearlist" then
        db.wish[LBIS:WishKey()] = {}
        UI:RefreshWish(); UI:Refresh()
        LBIS.Print(L("List cleared.", "Lista vaciada."))
    elseif cmd == "detalle" or cmd == "detail" then
        db.showDetail = not db.showDetail
        UI:Layout(); UI:Refresh()
        LBIS.Print(L("Detail panel: ", "Panel de detalle: ") .. boolWord(db.showDetail))
    elseif cmd == "tamano" or cmd == "tamaño" or cmd == "size" then
        local w, h = rest:match("^(%d+)%s+(%d+)$")
        if w and h then
            db.width = math.max(MIN_W, math.min(1800, tonumber(w)))
            db.height = math.max(MIN_H, math.min(1200, tonumber(h)))
            if frame then frame:SetWidth(db.width); frame:SetHeight(db.height); UI:Layout(); UI:Refresh() end
        end
        LBIS.Print(string.format(L("Size: %d x %d", "Tamaño: %d x %d"), db.width, db.height))
    elseif cmd == "escala" or cmd == "scale" then
        local n = tonumber(rest)
        if n then
            db.scale = math.max(0.6, math.min(1.4, n))
            if frame then frame:SetScale(db.scale) end
        end
        LBIS.Print(string.format(L("Scale: %.2f", "Escala: %.2f"), db.scale or 1))
    elseif cmd == "minimapa" or cmd == "minimap" then
        db.minimap = not db.minimap
        UI:BuildMinimapButton()
        if UI.mmButton then if db.minimap then UI.mmButton:Show() else UI.mmButton:Hide() end end
        LBIS.Print(L("Minimap button: ", "Botón del minimapa: ") .. boolWord(db.minimap))
    elseif cmd == "peso" or cmd == "weight" then
        local stat, val = rest:match("^(%S+)%s+(%-?[%d%.]+)$")
        local id = stat and LBIS.STAT_ALIAS[stat]
        if not id or not tonumber(val) then
            LBIS.Print(L("Usage: /lbis peso <stat> <value>", "Uso: /lbis peso <stat> <valor>"))
            return
        end
        local ctx = LBIS:GetContext()
        db.weights[ctx.spec.key] = db.weights[ctx.spec.key] or {}
        db.weights[ctx.spec.key][id] = tonumber(val)
        UI:Refresh()
        LBIS.Print(string.format("%s = %s", L(LBIS.STAT_NAMES[id][1], LBIS.STAT_NAMES[id][2]), val))
    elseif cmd == "reset" then
        db.weights = {}
        UI:Refresh()
        LBIS.Print(L("Weights restored.", "Pesos restaurados."))
    else
        LBIS.Print(L("Unknown command. The \"?\" button in the window has everything; /lbis ayuda opens it.",
            "No conozco ese comando. El botón \"?\" de la ventana tiene todo; /lbis ayuda lo abre."))
    end
end

LBIS.OnLoaded = function()
    UI:BuildMinimapButton()
    UI:BuildWish()
    if LBIS.db.wishShown then UI:RefreshWish() end
    LBIS.Print(string.format(L("v%s loaded. Type /lbis to open.", "v%s cargado. Escribí /lbis para abrir."), LBIS.version))
end
