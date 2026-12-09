# Since 0.1.2

<!-- What a player would notice has changed, kept as it changes for the next devlog (CLAUDE.md, "Keeping the devlog list"). tools/export/push.sh saves it as docs/devlog/<version>.md and starts it again empty. -->

## Major

- A new run begins by choosing two themed 20-card Packs, one from three in your Hero's color and one from three of any colors, as your first 40-card Deck in place of 90 random cards. Heroes start with 200 gold; the Store's Rares cost 75 gold and its Mythics 100.
- The Stage Map scrolls a row at a time (Up and Down or the mouse wheel), and a new Stage Rail on its left shows the whole Stage: click it to look there, or its button to return to your Hero.
- New cards, introducing Modular, Overload and valiant: Accursed Marauder, Ancestral Anger, Arcbound Mouser, Arcbound Prototype, Argivian Phalanx, Armorcraft Judge, Armory Veteran, Awaken the Inferno, Brackish Blunder, Brinebarrow Intruder, Bronze Guardian, Capture Sphere, Chief of the Foundry, Clay Revenant, Combat Courier, Commune with Spirits, Curse of the Werefox, Cursed Minotaur, Dauntless Survivor, Dead Weight, Dockworker Drone, Dubious Delicacy, Emberheart Challenger, Emergency Weld, Emissary Escort, Etched Familiar, Explorer's Cache, Glass Casket, Hard-Hitting Question, Hornswoggle, Hullcarver, Impassioned Orator, Intrepid Tenderfoot, Intrepid Trufflesnout, Malcator's Watcher, Mandible Justiciar, Molten Gatekeeper, Moonstone Eulogist, Nyx Herald, Orbital Plunge, Orchard Strider, Pacification Array, Provisions Merchant, Quirion Beastcaller, Ragged Short Spear, Ramosian Greatsword, Rebel Salvo, Redtooth Vanguard, Refurbished Familiar, Righteous Blow, Rise and Shine, Rust Harvester, Sanctum Gargoyle, Satyr Hoplite, Scrap Compactor, Servant of the Scale, Simian Sling, Spectral Sailor, Starport Security, Strangle, Tail Swipe, Terramorphic Expanse, Thorin, Mountain-king, Titanic Brawl, Trail of Crumbs, Unable to Scream, Warehouse Tabby, Wicked Visitor, Wicked Wolf and Wildwood Scourge.

## Minor

- A Chaos Node's Choices now show what each may bring (gold, Hearts, cards, Items, Mods, Hexes, fights), split by the odds when left to chance, green for a gain and red for a loss.
- Mods are applied from the Satchel, which shows every card a Mod fits, basic lands included, with a preview of the result. The deckbuilder's Apply a Mod button is now a Satchel button.
- In the deckbuilder, click cards to select them and drag to move them together; Escape lets them go or undoes the drag. A card pinned in the Inspector (right-click) is ringed in white. Opening the Pause Menu mid-drag no longer leaves a card stuck to the cursor.
- Cards no longer show Mod Slot bubbles along their bottom edge; the Inspector still shows a card's Mod Slots.
- A Trove's Take button no longer asks you to confirm.
- In an encounter, resting the cursor on a card for a moment shows it in the Inspector until you move off it; a right-click pins it there.
- Permanents that become or stop being creatures, or change sides, now fly to their new place instead of vanishing.
- Cards in your hand move 30% less when hovered.
- The Map token's art no longer shows its type line and rules text.
- Fixed an error when a creature died with both +1/+1 and -1/-1 counters.
- When each player sacrifices or keeps in turn (Accursed Marauder, the Cataclysmic Mod), what's already bound to go is ringed in orange-red, as is what clicking a creature would sacrifice. The Pass Button no longer reads "Tap 1" while you choose a sacrifice.
- Equipment now grants its abilities to a creature that lost all its own before it was attached (Unable to Scream, the Mundane Hex).
- Fixed freezes before the Spoils, and when quitting or abandoning an encounter and sending a report.
- Lands Auto-tap would tap now glow pink instead of the blue of mana abilities.
- Prophetic Prism and the Chromatic Mod now work, by hand or with Auto-tap (which uses them only for colors your lands can't make), and no longer make uncastable spells glow.
- The Villain no longer wastes pump spells, recasts Whitemane Lion endlessly, or holds back removal against your indestructible creatures.
