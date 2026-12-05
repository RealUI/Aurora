local _, private = ...
if private.shouldSkip() then return end

--[[ Lua Globals ]]
-- luacheck: globals next ipairs setmetatable

--[[ Core ]]
local Aurora = private.Aurora
local Hook, Skin = Aurora.Hook, Aurora.Skin
local Color = Aurora.Color

-- The name line of each skinned bubble, keyed by the bubble; also the
-- "skinned" mark. Kept here, not as a field on Blizzard's bubble frame.
local bubbleNames = setmetatable({}, { __mode = "k" })

local function GetSafeSenderName(sender)
    if _G.issecretvalue(sender) or _G.issecrettable(sender) then
        return ""
    end

    if _G.type(sender) ~= "string" or sender == "" then
        return ""
    end

    return _G.Ambiguate(sender, "none")
end

local function GetSafeMessageText(message)
    if _G.issecretvalue(message) or _G.issecrettable(message) then
        return nil
    end

    if _G.type(message) ~= "string" or message == "" then
        return nil
    end

    return message
end

local chatBubbleEvents = {
    CHAT_MSG_SAY = "chatBubbles",
    CHAT_MSG_YELL = "chatBubbles",
    CHAT_MSG_MONSTER_SAY = "chatBubbles",
    CHAT_MSG_MONSTER_YELL = "chatBubbles",

    CHAT_MSG_PARTY = "chatBubblesParty",
    CHAT_MSG_PARTY_LEADER = "chatBubblesParty",
    CHAT_MSG_MONSTER_PARTY = "chatBubblesParty",
}

do --[[ FrameXML\Backdrop.lua ]]
    local defaultColor = "ffffffff"
    local function FindChatBubble(msg)
        msg = GetSafeMessageText(msg)
        if not msg then
            return
        end

        local chatbubble
        local chatbubbles = _G.C_ChatBubbles.GetAllChatBubbles()
        for index = 1, #chatbubbles do
            chatbubble = chatbubbles[index]:GetChildren()

            if not bubbleNames[chatbubble] then
                Skin.ChatBubbleTemplate(chatbubble)
            end

            local bubbleText = GetSafeMessageText(chatbubble.String:GetText())
            if bubbleText and bubbleText == msg then
                return chatbubble
            end
        end
    end

    function Hook.ChatBubble_SetName(chatbubble, guid, name)
        local nameText = bubbleNames[chatbubble]
        if not nameText then return end

        -- A creature GUID (CHAT_MSG_MONSTER_*) has no class, and a secret GUID
        -- cannot be compared: both take the default colour.
        local color = defaultColor
        if guid ~= nil and not _G.issecretvalue(guid) and guid ~= "" then
            local _, class = _G.GetPlayerInfoByGUID(guid)
            local classColor = class and _G.CUSTOM_CLASS_COLORS[class]
            if classColor then
                color = classColor.colorStr
            end
        end
        nameText:SetFormattedText("|c%s%s|r", color, name)
    end
    function Hook.ChatBubble_OnEvent(self, event, msg, sender, _, _, _, _, _, _, _, _, _, guid)
        if _G.GetCVarBool(chatBubbleEvents[event]) then
            self.elapsed = 0
            self.msg = GetSafeMessageText(msg)
            self.sender = GetSafeSenderName(sender) -- Only show realm if it's not yours
            self.guid = guid
            self:Show()
        end
    end
    function Hook.ChatBubble_OnUpdate(self, elapsed)
        self.elapsed = self.elapsed + elapsed
        local chatbubble = FindChatBubble(self.msg)
        if chatbubble or self.elapsed > 0.3 then
            self:Hide()
            if chatbubble then
                Hook.ChatBubble_SetName(chatbubble, self.guid, self.sender)
            end
        end
    end
end

do --[[ FrameXML\ChatBubbleTemplates.xml ]]
    -- The bubble is a NineSlicePanelTemplate frame (layout "ChatBubble") that
    -- the client pools and reuses. NineSliceUtil.ApplyLayout runs only in its
    -- OnLoad, so the pieces stay cleared once SetTexture("") has run.
    local nineSlicePieces = {
        "TopLeftCorner", "TopRightCorner", "BottomLeftCorner", "BottomRightCorner",
        "TopEdge", "BottomEdge", "LeftEdge", "RightEdge", "Center",
    }

    function Skin.ChatBubbleTemplate(Frame)
        if bubbleNames[Frame] then return end

        for _, pieceName in ipairs(nineSlicePieces) do
            local piece = Frame[pieceName]
            if piece then
                piece:SetTexture("")
            end
        end

        local bg = Frame:CreateTexture(nil, "BACKGROUND", nil, -1)
        bg:SetColorTexture(Color.black.r, Color.black.g, Color.black.b, 0.85)
        bg:SetAllPoints()

        Frame:SetScale(_G.UIParent:GetScale())

        local tail = Frame.Tail
        tail:SetColorTexture(0, 0, 0) -- static: not a theme color
        tail:SetVertexOffset(1, 0, -5)
        tail:SetVertexOffset(2, 16, -5)
        tail:SetVertexOffset(3, 0, -5)
        tail:SetVertexOffset(4, 0, -5)

        local name = Frame:CreateFontString(nil, "BORDER")
        name:SetPoint("TOPLEFT", 5, 5)
        name:SetPoint("BOTTOMRIGHT", Frame, "TOPRIGHT", -5, -5)
        name:SetJustifyH("LEFT")
        name:SetFontObject(_G.Game12Font_o1)
        bubbleNames[Frame] = name
    end
end

function private.FrameXML.ChatBubbleTemplates()
    local bubbleHook = _G.CreateFrame("Frame")
    bubbleHook:SetScript("OnEvent", Hook.ChatBubble_OnEvent)
    bubbleHook:SetScript("OnUpdate", Hook.ChatBubble_OnUpdate)
    bubbleHook:Hide()

    for event in next, chatBubbleEvents do
        bubbleHook:RegisterEvent(event)
    end
end
