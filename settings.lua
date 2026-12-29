local _, NextInSlot = ...

function NextInSlot:InitWhatsNew(showNow)
    local db = self:EnsureDB()
    if type(db.WHATSNEW) ~= "table" then db.WHATSNEW = {} end
    if not self.WhatsNew and self.CreateUIWhatsNew then
        self.WhatsNew = self:CreateUIWhatsNew({
            name = "NextInSlotWhatsNew",
            title = string.format("|T%s:20:20|t NextInSlot", self:GetAddonIcon()),
            db = db.WHATSNEW,
            since = "2026-12-29",
            getSettings = function() return NextInSlot:GetSettingsWindow() end,
        })
    end

    if showNow and self.WhatsNew and self.WhatsNew.ShowIfNew and (not InCombatLockdown or not InCombatLockdown()) then
        self.WhatsNew:ShowIfNew()
    end
end

local function BuildDualSpecChoices()
    local choices = {
        {value = "", label = "LID_DUALSPEC_AUTO"},
    }
    for _, specKey in ipairs(NextInSlot:GetClassSpecs()) do
        table.insert(choices, {value = specKey, label = NextInSlot.SPECS[specKey].label})
    end

    return choices
end

local function BuildWeightSpecChoices()
    local choices = {}
    for _, specKey in ipairs(NextInSlot:GetClassSpecs()) do
        table.insert(choices, {value = specKey, label = NextInSlot.SPECS[specKey].label})
    end

    return choices
end

function NextInSlot:GetSettingsWindow()
    if self.SettingsWindow then return self.SettingsWindow end
    self:InitWhatsNew(false)
    local db, pc = self:EnsureDB()
    local win = self:CreateUIWindow({
        name = "NextInSlotSettings",
        title = string.format("|T%s:20:20|t NextInSlot", self:GetAddonIcon()),
        width = 700,
        height = 540,
        minWidth = 580,
        minHeight = 320,
        navigation = "pages",
        navWidth = 192,
        design = self:GetDesign(),
    })

    self.SettingsWindow = win
    win:SuspendLayout()
    win:AddSearch()
    if win.AddDiscordFooter then win:AddDiscordFooter("https://discord.gg/RQbeDS5svP") end

    win:AddCategory({
        label = "LID_CAT_GENERAL",
        key = "general",
        level = 1,
        navIcon = "Interface\\Icons\\INV_Misc_Gear_01",
        navSection = "LID_NAV_ADDON",
    })
    win:AddAddonGeneralSettings({
        getDB = function() return NEXTINSLOT_DB end,
        mmBtnName = "NextInSlot",
        mmBtnKey = "MMBTN",
        compKey = "ADDONCOMPARTMENT",
        defaultDesign = "forever",
        designAdded = "2026-12-29",
        mmBtnAdded = "2026-12-29",
        compAdded = "2026-12-29",
        whatsNewAdded = "2026-12-29",
    })

    self.CompendiumTabCheckbox = win:AddCheckbox({
        label = "LID_OPT_COMPENDIUM_TAB",
        tooltip = "LID_OPT_COMPENDIUM_TAB_TT",
        added = "2026-12-29",
        value = self:IsCompendiumTabEnabled(),
        func = function(value) self:SetCompendiumTabEnabled(value, false) end,
    })

    win:AddDropdown({
        label = "LID_OPT_MANUAL_DUALSPEC",
        tooltip = "LID_OPT_MANUAL_DUALSPEC_TT",
        added = "2026-12-29",
        value = pc.manualDualSpec or "",
        choices = BuildDualSpecChoices(),
        func = function(value) self:SetManualDualSpec(value) end,
    })

    win:AddCategory({
        label = "LID_CAT_TOOLTIPS",
        key = "tooltips",
        level = 1,
        navIcon = "Interface\\Icons\\INV_Scroll_03",
        navSection = "LID_NAV_DISPLAY",
    })

    local ttEnabled = win:AddCheckbox({
        label = "LID_OPT_TOOLTIP_ENABLED",
        tooltip = "LID_OPT_TOOLTIP_ENABLED_TT",
        added = "2026-12-29",
        value = db.TOOLTIP_ENABLED ~= false,
        func = function(value)
            db.TOOLTIP_ENABLED = value
            win:UpdateDependencies()
        end,
    })

    local function IsTooltipEnabled()
        return db.TOOLTIP_ENABLED ~= false
    end

    local ttDual = win:AddCheckbox({
        label = "LID_OPT_TOOLTIP_DUALSPEC",
        tooltip = "LID_OPT_TOOLTIP_DUALSPEC_TT",
        added = "2026-12-29",
        value = db.TOOLTIP_DUALSPEC ~= false,
        func = function(value) db.TOOLTIP_DUALSPEC = value end,
    })
    win:AddDependency(ttDual, IsTooltipEnabled)
    win:AddRequirement(ttDual, ttEnabled)

    local ttAll = win:AddCheckbox({
        label = "LID_OPT_TOOLTIP_ALLSPECS",
        tooltip = "LID_OPT_TOOLTIP_ALLSPECS_TT",
        added = "2026-12-29",
        value = db.TOOLTIP_ALLSPECS == true,
        func = function(value) db.TOOLTIP_ALLSPECS = value end,
    })
    win:AddDependency(ttAll, IsTooltipEnabled)
    win:AddRequirement(ttAll, ttEnabled)

    local ttScore = win:AddCheckbox({
        label = "LID_OPT_TOOLTIP_SCORE",
        tooltip = "LID_OPT_TOOLTIP_SCORE_TT",
        added = "2026-12-29",
        value = db.TOOLTIP_SCORE ~= false,
        func = function(value) db.TOOLTIP_SCORE = value end,
    })
    win:AddDependency(ttScore, IsTooltipEnabled)
    win:AddRequirement(ttScore, ttEnabled)

    local ttSrc = win:AddCheckbox({
        label = "LID_OPT_TOOLTIP_SOURCE",
        tooltip = "LID_OPT_TOOLTIP_SOURCE_TT",
        added = "2026-12-29",
        value = db.TOOLTIP_SOURCE ~= false,
        func = function(value) db.TOOLTIP_SOURCE = value end,
    })
    win:AddDependency(ttSrc, IsTooltipEnabled)
    win:AddRequirement(ttSrc, ttEnabled)

    local ttTags = win:AddCheckbox({
        label = "LID_OPT_TOOLTIP_TAGS",
        tooltip = "LID_OPT_TOOLTIP_TAGS_TT",
        added = "2026-12-29",
        value = db.TOOLTIP_TAGS ~= false,
        func = function(value) db.TOOLTIP_TAGS = value end,
    })
    win:AddDependency(ttTags, IsTooltipEnabled)
    win:AddRequirement(ttTags, ttEnabled)

    win:AddCategory({
        label = "LID_CAT_GROUPLOOT",
        key = "grouploot",
        level = 1,
        navIcon = "Interface\\Icons\\INV_Misc_Dice_01",
        navSection = "LID_NAV_DISPLAY",
    })

    win:AddCheckbox({
        label = "LID_OPT_ITEM_OVERLAYS",
        tooltip = "LID_OPT_ITEM_OVERLAYS_TT",
        added = "2026-12-29",
        value = db.ITEM_OVERLAYS ~= false,
        func = function(value)
            db.ITEM_OVERLAYS = value
            NextInSlot:NotifyChange("overlays", value)
        end,
    })

    win:AddDropdown({
        label = "LID_OPT_GROUPLOOT_DESIGN",
        tooltip = "LID_OPT_GROUPLOOT_DESIGN_TT",
        added = "2026-12-29",
        value = db.GROUPLOOT_DESIGN or "default",
        choices = {
            {value = "default", label = "LID_GROUPLOOT_DESIGN_DEFAULT"},
            {value = "modern", label = "LID_DESIGNMODERN"},
            {value = "materialdark", label = "LID_DESIGNMATERIALDARK"},
            {value = "materiallight", label = "LID_DESIGNMATERIALLIGHT"},
        },
        func = function(value)
            db.GROUPLOOT_DESIGN = value
            NextInSlot:NotifyChange("grouploot", value)
        end,
    })

    win:AddCheckbox({
        label = "LID_OPT_GROUPLOOT_VOTES",
        tooltip = "LID_OPT_GROUPLOOT_VOTES_TT",
        added = "2026-12-29",
        value = db.GROUPLOOT_VOTES ~= false,
        func = function(value)
            db.GROUPLOOT_VOTES = value
            NextInSlot:NotifyChange("grouploot", value)
        end,
    })

    if win.AddActionRow then
        win:AddActionRow({
            buttons = {
                {
                    label = "LID_OPT_GROUPLOOT_TEST",
                    tooltip = "LID_OPT_GROUPLOOT_TEST_TT",
                    func = function()
                        if NextInSlot.ToggleGroupLootPreview then
                            NextInSlot:ToggleGroupLootPreview()
                        end
                    end,
                },
            },
        })
    end

    win:AddCategory({
        label = "LID_CAT_WEIGHTS",
        key = "weights",
        level = 1,
        navIcon = "Interface\\Icons\\Trade_Engineering",
        navSection = "LID_NAV_SCORING",
    })

    local editSpec = self:GetActiveSpecKey()
    local weightBoxes = {}

    local function SyncWeightBoxes()
        local weights = NextInSlot:GetSpecWeights(editSpec)
        for statKey, box in pairs(weightBoxes) do
            local val = weights[statKey] or 0
            if box.SetValue then
                box:SetValue(tostring(val))
            elseif box.editbox and box.editbox.SetText then
                box.editbox:SetText(tostring(val))
            end
        end
    end

    win:AddDropdown({
        label = "LID_OPT_WEIGHT_SPEC",
        added = "2026-12-29",
        value = editSpec,
        choices = BuildWeightSpecChoices(),
        func = function(value)
            editSpec = value
            SyncWeightBoxes()
        end,
    })

    if win.AddActionRow then
        win:AddActionRow({
            buttons = {
                {
                    label = "LID_OPT_RESET_WEIGHTS",
                    tooltip = "LID_OPT_RESET_WEIGHTS_TT",
                    func = function()
                        NextInSlot:ResetSpecWeights(editSpec)
                        SyncWeightBoxes()
                    end,
                },
                {
                    label = "LID_OPT_RESET_ALL_WEIGHTS",
                    tooltip = "LID_OPT_RESET_ALL_WEIGHTS_TT",
                    func = function()
                        NextInSlot:ResetSpecWeights(nil)
                        SyncWeightBoxes()
                    end,
                },
            },
        })
    end

    local coreStats = {"dps", "str", "agi", "sta", "int", "spi", "ap", "crit", "hit", "haste", "exp", "sp", "heal", "scrit", "sphit", "shaste", "mp5", "armor", "def", "dodge", "parry", "block", "bv"}
    for _, statKey in ipairs(coreStats) do
        local weights = self:GetSpecWeights(editSpec)
        local box = win:AddEditbox({
            label = self.STAT_LABELS[statKey] or statKey,
            added = "2026-12-29",
            value = tostring(weights[statKey] or 0),
            func = function(val)
                local clean = tostring(val or ""):gsub(",", ".")
                local num = tonumber(clean)
                if num ~= nil then
                    NextInSlot:SetSpecStatWeight(editSpec, statKey, num)
                end
            end,
        })
        weightBoxes[statKey] = box
    end

    win:UpdateDependencies()
    win:ResumeLayout()
    return win
end

function NextInSlot:OpenSettings()
    local win = self:GetSettingsWindow()
    if win then win:Show() end
end
