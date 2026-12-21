# Yuna — The Nimble Nekomimi

Character guide for **1.8.9** · [Português do Brasil](FICHA_YUNA.md) · [Controls](#controls) · [Hood and ambush](#hood-and-food)

![Yuna with her hood up and down](tools/yuna_corpo.png)

Yuna can run on all fours, ambush enemies and leave her body to possess creatures. Her body remains vulnerable while her spirit is away. If she dies, her ghost can still possess creatures or return through her own remains.

## Setup and language

Extract the [installable ZIP](versoes/yuna_nekomimi-1.8.9.zip) into the game's `mods` folder. Check that `mods/yuna_nekomimi/modinfo.lua` is directly inside it. Enable **Yuna - The Nekomimi** under **Server Mods**. The host and all clients need the same version.

English is the default. To switch to Brazilian Portuguese, open **Server Mods → Yuna - The Nekomimi → Configure → Language → Português (Brasil)**, save and reload the world. This setting applies to everyone in that world. The setup menu follows the base game's language. Dedicated servers can set `YUNA_LANGUAGE = "pt_BR"` or `YUNA_LANGUAGE = "en"` inside the mod's `configuration_options`.

## Controls

| Default input | Action |
| --- | --- |
| Z | Enter or leave feral stance |
| H | Raise or lower the hood |
| X while alive | Project your spirit or return to your body |
| X as a ghost | Approach the nearest eligible host, cancel the approach or leave your host |
| V | Start or stop meditating |
| Shift + V | Charge an empty Spirit Bell |
| Middle mouse | Roll as Yuna or blink while possessing a creature |
| WASD | Move and cancel an approach or target lock |
| Shift while moving | Sprint as a host |
| Left mouse | Select a host while projected or lock onto an enemy as a combat host |
| Right mouse | Select a host as a spirit or ghost, release a host or revive at your own bones |
| Space | Choose the nearest host while projected or use your host's special |
| F | Hold to attack nearby threats. Peaceful hosts use their special instead. |

If you rebind meditation, hold Shift and press your new key to charge the bell.

## Starting stats

Yuna starts with **150 health, 150 hunger, 150 sanity, 100 mana and 100 stamina**. She carries two pond fish, a twig and a piece of flint. Her hood starts down and her Spirit Bell starts equipped with one charge. The host can change her base health, hunger, sanity, claw damage, starting hood, night vision and feral speed and hunger settings. The values below use the defaults.

## Feral stance and claws

Press **Z** with at least 15 stamina. Yuna puts away her held item if there is room. She moves 40% faster, deals 50% more damage and loses hunger 15% faster. Incoming combat damage after armor increases by 15%. A 20-damage hit after armor costs 23 health in this stance. Running out of stamina, mounting, dying, equipping a hand item or carrying a heavy object ends the stance.

- **Claws** deal 27.2 damage standing and 40.8 on all fours. The configured attack periods are 0.35 s and 0.28 s respectively. With empty hands, left-click a valid enemy, wild hive or den. Normal interactions take priority. Trees, rocks and buildings still require the appropriate tools.
- **Bleeding Claws** trigger on the third qualifying unarmed feral hit, with at most 3.5 s between hits. The third hit adds 15 damage and restores 2 stamina if the target survives the regular hit. A surviving target bleeds for 6 damage per second for 4 s. A new bleed refreshes the duration. Structures do not trigger the combo, bleed or ambush.
- **Night vision** works at night in feral stance even when standing still or attacking. It protects against darkness attacks. A full moon already lights the surface. Caves use their own clock. Leaving feral stance or becoming a ghost ends the effect.

### Stamina per second

| Activity | Change |
| --- | ---: |
| Feral, idle | −2 |
| Feral, attacking | −3.5 |
| Feral, running | −5.5 |
| Standing, resting or projecting | +7.5 |
| Standing, moving or attacking | +4.5 |
| Meditating | +10 |
| Ghost | 0 |

Full stamina lasts about 50 s at rest or 18 s of continuous running in feral stance.

## Hood and food

Press **H** to raise or lower your hood. The game saves your choice. In the mod settings, **Hood key** lets you rebind or disable the shortcut. **Starting hood** sets the initial position for a new game.

![Yuna raises and lowers her hood from the front, side and back](tools/yuna_hood.gif)

In 1.8.8, the cream edge meets the collar. The hood tucks away the ribbon and loose strands, while Yuna's bangs still cover her eyes. [See all three angles](tools/yuna_capuz_gola.png) · [See running, meditation and attack poses](tools/yuna_hood.png)

| Equipment | Rain protection from the hood | Ambush |
| --- | ---: | --- |
| Hood up, no hat | 70% | Ready when red particles appear |
| Hood down | 0% | Disabled |
| Hat equipped | 0% | Disabled |

Your hat retains its own effects. If your hood is still up when you remove the hat, the hood's protection returns automatically.

**Ambush.** At dusk, at night or in caves, stay out of combat for 8 s. Once red particles appear, your first qualifying claw or weapon strike against a creature deals 75% extra damage, rounded to the nearest point, with a minimum bonus of 15. For example, a hit for 40 gains another 30. The cooldown is 10 s. Striking a structure does not trigger Ambush.

**Prepared fish and seafood dishes** heal 25% more with the hood up or down. A dish that normally restores 40 health restores 50. Hunger, sanity and negative health effects are unchanged.

## Mana and evasion

| Activity | Mana per second |
| --- | ---: |
| Resting in your own body or projecting freely | +1 |
| Moving or attacking in your own body | 0 |
| Free ghost, even while moving | +3 |
| Meditating | +3.5 |
| Possessing a peaceful creature | −2 |
| Possessing a combat creature | −3.5 |

**Meditation** restores 2.5 sanity per minute in addition to mana and stamina. While you have food in your hunger meter, it costs an extra 0.5 hunger per second and restores up to 0.5 health per second. Moving or taking a hit interrupts meditation.

**Roll and Blink** share a 1.5 s cooldown. Each costs 10 mana and grants about 0.4 s of invulnerability. During possession, Blink teleports up to 5.5 units along your chosen direction, leaving a blue trail. Your host keeps moving. Terrain and the living body's tether can shorten the jump. A failed destination check costs no mana.

## Projection and possession

1. **Choose a safe place** before pressing X. Projection and possession each require at least 5 mana to start, with no entry fee. A warning appears 30 units from your body. Going beyond 36 brings you back. A hit on your body deals normal damage and ends projection. A lethal hit kills Yuna.
2. **Choose a host** within 24 units. You have up to 9 s to get within 5 units. Click a creature or press Space to target the nearest eligible one. Bosses, players, mounted creatures and protected or occupied hosts are excluded.
3. **Control your host.** Left-click an eligible enemy within 24 units to chase it and attack on cooldown. WASD cancels the order. Possessed creatures cannot lock onto structures. Right-click to release the creature. Press X to return to your body. Running out of mana ends possession.
4. **Watch your mana and your host's health.** A full bar gives about 50 s of peaceful possession or 28.6 s of combat possession without Blink. If your host dies while Yuna is alive, spirit shock deals half the health actually lost since possession began. Total loss is capped at your host's maximum health on entry. A host with 40 of 100 HP that dies without healing costs Yuna 20 HP. Leaving before death avoids shock.
5. **As a ghost**, right-click a host or press X to approach the nearest one. Press X again to cancel the approach or release your host. Ghosts have no body tether and take no spirit shock. An empty bell and exhaustion both allow possession. Mana drains at the usual rate until you leave the host.

### Host abilities and traps

The [action bar](tools/yuna_actions.png) shows keys and cooldowns in tenths of a second. Blink dims below 10 mana. The host's health replaces Yuna's health on the HUD.

- Birds start on the ground. Press Space or F to take off or land. Hopping or landing on an armed Bird Trap can trigger it. Flying over it is safe.
- Rabbits, spiders, frogs and other compatible prey trigger ordinary Traps. Capture releases Yuna without spirit shock. The trap uses the game's normal loot rules.
- Moleworms dig at their normal animation speed. Shift speeds up underground travel. Space or F switches between the surface and underground.
- A Catcoon can pounce with a target or produce a hairball without one. Its defensive hiss no longer interrupts your inputs during possession.
- Other specials include defensive shells, a worm lure, spider leaps, spit and charges. The peaceful Gingerbread Pig can be possessed during Winter's Feast.
- Compatible creatures from other mods get movement, sprint, Blink and release controls. Attack controls and specials only appear when supported.

## Spirit Bell and revival

**Only Yuna can use the Spirit Bell.** Its durability reads 100% when charged or 0% when empty. Keep it in its dedicated slot or main inventory so it stays with you on death in modes with ghosts. The equipped bell takes priority. Bells in backpacks or chests do not count.

| Goal | What to do |
| --- | --- |
| Revive with a charge | As a free ghost, right-click the remains from your latest death within 5 units. You return with 1 HP. Other revival methods preserve the charge. |
| Recharge | While alive, equip the empty bell or keep it in your inventory. Press Shift + V. Completing the 3 s ritual spends 50 mana and 1 Nightmare Fuel. Interruption or losing the bell preserves the resources. |
| Replace a lost bell | With no bell on you, craft an empty one under Character or Magic with 2 Gold Nuggets, 1 Silk and 1 Nightmare Fuel. |
| Emergency revival | With an empty or missing bell, use your own remains to return with 1 HP. The cooldown is 5 minutes of game time. |

Emergency revival temporarily locks **90% of health and sanity and 70% of hunger**. At the default maximum of 150, your usable caps start at 15 health, 15 sanity and 45 hunger. The blue area shrinks over 5 minutes. Unlocking capacity does not refill it. Your base stats stay intact. Charge and exhaustion persist across saves. You can recharge and use a charged bell during exhaustion without resetting the timer.
