local addonName, addon = ...

if addonName ~= "TriageAegisBeacon" then return end

addon.title = "Triage - Aegis & Beacon"
addon.chatPrefix = "[" .. addon.title .. "] "
addon.creator = {
    name = "iintellectualgamer",
    email = "iintellectualgamer@gmail.com",
    project = "https://www.curseforge.com/wow/addons/triage-aegis-beacon",
    characters = "Wissegmini-Kil'jaeden & Wwiisseegemi-Tichondrius",
    testCharacters = {
        { "Wissegmini-Kil'jaeden", "Human Paladin · Alliance · Midnight Season 2 Retail" },
        { "Wissegmini-Kil'jaeden", "Draenei Paladin · Alliance · Midnight Season 2 Retail · No footage used" },
        { "Wiisggemini-Kel'thuzad", "Goblin Shaman · Horde · Midnight Season 2 Retail" },
        { "Wiiseegemini-Wiiseegemini", "Troll Priest · Horde · WoW Forever" },
        { "Wwiisegemini-Wwiisegemini", "Horde · WoW Forever" },
    },
}
addon.width = 456
addon.inset = 16
addon.contentWidth = addon.width - addon.inset * 2
addon.raidWidth = 553
addon.raidGroupLimit = 8
addon.raidGroupSize = 5
addon.raidMemberLimit = addon.raidGroupLimit * addon.raidGroupSize

function addon.InAnyRaid()
    return IsInRaid() or (LE_PARTY_CATEGORY_INSTANCE and IsInRaid(LE_PARTY_CATEGORY_INSTANCE)) or false
end

function addon.ForEachRaidMember(visit)
    for index = 1, addon.raidMemberLimit do
        local unit = "raid" .. index
        local exists = UnitExists(unit)
        if not (issecretvalue and issecretvalue(exists)) and exists then visit(unit, index) end
    end
end

addon.solidTexture = "Interface\\Buttons\\WHITE8X8"
addon.color = {
    panel = { 0.051, 0.098, 0.118, 0.98 },
    header = { 0.082, 0.145, 0.165, 1 },
    border = { 0.19, 0.32, 0.35, 1 },
    button = { 0.10, 0.19, 0.22, 1 },
    selected = { 0.17, 0.31, 0.32, 1 },
    accent = { 0.96, 0.79, 0.46, 1 },
    dim = { 0.70, 0.79, 0.81, 1 },
    text = { 0.92, 0.96, 0.96, 1 },
}
addon.GroupChatEvents = {
    CHAT_MSG_PARTY = "PARTY",
    CHAT_MSG_PARTY_LEADER = "PARTY",
    CHAT_MSG_RAID = "RAID",
    CHAT_MSG_RAID_LEADER = "RAID",
    CHAT_MSG_INSTANCE_CHAT = "INSTANCE_CHAT",
    CHAT_MSG_INSTANCE_CHAT_LEADER = "INSTANCE_CHAT",
}

function addon.WatchGroupChat(frame, enabled)
    for event in pairs(addon.GroupChatEvents) do
        if enabled then
            addon.TryRegisterEvent(frame, event)
        else
            frame:UnregisterEvent(event)
        end
    end
end

local nextGroupNotice = 0
function addon.AutomaticGroupNoticeDelay()
    return math.max(0, nextGroupNotice - GetTime())
end

function addon.RecordAutomaticGroupNotice()
    nextGroupNotice = GetTime() + 30
end

function addon.Print(message)
    DEFAULT_CHAT_FRAME:AddMessage("|cfff5c975" .. addon.title .. "|r " .. message)
end

function addon.ConfirmSettingsSave(status, message)
    status:SetText(message)
    addon.Print(message)
end

function addon.ReleaseLabel()
    local metadata = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
    local version = metadata and metadata(addonName, "Version") or "0.2.0"
    local build = metadata and metadata(addonName, "X-Build") or "29"
    return version .. " / " .. (build:match("^%d+$") and ("Build " .. build) or build)
end

local function PrintLoadCredit()
    if addon.db.showLoadCredits == false then return end
    local creator = addon.creator
    addon.Print(addon.ReleaseLabel() .. " Loaded (" .. creator.email .. " || Twitch & YouTube:  "
        .. creator.name .. " || " .. creator.characters .. ").  |cffa5dfd9/triage credits|r")
end

function addon.ChatIsOpen()
    local active = ChatFrameUtil and ChatFrameUtil.GetActiveWindow
    if active then return not not active() end
    return ChatEdit_GetActiveWindow and not not ChatEdit_GetActiveWindow() or false
end

local lastCombatNotice = 0
function addon.CanEdit()
    if InCombatLockdown() then
        local now = GetTime and GetTime() or 0
        if now - lastCombatNotice >= 4 then
            lastCombatNotice = now
            addon.Print("This control is available when combat ends.")
        end
        return false
    end
    return true
end

function addon.StylePanel(frame)
    frame:SetBackdrop({
        bgFile = addon.solidTexture,
        edgeFile = addon.solidTexture,
        edgeSize = 1,
    })
    frame:SetBackdropColor(unpack(addon.color.panel))
    frame:SetBackdropBorderColor(unpack(addon.color.border))
end

function addon.Label(parent, text, font, x, y, color)
    local label = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlightSmall")
    label:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    label:SetText(text)
    if color then
        label:SetTextColor(unpack(color))
    end
    return label
end

function addon.Button(parent, text, width, height, template)
    local button = CreateFrame("Button", nil, parent, template)
    button:SetSize(width, height)

    local base = button:CreateTexture(nil, "BACKGROUND")
    base:SetAllPoints()
    base:SetColorTexture(unpack(addon.color.button))
    button.surface = base

    local highlight = button:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetAllPoints()
    highlight:SetColorTexture(0.68, 0.91, 0.89, 0.14)
    button:SetHighlightTexture(highlight)

    if text then
        local label = button:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        label:SetPoint("CENTER")
        label:SetText(text)
        button.label = label
    end

    if template then
        button:RegisterForClicks("AnyDown", "AnyUp")
    end
    return button
end

function addon.Tab(parent, text, width, height, side, template)
    local tab = addon.Button(parent, text, width, height, template)
    local edge = tab:CreateTexture(nil, "ARTWORK")
    edge:SetColorTexture(unpack(addon.color.accent))
    if side then
        edge:SetPoint("TOPLEFT")
        edge:SetPoint("BOTTOMLEFT")
        edge:SetWidth(3)
        tab.label:ClearAllPoints()
        tab.label:SetPoint("LEFT", tab, "LEFT", 13, 0)
    else
        edge:SetPoint("BOTTOMLEFT")
        edge:SetPoint("BOTTOMRIGHT")
        edge:SetHeight(2)
    end
    tab.edge = edge
    addon.SelectTab(tab, false)
    return tab
end

function addon.SelectTab(tab, selected)
    tab.edge:SetShown(selected)
    tab.surface:SetColorTexture(unpack(selected and addon.color.selected or addon.color.button))
    tab.label:SetTextColor(unpack(selected and addon.color.accent or addon.color.text))
end

function addon.HeaderBand(frame, height)
    local background = frame:CreateTexture(nil, "BACKGROUND")
    background:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -1)
    background:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -1, -1)
    background:SetHeight(height)
    background:SetColorTexture(unpack(addon.color.header))
end

function addon.CreateBindingButton(action, label)
    local name = "TriageBeaconKey" .. action
    _G["BINDING_NAME_CLICK " .. name .. ":LeftButton"] = label
    local button = CreateFrame("Button", name, UIParent, "SecureActionButtonTemplate")
    button:RegisterForClicks("AnyDown", "AnyUp")
    return button
end

function addon.OpenKeybindings()
    if not addon.CanEdit() then
        return
    end
    local category = Settings and (Settings.KEYBINDINGS_CATEGORY_ID or KEYBINDINGS_CATEGORY_ID)
    if category and Settings.OpenToCategory then
        Settings.OpenToCategory(category)
    else
        addon.Print("Choose Options > Keybindings and look for " .. addon.title .. ".")
    end
end

function addon.ShowHealingTooltips()
    return not InCombatLockdown() or addon.db.appearance.combatTooltips
end

function addon.ClearHealingTooltip()
    if addon.db.appearance.combatTooltips or not GameTooltip.GetOwner then return end
    local owner = GameTooltip:GetOwner()
    if owner and owner.triageHealingTooltip then GameTooltip:Hide() end
end

local function ChooseTooltipAnchor(frame)
    local isCheck = frame.GetObjectType and frame:GetObjectType() == "CheckButton"
    if isCheck then
        -- Anchor checkbox tooltips clear above the stacked checkbox column so neighboring rows stay visible and clickable.
        local cx = frame.GetCenter and select(1, frame:GetCenter())
        local uiW = UIParent and UIParent.GetWidth and UIParent:GetWidth() or 1200
        if cx and uiW and cx > uiW * 0.58 then
            return "ANCHOR_TOPLEFT", -4, 6
        end
        return "ANCHOR_TOPLEFT", 20, 6
    end
    local uiW = UIParent and UIParent.GetWidth and UIParent:GetWidth() or 1200
    local cx = frame.GetCenter and select(1, frame:GetCenter())
    local panel = addon.panel
    if panel and panel:IsShown() and panel.GetCenter then
        local cur = frame
        local inMainPanel = false
        while cur do
            if cur == panel then inMainPanel = true; break end
            cur = cur.GetParent and cur:GetParent()
        end
        if inMainPanel then
            local px = select(1, panel:GetCenter())
            if px and uiW and px > uiW * 0.5 then
                return "ANCHOR_LEFT", -6, 0
            end
        end
    end
    if cx and uiW and cx > uiW * 0.65 then
        return "ANCHOR_LEFT", -6, 0
    end
    return "ANCHOR_RIGHT", 4, 0
end

function addon.Tooltip(frame, title, detail, canShow)
    if canShow then frame.triageHealingTooltip = true end
    local function Show(self)
        if canShow and not canShow() then return end
        local anchor, ox, oy = ChooseTooltipAnchor(self)
        GameTooltip:SetOwner(self, anchor, ox or 0, oy or 0)
        GameTooltip:SetText(type(title) == "function" and title(self) or title)
        local text = detail
        if type(detail) == "function" then
            text = detail()
        end
        GameTooltip:AddLine(text, 1, 1, 1, true)
        GameTooltip:Show()
    end
    frame:SetScript("OnEnter", Show)
    frame:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)
    return Show
end

local validPoints = {
    TOPLEFT = true, TOP = true, TOPRIGHT = true,
    LEFT = true, CENTER = true, RIGHT = true,
    BOTTOMLEFT = true, BOTTOM = true, BOTTOMRIGHT = true,
}

local function PlacePanel(panel)
    local position = addon.db.position
    panel:ClearAllPoints()
    if type(position) == "table" and validPoints[position.point] and validPoints[position.relativePoint]
        and type(position.x) == "number" and type(position.y) == "number" then
        panel:SetPoint(position.point, UIParent, position.relativePoint, position.x, position.y)
    else
        panel:SetPoint("RIGHT", UIParent, "RIGHT", -36, 34)
    end
end

local moving = false

local function FinishMoving()
    if moving and not InCombatLockdown() then
        moving = false
        local panel = addon.panel
        panel:StopMovingOrSizing()
        local point, _, relativePoint, x, y = panel:GetPoint(1)
        addon.db.position = { point = point, relativePoint = relativePoint, x = x, y = y }
    end
end

function addon.ResetPanelPosition()
    if not addon.panel or not addon.CanEdit() then return false end
    FinishMoving()
    addon.db.position = nil
    PlacePanel(addon.panel)
    addon.PanelAction("show")
    return true
end

local layoutOrder = { "healing", "raid", "markers", "full" }
local layouts = {
    healing = { label = "Party" },
    raid = { label = "Raid" },
    markers = { label = "Markers" },
    full = { label = "Combined" },
}
local panelHeaderHeight = 124

local function BuildPanel()
    if type(TriageAegisBeaconDB) ~= "table" then
        TriageAegisBeaconDB = {}
    end
    addon.db = TriageAegisBeaconDB
    addon.db.quietGroup = addon.db.quietGroup == true
    addon.db.spells = type(addon.db.spells) == "table" and addon.db.spells or {}
    addon.InitializeAppearance()

    local panel = CreateFrame("Frame", "TriageAegisBeaconPanel", UIParent,
        "BackdropTemplate,SecureHandlerAttributeTemplate")
    addon.panel = panel
    panel:SetSize(addon.width, 495)
    panel:SetFrameStrata("MEDIUM")
    panel:SetMovable(true)
    panel:SetClampedToScreen(true)
    addon.StylePanel(panel)
    addon.HeaderBand(panel, 39)
    panel:SetScale(addon.db.appearance.scale)
    panel:SetAlpha(addon.db.appearance.opacity / 100)
    PlacePanel(panel)

    local handle = CreateFrame("Frame", nil, panel)
    handle:SetPoint("TOPLEFT", panel, "TOPLEFT", addon.inset, -5)
    handle:SetSize(270, 34)
    handle:EnableMouse(true)
    handle:RegisterForDrag("LeftButton")
    handle:SetScript("OnDragStart", function()
        if addon.db.appearance and addon.db.appearance.lockPosition then
            addon.Print("Panel position is locked. Unlock it in Settings > Appearance.")
            return
        end
        if addon.CanEdit() then
            moving = true
            panel:StartMoving()
        end
    end)
    handle:SetScript("OnDragStop", FinishMoving)
    addon.Label(handle, addon.title, "GameFontHighlightLarge", 0, -8, addon.color.accent)

    local close = addon.Button(panel, "x", 26, 26, "SecureHandlerClickTemplate")
    close:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -addon.inset, -10)
    close.label:SetFontObject(GameFontHighlight)
    addon.BindPanelButton(close, "hide")
    addon.Tooltip(close, "Hide " .. addon.title, "Left-click the Triage minimap beacon or type /triage show to open the panel again.")

    local minimize = addon.Button(panel, "-", 26, 26, "SecureHandlerClickTemplate")
    minimize:SetPoint("RIGHT", close, "LEFT", -5, 0)
    minimize.label:SetFontObject(GameFontHighlight)
    addon.BindPanelButton(minimize, "collapse-toggle")
    addon.Tooltip(minimize, "Minimize or expand", "Collapse to the title bar or expand back to your full panel.")
    panel.minimizeButton = minimize

    local settings = addon.Button(panel, "Settings", 72, 26)
    settings:SetPoint("RIGHT", minimize, "LEFT", -5, 0)
    settings:SetScript("OnClick", function()
        addon.OpenSettings()
    end)
    addon.Tooltip(settings, "Settings", "Open Triage settings, Quick Setup, click-casting, alerts, and appearance.")

    local buffPill = addon.Button(panel, "", 92, 22, "SecureActionButtonTemplate")
    buffPill:SetPoint("RIGHT", settings, "LEFT", -5, 0)
    buffPill:SetAttribute("useOnKeyDown", false)
    buffPill:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    buffPill.surface:SetColorTexture(0.24, 0.20, 0.08, 0.96)
    buffPill.label:SetTextColor(1, 0.85, 0.42, 1)
    buffPill:Hide()
    addon.buffPill = buffPill

    local body = CreateFrame("Frame", nil, panel, "SecureHandlerBaseTemplate")
    body:SetAllPoints(panel)
    panel.body = body
    panel.layoutTabs = {}
    for index, key in ipairs(layoutOrder) do
        local tab = addon.Tab(body, layouts[key].label, 76, 26, false, "SecureHandlerClickTemplate")
        tab:SetPoint("TOPLEFT", body, "TOPLEFT", addon.inset + (index - 1) * 80, -47)
        addon.BindPanelButton(tab, key)
        panel.layoutTabs[key] = tab
    end

    panel.markerSection = CreateFrame("Frame", nil, body, "SecureHandlerBaseTemplate")
    panel.markerSection:SetWidth(addon.width)
    panel.markerSection:SetPoint("TOPLEFT", panel, "TOPLEFT", 0, -panelHeaderHeight)
    panel.healingSection = CreateFrame("Frame", nil, body, "SecureHandlerBaseTemplate")
    panel.healingSection:SetSize(addon.width, 259)
    panel.raidSection = CreateFrame("Frame", nil, body, "SecureHandlerBaseTemplate")
    panel.raidSection:SetWidth(addon.raidWidth)
    panel.raidSection:SetPoint("TOPLEFT", body, "TOPLEFT", 0, -panelHeaderHeight)
    addon.BuildMarkers(panel.markerSection)
    addon.BuildHealing(panel.healingSection)
    addon.BuildRaid(panel.raidSection)
    addon.BuildRangeAlerts(body)
    addon.InitializeBuffCoverage()
    addon.InitializePanelControls(panel, layouts[addon.db.layout] and addon.db.layout or "healing", panelHeaderHeight)
    addon.RefreshHealingAppearance()
    addon.BuildMinimap()
    addon.EnsureAccountDB()
    addon.SaveCharacterSnapshot()
end

-- Warband / Account-Wide Profile Storage (TriageAegisBeaconAccountDB)
function addon.DeepCopy(value, seen)
    if type(value) ~= "table" then return value end
    seen = seen or {}
    if seen[value] then return seen[value] end
    local copy = {}
    seen[value] = copy
    for k, v in pairs(value) do
        copy[addon.DeepCopy(k, seen)] = addon.DeepCopy(v, seen)
    end
    return copy
end

function addon.EnsureAccountDB()
    if type(TriageAegisBeaconAccountDB) ~= "table" then
        TriageAegisBeaconAccountDB = {}
    end
    if type(TriageAegisBeaconAccountDB.characters) ~= "table" then
        TriageAegisBeaconAccountDB.characters = {}
    end
    if type(TriageAegisBeaconAccountDB.namedProfiles) ~= "table" then
        TriageAegisBeaconAccountDB.namedProfiles = {}
    end
    return TriageAegisBeaconAccountDB
end

function addon.CharacterKey()
    local name = UnitName and UnitName("player") or "Character"
    local realm = (GetNormalizedRealmName and GetNormalizedRealmName()) or (GetRealmName and GetRealmName()) or "Realm"
    realm = tostring(realm):gsub("%s+", "")
    return name .. "-" .. realm
end

function addon.CharacterMeta()
    local key = addon.CharacterKey()
    local name = UnitName and UnitName("player") or "Character"
    local realm = (GetRealmName and GetRealmName()) or "Realm"
    local className, classFile = UnitClass and UnitClass("player")
    local specID, specName
    if GetSpecialization and GetSpecializationInfo then
        local specIdx = GetSpecialization()
        if specIdx then
            specID, specName = GetSpecializationInfo(specIdx)
        end
    end
    return {
        key = key,
        name = name,
        realm = realm,
        className = className or "Unknown",
        classFile = classFile or "UNKNOWN",
        specID = specID,
        specName = specName or "",
        updated = time and time() or 0,
    }
end

function addon.BuildAccountSnapshot()
    if type(addon.db) ~= "table" then return nil end
    return {
        version = 3,
        meta = addon.CharacterMeta(),
        appearance = addon.DeepCopy(addon.db.appearance),
        position = addon.DeepCopy(addon.db.position),
        minimapAngle = addon.db.minimapAngle,
        pullSeconds = addon.db.pullSeconds,
        rangeAlerts = addon.DeepCopy(addon.db.rangeAlerts),
        buffCoverage = addon.DeepCopy(addon.db.buffCoverage),
        quietGroup = addon.db.quietGroup == true,
        hideQuickSetup = addon.db.hideQuickSetup == true,
        healingClickDefaults = addon.db.healingClickDefaults ~= false,
        healingShortcutKeys = addon.db.healingShortcutKeys ~= false,
        emergencyAutoTarget = addon.db.emergencyAutoTarget ~= false,
        targetOnHeal = addon.db.targetOnHeal ~= false,
        smartResurrect = addon.db.smartResurrect == true,
        showLoadCredits = addon.db.showLoadCredits ~= false,
        layout = addon.db.layout,
        spells = addon.DeepCopy(addon.db.spells),
    }
end

function addon.SaveCharacterSnapshot()
    if type(addon.db) ~= "table" then return end
    local acct = addon.EnsureAccountDB()
    local snap = addon.BuildAccountSnapshot()
    if snap and snap.meta and snap.meta.key then
        acct.characters[snap.meta.key] = snap
    end
end

function addon.SaveNamedProfile(profileName)
    local clean = type(profileName) == "string" and profileName:match("^%s*(.-)%s*$") or ""
    if clean == "" then return false, "Enter a name for the custom profile first." end
    if #clean > 48 then clean = clean:sub(1, 48) end
    local acct = addon.EnsureAccountDB()
    local snap = addon.BuildAccountSnapshot()
    if not snap then return false, "Character settings are not ready yet." end
    acct.namedProfiles[clean] = snap
    return true, "Saved account-wide profile '" .. clean .. "'."
end

function addon.DeleteNamedProfile(profileName)
    local acct = addon.EnsureAccountDB()
    if profileName and acct.namedProfiles[profileName] then
        acct.namedProfiles[profileName] = nil
        return true, "Deleted profile '" .. profileName .. "'."
    end
    return false, "Select a saved profile to delete."
end

function addon.ListAccountCharacters()
    local acct = addon.EnsureAccountDB()
    local currentKey = addon.CharacterKey()
    local list = {}
    for key, snap in pairs(acct.characters) do
        if type(snap) == "table" then
            local m = snap.meta or {}
            local classPart = m.className or ""
            if m.specName and m.specName ~= "" then
                classPart = classPart ~= "" and (m.specName .. " " .. classPart) or m.specName
            end
            local label = key .. (classPart ~= "" and (" (" .. classPart .. ")") or "")
            if key == currentKey then label = label .. " [Current]" end
            tinsert(list, { key = key, label = label, isCurrent = (key == currentKey), snapshot = snap })
        end
    end
    table.sort(list, function(a, b) return a.key < b.key end)
    return list
end

function addon.ListNamedProfiles()
    local acct = addon.EnsureAccountDB()
    local list = {}
    for name, snap in pairs(acct.namedProfiles) do
        if type(snap) == "table" then
            local m = snap.meta or {}
            local tag = (m.className and m.className ~= "") and (" (" .. m.className .. ")") or ""
            tinsert(list, { name = name, label = name .. tag, snapshot = snap })
        end
    end
    table.sort(list, function(a, b) return a.name:lower() < b.name:lower() end)
    return list
end

function addon.ApplyAccountSnapshot(snapshot, sourceLabel)
    if type(snapshot) ~= "table" then return false, "Profile data not found." end
    if InCombatLockdown() then return false, "Copy profiles when combat ends." end

    if type(snapshot.appearance) == "table" then
        addon.db.appearance = addon.DeepCopy(snapshot.appearance)
        addon.InitializeAppearance()
    end
    if type(snapshot.position) == "table" then
        addon.db.position = addon.DeepCopy(snapshot.position)
    end
    if type(snapshot.minimapAngle) == "number" then
        addon.db.minimapAngle = snapshot.minimapAngle
    end
    if type(snapshot.pullSeconds) == "number" then
        addon.db.pullSeconds = snapshot.pullSeconds
    end
    local alertData = type(snapshot.rangeAlerts) == "table" and snapshot.rangeAlerts or (type(snapshot.alerts) == "table" and snapshot.alerts or nil)
    if alertData then
        addon.db.rangeAlerts = addon.DeepCopy(alertData)
    end
    local buffData = type(snapshot.buffCoverage) == "table" and snapshot.buffCoverage or (type(snapshot.buffs) == "table" and snapshot.buffs or nil)
    if buffData then
        addon.db.buffCoverage = addon.DeepCopy(buffData)
    end
    addon.db.quietGroup = snapshot.quietGroup == true
    addon.db.hideQuickSetup = snapshot.hideQuickSetup == true
    addon.db.healingClickDefaults = snapshot.healingClickDefaults ~= false
    addon.db.healingShortcutKeys = snapshot.healingShortcutKeys ~= false
    addon.db.emergencyAutoTarget = snapshot.emergencyAutoTarget ~= false
    addon.db.targetOnHeal = snapshot.targetOnHeal ~= false
    if snapshot.smartResurrect ~= nil then
        addon.db.smartResurrect = snapshot.smartResurrect == true
    elseif snapshot.smartRez ~= nil then
        addon.db.smartResurrect = snapshot.smartRez == true
    end
    addon.db.showLoadCredits = snapshot.showLoadCredits ~= false

    local _, myClass = UnitClass and UnitClass("player")
    local srcClass = snapshot.meta and snapshot.meta.classFile
    local sameClass = myClass and srcClass and (myClass == srcClass)
    local spellNote
    if sameClass and type(snapshot.spells) == "table" then
        addon.db.spells = addon.DeepCopy(snapshot.spells)
        spellNote = "100% of UI, alerts, and class spells copied."
    else
        spellNote = "100% of UI, alerts, buffs, and Auto-Target settings copied (kept this class's own spells)."
    end

    if addon.panel then
        addon.panel:SetScale(addon.db.appearance.scale)
        addon.panel:SetAlpha(addon.db.appearance.opacity / 100)
        PlacePanel(addon.panel)
    end
    if addon.ApplyAccountAppearanceNow then addon.ApplyAccountAppearanceNow() end
    if addon.UpdateMinimap then addon.UpdateMinimap() end
    if addon.RefreshProfiles then addon.RefreshProfiles() end
    if addon.RefreshHealingAutomation then addon.RefreshHealingAutomation() end
    if addon.RefreshHealingAppearance then addon.RefreshHealingAppearance() end
    if addon.RefreshCleanseCues then addon.RefreshCleanseCues() end
    if addon.RefreshHealingIndicatorOptions then addon.RefreshHealingIndicatorOptions() end
    if addon.ReloadRangeAlertsFromDB then addon.ReloadRangeAlertsFromDB() end
    if addon.ReloadBuffCoverageFromDB then addon.ReloadBuffCoverageFromDB() end
    if addon.RefreshRangeDimming then addon.RefreshRangeDimming() end
    if addon.RefreshRangePolling then addon.RefreshRangePolling(true) end
    if addon.RefreshBuffAnnouncements then addon.RefreshBuffAnnouncements() end
    if addon.RefreshMainTargetButton then addon.RefreshMainTargetButton() end
    addon.SaveCharacterSnapshot()

    local prefix = sourceLabel and ("Copied '" .. sourceLabel .. "': ") or "Profile copied: "
    return true, prefix .. spellNote
end


BINDING_NAME_TRIAGEBEACON_MARKERS = "Toggle marker list"
SLASH_TRIAGEAEGISBEACON1 = "/triage"
SlashCmdList.TRIAGEAEGISBEACON = function(input)
    local command, argument = input:match("^%s*(%S*)%s*(.-)%s*$")
    command = command:lower()
    if not addon.panel then
        addon.Print("The panel will be ready when combat ends.")
    elseif command == "" then
        addon.TogglePanel()
    elseif command == "show" or command == "hide" then
        addon.PanelAction(command)
    elseif command == "spells" then
        addon.OpenSpellOptions()
    elseif command == "heals" then
        addon.OpenHealingLoadout()
    elseif command == "icons" then
        addon.OpenSpellIcons()
    elseif command == "mouse" then
        addon.OpenMouseOptions()
    elseif command == "practice" then
        addon.OpenSettings("practice")
    elseif command == "alerts" then
        addon.OpenRangeOptions()
    elseif command == "settings" then
        addon.OpenSettings()
    elseif command == "setup" then
        addon.OpenSettings("setup")
    elseif command == "credits" then
        addon.OpenSettings("credits")
    elseif command == "minimize" or command == "expand" then
        addon.PanelAction(command)
    elseif command == "minimap" then
        addon.MinimapCommand(argument:lower())
    elseif command == "keys" then
        addon.OpenKeybindings()
    elseif command == "markers" then
        addon.PanelAction("marker-key")
    elseif command == "version" then
        addon.Print(addon.ReleaseLabel())
    elseif command == "reset" then
        addon.ResetPanelPosition()
    else
        addon.Print("/triage, /triage show, /triage hide, /triage minimize, /triage expand, /triage reset, /triage setup")
        addon.Print("/triage settings, /triage heals, /triage spells, /triage icons, /triage mouse, /triage practice, /triage alerts")
        addon.Print("/triage keys, /triage markers, /triage version, /triage credits, /triage help")
        addon.Print("/triage minimap, /triage minimap show, /triage minimap hide, /triage minimap reset")
    end
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:RegisterEvent("PLAYER_LOGOUT")
events:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGOUT" then
        addon.SaveCharacterSnapshot()
        return
    end
    if not addon.panel and not InCombatLockdown() then
        BuildPanel()
        TriageBeacon_ToggleMarkers = function() addon.PanelAction("marker-key") end
        PrintLoadCredit()
    elseif addon.panel and event == "PLAYER_REGEN_ENABLED" then
        FinishMoving()
        addon.ApplyPendingAppearance()
        addon.UpdateMinimap()
    end
end)
