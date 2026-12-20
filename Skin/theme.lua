local _, private = ...

-- [[ Lua Globals ]]
-- luacheck: globals type

-- [[ Core ]]
local Aurora = private.Aurora
local Base = Aurora.Base -- luacheck: ignore
local Color, Util = Aurora.Color, Aurora.Util  -- luacheck: ignore

-- Theme Engine Module
-- Handles frame detection, processing pipeline, and style application coordination
local Theme = {}
Aurora.Theme = Theme

--[[ B261 (task 6.2, AT-D11 b): the frame-pattern route is gone: the pattern
    table, the frame registry and queue, and RegisterFrame, IsFrameProcessed,
    DetectFrameType, ProcessFrame, ProcessQueue, ProcessChildren,
    ProcessRegions, GetStats, ResetStats, ClearProcessedFrames,
    RegisterDynamicHandler and CheckDynamicFrame. Nothing in Aurora or RealUI
    called any of them, so no frame ever entered the registry.

    B329: the rest that nothing called is gone too: the alpha callback and
    frame-alpha API (RegisterAlphaCallback, UnregisterAlphaCallback,
    RegisterFrameAlpha, UnregisterFrameAlpha, UpdateFrameAlpha,
    EnsureTextReadability, ApplyAlphaToFrame) with its two tables, the skin
    module system (RegisterModule, UnregisterModule, InitializeModule,
    EnableModule, DisableModule, IsModuleEnabled, GetModuleState,
    GetAllModules, LoadModulesFromConfig) and the performance monitor
    (EnablePerformanceMonitoring, DisablePerformanceMonitoring,
    GetPerformanceStats). Kept, because something calls them: Initialize and
    InitializeAlpha (aurora.lua), SetGlobalAlpha (integration.lua),
    UpdateAllFrameAlpha (SetGlobalAlpha; RealUI_Dev's StutterDiagnostic
    wraps it), OptimizeFrameProcessing (integration.lua's ticker), and the
    GetGlobalAlpha getter. ]]

-- Initialize theme engine
function Theme.Initialize()
    private.debug("Theme", "Theme engine initialized")

    -- Hook into common frame creation events
    -- This will be expanded as needed for specific UI components

    return true
end


-- Frame Alpha and Transparency System
-- Handles transparency application and immediate updates

local currentAlpha = 0.5 -- Default alpha value

--[[ Theme.SetGlobalAlpha(_alpha_)
Set the global alpha value for all themed elements.

**Args:**
* `alpha` - the alpha value (0-1) _(number)_

**Returns:**
* `success` - whether the alpha was set successfully _(boolean)_
--]]
function Theme.SetGlobalAlpha(alpha)
    if type(alpha) ~= "number" then
        private.debug("Theme", "Alpha must be a number")
        return false
    end

    if alpha < 0 or alpha > 1 then
        private.debug("Theme", "Alpha must be between 0 and 1")
        return false
    end

    local oldAlpha = currentAlpha
    currentAlpha = alpha

    -- Update Util module's frame alpha
    Util.SetFrameAlpha(alpha)

    -- Trigger callbacks for immediate updates
    Theme.UpdateAllFrameAlpha()

    private.debug("Theme", "Global alpha changed from", oldAlpha, "to", alpha)
    return true
end

--[[ Theme.GetGlobalAlpha()
Get the current global alpha value.

**Returns:**
* `alpha` - the current alpha value _(number)_
--]]
function Theme.GetGlobalAlpha()
    return currentAlpha
end

--[[ Theme.UpdateAllFrameAlpha()
Called by SetGlobalAlpha after the alpha changes. It ran the registered
alpha callbacks and walked the frame-pattern registry; nothing ever
registered either, and both are gone (B261 task 6.2, B329), so it only
reports.

**Returns:**
* `updated` - number of frames updated, always 0 _(number)_
--]]
function Theme.UpdateAllFrameAlpha()
    local updated = 0
    private.debug("Theme", "Updated alpha for", updated, "frames")
    return updated
end

-- Initialize alpha system with current configuration
function Theme.InitializeAlpha(config)
    if config and config.alpha then
        Theme.SetGlobalAlpha(config.alpha)
    end

    private.debug("Theme", "Alpha system initialized with alpha:", currentAlpha)
end

--[[ Theme.OptimizeFrameProcessing()
Called every five minutes by integration.lua's ticker. It pruned the
frame-alpha registry, which nothing ever filled; that registry is gone
(B329), so there is nothing left to do.

**Returns:**
* `optimizations` - number of optimizations applied, always 0 _(number)_
--]]
function Theme.OptimizeFrameProcessing()
    return 0
end
