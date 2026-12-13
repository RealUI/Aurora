local _, private = ...
if private.shouldSkip() then return end

--[[ Lua Globals ]]
-- luacheck: globals setmetatable

-- [[ Core ]]
local Aurora = private.Aurora
local Color, Util = Aurora.Color, Aurora.Util

--[[ Taint rules (binding): .kiro/steering/objective-tracker-taint.md
    DamageMeter is an Edit Mode system and its windows refresh in combat with
    secret values, so this skin restyles existing regions in place only: no
    keys on Blizzard's frames, no new regions, no size or anchor changes.
    Skin state lives in the weak tables below. Hooks are hooksecurefunc
    post-hooks on frame instances (never the mixin tables); the scroll box
    callbacks run through CallbackRegistry's securecallfunction.
    Left as Blizzard art on purpose:
      * the entry bar Background (re-atlased in every SetupEntry) and icons
        (class icons are atlases)
      * the MinimalScrollBars (their steppers are enabled and disabled by the
        meter's combat refresh: tier A, shape c)
--]]

local skinnedWindows = setmetatable({}, { __mode = "k" })
local skinnedEntries = setmetatable({}, { __mode = "k" })
local callbackOwner = {}

local function SetFlatColor(texture, color, alpha)
    if not texture then return end
    local r, g, b = color:GetRGB()
    texture:SetColorTexture(r, g, b, alpha)
end

--[[ Minimize button arrow ]]
-- Same drawing as the tracker's header arrows: a triangle made from the
-- button's existing texture with vertex offsets. Vertex order is 1 upper-left,
-- 2 lower-left, 3 upper-right, 4 lower-right.
--
-- B396: in an instance (seen zoning into a raid) GetSize on these textures
-- and their buttons returns secret numbers, and comparing one inside
-- Blizzard's OnButtonStateChanged threw "attempt to compare local 'width'
-- (a secret number value)". A size is only used once it reads as a plain
-- number; the last plain size of each texture is kept in a weak table and
-- reused while the live one is secret. With no plain size yet, the
-- texture keeps Blizzard's atlas for that call.
local issecretvalue = _G.issecretvalue -- 12.x only
local lastWidth, lastHeight = setmetatable({}, { __mode = "k" }), setmetatable({}, { __mode = "k" })

local function PlainSize(region)
    local width, height = region:GetSize()
    if issecretvalue and (issecretvalue(width) or issecretvalue(height)) then
        return nil
    end
    if not width or width <= 0 or not height or height <= 0 then
        return nil
    end
    return width, height
end

local function SetArrow(texture, minimized, color)
    if not texture then return end

    local width, height = PlainSize(texture)
    if not width then
        width, height = PlainSize(texture:GetParent())
    end
    if width then
        lastWidth[texture], lastHeight[texture] = width, height
    else
        width, height = lastWidth[texture], lastHeight[texture]
        if not width then return end
    end

    texture:SetColorTexture(color:GetRGB())

    local arrowWidth = width * 0.5
    local arrowHeight = arrowWidth * 0.5
    local dx, dy = (width - arrowWidth) / 2, (height - arrowHeight) / 2
    local half = width / 2
    if minimized then
        -- pointing down: click to expand
        texture:SetVertexOffset(1, dx, -dy)
        texture:SetVertexOffset(3, -dx, -dy)
        texture:SetVertexOffset(2, half, dy)
        texture:SetVertexOffset(4, -half, dy)
    else
        -- pointing up: click to minimize
        texture:SetVertexOffset(1, half, -dy)
        texture:SetVertexOffset(3, -half, -dy)
        texture:SetVertexOffset(2, dx, dy)
        texture:SetVertexOffset(4, -dx, dy)
    end
end

local function StyleMinimizeButton(sessionWindow, minimized)
    local button = sessionWindow:GetMinimizeButton()
    if not button then return end
    -- SetMinimized re-sets both atlases, so this runs again from the
    -- post-hook there.
    SetArrow(button:GetNormalTexture(), minimized, Color.white)
    SetArrow(button:GetPushedTexture(), minimized, Color.highlight)
end

local function OnSetMinimized(sessionWindow, minimized)
    StyleMinimizeButton(sessionWindow, minimized)
end

--[[ Type dropdown arrow and settings gear ]]
-- Both re-set their atlas in OnButtonStateChanged (hover, press, menu open),
-- so each is restyled again from a post-hook on the dropdown instance.
local function StyleTypeArrow(dropdown)
    -- A down-pointing triangle on the existing Arrow texture; highlighted
    -- while hovered or pressed.
    local active = dropdown:IsOver() or dropdown:IsDown()
    SetArrow(dropdown.Arrow, true, active and Color.highlight or Color.white)
end

local function StyleGear(dropdown)
    -- The gear keeps its shape and its state atlases, drawn in grey-white.
    local icon = dropdown:GetIcon()
    icon:SetDesaturated(true)
    icon:SetVertexColor(Color.white:GetRGB())
end

--[[ Entries ]]
-- Blizzard only recolours the bar texture (SetVertexColor) and only shows or
-- hides the edge, so a once-per-frame change holds across acquires.
local function SkinEntry(frame)
    if not frame or skinnedEntries[frame] then return end
    if frame.IsForbidden and frame:IsForbidden() then return end
    skinnedEntries[frame] = true

    local barTexture = frame:GetStatusBarTexture()
    if barTexture then
        barTexture:SetTexture(private.textures.plain)
    end

    local edge = frame:GetBackgroundEdge()
    if edge then
        edge:SetTexture("")
    end
end

local function OnAcquiredFrame(_, frame)
    SkinEntry(frame)
end

local function SkinScrollBox(scrollBox)
    if not scrollBox then return end
    scrollBox:ForEachFrame(SkinEntry)
    _G.ScrollUtil.AddAcquiredFrameCallback(scrollBox, OnAcquiredFrame, callbackOwner)
end

--[[ Session windows ]]
local function SkinSessionWindow(sessionWindow)
    if not sessionWindow or skinnedWindows[sessionWindow] then return end
    if sessionWindow.IsForbidden and sessionWindow:IsForbidden() then return end
    skinnedWindows[sessionWindow] = true

    local frameAlpha = Util.GetFrameAlpha()

    -- Flat colours in place of the header bar and the window background. The
    -- regions stay: the timer, buttons, scroll box and "not active" text are
    -- anchored to them, and Blizzard keeps setting the background's alpha
    -- from the player's background opacity setting (UpdateBackground).
    SetFlatColor(sessionWindow:GetHeader(), Color.button, 0.6)
    SetFlatColor(sessionWindow:GetBackground(), Color.frame, frameAlpha)

    -- The session dropdown's art is re-atlased on every state change, so it
    -- is hidden rather than cleared; Blizzard never shows it again.
    local sessionDropdown = sessionWindow:GetSessionDropdown()
    if sessionDropdown and sessionDropdown.Background then
        sessionDropdown.Background:Hide()
    end

    local typeDropdown = sessionWindow:GetDamageMeterTypeDropdown()
    if typeDropdown and typeDropdown.Arrow then
        StyleTypeArrow(typeDropdown)
        _G.hooksecurefunc(typeDropdown, "OnButtonStateChanged", StyleTypeArrow)
    end

    local settingsDropdown = sessionWindow:GetSettingsDropdown()
    if settingsDropdown and settingsDropdown.GetIcon then
        StyleGear(settingsDropdown)
        _G.hooksecurefunc(settingsDropdown, "OnButtonStateChanged", StyleGear)
    end

    local minimizeButton = sessionWindow:GetMinimizeButton()
    if minimizeButton then
        SetFlatColor(minimizeButton:GetHighlightTexture(), Color.highlight, 0.25)
        StyleMinimizeButton(sessionWindow, sessionWindow:IsMinimized())
        _G.hooksecurefunc(sessionWindow, "SetMinimized", OnSetMinimized)
    end

    SkinEntry(sessionWindow:GetLocalPlayerEntry())
    SkinScrollBox(sessionWindow:GetScrollBox())

    local sourceWindow = sessionWindow:GetSourceWindow()
    if sourceWindow then
        -- Blizzard's common-dropdown-bg carries a shadow margin, and the list
        -- sits inset in it (DamageMeterSourceWindow.lua: 20, -15 / -22, 17).
        -- Vertex offsets pull the flat fill in to 5 px around the list
        -- without moving the region the list is anchored to.
        local sourceBg = sourceWindow:GetBackground()
        SetFlatColor(sourceBg, Color.frame, frameAlpha)
        sourceBg:SetVertexOffset(1, 15, -10)
        sourceBg:SetVertexOffset(2, 15, 12)
        sourceBg:SetVertexOffset(3, -17, -10)
        sourceBg:SetVertexOffset(4, -17, 12)
        SkinScrollBox(sourceWindow:GetScrollBox())
    end
end

local function OnSetupSessionWindow(_, _, windowData)
    SkinSessionWindow(windowData and windowData.sessionWindow)
end

function private.AddOns.Blizzard_DamageMeter()
    local damageMeter = _G.DamageMeter
    if not damageMeter then return end

    -- Nothing is written to DamageMeter itself (Edit Mode system). Its
    -- primary window is built in its OnLoad, before this runs.
    damageMeter:ForEachSessionWindow(SkinSessionWindow)

    -- Windows set up later (a second window, or one shown again).
    _G.hooksecurefunc(damageMeter, "SetupSessionWindow", OnSetupSessionWindow)
end
