local _, NextInSlot = ...
NextInSlot:SetVersion()
NextInSlot:SetAddonOutput()
NextInSlot.FlavorData = NextInSlot.FlavorData or {}
NextInSlot.Listeners = NextInSlot.Listeners or {}
NextInSlot.PendingHydrate = {}

local ITEM_EQUIP_LOC_TO_INVTYPE = {
    INVTYPE_HEAD = 1,
    INVTYPE_NECK = 2,
    INVTYPE_SHOULDER = 3,
    INVTYPE_BODY = 4,
    INVTYPE_CHEST = 5,
    INVTYPE_WAIST = 6,
    INVTYPE_LEGS = 7,
    INVTYPE_FEET = 8,
    INVTYPE_WRIST = 9,
    INVTYPE_HAND = 10,
    INVTYPE_FINGER = 11,
    INVTYPE_TRINKET = 12,
    INVTYPE_WEAPON = 13,
    INVTYPE_SHIELD = 14,
    INVTYPE_RANGED = 15,
    INVTYPE_CLOAK = 16,
    INVTYPE_2HWEAPON = 17,
    INVTYPE_ROBE = 20,
    INVTYPE_WEAPONMAINHAND = 21,
    INVTYPE_WEAPONOFFHAND = 22,
    INVTYPE_HOLDABLE = 23,
    INVTYPE_THROWN = 25,
    INVTYPE_RANGEDRIGHT = 26,
    INVTYPE_RELIC = 28,
}

NextInSlot.INVTYPE_BY_EQUIPLOC = ITEM_EQUIP_LOC_TO_INVTYPE

NextInSlot.SLOTS = {
    {id = 1, key = "HEAD", label = "LID_SLOT_HEAD", col = "left", row = 1, icon = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Head", invTypes = {[1] = true}},
    {id = 2, key = "NECK", label = "LID_SLOT_NECK", col = "left", row = 2, icon = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Neck", invTypes = {[2] = true}},
    {id = 3, key = "SHOULDER", label = "LID_SLOT_SHOULDER", col = "left", row = 3, icon = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Shoulder", invTypes = {[3] = true}},
    {id = 15, key = "BACK", label = "LID_SLOT_BACK", col = "left", row = 4, icon = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Chest", invTypes = {[16] = true}},
    {id = 5, key = "CHEST", label = "LID_SLOT_CHEST", col = "left", row = 5, icon = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Chest", invTypes = {[5] = true, [20] = true}},
    {id = 9, key = "WRIST", label = "LID_SLOT_WRIST", col = "left", row = 6, icon = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Wrists", invTypes = {[9] = true}},
    {id = 10, key = "HANDS", label = "LID_SLOT_HANDS", col = "right", row = 1, icon = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Hands", invTypes = {[10] = true}},
    {id = 6, key = "WAIST", label = "LID_SLOT_WAIST", col = "right", row = 2, icon = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Waist", invTypes = {[6] = true}},
    {id = 7, key = "LEGS", label = "LID_SLOT_LEGS", col = "right", row = 3, icon = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Legs", invTypes = {[7] = true}},
    {id = 8, key = "FEET", label = "LID_SLOT_FEET", col = "right", row = 4, icon = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Feet", invTypes = {[8] = true}},
    {id = 11, key = "FINGER1", label = "LID_SLOT_FINGER1", col = "right", row = 5, icon = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Finger", invTypes = {[11] = true}},
    {id = 12, key = "FINGER2", label = "LID_SLOT_FINGER2", col = "right", row = 6, icon = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Finger", invTypes = {[11] = true}},
    {id = 13, key = "TRINKET1", label = "LID_SLOT_TRINKET1", col = "right", row = 7, icon = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Trinket", invTypes = {[12] = true}},
    {id = 14, key = "TRINKET2", label = "LID_SLOT_TRINKET2", col = "right", row = 8, icon = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Trinket", invTypes = {[12] = true}},
    {id = 16, key = "MAINHAND", label = "LID_SLOT_MAINHAND", col = "bottom", row = 1, icon = "Interface\\PaperDoll\\UI-PaperDoll-Slot-MainHand", invTypes = {[13] = true, [17] = true, [21] = true}},
    {id = 17, key = "OFFHAND", label = "LID_SLOT_OFFHAND", col = "bottom", row = 2, icon = "Interface\\PaperDoll\\UI-PaperDoll-Slot-SecondaryHand", invTypes = {[13] = true, [14] = true, [22] = true, [23] = true}},
    {id = 18, key = "RANGED", label = "LID_SLOT_RANGED", col = "bottom", row = 3, icon = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Ranged", invTypes = {[15] = true, [25] = true, [26] = true, [28] = true}},
}

NextInSlot.SLOT_BY_ID = {}
for _, slot in ipairs(NextInSlot.SLOTS) do
    NextInSlot.SLOT_BY_ID[slot.id] = slot
end

NextInSlot.SOURCE_TYPES = {
    {key = "dungeon", label = "LID_SRC_DUNGEON", tag = "DNG", color = {0.38, 0.76, 0.98}},
    {key = "raid", label = "LID_SRC_RAID", tag = "RAID", color = {0.82, 0.56, 0.98}},
    {key = "quest", label = "LID_SRC_QUEST", tag = "QST", color = {0.98, 0.82, 0.25}},
    {key = "world", label = "LID_SRC_WORLD", tag = "WLD", color = {0.65, 0.84, 0.92}},
    {key = "crafted", label = "LID_SRC_CRAFTED", tag = "CRF", color = {0.95, 0.62, 0.30}},
    {key = "reputation", label = "LID_SRC_REPUTATION", tag = "REP", color = {0.18, 0.83, 0.75}},
    {key = "vendor", label = "LID_SRC_VENDOR", tag = "VND", color = {0.88, 0.74, 0.44}},
    {key = "pvp", label = "LID_SRC_PVP", tag = "PVP", color = {0.96, 0.46, 0.46}},
    {key = "set", label = "LID_SRC_SET", tag = "SET", color = {0.62, 0.78, 1.00}},
}

NextInSlot.SOURCE_BY_KEY = {}
for _, src in ipairs(NextInSlot.SOURCE_TYPES) do
    NextInSlot.SOURCE_BY_KEY[src.key] = src
end

NextInSlot.QUALITY_COLORS = {
    [0] = {0.62, 0.62, 0.62},
    [1] = {1.00, 1.00, 1.00},
    [2] = {0.12, 1.00, 0.00},
    [3] = {0.00, 0.44, 0.87},
    [4] = {0.64, 0.21, 0.93},
    [5] = {1.00, 0.50, 0.00},
}

NextInSlot.DEFAULTS_DB = {
    DESIGN = "forever",
    MMBTN = true,
    ADDONCOMPARTMENT = true,
    TOOLTIP_ENABLED = true,
    TOOLTIP_DUALSPEC = true,
    TOOLTIP_ALLSPECS = false,
    TOOLTIP_SOURCE = true,
    TOOLTIP_TAGS = true,
    TOOLTIP_SCORE = true,
    ITEM_OVERLAYS = true,
    GROUPLOOT_DESIGN = "default",
    GROUPLOOT_VOTES = true,
    COMPENDIUM_TAB = true,
    FILTER_USABLE = true,
    FILTER_UPGRADES_ONLY = false,
    FILTER_LEVEL_MODE = "ALL",
    WINDOW_WIDTH = 920,
    WINDOW_HEIGHT = 600,
}

function NextInSlot:EnsureDB()
    if type(NEXTINSLOT_DB) ~= "table" then NEXTINSLOT_DB = {} end
    if type(NEXTINSLOT_PC) ~= "table" then NEXTINSLOT_PC = {} end
    for k, v in pairs(self.DEFAULTS_DB) do
        if NEXTINSLOT_DB[k] == nil then NEXTINSLOT_DB[k] = v end
    end

    if type(NEXTINSLOT_DB.customWeights) ~= "table" then NEXTINSLOT_DB.customWeights = {} end
    if type(NEXTINSLOT_DB.liveCache) ~= "table" then NEXTINSLOT_DB.liveCache = {} end
    if type(NEXTINSLOT_PC.favorites) ~= "table" then NEXTINSLOT_PC.favorites = {} end
    if type(NEXTINSLOT_PC.bis) ~= "table" then NEXTINSLOT_PC.bis = {} end
    if type(NEXTINSLOT_PC.planned) ~= "table" then NEXTINSLOT_PC.planned = {} end
    if type(NEXTINSLOT_PC.specGroups) ~= "table" then NEXTINSLOT_PC.specGroups = {} end
    if type(NEXTINSLOT_PC.sourceFilters) ~= "table" then NEXTINSLOT_PC.sourceFilters = {} end
    return NEXTINSLOT_DB, NEXTINSLOT_PC
end

function NextInSlot:GetSetting(key, fallback)
    local db = self:EnsureDB()
    if db[key] ~= nil then return db[key] end
    if fallback ~= nil then return fallback end
    return self.DEFAULTS_DB[key]
end

function NextInSlot:SetSetting(key, value)
    local db = self:EnsureDB()
    db[key] = value
end

function NextInSlot:GetActiveFlavor()
    if self.IsForever and self:IsForever() then return "forever" end
    local build = self.GetWoWBuild and self:GetWoWBuild() or "CLASSIC"
    if build == "CLASSIC" then return self.FlavorData["classic_era"] and "classic_era" or "forever" end
    if build == "TBC" then return self.FlavorData["tbc"] and "tbc" or "forever" end
    if build == "WRATH" then return self.FlavorData["wrath"] and "wrath" or "forever" end
    return "forever"
end

function NextInSlot:GetFlavorData(flavor)
    local key = flavor or self:GetActiveFlavor()
    local data = self.FlavorData[key] or self.FlavorData["forever"]
    if type(data) ~= "table" then
        return {meta = {}, items = {}, sources = {}}
    end

    data.items = data.items or {}
    data.sources = data.sources or {}
    data.meta = data.meta or {}
    return data
end

function NextInSlot:GetLiveCache()
    local db = self:EnsureDB()
    local flavor = self:GetActiveFlavor()
    if type(db.liveCache[flavor]) ~= "table" then db.liveCache[flavor] = {} end
    return db.liveCache[flavor]
end

function NextInSlot:IsFavorite(itemId)
    if not itemId then return false end
    local _, pc = self:EnsureDB()
    return pc.favorites[itemId] == true
end

function NextInSlot:ToggleFavorite(itemId)
    if not itemId then return false end
    local _, pc = self:EnsureDB()
    if pc.favorites[itemId] then
        pc.favorites[itemId] = nil
    else
        pc.favorites[itemId] = true
    end

    self:NotifyChange("favorites", itemId)
    return pc.favorites[itemId] == true
end

function NextInSlot:GetBisItem(specKey, slotId)
    if not specKey or not slotId then return nil end
    local _, pc = self:EnsureDB()
    local bySpec = pc.bis[specKey]
    return bySpec and bySpec[slotId] or nil
end

function NextInSlot:IsBisItem(itemId, specKey, slotId)
    if not itemId or not specKey then return false end
    local _, pc = self:EnsureDB()
    local bySpec = pc.bis[specKey]
    if not bySpec then return false end
    if slotId then return bySpec[slotId] == itemId end
    for _, savedId in pairs(bySpec) do
        if savedId == itemId then return true end
    end

    return false
end

function NextInSlot:IsBisItemAnySpec(itemId)
    if not itemId then return false, false end
    local _, pc = self:EnsureDB()
    local activeSpec = self.GetActiveSpecKey and self:GetActiveSpecKey() or nil
    local dualSpec = self.GetDualSpecKey and self:GetDualSpecKey() or nil
    local found = false
    local foundMain = false
    for specKey, bySpec in pairs(pc.bis) do
        if type(bySpec) == "table" then
            for _, savedId in pairs(bySpec) do
                if savedId == itemId then
                    found = true
                    if specKey == activeSpec or specKey == dualSpec then
                        foundMain = true
                        return true, true
                    end
                end
            end
        end
    end

    return found, foundMain
end

function NextInSlot:ToggleBisItem(itemId, specKey, slotId)
    if not itemId or not specKey or not slotId then return false end
    local _, pc = self:EnsureDB()
    if type(pc.bis[specKey]) ~= "table" then pc.bis[specKey] = {} end
    local isNow = false
    if pc.bis[specKey][slotId] == itemId then
        pc.bis[specKey][slotId] = nil
    else
        pc.bis[specKey][slotId] = itemId
        isNow = true
    end

    self:NotifyChange("bis", itemId)
    return isNow
end

function NextInSlot:GetPlannedSlot(specKey, slotId)
    if not specKey or not slotId then return nil end
    local _, pc = self:EnsureDB()
    local bySpec = pc.planned[specKey]
    return bySpec and bySpec[slotId] or nil
end

function NextInSlot:HasPlannedSlots(specKey)
    if not specKey then return false end
    local _, pc = self:EnsureDB()
    local bySpec = pc.planned[specKey]
    if type(bySpec) ~= "table" then return false end
    for _ in pairs(bySpec) do
        return true
    end

    return false
end

function NextInSlot:SetPlannedSlot(specKey, slotId, itemId)
    if not specKey or not slotId then return end
    local _, pc = self:EnsureDB()
    if type(pc.planned[specKey]) ~= "table" then pc.planned[specKey] = {} end
    pc.planned[specKey][slotId] = itemId or nil
    self:NotifyChange("planned", slotId)
end

function NextInSlot:ClearPlannedSlots(specKey)
    if not specKey then return end
    local _, pc = self:EnsureDB()
    if type(pc.planned[specKey]) == "table" then
        wipe(pc.planned[specKey])
    end

    self:NotifyChange("planned", specKey)
end

function NextInSlot:AddChangeListener(callback)
    if type(callback) ~= "function" then return end
    table.insert(self.Listeners, callback)
end

function NextInSlot:NotifyChange(reason, payload)
    for _, callback in ipairs(self.Listeners) do
        local ok, err = pcall(callback, reason, payload)
        if not ok and geterrorhandler then geterrorhandler()(err) end
    end
end

function NextInSlot:GetItemOwnershipLocation(itemId)
    if not itemId then return nil end
    local numSlotsFn = C_Container and C_Container.GetContainerNumSlots or GetContainerNumSlots
    local itemIdFn = C_Container and C_Container.GetContainerItemID or GetContainerItemID
    if numSlotsFn and itemIdFn then
        local maxBag = NUM_BAG_SLOTS or 4
        for bag = 0, maxBag do
            local okN, slots = pcall(numSlotsFn, bag)
            if okN and type(slots) == "number" and slots > 0 then
                for s = 1, slots do
                    local okI, cid = pcall(itemIdFn, bag, s)
                    if okI and cid == itemId then return "BAGS" end
                end
            end
        end
    end

    local countFn = C_Item and C_Item.GetItemCount or GetItemCount
    if countFn then
        local okAll, withBank = pcall(countFn, itemId, true)
        local okBag, withoutBank = pcall(countFn, itemId, false)
        if okAll and okBag and type(withBank) == "number" and type(withoutBank) == "number" and withBank > withoutBank then
            return "BANK"
        end
    end

    return nil
end

function NextInSlot:GetItemDisplayInfo(itemId)
    local data = self:GetFlavorData()
    local rec = data.items[itemId]
    local live = self:GetLiveCache()[itemId]
    local getItemInfo = C_Item and C_Item.GetItemInfo or GetItemInfo
    local name, link, quality, ilvl, reqLvl, _, _, _, equipLoc, icon
    if getItemInfo then
        name, link, quality, ilvl, reqLvl, _, _, _, equipLoc, icon = getItemInfo(itemId)
    end

    if name then
        if type(live) ~= "table" then
            live = {}
            self:GetLiveCache()[itemId] = live
        end

        live.n = name
        live.q = quality or live.q
        live.il = ilvl or live.il
        live.rl = reqLvl or live.rl
        live.ic = icon or live.ic
        if equipLoc and ITEM_EQUIP_LOC_TO_INVTYPE[equipLoc] then
            live.it = ITEM_EQUIP_LOC_TO_INVTYPE[equipLoc]
        end
    end

    local resolvedName = name or (live and live.n) or (rec and rec.n ~= "" and rec.n) or (self:Trans("LID_ITEM_FALLBACK") .. " #" .. tostring(itemId))
    local resolvedQuality = quality or (live and live.q) or (rec and rec.q) or 1
    local resolvedIlvl = ilvl or (live and live.il) or (rec and rec.il) or 0
    local resolvedReqLvl = reqLvl or (live and live.rl) or (rec and rec.rl) or 0
    local resolvedIcon = icon or (live and live.ic) or (rec and rec.ic) or 134400
    local resolvedInvType = (equipLoc and ITEM_EQUIP_LOC_TO_INVTYPE[equipLoc]) or (live and live.it) or (rec and rec.it) or 0
    return {
        id = itemId,
        name = resolvedName,
        link = link,
        quality = resolvedQuality,
        ilvl = resolvedIlvl,
        reqLvl = resolvedReqLvl,
        icon = resolvedIcon,
        invType = resolvedInvType,
        hydrated = name ~= nil,
    }
end

local hydrateQueued = {}
local hydrateTimerPending = false

function NextInSlot:QueueHydrateItem(itemId)
    if not itemId or hydrateQueued[itemId] then return false end
    if not C_Item or not C_Item.RequestLoadItemDataByID then return false end
    hydrateQueued[itemId] = true
    self.PendingHydrate[itemId] = true
    pcall(C_Item.RequestLoadItemDataByID, itemId)
    return true
end

local function OnItemDataLoaded(itemId, success)
    if not NextInSlot.PendingHydrate[itemId] then return end
    NextInSlot.PendingHydrate[itemId] = nil
    if not success then return end
    if NextInSlot.RefreshLiveItemStats then NextInSlot:RefreshLiveItemStats(itemId) end
    if NextInSlot.InvalidateScoreCache then NextInSlot:InvalidateScoreCache() end
    if not hydrateTimerPending and C_Timer and C_Timer.After then
        hydrateTimerPending = true
        C_Timer.After(0.2, function()
            hydrateTimerPending = false
            NextInSlot:NotifyChange("hydrated", itemId)
        end)
    end
end

function NextInSlot:OnDesignChanged(design)
    if self.Theme and self.Theme.Refresh then self.Theme:Refresh(design) end
    self:NotifyChange("design", design)
end

function NextInSlot:RefreshLanguage()
    if self.SettingsWindow and self.SettingsWindow.RefreshLanguage then self.SettingsWindow:RefreshLanguage() end
    if self.WhatsNew and self.WhatsNew.RefreshLanguage then self.WhatsNew:RefreshLanguage() end
    self:NotifyChange("language")
end

function NextInSlot:HandleSlash(msg)
    local cmd = strtrim(strlower(msg or ""))
    if cmd == "settings" or cmd == "config" or cmd == "options" then
        if self.OpenSettings then self:OpenSettings() end
        return
    end

    if cmd == "reset" then
        local db = self:EnsureDB()
        db.WINDOW_POS = nil
        db.WINDOW_WIDTH = self.DEFAULTS_DB.WINDOW_WIDTH
        db.WINDOW_HEIGHT = self.DEFAULTS_DB.WINDOW_HEIGHT
        if self.ResetMainWindow then self:ResetMainWindow() end
        return
    end

    if self.ToggleMainWindow then self:ToggleMainWindow() end
end

local function SetupMinimapButton()
    local db = NextInSlot:EnsureDB()
    NextInSlot:CreateMinimapButton({
        name = "NextInSlot",
        icon = NextInSlot:GetAddonIcon(),
        dbtab = db,
        dbkey = "MMBTN",
        compKey = "ADDONCOMPARTMENT",
        vTT = {
            {"NextInSlot", "v" .. NextInSlot:GetAddonVersion()},
            {NextInSlot:Trans("LID_LEFTCLICK"), NextInSlot:Trans("LID_MM_OPEN")},
            {NextInSlot:Trans("LID_RIGHTCLICK"), NextInSlot:Trans("LID_MM_SETTINGS")},
            {NextInSlot:Trans("LID_SHIFTRIGHTCLICK"), NextInSlot:Trans("LID_MM_HIDE")},
        },
        funcL = function()
            if NextInSlot.ToggleMainWindow then NextInSlot:ToggleMainWindow() end
        end,
        funcR = function()
            if NextInSlot.OpenSettings then NextInSlot:OpenSettings() end
        end,
        funcSR = function()
            db.MMBTN = false
            NextInSlot:HideMMBtn("NextInSlot")
            if NextInSlot.SettingsWindow and NextInSlot.SettingsWindow.SyncMMBtn then
                NextInSlot.SettingsWindow:SyncMMBtn("NextInSlot", false)
            end
        end,
    })
end

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
eventFrame:RegisterEvent("PLAYER_LEVEL_UP")
eventFrame:RegisterEvent("ITEM_DATA_LOAD_RESULT")
pcall(eventFrame.RegisterEvent, eventFrame, "BAG_UPDATE_DELAYED")
pcall(eventFrame.RegisterEvent, eventFrame, "BANKFRAME_OPENED")
pcall(eventFrame.RegisterEvent, eventFrame, "PLAYER_TALENT_UPDATE")
pcall(eventFrame.RegisterEvent, eventFrame, "ACTIVE_TALENT_GROUP_CHANGED")
pcall(eventFrame.RegisterEvent, eventFrame, "ACTIVE_PLAYER_SPECIALIZATION_CHANGED")
pcall(eventFrame.RegisterEvent, eventFrame, "TRAIT_CONFIG_UPDATED")

eventFrame:SetScript("OnEvent", function(_, event, arg1, arg2)
    if event == "ADDON_LOADED" and arg1 == "NextInSlot" then
        NextInSlot:EnsureDB()
        NextInSlot:InitLanguage({
            getDB = function() return NEXTINSLOT_DB end,
            key = "LANGUAGE",
            onChange = function() NextInSlot:RefreshLanguage() end,
        })
        NextInSlot:InitAddonDesign({
            getDB = function() return NEXTINSLOT_DB end,
            key = "DESIGN",
            default = "forever",
            onChange = function(design) NextInSlot:OnDesignChanged(design) end,
        })
        NextInSlot:AddSlash("nis", function(msg) NextInSlot:HandleSlash(msg) end)
        NextInSlot:AddSlash("nextinslot", function(msg) NextInSlot:HandleSlash(msg) end)
    elseif event == "PLAYER_LOGIN" then
        NextInSlot:EnsureDB()
        SetupMinimapButton()
        if NextInSlot.DetectPlayerSpecs then NextInSlot:DetectPlayerSpecs() end
        if NextInSlot.InitTooltipHooks then NextInSlot:InitTooltipHooks() end
        if NextInSlot.InitItemOverlays then NextInSlot:InitItemOverlays() end
        if NextInSlot.RegisterCompendiumTab then NextInSlot:RegisterCompendiumTab() end
        if NextInSlot.InitWhatsNew then NextInSlot:InitWhatsNew(true) end
    elseif event == "ITEM_DATA_LOAD_RESULT" then
        OnItemDataLoaded(arg1, arg2)
    elseif event == "PLAYER_EQUIPMENT_CHANGED" then
        if NextInSlot.InvalidateScoreCache then NextInSlot:InvalidateScoreCache() end
        NextInSlot:NotifyChange("equipment", arg1)
    elseif event == "BAG_UPDATE_DELAYED" or event == "BANKFRAME_OPENED" then
        NextInSlot:NotifyChange("bags", event)
    elseif event == "PLAYER_LEVEL_UP" then
        NextInSlot:NotifyChange("level", arg1)
    else
        if NextInSlot.DetectPlayerSpecs then NextInSlot:DetectPlayerSpecs() end
        if NextInSlot.InvalidateScoreCache then NextInSlot:InvalidateScoreCache() end
        NextInSlot:NotifyChange("spec", event)
    end
end)
