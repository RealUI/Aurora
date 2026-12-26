local _, private = ...
if private.shouldSkip() then return end

--[[ Lua Globals ]]
-- luacheck: globals next

--[[ Core ]]
local Aurora = private.Aurora
local Base, Skin = Aurora.Base, Aurora.Skin
local Color = Aurora.Color

function private.AddOns.Blizzard_HousingHouseSettings()
    ----
    -- HousingHouseSettingsFrame
    ----
    local Frame = _G.HousingHouseSettingsFrame

    Base.SetBackdrop(Frame, Color.frame)

    -- Hide decorative textures
    Frame.Background:SetAlpha(0)
    Frame.WoodHeader:SetAlpha(0)
    Frame.Header:SetAlpha(0)
    Frame.PlantDecoLeft:SetAlpha(0)
    Frame.Spacer:SetAlpha(0)
    if Frame.Spacer2 then Frame.Spacer2:SetAlpha(0) end -- 12.2.0

    if Frame.CloseButton then
        Skin.UIPanelCloseButton(Frame.CloseButton)
    end

    -- HouseOwnerDropdown (WowStyle1DropdownTemplate)
    Skin.WowStyle1ArrowDropdownTemplate(Frame.HouseOwnerDropdown)

    -- Who may do what: a dropdown each. Up to 12.1.7 there are two, with
    -- checkboxes in Options; 12.2.0 has four and no checkboxes (B428).
    for _, key in next, {"PlotAccess", "HouseAccess", "BlueprintExport", "GuestbookAccess"} do
        local Access = Frame[key]
        if Access then
            Skin.DropdownButton(Access.AccessTypeDropdown)

            -- Made in SetupOptions, called from OnLoad, so before ADDON_LOADED
            if Access.Options then
                for _, child in next, {Access.Options:GetChildren()} do
                    if child.Checkbox then
                        Skin.FrameTypeCheckButton(child.Checkbox)
                    end
                end
            end
        end
    end

    -- Buttons
    Skin.UIPanelButtonTemplate(Frame.SaveButton)
    Skin.UIPanelButtonTemplate(Frame.IgnoreListButton)
    Skin.UIPanelButtonTemplate(Frame.AbandonHouseButton)
    if Frame.VisitCodeButton then -- 12.2.0
        Skin.UIPanelButtonTemplate(Frame.VisitCodeButton)
        Skin.HousingBlueprintShareCodeBox(Frame.VisitCodeEditBoxContainer.VisitCodeBox)
        Skin.SquareIconButtonTemplate(Frame.VisitCodeEditBoxContainer.ClipboardButton)
        Skin.SquareIconButtonTemplate(Frame.VisitCodeEditBoxContainer.RefreshButton)
    end

    ----
    -- AbandonHouseConfirmationDialog
    ----
    local Dialog = _G.AbandonHouseConfirmationDialog

    Skin.FrameTypeFrame(Dialog)
    Skin.FrameTypeButton(Dialog.ConfirmButton)
    Skin.FrameTypeButton(Dialog.CancelButton)
end
