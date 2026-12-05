local _, private = ...
if private.shouldSkip() then return end

--[[ Lua Globals ]]
-- luacheck: globals _G

--[[ Core ]]
local Aurora = private.Aurora
local Base = Aurora.Base
local Skin = Aurora.Skin

-- The spell buttons are pooled (ManagedLayoutFrameMixin:SetContents releases
-- and re-acquires them) and they cast, so each one is skinned once and in
-- place: no keys on the button, no geometry, no regions created on it. The
-- "skinned" mark lives here, weak-keyed.
local skinned = setmetatable({}, {__mode = "k"})

--do --[[ FrameXML\ZoneAbility.lua ]]
--end

do --[[ FrameXML\ZoneAbility.xml ]]
    function Skin.ZoneAbilityFrameTemplate(Frame)
        Frame.Style:Hide()
    end
    function Skin.ZoneAbilityFrameSpellButtonTemplate(Button)
        Base.CropIcon(Button.Icon)
        Button.NormalTexture:SetTexture("")
        Base.CropIcon(Button:GetHighlightTexture())
    end
end

local function SkinActiveButtons(container)
    for button in container:EnumerateActive() do
        if not skinned[button] then
            skinned[button] = true
            Skin.ZoneAbilityFrameSpellButtonTemplate(button)
        end
    end
end

function private.FrameXML.ZoneAbility()
    local Frame = _G.ZoneAbilityFrame
    Skin.ZoneAbilityFrameTemplate(Frame)

    -- Buttons made before Aurora loaded (an ability already up at login or
    -- reload: ZoneAbilityFrameMixin:OnLoad fills the container at once).
    local container = Frame.SpellButtonContainer
    SkinActiveButtons(container)

    -- Every later button passes through the container's own fill. The hook is
    -- on the frame, not the mixin, and Acquire is left alone (B167).
    _G.hooksecurefunc(container, "SetContents", SkinActiveButtons)
end
