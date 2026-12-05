local _, private = ...
if private.shouldSkip() then return end

--[[ Lua Globals ]]
-- luacheck: globals

--[[ Core ]]
local Aurora = private.Aurora
local Hook, Skin = Aurora.Hook, Aurora.Skin
local Color = Aurora.Color

-- Camelot replaces EquipmentFlyout wholesale. The XML is frame-for-frame the
-- same as retail's, but the Lua is not: the popout button's two-state
-- EquipmentFlyoutPopoutButton_SetReversed(self, isReversed) is gone, replaced
-- by a four-direction EquipmentFlyoutPopoutButton_RefreshVisualState(self) that
-- picks an atlas set per direction and rotates the textures.
--
-- Everything else here matches Blizzard_FrameXML\Mainline\EquipmentFlyout.lua;
-- the two are kept as separate copies rather than a shared body because only
-- one of them is ever in a manifest and the file is well under the size where
-- Skin\shared\ earns its indirection.

-- Blizzard's POP_OUT_DIRECTION_* constants and its direction resolver are both
-- file-locals, so the read is reproduced here. The constant values are plain
-- strings, so the mapping stays correct as long as those strings do.
-- While the flyout is open the arrow points back, as the Mainline skin's
-- SetReversed hook does.
local OPPOSITE = {
    LEFT = "RIGHT",
    RIGHT = "LEFT",
    UP = "DOWN",
    DOWN = "UP",
}

-- The arrow keeps the Mainline skin's 8 x 38 shape. Camelot's
-- RefreshVisualState sizes the button 20 x 43 (43 x 20 vertical) and the
-- textures to the atlas on every show, enter, leave and click, so the
-- triangle is drawn inset in that rect with vertex offsets, on the edge that
-- faces the slot. Nothing is resized or re-anchored. Vertex order: 1
-- upper-left, 2 lower-left, 3 upper-right, 4 lower-right.
local ARROW_LENGTH, ARROW_BREADTH = 8, 38

local function DrawArrow(texture, direction, pointing, color)
    if not texture then return end
    -- RefreshVisualState rotates the textures to face the flyout direction;
    -- the vertex offsets below are drawn unrotated.
    if texture.SetRotation then
        texture:SetRotation(0)
    end

    local width, height = texture:GetSize()
    if not width or width <= 0 or not height or height <= 0 then
        width, height = texture:GetParent():GetSize()
    end
    if not width or width <= 0 or not height or height <= 0 then
        -- Drawn again on the next RefreshVisualState (OnShow is one).
        return
    end

    texture:SetColorTexture(color:GetRGB())

    if direction == "LEFT" or direction == "RIGHT" then
        -- On the slot-facing edge: the left one for RIGHT, the right one for LEFT.
        local length = math.min(ARROW_LENGTH, width)
        local breadth = math.min(ARROW_BREADTH, height)
        local dy = (height - breadth) / 2
        local midY = height / 2
        local x0 = (direction == "RIGHT") and 0 or (width - length)
        local x1 = x0 + length
        if pointing == "RIGHT" then
            texture:SetVertexOffset(1, x0, -dy)
            texture:SetVertexOffset(2, x0, dy)
            texture:SetVertexOffset(3, x1 - width, -midY)
            texture:SetVertexOffset(4, x1 - width, midY)
        else
            texture:SetVertexOffset(1, x0, -midY)
            texture:SetVertexOffset(2, x0, midY)
            texture:SetVertexOffset(3, x1 - width, -dy)
            texture:SetVertexOffset(4, x1 - width, dy)
        end
    else
        -- On the slot-facing edge: the bottom one for UP, the top one for DOWN.
        local length = math.min(ARROW_LENGTH, height)
        local breadth = math.min(ARROW_BREADTH, width)
        local dx = (width - breadth) / 2
        local midX = width / 2
        local y0 = (direction == "DOWN") and 0 or (height - length)
        local y1 = y0 + length
        if pointing == "UP" then
            texture:SetVertexOffset(1, midX, -y0)
            texture:SetVertexOffset(3, -midX, -y0)
            texture:SetVertexOffset(2, dx, height - y1)
            texture:SetVertexOffset(4, -dx, height - y1)
        else
            texture:SetVertexOffset(1, dx, -y0)
            texture:SetVertexOffset(3, -dx, -y0)
            texture:SetVertexOffset(2, midX, height - y1)
            texture:SetVertexOffset(4, -midX, height - y1)
        end
    end
end

local function GetFlyoutDirection(self)
    local parent = self:GetParent()
    local direction = (parent and parent.flyoutDirection) or self.flyoutDirection
    if direction then
        return direction
    end
    if parent and parent.verticalFlyout then
        return "UP"
    end
    return "RIGHT"
end

-- B347: the arrow was drawn over Blizzard's whole 20 x 43 texture, in the
-- highlight colour (the class colour by default), so it showed as a large
-- orange block on a druid; the pushed texture kept Blizzard's atlas.
-- Re-applied on every RefreshVisualState, which re-sets all three state
-- textures. Writes only to the button's own textures, no keys.
local function ApplyArrow(Button)
    local direction = GetFlyoutDirection(Button)
    if not OPPOSITE[direction] then
        direction = "RIGHT"
    end
    local pointing = Button.flyoutLocked and OPPOSITE[direction] or direction

    DrawArrow(Button:GetNormalTexture(), direction, pointing, Color.highlight)
    DrawArrow(Button:GetPushedTexture(), direction, pointing, Color.white)
    Button:ClearHighlightTexture()
end

do --[[ FrameXML\EquipmentFlyout.lua ]]
    function Hook.EquipmentFlyout_CreateButton()
        Skin.EquipmentFlyoutButtonTemplate(_G.EquipmentFlyoutFrame.buttons[#_G.EquipmentFlyoutFrame.buttons])
    end
    function Hook.EquipmentFlyoutPopoutButton_RefreshVisualState(self)
        -- Re-applied on every call: Blizzard re-sets the normal atlas here.
        ApplyArrow(self)
    end
end

do --[[ FrameXML\EquipmentFlyout.xml ]]
    function Skin.EquipmentFlyoutButtonTemplate(ItemButton)
        Skin.FrameTypeItemButton(ItemButton)
    end
    function Skin.EquipmentFlyoutPopoutButtonTemplate(Button)
        ApplyArrow(Button)
    end
end

function private.FrameXML.EquipmentFlyout()
    _G.hooksecurefunc("EquipmentFlyout_CreateButton", Hook.EquipmentFlyout_CreateButton)
    _G.hooksecurefunc("EquipmentFlyoutPopoutButton_RefreshVisualState", Hook.EquipmentFlyoutPopoutButton_RefreshVisualState)

    _G.EquipmentFlyoutFrameHighlight:SetTexCoord(0.125, 0.65625, 0.125, 0.65625)
    _G.EquipmentFlyoutFrameHighlight:ClearAllPoints()
    _G.EquipmentFlyoutFrameHighlight:SetPoint("TOPLEFT", 3, -3)
    _G.EquipmentFlyoutFrameHighlight:SetPoint("BOTTOMRIGHT", -3, 3)

    local buttonFrame = _G.EquipmentFlyoutFrame.buttonFrame
    buttonFrame.bg1:SetAlpha(0)
    buttonFrame:DisableDrawLayer("ARTWORK")

    local bd = _G.CreateFrame("Frame", nil, buttonFrame)
    bd:SetPoint("TOPLEFT")
    bd:SetPoint("BOTTOMRIGHT", 3, -1)
    bd:SetFrameLevel(buttonFrame:GetFrameLevel())
    Skin.FrameTypeFrame(bd)

    local NavigationFrame = _G.EquipmentFlyoutFrame.NavigationFrame
    Skin.FrameTypeFrame(NavigationFrame)
    NavigationFrame:SetPoint("TOPLEFT", bd, "BOTTOMLEFT", 0, 1)
    NavigationFrame:SetPoint("TOPRIGHT", bd, "BOTTOMRIGHT", 0, 1)
    NavigationFrame.BottomBackground:Hide()
    Skin.NavButtonPrevious(NavigationFrame.PrevButton)
    Skin.NavButtonNext(NavigationFrame.NextButton)
end
