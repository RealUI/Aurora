local _, private = ...
if private.shouldSkip() then return end

--[[ Lua Globals ]]
-- luacheck: globals next setmetatable

--[[ Core ]]
local Aurora = private.Aurora
local Base = Aurora.Base
local Hook, Skin = Aurora.Hook, Aurora.Skin
local Color, Util = Aurora.Color, Aurora.Util

do --[[ SharedXML\NineSlice.lua ]]
    local nineSliceSetup = {
        "TopLeftCorner",
        "TopRightCorner",
        "BottomLeftCorner",
        "BottomRightCorner",
        "TopEdge",
        "BottomEdge",
        "LeftEdge",
        "RightEdge",
        "Center",
    }

    local function BasicFrame(Frame, kit)
        Skin.FrameTypeFrame(Frame)
        Base.SetBackdropColor(Frame, kit.backdrop, Util.GetFrameAlpha())
    end

    local function InsetFrame(Frame, kit)
        Base.SetBackdrop(Frame, kit.backdrop, Color.frame.a)
    end

    local function HideFrame(Frame, kit)
        Base.SetBackdrop(Frame, kit.backdrop, 0)
        Frame:SetBackdropBorderColor(kit.backdrop, 0)
    end

    local layouts = {
        SimplePanelTemplate = BasicFrame,
        PortraitFrameTemplate = BasicFrame,
        PortraitFrameTemplateMinimizable = BasicFrame,
        ButtonFrameTemplateNoPortrait = BasicFrame,
        ButtonFrameTemplateNoPortraitMinimizable = BasicFrame,
        InsetFrameTemplate = HideFrame,
        BFAMissionHorde = BasicFrame,
        BFAMissionAlliance = BasicFrame,
        --CovenantMissionFrame = BasicFrame,
        GenericMetal = BasicFrame,
        Dialog = function(Frame, kit)
            if Frame.debug then
                _G.print("Layout Dialog", Frame.debug, kit)
            end

            BasicFrame(Frame, kit)
            Frame:SetBackdropOption("offsets", {
                left = 5,
                right = 5,
                top = 5,
                bottom = 5,
            })
        end,
        WoodenNeutralFrameTemplate = BasicFrame,
        Runeforge = BasicFrame,
        AdventuresMissionComplete = InsetFrame,
        CharacterCreateDropdown = BasicFrame,
        --ChatBubble = BasicFrame,
        SelectionFrameTemplate = BasicFrame,
        UniqueCornersLayout = BasicFrame,
        --GMChatRequest = BasicFrame,
        TooltipDefaultLayout = BasicFrame,
        TooltipAzeriteLayout = BasicFrame,
        TooltipCorruptedLayout = BasicFrame,
        TooltipMawLayout = BasicFrame,
        --TooltipGluesLayout = BasicFrame,
        --TooltipMixedLayout = BasicFrame,
        HeldBagLayout = BasicFrame,
        --IdenticalCornersLayoutNoCenter = BasicFrame,
        IdenticalCornersLayout = BasicFrame,
        --ThreeSliceVerticalLayout = BasicFrame,
        --ThreeSliceHorizontalLayout = BasicFrame,

        -- Blizzard_OrderHallTalents
        BFAOrderTalentHorde = BasicFrame,
        BFAOrderTalentAlliance = BasicFrame,

        -- Blizzard_PartyPoseUI
        PartyPoseFrameTemplate = BasicFrame,
        PartyPoseKit = BasicFrame,
    }

    local function GetNameforLayout(container, userLayout)
        if container.debug then
            _G.print("GetNameforLayout", container.debug, userLayout, container.GetFrameLayoutType)
        end

        if type(userLayout) == "string" then
            return userLayout
        end

        if type(userLayout) == "table" then
            for layoutName, layout in next, _G.NineSliceLayouts do
                if layout == userLayout then
                    return layoutName
                end
            end
        end

        local layoutType = userLayout
        if container.GetFrameLayoutType then
            local ok, resolvedLayoutType = _G.pcall(container.GetFrameLayoutType, container)
            if ok then
                layoutType = resolvedLayoutType
            end
        elseif container.backdropInfo then
            if container.backdropInfo.bgFile:find("DialogBox") then
                return "Dialog"
            else
                return "SimplePanelTemplate"
            end
        end

        if container.debug then
            _G.print("find name", container.debug, layoutType)
        end

        if layoutType then
            return layoutType
        end

        for layoutName, layout in next, _G.NineSliceLayouts do
            if layout == userLayout then
                return layoutName
            end
        end
    end

    -- Re-entry guard: Base.SetBackdrop can call ApplyLayout again. Kept here,
    -- not as a field on the container, which Blizzard owns (doctrine R1); this
    -- hook used to write container._applyLayout on every call (2026-10-06).
    -- Tooltips no longer reach this hook at all: Skin.SharedTooltipTemplate
    -- skins them in place and never sets _auroraNineSlice.
    local applying = setmetatable({}, {__mode = "k"})

    Hook.NineSliceUtil = {}
    function Hook.NineSliceUtil.ApplyLayout(container, userLayout, textureKit)
        if not container._auroraNineSlice then return end
        if textureKit == "AuroraSkin" or applying[container] then return end

        applying[container] = true
        local userLayoutName = GetNameforLayout(container, userLayout)

        if container.debug then
            _G.print("ApplyLayout", container.debug, userLayout, userLayoutName, textureKit)
            if not userLayoutName and not textureKit then
                _G.error("Found usage")
            end
        end

        if layouts[userLayoutName] then
            if container.debug then
                private.debug("Apply layout with textureKit", userLayoutName)
            end
            layouts[userLayoutName](container, Util.GetTextureKit(textureKit))
        else
            if userLayoutName then
                private.debug("Missing skin for nineslice layout", userLayoutName)
            else
                -- An anonymous layout table, e.g. PlayerChoice's kit layouts
                -- built on the fly. The fallback below handles it; debug log
                -- only, it used to print to chat on dev builds.
                private.debug("Missing name for nineslice layout", container:GetDebugName())
            end

            if not container.SetBackdropOption then return end
            container:SetBackdrop(private.backdrop)
            for i = 1, #nineSliceSetup do
                local piece = Util.GetNineSlicePiece(container, nineSliceSetup[i])
                if piece then
                    piece:SetTexture("")
                end
            end
        end
        applying[container] = nil
    end

    --[[ B385: NineSliceUtil.UpdateCornerCropping (retail 12.1.7 and Forever;
        the classic clients have no such function) re-sets the texture,
        texcoords and size of container.NineSlice.BottomLeftCorner and
        BottomRightCorner from the layout's atlas
        (Blizzard_SharedXML/NineSlice.lua:238-298), on every call, whatever
        the frame height. Where Aurora's backdrop owns the NineSlice, those
        two pieces are its 1px corners, so the stock corner art came back and
        the edges anchored to them moved. Callers: ScrollingFlatPanelMixin:
        Resize (the loot window, the Crafting Results windows),
        ContainerFrameMixin:UpdateFrameSize (the bags) and
        ReadyCheckListenerFrameMixin:OnLoad (before Aurora's skin runs).

        This post-hook puts back only what the crop changed, with widget
        calls on those two pieces. It runs inside the loot window's open,
        combat included, so it writes nothing onto Blizzard's tables, keeps
        no state, makes no protected call and does not re-run ApplyBackdrop
        (that recolours the border, whose palette hook writes a field onto
        the NineSlice, and re-anchors all nine pieces). The checks are reads
        of what Aurora's skin already put there: the _auroraNineSlice flag
        from Skin.NineSlicePanelTemplate, and the backdrop from
        Base.CreateBackdrop (GetBackdropOption is Aurora's method; Blizzard's
        BackdropTemplateMixin has none). ]]
    local bottomCorners = {
        {pieceName = "BottomLeftCorner"},
        {pieceName = "BottomRightCorner"},
    }

    function Hook.UpdateCornerCropping(container)
        local nineSlice = container and container.NineSlice
        if not nineSlice or not nineSlice._auroraNineSlice then return end
        if not nineSlice.backdropInfo or not nineSlice.GetBackdropOption then return end

        for i = 1, #bottomCorners do
            local setupInfo = bottomCorners[i]
            local piece = Util.GetNineSlicePiece(nineSlice, setupInfo.pieceName)
            if piece then
                -- Texture backdropInfo.edgeFile and size GetEdgeSize(), as
                -- ApplyBackdrop lays it out (Blizzard_SharedXML/Backdrop.lua).
                _G.BackdropTemplateMixin.SetupPieceVisuals(nineSlice, piece, setupInfo)
                -- The crop left the atlas's cropped texcoords. Full texcoords
                -- as constants: no geometry read, so no secret-value guard
                -- (Aurora's edge file is the plain texture either way).
                piece:SetTexCoord(0, 1, 0, 1)
            end
        end
    end
end

function private.SharedXML.NineSlice()
    Util.Mixin(_G.NineSliceUtil, Hook.NineSliceUtil)
    -- B385: retail and Forever only; not in Hook.NineSliceUtil, whose every
    -- key Util.Mixin hooks, so the classic clients never look it up.
    if _G.NineSliceUtil.UpdateCornerCropping then
        _G.hooksecurefunc(_G.NineSliceUtil, "UpdateCornerCropping", Hook.UpdateCornerCropping)
    end
end
