local _, private = ...
if private.shouldSkip() then return end

local Aurora = private.Aurora
local Base, Hook, Skin = Aurora.Base, Aurora.Hook, Aurora.Skin
local Color, Util = Aurora.Color, Aurora.Util

-- B261 (task 5.3): order frame tabs already skinned, Blizzard's two and any
-- an addon adds. Was `_auroraOrderTabSkinned` on the Blizzard button. The
-- tabs are kept, not pooled; weak keys.
local skinnedTabs = _G.setmetatable({}, {__mode = "k"})

do --[[ AddOns\Blizzard_ProfessionsCustomerOrders.lua ]]
    -- Skin tabs on the customer orders frame and reposition them.
    --
    -- Blizzard ships two tabs (BrowseTab, OrdersTab), but third-party addons
    -- such as Myu's Knowledge Points Tracker insert additional tabs on the
    -- frame. Without an explicit pass here, those tabs render with vanilla
    -- Blizzard sizing (too wide, hit area extending past the frame edge,
    -- mouseover offset). We discover tabs by walking the frame's children
    -- and identifying anything inheriting PanelTabButtonTemplate (detected
    -- via the LeftActive region), so this works for any number of tabs.
    function Skin.ProfessionsCustomerOrdersFrameTabTemplate(Button)
        Skin.PanelTabButtonTemplate(Button)
        -- _auroraTabResize is already set by PanelTabButtonTemplate; mark
        -- the button so we don't re-skin it on subsequent OnShow passes.
        skinnedTabs[Button] = true
    end

    function Hook.ProfessionsCustomerOrdersFrame_RefreshTabs(Frame)
        local tabs = {}
        for _, child in next, { Frame:GetChildren() } do
            -- PanelTabButtonTemplate exposes a LeftActive region; this is a
            -- stable shape-test for "is this a tab" without depending on
            -- frame names.
            if child.LeftActive and child.GetText then
                if not skinnedTabs[child] then
                    Skin.ProfessionsCustomerOrdersFrameTabTemplate(child)
                end
                tabs[#tabs + 1] = child
            end
        end
        if #tabs > 0 then
            Util.PositionRelative("TOPLEFT", Frame, "BOTTOMLEFT", 20, -1, 1, "Right", tabs)
        end
    end

    -- B406: the category rows (ProfessionsCustomerOrdersCategoryButtonTemplate).
    -- Init sets the atlases, sizes and alpha of the three plates again on every
    -- pass, so this runs after each Init and not once per row. Flat, as the
    -- auction house's category list. `Lines` (the tree marker of the third
    -- level) stays.
    function Skin.ProfessionsCustomerOrdersCategoryButtonTemplate(Button)
        Button.NormalTexture:SetAlpha(0)
        Util.SetHighlightColor(Button.SelectedTexture, 0.5)
        Util.SetHighlightColor(Button.HighlightTexture, 0.3)

        -- The gold divider under "Start Recrafting Order"
        Button.SpacerLine:SetColorTexture(Color.gray:GetRGB())
        Button.SpacerLine:SetHeight(1)
    end

    -- The item name cell. The icon sits on this cell, a pooled child of the
    -- row, not on the row itself.
    function Skin.ProfessionsCustomerTableCellItemNameTemplate(Frame)
        Base.CropIcon(Frame.Icon, Frame)
        Frame.IconBorder:SetAlpha(0)
    end

    local function SkinTableRow(row)
        if row.HighlightTexture then
            Util.SetHighlightColor(row.HighlightTexture, 0.3)
        end
    end
    -- Rows and cells are pooled apart, so a row already seen can carry a new
    -- cell: check both on every sweep.
    local function SweepTableRow(row)
        Util.SkinOnce(row, SkinTableRow)
        for _, cell in next, { row:GetChildren() } do
            if cell.Icon and cell.IconBorder then
                Util.SkinOnce(cell, Skin.ProfessionsCustomerTableCellItemNameTemplate)
            end
        end
    end

    -- Column headers (ProfessionsCrafterTableHeaderStringTemplate). `Arrow` is
    -- Blizzard's: it shows the sort direction.
    function Hook.ProfessionsCustomerOrders_SweepHeaders(HeaderContainer)
        for _, header in next, { HeaderContainer:GetChildren() } do
            if header.Left and header.Middle and header.Right then
                Util.SkinOnce(header, Skin.ColumnDisplayButtonShortTemplate)
            end
        end
    end

    -- A list panel: background, inset border, scroll box, scroll bar.
    local function SkinList(Frame)
        Util.HideNineSlice(Frame)
        Frame.Background:SetAlpha(0)
        Skin.WowScrollBoxList(Frame.ScrollBox)
        Skin.MinimalScrollBar(Frame.ScrollBar)
    end

    function Skin.ProfessionsCustomerOrdersRecipeCategoryListTemplate(Frame)
        SkinList(Frame)

        local function OnInitializedFrame(_, button)
            Skin.ProfessionsCustomerOrdersCategoryButtonTemplate(button)
        end
        Frame.ScrollBox:ForEachFrame(Skin.ProfessionsCustomerOrdersCategoryButtonTemplate)
        _G.ScrollUtil.AddInitializedFrameCallback(Frame.ScrollBox, OnInitializedFrame, OnInitializedFrame)
    end

    -- A list with columns (recipes, my orders, current listings). The rows are
    -- swept on OnUpdate, the event a ScrollBox sends when an update is done:
    -- the table builder adds the cells from the same OnInitializedFrame event
    -- we would use, in no fixed order.
    function Skin.ProfessionsCustomerOrdersTableList(Frame)
        SkinList(Frame)
        Hook.ProfessionsCustomerOrders_SweepHeaders(Frame.HeaderContainer)

        local ScrollBox = Frame.ScrollBox
        local function OnUpdate()
            ScrollBox:ForEachFrame(SweepTableRow)
        end
        OnUpdate()
        ScrollBox:RegisterCallback(_G.ScrollBoxListMixin.Event.OnUpdate, OnUpdate, OnUpdate)
    end

    -- ProfessionsButtonTemplate item buttons: reagent slots, quality dialog.
    -- Blizzard_Professions.lua has the skin and hooks the mixin tables, but
    -- only once the crafting window has loaded, and never for buttons made
    -- before that. This window can open first, so its buttons get their own
    -- hooks. With both in place the work is done twice, to the same result.
    local function UpdateSlotQuality(Button, quality)
        Button.IconBorder:Hide()

        local color
        if quality and quality > _G.Enum.ItemQuality.Poor then
            color = _G.BAG_ITEM_QUALITY_COLORS[quality]
        end
        if color then
            Button:SetBackdropBorderColor(color.r, color.g, color.b)
        else
            Button:SetBackdropBorderColor(0, 0, 0)
        end
    end
    local function ClearSlotQuality(Button)
        UpdateSlotQuality(Button)
    end
    local function SkinItemButton(Button)
        Util.SkinOnce(Button, Skin.ProfessionsButtonTemplate)
        _G.hooksecurefunc(Button, "SetSlotQuality", UpdateSlotQuality)
    end

    function Skin.ProfessionsCustomerOrdersReagentSlot(Slot)
        local Button = Slot.Button
        SkinItemButton(Button)
        -- The ring around choice reagents; Blizzard only shows and hides it.
        Button.CropFrame:SetAlpha(0)

        -- Blizzard puts the rounded slot art back on every Init. The green
        -- plus of a required choice is kept (B40).
        _G.hooksecurefunc(Button, "SetModifyingRequired",
            Hook.ProfessionsReagentSlotButtonMixin.SetModifyingRequired)
        -- An emptied slot sends no quality: drop the last reagent's colour.
        _G.hooksecurefunc(Button, "Init", ClearSlotQuality)
        _G.hooksecurefunc(Button, "Clear", ClearSlotQuality)

        Skin.UICheckButtonTemplate(Slot.Checkbox)
    end

    -- ProfessionsRecraftSlotTemplate. The arrows, the glow of the empty slot
    -- and its green plus tell the player what to do and stay Blizzard's.
    function Skin.ProfessionsCustomerOrdersRecraftSlot(Frame)
        Skin.FrameTypeItemButton(Frame.InputSlot)
        Skin.FrameTypeItemButton(Frame.OutputSlot)

        -- Both are shown again on every Init: alpha lasts, Hide does not.
        Frame.InputSlot.BorderTexture:SetAlpha(0)
        Frame.OutputSlot.ItemFrame:SetAlpha(0)
    end

    function Skin.ProfessionsCustomerOrdersQualityDialog(Frame)
        -- The sheet behind the reagents, the frame's only own texture
        Util.HideFrameTextures(Frame)
        Skin.DefaultPanelFlatTemplate(Frame)
        -- It opens on top of the form: nearly opaque, as B395, or the form
        -- shows through.
        Base.SetBackdropColor(Frame.NineSlice, Util.GetTextureKit().backdrop,
            _G.math.max(Util.GetFrameAlpha() or 0, 0.9))

        Skin.UIPanelCloseButtonDefaultAnchors(Frame.ClosePanelButton)
        Skin.UIPanelButtonTemplate(Frame.CancelButton)
        Skin.UIPanelButtonTemplate(Frame.AcceptButton)

        for i = 1, 3 do
            local Container = Frame["Container"..i]
            SkinItemButton(Container.Button)
            -- The template draws its border twice under the same keys, so the
            -- skin reaches only one of the two.
            Util.HideFrameTextures(Container.EditBox)
            Skin.NumericInputSpinnerTemplate(Container.EditBox)
        end
    end
end

function private.AddOns.Blizzard_ProfessionsCustomerOrders()
    local Frame = _G.ProfessionsCustomerOrdersFrame
    if not Frame then return end

    ------------------------------------
    -- Main frame
    ------------------------------------
    Skin.PortraitFrameTemplate(Frame)

    Skin.InsetFrameTemplate(Frame.MoneyFrameInset)
    Skin.ThinGoldEdgeTemplate(Frame.MoneyFrameBorder)
    -- The right end cap has no key; same frame as the auction house's.
    local _, _, _, border = Frame.MoneyFrameBorder:GetRegions()
    border:Hide()

    ------------------------------------
    -- Tabs
    ------------------------------------
    -- Skin Blizzard's known tabs immediately so they look right on first show.
    if Frame.BrowseTab then
        Skin.ProfessionsCustomerOrdersFrameTabTemplate(Frame.BrowseTab)
    end
    if Frame.OrdersTab then
        Skin.ProfessionsCustomerOrdersFrameTabTemplate(Frame.OrdersTab)
    end
    -- Reposition (and pick up any third-party tabs) on first show, and on every
    -- subsequent show in case other addons add or remove tabs at runtime.
    Hook.ProfessionsCustomerOrdersFrame_RefreshTabs(Frame)
    Frame:HookScript("OnShow", Hook.ProfessionsCustomerOrdersFrame_RefreshTabs)

    ------------------------------------
    -- Browse Orders tab
    ------------------------------------
    local BrowseOrders = Frame.BrowseOrders

    -- The star and the dropdown's reset button stay Blizzard's: they show
    -- whether there are favorites, and whether a filter is set.
    local SearchBar = BrowseOrders.SearchBar
    Skin.SquareIconButtonTemplate(SearchBar.FavoritesSearchButton)
    Skin.SearchBoxTemplate(SearchBar.SearchBox)
    Skin.UIPanelButtonTemplate(SearchBar.SearchButton)
    Skin.DropdownButton(SearchBar.FilterDropdown)

    Skin.ProfessionsCustomerOrdersRecipeCategoryListTemplate(BrowseOrders.CategoryList)

    local RecipeList = BrowseOrders.RecipeList
    Skin.ProfessionsCustomerOrdersTableList(RecipeList)
    -- This page builds its headers again on every show and search.
    _G.hooksecurefunc(BrowseOrders, "SetupTable", function()
        Hook.ProfessionsCustomerOrders_SweepHeaders(RecipeList.HeaderContainer)
    end)

    ------------------------------------
    -- My Orders tab
    ------------------------------------
    local MyOrdersPage = Frame.MyOrdersPage
    Skin.RefreshButtonTemplate(MyOrdersPage.RefreshButton)
    Skin.ProfessionsCustomerOrdersTableList(MyOrdersPage.OrderList)

    ------------------------------------
    -- Order Form
    ------------------------------------
    local Form = Frame.Form
    Form.RecipeHeader:SetAlpha(0)
    for _, Panel in next, { Form.LeftPanelBackground, Form.RightPanelBackground } do
        Util.HideNineSlice(Panel)
        Panel.Background:SetAlpha(0)
    end

    Skin.UIPanelButtonTemplate(Form.BackButton)
    Skin.CircularGiantItemButtonTemplate(Form.OutputIcon)
    Skin.ProfessionsCustomerOrdersRecraftSlot(Form.RecraftSlot)

    Skin.DropdownButton(Form.MinimumQuality.Dropdown)
    Skin.DropdownButton(Form.OrderRecipientDropdown)
    Skin.InputBoxTemplate(Form.OrderRecipientTarget)
    Skin.UIMenuButtonStretchTemplate(Form.OrderRecipientDisplay.SocialDropdown)

    Skin.UICheckButtonTemplate(Form.TrackRecipeCheckbox.Checkbox)
    Skin.UICheckButtonTemplate(Form.AllocateBestQualityCheckbox)

    -- Dark grey on the dark window
    Form.ReagentContainer.RecraftInfoText:SetTextColor(Color.grayLight:GetRGB())

    -- On Acquire and not from a sweep after UpdateReagentSlots: the skin
    -- clears the button's art once, and must do so before Blizzard's Init
    -- draws the green plus and sets the quality. It moves and sizes nothing
    -- that Blizzard lays out.
    Util.WrapPoolAcquire(Form.reagentSlotPool, Skin.ProfessionsCustomerOrdersReagentSlot)

    local PaymentContainer = Form.PaymentContainer
    PaymentContainer.NoteEditBox.Border:SetAlpha(0)
    Skin.ScrollingEditBoxTemplate(PaymentContainer.NoteEditBox.ScrollingEditBox)
    Skin.LargeMoneyInputFrameTemplate(PaymentContainer.TipMoneyInputFrame)
    Skin.DropdownButton(PaymentContainer.DurationDropdown)
    Skin.UIPanelButtonTemplate(PaymentContainer.ListOrderButton)
    Skin.UIPanelButtonTemplate(PaymentContainer.CancelOrderButton)

    Skin.ProfessionsCustomerOrdersQualityDialog(Form.QualityDialog)

    -- Current listings, the panel beside the window
    local CurrentListings = Form.CurrentListings
    Skin.DefaultPanelTemplate(CurrentListings)
    CurrentListings.TopTileStreaks:SetTexture("")
    Skin.UIPanelButtonTemplate(CurrentListings.CloseButton)
    Skin.ProfessionsCustomerOrdersTableList(CurrentListings.OrderList)
end
