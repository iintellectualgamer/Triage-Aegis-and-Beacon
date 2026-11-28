local _, addon = ...

local button, signal, signalVisible
local defaultAngle = -0.38
local dragging, dragElapsed

local function PositionButton()
    if InCombatLockdown() then return end
    local x, y = Minimap:GetCenter()
    if not x or not y then return end
    local scale = Minimap:GetEffectiveScale() / UIParent:GetEffectiveScale()
    local angle = addon.db.minimapAngle
    if type(angle) ~= "number" or angle ~= angle or math.abs(angle) > 2 * math.pi then
        angle = defaultAngle
    end
    local horizontal = Minimap:GetWidth() / 2 + 3
    local vertical = Minimap:GetHeight() / 2 + 3
    button:ClearAllPoints()
    button:SetPoint("CENTER", UIParent, "BOTTOMLEFT", (x + math.cos(angle) * horizontal) * scale,
        (y + math.sin(angle) * vertical) * scale)
end

function addon.UpdateMinimap()
    if button and not InCombatLockdown() then
        if not dragging then button:SetAttribute("triage-dragging", nil) end
        PositionButton()
        button:SetShown(addon.db.appearance.minimap and Minimap:IsVisible())
    end
end

function addon.MinimapCommand(argument)
    if argument == "reset" then
        addon.db.minimapAngle = nil
        addon.db.appearance.minimap = true
    elseif argument == "show" or argument == "hide" then
        addon.db.appearance.minimap = argument == "show"
    elseif argument == "" then
        addon.db.appearance.minimap = not addon.db.appearance.minimap
    else
        addon.Print("/triage minimap [show, hide, reset]")
        return
    end
    addon.UpdateMinimap()
    if InCombatLockdown() then
        addon.Print("Minimap changes saved for after combat.")
    else
        addon.Print(addon.db.appearance.minimap and "Minimap button shown." or "Minimap button hidden.")
    end
end

local function DragButton(self, elapsed)
    if InCombatLockdown() or (IsMouseButtonDown and not IsMouseButtonDown("LeftButton")) then
        dragging = nil
        self:SetScript("OnUpdate", nil)
        if not InCombatLockdown() then self:SetAttribute("triage-dragging", nil) end
        return
    end
    dragElapsed = dragElapsed + elapsed
    if dragElapsed < 1 / 30 then return end
    dragElapsed = 0
    local centerX, centerY = Minimap:GetCenter()
    if not centerX or not centerY then
        return
    end
    local scale = Minimap:GetEffectiveScale()
    local cursorX, cursorY = GetCursorPosition()
    addon.db.minimapAngle = math.atan2(cursorY / scale - centerY, cursorX / scale - centerX)
    PositionButton()
end

function addon.FlashMinimapSignal()
    if not signal or not Minimap:IsVisible() then return false end
    if signalVisible then return true end
    signalVisible = true
    signal:SetAlpha(1)
    C_Timer.After(4, function()
        signalVisible = nil
        signal:SetAlpha(0)
    end)
    return true
end

function addon.BuildMinimap()
    if not Minimap then return end
    signal = Minimap:CreateTexture(nil, "OVERLAY", nil, 6)
    signal:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcon_4")
    signal:SetPoint("CENTER", Minimap, "CENTER", 0, 14)
    signal:SetSize(19, 19)
    signal:SetAlpha(0)
    button = CreateFrame("Button", "TriageAegisBeaconMinimap", UIParent,
        "SecureHandlerClickTemplate")
    button:SetSize(28, 28)
    button:SetFrameStrata("MEDIUM")
    button:SetFrameLevel(Minimap:GetFrameLevel() + 8)

    local bg = button:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(button)
    bg:SetColorTexture(0.05, 0.14, 0.36, 0.95)

    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("TOPLEFT", button, "TOPLEFT", 1, -1)
    icon:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -1, 1)
    icon:SetTexture("Interface\\AddOns\\TriageAegisBeacon\\Media\\MinimapIcon")
    button.icon = icon

    local borderTop = button:CreateTexture(nil, "OVERLAY")
    borderTop:SetPoint("TOPLEFT", button, "TOPLEFT", 0, 0)
    borderTop:SetPoint("TOPRIGHT", button, "TOPRIGHT", 0, 0)
    borderTop:SetHeight(1)
    borderTop:SetColorTexture(0.92, 0.76, 0.34, 0.95)
    local borderBottom = button:CreateTexture(nil, "OVERLAY")
    borderBottom:SetPoint("BOTTOMLEFT", button, "BOTTOMLEFT", 0, 0)
    borderBottom:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 0, 0)
    borderBottom:SetHeight(1)
    borderBottom:SetColorTexture(0.92, 0.76, 0.34, 0.95)
    local borderLeft = button:CreateTexture(nil, "OVERLAY")
    borderLeft:SetPoint("TOPLEFT", button, "TOPLEFT", 0, 0)
    borderLeft:SetPoint("BOTTOMLEFT", button, "BOTTOMLEFT", 0, 0)
    borderLeft:SetWidth(1)
    borderLeft:SetColorTexture(0.92, 0.76, 0.34, 0.95)
    local borderRight = button:CreateTexture(nil, "OVERLAY")
    borderRight:SetPoint("TOPRIGHT", button, "TOPRIGHT", 0, 0)
    borderRight:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 0, 0)
    borderRight:SetWidth(1)
    borderRight:SetColorTexture(0.92, 0.76, 0.34, 0.95)

    local highlight = button:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetAllPoints(button)
    highlight:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
    highlight:SetBlendMode("ADD")
    button:SetHighlightTexture(highlight)

    button:HookScript("OnMouseDown", function(self)
        self.icon:SetVertexColor(0.82, 0.82, 0.82)
    end)
    button:HookScript("OnMouseUp", function(self)
        self.icon:SetVertexColor(1, 1, 1)
    end)
    button:HookScript("OnHide", function(self)
        self.icon:SetVertexColor(1, 1, 1)
    end)

    addon.BindPanelButton(button, "toggle", true)
    button:RegisterForDrag("LeftButton")
    button:SetScript("OnDragStart", function(self)
        if addon.CanEdit() then
            dragging = true
            dragElapsed = 0
            self:SetAttribute("triage-dragging", true)
            self:SetScript("OnUpdate", DragButton)
        end
    end)
    button:HookScript("OnHide", function(self)
        if dragging then
            dragging = nil
            self:SetScript("OnUpdate", nil)
            if not InCombatLockdown() then self:SetAttribute("triage-dragging", nil) end
        end
    end)
    button:SetScript("OnDragStop", function(self)
        self:SetScript("OnUpdate", nil)
        dragging = nil
        C_Timer.After(0, function()
            if not InCombatLockdown() and not dragging then self:SetAttribute("triage-dragging", nil) end
        end)
    end)
    button:HookScript("OnClick", function(_, mouse)
        if mouse == "RightButton" then addon.OpenSettings() end
    end)
    addon.Tooltip(button, addon.title, "Left-click: Show or hide panel\nRight-click: Open Settings\nDrag: Move around minimap (out of combat)")
    Minimap:HookScript("OnSizeChanged", addon.UpdateMinimap)
    Minimap:HookScript("OnShow", addon.UpdateMinimap)
    Minimap:HookScript("OnHide", addon.UpdateMinimap)
    local events = CreateFrame("Frame")
    events:RegisterEvent("UI_SCALE_CHANGED")
    events:RegisterEvent("DISPLAY_SIZE_CHANGED")
    events:SetScript("OnEvent", addon.UpdateMinimap)
    addon.UpdateMinimap()
end
