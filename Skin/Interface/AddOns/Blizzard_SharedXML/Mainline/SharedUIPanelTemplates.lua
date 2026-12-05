local _, private = ...
if private.shouldSkip() then return end

--[[ Lua Globals ]]
-- luacheck: globals next tinsert type

--[[ Core ]]
local Aurora = private.Aurora
local Base = Aurora.Base
local Hook, Skin = Aurora.Hook, Aurora.Skin
local Color, Util = Aurora.Color, Aurora.Util

-- B261: the Aurora frame drawn in place of a scroll or slider thumb, keyed by
-- the Blizzard thumb texture (Skin.ScrollBarThumb) or the slider
-- (Skin.HorizontalSliderTemplate). Was `_auroraThumb` on the Blizzard object.
local thumbs = _G.setmetatable({}, {__mode = "k"})

-- B261 (task 5.1): the background Base.CropIcon makes behind an icon, keyed
-- by the button that owns it, for icons whose background another file reads
-- (the side tabs here, the inspect talent buttons that TalentFrameBase.lua
-- colours). Was `_auroraIconBG` on the Blizzard button. None of these
-- buttons is pooled. Weak keys.
local iconBackgrounds = _G.setmetatable({}, {__mode = "k"})

--[[ Skin.SetIconBackground(_Button, texture_)
Records the background `Base.CropIcon` returned for `Button`'s icon, so
another file can colour it later. Returns `texture`.
--]]
function Skin.SetIconBackground(Button, texture)
    iconBackgrounds[Button] = texture
    return texture
end
--[[ Skin.GetIconBackground(_Button_)
Returns the background recorded for `Button` with `Skin.SetIconBackground`,
or nil.
--]]
function Skin.GetIconBackground(Button)
    return iconBackgrounds[Button]
end

-- B261 (task 5.3): frames whose icon-crop methods are hooked
-- (Skin.LargeSideTabButtonTemplate below). Was `_auroraIconCropHooked` on the
-- Blizzard frame. The side tab buttons are declared in XML, not pooled.
local iconCropHooked = _G.setmetatable({}, {__mode = "k"})

do -- BlizzWTF: These are not templates, but they should be
    do -- ExpandOrCollapse
        -- B261: kept here, not on the button. `plusGlyphs[Button]` is the "+"
        -- bar Aurora draws (the "-" bar is always shown and needs no entry);
        -- `clearingHighlight` guards the highlight hook against itself.
        local plusGlyphs = _G.setmetatable({}, {__mode = "k"})
        local clearingHighlight = _G.setmetatable({}, {__mode = "k"})

        --[[ private.GetExpandOrCollapsePlus(_Button_)
        Internal. The "+" glyph `Skin.ExpandOrCollapse` drew on `Button`, or nil
        when it did not skin it. For `Skin/shared/ReputationFrame.lua`, which
        follows a collapse state the texture hooks below never see. Exists only
        on the flavours that load this file.
        --]]
        function private.GetExpandOrCollapsePlus(Button)
            return plusGlyphs[Button]
        end

        local function Hook_SetHighlightTexture(self, texture)
            if clearingHighlight[self] then return end
            clearingHighlight[self] = true
            self:ClearHighlightTexture()
            clearingHighlight[self] = nil
        end
        local function Hook_SetPushedTexture(self, texture)
            self:GetPushedTexture():SetAlpha(0)
        end
        local function Hook_SetNormalTexture(self, texture)
            self:GetNormalTexture():SetAlpha(0)

            if type(texture) == "string" then
                texture = texture:lower()
            else
                if texture == 130838 then
                    texture = "plus"
                elseif texture == 130821 then
                    texture = "minus"
                end
            end

            if type(texture) == "number" then
                -- B331: a file ID other than the two above. A texture is
                -- set, so the box stays; there is no name to read the state
                -- from, so the glyph keeps the state it has.
                self:SetBackdrop(true)
            elseif texture and texture ~= "" then
                if texture:find("plus") or texture:find("closed") then
                    plusGlyphs[self]:Show()
                elseif texture:find("minus") or texture:find("open") then
                    plusGlyphs[self]:Hide()
                end
                self:SetBackdrop(true)
            else
                self:SetBackdrop(false)
            end
        end
        function Skin.ExpandOrCollapse(Button)
            if Button:GetNormalTexture() then
                Button:GetNormalTexture():SetAlpha(0)
            end
            Skin.FrameTypeButton(Button)

            -- Centred rather than offset from TOPLEFT: the old offsets were
            -- tuned for a ~13px button and put the glyph up and to the left on
            -- anything larger (the reputation sub-header toggle is 20x20).
            -- Centring is equivalent at 13px and correct at every other size.
            local bg = Button:GetBackdropTexture("bg")
            local minus = Button:CreateTexture(nil, "OVERLAY")
            minus:SetColorTexture(1, 1, 1) -- static: not a theme color
            minus:SetSize(9, 1)
            minus:SetPoint("CENTER", bg)

            local plus = Button:CreateTexture(nil, "OVERLAY")
            plus:SetColorTexture(1, 1, 1) -- static: not a theme color
            plus:SetSize(1, 9)
            plus:SetPoint("CENTER", bg)
            plusGlyphs[Button] = plus

            Skin.SetButtonTextures(Button, {
                minus,
                plus
            })
            _G.hooksecurefunc(Button, "SetNormalTexture", Hook_SetNormalTexture)
            _G.hooksecurefunc(Button, "SetPushedTexture", Hook_SetPushedTexture)
            _G.hooksecurefunc(Button, "SetNormalAtlas", Hook_SetNormalTexture)
            _G.hooksecurefunc(Button, "SetPushedAtlas", Hook_SetPushedTexture)
            _G.hooksecurefunc(Button, "SetHighlightTexture", Hook_SetHighlightTexture)
        end
    end

    do -- Nav buttons
        local function NavButton(Button)
            Skin.FrameTypeButton(Button)
            Button:SetBackdropOption("offsets", {
                left = 5,
                right = 5,
                top = 5,
                bottom = 5,
            })

            local bg = Button:GetBackdropTexture("bg")
            local arrow = Button:CreateTexture(nil, "ARTWORK")
            arrow:SetPoint("TOPLEFT", bg, 8, -5)
            arrow:SetPoint("BOTTOMRIGHT", bg, -8, 5)
            Skin.SetButtonTextures(Button, {arrow})

            return arrow
        end
        function Skin.NavButtonPrevious(Button)
            local arrow = NavButton(Button)
            Base.SetTexture(arrow, "arrowLeft")
        end
        function Skin.NavButtonNext(Button)
            local arrow = NavButton(Button)
            Base.SetTexture(arrow, "arrowRight")
        end
    end

    do -- Side Tabs
        local function Hook_SetChecked(self, isChecked)
            -- Set the selected tab
            local iconBG = iconBackgrounds[self]
            if not iconBG then return end
            if isChecked then
                iconBG:SetColorTexture(Color.yellow:GetRGB())
            else
                iconBG:SetColorTexture(Color.black:GetRGB())
            end
        end
        function Skin.SideTabTemplate(TabButton)
            TabButton:GetRegions():Hide()

            local CheckButton = TabButton.Button or TabButton
            _G.hooksecurefunc(CheckButton, "SetChecked", Hook_SetChecked)

            local icon = CheckButton.IconTexture
            if icon then
                CheckButton:ClearNormalTexture()
                Base.CropIcon(CheckButton:GetPushedTexture())
            else
                icon = CheckButton.Icon or CheckButton:GetNormalTexture()
            end

            Skin.SetIconBackground(CheckButton, Base.CropIcon(icon, CheckButton))
            Base.CropIcon(CheckButton:GetHighlightTexture())
            Base.CropIcon(CheckButton:GetCheckedTexture())
        end
    end

    do -- Scroll thumb
        local function Hook_Hide(self)
            thumbs[self]:Hide()
        end
        local function Hook_Show(self)
            thumbs[self]:Show()
        end
        function Skin.ScrollBarThumb(Texture)
            Texture:SetAlpha(0)
            Texture:SetSize(17, 24)
            _G.hooksecurefunc(Texture, "Hide", Hook_Hide)
            _G.hooksecurefunc(Texture, "Show", Hook_Show)

            local thumb = _G.CreateFrame("Frame", nil, Texture:GetParent())
            thumb:SetPoint("TOPLEFT", Texture, 0, -2)
            thumb:SetPoint("BOTTOMRIGHT", Texture, 0, 2)
            thumb:SetShown(Texture:IsShown())
            Base.SetBackdrop(thumb, Color.button)
            thumbs[Texture] = thumb
        end
    end

    do -- MinimizeButton
        function Skin.MinimizeButton(Button)
            Skin.FrameTypeButton(Button)
            Button:SetBackdropOption("offsets", {
                left = 4,
                right = 11,
                top = 10,
                bottom = 5,
            })

            local bg = Button:GetBackdropTexture("bg")
            local hline = Button:CreateTexture()
            hline:SetColorTexture(1, 1, 1) -- static: not a theme color
            hline:SetSize(11, 1)
            hline:SetPoint("BOTTOMLEFT", bg, 3, 3)
            Skin.SetButtonTextures(Button, {hline})
        end
    end
end

do --[[ SharedXML\SharedUIPanelTemplates.lua ]]
    do --[[ PortraitFrame ]]
        Hook.PortraitFrameMixin = {}
        function Hook.PortraitFrameMixin:SetBorder(layoutName)
            if not self.NineSlice.SetBackdropOption then return end
            self.NineSlice:SetBackdrop(private.backdrop)
        end
    end
    do --[[ SharedUIPanelTemplates ]]
        function Hook.UIPanelCloseButton_SetBorderAtlas(self, atlas, xOffset, yOffset, textureKit)
            self.Border:SetAlpha(0)
        end

        local resizing = false
        function Hook.PanelTemplates_TabResize(tab, padding, absoluteSize, minWidth, maxWidth, absoluteTextSize)
            if not tab._auroraTabResize or resizing then return end

            resizing = true
            local left = tab.Left or tab.leftTexture or _G[tab:GetName().."Left"]
            left:SetWidth(10)
            _G.PanelTemplates_TabResize(tab, padding, absoluteSize, minWidth, maxWidth, absoluteTextSize)
            resizing = false
        end
        function Hook.PanelTemplates_DeselectTab(tab)
            local text = tab.Text or _G[tab:GetName().."Text"]
            text:SetPoint("CENTER", tab, "CENTER")
        end
        function Hook.PanelTemplates_SelectTab(tab)
            local text = tab.Text or _G[tab:GetName().."Text"]
            text:SetPoint("CENTER", tab, "CENTER")
        end

        Hook.SquareIconButtonMixin = {}
        function Hook.SquareIconButtonMixin:OnMouseDown()
            if self:IsEnabled() then
                self.Icon:SetPoint("CENTER", -1, -1)
            end
        end
        function Hook.SquareIconButtonMixin:OnMouseUp()
            self.Icon:SetPoint("CENTER", 0, 0)
        end

        Hook.ThreeSliceButtonMixin = {}
        function Hook.ThreeSliceButtonMixin:UpdateButton(buttonState)
            -- Blizzard re-sets all three slices on every state change
            -- (ThreeSliceButtonMixin:UpdateButton, Blizzard_SharedXML/Shared/
            -- Button/ThreeSliceButtonTemplate.lua). This post-hook runs inside
            -- that call, so it only restyles regions in place (B261).
            self.Left:SetTexture("")
            self.Right:SetTexture("")

            -- `Center` is also the fill of Aurora's backdrop: NineSliceUtil
            -- reuses a key that already exists (Blizzard_SharedXML/
            -- NineSlice.lua:40-55). Clearing it, as Left and Right are, would
            -- leave the button without a fill. Put the backdrop's own texture
            -- and the colour last painted back on it instead; this used to be a
            -- whole SetButtonColor (a new backdrop) on every update, which also
            -- painted a disabled button in its enabled colour.
            local backdropInfo = self.backdropInfo -- Aurora's table, from Base.SetBackdrop
            if not backdropInfo then
                self.Center:SetTexture("")
                return
            end
            if Base.IsTextureRegistered(backdropInfo.bgFile) then
                Base.SetTexture(self.Center, backdropInfo.bgFile) -- the gradient option
            else
                self.Center:SetTexture(backdropInfo.bgFile)
            end
            local color = backdropInfo.backdropColor
            if color then
                local r, g, b, a = color:GetRGBA()
                self.Center:SetVertexColor(r, g, b, a or 1)
            end
        end
    end
end

do --[[ SharedXML\SharedUIPanelTemplates.xml ]]
    function Skin.UIPanelHideButtonNoScripts(Button)
        Skin.FrameTypeButton(Button)
        -- The old 4/11/10/5 offsets fit the 32px button this template had
        -- before 11.1.5. It is 24px now and every user sizes it to 20, so
        -- those offsets left a 5px box with the 11px dash hanging out of it.
        -- Symmetric insets, and a dash sized from the box, fit any size.
        Button:SetBackdropOption("offsets", {
            left = 4,
            right = 4,
            top = 4,
            bottom = 4,
        })

        local bg = Button:GetBackdropTexture("bg")
        local hline = Button:CreateTexture()
        hline:SetColorTexture(1, 1, 1) -- static: not a theme color
        hline:SetHeight(1)
        hline:SetPoint("BOTTOMLEFT", bg, 3, 3)
        hline:SetPoint("BOTTOMRIGHT", bg, -3, 3)
        Skin.SetButtonTextures(Button, {hline})
    end
    function Skin.UIPanelCloseButton(Button)
        Skin.FrameTypeButton(Button)
        if private.isRetail then
            Button:SetBackdropOption("offsets", {
                left = 3,
                right = 4,
                top = 3,
                bottom = 4,
            })
        else
            Button:SetBackdropOption("offsets", {
                left = 4,
                right = 11,
                top = 10,
                bottom = 5,
            })
        end

        local bg = Button:GetBackdropTexture("bg")
        local cross = {}
        for i = 1, 2 do
            local line = Button:CreateLine(nil, "ARTWORK")
            line:SetColorTexture(1, 1, 1) -- static: not a theme color
            line:SetThickness(1.2)
            line:Show()
            if i == 1 then
                line:SetStartPoint("TOPLEFT", bg, 3.6, -3)
                line:SetEndPoint("BOTTOMRIGHT", bg, -3, 3)
            else
                line:SetStartPoint("TOPRIGHT", bg, -3, -3)
                line:SetEndPoint("BOTTOMLEFT", bg, 3.6, 3)
            end
            tinsert(cross, line)
        end

        Skin.SetButtonTextures(Button, cross)

        -- B219: on Forever, UIPanelCloseButtonDefaultAnchors' Camelot OnLoad
        -- (Blizzard_SharedXML/Camelot/SharedUIPanelTemplates.lua:1) sizes the
        -- button 28x28 and anchors it TOPRIGHT 0,3. Most skins reach it through
        -- this function, not the DefaultAnchors one below, so the close box was
        -- bigger than the 24px max/min box beside it and stuck out 3px above
        -- the frame. The Camelot file loads before the XML, so the frame's copy
        -- of OnLoad is the mixin's: that identifies the template.
        if private.isForever then
            local mixin = _G.UIPanelCloseButtonDefaultAnchorsMixin
            if mixin and Button.OnLoad and Button.OnLoad == mixin.OnLoad then
                Button:SetSize(24, 24)
                Button:ClearAllPoints()
                Button:SetPoint("TOPRIGHT", 1.2, 0)
            end
        end
    end
    function Skin.UIPanelCloseButtonDefaultAnchors(Button)
        Skin.UIPanelCloseButton(Button)
        if private.isForever then
            -- Camelot's OnLoad sizes it 28x28 since 70450; keep retail's 24
            -- so the fixed backdrop offsets give the same box.
            Button:SetSize(24, 24)
            Button:ClearAllPoints()
        end
        Button:SetPoint("TOPRIGHT", 1.2, 0)
    end
    function Skin.UIPanelGoldButtonTemplate(Button)
        Skin.FrameTypeButton(Button)
        Button:SetBackdropOption("offsets", {
            left = 15,
            right = 18,
            top = 1,
            bottom = 5,
        })
        Button:SetBackdropBorderColor(Color.yellow)

        Button.Left:Hide()
        Button.Right:Hide()
        Button.Middle:Hide()
    end
    function Skin.UIPanelSpellButtonFrameTemplate(Button)
        -- Skin.FrameTypeButton(Button)
        Button.Border:Hide()
        -- Button.RightEdge:Hide()
        -- Button.BottomRightCorner:Hide()
        -- Button.LeftEdge:Hide()
        -- Button.TopLeftCorner:Hide()
        -- Button.TopEdge:Hide()
        -- Button.BottomEdge:Hide()
        -- Button.TopRightCorner:Hide()
        -- Button.TopEdge:Hide()

        -- _returnColor =  {}
        -- Icon = Texture {}
        -- _enabledColor =  {}
        -- Border = Texture {}
        -- _disabledColor =  {}
        -- Cooldown = Cooldown {}
        -- backdropInfo =  {}
        -- Center = Texture {}
        -- _backdropInfo =  {}
        -- BlackCover = Texture {}
        -- LockIcon = Texture {}

    end
    function Skin.UIPanelButtonTemplate(Button)
        Skin.UIPanelButtonNoTooltipTemplate(Button)
    end
    function Skin.UIPanelDynamicResizeButtonTemplate(Button)
        Skin.UIPanelButtonTemplate(Button)
    end

    function Skin.UIRadioButtonTemplate(CheckButton)
        Skin.FrameTypeCheckButton(CheckButton)
        CheckButton:SetBackdropOption("offsets", {
            left = 4,
            right = 4,
            top = 4,
            bottom = 4,
        })

        local bg = CheckButton:GetBackdropTexture("bg")
        local check = CheckButton:GetCheckedTexture()
        check:ClearAllPoints()
        check:SetPoint("TOPLEFT", bg, 1, -1)
        check:SetPoint("BOTTOMRIGHT", bg, -1, 1)
        Util.SetHighlightColor(check)
    end
    function Skin.UICheckButtonTemplate(CheckButton)
        Skin.FrameTypeCheckButton(CheckButton)
        CheckButton:SetBackdropOption("offsets", {
            left = 6,
            right = 6,
            top = 6,
            bottom = 6,
        })

        local bg = CheckButton:GetBackdropTexture("bg")
        local check = CheckButton:GetCheckedTexture()
        check:ClearAllPoints()
        check:SetPoint("TOPLEFT", bg, -6, 6)
        check:SetPoint("BOTTOMRIGHT", bg, 6, -6)
        check:SetDesaturated(true)
        check:SetVertexColor(Color.highlight:GetRGB())

        local disabled = CheckButton:GetDisabledCheckedTexture()
        if disabled then
            disabled:SetAllPoints(check)
        end
    end

    function Skin.GlowBoxArrowTemplate(Frame, direction)
        direction = direction or "Down"
        local parent = Frame:GetParent()
        if not parent.info then
            if direction == "Left" or direction == "Right" then
                Frame:SetSize(21, 53)
            else
                Frame:SetSize(53, 21)
            end

            Base.SetTexture(Frame.Arrow, "arrow"..direction)
        end
        Frame.Arrow:SetAllPoints()
        Frame.Arrow:SetVertexColor(1, 1, 0) -- static: not a theme color
        Frame.Glow:Hide()
    end
    function Skin.GlowBoxTemplate(Frame)
        Frame.BG:Hide()

        Frame.GlowTopLeft:Hide()
        Frame.GlowTopRight:Hide()
        Frame.GlowBottomLeft:Hide()
        Frame.GlowBottomRight:Hide()

        Frame.GlowTop:Hide()
        Frame.GlowBottom:Hide()
        Frame.GlowLeft:Hide()
        Frame.GlowRight:Hide()

        Frame.ShadowTopLeft:Hide()
        Frame.ShadowTopRight:Hide()
        Frame.ShadowBottomLeft:Hide()
        Frame.ShadowBottomRight:Hide()

        Frame.ShadowTop:Hide()
        Frame.ShadowBottom:Hide()
        Frame.ShadowLeft:Hide()
        Frame.ShadowRight:Hide()

        Base.SetBackdrop(Frame, Color.yellow:Lightness(-0.8), 0.75)
        Frame:SetBackdropBorderColor(Color.yellow)
    end

    --[[
        SetClampedTextureRotation(self.Arrow.Arrow, 90) -- Left
        SetClampedTextureRotation(self.Arrow.Arrow, 180) -- Up
        SetClampedTextureRotation(self.Arrow.Arrow, 270) -- Right
    ]]
    -- BlizzWTF: This should be a template
    function Skin.GlowBoxFrame(Frame, direction)
        if Frame.BigText then
            -- BlizzWTF: Why not just use GlowBoxArrowTemplate?
            local Arrow = _G.CreateFrame("Frame", nil, Frame)
            Arrow.Arrow = Frame["Arrow"..direction] or Frame["Arrow"..direction:upper()]
            Arrow.Arrow:SetParent(Arrow)
            Arrow.Glow = Frame["ArrowGlow"..direction] or Frame["ArrowGlow"..direction:upper()]
            Arrow.Glow:SetParent(Arrow)

            Frame.Arrow = Arrow
            Frame.Text = Frame.BigText
        end
        Skin.GlowBoxTemplate(Frame)
        Skin.UIPanelCloseButton(Frame.CloseButton)

        direction = direction or "Down"
        local point = direction:upper()
        if point == "UP" then
            point = "TOP"
        elseif point == "DOWN" then
            point = "BOTTOM"
        end

        Skin.GlowBoxArrowTemplate(Frame.Arrow, direction)
        Frame.Arrow:ClearAllPoints()
        Frame.Arrow:SetPoint(Util.OpposingSide[point], Frame, point)
    end

    function Skin.NineSlicePanelTemplate(Frame)
        Frame._auroraNineSlice = true
        if Frame.debug then
            _G.print("NineSlicePanelTemplate", Frame:GetDebugName())
        end
        Hook.NineSliceUtil.ApplyLayout(Frame)
    end
    function Skin.InsetFrameTemplate(Frame)
        if private.isRetail then
            Frame.NineSlice.Center = Frame.Bg
            if Frame.debug then
                Frame.NineSlice.debug = Frame.debug
            end
            Skin.NineSlicePanelTemplate(Frame.NineSlice)
        else
            Frame.Bg:Hide()

            Frame.InsetBorderTopLeft:Hide()
            Frame.InsetBorderTopRight:Hide()
            Frame.InsetBorderBottomLeft:Hide()
            Frame.InsetBorderBottomRight:Hide()

            Frame.InsetBorderTop:Hide()
            Frame.InsetBorderBottom:Hide()
            Frame.InsetBorderLeft:Hide()
            Frame.InsetBorderRight:Hide()
        end
    end
    function Skin.DialogBorderNoCenterTemplate(Frame)
        Skin.NineSlicePanelTemplate(Frame)

        local r, g, b = Frame:GetBackdropColor()
        Frame:SetBackdropColor(r, g, b, 0)
    end
    function Skin.DialogBorderTemplate(Frame)
        if Frame.Bg then
            Frame.Center = Frame.Bg
        end
        Skin.DialogBorderNoCenterTemplate(Frame)

        local r, g, b = Frame:GetBackdropColor()
        Frame:SetBackdropColor(r, g, b, Util.GetFrameAlpha())
    end
    function Skin.DialogBorderDarkTemplate(Frame)
        if Frame.Bg then
            Frame.Center = Frame.Bg
        end
        Skin.DialogBorderNoCenterTemplate(Frame)

        local r, g, b = Frame:GetBackdropColor()
        Frame:SetBackdropColor(r, g, b, 0.87)
    end
    function Skin.DialogBorderTranslucentTemplate(Frame)
        if Frame.Bg then
            Frame.Center = Frame.Bg
        end
        Skin.DialogBorderNoCenterTemplate(Frame)

        local r, g, b = Frame:GetBackdropColor()
        Frame:SetBackdropColor(r, g, b, 0.8)
    end
    function Skin.DialogBorderOpaqueTemplate(Frame)
        if Frame.Bg then
            Frame.Center = Frame.Bg
        end
        Skin.DialogBorderNoCenterTemplate(Frame)

        local r, g, b = Frame:GetBackdropColor()
        Frame:SetBackdropColor(r, g, b, 1)
    end

    function Skin.DialogHeaderTemplate(Frame)
        Frame.LeftBG:Hide()
        Frame.RightBG:Hide()
        Frame.CenterBG:Hide()

        Frame.Text:SetPoint("TOP", 0, -17)
        Frame.Text:SetPoint("BOTTOM", Frame, "TOP", 0, -(private.FRAME_TITLE_HEIGHT + 17))
    end
    function Skin.FlatPanelBackgroundTemplate(Frame)
        Frame.BottomLeft:Hide()
        Frame.BottomRight:Hide()
        Frame.BottomEdge:Hide()
        Frame.TopSection:Hide()
    end

    function Skin.SimplePanelTemplate(Frame)
        Skin.InsetFrameTemplate(Frame.Inset)
        Frame.NineSlice.Center = Frame.Bg
        Skin.NineSlicePanelTemplate(Frame.NineSlice)
    end

    function Skin.DefaultPanelBaseTemplate(Frame)
        Frame.NineSlice:SetFrameLevel(Frame:GetFrameLevel())
        Skin.NineSlicePanelTemplate(Frame.NineSlice)
    end
    function Skin.DefaultPanelTemplate(Frame)
        Frame.NineSlice.Center = Frame.Bg
        Skin.DefaultPanelBaseTemplate(Frame)
    end
    function Skin.DefaultPanelFlatTemplate(Frame)
        Skin.DefaultPanelBaseTemplate(Frame)
        Skin.FlatPanelBackgroundTemplate(Frame.Bg)
    end

    --[[ Taint-Safe Skinning Functions
        These alternatives avoid ALL operations that mark a frame hierarchy
        as addon-modified at the C level:
          FORBIDDEN: Base.SetBackdrop / Base.CreateBackdrop (mass table writes
            of BackdropMixin methods), Skin.FrameTypeFrame, Skin.FrameTypeButton
            (Base.SetBackdrop on the button through Skin.SetButtonColor,
            Base.SetHighlight → HookScript, and a hooksecurefunc on the
            button's own Disable, Enable and SetEnabled (Repaint, Skin/skin.lua,
            which recolours the backdrop inside Blizzard's calls); since B261
            Layer 1 its state is kept in Aurora's weak-keyed store, not on the
            button),
            CreateTexture, CreateLine, CreateFrame, frame[key]=value,
            HookScript, Skin.NineSlicePanelTemplate (_auroraNineSlice write +
            Base.SetBackdrop).
          SAFE: hooksecurefunc (via Util.Mixin), Hide, SetAlpha, SetTexture,
            SetColorTexture, SetPoint, SetSize, SetFrameLevel, ClearAllPoints,
            SetNormalTexture, SetPushedTexture, SetHighlightTexture,
            SetDisabledTexture, SetText, SetNormalFontObject, GetRegions, etc.
        Reference: Blizzard_WorldMap.lua taint-safe reimplementation.

        The two button functions below draw their states through
        Skin.TaintSafeFrameTypeButton (Skin/skin.lua, B261 Layer 2), the one
        implementation of the engine-drawn button. Its "flat" shape keeps to
        the list above. Its "panel" shape is the one exception: a child frame
        of Aurora's own carries the border and fill, for buttons that allow a
        child frame.
    ]]

    -- Helper: style a button as a dark square with a text glyph.
    -- Uses only widget API — no table writes, no CreateTexture/CreateLine,
    -- no HookScript, no Base.SetBackdrop.
    local function TaintSafeStyleButton(btn, text)
        if not btn then return end
        btn:SetSize(22, 22)
        Skin.TaintSafeFrameTypeButton(btn, "flat")
        if text then
            btn:SetNormalFontObject("GameFontHighlightLarge")
            btn:SetHighlightFontObject("GameFontHighlightLarge")
            btn:SetDisabledFontObject("GameFontDisableLarge")
            btn:SetText(text)
            btn:SetPushedTextOffset(1, -1)
        end
        if btn.Border then btn.Border:SetAlpha(0) end
    end

    -- Helper: hide all regions on a NineSlice frame via SetAlpha(0).
    -- Replaces Skin.NineSlicePanelTemplate which writes _auroraNineSlice
    -- and calls Base.SetBackdrop (mass table writes + CreateTexture).
    local function TaintSafeHideNineSlice(nineSlice)
        if not nineSlice then return end
        for _, region in next, {nineSlice:GetRegions()} do
            region:SetAlpha(0)
        end
    end

    -- Helper: darken an existing Bg texture to serve as frame backdrop.
    -- Replaces Base.SetBackdrop which creates BackdropMixin table writes.
    local function TaintSafeSetBackground(bg, parent)
        if not bg then return end
        bg:ClearAllPoints()
        bg:SetAllPoints(parent or bg:GetParent())
        local r, g, b = Color.frame:GetRGB()
        bg:SetColorTexture(r, g, b, Util.GetFrameAlpha())
    end

    -- Helper: hide all regions on an Inset's NineSlice and its Bg.
    -- Replaces Skin.InsetFrameTemplate which calls NineSlicePanelTemplate.
    local function TaintSafeHideInset(inset)
        if not inset then return end
        if inset.NineSlice then
            TaintSafeHideNineSlice(inset.NineSlice)
        end
        if inset.Bg then
            inset.Bg:Hide()
        end
    end

    -- Taint-safe close button: dark square with × glyph.
    -- Replaces Skin.UIPanelCloseButton which calls FrameTypeButton
    -- (SetButtonColor/GetButtonColor writes + Base.SetHighlight → HookScript)
    -- and CreateLine for the X cross.
    function Skin.TaintSafeUIPanelCloseButton(Button)
        if not Button then return end
        TaintSafeStyleButton(Button, "\195\151")  -- × (U+00D7)
    end
    function Skin.TaintSafeUIPanelCloseButtonDefaultAnchors(Button)
        Skin.TaintSafeUIPanelCloseButton(Button)
        if Button then
            Button:SetPoint("TOPRIGHT", 1.2, 0)
        end
    end

    -- Taint-safe action button (e.g. "Upgrade" button).
    -- Replaces Skin.UIPanelButtonTemplate → UIPanelButtonNoTooltipTemplate
    -- → FrameTypeButton which writes SetButtonColor/GetButtonColor to the
    -- button table and calls Base.SetHighlight (HookScript).
    --
    -- `shape` is Skin.TaintSafeFrameTypeButton's: "flat" (the default, what
    -- this function has always drawn) or "panel" (border and fill on a frame
    -- of Aurora's own). Returns the panel, nil for "flat".
    function Skin.TaintSafeUIPanelButtonTemplate(Button, shape)
        if not Button then return end
        -- Hide Blizzard border pieces if present. Alpha, not SetTexture(""):
        -- the panel button's handlers put the file back on Left, Middle and
        -- Right on every press, show, enable and disable
        -- (Blizzard_SharedXML/SecureUIPanelTemplates.lua:44-79).
        if Button.Left then Button.Left:SetAlpha(0) end
        if Button.Right then Button.Right:SetAlpha(0) end
        if Button.Middle then Button.Middle:SetAlpha(0) end
        if Button.TopLeftCorner then Button.TopLeftCorner:SetAlpha(0) end
        if Button.TopRightCorner then Button.TopRightCorner:Hide() end
        if Button.LeftEdge then Button.LeftEdge:SetAlpha(0) end
        if Button.RightEdge then Button.RightEdge:Hide() end
        if Button.BottomLeftCorner then Button.BottomLeftCorner:SetAlpha(0) end
        if Button.BottomRightCorner then Button.BottomRightCorner:Hide() end
        if Button.TopEdge then Button.TopEdge:SetAlpha(0) end
        if Button.BottomEdge then Button.BottomEdge:Hide() end
        -- Separators
        if Button.LeftSeparator then Button.LeftSeparator:Hide() end
        if Button.RightSeparator then Button.RightSeparator:Hide() end
        -- The states: engine-drawn, nothing on the button
        return Skin.TaintSafeFrameTypeButton(Button, shape or "flat")
    end

    -- Taint-safe PortraitFrameTemplate.
    -- Replaces the chain: PortraitFrameTemplate → PortraitFrameTexturedBase →
    -- PortraitFrameBase → NineSlicePanelTemplate → Base.SetBackdrop (taint)
    -- and UIPanelCloseButton → FrameTypeButton (taint).
    function Skin.TaintSafePortraitFrameTemplate(Frame)
        if not Frame then return end
        -- Hook mixin via hooksecurefunc (safe)
        Util.Mixin(Frame, Hook.PortraitFrameMixin)

        -- NineSlice: hide all ornate border textures
        local ns = Frame.NineSlice
        if ns then
            ns:SetFrameLevel(Frame:GetFrameLevel() + 1)
            TaintSafeHideNineSlice(ns)
        end

        -- Background: recolor existing Bg texture
        if Frame.Bg then
            TaintSafeSetBackground(Frame.Bg, Frame)
        end

        -- Portrait: hide
        if Frame.PortraitContainer then
            Frame.PortraitContainer:Hide()
        end

        -- Title bar
        if Frame.TitleContainer then
            Frame.TitleContainer:SetHeight(private.FRAME_TITLE_HEIGHT)
            Frame.TitleContainer:SetPoint("TOPLEFT", 24, -1)
            local titleText = Frame.TitleContainer.TitleText
            if titleText then
                titleText:ClearAllPoints()
                titleText:SetPoint("TOPLEFT", Frame.TitleContainer)
                titleText:SetPoint("BOTTOMRIGHT", Frame.TitleContainer)
            end
        end

        -- Top streaks
        if Frame.TopTileStreaks then
            Frame.TopTileStreaks:SetTexture("")
        end

        -- Close button: taint-safe style
        Skin.TaintSafeUIPanelCloseButton(Frame.CloseButton)
    end

    -- Taint-safe ButtonFrameTemplate.
    -- Replaces ButtonFrameTemplate which calls PortraitFrameBaseTemplate +
    -- InsetFrameTemplate (both taint via NineSlicePanelTemplate).
    function Skin.TaintSafeButtonFrameTemplate(Frame)
        if not Frame then return end
        -- Core portrait frame skin (taint-safe)
        Skin.TaintSafePortraitFrameTemplate(Frame)
        -- Override close button anchors for ButtonFrame style
        if Frame.CloseButton then
            Frame.CloseButton:SetPoint("TOPRIGHT", 1.2, 0)
        end
        -- Inset: hide decorations without NineSlicePanelTemplate
        if Frame.Inset then
            TaintSafeHideInset(Frame.Inset)
        end
    end

    -- Taint-safe InsetFrameTemplate (standalone, for skins that need it).
    function Skin.TaintSafeInsetFrameTemplate(Frame)
        if not Frame then return end
        TaintSafeHideInset(Frame)
    end

    function Skin.PortraitFrameBaseTemplate(Frame)
        Util.Mixin(Frame, Hook.PortraitFrameMixin)
        if not Frame then
            _G.print("ReportError: Frame is nil in PortraitFrameBaseTemplate - Report to Aurora developers.")
            return
        end
        if Frame.debug then
            Frame.NineSlice.debug = Frame.debug
        end
        Frame.NineSlice:SetFrameLevel(Frame:GetFrameLevel() + 1)
        Skin.NineSlicePanelTemplate(Frame.NineSlice)
        Frame.PortraitContainer:Hide()

        Frame.TitleContainer:SetHeight(private.FRAME_TITLE_HEIGHT)
        Frame.TitleContainer:SetPoint("TOPLEFT", 24, -1)
        local titleText = Frame.TitleContainer.TitleText
        titleText:ClearAllPoints()
        titleText:SetPoint("TOPLEFT", Frame.TitleContainer)
        titleText:SetPoint("BOTTOMRIGHT", Frame.TitleContainer)
    end
    function Skin.PortraitFrameTexturedBaseTemplate(Frame)
        Frame.NineSlice.Center = Frame.Bg
        Skin.PortraitFrameBaseTemplate(Frame)
        Frame.TopTileStreaks:SetTexture("")
    end
    function Skin.PortraitFrameFlatBaseTemplate(Frame)
        if not Frame then
            _G.print("ReportError: Frame is nil in PortraitFrameFlatBaseTemplate - Report to Aurora developers.")
            return
        end
        Skin.PortraitFrameBaseTemplate(Frame)
        Skin.FlatPanelBackgroundTemplate(Frame.Bg)
    end
    function Skin.PortraitFrameTemplateNoCloseButton(Frame)
        if private.isRetail then
            Skin.PortraitFrameTexturedBaseTemplate(Frame)
        else
            Skin.FrameTypeFrame(Frame)
            local bg = Frame:GetBackdropTexture("bg")

            Frame.Bg:Hide()

            Frame.TitleBg:Hide()
            Frame.portrait:SetAlpha(0)
            Frame.PortraitFrame:SetTexture("")
            Frame.TopRightCorner:Hide()
            Frame.TopLeftCorner:SetTexture("")
            Frame.TopBorder:SetTexture("")

            local titleText = Frame.TitleText
            titleText:ClearAllPoints()
            titleText:SetPoint("TOPLEFT", bg)
            titleText:SetPoint("BOTTOMRIGHT", bg, "TOPRIGHT", 0, -private.FRAME_TITLE_HEIGHT)

            Frame.TopTileStreaks:SetTexture("")
            Frame.BotLeftCorner:Hide()
            Frame.BotRightCorner:Hide()
            Frame.BottomBorder:Hide()
            Frame.LeftBorder:Hide()
            Frame.RightBorder:Hide()
        end
    end
    function Skin.PortraitFrameTemplate(Frame)
        Skin.PortraitFrameTemplateNoCloseButton(Frame)
        Skin.UIPanelCloseButton(Frame.CloseButton)

        --Frame.CloseButton:SetPoint("TOPRIGHT", Frame.Bg, 5.6, 5)
    end
    function Skin.PortraitFrameFlatTemplate(Frame)
        if not Frame then
            _G.print("ReportError: Frame is nil in PortraitFrameFlatTemplate - Report to Aurora developers.")
            return
        end
        Skin.PortraitFrameFlatBaseTemplate(Frame)
        Skin.UIPanelCloseButtonDefaultAnchors(Frame.CloseButton)
    end

    -- A Frame (SidePanelTabButtonMixin), not a Button, so it takes a backdrop
    -- rather than Skin.FrameTypeButton. Its chrome is the common-sidetab atlas
    -- set; the Icon carries meaning and is kept.
    --
    -- Shared because WoW Forever uses it for two unrelated surfaces: the six
    -- CharacterFrameModeTab side tabs and the pooled BankPageTabTemplate tabs.
    -- A 15x16 arrow dropdown whose entire look is one common-dropdown-a-button
    -- atlas (gold), plus an ADD-blended copy of it on HIGHLIGHT. Aurora had no
    -- skin for it, so callers were reaching for Skin.DropdownButton, which is
    -- written against WowStyle1DropdownTemplate and leaves this one's gold
    -- arrow untouched -- the yellow button beside the spellbook search box.
    function Skin.UIPanelArrowDropdownButtonTemplate(Frame)
        if not Frame or private.IsSkinned(Frame) then return end
        private.SetSkinned(Frame, true)

        if Frame.Icon then
            Frame.Icon:SetAlpha(0)
        end
        -- The highlight copy is unnamed, so it goes by atlas.
        for _, region in next, {Frame:GetRegions()} do
            if region:IsObjectType("Texture") then
                local atlas = region:GetAtlas()
                if atlas and atlas:find("common%-dropdown%-a%-button") then
                    region:SetAlpha(0)
                end
            end
        end

        Skin.FrameTypeButton(Frame)

        local bg = Frame:GetBackdropTexture("bg")
        local arrow = Frame:CreateTexture(nil, "ARTWORK")
        arrow:SetPoint("TOPLEFT", bg, 3, -4)
        arrow:SetPoint("BOTTOMRIGHT", bg, -3, 4)
        Base.SetTexture(arrow, "arrowDown")
        Skin.SetButtonTextures(Frame, {arrow})
    end

    -- Retail's twin of the arrow template above: the same 15x16 frame and
    -- mixin, but the art is the questlog-icon-setting gear, plus an unnamed
    -- ADD-blended copy of it on HIGHLIGHT. The gear is the affordance, so it
    -- stays, and so does the hover copy: it is anchored to the Icon, follows
    -- the mixin's press nudge and only ever lights the gear. The arrow skin
    -- hid the gear and left that copy hovering over its arrow (B228).
    -- The frame keeps its size and the backdrop sits inside it, so whatever
    -- Blizzard anchors to it (the spellbook search box) does not move.
    function Skin.UIPanelIconDropdownButtonTemplate(Frame)
        if not Frame or private.IsSkinned(Frame) then return end
        private.SetSkinned(Frame, true)

        Skin.FrameTypeButton(Frame)
    end

    function Skin.LargeSideTabButtonTemplate(Frame)
        if not Frame then return end

        -- common-sidetab is a tab silhouette. Aurora squares the frame off, so
        -- the backing art goes entirely rather than showing through.
        if Frame.Background then Frame.Background:SetAlpha(0) end

        -- TabGlowAnimation loops TabGlow's alpha 0 -> 1 -> 0, so SetAlpha on
        -- its own does not stick -- the animation just paints it back.
        if Frame.TabGlowAnimation then Frame.TabGlowAnimation:Stop() end
        if Frame.TabGlow then Frame.TabGlow:SetAlpha(0) end

        -- Selected and hover keep their role but lose their shape: recoloured
        -- and stretched to the backdrop, instead of a tab-shaped atlas sitting
        -- on a square frame.
        if Frame.SelectedTexture then
            Frame.SelectedTexture:ClearAllPoints()
            Frame.SelectedTexture:SetAllPoints(Frame)
            Util.SetHighlightColor(Frame.SelectedTexture, 0.5)
        end
        if Frame.HighlightTexture then
            Frame.HighlightTexture:ClearAllPoints()
            Frame.HighlightTexture:SetAllPoints(Frame)
            Util.SetHighlightColor(Frame.HighlightTexture, 0.2)
        end

        Base.SetBackdrop(Frame, Color.button)
        local bg = Frame:GetBackdropTexture("bg")

        -- The Icon is masked into the tab silhouette by common-sidetab-mask.
        -- Base.CropIcon drops every mask before cropping, which is exactly what
        -- is wanted here: a plain square icon like every other Aurora one. It
        -- also lays a black border texture behind the icon at frame size.
        Base.CropIcon(Frame.Icon, Frame)

        -- ...but neither the crop nor the fit stays applied, and the fit is the
        -- bigger problem. Measured on CharacterFrameModeTab1, build 69913:
        -- the tab is 55 wide and the Icon 50, and SidePanelTabButtonMixin
        -- centres it at an x offset of -4 (Camelot's own override of
        -- GetIconAnchorOffsetsForTabArt, because its tab art has more space on
        -- the right). So the icon overhangs the left edge by ~1.5px and leaves
        -- ~6.5px of bare backdrop on the right -- which is what read as tabs
        -- that were "strangely skinned" rather than unskinned.
        --
        -- Aurora squares the tab off, so the art those offsets compensate for
        -- is gone: fill the backdrop instead, like every other Aurora icon.
        local function FitIcon(self)
            local Icon = self.Icon
            if not Icon then return end

            Icon:ClearAllPoints()
            Icon:SetPoint("TOPLEFT", bg, 1, -1)
            Icon:SetPoint("BOTTOMRIGHT", bg, -1, 1)
            Icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        end
        FitIcon(Frame)

        -- Four mixin methods undo it, so all four are hooked:
        --   UpdateIconInterior   SetSize(extent, extent) + a shallower 0.03125
        --                        texcoord; SetChecked calls it last every time
        --   InitializeIconAnchoring  ClearAllPoints + SetPoint("CENTER", -4, 0)
        --   OnMouseDown/OnMouseUp    shift the icon 1px for press feedback
        --
        -- Hooked per frame, not on the mixin table: Mixin() copies the methods
        -- onto each frame at creation, so a table hook would never be seen by
        -- frames that already exist.
        if not iconCropHooked[Frame] then
            iconCropHooked[Frame] = true
            for _, method in next, {"UpdateIconInterior", "InitializeIconAnchoring",
                                    "OnMouseDown", "OnMouseUp"} do
                if Frame[method] then
                    _G.hooksecurefunc(Frame, method, FitIcon)
                end
            end
        end
    end

    function Skin.ButtonFrameTemplate(Frame)
        if private.isRetail then
            Frame.NineSlice.Center = Frame.Bg
            Frame.TopTileStreaks:SetTexture("")
            Skin.PortraitFrameBaseTemplate(Frame)
            Skin.UIPanelCloseButtonDefaultAnchors(Frame.CloseButton)
        else
            Skin.PortraitFrameTemplate(Frame)

            local name = Frame:GetName()
            _G[name.."BtnCornerLeft"]:SetAlpha(0)
            _G[name.."BtnCornerRight"]:SetAlpha(0)
            _G[name.."ButtonBottomBorder"]:SetAlpha(0)
        end
        Skin.InsetFrameTemplate(Frame.Inset)
    end
    function Skin.ButtonFrameTemplateMinimizable(Frame)
        Skin.ButtonFrameTemplate(Frame)
    end

    function Skin.MagicButtonTemplate(Button)
        Skin.UIPanelButtonTemplate(Button)

        if Button.LeftSeparator then
            Button.LeftSeparator:Hide()
        end
        if Button.RightSeparator then
            Button.RightSeparator:Hide()
        end
    end

    function Skin.UIMenuButtonStretchTemplate(Button)
        Skin.FrameTypeButton(Button)
        Button:SetBackdropOption("offsets", {
            left = 2,
            right = 2,
            top = 2,
            bottom = 2,
        })

        Button.TopLeft:Hide()
        Button.TopRight:Hide()
        Button.BottomLeft:Hide()
        Button.BottomRight:Hide()
        Button.TopMiddle:Hide()
        Button.MiddleLeft:Hide()
        Button.MiddleRight:Hide()
        Button.BottomMiddle:Hide()
        Button.MiddleMiddle:Hide()

        local bg = Button:GetBackdropTexture("bg")
        Button.Text:SetPoint("CENTER", bg, 0, 0)
    end
    function Skin.UIResettableDropdownButtonTemplate(Button)
        Skin.UIMenuButtonStretchTemplate(Button)
    end

    function Skin.HorizontalSliderTemplate(Slider)
        Base.SetBackdrop(Slider, Color.frame)
        Slider:SetBackdropBorderColor(Color.button)
        Slider:SetBackdropOption("offsets", {
            left = 5,
            right = 5,
            top = 5,
            bottom = 5,
        })

        local thumbTexture = Slider:GetThumbTexture()
        thumbTexture:SetAlpha(0)
        thumbTexture:SetSize(8, 16)

        local thumb = _G.CreateFrame("Frame", nil, Slider)
        thumb:SetPoint("TOPLEFT", thumbTexture, 0, 0)
        thumb:SetPoint("BOTTOMRIGHT", thumbTexture, 0, 0)
        Base.SetBackdrop(thumb, Color.button)
        thumbs[Slider] = thumb
    end

    function Skin.SpinnerButton(Button)
        Skin.FrameTypeButton(Button)
        Button:SetBackdropOption("offsets", {
            left = 3,
            right = 3,
            top = 3,
            bottom = 3,
        })
        local buttonBG = Button:GetBackdropTexture("bg")
        local arrow = Button:CreateTexture(nil, "ARTWORK")
        arrow:SetPoint("TOPLEFT", buttonBG, 6, -3)
        arrow:SetPoint("BOTTOMRIGHT", buttonBG, -6, 3)
        Skin.SetButtonTextures(Button, {arrow})
    end
    function Skin.NumericInputSpinnerTemplate(EditBox)
        Skin.InputBoxTemplate(EditBox)

        -- BlizzWTF: You use the template, but still create three new textures for the input border?
        local _, _, left, right, mid = EditBox:GetRegions()
        left:Hide()
        right:Hide()
        mid:Hide()

        local bg = EditBox:GetBackdropTexture("bg")
        Skin.SpinnerButton(EditBox.DecrementButton)
        Base.SetTexture(Skin.GetButtonTextures(EditBox.DecrementButton)[1], "arrowLeft")
        EditBox.DecrementButton:ClearAllPoints()
        EditBox.DecrementButton:SetPoint("RIGHT", bg, "LEFT", 0, 0)

        Skin.SpinnerButton(EditBox.IncrementButton)
        Base.SetTexture(Skin.GetButtonTextures(EditBox.IncrementButton)[1], "arrowRight")
        EditBox.IncrementButton:ClearAllPoints()
        EditBox.IncrementButton:SetPoint("LEFT", bg, "RIGHT", 0, 0)
    end
    function Skin.InputBoxInstructionsTemplate(EditBox)
        Skin.InputBoxTemplate(EditBox)
    end
    function Skin.SearchBoxTemplate(EditBox)
        Skin.InputBoxInstructionsTemplate(EditBox)
        EditBox.Instructions:SetTextColor(Color.gray:GetRGB())
        EditBox.searchIcon:SetPoint("LEFT", 3, -1)
    end

    -- NineSlice variants (Blizzard_SharedXML/Shared/InputBox/InputBoxTemplates.xml)
    local nineSlicePieces = {
        "TopLeftCorner", "TopRightCorner",
        "BottomLeftCorner", "BottomRightCorner",
        "TopEdge", "BottomEdge",
        "LeftEdge", "RightEdge",
        "Center",
    }
    function Skin.InputBoxNineSliceTemplate(EditBox)
        -- B223: hide any Blizzard pieces BEFORE the backdrop exists. Aurora's
        -- backdrop is itself a nine-slice under these same keys, so hiding
        -- afterwards hid Aurora's own border and fill (borderless search box).
        for _, pieceName in _G.ipairs(nineSlicePieces) do
            local piece = Util.GetNineSlicePiece(EditBox, pieceName)
            if piece then
                piece:Hide()
            end
        end

        Skin.FrameTypeEditBox(EditBox)

        local yOfs = _G.math.floor(EditBox:GetHeight() / 2 + .5) - 10
        EditBox:SetBackdropOption("offsets", {
            left = -4,
            right = 1,
            top = yOfs,
            bottom = yOfs,
        })
    end
    function Skin.InputBoxInstructionsNineSliceTemplate(EditBox)
        Skin.InputBoxNineSliceTemplate(EditBox)
    end
    function Skin.SearchBoxNineSliceTemplate(EditBox)
        Skin.InputBoxInstructionsNineSliceTemplate(EditBox)
        if EditBox.Background then EditBox.Background:Hide() end
        if EditBox.Instructions then
            EditBox.Instructions:SetTextColor(Color.gray:GetRGB())
        end
        if EditBox.searchIcon then
            EditBox.searchIcon:SetPoint("LEFT", 3, -1)
        end
    end

    function Skin.PanelTabButtonTemplate(Button)
        Skin.FrameTypeButton(Button)
        Skin.SetButtonColor(Button, Color.button, Util.GetFrameAlpha(), false)
        Button:SetBackdropOption("offsets", {
            left = 0,
            right = 0,
            top = 0,
            bottom = 6,
        })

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
        Button.Text:ClearAllPoints()
        Button.Text:SetAllPoints(bg)

        Button._auroraTabResize = true
    end
    function Skin.PanelTopTabButtonTemplate(Button)
        Skin.PanelTabButtonTemplate(Button)
        Button:SetBackdropOption("offsets", {
            left = 0,
            right = 0,
            top = 8,
            bottom = -5,
        })
    end
    function Skin.TabButtonTemplate(Button)
        Button.LeftDisabled:SetAlpha(0)
        Button.MiddleDisabled:SetAlpha(0)
        Button.RightDisabled:SetAlpha(0)
        Button.Left:SetAlpha(0)
        Button.Middle:SetAlpha(0)
        Button.Right:SetAlpha(0)

        Button.HighlightTexture:SetTexture("")
        Button._auroraTabResize = true
    end

    function Skin.MaximizeMinimizeButtonFrameTemplate(Frame)
        if private.isForever then
            -- Camelot's OnLoad sizes the frame 28x28 since 70450; keep retail's 24.
            Frame:SetSize(24, 24)
        end
        for _, name in next, {"MaximizeButton", "MinimizeButton"} do
            local Button = Frame[name]
            Skin.FrameTypeButton(Button)
            Button:SetBackdropOption("offsets", {
                left = 3,
                right = 4,
                top = 3,
                bottom = 4,
            })


            local bg = Button:GetBackdropTexture("bg")
            local line = Button:CreateLine()
            line:SetColorTexture(1, 1, 1) -- static: not a theme color
            line:SetThickness(1.2)
            line:SetStartPoint("TOPRIGHT", bg, -3, -3)
            line:SetEndPoint("BOTTOMLEFT", bg, 3, 3)

            local hline = Button:CreateTexture()
            hline:SetColorTexture(1, 1, 1) -- static: not a theme color
            hline:SetSize(7, 1)

            local vline = Button:CreateTexture()
            vline:SetColorTexture(1, 1, 1) -- static: not a theme color
            vline:SetSize(1, 7)

            if name == "MaximizeButton" then
                hline:SetPoint("TOP", bg, 1, -3)
                vline:SetPoint("RIGHT", bg, -3, 1)
            else
                hline:SetPoint("BOTTOM", bg, -1, 3)
                vline:SetPoint("LEFT", bg, 3, -1)
            end

            Skin.SetButtonTextures(Button, {
                line,
                hline,
                vline,
            })
        end
    end
    function Skin.ColumnDisplayTemplate(Frame)
        Frame.Background:Hide()
        Frame.TopTileStreaks:Hide()
    end
    function Skin.ColumnDisplayButtonShortTemplate(Button)
        Button.Left:Hide()
        Button.Right:Hide()
        Button.Middle:Hide()
    end
    function Skin.ColumnDisplayButtonNoScriptsTemplate(Button)
        Button.Left:Hide()
        Button.Right:Hide()
        Button.Middle:Hide()
    end
    function Skin.ColumnDisplayButtonTemplate(Button)
        Skin.ColumnDisplayButtonNoScriptsTemplate(Button)
    end
    function Skin.SquareIconButtonTemplate(Button)
        Skin.FrameTypeButton(Button)
        Button:SetBackdropOption("offsets", {
            left = 5,
            right = 5,
            top = 5,
            bottom = 5,
        })

        Button.Icon:SetPoint("CENTER", 0, 0)
    end
    function Skin.RefreshButtonTemplate(Button)
        Skin.SquareIconButtonTemplate(Button)
    end

    function Skin.ThreeSliceButtonTemplate(Button)
        -- Covers the calls made from Lua (OnMouseDown/OnMouseUp call
        -- self:UpdateButton).
        Util.Mixin(Button, Hook.ThreeSliceButtonMixin)

        Skin.FrameTypeButton(Button)

        -- The template also binds OnShow, OnEnable and OnDisable straight to
        -- UpdateButton (ThreeSliceButtonTemplate.xml). Such a binding is not
        -- known to reach a hook on the button's own UpdateButton key: Aurora
        -- 7faba2ec (2020, "barber shop buttons would sometimes be unskinned")
        -- added script hooks for exactly these three because it did not. So
        -- they are covered separately, and without an OnEnable/OnDisable
        -- script hook (B261): OnShow by a script hook, enable and disable by
        -- post-hooks on the methods. Those run after Blizzard's own handler
        -- has re-set the slices and after Skin.FrameTypeButton's repaint
        -- (hooked above, so it runs first), so the colour put back on Center
        -- is the new state's. Running the restore twice is harmless.
        local RestoreSlices = Hook.ThreeSliceButtonMixin.UpdateButton
        Button:HookScript("OnShow", RestoreSlices)
        _G.hooksecurefunc(Button, "Enable", RestoreSlices)
        _G.hooksecurefunc(Button, "Disable", RestoreSlices)
        _G.hooksecurefunc(Button, "SetEnabled", RestoreSlices)
    end
    function Skin.BigRedThreeSliceButtonTemplate(Button)
        Skin.ThreeSliceButtonTemplate(Button)
    end
    function Skin.SharedButtonTemplate(Button)
        Skin.BigRedThreeSliceButtonTemplate(Button)
    end
    function Skin.SharedButtonLargeTemplate(Button)
        Skin.BigRedThreeSliceButtonTemplate(Button)
    end
    function Skin.SharedButtonSmallTemplate(Button)
        Skin.BigRedThreeSliceButtonTemplate(Button)
    end

    function Skin.IconSelectorPopupFrameTemplate(Frame)
        if Frame.BG then
            Frame.BG:Hide()
        end

        local borderBox = Frame.BorderBox
        Skin.SelectionFrameTemplate(borderBox)
        do
            local r, g, b = Color.frame:GetRGB()
            borderBox:SetBackdropColor(r, g, b, 0.58)
        end

        local selectedIconArea = borderBox.SelectedIconArea
        if selectedIconArea then
            local selectedIconButton = selectedIconArea.SelectedIconButton
            if selectedIconButton then
                local slot = selectedIconButton:GetRegions()
                if slot then
                    slot:Hide()
                end

                Skin.FrameTypeButton(selectedIconButton)
                selectedIconButton:SetBackdropOption("offsets", {
                    left = 0,
                    right = 0,
                    top = 0,
                    bottom = 0,
                })
                selectedIconButton:SetBackdropColor(1, 1, 1, 0.9)

                local icon = selectedIconButton.Icon
                if icon then
                    Base.CropIcon(icon)
                    icon:SetPoint("TOPLEFT", 1, -1)
                    icon:SetPoint("BOTTOMRIGHT", -1, 1)
                end

                local highlight = selectedIconButton.Highlight
                if highlight then
                    Base.CropIcon(highlight)
                end
            end
        end

        local editBox = borderBox.IconSelectorEditBox
        if editBox then
            Skin.FrameTypeEditBox(editBox)
            editBox:SetBackdropOption("offsets", {
                left = -4,
                right = 4,
                top = 0,
                bottom = 0,
            })

            if editBox.IconSelectorPopupNameLeft then
                editBox.IconSelectorPopupNameLeft:Hide()
            end
            if editBox.IconSelectorPopupNameMiddle then
                editBox.IconSelectorPopupNameMiddle:Hide()
            end
            if editBox.IconSelectorPopupNameRight then
                editBox.IconSelectorPopupNameRight:Hide()
            end
        end

        if borderBox.IconTypeDropdown then
            Skin.DropdownButton(borderBox.IconTypeDropdown)
        end

        Skin.ScrollBoxSelectorTemplate(Frame.IconSelector)
        do
            local scrollBox = Frame.IconSelector and Frame.IconSelector.ScrollBox
            if scrollBox and scrollBox.GetBackdropTexture then
                local scrollBG = scrollBox:GetBackdropTexture("bg")
                if scrollBG then
                    scrollBG:SetAlpha(0.45)
                end
            end
        end

        -- Icon selector buttons are created dynamically; skin each button when it is initialized.
        Frame.IconSelector:SetSetupCallback(function(button, _selectionIndex, icon)
            local hasBackdropBG = button.GetBackdropTexture and button:GetBackdropTexture("bg")
            if not hasBackdropBG then
                if Skin.SelectorButtonTemplate then
                    Skin.SelectorButtonTemplate(button)
                else
                    local bg = button:GetRegions()
                    Base.CreateBackdrop(button, {
                        bgFile = [[Interface\PaperDoll\UI-Backpack-EmptySlot]],
                        tile = false,
                        offsets = {
                            left = 1,
                            right = 1,
                            top = 1,
                            bottom = 1,
                        }
                    }, {
                        bg = bg
                    })

                    Base.CropIcon(bg)
                    button:SetBackdropColor(1, 1, 1, 0.9)
                    button:SetBackdropBorderColor(Color.frame, 1)

                    local buttonIcon = button.Icon
                    buttonIcon:SetAllPoints()
                    buttonIcon:SetPoint("TOPLEFT", bg, 1, -1)
                    buttonIcon:SetPoint("BOTTOMRIGHT", bg, -1, 1)
                    Base.CropIcon(buttonIcon)
                end
            end

            button:SetBackdropColor(1, 1, 1, 0.9)
                button:SetBackdropBorderColor(Color.grayLight:GetRGB())

            button:SetIconTexture(icon)
        end)
    end
    function Skin.BottomPopupScrollBoxTemplate(Frame)
        Skin.FrameTypeFrame(Frame)

        local titleText = Frame.TitleText
        titleText:ClearAllPoints()
        titleText:SetPoint("TOPLEFT")
        titleText:SetPoint("BOTTOMRIGHT", Frame, "TOPRIGHT", 0, -private.FRAME_TITLE_HEIGHT)

        local name = Frame:GetName()
        _G[name.."Bg"]:Hide()
        _G[name.."TopLeftCorner"]:Hide()
        _G[name.."TopRightCorner"]:Hide()
        _G[name.."TopBorder"]:Hide()
        Frame.leftBorderBar:Hide()
        _G[name.."RightBorder"]:Hide()
        _G[name.."TopTileStreaks"]:Hide()
        _G[name.."TopLeftCorner2"]:Hide()
        _G[name.."TopRightCorner2"]:Hide()
        _G[name.."TopBorder2"]:Hide()

        Skin.UIPanelCloseButton(_G[name.."CloseButton"])
        Skin.WowScrollBoxList(Frame.ScrollBox)
        Skin.MinimalScrollBar(Frame.ScrollBar)
    end
    function Skin.SearchBoxListTemplate(Frame)
        Skin.SearchBoxTemplate(Frame)

        local searchPreview = Frame.searchPreviewContainer
        searchPreview:DisableDrawLayer("ARTWORK")
        Skin.FrameTypeFrame(searchPreview)
        --local searchPreviewBG = searchPreview:GetBackdropTexture("bg")
        --searchPreviewBG:SetPoint("BOTTOMRIGHT", searchBox.showAllResults, 0, 0)
        searchPreview.botLeftCorner:Hide()
        searchPreview.botRightCorner:Hide()
        searchPreview.bottomBorder:Hide()
        searchPreview.leftBorder:Hide()
        searchPreview.rightBorder:Hide()
        searchPreview.topBorder:Hide()
    end
    function Skin.SearchBoxListAllButtonTemplate(Button)
        Button:ClearNormalTexture()
        Button:ClearPushedTexture()

        local r, g, b = Color.highlight:GetRGB()
        Button.selectedTexture:SetColorTexture(r, g, b, 0.2)
    end
end

function private.SharedXML.SharedUIPanelTemplates()
    if private.isRetail then
        _G.hooksecurefunc("UIPanelCloseButton_SetBorderAtlas", Hook.UIPanelCloseButton_SetBorderAtlas)
    end
    Util.Mixin(_G.SquareIconButtonMixin, Hook.SquareIconButtonMixin)

    _G.hooksecurefunc("PanelTemplates_TabResize", Hook.PanelTemplates_TabResize)
    _G.hooksecurefunc("PanelTemplates_DeselectTab", Hook.PanelTemplates_DeselectTab)
    _G.hooksecurefunc("PanelTemplates_SelectTab", Hook.PanelTemplates_SelectTab)
end
