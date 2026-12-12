# EllesmereUI plugin guide

These six optional addons cover nine reference addons. The choices below favor features that work together and reuse existing EllesmereUI controls. They are recommendations by task, not a ranking by downloads.

| Task | Recommended reference | EllesmereUI equivalent |
| --- | --- | --- |
| Find prices and plan purchases | [Auctionator](https://www.curseforge.com/wow/addons/auctionator) for shopping, [Cheap Upgrades](https://www.curseforge.com/wow/addons/cheap-upgrades) for value per slot | Market uses one scan for both. |
| Explore and find quests | [OpenMap](https://www.curseforge.com/wow/addons/openmap) for navigation, [Questie](https://www.curseforge.com/wow/addons/questie) for locations | Atlas puts the quest list beside the map. Quest Tracker handles tracking. |
| Plan dungeon runs | [DungeonJournal](https://www.curseforge.com/wow/addons/dungeonjournal) for quests and bosses, [Dicebound](https://www.curseforge.com/wow/addons/dicebound) for wishlists and rolls | Dungeon Journal shares one list of bosses and loot. Group Finder and Quality of Life handle live groups and rolls. |
| Budget for skills | [What's Training?](https://www.curseforge.com/wow/addons/whats-training) for upcoming spells and recipes | Training remembers trainers separately for each character. |
| Get to a destination | [Shortest Path Forever](https://www.curseforge.com/wow/addons/shortest-path-forever) for pin guidance and nearby services, [Forever Travel Guide](https://www.curseforge.com/wow/addons/forever-travel-guide) for multi-leg timing | Routes plans journeys independently. Atlas and Dungeon Journal can send locations to it. |
| Set up a character | ForeverStarter for starter controls and class presets | Starter combines talent plans, free-key shortcuts, profession actions and a reversible dock. |

## Как проверить Ellesmere Fullstack в WoW Forever

Откройте `/eui`. Названия в таблице соответствуют русской локали. В английском клиенте используйте названия из разделов ниже. У каждого плагина своя папка, его можно отключить в списке модификаций. Для полной интеграции используйте ядро, настройки и плагины из одной сборки.

| Раздел | Команда | Что проверить |
| --- | --- | --- |
| Атлас | `/euiatlas` | Выберите задание. Нажмите «Маршруты», затем «Задания», чтобы вернуться к тому же поиску и масштабу карты. |
| Маршруты | `/euiroute` | На открытой карте выберите «Места», затем пункт назначения. «Шаги» покажут путь. Если карта закрыта, откроется отдельный планировщик. |
| Путеводитель по подземельям | `/euijournal` | Выберите начальную вкладку. Добавьте предмет в список желаний через `/euijournal want 12345`, подставив ID предмета. Повтор команды убирает его. |
| Рынок | `/euimarket` | Выберите характеристику и минимальный прирост. Для цен включите «Делиться ценами полного сканирования» и «Цены в подсказках сумок», затем выполните полное сканирование у аукциониста. |
| Обучение | `/euitrain` | Включите запись посещений и напоминания. Посетите учителя, затем проверьте сохранённые предложения. |
| Стартовая панель | `/euistarter` | Выберите ветку, режим и управление. Нажмите «Предпросмотр раскладки». Для активации потребуется отдельное подтверждение. Команда `/euistarter stop` освобождает клавиши. |

### Где искать функции в игре

- **Книга заклинаний**. Нажмите P и выберите «Обучение» рядом с «Навыками». Можно искать умения и смотреть стоимость до первого визита. У учителя кнопка «Навыки и рецепты» открывает план рядом с его предложениями. После посещения записанные цены имеют приоритет над примерными.
- **Аукцион**. Вкладка «Рынок» стоит рядом с «Купить», «Продать» и «Аукционы». Она использует текущую выдачу. В «Сумках» наведите курсор на стопку для сравнения цен. ПКМ добавляет предмет в покупки или удаляет его, Shift + ЛКМ меняет количество. Для проверки конкретного предмета введите `/euimarket Зелье`. Вне аукциона доступны список, поиск по сохранённому скану и ID. Включите «Сохранять последний полный скан» до сканирования, если нужны цены после перезагрузки. Срок действия по умолчанию составляет 12 часов.
- **Карта**. В настройках «Атласа» включите «Открывать Атлас клавишей карты мира» и при желании «Цели заданий на миникарте». Клавиша M откроет Атлас. Колесо приближает участок под курсором до 64×. «Убрать туман» относится к рисованной карте. «Ландшафт» показывает местность без тумана там, где есть текстуры. В правой колонке «Маршруты» переключают список заданий на выбор места и шаги маршрута. Alt + щелчок по карте запускает навигацию. Положение стрелки меняется в Unlock Mode.
- **Подземелья**. Выберите подземелье и нажмите на босса либо «Задания». Вкладка «Добыча» ищет предметы по названию или ID и показывает источники. Alt + щелчок по предмету открывает «Рынок», «Назад» возвращает к прежней странице. В поиске группы включите «Быстрые действия для подземелий», чтобы открыть «Журнал» вместо результатов. «Группы по списку желаний» поднимают или отбирают нужные группы. «Предпросмотр заявок в группу» позволяет проверить текст до ручной отправки.
- **Подсказки предметов**. В настройках сумок включите «Названия заданий в сумках», «Сравнение по веткам талантов», «Сравнение цен продажи» и «Реагенты для профессий». После входа откройте нужные профессии для чтения изученных рецептов. Для цен аукциона включите обмен ценами в «Рынке» и выполните полный скан. Сравнение цен дано за единицу до комиссии. Для связанных с заданием предметов и известных реагентов рекомендация продажи скрывается.
- **Улучшения**. Баллы по трём веткам показывают разницу с экипировкой по весам характеристик. Процент рассчитывается от баллов надетого предмета. При нулевой базе вместо процента показан прочерк. Эффекты срабатываний и бонусы комплектов не учтены. В настройках «Рынка» выберите ветку и включите «Лучшая награда за задание» для отметки в окне награды.
- **Стартовая панель**. Все пять режимов оставлены из-за различий в управлении. Соло отдаёт приоритет самостоятельной игре, группа добавляет выбор союзников, подземелье сочетает союзников с метками, рейд оставляет метки без четырёх клавиш группы, PvP добавляет фокус и выбор ближайшего вражеского игрока.

### Окна и профили


Панели используют фон, рамку и акцент активного оформления EllesmereUI. Встроенные разделы следуют за окном игры. Для самостоятельных окон можно менять масштаб, прозрачность, блокировать перетаскивание и сбрасывать позицию. Для точного размещения сначала откройте нужное окно, затем включите **Unlock Mode**. У активной панели Starter есть собственная позиция для персонажа.

Для проверки создайте второй профиль в **Profiles**. Измените масштаб одного окна. Проверьте отмену правки через Undo, затем вернитесь к первому профилю. Значок синхронизации рядом с модулем появляется при наличии нескольких профилей. Выберите профили для синхронизации и укажите источник настроек. При синхронизации каждый профиль сохраняет собственные положение и масштаб окна. Для отдельных значений по специализации используйте переопределения на странице модуля.

При экспорте переносятся настройки модуля, включая положение окна. История добычи, список желаний, посещения учителей, покупки и цены в профиль не входят. Смена профиля не активирует раскладку Starter. После смены критерия сравнения обновите результаты аукциона новым сканированием.

### Связи между модулями

Дополнительные отметки и команды меню по умолчанию выключены. Найти переключатель можно по его названию в поиске `/eui`.

- **Трекер заданий**. Включите собственный трекер EUI, затем «Атлас заданий в меню ПКМ» и «Маршруты в меню ПКМ». Щёлкните правой кнопкой по заданию и выберите действие.
- **Миникарта**. Включите открытие микроменю средней кнопкой и «Быстрая навигация». Нажмите среднюю кнопку на миникарте. Ctrl+клик на атласе или маршрутах использует текущее задание. При активной навигации подсказка маршрута показывает следующий шаг и после закрытия планировщика.
- **Поиск группы**. Включите «Быстрые действия для подземелий». В результатах для одного подземелья наведите курсор на кнопку направления. Ctrl+клик откроет путеводитель, Alt+клик построит маршрут. Обычный клик ставит метку.
- **Сумки → Категории**. Включите «Звёзды списка желаний» и «Стрелки улучшений от плагина „Рынок“». Сравнение использует экипировку и критерий рынка. Для стрелок сканирование аукциона не требуется.
- **Quickdraw**. В панелях интерфейса добавьте нужные действия или выберите набор «Плагины Ellesmere». Открытие окон через Quickdraw доступно вне боя.
- **Панели команд → Bar Display**. Откройте Starter или нажмите «Показать управление». Наведите курсор на занятую клавишу, чтобы увидеть владельца назначения.

Базовые задания и метки доступны через API Blizzard. Для дополнительных данных включите совместимую QuestieDB до входа в мир и запустите загрузку данных в нужном окне. Без неё часть источников добычи и мест выдачи заданий будет недоступна.

Штатные возможности исходной версии собраны в [отдельном руководстве](ORIGINAL_ELLESMERE_RU.md).

## Install

1. Use a package built from this checkout. The release packager places each plugin beside `EllesmereUI` under `Interface/AddOns`. When testing from source, use a working EllesmereUI install with libraries and the matching core and options files. Copy each desired plugin directory beside the core. Keep the Forever Essentials folder installed for shared area mappings, entrances and travel data. Enable Forever Essentials for flight estimates. Keep the matching EllesmereUILocales folder installed for Journal boss names.
2. Enable EllesmereUI, EllesmereUIOptions and the desired plugins in the game's AddOns list. Restart the client after installing new folders. Atlas and Market target retail and WoW Forever. Routes, Journal, Starter and Training target Forever only.
3. For extra Forever locations and drops, optionally install [QuestieDB](https://www.curseforge.com/wow/addons/questiedb) with [API contract 6](https://github.com/Questie/QuestieDB/blob/master/docs/api.md). Enable it before login. Neither Questie nor a separate map addon is required.
4. Type `/eui`. Each plugin adds a sidebar section. Search settings by their exact English names below. Existing settings require their corresponding EllesmereUI modules. Accept a reload prompt when offered.

## Market

Open **Market > Auction House > Shopping**. Set **Max gold per item** (zero means unlimited), **Upgrade metric**, **Minimum gain**, and **Best per slot**. Choose **Gold per point** to compare cost for each extra point of the selected stat.

1. Visit an auctioneer and select **Market** beside the native tabs or type `/euimarket`. Enter a name and press **Find**. Wait for the current request to finish. Narrow the name if results are partial. Switching tabs while waiting keeps the new tab open.
2. Right-click a result to save or remove it. **Shopping** keeps the current quote and up to eight previous price changes. Shift-click to set a quantity. **Bags** compares stack values before fees. Hover for details. Click a row to search again. Lists use realm on retail and ruleset plus faction on Forever.
3. Press **Full scan** for **Upgrades**. The scan considers usable buyouts and compares one metric against equipped gear. Review the item tooltip before buying. Rescan after changing gear or filters. Blizzard limits repeat scans.
4. Click **Listings** to compare your active buyouts with the latest search. Items missing from that search use the last full scan. Hover for the quote source and time. Prices combine variants by item ID. Confirm the actual variant and price in the auction house. Buy, sell and cancel there. Search for **Auction House** in Blizzard Skins+ to style those views.

On Forever, enable **Share full scan prices** before scanning. Under **Forever Essentials > Loot**, enable **Enable Loot Feed** and either **Show Item Price** or **Gold per Hour Tracker**. Turn on **Use Auction Prices** and choose **Market** in its cog. The same source is available under **General > Enable Junk Items Window > Use Auction Prices**. Missing quotes fall back to vendor prices. Enable **Save Last Full Scan** to retain quotes after a reload. **Quote Lifetime (hours)** ranges from 1 to 72, with a default of 12. Closing Market cancels pending scans and clears detailed results.

On Forever, enable **Share full scan prices** and **Bag price tooltips** in Market. Run **Full scan** and hover over bag or equipment items. The line shows the scan time and lowest unit price for the item ID across variants. Turn off sharing to remove these tooltip prices. If a request times out, retry when the auction house is available.

Market does not simulate specs, calculate crafting profits, automate trades or maintain long-term charts.

## Atlas

Type `/euiatlas` or use **Atlas > Quest Map > Explore > Open**. Enable **Open Atlas with the world map key** to use your current world map binding, usually M. The **Blizzard map** button opens the original map outside combat. Turning the setting off restores the original binding. Binding changes made in combat apply when combat ends.

- **My zone** returns to your location. Right-click or choose **Parent** to go up a map level. Click a zone to enter it. Scroll to zoom up to 64 times around your cursor, drag to pan and use **Reset** to fit the current map.
- With Routes installed on Forever, select **Routes** to replace the quest list with the planner. Choose a destination under **Places**. **Steps** shows the itinerary, and the map previews the path. **Quests** restores the previous quest search and selection. Switching panels keeps the map position, zoom and destination.
- On Forever, **Terrain** displays the client's outdoor minimap tiles. The painted map remains visible where tiles are missing or the view is too wide. **Reveal map** fills in unexplored areas from the available zone art. **Restore fog** brings back the explored view. Neither changes exploration progress.
- Search by title, target name or exact quest ID. Click **All quests** to show only active quests. Click **Active only** to restore offers and possible starts. Click a row to focus its pins and click again to restore the other quests. Hover for objectives. The map shows up to 100 quest pins, with up to 20 locations per quest. When you reach the limit, search or focus a quest to see its locations.
- Click a quest pin or Shift-click the map to set a waypoint outside combat. On Forever, Alt-click a pin, quest row or map point to start navigation with Routes. In Atlas settings, **Quest objectives on the minimap** shows nearby objectives and turn-ins while the map is closed.
- On Forever, click **QuestieDB off** to start indexing. The button changes to **QuestieDB on** when ready. To use the provider across sessions, enable **Use QuestieDB on login**. Gray icons mark possible starts. Level, class, race and basic prerequisites narrow suggestions. Reputation, professions, seasonal rules and other conditions can still block a quest. The index uses zone assignments and samples spawn sites. Some sources and completed objectives can remain visible.

### Existing map and quest controls

- **Forever Essentials > General** controls the normal world map. Enable **Reveal Unexplored Areas**, **Show Zone Levels**, **Show Fishing Skill** and **Show Map Markers** as desired. Use the marker cog to choose sets. Click a marker to link it in chat. **Fade Map While Moving** and **Show the Game Behind the Map** adjust visibility. **Show Waypoints in the World** displays a tracked map pin or quest in the world.
- In **Quest Tracker**, enable **Enable EUI Quest Tracker** for the custom tracker where available. With Blizzard's tracker on Forever, enable **Experimental Quest Tools** to expose **Sort Quests**, **Filter Quests** and **Auto Track Zone Quests**. Use **Announce Progress** for party updates and choose completion sounds. **Auto Accept Quests**, **Auto Turn In Quests** and **Wowhead Quest Links** are separate controls.
- Under **Forever Essentials > General**, enable **Quest Item Sparkles** and choose **Text** or **Icon** under **Most Valuable Quest Reward** to see vendor value guidance.

## Dungeon Journal on Forever

Open **Dungeon Journal > Field Guide** or type `/euijournal`. Select a dungeon to browse bosses. Click an entrance and then the map link printed in chat. The catalog covers 246 encounters across 29 instances from [Blizzard's DungeonEncounter data](https://wago.tools/db2/DungeonEncounter?build=1.60.1.71346).

- `/euijournal loot` searches by item name or ID. The built-in Classic reference covers 707 items from 161 encounters and 279 quests on 20 maps. The other nine maps rely on available in-game or provider data. Associations from [CMaNGOS Classic DB](https://github.com/cmangos/classic-db) can differ in Forever, even when IDs match the client.
- `/euijournal quests` shows relevant quests in your log and available reward information. **Load QuestieDB** adds possible dungeon quests for both factions, starter locations and candidate boss drops. Drops depend on matching boss names in English or an available localized alias. Install the matching EllesmereUILocales folder for translated names. The database cannot guarantee eligibility or complete loot tables.
- Click a reward or drop on the right to star it. Use `/euijournal wishlist` to review stars. `/euijournal want 12345` toggles item ID 12345.
- `/euijournal rolls` shows recent drops, votes and winners where the client supplies them. The journal keeps up to 60 drops per character. **Fold** keeps recording kills and rolls in a small strip. **Open** restores it. Closing stops recording. Reopening imports available client loot history.

### Existing group and roll controls

1. Under **Group Finder > Premade Search**, turn on **Enable Group Finder**. In Looking For Group, choose **Activity Filter** and **Directions**. Select a listing for **Send Message** or **Group Invite**. **Forever Essentials > General > Show Player Zones in LFG** adds zone information.
2. Search **Quality of Life** for **Enable Loot Roll Frame**. Configure **Show Roll List** and **Show Winner**. Shift-hover a roll icon to compare gear. You choose how to roll. **Auto-Confirm Bind on Pickup Rolls** is a separate confirmation preference.

The journal has no cross-player sync, external group channel or player ratings.

## Training on Forever

1. Type `/euitrain options` or open **Training > Planner**. Enable **Remember trainer visits**. Optionally enable **Level-up reminder** for saved general skills.
2. Visit each class, weapon, profession or pet trainer with all service filters checked. Open `/euitrain`. **Here** shows the current trainer. Other tabs combine saved visits. Search by skill, trainer, zone or requirement.
3. Review prices and next-level totals. **Check now** lists skills whose recorded level you reached. Its estimated cost stays separate from the confirmed available total. Verify other requirements at the trainer. Right-click to skip or restore a skill. Ctrl-right-click affects all recorded ranks. Pet training points are separate.
4. Open a profession and click **Recipes** to refresh the client-provided recipe list and sources. Revisit trainers to refresh prices. The built-in guide uses [Forever skill data](https://wago.tools/db2/SkillLineAbility?build=1.60.1.71346) and estimated trainer costs from [CMaNGOS Classic DB](https://github.com/cmangos/classic-db). Talent and racial requirements can affect availability.

**Quality of Life > UI > Train All Button** buys eligible services at supported trainers. It can buy skills skipped in the planner. **Forever Essentials > General > Auto Uprank Spells on Bars** updates action bars after training. Search Blizzard Skins+ for **Trainer** to style the trainer window.

## Routes on Forever

Enable **EllesmereUI Routes** in the AddOns list. Open **Routes > Route Planner > Travel > Open planner** or type `/euiroute`. If Atlas is open, the planner appears beside the map. With Atlas closed or disabled, the command opens the standalone planner. Type the command again to close the planner.

1. Choose a destination under **Places** or in the standalone planner's left column. Search by zone, entrance or flight point. A zone center is an approximate destination. Undiscovered flight points are places to visit.
2. Read **Steps** or the planner's right column. Each step shows where to depart and how long walking there plus the crossing or flight may take. Click a step outside combat to replace the current map pin with its departure point. Click the last row to pin the destination. Planning alone leaves the pin unchanged.
3. Choose **Start navigation** (`/euiroute go`) or **Route on map** (`/euiroute map`). The arrow shows the next departure relative to your character's facing. The star on the minimap marks its direction. Click the arrow to open the route map. Drag to move it. Right-click it or use `/euiroute stop` to stop navigation. The numbered points correspond to the steps in the planner. Lines show estimated travel between points. Navigation works on the Blizzard map without Atlas.
4. Travel manually. The active route updates as you enter another zone or land. **Replan** refreshes your position. **Flights on** toggles flight suggestions. **No flight data** means you need to enable Forever Essentials and reload. The final destination stays in the planner while you track intermediate points.
5. Type `/euiroute nearby` or click **Nearby** to index friendly service NPCs using optional QuestieDB. Search by name or role, such as vendor, repair, trainer, banker or innkeeper. Results cover the current zone, sorted by straight-line distance. Phasing and reputation can affect access. **All places** restores the regular list.

| Destination | How to select it |
| --- | --- |
| World map pin | Place a pin and run `/euiroute pin`. A continent pin needs a recognizable zone underneath. |
| Atlas or Dungeon Journal | Alt-click an Atlas quest pin or a Journal entrance. Journal folds and keeps recording. |
| Tracked quest | Select a quest to track and use `/euiroute quest`. This uses the client's next available position. |
| Corpse | Use `/euiroute corpse` when the game reports the corpse on your current map. Ghost routes use roads and walking. |
| Coordinates | `/euiroute 1436 42.5 71.7` plans a trip to the Deadmines entrance in Westfall. Values are map ID and two percentages. |
| Hearthstone shortcut | Stand at your bound inn and enter `/euiroute home`. The planner saves your position for this character. It considers the shortcut when your Hearthstone is available and the bind name matches. Use the item yourself. After rebinding, record the new inn or run `/euiroute forget`. |

### Existing navigation controls

In **Quality of Life**, enable **Waypoint Arrow** for bearing and distance. Its cog adjusts size and **Highlight When On Course**. Enable **Enable /way Command** for coordinate links. Its cog includes **Hand-Placed Pin Arrival**. **Enable /euipaste Command** accepts a list of /way lines.

Under **Forever Essentials > General**, enable **Show Waypoints in the World** for the in-world marker. **Show Map Markers** opens a cog for exits, flight points, dungeons and transport. Under **Travel**, turn on **Enable Flight Timer** for the in-flight display. The flight map also shows estimates on hover.

### Reading estimated times

Routes compares walking between known exits, directed boats, zeppelins, the tram, skycutters and discovered flights. It uses straight lines inside a zone. Cliffs, water, locked paths and hostile areas can require detours. Transport times use fixed estimates, without live departure schedules. A route can be unavailable for an instance or an unmapped area. The planner does not model class teleports, unverified portal landings, lifts, guide-addon steps or terrain-aware walking.

## Shortcuts between plugins on Forever

- Alt-click a point on the Atlas map to route there, or Alt-click an Atlas quest row to route to its first mapped location. Alt-click an individual pin to choose a different location. In Dungeon Journal, Alt-click an entrance or a mapped quest giver. These shortcuts require Routes.
- With Routes enabled, revisit a trainer. Alt-left-click a saved skill in Training to plan a return trip. The destination is where you stood during the visit. For a new location, use **Find trainer** in Training or **Find auctioneer** in Market with Routes and QuestieDB. Check that the NPC offers the service you need before setting out.
- With Market enabled, hover over a right-hand loot row in Dungeon Journal to see a saved price when available. Alt-click it to open a Market search. At the auction house, press **Find** for current listings. Ordinary clicks still toggle the wishlist.

## Starter on Forever

Enable **EllesmereUI Starter** and type `/euistarter` on the character you want to configure. Disable the original ForeverStarter if you previously used it to set bindings. Disabling it leaves any permanent changes it already made in place.

### Talent plans

Each specialization has one suggested level 10–60 progression. Choose by role and adjust for your group, equipment and play style. These are curated starting points without simulation or a claim of optimal damage. Talent points are spent manually. In `/eui`, open **Forever Essentials > General > Classic Windows** and enable **Classic Talents** or **Classic Spellbook** to use the classic layouts.

The splits below follow the class's three talent trees in order. The plans use [Forever build 1.60.1.71346 talent data](https://wago.tools/db2/TraitNode?build=1.60.1.71346). Check the in-game trees after balance patches.

| Class | First tree | Second tree | Third tree |
| --- | --- | --- | --- |
| Druid | Balance (Ranged DPS) 33/0/18 | Feral (Melee DPS) 0/35/16 | Restoration (Healer) 15/0/36 |
| Hunter | Beast Mastery (Pet DPS) 31/20/0 | Marksmanship (Ranged DPS) 17/34/0 | Survival (Melee DPS) 17/3/31 |
| Mage | Arcane (Ranged DPS) 34/0/17 | Fire (Ranged DPS) 16/35/0 | Frost (Ranged DPS) 16/0/35 |
| Paladin | Holy (Healer) 31/20/0 | Protection (Tank) 14/32/5 | Retribution (Melee DPS) 15/1/35 |
| Priest | Discipline (Healer) 34/17/0 | Holy (Healer) 16/35/0 | Shadow (Ranged DPS) 17/0/34 |
| Rogue | Assassination (Melee DPS) 31/20/0 | Combat (Melee DPS) 19/32/0 | Subtlety (PvP) 19/0/32 |
| Shaman | Elemental (Ranged DPS) 31/0/20 | Enhancement (Melee DPS) 20/31/0 | Restoration (Healer) 5/8/38 |
| Warlock | Affliction (Ranged DPS) 36/0/15 | Demonology (Pet DPS) 12/34/5 | Destruction (Ranged DPS) 12/5/34 |
| Warrior | Arms (Melee DPS) 31/20/0 | Fury (Melee DPS) 19/32/0 | Protection (Tank) 10/5/36 |

### Set up your buttons

1. Choose a specialization and **Solo**, **Party**, **Dungeon**, **Raid** or **PvP**. This changes which actions get the first shortcuts. Use **Talents** or `/euistarter build` for the leveling order. Switch tabs and search to preview available actions.
2. Click the layout name to cycle **Chords**, **Classic** and **Gamepad**. Chords uses combinations of two modifiers. Classic starts with unmodified keys, then Shift and Alt. Gamepad uses face buttons and the D-pad. Set up Shift, Ctrl and Alt modifiers in the game's controller settings first.
3. Check **Controls** for existing bindings. A busy shortcut keeps its current assignment. You can still click the corresponding dock button. **Activate** and confirm to show your character's dock. Drag its header out of combat to move it. Placement is saved per character. Use **Reset dock position** or `/euistarter reset` to return to the default.
4. Use **Utility** for Follow target, Sit / stand, Assist, Focus, Stop casting, Dismount and targeting. Learned focus interrupts and control spells appear as click-only buttons. Cooldown swipes update on the dock. Party and Dungeon add party targets. Dungeon and Raid include markers. PvP adds focus targeting and nearest enemy player. Hunter and Warlock get pet commands. Put individual pet abilities on the pet bar first.
5. Alt-click an unlearned skill to search saved trainer visits with Training enabled. Check **Supplies** for supported potions, food, drinks and your Hearthstone. **Professions** covers Alchemy, Blacksmithing, Enchanting, Engineering, Leatherworking, Tailoring, Herbalism, Mining, Skinning, Cooking, First Aid and Fishing. Passive skills are listed for reference. Actions require a learned spell or usable item.
6. **Plugins** opens available companions. Nearby services require Routes and QuestieDB. **Restore previous** or `/euistarter undo` recalls the previous Starter layout. **Stop dock** or `/euistarter stop` releases Starter shortcuts. Changes to the secure buttons wait until combat ends.

Starter saves the selected layout per character. It leaves permanent keybindings, action bars, macros, game settings and talent choices untouched. It cannot restore edits made by the original addon.

### Existing action menus and controls

For mounts or a custom set of frequently used actions, enable **EllesmereUI Quickdraw** in AddOns. In `/eui`, enable **Quickdraw**, then choose **Add Action Menu > Empty Action Menu**. Use **Add Action** to pick a mount from **Mounts** or add a usable item. Set **Action Menu Keybind** to an unused key. Hold the key, point or scroll to the desired action and release it. For ping and interact, check Starter's **Controls** tab and change assignments in the game's **Options > Keybindings**.

## Источники данных в нашей сборке

**Встроенный справочник** содержит классические связи предметов, боссов и заданий, а также примерные цены обучения. На новых картах и при изменениях в Forever возможны отличия.

**Blizzard API** работает сразу. Откройте `/euiatlas` для заданий на карте, `/euijournal quests` для заданий подземелий и `/euiroute quest` для маршрута к отслеживаемому заданию. Нужна доступная клиенту точка назначения. Прогресс берётся из игры.

**QuestieDB** дополняет эти данные на Forever. Установите только [QuestieDB](https://www.curseforge.com/wow/addons/questiedb) с API 6 в `_forever_/Interface/AddOns/QuestieDB` и включите её на экране выбора персонажа. Сам Questie не требуется. После добавления папки перезапустите клиент.

| Где | Как включить | Что добавится |
| --- | --- | --- |
| Atlas | `/euiatlas` → **QuestieDB off** | Возможные задания, дополнительные места выполнения и сдачи. Для отключения нажмите **QuestieDB on**. |
| Dungeon Journal | `/euijournal` → **Load QuestieDB** | Возможные задания подземелий, места выдачи и добыча. При сворачивании или закрытии индексация приостанавливается. Для продолжения нажмите **Resume QuestieDB**. |
| Routes | `/euiroute nearby` или **Nearby** | Доступные по данным базы NPC текущей зоны, включая учителей и аукционистов. Поиск также открывается из Training, Market и Starter. |

Включение источника в одном окне не включает его автоматически в других. Общий индекс хранится до перезагрузки интерфейса. Для проверки чистого варианта отключите QuestieDB на экране выбора персонажа и перезагрузите интерфейс. Не сравнивайте расход памяти двух режимов в одной сессии после загрузки базы.

## Быстрая проверка Fullstack в WoW Forever

1. На экране выбора персонажа проверьте, что включены модули EllesmereUI. Для первого прогона оставьте QuestieDB выключенной. Откройте `/eui` вне боя и проверьте разделы шести плагинов.
2. Откройте `/euiatlas` и выберите зону с доступными заданиями. Дождитесь ответа клиента. Нажмите Alt и щёлкните по метке. Проверьте, что Routes показывает выбранную цель. Для отдельной проверки отслеживаемого задания используйте `/euiroute quest`.
3. В `/euijournal` откройте подземелье и список желаемого. При удалении выбранной записи справа должны появиться данные одной из видимых строк. Alt-клик по предмету откроет Market без покупки.
4. У аукциониста введите `/euimarket`. Проверьте поиск по имени и добавление в **Shopping** правой кнопкой. Если клиент ещё не прислал название, цена остаётся в списке. Дождитесь загрузки имени перед поиском.
5. В `/euitrain options` включите **Remember trainer visits** и посетите учителя. Откройте `/euitrain`. Неизвестные цены отмечены отдельно и не входят в сумму известных цен. Повторный визит обновляет данные.
6. В `/euistarter` проверьте специализацию и режим. Alt-клик по неизученному навыку персонажа откроет поиск в Training. Для изученных навыков питомца нужна кнопка на панели питомца. Активируйте панель только после проверки свободных клавиш. Команда `/euistarter stop` отключает её.
7. Для второго прогона включите QuestieDB и перезагрузите интерфейс. Повторите проверку по таблице выше. При ошибке Lua сохраните первую ошибку со стеком, название окна и последнее действие.
