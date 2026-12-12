# Optional plugin review and acceptance criteria

Baseline `a1cfe1959`. Applies to six plugin folders and their integration with Forever Essentials. Keep separate addon toggles and slash commands. Preserve stored data and client gates. Every behavior below is opt-in. No frame polling, new services or automated transactions.

## Market

- **M1 — Own the request lifecycle.** Unsolicited auction events currently replace results, change tabs and update shopping history. Process browse results only during an explicit Find request. Coalesce bursts and stop accepting results on completion, failure, cancellation, auction close or window hide. Avoid concurrent requests that share state. Do not steal focus from another tab selected while waiting. Partial results must be labeled and allow retry. Blizzard's browse stream has no request ID, so do not claim perfect attribution during a simultaneous external query.
- **M2 — Preserve quote context.** Keep the latest full scan independent from a narrower search. Compare listings against the latest applicable quote, falling back to the scan when a find omits the item. Show source and time and distinguish missing quotes from zero. Keep item-ID grouping explicit. Discard session result tables on close. Explicit price sharing retains only unit prices. Cancelled work cannot publish a snapshot.

## Dungeon Journal

- **J1 — Separate recording and drawing.** Record every distinct drop and replace updated votes under the same key. Coalesce redraws for relevant visible tabs. A folded journal still records, without rebuilding hidden panes. On restore, show current data. Quest changes must also refresh indexed dungeon quest status. Closing unregisters events and invalidates queued work.
- **J2 — Keep search and selection aligned.** When filtering from a later page, ensure the selected entry is visible or choose the first match. Clear stale details on zero matches. Preserve deliberate scrolling and item stars.

## Training

- **T1 — Recover missing spell IDs.** Retry unresolved IDs on subsequent captures. When a saved general spell becomes known, stop counting or reminding for it. Preserve its identity, skipped state and rank. Verify a missing first tooltip followed by a successful repeat visit.
- **T2 — Separate estimates from purchases.** Give eligible Check now skills their own estimated cost since the last visit. Keep confirmed available totals, pet points and future-level costs distinct. Exclude known, skipped and unmet requirements from the estimate. Preserve Train All behavior.

## Shared interaction

- **S1 — Use the suite's controls.** Use `RegisterEscapeClose` after installing window scripts for every planner window. Exclude the persistent secure Starter dock from Escape handling. Respect the configured accent for active controls and player markers, preserve semantic colors, and keep search text and focus from leaking after close. Match the existing EUI tooltip and options patterns.
- **S2 — Fit and translate.** Fit all windows inside small UIParent dimensions. Use `MakeStyledButton` for ordinary toolbar actions, leaving custom selectable rows, tabs and map pins intact. Localize visible plugin controls and messages through `EllesmereUI.L` and `EllesmereUI.Lf`. Keep slash arguments, lookup keys and external names stable.

## Atlas

- **A1 — Handle missing data.** Never use a secret or absent player race, class or level in candidate logic. Keep native pins when speculative starts cannot be evaluated. A failed initial map lookup must leave an actionable empty state. Block map-dependent callbacks until an ID is valid and allow My zone to retry. Never present stale quest results as a new zone.
- **A2 — Bound pin work.** Stop traversing optional spawn and drop sources once a quest reaches 20 distinct points. Limit displayed pins to 100 and disclose truncation. List scrolling only repaints rows. Provide an active-only filter that works with text search, focus and clearing. Never drop quests from the searchable list because the display cap was reached.

## Review decisions and verification

| Potential conflict | Decision | Acceptance check |
| --- | --- | --- |
| Partial search vs. full scan | Treat Find as a single snapshot. Keep the scan for missing listings. | Find a different item after a scan. The original listing still shows the scan quote. Unrequested events leave the tab unchanged. |
| Live history vs. low idle cost | Fold records, Close stops. Redraw only when visible. | Ten updates to one roll in one frame yield one saved record and at most one details rebuild. |
| Search vs. paging | Existing page reset stays. Reconcile selection when filtering or when the selected row disappears. Intentional scrolling alone keeps the selection. | A previously selected late match cannot leave the first filtered page showing unrelated details. |
| Optional data vs. map usability | Native data remains usable without the database or readable character filters. | No map on open, retry, missing level, secret race and high-density drops each have a safe result. |
| Budget vs. eligibility | Separate estimates from confirmed trainer prices. | Revisit after a missing tooltip, learn the spell and check that it leaves both totals. |
| Styled tabs vs. persistent selection | Keep a selected marker independent of label hover animations. Use EUI's Escape handler once per window. | Select a tab, hover and leave. Verify selection, Escape and reopening. |

Before release, run Lua 5.1 guardrails and locale extraction. Exercise both clients in game for panel sizing, keyboard and gamepad dismissal, translations, combat behavior, real auction throttling and optional database compatibility. Mock counts measure scheduled work only. They cannot establish frame time or taint safety.

## Local verification

The Lua 5.1 regression suite reproduced four failures on the baseline. Unrequested auction results replaced a scan, Training retained a missing spell ID, a missing player level raised a Lua error in Atlas, and ten vote updates caused ten Journal redraws.

After the changes the same scenarios passed. The Journal burst preserved the final vote with one redraw. Atlas retained access to the last of 130 offers with a 100-pin display cap and made no player-position calls on list-only scrolling. These counts come from mocked events and data. Translation keys support English fallback until translators supply localized strings.

## Routes on WoW Forever

**Scope.** Keep route planning in an independently enabled addon. Atlas and Dungeon Journal can send destinations directly when Routes is installed. Preserve their existing click actions otherwise. Reuse Forever Essentials' exits, crossings, entrances, flight lengths and learned timings. Use the existing Waypoint Arrow and world navigation for direction. No automatic casts, purchases or changes to a user's pin.

- **R1 — Target integrity.** Accept map pins, tracked quests, corpses, explicit map coordinates, service and entrance selections. Normalize continent pins to supported zones. Reject invalid inputs before changing the current plan. Clear stale guidance and ETA when an accepted destination cannot be reached. Bound numeric map IDs before API calls. Repeated nearby commands remain in the same mode.
- **R2 — Travel cost.** Minimize estimated elapsed time through directed zone gates, faction-appropriate transport and known flight connections. Display departure coordinates, approximate leg times and a total. Preserve a manual no-flight choice. Explain unreachable destinations. Ghost travel must not rely on flight access.
- **R3 — Nearby and interactions.** Search services by role or name, with optional QuestieDB. Index only by request in bounded batches. Cancel work on close. Sort same-zone results by distance. Step clicks alone replace the map pin. Replan on zone changes and allow manual refresh. Apply shared style and localization criteria.

### Routes review decisions

- **R4 — Directed crossings.** Preserve Southshore to Auberdine to Menethil to Southshore as a directed circuit. A reverse trip needs a different path. Check both factions and the same-map Feralas ferry. Omit the unverified one-way portal landing.
- **R5 — Refresh cost.** Reuse flight nodes across ordinary replans. Rebuild on opening or a taxi discovery change. Coalesce movement and zone bursts. Reorder nearby services on same-zone stops, even without a selected destination. Reject secret position vectors before reading coordinates. Ignore queued work after closing. Make the current step explicit, including the departure flight master, and label zone centers and unavailable flight data.
- **R6 — Optional shortcuts.** Alt-clicking an Atlas pin or Journal entrance previews the destination. A recorded Hearthstone shortcut is character-specific, conditional on a matching bind and available item, and never casts or replaces a pin. Verify cooldown, rebinding, removal and ghost cases.

Local mocks cover directed boats, tram, zeppelins, discovered and unknown flights, pin normalization, invalid targets, service indexing and filtering, click delegation, cooldown gating and event cleanup. Verify map boundaries, walkability, transport availability and time estimates on a live Forever character before release.

## Cross-plugin review

Keep each plugin independently selectable. Resolve the other plugin's public entry point when used. Share destinations, single-item search requests and price lookups. Keep each plugin responsible for its own data and UI. A missing optional provider leaves the ordinary click available.

| Interaction | Acceptance test |
| --- | --- |
| Atlas or Journal to Routes | Alt-click a coordinate, including a mapped quest giver. Check the exact map and normalized position. A standard click keeps its previous behavior. |
| Training to Routes | Record the character's position during a trainer visit. Alt-left-click a skill to return there. Do not infer the NPC's exact position. |
| Training or Market to nearby services | Filter by the NPC service flag. A newer request wins. Manual search or a new destination cancels pending batches and restores the button. |
| Journal to Market | Read the saved price on hover without scanning. Alt-click starts an item lookup. Changing tabs or starting a scan invalidates pending results, including delayed failures. Never submit an auction query automatically. |

## Starter review

Keep Starter as a standalone Forever plugin. Let the player preview a specialization and activity before applying it. Never spend talent points, change CVars, save general bindings or overwrite action slots. Quickdraw owns custom action menus. Existing spellbook, trainer and map features stay in their respective modules.

| Review decision | Acceptance check |
| --- | --- |
| One role-oriented recommendation per tree | Check all 27 plans against Forever 1.60.1.71346 for rank limits, unlock tiers, prerequisites and 51 points. Display level 10–60 in order. |
| Use the character's spellbook and professions | Check all 135 class, tree and activity combinations. Resolve the highest learned rank by localized name. Keep the pet book separate, retain sparse secondary professions and list passive skills without casting them. |
| Preserve existing bindings | Activation requires confirmation. Occupied keys remain with their current owner. Tooltips show the effective shortcut or click-only state. Stop releases Starter overrides. Restore recalls only the previous Starter layout. Defer secure changes through CombatQueue. |
| Separate cooldowns from secure state | Batch spell and item cooldown events. Test two events for the same spell during combat. Expect one duration read per matching button and no spellbook scans or binding changes. |
| Avoid idle work | Create talent descriptions on demand. Coalesce events. Retry uncached carried supplies only on a matching item result. Remove active dock listeners on Stop. |
| Keep optional links accurate | Show installed companion entry points. Require the QuestieDB provider for nearby service links. Recheck a missing provider and launch with the provider available. |
| Support focus actions safely | Offer learned focus controls as explicit clicks using localized spell names and a focus condition. Do not change the player's current target or save macros. |

In game, test a new character, a level 60 character and a pet class. Check temporary keys across reload, combat, changing party targets, changing pets, spending talents and moving the dock. Verify gamepad modifiers, all five activities, display scale and tooltips in the actual client before release.

## Second review against cbeaf6a9a

These decisions refine the earlier acceptance checks. Keep six optional addons. Atlas and Journal provide destinations while Routes plans travel. Market owns quotes. Training owns trainer records. Starter suggests actions. Clients with one plugin enabled must not require the other five.

### Market, Training and Starter

- M3. Bound the wait for browse, owned auctions and replication. On timeout, release the request and explain how to retry. Ignore stale callbacks after completion, cancellation or another request. A working scan batch must never expire. Never change the current tab on a late response. Blizzard provides no request ID for browse events, so this guarantee applies to our own delayed callbacks.
- M4. Prepare a sorted Search view once per snapshot with bounded work for full scans. Reuse it until replacement or close. When prices change during Shopping, update the visible list and keep the page in range. No automatic searches.
- T3. Coalesce learned spell and level refreshes for the visible planner independently of chat reminders. Closing the window must release UI-only subscriptions.
- S3. Alt-click an unlearned player skill in Starter to look up its localized name in Training when installed. Keep the existing setup path if recording is disabled. Normal clicks and skipped skills remain unchanged.
- S4. Remember the dock anchor per character, clamp it and provide a reset. If combat begins mid-drag, defer the stop or reset through CombatQueue. Test reload, reset and combat without editing protected frames.

### Navigation and Journal

- J3. Match recorded loot by encounter ID and preserve legacy name fallback. Accept localized encounter names alongside English for search and QuestieDB lookup without changing global locale. Verify Russian and English.
- J4. Cache static database links, drop rows and quest start locations on demand. Invalidate when the source changes. Keep quest state and wishlist stars live. Refreshing rolls must not repeat spawn lookups.
- A3. Alt-click an arbitrary Atlas map coordinate with Routes enabled. Send the actual quest title when routing from a pin or row. Preserve normal map navigation and Shift-click waypoints without Routes. Check zoomed coordinates.
- R7. Validate incoming destinations before dropping the current route or canceling service indexing. A missing pin or invalid coordinate must explain the failure and leave the previous journey intact. A valid destination supersedes it.

### Category evidence and scope

The comparisons below use public feature descriptions and [player reports on Forever setups](https://www.reddit.com/r/wowaddons/comments/1xp4lyn/what_addons_are_you_using_in_wow_forever/). They identify useful workflows. They do not measure market share or prove a universal preference.

| Category and references | Player need and decision |
| --- | --- |
| [Auctionator](https://www.curseforge.com/wow/addons/auctionator), [Cheap Upgrades](https://www.curseforge.com/wow/addons/cheap-upgrades) | Compare prices before spending gold. Market reuses a full scan for shopping, upgrade ranking and item values. [Players specifically mention prices in tooltips](https://www.reddit.com/r/classicwow/comments/1xmvn1o/top_12_addons_to_preinstall/). M5 adds opt-in bag and equipment prices from the last shared scan on Forever. Include the scan time, avoid duplicate Journal lines, ignore secret IDs and stop showing prices when sharing is disabled. A single stat comparison cannot predict actual DPS. |
| [OpenMap](https://www.curseforge.com/wow/addons/openmap), [Questie](https://www.curseforge.com/wow/addons/questie) | Pan to quest objectives without losing the list. Keep possible starts optional so players can explore. Atlas uses zone maps, with a direct route shortcut at the clicked position. Original map overlays and quest tracking belong to EllesmereUI. |
| [DungeonJournal](https://www.curseforge.com/wow/addons/dungeonjournal), [Ajax Journal](https://www.curseforge.com/wow/addons/ajax-journal), [Dicebound](https://www.curseforge.com/wow/addons/dicebound) | Decide which dungeon to join and see who won a drop. Use one Journal for boss records, quests, wanted items and roll history. Keep live rolls and group invitations in the original modules. Distinguish observed loot from possible drops. |
| [What's Training?](https://www.curseforge.com/wow/addons/whats-training), [leveling feedback](https://www.reddit.com/r/WowUI/comments/1xn6vnh/addon_small_addon_that_shows_what_you_gained_and/) | Avoid missing a rank and plan trainer costs. Training uses recorded prices and live recipe data. Starter can look up an unlearned action. Missing data must never imply that a skill is free or available. |
| [Shortest Path Forever](https://www.curseforge.com/wow/addons/shortest-path-forever), [Forever Travel Guide](https://www.curseforge.com/wow/addons/forever-travel-guide) | Select the next useful departure point across travel modes. Keep Routes independent so it also serves players using the original world map. Retain the current plan on invalid input. Distances within a zone are estimates. |
| ForeverStarter and [KeyBindProfiles](https://www.curseforge.com/wow/addons/keybindprofiles) | Start a new character without losing existing controls. Use reversible layouts and saved placement. Permanent assignments, custom menus and macros stay in the original controls described in the [Russian guide](ORIGINAL_ELLESMERE_RU.md). |

### Second review checks

The Lua 5.1 suite exercises all six manifests. A synthetic full scan with 10,031 distinct item IDs checked sort order, cancellation during sorting, preservation of Shopping page two and reuse of the sorted result. Timeout tests cover retry and stale timer callbacks. Other tests cover Russian encounter lookup, repeated database reads, invalid route replacements, zoomed map clicks, visible training refreshes, the unlearned-skill shortcut, and dock placement across login and combat. These are mocked checks. Live client timings, taint, actual auction service delays and frame layout still require in-game verification.

## World data providers

Atlas, Journal and Routes include the same WorldData file. The first caller publishes the shared service. It registers no events or timers. Each plugin controls its own opt-in, cancellation and resumption. A missing companion must leave the others usable.

- Blizzard supplies current map quests, visible log entries, offers, dungeon quests and tracked waypoints. Read player progress live. Never consult QuestieDB for an Atlas title when the source is off.
- On Forever, obtain the optional [QuestieDB contract 6](https://github.com/Questie/QuestieDB/blob/master/docs/api.md) only after an explicit request. Cache the first successful handle for the session. Do not copy the full database into SavedVariables. This controls our calls and cannot defer another addon's own startup.
- Atlas and Journal share a single pass over quest IDs. Keep IDs for supported areas only. Areas of one dungeon share an ordered bucket. Resolve details on demand. Index loot only for Journal and services only for Routes. Reuse up to 128 small spawn lists in the most recently requested area, with at most 64 points per entry. A zone change replaces this cache.
- Each index batch processes at most 64 records. Quest, item and service workers share a soft 1 ms frame budget. Charge enumeration as well as row decoding. A single provider call cannot be interrupted. The budget excludes UI rendering and live game API calls.
- Exercise all three plugins together, without QuestieDB, with a missing contract and with a compatible mock. For 10,031 synthetic quests expect one enumeration and 10,031 area reads across both consumers. Simulate an expensive enumeration, a second consumer in the same frame, a zone change, a collision and two areas for one dungeon. Check live performance separately.

## Final integration review

These acceptance checks apply to the existing six plugins. A shared data source does not require the other planners to be enabled.

| Area | Behavior and regression check |
| --- | --- |
| Atlas | With QuestieDB off and an empty native offer cache, request eligible map data. Repaint on delivery and re-request on invalidation. Do no work after close. |
| Market quotes | Retain the lowest valid unit price even when its item name is missing. Resolve the name independently. Never submit the numeric placeholder as a text query. |
| Market ownership | Keep shopping lists scoped to confirmed ruleset and faction on Forever. Missing, secret or neutral faction data must not create a shared fallback list or report an item as saved. |
| Training | A zero cost is free. A missing cost remains unknown. Include only known amounts in totals and show how many costs are missing in the planner and reminders. A later visit can fill the gap. |
| Starter | Distinguish an unlearned pet ability, a learned ability missing from the pet bar and a usable pet action. None should open the player trainer search. |
| Journal | If the selected row disappears, choose a visible replacement after clamping the scroll position. Reset the details offset. Preserve selection when scrolling manually. |
| Registration | Validate each manifest alone, all six in two load orders and the retail pair against the suite's registration code. Search prebuild must not open windows or fetch optional data. |

## Native integration acceptance criteria

These criteria apply to a matched core and plugin build with plugin API 11. The six folders remain optional. Each feature has a single owner.

| Owner | Acceptance check |
| --- | --- |
| Core settings and windows | Search can index each loaded module without creating gameplay frames. Window controls use native widgets and Undo. Keep reset, stop and restore steps attached to their options page. Locking a window preserves the active selection and route. Position survives reopen, reset and profile switching. A visible window has a mover in Unlock Mode. |
| Profiles | Register one namespace per addon and module. Support profile import, export, sync and spec or conditional overrides. Export position and scale with the full module. Preserve each destination’s position and scale during sync. Drop unregistered fields, tables, non-finite numbers, invalid ranges and unknown dropdown choices. Preserve false and zero. Never replay a gameplay action through a profile. |
| Market and Training | Seed missing settings after the addon’s saved variables have loaded. Apply migrated trainer subscriptions immediately. Leave shopping records, trainer observations and session price snapshots outside shared settings. Clearing price sharing invalidates the snapshot. |
| Starter and Action Bars | Preview the selected activity, class tree and control scheme. Require explicit activation. Keep dock placement local to the character. Identify existing owners of occupied action keys. Defer protected work in combat. |
| Journal, Market and Bags | Use one wishlist and one upgrade calculation. With indicators disabled, skip item comparisons. Price tooltips reuse the existing Market source. |
| Atlas, Routes and Journal | Tracker, minimap and group links must tolerate missing providers and unavailable locations. Preserve ordinary clicks. Hovering must never initiate indexing. Stop route refresh when the window closes. |
| Quickdraw | Offer launchers for installed modules. Preserve saved slots when a plugin is disabled. Skip unavailable actions and block in combat. |
| Verification | Check both registration orders and single plugins, packaged manifests, English and Russian labels, combat deferral, repeated show/hide, sync, Undo and override reversion. Verify actual protected actions, frame placement and text clipping in the client before upstream release. |
