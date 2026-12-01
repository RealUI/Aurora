local _, private = ...
if private.shouldSkip() then return end

--[[ Core ]]
local Aurora = private.Aurora
local Skin = Aurora.Skin
local Util = Aurora.Util

--[[ Mists (5.5.4) Scenario finder — same MoP-shell/modern-guts hybrid as
    the LFD pane: ScenarioFinderFrame hosting Queue (=ScenarioQueueFrame)
    with the scenario painting Bg, a WowStyle1 dropdown, ScrollFrameTemplate
    random panel, WoWScrollBoxList specific list and a MagicButton.
    Evidence: wow-ui-source-classic/Interface/AddOns/Blizzard_GroupFinder/
    Shared/ScenarioFinder.xml; structural reference: original MoP-era
    Aurora FrameXML/ScenarioFinder.lua (repo history).
]]

function private.FrameXML.ScenarioFinder()
    local ScenarioFinderFrame = _G.ScenarioFinderFrame
    if not ScenarioFinderFrame then return end

    Util.HideFrameTextures(ScenarioFinderFrame, true)
    if ScenarioFinderFrame.Inset then
        Skin.InsetFrameTemplate(ScenarioFinderFrame.Inset)
    end

    local Queue = ScenarioFinderFrame.Queue or _G.ScenarioQueueFrame
    if not Queue then return end

    -- scenario painting behind the random panel
    if Queue.Bg then
        Queue.Bg:SetAlpha(0)
    end
    if Queue.Dropdown then
        Skin.DropdownButton(Queue.Dropdown)
    end
    --[[ B261 Layer 2 (AT-D29 b, aurora-taint-pass tasks.md 3.2.6.11), read
        from wow-ui-source-classic (Mists 5.5.4). The LFG event frame's
        handler ends in LFG_UpdateFindGroupButtons, which runs
        ScenarioQueueFrameFindGroupButton_Update when scenarios are on
        (Blizzard_GroupFinder/Shared/LFGFrame.lua:269-270, :364-373), with
        the Group Finder closed and in combat: Find Group enabled or
        disabled (Shared/ScenarioFinder_Shared.lua:190-246, at :207, :209,
        :212, :234). The third Find button of that call, with the Dungeon
        Finder's (Classic/LFDFrame.lua) and Find Raid (Shared/RaidFinder.lua).
        Shape "panel", through the Classic Skin.TaintSafeUIPanelButtonTemplate
        with its Mists region sweep: a MagicButtonTemplate
        (Shared/ScenarioFinder.xml:208), in XML, not pooled. It sits under
        the inset, which ends 26 above the frame's bottom (:39-44). The
        cover's Backfill button (ScenarioFinder_Shared.lua:241-245) is
        Blizzard's: Aurora has no backfill skin on Mists. ]]
    if _G.ScenarioQueueFrameFindGroupButton then
        Skin.TaintSafeUIPanelButtonTemplate(_G.ScenarioQueueFrameFindGroupButton, "panel")
    end

    local Specific = Queue.Specific
    if Specific then
        if Specific.ScrollFrame and Skin.WowScrollBoxList then
            Skin.WowScrollBoxList(Specific.ScrollFrame)
        end
        if Specific.ScrollBar and Skin.MinimalScrollBar then
            Skin.MinimalScrollBar(Specific.ScrollBar)
        end
    end

    -- random panel scroll (kept last, least-certain structure)
    local Random = Queue.Random
    if Random and Random.ScrollFrame and Random.ScrollFrame.ScrollBar
        and Skin.MinimalScrollBar then
        Skin.MinimalScrollBar(Random.ScrollFrame.ScrollBar)
    end
end
