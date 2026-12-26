local _, private = ...
if private.shouldSkip() then return end

--[[ Lua Globals ]]
-- luacheck: globals next

--[[ Core ]]
local Aurora = private.Aurora
local Skin = Aurora.Skin
local Color, Util = Aurora.Color, Aurora.Util

--[[ New in 12.2.0. Nearly every control here ends in a restricted
    C_TrainingRoom call: the buttons, and each check box, slider and dropdown
    through SetTrainingRoomSettings (HasRestrictions,
    Blizzard_APIDocumentationGenerated/TrainingRoomDocumentation.lua). So the
    taint-safe helpers only: no backdrop or key on Blizzard's frames, and no
    Aurora code in a click.

    The check boxes and sliders stay as they are. They are the flat "minimal"
    set of the Settings window, which Aurora leaves alone there as well. ]]
do --[[ AddOns\Blizzard_TrainingRoom\TrainingRoomSettings.xml ]]
    -- The panel's own background texture becomes the flat frame.
    local function SkinTitanBackground(Frame)
        local r, g, b = Color.frame:GetRGB()
        Frame.TitanBackground:SetColorTexture(r, g, b, Util.GetFrameAlpha())
        Frame.TitanBackground:ClearAllPoints()
        Frame.TitanBackground:SetAllPoints(Frame)
    end

    -- SharedButtonTemplate and SharedGoldRedButtonLargeTemplate. Blizzard sets
    -- the atlas of the three slices again on every state change, but not
    -- their alpha (ThreeSliceButtonTemplate.lua, UpdateButton). Both buttons
    -- sit straight on their panel, where TitanBackground is on BACKGROUND 0,
    -- so the fill goes to sublevel 1.
    local function SkinThreeSliceButton(Button)
        Button.Left:SetAlpha(0)
        Button.Center:SetAlpha(0)
        Button.Right:SetAlpha(0)
        Skin.TaintSafeFrameTypeButton(Button, "panel", 1)
    end

    -- WowStyle1DropdownTemplate, as the loadout dropdown in
    -- Blizzard_PlayerSpells.lua
    local function SkinDropdown(Dropdown)
        Dropdown.Background:SetAlpha(0)
        Dropdown.Arrow:SetAlpha(0)
        local panel = Skin.TaintSafeFrameTypeButton(Dropdown, "panel")
        local arrow = panel:CreateTexture(nil, "ARTWORK")
        arrow:SetTexture([[Interface\AddOns\Aurora\media\arrow-down-active]])
        arrow:SetSize(8, 8)
        arrow:SetPoint("RIGHT", -8, 0)
    end

    function Skin.TrainingRoomSettingsPanel(Frame)
        Skin.TaintSafePortraitFrameTemplate(Frame)
        SkinTitanBackground(Frame)

        SkinDropdown(Frame.EncounterSection.FightStyleDropdown)
        SkinDropdown(Frame.PlayerEffectsSection.BloodlustDropdown)
        Skin.TaintSafeUIPanelButtonTemplate(Frame.PlayerEffectsSection.GrantClassBuffsButton, "panel")
        SkinThreeSliceButton(Frame.StartEncounterButton)
    end

    -- Laid out by the right-hand managed frame container, so its size and
    -- place are not touched.
    function Skin.TrainingRoomEncounterPanel(Frame)
        for _, region in next, {Frame.NineSlice:GetRegions()} do
            region:SetAlpha(0)
        end
        SkinTitanBackground(Frame)
        SkinThreeSliceButton(Frame.ControlButton)
    end
end

function private.AddOns.Blizzard_TrainingRoom()
    Skin.TrainingRoomSettingsPanel(_G.TrainingRoomSettingsPanel)
    Skin.TrainingRoomEncounterPanel(_G.TrainingRoomEncounterPanel)
end
