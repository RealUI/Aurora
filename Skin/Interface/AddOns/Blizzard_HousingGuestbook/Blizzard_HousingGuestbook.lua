local _, private = ...
if private.shouldSkip() then return end

--[[ Lua Globals ]]
-- luacheck: globals ipairs

--[[ Core ]]
local Aurora = private.Aurora
local Skin = Aurora.Skin

--[[ New in 12.2.0. The page stays Blizzard's: the paper, the title on it and
    the messages in dark ink are what the window is for. The skin takes the
    frame around it, the buttons and the dialog. The messages are pooled and
    are not touched. ]]
do --[[ AddOns\Blizzard_HousingGuestbook\Blizzard_HousingGuestbook.xml ]]
    function Skin.GuestbookMessageEntryDialogTemplate(Frame)
        Skin.TranslucentFrameTemplate(Frame)
        Skin.UIPanelCloseButton(Frame.CloseButton)
        -- Into the corner of the backdrop, which is 7 inside the frame
        Frame.CloseButton:SetPoint("TOPRIGHT", -5.8, -7)
        Skin.HousingBlueprintShareCodeBox(Frame.MessageEditBox)
        Skin.UIPanelButtonTemplate(Frame.SignButton)
        Skin.UIPanelButtonTemplate(Frame.CancelButton)
    end
end

function private.AddOns.Blizzard_HousingGuestbook()
    local HousingGuestbookFrame = _G.HousingGuestbookFrame

    Skin.PortraitFrameTemplate(HousingGuestbookFrame)

    -- PortraitFrameTemplate has a close button and the frame declares another
    -- of the same name, which takes the CloseButton key and the same place.
    -- The first one still shows its red art, so it goes.
    local CloseButton = HousingGuestbookFrame.CloseButton
    for _, child in ipairs({HousingGuestbookFrame:GetChildren()}) do
        if child ~= CloseButton and child:GetName() == CloseButton:GetName() then
            child:Hide()
        end
    end

    -- The green band between the title bar and the page
    HousingGuestbookFrame.BackgroundTop:SetAlpha(0)

    Skin.UIPanelButtonTemplate(HousingGuestbookFrame.SignButton)

    -- As on the spell book, but the page number keeps its ink: it is on paper
    local PagingControls = HousingGuestbookFrame.PagedContent.PagingControls
    Skin.TaintSafeNavButton(PagingControls.PrevPageButton, "arrowLeft")
    Skin.TaintSafeNavButton(PagingControls.NextPageButton, "arrowRight")

    Skin.GuestbookMessageEntryDialogTemplate(HousingGuestbookFrame.MessageEntryDialog)
end
