# Triage - Aegis & Beacon Changelog

## 0.2.0 / Build 29 (Final Unified SemVer Minor Release — 21 Live Raid & World-Boss QA Fixes)

* **Row 3 Button Layout & Raid Bar "Far" Pill Alignment (`RangeAlerts.lua`, `CombatPanel.lua`):**
  * Locked Row 3 buttons (`Auto`, `Map + chat`, `Target: On/Off`, `Alerts`, `Ping target`) to exact combat-proof widths (`78 + 104 + 78 + 56 + 92` with `4px` gaps = `424px` exact fit inside the `456px` Party/Markers panel) with clamped `SetWordWrap(false)` labels on all Row 2/3 buttons (including `Mark healer` at `92px`) and dynamic status-line width via `addon.LayoutAlertRow(width)`, eliminating `"MapTarget: On"` overlap in both Party and Raid/Combined transitions.
  * Repositioned the compact Raid bar `"Far"` badge with a high-contrast dark backing cleanly to the upper-right beside `!` so it never overlaps bottom HP / `%` readouts.
* **Zero Double-Sends & Zero Combat Blocked-AddOn Warnings (`RangeAlerts.lua`):**
  * Guarded `WireSecureManualButton` so pre-armed `SecureActionButtonTemplate` left-clicks and combat whispers never fall through into a second Lua `PostClick` chat or ping call, eliminating both same-second duplicate alerts in open-world/trash combat and `"Interface action failed because of an AddOn"` / `"That action is blocked because of an AddOn"` warnings during raid combat.
  * Strictly gated all Lua chat/ping/attribute side effects behind `InCombatLockdown()` and `C_ChatInfo.InChatMessagingLockdown()`.
* **Full 13-Channel Right-Click Menu, Tooltip Hide & Batched Auto-Notify (`RangeAlerts.lua`):**
  * Always displays all 13 chatbox options on right-click for both `Map + chat` (`Whisper target (/w)`) and Party `Notify` / Raid `!` (`Whisper this player (/w)`), passes the clicked teammate's exact name on every non-whisper channel out of combat, labels combat-lockdown rules clearly inside the menu, and automatically opens a pre-filled **named Copy draft** popup if a lockdown-blocked channel (`/s`, `/y`, `/g`, `/o`, `/em`, joined) is selected mid-boss.
  * Calls `GameTooltip:Hide()` immediately at the start of `NoticeMenu(owner, unit)` so button hover tooltips never overlap the top of the 13-channel dropdown.
  * Added live `UnitName` fallback inside `Recipient(unit)`, out-of-range teammate lookup (`OutOfRangeNames()`) for `Map + chat`, and enforced the 2-second manual double-click guard while keeping private `/w` whispers free of repeating the recipient's own name.
  * Batches multiple simultaneous out-of-range teammates across the scan sweep (`sweepDue`) into **one** combined group-chat announcement (`Name1, Name2: Please come closer to the healer`) and enforces the 30-second shared group-chat cooldown per channel.
* **Minimap Emblem Style Differentiation & Live Preview (`Minimap.lua`, `Settings.lua`):**
  * Differentiated all 5 square `28×28` minimap styles (`Radiant` official blue-and-gold crest untouched as default, `Slate` cool silver-teal desaturated frame with `2px` mint border, plus WoW `Aegis`, `Beacon`, and `Star` icons with `2px` themed borders), preserved active vertex tint across mouse-down/up, and added instant live preview on click in **Settings → Appearance** (reverting cleanly if closed without clicking **Apply appearance**).
* **Solo `Self` Bar Role Badge, Active Auto-Keys & Non-Healer DPS Polish (`Healing.lua`, `Settings.lua`, `Profiles.lua`, `Utility.lua`):**
  * Hardened `PlayerSpecRole()` across both `C_SpecializationInfo` and legacy `GetSpecializationInfo` APIs so `Tank` / `Healer` / `DPS` renders reliably on the solo and open-world `Self` bar whenever **Show party & raid roles** is enabled.
  * Wired active Auto-key lookup (`addon.AssignedHealingKey` returning `key, isAuto` + `addon.IsAutoOverrideKey`) into all 6 heal rows + Emergency in **Settings → Keybinds** and every row in **Settings → Healing loadout**, displaying temporary Auto-keys cleanly as **`Alt-1 (Auto)`** in teal instead of `"Unbound"`.
  * When `HealingLoadout()` has zero detected healing spells (such as Frost Mage), **Settings → Healing loadout** automatically displays all active click-cast / utility bindings with an explanatory header (`"No healing spells for <Spec> — showing active clicks"`).
  * Deduplicated auto-suggested spells across `mouse`, `single`, `area`, and `extra` auto-fillers on non-healer classes so utility spells like **Remove Curse** (`475`) are never auto-bound into multiple slots simultaneously.
* **Smart Tooltip Anchoring, Stacked Modifier Indicator & Compact Emergency Cooldowns (`Core.lua`, `Healing.lua`, `HealingIndicators.lua`):**
  * Offsets Settings checkbox hover tooltips cleanly above the stacked checkbox column (`ANCHOR_TOPLEFT`) and automatically flips main-panel tooltips to `ANCHOR_LEFT` whenever the panel sits on the right half of `UIParent` so tooltips never cover neighboring checkboxes or right vertical action bars.
  * Added a live **`Editing: Shift + Ctrl + mouse clicks`** status badge and a one-click **`Clear`** button beside the modifier tabs in **Settings → Custom spells**.
  * Formats Emergency button cooldowns `>= 60s` as compact minutes (`3m`, `2m`, `1m`, switching to whole seconds under `60s`) so 3-digit cooldown numbers never crowd the Emergency spell text, while preserving native duration fallback if Midnight returns a secret cooldown object.
* **Buff Coverage Guards, Mid-Combat Raid Join Notice & Compact Raid Rows (`Buffs.lua`, `Healing.lua`, `RangeAlerts.lua`):**
  * Suppresses automatic group-start Buff notices whenever verified `missingCount == 0`, cancels deferred scans on `ENCOUNTER_END` or shrinking group size, enforces the 12-second grace delay on `GROUP_JOINED` as well as zone-in, and verifies Paladin **Devotion Aura** on `"player"` via `GetShapeshiftFormInfo()`.
  * Displays an immediate amber status-line notice (`"Joined raid in combat — full Raid view will open when combat ends"`) when joining a raid mid-fight and triggers an immediate full raid layout/size refresh on `PLAYER_REGEN_ENABLED`.
  * Keeps `SetClampedToScreen(true)` active and collapses unoccupied trailing raid rows (Groups 5–8 when empty in small and 25-player raids) so bottom Markers controls (`Unit icons`, `Ready check`, `10s pull`, `Mark tanks`) stay cleanly on-screen.
* **Version & Multi-Flavor TOC Sync (`*.toc`, `Core.lua`):**
  * Bumped `## X-Build: 29` across all 9 multi-flavor `.toc` manifests (`_Mainline.toc`, `_Forever.toc`, `_Camelot.toc`, `_Mists.toc`, `_Cata.toc`, `_Wrath.toc`, `_TBC.toc`, `_Vanilla.toc`, and universal `TriageAegisBeacon.toc`) and `Core.lua` (`/triage version` → `0.2.0 / Build 29`), preserving all Retail Midnight **12.1.7 Echoes of the Worldcore** (`120107`) through `12.2.7` and complete WoW Forever **1.60.x** (`16000`–`16009`) targets.

---

## 0.2.0 / Build 28 (Final Unified SemVer Minor Release)

* **100% Reliable Dead-Player Combat Targeting & Auto-Target (`Healing.lua`, `Profiles.lua`, `RangeAlerts.lua`):**
  * Fixed the `/target` macro syntax bug across all health-bar, emergency, and range-alert macros to always include the explicit unit token (`/target [@unit,exists] unit` and `/target [@mouseover,exists] mouseover`). Plain clicks and `Shift` / `Ctrl` / `Alt` modifiers now reliably select living, dead, ghost, offline, and out-of-range teammates in Raid, Party, Raid Finder, and Dungeon Finder — both in combat and out of combat.
  * Wired `RefreshUnitCondition` into `UNIT_HEALTH` so bars flip instantaneously when enemies kill a player or when they are resurrected: dead/ghost bars shift to high-contrast dark slate with coral-red `Dead` / `Ghost` text, remain at full `1.0` opacity (never dimmed out of range), and immediately clear critical health underlines, cleanse edges, and aggro dots (`HealingIndicators.lua`).
  * Completed resurrection spell coverage (`Utility.lua`, `Profiles.lua`, `Healing.lua`): added `Revive` (`50769`) as `"resurrect"`, `Soulstone` (`20707`) as living-or-dead friendly (`[@unit,help]`), all 6 mass resurrections (`212056`, `212036`, `212040`, `212048`, `212051`, `361178`) as `"standalone"`, and Classic/Forever ranked resurrection spell-name lookup inside Smart Resurrection.
* **Independent Main-Panel `Target: On` / `Target: Off` Button (`RangeAlerts.lua`, `Healing.lua`):**
  * Added an original deep-teal and beacon-gold `Target: On` / `Target: Off` toggle button directly on the main play panel row alongside `Auto`, `Map + chat`, `Alerts`, and `Ping target` with independent state logic.
  * Left-click toggles Auto-Target ON/OFF immediately out of combat (or saves and queues cleanly for combat end if clicked mid-fight per Blizzard combat lockdown rules); Right-click opens **Settings → Mouse buttons**.
* **Full 13-Channel Right-Click Chatbox Menu Restored (`RangeAlerts.lua`):**
  * Enabled right-click on `Map + chat`, Party `Notify`, and Raid `!` so Right-click always opens all 13 chatbox options: `Whisper (/w)`, `Current group`, `Instance (/i)`, `Raid (/raid)`, `Party (/p)`, `Battleground (/i)`, `Say (/s)`, `Yell (/y)`, `Guild (/g)`, `Officer (/o)`, `Raid warning (/rw)`, `Emote (/em)`, and `Joined channel`.
  * Preserved one-click combat-safe boss Whispers via Middle-click or `Shift + Right-click` on Party `Notify` and Raid `!` (clean private `/w` without repeating the recipient's own name), while Left-click sends your selected manual channel with `PlayerName:` included in group/say/guild/other chats (falling back cleanly to active group chat during Blizzard Midnight boss lockdown).
* **Auto-Notify Chats In Combat & Out of Combat (`RangeAlerts.lua`):**
  * Switched `Only auto-announce in combat` default to `Off` (with a one-time Build 28 migration while keeping the optional checkbox under **Range alerts → Behavior**) and added an out-of-combat `unitNameCache[unit]` so teammate names persist through combat even if Midnight protects `UnitFullName` mid-fight. Within Blizzard's hard boss/M+/PvP `InChatMessagingLockdown()`, hands-free `SendChatMessage` pauses cleanly with zero `"That action is blocked because of an AddOn."` errors while pre-armed Left-click group macros, Middle-click / `Shift+Right-click` Whispers, and one-click `Copy draft` continue working.
* **Warband / Account-Wide Profile Copy Live Sync Fix (`Core.lua`, `RangeAlerts.lua`, `Buffs.lua`):**
  * Fixed all mismatched SavedVariable keys (`rangeAlerts`, `buffCoverage`, `smartResurrect`, `minimapAngle`, `pullSeconds` with backward-compatible Build 26 fallback reads) and added live reload hooks so copying profiles between any characters on your WoW account applies 100% of settings immediately without `/reload`.
* **Dedicated Multi-Flavor `.toc` Suite & Forward-Compatible Patch Targets (`*.toc`, `Core.lua`):**
  * Shipped dedicated multi-flavor `.toc` manifests (`_Mainline.toc`, `_Forever.toc`, `_Camelot.toc`, `_Mists.toc`, `_Cata.toc`, `_Wrath.toc`, `_TBC.toc`, `_Vanilla.toc`, plus universal `TriageAegisBeacon.toc`) declaring Retail Midnight **12.1.7 Echoes of the Worldcore** (`120107`), `120105`, & `12.2–12.2.7` (`120200`, `120205`, `120207`) and the complete WoW Forever **1.60.x** series (`1.60.0–1.60.9` / `16000–16009`, with live `16001` first) to eliminate "Incompatible" / "Out of Date" warnings, and bumped `/triage version` to `0.2.0 / Build 28`.

---

## 0.2.0 / Build 26 (SemVer Minor Release)

* **Warband / Account-Wide One-Click Profile Copy & Custom Named Profiles (`Settings → Profiles`):**
  * Added account-wide `SavedVariables: TriageAegisBeaconAccountDB` alongside `SavedVariablesPerCharacter: TriageAegisBeaconDB` across `.toc` manifests, auto-snapshotting each logged-in character on login, settings save, and logout.
  * **1. Copy from any character on this account (Warband):** One-click selector listing every character logged into on your WoW / Warband account (`Name-Realm (Spec Class)`) across all realms, guilds, factions, and roles. Copies 100% of UI, Appearance, scale, opacity, raid layout, out-of-range dimming, HoT pips, aggro dot, chimes, minimap size/icon, panel position/lock, Auto-Target switches, Smart Rez, Range alerts, Buff coverage, and Quiet Group. Same class also copies 100% of spells, clicks, icons, and Dungeon/Raid presets; different classes keep their own class spells with zero unlearned-spell errors.
  * **2. Custom named profiles:** Save, load, or delete named account-wide profiles for quick reuse across characters.
  * **3. Cross-account share string (`TAB6|...`):** Clearly labeled for sharing setups with friends or transferring across different WoW accounts, with inline guidance and clear error wording.
  * **4. Dungeon & Raid presets:** Save and load distinct Dungeon and Raid setups for your active specialization outside combat.
* **Quick Scale Preset Buttons + Continuous Slider (`Settings → Appearance`):**
  * Restored quick percentage preset buttons (`85%`, `100%`, `115%`) right alongside the continuous `50%–150%` Panel scale slider (`5%` steps), synchronized in both directions while keeping the Settings window anchored at `100%` scale.
* **Expanded Settings Layout (`720 × 540`) & Clearer In-UI Explanations:**
  * Expanded the Settings window from `660 × 485` to a roomier `720 × 540` layout across all 12 tabs with plain-English instructions on Practice (click directly on the wide horizontal Practice target bar, not on a real player), Profiles, Keybinds, and Range alerts.
* **Blizzard Keybind & Self-Cast Conflict Notifications (`Settings → Keybinds`):**
  * Keeps `Auto keys` as a player preference while inspecting all bound Triage keys and active Auto keys against Blizzard's live bindings (`GetBindingAction` / `GetBindingName`) and combat modifiers (`SELFCAST` / `FOCUSCAST`). Displays a live status/warning banner with a detailed hover tooltip naming exact Blizzard conflicts and one-click navigation to **Healing loadout**.
* **Combat Lockdown, Chat (`/w`, `/s`, `/ra`, `/i`), Ping & Buff Coverage Polish:**
  * Guarded native minimap pings during `InCombatLockdown()` in addition to boss chat lockdown to eliminate `"That action is blocked because of an AddOn."`
  * Standardized private `/w` whispers so they never repeat the recipient's own name (keeping `PlayerName:` in group channels `/i`, `/raid`, `/p`, `/rw`, `/s`).
  * Added `Only auto-announce in combat` under **Range alerts → Behavior** to stop dungeon/raid entrance-hallway spam.
  * Throttled repeated combat-lock chat notices in `Core.lua` to once every 4 seconds.
  * Increased Buff coverage's zone-in grace delay to 12 seconds and added a zone-in transition grace window for personal auras (such as Devotion Aura).

---

## 0.1.2 / Build 25 (Test Release History — Preserved Verbatim)

* **Dead-Player Clicking in Combat & 100% Reliable Auto-Target (All Clicks & Modifiers):**
  * Fixed the root cause that prevented clicking or targeting dead players in combat with Left-click or `Shift + Left-click` (`TargetCastMacro` previously put `,nodead` on `/target`, blocking targeting whenever a player was dead).
  * `/target [@unit,exists]` now runs first on every health-bar click whenever Auto-Target is enabled — working reliably 100% of the time on living, dead, ghost, offline, and out-of-range teammates across all mouse buttons, modifiers (`Shift`, `Ctrl`, `Alt`), and spell styles (single-target, AoE/standalone, self-centered, dispels, and resurrections).
* **Separate Auto-Target / No Auto-Target Controls + Smart Resurrection (`Settings → Mouse buttons`):**
  * Added three independent switches: `Auto-target player on all bar clicks (living & dead)`, `Auto-target wounded ally on Emergency heal`, and `Auto-target player on ! / Notify range alerts` (Off by default), plus `All Auto-Target On` and `All Auto-Target Off` quick buttons.
  * Added optional `Smart resurrection on dead bars`: casts your learned in-combat Battle Rez (`Intercession`, `Rebirth`, `Raise Ally`, `Soulstone`) during combat or your learned out-of-combat Resurrection outside combat when clicking a dead teammate's bar.
* **Player Name Included in Every Channel + In-Combat Whispers (`RangeAlerts.lua`):**
  * Formats `[Triage - Aegis & Beacon] <PlayerName>: Please come closer to the healer.` across Whisper (`/w`), `/raid`, `/i`, `/p`, `/rw`, `/s`, `/y`, `/g`, `/o`, `/em`, and joined channels.
  * Pre-arms each teammate's `!` and `Notify` button out of combat with per-unit secure macro text and in-combat Whisper support.
* **All 14 Roadmap Usability & Healer Upgrades (Tiers 1, 2 & 3):**
  1. Out-of-Range Bar Dimming (`55%` opacity, Midnight secret-value safe).
  2. Smarter Manual Alert Tip & One-Click `Copy draft` popup on the main status line.
  3. `Lock panel position` checkbox & `Reset panel position` button in **Settings → Appearance**.
  4. Minimap icon size (`22px` / `28px` / `32px`) & 5-style emblem switcher (`Radiant`, `Slate`, `Aegis`, `Beacon`, `Star`).
  5. Ready-check status icons (green Check, red X, or yellow `?` on Party and Raid health bars for 8 seconds).
  6. Plain-English hover tooltips across all Settings checkboxes.
  7. First-time `Quick setup` 4-step checklist tab (`/triage setup`) with `"Don't open Quick setup first"` toggle.
  8. Raid layout sorting: `Subgroups 1–8` vs. `By role` (`Tanks → Healers → DPS`).
  9. Right-click Pull timer cycling (`10s` / `15s` / `5s` / `Cancel pull`) & one-click `Mark tanks` helper (`Square` & `Star`).
  10. Compact header `Buff missing: N` clickable pill outside combat.
  11. Personal HoT & Beacon corner pips (up to 3 color-coded squares per bar with `<3s` blink).
  12. Smart resurrection on dead bars (combat Battle Rez + out-of-combat Resurrection).
  13. Retail + Classic aggro warning dot on non-tank teammates.
  14. Optional Low-Health (`<30%` Tank) & Dispel client-only sound chimes (off by default, `8s` cooldown).
* **Multi-Provider TOC Sync:**
  * Added `X-Wago-ID: 4N2bA9NL` and `X-WoWI-ID: 27321` alongside `X-Curse-Project-ID: 1822625` across `.toc` manifests.

---

## 0.1.1 / Build 24 (Final Polish Addendum — Preserved Verbatim)

1. **New 28×28 Square Radiant Blue & Gold Minimap Icon:** Restored the minimap button to a crisp 28×28 square shape with a thin gold frame and square hover highlight, updated `Media\MinimapIcon.tga` and `Media\AddonIcon.tga` to the all-blue radiant shield & beacon star emblem (`TRIAGEAEGISANDBEACONGEMINIAI-011.png`), and noted a full WoW restart on first update so updated `.tga` textures load.
2. **Continuous Panel Scale Slider (50% to 150%):** **Settings → Appearance** provides a smooth horizontal `Panel scale` slider from `50%` to `150%` in `5%` steps (matching `Panel opacity`), while keeping the Settings window at `100%` scale.
3. **Clearer Keyboard Shortcut Labels (`Alt-`, `Ctrl-`, `Shift-`):** Spell tiles, hover tooltips, Healing loadout, and **Settings → Keybinds** display explicit modifier names (`Alt-1`, `Alt-7`, `Alt-8`, `Ctrl-`, `Shift-`) instead of abbreviated single letters (`A-1`, `A-7`, `A-8`, `C-`, `S-`).

---

## 0.1.1 / Build 23 (Preserved Verbatim)

* **Tank, Healer & DPS Roles Above Every Player's Name (All Group Modes):** Raid bars (40-Man Raid, Raid Finder, Timewalking Raid) and Party bars (Party, Dungeon Finder, Timewalking Dungeon, and Solo Self bar) show color-coded `Tank` (blue), `Healer` (mint), or `DPS` (coral) text plus Blizzard's role icon on a high-contrast dark badge directly above each player's name with top clearance below absorb and incoming-heal strips.
* **Dedicated Self Bar Always Visible in Raid View:** Raid and Combined (in raid) show a dedicated `Self` bar pinned at the top above Group 1 with your role, full character name in bright gold, HP/%, absorbs, cleanse cue, and full click-casting, plus bright gold highlight on your own slot inside Groups 1–8.
* **Ping Target on Bosses, Trash Mobs, Any Enemy & Teammates:** Left-click `Ping target` sends an Attack ping on bosses, trash mobs, or any enemy; Assist ping on friendly teammates; standard Ping on neutral targets. Right-click sends a Warning ping on your current target.
* **In-Combat & Out-of-Combat "Please come closer to the healer" Fixed:** Maintains an untainted `TriageAlert` Blizzard macro and pre-arms `Map + chat`, Party `Notify`, and Raid `!` as `SecureActionButtonTemplate` buttons for Midnight (12.0+) chat messaging lockdown compatibility, with high-contrast dark backing behind `Out of range` and `Far`.
* **Custom Minimap Beacon, UI Polish & Classic Buff Safety:** Added `Media\MinimapIcon.tga` and `Media\AddonIcon.tga` across `.toc` files, bolder `-` / `+` / `x` title bar controls, hover tooltips across Appearance and Range alerts, and `LE_PARTY_CATEGORY_INSTANCE` guards in `Buffs.lua` for Classic clients.

---

## 0.1.0 / Build 22 (Initial Public Release — 11-20-2026 / 11-21-2026 Era Baseline)

* Initial public release of **Triage - Aegis & Beacon** (`0.1.0 / Build 22`) featuring party and raid healing frames, Markers and Combined views, up to 248 mouse and modifier click-casting combinations, 0–10 customizable spell tiles, Emergency healing (`Alt + Right-Click` / `Alt + E`), Practice mode, Range alerts and tactical markers, Buff coverage checks and group-start announcements, `TAB6` profile export/import and Dungeon/Raid presets, and multi-edition `.toc` coverage across Retail, WoW Forever, and Classic clients.