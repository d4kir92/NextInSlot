local _, NextInSlot = ...

local hookInstalled = false

local function ExtractItemIdFromLink(link)
    if type(link) ~= "string" then return nil end
    return tonumber(link:match("item:(%d+)"))
end

local function IsEquippableItem(itemId, link)
    local data = NextInSlot:GetFlavorData()
    local rec = itemId and data.items[itemId] or nil
    if rec and rec.it and rec.it > 0 then return true, rec.it end
    local getItemInfo = C_Item and C_Item.GetItemInfo or GetItemInfo
    if getItemInfo then
        local _, _, _, _, _, _, _, _, equipLoc = getItemInfo(link or itemId)
        local invType = equipLoc and NextInSlot.INVTYPE_BY_EQUIPLOC[equipLoc] or 0
        if invType > 0 then return true, invType end
    end

    return false, 0
end

local function FormatTooltipLine(specKey, tag, cmp, showScore)
    local p = NextInSlot.Theme:GetPalette()
    local specName = NextInSlot:GetSpecName(specKey)
    local left = "  " .. specName .. (tag and (" (" .. tag .. ")") or "")
    local right, col
    if cmp.isEquipped then
        right = NextInSlot:Trans("LID_EQUIPPED")
        col = p.equipped
    elseif cmp.isUpgrade then
        right = string.format("+%.1f%%", cmp.pct)
        col = p.upgrade
    elseif cmp.isDowngrade then
        right = string.format("-%.1f%%", math.abs(cmp.pct))
        col = p.downgrade
    else
        right = "0.0%"
        col = p.muted
    end

    if showScore then
        right = right .. string.format(" (%.1f)", cmp.score)
    end

    return left, right, col
end

local function AppendNextInSlotLines(tooltip, itemId, link)
    if not tooltip or not NextInSlot:GetSetting("TOOLTIP_ENABLED", true) then return end
    if tooltip.IsForbidden and tooltip:IsForbidden() then return end
    if type(itemId) ~= "number" or itemId <= 0 then return end
    if issecretvalue and (issecretvalue(itemId) or (link and issecretvalue(link))) then return end

    local equippable = IsEquippableItem(itemId, link)
    if not equippable then return end

    local activeSpec = NextInSlot:GetActiveSpecKey()
    local dualSpec = NextInSlot:GetDualSpecKey()
    local showDual = NextInSlot:GetSetting("TOOLTIP_DUALSPEC", true)
    local showAll = NextInSlot:GetSetting("TOOLTIP_ALLSPECS", false)
    local showScore = NextInSlot:GetSetting("TOOLTIP_SCORE", true)
    local showSource = NextInSlot:GetSetting("TOOLTIP_SOURCE", true)
    local showTags = NextInSlot:GetSetting("TOOLTIP_TAGS", true)

    local target = link or itemId
    local specsToShow = {}
    local seen = {}
    if activeSpec then
        table.insert(specsToShow, {key = activeSpec, tag = NextInSlot:Trans("LID_SPEC_ACTIVE")})
        seen[activeSpec] = true
    end

    if showDual and dualSpec and not seen[dualSpec] then
        table.insert(specsToShow, {key = dualSpec, tag = NextInSlot:Trans("LID_SPEC_DUAL")})
        seen[dualSpec] = true
    end

    if showAll then
        for _, sk in ipairs(NextInSlot:GetClassSpecs()) do
            if not seen[sk] then
                table.insert(specsToShow, {key = sk, tag = nil})
                seen[sk] = true
            end
        end
    end

    if #specsToShow == 0 then return end

    local headerRight = ""
    if showTags then
        local tags = {}
        if NextInSlot:IsFavorite(itemId) then table.insert(tags, NextInSlot:Trans("LID_TAG_FAV")) end
        if activeSpec and NextInSlot:IsBisItem(itemId, activeSpec) then
            table.insert(tags, NextInSlot:Trans("LID_TAG_BIS"))
        elseif dualSpec and NextInSlot:IsBisItem(itemId, dualSpec) then
            table.insert(tags, NextInSlot:Trans("LID_TAG_BIS_DUAL"))
        end

        if #tags > 0 then headerRight = table.concat(tags, " ") end
    end

    tooltip:AddLine(" ")
    if headerRight ~= "" then
        tooltip:AddDoubleLine("NextInSlot", headerRight, 1, 0.82, 0, 0.98, 0.78, 0.18)
    else
        tooltip:AddLine("NextInSlot", 1, 0.82, 0)
    end

    for _, entry in ipairs(specsToShow) do
        local cmp = NextInSlot:CompareItemToEquipped(target, nil, entry.key)
        local left, right, col = FormatTooltipLine(entry.key, entry.tag, cmp, showScore)
        tooltip:AddDoubleLine(left, right, 0.9, 0.9, 0.9, col[1], col[2], col[3])
    end

    if showSource then
        local src = NextInSlot:GetPrimarySource(itemId)
        if src then
            local srcDef = NextInSlot.SOURCE_BY_KEY[src.t]
            local label = srcDef and NextInSlot:Trans(srcDef.label) or src.t
            local txt = NextInSlot:FormatSourceText(src)
            tooltip:AddDoubleLine("  " .. NextInSlot:Trans("LID_SOURCE") .. ":", label .. " - " .. txt, 0.7, 0.7, 0.7, 0.85, 0.85, 0.9)
        end
    end
end

function NextInSlot:InitTooltipHooks()
    if hookInstalled then return end
    hookInstalled = true

    if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType and Enum.TooltipDataType.Item then
        TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tooltip, data)
            if not data then return end
            local itemId = data.id
            local link = data.hyperlink
            if tooltip.GetItem then
                local ok, _, tipLink = pcall(tooltip.GetItem, tooltip)
                if ok and type(tipLink) == "string" then
                    link = link or tipLink
                    itemId = itemId or ExtractItemIdFromLink(tipLink)
                end
            end

            if not itemId and link then itemId = ExtractItemIdFromLink(link) end
            if not link and itemId then
                local getItemInfo = C_Item and C_Item.GetItemInfo or GetItemInfo
                if getItemInfo then
                    local _, resolvedLink = getItemInfo(itemId)
                    if type(resolvedLink) == "string" then link = resolvedLink end
                end
            end

            AppendNextInSlotLines(tooltip, itemId, link)
        end)
        return
    end

    for _, tip in ipairs({GameTooltip, ItemRefTooltip, ShoppingTooltip1, ShoppingTooltip2}) do
        if tip and tip.HookScript then
            tip:HookScript("OnTooltipSetItem", function(sel)
                if not sel.GetItem then return end
                local ok, _, link = pcall(sel.GetItem, sel)
                if ok and link then
                    AppendNextInSlotLines(sel, ExtractItemIdFromLink(link), link)
                end
            end)
        end
    end
end
