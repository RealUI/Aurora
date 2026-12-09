local _, private = ...
if private.shouldSkip() then return end

--[[ Lua Globals ]]
-- luacheck: globals ipairs

--[[ Core ]]
local Aurora = private.Aurora
local Base, Skin = Aurora.Base, Aurora.Skin
local Color = Aurora.Color

-- Track skinned state in a weak table instead of writing _auroraSkinned
-- directly onto item frames. CooldownViewer items participate in secure
-- cooldown/aura update paths — writing addon values onto the frame taints
-- the execution context and causes ADDON_ACTION_BLOCKED cascades.
local skinnedFrames = _G.setmetatable({}, { __mode = "k" })

-- Remove the XML-applied MaskTexture from an icon texture.
-- CDM items use <MaskTexture> (a separate region object) rather than
-- texture:SetMask(), so we must use RemoveMaskTexture to detach it.
-- Iterates in reverse so removal doesn't shift indices.
local function RemoveIconMask(iconTexture)
    if not iconTexture or not iconTexture.GetNumMaskTextures then return end
    for i = iconTexture:GetNumMaskTextures(), 1, -1 do
        local mask = iconTexture:GetMaskTexture(i)
        if mask then
            iconTexture:RemoveMaskTexture(mask)
            mask:Hide()
        end
    end
end

-- Hide the decorative atlas overlay ring present on all CDM icon items.
-- The overlay has no parentKey in the XML so we locate it by atlas name
-- by iterating the frame's own direct regions.
local CDM_OVERLAY_ATLAS = "UI-HUD-CoolDownManager-IconOverlay"
local function HideIconOverlay(frame)
    for _, region in ipairs({frame:GetRegions()}) do
        if region.GetAtlas and region:GetAtlas() == CDM_OVERLAY_ATLAS then
            region:Hide()
        end
    end
end

-- Resolve the actual icon Texture for an item frame, across all 4 templates.
--   Essential / Utility / BuffIcon  — frame.Icon is the icon Texture directly
--   BuffBar                         — frame.Icon is a child Frame; icon is frame.Icon.Icon
local function GetItemIconTexture(frame)
    local iconFrame = frame.Icon
    if not iconFrame then return nil end
    if iconFrame.Icon then
        return iconFrame.Icon
    elseif iconFrame.SetTexCoord then
        return iconFrame
    end
end

-- Skin a single cooldown item frame. One-time setup only (guarded by
-- skinnedFrames) — see ReapplyIconCrops for the ongoing texcoord maintenance
-- that has to run every time CDM refreshes the spell texture.
local function SkinItemFrame(frame)
    if not frame or skinnedFrames[frame] then return end
    if frame.IsForbidden and frame:IsForbidden() then return end

    -- ── Icon (all item types) ──────────────────────────────────────────────
    local iconFrame = frame.Icon  -- the Frame or Texture referenced by parentKey="Icon"
    local iconTex = GetItemIconTexture(frame)

    if iconTex then
        RemoveIconMask(iconTex)
        Base.CropIcon(iconTex)
    end

    -- Hide the decorative overlay ring.
    -- For Essential/Utility/BuffIcon it lives at item-frame level.
    -- For BuffBar it lives inside the Icon child frame.
    HideIconOverlay(frame)
    if iconFrame and iconFrame ~= iconTex then
        -- iconFrame is the Icon child Frame (BuffBar path) — check its regions too
        HideIconOverlay(iconFrame)

        -- Shrink the icon to leave a small margin inside the bar (3 px each side).
        local h = frame:GetHeight()
        if h > 0 then
            iconFrame:ClearAllPoints()
            iconFrame:SetPoint("LEFT", frame, "LEFT", 0, 0)
            iconFrame:SetSize(h - 12, h - 12)
        end
    end

    -- ── Cooldown swipe ─────────────────────────────────────────────────────
    -- The XML uses a circular swipe texture (UI-HUD-CoolDownManager-Icon-Swipe)
    -- that no longer matches the square cropped icon. Replace with a plain
    -- square swipe so the cooldown overlay covers the full icon area.
    if frame.Cooldown then
        frame.Cooldown:SetSwipeTexture(private.textures.plain)
    end

    -- ── BuffBar status bar ─────────────────────────────────────────────────
    -- The BuffBar item has a StatusBar (frame.Bar) with an atlas-based fill
    -- (orange, UI-HUD-CoolDownManager-Bar), an atlas background (BarBG),
    -- and a decorative pip (Pip). Replace with Aurora flat styling.
    --
    -- We avoid installing hooksecurefunc on bar instances (Skin.FrameTypeStatusBar
    -- would do this) because CDM refreshes bar state from secure cooldown/aura
    -- update paths. A one-time direct replacement at skin time is sufficient
    -- since CDM only calls SetValue to update the fill amount, not the texture.
    if frame.Bar then
        local bar = frame.Bar

        -- Add Aurora backdrop behind the fill.
        Base.SetBackdrop(bar, Color.button, Color.frame.a)

        -- Replace the atlas bar fill with Aurora's plain texture, tinted highlight.
        local barTex = bar:GetStatusBarTexture()
        if barTex then
            barTex:SetTexture(private.textures.plain)
            barTex:SetVertexColor(Color.highlight:GetRGB())
        end

        -- Suppress the atlas background (sits behind the fill at BACKGROUND layer).
        if bar.BarBG then
            bar.BarBG:SetTexture(nil)
            bar.BarBG:Hide()
        end

        -- Hide the decorative position pip at the right edge of the bar.
        if bar.Pip then
            bar.Pip:SetTexture(nil)
            bar.Pip:Hide()
        end
    end

    skinnedFrames[frame] = true
end

-- NOTE (grid gap): Blizzard's default grid gap (RefreshLayout:
-- childXPadding/Y = iconPadding - 4) nets out to ~1px at the RealUI preset
-- padding values, relying on the IconOverlay decorative ring (which we hide,
-- see HideIconOverlay) for breathing room. Aurora used to compensate by
-- writing container.childXPadding/childYPadding from a RefreshLayout
-- post-hook and re-running container:Layout() — DO NOT reintroduce that.
-- GridLayoutFrameMixin reads childXPadding and oldGridSettings in its secure
-- dirty-check/layout paths (Blizzard_SharedXML/LayoutFrame.lua), so
-- addon-written values there taint the whole CooldownViewer execution and
-- every secret-value comparison downstream errors out ("execution tainted
-- by 'RealUI_Skins'", mass errors at raid-end cinematics). The gap is now
-- provided securely via the EditMode "Icon Padding" setting in RealUI's
-- EditModeTemplates.lua presets instead.

-- Skin all current children of a viewer frame.
-- Called at skin-function time (catches pre-existing items) and from OnShow
-- hooks (catches items materialised after the first display).
local function SkinViewerChildren(viewer)
    if not viewer then return end
    for _, child in next, {viewer:GetChildren()} do
        SkinItemFrame(child)
    end
end

-- SetTexture() resets a texture's texcoords to 0,0,1,1, so CDM's own icon
-- refresh (whenever the tracked spell/aura changes) undoes our crop and it
-- needs re-applying. We do NOT hook CDM's RefreshSpellTexture/OnLoad mixin
-- methods for this (previously via Util.Mixin -> hooksecurefunc on the
-- shared item mixins): that runs our code *synchronously inside* Blizzard's
-- own OnLoad/RefreshData dispatch, and WoW's "secret value" protections
-- (cooldown charges, totem state, aura fields) mark the touched item frame
-- as tainted from then on — any later Blizzard-internal secret comparison on
-- that same frame object can fail, even from a completely unrelated event
-- far downstream. This project's own CHANGELOG has hit the identical lesson
-- repeatedly elsewhere (nameplate widgets, MapCanvas, GameTooltip widgets:
-- "writing an addon-owned slot on the mixin taints the execution context").
-- Instead, re-apply the crop unconditionally from an independent ticker,
-- fully decoupled from any Blizzard call chain.
local function ReapplyIconCrops(viewer)
    if not viewer then return end
    for _, child in next, {viewer:GetChildren()} do
        local iconTex = GetItemIconTexture(child)
        if iconTex and iconTex.SetTexCoord then
            pcall(iconTex.SetTexCoord, iconTex, .08, .92, .08, .92)
        end
    end
end

function private.AddOns.Blizzard_CooldownViewer()
    -- Item pools are lazy, so GetChildren() usually returns nothing at load
    -- time; the initial scan plus OnShow hook catch most cases, and the
    -- ticker below catches new items materialising while the viewer stays
    -- shown (OnShow doesn't re-fire for that) and re-crops texture resets.
    local viewers = {
        _G.EssentialCooldownViewer,
        _G.UtilityCooldownViewer,
        _G.BuffIconCooldownViewer,
        _G.BuffBarCooldownViewer,
    }
    for _, viewer in ipairs(viewers) do
        if viewer then
            SkinViewerChildren(viewer)
            viewer:HookScript("OnShow", function(self)
                SkinViewerChildren(self)
            end)
        end
    end

    _G.C_Timer.NewTicker(0.2, function()
        for _, viewer in ipairs(viewers) do
            if viewer then
                SkinViewerChildren(viewer)
                ReapplyIconCrops(viewer)
            end
        end
    end)

    ------------------------------------------------
    -- Skin the CooldownViewerSettings dialog
    -- Inherits ButtonFrameTemplate — use the full template skin so the
    -- NineSlice, TopTileStreaks, Bg, and Inset are all properly handled.
    ------------------------------------------------
    local settings = _G.CooldownViewerSettings
    if settings then
        Skin.ButtonFrameTemplate(settings)
        --[[ B261 Layer 2 (tier A, row A15; click order), read from
            wow-ui-source (retail) and wow-ui-source-forever. A player's own
            edit reaches CooldownViewerLayoutManagerMixin:SetHasPendingChanges
            (Blizzard_CooldownViewer/CooldownViewerSettingsLayoutManager.lua:556-561,
            the same lines on Forever), which fires OnPendingChanges into
            UpdateSaveButtonStates (CooldownViewerSettings.lua:945, :1782-1783;
            Forever :947, :1784-1785): UndoButton:SetEnabled. The next
            statement, NotifyListeners (:561, :823-832), drives every viewer's
            OnCooldownDataChanged (CooldownViewer.lua:2008; Forever :2019) on
            Edit Mode system frames (CooldownViewer.xml:289), with no combat
            guard. The settings window's OnShow sets the button again
            (CooldownViewerSettings.lua:1491; Forever :1493). So nothing of
            Aurora's may run on the button's state.
            Shape "panel": UIPanelButtonNoTooltipTemplate plus UIButtonTemplate
            (CooldownViewerSettings.xml:275, both trees), declared in XML, not
            pooled and not a layout frame. Blizzard re-sets only the plates
            (Blizzard_SharedXML/SecureUIPanelTemplates.lua:44-79). The button
            has no buttonArtKit, so UIButtonMixin sets no state art; its text
            formatter (CooldownViewerSettings.lua:1215; Forever :1217) re-sets
            the text and the button's width on every enable, disable, enter
            and leave (Blizzard_SharedXML/Shared/Button/UIButtonTemplate.lua,
            RunCustomTextFormatter, the same file on Forever), which the
            panel follows: it is anchored to the button, never sized. Neither
            the button nor the window is protected in XML. The window's close
            button stays on Layer 1 through Skin.ButtonFrameTemplate (tier C). ]]
        if settings.UndoButton then
            Skin.TaintSafeUIPanelButtonTemplate(settings.UndoButton, "panel")
        end
    end

    ------------------------------------------------
    -- Skin the layout / import dialogs
    ------------------------------------------------
    local layoutDialog = _G.CooldownViewerLayoutDialog
    if layoutDialog then
        Base.SetBackdrop(layoutDialog, Color.frame)
        if layoutDialog.AcceptButton then Skin.FrameTypeButton(layoutDialog.AcceptButton) end
        if layoutDialog.CancelButton then Skin.FrameTypeButton(layoutDialog.CancelButton) end
        local layoutCB = layoutDialog.CharacterSpecificLayoutCheckButton
        if layoutCB and layoutCB.Button then Skin.FrameTypeCheckButton(layoutCB.Button) end
    end

    local importDialog = _G.CooldownViewerImportLayoutDialog
    if importDialog then
        Base.SetBackdrop(importDialog, Color.frame)
        if importDialog.AcceptButton then Skin.FrameTypeButton(importDialog.AcceptButton) end
        if importDialog.CancelButton then Skin.FrameTypeButton(importDialog.CancelButton) end
        local importCB = importDialog.CharacterSpecificLayoutCheckButton
        if importCB and importCB.Button then Skin.FrameTypeCheckButton(importCB.Button) end
    end

    ------------------------------------------------
    -- 12.1: settings side tabs, group-buff filter tab, edit-alert dialogs
    ------------------------------------------------
    if settings and settings.TabButtons then
        -- B286: CooldownViewerSettingsTabTemplate inherits
        -- LargeSideTabButtonTemplate (CooldownViewerSettings.xml:139, both
        -- trees), so Aurora's own skin for it, in place of the inline half
        -- skin that left the selected tab's silhouette and, on Forever's wider
        -- tab, an icon that was not refitted. The tabs are plain frames; their
        -- state is SetChecked from SetDisplayMode (CooldownViewerSettings.lua
        -- :1579-1580; Forever :1559-1560) and the group-buffs tab's
        -- SetMouseClickEnabled (:950, :957; Forever :930, :937), never a
        -- protected call.
        for _, tabButton in ipairs(settings.TabButtons) do
            Skin.LargeSideTabButtonTemplate(tabButton)
        end
    end

    --[[ B286: the rest of the settings window, never skinned before.
        Read from wow-ui-source origin/live and origin/forever; the XML is the
        same in both trees, the Lua differs only by retail's gamepad footer. ]]
    if settings then
        -- SearchBoxTemplate (CooldownViewerSettings.xml:204). Its own
        -- OnTextChanged only filters the list.
        if settings.SearchBox then
            Skin.SearchBoxTemplate(settings.SearchBox)
        end

        -- The gear, a UIPanelIconDropdownButtonTemplate (xml:220), Layer 2
        -- from the start: shape "panel", nothing planted on the button. The
        -- gear is the Icon region (ARTWORK) and its hover copy an unnamed
        -- HIGHLIGHT region (Blizzard_SharedXML/Mainline/
        -- SharedUIPanelTemplates.xml:2263-2285), not state textures, so both
        -- stay. Its menu (lua:970-986; Forever :950-966) acts from the menu's
        -- own click.
        if settings.SettingsDropdown then
            Skin.TaintSafeFrameTypeButton(settings.SettingsDropdown, "panel")
        end

        --[[ The layout dropdown, a WowStyle1DropdownTemplate (xml:266), Layer
            2 in the form of the talents loadout dropdown
            (Blizzard_PlayerSpells.lua): Background and Arrow faded by alpha
            (Blizzard re-atlases Arrow on every state change, and alpha
            survives that), a panel through Skin.TaintSafeFrameTypeButton and
            Aurora's arrow drawn on the panel. Nothing is planted on the
            dropdown. Why Layer 2: SetupLayoutManagerDropdown (lua:1092-1114;
            Forever :1072-1094) runs on every RefreshLayout (:1556; Forever
            :1536), and RefreshLayout runs from OnShow (:1496-1510; Forever
            :1476-1490) just before CreateRestorePoint, and after a reorder
            has notified the viewers (:1374; Forever :1354); picking a layout runs
            SetActiveLayoutByID into the same NotifyListeners as the Revert
            button above. ]]
        local LayoutDropdown = settings.LayoutDropdown
        if LayoutDropdown then
            if LayoutDropdown.Background then LayoutDropdown.Background:SetAlpha(0) end
            if LayoutDropdown.Arrow then LayoutDropdown.Arrow:SetAlpha(0) end
            local panel = Skin.TaintSafeFrameTypeButton(LayoutDropdown, "panel")
            local arrow = panel:CreateTexture(nil, "ARTWORK")
            arrow:SetTexture([[Interface\AddOns\Aurora\media\arrow-down-active]])
            arrow:SetSize(8, 8)
            arrow:SetPoint("RIGHT", -8, 0)
        end

        --[[ Category headers (ListHeaderThreeSliceTemplate, xml:95), on frames
            pooled in categoryPool (lua:826-828), acquired in AddCategory
            (:1610; Forever :1590), which RefreshLayout runs, also right after
            a reorder has notified the viewers (:1374; Forever :1354). Per
            acquired frame through Util.WrapPoolAcquire, a post-hook (B167),
            never a replaced Acquire. Rule 9: the body only sets alpha on the
            header's own textures, in place; nothing is written onto the
            category, its header or its GridLayoutFrame Container.
            Not Skin.ListHeaderThreeSliceTemplate, which fades Right too:
            Right is the expand/collapse indicator, one atlas with the bar's
            right cap baked in, swapped between Options_ListExpand_Right and
            _Right_Expanded by UpdateCollapsedState
            (Blizzard_SharedXML/ListTemplates.lua:171-174, ListTemplates.xml
            :65-69; no separate indicator region), so it stays, and its hover
            copy HighlightRight with it. Left and Middle, the bar itself, and
            their hover copies are faded. ]]
        local function SkinCategory(category)
            local header = category.Header
            if not header then return end
            if header.Left then header.Left:SetAlpha(0) end
            if header.Middle then header.Middle:SetAlpha(0) end
            if header.HighlightLeft then header.HighlightLeft:SetAlpha(0) end
            if header.HighlightMiddle then header.HighlightMiddle:SetAlpha(0) end
        end
        if settings.categoryPool then
            Aurora.Util.WrapPoolAcquire(settings.categoryPool, SkinCategory)
        end
    end

    local groupBuffFilter = settings and settings.GroupBuffFilter
    if groupBuffFilter then
        if groupBuffFilter.Scroll and Skin.ScrollFrameTemplate then
            Skin.ScrollFrameTemplate(groupBuffFilter.Scroll)
        end

        -- shownSection/hiddenSection are Lua-created (no parentKey names).
        -- Their .Container is a GridLayoutFrame in a secure dirty-check path
        -- — never write padding keys or call Layout() on it (see header
        -- comment); only the header art and pooled item icons are touched.
        local function SkinFilterItem(item)
            if skinnedFrames[item] then return end
            skinnedFrames[item] = true
            if item.Icon then
                Base.CropIcon(item.Icon)
            end
        end
        local function SkinFilterSection(section)
            if not section or skinnedFrames[section] then return end
            skinnedFrames[section] = true
            local header = section.Header
            if header then -- ListHeaderThreeSliceTemplate: Left/Middle/Right trio
                if header.Left then header.Left:SetAlpha(0) end
                if header.Middle then header.Middle:SetAlpha(0) end
                if header.Right then header.Right:SetAlpha(0) end
            end
            if section.itemPool then
                Aurora.Util.WrapPoolAcquire(section.itemPool, SkinFilterItem)
            end
        end
        SkinFilterSection(groupBuffFilter.shownSection)
        SkinFilterSection(groupBuffFilter.hiddenSection)
    end

    local function SkinEditAlert(alert)
        if not alert then return end
        if alert.BG then Skin.DialogBorderDarkTemplate(alert.BG) end
        if alert.CloseButton then Skin.UIPanelCloseButton(alert.CloseButton) end
        if alert.AddButton then Skin.UIPanelButtonNoTooltipTemplate(alert.AddButton) end
        if alert.Icon then Base.CropIcon(alert.Icon) end
        if alert.VisualDropdown then Skin.DropdownButton(alert.VisualDropdown) end
    end
    SkinEditAlert(_G.CooldownViewerSettingsEditAlert)
    SkinEditAlert(_G.GroupBuffFilterEditVisualAlert)
    -- CooldownViewerDraggedItemBaseTemplate ghost: instance is file-local in
    -- Blizzard code (CooldownViewerDraggedItem_Pickup) — unreachable without
    -- frame-walking; cosmetic only, deliberately skipped.
end
