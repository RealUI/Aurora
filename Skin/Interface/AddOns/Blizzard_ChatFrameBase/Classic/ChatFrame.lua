local _, private = ...
if private.shouldSkip() then return end

--[[ Lua Globals ]]
-- luacheck: globals ipairs

--[[ Core ]]
local Aurora = private.Aurora
local Hook, Skin = Aurora.Hook, Aurora.Skin
local Color = Aurora.Color

-- B261 (task 5.2): chat edit boxes whose UpdateHeader is hooked. Was
-- `_auroraHeaderHooked` on the Blizzard edit box. The edit boxes belong to
-- the chat frames, which are never released; weak keys all the same.
local headerHooked = _G.setmetatable({}, {__mode = "k"})

--[[ Classic-family chat frame base (era/TBC/Mists share this Classic file).
    Evidence: wow-ui-source-*/Interface/AddOns/Blizzard_ChatFrameBase/
    Classic/ChatFrame.xml — the 1.15+ editbox already carries the
    retail-style focus textures (focusLeft/Right/Mid parentKeys) alongside
    the named $parentLeft/Right/Mid border art. The channel-target API here
    is ChatEdit_GetChannelTarget (no ChatFrameUtil on classic).
]]

do --[[ Classic\ChatFrame.lua ]]
    -- Recolor the Aurora editbox border to the active chat type's color
    function Hook.ChatEdit_UpdateHeader(editBox)
        if not editBox.SetBackdropBorderColor then return end

        local chatType = editBox:GetAttribute("chatType")
        if not chatType then
            editBox:SetBackdropBorderColor(Color.frame)
            return
        end

        -- B330: VOICE_TEXT has no colour in ChatTypeInfo
        -- (ChatTypeInfoConstants.lua:90); resolve it the way Blizzard's
        -- UpdateHeader does (Blizzard_ChatFrameBase/Shared/ChatFrameEditBox.lua:608-613
        -- on era, TBC anniversary and Mists classic). The function can be
        -- missing this early, so check it first.
        local info
        if chatType == "VOICE_TEXT" and _G.VoiceTranscription_GetChatTypeAndInfo then
            chatType, info = _G.VoiceTranscription_GetChatTypeAndInfo()
        else
            info = _G.ChatTypeInfo[chatType]
        end

        if chatType == "CHANNEL" then
            local localID, channelName = _G.GetChannelName(_G.ChatEdit_GetChannelTarget(editBox))
            if channelName then
                info = _G.ChatTypeInfo["CHANNEL"..localID]
            end
        end

        if info and info.r then
            editBox:SetBackdropBorderColor(info.r, info.g, info.b)
        end
    end
end

do --[[ Classic\ChatFrame.xml ]]
    function Skin.ChatFrameTemplate(ScrollingMessageFrame) -- luacheck: ignore
        -- no permanent scrollbar on the classic chat frame
    end
    function Skin.ChatFrameEditBoxTemplate(EditBox)
        Skin.FrameTypeEditBox(EditBox)

        local name = EditBox:GetName()
        _G[name.."Left"]:Hide()
        _G[name.."Right"]:Hide()
        _G[name.."Mid"]:Hide()

        -- The wow-ui-source dump has focus textures on this template, but
        -- the live 1.15.8 client does not attach them — guard everything.
        for _, key in ipairs({"focusLeft", "focusRight", "focusMid"}) do
            local texture = EditBox[key] or _G[name..key:gsub("^f", "F")]
            if texture then
                texture:SetAlpha(0)
            end
        end

        EditBox.header:SetPoint("LEFT", 10, 0)
    end
end

function private.SharedXML.ChatFrame()
    if private.disabled.chat then return end

    -- 1.15.9 convergence: Blizzard calls editBox:UpdateHeader() (mixin
    -- method); the surviving ChatEdit_UpdateHeader global is a never-called
    -- Blizzard_DeprecatedChatInfo alias. Mixin methods are copied onto
    -- frames at creation, so hook both: existing editbox instances, and
    -- the mixin table for frames created later (temporary chat windows).
    local function HookEditBox(editBox)
        if editBox and editBox.UpdateHeader and not headerHooked[editBox] then
            headerHooked[editBox] = true
            _G.hooksecurefunc(editBox, "UpdateHeader", Hook.ChatEdit_UpdateHeader)
        end
    end

    if _G.ChatFrameEditBoxMixin then
        _G.hooksecurefunc(_G.ChatFrameEditBoxMixin, "UpdateHeader", Hook.ChatEdit_UpdateHeader)

        local maxWindows = (_G.Constants and _G.Constants.ChatFrameConstants
            and _G.Constants.ChatFrameConstants.MaxChatWindows)
            or _G.NUM_CHAT_WINDOWS or 10
        for i = 1, maxWindows do
            HookEditBox(_G["ChatFrame"..i.."EditBox"])
        end
    else
        -- pre-convergence classic client: the global is still the real path
        _G.hooksecurefunc("ChatEdit_UpdateHeader", Hook.ChatEdit_UpdateHeader)
    end
end
