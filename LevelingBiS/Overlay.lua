-- LevelingBiS: marca de mejora sobre los items de las bolsas, las recompensas
-- de misión y el vendedor, al estilo de Pawn.
local LBIS = LevelingBiS
local L = LBIS.L

local Overlay = {}
LBIS.Overlay = Overlay

---------------------------------------------------------------------------
-- Caché: comparar cada item cuesta, y una bolsa puede tener muchos
---------------------------------------------------------------------------
local cache = {}
local cacheStamp = ""

local function stamp()
    local ctx = LBIS:GetContext()
    if not ctx.supported then return "x" end
    return ctx.class .. ctx.spec.key .. ctx.mode .. ctx.realLevel
end

function Overlay:ClearCache()
    cache = {}
    cacheStamp = ""
end

-- Devuelve el % de mejora sobre lo equipado, o nil si no aplica
local function gainOf(link)
    if not link then return nil end
    local id = link:match("item:(%d+)")
    if not id then return nil end
    local st = stamp()
    if st ~= cacheStamp then cache = {}; cacheStamp = st end
    local hit = cache[id]
    if hit ~= nil then
        if hit == false then return nil end
        return hit
    end
    local c = LBIS:CompareLink(link)
    if not c then cache[id] = false; return nil end
    -- un slot vacío cuenta como mejora grande
    local g = c.gain
    if c.cur <= 0 then g = 999 end
    local res = { g = g, tooHigh = c.tooHigh, minLevel = c.minLevel }
    cache[id] = res
    return res
end

---------------------------------------------------------------------------
-- Etiqueta sobre un botón
---------------------------------------------------------------------------
local function getTag(button)
    local t = button.lbisTag
    if not t then
        t = button:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
        t:SetPoint("TOPLEFT", 2, -2)
        t:SetJustifyH("LEFT")
        button.lbisTag = t
    end
    return t
end

local function applyTag(button, link)
    if not button then return end
    if not LBIS.db or not LBIS.db.bagTags then
        if button.lbisTag then button.lbisTag:SetText("") end
        return
    end
    local t = getTag(button)
    local r = gainOf(link)
    if not r then t:SetText(""); return end
    if r.tooHigh then
        -- lo podés usar más adelante
        t:SetText("|cff8a8f99" .. (r.minLevel or "?") .. "|r")
    elseif r.g >= 999 then
        t:SetText("|cff66ccff+|r")
    elseif r.g >= 1 then
        t:SetText(string.format("|cff40d050+%d%%|r", r.g))
    else
        t:SetText("")
    end
end

local function clearTag(button)
    if button and button.lbisTag then button.lbisTag:SetText("") end
end

---------------------------------------------------------------------------
-- Bolsas
---------------------------------------------------------------------------
local function updateContainer(frame)
    if not frame or not frame.GetID then return end
    local bag = frame:GetID()
    local name = frame:GetName()
    if not name then return end
    local size = frame.size or 0
    for i = 1, size do
        local button = _G[name .. "Item" .. i]
        if button then
            local slot = button:GetID()
            applyTag(button, GetContainerItemLink(bag, slot))
        end
    end
end

function Overlay:UpdateBags()
    for i = 1, 13 do
        local f = _G["ContainerFrame" .. i]
        if f and f:IsShown() then updateContainer(f) end
    end
end

---------------------------------------------------------------------------
-- Recompensas de misión
---------------------------------------------------------------------------
function Overlay:UpdateQuestRewards()
    for i = 1, 10 do
        local b = _G["QuestInfoItem" .. i]
        if b and b:IsShown() and b.type then
            applyTag(b, GetQuestItemLink(b.type, b:GetID()))
        elseif b then
            clearTag(b)
        end
    end
    -- marco antiguo de recompensas (QuestFrame sin QuestInfo)
    for i = 1, 6 do
        for _, pre in ipairs({ "QuestRewardItem", "QuestProgressItem" }) do
            local b = _G[pre .. i]
            if b and b:IsShown() and b.type then
                applyTag(b, GetQuestItemLink(b.type, b:GetID()))
            elseif b then
                clearTag(b)
            end
        end
    end
end

---------------------------------------------------------------------------
-- Vendedor
---------------------------------------------------------------------------
function Overlay:UpdateMerchant()
    if not MerchantFrame or not MerchantFrame:IsShown() then return end
    local page = (MerchantFrame.page or 1)
    local perPage = MERCHANT_ITEMS_PER_PAGE or 10
    for i = 1, perPage do
        local b = _G["MerchantItem" .. i .. "ItemButton"]
        if b then
            local index = (page - 1) * perPage + i
            if b:IsShown() then applyTag(b, GetMerchantItemLink(index)) else clearTag(b) end
        end
    end
end

---------------------------------------------------------------------------
-- Botín
---------------------------------------------------------------------------
function Overlay:UpdateLoot()
    if not LootFrame or not LootFrame:IsShown() then return end
    for i = 1, (LOOTFRAME_NUMBUTTONS or 4) do
        local b = _G["LootButton" .. i]
        if b and b:IsShown() then
            applyTag(b, GetLootSlotLink(b.slot or i))
        elseif b then
            clearTag(b)
        end
    end
end

function Overlay:UpdateAll()
    self:UpdateBags()
    self:UpdateQuestRewards()
    self:UpdateMerchant()
    self:UpdateLoot()
end

---------------------------------------------------------------------------
-- Enganches
---------------------------------------------------------------------------
local function hookAll()
    if Overlay.hooked then return end
    Overlay.hooked = true
    if ContainerFrame_Update then
        hooksecurefunc("ContainerFrame_Update", updateContainer)
    end
    if QuestInfo_Display then
        hooksecurefunc("QuestInfo_Display", function() Overlay:UpdateQuestRewards() end)
    end
    if MerchantFrame_UpdateMerchantInfo then
        hooksecurefunc("MerchantFrame_UpdateMerchantInfo", function() Overlay:UpdateMerchant() end)
    end
    if LootFrame_Update then
        hooksecurefunc("LootFrame_Update", function() Overlay:UpdateLoot() end)
    end
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("BAG_UPDATE")
ev:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
ev:RegisterEvent("QUEST_COMPLETE")
ev:RegisterEvent("QUEST_DETAIL")
ev:RegisterEvent("MERCHANT_SHOW")
ev:RegisterEvent("LOOT_OPENED")
ev:RegisterEvent("PLAYER_LEVEL_UP")
ev:SetScript("OnEvent", function(self, event)
    if not LBIS.db then return end
    if event == "PLAYER_LOGIN" then
        hookAll()
        LBIS:RefreshCompleted()
        return
    end
    if event == "PLAYER_EQUIPMENT_CHANGED" or event == "PLAYER_LEVEL_UP" then
        Overlay:ClearCache()
        if LBIS.UI and LBIS.UI.Refresh then LBIS.UI:Refresh() end
    end
    if event == "QUEST_COMPLETE" or event == "QUEST_DETAIL" then
        Overlay:UpdateQuestRewards()
        if LBIS.After then LBIS.After(0.4, function() Overlay:UpdateQuestRewards() end) end
        return
    end
    if event == "MERCHANT_SHOW" then Overlay:UpdateMerchant(); return end
    if event == "LOOT_OPENED" then Overlay:UpdateLoot(); return end
    Overlay:UpdateBags()
end)

hookAll()
