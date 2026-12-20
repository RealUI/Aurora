local _, private = ...
if private.shouldSkip() then return end

-- [[ Core ]]
local Aurora = private.Aurora
local Hook, Skin = Aurora.Hook, Aurora.Skin

do --[[ FrameXML\RaidFinder.lua ]]
    function Hook.RaidFinderQueueFrameCooldownFrame_Update()
        local numPlayers, prefix
        if _G.IsInRaid() then
            numPlayers = _G.GetNumGroupMembers()
            prefix = "raid"
        else
            numPlayers = _G.GetNumSubgroupMembers()
            prefix = "party"
        end

        local cooldowns = 0
        for i = 1, numPlayers do
            local unit = prefix .. i
            if _G.UnitHasLFGDeserter(unit) and not _G.UnitIsUnit(unit, "player") then
                cooldowns = cooldowns + 1
                if cooldowns <= _G.MAX_RAID_FINDER_COOLDOWN_NAMES then
                    -- WoW 12 combat: guard secret class token (table index) and
                    -- secret name (SetFormattedText) — skip recolor when withheld.
                    -- Shared file: also loads on Mists, where issecretvalue is nil.
                    local isSecret = _G.issecretvalue or function() return false end
                    local _, classToken = _G.UnitClass(unit)
                    if isSecret(classToken) then classToken = nil end
                    local classColor = classToken and _G.CUSTOM_CLASS_COLORS[classToken]
                    local name = _G.UnitName(unit)
                    if classColor and name and not isSecret(name) then
                        _G["RaidFinderQueueFrameCooldownFrameName" .. cooldowns]:SetFormattedText("|c%s%s|r", classColor.colorStr, name)
                    end
                end
            end
        end
    end
end

do --[[ FrameXML\RaidFinder.xml ]]
    function Skin.RaidFinderRoleButtonTemplate(Button)
        -- the LFG role button skin chain is Mainline-only; stock on classic
        if Skin.LFGRoleButtonWithBackgroundAndRewardTemplate then
            Skin.LFGRoleButtonWithBackgroundAndRewardTemplate(Button)
        end
    end
end

function private.FrameXML.RaidFinder()
    _G.hooksecurefunc("RaidFinderQueueFrameCooldownFrame_Update", Hook.RaidFinderQueueFrameCooldownFrame_Update)

    local RaidFinderFrame = _G.RaidFinderFrame
    _G.RaidFinderFrameRoleBackground:Hide()

    RaidFinderFrame.NoRaidsCover:SetPoint("TOPRIGHT", 0, -25)
    RaidFinderFrame.NoRaidsCover:SetPoint("BOTTOMLEFT", 0, 0)

    Skin.InsetFrameTemplate(_G.RaidFinderFrameRoleInset)
    Skin.InsetFrameTemplate(_G.RaidFinderFrameBottomInset)

    --------------------------
    -- RaidFinderQueueFrame --
    --------------------------
    _G.RaidFinderQueueFrameBackground:Hide()

    -- Several LFG skin chains are Mainline-only — guard everything on
    -- classic (5.5.4 loads this file); unskinned pieces are Milestone C
    Skin.RaidFinderRoleButtonTemplate(_G.RaidFinderQueueFrameRoleButtonTank)
    Skin.RaidFinderRoleButtonTemplate(_G.RaidFinderQueueFrameRoleButtonHealer)
    Skin.RaidFinderRoleButtonTemplate(_G.RaidFinderQueueFrameRoleButtonDPS)
    if Skin.LFGRoleButtonTemplate then
        Skin.LFGRoleButtonTemplate(_G.RaidFinderQueueFrameRoleButtonLeader)
    end
    Skin.DropdownButton(_G.RaidFinderQueueFrameSelectionDropdown)
    _G.RaidFinderQueueFrameSelectionDropdown:ClearAllPoints()
    _G.RaidFinderQueueFrameSelectionDropdown:SetPoint("BOTTOMLEFT", _G.RaidFinderQueueFrame, "BOTTOMLEFT", 131, 289)
    _G.RaidFinderQueueFrameSelectionDropdown:SetPoint("BOTTOMRIGHT", _G.RaidFinderQueueFrame, "BOTTOMRIGHT", -30, 289)

    if Skin.ScrollFrameTemplate then
        Skin.ScrollFrameTemplate(_G.RaidFinderQueueFrameScrollFrame)
    end
    if Skin.LFGRewardFrameTemplate then
        Skin.LFGRewardFrameTemplate(_G.RaidFinderQueueFrameScrollFrameChildFrame)
    end

    --[[ B261 Layer 2 (tier B row pulled forward by AT-D27 b, tasks.md
        3.2.6.7; Find Raid and Backfill named by the CHECKPOINT T log,
        tasks.md 4.2 point 5). Read from wow-ui-source (retail) and
        wow-ui-source-classic (Mists 5.5.4); this file is the same in both
        trees but for one line (:151), and both manifests load this skin.

        The LFG event frame's handler (Blizzard_GroupFinder/Shared/LFGFrame.lua:154-280,
        the same lines on Mists; one event returns early, :207) ends in
        LFG_UpdateFindGroupButtons (:270, :364-368), with the Group Finder
        closed and in combat, and so
        RaidFinderFrameFindRaidButton_Update (Shared/RaidFinder.lua:384-436):
        Find Raid enabled or disabled (:386, :407, :409, :412, :424), the
        cover's Backfill at :432-434.

        leaveQueueButton is in the same audit row and converted with it, but
        by source Blizzard never changes it: its Enable and Disable
        (:140-154) are in RaidFinderQueueFrameIneligibleFrame_UpdateFrame,
        whose two callers are reached only from a commented-out block
        (:73-107) and from RaidFinderQueueFrameIneligibleFrame_SetQueueRestriction,
        which nothing calls (both trees, grep). Its frame is not shown either.

        Shape "panel" for all four: UIPanelButtonTemplate buttons in XML
        (RaidFinder.xml:215, :239; the cover's two in LFGFrame.xml), not
        pooled, not layout frames, nothing protected. Find Raid is a
        MagicButtonTemplate under the bottom inset, which ends 26 above the
        frame's bottom (RaidFinder.xml:63-68): nothing is drawn under its
        panel. The cover and the ineligible frame each keep a black filter at
        alpha 0.93 over the whole frame on BACKGROUND 0 (RaidFinder.xml:200-204;
        Mainline/LFGFrame.xml:1102-1107), at the level of their buttons'
        panels, so those panels' fill goes to BACKGROUND 1, the edge to 2.

        Mists: Find Raid and leaveQueueButton move from the Layer 1 skin to
        this one, through the Classic Skin.TaintSafeUIPanelButtonTemplate
        (its Mists region sweep included). The backfill cover's buttons stay
        Blizzard's there, as before: the old call went through
        Skin.LFGBackfillCoverTemplate, which only the Mainline manifest
        defined (deleted since, B329), so on Mists nothing of Aurora's was
        on them. ]]
    local function LiftPanel(panel)
        if panel then
            panel:SetBackdropLayer("BACKGROUND", 1)
        end
    end

    local PartyBackfill = _G.RaidFinderQueueFramePartyBackfill
    if private.isRetail and PartyBackfill then
        -- Written out for this cover; Aurora has no shared backfill cover
        -- skin (Skin.LFGBackfillCoverTemplate was deleted, B329).
        for _, suffix in _G.ipairs({"BackfillButton", "NoBackfillButton"}) do
            local Button = _G["RaidFinderQueueFramePartyBackfill" .. suffix]
            if Button then
                LiftPanel(Skin.TaintSafeUIPanelButtonTemplate(Button, "panel"))
            end
        end
    end
    if Skin.LFGCooldownCoverTemplate and _G.RaidFinderQueueFrame.CooldownFrame then
        Skin.LFGCooldownCoverTemplate(_G.RaidFinderQueueFrame.CooldownFrame)
    end
    if _G.RaidFinderQueueFrameIneligibleFrame and _G.RaidFinderQueueFrameIneligibleFrame.leaveQueueButton then
        LiftPanel(Skin.TaintSafeUIPanelButtonTemplate(_G.RaidFinderQueueFrameIneligibleFrame.leaveQueueButton, "panel"))
    end

    if _G.RaidFinderFrameFindRaidButton then
        Skin.TaintSafeUIPanelButtonTemplate(_G.RaidFinderFrameFindRaidButton, "panel")
    end
end
