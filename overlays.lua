local _, NextInSlot = ...

local Theme = NextInSlot.Theme

local OVERLAY_KEY = "nisItemOverlay"
local SKIN_KEY = "nisGroupLootSkin"
local VOTE_KEY = "nisGroupLootVotes"
local MAX_GROUP_LOOT = 4

local activeRolls = {}
local recentVotesByItem = {}
local chatPatterns = nil
local previewFrame = nil
local hookedFrames = {}

local function IsSecret(val)
    return issecretvalue and issecretvalue(val) or false
end

local function ExtractItemId(linkOrId)
    if IsSecret(linkOrId) then return nil end
    if type(linkOrId) == "number" then return linkOrId end
    if type(linkOrId) == "string" then
        local id = tonumber(linkOrId:match("item:(%d+)"))
        if id then return id end
        return tonumber(linkOrId)
    end

    return nil
end

local function StripLootHistoryPrefix(str)
    if type(str) ~= "string" then return str end
    return str:gsub("^|HlootHistory:.-|h.-|h:?%s*", "")
end

local function EscapeLuaPattern(str)
    if type(str) ~= "string" or str == "" then return nil end
    local clean = StripLootHistoryPrefix(str)
    local parts = {}
    local pos = 1
    local len = #clean
    while pos <= len do
        local s = clean:find("%", pos, true)
        if not s then
            local lit = clean:sub(pos):gsub("([%(%)%.%%%+%-%*%?%[%]%^%$])", "%%%1")
            table.insert(parts, lit)
            break
        end

        if s > pos then
            local lit = clean:sub(pos, s - 1):gsub("([%(%)%.%%%+%-%*%?%[%]%^%$])", "%%%1")
            table.insert(parts, lit)
        end

        local tail = clean:sub(s)
        local spec, nextIdx = tail:match("^%%%d+%$([sd])()")
        if not spec then
            spec, nextIdx = tail:match("^%%([sd])()")
        end

        if spec == "s" then
            table.insert(parts, "(.+)")
            pos = s + nextIdx - 1
        elseif spec == "d" then
            table.insert(parts, "%d+")
            pos = s + nextIdx - 1
        else
            table.insert(parts, "%%")
            pos = s + 1
        end
    end

    return "^" .. table.concat(parts) .. "$"
end

local function BuildChatPatterns()
    if chatPatterns then return chatPatterns end
    chatPatterns = {}
    local defs = {
        {global = "LOOT_ROLL_NEED_SELF", kind = "NEED", selfRoll = true},
        {global = "LOOT_ROLL_GREED_SELF", kind = "GREED", selfRoll = true},
        {global = "LOOT_ROLL_DISENCHANT_SELF", kind = "GREED", selfRoll = true},
        {global = "LOOT_ROLL_TRANSMOG_SELF", kind = "GREED", selfRoll = true},
        {global = "LOOT_ROLL_PASSED_SELF_AUTO", kind = "PASS", selfRoll = true},
        {global = "LOOT_ROLL_PASSED_SELF", kind = "PASS", selfRoll = true},
        {global = "LOOT_ROLL_NEED", kind = "NEED", selfRoll = false},
        {global = "LOOT_ROLL_GREED", kind = "GREED", selfRoll = false},
        {global = "LOOT_ROLL_DISENCHANT", kind = "GREED", selfRoll = false},
        {global = "LOOT_ROLL_TRANSMOG", kind = "GREED", selfRoll = false},
        {global = "LOOT_ROLL_PASSED_AUTO", kind = "PASS", selfRoll = false},
        {global = "LOOT_ROLL_PASSED_AUTO_FEMALE", kind = "PASS", selfRoll = false},
        {global = "LOOT_ROLL_PASSED", kind = "PASS", selfRoll = false},
    }
    for _, def in ipairs(defs) do
        local gs = _G[def.global]
        if type(gs) == "string" and gs ~= "" then
            local pat = EscapeLuaPattern(gs)
            if pat then
                table.insert(chatPatterns, {pat = pat, kind = def.kind, selfRoll = def.selfRoll})
            end
        end
    end

    return chatPatterns
end

local function MergeRecentVotes(rec)
    if not rec or not rec.itemId then return end
    local bucket = recentVotesByItem[rec.itemId]
    if not bucket or type(bucket.votes) ~= "table" then return end
    local now = GetTime and GetTime() or 0
    if now > 0 and bucket.updatedAt and (now - bucket.updatedAt) > 15 then
        recentVotesByItem[rec.itemId] = nil
        return
    end

    for playerName, kind in pairs(bucket.votes) do
        if not rec.votes[playerName] then
            rec.votes[playerName] = kind
        end
    end
end

local function EnsureActiveRoll(rollID, link)
    if not rollID then return nil end
    local rec = activeRolls[rollID]
    if not rec then
        rec = {votes = {}, startedAt = GetTime and GetTime() or 0}
        activeRolls[rollID] = rec
    end

    if not link and GetLootRollItemLink then
        local okL, fetched = pcall(GetLootRollItemLink, rollID)
        if okL and fetched and not IsSecret(fetched) then
            link = fetched
        end
    end

    if link and not IsSecret(link) then
        if not rec.link then rec.link = link end
        if not rec.itemId then
            rec.itemId = ExtractItemId(link)
            if rec.itemId then
                MergeRecentVotes(rec)
            end
        end
    end

    return rec
end

local function PruneFinishedRolls()
    local shown = {}
    for i = 1, MAX_GROUP_LOOT do
        local f = _G["GroupLootFrame" .. i]
        if f and f:IsShown() and f.rollID then
            shown[f.rollID] = true
        end
    end

    for rollID in pairs(activeRolls) do
        if not shown[rollID] then
            activeRolls[rollID] = nil
        end
    end
end

local function EnsureItemOverlay(hostFrame, anchorTarget)
    if not hostFrame then return nil end
    local ov = hostFrame[OVERLAY_KEY]
    if ov then return ov end
    local target = anchorTarget or hostFrame
    ov = CreateFrame("Frame", nil, hostFrame)
    ov:SetAllPoints(target)
    ov:SetFrameLevel((hostFrame:GetFrameLevel() or 1) + 6)

    local bisIcon = ov:CreateTexture(nil, "OVERLAY", nil, 7)
    bisIcon:SetSize(14, 14)
    bisIcon:SetPoint("TOPRIGHT", ov, "TOPRIGHT", 2, 2)
    bisIcon:SetTexture("Interface\\GroupFrame\\UI-Group-LeaderIcon")
    bisIcon:Hide()
    ov.bisIcon = bisIcon

    local favIcon = ov:CreateTexture(nil, "OVERLAY", nil, 7)
    favIcon:SetSize(13, 13)
    favIcon:SetPoint("TOPLEFT", ov, "TOPLEFT", -1, 1)
    favIcon:SetTexture("Interface\\COMMON\\ReputationStar")
    favIcon:SetTexCoord(0, 0.5, 0, 0.5)
    favIcon:SetVertexColor(1.0, 0.86, 0.25, 1)
    favIcon:Hide()
    ov.favIcon = favIcon

    hostFrame[OVERLAY_KEY] = ov
    return ov
end

local function UpdateButtonOverlay(hostFrame, anchorTarget, itemIdOrLink)
    if not hostFrame then return end
    local enabled = NextInSlot:GetSetting("ITEM_OVERLAYS", true) ~= false
    local itemId = enabled and ExtractItemId(itemIdOrLink) or nil
    if not itemId then
        local existing = hostFrame[OVERLAY_KEY]
        if existing then
            existing.bisIcon:Hide()
            existing.favIcon:Hide()
        end

        return
    end

    local isFav = NextInSlot:IsFavorite(itemId)
    local isBis, isMainBis = NextInSlot:IsBisItemAnySpec(itemId)
    if not isFav and not isBis then
        local existing = hostFrame[OVERLAY_KEY]
        if existing then
            existing.bisIcon:Hide()
            existing.favIcon:Hide()
        end

        return
    end

    local ov = EnsureItemOverlay(hostFrame, anchorTarget)
    if not ov then return end
    ov.favIcon:SetShown(isFav)
    if isBis then
        ov.bisIcon:SetDesaturated(not isMainBis)
        ov.bisIcon:SetAlpha(isMainBis and 1 or 0.78)
        ov.bisIcon:Show()
    else
        ov.bisIcon:Hide()
    end
end

local function RefreshMerchantOverlays()
    if not MerchantFrame or not MerchantFrame:IsShown() then return end
    local perPage = MERCHANT_ITEMS_PER_PAGE or 10
    local isBuyback = MerchantFrame.selectedTab == 2
    local page = MerchantFrame.page or 1
    for i = 1, perPage do
        local btn = _G["MerchantItem" .. i .. "ItemButton"]
        if btn then
            local link = nil
            if btn:IsShown() then
                if isBuyback then
                    link = GetBuybackItemLink and GetBuybackItemLink(i) or nil
                else
                    local idx = (page - 1) * perPage + i
                    link = btn.link or (GetMerchantItemLink and GetMerchantItemLink(idx)) or nil
                end
            end

            UpdateButtonOverlay(btn, btn, link)
        end
    end
end

local function GetQuestButtonItemLink(btn)
    if not btn or not btn:IsShown() then return nil end
    local qType = btn.type
    local idx = btn.GetID and btn:GetID() or nil
    if not qType or not idx then return nil end
    if QuestInfoFrame and QuestInfoFrame.questLog then
        return GetQuestLogItemLink and GetQuestLogItemLink(qType, idx) or nil
    end

    return GetQuestItemLink and GetQuestItemLink(qType, idx) or nil
end

local function RefreshQuestRewardButtons(buttons)
    if type(buttons) ~= "table" then return end
    for _, btn in ipairs(buttons) do
        if btn then
            local anchor = btn.Icon or (btn.GetName and btn:GetName() and _G[btn:GetName() .. "IconTexture"]) or btn
            UpdateButtonOverlay(btn, anchor, GetQuestButtonItemLink(btn))
        end
    end
end

local function RefreshQuestOverlays()
    if QuestInfoRewardsFrame and QuestInfoRewardsFrame.RewardButtons then
        RefreshQuestRewardButtons(QuestInfoRewardsFrame.RewardButtons)
    end

    if MapQuestInfoRewardsFrame and MapQuestInfoRewardsFrame.RewardButtons then
        RefreshQuestRewardButtons(MapQuestInfoRewardsFrame.RewardButtons)
    end

    local prefixes = {"QuestInfoItem", "QuestRewardItem", "QuestLogItem"}
    for _, prefix in ipairs(prefixes) do
        for i = 1, 10 do
            local btn = _G[prefix .. i]
            if btn then
                local anchor = btn.Icon or _G[prefix .. i .. "IconTexture"] or btn
                UpdateButtonOverlay(btn, anchor, GetQuestButtonItemLink(btn))
            end
        end
    end
end

local function GetBagItemIdSafe(bag, slot)
    if not bag or not slot then return nil end
    local fn = C_Container and C_Container.GetContainerItemID or GetContainerItemID
    if not fn then return nil end
    local ok, itemId = pcall(fn, bag, slot)
    return ok and itemId or nil
end

local function RefreshContainerFrameOverlays(frame)
    if not frame or not frame:IsShown() then return end
    if frame.EnumerateValidItems then
        for _, btn in frame:EnumerateValidItems() do
            local bag = btn.GetBagID and btn:GetBagID() or frame:GetID()
            local slot = btn.GetID and btn:GetID() or nil
            UpdateButtonOverlay(btn, btn, GetBagItemIdSafe(bag, slot))
        end

        return
    end

    local bag = frame.GetID and frame:GetID() or nil
    local fname = frame.GetName and frame:GetName() or nil
    local size = frame.size or 36
    if bag and fname then
        for j = 1, size do
            local btn = _G[fname .. "Item" .. j]
            if btn then
                local slot = btn.GetID and btn:GetID() or j
                UpdateButtonOverlay(btn, btn, btn:IsShown() and GetBagItemIdSafe(bag, slot) or nil)
            end
        end
    end
end

local function RefreshBagOverlays()
    if ContainerFrameCombinedBags and ContainerFrameCombinedBags:IsShown() then
        RefreshContainerFrameOverlays(ContainerFrameCombinedBags)
    end

    local maxFrames = NUM_CONTAINER_FRAMES or 13
    for i = 1, maxFrames do
        local f = _G["ContainerFrame" .. i]
        if f and f:IsShown() then
            RefreshContainerFrameOverlays(f)
        end
    end
end

local function RefreshBankOverlays()
    if BankFrame and BankFrame:IsShown() then
        local bankBag = BANK_CONTAINER or -1
        for i = 1, 28 do
            local btn = _G["BankFrameItem" .. i]
            if btn then
                UpdateButtonOverlay(btn, btn, btn:IsShown() and GetBagItemIdSafe(bankBag, i) or nil)
            end
        end
    end

    if BankPanel and BankPanel:IsShown() and BankPanel.EnumerateValidItems then
        for _, btn in BankPanel:EnumerateValidItems() do
            local bag = btn.GetBankTabID and btn:GetBankTabID() or nil
            local slot = btn.GetContainerSlotID and btn:GetContainerSlotID() or nil
            UpdateButtonOverlay(btn, btn, (bag and slot) and GetBagItemIdSafe(bag, slot) or nil)
        end
    end
end

local function GetRollButtons(frame)
    local holder = frame.LootButtonContainer or frame
    local needBtn = holder.NeedButton or frame.NeedButton or (frame.GetName and frame:GetName() and _G[frame:GetName() .. "NeedButton"])
    local greedBtn = holder.GreedButton or frame.GreedButton or (frame.GetName and frame:GetName() and _G[frame:GetName() .. "GreedButton"])
    local transmogBtn = holder.TransmogButton or frame.TransmogButton
    local passBtn = holder.PassButton or frame.PassButton or (frame.GetName and frame:GetName() and _G[frame:GetName() .. "PassButton"])
    return holder, needBtn, greedBtn, transmogBtn, passBtn
end

local function CreateVotePill(parent, anchorPoint, relPoint, offX, offY, minW)
    local pill = CreateFrame("Frame", nil, parent)
    pill:SetSize(minW or 18, 13)
    pill:SetPoint(anchorPoint, parent, relPoint, offX, offY)
    pill:SetFrameLevel((parent:GetFrameLevel() or 1) + 8)
    local bg = pill:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(pill)
    bg:SetTexture("Interface\\Buttons\\WHITE8X8")
    bg:SetVertexColor(0.05, 0.05, 0.08, 0.88)
    pill.bg = bg

    local txt = pill:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    txt:SetPoint("CENTER", pill, "CENTER", 0, 0)
    if txt.SetFont then
        local fPath, _, fFlags = txt:GetFont()
        if fPath then pcall(txt.SetFont, txt, fPath, 9, fFlags or "OUTLINE") end
    end

    pill.text = txt
    pill:Hide()
    return pill
end

local function CountClassicLootHistoryItem(itemIdx, numPlayers)
    local need, greed, pass, waiting = 0, 0, 0, 0
    local waitingNames = {}
    for p = 1, numPlayers do
        local okP, name, _, rollType = pcall(C_LootHistory.GetPlayerInfo, itemIdx, p)
        if okP then
            if rollType == 1 then
                need = need + 1
            elseif rollType == 2 or rollType == 3 then
                greed = greed + 1
            elseif rollType == 0 then
                pass = pass + 1
            else
                waiting = waiting + 1
                if name and not IsSecret(name) then table.insert(waitingNames, name) end
            end
        end
    end

    return {need = need, greed = greed, pass = pass, waiting = waiting, waitingNames = waitingNames}
end

local function GetClassicLootHistoryCounts(rollID, itemLink, targetId)
    if not C_LootHistory.GetNumItems or not C_LootHistory.GetItem or not C_LootHistory.GetPlayerInfo then
        return nil
    end

    local okN, numItems = pcall(C_LootHistory.GetNumItems)
    if not okN or type(numItems) ~= "number" or numItems <= 0 then return nil end
    for i = numItems, 1, -1 do
        local okI, rID, link, numPlayers, isDone = pcall(C_LootHistory.GetItem, i)
        if okI and (numPlayers or 0) > 0 then
            local matchRoll = rollID and rID == rollID
            local matchItem = not isDone and link and not IsSecret(link) and (link == itemLink or (targetId and ExtractItemId(link) == targetId))
            if matchRoll or matchItem then
                return CountClassicLootHistoryItem(i, numPlayers)
            end
        end
    end

    return nil
end

local function CountRetailLootHistoryDrop(encId, drop)
    local rollInfos = drop.rollInfos
    if (not rollInfos or #rollInfos == 0) and drop.lootListID and C_LootHistory.GetSortedInfoForDrop then
        local okInfo, dropInfo = pcall(C_LootHistory.GetSortedInfoForDrop, encId, drop.lootListID)
        if okInfo and type(dropInfo) == "table" and type(dropInfo.rollInfos) == "table" then
            rollInfos = dropInfo.rollInfos
        end
    end

    if type(rollInfos) ~= "table" or #rollInfos == 0 then return nil end
    local need, greed, pass, waiting = 0, 0, 0, 0
    local waitingNames = {}
    for _, ri in ipairs(rollInfos) do
        if ri.state == 0 or ri.state == 1 then
            need = need + 1
        elseif ri.state == 2 or ri.state == 3 then
            greed = greed + 1
        elseif ri.state == 5 then
            pass = pass + 1
        elseif ri.state == 4 then
            waiting = waiting + 1
            if ri.playerName and not IsSecret(ri.playerName) then table.insert(waitingNames, ri.playerName) end
        end
    end

    return {need = need, greed = greed, pass = pass, waiting = waiting, waitingNames = waitingNames}
end

local function FindRetailDropCounts(encId, itemLink, targetId)
    local okD, drops = pcall(C_LootHistory.GetSortedDropsForEncounter, encId)
    if not okD or type(drops) ~= "table" then return nil end
    for _, drop in ipairs(drops) do
        if drop and not drop.winner and drop.itemHyperlink and not IsSecret(drop.itemHyperlink) and (drop.itemHyperlink == itemLink or (targetId and ExtractItemId(drop.itemHyperlink) == targetId)) then
            local res = CountRetailLootHistoryDrop(encId, drop)
            if res then return res end
        end
    end

    return nil
end

local function GetRetailLootHistoryCounts(itemLink, targetId)
    if not itemLink or not C_LootHistory.GetAllEncounterInfos or not C_LootHistory.GetSortedDropsForEncounter then
        return nil
    end

    local okE, encs = pcall(C_LootHistory.GetAllEncounterInfos)
    if not okE or type(encs) ~= "table" then return nil end
    for i = #encs, 1, -1 do
        local enc = encs[i]
        local encId = enc and (enc.encounterID or enc.lootListID) or nil
        if encId then
            local res = FindRetailDropCounts(encId, itemLink, targetId)
            if res then return res end
        end
    end

    return nil
end

local function GetLootHistoryCounts(rollID, itemLink)
    if not C_LootHistory then return nil end
    local targetId = ExtractItemId(itemLink)
    local classicRes = GetClassicLootHistoryCounts(rollID, itemLink, targetId)
    if classicRes then return classicRes end
    return GetRetailLootHistoryCounts(itemLink, targetId)
end

local function GetRollVoteCounts(rollID, itemLink)
    local fromHist = GetLootHistoryCounts(rollID, itemLink)
    if fromHist then return fromHist end
    local rec = rollID and activeRolls[rollID] or nil
    local need, greed, pass = 0, 0, 0
    if rec and type(rec.votes) == "table" then
        for _, kind in pairs(rec.votes) do
            if kind == "NEED" then
                need = need + 1
            elseif kind == "GREED" then
                greed = greed + 1
            elseif kind == "PASS" then
                pass = pass + 1
            end
        end
    end

    local total = 1
    if GetNumGroupMembers then
        local n = GetNumGroupMembers()
        if type(n) == "number" and n > 0 then total = n end
    end

    local waiting = math.max(0, total - (need + greed + pass))
    return {need = need, greed = greed, pass = pass, waiting = waiting, waitingNames = {}}
end

local function EnsureGroupLootVoteWidgets(frame)
    local v = frame[VOTE_KEY]
    if v then return v end
    local holder, needBtn, greedBtn, transmogBtn, passBtn = GetRollButtons(frame)
    v = {}
    if needBtn then v.need = CreateVotePill(needBtn, "BOTTOMRIGHT", "BOTTOMRIGHT", 3, -3, 16) end
    if greedBtn then v.greed = CreateVotePill(greedBtn, "BOTTOMRIGHT", "BOTTOMRIGHT", 3, -3, 16) end
    if transmogBtn then v.transmog = CreateVotePill(transmogBtn, "BOTTOMRIGHT", "BOTTOMRIGHT", 3, -3, 16) end
    if passBtn then v.pass = CreateVotePill(passBtn, "BOTTOMRIGHT", "BOTTOMRIGHT", 3, -3, 16) end

    local waitHost = CreateFrame("Frame", nil, holder or frame)
    waitHost:SetSize(28, 14)
    waitHost:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -6, 3)
    waitHost:SetFrameLevel((frame:GetFrameLevel() or 1) + 9)
    waitHost:EnableMouse(true)
    local bg = waitHost:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(waitHost)
    bg:SetTexture("Interface\\Buttons\\WHITE8X8")
    bg:SetVertexColor(0.05, 0.05, 0.08, 0.88)
    waitHost.bg = bg
    local txt = waitHost:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    txt:SetPoint("CENTER", waitHost, "CENTER", 0, 0)
    if txt.SetFont then
        local fPath, _, fFlags = txt:GetFont()
        if fPath then pcall(txt.SetFont, txt, fPath, 9, fFlags or "OUTLINE") end
    end

    waitHost.text = txt
    waitHost:SetScript("OnEnter", function(sel)
        local c = sel.counts
        if not c then return end
        GameTooltip:SetOwner(sel, "ANCHOR_RIGHT")
        GameTooltip:SetText(NextInSlot:Trans("LID_GROUPLOOT_VOTES_TITLE"), 1, 0.82, 0)
        GameTooltip:AddDoubleLine(NextInSlot:Trans("LID_VOTE_NEED"), tostring(c.need), 0.18, 0.85, 0.75, 1, 1, 1)
        GameTooltip:AddDoubleLine(NextInSlot:Trans("LID_VOTE_GREED"), tostring(c.greed), 0.98, 0.82, 0.25, 1, 1, 1)
        GameTooltip:AddDoubleLine(NextInSlot:Trans("LID_VOTE_PASS"), tostring(c.pass), 0.85, 0.55, 0.55, 1, 1, 1)
        GameTooltip:AddDoubleLine(NextInSlot:Trans("LID_VOTE_WAITING"), tostring(c.waiting), 0.95, 0.72, 0.30, 1, 1, 1)
        if c.waitingNames and #c.waitingNames > 0 then
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine(table.concat(c.waitingNames, ", "), 0.8, 0.8, 0.8, true)
        end

        GameTooltip:Show()
    end)
    waitHost:SetScript("OnLeave", function() GameTooltip:Hide() end)
    waitHost:Hide()
    v.waiting = waitHost
    frame[VOTE_KEY] = v
    return v
end

local function ApplyVoteCountsToWidgets(frame, counts)
    local showVotes = NextInSlot:GetSetting("GROUPLOOT_VOTES", true) ~= false
    local v = frame[VOTE_KEY]
    if not showVotes then
        if v then
            if v.need then v.need:Hide() end
            if v.greed then v.greed:Hide() end
            if v.transmog then v.transmog:Hide() end
            if v.pass then v.pass:Hide() end
            if v.waiting then v.waiting:Hide() end
        end

        return
    end

    v = EnsureGroupLootVoteWidgets(frame)
    local function SetPill(pill, count, r, g, b)
        if not pill then return end
        pill.text:SetText(tostring(count or 0))
        if (count or 0) > 0 then
            pill.text:SetTextColor(r, g, b, 1)
        else
            pill.text:SetTextColor(0.58, 0.60, 0.64, 0.9)
        end

        pill:Show()
    end

    SetPill(v.need, counts.need, 0.18, 0.88, 0.78)
    SetPill(v.greed, counts.greed, 0.98, 0.82, 0.25)
    SetPill(v.transmog, counts.greed, 0.82, 0.56, 0.98)
    SetPill(v.pass, counts.pass, 0.94, 0.52, 0.52)

    if v.waiting then
        v.waiting.counts = counts
        v.waiting.text:SetText("?" .. tostring(counts.waiting or 0))
        if (counts.waiting or 0) > 0 then
            v.waiting.text:SetTextColor(0.98, 0.76, 0.28, 1)
        else
            v.waiting.text:SetTextColor(0.18, 0.85, 0.75, 1)
        end

        v.waiting:Show()
    end
end

local function ApplyGroupLootSkin(frame, quality)
    if not frame then return end
    local design = NextInSlot:GetSetting("GROUPLOOT_DESIGN", "default")
    local skin = frame[SKIN_KEY]

    if design == "default" or not Theme then
        if skin then skin:Hide() end
        if frame.Background then frame.Background:Show() end
        if frame.Border then frame.Border:Show() end
        if frame.NineSlice then frame.NineSlice:Show() end
        if frame.IconFrame and frame.IconFrame.Border then frame.IconFrame.Border:Show() end
        if frame.Timer and frame.Timer.SetStatusBarTexture then
            pcall(frame.Timer.SetStatusBarTexture, frame.Timer, "Interface\\PaperDollInfoFrame\\UI-Character-Skills-Bar")
            if frame.Timer.SetStatusBarColor then pcall(frame.Timer.SetStatusBarColor, frame.Timer, 1, 1, 0, 1) end
        end

        return
    end

    if not skin then
        skin = CreateFrame("Frame", nil, frame, BackdropTemplateMixin and "BackdropTemplate" or nil)
        skin:SetAllPoints(frame)
        skin:SetFrameLevel(math.max(0, (frame:GetFrameLevel() or 1) - 1))
        local iconBorder = skin:CreateTexture(nil, "OVERLAY")
        iconBorder:SetTexture("Interface\\Buttons\\WHITE8X8")
        skin.iconBorder = iconBorder
        frame[SKIN_KEY] = skin
    end

    local p = Theme:GetPalette(design)
    Theme:ApplySurface(skin, "window", design, 6)
    skin:Show()

    if frame.Background then frame.Background:Hide() end
    if frame.Border then frame.Border:Hide() end
    if frame.NineSlice then frame.NineSlice:Hide() end
    if frame.IconFrame then
        if frame.IconFrame.Border then frame.IconFrame.Border:Hide() end
        local qc = NextInSlot.QUALITY_COLORS[quality or 2] or p.accent
        skin.iconBorder:ClearAllPoints()
        skin.iconBorder:SetPoint("TOPLEFT", frame.IconFrame, "TOPLEFT", -2, 2)
        skin.iconBorder:SetPoint("BOTTOMRIGHT", frame.IconFrame, "BOTTOMRIGHT", 2, -2)
        skin.iconBorder:SetVertexColor(qc[1], qc[2], qc[3], 1)
        skin.iconBorder:Show()
    end

    if frame.Timer then
        if frame.Timer.SetFrameLevel then
            pcall(frame.Timer.SetFrameLevel, frame.Timer, (frame:GetFrameLevel() or 1) + 1)
        end

        if frame.Timer.SetStatusBarTexture then
            pcall(frame.Timer.SetStatusBarTexture, frame.Timer, "Interface\\Buttons\\WHITE8X8")
        end

        if frame.Timer.SetStatusBarColor then
            pcall(frame.Timer.SetStatusBarColor, frame.Timer, p.accent[1], p.accent[2], p.accent[3], 0.95)
        end

        if frame.Timer.Background and frame.Timer.Background.SetColorTexture then
            pcall(frame.Timer.Background.SetColorTexture, frame.Timer.Background, p.inset[1], p.inset[2], p.inset[3], 0.9)
        end
    end

    if frame.Name and p.light then
        frame.Name:SetShadowColor(0, 0, 0, 0.9)
        frame.Name:SetShadowOffset(1, -1)
    end
end

local function RefreshGroupLootFrame(frame)
    if not frame or not frame:IsShown() then return end
    local rollID = frame.rollID
    local link = rollID and GetLootRollItemLink and GetLootRollItemLink(rollID) or nil
    local quality = 2
    if rollID and GetLootRollItemInfo then
        local ok, _, _, _, q = pcall(GetLootRollItemInfo, rollID)
        if ok and q then quality = q end
    end

    if rollID then
        EnsureActiveRoll(rollID, link)
    end

    ApplyGroupLootSkin(frame, quality)
    UpdateButtonOverlay(frame.IconFrame or frame, frame.IconFrame or frame, link)
    ApplyVoteCountsToWidgets(frame, GetRollVoteCounts(rollID, link))
end

local function RefreshPreviewFrame()
    if not previewFrame or not previewFrame:IsShown() then return end
    ApplyGroupLootSkin(previewFrame, 4)
    local showOv = NextInSlot:GetSetting("ITEM_OVERLAYS", true) ~= false
    local ov = EnsureItemOverlay(previewFrame.IconFrame, previewFrame.IconFrame)
    if ov then
        ov.bisIcon:SetShown(showOv)
        ov.bisIcon:SetDesaturated(false)
        ov.bisIcon:SetAlpha(1)
        ov.favIcon:SetShown(showOv)
    end

    ApplyVoteCountsToWidgets(previewFrame, {need = 2, greed = 1, pass = 1, waiting = 1, waitingNames = {"Player"}})
end

local function RefreshAllGroupLootFrames()
    for i = 1, MAX_GROUP_LOOT do
        local f = _G["GroupLootFrame" .. i]
        if f and f:IsShown() then
            RefreshGroupLootFrame(f)
        end
    end

    RefreshPreviewFrame()
end

function NextInSlot:ToggleGroupLootPreview()
    if previewFrame and previewFrame:IsShown() then
        previewFrame:Hide()
        return
    end

    if not previewFrame then
        local f = CreateFrame("Frame", "NextInSlotGroupLootPreview", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
        f:SetSize(277, 67)
        f:SetPoint("CENTER", UIParent, "CENTER", 0, 140)
        f:SetFrameStrata("DIALOG")
        f:SetMovable(true)
        f:EnableMouse(true)
        f:RegisterForDrag("LeftButton")
        f:SetScript("OnDragStart", f.StartMoving)
        f:SetScript("OnDragStop", f.StopMovingOrSizing)

        local bg = f:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints(f)
        bg:SetTexture("Interface\\LootFrame\\LootToast")
        bg:SetTexCoord(0.28222656, 0.55273438, 0.30859375, 0.57031250)
        f.Background = bg

        local border = f:CreateTexture(nil, "BORDER")
        border:SetSize(286, 76)
        border:SetPoint("CENTER")
        border:SetTexture("Interface\\LootFrame\\LootToast")
        border:SetTexCoord(0.00097656, 0.28027344, 0.43750000, 0.73437500)
        border:SetVertexColor(0.64, 0.21, 0.93, 1)
        f.Border = border

        local iconBtn = CreateFrame("Button", nil, f)
        iconBtn:SetSize(34, 34)
        iconBtn:SetPoint("TOPLEFT", f, "TOPLEFT", 10, -11)
        local iconTex = iconBtn:CreateTexture(nil, "ARTWORK")
        iconTex:SetAllPoints(iconBtn)
        iconTex:SetTexture(133160)
        iconBtn.Icon = iconTex
        local iconBorder = iconBtn:CreateTexture(nil, "OVERLAY")
        iconBorder:SetSize(42, 42)
        iconBorder:SetPoint("CENTER", 0, -2)
        if iconBorder.SetAtlas then pcall(iconBorder.SetAtlas, iconBorder, "loottoast-itemborder-purple") end
        iconBtn.Border = iconBorder
        f.IconFrame = iconBtn

        local nameTxt = f:CreateFontString(nil, "ARTWORK", "GameFontNormal")
        nameTxt:SetSize(118, 30)
        nameTxt:SetPoint("TOPLEFT", f, "TOPLEFT", 52, -13)
        nameTxt:SetJustifyH("LEFT")
        nameTxt:SetText(NextInSlot:Trans("LID_GROUPLOOT_PREVIEW_ITEM"))
        nameTxt:SetTextColor(0.64, 0.21, 0.93, 1)
        f.Name = nameTxt

        local timer = CreateFrame("StatusBar", nil, f)
        timer:SetSize(190, 8)
        timer:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 6, 4)
        timer:SetMinMaxValues(0, 60)
        timer:SetValue(42)
        local tBg = timer:CreateTexture(nil, "BACKGROUND")
        tBg:SetAllPoints(timer)
        tBg:SetColorTexture(0, 0, 0, 0.85)
        timer.Background = tBg
        timer:SetStatusBarTexture("Interface\\PaperDollInfoFrame\\UI-Character-Skills-Bar")
        timer:SetStatusBarColor(1, 1, 0, 1)
        f.Timer = timer

        local holder = CreateFrame("Frame", nil, f)
        holder:SetPoint("TOPRIGHT", f, "TOPRIGHT", -6, -6)
        holder:SetSize(102, 42)
        f.LootButtonContainer = holder

        local function MakeMockRollBtn(atlas, fallbackTex, offX)
            local b = CreateFrame("Button", nil, holder)
            b:SetSize(28, 28)
            b:SetPoint("TOPLEFT", holder, "TOPLEFT", offX, -4)
            local tex = b:CreateTexture(nil, "ARTWORK")
            tex:SetAllPoints(b)
            local okA = tex.SetAtlas and pcall(tex.SetAtlas, tex, atlas)
            if not okA then tex:SetTexture(fallbackTex) end
            b:SetScript("OnClick", function() f:Hide() end)
            return b
        end

        holder.NeedButton = MakeMockRollBtn("lootroll-toast-icon-need-up", "Interface\\Buttons\\UI-GroupLoot-Dice-Up", 2)
        holder.GreedButton = MakeMockRollBtn("lootroll-toast-icon-greed-up", "Interface\\Buttons\\UI-GroupLoot-Coin-Up", 34)
        holder.PassButton = MakeMockRollBtn("lootroll-toast-icon-pass-up", "Interface\\Buttons\\UI-GroupLoot-Pass-Up", 66)

        local closeBtn = CreateFrame("Button", nil, f, "UIPanelCloseButton")
        closeBtn:SetSize(18, 18)
        closeBtn:SetPoint("TOPRIGHT", f, "TOPRIGHT", 6, 6)
        closeBtn:SetScript("OnClick", function() f:Hide() end)

        previewFrame = f
    end

    previewFrame:Show()
    RefreshPreviewFrame()
end

local function RefreshGroupLootFramesForRoll(rollID)
    for i = 1, MAX_GROUP_LOOT do
        local f = _G["GroupLootFrame" .. i]
        if f and f:IsShown() and f.rollID == rollID then
            RefreshGroupLootFrame(f)
        end
    end
end

local function RecordLootVote(itemId, itemStr, playerName, kind)
    local now = GetTime and GetTime() or 0
    local bucket = recentVotesByItem[itemId]
    if not bucket or (now > 0 and bucket.updatedAt and (now - bucket.updatedAt) > 15) then
        bucket = {updatedAt = now, votes = {}}
        recentVotesByItem[itemId] = bucket
    else
        bucket.updatedAt = now
    end

    bucket.votes[playerName] = kind

    for i = 1, MAX_GROUP_LOOT do
        local f = _G["GroupLootFrame" .. i]
        if f and f:IsShown() and f.rollID then
            EnsureActiveRoll(f.rollID)
        end
    end

    for rollID, rec in pairs(activeRolls) do
        if not rec.itemId then
            EnsureActiveRoll(rollID, rec.link)
        end

        if rec.itemId == itemId or (itemStr and rec.link == itemStr) then
            rec.votes[playerName] = kind
            RefreshGroupLootFramesForRoll(rollID)
        end
    end
end

local function OnLootChatMessage(msg)
    if type(msg) ~= "string" or msg == "" or IsSecret(msg) then return end
    local cleanMsg = StripLootHistoryPrefix(msg)
    local pats = BuildChatPatterns()
    for _, def in ipairs(pats) do
        local c1, c2 = cleanMsg:match(def.pat)
        if c1 then
            local playerName, itemStr, itemId
            if def.selfRoll then
                playerName = UnitName and UnitName("player") or "You"
                itemStr = c1
                itemId = ExtractItemId(itemStr)
            else
                local id2 = ExtractItemId(c2)
                if id2 then
                    playerName = c1
                    itemStr = c2
                    itemId = id2
                else
                    local id1 = ExtractItemId(c1)
                    if id1 then
                        playerName = c2
                        itemStr = c1
                        itemId = id1
                    end
                end
            end

            if itemId and playerName and playerName ~= "" then
                RecordLootVote(itemId, itemStr, playerName, def.kind)
            end

            return
        end
    end
end

function NextInSlot:RefreshAllItemOverlays()
    RefreshMerchantOverlays()
    RefreshQuestOverlays()
    RefreshBagOverlays()
    RefreshBankOverlays()
    RefreshAllGroupLootFrames()
end

local function HookGroupLootFrames()
    for i = 1, MAX_GROUP_LOOT do
        local f = _G["GroupLootFrame" .. i]
        if f and not hookedFrames[f] then
            hookedFrames[f] = true
            f:HookScript("OnShow", function(sel) RefreshGroupLootFrame(sel) end)
        end
    end
end

function NextInSlot:InitItemOverlays()
    if self.overlaysInitialized then return end
    self.overlaysInitialized = true

    HookGroupLootFrames()

    if hooksecurefunc then
        if MerchantFrame_UpdateMerchantInfo then hooksecurefunc("MerchantFrame_UpdateMerchantInfo", RefreshMerchantOverlays) end
        if MerchantFrame_UpdateBuybackInfo then hooksecurefunc("MerchantFrame_UpdateBuybackInfo", RefreshMerchantOverlays) end
        if QuestInfo_ShowRewards then hooksecurefunc("QuestInfo_ShowRewards", RefreshQuestOverlays) end
        if QuestInfo_Display then hooksecurefunc("QuestInfo_Display", RefreshQuestOverlays) end
        if ContainerFrame_Update then hooksecurefunc("ContainerFrame_Update", RefreshContainerFrameOverlays) end
        if ContainerFrameMixin and ContainerFrameMixin.UpdateItems then
            hooksecurefunc(ContainerFrameMixin, "UpdateItems", RefreshContainerFrameOverlays)
        end

        if BankFrame_UpdateItems then hooksecurefunc("BankFrame_UpdateItems", RefreshBankOverlays) end
        if BankFrameItemButton_Update then hooksecurefunc("BankFrameItemButton_Update", RefreshBankOverlays) end
        if GroupLootFrame_OnShow then hooksecurefunc("GroupLootFrame_OnShow", RefreshGroupLootFrame) end
        if GroupLootFrame_OpenNewFrame then
            hooksecurefunc("GroupLootFrame_OpenNewFrame", function()
                HookGroupLootFrames()
                RefreshAllGroupLootFrames()
            end)
        end
    end

    local ovEvents = CreateFrame("Frame")
    local evList = {
        "START_LOOT_ROLL",
        "CANCEL_LOOT_ROLL",
        "LOOT_ROLLS_COMPLETE",
        "CHAT_MSG_LOOT",
        "LOOT_HISTORY_ROLL_CHANGED",
        "LOOT_HISTORY_FULL_UPDATE",
        "LOOT_HISTORY_ROLL_COMPLETE",
        "LOOT_HISTORY_AUTO_SHOW",
        "LOOT_HISTORY_UPDATE_DROP",
        "LOOT_HISTORY_UPDATE_ENCOUNTER",
        "GROUP_ROSTER_UPDATE",
        "BAG_UPDATE_DELAYED",
        "BANKFRAME_OPENED",
        "PLAYERBANKSLOTS_CHANGED",
        "MERCHANT_SHOW",
        "MERCHANT_UPDATE",
        "QUEST_DETAIL",
        "QUEST_COMPLETE",
        "QUEST_PROGRESS",
        "QUEST_LOG_UPDATE",
    }
    for _, ev in ipairs(evList) do
        pcall(ovEvents.RegisterEvent, ovEvents, ev)
    end

    ovEvents:SetScript("OnEvent", function(_, event, arg1)
        if event == "START_LOOT_ROLL" then
            if arg1 then
                local link = GetLootRollItemLink and GetLootRollItemLink(arg1) or nil
                EnsureActiveRoll(arg1, link)
            end

            HookGroupLootFrames()
            RefreshAllGroupLootFrames()
        elseif event == "CANCEL_LOOT_ROLL" then
            if arg1 then activeRolls[arg1] = nil end
        elseif event == "LOOT_ROLLS_COMPLETE" then
            PruneFinishedRolls()
        elseif event == "CHAT_MSG_LOOT" then
            OnLootChatMessage(arg1)
        elseif event == "LOOT_HISTORY_ROLL_CHANGED" or event == "LOOT_HISTORY_FULL_UPDATE" or event == "LOOT_HISTORY_ROLL_COMPLETE" or event == "LOOT_HISTORY_AUTO_SHOW" or event == "LOOT_HISTORY_UPDATE_DROP" or event == "LOOT_HISTORY_UPDATE_ENCOUNTER" or event == "GROUP_ROSTER_UPDATE" then
            RefreshAllGroupLootFrames()
        elseif event == "BAG_UPDATE_DELAYED" then
            RefreshBagOverlays()
            RefreshBankOverlays()
        elseif event == "BANKFRAME_OPENED" or event == "PLAYERBANKSLOTS_CHANGED" then
            RefreshBankOverlays()
        elseif event == "MERCHANT_SHOW" or event == "MERCHANT_UPDATE" then
            RefreshMerchantOverlays()
        elseif event == "QUEST_DETAIL" or event == "QUEST_COMPLETE" or event == "QUEST_PROGRESS" or event == "QUEST_LOG_UPDATE" then
            RefreshQuestOverlays()
        end
    end)

    self:AddChangeListener(function(reason)
        if reason == "favorites" or reason == "bis" or reason == "overlays" or reason == "spec" or reason == "grouploot" then
            self:RefreshAllItemOverlays()
        end
    end)
end
