local _, NextInSlot = ...

local Theme = {}
NextInSlot.Theme = Theme
Theme.listeners = {}

Theme.BACKDROP_BLIZZ_INSET = {
    bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    edgeSize = 12,
    insets = {left = 3, right = 3, top = 3, bottom = 3},
}

Theme.BACKDROP_FLAT = {
    bgFile = "Interface\\Buttons\\WHITE8X8",
    edgeFile = "Interface\\Buttons\\WHITE8X8",
    edgeSize = 1,
}

Theme.SEMANTIC = {
    upgrade = {0.18, 0.83, 0.75, 1.0},
    downgrade = {0.97, 0.44, 0.44, 1.0},
    equipped = {0.42, 0.72, 1.00, 1.0},
    bis = {0.98, 0.78, 0.18, 1.0},
}

local FALLBACK_PALETTE = {
    native = true,
    light = false,
    windowBg = {0.06, 0.05, 0.04, 0.96},
    titleBg = {0.11, 0.09, 0.06, 0.98},
    windowBorder = {0.45, 0.36, 0.22, 0.9},
    control = {0.16, 0.125, 0.08, 0.94},
    hover = {0.24, 0.19, 0.12, 0.96},
    selected = {0.28, 0.22, 0.10, 0.96},
    accent = {0.92, 0.75, 0.28, 1},
    accentDark = {0.36, 0.28, 0.10, 0.95},
    cardBg = {0.07, 0.06, 0.05, 0.8},
    cardHead = {0.13, 0.1, 0.07, 0.92},
    cardBorder = {0.44, 0.36, 0.22, 0.78},
    rowEven = {0.1, 0.085, 0.065, 0.45},
    rowOdd = {0.055, 0.045, 0.035, 0.35},
    rowHover = {1, 0.82, 0.3, 0.12},
    pillBg = {0.16, 0.125, 0.08, 0.94},
    pillBorder = {0.5, 0.4, 0.24, 0.85},
    scrollThumb = {0.96, 0.86, 0.56, 1},
    text = {0.95, 0.92, 0.85, 1},
    title = {1, 0.82, 0, 1},
    muted = {0.7, 0.65, 0.54, 1},
}

function Theme:GetDesignKey(designOverride)
    local key = designOverride or (NextInSlot.GetDesign and NextInSlot:GetDesign()) or NextInSlot:GetSetting("DESIGN", "forever")
    if NextInSlot.UI and NextInSlot.UI.PALETTES and NextInSlot.UI.PALETTES[key] then return key end
    return "forever"
end

function Theme:GetDesignChoices()
    if NextInSlot.GetUIDesignChoices then return NextInSlot:GetUIDesignChoices() end
    return {
        {value = "forever", label = "LID_DESIGNFOREVER"},
        {value = "modern", label = "LID_DESIGNMODERN"},
        {value = "materialdark", label = "LID_DESIGNMATERIALDARK"},
        {value = "materiallight", label = "LID_DESIGNMATERIALLIGHT"},
    }
end

function Theme:GetDesignLabel(designKey)
    for _, choice in ipairs(self:GetDesignChoices()) do
        if choice.value == designKey then
            return NextInSlot:TryTrans(choice.label)
        end
    end

    return tostring(designKey or "")
end

function Theme:GetPalette(designOverride)
    local key = self:GetDesignKey(designOverride)
    local raw = NextInSlot.GetUIPalette and NextInSlot:GetUIPalette(key) or FALLBACK_PALETTE
    local isNative = raw.native == true
    local p = {
        key = key,
        isBlizzard = isNative,
        native = isNative,
        light = raw.light == true,
        window = raw.windowBg or FALLBACK_PALETTE.windowBg,
        panel = raw.cardBg or raw.navBg or FALLBACK_PALETTE.cardBg,
        inset = raw.drawerBg or raw.windowBg or FALLBACK_PALETTE.cardBg,
        control = raw.control or raw.pillBg or FALLBACK_PALETTE.control,
        hover = raw.hover or raw.rowHover or FALLBACK_PALETTE.hover,
        selected = raw.selected or raw.cardSelected or raw.accentSoft or FALLBACK_PALETTE.selected,
        rowA = raw.rowOdd or FALLBACK_PALETTE.rowOdd,
        rowB = raw.rowEven or FALLBACK_PALETTE.rowEven,
        rowHover = raw.rowHover or raw.hover or FALLBACK_PALETTE.rowHover,
        border = raw.cardBorder or raw.windowBorder or FALLBACK_PALETTE.cardBorder,
        edge = raw.windowBorder or raw.cardBorder or FALLBACK_PALETTE.windowBorder,
        accent = raw.accent or FALLBACK_PALETTE.accent,
        accentDark = raw.accentDark or raw.cardSelected or FALLBACK_PALETTE.accentDark,
        title = raw.title or raw.labelText or FALLBACK_PALETTE.title,
        text = raw.text or FALLBACK_PALETTE.text,
        muted = raw.muted or FALLBACK_PALETTE.muted,
        thumb = raw.scrollThumb or raw.thumb or FALLBACK_PALETTE.scrollThumb,
        upgrade = raw.light and {0.06, 0.48, 0.42, 1.0} or self.SEMANTIC.upgrade,
        downgrade = raw.light and {0.72, 0.14, 0.14, 1.0} or self.SEMANTIC.downgrade,
        equipped = raw.light and {0.08, 0.34, 0.68, 1.0} or self.SEMANTIC.equipped,
        bis = self.SEMANTIC.bis,
    }
    return p
end

function Theme:RegisterListener(fn)
    if type(fn) == "function" then table.insert(self.listeners, fn) end
end

function Theme:Refresh(design)
    for _, fn in ipairs(self.listeners) do
        local ok, err = pcall(fn, design or self:GetDesignKey())
        if not ok and geterrorhandler then geterrorhandler()(err) end
    end
end

function Theme:EnsureBackdrop(frame)
    if frame.SetBackdrop == nil and BackdropTemplateMixin then
        Mixin(frame, BackdropTemplateMixin)
    end

    return frame.SetBackdrop ~= nil
end

local function EnsureRound(frame, radius, withBorder)
    local ui = NextInSlot.UI
    if not ui or not ui.CreateRoundShape then return nil end
    if frame.nisRound == nil then
        local r = radius or 6
        local rec = {}
        if withBorder then
            rec.border = ui:CreateRoundShape(frame, "BACKGROUND", -8, r, frame, 0)
            rec.fill = ui:CreateRoundShape(frame, "BACKGROUND", -7, math.max(2, r - 1), frame, 1)
        else
            rec.fill = ui:CreateRoundShape(frame, "BACKGROUND", -8, r, frame, 0)
        end

        frame.nisRound = rec
    end

    return frame.nisRound
end

function Theme:ApplySurface(frame, role, designOverride, radius)
    local p = self:GetPalette(designOverride)
    local bg = p[role] or p.panel
    local round = EnsureRound(frame, radius or (role == "window" and 8 or 6), role == "window" or role == "panel")
    if p.native then
        if round then
            if round.border then round.border:SetShown(false) end
            if round.fill then round.fill:SetShown(false) end
        end

        if self:EnsureBackdrop(frame) then
            if role == "panel" or role == "window" then
                frame:SetBackdrop(self.BACKDROP_BLIZZ_INSET)
                frame:SetBackdropColor(bg[1], bg[2], bg[3], role == "window" and 0.96 or 0.72)
                frame:SetBackdropBorderColor(0.72, 0.65, 0.50, 0.9)
            else
                frame:SetBackdrop(self.BACKDROP_FLAT)
                frame:SetBackdropColor(bg[1], bg[2], bg[3], bg[4] or 0.85)
                frame:SetBackdropBorderColor(p.border[1], p.border[2], p.border[3], 0.55)
            end
        end

        return
    end

    if self:EnsureBackdrop(frame) then frame:SetBackdrop(nil) end
    if round then
        if round.border then
            round.border:SetShown(true)
            round.border:Paint(role == "window" and p.edge or p.border)
        end

        if round.fill then
            round.fill:SetShown(true)
            round.fill:Paint(bg)
        end
    elseif self:EnsureBackdrop(frame) then
        frame:SetBackdrop(self.BACKDROP_FLAT)
        frame:SetBackdropColor(bg[1], bg[2], bg[3], bg[4] or 1)
        frame:SetBackdropBorderColor(p.border[1], p.border[2], p.border[3], p.border[4] or 1)
    end
end

function Theme:ApplyButton(button, active, designOverride, hovered)
    local p = self:GetPalette(designOverride)
    local round = EnsureRound(button, 5, true)
    local bg = active and p.selected or (hovered and p.hover or p.control)
    local br = active and p.accent or p.border
    if p.native then
        if round then
            if round.border then round.border:SetShown(false) end
            if round.fill then round.fill:SetShown(false) end
        end

        if button.nisBlizzBg then
            button.nisBlizzBg:Show()
            button.nisBlizzBg:SetVertexColor(active and 0.95 or (hovered and 0.85 or 0.62), active and 0.75 or (hovered and 0.72 or 0.52), active and 0.25 or 0.36, 0.9)
        end

        if self:EnsureBackdrop(button) then
            button:SetBackdrop(self.BACKDROP_FLAT)
            button:SetBackdropColor(bg[1], bg[2], bg[3], active and 0.95 or 0.85)
            button:SetBackdropBorderColor(active and 1 or 0.62, active and 0.82 or 0.52, active and 0.18 or 0.30, 0.95)
        end
    else
        if button.nisBlizzBg then button.nisBlizzBg:Hide() end
        if self:EnsureBackdrop(button) then button:SetBackdrop(nil) end
        if round then
            if round.border then
                round.border:SetShown(true)
                round.border:Paint(br)
            end

            if round.fill then
                round.fill:SetShown(true)
                round.fill:Paint(bg)
            end
        elseif self:EnsureBackdrop(button) then
            button:SetBackdrop(self.BACKDROP_FLAT)
            button:SetBackdropColor(bg[1], bg[2], bg[3], bg[4] or 1)
            button:SetBackdropBorderColor(br[1], br[2], br[3], br[4] or 1)
        end
    end

    if button.label then
        local tc = active and (p.light and {1, 1, 1} or p.accent) or p.text
        button.label:SetTextColor(tc[1], tc[2], tc[3], tc[4] or 1)
    end
end
