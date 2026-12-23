local _, private = ...
if private.shouldSkip() then return end

--[[ Lua Globals ]]
-- luacheck: globals

--[[ Core ]]
local Aurora = private.Aurora
local Base, Skin = Aurora.Base, Aurora.Skin

--[[ AddOns\Blizzard_PersonalResourceDisplay.xml ]]
-- B282: the display is an Edit Mode system, and its updates handle secret
-- health and power values. Nothing here hooks it or writes a key on it; the
-- bars are skinned once and Blizzard colours them from then on.

function private.AddOns.Blizzard_PersonalResourceDisplay()
    local frame = _G.PersonalResourceDisplayFrame
    if not frame then return end

    -- Skin HealthBarsContainer
    local healthContainer = frame.HealthBarsContainer
    if healthContainer then
        -- Strip the NamePlateFullBorderTemplate border
        local border = healthContainer.border
        if border then
            Base.StripBlizzardTextures(border)
        end

        -- Skin the health bar
        if healthContainer.healthBar then
            Skin.TaintSafeFrameTypeStatusBar(healthContainer.healthBar)
        end
    end

    -- Skin PowerBar
    local powerBar = frame.PowerBar
    if powerBar then
        -- Strip the NamePlateSecondaryBarBorderTemplate border
        if powerBar.Border then
            Base.StripBlizzardTextures(powerBar.Border)
        end

        Skin.TaintSafeFrameTypeStatusBar(powerBar)
    end

    -- Skin AlternatePowerBar if present
    local altBar = frame.AlternatePowerBar
    if altBar then
        if altBar.Border then
            Base.StripBlizzardTextures(altBar.Border)
        end

        -- Its UpdateArt sets the fill's atlas again on every power update.
        Skin.TaintSafeFrameTypeStatusBar(altBar, true)
    end
end
