# Yuna — The Nekomimi

Character guide for **2.2.3** · [Português do Brasil](FICHA_YUNA.md) · [简体中文](YUNA_GUIDE_ZH.md) · [Controls](#controls) · [Hood and food](#hood-and-food) · [Catcoon companion](#taming-a-catcoon)

![Yuna with her hood up and down](tools/yuna_corpo.png)

Yuna can run on all fours and leave her body to possess creatures. Her body remains vulnerable while her spirit is away. If she dies, her ghost can still possess creatures or return through her own remains. She can also earn a Catcoon's trust and give it a home where its spirit can return.

## Setup and language

Extract the [installable ZIP](versoes/yuna_nekomimi-2.2.3.zip) into the game's `mods` folder. Check that `mods/yuna_nekomimi/modinfo.lua` is directly inside it. Enable Yuna under **Server Mods**. The menu lists her as **Yuna - The Nekomimi** in English, **Yuna - Gata Espiritual** in Brazilian Portuguese, and **Yuna - 猫娘** in Simplified Chinese. The host and all clients need the same version.

The host can choose a language for Yuna’s settings, HUD, actions, guide and Catcoon home labels. Guests use their own game language. Yuna supports English, Brazilian Portuguese and Simplified Chinese. Other languages fall back to English.

**Language** applies to the host’s Yuna interface and the shared dialogue. Apply a manual choice to update the settings text, then reopen the world to use it in-game. **Automatic** follows the host’s game language on the surface and in caves. Standalone dedicated servers use the language configured in cluster.ini. Missing or unsupported languages fall back to English.

Saved manual settings take priority over Automatic. To change the dialogue language, apply the new setting and reopen the world. On a dedicated server, set `YUNA_LANGUAGE` to `"auto"`, `"en"`, `"pt_BR"` or `"zh"` in Yuna’s `configuration_options`. Use the same value in `Master/modoverrides.lua` and `Caves/modoverrides.lua` for consistent dialogue.

### Mod settings

The host can remap spirit projection, feral stance, hood, Blink, meditation, and **Reset HUD key** (`F7` by default). **Catcoon long routes** (`Medium` by default, with `OFF`, `Light`, `Medium`, and `High` presets) configures land-detour pathfinding for surface Follow, Retreat, and Go home. **Starting hood** sets the initial hood position. You can also choose whether night vision is enabled, adjust feral speed and hunger drain while stationary, and adjust base claw damage and maximum health, hunger and sanity. The options marked as default in the tooltip match the values in this guide. Use **Reset** to restore them, then **Apply** and reopen the world.

## Controls

| Default input | Action |
| --- | --- |
| Z | Enter or leave feral stance |
| H | Raise or lower the hood |
| X while alive | Project your spirit or return to your body |
| X as a ghost | Approach the nearest eligible host, cancel the approach or leave your host |
| V | Start or stop meditating |
| Shift + V | Charge the equipped Spirit Bell |
| Middle mouse | Blink as Yuna or as a possessed creature |
| WASD | Move and cancel an approach or target lock |
| Shift while moving | Sprint as a host |
| Left mouse | Select a host while projected or lock onto an enemy as a combat host |
| Right mouse on a burrow, hollow stump or exit | Enter or return to the surface |
| Right mouse on the ground while holding the Straw Ball | Toss the ball for the Catcoon |
| Right mouse on a placed Moving Kit | Give the companion or its spirit a home |
| Shift + right mouse on an entrance | Open the passage for guests for 10 seconds |
| Right mouse | Select a host as a spirit or ghost, release a host or revive at your own bones |
| Space | Choose the nearest host while projected or use your host's special |
| F | Hold to attack nearby threats. Peaceful hosts use their special instead. |
| F7 | Reset all Yuna HUD widgets to the default layout |
| Hold right mouse on a Yuna HUD widget | Drag the widget anywhere on screen (double right-click resets that widget) |

If you rebind meditation, hold Shift and press your new key to charge the bell.

## Starting stats

Yuna starts with **150 health, 150 hunger, 150 sanity, 100 mana and 100 stamina**. She carries two pond fish, a twig and a piece of flint. Her hood starts down and her Spirit Bell starts equipped with one charge. She knows both fishing rod recipes (`fishingrod` and `oceanfishingrod`) from the start without needing a Science Machine, and both appear in her character crafting tab. The host can change her base health, hunger, sanity, claw damage, starting hood, night vision and feral speed and hunger settings. The values below use the defaults.

- **Dusk.** Yuna is immune to light-based sanity drain at dusk wherever she is. In caves, she follows the cave clock. Auras and wetness still affect sanity.

## Burrows and guests

**Right-click** an entrance or the opening inside to cross. Yuna can enter on foot in her normal stance without spending mana. Flooded or burning entrances are closed. Dismount and put down heavy loads first.

As Yuna, **Shift + right-click** a rabbit hole, molehill or hollow stump to invite other characters for **10 seconds**. Guests right-click to enter with the standard wormhole jump. The timer is checked when the jump starts. Guests can finish the crossing and leave after the timer expires or after Yuna has left.

- Visitors entering through the same opening share a room. The camera zooms in, and visitors see only their own room. The surface map pauses, and people outside lose the visitors’ markers, including compass tracking. Returning to your body with **X** keeps the room framing. Climbing out restores your previous zoom.
- The roof shelters visitors, residents and loose items from rain. Rain and thunder are muffled. The room lighting stays steady across the day and full moons. The world’s clock, seasons and temperature still apply. Surface birds stay outside the rooms.
- Rooms run on the same server. The last visitor to leave frees the room. Destroying the entrance sends visitors back outside with the items they have already collected. A disconnect or a server restart places you at the surface entrance on your next login.
- The server keeps the timer. With network delay, an entrance can still look open when the server has already closed the invitation.

Burrows keep their own lighting when Yuna enters or leaves feral stance. Structures and deployable items such as walls stay outside. You can craft inventory items inside.

## Rabbit burrows

Each hole has its own layout and straw nest. A rabbit at home appears in the nest and returns to that spot if it runs home during a visit. At dusk, a resident that went inactive on the surface can return after an estimated travel time if its direct route is clear.

During daylight outside spring, the rabbit can leave after its usual morning wait. If Yuna scares it, it runs to the exit and dodges her if she blocks its path. When the last visitor leaves, a loose rabbit goes back into hiding and objects left on the floor return to the surface.

With default world settings, a replacement takes **20 minutes of running game time** after the resident dies or is captured. The usual morning wait for the same rabbit to come out is **1 to 3 minutes**.

## Mole burrows

Right-click a molehill to enter and pick up the items its resident has stored. The mole is present only when it is at home. If it returns while you wait, it brings any new deposits with it. It can leave through the mound at dusk or at night.

The hill keeps any unclaimed items when the last visitor leaves. If the hill is dug up, the visitors and the items left on the floor return to the surface.

## Catcoon hollow stumps

Use **Enter stump** on right-click to enter a smaller wood-and-moss room. Left-click still offers **Ransack**. The Catcoon appears if it is home or returns while you are there. It can leave after the stump's normal release delay when the weather allows. It may come back to shelter from rain or deposit items. You can pick up items from its cache.

Unclaimed cache items go back into the stump when the last visitor leaves. Destroying the stump sends visitors, loose items and any resident inside back to the surface.

### Play fetch

Craft the **Straw Ball** with 3 Cut Grass and equip it in your hands. On the surface, it attracts a wild or friendly Catcoon within 10 units. Friends take priority. While Yuna holds the ball and stays nearby, the Catcoon watches her and waits for the throw.

Right-click solid ground within **9 units**. The Catcoon chases the ball, pounces, paws at it and carries it back to Yuna. If danger or distance interrupts the game, the ball stays on the ground and the round doesn't count.

After **three completed returns**, the same wild Catcoon follows Yuna for 120 seconds. At 40, 60 and 80 trust, friendship lasts 180, 210 and 240 seconds respectively. Playing during friendship still counts toward daily trust.

### Taming a Catcoon

Before fitting a collar, examine the Catcoon to see trust and today's progress. After that, the panel shows the numbers and examining your companion gives a line from Yuna. At 20 trust it may approach Yuna. At 40, left-click a calm Catcoon to pet it (other players can also pet an awake tamed Catcoon cosmetically, sharing the 3/day pet limit without affecting the owner's Trust). The pet option (both left-click and the collar menu button) hides when no eligible trust or contentment gain remains for the day, and reappears the next day (or if contentment/trust drops).

| Care | Trust | Daily limit |
|---|---:|---:|
| Completed fetch | +2 | 3 |
| Give meat | +2 | 2 |
| Give fish | +4 | 2 |
| Give gift (petals, pine cone, acorn, twiggy tree cone, or rocks) | +1 | 3 |
| Pet | +2 | 3 |
| Stay close for 60 seconds while it follows Yuna | +2 | 2 |

Each pair can earn up to **20 points per day**. Give food or gifts directly to the Catcoon. It accepts regular and monster meat raw, cooked or dried, fish, eggs and meals DST classifies as meat. Collector gifts grant trust and personality points, and are consumed immediately without entering the Catcoon's inventory or hollow stump stash. At 100 trust, one surface Catcoon becomes your companion. The bond stays with the resident inside its hollow stump. Only its owner can feed it, play fetch with it or possess it. In Follow mode it resumes following when Yuna is nearby. At 20 or more trust, automatic gifts have a one-day cooldown.

Hitting it costs 15 trust. From day four without food, it loses 2 trust per active day. Time offline does not count. Hunger never ends companionship or sends it home. If an untamed Catcoon being bonded dies while its hollow stump is intact, it loses **10 trust** and the remaining progress stays in the stump for the next Catcoon (dropping to 0 clears the bond). Spirit lives preserve the bond after death. Only initial taming requires 100 trust. The companion remains yours and accepts orders even at zero trust.

### Moving your Catcoon

In Yuna's crafting tab, place a **Catcoon Moving Kit** on solid ground on the surface using 4 Boards, 2 Rope, 6 Cut Grass and 1 Honey. Look for the Cat Tail icon. Bring your tame Catcoon within 10 units and right-click the kit to **Set new home**. Only the builder can use it. Wait for the Catcoon to walk over and enter.

Wait for guests to leave the old stump and for its invitation to expire. If the stash is too full for the items carried by the Catcoon, take some out before trying again. The move preserves the bond, lives, health, stash and interior layout. The original stump can shelter the spirit if the current home is destroyed. Hammering the abandoned stump yields **2 Logs** and removes that shelter. The game records the original stump for moves made since version 1.9.53.

The empty kit and abandoned stump cannot spawn animals. The new home only releases your companion and displays a floating label above the entrance (**Catcoon's Home** or **\<Name\>'s Home**) so you can tell it apart from wild stumps. For a living companion without a previous stump, the kit creates a home with one life.

### Bond Collar

The collar can be crafted from the start in Yuna's tab with **2 Rope, 1 Gold Nugget and 2 Petals**. Once you have a tame Catcoon (100 trust), pick it up from your inventory and right-click your companion to fit it. Trying earlier shows current trust progress without consuming the collar. With PvP disabled, a tamed Catcoon is protected from player damage. Use `Ctrl + click` to force an attack against a Catcoon you are still taming. Right-click your companion to open its menu.

- The menu shows level, XP, spirit lives, trust, personality and current orders (left-click the Catcoon to pet it). While the menu is open, the Catcoon stays still facing Yuna (up to 30 s), resuming immediately when the menu closes, an order is given, Yuna walks away, or danger appears. Switching combat stance keeps the collar panel open and updates its status immediately. Rename the Catcoon (up to 32 characters, confirmed with Enter or the button), or choose **Follow** (follows from 8 units and stops at 4; enters its own hollow stump with Yuna and exits with her, and ordering Follow while Yuna is inside the stump keeps it waiting inside with her), **Stay**, **Free**, or **Go home**. **Hunt** looks for small-creature prey (`smallcreature`, such as rabbits and grounded birds) within **12 units**, including in **Free** mode away from its owner (excluding `killer`, `scarytoprey`, `mosquito` and mutant birds), and uses real `attack`/`pounceattack` swings against combat `cattoyairborne` targets (`bee`, `killerbee`, `mosquito`). **Support** never hunts autonomously and flees if attacked alone, but attacks any target Yuna attacks or that attacks Yuna (excluding Bee Box bees, while still respecting threat assessment). **Peaceful** disables autonomous attacks and retaliation. When struck, the Catcoon normally retreats.
- In **Hunt**, a companion outside can help against an enemy Yuna is fighting (within 16 units), **self-defend** when struck first by a combat enemy (even away from its owner, including wild unbonded Catcoons), or fight combat prey like wild bees and frogs. Retreat checks combine a **realistic win forecast** (using each enemy's real `base_period` with zero optimistic discount and requiring `safety_floor + escape_buffer` margin) with the **3-hit / 4.5 s pack rule**: Kitty stays when the realistic forecast predicts a safe win **or** while above **3 hits from death** (`hp > 3 × max_dmg`) and safe from near-term (**4.5 s**) pack lethality within 9 units (hounds, spiders, bees, frogs, and enemies targeting the pair), plus a safe **checkmate** 1-hit kill against a lone enemy that is not mid-swing and while above the safety floor. It also keeps the **anti-burst volley guard** (retreats before 2–3 synchronized hits can kill it) and **4 s adaptive real-DPS calibration** (with a 2-hit fencepost fix). In combat it focuses high-value/fragile threats first (ignoring Bee Box bees), uses native melee attacks (no forced cooldown kiting), skips the random post-`pounceattack` `hiss`, and scales combat agility from level 1 to 20 (**`1.1× → 1.5×` speed** and **`2.0 s → 1.6 s` attack period**). It never duels bosses, players, tamed/bonding Catcoons, or allied pets.
- If it loses that advantage, or faces danger in Peaceful mode, it retreats to a safe stump at **2× flee speed** (`3 → 6`) without getting stun-locked in its `hiss` animation by pursuing hits. Once entering its hollow stump (`gohome`/`gohome_raining`), incoming hits no longer interrupt the entry animation (damage still applies normally and lethal hits still kill the Catcoon). When it flees into its stump while set to **Follow**, its order switches to **Free** so it won't leave with Yuna when she enters and exits the stump; if hurt, it rests until reaching **full health** (at least 30 seconds of shelter), only coming out once recovered or if Yuna orders **Follow** again. With no safe stump it runs away (also at flee speed). In **Free** mode at **≤ 40% HP**, it automatically heads back to its stump to rest until full health. Special lines while examining or interacting play occasionally, with a shared 18-second interval.
- The collar panel shows level, XP and HP. A living companion earns **HP-based XP** whenever it **participates in the fight** (landing a hit within the last **30 s**): `1.6 × √MaxHP` (rounded, `×2.2` for `epic` bosses, clamped to **2–800** — e.g. 8 XP for a 25 HP rabbit/bird, 16 XP for a 100 HP spider, 20 XP for a 150 HP hound, 32 XP for a 400 HP Spider Warrior, 222 XP for a 4,000 HP Deerclops, 273 XP for a 6,000 HP Moose/Antlion/Bearger, 583 XP for a 27,500 HP Dragonfly), even if Yuna or another creature lands the finishing blow or the Catcoon has retreated into its stump. Yuna's own solo kills anywhere — including melee, Feral Rend/Bleed, non-Catcoon possessed creatures, while the Catcoon is inside its stump, or while Yuna is in the Caves (granted on return to the surface) — grant **50% of that XP** (at least 1), without stacking on top of the 100% participation reward. Players, walls, structures, companions, `nolife` targets (like Lureplants), Abigail, shadow minions and balloons grant no XP. The first level-up costs 32 XP. The cost rises by 12 per step up to level 10. Level 11 costs 160 XP, and each further step costs 24 more through level 20. Each level adds 1 base damage. Maximum HP starts at 200 HP at level 1 and increases by 5 per level up to level 10, then by 12 at level 11, 14 at level 12 and 2 more each level thereafter (existing saves upgrade automatically; wild Catcoons remain at 150 HP). The Catcoon has 245 HP and 34 damage at level 10, 425 HP and 43 damage at level 19, and 455 HP and 44 damage at level 20. With both at full health, it can accept a duel against an isolated 400 HP Spider Warrior from level 19. Death costs one level, with a minimum of 1 (and never drops below level 10 once reached; dying at level 10 resets partial XP in that level to 0). The bond retains level and XP through housing and resurrection.
- **Trust** (0–100) is the single bond meter after taming. It drops by **2 per active day** after 4 days without feeding, **-10** on death, and **-15** if hit by Yuna in PvP worlds. Petting stays available once per day even at 100 Trust to keep shaping the Affectionate habit. Giving meat or fish to a tame companion also heals **20 HP**. Tamed Catcoons can also pick up raw **monster meat** from the ground to carry and stash (skipping trapped bait). Resting inside its hollow stump (open or closed) heals **100% of max health in 1 day (`480 s`, ~`1.04%` every `5 s`; half health in half a day)** regardless of level (without double-healing while napping inside).
- Each companion receives one **Straw Ball**, including in older saves. It goes into the stump or the companion's inventory if the home is unavailable or full. Taking the ball does not generate a replacement.
- **Stay** sets a home point on the surface. The Catcoon wanders and returns near that point. It may walk about 12 units away. Inside a stump, Stay keeps it in the room until you select Follow or Free, or the visit ends.
- **Go home** requests one trip. The order switches to Free on arrival. If the Catcoon is **hurt**, it stays resting inside its hollow stump until reaching **full health** (or until you order **Follow**). If the surface AI sleeps during your visit, the mod simulates a clear trip of up to 24 units. If the Catcoon crosses the entrance while the panel is open, reopen it near your companion before giving another local order.
- **Follow** on Yuna’s surface HUD calls a collared Catcoon from anywhere on the surface when **Trust > 60**. It travels at **2× speed** along a walkable route, including from its own stump. Calling during a retreat orders it to join Yuna’s current fight and overrides automatic retreat only while that fight is active; once the target dies or Yuna stops fighting it, normal retreat checks resume automatically.
- **Surface HUD & Health Badge:** while the companion is alive on the surface (hidden while ghostly, possessing, or in the Caves), its live health badge and quick **Follow**, **Free**, and **Retreat** buttons stay on Yuna's HUD alongside Mana and Stamina. Yuna's draggable HUD widgets stay on the front layer above the clocks, clamp within the viewport across resolution or scale changes (restoring saved coordinates when they fit again), and can be dragged by holding right-click (double right-click resets one widget, or press `F7` to reset all).
- **Catcoon long routes** is a server option set to **Medium** by default (with `OFF`, `Light`, `Medium`, and `High` presets). Surface **Follow**, **Retreat** (including automatic retreat from danger), and **Go home** in the collar panel can plan overland detours around bays and coastlines without teleporting or using boats. During Retreat, Kitty follows checked segments with clearance from the shore and enters through the stump opening. If it cannot find a way, it waits; stepping back from water onto dry land allows an immediate retry (disconnected land keeps a 15-second cooldown).
- **Retreat** on the HUD sends it to its stump. A Catcoon without a usable home runs to the surface spawn portal and waits there for another order.
- The shared combat forecast weighs damage against whoever the enemy is targeting, including Yuna’s health, armor absorption, and remaining durability. The Catcoon moves to her side only when the route is clear and she can take a redirected hit. During an automatic retreat it can turn back before reaching the stump if Yuna is still attacking and the fight has a clear margin. It reassesses when enemies join or switch targets.
- **Free** alternates roaming and rest, independently of Hunt or Peaceful. Lower trust favours longer rests inside the stump. Rain, a full inventory, combat and pathfinding can affect timing. Entering a resting companion's home preserves its deadline.

| Trust | Behavior & Free-mode timers |
|---|---|
| 0–19 | No spontaneous gifts; 30 s outside; 150–240 s rest; hisses when petted |
| 20–39 | 150 s outside; 90–150 s rest; hisses when petted |
| 40–59 | 105 s outside; 60–90 s rest |
| 60–79 | 120 s outside; 30–60 s rest; **> 60 answers Follow calls** |
| 80–99 | 150 s outside; 15–30 s rest; **> 80 enables auto-rescue** |
| 100 | 180 s outside; 15–30 s rest; **-25% possession mana** |

- At 100 trust, possessing your own companion costs 25% less mana. If it dies at that level, its living owner loses 5 sanity while on the same shard.
- Save the name within 24 units and on the same side of the entrance. If the animal dies or crosses the entrance, reopen the panel near the living companion. Other orders still require a range of 4 units.
- Its chosen name appears above it except while possessed. Clear the name and save to hide the text.
- The owner's map shows the Catcoon's collar location or its stump while it is inside. Its name, chosen behavior and personality follow the resident into and out of the stump and across saves.

### Catcoon personalities

Your daily routine shapes one of four personalities (active while wearing the **Bond Collar**):

| Personality | How to train | Daily habit limit | Collar bonus |
| --- | --- | ---: | --- |
| **Playful** | Returning the Straw Ball | 2 | Eligible fetch returns restore **+5 sanity** (up to 2×/day) |
| **Hunter** | Killing small prey near Yuna | 1 | **+20% damage** against small prey while unpossessed |
| **Affectionate** | Petting or 60 s of company | 1 | Naps restore **+8 sanity/min** to nearby Yuna (full strength up to 6 units, gentle fade to 8; owner won't wake it by walking close) |
| **Collector** | Gifting petals, pine cones, acorns, twiggy tree cones, or rocks | 1 | **20% chance** to add variety to its natural hairball gift |

- The most practiced activity wins once it reaches **6 points** in its category; another category takes over when it surpasses the current one's score.
- Each category **above 6 points** loses **1 point per missed day** without practicing that activity, down to a minimum floor of **6 points**, and is capped at **20 points** (existing saves above 20 are clamped to 20 automatically).
- **Petting** uses **left-click** on the Catcoon when available (**right-click** opens the compact collar menu; `Ctrl + click` still attacks).
- **"How to Tame a Catcoon" book:** Yuna-only recipe (`3 Cut Grass`, `2 Logs`, `2 Petals`, `TECH.NONE`). Right-click to open a 5-page in-game guide (EN / PT-BR / zh-CN) covering befriending, collar orders, personalities, combat/bosses/rescue, and spirit lives.
- Collector gifts also grant **+1 trust** up to **3×/day** and are consumed immediately without entering the Catcoon's inventory or hollow stump stash.


### Catcoon levels and XP

| Level | Max HP | Base damage | Total XP | Natural prey from level 1 |
|---:|---:|---:|---:|---:|
| 1 | 200 | 25 | 0 | 0 |
| 2 | 205 | 26 | 32 | 4 |
| 3 | 210 | 27 | 76 | 10 |
| 4 | 215 | 28 | 132 | 17 |
| 5 | 220 | 29 | 200 | 25 |
| 6 | 225 | 30 | 280 | 35 |
| 7 | 230 | 31 | 372 | 47 |
| 8 | 235 | 32 | 476 | 60 |
| 9 | 240 | 33 | 592 | 74 |
| 10 | 245 | 34 | 720 | 90 |
| 11 | 257 | 35 | 880 | 110 |
| 12 | 271 | 36 | 1064 | 133 |
| 13 | 287 | 37 | 1272 | 159 |
| 14 | 305 | 38 | 1504 | 188 |
| 15 | 325 | 39 | 1760 | 220 |
| 16 | 347 | 40 | 2040 | 255 |
| 17 | 371 | 41 | 2344 | 293 |
| 18 | 397 | 42 | 2672 | 334 |
| 19 | 425 | 43 | 3024 | 378 |
| 20 | 455 | 44 | 3400 | 425 |

The prey column assumes 8 XP per 25 HP kill (rabbit/bird) and no deaths. Larger enemies and bosses give more XP (`1.6 × √MaxHP`, `×2.2` for `epic` bosses, capped at 800), and Yuna's own kills anywhere share 50% of that XP with her living companion. Spare XP carries into the next level, and extra XP earned at level 20 continues to be stored in the bond in case the level cap is expanded later.

- **Cautious boss finish:** Bosses (`epic`) remain excluded from hunting and rallies. In **Hunt** or **Support**, while Yuna is actively fighting a boss at **≤ 250 HP** (also bounded by `max(4× Catcoon dmg, 2× eff_hit)`), the Catcoon may step in to finish it if it can survive a full boss hit plus safety margin (or land an immediate lethal blow before the boss swings). If injured below that margin or if Yuna stops fighting it, it retreats immediately. Boss damage on Yuna now accounts for `playerdamagepercent`.
- **Chase rescue (base & stump):** In **Hunt** or **Support** (`Follow` or `Free`), if a hostile creature is **already targeting Yuna** (within 14 u of her), the Catcoon sprints at `2×` speed from base (up to **32 u**) or leaves its healthy stump (up to **26 u**, ≥ 80% HP and not recovering) whenever its combat forecast predicts a win. It never engages mobs that aren't already targeting Yuna.

At five prey per game day from level 1, reaching level 19 takes about 76 days and level 20 takes 85 days. A default year lasts 70 game days, or 9 hours and 20 minutes of world time. Taming time and the number of finishing blows affect the actual pace.

### Catcoon spirit lives

Your companion loses **10 trust** on death and spends a stump life if one remains. Its spirit appears where it died, fades over **1.6 seconds**, then slowly hovers above its bed in the stump.

| Situation | How your companion returns |
| --- | --- |
| The stump has lives left | The Catcoon can emerge after **one world day** with full health and its name, collar and personality. |
| The stump is exhausted | Right-click it to **Call back Catcoon**. Only the owner can pay **40 mana, 2 Nightmare Fuel and 1 Purple Gem**. The full rite restores **nine lives** and starts the one-day wait. |
| You have a Soul Fragment | Hold the fragment on your cursor and right-click the exhausted stump. The offering restores **one life** and starts the same wait. Anyone can pick it up. Only Yuna can offer it to her own companion. |
| The current home is gone | The spirit can use its original stump if it is still standing. If the kit says the spirit already has a home, inspect that stump. The Bond Collar marks it on the owner's map. |
| Neither stump is available | Place a **Moving Kit** on solid ground and right-click it to give the spirit a new home. It reaches the nest after **30 in-game seconds**, with any remaining lives preserved. If it has no lives, it can receive an offering once it arrives. |

The spirit leaves the nest when a rite or Soul Fragment starts the return. A spirit waiting for a home still counts as Yuna's one companion. The reserved stump houses only that Catcoon.

**Soul Fragment.** A wild Catcoon has a **20% chance** to drop one when its death spends a stump life, if Yuna deals the final blow or damaged it in the previous **20 seconds**. Damage from a creature she is possessing also counts. The fragment comes from the life already spent by the game.

**Naps.** Every 5 seconds, the game checks whether the injured companion has been in light sleep for at least 5 seconds. If so, it heals proportionally to its max health (**100% in 1 day / `480 s`**, ~`1.04%` per `5 s` tick; half health in half a day), regardless of level. Healing stops when awake, in deep sleep or while possessed.

![Soul Fragment and Catcoon spirit sprites](tools/sprites_catcoon/sprites.png)

## Feral stance and claws

Yuna runs on all fours. When you stop moving, she stays crouched, breathing and swaying her tail. Press **Z** again to stand up in 0.4 seconds.

With at least 15 stamina, press **Z** to drop straight onto all fours, even while running. Held items stay equipped (and equipping a weapon does not end the stance), but with a hand item equipped Yuna uses the weapon's reach and damage instead of claws or Bleeding Claws. She moves 25% faster and deals 25% more damage. Running on all fours drains hunger at **2× the normal rate**. While stationary, including during attacks, the default is **1.15×**. These rates do not stack. Standing upright restores the normal rate. Incoming combat damage after armor increases by 15%. A 20-damage hit after armor costs 23 health in this stance. Running out of stamina, mounting, dying or carrying a heavy object ends the stance.

- **Claws** have a base reach of 2 units standing and 3 on all fours. They deal 27.2 damage standing and 34 on all fours. The configured attack periods are 0.35 s and 0.28 s respectively. Yuna has a 15% chance to miss a melee hit in either stance. A miss deals zero damage and applies no on-hit effects. With empty hands, left-click a valid enemy, wild hive or den. Normal interactions take priority. Trees, rocks and buildings still require the appropriate tools.
- **Bleeding Claws** trigger on the third qualifying unarmed feral hit, with at most 3.5 s between hits. The third hit adds 15 damage and restores 2 stamina if the target survives the regular hit. A surviving target bleeds for 4 damage per second for 4 s. A new bleed refreshes the duration. Each tick produces a brief blood spatter on the target. Structures do not trigger the combo or bleed.
- **Night vision** works at night in feral stance even when standing still or attacking. It protects against darkness attacks. A full moon already lights the surface. Caves use their own clock. Leaving feral stance or becoming a ghost ends the effect.

### Stamina per second

| Activity | Change |
| --- | ---: |
| Feral, idle | −2 |
| Feral, attacking | −3.5 |
| Feral, running | −5.5 |
| Standing, resting or projecting | +7.5 |
| Standing, moving or attacking | +4.5 |
| Meditating (full health) | +4 |
| Meditating (healing) | −2.5 |
| Ghost | 0 |

Full stamina lasts about 50 s at rest or 18 s of continuous running in feral stance.

## Hood and food

Press **H** to raise or lower your hood. The game saves your choice. In the mod settings, **Hood key** lets you rebind or disable the shortcut. **Starting hood** sets the initial position for a new game.

![Yuna raises and lowers her hood from the front, side and back](tools/yuna_hood.gif)

In 1.8.8, the cream edge meets the collar. The hood tucks away the ribbon and loose strands, while Yuna's bangs still cover her eyes. [See all three angles](tools/yuna_capuz_gola.png) · [See running, meditation and attack poses](tools/yuna_hood.png)

| Equipment | Rain protection from the hood |
| --- | ---: |
| Hood up, no hat | 70% |
| Hood down | 0% |
| Hat equipped | 0% |

**Wetness sensitivity.** At 35 wetness or higher, Yuna loses 50% more sanity from body wetness, up to 5 points per minute at full wetness. Wet equipment adds its usual drain.

With a hat equipped, H is disabled. Equipping a hat during the gesture cancels it. Your hat retains its own effects. If your hood is still up when you remove the hat, the hood's protection returns automatically.

**Carnivore.** Yuna eats meat, fish and recipes the game classifies as meat, including meatballs and bacon and eggs. Honey and foods the game classifies as honey-based, such as Taffy and Jellybeans, are the only non-meat exception. Plain fruit, vegetables and other vegetarian dishes are outside her diet. Meat gives **15% more health, hunger and sanity whenever the food restores them**. Prepared fish and seafood dishes give **25% more healing in total**. A dish that normally restores 40 health restores 50. Fish and fish dishes grant an extra 3 sanity. Raw meat does not drain sanity.

**Monster meat.** Yuna can eat raw, cooked and dried monster meat and dishes with the same food property, such as monster lasagna, with no health damage and half the usual sanity loss. Regular food follows the usual freshness and negative food-effect rules. Her diet works with the hood up or down.

## Mana and evasion

| Activity | Mana per second |
| --- | ---: |
| Resting in your own body or projecting freely | +1 |
| Moving or attacking in your own body | 0 |
| Free ghost, even while moving | +3 |
| Meditating | +1.5 |
| Possessing a peaceful creature | −2 |
| Possessing a combat creature | −3.5 |

**Meditation** restores 2.5 sanity per minute in addition to mana and stamina, with no extra hunger drain at full health. While hurt and with food in your hunger meter, it heals up to 0.5 health per second at the cost of 2.5 stamina per second and only 0.1 extra hunger per second. Healing pauses at zero stamina. Moving or taking a hit interrupts meditation.

**Blink** teleports Yuna or her host up to 5.5 units instantly, leaving a blue trail. It costs 20 mana and grants 0.4 s of invulnerability. Both forms share a 4 s cooldown. In her normal body, a brief burst of blue sparkles shows when Blink is ready again. Blink follows your movement direction or the direction you face. Terrain and native teleport barriers limit Yuna's destination. While possessing, the animal's terrain and the projection tether apply. A failed destination check leaves mana and cooldown available.

## Projection and possession

1. **Choose a safe place** before pressing X. Projection and possession each require at least 5 mana to start, with no entry fee. A warning appears 30 units from your body. Going beyond 36 brings you back. A hit on your body deals normal damage and ends projection. A lethal hit kills Yuna.
2. **Choose a host** within 24 units. You have up to 9 s to get within 5 units. Click a creature or press Space to target the nearest eligible one. Bosses, players, mounted creatures and protected or occupied hosts are excluded.
3. **Control your host.** Left-click an eligible enemy within 24 units to chase it and attack on cooldown. WASD cancels the order. Possessed creatures cannot lock onto structures. Right-click to release the creature. Press X to return to your body. Running out of mana ends possession.
4. **Watch your mana and your host's health.** A full bar gives about 50 s of peaceful possession or 28.6 s of combat possession without Blink. If your host dies while Yuna is alive, spirit shock deals half the health actually lost since possession began. Total loss is capped at your host's maximum health on entry. A host with 40 of 100 HP that dies without healing costs Yuna 20 HP. Leaving before death avoids shock.
5. **As a ghost**, right-click a host or press X to approach the nearest one. Press X again to cancel the approach or release your host. Ghosts have no body tether and take no spirit shock. An empty bell and exhaustion both allow possession. Mana drains at the usual rate until you leave the host.

A small blue spirit above the host shows nearby players that Yuna is inside. It follows the host and disappears when possession ends. With PvP disabled, tamed Catcoons are protected from player damage during possession. Other hosts follow the game's usual combat rules.

### Host abilities and traps

The [action bar](tools/yuna_actions.png) shows keys and cooldowns in tenths of a second. Blink dims below 20 mana. The host's health replaces Yuna's health on the HUD.

- Birds start on the ground. Press Space or F to take off or land. Hopping or landing on an armed Bird Trap can trigger it. Flying over it is safe. Landing checks keep birds off ocean and void terrain, and possessed Puffins smoothly switch between swimming and land animations when crossing shorelines (including after Blink).
- If a host disappears without dying, Yuna regains control in spirit form at its last position without spirit shock. If she was already dead, she returns as a ghost.
- Rabbits, spiders, frogs and other compatible prey trigger ordinary Traps. Capture releases Yuna without spirit shock. The trap uses the game's normal loot rules.
- Moleworms dig at their normal animation speed. Shift speeds up underground travel. Space or F switches between the surface and underground. Eligible Worms and diving Grass Gators can also be possessed.
- A Catcoon can pounce with a target or produce a hairball without one. The gift stays on the ground. Hairball has a six-minute cooldown shared across Catcoons possessed by the same Yuna. Its defensive hiss no longer interrupts your inputs during possession.
- Amphibious hosts (such as Sharks and Squid) check their current terrain for Blink and respect the game's blocked destinations. A possessed Shark stranded on land remains visible, can leap (`Space`) without a target, and can Blink back into the water.
- Squid ink, spider healing, vent mite breath, mutated buzzard fire and Molebat summoning use the game's native cooldowns. A Molebat needs a target and can only summon when it has no ally. A Merm Guard needs the royal trident buff for its triple strike.
- Other specials include defensive shells, a worm lure, spider leaps, spit and charges. The peaceful Gingerbread Pig can be possessed during Winter's Feast.
- Compatible creatures from other mods get movement, sprint, Blink and release controls. Attack controls and specials only appear when supported.

**Sanity shadows.** Crawling Horrors, Terrorbeaks and other sanity shadows release the host when possession ends. Pending attacks between them are cancelled and the animal resumes its normal AI. DST still determines how shadows target players with low sanity.

## Spirit Bell and revival

The dedicated bell slot has a bronze frame and a blue-green crescent background.

**Only Yuna can use the Spirit Bell.** Its durability reads 100% when charged or 0% when empty. Keep it in its dedicated slot or main inventory so it stays with you on death in modes with ghosts. The bell must be equipped in its dedicated slot to recharge it or use its charge to revive.

| Goal | What to do |
| --- | --- |
| Revive with a charge | As a free ghost with a charged bell equipped, right-click the remains from your latest death within 5 units. You return with 1 HP. Other revival methods preserve the charge. |
| Recharge | While alive, equip the empty bell in its dedicated slot and press Shift + V. Completing the 3 s ritual spends 50 mana and 1 Nightmare Fuel. Interruption or losing the bell preserves the resources. |
| Replace a lost bell | With no bell on you, craft an empty one under Character or Magic with 2 Gold Nuggets, 1 Silk and 1 Nightmare Fuel. |
| Emergency revival | Without a charged bell equipped, use your own remains to return with 1 HP and 20 sanity. The cooldown is 5 minutes of game time. |

Emergency revival returns with 1 HP and 20 sanity, and temporarily locks **90% of health, 80% of sanity and 70% of hunger**. At the default maximum of 150, your usable caps start at 15 health, 30 sanity and 45 hunger. The blue area shrinks over 5 minutes. Unlocking capacity does not refill it. Your base stats stay intact. Charge and exhaustion persist across saves. You can recharge and use a charged bell during exhaustion without resetting the timer.

## Credits

Yuna is a free, unofficial fan-made character based on the creator's original sketches. AI assisted with coding, procedural artwork, localization, and testing.

- Character template and Spriter setup. [Extended Sample Character DST by Dragon Wolf Leo](https://github.com/DragonWolfLeo/extendedsamplecharacter-dontstarvetogether)
- Gameplay inspiration for feral movement and spirit projection. [MangEM (芒伊木) by Mem-芒伊木 and collaborators](https://steamcommunity.com/sharedfiles/filedetails/?id=3027486043)
- Don't Starve Together and Don't Starve Mod Tools are by Klei Entertainment.

[Full character guide, controls, and mechanics](https://github.com/NekomimiOwO/yuna-nekomimi/blob/main/YUNA_GUIDE.md)

[MIT License for original material](LICENSE) · [Third-party notices](THIRD_PARTY_NOTICES.md)
