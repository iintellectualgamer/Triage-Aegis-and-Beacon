local _, addon = ...
local isSecret = issecretvalue or function() return false end

local healthCues = {
    { event = "UNIT_ABSORB_AMOUNT_CHANGED", read = UnitGetTotalAbsorbs, color = { 0.41, 0.76, 1 } },
    { event = "UNIT_HEAL_ABSORB_AMOUNT_CHANGED", read = UnitGetTotalHealAbsorbs, color = { 1, 0.68, 0.22 }, reverse = true },
    { event = "UNIT_HEAL_PREDICTION", read = UnitGetIncomingHeals, color = { 0.47, 1, 0.60 } },
}
local availableCues, queuedCues = {}, {}
local cuesScheduled

for _, cue in ipairs(healthCues) do
    if cue.read then availableCues[cue.event] = cue end
end

function addon.HasHealthCues()
    return next(availableCues) ~= nil
end

local function NewCue(row, cue, index)
    local bar = CreateFrame("StatusBar", nil, row.health)
    local y = 1 + (index - 1) * 2
    bar:SetPoint("TOPLEFT", row.health, "TOPLEFT", 3, -y)
    bar:SetPoint("TOPRIGHT", row.health, "TOPRIGHT", -3, -y)
    bar:SetHeight(2)
    bar:SetStatusBarTexture(addon.solidTexture)
    bar:SetStatusBarColor(unpack(cue.color))
    if cue.reverse and bar.SetReverseFill then bar:SetReverseFill(true) end
    bar:EnableMouse(false)
    return bar
end

local function PaintCue(row, cue, bar)
    local value = cue.read(row.unit)
    -- The client can render an opaque combat value directly in a status bar.
    bar:SetValue((isSecret(value) or type(value) == "number") and value or 0)
end

function addon.AttachRowHealthCues(row)
    if not addon.HasHealthCues() then return end
    row.healthCues = {}
    for index, cue in ipairs(healthCues) do
        if cue.read then
            local bar = NewCue(row, cue, index)
            bar:Hide()
            row.healthCues[cue.event] = bar
        end
    end
end

function addon.RefreshRowHealthCues(row, maximum)
    if not row.healthCues then return end
    queuedCues[row] = nil
    local enabled = addon.db.appearance.healthCues
    for event, bar in pairs(row.healthCues) do
        if enabled then
            bar:SetMinMaxValues(0, maximum)
            PaintCue(row, availableCues[event], bar)
        end
        bar:SetShown(enabled)
    end
end

local function FlushCues()
    cuesScheduled = false
    for row, events in pairs(queuedCues) do
        queuedCues[row] = nil
        if row:IsVisible() and addon.db.appearance.healthCues then
            for event in pairs(events) do
                local bar = row.healthCues and row.healthCues[event]
                if bar then PaintCue(row, availableCues[event], bar) end
            end
        end
    end
end

function addon.QueueRowHealthCue(row, event)
    if not availableCues[event] or not addon.db.appearance.healthCues then return end
    local events = queuedCues[row]
    if not events then
        events = {}
        queuedCues[row] = events
    end
    events[event] = true
    if not cuesScheduled then
        cuesScheduled = true
        C_Timer.After(0, FlushCues)
    end
end

function addon.RegisterHealthCueEvents(frame)
    for event in pairs(availableCues) do
        if addon.db.appearance.healthCues then
            addon.TryRegisterEvent(frame, event)
        else
            frame:UnregisterEvent(event)
        end
    end
end

function addon.AddPracticeVitals(button)
    local width = button:GetWidth() - 12
    local fill = button:CreateTexture(nil, "ARTWORK")
    fill:SetPoint("TOPLEFT", button, "TOPLEFT", 6, -7)
    fill:SetHeight(button:GetHeight() - 14)
    local lanes = {}
    for index, cue in ipairs(healthCues) do
        local lane = button:CreateTexture(nil, "OVERLAY")
        lane:SetPoint(cue.reverse and "TOPRIGHT" or "TOPLEFT", button,
            cue.reverse and "TOPRIGHT" or "TOPLEFT", cue.reverse and -6 or 6, -3 - (index - 1) * 3)
        lane:SetHeight(2)
        lane:SetColorTexture(unpack(cue.color))
        lanes[index] = lane
    end
    local critical = button:CreateTexture(nil, "OVERLAY")
    critical:SetPoint("BOTTOMLEFT", button, "BOTTOMLEFT", 6, 3)
    critical:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -6, 3)
    critical:SetHeight(3)
    critical:SetColorTexture(1, 0.26, 0.25, 0.95)
    local sample = {
        { "Practice target", nil },
        { "Damage shield  |  72% health", 0.72, 0.47 },
        { "Healing absorbed  |  58% health", 0.58, 0, 0.55 },
        { "Incoming heals  |  41% health", 0.41, 0, 0, 0.25 },
        { "Critical health  |  22% health", 0.22 },
    }
    local selected = 1
    return function(advance)
        selected = advance and selected % #sample + 1 or 1
        local state = sample[selected]
        button.label:SetText(state[1])
        fill:SetShown(state[2] ~= nil)
        if state[2] then
            fill:SetWidth(width * state[2])
            fill:SetColorTexture(unpack(addon.healthColors[addon.db.appearance.palette]))
        end
        critical:SetShown(selected == #sample)
        for index, lane in ipairs(lanes) do
            local amount = state[index + 2] or 0
            lane:SetShown(amount > 0)
            if amount > 0 then lane:SetWidth(width * amount) end
        end
    end
end

local privateRows = {}
function addon.HasPrivateAuraAnchors()
    return (addon.InterfaceVersion() >= 120000 or addon.IsForever())
        and C_UnitAuras and C_UnitAuras.AddPrivateAuraAnchor and C_UnitAuras.RemovePrivateAuraAnchor ~= nil
end

function addon.TrackPrivateAuraRow(row, raid)
    if row.unit ~= "pet" and addon.HasPrivateAuraAnchors() then privateRows[row] = raid == true end
end

function addon.RefreshPrivateAuraAnchors()
    if InCombatLockdown() or not addon.HasPrivateAuraAnchors() then return end
    local enabled = addon.db.appearance.privateAuras
    for row, raid in pairs(privateRows) do
        if enabled and not row.privateAuraID then
            local icon = row.privateAuraSlot
            if not icon then
                icon = CreateFrame("Frame", nil, row.health)
                icon:SetSize(14, 14)
                icon:EnableMouse(false)
                if raid then icon:SetPoint("RIGHT", row.health, "RIGHT", -23, 4)
                else icon:SetPoint("LEFT", row.health, "LEFT", 190, 0) end
                row.privateAuraSlot = icon
            end
            local options = {
                unitToken = row.unit, auraIndex = 1, parent = icon,
                iconInfo = { iconWidth = 14, iconHeight = 14, iconAnchor = {
                    point = "CENTER", relativeTo = icon, relativePoint = "CENTER", offsetX = 0, offsetY = 0,
                } },
            }
            if addon.InterfaceVersion() >= 120100 then options.showCooldownFrame = true
            else options.showCountdownFrame = true end
            local ok, id = pcall(C_UnitAuras.AddPrivateAuraAnchor, options)
            if ok and not isSecret(id) and type(id) == "number" then row.privateAuraID = id end
        elseif not enabled and row.privateAuraID then
            C_UnitAuras.RemovePrivateAuraAnchor(row.privateAuraID)
            row.privateAuraID = nil
        end
    end
end

local cooldownEvents, cooldownQueued
local emergencyTiles = {}
local getDuration = C_Spell and C_Spell.GetSpellCooldownDuration
local getCooldown = C_Spell and C_Spell.GetSpellCooldown
local legacyCooldown = GetSpellCooldown

local function FormatCompactCooldown(remaining)
    if type(remaining) ~= "number" or remaining <= 0 then return "" end
    if remaining >= 3600 then
        return ("%dh"):format(math.floor(remaining / 3600 + 0.5))
    elseif remaining >= 60 then
        return ("%dm"):format(math.ceil(remaining / 60))
    elseif remaining >= 1 then
        return ("%d"):format(math.ceil(remaining))
    end
    return ""
end

local function UpdateEmergencyCdText(tile)
    if not (tile and tile.cdText) then return end
    local expires = tile.cdExpires
    if not expires then
        tile.cdText:SetText("")
        tile.cdText:Hide()
        return
    end
    local rem = expires - GetTime()
    if rem <= 0.05 then
        tile.cdExpires = nil
        tile.cdText:SetText("")
        tile.cdText:Hide()
        return
    end
    tile.cdText:SetText(FormatCompactCooldown(rem))
    tile.cdText:Show()
end

local cdTicker
local function SyncCdTicker()
    local need = false
    for tile in pairs(emergencyTiles) do
        if tile:IsVisible() and tile.cdExpires and tile.cdExpires > GetTime() then
            need = true
            break
        end
    end
    if need and not cdTicker and C_Timer and C_Timer.NewTicker then
        cdTicker = C_Timer.NewTicker(0.5, function()
            local any = false
            for tile in pairs(emergencyTiles) do
                if tile:IsVisible() and tile.cdExpires then
                    UpdateEmergencyCdText(tile)
                    if tile.cdExpires then any = true end
                end
            end
            if not any and cdTicker then cdTicker:Cancel(); cdTicker = nil end
        end)
    elseif not need and cdTicker then
        cdTicker:Cancel()
        cdTicker = nil
    end
end

local function RenderedCooldown(tile, spell)
    local overlay = tile.cooldown
    local start, seconds, rate
    if getCooldown then
        local data = getCooldown(spell)
        if not isSecret(data) and data then
            start, seconds, rate = data.startTime, data.duration, data.modRate
        end
    elseif legacyCooldown then
        start, seconds, _, rate = legacyCooldown(spell)
    end
    local hasReadable = not isSecret(start) and not isSecret(seconds) and type(start) == "number" and type(seconds) == "number"
    if hasReadable and start > 0 and seconds > 1.5 then
        tile.cdExpires = start + seconds
        if overlay.SetHideCountdownNumbers then overlay:SetHideCountdownNumbers(true) end
        overlay:SetCooldown(start, seconds, not isSecret(rate) and type(rate) == "number" and rate or 1)
        UpdateEmergencyCdText(tile)
        SyncCdTicker()
        return
    else
        tile.cdExpires = nil
        UpdateEmergencyCdText(tile)
    end
    if getDuration and overlay.SetCooldownFromDurationObject then
        local duration = getDuration(spell, true)
        if isSecret(duration) or duration then
            if overlay.SetHideCountdownNumbers then overlay:SetHideCountdownNumbers(false) end
            overlay:SetCooldownFromDurationObject(duration, true)
            return
        end
    end
    overlay:SetCooldown(0, 0)
    SyncCdTicker()
end

local function RefreshCooldowns()
    cooldownQueued = false
    for tile in pairs(emergencyTiles) do
        if tile:IsVisible() and tile.spellID then RenderedCooldown(tile, tile.spellID) end
    end
end

local function SyncCooldownEvents()
    local visible
    for tile in pairs(emergencyTiles) do
        if tile:IsVisible() and tile.spellID then
            visible = true
            break
        end
    end
    if cooldownEvents.active == visible then return end
    cooldownEvents.active = visible
    if visible then
        addon.TryRegisterEvent(cooldownEvents, "SPELL_UPDATE_COOLDOWN")
        addon.TryRegisterEvent(cooldownEvents, "SPELL_UPDATE_CHARGES")
    else
        cooldownEvents:UnregisterAllEvents()
    end
end

function addon.RefreshEmergencyTiming(tile)
    if not tile.cooldown then return end
    SyncCooldownEvents()
    if tile:IsVisible() and tile.spellID then RenderedCooldown(tile, tile.spellID) end
end

function addon.AttachEmergencyTiming(tile)
    if not (getDuration or getCooldown or legacyCooldown) then return end
    local overlay = CreateFrame("Cooldown", nil, tile, "CooldownFrameTemplate")
    overlay:SetAllPoints(tile.icon)
    overlay:EnableMouse(false)
    tile.cooldown = overlay
    local cdText = overlay:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    cdText:SetPoint("CENTER", tile.icon, "CENTER", 0, 0)
    cdText:SetTextColor(1, 0.90, 0.48, 1)
    cdText:SetShadowColor(0, 0, 0, 1)
    cdText:SetShadowOffset(1, -1)
    cdText:Hide()
    tile.cdText = cdText
    emergencyTiles[tile] = true
    if not cooldownEvents then
        cooldownEvents = CreateFrame("Frame")
        cooldownEvents:SetScript("OnEvent", function()
            if cooldownQueued then return end
            cooldownQueued = true
            C_Timer.After(0, RefreshCooldowns)
        end)
    end
    tile:HookScript("OnShow", addon.RefreshEmergencyTiming)
    tile:HookScript("OnHide", SyncCooldownEvents)
end

local powerType = Enum and Enum.PowerType and Enum.PowerType.Mana or 0
local meters, resourceEvents = {}, nil
local lastMana, castAt, spentAt, regenStarts
local manaWindow = 5
local castMatchWindow = 0.25
local getCost = (C_Spell and C_Spell.GetSpellPowerCost) or GetSpellPowerCost

local function LegacyClient()
    return addon.IsClassic() or addon.IsForever()
end

function addon.HasLegacyResources()
    return LegacyClient() and (UnitPower and UnitPowerMax or UnitThreatSituation) ~= nil
end

function addon.LegacyResourceHeight()
    return addon.HasLegacyResources() and addon.db.appearance.legacyResources and 23 or 0
end

local function ThreatLevel(unit)
    local state = UnitThreatSituation(unit)
    return not isSecret(state) and type(state) == "number" and state or 0
end

function addon.AttachThreatCue(row)
    if not UnitThreatSituation or row.unit == "pet" then return end
    if LegacyClient() then
        local edge = row.health:CreateTexture(nil, "OVERLAY")
        edge:SetPoint("TOPRIGHT", row.health, "TOPRIGHT", -1, -2)
        edge:SetPoint("BOTTOMRIGHT", row.health, "BOTTOMRIGHT", -1, 2)
        edge:SetWidth(2)
        edge:Hide()
        row.threatCue = edge
    end
    local dotBg = row.health:CreateTexture(nil, "OVERLAY", nil, 3)
    dotBg:SetSize(7, 7)
    dotBg:SetPoint("TOPLEFT", row.health, "TOPLEFT", 2, -2)
    dotBg:SetColorTexture(0, 0, 0, 0.85)
    dotBg:Hide()
    local dot = row.health:CreateTexture(nil, "OVERLAY", nil, 4)
    dot:SetSize(5, 5)
    dot:SetPoint("CENTER", dotBg, "CENTER")
    dot:SetColorTexture(1, 0.24, 0.24, 1)
    dot:Hide()
    row.aggroDotBg = dotBg
    row.aggroDot = dot
end

function addon.RefreshThreatCue(row)
    local dead = UnitIsDeadOrGhost and UnitIsDeadOrGhost(row.unit)
    local isDead = not isSecret(dead) and dead == true
    local level = (not isDead and UnitThreatSituation) and ThreatLevel(row.unit) or 0
    local edge = row.threatCue
    if edge then
        local showEdge = addon.db.appearance.legacyResources and level or 0
        if showEdge ~= row.threatLevel then
            row.threatLevel = showEdge
            if showEdge >= 2 then edge:SetColorTexture(1, 0.37, 0.37, 1)
            elseif showEdge == 1 then edge:SetColorTexture(1, 0.68, 0.24, 1) end
            edge:SetShown(showEdge > 0)
        end
    end
    if row.aggroDot and row.aggroDotBg then
        local showDot = false
        if addon.db.appearance.aggroDot and level >= 1 then
            local role = addon.ResolveUnitRole and addon.ResolveUnitRole(row.unit)
            if role ~= "TANK" then
                showDot = true
                if level >= 2 then
                    row.aggroDot:SetColorTexture(1, 0.22, 0.22, 1)
                else
                    row.aggroDot:SetColorTexture(1, 0.72, 0.22, 1)
                end
            end
        end
        row.aggroDotBg:SetShown(showDot)
        row.aggroDot:SetShown(showDot)
    end
end

function addon.RegisterThreatCueEvents(frame)
    if not UnitThreatSituation then return end
    if (LegacyClient() and addon.db.appearance.legacyResources) or addon.db.appearance.aggroDot then
        addon.TryRegisterEvent(frame, "UNIT_THREAT_SITUATION_UPDATE")
    else
        frame:UnregisterEvent("UNIT_THREAT_SITUATION_UPDATE")
    end
end

local function TrackRegen(now)
    if castAt and spentAt and math.abs(castAt - spentAt) <= castMatchWindow then
        regenStarts = now
        castAt, spentAt = nil, nil
        for _, meter in ipairs(meters) do
            if meter:IsVisible() and meter.timer then meter.timer:SetCooldown(now, manaWindow) end
        end
    end
end

local function ReadMana(trackSpend)
    if not UnitPower or not UnitPowerMax then return end
    local current, maximum = UnitPower("player", powerType), UnitPowerMax("player", powerType)
    local readable = not isSecret(current) and type(current) == "number"
    local hasMana = isSecret(maximum) or type(maximum) == "number" and maximum > 0
    if trackSpend and hasMana and readable and lastMana and current < lastMana then
        spentAt = GetTime()
        TrackRegen(spentAt)
    end
    lastMana = readable and hasMana and current or nil
    for _, meter in ipairs(meters) do
        if meter:IsVisible() and meter.mana then
            meter.mana:SetShown(hasMana and (readable or isSecret(current)))
            if meter.mana:IsShown() then
                meter.mana:SetMinMaxValues(0, maximum)
                meter.mana:SetValue(current)
                meter.mana.label:SetFormattedText("Mana  %d / %d", current, maximum)
            end
        end
    end
end

local function ReadThreat()
    if not UnitThreatSituation then return end
    local level = ThreatLevel("player")
    for _, meter in ipairs(meters) do
        if meter:IsVisible() and meter.threat then
            meter.threat:SetText(level >= 2 and "|cffff8383Aggro on you|r" or level == 1 and "|cffffca66High threat|r"
                or "Threat  -")
        end
    end
end

local function CostsMana(spell)
    if not getCost then return true end
    local costs = getCost(spell)
    if isSecret(costs) or type(costs) ~= "table" then return false end
    for _, cost in ipairs(costs) do
        if not isSecret(cost) and type(cost) == "table" and not isSecret(cost.type) and not isSecret(cost.cost)
            and cost.type == powerType and type(cost.cost) == "number" and cost.cost > 0 then
            return true
        end
    end
    return false
end

local function OnResourceEvent(_, event, unit, power, spell)
    if event == "PLAYER_ENTERING_WORLD" then
        lastMana, castAt, spentAt, regenStarts = nil, nil, nil, nil
        for _, meter in ipairs(meters) do
            if meter.timer then meter.timer:SetCooldown(0, 0) end
        end
        ReadMana(false)
        ReadThreat()
    elseif event == "PLAYER_REGEN_ENABLED" then
        ReadThreat()
    elseif isSecret(unit) or unit ~= "player" then
        return
    elseif event == "UNIT_THREAT_SITUATION_UPDATE" then
        ReadThreat()
    elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
        if not isSecret(spell) and type(spell) == "number" and CostsMana(spell) then
            local now = GetTime()
            castAt = now
            ReadMana(true)
            TrackRegen(now)
        end
    elseif event ~= "UNIT_POWER_UPDATE" or (not isSecret(power) and power == "MANA") then
        ReadMana(event == "UNIT_POWER_UPDATE")
    end
end

local function WatchResources()
    local visible, regen
    for _, meter in ipairs(meters) do
        if meter:IsVisible() then
            visible = true
            if meter.timer then regen = true end
        end
    end
    if resourceEvents.active == visible then return end
    resourceEvents.active = visible
    if not visible then
        resourceEvents:UnregisterAllEvents()
        lastMana, castAt, spentAt = nil, nil, nil
        return
    end
    addon.TryRegisterEvent(resourceEvents, "PLAYER_ENTERING_WORLD")
    if UnitPower and UnitPowerMax then
        for _, event in ipairs({ "UNIT_POWER_UPDATE", "UNIT_MAXPOWER", "UNIT_DISPLAYPOWER" }) do
            addon.TryRegisterPlayerEvent(resourceEvents, event)
        end
        if regen then addon.TryRegisterPlayerEvent(resourceEvents, "UNIT_SPELLCAST_SUCCEEDED") end
    end
    if UnitThreatSituation then
        addon.TryRegisterPlayerEvent(resourceEvents, "UNIT_THREAT_SITUATION_UPDATE")
        addon.TryRegisterEvent(resourceEvents, "PLAYER_REGEN_ENABLED")
    end
end

local function ShowResourceMeter(meter)
    WatchResources()
    if meter.timer then
        local start = regenStarts and GetTime() - regenStarts < manaWindow and regenStarts
        meter.timer:SetCooldown(start or 0, start and manaWindow or 0)
    end
    ReadMana(false)
    ReadThreat()
end

function addon.BuildLegacyResources(panel, hint)
    if not addon.HasLegacyResources() then return end
    if not resourceEvents then
        resourceEvents = CreateFrame("Frame")
        resourceEvents:SetScript("OnEvent", OnResourceEvent)
    end
    local meter = CreateFrame("Frame", nil, panel)
    meter:SetSize(290, 18)
    meter:SetPoint("TOPLEFT", hint, "BOTTOMLEFT", 0, -3)
    if UnitPower and UnitPowerMax then
        local bar = CreateFrame("StatusBar", nil, meter)
        bar:SetPoint("TOPLEFT", meter, "TOPLEFT")
        bar:SetSize(164, 18)
        bar:SetStatusBarTexture(addon.solidTexture)
        bar:SetStatusBarColor(0.20, 0.47, 0.76)
        bar.label = addon.Label(bar, "", "GameFontHighlightSmall", 5, -3)
        meter.mana = bar
        if addon.IsRankedClassic() or addon.IsForever() then
            addon.Label(bar, "5s", "GameFontHighlightSmall", 145, -3)
            local timer = CreateFrame("Cooldown", nil, bar, "CooldownFrameTemplate")
            timer:SetSize(17, 17)
            timer:SetPoint("RIGHT", bar, "RIGHT", -1, 0)
            timer:EnableMouse(false)
            meter.timer = timer
        end
    end
    if UnitThreatSituation then
        meter.threat = addon.Label(meter, "", "GameFontHighlightSmall", meter.mana and 174 or 0, -3)
    end
    meters[#meters + 1] = meter
    meter:SetScript("OnShow", ShowResourceMeter)
    meter:SetScript("OnHide", WatchResources)
    if addon.LegacyResourceHeight() == 0 then meter:Hide()
    elseif meter:IsVisible() then ShowResourceMeter(meter) end
end

function addon.RefreshLegacyResources()
    local show = addon.LegacyResourceHeight() ~= 0
    for _, meter in ipairs(meters) do meter:SetShown(show) end
end


-- Roadmap #11: Personal HoT / Beacon Corner Pips (secret-value safe)
local trackedPersonalHots = {
    -- Paladin
    [53563] = { 1.00, 0.84, 0.28 },  -- Beacon of Light
    [156910] = { 1.00, 0.68, 0.24 }, -- Beacon of Faith
    [200025] = { 1.00, 0.92, 0.45 }, -- Beacon of Virtue
    [156322] = { 1.00, 0.56, 0.20 }, -- Eternal Flame
    [287280] = { 0.98, 0.88, 0.42 }, -- Glimmer of Light
    -- Druid
    [774] = { 0.96, 0.42, 0.86 },    -- Rejuvenation
    [155777] = { 0.78, 0.46, 1.00 }, -- Rejuvenation (Germination)
    [33763] = { 0.58, 1.00, 0.34 },  -- Lifebloom
    [8936] = { 0.36, 0.92, 0.50 },   -- Regrowth
    [48438] = { 0.46, 1.00, 0.76 },  -- Wild Growth
    -- Shaman
    [61295] = { 0.28, 0.84, 1.00 },  -- Riptide
    [974] = { 0.96, 0.74, 0.30 },    -- Earth Shield
    [383648] = { 0.96, 0.74, 0.30 }, -- Earth Shield (Retail)
    -- Priest
    [139] = { 0.96, 0.94, 0.42 },    -- Renew
    [17] = { 1.00, 0.96, 0.82 },     -- Power Word: Shield
    [194384] = { 1.00, 0.80, 0.30 }, -- Atonement
    [41635] = { 0.45, 0.90, 1.00 },  -- Prayer of Mending
    -- Monk
    [119611] = { 0.30, 0.98, 0.74 }, -- Renewing Mist
    [124682] = { 1.00, 0.84, 0.36 }, -- Enveloping Mist
    [115175] = { 0.52, 1.00, 0.82 }, -- Soothing Mist
    -- Evoker
    [364343] = { 1.00, 0.84, 0.36 }, -- Echo
    [366155] = { 0.34, 0.96, 0.64 }, -- Reversion
    [355941] = { 0.38, 0.88, 0.98 }, -- Dream Breath
}
local hotRows = {}
local hotBlinkTicker

local function UpdateHotBlink()
    local now = GetTime()
    local pulse = (math.floor(now * 4) % 2) == 0 and 1 or 0.32
    local anyBlinking = false
    for row in pairs(hotRows) do
        if row:IsVisible() and row.hotPips then
            for _, pip in ipairs(row.hotPips) do
                if pip.expiringAt then
                    if pip.expiringAt - now <= 3 and pip.expiringAt > now then
                        pip.fill:SetAlpha(pulse)
                        anyBlinking = true
                    else
                        pip.fill:SetAlpha(1)
                        pip.expiringAt = nil
                    end
                end
            end
        end
    end
    if not anyBlinking and hotBlinkTicker then
        hotBlinkTicker:Cancel()
        hotBlinkTicker = nil
    end
end

function addon.AttachHotPips(row)
    if row.unit == "pet" then return end
    local pips = {}
    for index = 1, 3 do
        local box = CreateFrame("Frame", nil, row.health)
        box:SetSize(7, 7)
        box:SetPoint("BOTTOMRIGHT", row.health, "BOTTOMRIGHT", -3 - (index - 1) * 8, 2)
        box:EnableMouse(false)
        local bg = box:CreateTexture(nil, "OVERLAY", nil, 3)
        bg:SetAllPoints(box)
        bg:SetColorTexture(0, 0, 0, 0.85)
        local fill = box:CreateTexture(nil, "OVERLAY", nil, 4)
        fill:SetPoint("TOPLEFT", box, "TOPLEFT", 1, -1)
        fill:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -1, 1)
        box.fill = fill
        box:Hide()
        pips[index] = box
    end
    row.hotPips = pips
    hotRows[row] = true
end

function addon.RefreshHotPips(row)
    local pips = row and row.hotPips
    if not pips then return end
    if not (addon.db and addon.db.appearance and addon.db.appearance.hotPips) or not row:IsVisible() then
        for _, pip in ipairs(pips) do pip:Hide(); pip.expiringAt = nil end
        return
    end
    local found = {}
    local now = GetTime()
    local needBlink = false
    if C_UnitAuras and C_UnitAuras.GetUnitAuras then
        local ok, auras = pcall(C_UnitAuras.GetUnitAuras, row.unit, "HELPFUL|PLAYER", 16)
        if ok and not isSecret(auras) and type(auras) == "table" then
            for index = 1, math.min(#auras, 16) do
                local aura = auras[index]
                if not isSecret(aura) and type(aura) == "table" then
                    local id = aura.spellId
                    local color = not isSecret(id) and trackedPersonalHots[id]
                    if color then
                        local exp = aura.expirationTime
                        local expNum = (not isSecret(exp) and type(exp) == "number" and exp > now) and exp or nil
                        found[#found + 1] = { color = color, exp = expNum }
                        if #found >= #pips then break end
                    end
                end
            end
        end
    elseif UnitBuff then
        for index = 1, 32 do
            local ok, name, _, _, _, _, exp, source, _, _, spellId = pcall(UnitBuff, row.unit, index, "PLAYER")
            if not ok or isSecret(name) or not name then break end
            if not isSecret(spellId) and (isSecret(source) or source == "player" or source == nil) then
                local color = trackedPersonalHots[spellId]
                if color then
                    local expNum = (not isSecret(exp) and type(exp) == "number" and exp > now) and exp or nil
                    found[#found + 1] = { color = color, exp = expNum }
                    if #found >= #pips then break end
                end
            end
        end
    end
    for index, pip in ipairs(pips) do
        local entry = found[index]
        if entry then
            pip.fill:SetColorTexture(entry.color[1], entry.color[2], entry.color[3], 1)
            pip.fill:SetAlpha(1)
            pip.expiringAt = entry.exp
            if entry.exp and (entry.exp - now) <= 3 then needBlink = true end
            pip:Show()
        else
            pip.expiringAt = nil
            pip:Hide()
        end
    end
    if needBlink and not hotBlinkTicker and C_Timer and C_Timer.NewTicker then
        hotBlinkTicker = C_Timer.NewTicker(0.25, UpdateHotBlink)
    end
end

-- Roadmap #14: Optional Low-Health & Dispel Sound Cues (off by default, 8s cooldown)
local lastLowHealthSound, lastDispelSound = 0, 0
local soundCooldown = 8

local function PlayClientSound(soundID)
    local fn = (C_Sound and C_Sound.PlaySound) or PlaySound
    if fn then pcall(fn, soundID, "Master") end
end

function addon.PlayLowHealthCue()
    if not (addon.db and addon.db.appearance and addon.db.appearance.soundCues) then return end
    local now = GetTime()
    if now - lastLowHealthSound < soundCooldown then return end
    lastLowHealthSound = now
    PlayClientSound(8959)
end

function addon.PlayDispelCue()
    if not (addon.db and addon.db.appearance and addon.db.appearance.soundCues) then return end
    local now = GetTime()
    if now - lastDispelSound < soundCooldown then return end
    lastDispelSound = now
    PlayClientSound(3081)
end
