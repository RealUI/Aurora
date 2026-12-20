local _, private = ...
if private.shouldSkip() then return end

--[[ Lua Globals ]]
-- luacheck: globals

--[[ Core ]]
local Aurora = private.Aurora
local Hook, Skin = Aurora.Hook, Aurora.Skin
local Util = Aurora.Util

do --[[ AddOns\Blizzard_MatchmakingQueueDisplay.lua ]]
    Hook.QueueTypeSettingsFrameMixin = {}
    function Hook.QueueTypeSettingsFrameMixin:UpdateButtons()
        -- Post-hook: skin any queue type buttons that become visible
        local container = self.QueueContainer
        if not container then return end

        local buttons = { container.Training, container.Solo, container.Duo, container.Trio }
        for _, btn in next, buttons do
            if btn and not private.IsSkinned(btn) then
                Skin.FrameTypeButton(btn)
                private.SetSkinned(btn, true)
            end
        end

        if self.GameReadyButton and not private.IsSkinned(self.GameReadyButton) then
            Skin.FrameTypeButton(self.GameReadyButton)
            private.SetSkinned(self.GameReadyButton, true)
        end
    end
end

--[[ AddOns\Blizzard_MatchmakingQueueDisplay.xml ]]
-- Queue type selection buttons and the ready button are skinned
-- dynamically via the UpdateButtons hook, mixed in below.

function private.AddOns.Blizzard_MatchmakingQueueDisplay()
    ------------------------------------------------
    -- Hook mixin prototypes via Util.Mixin
    ------------------------------------------------
    Util.Mixin(_G.QueueTypeSettingsFrameMixin, Hook.QueueTypeSettingsFrameMixin)

    -- No _G.QueueTypeSettingsFrame or _G.MatchmakingQueueFrame: the XML
    -- defines only virtual templates, used as child frames (PVPUI's
    -- PlunderstormFrame.QueueSelect, the glue lobby), so the skin of those
    -- globals never ran and is gone (B329).
end
