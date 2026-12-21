local _, private = ...
if private.shouldSkip() then return end

--[[ Lua Globals ]]
-- luacheck: globals

--[[ Core ]]
local Aurora = private.Aurora
local Base = Aurora.Base
local Skin = Aurora.Skin
local Color = Aurora.Color

do --[[ AddOns\Blizzard_ProfessionsBook ]]
    function Skin.ProfessionButtonTemplate(CheckButton)
        Base.CropIcon(CheckButton.IconTexture, CheckButton)

        -- Camelot's spell buttons carry a gold Professions-Slot-Frame atlas on
        -- OVERLAY, which would draw over the squared icon.
        if CheckButton.IconBorder then
            CheckButton.IconBorder:Hide()
        end

        -- $parentNameFrame only resolves for a named button. Camelot's
        -- profession cards declare their spell buttons with a parentKey and no
        -- name, so GetName() is nil there and the concat below threw.
        local name = CheckButton:GetName()
        local nameFrame = name and _G[name.."NameFrame"]
        if nameFrame then
            nameFrame:Hide()
        end

        Base.CropIcon(CheckButton:GetPushedTexture())
        Base.CropIcon(CheckButton:GetHighlightTexture())
        Base.CropIcon(CheckButton:GetCheckedTexture())
    end
    -- 12.1.7 moved the book onto parentKeys: the cards, the status bar art and
    -- the icon border lost their globals, and professionName/statusBar/rank
    -- became ProfessionName/StatusBar/Rank.
    function Skin.ProfessionStatusBarTemplate(StatusBar)
        Skin.FrameTypeStatusBar(StatusBar)
        StatusBar:SetStatusBarColor(Color.green:GetRGB())

        StatusBar:SetSize(115, 12)
        StatusBar.rankText:SetPoint("CENTER")

        StatusBar.capLeft:Hide()
        StatusBar.capRight:SetAlpha(0)

        StatusBar.BGLeft:Hide()
        StatusBar.BGMiddle:Hide()
        StatusBar.BGRight:Hide()
    end
    function Skin.PrimaryProfessionTemplate(Frame)
        Frame.ProfessionName:SetPoint("TOPLEFT", Frame.icon, "TOPRIGHT", 12, 0)
        Frame.missingHeader:SetTextColor(Color.white:GetRGB())
        Frame.missingText:SetTextColor(Color.grayLight:GetRGB())
        Frame.IconBorder:Hide()

        Frame.icon:ClearAllPoints()
        Frame.icon:SetPoint("TOPLEFT", 6, -6)
        Frame.icon:SetSize(81, 81)
        Base.CropIcon(Frame.icon, Frame)

        -- The spell buttons are protected, and the book can load in combat (a
        -- profession on an action button), where SetPoint on them is blocked.
        -- They stay where Blizzard puts them. (B404)
        Skin.ProfessionButtonTemplate(Frame.SpellButton2)
        Skin.ProfessionButtonTemplate(Frame.SpellButton1)
        Skin.ProfessionStatusBarTemplate(Frame.StatusBar)
        Frame.StatusBar:ClearAllPoints()
        Frame.StatusBar:SetPoint("BOTTOMLEFT", Frame.icon, "BOTTOMRIGHT", 9, 5)

        Frame.UnlearnButton:ClearAllPoints()
        Frame.UnlearnButton:SetPoint("BOTTOMRIGHT", Frame.icon)
    end
    function Skin.SecondaryProfessionTemplate(Button)
        Skin.ProfessionButtonTemplate(Button.SpellButton1)
        Skin.ProfessionButtonTemplate(Button.SpellButton2)
        Skin.ProfessionStatusBarTemplate(Button.StatusBar)
        Button.StatusBar:SetPoint("BOTTOMLEFT", -10, 5)

        Button.Rank:SetPoint("BOTTOMLEFT", Button.StatusBar, "TOPLEFT", 3, 4)
        Button.missingHeader:SetTextColor(Color.white:GetRGB())
        Button.missingText:SetTextColor(Color.grayLight:GetRGB())
    end
end

function private.AddOns.Blizzard_ProfessionsBook()
    local ProfessionsBookFrame = _G.ProfessionsBookFrame
    -- WoW Forever has no standalone professions book: its TOC marks
    -- Blizzard_ProfessionsBook.xml [ExcludeLoadGameType camelot] and loads a
    -- Camelot\ template set instead, so the frame this whole skin is written
    -- against is never created. Nothing below can run.
    if not ProfessionsBookFrame then return end

    Skin.NineSlicePanelTemplate(ProfessionsBookFrame.NineSlice)
    ProfessionsBookFrame.NineSlice:SetFrameLevel(1)

    -- Give the outer frame a dark-grey background (not pure black)
    if ProfessionsBookFrame.NineSlice.Bg then
        ProfessionsBookFrame.NineSlice.Bg:SetColorTexture(Color.panelBg:GetRGB())
        ProfessionsBookFrame.NineSlice.Bg:SetAllPoints(ProfessionsBookFrame.NineSlice)
        ProfessionsBookFrame.NineSlice.Bg:Show()
    end

    -- Hide portrait but keep the frame background
    if ProfessionsBookFrame.PortraitContainer then
        ProfessionsBookFrame.PortraitContainer:Hide()
    end

    --[[ B261 (3.2.6.4), read from wow-ui-source and wow-ui-source-forever,
        not seen in game. ProfessionsBookFrame is protected: its spell
        buttons are secure (ProfessionButtonTemplate inherits
        SecureFrameTemplate, Blizzard_ProfessionsBook.xml:3), and protection
        passes to their parents. The close button is not protected itself:
        it is ButtonFrameBaseTemplate's $parentCloseButton, a
        UIPanelCloseButtonDefaultAnchors (the frame inherits
        ButtonFrameTemplate, Blizzard_ProfessionsBook.xml:325; Forever :4),
        like the quest frame's, with frameLevel 510
        (Blizzard_SharedXML/Mainline/SharedUIPanelTemplates.xml:134). So
        the Layer 2 panel, drawn by Skin.TaintSafePanelCloseButton, in place
        of the Layer 1 skin that put Aurora's backdrop and keys on it. ]]
    Skin.TaintSafePanelCloseButton(ProfessionsBookFrame.CloseButton)
    _G.ProfessionsBookFrameTutorialButton:Hide()

    -- Hide the left/right parchment page backgrounds. WoW Forever's Camelot
    -- ProfessionsBook templates have no parchment pages to hide.
    for i = 1, 2 do
        local page = _G["ProfessionsBookPage" .. i]
        if page then
            page:Hide()
        end
    end

    -- Dark background for the content area
    local ProfessionsContentFrame = ProfessionsBookFrame.ProfessionsContentFrame
    if ProfessionsContentFrame and not ProfessionsContentFrame._auroraBackground then
        local bg = ProfessionsContentFrame:CreateTexture(nil, "BACKGROUND", nil, -8)
        bg:SetColorTexture(Color.panelBg:GetRGB())
        bg:SetAllPoints(ProfessionsContentFrame)
        ProfessionsContentFrame._auroraBackground = bg
    end

    local ProfessionsBookFrameInset = _G.ProfessionsBookFrameInset
    Skin.NineSlicePanelTemplate(ProfessionsBookFrameInset.NineSlice)
    Skin.PrimaryProfessionTemplate(ProfessionsContentFrame.PrimaryProfession1)
    Skin.PrimaryProfessionTemplate(ProfessionsContentFrame.PrimaryProfession2)
    Skin.SecondaryProfessionTemplate(ProfessionsContentFrame.SecondaryProfession1)
    Skin.SecondaryProfessionTemplate(ProfessionsContentFrame.SecondaryProfession2)
    Skin.SecondaryProfessionTemplate(ProfessionsContentFrame.SecondaryProfession3)
end
