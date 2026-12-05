local _, private = ...
if private.shouldSkip() then return end

--[[ Lua Globals ]]
-- luacheck: globals next setmetatable

--[[ Core ]]
local Aurora = private.Aurora
local Hook, Skin = Aurora.Hook, Aurora.Skin

-- Template functions and the shared panes live in Skin\shared\PaperDollFrame.lua
-- (D3.1). What differs on Camelot:
--
--  * anchors -- CharacterFrame.Inset / .InsetRight do not exist; the content
--    and side panes are LeftPaneHost / RightPaneHost (T2.0.1).
--  * PaperDollInnerBorder* (nine textures) and CharacterModelFrameBackgroundOverlay
--    are gone -- Camelot's PaperDollFrame.xml replaces the Mainline one outright.
--  * PaperDollSidebarTabs has no DecorLeft/DecorRight.
--
-- NOTHING here is re-anchored. The Mainline skin repositions the slots, the
-- sidebar tabs, the model scene and the level text because Aurora reshapes
-- CharacterFrame.Inset and measures those offsets against it. Camelot keeps
-- Blizzard's own pane geometry, so the same offsets land wrong: a first pass
-- that did re-anchor the sidebar tabs and the model scene pushed the tabs
-- clean outside the panel. Skin in place; revisit positioning only with the
-- panel in front of you.

--[[ Equipment manager (B346) ]]
-- Camelot's pane, its rows and New Set button carry art retail does not, and
-- GearManagerPopupFrame (the icon picker) had no skin call. None of these is
-- a secure frame; the rows are pooled by the pane's ScrollBox, so each one is
-- skinned once, marked in the weak table below, and nothing is re-anchored.
local skinnedSetButtons = setmetatable({}, { __mode = "k" })
local callbackOwner = {}

-- Unnamed, keyless Camelot textures, matched by atlas. Blizzard sets these
-- once in XML and never re-atlases them.
local CLEARED_ATLASES = {
    ["UI-Character-Info-ScrollLine"] = true,        -- pane, under the list
    ["UI-Character-Info-OutfitCard"] = true,        -- row card
    ["UI-Character-Info-OutfitIcon-Frame"] = true,  -- row icon frame
}

local function ClearAtlasRegions(frame)
    for _, region in next, {frame:GetRegions()} do
        if region:IsObjectType("Texture") then
            local atlas = region:GetAtlas()
            if atlas and CLEARED_ATLASES[atlas] then
                region:SetTexture("")
            end
        end
    end
end

local function SkinGearSetButton(button)
    if not button or skinnedSetButtons[button] then return end
    skinnedSetButtons[button] = true

    ClearAtlasRegions(button)
    -- HighlightBar and SelectedBar flat, the icon cropped. Blizzard only
    -- shows and hides the bars and only sets the icon's texture.
    Skin.GearSetButtonTemplate(button)
end

local function OnAcquiredSetButton(_, button)
    SkinGearSetButton(button)
end

local function SkinEquipmentManager()
    local pane = _G.PaperDollFrame.EquipmentManagerPane
    if pane then
        -- The common-insideframe plate, as on the title pane (shared skin).
        if pane.Border then
            pane.Border:SetAlpha(0)
        end
        ClearAtlasRegions(pane)

        -- PaperDollTertiaryButtonTemplate: its only art is StateTexture, which
        -- OnButtonStateChanged re-atlases but never shows again once hidden.
        local newSet = pane.NewSet
        if newSet then
            if newSet.StateTexture then
                newSet.StateTexture:Hide()
            end
            Skin.FrameTypeButton(newSet)
        end

        local scrollBox = pane.ScrollBox
        if scrollBox then
            scrollBox:ForEachFrame(SkinGearSetButton)
            _G.ScrollUtil.AddAcquiredFrameCallback(scrollBox, OnAcquiredSetButton, callbackOwner)
        end
    end

    -- Same template as the macro and guild bank icon pickers.
    local popup = _G.GearManagerPopupFrame
    if popup then
        Skin.IconSelectorPopupFrameTemplate(popup)
    end
end

function private.FrameXML.PaperDollFrame()
    _G.hooksecurefunc("PaperDollFrame_SetLevel", Hook.PaperDollFrame_SetLevel)

    local CharacterFrame = _G.CharacterFrame
    local leftPane = CharacterFrame.LeftPaneHost

    -- Class art behind the model, as on retail but bounded by the left pane.
    local bg = CharacterFrame.NineSlice and CharacterFrame.NineSlice:GetBackdropTexture("bg")
    if bg and leftPane then
        local classBG = _G.PaperDollFrame:CreateTexture(nil, "BORDER")
        classBG:SetAtlas("dressingroom-background-" .. private.charClass.token)
        classBG:SetPoint("TOPLEFT", bg)
        classBG:SetPoint("BOTTOM", bg)
        classBG:SetPoint("RIGHT", leftPane, 4, 0)

        local settings = private.CLASS_BACKGROUND_SETTINGS[private.charClass.token]
            or private.CLASS_BACKGROUND_SETTINGS["DEFAULT"]
        classBG:SetDesaturation(settings.desaturation)
        classBG:SetAlpha(settings.alpha)
    end

    local SidebarTabs = _G.PaperDollSidebarTabs
    if SidebarTabs then
        -- Not re-anchored: see the header. Pinning these to RightPaneHost's TOP
        -- put them outside the panel entirely.
        -- Camelot drops the decorative end caps.
        if SidebarTabs.DecorLeft then SidebarTabs.DecorLeft:Hide() end
        if SidebarTabs.DecorRight then SidebarTabs.DecorRight:Hide() end
    end

    private.SharedSkins.PaperDollPanes()
    SkinEquipmentManager()

    -- CharacterModelScene is not re-anchored either. The retail insets
    -- (45/-10, -45/30) are measured against CharacterFrame.Inset; applying them
    -- to the differently proportioned LeftPaneHost just misplaces the model.

    -- Corner art around the model: still present on Camelot.
    for _, corner in next, {"TopLeft", "TopRight", "BotLeft", "BotRight"} do
        local texture = _G["CharacterModelFrameBackground" .. corner]
        if texture then texture:Hide() end
    end

    -- CharacterModelFrameBackgroundOverlay and the nine PaperDollInnerBorder*
    -- textures belong to Mainline\PaperDollFrame.xml, which Camelot excludes.
    if _G.CharacterModelFrameBackgroundOverlay then
        _G.CharacterModelFrameBackgroundOverlay:Hide()
    end

    -- 1.60.1.70291: a tiled stone strip with an inner-top edge above the model,
    -- behind the level text. Static art; the level text stays on its own frame.
    local stripHost = _G.PaperDollFrame.TopBackgroundStripHost
    if stripHost then
        if stripHost.TopBackgroundStrip then stripHost.TopBackgroundStrip:Hide() end
        if stripHost.TopBackgroundStripBottomEdge then stripHost.TopBackgroundStripBottomEdge:Hide() end
    end

    ------------------------------------------------------------------
    -- Equipment slots: skinned in place, not re-anchored (see header).
    ------------------------------------------------------------------
    local EquipmentSlots = {
        "CharacterHeadSlot", "CharacterNeckSlot", "CharacterShoulderSlot", "CharacterBackSlot",
        "CharacterChestSlot", "CharacterShirtSlot", "CharacterTabardSlot", "CharacterWristSlot",
        "CharacterHandsSlot", "CharacterWaistSlot", "CharacterLegsSlot", "CharacterFeetSlot",
        "CharacterFinger0Slot", "CharacterFinger1Slot", "CharacterTrinket0Slot", "CharacterTrinket1Slot",
    }

    local slotsPerSide = 8
    for i = 1, #EquipmentSlots do
        local button = _G[EquipmentSlots[i]]
        if button then
            local isLeftSide = button.IsLeftSide or i <= slotsPerSide
            if isLeftSide then
                Skin.PaperDollItemSlotButtonLeftTemplate(button)
            else
                Skin.PaperDollItemSlotButtonRightTemplate(button)
            end
        end
    end

    -- The bottom row. Camelot restores the classic ranged and ammo slots, which
    -- retail does not have -- hence their absence from the Mainline skin's list.
    -- CharacterAmmoSlot is a bare <ItemButton> with no inherits, so it has no
    -- popoutButton and no RankFrame; both are guarded in the shared template.
    for _, name in next, {
        "CharacterMainHandSlot",
        "CharacterSecondaryHandSlot",
        "CharacterRangedSlot",
        "CharacterAmmoSlot",
    } do
        local button = _G[name]
        if button then
            Skin.PaperDollItemSlotButtonBottomTemplate(button)
        end
    end

    -- Camelot puts a zoom/rotate/reset bar above the model that retail has no
    -- equivalent for on this panel.
    local ModelScene = _G.CharacterModelScene
    if ModelScene and ModelScene.ControlFrame then
        Skin.ModelSceneControlFrameTemplate(ModelScene.ControlFrame)
    end
end
