local _, private = ...
if private.shouldSkip() then return end

--[[ Lua Globals ]]
-- luacheck: globals

--[[ Core ]]
local Aurora = private.Aurora
local Hook, Skin = Aurora.Hook, Aurora.Skin
local Util = Aurora.Util

do --[[ FrameXML\LFDFrame.lua ]]
    function Hook.LFDQueueFrameRandomCooldownFrame_Update()
        for i = 1, _G.GetNumSubgroupMembers() do
            local nameLabel = _G["LFDQueueFrameCooldownFrameName"..i]

            -- Class token and name can be secret in combat (WoW 12): secret keys
            -- throw on table index, secret strings throw in SetFormattedText.
            -- When withheld, leave Blizzard's own label untouched.
            local _, classFilename = _G.UnitClass("party"..i)
            if _G.issecretvalue(classFilename) then classFilename = nil end
            local name = _G.GetUnitName("party"..i, true)
            if name and not _G.issecretvalue(name) then
                local classColor = classFilename and _G.CUSTOM_CLASS_COLORS[classFilename] or _G.NORMAL_FONT_COLOR
                nameLabel:SetFormattedText("|cff%.2x%.2x%.2x%s|r", classColor.r * 255, classColor.g * 255, classColor.b * 255, name)
            end
        end
    end
end

do --[[ FrameXML\LFDFrame.xml ]]
    function Skin.LFDRoleButtonTemplate(Button)
        Skin.LFGRoleButtonWithBackgroundAndRewardTemplate(Button)
    end
    function Skin.LFDRoleCheckPopupButtonTemplate(Button)
        Skin.LFGRoleButtonTemplate(Button)
    end
    function Skin.LFDFrameDungeonChoiceTemplate(Button)
        Skin.LFGSpecificChoiceTemplate(Button)
    end
end

--[[ B261 Layer 2 for the party backfill cover's two buttons (tier B row
    pulled forward by AT-D27 b, tasks.md 3.2.6.6). The cover's own skin,
    Skin.LFGBackfillCoverTemplate (Mainline/LFGFrame.lua), puts the Layer 1
    skin on both; it is written out here for this cover, and the shared
    template is not changed (design.md, Layer 2 as built).

    BackfillButton is enabled and disabled in LFDQueueFrameFindGroupButton_Update
    (Blizzard_GroupFinder/Mainline/LFDFrame.lua:679-683), the same update as
    Find Group. NoBackfillButton only hides the cover (Mainline/LFGFrame.xml:1130-1141);
    it is in the same audit row and is converted with it, so the pair matches.
    Both are UIPanelButtonTemplate buttons in XML (LFGFrame.xml:1118, :1130),
    not pooled, not layout frames, nothing protected.

    Their panels sit at the cover's frame level, which keeps a black filter
    at alpha 0.93 over the whole cover on BACKGROUND 0 (LFGFrame.xml:1102-1107).
    The panel's default fill (BACKGROUND -6) would be drawn under it, so the
    fill goes to BACKGROUND 1, the edge to 2: above the filter, still under
    the button. ]]
local function TaintSafeBackfillCover(Frame)
    local name = Frame:GetName()
    for _, suffix in _G.ipairs({"BackfillButton", "NoBackfillButton"}) do
        local Button = _G[name .. suffix]
        if Button then
            local panel = Skin.TaintSafeUIPanelButtonTemplate(Button, "panel")
            if panel then
                panel:SetBackdropLayer("BACKGROUND", 1)
            end
        end
    end
end

function private.FrameXML.LFDFrame()
    _G.hooksecurefunc("LFDQueueFrameRandomCooldownFrame_Update", Hook.LFDQueueFrameRandomCooldownFrame_Update)

    -----------------------
    -- LFDRoleCheckPopup --
    -----------------------
    local LFDRoleCheckPopup = _G.LFDRoleCheckPopup
    Skin.DialogBorderTemplate(LFDRoleCheckPopup.Border)

    _G.LFDRoleCheckPopupRoleButtonTank:SetPoint("LEFT", 33, 0)
    Skin.LFDRoleCheckPopupButtonTemplate(_G.LFDRoleCheckPopupRoleButtonTank)
    Skin.LFDRoleCheckPopupButtonTemplate(_G.LFDRoleCheckPopupRoleButtonHealer)
    Skin.LFDRoleCheckPopupButtonTemplate(_G.LFDRoleCheckPopupRoleButtonDPS)

    --[[ B261 Layer 2 (tier B row pulled forward by AT-D27 b, tasks.md
        3.2.6.6). LFG_ROLE_CHECK_SHOW, which a group leader's queue raises in
        or out of combat, runs LFDRoleCheckPopup_Update and so
        LFDRoleCheckPopup_UpdateAcceptButton: Accept is enabled or disabled
        (Blizzard_GroupFinder/Mainline/LFDFrame.lua:54-59, :809, :877,
        :927-937), then the popup is shown. Decline is never enabled or
        disabled; it is in the same audit row and converted with Accept, so
        the pair matches. Shape "panel": UIPanelButtonTemplate buttons in XML
        (LFDFrame.xml:81, :97), not pooled, not layout frames. The popup's
        Border is a DialogBorderTemplate with useParentLevel
        (Blizzard_SharedXML/Shared/Dialog/DialogTemplates.xml:63), so the
        panels share its level, and Aurora draws the border's fill at
        BACKGROUND -8, under the panel's -6 (the Mists LFG list dialogs,
        Classic/LFGList.lua). ]]
    Skin.TaintSafeUIPanelButtonTemplate(_G.LFDRoleCheckPopupAcceptButton, "panel")
    Skin.TaintSafeUIPanelButtonTemplate(_G.LFDRoleCheckPopupDeclineButton, "panel")
    Util.PositionRelative("BOTTOMLEFT", LFDRoleCheckPopup, "BOTTOMLEFT", 36, 15, 5, "Right", {
        _G.LFDRoleCheckPopupAcceptButton,
        _G.LFDRoleCheckPopupDeclineButton,
    })

    --------------------
    -- LFDParentFrame --
    --------------------
    local LFDParentFrame = _G.LFDParentFrame
    _G.LFDParentFrameRoleBackground:Hide()
    LFDParentFrame.TopTileStreaks:Hide()

    Skin.InsetFrameTemplate(LFDParentFrame.Inset)

    -- LFDQueueFrame --
    local LFDQueueFrame = _G.LFDQueueFrame
    _G.LFDQueueFrameBackground:Hide()

    Skin.LFDRoleButtonTemplate(_G.LFDQueueFrameRoleButtonTank)
    Skin.LFDRoleButtonTemplate(_G.LFDQueueFrameRoleButtonHealer)
    Skin.LFDRoleButtonTemplate(_G.LFDQueueFrameRoleButtonDPS)
    Skin.LFGRoleButtonTemplate(_G.LFDQueueFrameRoleButtonLeader)
    Skin.DropdownButton(_G.LFDQueueFrameTypeDropdown)
    _G.LFDQueueFrameTypeDropdown:ClearAllPoints()
    _G.LFDQueueFrameTypeDropdown:SetPoint("BOTTOMLEFT", LFDQueueFrame, "BOTTOMLEFT", 131, 287)
    _G.LFDQueueFrameTypeDropdown:SetPoint("BOTTOMRIGHT", LFDQueueFrame, "BOTTOMRIGHT", -30, 287)
    Skin.ScrollFrameTemplate(_G.LFDQueueFrameRandomScrollFrame)
    Skin.LFGRewardFrameTemplate(_G.LFDQueueFrameRandomScrollFrameChildFrame)

    Skin.WowScrollBoxList(LFDQueueFrame.Specific.ScrollBox)
    Skin.MinimalScrollBar(LFDQueueFrame.Specific.ScrollBar)

    --[[ B261 Layer 2 (tier B row pulled forward by AT-D27 b, tasks.md
        3.2.6.6; named by the CHECKPOINT T log, tasks.md 4.2 point 5). The
        LFG event frame's handler (Blizzard_GroupFinder/Shared/LFGFrame.lua:154-280;
        one event returns early, :207) ends in LFG_UpdateFindGroupButtons
        (:270, :364-365), with the Group Finder closed and in combat, and so
        LFDQueueFrameFindGroupButton_Update (Mainline/LFDFrame.lua:609-684):
        Find Group enabled or disabled (:611, :639, :648, :651, :654, :674),
        Backfill at :680-682. Shape "panel": a MagicButtonTemplate, a
        UIPanelButtonTemplate (LFDFrame.xml:319), in XML, not pooled, not a
        layout frame; the template's separators are hidden by
        Skin.TaintSafeUIPanelButtonTemplate. It sits under the inset, which
        ends 26 above the frame's bottom (LFDFrame.xml:158-162), so nothing
        of Blizzard's is drawn under its panel. ]]
    Skin.TaintSafeUIPanelButtonTemplate(_G.LFDQueueFrameFindGroupButton, "panel")
    TaintSafeBackfillCover(LFDQueueFrame.PartyBackfill)
    Skin.LFGCooldownCoverTemplate(LFDQueueFrame.CooldownFrame)
end
