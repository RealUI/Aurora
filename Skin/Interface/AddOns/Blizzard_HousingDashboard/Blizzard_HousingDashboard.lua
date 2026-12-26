local _, private = ...
if private.shouldSkip() then return end

--[[ Lua Globals ]]
-- luacheck: globals select next ipairs pairs string

--[[ Core ]]
local Aurora = private.Aurora
local Base, Hook, Skin = Aurora.Base, Aurora.Hook, Aurora.Skin
local Color, Util = Aurora.Color, Aurora.Util

-- B261 (task 5.1): the background Base.CropIcon makes behind a side tab's
-- icon, keyed by the tab button. Was `_auroraIconBG` on the Blizzard button.
-- The tabs are declared in XML, not pooled.
local iconBackgrounds = _G.setmetatable({}, {__mode = "k"})


-- Helper to hide all decorative textures on a frame by matching atlas names
local decorativeAtlases = {
    ["housing-dashboard-filigree"] = true,
    ["house-upgrade-radial-leaf"] = true,
    ["house-upgrade-radial-windowframe"] = true,
    ["house-upgrade-bg-radial-glow"] = true,
    ["house-upgrade-shadow-corbel"] = true,
    ["housing-dashboard-woodsign"] = true,
    ["housing-dashboard-foliage"] = true,
    ["housing-foliage"] = true,
    ["catalog-corbel"] = true,
    ["house-chest-nav-top-corbels"] = true,
}

local function IsDecorativeAtlas(atlasName)
    if not atlasName then return false end
    for prefix in next, decorativeAtlases do
        if string.find(atlasName, prefix, 1, true) then
            return true
        end
    end
    return false
end

local function HideDecorativeRegions(frame)
    if not frame then return end
    for _, region in pairs({frame:GetRegions()}) do
        if region:IsObjectType("Texture") then
            local atlas = region:GetAtlas()
            if IsDecorativeAtlas(atlas) then
                region:SetAlpha(0)
            end
        end
    end
end

-- Alpha, not Hide: other regions are anchored to some of these.
local function HideRegions(frame, ...)
    for i = 1, select("#", ...) do
        local region = frame[select(i, ...)]
        if region then region:SetAlpha(0) end
    end
end

do --[[ AddOns\Blizzard_HousingDashboard\Blizzard_HousingDashboard.lua ]]
    Hook.HousingDashboardFrameMixin = {}
    function Hook.HousingDashboardFrameMixin:SetTab(activeTab)
        for _, tab in ipairs(self.tabs) do
            local isActive = tab == self.activeTab
            local iconBG = iconBackgrounds[tab.tabButton]
            if iconBG then
                if isActive then
                    iconBG:SetColorTexture(Color.yellow:GetRGB())
                else
                    iconBG:SetColorTexture(Color.black:GetRGB())
                end
            end
        end
    end

    Hook.HousingUpgradeFrameMixin = {}
    function Hook.HousingUpgradeFrameMixin:OnHouseSelected(houseInfoID)
        if self.Background then self.Background:SetAlpha(0) end
        -- Hide anonymous filigree corners and other decorative regions
        HideDecorativeRegions(self)
    end
    -- Reward tiles (taint audit 2026-10-06, B170 follow-up): restyled in place
    -- after Blizzard's SetRewards has filled them, never from the pools'
    -- Acquire (the old post-hooks added backdrops and an icon border to
    -- frames SetRewards went on to fill and anchor).
    function Hook.HousingUpgradeFrameMixin:SetRewards(selectedLevel)
        for frame in self.rewardPoolLarge:EnumerateActive() do
            Skin.HouseUpgradeRewardFrameTemplate(frame)
        end
        for frame in self.rewardPoolSmall:EnumerateActive() do
            Skin.HouseUpgradeRewardFrameTemplate(frame)
        end
    end

    Hook.InitiativesTabMixin = {}
    function Hook.InitiativesTabMixin:RefreshInitiativeTab()
        -- Hide initiative art backgrounds and corners
        if self.InitiativesArt then
            HideDecorativeRegions(self.InitiativesArt)
            if self.InitiativesArt.BorderArt then
                HideDecorativeRegions(self.InitiativesArt.BorderArt)
            end
        end
    end
end

do --[[ AddOns\Blizzard_HousingDashboard\Blizzard_HousingDashboard.xml ]]
    function Skin.HouseUpgradeRewardFrameTemplate(Frame)
        if private.IsSkinned(Frame) then
            return
        end

        private.SetSkinned(Frame, true)

        -- In place only (pool frames): the existing full-size backgrounds
        -- become the flat panels; no backdrop, no new regions.
        if Frame.Background then
            Frame.Background:SetColorTexture(Color.frame.r, Color.frame.g, Color.frame.b, Color.frame.a)
        end

        local PortraitFrame = Frame.PortraitFrame
        if PortraitFrame then
            if PortraitFrame.Background then
                PortraitFrame.Background:SetColorTexture(Color.button:GetRGB())
            end

            if PortraitFrame.Portrait then
                Base.CropIcon(PortraitFrame.Portrait)
            end
        end

        if Frame.ValueIncreaseReward and Frame.ValueIncreaseReward.Divider then
            Frame.ValueIncreaseReward.Divider:SetTexture("")
        end
    end

    function Skin.HousingDashboardSideTabTemplate(TabButton)
        -- 12.1: HousingDashboardSideTabTemplate was deleted; tabs are the
        -- shared LargeSideTabButtonTemplate (SidePanelTabButtonMixin —
        -- Background/Icon/SelectedTexture/TabGlow/HighlightTexture keys).
        if TabButton.Highlight then TabButton.Highlight:SetAlpha(0) end -- pre-12.1
        if TabButton.Background then TabButton.Background:SetAlpha(0) end
        if TabButton.SelectedTexture then
            -- flatten but keep Blizzard's selection show/hide meaningful
            TabButton.SelectedTexture:SetDesaturated(true)
            TabButton.SelectedTexture:SetVertexColor(Color.highlight:GetRGB())
        end

        -- Crop the icon and create the colored border
        local icon = TabButton.Icon
        if icon then
            iconBackgrounds[TabButton] = Base.CropIcon(icon, TabButton)
        end
    end

    -- 12.2.0, the Overview tab. The house tiles are left alone, scroll box
    -- included: their teleport button calls C_Housing.TeleportHome, which is
    -- restricted, and the pictures are what the tiles are for. The showcase
    -- tiles keep their pictures too.
    function Skin.HousingOverviewFrameTemplate(Frame)
        HideRegions(Frame.ShowcaseOverview, "Background")
        Skin.UIPanelButtonTemplate(Frame.ShowcaseOverview.ClaimRewardsButton)
        HideRegions(Frame.HousesOverview, "Background")
        HideRegions(Frame.OverlayFrame, "Divider", "DividerBL", "FiligreeBL", "FiligreeTR")
    end

    -- 12.2.0, the Showcase side tab. The rows of the list keep their
    -- neighborhood pictures.
    function Skin.HousingShowcaseFrameTemplate(Frame)
        HideRegions(Frame.OverviewFrame, "Background", "ButtonBackground")
        Skin.UIPanelButtonTemplate(Frame.OverviewFrame.SubmitButton)

        local ListFrame = Frame.ShowcaseListFrame
        HideRegions(ListFrame, "Background")
        Skin.UIPanelButtonTemplate(ListFrame.SearchButton)
        Skin.UIPanelButtonTemplate(ListFrame.VisitRandomButton)
        Skin.FilterButton(ListFrame.FilterDropdown)
        Skin.SearchBoxTemplate(ListFrame.SearchBox)
        Skin.WowScrollBoxList(ListFrame.ScrollBox)
        Skin.MinimalScrollBar(ListFrame.ScrollBar)

        HideRegions(Frame.OverlayFrame, "BottomFade", "FiligreeTR", "Divider", "DividerBL", "FiligreeTL")
    end

    -- 12.2.0: the visit code window and the two showcase windows. The same
    -- wooden box as the blueprint windows, but with the close button outside
    -- the corner on some.
    local function SkinHousingDialog(Frame)
        Skin.HousingBlueprintBaseFrameTemplate(Frame)
        HideRegions(Frame, "DecorativeFoliage")
        Frame.CloseButton:SetPoint("TOPRIGHT", 1.2, 0)
        if Frame.LoadingCover then -- sized to the hidden background, 10 wider
            Frame.LoadingCover:ClearAllPoints()
            Frame.LoadingCover:SetAllPoints(Frame)
        end
    end
    function Skin.HousingVisitCodeFrame(Frame)
        SkinHousingDialog(Frame)
        Skin.HousingBlueprintShareCodeBox(Frame.VisitCodeBox)
        Skin.UIPanelDynamicResizeButtonTemplate(Frame.VisitButton)
    end
    function Skin.HousingViewShowcaseSubmissionFrame(Frame)
        SkinHousingDialog(Frame)
        -- DeleteButton is a bare trash can icon
        Skin.HousingBlueprintShareCodeBox(Frame.VisitCodeBox)
        Skin.SquareIconButtonTemplate(Frame.ClipboardButton)
        Skin.UIPanelButtonTemplate(Frame.VisitButton)
    end
    function Skin.HousingSubmitShowcaseFrame(Frame)
        SkinHousingDialog(Frame)
        Skin.DropdownButton(Frame.TagDropdown)
        Skin.UIPanelDynamicResizeButtonTemplate(Frame.SubmitButton)
    end
end

function private.AddOns.Blizzard_HousingDashboard()
    ----
    -- Main Frame
    ----
    local HousingDashboardFrame = _G.HousingDashboardFrame

    Skin.PortraitFrameTemplate(HousingDashboardFrame)

    -- Dark flat background
    if HousingDashboardFrame.Bg then
        HousingDashboardFrame.Bg:SetColorTexture(Color.panelBg:GetRGBA())
        HousingDashboardFrame.Bg:SetAllPoints(HousingDashboardFrame.NineSlice)
        HousingDashboardFrame.Bg:Show()
    end

    -- Hook the main mixin
    Util.Mixin(HousingDashboardFrame, Hook.HousingDashboardFrameMixin)

    ----
    -- Side Tab Buttons (right side; 12.1 adds a third CollectionTabButton
    -- and gathers them in the TabButtons parentArray)
    ----
    if HousingDashboardFrame.TabButtons then
        for _, tabButton in ipairs(HousingDashboardFrame.TabButtons) do
            Skin.HousingDashboardSideTabTemplate(tabButton)
        end
    else
        Skin.HousingDashboardSideTabTemplate(HousingDashboardFrame.HouseInfoTabButton)
        Skin.HousingDashboardSideTabTemplate(HousingDashboardFrame.CatalogTabButton)
    end

    ----
    -- HouseInfo Content
    ----
    local HouseInfoContent = HousingDashboardFrame.HouseInfoContent

    -- Dropdown (12.1: moved from HouseInfoContent.HouseDropdown to
    -- HousingDashboardFrame.HouseDropdown.Dropdown, WowStyle1DropdownTemplate)
    if HousingDashboardFrame.HouseDropdown and HousingDashboardFrame.HouseDropdown.Dropdown then
        Skin.DropdownButton(HousingDashboardFrame.HouseDropdown.Dropdown)
    elseif HouseInfoContent.HouseDropdown then
        Skin.WowStyle1ArrowDropdownTemplate(HouseInfoContent.HouseDropdown)
    end

    -- House Finder Button
    if HouseInfoContent.HouseFinderButton then
        Skin.UIPanelButtonTemplate(HouseInfoContent.HouseFinderButton)
    end
    if HouseInfoContent.VisitCodeButton then -- 12.2.0
        Skin.UIPanelButtonTemplate(HouseInfoContent.VisitCodeButton)
    end

    -- No Houses Dashboard
    local NoHousesFrame = HouseInfoContent.DashboardNoHousesFrame
    if NoHousesFrame then
        if NoHousesFrame.Background then NoHousesFrame.Background:SetAlpha(0) end
        if NoHousesFrame.NoHouseButton then
            Skin.UIPanelButtonTemplate(NoHousesFrame.NoHouseButton)
        end
    end

    ----
    -- Inner Content Frame (House Level / Endeavors tabs)
    ----
    local ContentFrame = HouseInfoContent.ContentFrame
    if ContentFrame then
        -- B293: the two top tabs. Initialize makes them the first time the
        -- house list comes in, after this skin has run, and picks one in the
        -- same call. So the hook only starts a timer: nothing of Aurora's
        -- touches a tab inside Blizzard's update. The tab skin keeps its own
        -- record, so later house list updates change nothing.
        if ContentFrame.TabSystem and ContentFrame.Initialize then
            local function SkinTabs()
                for _, tab in ipairs({ContentFrame.TabSystem:GetChildren()}) do
                    if tab.Left and tab.LeftActive then
                        Skin.TaintSafeTabSystemButtonTemplate(tab)
                    end
                end
            end
            _G.hooksecurefunc(ContentFrame, "Initialize", function()
                _G.C_Timer.After(0, SkinTabs)
            end)
            SkinTabs() -- the tabs may be there already
        end

        ----
        -- Overview Frame (12.2.0)
        ----
        if ContentFrame.OverviewFrame then
            Skin.HousingOverviewFrameTemplate(ContentFrame.OverviewFrame)
        end

        ----
        -- Initiatives / Endeavors Frame
        ----
        local InitiativesFrame = ContentFrame.InitiativesFrame
        if InitiativesFrame then
            Util.Mixin(InitiativesFrame, Hook.InitiativesTabMixin)

            -- Hide decorative art
            if InitiativesFrame.InitiativesArt then
                for _, region in pairs({InitiativesFrame.InitiativesArt:GetRegions()}) do
                    if region:IsObjectType("Texture") then
                        region:SetAlpha(0)
                    end
                end
            end

            -- Initiative Set Frame
            local InitiativeSetFrame = InitiativesFrame.InitiativeSetFrame
            if InitiativeSetFrame then
                -- Task list
                if InitiativeSetFrame.InitiativeTasks then
                    local TaskList = InitiativeSetFrame.InitiativeTasks
                    if TaskList.ScrollBox then Skin.WowScrollBoxList(TaskList.ScrollBox) end
                    if TaskList.ScrollBar then Skin.MinimalScrollBar(TaskList.ScrollBar) end
                    -- Hide decorative art: filigree corners, wood signs, foliage
                    HideDecorativeRegions(TaskList)
                    if TaskList.TaskListTitleContainer then
                        HideDecorativeRegions(TaskList.TaskListTitleContainer)
                    end
                end

                -- Activity log
                if InitiativeSetFrame.InitiativeActivity then
                    local ActivityLog = InitiativeSetFrame.InitiativeActivity
                    if ActivityLog.ScrollBox then Skin.WowScrollBoxList(ActivityLog.ScrollBox) end
                    if ActivityLog.ScrollBar then Skin.MinimalScrollBar(ActivityLog.ScrollBar) end
                    -- Hide decorative art: filigree corners, wood signs, foliage
                    HideDecorativeRegions(ActivityLog)
                    if ActivityLog.ActivityLogTitleContainer then
                        HideDecorativeRegions(ActivityLog.ActivityLogTitleContainer)
                    end
                end
            end
        end

        ----
        -- House Upgrade Frame
        ----
        local HouseUpgradeFrame = ContentFrame.HouseUpgradeFrame
        if HouseUpgradeFrame then
            -- Includes the SetRewards post-hook that skins the reward pools
            -- in place (taint audit 2026-10-06).
            Util.Mixin(HouseUpgradeFrame, Hook.HousingUpgradeFrameMixin)

            -- Hide background and all decorative art (filigree corners, etc.)
            if HouseUpgradeFrame.Background then HouseUpgradeFrame.Background:SetAlpha(0) end
            HideDecorativeRegions(HouseUpgradeFrame)

            -- CurrentLevelFrame: hide radial window frame and leaves
            local CurrentLevelFrame = HouseUpgradeFrame.CurrentLevelFrame
            if CurrentLevelFrame then
                local OuterBarFrame = CurrentLevelFrame.HouseBarFrame
                if OuterBarFrame then
                    -- Hide the ornate radial window frame (on outer HouseBarFrame)
                    if OuterBarFrame.frame then OuterBarFrame.frame:SetAlpha(0) end
                    -- Hide decorative leaves (on nested inner HouseBarFrame)
                    local InnerBarFrame = OuterBarFrame.HouseBarFrame
                    if InnerBarFrame then
                        for i = 1, 6 do
                            local leaf = InnerBarFrame["leaf" .. i]
                            if leaf then leaf:SetAlpha(0) end
                        end
                    end
                end
            end

            -- TrackFrame: hide glow and corbels
            local TrackFrame = HouseUpgradeFrame.TrackFrame
            if TrackFrame then
                HideDecorativeRegions(TrackFrame)
            end

            -- Watch Favor Button (checkbox)
            if HouseUpgradeFrame.WatchFavorButton then
                Skin.UICheckButtonTemplate(HouseUpgradeFrame.WatchFavorButton)
            end
        end
    end

    ----
    -- Catalog Content
    ----
    local CatalogContent = HousingDashboardFrame.CatalogContent
    if CatalogContent then
        -- Hide the background
        if CatalogContent.Background then CatalogContent.Background:SetAlpha(0) end

        -- Search box
        if CatalogContent.SearchBox then
            Skin.SearchBoxTemplate(CatalogContent.SearchBox)
        end

        -- Filter button
        if CatalogContent.Filters then
            Skin.FilterButton(CatalogContent.Filters)
        end

        -- Divider
        if CatalogContent.Divider then CatalogContent.Divider:SetAlpha(0) end

        -- Options container (scroll catalog)
        if CatalogContent.OptionsContainer then
            local OptionsContainer = CatalogContent.OptionsContainer
            if OptionsContainer.ScrollBox then Skin.WowScrollBoxList(OptionsContainer.ScrollBox) end
            if OptionsContainer.ScrollBar then Skin.MinimalScrollBar(OptionsContainer.ScrollBar) end
        end

        -- Categories sidebar
        if CatalogContent.Categories then
            local Categories = CatalogContent.Categories
            if Categories.ScrollBox then Skin.WowScrollBoxList(Categories.ScrollBox) end
            if Categories.ScrollBar then Skin.MinimalScrollBar(Categories.ScrollBar) end
            -- Hide decorative corbel and nav background
            if Categories.TopBorder then Categories.TopBorder:SetAlpha(0) end
            if Categories.Background then Categories.Background:SetAlpha(0) end
            if Categories.SubcategoriesDivider then Categories.SubcategoriesDivider:SetAlpha(0) end
        end

        -- Preview frame: hide corner brackets with vines
        if CatalogContent.PreviewFrame then
            local PreviewFrame = CatalogContent.PreviewFrame
            if PreviewFrame.PreviewBackground then PreviewFrame.PreviewBackground:SetAlpha(0) end
            if PreviewFrame.PreviewCornerLeft then PreviewFrame.PreviewCornerLeft:SetAlpha(0) end
            if PreviewFrame.PreviewCornerRight then PreviewFrame.PreviewCornerRight:SetAlpha(0) end
        end
    end

    ----
    -- Collection tab content (12.1 — third side tab; blueprint templates
    -- come from the Blizzard_HousingBlueprint module's Skin.* functions)
    ----
    local CollectionContent = HousingDashboardFrame.CollectionContent
    if CollectionContent then
        if CollectionContent.GearDropdown then
            Skin.DropdownButton(CollectionContent.GearDropdown)
        end
        if CollectionContent.ContentSummary and Skin.HousingBlueprintContentSummaryTemplate then
            Skin.HousingBlueprintContentSummaryTemplate(CollectionContent.ContentSummary)
        end
        if CollectionContent.BlueprintCollection and Skin.HousingBlueprintCollectionTemplate then
            Skin.HousingBlueprintCollectionTemplate(CollectionContent.BlueprintCollection)
        end
        if CollectionContent.Divider then
            CollectionContent.Divider:SetAlpha(0)
        end
        if CollectionContent.Categories then
            local Categories = CollectionContent.Categories
            if Categories.ScrollBox then Skin.WowScrollBoxList(Categories.ScrollBox) end
            if Categories.ScrollBar then Skin.MinimalScrollBar(Categories.ScrollBar) end
            if Categories.TopBorder then Categories.TopBorder:SetAlpha(0) end
            if Categories.Background then Categories.Background:SetAlpha(0) end
        end
    end

    ----
    -- Showcase tab content (12.2.0, the fourth side tab)
    ----
    if HousingDashboardFrame.ShowcaseContent then
        Skin.HousingShowcaseFrameTemplate(HousingDashboardFrame.ShowcaseContent)
    end

    ----
    -- Windows of their own, opened from the dashboard (12.2.0)
    ----
    if _G.HousingVisitCodeFrame then
        Skin.HousingVisitCodeFrame(_G.HousingVisitCodeFrame)
    end
    if _G.HousingViewShowcaseSubmissionFrame then
        Skin.HousingViewShowcaseSubmissionFrame(_G.HousingViewShowcaseSubmissionFrame)
    end
    if _G.HousingSubmitShowcaseFrame then
        Skin.HousingSubmitShowcaseFrame(_G.HousingSubmitShowcaseFrame)
    end
end
