local _, NextInSlot = ...

NextInSlot.STAT_ORDER = {
    "dps", "str", "agi", "sta", "int", "spi",
    "ap", "rap", "fap", "crit", "hit", "haste", "arp", "exp",
    "sp", "heal", "scrit", "sphit", "shaste", "mp5", "spen",
    "fsp", "frsp", "ssp", "nsp", "asp", "hsp",
    "armor", "def", "dodge", "parry", "block", "bv", "resil",
}

NextInSlot.STAT_LABELS = {
    dps = "LID_STAT_DPS",
    str = "LID_STAT_STR",
    agi = "LID_STAT_AGI",
    sta = "LID_STAT_STA",
    int = "LID_STAT_INT",
    spi = "LID_STAT_SPI",
    ap = "LID_STAT_AP",
    rap = "LID_STAT_RAP",
    fap = "LID_STAT_FAP",
    crit = "LID_STAT_CRIT",
    hit = "LID_STAT_HIT",
    haste = "LID_STAT_HASTE",
    arp = "LID_STAT_ARP",
    exp = "LID_STAT_EXP",
    sp = "LID_STAT_SP",
    heal = "LID_STAT_HEAL",
    scrit = "LID_STAT_SCRIT",
    sphit = "LID_STAT_SHIT",
    shaste = "LID_STAT_SHASTE",
    mp5 = "LID_STAT_MP5",
    spen = "LID_STAT_SPEN",
    fsp = "LID_STAT_FSP",
    frsp = "LID_STAT_FRSP",
    ssp = "LID_STAT_SSP",
    nsp = "LID_STAT_NSP",
    asp = "LID_STAT_ASP",
    hsp = "LID_STAT_HSP",
    armor = "LID_STAT_ARMOR",
    def = "LID_STAT_DEF",
    dodge = "LID_STAT_DODGE",
    parry = "LID_STAT_PARRY",
    block = "LID_STAT_BLOCK",
    bv = "LID_STAT_BV",
    resil = "LID_STAT_RESIL",
}

NextInSlot.SPECS = {
    WARRIOR_ARMS = {
        class = "WARRIOR", tab = 1, role = "DPS", label = "LID_SPEC_WARRIOR_ARMS", icon = 132355,
        weights = {dps = 6.5, str = 2.2, agi = 1.5, sta = 0.6, ap = 1.0, crit = 1.0, hit = 1.4, haste = 0.9, arp = 0.8, exp = 1.5, armor = 0.04},
    },
    WARRIOR_FURY = {
        class = "WARRIOR", tab = 2, role = "DPS", label = "LID_SPEC_WARRIOR_FURY", icon = 132347,
        weights = {dps = 6.2, str = 2.1, agi = 1.6, sta = 0.5, ap = 1.0, crit = 1.05, hit = 1.6, haste = 1.1, arp = 0.8, exp = 1.6, armor = 0.03},
    },
    WARRIOR_PROT = {
        class = "WARRIOR", tab = 3, role = "TANK", label = "LID_SPEC_WARRIOR_PROT", icon = 132341,
        weights = {dps = 3.8, sta = 2.8, str = 1.5, agi = 1.8, ap = 0.6, armor = 0.22, def = 1.4, dodge = 1.3, parry = 1.2, block = 1.5, bv = 1.1, hit = 1.2, crit = 0.7, haste = 0.8, exp = 1.5},
    },
    PALADIN_HOLY = {
        class = "PALADIN", tab = 1, role = "HEALER", label = "LID_SPEC_PALADIN_HOLY", icon = 135920,
        weights = {int = 1.6, spi = 0.5, sta = 0.5, heal = 1.5, sp = 1.2, hsp = 1.0, scrit = 1.0, mp5 = 2.8, shaste = 1.0, armor = 0.04},
    },
    PALADIN_PROT = {
        class = "PALADIN", tab = 2, role = "TANK", label = "LID_SPEC_PALADIN_PROT", icon = 135893,
        weights = {dps = 3.0, sta = 2.7, str = 1.2, int = 1.1, agi = 1.2, sp = 1.3, hsp = 1.1, armor = 0.22, def = 1.4, dodge = 1.2, parry = 1.1, block = 1.6, bv = 1.2, hit = 1.1, exp = 1.3, mp5 = 1.4},
    },
    PALADIN_RET = {
        class = "PALADIN", tab = 3, role = "DPS", label = "LID_SPEC_PALADIN_RET", icon = 135873,
        weights = {dps = 6.2, str = 2.2, agi = 1.4, int = 0.6, sta = 0.6, ap = 1.0, sp = 0.7, hsp = 0.5, crit = 1.0, hit = 1.4, haste = 1.0, exp = 1.4, armor = 0.04},
    },
    HUNTER_BM = {
        class = "HUNTER", tab = 1, role = "DPS", label = "LID_SPEC_HUNTER_BM", icon = 132164,
        weights = {dps = 6.0, agi = 2.3, int = 0.7, sta = 0.5, ap = 1.0, rap = 1.0, crit = 1.0, hit = 1.4, haste = 1.0, arp = 0.7, mp5 = 0.6, armor = 0.03},
    },
    HUNTER_MM = {
        class = "HUNTER", tab = 2, role = "DPS", label = "LID_SPEC_HUNTER_MM", icon = 132222,
        weights = {dps = 6.4, agi = 2.4, int = 0.7, sta = 0.5, ap = 1.0, rap = 1.05, crit = 1.1, hit = 1.4, haste = 0.9, arp = 0.8, mp5 = 0.6, armor = 0.03},
    },
    HUNTER_SURV = {
        class = "HUNTER", tab = 3, role = "DPS", label = "LID_SPEC_HUNTER_SURV", icon = 132215,
        weights = {dps = 5.8, agi = 2.5, sta = 0.6, int = 0.6, ap = 1.0, rap = 1.0, crit = 1.05, hit = 1.4, haste = 0.9, arp = 0.7, armor = 0.03},
    },
    ROGUE_ASSA = {
        class = "ROGUE", tab = 1, role = "DPS", label = "LID_SPEC_ROGUE_ASSA", icon = 132292,
        weights = {dps = 6.0, agi = 2.2, str = 1.1, sta = 0.5, ap = 1.0, crit = 1.0, hit = 1.5, haste = 1.1, arp = 0.7, exp = 1.5, armor = 0.03},
    },
    ROGUE_COMBAT = {
        class = "ROGUE", tab = 2, role = "DPS", label = "LID_SPEC_ROGUE_COMBAT", icon = 132090,
        weights = {dps = 6.5, agi = 2.2, str = 1.1, sta = 0.5, ap = 1.0, crit = 0.95, hit = 1.6, haste = 1.2, arp = 0.8, exp = 1.6, armor = 0.03},
    },
    ROGUE_SUB = {
        class = "ROGUE", tab = 3, role = "DPS", label = "LID_SPEC_ROGUE_SUB", icon = 132320,
        weights = {dps = 6.0, agi = 2.4, str = 1.0, sta = 0.6, ap = 1.0, crit = 1.05, hit = 1.4, haste = 0.9, arp = 0.7, exp = 1.4, armor = 0.03},
    },
    PRIEST_DISC = {
        class = "PRIEST", tab = 1, role = "HEALER", label = "LID_SPEC_PRIEST_DISC", icon = 135940,
        weights = {int = 1.5, spi = 1.4, sta = 0.5, heal = 1.5, sp = 1.2, hsp = 0.9, mp5 = 2.9, scrit = 0.85, shaste = 1.0},
    },
    PRIEST_HOLY = {
        class = "PRIEST", tab = 2, role = "HEALER", label = "LID_SPEC_PRIEST_HOLY", icon = 135920,
        weights = {int = 1.4, spi = 1.6, sta = 0.5, heal = 1.6, sp = 1.2, hsp = 1.0, mp5 = 3.1, scrit = 0.8, shaste = 1.0},
    },
    PRIEST_SHADOW = {
        class = "PRIEST", tab = 3, role = "DPS", label = "LID_SPEC_PRIEST_SHADOW", icon = 136207,
        weights = {int = 1.0, spi = 0.7, sta = 0.5, sp = 1.6, ssp = 1.6, sphit = 1.7, scrit = 0.8, shaste = 1.1, mp5 = 1.3, spen = 0.3},
    },
    SHAMAN_ELE = {
        class = "SHAMAN", tab = 1, role = "DPS", label = "LID_SPEC_SHAMAN_ELE", icon = 136048,
        weights = {int = 1.2, spi = 0.4, sta = 0.5, sp = 1.6, nsp = 1.5, fsp = 1.0, sphit = 1.7, scrit = 1.0, shaste = 1.1, mp5 = 1.6, spen = 0.3},
    },
    SHAMAN_ENH = {
        class = "SHAMAN", tab = 2, role = "DPS", label = "LID_SPEC_SHAMAN_ENH", icon = 136051,
        weights = {dps = 6.0, str = 2.0, agi = 1.7, int = 0.8, sta = 0.6, ap = 1.0, sp = 0.8, crit = 1.0, hit = 1.4, haste = 1.1, exp = 1.4, armor = 0.03},
    },
    SHAMAN_RESTO = {
        class = "SHAMAN", tab = 3, role = "HEALER", label = "LID_SPEC_SHAMAN_RESTO", icon = 136052,
        weights = {int = 1.5, spi = 0.7, sta = 0.5, heal = 1.6, sp = 1.2, mp5 = 3.2, scrit = 0.85, shaste = 1.05},
    },
    MAGE_ARCANE = {
        class = "MAGE", tab = 1, role = "DPS", label = "LID_SPEC_MAGE_ARCANE", icon = 135932,
        weights = {int = 1.3, spi = 0.6, sta = 0.4, sp = 1.6, asp = 1.5, sphit = 1.7, scrit = 0.95, shaste = 1.15, mp5 = 1.3, spen = 0.3},
    },
    MAGE_FIRE = {
        class = "MAGE", tab = 2, role = "DPS", label = "LID_SPEC_MAGE_FIRE", icon = 135810,
        weights = {int = 1.1, spi = 0.5, sta = 0.4, sp = 1.6, fsp = 1.6, sphit = 1.8, scrit = 1.1, shaste = 1.05, mp5 = 0.9, spen = 0.3},
    },
    MAGE_FROST = {
        class = "MAGE", tab = 3, role = "DPS", label = "LID_SPEC_MAGE_FROST", icon = 135846,
        weights = {int = 1.1, spi = 0.5, sta = 0.4, sp = 1.6, frsp = 1.6, sphit = 1.8, scrit = 0.95, shaste = 1.05, mp5 = 0.9, spen = 0.3},
    },
    WARLOCK_AFFLI = {
        class = "WARLOCK", tab = 1, role = "DPS", label = "LID_SPEC_WARLOCK_AFFLI", icon = 136145,
        weights = {int = 1.0, spi = 0.5, sta = 0.7, sp = 1.6, ssp = 1.6, sphit = 1.8, scrit = 0.8, shaste = 1.1, mp5 = 0.8, spen = 0.3},
    },
    WARLOCK_DEMO = {
        class = "WARLOCK", tab = 2, role = "DPS", label = "LID_SPEC_WARLOCK_DEMO", icon = 136172,
        weights = {int = 1.1, spi = 0.5, sta = 0.8, sp = 1.6, ssp = 1.4, fsp = 1.2, sphit = 1.7, scrit = 0.95, shaste = 1.05, mp5 = 0.8, spen = 0.3},
    },
    WARLOCK_DESTRO = {
        class = "WARLOCK", tab = 3, role = "DPS", label = "LID_SPEC_WARLOCK_DESTRO", icon = 136186,
        weights = {int = 1.0, spi = 0.4, sta = 0.6, sp = 1.6, fsp = 1.5, ssp = 1.5, sphit = 1.8, scrit = 1.05, shaste = 1.1, mp5 = 0.6, spen = 0.3},
    },
    DRUID_BALANCE = {
        class = "DRUID", tab = 1, role = "DPS", label = "LID_SPEC_DRUID_BALANCE", icon = 136096,
        weights = {int = 1.2, spi = 0.7, sta = 0.5, sp = 1.6, asp = 1.4, nsp = 1.4, sphit = 1.7, scrit = 1.0, shaste = 1.05, mp5 = 1.6},
    },
    DRUID_FERAL_DPS = {
        class = "DRUID", tab = 2, role = "DPS", label = "LID_SPEC_DRUID_FERAL_DPS", icon = 132115,
        weights = {dps = 6.2, str = 2.3, agi = 2.3, sta = 0.6, int = 0.2, ap = 1.0, fap = 1.0, armor = 0.05, crit = 0.9, hit = 1.3, haste = 1.0, arp = 0.8, exp = 1.6},
    },
    DRUID_FERAL_TANK = {
        class = "DRUID", tab = 2, role = "TANK", label = "LID_SPEC_DRUID_FERAL_TANK", icon = 132276,
        weights = {dps = 4.2, sta = 2.8, agi = 2.5, str = 1.4, ap = 0.7, fap = 0.7, armor = 0.35, def = 1.4, dodge = 1.4, hit = 1.1, crit = 0.7, haste = 0.9, exp = 1.5},
    },
    DRUID_RESTO = {
        class = "DRUID", tab = 3, role = "HEALER", label = "LID_SPEC_DRUID_RESTO", icon = 136041,
        weights = {int = 1.4, spi = 1.6, sta = 0.5, heal = 1.6, sp = 1.2, mp5 = 2.9, scrit = 0.8, shaste = 1.0},
    },
}

NextInSlot.CLASS_SPECS = {
    WARRIOR = {"WARRIOR_ARMS", "WARRIOR_FURY", "WARRIOR_PROT"},
    PALADIN = {"PALADIN_HOLY", "PALADIN_PROT", "PALADIN_RET"},
    HUNTER = {"HUNTER_BM", "HUNTER_MM", "HUNTER_SURV"},
    ROGUE = {"ROGUE_ASSA", "ROGUE_COMBAT", "ROGUE_SUB"},
    PRIEST = {"PRIEST_DISC", "PRIEST_HOLY", "PRIEST_SHADOW"},
    SHAMAN = {"SHAMAN_ELE", "SHAMAN_ENH", "SHAMAN_RESTO"},
    MAGE = {"MAGE_ARCANE", "MAGE_FIRE", "MAGE_FROST"},
    WARLOCK = {"WARLOCK_AFFLI", "WARLOCK_DEMO", "WARLOCK_DESTRO"},
    DRUID = {"DRUID_BALANCE", "DRUID_FERAL_DPS", "DRUID_FERAL_TANK", "DRUID_RESTO"},
}

NextInSlot.CLASS_TAB_SPECS = {
    WARRIOR = {"WARRIOR_ARMS", "WARRIOR_FURY", "WARRIOR_PROT"},
    PALADIN = {"PALADIN_HOLY", "PALADIN_PROT", "PALADIN_RET"},
    HUNTER = {"HUNTER_BM", "HUNTER_MM", "HUNTER_SURV"},
    ROGUE = {"ROGUE_ASSA", "ROGUE_COMBAT", "ROGUE_SUB"},
    PRIEST = {"PRIEST_DISC", "PRIEST_HOLY", "PRIEST_SHADOW"},
    SHAMAN = {"SHAMAN_ELE", "SHAMAN_ENH", "SHAMAN_RESTO"},
    MAGE = {"MAGE_ARCANE", "MAGE_FIRE", "MAGE_FROST"},
    WARLOCK = {"WARLOCK_AFFLI", "WARLOCK_DEMO", "WARLOCK_DESTRO"},
    DRUID = {"DRUID_BALANCE", "DRUID_FERAL_DPS", "DRUID_RESTO"},
}

function NextInSlot:GetPlayerClassToken()
    local _, classToken = UnitClass("player")
    return classToken or "WARRIOR"
end

function NextInSlot:GetClassSpecs(classToken)
    return self.CLASS_SPECS[classToken or self:GetPlayerClassToken()] or self.CLASS_SPECS.WARRIOR
end

function NextInSlot:GetSpecInfo(specKey)
    return self.SPECS[specKey]
end

function NextInSlot:GetSpecName(specKey)
    local info = self.SPECS[specKey]
    if not info then return tostring(specKey or "") end
    return self:Trans(info.label)
end

function NextInSlot:GetSpecWeights(specKey)
    local info = self.SPECS[specKey]
    if not info then return {} end
    local db = self:EnsureDB()
    local custom = db.customWeights and db.customWeights[specKey]
    if type(custom) ~= "table" then return info.weights end
    local merged = {}
    for k, v in pairs(info.weights) do
        merged[k] = v
    end

    for k, v in pairs(custom) do
        if type(v) == "number" then merged[k] = v end
    end

    return merged
end

function NextInSlot:SetSpecStatWeight(specKey, statKey, value)
    if not specKey or not statKey or type(value) ~= "number" then return end
    local db = self:EnsureDB()
    if type(db.customWeights[specKey]) ~= "table" then db.customWeights[specKey] = {} end
    db.customWeights[specKey][statKey] = value
    if self.InvalidateScoreCache then self:InvalidateScoreCache() end
    self:NotifyChange("weights", specKey)
end

function NextInSlot:ResetSpecWeights(specKey)
    local db = self:EnsureDB()
    if specKey then
        db.customWeights[specKey] = nil
    else
        db.customWeights = {}
    end

    if self.InvalidateScoreCache then self:InvalidateScoreCache() end
    self:NotifyChange("weights", specKey)
end

local function SumClusterPoints(nodes, xs)
    table.sort(xs)
    local clusters, last = {}, nil
    for _, x in ipairs(xs) do
        if last == nil or (x - last) > 1000 then
            table.insert(clusters, {x, x})
        else
            clusters[#clusters][2] = x
        end

        last = x
    end

    local points = {}
    for i = 1, #clusters do
        points[i] = 0
    end

    local total = 0
    for _, n in ipairs(nodes) do
        if n[2] > 0 then
            for ci, c in ipairs(clusters) do
                if n[1] >= c[1] and n[1] <= c[2] then
                    points[ci] = points[ci] + n[2]
                    total = total + n[2]
                    break
                end
            end
        end
    end

    return total > 0 and points or nil
end

local function DetectTraitPointsForConfig(configId)
    if not configId or not C_Traits then return nil end
    local okCfg, cfg = pcall(C_Traits.GetConfigInfo, configId)
    if not okCfg or type(cfg) ~= "table" or type(cfg.treeIDs) ~= "table" or not cfg.treeIDs[1] then return nil end
    local treeId = cfg.treeIDs[1]

    if C_Traits.GetGroupDisplayInfoByTreeID and C_Traits.GetGroupCurrencyInfo then
        local okDisp, displays = pcall(C_Traits.GetGroupDisplayInfoByTreeID, treeId)
        if okDisp and type(displays) == "table" and #displays > 0 then
            local sorted = {}
            for _, d in ipairs(displays) do
                table.insert(sorted, d)
            end

            table.sort(sorted, function(a, b) return (a.orderIndex or 0) < (b.orderIndex or 0) end)
            local groupIds = {}
            for _, d in ipairs(sorted) do
                table.insert(groupIds, d.groupID)
            end

            local okCur, curInfos = pcall(C_Traits.GetGroupCurrencyInfo, configId, groupIds)
            if okCur and type(curInfos) == "table" then
                local spentByGroup = {}
                for _, gi in ipairs(curInfos) do
                    local ci = gi.currencyInfos and gi.currencyInfos[1]
                    if ci and ci.spent then spentByGroup[gi.traitNodeGroupID] = ci.spent end
                end

                local points = {}
                local total = 0
                for idx, d in ipairs(sorted) do
                    local p = spentByGroup[d.groupID] or 0
                    points[idx] = p
                    total = total + p
                end

                if total > 0 then return points end
            end
        end
    end

    if C_Traits.GetTreeNodes and C_Traits.GetNodeInfo then
        local okNodes, nodeIds = pcall(C_Traits.GetTreeNodes, treeId)
        if okNodes and type(nodeIds) == "table" and #nodeIds > 0 then
            local nodes, xs = {}, {}
            for _, nodeId in ipairs(nodeIds) do
                local okNode, info = pcall(C_Traits.GetNodeInfo, configId, nodeId)
                if okNode and type(info) == "table" and info.posX then
                    table.insert(nodes, {info.posX, info.activeRank or info.ranksPurchased or 0})
                    table.insert(xs, info.posX)
                end
            end

            if #xs > 0 then return SumClusterPoints(nodes, xs) end
        end
    end

    return nil
end

local function TabIndexToSpecKey(classToken, tabIndex)
    local map = NextInSlot.CLASS_TAB_SPECS[classToken]
    if not map then return nil end
    local specKey = map[tabIndex] or map[1]
    if classToken == "DRUID" and tabIndex == 2 then
        local _, pc = NextInSlot:EnsureDB()
        if pc.druidFeralRole == "TANK" then return "DRUID_FERAL_TANK" end
        if GetTalentGroupRole and GetActiveTalentGroup then
            local ok, role = pcall(GetTalentGroupRole, GetActiveTalentGroup())
            if ok and role == "TANK" then return "DRUID_FERAL_TANK" end
        end

        return "DRUID_FERAL_DPS"
    end

    return specKey
end

local function BestTabFromPoints(points)
    if type(points) ~= "table" then return nil end
    local bestTab, bestPts = nil, 0
    for idx, pts in ipairs(points) do
        if pts > bestPts then
            bestPts = pts
            bestTab = idx
        end
    end

    return bestTab, bestPts
end

local function GetTalentGroupCount()
    if C_SpecializationInfo and type(C_SpecializationInfo.GetNumSpecGroups) == "function" then
        local ok, count = pcall(C_SpecializationInfo.GetNumSpecGroups)
        if ok and type(count) == "number" and count >= 1 then return count end
    end

    if type(GetNumTalentGroups) == "function" then
        local ok, count = pcall(GetNumTalentGroups)
        if ok and type(count) == "number" and count >= 1 then return count end
    end

    return 1
end

local function GetActiveGroupIndex()
    if C_SpecializationInfo and type(C_SpecializationInfo.GetActiveSpecGroup) == "function" then
        local ok, grp = pcall(C_SpecializationInfo.GetActiveSpecGroup)
        if ok and type(grp) == "number" and grp >= 1 then return grp end
    end

    if type(GetActiveTalentGroup) == "function" then
        local ok, grp = pcall(GetActiveTalentGroup)
        if ok and type(grp) == "number" and grp >= 1 then return grp end
    end

    return 1
end

local function DetectSpecForGroup(classToken, groupIndex, isActive)
    if not isActive and type(GetTalentTabInfo) == "function" then
        local bestTab, bestPts = nil, 0
        for tab = 1, 3 do
            local ok, _, _, _, _, pts = pcall(GetTalentTabInfo, tab, false, false, groupIndex)
            if ok and type(pts) == "number" and pts > bestPts then
                bestPts = pts
                bestTab = tab
            end
        end

        if bestTab then return TabIndexToSpecKey(classToken, bestTab) end
    end

    if isActive then
        if C_ClassTalents and type(C_ClassTalents.GetActiveConfigID) == "function" then
            local ok, configId = pcall(C_ClassTalents.GetActiveConfigID)
            if ok and configId then
                local pts = DetectTraitPointsForConfig(configId)
                local bestTab = BestTabFromPoints(pts)
                if bestTab then return TabIndexToSpecKey(classToken, bestTab) end
            end
        end

        if type(GetTalentTabInfo) == "function" then
            local bestTab, bestPts = nil, 0
            for tab = 1, 3 do
                local ok, _, _, _, _, pts = pcall(GetTalentTabInfo, tab, false, false, groupIndex)
                if ok and type(pts) == "number" and pts > bestPts then
                    bestPts = pts
                    bestTab = tab
                end
            end

            if bestTab then return TabIndexToSpecKey(classToken, bestTab) end
        end

        if NextInSlot.GetTalentInfo then
            local ok, tabId = pcall(NextInSlot.GetTalentInfo, NextInSlot)
            if ok and type(tabId) == "number" and tabId >= 1 then
                return TabIndexToSpecKey(classToken, tabId)
            end
        end
    end

    return nil
end

function NextInSlot:DetectPlayerSpecs()
    local _, pc = self:EnsureDB()
    local classToken = self:GetPlayerClassToken()
    local numGroups = GetTalentGroupCount()
    local activeGroup = GetActiveGroupIndex()

    local activeSpec = DetectSpecForGroup(classToken, activeGroup, true)
    if not activeSpec then
        activeSpec = pc.specGroups[activeGroup] or self:GetClassSpecs(classToken)[1]
    end

    pc.specGroups[activeGroup] = activeSpec
    self.ActiveGroup = activeGroup
    self.NumGroups = numGroups
    self.ActiveSpecKey = activeSpec

    local dualSpec = nil
    if numGroups >= 2 then
        local otherGroup = activeGroup == 1 and 2 or 1
        local detectedOther = DetectSpecForGroup(classToken, otherGroup, false)
        if detectedOther then
            pc.specGroups[otherGroup] = detectedOther
        end

        dualSpec = pc.specGroups[otherGroup] or pc.manualDualSpec
    elseif pc.manualDualSpec and self.SPECS[pc.manualDualSpec] and self.SPECS[pc.manualDualSpec].class == classToken then
        dualSpec = pc.manualDualSpec
    end

    if dualSpec == activeSpec then dualSpec = nil end
    self.DualSpecKey = dualSpec

    if not self.SelectedSpecKey or not self.SPECS[self.SelectedSpecKey] or self.SPECS[self.SelectedSpecKey].class ~= classToken then
        self.SelectedSpecKey = activeSpec
    elseif self.LastDetectedActiveSpec and self.LastDetectedActiveSpec ~= activeSpec and self.SelectedSpecKey == self.LastDetectedActiveSpec then
        self.SelectedSpecKey = activeSpec
    end

    self.LastDetectedActiveSpec = activeSpec
    return activeSpec, dualSpec
end

function NextInSlot:GetActiveSpecKey()
    if not self.ActiveSpecKey then self:DetectPlayerSpecs() end
    return self.ActiveSpecKey
end

function NextInSlot:GetDualSpecKey()
    if not self.ActiveSpecKey then self:DetectPlayerSpecs() end
    return self.DualSpecKey
end

function NextInSlot:HasDualSpec()
    return self:GetDualSpecKey() ~= nil
end

function NextInSlot:SetManualDualSpec(specKey)
    local _, pc = self:EnsureDB()
    if specKey == "" or specKey == nil then
        pc.manualDualSpec = nil
    elseif self.SPECS[specKey] and self.SPECS[specKey].class == self:GetPlayerClassToken() then
        pc.manualDualSpec = specKey
        if (self.NumGroups or 1) >= 2 then
            local otherGroup = (self.ActiveGroup or 1) == 1 and 2 or 1
            pc.specGroups[otherGroup] = specKey
        end
    end

    self:DetectPlayerSpecs()
    self:NotifyChange("spec", "dual")
end

function NextInSlot:GetSelectedSpecKey()
    if not self.SelectedSpecKey then self:DetectPlayerSpecs() end
    return self.SelectedSpecKey
end

function NextInSlot:SetSelectedSpecKey(specKey)
    if not specKey or not self.SPECS[specKey] then return end
    self.SelectedSpecKey = specKey
    if (specKey == "DRUID_FERAL_TANK" or specKey == "DRUID_FERAL_DPS") and (self.ActiveSpecKey == "DRUID_FERAL_TANK" or self.ActiveSpecKey == "DRUID_FERAL_DPS") then
        local _, pc = self:EnsureDB()
        pc.druidFeralRole = specKey == "DRUID_FERAL_TANK" and "TANK" or "DPS"
        self.ActiveSpecKey = specKey
        pc.specGroups[self.ActiveGroup or 1] = specKey
    end

    self:NotifyChange("selectedSpec", specKey)
end
