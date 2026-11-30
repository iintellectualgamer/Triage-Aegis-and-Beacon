local _, addon = ...

addon.healthColors = {
    teal = { 0.12, 0.42, 0.35, 1 },
    blue = { 0.15, 0.31, 0.53, 1 },
    gold = { 0.43, 0.33, 0.17, 1 },
}
local defaults = {
    scale = 1, opacity = 100, density = "comfortable", palette = "teal",
    raidLayout = "subgroup", minimapSize = 28, minimapEmblem = "radiant",
    healthAmount = true, healthText = true, classColors = false, minimap = true, pet = false, groupRoles = true,
    pinSelf = false, pinTank = false, combatTooltips = false, cleanseCue = false, hoverEdge = true,
    healthCues = true, legacyResources = true, privateAuras = false,
    dimOutOfRange = true, lockPosition = false, hotPips = true, aggroDot = true, soundCues = false,
}
local validMinimapEmblems = { radiant = true, slate = true, aegis = true, beacon = true, star = true }
local window, refreshSpellSettings, refreshMouseSettings, pendingAppearance

function addon.InitializeAppearance()
    local values = addon.db.appearance
    if type(values) ~= "table" then
        values = {}
        addon.db.appearance = values
    end
    if type(values.scale) ~= "number" or not (values.scale >= 0.50 and values.scale <= 1.50) then
        values.scale = defaults.scale
    else
        values.scale = math.floor(values.scale * 20 + 0.5) / 20
    end
    if type(values.opacity) ~= "number" or not (values.opacity >= 25 and values.opacity <= 100) then
        values.opacity = defaults.opacity
    else
        values.opacity = math.floor(values.opacity / 5 + 0.5) * 5
    end
    if values.density ~= "compact" and values.density ~= "comfortable" then
        values.density = defaults.density
    end
    if type(values.palette) ~= "string" or not addon.healthColors[values.palette] then
        values.palette = defaults.palette
    end
    if values.raidLayout ~= "subgroup" and values.raidLayout ~= "role" then
        values.raidLayout = defaults.raidLayout
    end
    if values.minimapSize ~= 22 and values.minimapSize ~= 28 and values.minimapSize ~= 32 then
        values.minimapSize = defaults.minimapSize
    end
    if type(values.minimapEmblem) ~= "string" or not validMinimapEmblems[values.minimapEmblem] then
        values.minimapEmblem = defaults.minimapEmblem
    end
    for key, default in pairs(defaults) do
        if type(default) == "boolean" and type(values[key]) ~= "boolean" then
            values[key] = default
        end
    end
end

local function ApplyAppearance()
    addon.panel:SetScale(addon.db.appearance.scale)
    addon.RefreshPrivateAuraAnchors()
    addon.RefreshPartyAppearance()
    addon.RefreshHealingPriorities()
    if addon.RefreshRangeDimming then addon.RefreshRangeDimming() end
    addon.ResizePanel()
    addon.UpdateMinimap()
end

function addon.ApplyAccountAppearanceNow()
    ApplyAppearance()
end

function addon.ApplyPendingAppearance()
    if not pendingAppearance or InCombatLockdown() then return end
    local status = pendingAppearance
    pendingAppearance = nil
    ApplyAppearance()
    addon.ConfirmSettingsSave(status, "Saved appearance layout is active.")
end

local function ChoiceRow(page, draft, key, title, choices, y)
    addon.Label(page, title, "GameFontHighlight", 0, y - 5)
    local buttons = {}
    local function Refresh()
        for index, choice in ipairs(choices) do
            addon.SelectTab(buttons[index], draft[key] == choice[2])
        end
    end
    for index, choice in ipairs(choices) do
        local button = addon.Tab(page, choice[1], 92, 24)
        button:SetPoint("TOPLEFT", page, "TOPLEFT", 151 + (index - 1) * 97, y)
        button:SetScript("OnClick", function()
            draft[key] = choice[2]
            Refresh()
        end)
        buttons[index] = button
    end
    return Refresh
end

local function CompactChoiceRow(page, draft, key, title, choices, y, btnWidth, tipTitle, tipText, onChange)
    addon.Label(page, title, "GameFontHighlight", 0, y - 4)
    local buttons = {}
    local function Refresh()
        for index, choice in ipairs(choices) do
            addon.SelectTab(buttons[index], draft[key] == choice[2])
        end
    end
    for index, choice in ipairs(choices) do
        local button = addon.Tab(page, choice[1], btnWidth, 21)
        button:SetPoint("TOPLEFT", page, "TOPLEFT", 130 + (index - 1) * (btnWidth + 4), y)
        button:SetScript("OnClick", function()
            draft[key] = choice[2]
            Refresh()
            if onChange then onChange(choice[2]) end
        end)
        if tipTitle and tipText then addon.Tooltip(button, tipTitle, tipText) end
        buttons[index] = button
    end
    return Refresh
end

local function BuildAppearance(page)
    local draft, checks = {}, {}
    addon.Label(page, "Appearance", "GameFontHighlightLarge", 0, 0, addon.color.accent)
    addon.Label(page, "Customize the play panel, raid sorting, minimap beacon, and visual cues.", nil, 0, -24, addon.color.dim)

    addon.Label(page, "Panel scale", "GameFontHighlight", 0, -49)
    local scaleSlider = CreateFrame("Slider", nil, page)
    scaleSlider:SetPoint("TOPLEFT", page, "TOPLEFT", 118, -45)
    scaleSlider:SetSize(188, 18)
    scaleSlider:SetOrientation("HORIZONTAL")
    scaleSlider:EnableMouse(true)
    scaleSlider:SetMinMaxValues(50, 150)
    scaleSlider:SetValueStep(5)
    scaleSlider:SetObeyStepOnDrag(true)
    local scaleTrack = scaleSlider:CreateTexture(nil, "BACKGROUND")
    scaleTrack:SetPoint("LEFT", scaleSlider, "LEFT")
    scaleTrack:SetPoint("RIGHT", scaleSlider, "RIGHT")
    scaleTrack:SetHeight(4)
    scaleTrack:SetColorTexture(unpack(addon.color.border))
    scaleSlider:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")
    local scaleText = addon.Label(page, "100%", "GameFontHighlight", 312, -49, addon.color.accent)
    local scalePresetBtns = {}
    local function RefreshScalePresets(pct)
        for _, entry in ipairs(scalePresetBtns) do
            local active = (pct == entry.pct)
            entry.btn.surface:SetColorTexture(unpack(active and addon.color.selected or addon.color.button))
            entry.btn.label:SetTextColor(unpack(active and addon.color.accent or addon.color.text))
        end
    end
    local function ShowScale(value)
        local pct = math.floor(value / 5 + 0.5) * 5
        draft.scale = pct / 100
        scaleText:SetText(("%d%%"):format(pct))
        RefreshScalePresets(pct)
    end
    for idx, pct in ipairs({ 85, 100, 115 }) do
        local pbtn = addon.Button(page, pct .. "%", 44, 20)
        pbtn:SetPoint("TOPLEFT", page, "TOPLEFT", 354 + (idx - 1) * 48, -44)
        pbtn:SetScript("OnClick", function()
            scaleSlider:SetValue(pct)
            ShowScale(pct)
        end)
        addon.Tooltip(pbtn, "Quick scale: " .. pct .. "%", "Instantly set panel scale to " .. pct .. "% (or drag the slider for any step from 50% to 150%).")
        scalePresetBtns[idx] = { pct = pct, btn = pbtn }
    end
    scaleSlider:SetScript("OnValueChanged", function(_, value) ShowScale(value) end)
    addon.Tooltip(scaleSlider, "Panel scale", "Resize the main play panel smoothly from 50% to 150% in 5% steps, or use the 85% / 100% / 115% quick buttons. The Settings window stays at 100% scale.")

    addon.Label(page, "Panel opacity", "GameFontHighlight", 0, -72)
    local opacity = CreateFrame("Slider", nil, page)
    opacity:SetPoint("TOPLEFT", page, "TOPLEFT", 130, -68)
    opacity:SetSize(258, 18)
    opacity:SetOrientation("HORIZONTAL")
    opacity:EnableMouse(true)
    opacity:SetMinMaxValues(25, 100)
    opacity:SetValueStep(5)
    opacity:SetObeyStepOnDrag(true)
    local track = opacity:CreateTexture(nil, "BACKGROUND")
    track:SetPoint("LEFT", opacity, "LEFT")
    track:SetPoint("RIGHT", opacity, "RIGHT")
    track:SetHeight(4)
    track:SetColorTexture(unpack(addon.color.border))
    opacity:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")
    local opacityText = addon.Label(page, "100%", "GameFontHighlight", 398, -72, addon.color.accent)
    local function ShowOpacity(value)
        draft.opacity = math.floor(value / 5 + 0.5) * 5
        opacityText:SetText(("%d%%"):format(draft.opacity))
    end
    opacity:SetScript("OnValueChanged", function(_, value) ShowOpacity(value) end)
    addon.Tooltip(opacity, "Panel opacity", "Adjust transparency of the main play panel from 25% to 100%. Applies immediately, even in combat.")

    local refreshDensity = CompactChoiceRow(page, draft, "density", "Party spacing", {
        { "Compact", "compact" }, { "Comfortable", "comfortable" },
    }, -94, 96, "Party bar spacing", "Switch between tighter Compact bars or taller Comfortable spacing in Party view.")
    local refreshPalette = CompactChoiceRow(page, draft, "palette", "Bar color", {
        { "Teal", "teal" }, { "Blue", "blue" }, { "Gold", "gold" },
    }, -119, 64, "Party bar color", "Default health-bar color when Class Colors is turned off.")
    local refreshRaidLayout = CompactChoiceRow(page, draft, "raidLayout", "Raid layout", {
        { "Subgroups 1-8", "subgroup" }, { "By role", "role" },
    }, -144, 104, "Raid layout mode", "Organize Raid view by WoW Subgroups 1-8 or sort cleanly by Role (Tanks -> Healers -> DPS). Applies out of combat.")
    local refreshMinimapSize = CompactChoiceRow(page, draft, "minimapSize", "Minimap size", {
        { "22px", 22 }, { "28px", 28 }, { "32px", 32 },
    }, -169, 64, "Minimap icon size", "Choose Small (22px), Standard (28px), or Large (32px) for the square Triage minimap beacon.", function(val)
        if addon.PreviewMinimapStyle then addon.PreviewMinimapStyle(draft.minimapEmblem, val) end
    end)
    local refreshMinimapEmblem = CompactChoiceRow(page, draft, "minimapEmblem", "Minimap icon", {
        { "Radiant", "radiant" }, { "Slate", "slate" }, { "Aegis", "aegis" }, { "Beacon", "beacon" }, { "Star", "star" },
    }, -194, 58, "Minimap emblem style", "Live preview: Radiant (official blue/gold crest), Slate (cool silver-teal frame), or WoW Aegis, Beacon, and Star emblems.", function(val)
        if addon.PreviewMinimapStyle then addon.PreviewMinimapStyle(val, draft.minimapSize) end
    end)

    local choices = {
        { "healthAmount", "Show current health", "Display abbreviated current health numbers (such as 295K) on health bars." },
        { "healthText", "Show health percentages", "Display health percentages (such as 85%) on health bars." },
        { "classColors", "Use class colors on bars", "Color Party and Raid health bars by each player's class color." },
        { "dimOutOfRange", "Dim out-of-range bars", "Fade out-of-range allies' health bars to 55% opacity so you can spot far teammates across a 40-man raid instantly." },
        { "groupRoles", "Show party & raid roles", "Display Tank, Healer, and DPS icons and labels above every player's name in Party, Dungeon Finder, Timewalking, Raid Finder, and 40-man Raids." },
        { "hotPips", "Show HoT & Beacon pips", "Show up to 3 color-coded corner squares on bars for your own active healing buffs (Beacon, Rejuvenation, Lifebloom, Riptide, Renew, Atonement, Echo, etc.) with a <3s blink." },
        { "aggroDot", "Show aggro warning dot", "Show a red/amber warning pip on non-tank teammates who pull threat or aggro (works on Retail, Forever, and Classic)." },
        { "cleanseCue", "Show a cleanse cue", "Highlight the left edge of a health bar in blue when a dispellable debuff is detected." },
        { "soundCues", "Low-HP & dispel chimes", "Optional client-only soft audio chime (8s cooldown) when a Tank drops below 30% HP or a dispellable debuff appears. Off by default." },
        { "lockPosition", "Lock panel position", "Prevent accidental title-bar dragging of the main play panel until unlocked." },
        { "minimap", "Show minimap button", "Show or hide the square Triage beacon icon on your minimap." },
        { "pet", "Show pet healing bar", "Add a clickable healing bar for your active pet under Party bars." },
        { "hoverEdge", "Show hover outline", "Draw a thin gold outline around whichever health bar your mouse is over." },
        { "pinSelf", "Pin self in Raid group", "Place your own character first inside your Raid subgroup (in addition to the top Self bar)." },
        { "pinTank", "Pin assigned tank", "Place the first assigned Tank near the top of Party or their Raid subgroup." },
        { "combatTooltips", "Show combat tooltips", "Keep click-casting tooltips visible when hovering health bars in combat." },
    }
    if addon.HasHealthCues() then
        choices[#choices + 1] = { "healthCues", "Absorbs & incoming heals",
            "Blue indicates a damage shield, amber indicates healing absorbed, and green indicates incoming healing." }
    end
    if addon.HasLegacyResources() then
        choices[#choices + 1] = { "legacyResources", "Mana & threat bar",
            "Shows personal mana and threat, plus threat edges on group bars in Classic and Forever." }
    end
    if addon.HasPrivateAuraAnchors() then
        choices[#choices + 1] = { "privateAuras", "Private Aura icon",
            "Shows one game-managed Private Aura slot per player bar. Changes apply outside combat." }
    end
    local half = math.ceil(#choices / 2)
    for index, choice in ipairs(choices) do
        local col = index > half and 1 or 0
        local rowIdx = (index - 1) % half
        local x = col * 248
        local y = -222 - rowIdx * 18
        local check = CreateFrame("CheckButton", nil, page, "UICheckButtonTemplate")
        check:SetSize(18, 18)
        check:SetPoint("TOPLEFT", page, "TOPLEFT", x, y)
        addon.Label(page, choice[2], nil, x + 22, y - 3)
        if choice[3] then addon.Tooltip(check, choice[2], choice[3]) end
        checks[choice[1]] = check
    end
    local message = addon.Label(page, "", nil, 0, -408, addon.color.dim)
    local function Load(values)
        for key in pairs(defaults) do
            draft[key] = values[key]
        end
        for key, check in pairs(checks) do
            check:SetChecked(draft[key])
        end
        local scalePct = math.floor((draft.scale or 1) * 100 / 5 + 0.5) * 5
        scaleSlider:SetValue(scalePct)
        ShowScale(scalePct)
        refreshDensity()
        refreshPalette()
        refreshRaidLayout()
        refreshMinimapSize()
        refreshMinimapEmblem()
        opacity:SetValue(draft.opacity)
        ShowOpacity(draft.opacity)
        message:SetText("")
    end
    local reset = addon.Button(page, "Reset defaults", 104, 25)
    reset:SetPoint("BOTTOMLEFT", page, "BOTTOMLEFT")
    addon.Tooltip(reset, "Reset appearance defaults", "Restore all Appearance controls back to factory defaults (click Apply appearance to save).")
    reset:SetScript("OnClick", function() Load(defaults) end)

    local resetPos = addon.Button(page, "Reset panel position", 136, 25)
    resetPos:SetPoint("LEFT", reset, "RIGHT", 6, 0)
    addon.Tooltip(resetPos, "Reset panel position", "Move the main play panel back to its default right-side position on screen (same as /triage reset).")
    resetPos:SetScript("OnClick", function()
        if addon.ResetPanelPosition and addon.ResetPanelPosition() then
            addon.ConfirmSettingsSave(message, "Panel position reset to default.")
        end
    end)

    local save = addon.Button(page, "Apply appearance", 124, 25)
    save:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT")
    save:SetScript("OnClick", function()
        for key, check in pairs(checks) do
            draft[key] = not not check:GetChecked()
        end
        for key in pairs(defaults) do
            addon.db.appearance[key] = draft[key]
        end
        addon.panel:SetAlpha(draft.opacity / 100)
        addon.RefreshCleanseCues()
        addon.RefreshHealingIndicatorOptions()
        if addon.RefreshRangeDimming then addon.RefreshRangeDimming() end
        if InCombatLockdown() then addon.ClearHealingTooltip() end
        if InCombatLockdown() then
            pendingAppearance = message
            addon.RefreshHealingAppearance()
            addon.ConfirmSettingsSave(message, "Appearance saved. Layout changes apply after combat.")
        else
            pendingAppearance = nil
            ApplyAppearance()
            if addon.SaveCharacterSnapshot then addon.SaveCharacterSnapshot() end
            addon.ConfirmSettingsSave(message, "Appearance saved.")
        end
    end)
    page:SetScript("OnHide", function()
        if addon.UpdateMinimap then addon.UpdateMinimap() end
    end)
    return function() Load(addon.db.appearance) end
end

local function BuildKeybinds(page)
    local keys = {}
    local activeConflicts = {}
    local function Row(name, command, x, y, getSpell)
        addon.Label(page, name, nil, x, y, addon.color.text)
        local value = addon.Label(page, "", nil, x + 114, y, addon.color.dim)
        value:SetWidth(116)
        value:SetWordWrap(false)
        value:SetJustifyH("RIGHT")
        keys[command] = { value = value, getSpell = getSpell }
    end
    local function ClickCommand(action)
        return "CLICK TriageBeaconKey" .. action .. ":LeftButton"
    end

    addon.Label(page, "Keybinds", "GameFontHighlightLarge", 0, 0, addon.color.accent)
    local intro = addon.Label(page, "Keyboard bindings are global. Mouse clicks on Triage health bars never conflict with Blizzard.", nil, 0, -24, addon.color.dim)
    intro:SetWidth(374)
    local edit = addon.Button(page, "Assign in WoW", 114, 25)
    edit:SetPoint("TOPRIGHT", page, "TOPRIGHT", 0, 1)
    edit:SetScript("OnClick", addon.OpenKeybindings)
    addon.Tooltip(edit, "Assign in WoW Keybindings", "Opens Blizzard's Keybindings window under Triage - Aegis & Beacon. Triage automatically checks for Blizzard keybind and Alt Self-Cast overlaps below.")

    addon.Label(page, "Single-target heals", "GameFontHighlight", 0, -50, addon.color.accent)
    addon.Label(page, "Area heals", "GameFontHighlight", 256, -50, addon.color.accent)
    for index = 1, 3 do
        local y = -71 - (index - 1) * 18
        local slotKey = addon.healSlots and addon.healSlots[index] and addon.healSlots[index].key
        Row("Spell " .. index, ClickCommand("Single" .. index), 0, y, function()
            return slotKey and addon.ProfileSpells("single")[slotKey]
        end)
        Row("Spell " .. index, ClickCommand("Area" .. index), 256, y, function()
            return slotKey and addon.ProfileSpells("area")[slotKey]
        end)
    end
    Row("Emergency heal", ClickCommand("Emergency"), 0, -125, function()
        return addon.ProfileSpells("emergency").spell
    end)
    addon.Label(page, "Target icons", "GameFontHighlight", 0, -148, addon.color.accent)
    addon.Label(page, "World markers", "GameFontHighlight", 256, -148, addon.color.accent)
    local markers = { "Star", "Circle", "Diamond", "Triangle", "Moon", "Square", "Cross", "Skull" }
    for index, name in ipairs(markers) do
        local y = -169 - (index - 1) * 18
        Row(name, ClickCommand("Target" .. index), 0, y)
        Row(name, ClickCommand("World" .. index), 256, y)
    end
    Row("Clear icon", ClickCommand("ClearTarget"), 0, -315)
    Row("Clear all", ClickCommand("ClearWorld"), 256, -315)
    Row("Marker list", "TRIAGEBEACON_MARKERS", 0, -346)
    Row("Healer signal", ClickCommand("Assist"), 256, -346)

    local conflictBtn = addon.Button(page, "Checking Blizzard keybind conflicts...", 496, 24)
    conflictBtn:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -376)
    conflictBtn:SetScript("OnClick", function() addon.OpenSettings("heals") end)
    addon.Tooltip(conflictBtn, "Blizzard Keybind & Modifier Conflict Check", function()
        if #activeConflicts == 0 then
            return "All Triage keyboard bindings and Auto keys are clear of Blizzard keybinds and Self-Cast/Focus-Cast modifier overlaps."
        end
        local lines = { "Detected Blizzard binding or modifier overlaps (click to open Healing loadout and toggle Auto keys if desired):" }
        for idx, item in ipairs(activeConflicts) do
            if idx <= 10 then
                tinsert(lines, "• " .. addon.FormatKeyLabel(item.key) .. " (" .. item.label .. "): " .. item.detail)
            end
        end
        if #activeConflicts > 10 then
            tinsert(lines, "...and " .. (#activeConflicts - 10) .. " more.")
        end
        return table.concat(lines, "\n")
    end)

    local function Refresh()
        for command, row in pairs(keys) do
            local manualKey = GetBindingKey(command)
            local autoKey = (not manualKey) and row.getSpell and addon.HealingShortcut(row.getSpell()) or nil
            local key = manualKey or autoKey
            local isAuto = (not manualKey) and autoKey ~= nil and addon.IsAutoOverrideKey and addon.IsAutoOverrideKey(autoKey)
            local conflict = key and addon.InspectKeybindConflict and addon.InspectKeybindConflict(key, command)
            local text = (key and addon.FormatKeyLabel(key)) or "Unbound"
            if isAuto then text = text .. " (Auto)" end
            if conflict then text = text .. " (!)" end
            row.value:SetText(text)
            if conflict then
                row.value:SetTextColor(1, 0.62, 0.25, 1)
            elseif isAuto then
                row.value:SetTextColor(0.55, 0.90, 0.85, 1)
            else
                row.value:SetTextColor(unpack(key and addon.color.accent or addon.color.dim))
            end
        end
        activeConflicts = (addon.ScanKeybindConflicts and addon.ScanKeybindConflicts()) or {}
        if #activeConflicts == 0 then
            conflictBtn.surface:SetColorTexture(0.08, 0.17, 0.19, 1)
            conflictBtn.label:SetTextColor(0.55, 0.88, 0.80, 1)
            conflictBtn.label:SetText("No Blizzard keybind or Self-Cast modifier conflicts detected.")
        else
            conflictBtn.surface:SetColorTexture(0.28, 0.16, 0.06, 1)
            conflictBtn.label:SetTextColor(1, 0.78, 0.32, 1)
            conflictBtn.label:SetText(("Warning: %d Blizzard keybind / Self-Cast overlap(s) — hover for details or click to toggle Auto keys"):format(#activeConflicts))
        end
    end

    local native = addon.Button(page, "Blizzard click casting", 150, 24)
    native:SetPoint("BOTTOMLEFT", page, "BOTTOMLEFT")
    native:SetScript("OnClick", addon.OpenBlizzardClickCasting)
    page:RegisterEvent("UPDATE_BINDINGS")
    page:SetScript("OnEvent", Refresh)
    return Refresh
end

local function BuildHealingLoadout(page)
    local lines, results, offset, allClicks = {}, {}, 0, false
    addon.Label(page, "Healing loadout", "GameFontHighlightLarge", 0, 0, addon.color.accent)
    local emergency = addon.Label(page, "", nil, 0, -30, addon.color.accent)
    emergency:SetWidth(444)
    emergency:SetJustifyH("LEFT")
    emergency:SetWordWrap(false)
    local controls = {
        { key = "healingClickDefaults", label = "Auto clicks", x = 0, width = 110,
            help = "Fill health-bar gestures and the emergency spell from learned abilities. Your saved clicks take priority." },
        { key = "healingShortcutKeys", label = "Auto keys", x = 115, width = 104,
            help = "Use available shortcuts for learned heals. Permanent bindings are in WoW's Keybindings." },
        { key = "emergencyAutoTarget", label = "Auto target", x = 224, width = 111,
            help = "Outside combat, Emergency can choose the lowest-health ally in confirmed range. A friendly mouseover always takes priority." },
        { key = "quietGroup", label = "Quiet Group", x = 340, width = 104,
            help = "Pause automatic range messages, whispers, pings and group-start buff notices. Healing cues and manual actions still work." },
    }
    for _, control in ipairs(controls) do
        control.button = addon.Button(page, "", control.width, 23)
        control.button:SetPoint("TOPLEFT", page, "TOPLEFT", control.x, -48)
        addon.Tooltip(control.button, control.label, control.help)
    end
    addon.Label(page, "Search", nil, 0, -84, addon.color.dim)
    local search = CreateFrame("EditBox", nil, page, "InputBoxTemplate")
    search:SetSize(209, 22)
    search:SetPoint("TOPLEFT", page, "TOPLEFT", 51, -79)
    search:SetAutoFocus(false)
    search:SetMaxLetters(80)
    search:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    local filter = addon.Button(page, "Show all clicks", 114, 22)
    filter:SetPoint("TOPRIGHT", page, "TOPRIGHT", 0, -79)
    addon.Label(page, "Spell or action", nil, 7, -111, addon.color.dim)
    addon.Label(page, "Health-bar click", nil, 161, -111, addon.color.dim)
    addon.Label(page, "Keyboard", nil, 330, -111, addon.color.dim)

    for index = 1, 8 do
        local line = addon.Button(page, nil, 444, 23)
        line:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -128 - (index - 1) * 24)
        line.icon = line:CreateTexture(nil, "ARTWORK")
        line.icon:SetSize(16, 16)
        line.icon:SetPoint("LEFT", line, "LEFT", 5, 0)
        line.spell = addon.Label(line, "", nil, 26, -1)
        line.id = addon.Label(line, "", nil, 26, -12, addon.color.dim)
        line.gesture = addon.Label(line, "", nil, 161, -6)
        line.key = addon.Label(line, "", nil, 330, -6, addon.color.accent)
        for column, label in ipairs({ line.spell, line.id, line.gesture, line.key }) do
            label:SetWidth(({ 130, 130, 160, 107 })[column])
            label:SetJustifyH("LEFT")
            label:SetWordWrap(false)
        end
        line:SetScript("OnClick", function(self)
            if self.entry and self.entry.click then addon.OpenHealingGesture(self.entry.click) end
        end)
        addon.Tooltip(line, function() return line.entry and addon.SpellDisplay(line.entry.spell) end, function()
            return line.gesture:GetText() .. "\n" .. line.key:GetText()
                .. (line.entry and line.entry.click and "\nClick to edit this health-bar gesture." or "")
        end)
        lines[index] = line
    end

    local previous = addon.Button(page, "Previous", 82, 24)
    previous:SetPoint("BOTTOMLEFT", page, "BOTTOMLEFT")
    local following = addon.Button(page, "Next", 82, 24)
    following:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT")
    local status = addon.Label(page, "", nil, 0, 0, addon.color.dim)
    status:ClearAllPoints()
    status:SetPoint("BOTTOM", page, "BOTTOM", 0, 7)

    local function KeyText(key)
        local text = key and ((GetBindingText and GetBindingText(key, "KEY_")) or key)
        return text and addon.FormatKeyLabel(text)
    end

    local fallbackNotice = ""

    local function FormatKeyWithAuto(spell, click)
        local rawKey, isAuto = addon.AssignedHealingKey(spell, click)
        local formatted = KeyText(rawKey)
        if not formatted then return "Unbound", false end
        return isAuto and (formatted .. " (Auto)") or formatted, isAuto
    end

    local function Draw()
        local length = #results
        offset = math.min(offset, math.max(0, math.floor((length - 1) / #lines) * #lines))
        for index, line in ipairs(lines) do
            local entry = results[offset + index]
            line.entry = entry
            line:SetShown(entry ~= nil)
            if entry then
                local prefix, button = addon.ParseHealthClick(entry.click)
                local spell = entry.spell
                local info = addon.SpellInfo(spell)
                line.spell:SetText(addon.SpellText(spell) or (spell == addon.disabledClick and "No action") or tostring(spell))
                line.id:SetText(info and ("ID " .. info.spellID) or "")
                line.icon:SetTexture((info and info.iconID) or (spell == addon.targetClick and addon.targetIcon) or nil)
                line.gesture:SetText(prefix and addon.HealthClickLabel(prefix, button) or "Unassigned")
                local kText, isAuto = FormatKeyWithAuto(spell, entry.click)
                line.key:SetText(kText)
                if isAuto then
                    line.key:SetTextColor(0.55, 0.90, 0.85, 1)
                else
                    line.key:SetTextColor(unpack(kText ~= "Unbound" and addon.color.accent or addon.color.dim))
                end
            end
        end
        local last = math.min(offset + #lines, length)
        if length == 0 then
            status:SetText("No matching assignments")
        elseif fallbackNotice ~= "" then
            status:SetText(fallbackNotice .. (" (%d-%d of %d)"):format(offset + 1, last, length))
        else
            status:SetText(("%d-%d of %d"):format(offset + 1, last, length))
        end
        previous:SetEnabled(offset > 0)
        following:SetEnabled(last < length)
    end

    local function Refresh()
        wipe(results)
        fallbackNotice = ""
        local query = search:GetText():lower():match("^%s*(.-)%s*$")
        local healEntries = addon.HealingLoadout()
        local entries
        if allClicks then
            entries = addon.HealthClickEntries()
        elseif healEntries and #healEntries > 0 then
            entries = healEntries
        else
            entries = addon.HealthClickEntries()
            local specName = ""
            if GetSpecialization and GetSpecializationInfo then
                local idx = GetSpecialization()
                if idx then specName = select(2, GetSpecializationInfo(idx)) or "" end
            end
            fallbackNotice = (specName ~= "" and ("No healing spells for " .. specName .. " — showing active clicks"))
                or "No healing spells detected — showing active clicks"
        end
        for _, entry in ipairs(entries) do
            local spell, click = entry.spell or entry.id, entry.click
            local name = addon.SpellDisplay(spell)
            local prefix, button = addon.ParseHealthClick(click)
            local gesture = prefix and addon.HealthClickLabel(prefix, button)
            if name and (name:lower():find(query, 1, true)
                or (gesture and gesture:lower():find(query, 1, true))) then
                results[#results + 1] = { spell = spell, click = click }
            end
        end
        for _, control in ipairs(controls) do
            local enabled = control.key == "quietGroup" and addon.db.quietGroup
                or control.key ~= "quietGroup" and addon.db[control.key] ~= false
            control.button:SetText(control.label .. (enabled and " on" or " off"))
        end
        local spell = addon.ProfileSpells("emergency").spell
        local name = addon.SpellDisplay(spell)
        local keyText = select(1, FormatKeyWithAuto(spell, "alt-2"))
        local keyPart = (keyText and keyText ~= "Unbound") and (" • " .. keyText) or ""
        if fallbackNotice ~= "" and not name then
            emergency:SetText(fallbackNotice)
        else
            emergency:SetText(name and ("Emergency • " .. name .. " • Alt + right-click" .. keyPart)
                or "Emergency heal unassigned")
        end
        Draw()
    end

    for _, control in ipairs(controls) do
        control.button:SetScript("OnClick", function()
            if control.key == "quietGroup" then
                addon.SetQuietGroup(not addon.db.quietGroup)
            else
                addon.db[control.key] = addon.db[control.key] == false
                addon.RefreshHealingAutomation()
            end
            Refresh()
        end)
    end
    search:SetScript("OnTextChanged", function() offset = 0; Refresh() end)
    filter:SetScript("OnClick", function()
        allClicks = not allClicks
        filter.label:SetText(allClicks and "Show heals" or "Show all clicks")
        offset = 0
        Refresh()
    end)
    previous:SetScript("OnClick", function() offset = offset - #lines; Draw() end)
    following:SetScript("OnClick", function() offset = offset + #lines; Draw() end)
    addon.RefreshHealingLoadout = Refresh
    return Refresh
end

local function RefreshProfileViews()
    if refreshSpellSettings then refreshSpellSettings() end
    if refreshMouseSettings then refreshMouseSettings() end
    if addon.RefreshSpellIconSettings then addon.RefreshSpellIconSettings() end
end

local function BuildProfileTransfer(page)
    addon.Label(page, "Warband & Account-Wide Profiles", "GameFontHighlightLarge", 0, 0, addon.color.accent)
    local intro = addon.Label(page, "Copy ALL custom settings (Appearance, scale, alerts, buffs, Auto-Target, and spells) between any characters on your WoW / Warband account — any realm, guild, faction, or role.", nil, 0, -23, addon.color.dim)
    intro:SetWidth(496)
    intro:SetWordWrap(true)
    intro:SetJustifyH("LEFT")

    local message = addon.Label(page, "", nil, 0, -408, addon.color.accent)
    message:SetWidth(496)
    message:SetWordWrap(true)
    message:SetJustifyH("LEFT")

    local selectedCharKey, selectedCharSnap, selectedCharLabel
    local selectedNamedKey, selectedNamedSnap

    -- 1. Copy From Any Character (Same Account / Warband)
    addon.Label(page, "1. Copy from any character on this account (Warband)", "GameFontHighlight", 0, -60, addon.color.accent)
    local charPick = addon.Button(page, "Choose a character...", 326, 25)
    charPick:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -80)
    charPick.label:ClearAllPoints()
    charPick.label:SetPoint("LEFT", charPick, "LEFT", 8, 0)
    charPick.label:SetPoint("RIGHT", charPick, "RIGHT", -8, 0)
    charPick.label:SetJustifyH("LEFT")
    addon.Tooltip(charPick, "Select source character", "Lists every character you have logged into on this WoW account across all realms, guilds, and factions. Log into a character once so it appears here.")

    local function ChooseCharacter(entry)
        selectedCharKey = entry.key
        selectedCharSnap = entry.snapshot
        selectedCharLabel = entry.label
        charPick.label:SetText(entry.label)
    end

    charPick:SetScript("OnClick", function(self)
        local chars = addon.ListAccountCharacters and addon.ListAccountCharacters() or {}
        if #chars == 0 then
            message:SetText("No other characters recorded yet. Log into another character once to save its profile.")
            return
        end
        if MenuUtil and MenuUtil.CreateContextMenu then
            MenuUtil.CreateContextMenu(self, function(_, root)
                root:CreateTitle("Copy from character (Account / Warband)")
                for _, entry in ipairs(chars) do
                    root:CreateButton(entry.label, function() ChooseCharacter(entry) end)
                end
            end)
        else
            local nextIdx = 1
            for i, entry in ipairs(chars) do
                if entry.key == selectedCharKey then nextIdx = (i % #chars) + 1; break end
            end
            ChooseCharacter(chars[nextIdx])
        end
    end)

    local copyCharBtn = addon.Button(page, "Copy full profile", 158, 25)
    copyCharBtn:SetPoint("LEFT", charPick, "RIGHT", 8, 0)
    addon.Tooltip(copyCharBtn, "Copy full profile from character", "Same class copies 100% of UI, alerts, and class spells. Different class or role copies 100% of UI, Appearance, alerts, buffs, and Auto-Target settings cleanly without spell errors.")
    copyCharBtn:SetScript("OnClick", function()
        if not selectedCharSnap then
            message:SetText("Choose a character from the list first.")
            return
        end
        local ok, result = addon.ApplyAccountSnapshot(selectedCharSnap, selectedCharKey)
        if ok then
            RefreshProfileViews()
            addon.ConfirmSettingsSave(message, result)
        else
            message:SetText(result)
        end
    end)

    -- 2. Custom Named Profiles (Account-Wide)
    addon.Label(page, "2. Custom named profiles (shared across all characters)", "GameFontHighlight", 0, -116, addon.color.accent)
    local nameBox = CreateFrame("EditBox", nil, page, "InputBoxTemplate")
    nameBox:SetSize(214, 24)
    nameBox:SetPoint("TOPLEFT", page, "TOPLEFT", 5, -136)
    nameBox:SetAutoFocus(false)
    nameBox:SetMaxLetters(48)
    nameBox:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    addon.Tooltip(nameBox, "Custom profile name", "Type any name (such as 'Main Raid UI' or 'Paladin Healer') and click Save profile to store your entire setup account-wide.")

    local saveNamed = addon.Button(page, "Save profile", 94, 24)
    saveNamed:SetPoint("LEFT", nameBox, "RIGHT", 8, 0)
    saveNamed:SetScript("OnClick", function()
        local ok, result = addon.SaveNamedProfile(nameBox:GetText())
        nameBox:ClearFocus()
        if ok then
            selectedNamedKey = nameBox:GetText():match("^%s*(.-)%s*$")
            addon.ConfirmSettingsSave(message, result)
        else
            message:SetText(result)
        end
    end)

    local loadNamed = addon.Button(page, "Load profile...", 104, 24)
    loadNamed:SetPoint("LEFT", saveNamed, "RIGHT", 6, 0)
    addon.Tooltip(loadNamed, "Load a saved named profile", "Pick any custom profile you saved on any character to apply it here.")
    loadNamed:SetScript("OnClick", function(self)
        local list = addon.ListNamedProfiles and addon.ListNamedProfiles() or {}
        if #list == 0 then
            message:SetText("No named profiles saved yet. Type a name and click Save profile.")
            return
        end
        local function ApplyEntry(entry)
            local ok, result = addon.ApplyAccountSnapshot(entry.snapshot, entry.name)
            if ok then
                RefreshProfileViews()
                addon.ConfirmSettingsSave(message, result)
            else
                message:SetText(result)
            end
        end
        if MenuUtil and MenuUtil.CreateContextMenu then
            MenuUtil.CreateContextMenu(self, function(_, root)
                root:CreateTitle("Load named profile")
                for _, entry in ipairs(list) do
                    root:CreateButton(entry.label, function() ApplyEntry(entry) end)
                end
            end)
        else
            ApplyEntry(list[1])
        end
    end)

    local delNamed = addon.Button(page, "Delete...", 64, 24)
    delNamed:SetPoint("LEFT", loadNamed, "RIGHT", 6, 0)
    addon.Tooltip(delNamed, "Delete a saved named profile", "Remove a custom named profile from your account storage.")
    delNamed:SetScript("OnClick", function(self)
        local list = addon.ListNamedProfiles and addon.ListNamedProfiles() or {}
        if #list == 0 then message:SetText("No saved named profiles to delete."); return end
        if MenuUtil and MenuUtil.CreateContextMenu then
            MenuUtil.CreateContextMenu(self, function(_, root)
                root:CreateTitle("Delete named profile")
                for _, entry in ipairs(list) do
                    root:CreateButton(entry.name, function()
                        local _, result = addon.DeleteNamedProfile(entry.name)
                        message:SetText(result)
                    end)
                end
            end)
        else
            local _, result = addon.DeleteNamedProfile(list[#list].name)
            message:SetText(result)
        end
    end)

    -- 3. Cross-Account Share String (TAB6|...)
    addon.Label(page, "3. Cross-account export / import string (TAB6|...)", "GameFontHighlight", 0, -174, addon.color.accent)
    addon.Label(page, "For sharing spell clicks with another WoW account or friend. Click Select export text, press Ctrl+C, then paste TAB6|... to import.", nil, 0, -194, addon.color.dim)
    local box = CreateFrame("EditBox", nil, page, "InputBoxTemplate")
    box:SetSize(486, 26)
    box:SetPoint("TOPLEFT", page, "TOPLEFT", 5, -214)
    box:SetAutoFocus(false)
    box:SetMaxLetters(32767)
    box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    addon.Tooltip(box, "TAB6 Export / Import String", "Expects a pipe-separated TAB6|... export string (not a character name). To copy from your own alts, use Section 1 above.")

    local export = addon.Button(page, "Select export text", 140, 25)
    export:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -248)
    export:SetScript("OnClick", function()
        local fields = { "TAB6" }
        local function AddField(spell)
            local value = addon.ValidSpellIdentifier(spell) and tostring(spell) or ""
            if value:find("[|\r\n]") then
                message:SetText("Clear invalid characters from the saved spell and try again.")
                return false
            end
            tinsert(fields, value)
            return true
        end
        for _, mode in ipairs(addon.healModes) do
            local spells = addon.ProfileInputs(mode)
            for _, slot in ipairs(addon.healSlots) do
                if not AddField(spells[slot.key]) then return end
            end
        end
        local mouse = addon.ProfileInputs("mouse")
        for _, key in ipairs({ "left", "middle" }) do
            if not AddField(mouse[key]) then return end
        end
        local extra = addon.ProfileInputs("extra")
        for _, key in ipairs(addon.extraKeys) do
            if not AddField(extra[key]) then return end
        end
        local hidden, flags = addon.ProfileInputs("icons"), {}
        for index, key in ipairs(addon.iconKeys) do flags[index] = addon.SpellIconHidden(hidden, key) and "1" or "0" end
        tinsert(fields, table.concat(flags))
        if not AddField(addon.ProfileInputs("emergency").spell) then return end
        local extraClicks = addon.ProfileInputs("clicks")
        local ordered = {}
        for key, spell in pairs(extraClicks) do
            if addon.ExtraHealthClick(key) and addon.ValidSpellIdentifier(spell) then tinsert(ordered, key) end
        end
        table.sort(ordered)
        for _, key in ipairs(ordered) do
            tinsert(fields, key)
            if not AddField(extraClicks[key]) then return end
        end
        box:SetText(table.concat(fields, "|"))
        box:SetFocus()
        box:HighlightText()
        message:SetText("Press Ctrl+C to copy the highlighted TAB6|... string.")
    end)

    local import = addon.Button(page, "Import TAB6 string", 140, 25)
    import:SetPoint("LEFT", export, "RIGHT", 8, 0)
    import:SetScript("OnClick", function()
        local fields = {}
        local maxFields = 13 + 2 * 8 * addon.mouseButtonCount
        for entry in (box:GetText() .. "|"):gmatch("([^|]*)|") do
            tinsert(fields, entry)
            if #fields > maxFields then
                message:SetText("This profile has too many click assignments.")
                return
            end
        end
        local old = fields[1] == "TAB1" and #fields == 7
        local withMouse = fields[1] == "TAB2" and #fields == 9
        local newIcons = fields[1] == "TAB6"
        local withClicks = (fields[1] == "TAB5" or newIcons) and #fields >= 13 and (#fields - 13) % 2 == 0
        local iconKeys = newIcons and addon.iconKeys or addon.legacyIconKeys
        local withEmergency = (fields[1] == "TAB4" and #fields == 13) or withClicks
        local withIcons = ((fields[1] == "TAB3" and #fields == 12) or withEmergency)
            and #fields[12] == #iconKeys and fields[12]:match("^[01]+$")
        if not old and not withMouse and not withIcons then
            message:SetText("Paste a complete TAB6|... export string from 'Select export text'. To copy from another character on your account, use Section 1 above.")
            return
        end
        local sets, index = {}, 2
        for _, mode in ipairs(addon.healModes) do
            sets[mode] = {}
            for position, slot in ipairs(addon.healSlots) do
                local spell, reason = addon.ReadClickAction(fields[index])
                if reason then
                    message:SetText(addon.healClicks[mode][position].label .. ". " .. reason)
                    return
                end
                sets[mode][slot.key] = spell
                index = index + 1
            end
        end
        if withMouse or withIcons then
            sets.mouse = {}
            for _, key in ipairs({ "left", "middle" }) do
                local spell, reason = addon.ReadClickAction(fields[index])
                if reason then message:SetText("Mouse " .. key .. " · " .. reason); return end
                sets.mouse[key], index = spell, index + 1
            end
        end
        if withIcons then
            sets.extra, sets.icons = {}, {}
            for slot, key in ipairs(addon.extraKeys) do
                local spell, reason = addon.ReadSpell(fields[index])
                if reason then message:SetText("Extra spell " .. slot .. ". " .. reason); return end
                sets.extra[key], index = spell, index + 1
            end
            for slot, key in ipairs(iconKeys) do
                sets.icons[key] = fields[index]:sub(slot, slot) == "1"
            end
        end
        if withEmergency then
            local spell, reason = addon.ReadClickAction(fields[13])
            if reason then message:SetText("Emergency spell. " .. reason); return end
            sets.emergency = { spell = spell }
        end
        if withClicks then
            sets.clicks = {}
            for position = 14, #fields, 2 do
                local key = fields[position]
                if not addon.ExtraHealthClick(key) or sets.clicks[key] then
                    message:SetText("The profile contains an invalid or duplicate click combination.")
                    return
                end
                local spell, reason = addon.ReadClickAction(fields[position + 1])
                if not spell then
                    local prefix, button = addon.ParseHealthClick(key)
                    message:SetText(addon.HealthClickLabel(prefix, button) .. ". " .. (reason or "Choose a spell or click action."))
                    return
                end
                sets.clicks[key] = spell
            end
        end
        local applied = addon.SaveSpellSets(sets)
        if addon.SaveCharacterSnapshot then addon.SaveCharacterSnapshot() end
        RefreshProfileViews()
        box:ClearFocus()
        addon.ConfirmBindingSave(message, "TAB6 healing profile imported.", applied)
    end)

    -- 4. Dungeon and Raid Presets (This Specialization)
    addon.Label(page, "4. Dungeon & raid presets (this specialization)", "GameFontHighlight", 0, -290, addon.color.accent)
    addon.Label(page, "Store separate Dungeon and Raid click bindings for your active specialization.", nil, 0, -310, addon.color.dim)
    local presets = {
        { key = "dungeon", name = "Dungeon", view = "healing" },
        { key = "raid", name = "Raid", view = "raid" },
    }
    for index, preset in ipairs(presets) do
        local x = (index - 1) * 238
        local save = addon.Button(page, "Save " .. preset.name, 108, 25)
        save:SetPoint("TOPLEFT", page, "TOPLEFT", x, -332)
        save:SetScript("OnClick", function()
            addon.SaveHealingPreset(preset.key)
            if addon.SaveCharacterSnapshot then addon.SaveCharacterSnapshot() end
            addon.ConfirmSettingsSave(message, preset.name .. " preset saved.")
        end)
        local use = addon.Button(page, "Use " .. preset.name, 108, 25)
        use:SetPoint("LEFT", save, "RIGHT", 6, 0)
        use:SetScript("OnClick", function()
            if InCombatLockdown() then
                message:SetText("Switch presets when combat ends.")
                return
            end
            local spells = addon.HealingPreset(preset.key)
            if spells then addon.SaveSpellSets(spells); RefreshProfileViews() end
            addon.PanelAction(preset.view)
            if spells then
                addon.ConfirmSettingsSave(message, preset.name .. " preset loaded.")
            else
                message:SetText(preset.name .. " view opened. Save a preset there when ready.")
            end
        end)
    end
    page:SetScript("OnHide", function()
        box:ClearFocus()
        nameBox:ClearFocus()
    end)
    return function()
        if addon.SaveCharacterSnapshot then addon.SaveCharacterSnapshot() end
        box:SetText("")
        message:SetText("")
        local chars = addon.ListAccountCharacters and addon.ListAccountCharacters() or {}
        if not selectedCharKey then
            for _, entry in ipairs(chars) do
                if not entry.isCurrent then
                    ChooseCharacter(entry)
                    break
                end
            end
        end
    end
end

local function BuildCredits(page)
    addon.Label(page, "Credits", "GameFontHighlightLarge", 0, 0, addon.color.accent)
    local creator = addon.creator
    local card = CreateFrame("Frame", nil, page, "BackdropTemplate")
    card:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -34)
    card:SetPoint("TOPRIGHT", page, "TOPRIGHT", 0, -34)
    card:SetHeight(261)
    addon.StylePanel(card)
    addon.HeaderBand(card, 42)
    addon.Label(card, creator.name, "GameFontHighlightLarge", 12, -11, addon.color.accent)
    local release = addon.Label(card, "Release " .. addon.ReleaseLabel(), nil, 0, 0, addon.color.dim)
    release:ClearAllPoints()
    release:SetPoint("TOPRIGHT", card, "TOPRIGHT", -12, -16)

    local status = addon.Label(page, "Select a detail to copy it.", nil, 0, -300, addon.color.dim)
    local copy = CreateFrame("EditBox", nil, page, "InputBoxTemplate")
    copy:SetPoint("TOPLEFT", page, "TOPLEFT", 4, -313)
    copy:SetPoint("TOPRIGHT", page, "TOPRIGHT", -4, -313)
    copy:SetHeight(20)
    copy:SetAutoFocus(false)
    copy:SetMaxLetters(240)
    local selected
    copy:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
    copy:SetScript("OnTextChanged", function(self, userInput)
        if userInput and selected then
            self:SetText(selected)
            self:HighlightText()
        end
    end)
    local function ClearCopyFocus() copy:ClearFocus() end
    copy:SetScript("OnEnterPressed", ClearCopyFocus)
    copy:SetScript("OnEscapePressed", ClearCopyFocus)
    copy:Hide()

    local function CopyButton(label, value, y)
        local selectDetail = addon.Button(card, "Select", 55, 23)
        selectDetail:SetPoint("TOPRIGHT", card, "TOPRIGHT", -12, y)
        selectDetail:SetScript("OnClick", function()
            selected = value
            copy:SetText(selected)
            copy:Show()
            copy:SetFocus()
            copy:HighlightText()
            status:SetText(label .. " selected. Press Ctrl+C to copy.")
        end)
    end
    local details = {
        { "Email", creator.email },
        { "Twitch & YouTube", creator.name },
        { "Project page", creator.project, "Triage on CurseForge" },
    }
    for index, detail in ipairs(details) do
        local y = -44 - (index - 1) * 24
        addon.Label(card, detail[1], nil, 12, y - 4, addon.color.dim)
        addon.Label(card, detail[3] or detail[2], nil, 111, y - 4, addon.color.text)
        CopyButton(detail[1], detail[2], y)
    end
    addon.Label(card, "Test characters", "GameFontHighlight", 12, -119, addon.color.accent)
    local names = {}
    for index, character in ipairs(creator.testCharacters) do
        local y = -141 - (index - 1) * 23
        names[index] = character[1]
        addon.Label(card, character[1], nil, 12, y, addon.color.text)
        addon.Label(card, character[2], nil, 12, y - 10, addon.color.dim)
    end
    CopyButton("Test characters", table.concat(names, ", "), -112)

    local showOnLogin = CreateFrame("CheckButton", nil, page, "UICheckButtonTemplate")
    showOnLogin:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -337)
    showOnLogin:SetSize(23, 23)
    showOnLogin:SetScript("OnClick", function(self)
        addon.db.showLoadCredits = not not self:GetChecked()
    end)
    addon.Tooltip(showOnLogin, "Show login credits", "Print a one-line version and creator credit in your local chat window when Triage loads.")
    addon.Label(page, "Show credits in my chat when Triage loads", nil, 29, -343, addon.color.text)
    page:SetScript("OnHide", ClearCopyFocus)
    return function()
        showOnLogin:SetChecked(addon.db.showLoadCredits ~= false)
        ClearCopyFocus()
        selected = nil
        copy:SetText("")
        copy:Hide()
        status:SetText("Select a detail to copy it.")
    end
end

local function BuildQuickSetup(page)
    addon.Label(page, "Quick setup checklist", "GameFontHighlightLarge", 0, 0, addon.color.accent)
    addon.Label(page, "Four fast steps to configure Triage - Aegis & Beacon for dungeons, Raid Finder, and 40-man raids.", nil, 0, -26, addon.color.dim)

    local steps = {
        {
            title = "1. Review auto-detected heals & shortcuts",
            desc = "See your learned healing spells, Alt-/Ctrl-/Shift- keys, and Emergency heal.",
            btn = "Open Healing loadout",
            target = "heals",
            done = function() return addon.db and addon.db.healingClickDefaults ~= false end,
        },
        {
            title = "2. Set Auto-Target & Smart Resurrection",
            desc = "Toggle Auto-Target for all clicks (living & dead), Emergency heal, ! alerts, and combat Battle Rez.",
            btn = "Open Mouse & Auto-Target",
            target = "mouse",
            done = function() return addon.db and type(addon.db.targetOnHeal) == "boolean" end,
        },
        {
            title = "3. Pick Party/Raid visuals, role sort & dimming",
            desc = "Enable Out-of-Range dimming, HoT/Beacon pips, By-Role raid sorting, and Panel scale (50%-150%).",
            btn = "Open Appearance",
            target = "appearance",
            done = function() return addon.db and addon.db.appearance and addon.db.appearance.dimOutOfRange == true end,
        },
        {
            title = "4. Configure Range alerts & in-combat Whispers",
            desc = "Left-click ! sends your manual channel with the player's name; right-click ! in combat whispers them directly.",
            btn = "Open Range alerts",
            target = "alerts",
            done = function() return addon.db and addon.db.rangeAlerts and addon.db.rangeAlerts.manualChat == true end,
        },
    }
    local badges = {}
    for index, step in ipairs(steps) do
        local y = -56 - (index - 1) * 72
        local card = CreateFrame("Frame", nil, page, "BackdropTemplate")
        card:SetPoint("TOPLEFT", page, "TOPLEFT", 0, y)
        card:SetPoint("TOPRIGHT", page, "TOPRIGHT", 0, y)
        card:SetHeight(64)
        addon.StylePanel(card)
        local badge = addon.Label(card, "[Ready]", "GameFontHighlightSmall", 10, -10, { 0.48, 1.0, 0.70 })
        badges[index] = badge
        addon.Label(card, step.title, "GameFontHighlight", 62, -9, addon.color.accent)
        local desc = addon.Label(card, step.desc, nil, 10, -28, addon.color.dim)
        desc:SetWidth(282)
        desc:SetWordWrap(true)
        desc:SetJustifyH("LEFT")
        local go = addon.Button(card, step.btn, 144, 24)
        go:SetPoint("RIGHT", card, "RIGHT", -10, 0)
        go:SetScript("OnClick", function() addon.OpenSettings(step.target) end)
    end

    local practice = addon.Button(page, "Open Practice sandbox", 156, 25)
    practice:SetPoint("BOTTOMLEFT", page, "BOTTOMLEFT")
    practice:SetScript("OnClick", function() addon.OpenSettings("practice") end)

    local hideCheck = CreateFrame("CheckButton", nil, page, "UICheckButtonTemplate")
    hideCheck:SetSize(22, 22)
    hideCheck:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", -240, 2)
    addon.Label(page, "Don't open Quick setup first", nil, 210, -366, addon.color.text)
    addon.Tooltip(hideCheck, "Skip Quick setup on open",
        "When checked, clicking Settings opens Custom spells directly instead of Quick setup. You can still open Quick setup anytime via this tab or /triage setup.")
    hideCheck:SetScript("OnClick", function(self)
        addon.db.hideQuickSetup = not not self:GetChecked()
    end)

    return function()
        hideCheck:SetChecked(addon.db.hideQuickSetup == true)
        for index, step in ipairs(steps) do
            local ok = step.done()
            badges[index]:SetText(ok and "[Ready]" or "[Setup]")
            badges[index]:SetTextColor(ok and 0.48 or 0.96, ok and 1.0 or 0.79, ok and 0.70 or 0.46)
        end
    end
end

local pages = {
    { key = "setup", label = "Quick setup", build = BuildQuickSetup },
    { key = "spells", label = "Custom spells", build = addon.BuildSpellSettings },
    { key = "heals", label = "Healing loadout", build = BuildHealingLoadout },
    { key = "icons", label = "Spell icons", build = addon.BuildSpellIconSettings },
    { key = "mouse", label = "Mouse buttons", build = addon.BuildMouseSettings },
    { key = "practice", label = "Practice", build = addon.BuildPracticeSettings },
    { key = "alerts", label = "Range alerts", build = addon.BuildRangeSettings },
    { key = "buffs", label = "Buff coverage", build = addon.BuildBuffSettings },
    { key = "appearance", label = "Appearance", build = BuildAppearance },
    { key = "keybinds", label = "Keybinds", build = BuildKeybinds },
    { key = "profiles", label = "Profiles", build = BuildProfileTransfer },
    { key = "credits", label = "Credits", build = BuildCredits },
}

local function SelectPage(key)
    window.selected = key
    for _, entry in ipairs(pages) do
        local selected = entry.key == key
        if selected and not entry.refresh then
            entry.refresh = entry.build(entry.page)
            if key == "spells" then refreshSpellSettings = entry.refresh end
            if key == "mouse" then refreshMouseSettings = entry.refresh end
            entry.refresh()
        end
        entry.page:SetShown(selected)
        addon.SelectTab(entry.tab, selected)
    end
    if key == "alerts" then addon.ShowRangeChannels() end
end

local function BuildSettings()
    local frame = CreateFrame("Frame", "TriageAegisBeaconSettings", UIParent, "BackdropTemplate")
    frame:SetSize(720, 540)
    frame:SetPoint("CENTER")
    frame:SetFrameStrata("DIALOG")
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    addon.StylePanel(frame)
    addon.HeaderBand(frame, 43)
    addon.Label(frame, addon.title, "GameFontHighlightLarge", 16, -12, addon.color.accent)
    local close = addon.Button(frame, "Close", 62, 25)
    close:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -12, -9)
    close:SetScript("OnClick", function() frame:Hide() end)

    local rule = frame:CreateTexture(nil, "ARTWORK")
    rule:SetPoint("TOPLEFT", frame, "TOPLEFT", 161, -57)
    rule:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 161, 16)
    rule:SetWidth(1)
    rule:SetColorTexture(unpack(addon.color.border))

    for index, entry in ipairs(pages) do
        local tab = addon.Tab(frame, entry.label, 132, 28, true)
        tab:SetPoint("TOPLEFT", frame, "TOPLEFT", 14, -56 - (index - 1) * 38)
        tab:SetScript("OnClick", function() SelectPage(entry.key) end)
        entry.tab = tab
        local page = CreateFrame("Frame", nil, frame)
        page:SetPoint("TOPLEFT", frame, "TOPLEFT", 180, -62)
        page:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -22, 17)
        entry.page = page
        page:Hide()
    end

    if UISpecialFrames then
        tinsert(UISpecialFrames, "TriageAegisBeaconSettings")
    end
    frame:Hide()
    return frame
end

function addon.OpenSettings(key)
    window = window or BuildSettings()
    if not window:IsShown() then
        for _, entry in ipairs(pages) do
            if entry.refresh then entry.refresh() end
        end
    end
    local defaultTab = (addon.db and addon.db.hideQuickSetup) and "spells" or "setup"
    SelectPage(key or window.selected or defaultTab)
    window:Show()
end

function addon.OpenSpellOptions()
    addon.OpenSettings("spells")
end

function addon.OpenHealingLoadout()
    addon.OpenSettings("heals")
end

function addon.OpenSpellIcons()
    addon.OpenSettings("icons")
end

function addon.OpenMouseOptions()
    addon.OpenSettings("mouse")
end

function addon.OpenRangeOptions()
    addon.OpenSettings("alerts")
end

function addon.CloseSettings()
    if window then
        window:Hide()
    end
end
