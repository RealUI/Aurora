local _, private = ...
if private.shouldSkip() then return end

--[[ Lua Globals ]]
-- luacheck: globals next

--[[ Core ]]
local Aurora = private.Aurora
local Base = Aurora.Base
local Skin = Aurora.Skin
local Color, Util = Aurora.Color, Aurora.Util

do --[[ Blizzard_SharedXML\Mainline\TabSystem\TabSystemTemplates.lua ]]
    -- Side of a square icon tab, replacing Blizzard's 44x32. Tune here.
    local ICON_TAB_SIZE = 32

    function Skin.TabSystemButtonTemplate(Button)
        Skin.FrameTypeButton(Button)
        Skin.SetButtonColor(Button, Color.button, Util.GetFrameAlpha(), false)
        Button:SetBackdropOption("offsets", {
            left = 0,
            right = 0,
            top = 0,
            bottom = 0,
        })
    -- isSelected = false
    -- tabID = 1
    -- layoutIndex = 1
    -- isTabOnTop = true
    -- New = Frame {}
    -- RotatedTextures =  {}
    -- Text = FontString {}

        Button.LeftActive:SetAlpha(0)
        Button.RightActive:SetAlpha(0)
        Button.MiddleActive:SetAlpha(0)
        Button.Left:SetAlpha(0)
        Button.Right:SetAlpha(0)
        Button.Middle:SetAlpha(0)

        Button.LeftHighlight:SetAlpha(0)
        Button.RightHighlight:SetAlpha(0)
        Button.MiddleHighlight:SetAlpha(0)

        local bg = Button:GetBackdropTexture("bg")

        -- TabSystemButtonArtTemplate carries *two* looks and shows whichever
        -- Init() selects: the three-slice above for a text tab, and a square
        -- set for an icon tab. Only the text half was handled, which is why the
        -- spellbook's category tabs kept their gold plate -- they are icon tabs.
        --
        -- None of the square-mode work can be done once at skin time. The tab
        -- pool hands the same button back on RemoveAllTabs/AddTab and Init runs
        -- SetSquareMode + UpdateTabWidth + SetTabSelected again, and a button
        -- skinned while its Icon was still textureless would never have been
        -- treated as an icon tab at all -- private.IsSkinned locks it out for
        -- good. Measured on the spellbook, build 69913: of six pooled tabs,
        -- four were right, one was raw 44x32 and one was sized but unfitted.
        -- So branch on self.tabIcon inside the hooks, which Init re-runs.
        local Icon = Button.Icon

        local function ApplySquareMode(self)
            if not self.tabIcon or not Icon then return end

            for _, key in next, {"SquareBackground", "SquareBackgroundActive",
                                 "SquareBackgroundActiveGlow"} do
                local region = self[key]
                if region then region:SetAlpha(0) end
            end

            -- The icon is masked square by IconMask; Base.CropIcon drops masks
            -- before cropping, which is what is wanted here.
            Base.CropIcon(Icon)

            -- SetTabSelected re-adds a CENTER point to Icon on every select
            -- *and* deselect, so the fit has to be re-applied after it.
            Icon:ClearAllPoints()
            Icon:SetPoint("TOPLEFT", bg, 2, -2)
            Icon:SetPoint("BOTTOMRIGHT", bg, -2, 2)
        end

        if Button.SetTabSelected then
            _G.hooksecurefunc(Button, "SetTabSelected", ApplySquareMode)
        end

        -- UpdateTabWidth gives an icon tab Icon:GetWidth() + 8, so 44 wide
        -- against a 32 tall button. Blizzard gets away with it because the
        -- 36x35 icon keeps its own size and sits centred inside; filling an
        -- Aurora backdrop with it instead stretched every icon sideways.
        -- Square the tab off -- which is the look wanted here anyway -- at
        -- Blizzard's own 32 height, which sits right next to the 36px spell
        -- icons in the list below. A text tab keeps Blizzard's computed width.
        if Button.UpdateTabWidth then
            _G.hooksecurefunc(Button, "UpdateTabWidth", function(self)
                if self.tabIcon then
                    self:SetSize(ICON_TAB_SIZE, ICON_TAB_SIZE)
                end
            end)
        end

        -- Catch a tab that Init already ran on before the skin got here.
        if Button.tabIcon then
            if Button.UpdateTabWidth then Button:UpdateTabWidth() end
            ApplySquareMode(Button)
        end

        Button.Text:ClearAllPoints()
        Button.Text:SetAllPoints(bg)
        Button._auroraTabResize = true
    end

    -- Blizzard's plates: closed, open and hover. Their atlases are set in XML
    -- only, so an emptied one stays empty, and it keeps the size
    -- UpdateTabWidth measures.
    local PLATE_KEYS = {
        "Left", "Middle", "Right",
        "LeftActive", "MiddleActive", "RightActive",
        "LeftHighlight", "MiddleHighlight", "RightHighlight",
    }
    -- An icon tab's plates. Init sets their atlases again on every rebuild
    -- and never their alpha, so these go by alpha.
    local SQUARE_KEYS = {"SquareBackground", "SquareBackgroundActive", "SquareBackgroundActiveGlow"}
    -- How far an icon tab's border and its open mark reach outside the icon.
    local ICON_BORDER = 1
    local ICON_OPEN_MARK = 2
    -- Half the height of a tab's label, 10 in the template.
    local LABEL_HALF = 5

    local function SkinIconTab(Button)
        local Icon = Button.Icon

        -- The 36x35 icon stands above and inside the 44x32 tab, so the panel
        -- goes round the icon. The hover and pressed textures follow it.
        local panel = Skin.GetButtonPanel(Button)
        panel:ClearAllPoints()
        panel:SetPoint("TOPLEFT", Icon, -ICON_BORDER, ICON_BORDER)
        panel:SetPoint("BOTTOMRIGHT", Icon, ICON_BORDER, -ICON_BORDER)
        panel:SetBackdropBorderColor(Color.black:GetRGB())

        -- An icon tab has no label to mark the open one. Blizzard disables the
        -- open tab, so the engine shows the button's disabled texture on it and
        -- on no other: an edge in the highlight color, behind the icon. A
        -- locked tab is disabled too; no icon tab is ever locked.
        Button:SetDisabledTexture(private.textures.plain)
        local mark = Button:GetDisabledTexture()
        mark:SetVertexColor(Color.highlight:GetRGB())
        mark:SetAlpha(1)
        mark:SetBlendMode("BLEND")
        mark:SetDrawLayer("BACKGROUND", -1)
        mark:ClearAllPoints()
        mark:SetPoint("TOPLEFT", Icon, -ICON_OPEN_MARK, ICON_OPEN_MARK)
        mark:SetPoint("BOTTOMRIGHT", Icon, ICON_OPEN_MARK, -ICON_OPEN_MARK)

        -- The icon fills the panel, so pressed has to be drawn over it.
        Button:GetPushedTexture():SetDrawLayer("ARTWORK", 1)
    end

    --[[ Skin.TaintSafeTabSystemButtonTemplate(_Button_)
    The Layer 2 form of `Skin.TabSystemButtonTemplate` (B293), for a tab strip
    under a protected window. Use it instead of that function, never after it.

    Nothing of Aurora's runs when a tab is picked and no key is written on the
    tab. `SetTabSelected` marks the open tab by itself, with a white label
    against gold; an icon tab gets an outline from the engine's disabled state.
    There is no disabled look on a text tab, because the open tab is a disabled
    button.

    The strip releases its tabs and builds them again whenever it likes, so
    this only sets what `Init`, `HandleRotation` and `UpdateTabWidth` leave
    alone: never the points or the size of the tab, its icon or Blizzard's
    plates. The label gets two points of its own, see below. The panel is Aurora's frame. `Skin.TaintSafeFrameTypeButton` says
    "not pooled"; on these tabs it was measured (CHECKPOINT S, retail and WoW
    Forever, 2026-12-21).

    Safe to call again, and meant to be: a tab made without an icon can come
    back from any rebuild with one, because the pool hands the buttons out in
    another order (WoW Forever's Pet tab has no icon while no pet is out).
    What is done is recorded in Aurora's own table.

    **Args:**
    * `Button` - a tab of a `TabSystemTemplate` strip _(Button)_
    --]]
    function Skin.TaintSafeTabSystemButtonTemplate(Button)
        if not private.IsSkinned(Button) then
            for _, key in next, PLATE_KEYS do
                local region = Button[key]
                if region then region:SetTexture("") end
            end
            -- On a text tab too, where neither shows: the button may be an
            -- icon tab after the next rebuild, before this runs again.
            for _, key in next, SQUARE_KEYS do
                local region = Button[key]
                if region then region:SetAlpha(0) end
            end
            Base.CropIcon(Button.Icon)

            -- SetTabSelected moves the label up and down by its CENTER point
            -- and never clears the others. With a top and a bottom of its own
            -- the label stays in the middle, and its width stays Blizzard's.
            local Text = Button.Text
            if Text then
                Text:SetPoint("TOP", Button, "CENTER", 0, LABEL_HALF)
                Text:SetPoint("BOTTOM", Button, "CENTER", 0, -LABEL_HALF)
            end

            Skin.TaintSafeFrameTypeButton(Button, "panel")
            Button:ClearDisabledTexture()
            private.SetSkinned(Button, "text")
        end

        -- No panel: the tab has been through Skin.FrameTypeButton.
        if Button.squareMode and private.IsSkinned(Button) ~= "icon" and Skin.GetButtonPanel(Button) then
            SkinIconTab(Button)
            private.SetSkinned(Button, "icon")
        end
    end
end

function private.FrameXML.TabSystemTemplates()

end
