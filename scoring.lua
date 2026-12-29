local _, NextInSlot = ...

local WOW_STAT_MAP = {
    ITEM_MOD_STRENGTH_SHORT = "str",
    ITEM_MOD_AGILITY_SHORT = "agi",
    ITEM_MOD_STAMINA_SHORT = "sta",
    ITEM_MOD_INTELLECT_SHORT = "int",
    ITEM_MOD_SPIRIT_SHORT = "spi",
    ITEM_MOD_ATTACK_POWER_SHORT = "ap",
    ITEM_MOD_RANGED_ATTACK_POWER_SHORT = "rap",
    ITEM_MOD_FERAL_ATTACK_POWER_SHORT = "fap",
    ITEM_MOD_CRIT_RATING_SHORT = "crit",
    ITEM_MOD_CRIT_MELEE_RATING_SHORT = "crit",
    ITEM_MOD_CRIT_RANGED_RATING_SHORT = "crit",
    ITEM_MOD_CRIT_SPELL_RATING_SHORT = "scrit",
    ITEM_MOD_HIT_RATING_SHORT = "hit",
    ITEM_MOD_HIT_MELEE_RATING_SHORT = "hit",
    ITEM_MOD_HIT_RANGED_RATING_SHORT = "hit",
    ITEM_MOD_HIT_SPELL_RATING_SHORT = "sphit",
    ITEM_MOD_HASTE_RATING_SHORT = "haste",
    ITEM_MOD_HASTE_MELEE_RATING_SHORT = "haste",
    ITEM_MOD_HASTE_RANGED_RATING_SHORT = "haste",
    ITEM_MOD_HASTE_SPELL_RATING_SHORT = "shaste",
    ITEM_MOD_ARMOR_PENETRATION_RATING_SHORT = "arp",
    ITEM_MOD_EXPERTISE_RATING_SHORT = "exp",
    ITEM_MOD_SPELL_POWER_SHORT = "sp",
    ITEM_MOD_SPELL_DAMAGE_DONE_SHORT = "sp",
    ITEM_MOD_SPELL_HEALING_DONE_SHORT = "heal",
    ITEM_MOD_MANA_REGENERATION_SHORT = "mp5",
    ITEM_MOD_POWER_REGEN0_SHORT = "mp5",
    ITEM_MOD_SPELL_PENETRATION_SHORT = "spen",
    ITEM_MOD_DEFENSE_SKILL_RATING_SHORT = "def",
    ITEM_MOD_DODGE_RATING_SHORT = "dodge",
    ITEM_MOD_PARRY_RATING_SHORT = "parry",
    ITEM_MOD_BLOCK_RATING_SHORT = "block",
    ITEM_MOD_BLOCK_VALUE_SHORT = "bv",
    ITEM_MOD_RESILIENCE_RATING_SHORT = "resil",
    ITEM_MOD_DAMAGE_PER_SECOND_SHORT = "dps",
    RESISTANCE0_NAME = "armor",
}

local CLASS_BIT_BY_TOKEN = {
    WARRIOR = 1,
    PALADIN = 2,
    HUNTER = 4,
    ROGUE = 8,
    PRIEST = 16,
    DEATHKNIGHT = 32,
    SHAMAN = 64,
    MAGE = 128,
    WARLOCK = 256,
    MONK = 512,
    DRUID = 1024,
}

local CLASS_MAX_ARMOR = {
    WARRIOR = 4,
    PALADIN = 4,
    HUNTER = 3,
    SHAMAN = 3,
    ROGUE = 2,
    DRUID = 2,
    PRIEST = 1,
    MAGE = 1,
    WARLOCK = 1,
}

local CLASS_SHIELDS = {
    WARRIOR = true,
    PALADIN = true,
    SHAMAN = true,
}

local CLASS_WEAPONS = {
    WARRIOR = {[0] = true, [1] = true, [2] = true, [3] = true, [4] = true, [5] = true, [6] = true, [7] = true, [8] = true, [10] = true, [13] = true, [15] = true, [16] = true, [18] = true},
    PALADIN = {[0] = true, [1] = true, [4] = true, [5] = true, [6] = true, [7] = true, [8] = true},
    HUNTER = {[0] = true, [1] = true, [2] = true, [3] = true, [6] = true, [7] = true, [8] = true, [10] = true, [13] = true, [15] = true, [16] = true, [18] = true},
    ROGUE = {[2] = true, [3] = true, [4] = true, [7] = true, [13] = true, [15] = true, [16] = true, [18] = true},
    PRIEST = {[4] = true, [10] = true, [15] = true, [19] = true},
    SHAMAN = {[0] = true, [1] = true, [4] = true, [5] = true, [10] = true, [13] = true, [15] = true},
    MAGE = {[7] = true, [10] = true, [15] = true, [19] = true},
    WARLOCK = {[7] = true, [10] = true, [15] = true, [19] = true},
    DRUID = {[4] = true, [5] = true, [6] = true, [10] = true, [13] = true, [15] = true},
}

local CLASS_RELIC_SUBCLASS = {
    PALADIN = 7,
    DRUID = 8,
    SHAMAN = 9,
}

local scoreCache = {}

function NextInSlot:InvalidateScoreCache()
    wipe(scoreCache)
end

local function BitAnd(a, b)
    if bit and bit.band then return bit.band(a, b) end
    local res, p = 0, 1
    while a > 0 and b > 0 do
        local ra, rb = a % 2, b % 2
        if ra == 1 and rb == 1 then res = res + p end
        a, b, p = (a - ra) / 2, (b - rb) / 2, p * 2
    end

    return res
end

local function ExtractItemId(itemIdOrLink)
    if type(itemIdOrLink) == "number" then return itemIdOrLink end
    if type(itemIdOrLink) == "string" then
        local id = tonumber(itemIdOrLink:match("item:(%d+)"))
        if id then return id end
        return tonumber(itemIdOrLink)
    end

    return nil
end

local function ResolveStatsLink(itemIdOrLink)
    if type(itemIdOrLink) == "string" and itemIdOrLink:find("item:", 1, true) then
        return itemIdOrLink
    end

    local id = ExtractItemId(itemIdOrLink)
    if not id then return nil end
    local getItemInfo = C_Item and C_Item.GetItemInfo or GetItemInfo
    if getItemInfo then
        local _, link = getItemInfo(id)
        if type(link) == "string" then return link end
    end

    return "item:" .. tostring(id)
end

local function ReadLiveStatsFromApi(itemIdOrLink)
    local getStats = C_Item and C_Item.GetItemStats or GetItemStats
    if not getStats then return nil end
    local query = ResolveStatsLink(itemIdOrLink)
    if not query then return nil end
    local ok, raw = pcall(getStats, query)
    if not ok or type(raw) ~= "table" then return nil end
    local parsed = {}
    local any = false
    for k, v in pairs(raw) do
        local mapped = WOW_STAT_MAP[k]
        if mapped and type(v) == "number" and v ~= 0 then
            parsed[mapped] = (parsed[mapped] or 0) + v
            any = true
        end
    end

    return any and parsed or nil
end

function NextInSlot:RefreshLiveItemStats(itemId)
    if not itemId then return end
    local info = self:GetItemDisplayInfo(itemId)
    local link = info and info.link
    if not link then return end
    local parsed = ReadLiveStatsFromApi(link)
    if not parsed then return end
    local live = self:GetLiveCache()
    if type(live[itemId]) ~= "table" then live[itemId] = {} end
    live[itemId].s = parsed
    self:InvalidateScoreCache()
end

function NextInSlot:GetItemStatsTable(itemIdOrLink)
    local itemId = ExtractItemId(itemIdOrLink)
    local stats = nil
    if type(itemIdOrLink) == "string" and itemIdOrLink:find("item:", 1, true) then
        stats = ReadLiveStatsFromApi(itemIdOrLink)
    end

    if not stats and itemId then
        local liveParsed = ReadLiveStatsFromApi(itemId)
        if liveParsed then
            local cache = self:GetLiveCache()
            if type(cache[itemId]) ~= "table" then cache[itemId] = {} end
            cache[itemId].s = liveParsed
            stats = liveParsed
        else
            local live = self:GetLiveCache()[itemId]
            if live and type(live.s) == "table" then
                stats = live.s
            end
        end
    end

    local data = self:GetFlavorData()
    local rec = itemId and data.items[itemId] or nil
    local merged = {}
    if rec then
        if rec.ar and rec.ar > 0 then merged.armor = rec.ar end
        if rec.dps and rec.dps > 0 then merged.dps = rec.dps end
        if type(rec.s) == "table" then
            for k, v in pairs(rec.s) do
                merged[k] = v
            end
        end
    end

    if type(stats) == "table" then
        for k, v in pairs(stats) do
            merged[k] = v
        end
    end

    return merged
end

function NextInSlot:ScoreItem(itemIdOrLink, specKey)
    if not itemIdOrLink or not specKey then return 0 end
    local cacheKey = tostring(itemIdOrLink) .. "|" .. specKey
    if scoreCache[cacheKey] ~= nil then return scoreCache[cacheKey] end
    local weights = self:GetSpecWeights(specKey)
    local stats = self:GetItemStatsTable(itemIdOrLink)
    local total = 0
    for statKey, amount in pairs(stats) do
        local w = weights[statKey]
        if w and amount then
            total = total + (amount * w)
        end
    end

    total = math.floor(total * 10 + 0.5) / 10
    scoreCache[cacheKey] = total
    return total
end

function NextInSlot:GetEquippedSlotItem(slotId)
    if not slotId then return nil end
    local link = GetInventoryItemLink and GetInventoryItemLink("player", slotId) or nil
    local itemId = GetInventoryItemID and GetInventoryItemID("player", slotId) or ExtractItemId(link)
    if not itemId and not link then return nil end
    local info = itemId and self:GetItemDisplayInfo(itemId) or nil
    local icon = GetInventoryItemTexture and GetInventoryItemTexture("player", slotId) or (info and info.icon) or 134400
    return {
        slotId = slotId,
        itemId = itemId,
        link = link,
        name = info and info.name or "",
        quality = info and info.quality or 1,
        ilvl = info and info.ilvl or 0,
        invType = info and info.invType or 0,
        icon = icon,
    }
end

function NextInSlot:GetEquippedComparisonScore(slotId, invType, specKey)
    if slotId == 16 and invType == 17 then
        local mh = self:GetEquippedSlotItem(16)
        local oh = self:GetEquippedSlotItem(17)
        local s1 = mh and self:ScoreItem(mh.link or mh.itemId, specKey) or 0
        local s2 = oh and self:ScoreItem(oh.link or oh.itemId, specKey) or 0
        return s1 + s2, mh and mh.itemId or nil
    end

    local eq = self:GetEquippedSlotItem(slotId)
    if not eq then return 0, nil end
    return self:ScoreItem(eq.link or eq.itemId, specKey), eq.itemId
end

function NextInSlot:ResolveSlotsForInvType(invType)
    if invType == 1 then return {1} end
    if invType == 2 then return {2} end
    if invType == 3 then return {3} end
    if invType == 5 or invType == 20 then return {5} end
    if invType == 6 then return {6} end
    if invType == 7 then return {7} end
    if invType == 8 then return {8} end
    if invType == 9 then return {9} end
    if invType == 10 then return {10} end
    if invType == 11 then return {11, 12} end
    if invType == 12 then return {13, 14} end
    if invType == 16 then return {15} end
    if invType == 13 then return {16, 17} end
    if invType == 17 or invType == 21 then return {16} end
    if invType == 14 or invType == 22 or invType == 23 then return {17} end
    if invType == 15 or invType == 25 or invType == 26 or invType == 28 then return {18} end
    return {}
end

function NextInSlot:CompareItemToEquipped(itemIdOrLink, slotId, specKey)
    local itemId = ExtractItemId(itemIdOrLink)
    local data = self:GetFlavorData()
    local rec = itemId and data.items[itemId] or nil
    local invType = rec and rec.it or 0
    if invType == 0 and itemId then
        local info = self:GetItemDisplayInfo(itemId)
        invType = info and info.invType or 0
    end

    local score = self:ScoreItem(itemIdOrLink, specKey)
    local eqScore, eqItemId = 0, nil
    if slotId then
        eqScore, eqItemId = self:GetEquippedComparisonScore(slotId, invType, specKey)
    else
        local slots = self:ResolveSlotsForInvType(invType)
        local bestEq = nil
        for _, sid in ipairs(slots) do
            local s, eid = self:GetEquippedComparisonScore(sid, invType, specKey)
            if eid == itemId then
                eqScore, eqItemId = s, eid
                bestEq = s
                break
            end

            if bestEq == nil or s < bestEq then
                bestEq = s
                eqScore, eqItemId = s, eid
            end
        end
    end

    local isEquipped = itemId ~= nil and eqItemId ~= nil and itemId == eqItemId
    local delta = math.floor((score - eqScore) * 10 + 0.5) / 10
    local pct = 0
    if isEquipped then
        pct = 0
    elseif eqScore > 0 then
        pct = math.floor(((score - eqScore) / eqScore) * 1000 + 0.5) / 10
    elseif score > 0 then
        pct = 100
    end

    return {
        score = score,
        eqScore = eqScore,
        delta = delta,
        pct = pct,
        isEquipped = isEquipped,
        isUpgrade = not isEquipped and delta > 0.05,
        isDowngrade = not isEquipped and delta < -0.05,
    }
end

function NextInSlot:GetDualSpecComparison(itemIdOrLink, slotId)
    local primarySpec = self:GetActiveSpecKey()
    local dualSpec = self:GetDualSpecKey()
    local primaryCmp = self:CompareItemToEquipped(itemIdOrLink, slotId, primarySpec)
    local dualCmp = dualSpec and self:CompareItemToEquipped(itemIdOrLink, slotId, dualSpec) or nil
    return {
        primarySpec = primarySpec,
        primary = primaryCmp,
        dualSpec = dualSpec,
        dual = dualCmp,
    }
end

function NextInSlot:GetPlayerFactionCode()
    local faction = UnitFactionGroup and UnitFactionGroup("player") or nil
    if faction == "Alliance" then return 1 end
    if faction == "Horde" then return 2 end
    return 0
end

function NextInSlot:CanClassEquipItem(classToken, itemId, rec)
    if not rec then return true end
    local classBit = CLASS_BIT_BY_TOKEN[classToken]
    if rec.cm and rec.cm > 0 and classBit and BitAnd(rec.cm, classBit) == 0 then
        return false
    end

    if rec.c == 4 then
        if rec.it == 14 or rec.sc == 6 then
            return CLASS_SHIELDS[classToken] == true
        end

        if rec.it == 28 then
            return CLASS_RELIC_SUBCLASS[classToken] == rec.sc
        end

        if rec.sc and rec.sc >= 1 and rec.sc <= 4 then
            local maxArmor = CLASS_MAX_ARMOR[classToken] or 1
            if rec.sc > maxArmor then return false end
        end
    elseif rec.c == 2 then
        local allowed = CLASS_WEAPONS[classToken]
        if allowed and rec.sc ~= nil and not allowed[rec.sc] then return false end
    end

    local data = self:GetFlavorData()
    local srcs = data.sources[itemId]
    local side = self:GetPlayerFactionCode()
    if side > 0 and type(srcs) == "table" and #srcs > 0 then
        local anyAllowed = false
        for _, s in ipairs(srcs) do
            if not s.sd or s.sd == 0 or s.sd == 3 or s.sd == side then
                anyAllowed = true
                break
            end
        end

        if not anyAllowed then return false end
    end

    return true
end

function NextInSlot:GetPrimarySource(itemId)
    local data = self:GetFlavorData()
    local srcs = data.sources[itemId]
    if type(srcs) ~= "table" or #srcs == 0 then return nil end
    local side = self:GetPlayerFactionCode()
    for _, s in ipairs(srcs) do
        if side == 0 or not s.sd or s.sd == 0 or s.sd == 3 or s.sd == side then
            return s
        end
    end

    return srcs[1]
end

function NextInSlot:FormatSourceText(src)
    if not src then return "" end
    local text = src.n or ""
    if src.d and src.d ~= "" and src.d ~= text then
        text = text .. " - " .. src.d
    end

    if src.ch and src.ch > 0 then
        text = text .. string.format(" (%.1f%%)", src.ch)
    end

    return text
end

local function MatchesLevelMode(rec, levelMode, playerLevel)
    local reqLvl = rec.rl or 0
    if levelMode == "CURRENT" then return reqLvl <= playerLevel end
    if levelMode == "NEAR" then return reqLvl <= (playerLevel + 5) and reqLvl >= math.max(0, playerLevel - 15) end
    if levelMode == "ENDGAME" then return reqLvl >= 50 or (rec.il or 0) >= 55 end
    return true
end

local function MatchesSourceFilters(srcs, sourceFilters, hasActiveSourceFilter)
    if not hasActiveSourceFilter then return true end
    for _, s in ipairs(srcs) do
        if sourceFilters[s.t] then return true end
    end

    return false
end

local function EvaluateCandidate(slot, itemId, rec, ctx)
    if not slot.invTypes[rec.it] or (rec.q or 2) < ctx.minQuality then return nil end
    if ctx.usableOnly and not NextInSlot:CanClassEquipItem(ctx.classToken, itemId, rec) then return nil end
    if not MatchesLevelMode(rec, ctx.levelMode, ctx.playerLevel) then return nil end
    local srcs = ctx.data.sources[itemId] or {}
    if not MatchesSourceFilters(srcs, ctx.sourceFilters, ctx.hasActiveSourceFilter) then return nil end

    local isFav = NextInSlot:IsFavorite(itemId)
    local isBis = NextInSlot:IsBisItem(itemId, ctx.specKey, ctx.slotId)
    if ctx.favBisOnly and not isFav and not isBis then return nil end

    local info = NextInSlot:GetItemDisplayInfo(itemId)
    if not info.hydrated and ctx.hydrateBudget < 80 and NextInSlot:QueueHydrateItem(itemId) then
        ctx.hydrateBudget = ctx.hydrateBudget + 1
    end

    local primarySrc = NextInSlot:GetPrimarySource(itemId)
    local srcText = NextInSlot:FormatSourceText(primarySrc)
    if ctx.search ~= "" and strlower(info.name):find(ctx.search, 1, true) == nil and strlower(srcText):find(ctx.search, 1, true) == nil then
        return nil
    end

    local cmp = NextInSlot:CompareItemToEquipped(info.link or itemId, ctx.slotId, ctx.specKey)
    if ctx.upgradesOnly and not cmp.isUpgrade and not isBis and not isFav then return nil end

    local secondCmp = ctx.dualSpec and NextInSlot:CompareItemToEquipped(info.link or itemId, ctx.slotId, ctx.dualSpec) or nil
    return {
        itemId = itemId,
        rec = rec,
        info = info,
        source = primarySrc,
        sourceText = srcText,
        sources = srcs,
        cmp = cmp,
        dualSpec = ctx.dualSpec,
        dualCmp = secondCmp,
        isFav = isFav,
        isBis = isBis,
    }
end

function NextInSlot:GetSlotCandidates(slotId, specKey, filters)
    local slot = self.SLOT_BY_ID[slotId]
    if not slot then return {} end
    specKey = specKey or self:GetSelectedSpecKey()
    local dualSpec = self:GetDualSpecKey()
    if dualSpec == specKey then
        local activeSpec = self:GetActiveSpecKey()
        dualSpec = activeSpec ~= specKey and activeSpec or nil
    end

    local sourceFilters = filters and filters.sources or nil
    local hasActiveSourceFilter = false
    if type(sourceFilters) == "table" then
        for _, enabled in pairs(sourceFilters) do
            if enabled then
                hasActiveSourceFilter = true
                break
            end
        end
    end

    local ctx = {
        slotId = slotId,
        specKey = specKey,
        dualSpec = dualSpec,
        data = self:GetFlavorData(),
        classToken = self:GetPlayerClassToken(),
        playerLevel = UnitLevel and UnitLevel("player") or 60,
        search = filters and filters.search and strlower(strtrim(filters.search)) or "",
        sourceFilters = sourceFilters,
        hasActiveSourceFilter = hasActiveSourceFilter,
        usableOnly = not filters or filters.usableOnly ~= false,
        upgradesOnly = filters and filters.upgradesOnly == true,
        favBisOnly = filters and filters.favBisOnly == true,
        levelMode = filters and filters.levelMode or "ALL",
        minQuality = filters and filters.minQuality or 2,
        hydrateBudget = 0,
    }

    local results = {}
    for itemId, rec in pairs(ctx.data.items) do
        local entry = EvaluateCandidate(slot, itemId, rec, ctx)
        if entry then table.insert(results, entry) end
    end

    table.sort(results, function(a, b)
        if a.isBis ~= b.isBis then return a.isBis end
        if a.cmp.score ~= b.cmp.score then return a.cmp.score > b.cmp.score end
        if a.info.ilvl ~= b.info.ilvl then return a.info.ilvl > b.info.ilvl end
        return a.info.name < b.info.name
    end)

    return results
end

function NextInSlot:SlotHasUpgrade(slotId, specKey)
    local slot = self.SLOT_BY_ID[slotId]
    if not slot then return false end
    specKey = specKey or self:GetSelectedSpecKey()
    local data = self:GetFlavorData()
    local classToken = self:GetPlayerClassToken()
    local playerLevel = UnitLevel and UnitLevel("player") or 60
    local eqScore = self:GetEquippedComparisonScore(slotId, 0, specKey)
    for itemId, rec in pairs(data.items) do
        if slot.invTypes[rec.it] and (rec.rl or 0) <= playerLevel and self:CanClassEquipItem(classToken, itemId, rec) then
            local score = self:ScoreItem(itemId, specKey)
            if score > eqScore + 0.5 then return true end
        end
    end

    return false
end

local function FindBestSlotForItem(invType, itemId, specKey, linkOrId)
    local bestSlot = nil
    local bestCmp = nil
    local bestMarked = false
    for _, slot in ipairs(NextInSlot.SLOTS) do
        if slot.invTypes[invType] then
            local isMarked = NextInSlot:GetPlannedSlot(specKey, slot.id) == itemId or NextInSlot:IsBisItem(itemId, specKey, slot.id)
            local cmp = NextInSlot:CompareItemToEquipped(linkOrId, slot.id, specKey)
            if not bestSlot or (isMarked and not bestMarked) or (isMarked == bestMarked and cmp.pct > bestCmp.pct) then
                bestSlot = slot
                bestCmp = cmp
                bestMarked = isMarked
            end
        end
    end

    return bestSlot, bestCmp
end

local function IsItemCurrentlyEquipped(itemId, invType)
    for _, slot in ipairs(NextInSlot.SLOTS) do
        if slot.invTypes[invType] then
            local eq = NextInSlot:GetEquippedSlotItem(slot.id)
            if eq and eq.itemId == itemId then return true end
        end
    end

    return false
end

local function ResolveLocationGroupKey(src)
    if not src then return nil, nil, nil end
    if src.t == "quest" then
        if src.z and src.z ~= "" then
            return "zone:" .. src.z, src.z, "dungeon"
        end

        return "quest:world", NextInSlot:Trans("LID_SRC_QUEST"), "quest"
    end

    local name = src.n or ""
    if name == "" then return nil, nil, nil end
    if src.t == "dungeon" or src.t == "raid" then
        return "zone:" .. name, name, src.t
    end

    return src.t .. ":" .. name, name, src.t
end

function NextInSlot:GetLocationSummary(specKey, filters)
    specKey = specKey or self:GetSelectedSpecKey()
    local dualSpec = self:GetDualSpecKey()
    if dualSpec == specKey then
        local activeSpec = self:GetActiveSpecKey()
        dualSpec = activeSpec ~= specKey and activeSpec or nil
    end

    local sourceFilters = filters and filters.sources or nil
    local hasActiveSourceFilter = false
    if type(sourceFilters) == "table" then
        for _, enabled in pairs(sourceFilters) do
            if enabled then
                hasActiveSourceFilter = true
                break
            end
        end
    end

    local data = self:GetFlavorData()
    local classToken = self:GetPlayerClassToken()
    local playerLevel = UnitLevel and UnitLevel("player") or 60
    local playerSide = self:GetPlayerFactionCode()
    local usableOnly = not filters or filters.usableOnly ~= false
    local onlyTarget = filters and (filters.onlyTarget == true or filters.targetsOnly == true) or false
    local onlyBis = filters and (filters.onlyBis == true or filters.targetsOnly == true) or false
    local onlyFav = filters and (filters.onlyFav == true or filters.targetsOnly == true) or false
    local anyMarkFilter = onlyTarget or onlyBis or onlyFav
    local levelMode = filters and filters.levelMode or "ALL"
    local minQuality = filters and filters.minQuality or 2
    local search = filters and filters.search and strlower(strtrim(filters.search)) or ""
    local sortMode = filters and filters.sortMode or "COUNT"

    local groupsByKey = {}
    local groups = {}

    for itemId, rec in pairs(data.items) do
        if (rec.q or 2) >= minQuality and MatchesLevelMode(rec, levelMode, playerLevel) and (not usableOnly or self:CanClassEquipItem(classToken, itemId, rec)) then
            local srcs = data.sources[itemId]
            if type(srcs) == "table" and #srcs > 0 and MatchesSourceFilters(srcs, sourceFilters, hasActiveSourceFilter) and not IsItemCurrentlyEquipped(itemId, rec.it) then
                local info = self:GetItemDisplayInfo(itemId)
                local slot, cmp = FindBestSlotForItem(rec.it, itemId, specKey, info.link or itemId)
                if slot and cmp then
                    local isPlanned = self:GetPlannedSlot(specKey, slot.id) == itemId
                    local isBis = self:IsBisItem(itemId, specKey, slot.id)
                    local isFav = self:IsFavorite(itemId)
                    local isMarked = isPlanned or isBis or isFav
                    local matchesMark = (onlyTarget and isPlanned) or (onlyBis and isBis) or (onlyFav and isFav)
                    local keep = anyMarkFilter and matchesMark or (not anyMarkFilter and (cmp.isUpgrade or isMarked))
                    if keep then
                        local secondCmp = dualSpec and self:CompareItemToEquipped(info.link or itemId, slot.id, dualSpec) or nil
                        for _, src in ipairs(srcs) do
                            local sideOk = playerSide == 0 or not src.sd or src.sd == 0 or src.sd == 3 or src.sd == playerSide
                            local srcOk = not hasActiveSourceFilter or sourceFilters[src.t] == true
                            if sideOk and srcOk then
                                local gKey, gName, gType = ResolveLocationGroupKey(src)
                                if gKey and gName then
                                    local srcText = self:FormatSourceText(src)
                                    local matchesSearch = search == "" or strlower(gName):find(search, 1, true) ~= nil or strlower(info.name):find(search, 1, true) ~= nil or strlower(srcText):find(search, 1, true) ~= nil
                                    if matchesSearch then
                                        local g = groupsByKey[gKey]
                                        if not g then
                                            g = {
                                                key = gKey,
                                                name = gName,
                                                srcType = gType,
                                                items = {},
                                                seen = {},
                                                totalPct = 0,
                                                bestPct = -9999,
                                                markedCount = 0,
                                            }
                                            groupsByKey[gKey] = g
                                            table.insert(groups, g)
                                        elseif src.t == "raid" or (src.t == "dungeon" and g.srcType == "quest") then
                                            g.srcType = src.t
                                        end

                                        if not g.seen[itemId] then
                                            g.seen[itemId] = true
                                            local pctGain = cmp.pct > 0 and cmp.pct or 0
                                            g.totalPct = g.totalPct + pctGain
                                            if cmp.pct > g.bestPct then g.bestPct = cmp.pct end
                                            if isMarked then g.markedCount = g.markedCount + 1 end
                                            table.insert(g.items, {
                                                itemId = itemId,
                                                slotId = slot.id,
                                                slotLabel = slot.label,
                                                rec = rec,
                                                info = info,
                                                source = src,
                                                sourceText = srcText,
                                                cmp = cmp,
                                                dualSpec = dualSpec,
                                                dualCmp = secondCmp,
                                                isPlanned = isPlanned,
                                                isBis = isBis,
                                                isFav = isFav,
                                                isMarked = isMarked,
                                            })
                                        end
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end

    for _, g in ipairs(groups) do
        g.count = #g.items
        if g.bestPct == -9999 then g.bestPct = 0 end
        table.sort(g.items, function(a, b)
            if a.isPlanned ~= b.isPlanned then return a.isPlanned end
            if a.isBis ~= b.isBis then return a.isBis end
            if a.cmp.pct ~= b.cmp.pct then return a.cmp.pct > b.cmp.pct end
            if a.info.ilvl ~= b.info.ilvl then return a.info.ilvl > b.info.ilvl end
            return a.info.name < b.info.name
        end)
    end

    table.sort(groups, function(a, b)
        if sortMode == "TOTAL_PCT" then
            if a.totalPct ~= b.totalPct then return a.totalPct > b.totalPct end
            if a.count ~= b.count then return a.count > b.count end
        elseif sortMode == "BEST_PCT" then
            if a.bestPct ~= b.bestPct then return a.bestPct > b.bestPct end
            if a.count ~= b.count then return a.count > b.count end
        elseif sortMode == "MARKS" then
            if a.markedCount ~= b.markedCount then return a.markedCount > b.markedCount end
            if a.count ~= b.count then return a.count > b.count end
            if a.totalPct ~= b.totalPct then return a.totalPct > b.totalPct end
        else
            if a.count ~= b.count then return a.count > b.count end
            if a.markedCount ~= b.markedCount then return a.markedCount > b.markedCount end
            if a.totalPct ~= b.totalPct then return a.totalPct > b.totalPct end
        end

        return a.name < b.name
    end)

    return groups
end
