local _, private = ...
if private.shouldSkip() then return end

--[[ Lua Globals ]]
-- luacheck: globals

--[[ Core ]]
local Aurora = private.Aurora
local Skin = Aurora.Skin

--[[ B261 Layer 2 (tier A, row A5; AT-D16 a), read from wow-ui-source
    (retail) and wow-ui-source-forever. LootFrameMixin:OnEvent runs Open on
    LOOT_OPENED (Blizzard_UIPanels_Game/Mainline/LootFrame.lua:92-97; Forever
    :127-133), which fills the scroll box (:181; Forever :252), and the
    scroll bar's Update enables or disables both steppers and shows and
    enables the thumb (Blizzard_SharedXML/Shared/Scroll/ScrollBar.lua:238-239,
    :255-256, the same lines on Forever). The same execution then calls
    ShowUIPanel (:198; Forever :270), the secure gate, and ApplySystemAnchor
    (:201; Forever :273) on an Edit Mode system frame. Looting in combat is
    the common case. So nothing of Aurora's may be on the close button, the
    steppers or the thumb, or run on their state.

    Blizzard's ScrollingFlatPanelTemplate is skinned piece by piece here, so
    the close button can take the Layer 2 skin and the scroll bar can stay
    Blizzard's. Aurora has no shared skin for that template any more: the
    old Skin.ScrollingFlatPanelTemplate had no caller and was deleted
    (aurora-taint-pass 6.2). ]]

-- Shape "panel" for ClosePanelButton, drawn by Skin.TaintSafePanelCloseButton
-- (Skin/skin.lua): UIPanelCloseButtonDefaultAnchors
-- (Blizzard_SharedXML/Mainline/SharedUIPanelTemplates.xml:134-157; Forever
-- :134-157, the template at :153 with the Camelot mixin; the button is
-- ScrollingFlatPanelTemplate's, Mainline/ScrollingFlatPanel.xml:14 on Forever), its
-- state textures set in XML only and never re-set by Blizzard's Lua. Its
-- frameLevel is 510 (:134), so its panel at 509 sits far above the
-- frame's own backdrop. The box is the 17x17 the Layer 1 skin drew
-- (Skin.UIPanelCloseButton, offsets 3/4/3/4 of a 24x24 button), placed by
-- moving the panel instead of re-anchoring or resizing the button. On
-- Forever the template's OnLoad makes the button 28x28 at TOPRIGHT 0, 3
-- (Blizzard_SharedXML/Camelot/SharedUIPanelTemplates.lua:1-5), and the
-- function moves the box down by the same 3 for a button with that OnLoad.

function private.FrameXML.LootFrame()
    ---------------
    -- LootFrame --
    ---------------
    local LootFrame = _G.LootFrame
    -- Blizzard's ScrollingFlatPanelTemplate, piece by piece, without the
    -- scroll bar (see the comment above).
    Skin.DefaultPanelFlatTemplate(LootFrame)
    Skin.TaintSafePanelCloseButton(LootFrame.ClosePanelButton)
    Skin.WowScrollBoxList(LootFrame.ScrollBox)
    -- LootFrame.ScrollBar stays Blizzard's (shape c): its steppers and
    -- its thumb redraw their own atlas on every enable, disable, hover
    -- and press (MinimalScrollBarStepperScriptsMixin:OnButtonStateChanged
    -- and MinimalScrollBarThumbScriptsMixin:OnButtonStateChanged,
    -- Blizzard_SharedXML/Shared/Scroll/MinimalScrollBar.lua:24-26,
    -- :47-52, the same lines on Forever), and grey themselves when
    -- disabled (DesaturateIfDisabled, :10, :33).
    LootFrame.NineSlice:SetBackdropOption("offsets", {
        left = 2,
        right = 2,
        top = 2,
        bottom = 2,
    })
end
