# EllesmereUI plugin guide

These four optional addons cover seven reference addons. The choices below favor features that work together and reuse existing EllesmereUI controls. They are recommendations by task, not a ranking by downloads.

| Task | Recommended reference | EllesmereUI equivalent |
| --- | --- | --- |
| Find prices and plan purchases | [Auctionator](https://www.curseforge.com/wow/addons/auctionator) for shopping, [Cheap Upgrades](https://www.curseforge.com/wow/addons/cheap-upgrades) for value per slot | Market uses one scan for both. |
| Explore and find quests | [OpenMap](https://www.curseforge.com/wow/addons/openmap) for navigation, [Questie](https://www.curseforge.com/wow/addons/questie) for locations | Atlas puts the quest list beside the map. Quest Tracker handles tracking. |
| Plan dungeon runs | [DungeonJournal](https://www.curseforge.com/wow/addons/dungeonjournal) for quests and bosses, [Dicebound](https://www.curseforge.com/wow/addons/dicebound) for wishlists and rolls | Dungeon Journal shares one list of bosses and loot. Group Finder and Quality of Life handle live groups and rolls. |
| Budget for skills | [What's Training?](https://www.curseforge.com/wow/addons/whats-training) for upcoming spells and recipes | Training remembers trainers separately for each character. |

## Install

1. Use a package built from this checkout. The release packager places each plugin beside `EllesmereUI` under `Interface/AddOns`. When testing from source, use a working EllesmereUI install with libraries and the matching core and options files. Copy each desired plugin directory beside the core. Keep the Forever Essentials folder installed for Journal entrance data.
2. Enable EllesmereUI, EllesmereUIOptions and the desired plugins in the game's AddOns list. Restart the client after installing new folders. Atlas and Market target retail and WoW Forever. Journal and Training target Forever only.
3. For extra Forever locations and drops, optionally install [QuestieDB](https://www.curseforge.com/wow/addons/questiedb) with [API contract 6](https://github.com/Questie/QuestieDB/blob/master/docs/api.md). Enable it before login. Neither Questie nor a separate map addon is required.
4. Type `/eui`. Each plugin adds a sidebar section. Search settings by their exact English names below. Existing settings require their corresponding EllesmereUI modules. Accept a reload prompt when offered.

## Market

Open **Market > Auction House > Shopping**. Set **Max gold per item** (zero means unlimited), **Upgrade metric**, **Minimum gain**, and **Best per slot**. Choose **Gold per point** to compare cost for each extra point of the selected stat.

1. Visit an auctioneer and type `/euimarket`. Enter a name and press **Find**. Narrow the name if results are partial.
2. Right-click a result to save or remove it. **Shopping** keeps the last price and previous different price. Hover for details. Click a row to search again. Lists use realm on retail and ruleset plus faction on Forever.
3. Press **Full scan** for **Upgrades**. The scan considers usable buyouts and compares one metric against equipped gear. Review the item tooltip before buying. Rescan after changing gear or filters. Blizzard limits repeat scans.
4. Click **Listings** to compare your active buyouts with the lowest prices seen in the last results. Prices combine variants by item ID. Confirm the actual variant and price in the auction house. Buy, sell and cancel there. Search for **Auction House** in Blizzard Skins+ to style those views.

On Forever, enable **Share full scan prices** before scanning. Under **Forever Essentials > Loot**, enable **Enable Loot Feed** and either **Show Item Price** or **Gold per Hour Tracker**. Turn on **Use Auction Prices** and choose **Market** in its cog. The same source is available under **General > Enable Junk Items Window > Use Auction Prices**. Missing quotes fall back to vendor prices. Shared prices last until logout, reload or disabling sharing. Closing Market cancels pending scans and clears detailed results.

Market does not simulate specs, calculate crafting profits, automate trades or maintain long-term charts.

## Atlas

Type `/euiatlas` or use **Atlas > Quest Map > Explore > Open**. **My zone** returns to the player. Right-click the map or choose **Parent** to zoom out to the surrounding region. Click a zone to enter it. Scroll to zoom, drag to pan and press **Reset** to fit the current map.

- Search by title or exact quest ID. Scroll the list. Click a row to focus its pins and click again to restore the other quests. Hover for objectives. The map shows up to 100 quest pins, with up to 20 locations per quest.
- `*` marks objectives, `?` turn-ins, `!` client offers and `@` your position when available. Position updates when movement stops. Click a quest pin or Shift-click the map to set a waypoint outside combat.
- On Forever, click **QuestieDB off** to start indexing. The button changes to **QuestieDB on** when ready. `~` marks possible starts. Level, class, race and basic prerequisites narrow suggestions. Reputation, professions, seasonal rules and other conditions can still block a quest. The index uses zone assignments and samples spawn sites. Some sources and completed objectives can remain visible.

Atlas uses individual client maps. It does not stitch the continents into one seamless image or add minimap pins.

### Existing map and quest controls

- **Forever Essentials > General** controls the normal world map. Enable **Reveal Unexplored Areas**, **Show Zone Levels**, **Show Fishing Skill** and **Show Map Markers** as desired. Use the marker cog to choose sets. Click a marker to link it in chat. **Fade Map While Moving** and **Show the Game Behind the Map** adjust visibility. **Show Waypoints in the World** displays a tracked map pin or quest in the world.
- In **Quest Tracker**, enable **Enable EUI Quest Tracker** for the custom tracker where available. With Blizzard's tracker on Forever, enable **Experimental Quest Tools** to expose **Sort Quests**, **Filter Quests** and **Auto Track Zone Quests**. Use **Announce Progress** for party updates and choose completion sounds. **Auto Accept Quests**, **Auto Turn In Quests** and **Wowhead Quest Links** are separate controls.
- Under **Forever Essentials > General**, enable **Quest Item Sparkles** and choose **Text** or **Icon** under **Most Valuable Quest Reward** to see vendor value guidance.

## Dungeon Journal on Forever

Open **Dungeon Journal > Field Guide** or type `/euijournal`. Select a dungeon to browse bosses. Click an entrance and then the map link printed in chat. The catalog covers 246 encounters across 29 instances from [Blizzard's DungeonEncounter data](https://wago.tools/db2/DungeonEncounter?build=1.60.1.71346).

- `/euijournal quests` shows relevant quests in your log and available reward information. **Load QuestieDB** adds possible dungeon quests for both factions, starter locations and candidate boss drops. Drops depend on exact English boss-name matches. The database cannot guarantee eligibility or complete loot tables.
- Click a reward or drop on the right to star it. Use `/euijournal wishlist` to review stars. `/euijournal want 12345` toggles item ID 12345.
- `/euijournal rolls` shows recent drops, votes and winners where the client supplies them. The journal keeps up to 60 drops per character. **Fold** keeps recording kills and rolls in a small strip. **Open** restores it. Closing stops recording. Reopening imports available client loot history.

### Existing group and roll controls

1. Under **Group Finder > Premade Search**, turn on **Enable Group Finder**. In Looking For Group, choose **Activity Filter** and **Directions**. Select a listing for **Send Message** or **Group Invite**. **Forever Essentials > General > Show Player Zones in LFG** adds zone information.
2. Search **Quality of Life** for **Enable Loot Roll Frame**. Configure **Show Roll List** and **Show Winner**. Shift-hover a roll icon to compare gear. You choose how to roll. **Auto-Confirm Bind on Pickup Rolls** is a separate confirmation preference.

The journal has no cross-player sync, external group channel or player ratings.

## Training on Forever

1. Type `/euitrain options` or open **Training > Planner**. Enable **Remember trainer visits**. Optionally enable **Level-up reminder** for saved general skills.
2. Visit each class, weapon, profession or pet trainer with all service filters checked. Open `/euitrain`. **Here** shows the current trainer. Other tabs combine saved visits. Search by skill, trainer, zone or requirement.
3. Review prices and next-level totals. **Check now** means you reached the recorded level. Verify other requirements at the trainer. Right-click to skip or restore a skill. Ctrl-right-click affects all recorded ranks. Pet training points are separate.
4. Open a profession and click **Recipes** to refresh the client-provided recipe list and sources. Revisit trainers to refresh prices. There is no preloaded trainer catalog.

**Quality of Life > UI > Train All Button** buys eligible services at supported trainers. It can buy skills skipped in the planner. **Forever Essentials > General > Auto Uprank Spells on Bars** updates action bars after training. Search Blizzard Skins+ for **Trainer** to style the trainer window.
