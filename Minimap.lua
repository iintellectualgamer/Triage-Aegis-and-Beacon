local _, addon = ...

local button, signal, signalVisible
local defaultAngle = -0.38
local dragging, dragElapsed
local minimapEmblems = {
    radiant = {
        texture = "Interface\\AddOns\\TriageAegisBeacon\\Media\\MinimapIcon",
        bg = { 0.05, 0.14, 0.36, 0.95 },
        border = { 0.92, 0.76, 0.34, 0.95 },
        tint = { 1, 1, 1 },
        desat = false,
        borderSize = 1,
        inset = 1,
    },
    slate = {
        texture = "Interface\\AddOns\\TriageAegisBeacon\\Media\\MinimapIcon",
        bg = { 0.04, 0.11, 0.14, 0.98 },
        border = { 0.45, 0.92, 0.86, 1.0 },
        tint = { 0.62, 0.92, 0.90 },
        desat = true,
        borderSize = 2,
        inset = 2,
    },
    aegis = {
        texture = "Interface\\Icons\\INV_Shield_06",
        bg = { 0.08, 0.12, 0.16, 0.96 },
        border = { 0.95, 0.78, 0.32, 1.0 },
        tint = { 1, 0.96, 0.86 },
        desat = false,
        borderSize = 2,
        inset = 2,
    },
    beacon = {
        texture = "Interface\\Icons\\Ability_Paladin_BeaconofLight",
        bg = { 0.07, 0.12, 0.22, 0.96 },
        border = { 0.98, 0.86, 0.42, 1.0 },
        tint = { 1, 0.98, 0.90 },
        desat = false,
        borderSize = 2,
        inset = 2,
    },
    star = {
        texture = "Interface\\Icons\\Spell_Holy_HolyNova",
        bg = { 0.06, 0.13, 0.34, 0.96 },
        border = { 0.56, 0.86, 1.0, 1.0 },
        tint = { 0.88, 0.95, 1.0 },
        desat = false,
        borderSize = 2,
        inset = 2,
    },
}

local function ApplyMinimapStyle(previewEmblem, previewSize)
    if not button or InCombatLockdown() then return end
    local app = addon.db and addon.db.appearance
    local size = previewSize or (app and app.minimapSize) or 28
    if size ~= 22 and size ~= 28 and size ~= 32 then size = 28 end
    button:SetSize(size, size)
    local styleKey = previewEmblem or (app and app.minimapEmblem) or "radiant"
    local style = minimapEmblems[styleKey] or minimapEmblems.radiant
    button.activeTint = style.tint or { 1, 1, 1 }
    local inset = style.inset or 1
    local bSize = style.borderSize or 1
    if button.bg then button.bg:SetColorTexture(unpack(style.bg)) end
    if button.icon then
        button.icon:ClearAllPoints()
        button.icon:SetPoint("TOPLEFT", button, "TOPLEFT", inset, -inset)
        button.icon:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -inset, inset)
        button.icon:SetTexture(style.texture)
        if button.icon.SetDesaturated then
            button.icon:SetDesaturated(style.desat == true)
        end
        button.icon:SetVertexColor(unpack(button.activeTint))
        if style.texture:find("Interface\\Icons\\", 1, true) then
            button.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        else
            button.icon:SetTexCoord(0, 1, 0, 1)
        end
    end
    if button.borders then
        for idx, b in ipairs(button.borders) do
            b:SetColorTexture(unpack(style.border))
            if idx <= 2 then b:SetHeight(bSize) else b:SetWidth(bSize) end
        end
    end
end

function addon.PreviewMinimapStyle(emblem, size)
    ApplyMinimapStyle(emblem, size)
end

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
        ApplyMinimapStyle()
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
    button.bg = bg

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
    button.borders = { borderTop, borderBottom, borderLeft, borderRight }

    local highlight = button:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetAllPoints(button)
    highlight:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
    highlight:SetBlendMode("ADD")
    button:SetHighlightTexture(highlight)

    button:HookScript("OnMouseDown", function(self)
        local t = self.activeTint or { 1, 1, 1 }
        self.icon:SetVertexColor(t[1] * 0.82, t[2] * 0.82, t[3] * 0.82)
    end)
    button:HookScript("OnMouseUp", function(self)
        local t = self.activeTint or { 1, 1, 1 }
        self.icon:SetVertexColor(t[1], t[2], t[3])
    end)
    button:HookScript("OnHide", function(self)
        local t = self.activeTint or { 1, 1, 1 }
        self.icon:SetVertexColor(t[1], t[2], t[3])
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
