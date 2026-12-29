local _, NextInSlot = ...

NextInSlot.AC_TAB_ID = "NextInSlot"
NextInSlot.AC_SHARED_KEY = "NEXTINSLOT_COMPENDIUM_TAB"

function NextInSlot:IsCompendiumTabEnabled()
    return self:GetSetting("COMPENDIUM_TAB", true) ~= false
end

function NextInSlot:SetCompendiumTabEnabled(enabled, fromShared)
    self:SetSetting("COMPENDIUM_TAB", enabled == true)
    if not fromShared and self.SetSharedSetting then
        self:SetSharedSetting(self.AC_SHARED_KEY, enabled == true)
    end

    if self.CompendiumTabCheckbox and self.CompendiumTabCheckbox.SetChecked then
        self.CompendiumTabCheckbox:SetChecked(enabled == true)
    end

    self:RegisterCompendiumTab()
end

function NextInSlot:RegisterCompendiumTab()
    local api = _G["AzerothCompendiumAPI"]
    if type(api) ~= "table" then return end
    if not self:IsCompendiumTabEnabled() then
        if type(api.UnregisterTab) == "function" then api.UnregisterTab(self.AC_TAB_ID) end
        return
    end

    if type(api.RegisterTab) ~= "function" then return end
    api.RegisterTab(self.AC_TAB_ID, {
        label = function() return NextInSlot:Trans("LID_AC_TAB") end,
        icon = self:GetAddonIcon(),
        insertBefore = "wishlist",
        createPanel = function(host)
            if type(api.AddContentBorder) == "function" then pcall(api.AddContentBorder, host) end
            NextInSlot:CreateBrowserView(host, {
                embedded = true,
                getDesign = function()
                    return NextInSlot.Theme:GetDesignKey()
                end,
            })
        end,
    })
end

if NextInSlot.RegisterSharedSettings then
    NextInSlot:RegisterSharedSettings({
        id = "NEXTINSLOT_AC_TAB",
        keys = {NextInSlot.AC_SHARED_KEY},
        getDB = function() return NEXTINSLOT_DB end,
        get = function(key)
            if key == NextInSlot.AC_SHARED_KEY then return NextInSlot:IsCompendiumTabEnabled() end
            return nil
        end,
        set = function(key, value)
            if key == NextInSlot.AC_SHARED_KEY then NextInSlot:SetSetting("COMPENDIUM_TAB", value == true) end
        end,
        onChange = function(key, value)
            if key == NextInSlot.AC_SHARED_KEY then NextInSlot:SetCompendiumTabEnabled(value ~= false, true) end
        end,
    })
end
