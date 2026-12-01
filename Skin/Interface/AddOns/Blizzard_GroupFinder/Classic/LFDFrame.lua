local _, private = ...
if private.shouldSkip() then return end

--[[ Core ]]
local Aurora = private.Aurora
local Skin = Aurora.Skin
local Util = Aurora.Util

--[[ Mists (5.5.4) Dungeon Finder pane — MoP shell with retail-modern
    guts: LFDParentFrame (role background art + TopTileStreaks + inset)
    hosting LFDQueueFrame with a WowStyle1 type dropdown, the questpaper
    random-dungeon panel (ScrollFrameTemplate), a WowScrollBoxList
    specific-dungeon list and a MagicButton. Role buttons stay stock —
    their skin chain is Mainline-only (same call as Shared\RaidFinder).
    Evidence: wow-ui-source-classic/Interface/AddOns/Blizzard_GroupFinder/
    Classic/LFDFrame.xml; structural reference: original MoP-era Aurora
    FrameXML/LFDFrame.lua (repo history).
]]

function private.FrameXML.LFDFrame()
    -- role check popup
    local RoleCheckPopup = _G.LFDRoleCheckPopup
    if RoleCheckPopup then
        if RoleCheckPopup.Border then
            Skin.DialogBorderTemplate(RoleCheckPopup.Border)
        end
        --[[ B261 Layer 2 (tier B row pulled forward by AT-D29 b, tasks.md
            3.2.6.10), read from wow-ui-source-classic (Mists 5.5.4).
            LFG_ROLE_CHECK_SHOW, which a leader's queue raises in or out of
            combat, runs LFDRoleCheckPopup_Update and so
            LFDRoleCheckPopup_UpdateAcceptButton: Accept is enabled or
            disabled (Blizzard_GroupFinder/Classic/LFDFrame.lua:29-35, :717,
            :785, :835-845), then the popup is shown. Decline is never
            switched; it goes with Accept so the pair matches, as on retail
            (Mainline/LFDFrame.lua). Shape "panel": UIPanelButtonTemplate
            buttons in XML (Classic/LFDFrame.xml:81, :97), not pooled, not
            layout frames. The Border is a DialogBorderTemplate with
            useParentLevel (Blizzard_SharedXML/Shared/Dialog/DialogTemplates.xml:63,
            :69), so the panels share its level, and Aurora draws its fill
            at BACKGROUND -8, under the panel's -6 (the Mists LFG list
            dialogs, Classic/LFGList.lua). ]]
        if _G.LFDRoleCheckPopupAcceptButton then
            Skin.TaintSafeUIPanelButtonTemplate(_G.LFDRoleCheckPopupAcceptButton, "panel")
        end
        if _G.LFDRoleCheckPopupDeclineButton then
            Skin.TaintSafeUIPanelButtonTemplate(_G.LFDRoleCheckPopupDeclineButton, "panel")
        end
    end

    local LFDParentFrame = _G.LFDParentFrame
    if not LFDParentFrame then return end

    -- blue role background + top tile streaks
    Util.HideFrameTextures(LFDParentFrame, true)
    if LFDParentFrame.Inset then
        Skin.InsetFrameTemplate(LFDParentFrame.Inset)
    end

    local LFDQueueFrame = _G.LFDQueueFrame
    if not LFDQueueFrame then return end

    -- questpaper panel behind the random-dungeon description
    if _G.LFDQueueFrameBackground then
        _G.LFDQueueFrameBackground:SetAlpha(0)
    end

    if LFDQueueFrame.TypeDropdown then
        Skin.DropdownButton(LFDQueueFrame.TypeDropdown)
    end

    --[[ B261 Layer 2 (AT-D29 b, tasks.md 3.2.6.10). The LFG event frame's
        handler ends in LFG_UpdateFindGroupButtons
        (Blizzard_GroupFinder/Shared/LFGFrame.lua:269-270, :364-365), with
        the Group Finder closed and in combat, and so
        LFDQueueFrameFindGroupButton_Update (Classic/LFDFrame.lua:534-598):
        Find Group enabled or disabled (:558, :567, :570, :573, :588). The
        same as retail's row (AT-D27) and next to Find Raid in that call
        (Shared/RaidFinder.lua). Shape "panel", through the Classic
        Skin.TaintSafeUIPanelButtonTemplate with its Mists region sweep: a
        MagicButtonTemplate (Classic/LFDFrame.xml:284), in XML, not pooled.
        It sits under the inset, which ends 26 above the frame's bottom
        (:158-162). The cover's Backfill button (:594-596) is Blizzard's on
        Mists: Aurora has no backfill skin here. ]]
    if _G.LFDQueueFrameFindGroupButton then
        Skin.TaintSafeUIPanelButtonTemplate(_G.LFDQueueFrameFindGroupButton, "panel")
    end

    -- specific-dungeon list (retail-modern scroll pair)
    local Specific = LFDQueueFrame.Specific
    if Specific then
        if Specific.ScrollBox and Skin.WowScrollBoxList then
            Skin.WowScrollBoxList(Specific.ScrollBox)
        end
        if Specific.ScrollBar and Skin.MinimalScrollBar then
            Skin.MinimalScrollBar(Specific.ScrollBar)
        end
    end

    -- random-dungeon reward panel scroll (kept last: structure least
    -- certain; a failure here must not cost the rest of the pane)
    local RandomScroll = _G.LFDQueueFrameRandomScrollFrame
    if RandomScroll and RandomScroll.ScrollBar and Skin.MinimalScrollBar then
        Skin.MinimalScrollBar(RandomScroll.ScrollBar)
    end
end
