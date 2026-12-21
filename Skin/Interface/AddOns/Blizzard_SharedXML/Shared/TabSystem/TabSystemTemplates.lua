local _, private = ...
if private.shouldSkip() then return end

--[[ Lua Globals ]]
-- luacheck: globals next

--[[ Core ]]
local Aurora = private.Aurora
local Base = Aurora.Base
local Skin = Aurora.Skin
local Color = Aurora.Color

do --[[ Blizzard_SharedXML\Mainline\TabSystem\TabSystemTemplates.lua ]]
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
    Skins one tab of a tab strip (B293), also under a protected window.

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

    -- Blizzard's name for the template, for skins outside Aurora.
    function Skin.TabSystemButtonTemplate(Button)
        Skin.TaintSafeTabSystemButtonTemplate(Button)
    end
end

function private.FrameXML.TabSystemTemplates()

end
