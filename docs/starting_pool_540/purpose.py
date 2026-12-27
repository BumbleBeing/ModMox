"""The main purpose of each noncreature card in the pool that is not removal, sorted by hand
from its Oracle text, for count.py, which imports it. A card not named here is misc. The pool is
the five core sets that count.py counts, not the Starting Pool, which is retired (game ADR 0124).

Each card counts once, under its main job. Card draw / advantage: draw spells and engines, card
selection, tutors and getting cards back from the graveyard. Pump / trick: pump and protection
tricks (-X/-0 tricks too), buff Auras, Equipment and anthems. Misc: everything else, such as
counterspells, discard, ramp, token makers, artifact and enchantment removal, life gain and
Planeswalkers. A spell that only adds "draw a card" to another effect counts under that effect.
Removal is not sorted here: it is Scryfall Tagger's creature-removal tag. One line for each of
white, blue, black, red, green, multicolored and colorless.
"""
DRAW = """
Brought Back|Idol of Endurance|Raise the Past|Starfield of Nyx
Anticipate|Arcane Epiphany|Artificer's Epiphany|Day's Undoing|Divination|Drawn from Dreams|Frantic Inventory|Hard Cover|Inspiration from Beyond|Lunar Insight|One with the Machine|Opt|Patient Rebuilding|Rain of Revelation|Rousing Read|Sanctum of Calm Waters|See the Truth|Sift|Teferi's Ageless Insight|Think Twice|Thopter Spy Network|Winged Words
Bad Deal|Blood Divination|Blood for Bones|Dark Petition|Grim Tutor|Liliana's Contract|Macabre Waltz|Necromantic Summons|Peer into the Abyss|Phyrexian Arena|Read the Bones|Rise Again|Rise from the Grave|Rise of the Dark Realms|Sanguine Indulgence|Scheming Symmetry|Soul Salvage|Village Rites|Witch's Cauldron|Zombify
Apex of Power|Furious Rise|Magmatic Insight|Thrill of Possibility|Tormenting Voice
Colossal Majesty|Elemental Bond|Evolutionary Leap|Fungal Rebirth|Garruk's Uprising|Gather the Pack|Genesis Wave|Inspiring Call|Nissa's Revelation|Pulse of Murasa|Reclaim|Recollect|Season of Growth|Shared Summons|Track Down
Experimental Overload|Moldervine Reclamation
Alhammarret's Archive|Arcane Encyclopedia|Bag of Holding|Chaos Wand|Diviner's Lockbox|Jayemdae Tome|Mazemind Tome|Mystic Forge|Ravenous Amulet|Rogue's Gloves
"""
PUMP = """
Aegis of the Heavens|Ancestral Blade|Angelic Gift|Basri's Solidarity|Celestial Armor|Claws Out|Defiant Strike|Divine Resilience|Dub|Enshrouding Mist|Feat of Resistance|Fleeting Flight|Gauntlets of Light|Glaring Aegis|Glorious Anthem|Gods Willing|Grasp of the Hieromancer|Inspired Charge|Knightly Valor|Knight's Pledge|Kytheon's Tactics|Light of Promise|Make a Stand|Mighty Leap|Moment of Heroism|Twinblade Blessing|Valor in Akros
Aether Tunnel|Befuddle|Fleeting Distraction|Ghostform|Hydrolash|Rookie Mistake|Stratus Walk|Turn to Frog|Uncomfortable Chill|Zephyr Charge
Abnormal Endurance|Alchemist's Gift|Bladebrand|Consecrated by Blood|Dark Dabbling|Demonic Embrace|Fake Your Own Death|Infernal Scarring|Malefic Scythe|Touch of Moonglove
Bulk Up|Burn Bright|Call of the Full Moon|Crash Through|Furor of the Bitten|Goblin Surprise|Infectious Bloodlust|Infuriate|Maniacal Rage|Sure Strike|Titan's Strength|Trumpet Blast|Uncaged Fury|Unleash Fury
Blanchwood Armor|Declare Dominance|Feral Invocation|Giant Growth|Growth Cycle|Heroic Intervention|Invigorating Surge|Joraga Invocation|Mantle of Webs|Might of the Masses|Oakenform|Overcome|Overrun|Preposterous Proportions|Prodigious Growth|Ranger's Guile|Setessan Training|Snakeskin Veil|Talons of Wildwood|Titanic Growth|Wolfkin Bond|Wolfrider's Saddle
Anthem of Champions|Heroic Reinforcements
Adventuring Gear|Banner of Kinship|Brawler's Plate|Colossus Hammer|Goldvein Pick|Helm of the Gods|Heraldic Banner|Icon of Ancestry|Leyline Axe|Marauder's Axe|Quick-Draw Katana|Short Sword|Sigiled Sword of Valeron|Sigil of Valor|Swiftfoot Boots|Sword of the Animist|Veteran's Sidearm|War Horn
"""
def names(block):
    return {n.strip() for line in block.strip().splitlines() for n in line.split("|")}
DRAW_NAMES, PUMP_NAMES = names(DRAW), names(PUMP)
