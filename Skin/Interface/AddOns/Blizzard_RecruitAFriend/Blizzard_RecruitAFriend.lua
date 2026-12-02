local _, private = ...
if private.shouldSkip() then return end

--[[ Lua Globals ]]
-- luacheck: globals

--[[ Core ]]
local Aurora = private.Aurora
local Base = Aurora.Base
local Hook, Skin = Aurora.Hook, Aurora.Skin
local Color, Util = Aurora.Color, Aurora.Util

do --[[ FrameXML\RecruitAFriendFrame.lua ]]
    Hook.RecruitAFriendRewardButtonWithCheckMixin = {}
    function Hook.RecruitAFriendRewardButtonWithCheckMixin:Setup(rewardInfo, tooltipRightAligned)
        if not rewardInfo.claimed and not rewardInfo.canClaim then
            self._auroraBorder:SetColorTexture(_G.SEPIA_COLOR:GetRGBA())
        else
            if rewardInfo.rewardType == _G.Enum.RafRewardType.GameTime then
                self._auroraBorder:SetColorTexture(_G.HEIRLOOM_BLUE_COLOR:GetRGBA())
            else
                self._auroraBorder:SetColorTexture(_G.EPIC_PURPLE_COLOR:GetRGBA())
            end
        end
    end

    Hook.RecruitAFriendRewardButtonWithFanfareMixin = {}
    function Hook.RecruitAFriendRewardButtonWithFanfareMixin:Setup(rewardInfo, tooltipRightAligned)
        if not rewardInfo.claimed and not rewardInfo.canClaim then
            self.IconBorder:SetAtlas("RecruitAFriend_ClaimPane_SepiaRing", true)
        else
            self.IconBorder:SetAtlas("RecruitAFriend_ClaimPane_GoldRing", true)
        end
    end
end

do --[[ FrameXML\RecruitAFriendFrame.xml ]]
    function Skin.RecruitAFriendRewardButtonTemplate(Button)
        Button._auroraBorder = Base.CropIcon(Button.Icon, Button)
        if Button.IconBorder then
            Button.IconBorder:Hide()
            Button._auroraBorder:SetColorTexture(_G.SEPIA_COLOR:GetRGBA())
        end
    end
    function Skin.RecruitAFriendRewardTemplate(Frame)
        Util.Mixin(Frame.Button, Hook.RecruitAFriendRewardButtonWithCheckMixin)
        Skin.RecruitAFriendRewardButtonTemplate(Frame.Button)
        Base.CropIcon(Frame.Button:GetHighlightTexture())
    end
end

function private.FrameXML.RecruitAFriendFrame()
    --------------------------------
    -- RecruitAFriendRewardsFrame --
    --------------------------------
    local RecruitAFriendRewardsFrame = _G.RecruitAFriendRewardsFrame
    RecruitAFriendRewardsFrame.Bracket_TopLeft:Hide()
    RecruitAFriendRewardsFrame.Bracket_TopRight:Hide()
    RecruitAFriendRewardsFrame.Bracket_BottomRight:Hide()
    RecruitAFriendRewardsFrame.Bracket_BottomLeft:Hide()
    --[[ B299: the parchment came back over the old colour texture. Blizzard's
        UpdateBackground sets the atlas on Background again on every Refresh
        (RecruitAFriendFrame.lua:1086-1090, called at :1161; Refresh runs
        from OnShow, :1066-1071, and from UpdateRAFInfo, :400-401; retail
        12.1.7, the same lines on Forever 1.60.1). A region's alpha survives
        SetAtlas, so alpha 0, set once, keeps it out of sight with no hook.
        Not hidden: the reward frames anchor to it (:1138-1142) and the frame
        is a ResizeLayoutFrame. The dark fill comes from the Border below. ]]
    RecruitAFriendRewardsFrame.Background:SetAlpha(0)

    -- Hook.ObjectPoolMixin removed in 11.0.0 (private API).
    -- RecruitAFriendRewardMixin:Setup is called on every Acquire, so hook it
    -- to skin frames on first creation (when _auroraBorder doesn't exist yet).
    _G.hooksecurefunc(_G.RecruitAFriendRewardMixin, "Setup", function(frame)
        if not frame.Button._auroraBorder then
            Skin.RecruitAFriendRewardTemplate(frame)
        end
    end)

    -- B299: the fill, in the frame colour at 0.8 as the recruitment dialog's
    -- border (below). It stays inside the 10-unit offsets: the centre is
    -- anchored between the corner pieces.
    Skin.DialogBorderTranslucentTemplate(RecruitAFriendRewardsFrame.Border)
    RecruitAFriendRewardsFrame.Border:SetBackdropOption("offsets", {
        left = 10,
        right = 10,
        top = 10,
        bottom = 10,
    })
    Skin.UIPanelCloseButton(RecruitAFriendRewardsFrame.CloseButton)


    ------------------------------------
    -- RecruitAFriendRecruitmentFrame --
    ------------------------------------
    local RecruitAFriendRecruitmentFrame = _G.RecruitAFriendRecruitmentFrame
    Skin.DialogBorderTranslucentTemplate(RecruitAFriendRecruitmentFrame.Border)
    Skin.UIPanelCloseButton(RecruitAFriendRecruitmentFrame.CloseButton)
    -- B261 Layer 2 (AT-D28 b, aurora-taint-pass tasks.md 3.2.6.9): Blizzard
    -- sets this button with SetEnabled in its Update
    -- (RecruitAFriendFrame.lua:1618-1631), from UpdateRecruitmentInfo
    -- (:1577) on RAF_INFO_UPDATED (:43, :380-406), with the dialog and the
    -- friends window closed. A FriendsFrameButtonTemplate, a
    -- UIPanelButtonTemplate (Blizzard_FriendsFrame/Mainline/FriendsFrame.xml:123),
    -- declared in XML (RecruitAFriendFrame.xml:319), not pooled. Its panel
    -- shares the dialog's level with the Border (DialogBorderNoCenterTemplate,
    -- useParentLevel), whose fill Aurora draws at BACKGROUND -8, under the
    -- panel's -6; the dialog's own regions are font strings only.
    Skin.TaintSafeUIPanelButtonTemplate(RecruitAFriendRecruitmentFrame.GenerateOrCopyLinkButton, "panel")
    Skin.InputBoxTemplate(RecruitAFriendRecruitmentFrame.EditBox)


    -------------------------
    -- RecruitAFriendFrame --
    -------------------------
    local RecruitAFriendFrame =_G.RecruitAFriendFrame

    local RewardClaiming = RecruitAFriendFrame.RewardClaiming
    RewardClaiming.Background:Hide()
    RewardClaiming.Bracket_TopLeft:Hide()
    RewardClaiming.Bracket_TopRight:Hide()
    RewardClaiming.Bracket_BottomRight:Hide()
    RewardClaiming.Bracket_BottomLeft:Hide()

    local NextRewardButton = RewardClaiming.NextRewardButton
    Skin.RecruitAFriendRewardButtonTemplate(NextRewardButton)
    Util.Mixin(NextRewardButton, Hook.RecruitAFriendRewardButtonWithFanfareMixin)
    NextRewardButton:ClearAllPoints()
    NextRewardButton:SetPoint("TOPLEFT", 21, -25)
    NextRewardButton.CircleMask:Hide()
    NextRewardButton.IconBorder:Hide()

    Skin.InsetFrameTemplate(RewardClaiming.Inset)
    --[[ B261 Layer 2 (AT-D28 b, aurora-taint-pass tasks.md 3.2.6.9). Blizzard
        sets this button with SetEnabled in its Update
        (RecruitAFriendFrame.lua:1008-1020), from RewardClaiming's
        UpdateNextReward (:1660-1663) on RAF_INFO_UPDATED (:43, :380-393),
        with the friends window closed. A FriendsFrameButtonTemplate (a
        UIPanelButtonTemplate) with RAFClaimRewardButtonBaseTemplate's
        YellowGlow child, which is left as it is (RecruitAFriendFrame.xml:11-40,
        :667). RewardClaiming, its Inset and the Inset's nine-slice all use
        the parent's level (:686; InsetFrameTemplate is useParentLevel), so
        the panel shares that level with RewardClaiming's regions. Its
        Watermark is on BACKGROUND 1 and Blizzard shows it again on every
        reward update (SetupTextureKitOnRegions, :1657-1662), so the panel's
        fill goes to BACKGROUND 2, the edge to 3: above the watermark and the
        hidden brackets, still under the button. ]]
    local claimPanel = Skin.TaintSafeUIPanelButtonTemplate(RewardClaiming.ClaimOrViewRewardButton, "panel")
    if claimPanel then
        claimPanel:SetBackdropLayer("BACKGROUND", 2)
    end

    Skin.FriendsFrameButtonTemplate(RecruitAFriendFrame.RecruitmentButton)
    local RecruitList = RecruitAFriendFrame.RecruitList
    RecruitList.Header.Background:Hide()
    Skin.InsetFrameTemplate(RecruitList.ScrollFrameInset)
    Skin.WowScrollBoxList(RecruitList.ScrollBox)
    --[[ RecruitList.ScrollBar stays Blizzard's (shape c; AT-D28 b,
        aurora-taint-pass tasks.md 3.2.6.9), as the loot window's bar
        (Mainline/LootFrame.lua, row A5), the chat frames' (A4) and the Group
        Finder search results' (A13). BN_FRIEND_INFO_CHANGED and
        RAF_INFO_UPDATED (RecruitAFriendFrame.lua:43-44, :150-152, :380-386)
        run UpdateRecruitList, whose SetDataProvider (:351) updates the bar,
        and ScrollBarMixin:Update sets both steppers with SetEnabled
        (Blizzard_SharedXML/Shared/Scroll/ScrollBar.lua:238-239), all session
        with the friends window closed. A MinimalScrollBar's steppers and
        thumb redraw their own atlas on every state change
        (Blizzard_SharedXML/Shared/Scroll/MinimalScrollBar.lua:24-26, :47-52),
        so the whole bar, track and thumb included, is left as Blizzard draws
        it. The friends and ignore lists keep Aurora's bar
        (Blizzard_FriendsFrame.lua). ]]

    -- /run RecruitAFriendFrame:ShowSplashScreen()
    local SplashFrame = RecruitAFriendFrame.SplashFrame
    Skin.FriendsFrameButtonTemplate(SplashFrame.OKButton)
    SplashFrame.Background:SetColorTexture(Color.frame.r, Color.frame.g, Color.frame.b, 0.9)
    SplashFrame.PictureFrame:Hide()

    SplashFrame.Bracket_TopLeft:Hide()
    SplashFrame.Bracket_TopRight:Hide()
    SplashFrame.Bracket_BottomRight:Hide()
    SplashFrame.Bracket_BottomLeft:Hide()
    SplashFrame.PictureFrame_Bracket_TopLeft:Hide()
    SplashFrame.PictureFrame_Bracket_TopRight:Hide()
    SplashFrame.PictureFrame_Bracket_BottomRight:Hide()
    SplashFrame.PictureFrame_Bracket_BottomLeft:Hide()
end
