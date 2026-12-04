local _, private = ...
if private.shouldSkip() then return end

--[[ Lua Globals ]]
-- luacheck: globals

--[[ Core ]]
local F = _G.unpack(private.Aurora)
local Skin = private.Aurora.Skin

-- /run TradeFrame_OnEvent(TradeFrame, "TRADE_SHOW")
function private.FrameXML.TradeFrame()
    local function SkinHighlightFrames(user)
        local name = "TradeHighlight" .. user
        local frame = _G[name]
        for i = 1, 2 do
            if i == 2 then
                name = name .. "Enchant"
                frame = _G[name]
                frame:SetPoint("TOPLEFT", "Trade"..user.."Item7", -5, 17)
                frame:SetPoint("BOTTOMRIGHT", "Trade"..user.."Item7", 2, -5)
            else
                frame:SetPoint("TOPLEFT", "Trade"..user.."Item1", -5, 5)
                frame:SetPoint("BOTTOMRIGHT", "Trade"..user.."Item6", 2, -5)
            end

            _G[name.."Top"]:Hide()
            _G[name.."Bottom"]:Hide()
            _G[name.."Middle"]:Hide()

            F.CreateBD(frame, 0)
            frame:SetBackdropColor(0, 1, 0, 0.3)
            frame:SetBackdropBorderColor(0, 1, 0, 0.9)
        end
    end
    local function SkinTradeItems(user)
        local prefix = "Trade"..user
        Skin.InsetFrameTemplate(_G[prefix.."ItemsInset"])
        Skin.InsetFrameTemplate(_G[prefix.."EnchantInset"])

        prefix = prefix.."Item"
        -- Blizzard's own rows (-89 start, -7 apart, -28 before the enchant
        -- slot). The player's gold input is forbidden and cannot move, and it
        -- sits at -61 to about -81, so the slots start below it.
        local xOfs, yOfs
        if user == "Player" then
            xOfs, yOfs = 11, -89
        else
            xOfs, yOfs = 183, -89
        end

        for i = 1, _G.MAX_TRADE_ITEMS do
            local name = prefix..i
            local frame = _G[name]
            _G[name.."SlotTexture"]:Hide()

            local itemButton = _G[name.."ItemButton"]
            Skin.FrameTypeItemButton(itemButton)

            local nameFrame = _G[name.."NameFrame"]
            nameFrame:SetAlpha(0)

            local bg = _G.CreateFrame("Frame", nil, itemButton)
            bg:SetPoint("TOP", itemButton.icon, 0, 1)
            bg:SetPoint("BOTTOM", itemButton.icon, 0, -1)
            bg:SetPoint("LEFT", itemButton.icon, "RIGHT", 2, 0)
            bg:SetPoint("RIGHT", nameFrame, -4, 0)
            F.CreateBD(bg, .2)

            if i == 1 then
                frame:SetPoint("TOPLEFT", xOfs, yOfs)
            elseif i == 7 then
                frame:SetPoint("TOPLEFT", _G[prefix .. i - 1], "BOTTOMLEFT", 0, -28)
                local icon = _G.select(4, frame:GetRegions())
                icon:SetTexture([[Interface/Icons/INV_Potion_07]])
                icon:SetTexCoord(.08, .92, .08, .92)
                icon:SetDesaturated(true)
                icon:SetAllPoints(itemButton.icon)
            else
                frame:SetPoint("TOPLEFT", _G[prefix .. i - 1], "BOTTOMLEFT", 0, -7)
            end
            itemButton._auroraNameBG = bg
        end
    end

    Skin.ButtonFrameTemplate(_G.TradeFrame)

    if private.isClassic then
        _G.TradeFramePlayerPortrait:Hide()
    end
    _G.TradeFrameTradeButton:SetPoint("BOTTOMRIGHT", -84, 4)
    Skin.UIPanelButtonTemplate(_G.TradeFrameTradeButton)
    Skin.UIPanelButtonTemplate(_G.TradeFrameCancelButton)

    --[[ Player ]]--
    -- Same box as the recipient's name below. A bare SetPoint("TOPLEFT")
    -- anchored to the name's parent header frame, not the trade frame, so
    -- the two names sat at different heights.
    _G.TradeFramePlayerNameText:ClearAllPoints()
    _G.TradeFramePlayerNameText:SetPoint("TOPLEFT", _G.TradeFrame, "TOPLEFT", 0, 0)
    _G.TradeFramePlayerNameText:SetPoint("BOTTOMRIGHT", _G.TradeFrame, "TOPLEFT", 172, -29)

    -- TradePlayerInputMoneyFrame is NOT touched: Blizzard forbids it
    -- (TradeFrame_OnLoad SetForbidden, since 11.1.0, Forever too) and any call
    -- on it from addon code errors with "bad self", which stopped this whole
    -- skin. Its inset stays in Blizzard's band (-58 to -82) around it.
    Skin.InsetFrameTemplate(_G.TradePlayerInputMoneyInset)

    SkinHighlightFrames("Player")
    SkinTradeItems("Player")

    --[[ Recipient ]]--
    if private.isRetail then
        _G.TradeFrame.RecipientOverlay.portrait:Hide()
        _G.TradeFrame.RecipientOverlay.portraitFrame:Hide()
    else
        _G.TradeFrameRecipientPortrait:Hide()
        _G.TradeRecipientPortraitFrame:Hide()
    end
    _G.TradeRecipientBotLeftCorner:Hide()
    _G.TradeRecipientLeftBorder:Hide()
    _G.TradeRecipientBG:Hide()

    _G.TradeRecipientBG:SetPoint("TOPLEFT", _G.TradeFrame, "TOPRIGHT", -172, 0)

    _G.TradeFrameRecipientNameText:SetPoint("TOPLEFT", _G.TradeFrame, "TOPRIGHT", -172, 0)
    _G.TradeFrameRecipientNameText:SetPoint("BOTTOMRIGHT", _G.TradeFrame, "TOPRIGHT", 0, -29)

    Skin.InsetFrameTemplate(_G.TradeRecipientMoneyInset)
    -- Blizzard's anchors, the same band as the player's gold input.
    Skin.ThinGoldEdgeTemplate(_G.TradeRecipientMoneyBg)

    SkinHighlightFrames("Recipient")
    SkinTradeItems("Recipient")
end
