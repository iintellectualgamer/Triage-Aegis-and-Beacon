[size=6][b]Triage - Aegis & Beacon Changelog[/b][/size]

[size=4][b]0.2.0 / Build 29 (Final Unified SemVer Minor Release — 21 Live QA Fixes)[/b][/size]
[list]
[*][b]Row 3 Button Layout & Raid Bar "Far" Pill Alignment (RangeAlerts.lua, CombatPanel.lua):[/b] Locked Row 3 buttons ([b]Auto[/b], [b]Map + chat[/b], [b]Target: On/Off[/b], [b]Alerts[/b], [b]Ping target[/b]) to exact combat-proof widths (78 + 104 + 78 + 56 + 92 with 4px gaps = 424px exact fit inside the 456px Party/Markers panel) with clamped labels on all Row 2/3 buttons (including [b]Mark healer[/b] at 92px) and dynamic status-line width, eliminating "MapTarget: On" overlap; moved the Raid bar "Far" pill cleanly to the upper-right beside [b]![/b] clear of bottom HP / % readouts.
[*][b]Zero Double-Sends & Zero Combat Blocked-AddOn Warnings (RangeAlerts.lua):[/b] Guarded [b]WireSecureManualButton[/b] so pre-armed [b]SecureActionButtonTemplate[/b] left-clicks and combat whispers never fall through into a second Lua [b]PostClick[/b] chat or ping call, eliminating same-second duplicate alerts and "Interface action failed / That action is blocked because of an AddOn" warnings during raid combat.
[*][b]Full 13-Channel Right-Click Menu, Tooltip Hide & Batched Auto-Notify (RangeAlerts.lua):[/b] Always displays all 13 chatbox options on right-click on both [b]Map + chat[/b] ("Whisper target (/w)") and Party [b]Notify[/b] / Raid [b]![/b] ("Whisper this player (/w)"), passes the clicked teammate's name on non-whisper channels out of combat, labels combat-lockdown rules clearly, and opens a pre-filled named [b]Copy draft[/b] popup if a locked channel (/s, /y, /g, /o, /em, joined) is picked mid-boss. Calls [b]GameTooltip:Hide()[/b] immediately on menu open, batches simultaneous out-of-range players into ONE named group-chat line, and enforces the 30-second group-chat throttle and 2-second manual guard.
[*][b]Minimap Emblem Style Differentiation & Live Preview (Minimap.lua, Settings.lua):[/b] Differentiated all 5 square 28x28 minimap styles ([b]Radiant[/b] default crest, [b]Slate[/b] cool silver-teal frame with 2px mint border, plus [b]Aegis[/b], [b]Beacon[/b], and [b]Star[/b]) with instant live preview on click in [b]Settings > Appearance[/b].
[*][b]Solo Self Bar Role Badge, Active Auto-Keys & Non-Healer DPS Polish (Healing.lua, Settings.lua, Profiles.lua, Utility.lua):[/b] Hardened solo and open-world [b]Self[/b] bar role badge fallback; displayed active temporary Auto-keys as [b]Alt-1 (Auto)[/b] in teal in [b]Settings > Keybinds[/b] and [b]Healing loadout[/b]; added automatic active-click fallback with an explanatory header on non-healer DPS/Tank specs in [b]Healing loadout[/b]; deduplicated auto-suggested spells on non-healer classes so utility spells like [b]Remove Curse[/b] (475) are never auto-bound into multiple slots simultaneously.
[*][b]Smart Tooltip Anchoring, Stacked Modifier Indicator & Compact Emergency Cooldowns (Core.lua, Healing.lua, HealingIndicators.lua):[/b] Anchors Settings checkbox tooltips clear above the stacked checkbox column and auto-flips right-docked main-panel tooltips to [b]ANCHOR_LEFT[/b]; added a live [b]Editing: Shift + Ctrl + mouse clicks[/b] badge and [b]Clear[/b] button in [b]Settings > Custom spells[/b]; formatted Emergency cooldowns >= 60s as compact minutes (3m, 2m, 1m, switching to seconds under 60s).
[*][b]Buff Coverage Guards, Mid-Combat Raid Join Notice & Compact Raid Rows (Buffs.lua, Healing.lua, RangeAlerts.lua):[/b] Suppresses automatic group-start Buff notices when verified missingCount == 0, cancels deferred scans on [b]ENCOUNTER_END[/b] or shrinking group size, enforces the 12s grace delay on [b]GROUP_JOINED[/b] as well as zone-in, and verifies Paladin [b]Devotion Aura[/b] via [b]GetShapeshiftFormInfo()[/b]; shows an amber status notice on mid-combat raid join and compacts unoccupied trailing raid rows (Groups 5-8 when empty).
[*][b]Version & Multi-Flavor TOC Sync (*.toc, Core.lua):[/b] Bumped [b]X-Build: 29[/b] across all 9 multi-flavor .toc manifests (Retail Midnight 12.1.7 Echoes of the Worldcore [120107] through 12.2.7, complete WoW Forever 1.60.x [16000-16009], and all Classic editions) and [b]Core.lua[/b] ([b]/triage version[/b] -> 0.2.0 / Build 29).
[/list]

[size=4][b]0.2.0 / Build 28 (Final Unified SemVer Minor Release)[/b][/size]
[list]
[*][b]100% Reliable Dead-Player Combat Targeting & Auto-Target (Healing.lua, Profiles.lua, RangeAlerts.lua):[/b] Fixed [b]/target[/b] macro syntax across all health-bar, emergency, and range-alert macros to include the explicit unit token ([b]/target [@unit,exists] unit[/b] and [b]/target [@mouseover,exists] mouseover[/b]). Instant Dead/Ghost bar state refresh on [b]UNIT_HEALTH[/b] (dark-slate tint, coral-red Dead/Ghost text, full 1.0 opacity, cleared critical/cleanse/aggro cues) plus complete [b]Revive[/b] (50769), [b]Soulstone[/b] (20707), all 6 mass resurrections, and Classic/Forever ranked resurrection support.
[*][b]Independent Main-Panel Target: On / Target: Off Button (RangeAlerts.lua, Healing.lua):[/b] Added an original deep-teal and beacon-gold [b]Target: On[/b] / [b]Target: Off[/b] button directly on the main play panel row (Left-click toggles ON/OFF or queues cleanly for combat end; Right-click opens [b]Settings > Mouse buttons[/b]).
[*][b]Full 13-Channel Right-Click Chatbox Menu Restored (RangeAlerts.lua):[/b] Restored all 13 chatbox options on Right-click ([b]Whisper (/w)[/b], [b]Current group[/b], [b]Instance (/i)[/b], [b]Raid (/raid)[/b], [b]Party (/p)[/b], [b]Battleground (/i)[/b], [b]Say (/s)[/b], [b]Yell (/y)[/b], [b]Guild (/g)[/b], [b]Officer (/o)[/b], [b]Raid warning (/rw)[/b], [b]Emote (/em)[/b], and [b]Joined channel[/b]), with Middle-click or Shift + Right-click combat-safe Whispers without repeating the recipient's name.
[*][b]Auto-Notify Chats In Combat & Out of Combat (RangeAlerts.lua):[/b] Defaulted [b]Only auto-announce in combat[/b] to Off (optional checkbox retained in [b]Settings > Range alerts > Behavior[/b]) and added persistent out-of-combat teammate name caching.
[*][b]Warband / Account-Wide Profile Copy Live Sync Fix (Core.lua, RangeAlerts.lua, Buffs.lua):[/b] Fixed SavedVariable key syncing ([b]rangeAlerts[/b], [b]buffCoverage[/b], [b]smartResurrect[/b], [b]minimapAngle[/b], [b]pullSeconds[/b]) with live reload without [b]/reload[/b].
[*][b]Dedicated Multi-Flavor .toc Suite (*.toc, Core.lua):[/b] Shipped 9 dedicated manifests for Retail Midnight 12.1.7 Echoes of the Worldcore (120107) through 12.2.7, WoW Forever 1.60.x (16000-16009), and all Classic flavors.
[/list]

[size=4][b]0.2.0 / Build 26 (SemVer Minor Release)[/b][/size]
[list]
[*][b]Warband / Account-Wide One-Click Profile Copy & Custom Named Profiles (Settings > Profiles):[/b] Added account-wide [b]TriageAegisBeaconAccountDB[/b] snapshots across all logged-in characters on your WoW / Warband account, custom named profiles, cross-account [b]TAB6|...[/b] export/import, and Dungeon/Raid presets.
[*][b]Quick Scale Preset Buttons (85% / 100% / 115%) + Continuous 50%-150% Slider (Settings > Appearance):[/b] Synchronized quick percentage presets and the continuous 50%-150% slider while keeping Settings at 100% scale.
[*][b]Expanded Settings Layout (720 x 540) & Clearer In-UI Explanations:[/b] Roomier layout across all 12 tabs with plain-English guidance on Practice, Profiles, Keybinds, and Range alerts.
[*][b]Blizzard Keybind & Self-Cast Conflict Notifications (Settings > Keybinds):[/b] Audits bound Triage keys and Auto keys against Blizzard bindings and SELFCAST / FOCUSCAST modifiers with hover tooltips and one-click navigation to Healing loadout.
[*][b]Combat Lockdown, Chat (/w, /s, /ra, /i), Ping & Buff Coverage Polish:[/b] Guarded minimap pings during combat lockdown, cleaned private [b]/w[/b] whispers, added [b]Only auto-announce in combat[/b], throttled combat-lock chat notices to 4 seconds, and increased Buff coverage zone-in grace to 12 seconds with personal aura transition protection.
[/list]

[size=4][b]0.1.2 / Build 25 (Test Release History — Preserved Verbatim)[/b][/size]
[list]
[*]Fixed combat dead-player clicking/targeting on Left-click and Shift + Left-click ([b]/target [@unit,exists][/b]) and added separate Auto-Target controls + All Auto-Target On/Off buttons + Smart resurrection on dead bars.
[*]Added player names across channels and in-combat Whisper support, plus all 14 roadmap upgrades across Tiers 1-3 and Wago/WoWInterface .toc provider IDs.
[/list]

[size=4][b]0.1.1 / Build 24 & Build 23 (Preserved Verbatim)[/b][/size]
[list]
[*]Restored 28x28 square Radiant blue-and-gold minimap icon ([b]Media\MinimapIcon.tga[/b] & [b]Media\AddonIcon.tga[/b]), continuous 50%-150% Panel scale slider, explicit [b]Alt-[/b] / [b]Ctrl-[/b] / [b]Shift-[/b] labels, role badges above every player's name, pinned Raid Self bar, and universal [b]Ping target[/b].
[/list]

[size=4][b]0.1.0 / Build 22 (Initial Public Release — 11-20-2026 / 11-21-2026 Baseline)[/b][/size]
[list]
[*]Initial public release of [b]Triage - Aegis & Beacon[/b] (0.1.0 / Build 22) across Retail, WoW Forever, and Classic clients.
[/list]