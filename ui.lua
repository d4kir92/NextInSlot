local _, NextInSlot = ...

local Theme = NextInSlot.Theme
local ROW_HEIGHT = 44
local MAX_POOLED_ROWS = 24
local SLOT_SIZE = 38
local SLOT_GAP = 6

local LEVEL_MODES = {"ALL", "CURRENT", "NEAR", "ENDGAME"}
local LEVEL_MODE_LABELS = {
    ALL = "LID_LVL_ALL",
    CURRENT = "LID_LVL_CURRENT",
    NEAR = "LID_LVL_NEAR",
    ENDGAME = "LID_LVL_ENDGAME",
}

local LOC_SORT_MODES = {"COUNT", "TOTAL_PCT", "BEST_PCT", "MARKS"}
local LOC_SORT_LABELS = {
    COUNT = "LID_LOC_SORT_COUNT",
    TOTAL_PCT = "LID_LOC_SORT_TOTAL",
    BEST_PCT = "LID_LOC_SORT_BEST",
    MARKS = "LID_LOC_SORT_MARKS",
}

local LOC_ROW_HEIGHT = 42
local MAX_LOC_ROWS = 22

local function CreateBackdropFrame(frameType, name, parent)
    local ok, f = pcall(CreateFrame, frameType, name, parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    if ok and f then return f end
    return CreateFrame(frameType, name, parent)
end

local function CreateStyledButton(parent, width, height, text)
    local btn = CreateBackdropFrame("Button", nil, parent)
    if width then btn:SetWidth(width) end
    if height then btn:SetHeight(height) end
    local label = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    label:SetPoint("LEFT", btn, "LEFT", 6, 0)
    label:SetPoint("RIGHT", btn, "RIGHT", -6, 0)
    label:SetJustifyH("CENTER")
    label:SetWordWrap(false)
    if text then label:SetText(text) end
    btn.label = label
    btn:SetScript("OnEnter", function(sel)
        sel.isHovered = true
        Theme:ApplyButton(sel, sel.isActive, sel.designOverride, true)
        if sel.tooltipText then
            GameTooltip:SetOwner(sel, "ANCHOR_TOP")
            GameTooltip:SetText(sel.tooltipText, 1, 1, 1, 1, true)
            GameTooltip:Show()
        end
    end)
    btn:SetScript("OnLeave", function(sel)
        sel.isHovered = false
        Theme:ApplyButton(sel, sel.isActive, sel.designOverride, false)
        if sel.tooltipText then GameTooltip:Hide() end
    end)
    return btn
end

local function FormatDeltaText(cmp, compact)
    if not cmp then return "", {0.6, 0.6, 0.6} end
    local p = Theme:GetPalette()
    if cmp.isEquipped then
        return compact and "=" or NextInSlot:Trans("LID_EQUIPPED_SHORT"), p.equipped
    end

    if cmp.isUpgrade then
        if compact then return string.format("+%.1f%%", cmp.pct), p.upgrade end
        local txt = string.format("|TInterface\\AddOns\\NextInSlot\\libs\\D4Lib\\media\\modern\\chevron:11:11:0:0:32:32:0:32:32:0:46:212:191|t +%.1f%%", cmp.pct)
        return txt, p.upgrade
    end

    if cmp.isDowngrade then
        if compact then return string.format("-%.1f%%", math.abs(cmp.pct)), p.downgrade end
        local txt = string.format("|TInterface\\AddOns\\NextInSlot\\libs\\D4Lib\\media\\modern\\chevron:11:11:0:0:32:32:0:32:0:32:247:112:112|t -%.1f%%", math.abs(cmp.pct))
        return txt, p.downgrade
    end

    return "0.0%", p.muted
end

local function ShowItemTooltip(owner, itemId, link, extraLines)
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    if link then
        GameTooltip:SetHyperlink(link)
    elseif itemId then
        GameTooltip:SetItemByID(itemId)
    end

    if type(extraLines) == "table" then
        for _, line in ipairs(extraLines) do
            GameTooltip:AddLine(line[1], line[2] or 1, line[3] or 1, line[4] or 1, true)
        end
    end

    GameTooltip:Show()
end

local function CreateCharacterModel(parent)
    local model = nil
    for _, kind in ipairs({"DressUpModel", "PlayerModel", "Model"}) do
        local ok, created = pcall(CreateFrame, kind, nil, parent)
        if ok and created then
            model = created
            break
        end
    end

    if not model then return nil end
    model.rotation = 0
    model:EnableMouse(true)
    model:EnableMouseWheel(true)
    model:SetScript("OnMouseDown", function(sel, button)
        if button ~= "LeftButton" then return end
        sel.dragging = true
        sel.cursorX = GetCursorPosition()
        sel:SetScript("OnUpdate", function(m)
            if not m.dragging then
                m:SetScript("OnUpdate", nil)
                return
            end

            local x = GetCursorPosition()
            local dx = (x - (m.cursorX or x)) / 45
            m.cursorX = x
            m.rotation = (m.rotation or 0) + dx
            if m.SetFacing then pcall(m.SetFacing, m, m.rotation) end
        end)
    end)
    local function StopDrag(sel)
        sel.dragging = false
        sel:SetScript("OnUpdate", nil)
    end

    model:SetScript("OnMouseUp", StopDrag)
    model:SetScript("OnHide", StopDrag)
    model:SetScript("OnShow", function(sel)
        if sel.SetUnit then pcall(sel.SetUnit, sel, "player") end
        if sel.SetFacing then pcall(sel.SetFacing, sel, sel.rotation or 0) end
    end)
    return model
end

local function CreateSpecMenuDropdown(view, parent)
    local btn = CreateStyledButton(parent, 188, 24, "")
    btn.label:SetJustifyH("LEFT")
    btn.label:ClearAllPoints()
    btn.label:SetPoint("LEFT", btn, "LEFT", 8, 0)
    btn.label:SetPoint("RIGHT", btn, "RIGHT", -20, 0)
    local arrow = btn:CreateTexture(nil, "OVERLAY")
    arrow:SetSize(13, 13)
    arrow:SetPoint("RIGHT", btn, "RIGHT", -5, 0)
    arrow:SetTexture("Interface\\AddOns\\NextInSlot\\libs\\D4Lib\\media\\modern\\chevron")
    btn.arrow = arrow

    local popup = CreateBackdropFrame("Frame", nil, UIParent)
    popup:SetFrameStrata("FULLSCREEN_DIALOG")
    popup:SetClampedToScreen(true)
    popup:Hide()
    popup.buttons = {}
    view.specPopup = popup

    local function ClosePopup()
        popup:Hide()
    end

    local function OpenPopup()
        if popup:IsShown() then
            ClosePopup()
            return
        end

        local specs = NextInSlot:GetClassSpecs()
        local activeSpec = NextInSlot:GetActiveSpecKey()
        local dualSpec = NextInSlot:GetDualSpecKey()
        local selectedSpec = view.selectedSpec or NextInSlot:GetSelectedSpecKey()
        local design = view:GetDesign()
        Theme:ApplySurface(popup, "window", design)

        local width = math.max(210, btn:GetWidth())
        local height = #specs * 26 + 8
        popup:SetSize(width, height)
        popup:ClearAllPoints()
        popup:SetPoint("TOPRIGHT", btn, "BOTTOMRIGHT", 0, -2)

        for i, specKey in ipairs(specs) do
            local item = popup.buttons[i]
            if not item then
                item = CreateStyledButton(popup, width - 8, 24, "")
                item.label:SetJustifyH("LEFT")
                popup.buttons[i] = item
            end

            item.designOverride = design
            item:SetWidth(width - 8)
            item:ClearAllPoints()
            item:SetPoint("TOPLEFT", popup, "TOPLEFT", 4, -4 - (i - 1) * 26)
            local info = NextInSlot:GetSpecInfo(specKey)
            local suffix = ""
            if specKey == activeSpec then
                suffix = " [" .. NextInSlot:Trans("LID_SPEC_ACTIVE") .. "]"
            elseif specKey == dualSpec then
                suffix = " [" .. NextInSlot:Trans("LID_SPEC_DUAL") .. "]"
            end

            local iconPrefix = info and info.icon and ("|T" .. info.icon .. ":14:14:0:0|t ") or ""
            item.label:SetText(iconPrefix .. NextInSlot:GetSpecName(specKey) .. suffix)
            item.isActive = specKey == selectedSpec
            Theme:ApplyButton(item, item.isActive, design)
            item:SetScript("OnClick", function()
                view.selectedSpec = specKey
                NextInSlot:SetSelectedSpecKey(specKey)
                ClosePopup()
                view:Refresh()
                view:ApplyModelPreview()
            end)
            item:Show()
        end

        for i = #specs + 1, #popup.buttons do
            popup.buttons[i]:Hide()
        end

        popup:Show()
    end

    btn:SetScript("OnClick", OpenPopup)
    view.root:HookScript("OnHide", ClosePopup)
    return btn
end

local function CreateVerticalScrollBar(parent, onChanged)
    local sb = CreateFrame("Slider", nil, parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    sb:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -3, -4)
    sb:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -3, 4)
    sb:SetWidth(12)
    sb:SetOrientation("VERTICAL")
    sb:SetMinMaxValues(0, 0)
    sb:SetValueStep(1)
    sb:SetObeyStepOnDrag(true)
    sb:SetValue(0)
    local thumb = sb:CreateTexture(nil, "ARTWORK")
    thumb:SetSize(8, 36)
    thumb:SetTexture("Interface\\Buttons\\WHITE8X8")
    sb:SetThumbTexture(thumb)
    sb.thumb = thumb
    sb:SetScript("OnValueChanged", function(_, val)
        local off = math.floor(val + 0.5)
        if onChanged then onChanged(off) end
    end)
    return sb
end

local function BuildLocationsPage(view, locPage)
    local ui = {
        groups = {},
        selectedKey = nil,
        locScroll = 0,
        itemScroll = 0,
        locRows = {},
        itemRows = {},
        sourceChips = {},
    }
    view.locUI = ui

    local filterPane = CreateBackdropFrame("Frame", nil, locPage)
    filterPane:SetPoint("TOPLEFT", locPage, "TOPLEFT", 8, -4)
    filterPane:SetPoint("TOPRIGHT", locPage, "TOPRIGHT", -8, -4)
    filterPane:SetHeight(64)
    ui.filterPane = filterPane

    local specBtn = CreateSpecMenuDropdown(view, filterPane)
    specBtn:SetWidth(156)
    specBtn:SetHeight(22)
    specBtn:SetPoint("TOPRIGHT", filterPane, "TOPRIGHT", -6, -6)
    ui.specBtn = specBtn

    local sortBtn = CreateStyledButton(filterPane, 126, 22, "")
    sortBtn:SetPoint("RIGHT", specBtn, "LEFT", -4, 0)
    sortBtn:SetScript("OnClick", function()
        local idx = 1
        for i, m in ipairs(LOC_SORT_MODES) do
            if m == view.locSortMode then
                idx = i
                break
            end
        end

        view.locSortMode = LOC_SORT_MODES[(idx % #LOC_SORT_MODES) + 1]
        ui.locScroll = 0
        view:Refresh()
    end)
    ui.sortBtn = sortBtn

    local levelBtn = CreateStyledButton(filterPane, 72, 22, "")
    levelBtn:SetPoint("RIGHT", sortBtn, "LEFT", -4, 0)
    levelBtn:SetScript("OnClick", function()
        local idx = 1
        for i, m in ipairs(LEVEL_MODES) do
            if m == view.levelMode then
                idx = i
                break
            end
        end

        view.levelMode = LEVEL_MODES[(idx % #LEVEL_MODES) + 1]
        NextInSlot:SetSetting("FILTER_LEVEL_MODE", view.levelMode)
        ui.locScroll = 0
        ui.itemScroll = 0
        view:Refresh()
    end)
    ui.levelBtn = levelBtn

    local usableBtn = CreateStyledButton(filterPane, 64, 22, NextInSlot:Trans("LID_FILTER_USABLE"))
    usableBtn:SetPoint("RIGHT", levelBtn, "LEFT", -4, 0)
    usableBtn:SetScript("OnClick", function()
        view.usableOnly = not view.usableOnly
        NextInSlot:SetSetting("FILTER_USABLE", view.usableOnly)
        ui.locScroll = 0
        ui.itemScroll = 0
        view:Refresh()
    end)
    ui.usableBtn = usableBtn

    local searchBox = CreateBackdropFrame("EditBox", nil, filterPane)
    searchBox:SetHeight(22)
    searchBox:SetPoint("TOPLEFT", filterPane, "TOPLEFT", 6, -6)
    searchBox:SetPoint("RIGHT", usableBtn, "LEFT", -6, 0)
    searchBox:SetAutoFocus(false)
    searchBox:SetFontObject(ChatFontNormal)
    searchBox:SetTextInsets(6, 6, 0, 0)
    local searchPh = searchBox:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    searchPh:SetPoint("LEFT", searchBox, "LEFT", 7, 0)
    searchPh:SetText(NextInSlot:Trans("LID_LOC_SEARCH_PLACEHOLDER"))
    searchBox.placeholder = searchPh
    searchBox:SetScript("OnTextChanged", function(sel)
        view.locSearch = sel:GetText() or ""
        searchPh:SetShown(view.locSearch == "")
        ui.locScroll = 0
        ui.itemScroll = 0
        if view.activeTab == "locations" then view:RefreshLocations() end
    end)
    searchBox:SetScript("OnEscapePressed", function(sel) sel:ClearFocus() end)
    searchBox:SetScript("OnEnterPressed", function(sel) sel:ClearFocus() end)
    ui.searchBox = searchBox

    local chipDefs = {
        {key = "all", label = "LID_SRC_ALL", w = 40},
        {key = "dungeon", label = "LID_SRC_DUNGEON", w = 64},
        {key = "raid", label = "LID_SRC_RAID", w = 44},
        {key = "quest", label = "LID_SRC_QUEST", w = 50},
        {key = "world", label = "LID_SRC_WORLD", w = 50},
        {key = "crafted", label = "LID_SRC_CRAFTED", w = 58},
        {key = "reputation", label = "LID_SRC_REP_SHORT", w = 58},
        {key = "pvp", label = "LID_SRC_PVP", w = 40},
    }
    local prevChip = nil
    for _, def in ipairs(chipDefs) do
        local chip = CreateStyledButton(filterPane, def.w, 22, NextInSlot:Trans(def.label))
        if prevChip then
            chip:SetPoint("LEFT", prevChip, "RIGHT", 4, 0)
        else
            chip:SetPoint("TOPLEFT", filterPane, "TOPLEFT", 6, -34)
        end

        chip.srcKey = def.key
        chip.labelKey = def.label
        chip:SetScript("OnClick", function()
            if def.key == "all" then
                wipe(view.sourceFilters)
            elseif def.key == "reputation" then
                local nv = not (view.sourceFilters.reputation or view.sourceFilters.vendor)
                view.sourceFilters.reputation = nv or nil
                view.sourceFilters.vendor = nv or nil
            else
                view.sourceFilters[def.key] = not view.sourceFilters[def.key] or nil
            end

            ui.locScroll = 0
            ui.itemScroll = 0
            view:Refresh()
        end)
        table.insert(ui.sourceChips, chip)
        prevChip = chip
    end

    local favOnlyBtn = CreateStyledButton(filterPane, 48, 22, NextInSlot:Trans("LID_LOC_FILTER_FAV"))
    favOnlyBtn:SetPoint("TOPRIGHT", filterPane, "TOPRIGHT", -6, -34)
    favOnlyBtn.tooltipText = NextInSlot:Trans("LID_LOC_FILTER_FAV_TT")
    favOnlyBtn:SetScript("OnClick", function()
        view.locOnlyFav = not view.locOnlyFav
        ui.locScroll = 0
        ui.itemScroll = 0
        view:Refresh()
    end)
    ui.favOnlyBtn = favOnlyBtn

    local bisOnlyBtn = CreateStyledButton(filterPane, 46, 22, NextInSlot:Trans("LID_LOC_FILTER_BIS"))
    bisOnlyBtn:SetPoint("RIGHT", favOnlyBtn, "LEFT", -4, 0)
    bisOnlyBtn.tooltipText = NextInSlot:Trans("LID_LOC_FILTER_BIS_TT")
    bisOnlyBtn:SetScript("OnClick", function()
        view.locOnlyBis = not view.locOnlyBis
        ui.locScroll = 0
        ui.itemScroll = 0
        view:Refresh()
    end)
    ui.bisOnlyBtn = bisOnlyBtn

    local targetOnlyBtn = CreateStyledButton(filterPane, 64, 22, NextInSlot:Trans("LID_LOC_FILTER_TARGET"))
    targetOnlyBtn:SetPoint("RIGHT", bisOnlyBtn, "LEFT", -4, 0)
    targetOnlyBtn.tooltipText = NextInSlot:Trans("LID_LOC_FILTER_TARGET_TT")
    targetOnlyBtn:SetScript("OnClick", function()
        view.locOnlyTarget = not view.locOnlyTarget
        ui.locScroll = 0
        ui.itemScroll = 0
        view:Refresh()
    end)
    ui.targetOnlyBtn = targetOnlyBtn

    local locListPane = CreateBackdropFrame("Frame", nil, locPage)
    locListPane:SetPoint("TOPLEFT", filterPane, "BOTTOMLEFT", 0, -6)
    locListPane:SetPoint("BOTTOMLEFT", locPage, "BOTTOMLEFT", 8, 8)
    locListPane:SetWidth(296)
    ui.locListPane = locListPane

    local locHeader = CreateBackdropFrame("Frame", nil, locListPane)
    locHeader:SetPoint("TOPLEFT", locListPane, "TOPLEFT", 6, -6)
    locHeader:SetPoint("TOPRIGHT", locListPane, "TOPRIGHT", -6, -6)
    locHeader:SetHeight(22)
    ui.locHeader = locHeader

    local locHeaderText = locHeader:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    locHeaderText:SetPoint("LEFT", locHeader, "LEFT", 8, 0)
    ui.locHeaderText = locHeaderText

    local locHeaderCount = locHeader:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    locHeaderCount:SetPoint("RIGHT", locHeader, "RIGHT", -8, 0)
    ui.locHeaderCount = locHeaderCount

    local locListArea = CreateBackdropFrame("Frame", nil, locListPane)
    locListArea:SetPoint("TOPLEFT", locHeader, "BOTTOMLEFT", 0, -4)
    locListArea:SetPoint("BOTTOMRIGHT", locListPane, "BOTTOMRIGHT", -6, 6)
    locListArea:EnableMouseWheel(true)
    ui.locListArea = locListArea

    local locScrollBar = CreateVerticalScrollBar(locListArea, function(off)
        if off ~= ui.locScroll then
            ui.locScroll = off
            view:RenderLocationGroups()
        end
    end)
    ui.locScrollBar = locScrollBar

    locListArea:SetScript("OnMouseWheel", function(_, delta)
        local vis = math.max(1, math.min(MAX_LOC_ROWS, math.floor(((locListArea:GetHeight() or 320) - 4) / LOC_ROW_HEIGHT)))
        local maxOff = math.max(0, #ui.groups - vis)
        local nextOff = math.max(0, math.min(maxOff, ui.locScroll - delta * 3))
        if nextOff ~= ui.locScroll then
            ui.locScroll = nextOff
            locScrollBar:SetValue(nextOff)
            view:RenderLocationGroups()
        end
    end)

    local locEmpty = locListArea:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    locEmpty:SetPoint("CENTER", locListArea, "CENTER", 0, 0)
    locEmpty:SetText(NextInSlot:Trans("LID_LOC_NO_LOCATIONS"))
    locEmpty:Hide()
    ui.locEmpty = locEmpty

    for i = 1, MAX_LOC_ROWS do
        local row = CreateBackdropFrame("Button", nil, locListArea)
        row:SetHeight(LOC_ROW_HEIGHT)
        row:SetPoint("TOPLEFT", locListArea, "TOPLEFT", 2, -2 - (i - 1) * LOC_ROW_HEIGHT)
        row:SetPoint("TOPRIGHT", locListArea, "TOPRIGHT", -18, -2 - (i - 1) * LOC_ROW_HEIGHT)
        row:Hide()

        local countText = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        countText:SetPoint("TOPRIGHT", row, "TOPRIGHT", -6, -5)
        countText:SetJustifyH("RIGHT")
        row.countText = countText

        local nameText = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        nameText:SetPoint("TOPLEFT", row, "TOPLEFT", 6, -5)
        nameText:SetPoint("RIGHT", countText, "LEFT", -6, 0)
        nameText:SetJustifyH("LEFT")
        nameText:SetWordWrap(false)
        row.nameText = nameText

        local markText = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        markText:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", -6, 5)
        markText:SetJustifyH("RIGHT")
        row.markText = markText

        local subText = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        subText:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 6, 5)
        subText:SetPoint("RIGHT", markText, "LEFT", -6, 0)
        subText:SetJustifyH("LEFT")
        subText:SetWordWrap(false)
        row.subText = subText

        row:SetScript("OnEnter", function(sel)
            local p = Theme:GetPalette(view:GetDesign())
            if sel.SetBackdropColor then sel:SetBackdropColor(p.rowHover[1], p.rowHover[2], p.rowHover[3], p.rowHover[4]) end
        end)
        row:SetScript("OnLeave", function(sel)
            view:StyleLocationGroupRow(sel, sel.rowIndex)
        end)
        row:SetScript("OnClick", function(sel)
            if not sel.group then return end
            ui.selectedKey = sel.group.key
            ui.itemScroll = 0
            view:RenderLocationGroups()
            view:RenderLocationItems()
        end)
        row.rowIndex = i
        table.insert(ui.locRows, row)
    end

    local itemsPane = CreateBackdropFrame("Frame", nil, locPage)
    itemsPane:SetPoint("TOPLEFT", locListPane, "TOPRIGHT", 8, 0)
    itemsPane:SetPoint("BOTTOMRIGHT", locPage, "BOTTOMRIGHT", -8, 8)
    ui.itemsPane = itemsPane

    local itemsHeader = CreateBackdropFrame("Frame", nil, itemsPane)
    itemsHeader:SetPoint("TOPLEFT", itemsPane, "TOPLEFT", 6, -6)
    itemsHeader:SetPoint("TOPRIGHT", itemsPane, "TOPRIGHT", -6, -6)
    itemsHeader:SetHeight(22)
    ui.itemsHeader = itemsHeader

    local itemsHeaderTitle = itemsHeader:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    itemsHeaderTitle:SetPoint("LEFT", itemsHeader, "LEFT", 8, 0)
    itemsHeaderTitle:SetJustifyH("LEFT")
    itemsHeaderTitle:SetWordWrap(false)
    ui.itemsHeaderTitle = itemsHeaderTitle

    local itemsHeaderHint = itemsHeader:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    itemsHeaderHint:SetPoint("RIGHT", itemsHeader, "RIGHT", -8, 0)
    itemsHeaderHint:SetJustifyH("RIGHT")
    ui.itemsHeaderHint = itemsHeaderHint

    local itemsArea = CreateBackdropFrame("Frame", nil, itemsPane)
    itemsArea:SetPoint("TOPLEFT", itemsHeader, "BOTTOMLEFT", 0, -4)
    itemsArea:SetPoint("BOTTOMRIGHT", itemsPane, "BOTTOMRIGHT", -6, 6)
    itemsArea:EnableMouseWheel(true)
    ui.itemsArea = itemsArea

    local itemScrollBar = CreateVerticalScrollBar(itemsArea, function(off)
        if off ~= ui.itemScroll then
            ui.itemScroll = off
            view:RenderLocationItems()
        end
    end)
    ui.itemScrollBar = itemScrollBar

    itemsArea:SetScript("OnMouseWheel", function(_, delta)
        local grp = view:GetSelectedLocationGroup()
        local total = grp and #grp.items or 0
        local vis = math.max(1, math.min(MAX_POOLED_ROWS, math.floor(((itemsArea:GetHeight() or 320) - 4) / ROW_HEIGHT)))
        local maxOff = math.max(0, total - vis)
        local nextOff = math.max(0, math.min(maxOff, ui.itemScroll - delta * 3))
        if nextOff ~= ui.itemScroll then
            ui.itemScroll = nextOff
            itemScrollBar:SetValue(nextOff)
            view:RenderLocationItems()
        end
    end)

    local itemsEmpty = itemsArea:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    itemsEmpty:SetPoint("CENTER", itemsArea, "CENTER", 0, 0)
    itemsEmpty:SetText(NextInSlot:Trans("LID_NO_ITEMS"))
    itemsEmpty:Hide()
    ui.itemsEmpty = itemsEmpty

    for i = 1, MAX_POOLED_ROWS do
        local row = CreateBackdropFrame("Button", nil, itemsArea)
        row:SetHeight(ROW_HEIGHT)
        row:SetPoint("TOPLEFT", itemsArea, "TOPLEFT", 2, -2 - (i - 1) * ROW_HEIGHT)
        row:SetPoint("TOPRIGHT", itemsArea, "TOPRIGHT", -18, -2 - (i - 1) * ROW_HEIGHT)
        row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        row:Hide()

        local bisBar = row:CreateTexture(nil, "ARTWORK")
        bisBar:SetWidth(3)
        bisBar:SetPoint("TOPLEFT", row, "TOPLEFT", 0, -2)
        bisBar:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 0, 2)
        bisBar:SetTexture("Interface\\Buttons\\WHITE8X8")
        bisBar:SetVertexColor(0.98, 0.78, 0.18, 1)
        bisBar:Hide()
        row.bisBar = bisBar

        local icon = row:CreateTexture(nil, "ARTWORK")
        icon:SetSize(34, 34)
        icon:SetPoint("LEFT", row, "LEFT", 6, 0)
        icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        row.icon = icon

        local iconBorder = row:CreateTexture(nil, "OVERLAY")
        iconBorder:SetPoint("TOPLEFT", icon, "TOPLEFT", -1, 1)
        iconBorder:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", 1, -1)
        iconBorder:SetTexture("Interface\\Buttons\\WHITE8X8")
        iconBorder:SetDrawLayer("BACKGROUND")
        row.iconBorder = iconBorder

        local bisBtn = CreateFrame("Button", nil, row)
        bisBtn:SetSize(22, 22)
        bisBtn:SetPoint("RIGHT", row, "RIGHT", -6, 0)
        local bisTex = bisBtn:CreateTexture(nil, "ARTWORK")
        bisTex:SetSize(16, 16)
        bisTex:SetPoint("CENTER")
        bisTex:SetTexture("Interface\\GroupFrame\\UI-Group-LeaderIcon")
        bisBtn.tex = bisTex
        bisBtn:SetScript("OnEnter", function(sel)
            GameTooltip:SetOwner(sel, "ANCHOR_TOP")
            GameTooltip:SetText(NextInSlot:Trans("LID_TOGGLE_BIS"), 1, 0.82, 0)
            GameTooltip:Show()
        end)
        bisBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
        bisBtn:SetScript("OnClick", function()
            if row.entry then
                NextInSlot:ToggleBisItem(row.entry.itemId, view:GetCurrentSpecKey(), row.entry.slotId)
            end
        end)
        row.bisBtn = bisBtn

        local favBtn = CreateFrame("Button", nil, row)
        favBtn:SetSize(22, 22)
        favBtn:SetPoint("RIGHT", bisBtn, "LEFT", -2, 0)
        local favTex = favBtn:CreateTexture(nil, "ARTWORK")
        favTex:SetSize(16, 16)
        favTex:SetPoint("CENTER")
        favTex:SetTexture("Interface\\COMMON\\ReputationStar")
        favTex:SetTexCoord(0, 0.5, 0, 0.5)
        favBtn.tex = favTex
        favBtn:SetScript("OnEnter", function(sel)
            GameTooltip:SetOwner(sel, "ANCHOR_TOP")
            GameTooltip:SetText(NextInSlot:Trans("LID_TOGGLE_FAV"), 1, 0.82, 0)
            GameTooltip:Show()
        end)
        favBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
        favBtn:SetScript("OnClick", function()
            if row.entry then NextInSlot:ToggleFavorite(row.entry.itemId) end
        end)
        row.favBtn = favBtn

        local primText = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        primText:SetPoint("RIGHT", favBtn, "LEFT", -8, 6)
        primText:SetWidth(86)
        primText:SetJustifyH("RIGHT")
        row.primText = primText

        local primSub = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        primSub:SetPoint("TOPRIGHT", primText, "BOTTOMRIGHT", 0, -2)
        primSub:SetWidth(86)
        primSub:SetJustifyH("RIGHT")
        row.primSub = primSub

        local nameText = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        nameText:SetPoint("TOPLEFT", icon, "TOPRIGHT", 8, -2)
        nameText:SetPoint("RIGHT", primText, "LEFT", -8, 0)
        nameText:SetJustifyH("LEFT")
        nameText:SetWordWrap(false)
        row.nameText = nameText

        local srcText = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        srcText:SetPoint("BOTTOMLEFT", icon, "BOTTOMRIGHT", 8, 2)
        srcText:SetPoint("RIGHT", primText, "LEFT", -8, 0)
        srcText:SetJustifyH("LEFT")
        srcText:SetWordWrap(false)
        row.srcText = srcText

        row:SetScript("OnEnter", function(sel)
            local p = Theme:GetPalette(view:GetDesign())
            if sel.SetBackdropColor then sel:SetBackdropColor(p.rowHover[1], p.rowHover[2], p.rowHover[3], p.rowHover[4]) end
            if sel.entry then ShowItemTooltip(sel, sel.entry.itemId, sel.entry.info.link) end
        end)
        row:SetScript("OnLeave", function(sel)
            view:StyleLocationItemRow(sel, sel.rowIndex)
            GameTooltip:Hide()
        end)
        row:SetScript("OnClick", function(sel, button)
            if not sel.entry then return end
            local link = sel.entry.info.link
            if button == "RightButton" then
                view.selectedSlot = sel.entry.slotId
                view.scrollOffset = 0
                view:SetActiveTab("gear")
                return
            end

            if IsShiftKeyDown and IsShiftKeyDown() and link and ChatEdit_InsertLink then
                ChatEdit_InsertLink(link)
            else
                local curPlanned = NextInSlot:GetPlannedSlot(view:GetCurrentSpecKey(), sel.entry.slotId)
                if curPlanned == sel.entry.itemId then
                    view:SetPlannedSlot(sel.entry.slotId, nil)
                else
                    view:SetPlannedSlot(sel.entry.slotId, sel.entry.itemId)
                end
            end
        end)
        row.rowIndex = i
        table.insert(ui.itemRows, row)
    end

    function view:GetSelectedLocationGroup()
        if not ui.groups or #ui.groups == 0 then return nil end
        if ui.selectedKey then
            for _, g in ipairs(ui.groups) do
                if g.key == ui.selectedKey then return g end
            end
        end

        ui.selectedKey = ui.groups[1].key
        return ui.groups[1]
    end

    function view:StyleLocationGroupRow(row, idx)
        local p = Theme:GetPalette(self:GetDesign())
        local selected = row.group and row.group.key == ui.selectedKey
        local c = selected and p.rowHover or ((idx % 2 == 1) and p.rowA or p.rowB)
        if Theme:EnsureBackdrop(row) then
            row:SetBackdrop(Theme.BACKDROP_FLAT)
            row:SetBackdropColor(c[1], c[2], c[3], c[4])
            if selected then
                row:SetBackdropBorderColor(p.accent[1], p.accent[2], p.accent[3], 0.95)
            else
                row:SetBackdropBorderColor(0, 0, 0, 0)
            end
        end
    end

    function view:StyleLocationItemRow(row, idx)
        local p = Theme:GetPalette(self:GetDesign())
        local isPlanned = row.entry and NextInSlot:GetPlannedSlot(self:GetCurrentSpecKey(), row.entry.slotId) == row.entry.itemId
        local c = isPlanned and p.rowHover or ((idx % 2 == 1) and p.rowA or p.rowB)
        if Theme:EnsureBackdrop(row) then
            row:SetBackdrop(Theme.BACKDROP_FLAT)
            row:SetBackdropColor(c[1], c[2], c[3], c[4])
            if isPlanned then
                row:SetBackdropBorderColor(p.accent[1], p.accent[2], p.accent[3], 0.85)
            else
                row:SetBackdropBorderColor(0, 0, 0, 0)
            end
        end
    end

    function view:ApplyLocationsTheme(design, p)
        Theme:ApplySurface(filterPane, "panel", design)
        Theme:ApplySurface(locListPane, "panel", design)
        Theme:ApplySurface(itemsPane, "panel", design)
        Theme:ApplySurface(locHeader, "control", design, 5)
        Theme:ApplySurface(itemsHeader, "control", design, 5)
        Theme:ApplySurface(locListArea, "inset", design)
        Theme:ApplySurface(itemsArea, "inset", design)
        Theme:ApplySurface(searchBox, "control", design, 5)
        searchBox:SetTextColor(p.text[1], p.text[2], p.text[3], 1)

        for _, sb in ipairs({locScrollBar, itemScrollBar}) do
            if Theme:EnsureBackdrop(sb) then
                sb:SetBackdrop(Theme.BACKDROP_FLAT)
                sb:SetBackdropColor(p.panel[1], p.panel[2], p.panel[3], 0.8)
                sb:SetBackdropBorderColor(p.border[1], p.border[2], p.border[3], 0.6)
            end

            sb.thumb:SetVertexColor(p.thumb[1], p.thumb[2], p.thumb[3], 0.9)
        end

        specBtn.designOverride = design
        Theme:ApplyButton(specBtn, false, design)
        if specBtn.arrow and specBtn.arrow.SetVertexColor then
            specBtn.arrow:SetVertexColor(p.muted[1], p.muted[2], p.muted[3], 1)
        end

        sortBtn.designOverride = design
        Theme:ApplyButton(sortBtn, false, design)
        targetOnlyBtn.designOverride = design
        targetOnlyBtn.isActive = self.locOnlyTarget
        Theme:ApplyButton(targetOnlyBtn, self.locOnlyTarget, design)
        bisOnlyBtn.designOverride = design
        bisOnlyBtn.isActive = self.locOnlyBis
        Theme:ApplyButton(bisOnlyBtn, self.locOnlyBis, design)
        favOnlyBtn.designOverride = design
        favOnlyBtn.isActive = self.locOnlyFav
        Theme:ApplyButton(favOnlyBtn, self.locOnlyFav, design)
        usableBtn.designOverride = design
        usableBtn.isActive = self.usableOnly
        Theme:ApplyButton(usableBtn, self.usableOnly, design)
        levelBtn.designOverride = design
        levelBtn.isActive = self.levelMode ~= "ALL"
        Theme:ApplyButton(levelBtn, self.levelMode ~= "ALL", design)

        local anySrc = false
        for _, v in pairs(self.sourceFilters) do
            if v then
                anySrc = true
                break
            end
        end

        for _, chip in ipairs(ui.sourceChips) do
            chip.designOverride = design
            local active = false
            if chip.srcKey == "all" then
                active = not anySrc
            elseif chip.srcKey == "reputation" then
                active = self.sourceFilters.reputation == true or self.sourceFilters.vendor == true
            else
                active = self.sourceFilters[chip.srcKey] == true
            end

            chip.isActive = active
            Theme:ApplyButton(chip, active, design)
        end
    end

    function view:RefreshLocationsLabels()
        searchPh:SetText(NextInSlot:Trans("LID_LOC_SEARCH_PLACEHOLDER"))
        targetOnlyBtn.label:SetText(NextInSlot:Trans("LID_LOC_FILTER_TARGET"))
        targetOnlyBtn.tooltipText = NextInSlot:Trans("LID_LOC_FILTER_TARGET_TT")
        bisOnlyBtn.label:SetText(NextInSlot:Trans("LID_LOC_FILTER_BIS"))
        bisOnlyBtn.tooltipText = NextInSlot:Trans("LID_LOC_FILTER_BIS_TT")
        favOnlyBtn.label:SetText(NextInSlot:Trans("LID_LOC_FILTER_FAV"))
        favOnlyBtn.tooltipText = NextInSlot:Trans("LID_LOC_FILTER_FAV_TT")
        usableBtn.label:SetText(NextInSlot:Trans("LID_FILTER_USABLE"))
        levelBtn.label:SetText(NextInSlot:Trans(LEVEL_MODE_LABELS[self.levelMode] or "LID_LVL_ALL"))
        sortBtn.label:SetText(NextInSlot:Trans(LOC_SORT_LABELS[self.locSortMode] or "LID_LOC_SORT_COUNT"))
        locHeaderText:SetText(NextInSlot:Trans("LID_TAB_LOCATIONS"))
        itemsHeaderHint:SetText(NextInSlot:Trans("LID_LOC_ITEM_HINT"))
        locEmpty:SetText(NextInSlot:Trans("LID_LOC_NO_LOCATIONS"))
        itemsEmpty:SetText(NextInSlot:Trans("LID_NO_ITEMS"))
        for _, chip in ipairs(ui.sourceChips) do
            chip.label:SetText(NextInSlot:Trans(chip.labelKey))
        end
    end

    function view:RenderLocationGroups()
        local vis = math.max(1, math.min(MAX_LOC_ROWS, math.floor(((locListArea:GetHeight() or 320) - 4) / LOC_ROW_HEIGHT)))
        local maxOff = math.max(0, #ui.groups - vis)
        if ui.locScroll > maxOff then ui.locScroll = maxOff end
        locScrollBar:SetMinMaxValues(0, maxOff)
        locScrollBar:SetValue(ui.locScroll)
        locScrollBar:SetShown(maxOff > 0)
        locEmpty:SetShown(#ui.groups == 0)

        local p = Theme:GetPalette(self:GetDesign())
        for i = 1, MAX_LOC_ROWS do
            local row = ui.locRows[i]
            local g = i <= vis and ui.groups[ui.locScroll + i] or nil
            if g then
                row.group = g
                self:StyleLocationGroupRow(row, i)
                local srcDef = NextInSlot.SOURCE_BY_KEY[g.srcType]
                local prefix = ""
                if srcDef then
                    local sc = srcDef.color
                    prefix = string.format("|cff%02x%02x%02x[%s]|r ", sc[1] * 255, sc[2] * 255, sc[3] * 255, srcDef.tag)
                end

                row.nameText:SetText(prefix .. g.name)
                row.nameText:SetTextColor(p.text[1], p.text[2], p.text[3], 1)
                row.countText:SetText(string.format("%d %s", g.count, NextInSlot:Trans(g.count == 1 and "LID_LOC_ITEM_ONE" or "LID_LOC_ITEMS_MANY")))
                row.countText:SetTextColor(p.upgrade[1], p.upgrade[2], p.upgrade[3], 1)
                row.subText:SetText(string.format("%s +%.1f%%  |  %s +%.1f%%", NextInSlot:Trans("LID_LOC_BEST_SHORT"), math.max(0, g.bestPct), NextInSlot:Trans("LID_LOC_TOTAL_SHORT"), math.max(0, g.totalPct)))
                if g.markedCount > 0 then
                    row.markText:SetText(string.format("%d %s", g.markedCount, NextInSlot:Trans("LID_LOC_MARKS_SHORT")))
                    row.markText:SetTextColor(0.98, 0.78, 0.18, 1)
                else
                    row.markText:SetText("")
                end

                row:Show()
            else
                row.group = nil
                row:Hide()
            end
        end
    end

    function view:RenderLocationItems()
        local grp = self:GetSelectedLocationGroup()
        local list = grp and grp.items or {}
        if grp then
            itemsHeaderTitle:SetText(string.format("%s (%d %s)", grp.name, grp.count, NextInSlot:Trans(grp.count == 1 and "LID_LOC_ITEM_ONE" or "LID_LOC_ITEMS_MANY")))
        else
            itemsHeaderTitle:SetText(NextInSlot:Trans("LID_TAB_LOCATIONS"))
        end

        local vis = math.max(1, math.min(MAX_POOLED_ROWS, math.floor(((itemsArea:GetHeight() or 320) - 4) / ROW_HEIGHT)))
        local maxOff = math.max(0, #list - vis)
        if ui.itemScroll > maxOff then ui.itemScroll = maxOff end
        itemScrollBar:SetMinMaxValues(0, maxOff)
        itemScrollBar:SetValue(ui.itemScroll)
        itemScrollBar:SetShown(maxOff > 0)
        itemsEmpty:SetShown(#list == 0)

        local p = Theme:GetPalette(self:GetDesign())
        for i = 1, MAX_POOLED_ROWS do
            local row = ui.itemRows[i]
            local entry = i <= vis and list[ui.itemScroll + i] or nil
            if entry then
                row.entry = entry
                self:StyleLocationItemRow(row, i)
                row.bisBar:SetShown(entry.isBis)
                row.icon:SetTexture(entry.info.icon or 134400)
                local qc = NextInSlot.QUALITY_COLORS[entry.info.quality] or {1, 1, 1}
                row.iconBorder:SetVertexColor(qc[1], qc[2], qc[3], 1)

                local slotTag = string.format(" |cff9ca3af[%s]|r", NextInSlot:Trans(entry.slotLabel))
                local lvlInfo = entry.info.ilvl > 0 and string.format(" |cff9ca3af(i%d)|r", entry.info.ilvl) or ""
                row.nameText:SetText(entry.info.name .. lvlInfo .. slotTag)
                row.nameText:SetTextColor(qc[1], qc[2], qc[3], 1)

                local tags = {}
                local own = NextInSlot:GetItemOwnershipLocation(entry.itemId)
                if own == "BAGS" then
                    table.insert(tags, "|cff2dd4bf[BAGS]|r")
                elseif own == "BANK" then
                    table.insert(tags, "|cff73bdff[BANK]|r")
                end

                if NextInSlot:GetPlannedSlot(self:GetCurrentSpecKey(), entry.slotId) == entry.itemId then
                    table.insert(tags, "|cffbb86fc[" .. NextInSlot:Trans("LID_LOC_TARGET_TAG") .. "]|r")
                end

                local detail = entry.source and entry.source.d or ""
                if entry.source and entry.source.t == "quest" then
                    detail = "[QST] " .. (entry.source.n or "")
                elseif detail == "" then
                    detail = entry.sourceText or ""
                elseif entry.source and entry.source.ch and entry.source.ch > 0 then
                    detail = string.format("%s (%.1f%%)", detail, entry.source.ch)
                end

                local tagPrefix = #tags > 0 and (table.concat(tags, " ") .. " ") or ""
                row.srcText:SetText(tagPrefix .. detail)
                row.srcText:SetTextColor(p.muted[1], p.muted[2], p.muted[3], 1)

                local pTxt, pCol = FormatDeltaText(entry.cmp, false)
                row.primText:SetText(pTxt)
                row.primText:SetTextColor(pCol[1], pCol[2], pCol[3], 1)
                row.primSub:SetText(string.format("%.1f", entry.cmp.score))

                row.favBtn.tex:SetDesaturated(not entry.isFav)
                row.favBtn.tex:SetAlpha(entry.isFav and 1 or 0.32)
                row.bisBtn.tex:SetDesaturated(not entry.isBis)
                row.bisBtn.tex:SetAlpha(entry.isBis and 1 or 0.32)
                row:Show()
            else
                row.entry = nil
                row:Hide()
            end
        end
    end

    function view:RefreshLocations()
        local specKey = self:GetCurrentSpecKey()
        local specInfo = NextInSlot:GetSpecInfo(specKey)
        local iconPrefix = specInfo and specInfo.icon and ("|T" .. specInfo.icon .. ":14:14:0:0|t ") or ""
        specBtn.label:SetText(iconPrefix .. NextInSlot:GetSpecName(specKey))

        ui.groups = NextInSlot:GetLocationSummary(specKey, {
            search = self.locSearch,
            sources = self.sourceFilters,
            usableOnly = self.usableOnly,
            onlyTarget = self.locOnlyTarget,
            onlyBis = self.locOnlyBis,
            onlyFav = self.locOnlyFav,
            levelMode = self.levelMode,
            sortMode = self.locSortMode,
        })
        locHeaderCount:SetText(tostring(#ui.groups))
        self:RenderLocationGroups()
        self:RenderLocationItems()
    end

    locListArea:SetScript("OnSizeChanged", function()
        if locPage:IsShown() then view:RenderLocationGroups() end
    end)
    itemsArea:SetScript("OnSizeChanged", function()
        if locPage:IsShown() then view:RenderLocationItems() end
    end)
end

function NextInSlot:CreateBrowserView(parent, opts)
    opts = opts or {}
    local view = {
        embedded = opts.embedded == true,
        getDesign = opts.getDesign,
        activeTab = "gear",
        selectedSlot = 1,
        selectedSpec = nil,
        search = "",
        locSearch = "",
        locOnlyTarget = false,
        locOnlyBis = false,
        locOnlyFav = false,
        locSortMode = "COUNT",
        sourceFilters = {},
        usableOnly = NextInSlot:GetSetting("FILTER_USABLE", true) ~= false,
        upgradesOnly = NextInSlot:GetSetting("FILTER_UPGRADES_ONLY", false) == true,
        favBisOnly = false,
        levelMode = NextInSlot:GetSetting("FILTER_LEVEL_MODE", "ALL"),
        candidates = {},
        scrollOffset = 0,
        slotButtons = {},
        sourceChips = {},
        rows = {},
    }

    function view:GetCurrentSpecKey()
        return self.selectedSpec or NextInSlot:GetSelectedSpecKey()
    end

    function view:GetPlannedItem(slotId)
        return NextInSlot:GetPlannedSlot(self:GetCurrentSpecKey(), slotId)
    end

    function view:HasPlannedSlots()
        return NextInSlot:HasPlannedSlots(self:GetCurrentSpecKey())
    end

    function view:UpdateResetButtons()
        local hasPlanned = self:HasPlannedSlots()
        local rotated = self.model and math.abs(self.model.rotation or 0) > 0.05
        if self.resetModelBtn then
            self.resetModelBtn:SetShown(hasPlanned or rotated)
        end

        if self.resetSlotBtn then
            self.resetSlotBtn:SetShown(self:GetPlannedItem(self.selectedSlot) ~= nil)
        end
    end

    function view:ApplyModelPreview()
        local m = self.model
        if not m then return end
        if m.SetUnit then pcall(m.SetUnit, m, "player") end
        if m.Dress then pcall(m.Dress, m) end
        if m.SetFacing then pcall(m.SetFacing, m, m.rotation or 0) end
        if m.TryOn then
            local specKey = self:GetCurrentSpecKey()
            for _, slot in ipairs(NextInSlot.SLOTS) do
                local pid = NextInSlot:GetPlannedSlot(specKey, slot.id)
                if pid then
                    local info = NextInSlot:GetItemDisplayInfo(pid)
                    pcall(m.TryOn, m, info and info.link or ("item:" .. pid))
                end
            end
        end
    end

    function view:SetPlannedSlot(slotId, itemId)
        if not slotId then return end
        local specKey = self:GetCurrentSpecKey()
        local eq = NextInSlot:GetEquippedSlotItem(slotId)
        if not itemId or (eq and eq.itemId == itemId) then
            NextInSlot:SetPlannedSlot(specKey, slotId, nil)
        else
            NextInSlot:SetPlannedSlot(specKey, slotId, itemId)
        end
    end

    function view:ResetAllPlannedSlots()
        if self.model then self.model.rotation = 0 end
        NextInSlot:ClearPlannedSlots(self:GetCurrentSpecKey())
    end

    function view:GetDesign()
        if type(self.getDesign) == "function" then return self.getDesign() end
        return Theme:GetDesignKey()
    end

    local root = CreateFrame("Frame", nil, parent)
    root:SetAllPoints(parent)
    view.root = root

    local tabBar = CreateFrame("Frame", nil, root)
    tabBar:SetPoint("TOPLEFT", root, "TOPLEFT", 8, -4)
    tabBar:SetPoint("TOPRIGHT", root, "TOPRIGHT", -8, -4)
    tabBar:SetHeight(24)
    view.tabBar = tabBar

    local gearTabBtn = CreateStyledButton(tabBar, 134, 22, "|T132630:14:14:0:0|t " .. NextInSlot:Trans("LID_TAB_GEAR"))
    gearTabBtn:SetPoint("LEFT", tabBar, "LEFT", 0, 0)
    view.gearTabBtn = gearTabBtn

    local locTabBtn = CreateStyledButton(tabBar, 158, 22, "|T134269:14:14:0:0|t " .. NextInSlot:Trans("LID_TAB_LOCATIONS"))
    locTabBtn:SetPoint("LEFT", gearTabBtn, "RIGHT", 6, 0)
    view.locTabBtn = locTabBtn

    local gearPage = CreateFrame("Frame", nil, root)
    gearPage:SetPoint("TOPLEFT", root, "TOPLEFT", 0, -28)
    gearPage:SetPoint("BOTTOMRIGHT", root, "BOTTOMRIGHT", 0, 0)
    view.gearPage = gearPage

    local locPage = CreateFrame("Frame", nil, root)
    locPage:SetPoint("TOPLEFT", root, "TOPLEFT", 0, -28)
    locPage:SetPoint("BOTTOMRIGHT", root, "BOTTOMRIGHT", 0, 0)
    locPage:Hide()
    view.locPage = locPage

    function view:SetActiveTab(tabKey)
        self.activeTab = tabKey == "locations" and "locations" or "gear"
        gearPage:SetShown(self.activeTab == "gear")
        locPage:SetShown(self.activeTab == "locations")
        self:Refresh()
        if self.activeTab == "gear" then self:ApplyModelPreview() end
    end

    gearTabBtn:SetScript("OnClick", function() view:SetActiveTab("gear") end)
    locTabBtn:SetScript("OnClick", function() view:SetActiveTab("locations") end)

    local leftPane = CreateBackdropFrame("Frame", nil, gearPage)
    leftPane:SetPoint("TOPLEFT", gearPage, "TOPLEFT", 8, -4)
    leftPane:SetPoint("BOTTOMLEFT", gearPage, "BOTTOMLEFT", 8, 8)
    leftPane:SetWidth(282)
    view.leftPane = leftPane

    local charName = leftPane:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    charName:SetPoint("TOPLEFT", leftPane, "TOPLEFT", 10, -10)
    charName:SetPoint("TOPRIGHT", leftPane, "TOPRIGHT", -10, -10)
    charName:SetJustifyH("CENTER")
    view.charName = charName

    local charSub = leftPane:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    charSub:SetPoint("TOPLEFT", charName, "BOTTOMLEFT", 0, -2)
    charSub:SetPoint("TOPRIGHT", charName, "BOTTOMRIGHT", 0, -2)
    charSub:SetJustifyH("CENTER")
    view.charSub = charSub

    local modelHolder = CreateBackdropFrame("Frame", nil, leftPane)
    modelHolder:SetPoint("TOPLEFT", leftPane, "TOPLEFT", 52, -46)
    modelHolder:SetPoint("BOTTOMRIGHT", leftPane, "BOTTOMRIGHT", -52, 62)
    view.modelHolder = modelHolder

    local model = CreateCharacterModel(modelHolder)
    if model then
        model:SetPoint("TOPLEFT", modelHolder, "TOPLEFT", 2, -2)
        model:SetPoint("BOTTOMRIGHT", modelHolder, "BOTTOMRIGHT", -2, 2)
        model:HookScript("OnShow", function() view:ApplyModelPreview() end)
        model:HookScript("OnMouseUp", function() view:UpdateResetButtons() end)
    end

    view.model = model

    local resetModelBtn = CreateStyledButton(leftPane, 58, 20, NextInSlot:Trans("LID_RESET"))
    resetModelBtn:SetPoint("BOTTOMRIGHT", modelHolder, "BOTTOMRIGHT", -4, 4)
    resetModelBtn:SetFrameLevel((model and model:GetFrameLevel() or modelHolder:GetFrameLevel()) + 15)
    resetModelBtn:Hide()
    resetModelBtn:SetScript("OnClick", function()
        view:ResetAllPlannedSlots()
    end)
    view.resetModelBtn = resetModelBtn

    for _, slot in ipairs(NextInSlot.SLOTS) do
        local sb = CreateBackdropFrame("Button", nil, leftPane)
        sb:SetSize(SLOT_SIZE, SLOT_SIZE)
        if slot.col == "left" then
            sb:SetPoint("TOPLEFT", leftPane, "TOPLEFT", 8, -46 - (slot.row - 1) * (SLOT_SIZE + SLOT_GAP))
        elseif slot.col == "right" then
            sb:SetPoint("TOPRIGHT", leftPane, "TOPRIGHT", -8, -46 - (slot.row - 1) * (SLOT_SIZE + SLOT_GAP))
        else
            local startX = (282 - (3 * SLOT_SIZE + 2 * 12)) / 2
            sb:SetPoint("BOTTOMLEFT", leftPane, "BOTTOMLEFT", startX + (slot.row - 1) * (SLOT_SIZE + 12), 14)
        end

        local icon = sb:CreateTexture(nil, "ARTWORK")
        icon:SetPoint("TOPLEFT", sb, "TOPLEFT", 2, -2)
        icon:SetPoint("BOTTOMRIGHT", sb, "BOTTOMRIGHT", -2, 2)
        icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        sb.icon = icon

        local selBorder = CreateFrame("Frame", nil, sb)
        selBorder:SetPoint("TOPLEFT", sb, "TOPLEFT", -2, 2)
        selBorder:SetPoint("BOTTOMRIGHT", sb, "BOTTOMRIGHT", 2, -2)
        selBorder:SetFrameLevel(sb:GetFrameLevel() + 3)
        local edgeDefs = {
            {"TOPLEFT", "TOPRIGHT", 0, 2},
            {"BOTTOMLEFT", "BOTTOMRIGHT", 0, 2},
            {"TOPLEFT", "BOTTOMLEFT", 2, 0},
            {"TOPRIGHT", "BOTTOMRIGHT", 2, 0},
        }
        selBorder.edges = {}
        for _, ed in ipairs(edgeDefs) do
            local edge = selBorder:CreateTexture(nil, "OVERLAY", nil, 6)
            edge:SetTexture("Interface\\Buttons\\WHITE8X8")
            edge:SetPoint(ed[1], selBorder, ed[1], 0, 0)
            edge:SetPoint(ed[2], selBorder, ed[2], 0, 0)
            if ed[3] > 0 then edge:SetWidth(ed[3]) end
            if ed[4] > 0 then edge:SetHeight(ed[4]) end
            table.insert(selBorder.edges, edge)
        end

        local selGlow = selBorder:CreateTexture(nil, "OVERLAY", nil, 5)
        selGlow:SetSize(SLOT_SIZE + 26, SLOT_SIZE + 26)
        selGlow:SetPoint("CENTER", sb, "CENTER", 0, 0)
        selGlow:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
        selGlow:SetBlendMode("ADD")
        selGlow:SetAlpha(0.55)
        selBorder.glow = selGlow
        selBorder:Hide()
        sb.selBorder = selBorder

        local bisIcon = sb:CreateTexture(nil, "OVERLAY", nil, 5)
        bisIcon:SetSize(14, 14)
        bisIcon:SetPoint("TOPRIGHT", sb, "TOPRIGHT", 3, 3)
        bisIcon:SetTexture("Interface\\GroupFrame\\UI-Group-LeaderIcon")
        bisIcon:Hide()
        sb.bisIcon = bisIcon

        local upgBadge = sb:CreateTexture(nil, "OVERLAY", nil, 6)
        upgBadge:SetSize(11, 11)
        upgBadge:SetPoint("BOTTOMRIGHT", sb, "BOTTOMRIGHT", -1, 1)
        upgBadge:SetTexture("Interface\\AddOns\\NextInSlot\\libs\\D4Lib\\media\\modern\\chevron")
        pcall(upgBadge.SetRotation, upgBadge, math.pi)
        upgBadge:Hide()
        sb.upgBadge = upgBadge

        local ilvlText = sb:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        ilvlText:SetPoint("BOTTOMLEFT", sb, "BOTTOMLEFT", 2, 1)
        sb.ilvlText = ilvlText

        local srcBadge = CreateFrame("Frame", nil, sb)
        srcBadge:SetHeight(12)
        srcBadge:SetPoint("TOPLEFT", sb, "TOPLEFT", 1, -1)
        srcBadge:SetPoint("TOPRIGHT", sb, "TOPRIGHT", -1, -1)
        srcBadge:SetFrameLevel(sb:GetFrameLevel() + 2)
        local srcBg = srcBadge:CreateTexture(nil, "BACKGROUND")
        srcBg:SetAllPoints(srcBadge)
        srcBg:SetTexture("Interface\\Buttons\\WHITE8X8")
        srcBg:SetVertexColor(0.04, 0.04, 0.06, 0.88)
        local srcText = srcBadge:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        srcText:SetPoint("CENTER", srcBadge, "CENTER", 0, 0)
        if srcText.SetFont then
            local fPath, _, fFlags = srcText:GetFont()
            if fPath then pcall(srcText.SetFont, srcText, fPath, 8, fFlags or "OUTLINE") end
        end

        srcBadge.text = srcText
        srcBadge:Hide()
        sb.srcBadge = srcBadge

        sb.slotId = slot.id
        sb:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        sb:SetScript("OnClick", function(_, button)
            if button == "RightButton" then
                if view:GetPlannedItem(slot.id) then
                    view:SetPlannedSlot(slot.id, nil)
                end

                return
            end

            view.selectedSlot = slot.id
            view.scrollOffset = 0
            view:Refresh()
        end)
        sb:SetScript("OnEnter", function(sel)
            local eq = NextInSlot:GetEquippedSlotItem(slot.id)
            local plannedId = view:GetPlannedItem(slot.id)
            if plannedId and eq and eq.itemId == plannedId then
                plannedId = nil
            end

            local specKey = view.selectedSpec or NextInSlot:GetSelectedSpecKey()
            local bisId = NextInSlot:GetBisItem(specKey, slot.id)
            local extras = {}
            if plannedId then
                local own = NextInSlot:GetItemOwnershipLocation(plannedId)
                local statusTxt = own or NextInSlot:FormatSourceText(NextInSlot:GetPrimarySource(plannedId))
                table.insert(extras, {NextInSlot:Trans("LID_PREVIEW_ACTIVE") .. ": " .. statusTxt, 0.18, 0.85, 0.75})
                table.insert(extras, {NextInSlot:Trans("LID_PREVIEW_RESET_HINT"), 0.72, 0.74, 0.78})
            end

            if bisId then
                local bInfo = NextInSlot:GetItemDisplayInfo(bisId)
                table.insert(extras, {NextInSlot:Trans("LID_BIS_TARGET") .. ": " .. bInfo.name, 0.98, 0.78, 0.18})
            end

            if plannedId then
                local pInfo = NextInSlot:GetItemDisplayInfo(plannedId)
                ShowItemTooltip(sel, plannedId, pInfo and pInfo.link, extras)
            elseif eq and (eq.link or eq.itemId) then
                ShowItemTooltip(sel, eq.itemId, eq.link, extras)
            else
                GameTooltip:SetOwner(sel, "ANCHOR_RIGHT")
                GameTooltip:SetText(NextInSlot:Trans(slot.label), 1, 0.82, 0)
                GameTooltip:AddLine(NextInSlot:Trans("LID_SLOT_EMPTY"), 0.7, 0.7, 0.7)
                for _, line in ipairs(extras) do
                    GameTooltip:AddLine(line[1], line[2], line[3], line[4])
                end

                GameTooltip:Show()
            end
        end)
        sb:SetScript("OnLeave", function() GameTooltip:Hide() end)
        view.slotButtons[slot.id] = sb
    end

    local rightPane = CreateBackdropFrame("Frame", nil, gearPage)
    rightPane:SetPoint("TOPLEFT", leftPane, "TOPRIGHT", 8, 0)
    rightPane:SetPoint("BOTTOMRIGHT", gearPage, "BOTTOMRIGHT", -8, 8)
    view.rightPane = rightPane

    local topBar = CreateFrame("Frame", nil, rightPane)
    topBar:SetPoint("TOPLEFT", rightPane, "TOPLEFT", 8, -8)
    topBar:SetPoint("TOPRIGHT", rightPane, "TOPRIGHT", -8, -8)
    topBar:SetHeight(42)
    view.topBar = topBar

    local slotTitle = topBar:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    slotTitle:SetPoint("TOPLEFT", topBar, "TOPLEFT", 2, 0)
    view.slotTitle = slotTitle

    local resetSlotBtn = CreateStyledButton(topBar, 76, 18, NextInSlot:Trans("LID_RESET_SLOT"))
    resetSlotBtn:SetPoint("LEFT", slotTitle, "RIGHT", 10, 0)
    resetSlotBtn:Hide()
    resetSlotBtn:SetScript("OnClick", function()
        view:SetPlannedSlot(view.selectedSlot, nil)
    end)
    view.resetSlotBtn = resetSlotBtn

    local eqText = topBar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    eqText:SetPoint("TOPLEFT", slotTitle, "BOTTOMLEFT", 0, -3)
    eqText:SetPoint("RIGHT", topBar, "RIGHT", -200, 0)
    eqText:SetJustifyH("LEFT")
    eqText:SetWordWrap(false)
    view.eqText = eqText

    local specBtn = CreateSpecMenuDropdown(view, topBar)
    specBtn:SetPoint("TOPRIGHT", topBar, "TOPRIGHT", 0, -2)
    view.specBtn = specBtn

    local filterBar = CreateFrame("Frame", nil, rightPane)
    filterBar:SetPoint("TOPLEFT", topBar, "BOTTOMLEFT", 0, -4)
    filterBar:SetPoint("TOPRIGHT", topBar, "BOTTOMRIGHT", 0, -4)
    filterBar:SetHeight(56)
    view.filterBar = filterBar

    local levelBtn = CreateStyledButton(filterBar, 74, 22, "")
    levelBtn:SetPoint("TOPRIGHT", filterBar, "TOPRIGHT", 0, 0)
    levelBtn:SetScript("OnClick", function()
        local idx = 1
        for i, m in ipairs(LEVEL_MODES) do
            if m == view.levelMode then
                idx = i
                break
            end
        end

        view.levelMode = LEVEL_MODES[(idx % #LEVEL_MODES) + 1]
        NextInSlot:SetSetting("FILTER_LEVEL_MODE", view.levelMode)
        view.scrollOffset = 0
        view:Refresh()
    end)
    view.levelBtn = levelBtn

    local usableToggle = CreateStyledButton(filterBar, 62, 22, NextInSlot:Trans("LID_FILTER_USABLE"))
    usableToggle:SetPoint("RIGHT", levelBtn, "LEFT", -4, 0)
    usableToggle:SetScript("OnClick", function()
        view.usableOnly = not view.usableOnly
        NextInSlot:SetSetting("FILTER_USABLE", view.usableOnly)
        view.scrollOffset = 0
        view:Refresh()
    end)
    view.usableToggle = usableToggle

    local favToggle = CreateStyledButton(filterBar, 66, 22, NextInSlot:Trans("LID_FILTER_FAVBIS"))
    favToggle:SetPoint("RIGHT", usableToggle, "LEFT", -4, 0)
    favToggle:SetScript("OnClick", function()
        view.favBisOnly = not view.favBisOnly
        view.scrollOffset = 0
        view:Refresh()
    end)
    view.favToggle = favToggle

    local upgToggle = CreateStyledButton(filterBar, 76, 22, NextInSlot:Trans("LID_FILTER_UPGRADES"))
    upgToggle:SetPoint("RIGHT", favToggle, "LEFT", -4, 0)
    upgToggle:SetScript("OnClick", function()
        view.upgradesOnly = not view.upgradesOnly
        NextInSlot:SetSetting("FILTER_UPGRADES_ONLY", view.upgradesOnly)
        view.scrollOffset = 0
        view:Refresh()
    end)
    view.upgToggle = upgToggle

    local searchBox = CreateBackdropFrame("EditBox", nil, filterBar)
    searchBox:SetHeight(22)
    searchBox:SetPoint("TOPLEFT", filterBar, "TOPLEFT", 0, 0)
    searchBox:SetPoint("RIGHT", upgToggle, "LEFT", -6, 0)
    searchBox:SetAutoFocus(false)
    searchBox:SetFontObject(ChatFontNormal)
    searchBox:SetTextInsets(6, 6, 0, 0)
    local searchPh = searchBox:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    searchPh:SetPoint("LEFT", searchBox, "LEFT", 7, 0)
    searchPh:SetText(NextInSlot:Trans("LID_SEARCH_PLACEHOLDER"))
    searchBox.placeholder = searchPh
    searchBox:SetScript("OnTextChanged", function(sel)
        view.search = sel:GetText() or ""
        searchPh:SetShown(view.search == "")
        view.scrollOffset = 0
        view:RefreshList()
    end)
    searchBox:SetScript("OnEscapePressed", function(sel) sel:ClearFocus() end)
    searchBox:SetScript("OnEnterPressed", function(sel) sel:ClearFocus() end)
    view.searchBox = searchBox

    local chipDefs = {
        {key = "all", label = "LID_SRC_ALL", w = 38},
        {key = "dungeon", label = "LID_SRC_DUNGEON", w = 62},
        {key = "raid", label = "LID_SRC_RAID", w = 42},
        {key = "quest", label = "LID_SRC_QUEST", w = 48},
        {key = "world", label = "LID_SRC_WORLD", w = 48},
        {key = "crafted", label = "LID_SRC_CRAFTED", w = 56},
        {key = "reputation", label = "LID_SRC_REP_SHORT", w = 56},
        {key = "pvp", label = "LID_SRC_PVP", w = 38},
    }
    local prevChip = nil
    for _, def in ipairs(chipDefs) do
        local chip = CreateStyledButton(filterBar, def.w, 22, NextInSlot:Trans(def.label))
        if prevChip then
            chip:SetPoint("LEFT", prevChip, "RIGHT", 3, 0)
        else
            chip:SetPoint("TOPLEFT", filterBar, "TOPLEFT", 0, -28)
        end

        chip.srcKey = def.key
        chip.labelKey = def.label
        chip:SetScript("OnClick", function()
            if def.key == "all" then
                wipe(view.sourceFilters)
            elseif def.key == "reputation" then
                local nv = not (view.sourceFilters.reputation or view.sourceFilters.vendor)
                view.sourceFilters.reputation = nv or nil
                view.sourceFilters.vendor = nv or nil
            else
                view.sourceFilters[def.key] = not view.sourceFilters[def.key] or nil
            end

            view.scrollOffset = 0
            view:Refresh()
        end)
        table.insert(view.sourceChips, chip)
        prevChip = chip
    end

    local colHeader = CreateBackdropFrame("Frame", nil, rightPane)
    colHeader:SetPoint("TOPLEFT", filterBar, "BOTTOMLEFT", 0, -4)
    colHeader:SetPoint("TOPRIGHT", filterBar, "BOTTOMRIGHT", 0, -4)
    colHeader:SetHeight(22)
    view.colHeader = colHeader

    local hdrItem = colHeader:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    hdrItem:SetPoint("LEFT", colHeader, "LEFT", 8, 0)
    hdrItem:SetText(NextInSlot:Trans("LID_COL_ITEM"))
    view.hdrItem = hdrItem

    local hdrActions = colHeader:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    hdrActions:SetPoint("RIGHT", colHeader, "RIGHT", -22, 0)
    hdrActions:SetWidth(54)
    hdrActions:SetJustifyH("CENTER")
    hdrActions:SetText(NextInSlot:Trans("LID_COL_MARKS"))
    view.hdrActions = hdrActions

    local hdrDual = colHeader:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    hdrDual:SetPoint("RIGHT", hdrActions, "LEFT", -6, 0)
    hdrDual:SetWidth(92)
    hdrDual:SetJustifyH("RIGHT")
    view.hdrDual = hdrDual

    local hdrPrimary = colHeader:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    hdrPrimary:SetPoint("RIGHT", hdrDual, "LEFT", -8, 0)
    hdrPrimary:SetWidth(94)
    hdrPrimary:SetJustifyH("RIGHT")
    view.hdrPrimary = hdrPrimary

    local listArea = CreateBackdropFrame("Frame", nil, rightPane)
    listArea:SetPoint("TOPLEFT", colHeader, "BOTTOMLEFT", 0, -2)
    listArea:SetPoint("BOTTOMRIGHT", rightPane, "BOTTOMRIGHT", -8, 8)
    listArea:EnableMouseWheel(true)
    view.listArea = listArea

    local scrollBar = CreateFrame("Slider", nil, listArea, BackdropTemplateMixin and "BackdropTemplate" or nil)
    scrollBar:SetPoint("TOPRIGHT", listArea, "TOPRIGHT", -3, -4)
    scrollBar:SetPoint("BOTTOMRIGHT", listArea, "BOTTOMRIGHT", -3, 4)
    scrollBar:SetWidth(12)
    scrollBar:SetOrientation("VERTICAL")
    scrollBar:SetMinMaxValues(0, 0)
    scrollBar:SetValueStep(1)
    scrollBar:SetObeyStepOnDrag(true)
    scrollBar:SetValue(0)
    local thumb = scrollBar:CreateTexture(nil, "ARTWORK")
    thumb:SetSize(8, 36)
    thumb:SetTexture("Interface\\Buttons\\WHITE8X8")
    scrollBar:SetThumbTexture(thumb)
    scrollBar.thumb = thumb
    scrollBar:SetScript("OnValueChanged", function(_, val)
        local off = math.floor(val + 0.5)
        if off ~= view.scrollOffset then
            view.scrollOffset = off
            view:RenderRows()
        end
    end)
    view.scrollBar = scrollBar

    listArea:SetScript("OnMouseWheel", function(_, delta)
        local visible = view:GetVisibleRowCount()
        local maxOff = math.max(0, #view.candidates - visible)
        local nextOff = math.max(0, math.min(maxOff, view.scrollOffset - delta * 3))
        if nextOff ~= view.scrollOffset then
            view.scrollOffset = nextOff
            scrollBar:SetValue(nextOff)
            view:RenderRows()
        end
    end)

    local emptyText = listArea:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    emptyText:SetPoint("CENTER", listArea, "CENTER", 0, 0)
    emptyText:SetText(NextInSlot:Trans("LID_NO_ITEMS"))
    emptyText:Hide()
    view.emptyText = emptyText

    for i = 1, MAX_POOLED_ROWS do
        local row = CreateBackdropFrame("Button", nil, listArea)
        row:SetHeight(ROW_HEIGHT)
        row:SetPoint("TOPLEFT", listArea, "TOPLEFT", 2, -2 - (i - 1) * ROW_HEIGHT)
        row:SetPoint("TOPRIGHT", listArea, "TOPRIGHT", -18, -2 - (i - 1) * ROW_HEIGHT)
        row:Hide()

        local bisBar = row:CreateTexture(nil, "ARTWORK")
        bisBar:SetWidth(3)
        bisBar:SetPoint("TOPLEFT", row, "TOPLEFT", 0, -2)
        bisBar:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 0, 2)
        bisBar:SetTexture("Interface\\Buttons\\WHITE8X8")
        bisBar:SetVertexColor(0.98, 0.78, 0.18, 1)
        bisBar:Hide()
        row.bisBar = bisBar

        local icon = row:CreateTexture(nil, "ARTWORK")
        icon:SetSize(34, 34)
        icon:SetPoint("LEFT", row, "LEFT", 6, 0)
        icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        row.icon = icon

        local iconBorder = row:CreateTexture(nil, "OVERLAY")
        iconBorder:SetPoint("TOPLEFT", icon, "TOPLEFT", -1, 1)
        iconBorder:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", 1, -1)
        iconBorder:SetTexture("Interface\\Buttons\\WHITE8X8")
        iconBorder:SetDrawLayer("BACKGROUND")
        row.iconBorder = iconBorder

        local bisBtn = CreateFrame("Button", nil, row)
        bisBtn:SetSize(22, 22)
        bisBtn:SetPoint("RIGHT", row, "RIGHT", -6, 0)
        local bisTex = bisBtn:CreateTexture(nil, "ARTWORK")
        bisTex:SetSize(16, 16)
        bisTex:SetPoint("CENTER")
        bisTex:SetTexture("Interface\\GroupFrame\\UI-Group-LeaderIcon")
        bisBtn.tex = bisTex
        bisBtn:SetScript("OnEnter", function(sel)
            GameTooltip:SetOwner(sel, "ANCHOR_TOP")
            GameTooltip:SetText(NextInSlot:Trans("LID_TOGGLE_BIS"), 1, 0.82, 0)
            GameTooltip:Show()
        end)
        bisBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
        bisBtn:SetScript("OnClick", function()
            if row.entry then
                local specKey = view.selectedSpec or NextInSlot:GetSelectedSpecKey()
                NextInSlot:ToggleBisItem(row.entry.itemId, specKey, view.selectedSlot)
            end
        end)
        row.bisBtn = bisBtn

        local favBtn = CreateFrame("Button", nil, row)
        favBtn:SetSize(22, 22)
        favBtn:SetPoint("RIGHT", bisBtn, "LEFT", -2, 0)
        local favTex = favBtn:CreateTexture(nil, "ARTWORK")
        favTex:SetSize(16, 16)
        favTex:SetPoint("CENTER")
        favTex:SetTexture("Interface\\COMMON\\ReputationStar")
        favTex:SetTexCoord(0, 0.5, 0, 0.5)
        favBtn.tex = favTex
        favBtn:SetScript("OnEnter", function(sel)
            GameTooltip:SetOwner(sel, "ANCHOR_TOP")
            GameTooltip:SetText(NextInSlot:Trans("LID_TOGGLE_FAV"), 1, 0.82, 0)
            GameTooltip:Show()
        end)
        favBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
        favBtn:SetScript("OnClick", function()
            if row.entry then NextInSlot:ToggleFavorite(row.entry.itemId) end
        end)
        row.favBtn = favBtn

        local dualText = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        dualText:SetPoint("RIGHT", favBtn, "LEFT", -8, 6)
        dualText:SetWidth(90)
        dualText:SetJustifyH("RIGHT")
        row.dualText = dualText

        local dualSub = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        dualSub:SetPoint("TOPRIGHT", dualText, "BOTTOMRIGHT", 0, -2)
        dualSub:SetWidth(90)
        dualSub:SetJustifyH("RIGHT")
        row.dualSub = dualSub

        local primText = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        primText:SetPoint("RIGHT", dualText, "LEFT", -8, 0)
        primText:SetWidth(92)
        primText:SetJustifyH("RIGHT")
        row.primText = primText

        local primSub = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        primSub:SetPoint("TOPRIGHT", primText, "BOTTOMRIGHT", 0, -2)
        primSub:SetWidth(92)
        primSub:SetJustifyH("RIGHT")
        row.primSub = primSub

        local nameText = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        nameText:SetPoint("TOPLEFT", icon, "TOPRIGHT", 8, -2)
        nameText:SetPoint("RIGHT", primText, "LEFT", -8, 0)
        nameText:SetJustifyH("LEFT")
        nameText:SetWordWrap(false)
        row.nameText = nameText

        local srcText = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        srcText:SetPoint("BOTTOMLEFT", icon, "BOTTOMRIGHT", 8, 2)
        srcText:SetPoint("RIGHT", primText, "LEFT", -8, 0)
        srcText:SetJustifyH("LEFT")
        srcText:SetWordWrap(false)
        row.srcText = srcText

        row:SetScript("OnEnter", function(sel)
            local p = Theme:GetPalette(view:GetDesign())
            if sel.SetBackdropColor then sel:SetBackdropColor(p.rowHover[1], p.rowHover[2], p.rowHover[3], p.rowHover[4]) end
            if sel.entry then
                ShowItemTooltip(sel, sel.entry.itemId, sel.entry.info.link)
            end
        end)
        row:SetScript("OnLeave", function(sel)
            view:StyleRowBg(sel, sel.rowIndex)
            GameTooltip:Hide()
        end)
        row:SetScript("OnClick", function(sel)
            if not sel.entry then return end
            local link = sel.entry.info.link
            if IsShiftKeyDown and IsShiftKeyDown() and link and ChatEdit_InsertLink then
                ChatEdit_InsertLink(link)
            else
                local curPlanned = view:GetPlannedItem(view.selectedSlot)
                if curPlanned == sel.entry.itemId then
                    view:SetPlannedSlot(view.selectedSlot, nil)
                else
                    view:SetPlannedSlot(view.selectedSlot, sel.entry.itemId)
                end
            end
        end)

        row.rowIndex = i
        table.insert(view.rows, row)
    end

    function view:GetVisibleRowCount()
        local h = listArea:GetHeight() or 320
        return math.max(1, math.min(MAX_POOLED_ROWS, math.floor((h - 4) / ROW_HEIGHT)))
    end

    function view:StyleRowBg(row, idx)
        local p = Theme:GetPalette(self:GetDesign())
        local isPlanned = row.entry and self:GetPlannedItem(self.selectedSlot) == row.entry.itemId
        local c = isPlanned and p.rowHover or ((idx % 2 == 1) and p.rowA or p.rowB)
        if Theme:EnsureBackdrop(row) then
            row:SetBackdrop(Theme.BACKDROP_FLAT)
            row:SetBackdropColor(c[1], c[2], c[3], c[4])
            if isPlanned then
                row:SetBackdropBorderColor(p.accent[1], p.accent[2], p.accent[3], 0.85)
            else
                row:SetBackdropBorderColor(0, 0, 0, 0)
            end
        end
    end

    function view:ApplyTheme()
        local design = self:GetDesign()
        local p = Theme:GetPalette(design)
        Theme:ApplySurface(leftPane, "panel", design)
        Theme:ApplySurface(rightPane, "panel", design)
        Theme:ApplySurface(modelHolder, "inset", design)
        Theme:ApplySurface(colHeader, "control", design, 5)
        Theme:ApplySurface(listArea, "inset", design)
        Theme:ApplySurface(searchBox, "control", design, 5)
        searchBox:SetTextColor(p.text[1], p.text[2], p.text[3], 1)

        if Theme:EnsureBackdrop(scrollBar) then
            scrollBar:SetBackdrop(Theme.BACKDROP_FLAT)
            scrollBar:SetBackdropColor(p.panel[1], p.panel[2], p.panel[3], 0.8)
            scrollBar:SetBackdropBorderColor(p.border[1], p.border[2], p.border[3], 0.6)
        end

        scrollBar.thumb:SetVertexColor(p.thumb[1], p.thumb[2], p.thumb[3], 0.9)

        specBtn.designOverride = design
        Theme:ApplyButton(specBtn, false, design)
        if specBtn.arrow and specBtn.arrow.SetVertexColor then
            specBtn.arrow:SetVertexColor(p.muted[1], p.muted[2], p.muted[3], 1)
        end
        upgToggle.designOverride = design
        upgToggle.isActive = self.upgradesOnly
        Theme:ApplyButton(upgToggle, self.upgradesOnly, design)
        favToggle.designOverride = design
        favToggle.isActive = self.favBisOnly
        Theme:ApplyButton(favToggle, self.favBisOnly, design)
        usableToggle.designOverride = design
        usableToggle.isActive = self.usableOnly
        Theme:ApplyButton(usableToggle, self.usableOnly, design)
        levelBtn.designOverride = design
        levelBtn.isActive = self.levelMode ~= "ALL"
        Theme:ApplyButton(levelBtn, self.levelMode ~= "ALL", design)
        resetModelBtn.designOverride = design
        Theme:ApplyButton(resetModelBtn, false, design)
        resetSlotBtn.designOverride = design
        Theme:ApplyButton(resetSlotBtn, false, design)
        gearTabBtn.designOverride = design
        gearTabBtn.isActive = self.activeTab == "gear"
        Theme:ApplyButton(gearTabBtn, self.activeTab == "gear", design)
        locTabBtn.designOverride = design
        locTabBtn.isActive = self.activeTab == "locations"
        Theme:ApplyButton(locTabBtn, self.activeTab == "locations", design)
        if self.ApplyLocationsTheme then self:ApplyLocationsTheme(design, p) end

        local anySrc = false
        for _, v in pairs(self.sourceFilters) do
            if v then
                anySrc = true
                break
            end
        end

        for _, chip in ipairs(self.sourceChips) do
            chip.designOverride = design
            local active = false
            if chip.srcKey == "all" then
                active = not anySrc
            elseif chip.srcKey == "reputation" then
                active = self.sourceFilters.reputation == true or self.sourceFilters.vendor == true
            else
                active = self.sourceFilters[chip.srcKey] == true
            end

            chip.isActive = active
            Theme:ApplyButton(chip, active, design)
        end
    end

    function view:RefreshCharacterPanel()
        local design = self:GetDesign()
        local p = Theme:GetPalette(design)
        local playerName = UnitName and UnitName("player") or ""
        local classToken = NextInSlot:GetPlayerClassToken()
        local level = UnitLevel and UnitLevel("player") or 60
        local classColor = RAID_CLASS_COLORS and RAID_CLASS_COLORS[classToken]
        if classColor then
            charName:SetTextColor(classColor.r, classColor.g, classColor.b)
        else
            charName:SetTextColor(p.title[1], p.title[2], p.title[3])
        end

        charName:SetText(string.format("%s (Lv %d)", playerName, level))

        local activeSpec = NextInSlot:GetActiveSpecKey()
        local dualSpec = NextInSlot:GetDualSpecKey()
        local specLine = NextInSlot:GetSpecName(activeSpec)
        if dualSpec then
            specLine = specLine .. "  |  " .. NextInSlot:Trans("LID_SPEC_DUAL") .. ": " .. NextInSlot:GetSpecName(dualSpec)
        end

        charSub:SetText(specLine)
        charSub:SetTextColor(p.muted[1], p.muted[2], p.muted[3])

        local selectedSpec = self:GetCurrentSpecKey()
        for _, slot in ipairs(NextInSlot.SLOTS) do
            local sb = self.slotButtons[slot.id]
            local eq = NextInSlot:GetEquippedSlotItem(slot.id)
            local plannedId = NextInSlot:GetPlannedSlot(selectedSpec, slot.id)
            if plannedId and eq and eq.itemId == plannedId then
                local _, pc = NextInSlot:EnsureDB()
                if type(pc.planned[selectedSpec]) == "table" then
                    pc.planned[selectedSpec][slot.id] = nil
                end

                plannedId = nil
            end

            local shownItem = plannedId and NextInSlot:GetItemDisplayInfo(plannedId) or eq
            if plannedId and shownItem and not shownItem.hydrated then
                NextInSlot:QueueHydrateItem(plannedId)
            end
            sb.icon:SetTexture(shownItem and shownItem.icon or slot.icon)
            sb.selBorder:SetShown(slot.id == self.selectedSlot)
            if sb.selBorder.edges then
                for _, edge in ipairs(sb.selBorder.edges) do
                    edge:SetVertexColor(p.accent[1], p.accent[2], p.accent[3], 1)
                end
            end

            if sb.selBorder.glow then
                sb.selBorder.glow:SetVertexColor(p.accent[1], p.accent[2], p.accent[3], 0.55)
            end

            local qc = shownItem and NextInSlot.QUALITY_COLORS[shownItem.quality] or nil
            if Theme:EnsureBackdrop(sb) then
                sb:SetBackdrop(Theme.BACKDROP_FLAT)
                sb:SetBackdropColor(p.inset[1], p.inset[2], p.inset[3], 1)
                if slot.id == self.selectedSlot then
                    sb:SetBackdropBorderColor(p.accent[1], p.accent[2], p.accent[3], 1)
                elseif qc then
                    sb:SetBackdropBorderColor(qc[1], qc[2], qc[3], 0.95)
                else
                    sb:SetBackdropBorderColor(p.border[1], p.border[2], p.border[3], 0.85)
                end
            end

            local bisId = NextInSlot:GetBisItem(selectedSpec, slot.id)
            if bisId then
                sb.bisIcon:Show()
                if shownItem and shownItem.itemId == bisId then
                    sb.bisIcon:SetDesaturated(false)
                    sb.bisIcon:SetAlpha(1)
                else
                    sb.bisIcon:SetDesaturated(true)
                    sb.bisIcon:SetAlpha(0.7)
                end
            else
                sb.bisIcon:Hide()
            end

            local hasUpg = NextInSlot:SlotHasUpgrade(slot.id, selectedSpec)
            sb.upgBadge:SetVertexColor(p.upgrade[1], p.upgrade[2], p.upgrade[3], 1)
            sb.upgBadge:SetShown(hasUpg)
            sb.ilvlText:SetText(shownItem and shownItem.ilvl and shownItem.ilvl > 0 and tostring(shownItem.ilvl) or "")

            if plannedId then
                local own = NextInSlot:GetItemOwnershipLocation(plannedId)
                local tag, col
                if own == "BAGS" then
                    tag = "BAGS"
                    col = {0.18, 0.85, 0.75}
                elseif own == "BANK" then
                    tag = "BANK"
                    col = {0.45, 0.74, 1.00}
                else
                    local src = NextInSlot:GetPrimarySource(plannedId)
                    local srcDef = src and NextInSlot.SOURCE_BY_KEY[src.t] or nil
                    if srcDef then
                        tag = srcDef.tag
                        col = srcDef.color
                    end
                end

                if tag then
                    sb.srcBadge.text:SetText(tag)
                    sb.srcBadge.text:SetTextColor(col[1], col[2], col[3], 1)
                    sb.srcBadge:Show()
                else
                    sb.srcBadge:Hide()
                end
            else
                sb.srcBadge:Hide()
            end
        end

        self:UpdateResetButtons()
    end

    function view:RefreshLabels()
        searchPh:SetText(NextInSlot:Trans("LID_SEARCH_PLACEHOLDER"))
        upgToggle.label:SetText(NextInSlot:Trans("LID_FILTER_UPGRADES"))
        favToggle.label:SetText(NextInSlot:Trans("LID_FILTER_FAVBIS"))
        usableToggle.label:SetText(NextInSlot:Trans("LID_FILTER_USABLE"))
        levelBtn.label:SetText(NextInSlot:Trans(LEVEL_MODE_LABELS[self.levelMode] or "LID_LVL_ALL"))
        resetModelBtn.label:SetText(NextInSlot:Trans("LID_RESET"))
        resetSlotBtn.label:SetText(NextInSlot:Trans("LID_RESET_SLOT"))
        gearTabBtn.label:SetText("|T132630:14:14:0:0|t " .. NextInSlot:Trans("LID_TAB_GEAR"))
        locTabBtn.label:SetText("|T134269:14:14:0:0|t " .. NextInSlot:Trans("LID_TAB_LOCATIONS"))
        if self.RefreshLocationsLabels then self:RefreshLocationsLabels() end
        hdrItem:SetText(NextInSlot:Trans("LID_COL_ITEM"))
        hdrActions:SetText(NextInSlot:Trans("LID_COL_MARKS"))
        emptyText:SetText(NextInSlot:Trans("LID_NO_ITEMS"))
        for _, chip in ipairs(self.sourceChips) do
            chip.label:SetText(NextInSlot:Trans(chip.labelKey))
        end
    end

    function view:RefreshList()
        local specKey = self.selectedSpec or NextInSlot:GetSelectedSpecKey()
        local activeSpec = NextInSlot:GetActiveSpecKey()
        local dualSpec = NextInSlot:GetDualSpecKey()
        local secondSpec = dualSpec
        if secondSpec == specKey then
            secondSpec = activeSpec ~= specKey and activeSpec or nil
        end

        local slot = NextInSlot.SLOT_BY_ID[self.selectedSlot]
        slotTitle:SetText(slot and NextInSlot:Trans(slot.label) or "")

        local eq = NextInSlot:GetEquippedSlotItem(self.selectedSlot)
        if eq and eq.name ~= "" then
            local eqScore = NextInSlot:ScoreItem(eq.link or eq.itemId, specKey)
            eqText:SetText(string.format("%s: %s (iLvl %d | %.1f)", NextInSlot:Trans("LID_EQUIPPED"), eq.link or eq.name, eq.ilvl or 0, eqScore))
        else
            eqText:SetText(NextInSlot:Trans("LID_EQUIPPED") .. ": " .. NextInSlot:Trans("LID_SLOT_EMPTY"))
        end

        local specInfo = NextInSlot:GetSpecInfo(specKey)
        local iconPrefix = specInfo and specInfo.icon and ("|T" .. specInfo.icon .. ":14:14:0:0|t ") or ""
        specBtn.label:SetText(iconPrefix .. NextInSlot:GetSpecName(specKey))

        hdrPrimary:SetText(NextInSlot:GetSpecName(specKey))
        if secondSpec then
            hdrDual:SetText(NextInSlot:GetSpecName(secondSpec))
            hdrDual:Show()
            hdrPrimary:ClearAllPoints()
            hdrPrimary:SetPoint("RIGHT", hdrDual, "LEFT", -8, 0)
        else
            hdrDual:Hide()
            hdrPrimary:ClearAllPoints()
            hdrPrimary:SetPoint("RIGHT", hdrActions, "LEFT", -6, 0)
        end

        self.candidates = NextInSlot:GetSlotCandidates(self.selectedSlot, specKey, {
            search = self.search,
            sources = self.sourceFilters,
            usableOnly = self.usableOnly,
            upgradesOnly = self.upgradesOnly,
            favBisOnly = self.favBisOnly,
            levelMode = self.levelMode,
        })

        local visible = self:GetVisibleRowCount()
        local maxOff = math.max(0, #self.candidates - visible)
        if self.scrollOffset > maxOff then self.scrollOffset = maxOff end
        scrollBar:SetMinMaxValues(0, maxOff)
        scrollBar:SetValue(self.scrollOffset)
        scrollBar:SetShown(maxOff > 0)
        emptyText:SetShown(#self.candidates == 0)
        self:RenderRows()
    end

    function view:RenderRows()
        local visible = self:GetVisibleRowCount()
        local p = Theme:GetPalette(self:GetDesign())
        local showDual = false
        if self.candidates[1] and self.candidates[1].dualSpec then showDual = true end

        for i = 1, MAX_POOLED_ROWS do
            local row = self.rows[i]
            local entry = i <= visible and self.candidates[self.scrollOffset + i] or nil
            if entry then
                row.entry = entry
                self:StyleRowBg(row, i)
                row.bisBar:SetShown(entry.isBis)
                row.icon:SetTexture(entry.info.icon or 134400)
                local qc = NextInSlot.QUALITY_COLORS[entry.info.quality] or {1, 1, 1}
                row.iconBorder:SetVertexColor(qc[1], qc[2], qc[3], 1)

                local lvlInfo = entry.info.ilvl > 0 and string.format(" |cff9ca3af(i%d)|r", entry.info.ilvl) or ""
                row.nameText:SetText(entry.info.name .. lvlInfo)
                row.nameText:SetTextColor(qc[1], qc[2], qc[3], 1)

                local srcDef = entry.source and NextInSlot.SOURCE_BY_KEY[entry.source.t] or nil
                if srcDef then
                    local sc = srcDef.color
                    local hex = string.format("|cff%02x%02x%02x[%s]|r ", sc[1] * 255, sc[2] * 255, sc[3] * 255, srcDef.tag)
                    row.srcText:SetText(hex .. entry.sourceText)
                else
                    row.srcText:SetText(entry.sourceText)
                end

                row.srcText:SetTextColor(p.muted[1], p.muted[2], p.muted[3], 1)

                local pTxt, pCol = FormatDeltaText(entry.cmp, false)
                row.primText:SetText(pTxt)
                row.primText:SetTextColor(pCol[1], pCol[2], pCol[3], 1)
                row.primSub:SetText(string.format("%.1f", entry.cmp.score))

                if showDual and entry.dualCmp then
                    local dTxt, dCol = FormatDeltaText(entry.dualCmp, true)
                    row.dualText:SetText(dTxt)
                    row.dualText:SetTextColor(dCol[1], dCol[2], dCol[3], 1)
                    row.dualSub:SetText(string.format("%.1f", entry.dualCmp.score))
                    row.dualText:Show()
                    row.dualSub:Show()
                    row.primText:ClearAllPoints()
                    row.primText:SetPoint("RIGHT", row.dualText, "LEFT", -8, 0)
                else
                    row.dualText:Hide()
                    row.dualSub:Hide()
                    row.primText:ClearAllPoints()
                    row.primText:SetPoint("RIGHT", row.favBtn, "LEFT", -8, 6)
                end

                row.favBtn.tex:SetDesaturated(not entry.isFav)
                row.favBtn.tex:SetAlpha(entry.isFav and 1 or 0.32)
                row.bisBtn.tex:SetDesaturated(not entry.isBis)
                row.bisBtn.tex:SetAlpha(entry.isBis and 1 or 0.32)
                row:Show()
            else
                row.entry = nil
                row:Hide()
            end
        end
    end

    BuildLocationsPage(view, locPage)

    function view:Refresh()
        if not root:IsShown() then return end
        self:RefreshLabels()
        self:ApplyTheme()
        if self.activeTab == "locations" then
            self:RefreshLocations()
        else
            self:RefreshCharacterPanel()
            self:RefreshList()
        end
    end

    root:SetScript("OnShow", function()
        view:Refresh()
        view:ApplyModelPreview()
    end)
    listArea:SetScript("OnSizeChanged", function()
        if root:IsShown() then view:RenderRows() end
    end)

    NextInSlot:AddChangeListener(function(reason)
        if not root:IsShown() then return end
        view:Refresh()
        if reason == "planned" or reason == "hydrated" or reason == "equipment" or reason == "spec" then
            view:ApplyModelPreview()
        end
    end)

    Theme:RegisterListener(function()
        if root:IsShown() then view:Refresh() end
    end)

    return view
end

local mainFrame = nil

local function CreateDesignPickerDropdown(win, parent)
    local btn = CreateStyledButton(parent, 152, 22, "")
    btn.label:SetJustifyH("LEFT")
    btn.label:ClearAllPoints()
    btn.label:SetPoint("LEFT", btn, "LEFT", 8, 0)
    btn.label:SetPoint("RIGHT", btn, "RIGHT", -20, 0)
    local chevron = btn:CreateTexture(nil, "OVERLAY")
    chevron:SetSize(13, 13)
    chevron:SetPoint("RIGHT", btn, "RIGHT", -5, 0)
    chevron:SetTexture("Interface\\AddOns\\NextInSlot\\libs\\D4Lib\\media\\modern\\chevron")
    btn.chevron = chevron

    local popup = CreateBackdropFrame("Frame", nil, UIParent)
    popup:SetFrameStrata("FULLSCREEN_DIALOG")
    popup:SetClampedToScreen(true)
    popup:Hide()
    popup.buttons = {}

    local function ClosePopup()
        popup:Hide()
    end

    btn:SetScript("OnClick", function()
        if popup:IsShown() then
            ClosePopup()
            return
        end

        local choices = Theme:GetDesignChoices()
        local curDesign = Theme:GetDesignKey()
        Theme:ApplySurface(popup, "window", curDesign, 6)
        local w = math.max(160, btn:GetWidth())
        popup:SetSize(w, #choices * 26 + 8)
        popup:ClearAllPoints()
        popup:SetPoint("TOPLEFT", btn, "BOTTOMLEFT", 0, -2)

        for i, choice in ipairs(choices) do
            local item = popup.buttons[i]
            if not item then
                item = CreateStyledButton(popup, w - 8, 24, "")
                item.label:SetJustifyH("LEFT")
                popup.buttons[i] = item
            end

            item.designOverride = curDesign
            item:SetWidth(w - 8)
            item:ClearAllPoints()
            item:SetPoint("TOPLEFT", popup, "TOPLEFT", 4, -4 - (i - 1) * 26)
            item.label:SetText(NextInSlot:TryTrans(choice.label))
            item.isActive = choice.value == curDesign
            Theme:ApplyButton(item, item.isActive, curDesign)
            item:SetScript("OnClick", function()
                ClosePopup()
                if NextInSlot.SetDesign then
                    NextInSlot:SetDesign(choice.value)
                else
                    NextInSlot:SetSetting("DESIGN", choice.value)
                    Theme:Refresh(choice.value)
                end
            end)
            item:Show()
        end

        for i = #choices + 1, #popup.buttons do
            popup.buttons[i]:Hide()
        end

        popup:Show()
    end)

    win:HookScript("OnHide", ClosePopup)
    return btn
end

local function UpdateMainWindowChrome(win)
    local design = Theme:GetDesignKey()
    local p = Theme:GetPalette(design)
    if win.design ~= design and win.SetDesign then win:SetDesign(design) end
    if win.themeBtn then
        win.themeBtn.designOverride = design
        win.themeBtn.label:SetText(NextInSlot:TryTrans("LID_DESIGN") .. ": " .. Theme:GetDesignLabel(design))
        Theme:ApplyButton(win.themeBtn, false, design)
        if win.themeBtn.chevron then
            win.themeBtn.chevron:SetVertexColor(p.muted[1], p.muted[2], p.muted[3], 1)
        end
    end

    if win.settingsBtn then
        win.settingsBtn.designOverride = design
        win.settingsBtn.label:SetText(NextInSlot:Trans("LID_SETTINGS"))
        Theme:ApplyButton(win.settingsBtn, false, design)
    end
end

function NextInSlot:GetMainWindow()
    if mainFrame then return mainFrame end
    local db = self:EnsureDB()
    local pTab = {"CENTER"}
    if type(db.WINDOW_POS) == "table" and db.WINDOW_POS[1] then
        pTab = {db.WINDOW_POS[1], UIParent, db.WINDOW_POS[2] or "CENTER", db.WINDOW_POS[3] or 0, db.WINDOW_POS[4] or 0}
    end

    local win
    win = self:CreateUIWindow({
        name = "NextInSlotMainFrame",
        title = string.format("|T%s:18:18:0:0|t NextInSlot", self:GetAddonIcon()),
        width = db.WINDOW_WIDTH or 920,
        height = db.WINDOW_HEIGHT or 620,
        minWidth = 780,
        minHeight = 560,
        maxWidth = 1400,
        maxHeight = 900,
        pTab = pTab,
        design = Theme:GetDesignKey(),
        blizzOptions = false,
        sideTabs = false,
        footerVersion = true,
        languageButton = true,
        onMove = function(p1, p3, p4, p5)
            db.WINDOW_POS = {p1, p3, math.floor((p4 or 0) + 0.5), math.floor((p5 or 0) + 0.5)}
        end,
        onResize = function(w, h)
            db.WINDOW_WIDTH = math.floor((w or 920) + 0.5)
            db.WINDOW_HEIGHT = math.floor((h or 600) + 0.5)
            if win and win.view and win.view.RenderRows then win.view:RenderRows() end
        end,
    })

    if win.scrollFrame then win.scrollFrame:Hide() end
    if win.scrollBar then win.scrollBar:Hide() end
    if win.scroll then win.scroll:Hide() end

    local header = win:AddHeader({height = 30})
    local themeBtn = CreateDesignPickerDropdown(win, header)
    themeBtn:SetPoint("LEFT", header, "LEFT", 6, 0)
    win.themeBtn = themeBtn

    local settingsBtn = CreateStyledButton(header, 88, 22, self:Trans("LID_SETTINGS"))
    settingsBtn:SetPoint("RIGHT", header, "RIGHT", -6, 0)
    settingsBtn:SetScript("OnClick", function()
        if NextInSlot.OpenSettings then NextInSlot:OpenSettings() end
    end)
    win.settingsBtn = settingsBtn

    local body = CreateFrame("Frame", nil, win)
    body:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 0, -2)
    body:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", -6, 28)
    win.body = body
    win.view = self:CreateBrowserView(body, {embedded = false})

    Theme:RegisterListener(function() UpdateMainWindowChrome(win) end)
    self:AddChangeListener(function(reason)
        if reason == "language" or reason == "design" then
            UpdateMainWindowChrome(win)
            if win.Language and win.Language.UpdateLanguage then win.Language:UpdateLanguage() end
        end
    end)

    UpdateMainWindowChrome(win)
    win:Hide()
    mainFrame = win
    return win
end

function NextInSlot:ToggleMainWindow()
    local f = self:GetMainWindow()
    if f:IsShown() then
        f:Hide()
    else
        f:Show()
    end
end

function NextInSlot:ResetMainWindow()
    if not mainFrame then return end
    mainFrame:ClearAllPoints()
    mainFrame:SetPoint("CENTER")
    mainFrame:SetSize(self.DEFAULTS_DB.WINDOW_WIDTH, self.DEFAULTS_DB.WINDOW_HEIGHT)
end
