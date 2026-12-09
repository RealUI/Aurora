local _, private = ...
if private.shouldSkip() then
    return
end

--[[ Lua Globals ]]
-- luacheck: globals ipairs

--[[ Core ]]
local Aurora = private.Aurora
local Base = Aurora.Base
local Hook, Skin = Aurora.Hook, Aurora.Skin
local Color, Util = Aurora.Color, Aurora.Util

--[[ Mists (5.5.4) Premade Groups (LFGList) — essentially the retail
    frame (SearchBoxTemplate + WowStyle1 filter/dropdowns, ScrollBox
    lists, smoke CustomBG insets) with classic-only internals: plain
    UIPanelButtonTemplate-based LFGListButtonTemplate instead of
    MagicButtons, texture-array role icons in the data display (retail's
    enumerate hooks would error — skipped), no leaver badges. Adapted
    from the Mainline LFGList skin; retail-only helpers guarded.
    Evidence: wow-ui-source-classic/Interface/AddOns/Blizzard_GroupFinder/
    Classic/LFGList.xml.
]]
do
    --[[ Blizzard_GroupFinder\Classic\LFGList.lua ]]
    local skinnedResults = 1
    function Hook.LFGListSearchPanel_UpdateAutoComplete(self)
        for i = (skinnedResults + 1), #self.AutoCompleteFrame.Results do
            Skin.LFGListSearchAutoCompleteButtonTemplate(self.AutoCompleteFrame.Results[i])
        end
        skinnedResults = #self.AutoCompleteFrame.Results
    end
    local skinnedCategories = 1
    function Hook.LFGListCategorySelection_AddButton(self, btnIndex)
        -- category buttons are created on demand; the retail atlas remap
        -- is skipped (classic category art stays stock inside the crop)
        local button = self.CategoryButtons and self.CategoryButtons[btnIndex]
        if btnIndex > skinnedCategories and button then
            Skin.LFGListCategoryTemplate(button)
            skinnedCategories = btnIndex
        end
    end
    function Hook.LFGListInviteDialog_Show(self, resultID)
        local _, _, _, _, role = _G.C_LFGList.GetApplicationInfo(resultID)
        if role and self.RoleIcon then
            Base.SetTexture(self.RoleIcon, "icon" .. role)
        end
    end
end

do
    --[[ Blizzard_GroupFinder\Classic\LFGList.xml ]]
    function Skin.LFGListSearchAutoCompleteButtonTemplate(Button)
        Button:ClearNormalTexture()
        Button:ClearPushedTexture()

        local highlight = Button:GetHighlightTexture()
        Util.SetHighlightColor(highlight, Color.frame.a)
    end
    function Skin.LFGListButtonTemplate(Button)
        Skin.UIPanelButtonTemplate(Button)
    end
    function Skin.LFGListRoleButtonTemplate(Button)
        Base.SetTexture(Button:GetNormalTexture(), "icon" .. Button.role)
        if Button.CheckButton then
            Skin.UICheckButtonTemplate(Button.CheckButton)
        end
    end
    function Skin.LFGListCategoryTemplate(Button)
        Skin.FrameTypeButton(Button)

        Button.Icon:ClearAllPoints()
        Button.Icon:SetPoint("TOPLEFT", 1, -1)
        Button.Icon:SetPoint("BOTTOMRIGHT", -1, 1)
        Button.Icon:SetTexCoord(0.06006, 0.95495, 0.15625, 0.61458)
        if Button.Cover then
            Button.Cover:Hide()
        end

        local color = Color.highlight
        Button.SelectedTexture:SetColorTexture(color.r, color.g, color.b, Color.frame.a)
        Button.SelectedTexture:SetAllPoints()
    end
    function Skin.LFGListColumnHeaderTemplate(Button)
        if Button.Left then
            Button.Left:Hide()
        end
        if Button.Right then
            Button.Right:Hide()
        end
        if Button.Middle then
            Button.Middle:Hide()
        end
    end
end

local function SkinRefreshButton(RefreshButton)
    if not RefreshButton then
        return
    end
    Skin.FrameTypeButton(RefreshButton)
    RefreshButton:SetBackdropOption(
        "offsets",
        {
            left = 4,
            right = 4,
            top = 5,
            bottom = 5
        }
    )
end

function private.FrameXML.LFGList()
    if _G.LFGListSearchPanel_UpdateAutoComplete then
        _G.hooksecurefunc("LFGListSearchPanel_UpdateAutoComplete", Hook.LFGListSearchPanel_UpdateAutoComplete)
    end
    if _G.LFGListCategorySelection_AddButton then
        _G.hooksecurefunc("LFGListCategorySelection_AddButton", Hook.LFGListCategorySelection_AddButton)
    end

    local LFGListFrame = _G.LFGListFrame
    if not LFGListFrame then
        return
    end

    -- CategorySelection --
    local function SkinCategorySelection()
        local CategorySelection = LFGListFrame.CategorySelection
        if CategorySelection then
            if CategorySelection.Inset then
                Skin.InsetFrameTemplate(CategorySelection.Inset)
                if CategorySelection.Inset.CustomBG then
                    CategorySelection.Inset.CustomBG:Hide()
                end
            end
            if CategorySelection.CategoryButtons and CategorySelection.CategoryButtons[1] then
                CategorySelection.CategoryButtons[1]:SetNormalFontObject(_G.GameFontNormal)
                Skin.LFGListCategoryTemplate(CategorySelection.CategoryButtons[1])
            end
            if CategorySelection.FindGroupButton then
                Skin.LFGListButtonTemplate(CategorySelection.FindGroupButton)
            end
            if CategorySelection.StartGroupButton then
                Skin.LFGListButtonTemplate(CategorySelection.StartGroupButton)
            end
        end
    end
    SkinCategorySelection()

    -- NothingAvailable --
    if LFGListFrame.NothingAvailable and LFGListFrame.NothingAvailable.Inset then
        Skin.InsetFrameTemplate(LFGListFrame.NothingAvailable.Inset)
    end

    -- SearchPanel --
    local function SkinSearchPanel()
        local SearchPanel = LFGListFrame.SearchPanel
        if SearchPanel then
            if SearchPanel.SearchBox then
                Skin.SearchBoxTemplate(SearchPanel.SearchBox)
            end
            if SearchPanel.FilterButton then
                Skin.FilterButton(SearchPanel.FilterButton)
            end

            local AutoCompleteFrame = SearchPanel.AutoCompleteFrame
            if AutoCompleteFrame then
                Skin.FrameTypeFrame(AutoCompleteFrame)
                for _, key in ipairs(
                    {
                        "BottomLeftBorder",
                        "BottomRightBorder",
                        "BottomBorder",
                        "LeftBorder",
                        "RightBorder"
                    }
                ) do
                    if AutoCompleteFrame[key] then
                        AutoCompleteFrame[key]:Hide()
                    end
                end
                if AutoCompleteFrame.Results and AutoCompleteFrame.Results[1] then
                    Skin.LFGListSearchAutoCompleteButtonTemplate(AutoCompleteFrame.Results[1])
                end
            end

            SkinRefreshButton(SearchPanel.RefreshButton)
            if SearchPanel.ResultsInset then
                Skin.InsetFrameTemplate(SearchPanel.ResultsInset)
            end
            --[[ B261 Layer 2 (tier A, row A14; click order), read from
                wow-ui-source-classic (Mists 5.5.4; Blizzard_GroupFinder_Classic.toc:19-20
                loads Classic\LFGList.lua and .xml). One click execution:
                LFGListCategorySelection_StartFindGroup
                (Blizzard_GroupFinder/Classic/LFGList.lua:605) calls
                LFGListSearchPanel_Clear (:608, :2089), whose result list update
                sets the scroll box's data provider (:2214), which updates the
                bar's steppers and thumb, and ends in
                LFGListSearchPanel_UpdateButtonStatus (:2222, :2230): Disable or
                Enable on SignUpButton (:2237-2261) and on
                ScrollBox.StartGroupButton (:2269-2284). The same execution then
                runs LFGListSearchPanel_DoSearch (:613) into C_LFGList.Search
                (:2125), a function with restrictions
                (Blizzard_APIDocumentationGenerated/LFGListInfoDocumentation.lua:433-435).
                So nothing of Aurora's may run on those buttons' state.
                Shape "panel" for both buttons: SignUpButton is an
                LFGListMagicButtonTemplate (Classic/LFGList.xml:1308, :494;
                MagicButtonTemplate, a UIPanelButtonTemplate,
                Blizzard_SharedXML/Classic/SharedUIPanelTemplates.xml:800),
                StartGroupButton an LFGStartGroupButtonTemplate (:1263, :3, a
                UIPanelButtonTemplate) and a direct child of the scroll box, not
                of its scroll target. Declared in XML, not layout frames;
                Blizzard re-sets only the plates
                (Blizzard_SharedXML/SecureUIPanelTemplates.lua:174-209) and, once
                at load, the magic button's separators
                (Classic/SharedUIPanelTemplates.lua:12-108). Text is a font
                string, so the Mists region sweep in
                Skin.TaintSafeUIPanelButtonTemplate takes no art the button
                needs. Neither button nor any ancestor is protected in XML.
                SearchPanel.ScrollBar (:1270) is a MinimalScrollBar: shape c,
                stock, as on retail. Its steppers and thumb redraw their own
                atlas on every state change
                (Blizzard_SharedXML/Shared/Scroll/MinimalScrollBar.lua:24-25,
                :47-51; the bar's Update enables both steppers,
                Shared/Scroll/ScrollBar.lua:222-223). BackButton is only shown
                or hidden on that path (:2289) and keeps the Layer 1 skin. ]]
            if SearchPanel.ScrollBox and Skin.WowScrollBoxList then
                Skin.WowScrollBoxList(SearchPanel.ScrollBox)
                if SearchPanel.ScrollBox.StartGroupButton then
                    Skin.TaintSafeUIPanelButtonTemplate(SearchPanel.ScrollBox.StartGroupButton, "panel")
                end
            end
            if SearchPanel.BackButton then
                Skin.LFGListButtonTemplate(SearchPanel.BackButton)
            end
            -- B332: BackToGroupButton (Classic/LFGList.xml:1299) takes
            -- BackButton's place while the player's own group is listed; the
            -- same path only shows or hides it (:2289-2290), so it takes the
            -- same Layer 1 skin.
            if SearchPanel.BackToGroupButton then
                Skin.LFGListButtonTemplate(SearchPanel.BackToGroupButton)
            end
            if SearchPanel.SignUpButton then
                Skin.TaintSafeUIPanelButtonTemplate(SearchPanel.SignUpButton, "panel")
            end
        end
    end
    SkinSearchPanel()

    -- ApplicationViewer --
    local function SkinApplicationViewer()
        local ApplicationViewer = LFGListFrame.ApplicationViewer
        if ApplicationViewer then
            if ApplicationViewer.InfoBackground then
                -- alpha, not Hide: other elements anchor to this texture
                ApplicationViewer.InfoBackground:SetAlpha(0)
            end
            if ApplicationViewer.AutoAcceptButton then
                Skin.UICheckButtonTemplate(ApplicationViewer.AutoAcceptButton)
            end
            if ApplicationViewer.Inset then
                Skin.InsetFrameTemplate(ApplicationViewer.Inset)
            end
            for _, key in ipairs({"NameColumnHeader", "RoleColumnHeader", "ItemLevelColumnHeader"}) do
                if ApplicationViewer[key] then
                    Skin.LFGListColumnHeaderTemplate(ApplicationViewer[key])
                end
            end
            SkinRefreshButton(ApplicationViewer.RefreshButton)
            if ApplicationViewer.ScrollBox and Skin.WowScrollBoxList then
                Skin.WowScrollBoxList(ApplicationViewer.ScrollBox)
            end
            if ApplicationViewer.ScrollBar and Skin.MinimalScrollBar then
                Skin.MinimalScrollBar(ApplicationViewer.ScrollBar)
            end
            --[[ B261 (3.2.5), read from wow-ui-source-classic (5.5.4), not
                seen in game. RemoveEntryButton's click runs
                C_LFGList.RemoveListing (Classic/LFGList.xml:1548): Layer 2,
                shape "panel" (an LFGListButtonTemplate, a UIPanelButtonTemplate,
                :1540, :482; declared in XML, not pooled, not a layout frame).
                Its panel sits at the stub's level, where nothing of Blizzard's
                is drawn under the button (the Inset ends 26 above the bottom,
                :1436-1442; InfoBackground is at the top and alpha 0). Edit and
                Browse Groups only show panels and keep Layer 1. ]]
            if ApplicationViewer.RemoveEntryButton then
                Skin.TaintSafeUIPanelButtonTemplate(ApplicationViewer.RemoveEntryButton, "panel")
            end
            for _, key in ipairs({"EditButton", "BrowseGroupsButton"}) do
                if ApplicationViewer[key] then
                    Skin.LFGListButtonTemplate(ApplicationViewer[key])
                end
            end
        end
    end
    SkinApplicationViewer()

    -- EntryCreation --
    local function SkinEntryCreation()
        local EntryCreation = LFGListFrame.EntryCreation
        if EntryCreation then
            if EntryCreation.Inset then
                Skin.InsetFrameTemplate(EntryCreation.Inset)
                if EntryCreation.Inset.CustomBG then
                    EntryCreation.Inset.CustomBG:Hide()
                end
            end

            local ActivityFinder = EntryCreation.ActivityFinder
            if ActivityFinder and ActivityFinder.Dialog then
                local Dialog = ActivityFinder.Dialog
                if ActivityFinder.Background then
                    ActivityFinder.Background:SetAlpha(Color.frame.a)
                    ActivityFinder.Background:SetPoint("TOPLEFT")
                    ActivityFinder.Background:SetPoint("BOTTOMRIGHT")
                end
                if Dialog.Bg then
                    Dialog.Bg:Hide()
                end
                if Dialog.Border then
                    Skin.DialogBorderTemplate(Dialog.Border)
                end
                if Dialog.EntryBox then
                    Skin.InputBoxInstructionsTemplate(Dialog.EntryBox)
                end
                if Dialog.ScrollBox and Skin.WowScrollBoxList then
                    Skin.WowScrollBoxList(Dialog.ScrollBox)
                end
                if Dialog.ScrollBar and Skin.MinimalScrollBar then
                    Skin.MinimalScrollBar(Dialog.ScrollBar)
                end
                if Dialog.BorderFrame then
                    Skin.TooltipBackdropTemplate(Dialog.BorderFrame)
                end
                if Dialog.SelectButton then
                    Skin.UIPanelButtonTemplate(Dialog.SelectButton)
                end
                if Dialog.CancelButton then
                    Skin.UIPanelButtonTemplate(Dialog.CancelButton)
                end
            end

            for _, key in ipairs({"GroupDropdown", "ActivityDropdown", "PlayStyleDropdown"}) do
                if EntryCreation[key] then
                    Skin.DropdownButton(EntryCreation[key])
                end
            end
            --[[ B261 Layer 2 (3.2.5; AT-D26 a), read from wow-ui-source-classic
                (5.5.4), not seen in game. ListGroupButton is enabled and
                disabled on every entry update (Classic/LFGList.lua:1100-1102)
                and its click runs C_LFGList.CreateListing (:1004, :1008);
                CancelButton ("Back") only switches panels (:1198-1206). Shape
                "panel", as the search panel's SignUpButton: both are
                LFGListMagicButtonTemplate (Classic/LFGList.xml:1951, :1977), in
                XML, not pooled. Their panels sit at the entry creation's level,
                where nothing of Blizzard's is drawn under them (the Inset ends
                26 above the bottom, :1664-1668; its CustomBG is hidden above).
                ListGroupButton's DisableStateClickButton (:1968-1975) has no
                art and is left alone. Retail leaves the pair Blizzard's
                (Mainline/LFGList.lua); on Mists they are Aurora's by AT-D26. ]]
            if EntryCreation.ListGroupButton then
                Skin.TaintSafeUIPanelButtonTemplate(EntryCreation.ListGroupButton, "panel")
            end
            if EntryCreation.CancelButton then
                Skin.TaintSafeUIPanelButtonTemplate(EntryCreation.CancelButton, "panel")
            end
        end
    end
    SkinEntryCreation()

    -- ApplicationDialog --
    local function SkinDialogs()
        local ApplicationDialog = _G.LFGListApplicationDialog
        if ApplicationDialog then
            if ApplicationDialog.Border then
                Skin.DialogBorderTemplate(ApplicationDialog.Border)
            end
            for _, key in ipairs({"HealerButton", "TankButton", "DamagerButton"}) do
                if ApplicationDialog[key] then
                    Skin.LFGListRoleButtonTemplate(ApplicationDialog[key])
                end
            end
            if ApplicationDialog.Description and Skin.InputScrollFrameTemplate then
                Skin.InputScrollFrameTemplate(ApplicationDialog.Description)
            end
            --[[ B261 (3.2.5): SignUpButton is enabled and disabled by
                LFGListApplicationDialog_UpdateValidState
                (Classic/LFGList.lua:2795-2803) and its click runs
                C_LFGList.ApplyToGroup (:2810). Layer 2, shape "panel" (a
                UIPanelButtonTemplate, Classic/LFGList.xml:951). The dialog's
                Border is a DialogBorderTemplate with useParentLevel
                (Blizzard_SharedXML/Shared/Dialog/DialogTemplates.xml:63, :69),
                so the panel shares its level, and Aurora draws the border's
                fill at BACKGROUND -8 (backdrop.lua:281-283): under the
                panel's -6. ]]
            if ApplicationDialog.SignUpButton then
                Skin.TaintSafeUIPanelButtonTemplate(ApplicationDialog.SignUpButton, "panel")
            end
            if ApplicationDialog.CancelButton then
                Skin.UIPanelButtonTemplate(ApplicationDialog.CancelButton)
            end
        end

        -- InviteDialog --
        local InviteDialog = _G.LFGListInviteDialog
        if InviteDialog then
            if _G.LFGListInviteDialog_Show then
                _G.hooksecurefunc("LFGListInviteDialog_Show", Hook.LFGListInviteDialog_Show)
            end
            if InviteDialog.Border then
                Skin.DialogBorderTemplate(InviteDialog.Border)
            end
            --[[ B261 (3.2.5): AcceptButton's click runs C_LFGList.AcceptInvite
                (LFGListInviteDialog_Accept, Classic/LFGList.lua:2956-2957).
                Layer 2, shape "panel" (a UIPanelButtonTemplate,
                Classic/LFGList.xml:2047); the dialog's border is drawn as the
                application dialog's, under the panel. Decline and Acknowledge
                keep Layer 1. ]]
            if InviteDialog.AcceptButton then
                Skin.TaintSafeUIPanelButtonTemplate(InviteDialog.AcceptButton, "panel")
            end
            for _, key in ipairs({"DeclineButton", "AcknowledgeButton"}) do
                if InviteDialog[key] then
                    Skin.UIPanelButtonTemplate(InviteDialog[key])
                end
            end
        end
    end
    SkinDialogs()
end
