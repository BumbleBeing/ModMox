# Since 0.1.2

<!-- What a player would notice has changed, kept as it changes for the next devlog (CLAUDE.md, "Keeping the devlog list"). tools/export/push.sh saves it as docs/devlog/<version>.md and starts it again empty. -->

## Major

- The Stage Map is looked along a row at a time, with Up and Down or the mouse wheel, and the new Stage Rail down its left shows the whole Stage: the rows walked, the Boss and the Hero, and which rows are in view. A click on the rail looks there, and the button at its foot brings the view back to the Hero.
- New cards: Arcbound Mouser and Arcbound Prototype (with the new keyword Modular), Argivian Phalanx, Armory Veteran, Brinebarrow Intruder, Bronze Guardian, Capture Sphere, Chief of the Foundry, Combat Courier, Dockworker Drone, Emissary Escort, Glass Casket, Impassioned Orator, Mandible Justiciar, Pacification Array, Ragged Short Spear, Ramosian Greatsword, Rebel Salvo, Righteous Blow, Sanctum Gargoyle, Scrap Compactor, Simian Sling, Spectral Sailor, Starport Security, Terramorphic Expanse, Thorin, Mountain-king and Unable to Scream.

## Minor

- A Trove's 'Take' button takes the Item at once, without asking to Confirm.
- Fixed an error when a creature died holding both +1/+1 and -1/-1 counters: it now dies with both, as the rules say.
- An Equipment attached to a creature after it lost all its abilities (Unable to Scream, Eaten by Piranhas, Witness Protection, the Mundane Hex) now gives it what the Equipment grants, such as Ramosian Greatsword's trample.
- Pressing Continue after an encounter no longer freezes the game for seconds before the Spoils; quitting or abandoning mid-encounter and sending a report no longer stalls the game.
- The lands that Auto-tap would tap for a spell now glow pink, so they no longer look like the blue of cards with mana abilities.
- Prophetic Prism and the Chromatic Mod work: tap them for mana by paying their cost with your other mana, by hand or with Auto-tap, which uses them only for a color your lands can't make. They no longer make spells you can't pay for glow as castable.
- The Villain plays more sensibly: it no longer casts pump spells for nothing, before or after combat or in answer to any spell of yours, and no longer casts Whitemane Lion again and again only to return it to its hand, and no longer holds back its removal because it misjudged it against your indestructible creatures.
