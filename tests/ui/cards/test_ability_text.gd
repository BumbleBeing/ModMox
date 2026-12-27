extends GutTest
## Rules text is generated from abilities (A333), in current Oracle wording (A343): a
## permanent calls itself "this creature" or "this artifact", and a spell goes by its name.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const CONTENT_ROOT: String = "res://content/cards/alpha"
## Every set's folder is under here.
const SETS_ROOT: String = "res://content/cards"
const CardType := MmCardTypes.CardType
const Whose := MmTrigger.Whose
## The Treasure Token Definition (CR 111.10a), a predefined token.
const TREASURE: String = "res://content/tokens/treasure.card"
const CLUE: String = "res://content/tokens/clue.card"

## What each authored card with abilities prints.
const PRINTED: Dictionary[String, String] = {
	"abrade": "Choose one —\n• Abrade deals 3 damage to target creature.\n• Destroy target artifact.",
	"abundant_growth": "Enchant land\nWhen this Aura enters, draw a card.\nEnchanted land has \"{T}: Add one mana of any color.\"",
	"accorder_paladin": "Battle cry",
	"accursed_marauder": "When this creature enters, each player sacrifices a nontoken creature.",
	"adaptive_gemguard": "Tap two untapped artifacts and/or creatures you control: Put a +1/+1 counter on this creature. Activate only as a sorcery.",
	"adventuring_gear": "Whenever a land you control enters, equipped creature gets +2/+2 until end of turn.\nEquip {1}",
	"aether_channeler": "When this creature enters, choose one —\n"
		+ "• Create a 1/1 white Bird creature token with flying.\n"
		+ "• Return another target nonland permanent to its owner's hand.\n"
		+ "• Draw a card.",
	"aeronauts_wings": "Equipped creature gets +1/+0. Equipped creature has flying.\nEquip {2}",
	"aether_tunnel": "Enchant creature\nEnchanted creature gets +1/+0. Enchanted creature has \"This creature can't be blocked.\"",
	"agate_assault": "Choose one —\n• Agate Assault deals 4 damage to target creature. If it would die this turn, exile it instead.\n• Exile target artifact.",
	"agent_of_the_fates": "Deathtouch\nWhenever you cast a spell that targets this creature, each opponent sacrifices a creature.",
	"aggressive_urge": "Target creature gets +1/+1 until end of turn. Draw a card.",
	"akki_ember_keeper": "Whenever a nontoken modified creature you control dies, create a 1/1 colorless Spirit creature token.",
	"akrasan_squire": "Exalted",
	"akroan_crusader": "Whenever you cast a spell that targets this creature, create a 1/1 red Soldier creature token with haste.",
	"all_that_glitters": "Enchant creature\nEnchanted creature gets +X/+X, where X is the number of artifacts and/or enchantments you control.",
	"alloy_animist": "{2}{G}: Target noncreature artifact you control becomes a 4/4 artifact creature until end of turn.",
	"almighty_brushwagg": "Trample\n{3}{G}: This creature gets +3/+3 until end of turn.",
	"ambush_paratrooper": "Flash, flying\n{5}: Each creature you control gets +1/+1 until end of turn.",
	"ancestral_anger": "Target creature gets +X/+0 and gains trample until end of turn, where X is 1 plus the number of cards originally named Ancestral Anger in your graveyard. Draw a card.",
	"ancestral_recall": "Target player draws three cards.",
	"angel_of_invention": "Flying, vigilance, lifelink\nFabricate 2\nEach other creature you control gets +1/+1.",
	"angelic_quartermaster": "Flying\nWhen this creature enters, put a +1/+1 counter on each of up to two other target creatures.",
	"animating_faerie": "Flying",
	"ankh_of_mishra": "Whenever a land enters, this artifact deals 2 damage to that land's controller.",
	"anointed_chorister": "Lifelink\n{4}{W}: This creature gets +3/+3 until end of turn.",
	"appendage_amalgam": "Flash\nWhenever this creature attacks, surveil 1.",
	"aquitects_defenses": "Flash\nEnchant creature you control\nWhen this Aura enters, enchanted creature gains hexproof until end of turn.\nEnchanted creature gets +1/+2.",
	"arahbo_the_first_fang": "Each other Cat creature you control gets +1/+1.\nWhenever a nontoken Cat creature you control enters, create a 1/1 white Cat creature token.",
	"arc_trail": "Arc Trail deals 2 damage to any target. Arc Trail deals 1 damage to any other target.",
	"arcane_sanctum": "This land enters tapped.\n{T}: Add {W}, {U}, or {B}.",
	"arcbound_mouser": "Lifelink\nModular 1",
	"arcbound_prototype": "Modular 2",
	"archaeomender": "When this creature enters, return target artifact card from your graveyard to your hand.",
	"ardenvale_tactician": "Flying",
	"arena_athlete": "Whenever you cast a spell that targets this creature, target creature an opponent controls can't block this turn.",
	"argivian_phalanx": "Affinity for creatures\nVigilance",
	"armguard_familiar": "Ward {2}\nEquipped creature gets +2/+1. Equipped creature has ward {2}.\nReconfigure {4}",
	"armorcraft_judge": "When this creature enters, draw X cards, where X is the number of creatures you control with a +1/+1 counter on it.",
	"armory_veteran": "As long as this creature is equipped, it has menace.",
	"artificers_assistant": "Flying\nWhenever you cast a historic spell, scry 1.",
	"artillery_blast": "Artillery Blast deals damage to target tapped creature equal to 1 plus the number of basic land types among lands you control.",
	"ash_barrens": "{T}: Add {C}.\nBasic landcycling {1}",
	"ashioks_reaper": "Whenever an enchantment you control is put into a graveyard from the battlefield, draw a card.",
	"assemble_the_players": "You may look at the top card of your library any time.\nOnce each turn, you may cast a creature spell with power 2 or less from the top of your library.",
	"attended_knight": "First strike\nWhen this creature enters, create a 1/1 white Soldier creature token.",
	"attended_socialite": "Whenever another creature you control enters, this creature gets +1/+1 until end of turn.",
	"audacity": "Enchant creature\nEnchanted creature gets +2/+0. Enchanted creature has trample.\nWhen this Aura is put into a graveyard from the battlefield, draw a card.",
	"augury_owl": "Flying\nWhen this creature enters, scry 3.",
	"auriok_glaivemaster": "As long as this creature is equipped, it gets +1/+1 and has first strike.",
	"auspicious_arrival": "Target creature gets +2/+2 until end of turn. Create a Clue token.",
	"aviary_mechanic": "When this creature enters, you may return another permanent you control to its owner's hand.",
	"awaken_the_inferno": "Awaken the Inferno deals 6 damage to target creature an opponent controls. Put a +1/+1 counter on up to one target creature you control.\nBasic landcycling {2}",
	"bake_into_a_pie": "Destroy target creature. Create a Food token.",
	"baleful_eidolon": "Bestow {4}{B}\nDeathtouch\nEnchanted creature gets +1/+1. Enchanted creature has deathtouch.",
	"banehound": "Lifelink, haste",
	"banisher_priest": "When this creature enters, exile target creature an opponent controls until this creature leaves the battlefield.",
	"bark_of_doran": "Equipped creature gets +0/+1.\n"
		+ "As long as equipped creature's toughness is greater than its power, it assigns combat damage equal to its toughness rather than its power.\n"
		+ "Equip {1}",
	"barrage_of_expendables": "{R}, Sacrifice a creature: This enchantment deals 1 damage to any target.",
	"bastion_of_remembrance": "When this enchantment enters, create a 1/1 white Human Soldier creature token.\nWhenever a creature you control dies, each opponent loses 1 life. You gain 1 life.",
	"bat_whisperer": "When this creature enters, if an opponent lost life this turn, create a 1/1 black Bat creature token with flying.",
	"battlegrowth": "Put a +1/+1 counter on target creature.",
	"bayou_groff": "As an additional cost to cast this spell, sacrifice a creature or pay {3}.",
	"beanstalk_wurm": "Reach",
	"become_brutes": "One or two target creatures each gain haste until end of turn. For each of those creatures, create a Monster Role token attached to it.",
	"beetleback_chief": "When this creature enters, create two 1/1 red Goblin creature tokens.",
	"benalish_marshal": "Each other creature you control gets +1/+1.",
	"betrayers_bargain": "As an additional cost to cast this spell, sacrifice a creature or enchantment or pay {2}.\nBetrayer's Bargain deals 5 damage to target creature. If it would die this turn, exile it instead.",
	"bishop_of_rebirth": "Vigilance\nWhenever this creature attacks, you may return target creature card with mana value 3 or less from your graveyard to the battlefield.",
	"bite_down": "Target creature you control deals damage to target creature you don't control equal to its power.",
	"black_knight": "First strike\nProtection from white",
	"black_lotus": "{T}, Sacrifice this artifact: Add three mana of any one color.",
	"black_suns_twilight": "Up to one target creature gets -X/-X until end of turn. If X is 5 or more, return a creature card with mana value X or less from your graveyard to the battlefield tapped.",
	"bladed_battle_fan": "Flash\nWhen this artifact enters, attach this artifact to target creature you control. That creature gains indestructible until end of turn.\nEquipped creature gets +1/+0.\nEquip {1}",
	"blightcaster": "Whenever you cast an enchantment spell, you may have target creature get -2/-2 until end of turn.",
	"blood_divination": "As an additional cost to cast this spell, sacrifice a creature.\nDraw three cards.",
	"blood_fountain": "When this artifact enters, create a Blood token.\n{3}{B}, {T}, Sacrifice this artifact: Return up to two target creature cards from your graveyard to your hand.",
	"blood_scrivener": "If you would draw a card while you have no cards in hand, instead you draw two cards and you lose 1 life.",
	"bloodline_culling": "Choose one —\n• Target creature gets -5/-5 until end of turn.\n• Each creature token gets -2/-2 until end of turn.",
	"bloodsky_berserker": "Whenever you cast your second spell each turn, put two +1/+1 counters on this creature. This creature gains menace until end of turn.",
	"bloody_betrayal": "Gain control of target creature until end of turn. Untap it. It gains haste until end of turn. Create a Blood token.",
	"bolrac_clan_crusher": "{T}, Remove a +1/+1 counter from a creature you control: This creature deals 2 damage to any target.",
	"bonecrusher_giant": "Whenever this creature becomes the target of a spell, this creature deals 2 damage to that player.",
	"brackish_blunder": "Return target creature to its owner's hand. If it is tapped, create a Map token.",
	"briar_hydra": "Trample\nWhenever this creature deals combat damage to a player, put X +1/+1 counters on target creature you control, where X is the number of basic land types among lands you control.",
	"brimaz_king_of_oreskos": "Vigilance\n"
		+ "Whenever this creature attacks, create a 1/1 white Cat Soldier creature token with vigilance that's attacking.\n"
		+ "Whenever this creature blocks a creature, create a 1/1 white Cat Soldier creature token with vigilance that's blocking that creature.",
	"brimstone_volley": "Brimstone Volley deals 3 damage to any target. If a creature died this turn, Brimstone Volley deals 5 damage to that player or creature instead.",
	"brinebarrow_intruder": "Flash\nWhen this creature enters, target creature an opponent controls gets -2/-0 until end of turn.",
	"brineborn_cutthroat": "Flash\nWhenever you cast a spell during an opponent's turn, put a +1/+1 counter on this creature.",
	"bring_to_trial": "Exile target creature with power 4 or greater.",
	"bronze_guardian": "Double strike\nWard {2}\nEach other artifact you control has ward {2}.\nThis creature's power is equal to the number of artifacts you control.",
	"brushfire_elemental": "Haste\nThis creature can't be blocked by creatures with power 2 or less.\nWhenever a land you control enters, this creature gets +2/+2 until end of turn.",
	"bumbleflowers_sharepot": "When this artifact enters, create a Food token.\n{5}, {T}, Sacrifice this artifact: Destroy target nonland permanent. Activate only as a sorcery.",
	"burning_prophet": "Whenever you cast a noncreature spell, this creature gets +1/+0 until end of turn. Scry 1.",
	"bushmeat_poacher": "{1}, {T}, Sacrifice another creature: You gain X life, where X is the sacrificed creature's toughness. Draw a card.",
	"bushwhack":"Choose one —\n"
		+ "• Search your library for a basic land card, reveal it, put it into your hand, then shuffle.\n"
		+ "• Target creature you control fights target creature you don't control.",
	"butcher_ghoul": "Undying",
	"butcher_of_malakir": "Flying\nWhenever this creature or another creature you control dies, each opponent sacrifices a creature.",
	"bygone_bishop": "Flying\nWhenever you cast a creature spell with mana value 3 or less, create a Clue token.",
	"byway_courier": "When this creature dies, create a Clue token.",
	"call_of_the_herd": "Create a 3/3 green Elephant creature token.\nFlashback {3}{G}",
	"callous_sell_sword": "This creature enters with a +1/+1 counter on it for each creature that died under your control this turn.",
	"cancel": "Counter target spell.",
	"captivating_unicorn": "Whenever an enchantment you control enters, tap target creature an opponent controls.",
	"capture_sphere": "Flash\n"
		+ "Enchant creature\n"
		+ "When this Aura enters, tap enchanted creature.\n"
		+ "Enchanted creature doesn't untap during its controller's untap step.",
	"carapace_forger": "This creature gets +2/+2 as long as you control three or more artifacts.",
	"caravan_vigil": "Search your library for a basic land card, reveal it, put it into your hand, then shuffle. You may put that card onto the battlefield instead of putting it into your hand if a creature died this turn.",
	"cartouche_of_solidarity": "Enchant creature you control\nWhen this Aura enters, create a 1/1 white Warrior creature token with vigilance.\nEnchanted creature gets +1/+1. Enchanted creature has first strike.",
	"cast_out": "Flash\nWhen this enchantment enters, exile target nonland permanent an opponent controls until this enchantment leaves the battlefield.\nCycling {W}",
	"celebrity_fencer": "Whenever another creature you control enters, put a +1/+1 counter on this creature.",
	"celestial_ancient": "Flying\nWhenever you cast an enchantment spell, put a +1/+1 counter on each creature you control.",
	"celestial_unicorn": "Whenever you gain life, put a +1/+1 counter on this creature.",
	"censor": "Counter target spell unless its controller pays {1}.\nCycling {U}",
	"chainers_edict": "Target player sacrifices a creature.\nFlashback {5}{B}{B}",
	"champion_of_the_flame": "Trample\nThis creature gets +2/+2 for each Aura or Equipment attached to it.",
	"charge": "Each creature you control gets +1/+1 until end of turn.",
	"charmed_stray": "Lifelink\nWhen this creature enters, put a +1/+1 counter on each other creature you control originally named Charmed Stray.",
	"chart_a_course": "Draw two cards. Discard a card unless you attacked this turn.",
	"chatter_of_the_squirrel": "Create a 1/1 green Squirrel creature token.\nFlashback {1}{G}",
	"chief_of_the_foundry": "Each other artifact creature you control gets +1/+1.",
	"chimney_rabble": "Haste\nWhen this creature enters, create a 1/1 red Phyrexian Goblin creature token.",
	"chitin_gravestalker": "This spell costs {1} less to cast for each artifact or creature card in your graveyard.\nCycling {2}",
	"chomping_changeling": "Changeling\nWhen this creature enters, destroy up to one target artifact or enchantment.",
	"cinderclasm": "Kicker {R}\nCinderclasm deals 1 damage to each creature. If it was kicked, Cinderclasm deals 2 damage to each creature instead.",
	"circuit_mender": "When this creature enters, you gain 2 life.\nWhen this creature leaves the battlefield, draw a card.",
	"citizens_crowbar": "When this artifact enters, create a 1/1 white and green Citizen creature token. Attach this artifact to it.\nEquipped creature gets +1/+1. Equipped creature has \"{W}, {T}, Sacrifice Citizen's Crowbar: Destroy target artifact or enchantment.\"\nEquip {2}",
	"clarion_spirit": "Whenever you cast your second spell each turn, create a 1/1 white Spirit creature token with flying.",
	"clawing_torment": "Enchant artifact or creature\nAs long as enchanted permanent is a creature, it gets -1/-1 and can't block.\nEnchanted permanent has \"At the beginning of your upkeep, you lose 1 life.\"",
	"claws_out": "Affinity for Cats\nEach creature you control gets +2/+2 until end of turn.",
	"clay_revenant": "This creature enters tapped.\n{2}{B}: Return this card from your graveyard to your hand.",
	"clockwork_percussionist": "Haste\nWhen this creature dies, exile the top card of your library. You may play it until the end of your next turn.",
	"closing_statement": "This spell costs {2} less to cast during your end step.\nDestroy target creature you don't control. Put a +1/+1 counter on up to one target creature you control.",
	"cloud_of_faeries": "Flying\nWhen this creature enters, untap up to two lands.\nCycling {2}",
	"cloudfin_raptor": "Flying, evolve",
	"codespell_cleric": "Vigilance\nWhen this creature enters, if it was the second spell you cast this turn, put a +1/+1 counter on target creature.",
	"cogwork_wrestler": "Flash\nWhen this creature enters, target creature an opponent controls gets -2/-0 until end of turn.",
	"combat_courier": "{2}, Sacrifice this creature: Draw a card.\nUnearth {U}",
	"commune_with_spirits": "Look at the top four cards of your library. You may reveal an enchantment or land card from among them and put it into your hand. Put the rest on the bottom of your library in a random order.",
	"conceited_witch": "Menace",
	"conscripted_infantry": "When this creature dies, create a 1/1 colorless Soldier artifact creature token.",
	"consider": "Surveil 1. Draw a card.",
	"contaminated_aquifer": "This land enters tapped.\n{T}: Add {U}.\n{T}: Add {B}.",
	"cooped_up": "Enchant creature\nEnchanted creature can't attack or block.\n{2}{W}: Exile enchanted creature.",
	"coordinated_clobbering": "Tap one or two target untapped creatures you control. They each deal damage to target creature an opponent controls equal to their power.",
	"coordinated_maneuver": "Choose one —\n"
		+ "• Coordinated Maneuver deals damage to target creature equal to the number of creatures you control.\n"
		+ "• Destroy target enchantment.",
	"cori_mountain_stalwart": "Whenever you cast your second spell each turn, this creature deals 2 damage to each opponent. You gain 2 life.",
	"cornered_crook": "When this creature enters, you may sacrifice an artifact. When you do, this creature deals 3 damage to any target.",
	"corpse_knight": "Whenever another creature you control enters, each opponent loses 1 life.",
	"costly_plunder": "As an additional cost to cast this spell, sacrifice an artifact or creature.\nDraw two cards.",
	"counterspell": "Counter target spell.",
	"courser_of_kruphix": "Play with the top card of your library revealed.\nYou may play lands from the top of your library.\nWhenever a land you control enters, you gain 1 life.",
	"crossroads_watcher": "Trample\nWhenever another creature you control enters, this creature gets +1/+0 until end of turn.",
	"crumbling_necropolis": "This land enters tapped.\n{T}: Add {U}, {B}, or {R}.",
	"cult_conscript": "This creature enters tapped.\n{1}{B}: Return this card from your graveyard to the battlefield. Activate only if a non-Skeleton creature died under your control this turn.",
	"cultbrand_cinder": "When this creature enters, put a -1/-1 counter on target creature.",
	"cultivator_of_blades": "Fabricate 2\nWhenever this creature attacks, you may have each other attacking creature get +X/+X until end of turn, where X is this creature's power.",
	"curious_inquiry": "Enchant creature\nEnchanted creature gets +1/+1. Enchanted creature has \"Whenever this creature deals combat damage to a player, create a Clue token.\"",
	"curse_of_the_werefox": "Create a Monster Role token attached to target creature you control. When you do, that creature fights up to one target creature you don't control.",
	"cursed_minotaur": "Menace",
	"cutthroat_centurion": "Sacrifice another artifact or creature: This creature gets +2/+2 until end of turn. Activate only once each turn.",
	"dark_dweller_oracle": "{1}, Sacrifice a creature: Exile the top card of your library. You may play it this turn.",
	"dark_ritual": "Add {B}{B}{B}.",
	"darksteel_axe": "Indestructible\nEquipped creature gets +2/+0.\nEquip {2}",
	"dauntless_survivor": "When this creature enters, put a +1/+1 counter on target creature.",
	"dauntless_veteran": "Whenever this creature attacks, each creature you control gets +1/+1 until end of turn.",
	"day_of_judgment": "Destroy each creature.",
	"daybreak_charger": "When this creature enters, target creature gets +2/+0 until end of turn.",
	"daydream": "Exile target creature you control. Return the exiled card to the battlefield under its owner's control with a +1/+1 counter on it.\nFlashback {2}{W}",
	"dazzling_angel": "Flying\nWhenever another creature you control enters, you gain 1 life.",
	"dead_weight": "Enchant creature\nEnchanted creature gets -2/-2.",
	"deathsprout": "Destroy target creature. Search your library for a basic land card, put it onto the battlefield tapped, then shuffle.",
	"deem_worthy": "Deem Worthy deals 7 damage to target creature.\nCycling {3}{R}\nWhen you cycle this card, you may have this card deal 2 damage to target creature.",
	"deep_analysis": "Target player draws two cards.\nFlashback—{1}{U}, Pay 3 life",
	"deeproot_champion": "Whenever you cast a noncreature spell, put a +1/+1 counter on this creature.",
	"defiant_strike": "Target creature gets +1/+0 until end of turn. Draw a card.",
	"demand_answers": "As an additional cost to cast this spell, sacrifice an artifact or discard a card.\nDraw two cards.",
	"depths_of_desire": "Return target creature to its owner's hand. Create a Treasure token.",
	"desperate_measures": "Target creature gets +1/-1 until end of turn. When that creature dies under your control this turn, draw two cards.",
	"destiny_spinner": "Creature and enchantment spells you control can't be countered.\n"
		+ "{3}{G}: Target land you control becomes an X/X Elemental creature with trample and haste until end of turn, where X is the number of enchantments you control.",
	"destroy_evil": "Choose one —\n"
		+ "• Destroy target creature with toughness 4 or greater.\n"
		+ "• Destroy target enchantment.",
	"devoted_duelist": "Haste\nWhenever you cast your second spell each turn, this creature deals 1 damage to each opponent.",
	"devouring_tendrils": "Target creature you control deals damage to target creature you don't control equal to its power. When that creature dies this turn, you gain 2 life.",
	"dhund_operative": "This creature gets +1/+0 and this creature has deathtouch as long as you control an artifact.",
	"diamond_pick_axe": "Indestructible\nEquipped creature gets +1/+1. Equipped creature has \"Whenever this creature attacks, create a Treasure token.\"\nEquip {2}",
	"diregraf_ghoul": "This creature enters tapped.",
	"disciple_of_bolas": "When this creature enters, sacrifice another creature. You gain X life, where X is the sacrificed creature's power. Draw X cards, where X is the sacrificed creature's power.",
	"disdainful_stroke": "Counter target spell with mana value 4 or greater.",
	"diversion_specialist": "Menace\n{1}, Sacrifice another creature or enchantment: Exile the top card of your library. You may play it this turn.",
	"divert_disaster": "Counter target spell unless its controller pays {2}. If they do, create a Lander token.",
	"divining_duelist": "Flash\nWhen this creature enters, choose one —\n"
		+ "• Tap target creature.\n"
		+ "• Untap target creature.\n"
		+ "• Draw a card. Discard a card.",
	"dockside_chef": "{1}{B}, Sacrifice an artifact or creature: Draw a card.",
	"dockworker_drone": "This creature enters with a +1/+1 counter on it.\nWhen this creature dies, put its counters on target creature you control.",
	"domris_ambush": "Put a +1/+1 counter on target creature you control. It deals damage to target creature you don't control equal to its power.",
	"doomwake_giant": "Whenever this creature or another enchantment you control enters, each creature an opponent controls gets -1/-1 until end of turn.",
	"dour_port_mage": "Whenever one or more other creatures you control leave the battlefield without dying, draw a card.\n{1}{U}, {T}: Return another target creature you control to its owner's hand.",
	"drag_under": "Return target creature to its owner's hand. Draw a card.",
	"dramatic_accusation": "Enchant creature\n"
		+ "When this Aura enters, tap enchanted creature.\n"
		+ "Enchanted creature doesn't untap during its controller's untap step.\n"
		+ "{U}{U}: Shuffle enchanted creature into its owner's library.",
	"dreadmalkin": "Menace\n{2}{B}, Sacrifice another creature: Put two +1/+1 counters on this creature.",
	"dream_eater": "Flash, flying\nWhen this creature enters, surveil 4. When you do, you may return target nonland permanent an opponent controls to its owner's hand.",
	"dreamstalker_manticore": "Whenever you cast your first spell each turn during an opponent's turn, this creature deals 1 damage to any target.",
	"drudge_skeletons": "{B}: Regenerate this creature.",
	"dubious_delicacy": "Flash\nWhen this artifact enters, up to one target creature gets -3/-3 until end of turn.\n{2}, {T}, Sacrifice this artifact: You gain 3 life.\n{2}, {T}, Sacrifice this artifact: Target opponent loses 3 life.",
	"dundoolin_weaver": "When this creature enters, if you control three or more creatures, return target permanent card from your graveyard to your hand.",
	"durable_handicraft": "Whenever a creature you control enters, you may pay {1}. If you do, put a +1/+1 counter on that creature.\n{5}{G}, Sacrifice this enchantment: Put a +1/+1 counter on each creature you control.",
	"dusk_legion_duelist": "Vigilance\nWhenever one or more +1/+1 counters are put on this creature, draw a card. This ability triggers only once each turn.",
	"dusk_legion_zealot": "When this creature enters, draw a card. You lose 1 life.",
	"dusk_rose_reliquary": "As an additional cost to cast this spell, sacrifice an artifact or creature.\nWard {2}\nWhen this artifact enters, exile target artifact or creature an opponent controls until this artifact leaves the battlefield.",
	"duty_beyond_death": "As an additional cost to cast this spell, sacrifice a creature.\nEach creature you control gains indestructible until end of turn. Put a +1/+1 counter on each creature you control.",
	"eaten_by_piranhas": "Flash\n"
		+ "Enchant creature\n"
		+ "Enchanted creature loses all abilities and is a black Skeleton creature with base power and toughness 1/1.",
	"ecologists_terrarium": "When this artifact enters, you may search your library for a basic land card, reveal it, put it into your hand, then shuffle.\n{2}, {T}, Sacrifice this artifact: Put a +1/+1 counter on target creature. Activate only as a sorcery.",
	"edgewall_innkeeper": "Whenever you cast a creature spell that has an Adventure, draw a card.",
	"eidolon_of_blossoms": "Whenever this creature or another enchantment you control enters, draw a card.",
	"eidolon_of_philosophy": "{6}{U}, Sacrifice this creature: Draw three cards.",
	"elderleaf_mentor": "When this creature enters, create a 1/1 green Elf Warrior creature token.",
	"electrostatic_infantry": "Trample\nWhenever you cast an instant or sorcery spell, put a +1/+1 counter on this creature.",
	"elementalist_adept": "Flash, prowess",
	"elturgard_ranger": "Reach\nWhen this creature enters, create a 2/2 green Wolf creature token.",
	"elvish_archers": "First strike",
	"elvish_visionary": "When this creature enters, draw a card.",
	"emberheart_challenger": "Haste, prowess\nWhenever this creature becomes the target of a spell or ability you control for the first time each turn, exile the top card of your library. You may play it this turn.",
	"emergency_weld": "Return target artifact or creature card from your graveyard to your hand. Create a 1/1 colorless Soldier artifact creature token.",
	"emeria_angel": "Flying\nWhenever a land you control enters, you may create a 1/1 white Bird creature token with flying.",
	"emissary_escort": "This creature gets +X/+0, where X is the greatest mana value among other artifacts you control.",
	"enter_the_enigma": "Target creature gains \"This creature can't be blocked.\" until end of turn. Draw a card.",
	"equilibrium_adept": "When this creature enters, exile the top card of your library. You may play it until the end of your next turn.\nWhenever you cast your second spell each turn, this creature gains double strike until end of turn.",
	"essence_capture": "Counter target creature spell. Put a +1/+1 counter on up to one target creature you control.",
	"etched_familiar": "When this creature dies, each opponent loses 2 life. You gain 2 life.",
	"etherium_spinner": "Whenever you cast a spell with mana value 4 or greater, create a 1/1 colorless Thopter artifact creature token with flying.",
	"exemplar_of_light": "Flying\nWhenever you gain life, put a +1/+1 counter on this creature.\n"
		+ "Whenever you put one or more +1/+1 counters on this creature, draw a card. This ability triggers only once each turn.",
	"exorcise": "Exile target artifact or enchantment or creature with power 4 or greater.",
	"expedition_map": "{2}, {T}, Sacrifice this artifact: Search your library for a land card, reveal it, put it into your hand, then shuffle.",
	"experimental_synthesizer": "When this artifact enters, exile the top card of your library. You may play it this turn.\nWhen this artifact leaves the battlefield, exile the top card of your library. You may play it this turn.\n{2}{R}, Sacrifice this artifact: Create a 2/2 white Samurai creature token with vigilance. Activate only as a sorcery.",
	"explore": "You may play an additional land this turn. Draw a card.",
	"explorers_cache": "This artifact enters with two +1/+1 counters on it.\nWhenever a creature you control with a +1/+1 counter on it dies, put a +1/+1 counter on this artifact.\n{T}: Move a +1/+1 counter from this artifact onto target creature. Activate only as a sorcery.",
	"extinction_event": "Choose odd or even. Exile each creature with mana value of the chosen quality.",
	"faerie_guidemother": "Flying",
	"faerie_mechanist": "Flying\nWhen this creature enters, look at the top three cards of your library. You may reveal an artifact card from among them and put it into your hand. Put the rest on the bottom of your library in any order.",
	"faerie_vandal": "Flash, flying\nWhenever you draw your second card each turn, put a +1/+1 counter on this creature.",
	"falkenrath_celebrants": "Menace\nWhen this creature enters, create two Blood tokens.",
	"fanatical_firebrand": "Haste\n{T}, Sacrifice this creature: This creature deals 1 damage to any target.",
	"fang_of_shigeki": "Deathtouch",
	"fear_of_exposure": "As an additional cost to cast this spell, tap two untapped creatures and/or lands you control.\nTrample",
	"fear_of_isolation": "As an additional cost to cast this spell, return a permanent you control to its owner's hand.\nFlying",
	"fear_of_lost_teeth": "When this creature dies, this creature deals 1 damage to any target. You gain 1 life.",
	"fearless_fledgling": "Whenever a land you control enters, put a +1/+1 counter on this creature. This creature gains flying until end of turn.",
	"feat_of_resistance": "Put a +1/+1 counter on target creature you control. It gains protection from the color of your choice until end of turn.",
	"feather_of_flight": "Flash\nEnchant creature\nWhen this Aura enters, draw a card.\nEnchanted creature gets +1/+0. Enchanted creature has flying.",
	"felidar_retreat": "Whenever a land you control enters, choose one —\n"
		+ "• Create a 2/2 white Cat Beast creature token.\n"
		+ "• Put a +1/+1 counter on each creature you control. Each creature you control gains vigilance until end of turn.",
	"felidar_savior": "Lifelink\nWhen this creature enters, put a +1/+1 counter on each of up to two other target creatures you control.",
	"fell_horseman": "When this creature dies, put it on the bottom of its owner's library.",
	"felling_blow": "Put a +1/+1 counter on target creature you control. It deals damage to target creature an opponent controls equal to its power.",
	"ferocious_werefox": "Trample",
	"fertilids_favor": "Target player searches their library for a basic land card, puts it onto the battlefield tapped, then shuffles. Put two +1/+1 counters on up to one target artifact or creature.",
	"fiery_fall": "Fiery Fall deals 5 damage to target creature.\nBasic landcycling {1}{R}",
	"filigree_attendant": "Flying\nThis creature's power is equal to the number of artifacts you control.",
	"fire_prophecy": "Fire Prophecy deals 3 damage to target creature. You may put a card from your hand on the bottom of your library. If you do, draw a card.",
	"firebolt": "Firebolt deals 2 damage to any target.\nFlashback {4}{R}",
	"fissure_wizard": "When this creature enters, you may discard a card. If you do, draw a card.",
	"fog": "Prevent all combat damage that would be dealt this turn.",
	"food_coma": "When this enchantment enters, exile target creature an opponent controls until this enchantment leaves the battlefield. Create a Food token.",
	"forgeborn_oreads": "Whenever this creature or another enchantment you control enters, this creature deals 1 damage to any target.",
	"forked_bolt": "Forked Bolt deals 2 damage divided as you choose among one or two targets.",
	"foul_play": "Destroy target creature with power 2 or less. Create a Clue token.",
	"foulmire_knight": "Deathtouch",
	"freeze_in_place": "Tap target creature an opponent controls. Put three stun counters on it. Scry 2.",
	"frogmite": "Affinity for artifacts",
	"frolicking_familiar": "Flying\nWhenever you cast an instant or sorcery spell, this creature gets +1/+1 until end of turn.",
	"frondland_felidar": "Vigilance\nEach creature you control with vigilance has \"{1}, {T}: Tap target creature.\"",
	"forest": "({T}: Add {G}.)",
	"frontier_bivouac": "This land enters tapped.\n{T}: Add {G}, {U}, or {R}.",
	"frontline_rush": "Choose one —\n• Create two 1/1 red Goblin creature tokens.\n• Target creature gets +X/+X until end of turn, where X is the number of creatures you control.",
	"frozen_shade": "{B}: This creature gets +1/+1 until end of turn.",
	"fulminous_forte": "Choose one —\n• Fulminous Forte deals 1 damage to each creature an opponent controls.\n• Fulminous Forte deals 5 damage to target creature.",
	"fungal_colossus": "This spell costs {X} less to cast, where X is the number of differently named lands you control.",
	"furnace_hellkite": "Affinity for artifacts\nFlying\n{R}: This creature gets +1/+0 until end of turn.",
	"gaeas_might": "Target creature gets +X/+X until end of turn, where X is the number of basic land types among lands you control.",
	"galactic_wayfarer": "When this creature enters, create a Lander token.",
	"gallant_cavalry": "Vigilance\nWhen this creature enters, create a 2/2 white Knight creature token with vigilance.",
	"galvanic_giant": "Whenever you cast a spell with mana value 5 or greater, tap target creature an opponent controls. Put a stun counter on it.",
	"galvanize": "Galvanize deals 3 damage to target creature. If you've drawn two or more cards this turn, Galvanize deals 5 damage to that creature instead.",
	"garrison_cat": "When this creature dies, create a 1/1 white Human Soldier creature token.",
	"gearsmith_prodigy": "This creature gets +1/+0 as long as you control an artifact.",
	"generous_pup": "Vigilance\nWhenever one or more +1/+1 counters are put on this creature, put a +1/+1 counter on each other creature you control. This ability triggers only once each turn.",
	"generous_visitor": "Whenever you cast an enchantment spell, put a +1/+1 counter on target creature.",
	"geothermal_bog": "This land enters tapped.\n{T}: Add {B}.\n{T}: Add {R}.",
	"ghirapur_gearcrafter": "When this creature enters, create a 1/1 colorless Thopter artifact creature token with flying.",
	"ghost_lantern": "Whenever a creature you control dies, put a +1/+1 counter on equipped creature.\nEquip {1}",
	"giant_growth": "Target creature gets +3/+3 until end of turn.",
	"giant_spider": "Reach",
	"gideons_reproach": "Gideon's Reproach deals 4 damage to target attacking or blocking creature.",
	"gigastorm_titan": "This spell costs {3} less to cast if you've cast another spell this turn.",
	"gingerbread_hunter": "When this creature enters, create a Food token.",
	"gingerbrute": "Haste\n{1}: This creature can't be blocked this turn except by creatures with haste.\n{2}, {T}, Sacrifice this creature: You gain 3 life.",
	"gird_for_battle": "Put a +1/+1 counter on each of up to two target creatures.",
	"gixian_puppeteer": "Whenever you draw your second card each turn, each opponent loses 2 life. You gain 2 life.\nWhen this creature dies, return another target creature card with mana value 3 or less from your graveyard to the battlefield.",
	"glass_casket": "When this artifact enters, exile target creature an opponent controls with mana value 3 or less until this artifact leaves the battlefield.",
	"glaze_fiend": "Flying\nWhenever another artifact you control enters, this creature gets +2/+2 until end of turn.",
	"gloomshrieker": "Menace\nWhen this creature enters, return target permanent card from your graveyard to your hand.\nIf this creature would die, exile it instead.",
	"gnarlback_rhino": "Trample\nWhenever you cast a spell that targets this creature, draw a card.",
	"go_forth": "Choose one —\n• Search your library for a basic land card, reveal it, put it into your hand, then shuffle.\n• Target creature gets +2/+2 until end of turn.",
	"goblin_balloon_brigade": "{R}: This creature gains flying until end of turn.",
	"goblin_banneret": "Mentor\n{1}{R}: This creature gets +2/+0 until end of turn.",
	"goblin_dark_dwellers": "Menace\nWhen this creature enters, you may cast target instant or sorcery card with mana value 3 or less from your graveyard without paying its mana cost. If that spell would be put into your graveyard, exile it instead.",
	"goblin_gaveleer": "Trample\nThis creature gets +2/+0 for each Equipment attached to it.",
	"goblin_instigator": "When this creature enters, create a 1/1 red Goblin creature token.",
	"goblin_oriflamme": "Each attacking creature you control gets +1/+0.",
	"goblin_surprise": "Choose one —\n• Each creature you control gets +2/+0 until end of turn.\n• Create two 1/1 red Goblin creature tokens.",
	"golgari_germination": "Whenever a nontoken creature you control dies, create a 1/1 green Saproling creature token.",
	"grabby_giant": "Reach\n{2}{R}, Sacrifice an artifact or land: Draw a card.",
	"grasp_of_darkness": "Target creature gets -4/-4 until end of turn.",
	"greater_tanuki": "Trample\n{2}{G}, Discard this card: Search your library for a basic land card, put it onto the battlefield tapped, then shuffle.",
	"greenhouse_propagator": "Whenever another creature you control enters, you gain 1 life.\n{T}: Add {G}.",
	"grim_bauble": "When this artifact enters, target creature an opponent controls gets -2/-2 until end of turn.\n{2}{B}, {T}, Sacrifice this artifact: Surveil 2.",
	"grim_guardian": "Whenever this creature or another enchantment you control enters, each opponent loses 1 life.",
	"group_project": "Create a 2/2 white and red Spirit creature token.\nFlashback—Tap three untapped creatures you control",
	"growth_cycle": "Target creature gets +3/+3 until end of turn. It gets +2/+2 until end of turn for each card originally named Growth Cycle in your graveyard.",
	"guarded_heir": "Lifelink\nWhen this creature enters, create two 3/3 white Knight creature tokens.",
	"guardian_gladewalker": "Changeling\nWhen this creature enters, put a +1/+1 counter on target creature.",
	"guiding_hydra": "This creature enters with X +1/+1 counters on it.\nAt the beginning of combat on your turn, you may remove a +1/+1 counter from this creature. If you do, put a +1/+1 counter on each other creature you control.",
	"gust_of_wind": "This spell costs {2} less to cast if you control a creature with flying.\nReturn target nonland permanent you don't control to its owner's hand. Draw a card.",
	"haazda_vigilante": "When this creature enters, put a +1/+1 counter on target creature you control with power 2 or less.\nWhenever this creature attacks, put a +1/+1 counter on target creature you control with power 2 or less.",
	"halo_hopper": "Convoke",
	"hard_hitting_question": "Target creature you control deals damage to target creature an opponent controls equal to its power.",
	"hardened_tactician": "{1}, Sacrifice a token: Draw a card.",
	"harried_dronesmith": "At the beginning of combat on your turn, create a 1/1 colorless Thopter artifact creature token with flying. It gains haste until end of turn. Sacrifice it at the beginning of your next end step.",
	"harried_spearguard": "Haste\nWhen this creature dies, create a 1/1 black Rat creature token with \"This token can't block.\"",
	"harvester_of_souls": "Deathtouch\nWhenever another nontoken creature dies, you may draw a card.",
	"haunt_the_network": "Create two 1/1 colorless Thopter artifact creature tokens with flying. Target opponent loses X life, where X is the number of artifacts you control. You gain X life, where X is the number of artifacts you control.",
	"haunted_mire": "This land enters tapped.\n{T}: Add {B}.\n{T}: Add {G}.",
	"hazels_nocturne": "Return up to two target creature cards from your graveyard to your hand. Each opponent loses 2 life. You gain 2 life.",
	"headless_rider": "Whenever this creature or another nontoken Zombie you control dies, create a 2/2 black Zombie creature token.",
	"heartfire_immolator": "Prowess\n{R}, Sacrifice this creature: This creature deals damage to target creature equal to its power.",
	"hearthborn_battler": "Haste\nWhenever a player casts their second spell each turn, this creature deals 2 damage to target opponent.",
	"helpful_hunter": "When this creature enters, draw a card.",
	"helping_hand": "Return target creature card with mana value 3 or less from your graveyard to the battlefield tapped.",
	"hero_of_the_games": "Whenever you cast a spell that targets this creature, each creature you control gets +1/+0 until end of turn.",
	"hero_of_the_pride": "Whenever you cast a spell that targets this creature, each creature you control gets +1/+0 until end of turn.",
	"heroic_reinforcements": "Create two 1/1 white Soldier creature tokens. Each creature you control gets +1/+1 and gains haste until end of turn.",
	"highspire_bell_ringer": "Flying\nThe second spell you cast each turn costs {1} less to cast.",
	"hollow_scavenger": "{1}, Sacrifice a Food: This creature gets +2/+2 until end of turn. Activate only once each turn.",
	"homicide_investigator": "Whenever one or more nontoken creatures you control die, create a Clue token. This ability triggers only once each turn.",
	"honor": "Put a +1/+1 counter on target creature. Draw a card.",
	"hop_to_it": "Create three 1/1 white Rabbit creature tokens.",
	"hopeless_nightmare": "When this enchantment enters, each opponent discards a card. Each opponent loses 2 life.\nWhen this enchantment is put into a graveyard from the battlefield, scry 2.\n{2}{B}: Sacrifice this enchantment.",
	"hornswoggle": "Counter target creature spell. Create a Treasure token.",
	"howling_mine": "At the beginning of each player's draw step, if this artifact is untapped, that player draws a card.",
	"hullcarver": "Deathtouch",
	"hungry_ghoul": "{1}, Sacrifice another creature: Put a +1/+1 counter on this creature.",
	"hunting_triad": "Create three 1/1 green Elf Warrior creature tokens.\nReinforce 3—{3}{G}",
	"impact_tremors": "Whenever a creature you control enters, this enchantment deals 1 damage to each opponent.",
	"iroass_blessing": "Enchant creature you control\nWhen this Aura enters, this Aura deals 4 damage to target creature an opponent controls.\nEnchanted creature gets +1/+1.",
	"krenkos_command": "Create two 1/1 red Goblin creature tokens.",
	"kruin_striker": "Whenever another creature you control enters, this creature gets +1/+0 and gains trample until end of turn.",
	"lava_coil": "Lava Coil deals 4 damage to target creature. If it would die this turn, exile it instead.",
	"lilysplash_mentor": "Reach\n{1}{G}{U}: Exile another target creature you control. Return the exiled card to the battlefield under its owner's control with a +1/+1 counter on it. Activate only as a sorcery.",
	"lorescale_coatl": "Whenever you draw a card, put a +1/+1 counter on this creature.",
	"mage_tower_referee": "Whenever you cast a multicolored spell, put a +1/+1 counter on this creature.",
	"maverick_thopterist": "Improvise\nWhen this creature enters, create two 1/1 colorless Thopter artifact creature tokens with flying.",
	"melded_moxite": "When this artifact enters, you may discard a card. If you do, draw two cards.\n{3}, Sacrifice this artifact: Create a tapped 2/2 colorless Robot artifact creature token.",
	"mentor_of_the_meek": "Whenever another creature you control with power 2 or less enters, you may pay {1}. If you do, draw a card.",
	"meteor_golem": "When this creature enters, destroy target nonland permanent an opponent controls.",
	"mischievous_chimera": "Flying\nWhenever you cast your first spell each turn during an opponent's turn, this creature deals 1 damage to each opponent. Scry 1.",
	"monastery_mentor": "Prowess\nWhenever you cast a noncreature spell, create a 1/1 white Monk creature token with prowess.",
	"mox_emerald": "{T}: Add {G}.",
	"mox_jet": "{T}: Add {B}.",
	"mox_pearl": "{T}: Add {W}.",
	"mox_ruby": "{T}: Add {R}.",
	"mox_sapphire": "{T}: Add {U}.",
	"munitions_expert": "Flash\nWhen this creature enters, you may have this creature deal damage to target creature equal to the number of Goblins you control.",
	"murasa_rootgrazer": "Vigilance\n{T}: You may put a basic land card from your hand onto the battlefield.\n{T}: Return target basic land you control to its owner's hand.",
	"myr_enforcer": "Affinity for artifacts",
	"network_terminal": "{T}: Add one mana of any color.\n{1}, {T}, Tap another untapped artifact you control: Draw a card. Discard a card.",
	"no_more_lies": "Counter target spell unless its controller pays {3}. If that spell is countered this way, exile it instead of putting it into its owner's graveyard.",
	"obsessive_stitcher": "{T}: Draw a card. Discard a card.\n{2}{U}{B}, {T}, Sacrifice this creature: Return target creature card from your graveyard to the battlefield.",
	"old_thrush": "Flying\nWhen this creature enters, you gain 2 life. You may search your library for a basic land card, reveal it, then shuffle and put that card on top.",
	"omen_of_the_forge": "Flash\nWhen this enchantment enters, this enchantment deals 2 damage to any target.\n{2}{R}, Sacrifice this enchantment: Scry 2.",
	"omen_of_the_hunt": "Flash\nWhen this enchantment enters, you may search your library for a basic land card, put it onto the battlefield tapped, then shuffle.\n{2}{G}, Sacrifice this enchantment: Scry 2.",
	"on_the_job": "Each creature you control gets +2/+1 until end of turn. Create a Clue token.",
	"ornithopter_of_paradise": "Flying\n{T}: Add one mana of any color.",
	"pattern_matcher": "When this creature enters, you may search your library for a card with the same original name as another creature you control, reveal it, put it into your hand, then shuffle.",
	"pitiless_fists": "Enchant creature you control\nWhen this Aura enters, enchanted creature fights up to one target creature an opponent controls.\nEnchanted creature gets +2/+2.",
	"proctors_gaze": "Return up to one target nonland permanent to its owner's hand. Search your library for a basic land card, put it onto the battlefield tapped, then shuffle.",
	"ragged_playmate": "{1}, {T}: Target creature with power 2 or less gains \"This creature can't be blocked.\" until end of turn.",
	"ragged_short_spear": "When this artifact enters, you may discard a card. If you do, draw two cards.\nEquipped creature gets +2/+0.\nEquip {3}",
	"raid_bombardment": "Whenever a creature you control with power 2 or less attacks, this enchantment deals 1 damage to the player that creature is attacking.",
	"rally_the_peasants": "Each creature you control gets +2/+0 until end of turn.\nFlashback {2}{R}",
	"ramosian_greatsword": "Convoke\nEquipped creature gets +3/+1. Equipped creature has trample.\nEquip {2}",
	"ravine_raider": "Menace\n{1}{B}: This creature gets +1/+1 until end of turn.",
	"reassembling_skeleton": "{1}{B}: Return this card from your graveyard to the battlefield tapped.",
	"rebel_salvo": "Affinity for Equipment\nRebel Salvo deals 5 damage to target creature. That creature loses indestructible until end of turn.",
	"reckless_abandon": "As an additional cost to cast this spell, sacrifice a creature.\nReckless Abandon deals 4 damage to any target.",
	"reckless_fireweaver": "Whenever an artifact you control enters, this creature deals 1 damage to each opponent.",
	"reckless_impulse": "Exile the top two cards of your library. You may play them until the end of your next turn.",
	"redtooth_vanguard": "Trample\nWhenever an enchantment you control enters, you may pay {2}. If you do, return this card from your graveyard to your hand.",
	"refurbished_familiar": "Affinity for artifacts\nFlying\n"
		+ "When this creature enters, each opponent discards a card. If each opponent has no cards in hand, draw a card instead.",
	"regal_bunnicorn": "This creature's power and toughness are each equal to the number of nonland permanents you control.",
	"reinforced_ronin": "Haste\nAt the beginning of your end step, return this creature to its owner's hand.\n{1}{R}, Discard this card: Draw a card.",
	"remove_soul": "Counter target creature spell.",
	"renegade_rallier": "When this creature enters, if a permanent left the battlefield under your control this turn, return target permanent card with mana value 2 or less from your graveyard to the battlefield.",
	"reverberating_summons": "At the beginning of each combat, if you've cast two or more spells this turn, this enchantment becomes a 3/3 Monk creature with haste until end of turn.\n{1}{R}, Discard your hand, Sacrifice this enchantment: Draw two cards.",
	"salvage_slasher": "This creature gets +X/+0, where X is the number of artifact cards in your graveyard.",
	"sawblade_skinripper": "Menace\n{2}, Sacrifice another creature or enchantment: Put a +1/+1 counter on this creature.\nAt the beginning of your end step, if you sacrificed one or more permanents this turn, this creature deals damage to any target equal to the number of permanents you sacrificed this turn.",
	"scrapwork_mutt": "When this creature enters, you may discard a card. If you do, draw a card.\nUnearth {1}{R}",
	"season_of_growth": "Whenever a creature you control enters, scry 1.\nWhenever you cast a spell that targets a creature you control, draw a card.",
	"shrouded_shepherd": "When this creature enters, target creature you control gets +2/+2 until end of turn.",
	"skull_catapult": "{1}, {T}, Sacrifice a creature: This artifact deals 2 damage to any target.",
	"skyscanner": "Flying\nWhen this creature enters, draw a card.",
	"slick_sequence": "Slick Sequence deals 2 damage to any target. If you've cast another spell this turn, draw a card.",
	"snarling_gorehound": "Menace\nWhenever another creature you control with power 2 or less enters, surveil 1.",
	"soulreaper_of_mogis": "{2}{B}, Sacrifice a creature: Draw a card.",
	"spectral_sailor": "Flash, flying\n{3}{U}: Draw a card.",
	"spellscorn_coven": "Flying\nWhen this creature enters, each opponent discards a card.",
	"staggering_insight": "Enchant creature\nEnchanted creature gets +1/+1. Enchanted creature has lifelink and \"Whenever this creature deals combat damage to a player, draw a card.\"",
	"station_monitor": "Whenever you cast your second spell each turn, create a 1/1 colorless Drone artifact creature token with flying and \"This token can block only creatures with flying.\"",
	"sterling_hound": "When this creature enters, surveil 2.",
	"storm_the_seedcore": "Distribute four +1/+1 counters among up to four target creatures you control. Each creature you control gains vigilance and trample until end of turn.",
	"monstrous_onslaught": "Monstrous Onslaught deals X damage divided as you choose among any number of target creatures, where X is the greatest power among creatures you control as you cast this spell.",
	"hypnotic_sprite": "Flying",
	"idyllic_beachfront": "This land enters tapped.\n{T}: Add {W}.\n{T}: Add {U}.",
	"igneous_elemental": "This spell costs {2} less to cast if there are one or more land cards in your graveyard.\nWhen this creature enters, you may have this creature deal 2 damage to target creature.",
	"impassioned_orator": "Whenever another creature you control enters, you gain 1 life.",
	"impede_momentum": "Tap target creature. Put three stun counters on it. Scry 1.",
	"indomitable_will": "Flash\nEnchant creature\nEnchanted creature gets +1/+2.",
	"infuriate": "Target creature gets +3/+2 until end of turn.",
	"ingenious_prodigy": "Skulk\nThis creature enters with X +1/+1 counters on it.\n"
		+ "At the beginning of your upkeep, if this creature has a +1/+1 counter on it, you may remove a +1/+1 counter from this creature. "
		+ "If you do, draw a card.",
	"inspired_charge": "Each creature you control gets +2/+1 until end of turn.",
	"instill_infection": "Put a -1/-1 counter on target creature. Draw a card.",
	"intrepid_tenderfoot": "{3}: Put a +1/+1 counter on this creature. Activate only as a sorcery.",
	"intrepid_trufflesnout": "Whenever this creature attacks alone, create a Food token.",
	"ironpaw_aspirant": "When this creature enters, put a +1/+1 counter on target creature.",
	"irregular_cohort": "Changeling\nWhen this creature enters, create a 2/2 colorless Shapeshifter creature token with changeling.",
	"irreverent_gremlin": "Menace\nWhenever another creature you control with power 2 or less enters, you may discard a card. If you do, draw a card. Do this only once each turn.",
	"island": "({T}: Add {U}.)",
	"ivory_tower": "At the beginning of your upkeep, you gain X life, where X is the number of cards in your hand minus 4.",
	"jaspera_sentinel": "Reach\n{T}, Tap an untapped creature you control: Add one mana of any color.",
	"jewel_thief": "Vigilance, trample\nWhen this creature enters, create a Treasure token.",
	"jodahs_codex": "{5}, {T}: Draw a card. This ability costs {1} less to activate for each basic land type among lands you control.",
	"joust_through": "Joust Through deals 3 damage to target attacking or blocking creature. You gain 1 life.",
	"jungle_shrine": "This land enters tapped.\n{T}: Add {R}, {G}, or {W}.",
	"karfell_kennel_master": "When this creature enters, up to two target creatures each get +1/+0 and gain indestructible until end of turn.",
	"keep_out": "Choose one —\n• Keep Out deals 4 damage to target tapped creature.\n• Destroy target enchantment.",
	"keldon_warlord": "This creature's power and toughness are each equal to the number of non-Wall creatures you control.",
	"kemba_kha_enduring": "Whenever a Cat creature you control enters, attach up to one target Equipment you control to that creature.\nEach equipped creature you control gets +1/+1.\n{3}{W}{W}: Create a 2/2 white Cat creature token.",
	"kessig_wolfrider": "Menace\n{2}{R}, {T}, Exile three cards from your graveyard: Create a 3/2 red Wolf creature token.",
	"king_of_the_pride": "Each other Cat creature you control gets +2/+1.",
	"kishla_trawlers": "When this creature enters, you may exile a creature card from your graveyard. "
		+ "When you do, return target instant or sorcery card from your graveyard to your hand.",
	"kor_skyfisher": "Flying\nWhen this creature enters, return a permanent you control to its owner's hand.",
	"landscaper_colos": "When this creature enters, put target card from an opponent's graveyard on the bottom of its owner's library.\nBasic landcycling {1}{W}",
	"launch_mishap": "Counter target creature spell. Create a 1/1 colorless Thopter artifact creature token with flying.",
	"law_rune_enforcer": "{1}, {T}: Tap target creature with mana value 2 or greater.",
	"lay_down_arms": "Exile target creature with mana value less than or equal to the number of Plains you control. Its controller gains 3 life.",
	"leafcrown_dryad": "Bestow {3}{G}\nReach\nEnchanted creature gets +2/+2. Enchanted creature has reach.",
	"leech_gauntlet": "Lifelink\nEquipped creature has lifelink.\nReconfigure {4}",
	"leonin_lightbringer": "Ward {2}\nAs long as this creature is equipped, it gets +1/+1.",
	"leonin_shikari": "You may activate equip abilities any time you could cast an instant.",
	"leonin_skyhunter": "Flying",
	"leonin_snarecaster": "When this creature enters, you may tap target creature.",
	"leyline_binding": "Flash\nThis spell costs {1} less to cast for each basic land type among lands you control.\nWhen this enchantment enters, exile target nonland permanent an opponent controls until this enchantment leaves the battlefield.",
	"lightning_bolt": "Lightning Bolt deals 3 damage to any target.",
	"lilianas_devotee": "Each Zombie you control gets +1/+0.\nAt the beginning of your end step, if a creature died this turn, you may pay {1}{B}. If you do, create a 2/2 black Zombie creature token.",
	"lion_sash": "{W}: Exile target card from a graveyard. If it is a permanent card, put a +1/+1 counter on this permanent.\nEquipped creature gets +X/+X, where X is the number of +1/+1 counters on this permanent.\nReconfigure {2}",
	"lightshield_parry": "Target creature gets +2/+2 until end of turn.\nCycling {2}",
	"llanowar_elves": "{T}: Add {G}.",
	"llanowar_stalker": "Whenever another creature you control enters, this creature gets +1/+0 until end of turn.",
	"lofty_denial": "Counter target spell unless its controller pays {1}. If you control a creature with flying, counter it unless its controller pays {4} instead.",
	"luminous_rebuke": "This spell costs {3} less to cast if it targets a tapped creature.\nDestroy target creature.",
	"mage_duel": "This spell costs {2} less to cast if you've cast another instant or sorcery spell this turn.\nTarget creature you control gets +1/+2 until end of turn. It fights target creature you don't control.",
	"magmatic_insight": "As an additional cost to cast this spell, discard a land card.\nDraw two cards.",
	"makeshift_mauler": "As an additional cost to cast this spell, exile a creature card from your graveyard.",
	"malamet_war_scribe": "When this creature enters, each creature you control gets +2/+1 until end of turn.",
	"malcators_watcher": "Flying, vigilance\nWhen this creature dies, draw a card.",
	"malicious_malfunction": "Each creature gets -2/-2 until end of turn. If a creature would die this turn, exile it instead.",
	"mandible_justiciar": "Lifelink\nWhenever another artifact you control enters, this creature gets +1/+1 until end of turn.",
	"maned_serval": "Vigilance",
	"marauding_blight_priest": "Whenever you gain life, each opponent loses 1 life.",
	"mardu_skullhunter": "This creature enters tapped.\nWhen this creature enters, if you attacked this turn, target opponent discards a card.",
	"martyr_of_dusk": "When this creature dies, create a 1/1 white Vampire creature token with lifelink.",
	"mass_production": "Create four 1/1 colorless Soldier artifact creature tokens.",
	"mechan_assembler": "Whenever one or more other artifacts you control enter, create a 2/2 colorless Robot artifact creature token. This ability triggers only once each turn.",
	"mechan_navigator": "Whenever this creature becomes tapped, draw a card. Discard a card.",
	"meltstrider_eulogist": "Whenever a creature you control with a +1/+1 counter on it dies, draw a card.",
	"metallic_rebuke": "Improvise\nCounter target spell unless its controller pays {3}.",
	"might_of_the_masses": "Target creature gets +1/+1 until end of turn for each creature you control.",
	"mightstones_animation": "Enchant artifact\nWhen this Aura enters, draw a card.\nEnchanted artifact is a creature in addition to its other types. Enchanted artifact has base power and toughness 4/4.",
	"migration_path": "Search your library for up to two basic land cards, put them onto the battlefield tapped, then shuffle.\nCycling {2}",
	"mild_mannered_librarian": "{3}{G}: This creature becomes a Werewolf. Put two +1/+1 counters on this creature. Draw a card. Activate only once each game.",
	"militia_bugler": "Vigilance\nWhen this creature enters, look at the top four cards of your library. You may reveal a creature "
		+ "card with power 2 or less from among them and put it into your hand. Put the rest on the bottom of your library in a "
		+ "random order.",
	"mind_flayer": "When this creature enters, gain control of target creature for as long as you control this creature.",
	"mind_stone": "{T}: Add {C}.\n{1}, {T}, Sacrifice this artifact: Draw a card.",
	"mires_grasp": "Enchant creature\nEnchanted creature gets -3/-3.",
	"mirrormade": "You may have this enchantment enter as a copy of any artifact or enchantment on the battlefield.",
	"mist_cloaked_herald": "This creature can't be blocked.",
	"molten_gatekeeper": "Whenever another creature you control enters, this creature deals 1 damage to each opponent.\nUnearth {R}",
	"molten_tributary": "This land enters tapped.\n{T}: Add {U}.\n{T}: Add {R}.",
	"moment_of_defiance": "Target creature gets +2/+1 and gains lifelink until end of turn. Draw a card.",
	"moment_of_valor": "Choose one —\n• Untap target creature. It gets +1/+0 and gains indestructible until end of turn.\n• Destroy target creature with power 4 or greater.",
	"monoist_circuit_feeder": "Flying\nWhen this creature enters, target creature you control gets +X/+0 until end of turn, where X is the number of artifacts you control. Target creature an opponent controls gets -0/-X until end of turn, where X is the number of artifacts you control.",
	"moonstone_eulogist": "Flying\nWhenever a creature an opponent controls dies, create a Blood token.\nWhenever you sacrifice an artifact, put a +1/+1 counter on this creature. You gain 1 life.",
	"most_decrepit_old_bird": "Flying\nThis creature gets +1/+1 as long as there are seven or more cards in your graveyard.",
	"mountain": "({T}: Add {R}.)",
	"murderous_rider": "Lifelink\nWhen this creature dies, put it on the bottom of its owner's library.",
	"myr_scrapling": "Sacrifice this creature: Put a +1/+1 counter on target creature.",
	"myrsmith": "Whenever you cast an artifact spell, you may pay {1}. If you do, create a 1/1 colorless Myr artifact creature token.",
	"mystic_monastery": "This land enters tapped.\n{T}: Add {U}, {R}, or {W}.",
	"neighborhood_guardian": "Whenever another creature you control with power 2 or less enters, target creature you control gets +1/+1 until end of turn.",
	"nephalia_smuggler": "{3}{U}, {T}: Exile another target creature you control. Return the exiled card to the battlefield under your control.",
	"network_disruptor": "Flying\nWhen this creature enters, tap target permanent.",
	"neutralize": "Counter target spell.\nCycling {2}",
	"niblis_of_frost": "Flying, prowess\nWhenever you cast an instant or sorcery spell, tap target creature an opponent controls. That creature doesn't untap during its controller's next untap step.",
	"nimble_thopterist": "When this creature enters, create a 1/1 colorless Thopter artifact creature token with flying.",
	"nimbus_naiad": "Bestow {4}{U}\nFlying\nEnchanted creature gets +2/+2. Enchanted creature has flying.",
	"nishoba_brawler": "Trample\nThis creature's power is equal to the number of basic land types among lands you control.",
	"no_one_left_behind": "This spell costs {3} less to cast if it targets a creature with mana value 3 or less.\nReturn target creature card from your graveyard to the battlefield.",
	"nomad_outpost": "This land enters tapped.\n{T}: Add {R}, {W}, or {B}.",
	"novice_inspector": "When this creature enters, create a Clue token.",
	"nyleas_presence": "Enchant land\nWhen this Aura enters, draw a card.\nEnchanted land is every basic land type in addition to its other types.",
	"nyxborn_rollicker": "Bestow {1}{R}\nEnchanted creature gets +1/+1.",
	"nyx_herald": "At the beginning of combat on your turn, target enchanted creature or enchantment creature you control gets +1/+1 and gains trample until end of turn.",
	"oblivion_ring": "When this enchantment enters, exile another target nonland permanent.\n"
		+ "When this enchantment leaves the battlefield, return the exiled card to the battlefield under its owner's control.",
	"obyras_attendants": "Flying",
	"odrics_outrider": "Whenever a creature you control dies, put a +1/+1 counter on target creature you control.",
	"ogre_battledriver": "Whenever another creature you control enters, that creature gets +2/+0 until end of turn. That creature gains haste until end of turn.",
	"oltec_matterweaver": "Whenever you cast a creature spell, choose one —\n"
		+ "• Create a 1/1 colorless Gnome artifact creature token.\n"
		+ "• Create a token that's a copy of target artifact token you control.",
	"omen_of_the_dead": "Flash\nWhen this enchantment enters, return target creature card from your graveyard to your hand.\n{2}{B}, Sacrifice this enchantment: Scry 2.",
	"omen_of_the_sea": "Flash\nWhen this enchantment enters, scry 2. Draw a card.\n{2}{U}, Sacrifice this enchantment: Scry 2.",
	"omen_of_the_sun": "Flash\nWhen this enchantment enters, create two 1/1 white Human Soldier creature tokens. You gain 2 life.\n{2}{W}, Sacrifice this enchantment: Scry 2.",
	"ominous_parcel": "{2}, {T}, Sacrifice this artifact: Search your library for a basic land card, reveal it, put it into your hand, then shuffle.\n"
		+ "{5}, {T}, Sacrifice this artifact: This artifact deals 4 damage to target creature.",
	"ondu_giant": "When this creature enters, you may search your library for a basic land card, put it onto the battlefield tapped, then shuffle.",
	"open_the_graves": "Whenever a nontoken creature you control dies, create a 2/2 black Zombie creature token.",
	"opulent_palace": "This land enters tapped.\n{T}: Add {B}, {G}, or {U}.",
	"orbital_plunge": "Orbital Plunge deals 6 damage to target creature. If excess damage was dealt this way, create a Lander token.",
	"orchard_strider": "When this creature enters, create two Food tokens.\nBasic landcycling {1}{G}",
	"oreplate_pangolin": "Whenever another artifact you control enters, you may pay {1}. If you do, put a +1/+1 counter on this creature.",
	"oreskos_explorer": "When this creature enters, search your library for up to X Plains cards, reveal them, put them into your hand, "
		+ "then shuffle, where X is the number of players who control more lands than you.",
	"ornery_kudu": "When this creature enters, put a -1/-1 counter on target creature you control.",
	"ornithopter": "Flying",
	"otherworldly_outburst": "Target creature gets +1/+0 until end of turn. When that creature dies this turn, create a 3/2 colorless Eldrazi Horror creature token.",
	"otterball_antics": "Create a 1/1 blue and red Otter creature token with prowess. If this spell was cast from anywhere other than your hand, put a +1/+1 counter on it.\n"
		+ "Flashback {3}{U}",
	"outflank": "Outflank deals damage to target attacking or blocking creature equal to the number of creatures you control.",
	"owlbear": "Trample\nWhen this creature enters, draw a card.",
	"pacification_array": "{2}, {T}: Tap target artifact or creature.",
	"pack_guardian": "Flash\nWhen this creature enters, you may discard a land card. If you do, create a 2/2 green Wolf creature token.",
	"pactdoll_terror": "Whenever this creature or another artifact you control enters, each opponent loses 1 life. You gain 1 life.",
	"panicked_altisaur": "Reach\n{T}: This creature deals 2 damage to each opponent.",
	"path_of_bravery": "As long as your life total is greater than or equal to your starting life total, each creature you control gets +1/+1.\n"
		+ "Whenever one or more creatures you control attack, you gain X life, where X is the number of attacking creatures.",
	"perimeter_patrol": "Whenever an artifact you control enters, this creature gets +1/+0 until end of turn.",
	"phalanx_tactics": "Target creature you control gets +2/+1 until end of turn. Each other creature you control gets +1/+1 until end of turn.",
	"phoenix_chick": "Flying, haste\nThis creature can't block.\n"
		+ "Whenever you attack with three or more creatures, you may pay {R}{R}. If you do, return this card from your graveyard to the battlefield tapped and attacking with a +1/+1 counter on it.",
	"phyrexian_arena": "At the beginning of your upkeep, draw a card. You lose 1 life.",
	"pirates_prize": "Draw two cards. Create a Treasure token.",
	"plains": "({T}: Add {W}.)",
	"planar_cleansing": "Destroy each nonland permanent.",
	"planar_incision": "Exile target artifact or creature. Return the exiled card to the battlefield under its owner's control with a +1/+1 counter on it.",
	"plated_onslaught": "Affinity for artifacts\nEach creature you control gets +2/+1 until end of turn.",
	"plundering_pirate": "When this creature enters, create a Treasure token.",
	"pointed_discussion": "Draw two cards. You lose 2 life. Create a Blood token.",
	"poisoners_apprentice": "When this creature enters, target creature an opponent controls gets -4/-4 until end of turn if you gained life this turn.",
	"poised_practitioner": "Whenever you cast your second spell each turn, put a +1/+1 counter on this creature. Scry 1.",
	"portable_hole": "When this artifact enters, exile target nonland permanent an opponent controls with mana value 2 or less until this artifact leaves the battlefield.",
	"powerstone_fracture": "As an additional cost to cast this spell, sacrifice an artifact or creature.\nDestroy target creature.",
	"prey_upon": "Target creature you control fights target creature you don't control.",
	"primal_might": "Target creature you control gets +X/+X until end of turn. It fights up to one target creature you don't control.",
	"prophetic_prism": "When this artifact enters, draw a card.\n{1}, {T}: Add one mana of any color.",
	"quirion_beastcaller": "Whenever you cast a creature spell, put a +1/+1 counter on this creature.\nWhen this creature dies, distribute X +1/+1 counters among any number of target creatures you control, where X is the number of +1/+1 counters on this creature.",
	"rabid_attack": "Any number of target creatures you control each get +1/+0 and gain \"When this creature dies, draw a card.\" until end of turn.",
	"rabid_gnaw": "Target creature you control gets +1/+0 until end of turn. It deals damage to target creature you don't control equal to its power.",
	"radiant_grove": "This land enters tapped.\n{T}: Add {G}.\n{T}: Add {W}.",
	"raise_dead": "Return target creature card from your graveyard to your hand.",
	"pride_sovereign": "This creature gets +X/+X, where X is the number of other Cats you control.\n{W}, {T}, Exert this creature: Create two 1/1 white Cat creature tokens with lifelink.",
	"prideful_parent": "Vigilance\nWhen this creature enters, create a 1/1 white Cat creature token.",
	"prodigal_sorcerer": "{T}: This creature deals 1 damage to any target.",
	"provisions_merchant": "When this creature enters, create a Food token.\nWhenever this creature attacks, you may sacrifice a Food. If you do, each attacking creature gets +1/+1 and gains trample until end of turn.",
	"prowling_felidar":"Vigilance\nWhenever a land you control enters, put a +1/+1 counter on this creature.",
	"raise_the_past": "Return all creature cards with mana value 2 or less from your graveyard to the battlefield.",
	"rally_the_ranks": "As this enchantment enters, choose a creature type.\nEach creature you control of the chosen type gets +1/+1.",
	"rapacious_dragon": "Flying\nWhen this creature enters, create two Treasure tokens.",
	"razzle_dazzler": "Whenever you cast your second spell each turn, put a +1/+1 counter on this creature. This creature gains \"This creature can't be blocked.\" until end of turn.",
	"relief_captain": "When this creature enters, put a +1/+1 counter on each of up to three other target creatures.",
	"replication_specialist": "Flying\nWhenever a nontoken artifact you control enters, you may pay {1}{U}. If you do, create a token that's a copy of that artifact.",
	"resistance_reunited": "Target creature gets +2/+2 until end of turn. "
		+ "Each equipped creature you control gains indestructible until end of turn.",
	"resolute_reinforcements": "Flash\nWhen this creature enters, create a 1/1 white Soldier creature token.",
	"riddlesmith": "Whenever you cast an artifact spell, you may draw a card. If you do, discard a card.",
	"righteous_blow": "Righteous Blow deals 2 damage to target attacking or blocking creature.",
	"rimrock_knight": "This creature can't block.",
	"rise_and_shine": "Target noncreature artifact you control becomes a 0/0 artifact creature. Put four +1/+1 counters on it.\nOverload {4}{U}{U}",
	"rise_of_the_ants": "Create two 3/3 green Insect creature tokens. You gain 2 life.\nFlashback {6}{G}{G}",
	"rousing_read": "Enchant creature\nWhen this Aura enters, draw two cards. Discard a card.\nEnchanted creature gets +1/+1. Enchanted creature has flying.",
	"roving_harper": "When this creature enters, draw a card.",
	"royal_treatment": "Target creature you control gains hexproof until end of turn. Create a Royal Role token attached to it.",
	"rust_harvester": "Menace\n{2}, {T}, Exile an artifact card from your graveyard: Put a +1/+1 counter on this creature. This creature deals damage to any target equal to this creature's power.",
	"sabertooth_mauler": "At the beginning of your end step, if a creature died this turn, put a +1/+1 counter on this creature. Untap this creature.",
	"sacred_peaks": "This land enters tapped.\n{T}: Add {R}.\n{T}: Add {W}.",
	"sage_of_the_skies": "When you cast this spell, if you've cast another spell this turn, copy this spell.\nFlying, lifelink",
	"salivating_gremlins": "Whenever an artifact you control enters, this creature gets +2/+0 and gains trample until end of turn.",
	"salt_road_packbeast": "Affinity for creatures\nWhen this creature enters, draw a card.",
	"samis_curiosity": "You gain 2 life. Create a Lander token.",
	"samite_healer": "{T}: Prevent the next 1 damage that would be dealt to any target this turn.",
	"sanctum_gargoyle": "Flying\nWhen this creature enters, you may return target artifact card from your graveyard to your hand.",
	"sandsteppe_citadel": "This land enters tapped.\n{T}: Add {W}, {B}, or {G}.",
	"sandsteppe_outcast": "When this creature enters, choose one —\n"
		+ "• Put a +1/+1 counter on this creature.\n"
		+ "• Create a 1/1 white Spirit creature token with flying.",
	"sanguine_evangelist": "Battle cry\n"
		+ "When this creature enters, create a 1/1 black Bat creature token with flying.\n"
		+ "When this creature dies, create a 1/1 black Bat creature token with flying.",
	"sanitarium_skeleton": "{2}{B}: Return this card from your graveyard to your hand.",
	"satyr_hoplite": "Whenever you cast a spell that targets this creature, put a +1/+1 counter on this creature.",
	"satyrs_cunning": "Create a 1/1 red Satyr creature token with \"This token can't block.\"\nEscape—{2}{R}, Exile two other cards from your graveyard",
	"savage_lands": "This land enters tapped.\n{T}: Add {B}, {R}, or {G}.",
	"savage_punch": "If you control a creature with power 4 or greater, target creature you control gets +2/+2 until end of turn. It fights target creature you don't control.",
	"savor": "Target creature gets -2/-2 until end of turn. Create a Food token.",
	"scion_of_the_swarm": "Flying\nWhenever you gain life, put a +1/+1 counter on this creature.",
	"scour_all_possibilities": "Scry 2. Draw a card.\nFlashback {4}{U}",
	"scrap_compactor": "{3}, {T}, Sacrifice this artifact: This artifact deals 3 damage to target creature.\n"
		+ "{6}, {T}, Sacrifice this artifact: Destroy target creature.",
	"scrollshift": "Exile up to one target artifact or creature or enchantment you control. Return the exiled card to the battlefield under its owner's control. Draw a card.",
	"scythe_leopard": "Whenever a land you control enters, this creature gets +1/+1 until end of turn.",
	"scythecat_cub": "Trample\nWhenever a land you control enters, put a +1/+1 counter on target creature you control. "
		+ "If this is the second time this ability has resolved this turn, double the number of +1/+1 counters on that creature instead.",
	"seam_rip": "When this enchantment enters, exile target nonland permanent an opponent controls with mana value 2 or less until this enchantment leaves the battlefield.",
	"sear": "Sear deals 4 damage to target creature.",
	"seaside_citadel": "This land enters tapped.\n{T}: Add {G}, {W}, or {U}.",
	"secrets_of_the_key": "Create a Clue token. If this spell was cast from a graveyard, create two Clue tokens instead.\n"
		+ "Flashback {3}{U}",
	"seed_of_hope": "Mill two cards. You may put a permanent card from among them into your hand. You gain 2 life.",
	"seedship_agrarian": "Whenever this creature becomes tapped, create a Lander token.\nWhenever a land you control enters, put a +1/+1 counter on this creature.",
	"seize_opportunity": "Choose one —\n• Exile the top two cards of your library. You may play them until the end of your next turn.\n• Up to two target creatures each get +2/+1 until end of turn.",
	"selfcraft_mechan": "When this creature enters, you may sacrifice an artifact. When you do, put a +1/+1 counter on target creature and draw a card.",
	"send_in_the_pest": "Each opponent discards a card. Create a 1/1 black and green Pest creature token with \"Whenever this token attacks, you gain 1 life.\"",
	"serra_angel": "Flying, vigilance",
	"servant_of_the_scale": "This creature enters with a +1/+1 counter on it.\nWhen this creature dies, put a +1/+1 counter on target creature you control for each +1/+1 counter on this creature.",
	"serra_redeemer": "Flying\nWhenever another creature you control with power 2 or less enters, put two +1/+1 counters on that creature.",
	"setessan_champion": "Whenever an enchantment you control enters, put a +1/+1 counter on this creature. Draw a card.",
	"settle_beyond_reality": "Choose one or both —\n• Exile target creature you don't control.\n• Exile target creature you control. Return the exiled card to the battlefield under its owner's control.",
	"shadowbeast_sighting": "Create a 4/4 green Beast creature token.\nFlashback {6}{G}",
	"shatter": "Destroy target artifact.",
	"shatter_the_oath": "Destroy target creature or enchantment. Create a Wicked Role token attached to up to one target creature you control.",
	"shimmer_dragon": "Flying\nThis creature has hexproof as long as you control four or more artifacts.\nTap two untapped artifacts you control: Draw a card.",
	"shivan_dragon": "Flying\n{R}: This creature gets +1/+0 until end of turn.",
	"shock": "Shock deals 2 damage to any target.",
	"shocking_sharpshooter": "Reach\nWhenever another creature you control enters, this creature deals 1 damage to target opponent.",
	"shore_up": "Target creature you control gets +1/+1 and gains hexproof until end of turn. Untap it.",
	"short_sword": "Equipped creature gets +1/+1.\nEquip {1}",
	"silent_departure": "Return target creature to its owner's hand.\nFlashback {4}{U}",
	"silkwrap": "When this enchantment enters, exile target creature with mana value 3 or less an opponent controls until this enchantment leaves the battlefield.",
	"simian_sling": "Equipped creature gets +1/+1.\nWhenever this creature or equipped creature becomes blocked, it deals 1 damage to defending player.\nReconfigure {2}",
	"sinister_monolith": "At the beginning of combat on your turn, each opponent loses 1 life. You gain 1 life.\n{T}, Pay 2 life, Sacrifice this artifact: Draw two cards. Activate only as a sorcery.",
	"sizzling_changeling": "Changeling\nWhen this creature dies, exile the top card of your library. You may play it until the end of your next turn.",
	"skyhunter_prowler": "Flying, vigilance",
	"skyknight_squire": "Whenever another creature you control enters, put a +1/+1 counter on this creature.\n"
		+ "As long as this creature has three or more +1/+1 counters on it, it has flying and is a Knight in addition to its other types.",
	"skymarch_bloodletter": "Flying\nWhen this creature enters, target opponent loses 1 life. You gain 1 life.",
	"slagdrill_scrapper": "{2}, {T}, Sacrifice another artifact or land: Draw a card.",
	"slash_of_light": "Slash of Light deals damage to target creature equal to the number of creatures you control plus the number of Equipment you control.",
	"sly_requisitioner": "Improvise\nWhenever a nontoken artifact you control is put into a graveyard from the battlefield, create a 1/1 colorless Servo artifact creature token.",
	"sneering_shadewriter": "Flying\nWhen this creature enters, each opponent loses 2 life. You gain 2 life.",
	"something_worth_saving": "Mill four cards. You may put a permanent card from among them into your hand. You gain 1 life.",
	"soul_read": "Choose one —\n• Counter target spell unless its controller pays {4}.\n• Draw two cards.",
	"soulblade_djinn": "Flying\nWhenever you cast a noncreature spell, each creature you control gets +1/+1 until end of turn.",
	"sparring_construct": "When this creature dies, put a +1/+1 counter on target creature you control.",
	"spinehorn_minotaur": "This creature has double strike as long as you've drawn two or more cards this turn.",
	"spirited_companion": "When this creature enters, draw a card.",
	"splitskin_doll": "When this creature enters, draw a card. Discard a card unless you control another creature with power 2 or less.",
	"sprouting_renewal": "Convoke\nChoose one —\n• Create a 2/2 white and green Elf Knight creature token with vigilance.\n• Destroy target artifact or enchantment.",
	"stab": "Target creature gets -2/-2 until end of turn.",
	"stand_up_for_yourself": "Destroy target creature with power 3 or greater.",
	"starport_security": "{3}{W}, {T}: Tap another target creature. This ability costs {2} less to activate if you control a creature with a +1/+1 counter on it.",
	"steppe_lynx": "Whenever a land you control enters, this creature gets +2/+2 until end of turn.",
	"stifle": "Counter target activated or triggered ability.",
	"stockpiling_celebrant": "When this creature enters, you may return another target nonland permanent you control to its owner's hand. If you do, scry 2.",
	"strangle": "Strangle deals 3 damage to target creature.",
	"strength_of_the_coalition": "Kicker {2}{W}\nTarget creature you control gets +2/+2 until end of turn. If it was kicked, put a +1/+1 counter on each creature you control.",
	"stroke_of_midnight": "Destroy target nonland permanent. Its controller creates a 1/1 white Human creature token.",
	"sunlit_marsh": "This land enters tapped.\n{T}: Add {W}.\n{T}: Add {B}.",
	"sunspear_shikari": "As long as this creature is equipped, it has first strike and lifelink.",
	"supply_drop": "Flash\nWhen this artifact enters, target creature you control gets +2/+2 until end of turn.\n{4}, {T}, Sacrifice this artifact: Draw a card.",
	"swamp": "({T}: Add {B}.)",
	"tail_swipe": "If you cast this spell during your main phase, target creature you control gets +1/+1 until end of turn. It fights target creature you don't control.",
	"taj_nar_swordsmith":"When this creature enters, you may pay {X}. If you do, search your library for an Equipment card with mana value X or less, put it onto the battlefield, then shuffle.",
	"take_up_the_shield": "Put a +1/+1 counter on target creature. It gains lifelink and indestructible until end of turn.",
	"tangled_islet": "This land enters tapped.\n{T}: Add {G}.\n{T}: Add {U}.",
	"teething_wurmlet": "This creature has deathtouch as long as you control three or more artifacts.\n"
		+ "Whenever an artifact you control enters, you gain 1 life. If this is the first time this ability has resolved this turn, put a +1/+1 counter on this creature.",
	"tempest_hart": "Trample\nWhenever you cast a spell with mana value 5 or greater, put a +1/+1 counter on this creature.",
	"temple_garden": "As this land enters, you may pay 2 life. If you don't, it enters tapped.\n{T}: Add {G}.\n{T}: Add {W}.",
	"terramorphic_expanse": "{T}, Sacrifice this land: Search your library for a basic land card, put it onto the battlefield tapped, then shuffle.",
	"territorial_scythecat":"Trample\nWhenever a land you control enters, put a +1/+1 counter on this creature.",
	"terror_of_mount_velus": "Flying, double strike\nWhen this creature enters, each creature you control gains double strike until end of turn.",
	"tethmos_high_priest": "Whenever you cast a spell that targets this creature, return target creature card with mana value 2 or less from your graveyard to the battlefield.",
	"terror": "Destroy target nonartifact, nonblack creature. It can't be regenerated.",
	"tezzerets_touch": "Enchant artifact\nEnchanted artifact is a creature in addition to its other types. Enchanted artifact has base power and toughness 5/5.\nWhen enchanted artifact is put into a graveyard, return that card to its owner's hand.",
	"thopter_mechanic": "Whenever you draw your second card each turn, put a +1/+1 counter on this creature.\nWhen this creature dies, create a 1/1 colorless Thopter artifact creature token with flying.",
	"thorin_mountain_king": "Trample\nWhen this creature enters, attach any number of target Equipment you control to target creature you control. When one or more Equipment become attached to that creature this way, that creature deals damage to up to one target creature equal to its power.",
	"thornfist_striker": "Ward {1}\nAs long as you gained life this turn, each creature you control gets +1/+0 and has trample.",
	"thoughtcast": "Affinity for artifacts\nDraw two cards.",
	"thraben_inspector": "When this creature enters, create a Clue token.",
	"thragtusk": "When this creature enters, you gain 5 life.\nWhen this creature leaves the battlefield, create a 3/3 green Beast creature token.",
	"thraxodemon": "{3}, {T}, Sacrifice another creature or artifact: Draw a card.",
	"threadbind_clique": "Flying",
	"time_walk": "Take an extra turn after this one.",
	"timetwister": "Each player shuffles their hand and graveyard into their library. Each player draws seven cards.",
	"tinkers_tote": "When this artifact enters, create two 1/1 colorless Gnome artifact creature tokens.\n{W}, Sacrifice this artifact: You gain 3 life.",
	"titanic_brawl": "This spell costs {1} less to cast if it targets a creature you control with a +1/+1 counter on it.\n"
		+ "Target creature you control fights target creature you don't control.",
	"tocasias_welcome": "Whenever one or more creatures you control with mana value 3 or less enter, draw a card. "
		+ "This ability triggers only once each turn.",
	"tome_blast": "Tome Blast deals 2 damage to any target.\nFlashback {4}{R}",
	"topiary_panther": "Trample\nBasic landcycling {1}{G}",
	"tormentors_helm": "Equipped creature gets +1/+1.\nWhenever equipped creature becomes blocked, it deals 1 damage to defending player.\nEquip {1}",
	"tough_cookie": "When this creature enters, create a Food token.\n"
		+ "{2}{G}: Target noncreature artifact you control becomes a 4/4 artifact creature until end of turn.\n"
		+ "{2}, {T}, Sacrifice this creature: You gain 3 life.",
	"towashi_songshaper": "Whenever another artifact you control enters, this creature gets +1/+0 until end of turn.",
	"tragic_banshee": "When this creature enters, target creature an opponent controls gets -1/-1 until end of turn. If a creature died this turn, that creature gets -13/-13 until end of turn instead.",
	"trail_of_crumbs": "When this enchantment enters, create a Food token.\n"
		+ "Whenever you sacrifice a Food, you may pay {1}. If you do, look at the top two cards of your library. "
		+ "You may reveal a permanent card from among them and put it into your hand. "
		+ "Put the rest on the bottom of your library in any order.",
	"trail_of_evidence": "Whenever you cast an instant or sorcery spell, create a Clue token.",
	"traumatic_visions": "Counter target spell.\nBasic landcycling {1}{U}",
	"traveling_minister": "{T}: Target creature gets +1/+0 until end of turn. You gain 1 life. Activate only as a sorcery.",
	"treasure_dredger": "{1}, {T}, Pay 1 life: Create a Treasure token.",
	"tromp_the_domains": "Each creature you control gains trample until end of turn. Each creature you control gets +X/+X until end of turn, where X is the number of basic land types among lands you control.",
	"tunnel_surveyor": "When this creature enters, create a 1/1 white Glimmer enchantment creature token.",
	"twinshot_sniper": "Reach\nWhen this creature enters, this creature deals 2 damage to any target.\n{1}{R}, Discard this card: This creature deals 2 damage to any target.",
	"two_handed_axe": "Whenever equipped creature attacks, equipped creature gets +X/+0 until end of turn, where X is equipped creature's power.\nEquip {1}{R}",
	"two_headed_hunter": "Menace",
	"ulvenwald_mysteries": "Whenever a nontoken creature you control dies, create a Clue token.\nWhenever you sacrifice a Clue, create a 1/1 white Human Soldier creature token.",
	"unable_to_scream": "Enchant creature\n"
		+ "Enchanted creature loses all abilities. Enchanted creature is an artifact creature in addition to its other types. "
		+ "Enchanted creature is a Toy in addition to its other types. Enchanted creature has base power and toughness 0/2.",
	"undergrowth_leopard": "Vigilance\n{1}, Sacrifice this creature: Destroy target artifact or enchantment.",
	"unearth": "Return target creature card with mana value 3 or less from your graveyard to the battlefield.\nCycling {2}",
	"unflinching_hortimancer": "Ward {1}\nWhenever you gain life, put a +1/+1 counter on this creature.",
	"universal_automaton": "Changeling",
	"unsummon": "Return target creature to its owner's hand.",
	"uthden_troll": "{R}: Regenerate this creature.",
	"valor_in_akros": "Whenever a creature you control enters, each creature you control gets +1/+1 until end of turn.",
	"vanguard_of_brimaz": "Vigilance\nWhenever you cast a spell that targets this creature, create a 1/1 white Cat Soldier creature token with vigilance.",
	"viridian_claw": "Equipped creature gets +1/+0. Equipped creature has first strike.\nEquip {1}",
	"virus_beetle": "When this creature enters, each opponent discards a card.",
	"voltage_surge": "As an additional cost to cast this spell, you may sacrifice an artifact.\nVoltage Surge deals 2 damage to target creature. If this spell's additional cost was paid, Voltage Surge deals 4 damage to that creature instead.",
	"voracious_wurm": "This creature enters with X +1/+1 counters on it, where X is the amount of life you've gained this turn.",
	"voyaging_satyr": "{T}: Untap target land.",
	"wall_of_stone": "Defender",
	"war_effort": "Each creature you control gets +1/+0.\nWhenever one or more creatures you control attack, create a 1/1 red Warrior creature token that's tapped and attacking. Sacrifice it at the beginning of the next end step.",
	"warbriar_blessing": "Enchant creature you control\nWhen this Aura enters, enchanted creature fights up to one target creature you don't control.\nEnchanted creature gets +0/+2.",
	"warehouse_tabby": "Whenever an enchantment you control is put into a graveyard from the battlefield, create a 1/1 black Rat creature token with \"This token can't block.\"\n{1}{B}: This creature gains deathtouch until end of turn.",
	"warkite_marauder": "Flying\nWhenever this creature attacks, target creature an opponent controls loses all abilities until end of turn. It has base power and toughness 0/1 until end of turn.",
	"wary_thespian": "When this creature enters, surveil 1.\nWhen this creature dies, surveil 1.",
	"wavebreak_hippocamp": "Whenever you cast your first spell each turn during an opponent's turn, draw a card.",
	"waterwind_scout": "Flying\nWhen this creature enters, create a Map token.",
	"wayspeaker_bodyguard": "When this creature enters, return target nonland permanent card with mana value 2 or less from your graveyard to your hand.\n"
		+ "Whenever you cast your second spell each turn, tap target creature an opponent controls.",
	"weaponize_the_monsters": "{2}, Sacrifice a creature: This enchantment deals 2 damage to any target.",
	"weldfast_engineer": "At the beginning of combat on your turn, target artifact creature you control gets +2/+0 until end of turn.",
	"werebear": "{T}: Add {G}.\nThis creature gets +3/+3 as long as there are seven or more cards in your graveyard.",
	"whisper_squad": "{1}{B}: Search your library for a card originally named Whisper Squad, put it onto the battlefield tapped, then shuffle.",
	"whispering_wizard": "Whenever you cast a noncreature spell, create a 1/1 white Spirit creature token with flying. This ability triggers only once each turn.",
	"white_knight": "First strike\nProtection from black",
	"whitemane_lion": "Flash\nWhen this creature enters, return a creature you control to its owner's hand.",
	"wicked_visitor": "Whenever an enchantment you control is put into a graveyard from the battlefield, each opponent loses 1 life.",
	"wicked_wolf": "When this creature enters, this creature fights up to one target creature you don't control.\n"
		+ "Sacrifice a Food: Put a +1/+1 counter on this creature. This creature gains indestructible until end of turn. Tap this creature.",
	"wild_hunger": "Target creature gets +3/+1 and gains trample until end of turn.\nFlashback {3}{R}",
	"wildborn_preserver": "Flash, reach\nWhenever another non-Human creature you control enters, you may pay {X}. When you do, put X +1/+1 counters on this creature.",
	"wildwood_scourge": "This creature enters with X +1/+1 counters on it.\n"
		+ "Whenever one or more +1/+1 counters are put on another non-Hydra creature you control, put a +1/+1 counter on this creature.",
	"wingblade_disciple": "Flying\nWhenever you cast your second spell each turn, create a 1/1 white Bird creature token with flying.",
	"wingmate_roc": "Flying\nWhen this creature enters, if you attacked this turn, create a 3/4 white Bird creature token with flying.\nWhenever this creature attacks, you gain X life, where X is the number of attacking creatures.",
	"witching_well": "When this artifact enters, scry 2.\n{3}{U}, Sacrifice this artifact: Draw two cards.",
	"witchs_cauldron": "{1}{B}, {T}, Sacrifice a creature: You gain 1 life. Draw a card.",
	"witchs_mark": "You may discard a card. If you do, draw two cards. Create a Wicked Role token attached to up to one target creature you control.",
	"withering_torment": "Destroy target creature or enchantment. You lose 2 life.",
	"witness_protection": "Enchant creature\n"
		+ "Enchanted creature loses all abilities and is a white and green Citizen creature with base power and toughness 1/1 named Legitimate Businessperson.",
	"witty_roastmaster": "Whenever another creature you control enters, this creature deals 1 damage to each opponent.",
	"wolfriders_saddle": "When this artifact enters, create a 2/2 green Wolf creature token. Attach this artifact to it.\nEquipped creature gets +1/+1. Equipped creature can't be blocked by more than one creature.\nEquip {3}",
	"wood_elves": "When this creature enters, search your library for a Forest card, put it onto the battlefield, then shuffle.",
	"wooded_ridgeline": "This land enters tapped.\n{T}: Add {R}.\n{T}: Add {G}.",
	"world_weary": "Enchant creature\nEnchanted creature gets -4/-4.\nBasic landcycling {1}{B}",
	"wrecking_gecko": "Ward {2}\n{6}{G}{G}: This creature gets +4/+4 and gains trample until end of turn.",
	"yotian_dissident": "Whenever an artifact you control enters, put a +1/+1 counter on target creature you control.",
	"youthful_knight": "First strike",
	"zahid_djinn_of_the_lamp": "You may pay {3}{U} and tap an untapped artifact you control rather than pay this spell's mana cost.\nFlying",
	"zar_ojanen_scion_of_efrava": "Whenever this creature becomes tapped, put a +1/+1 counter on each creature you control with toughness less than the number of basic land types among lands you control.",
	"zendikars_roil": "Whenever a land you control enters, create a 2/2 green Elemental creature token.",
}

## Each authored Adventurer card's Adventure (engine ADR 0078), as its half reads: the same
## review as PRINTED's.
const PRINTED_ADVENTURES: Dictionary[String, String] = {
	"animating_faerie": "Target noncreature artifact you control becomes a 0/0 artifact creature. Put four +1/+1 counters on it.",
	"ardenvale_tactician": "Tap up to two target creatures.",
	"beanstalk_wurm": "You may play an additional land this turn.",
	"belunas_gatekeeper": "Return target creature you don't control with mana value 3 or less to its owner's hand.",
	"bonecrusher_giant": "Damage can't be prevented this turn. Stomp deals 2 damage to any target.",
	"callous_sell_sword": "Target creature you control deals damage to any other target equal to its power. Sacrifice it.",
	"cheeky_house_mouse": "Target creature you control gets +1/+1 and gains \"This creature can't be blocked by creatures with power 3 or greater.\" until end of turn.",
	"conceited_witch": "Create a Wicked Role token attached to target creature you control.",
	"faerie_guidemother": "Target creature gets +2/+1 and gains flying until end of turn.",
	"fell_horseman": "Return target creature card from your graveyard to your hand.",
	"ferocious_werefox": "Create a Monster Role token attached to target creature you control.",
	"foulmire_knight": "Draw a card. You lose 1 life.",
	"frolicking_familiar": "Blow Off Steam deals 1 damage to any target.",
	"galvanic_giant": "Draw four cards. Discard two cards.",
	"ghost_lantern": "Return target creature card from your graveyard to your hand.",
	"gingerbread_hunter": "Target creature gets -2/-2 until end of turn.",
	"grabby_giant": "Create a Treasure token.",
	"hollow_scavenger": "Create a Food token.",
	"hypnotic_sprite": "Counter target spell with mana value 3 or less.",
	"intrepid_trufflesnout": "Target creature gets +2/+2 until end of turn.",
	"minecart_daredevil": "Target creature gets +2/+1 until end of turn.",
	"most_decrepit_old_bird": "Mill four cards. Put an instant or sorcery card from among them into your hand.",
	"murderous_rider": "Destroy target creature. You lose 2 life.",
	"obyras_attendants": "Target creature gets -4/-0 until end of turn.",
	"rimrock_knight": "Target creature gets +2/+0 until end of turn.",
	"shrouded_shepherd": "Each creature an opponent controls gets -1/-1 until end of turn.",
	"spellscorn_coven": "Return target spell to its owner's hand.",
	"tempest_hart": "Draw two cards. Discard two cards.",
	"threadbind_clique": "Destroy target tapped creature.",
	"two_handed_axe": "Target creature you control gains double strike until end of turn.",
	"two_headed_hunter": "Target creature gains double strike until end of turn.",
}

## Each authored instant and sorcery with a target, as it reads with every "target" changed
## to "each" by an OverloadModification (CR 702.96b): the same review as PRINTED's.
const OVERLOADED: Dictionary[String, String] = {
	"ancestral_recall": "Each player draws three cards.",
	"artillery_blast": "Artillery Blast deals damage to each tapped creature equal to 1 plus the number of basic land types among lands you control.",
	"battlegrowth": "Put a +1/+1 counter on each creature.",
	"bushwhack": "Choose one —\n• Search your library for a basic land card, reveal it, put it into your hand, then shuffle.\n• Each creature you control fights each creature you don't control.",
	"coordinated_maneuver": "Choose one —\n• Coordinated Maneuver deals damage to each creature equal to the number of creatures you control.\n• Destroy each enchantment.",
	"counterspell": "Counter each other spell.",
	"daydream": "Exile each creature you control. Return the exiled cards to the battlefield under their owners' control with a +1/+1 counter on each of them.\nFlashback {2}{W}",
	"deep_analysis": "Each player draws two cards.\nFlashback—{1}{U}, Pay 3 life",
	"defiant_strike": "Each creature gets +1/+0 until end of turn. Draw a card.",
	"destroy_evil": "Choose one —\n• Destroy each creature with toughness 4 or greater.\n• Destroy each enchantment.",
	"forked_bolt": "Forked Bolt deals 2 damage to each creature and each player.",
	"gaeas_might": "Each creature gets +X/+X until end of turn, where X is the number of basic land types among lands you control.",
	"giant_growth": "Each creature gets +3/+3 until end of turn.",
	"gideons_reproach": "Gideon's Reproach deals 4 damage to each attacking or blocking creature.",
	"gird_for_battle": "Put a +1/+1 counter on each creature.",
	"helping_hand": "Return each creature card with mana value 3 or less from your graveyard to the battlefield tapped.",
	"honor": "Put a +1/+1 counter on each creature. Draw a card.",
	"instill_infection": "Put a -1/-1 counter on each creature. Draw a card.",
	"lay_down_arms": "Exile each creature with mana value less than or equal to the number of Plains you control. For each of those creatures, its controller gains 3 life.",
	"lightning_bolt": "Lightning Bolt deals 3 damage to each creature and each player.",
	"monstrous_onslaught": "Monstrous Onslaught deals X damage to each creature, where X is the greatest power among creatures you control as you cast this spell.",
	"lightshield_parry": "Each creature gets +2/+2 until end of turn.\nCycling {2}",
	"outflank": "Outflank deals damage to each attacking or blocking creature equal to the number of creatures you control.",
	"raise_dead": "Return each creature card from your graveyard to your hand.",
	"resistance_reunited": "Each creature gets +2/+2 until end of turn. Each equipped creature you control gains indestructible until end of turn.",
	"shatter": "Destroy each artifact.",
	"slash_of_light": "Slash of Light deals damage to each creature equal to the number of creatures you control plus the number of Equipment you control.",
	"stifle": "Counter each activated or triggered ability.",
	"storm_the_seedcore": "Put four +1/+1 counters on each creature you control. Each creature you control gains vigilance and trample until end of turn.",
	"terror": "Destroy each nonartifact, nonblack creature. They can't be regenerated.",
}


func test_each_authored_card_prints_its_oracle_wording() -> void:
	for file_name: String in PRINTED:
		assert_eq(_look(file_name).rules_text, PRINTED[file_name], file_name)
	for file_name: String in PRINTED_ADVENTURES:
		assert_eq(_look(file_name).adventure.rules_text, PRINTED_ADVENTURES[file_name], file_name)


func test_each_authored_spell_with_a_target_reads_each_once_overloaded() -> void:
	for file_name: String in OVERLOADED:
		var definition: MmCardDefinition = null
		for set_name: String in DirAccess.get_directories_at(SETS_ROOT):
			var path: String = "%s/%s/%s.card" % [SETS_ROOT, set_name, file_name]
			if ResourceLoader.exists(path):
				definition = load(path) as MmCardDefinition
		assert_eq(_text(Scenario.overloaded(definition)), OVERLOADED[file_name], file_name)


func test_each_half_of_reconfigure_has_its_own_option_row() -> void:
	var halves: Array[MmAbility] = Scenario.reconfigure(Scenario.mana_cost(2))

	assert_eq(AbilityText.option_of(halves[0], "this permanent"), "Reconfigure {2}: attach")
	assert_eq(AbilityText.option_of(halves[1], "this permanent"), "Reconfigure {2}: unattach")
	assert_eq(AbilityText.option_of(Scenario.equip(Scenario.mana_cost(1)), "this artifact"), "Equip {1}",
		"Anything else reads as it is printed.")


func test_an_aura_prints_enchant_calls_itself_this_aura_and_names_what_it_enchants() -> void:
	# Nylea's Presence's first two lines, and "enchanted land" (CR 303.4, 702.5).
	var drawing: TriggeredAbility = Scenario.triggered(Scenario.enters(IsSourceFilter.new()), [Scenario.draw_cards(1, Scenario.you())])
	var swamp: ContinuousStaticAbility = Scenario.continuous_static([Scenario.add_subtypes(["Swamp"], Scenario.attached())])
	var aura: MmCardDefinition = Scenario.aura("Presence", null, [drawing, swamp])

	assert_eq(AbilityText.of_card(aura.abilities, aura.card_types, aura.supertypes, aura.name),
		"Enchant land\nWhen this Aura enters, draw a card.\nEnchanted land is a Swamp in addition to its other types.")
	assert_eq(AbilityText.self_noun(aura.card_types, aura.name, aura.abilities), "this Aura")
	assert_true(AbilityText.is_keyword(aura.abilities[0]))
	var on_creature: MmCardDefinition = Scenario.aura("Might", Scenario.of_type(CardType.CREATURE),
		[Scenario.continuous_static([Scenario.modify_pt(2, 2, Scenario.attached())])])
	assert_eq(AbilityText.of_card(on_creature.abilities, on_creature.card_types, on_creature.supertypes, on_creature.name),
		"Enchant creature\nEnchanted creature gets +2/+2.")
	assert_eq(AbilityText.of_ability(Scenario.sword("Sword").abilities[0], "this artifact"), "Equipped creature gets +1/+1.",
		"An Equipment's is still \"equipped creature\".")


func test_what_each_half_of_reconfigure_does() -> void:
	var halves: Array[MmAbility] = Scenario.reconfigure(Scenario.mana_cost(2))

	assert_eq(AbilityText.effect_of(halves[0], "this permanent"), "Attach this permanent to another target creature you control.")
	assert_eq(AbilityText.effect_of(halves[1], "this permanent"), "Unattach this permanent.")


func test_a_permanent_card_is_a_noun() -> void:
	var requirement: TargetRequirement = Scenario.target_graveyard_card(Scenario.permanent_card())
	var spell: SpellAbility = SpellAbility.new()
	spell.targets = [requirement]
	spell.effects = [Scenario.exile(Scenario.targeted(0))]

	assert_eq(AbilityText.of_ability(spell, "Spell"), "Exile target permanent card from a graveyard.")


func test_something_it_has_no_words_for_is_marked_as_a_fallback() -> void:
	var odd: SpellAbility = SpellAbility.new()
	odd.effects = [MmEffect.new()]

	var text: String = AbilityText.of_ability(odd, "Oddity")

	assert_true(AbilityText.has_fallback(text))
	assert_false(AbilityText.has_fallback("Destroy target artifact."))


func test_a_view_of_a_card_in_an_encounter_prints_the_same_text_as_the_printed_card() -> void:
	var definition: MmCardDefinition = load(CONTENT_ROOT + "/prodigal_sorcerer.card") as MmCardDefinition
	var engine: MmEngine = MmEngine.start(Scenario.setup_with(Scenario.copies(definition, 40), Scenario.copies(definition, 40)))
	Scenario.keep_all(engine)

	var held: MmObjectView = engine.view_for(engine.hero()).hand[0]

	assert_eq(CardLook.of_view(held).rules_text, PRINTED["prodigal_sorcerer"])


func test_what_an_ability_does_leaves_out_its_cost() -> void:
	var sorcerer: MmAbility = (load(CONTENT_ROOT + "/prodigal_sorcerer.card") as MmCardDefinition).abilities[0]

	assert_eq(AbilityText.of_ability(sorcerer, "this creature"), "{T}: This creature deals 1 damage to any target.")
	assert_eq(AbilityText.effect_of(sorcerer, "this creature"), "This creature deals 1 damage to any target.")


func test_what_a_triggered_ability_does_leaves_out_its_trigger_and_condition() -> void:
	var mine: MmAbility = (load(CONTENT_ROOT + "/howling_mine.card") as MmCardDefinition).abilities[0]

	assert_eq(AbilityText.effect_of(mine, "this artifact"), "That player draws a card.")


func test_what_a_spell_does_is_its_whole_text() -> void:
	var bolt: MmAbility = (load(CONTENT_ROOT + "/lightning_bolt.card") as MmCardDefinition).abilities[0]

	assert_eq(AbilityText.effect_of(bolt, "Lightning Bolt"), "Lightning Bolt deals 3 damage to any target.")


func test_a_mode_is_worded_alone_and_is_what_a_modal_spell_does_once_it_is_chosen() -> void:
	var spell: SpellAbility = Scenario.free_charm("Charm").abilities[0] as SpellAbility

	assert_eq(AbilityText.mode_text(spell, 1, "Charm"), "Destroy target enchantment.")
	assert_eq(AbilityText.effect_of(spell, "Charm", 0), "Charm deals 2 damage to target creature.")
	assert_true(AbilityText.effect_of(spell, "Charm").begins_with("Choose one —"), "Before a mode is chosen, every mode.")


func test_a_modal_triggered_ability_on_the_stack_says_only_its_chosen_mode() -> void:
	var retreat: MmAbility = Scenario.free_retreat("Retreat", Scenario.at_step(MmTurn.Step.UPKEEP, Whose.YOU)).abilities[0]

	assert_eq(AbilityText.mode_text(retreat, 0, "this enchantment"), "Create a 2/2 white Cat Beast creature token.")
	assert_eq(AbilityText.effect_of(retreat, "this enchantment", 1),
		"Put a +1/+1 counter on each creature you control. Each creature you control gains vigilance until end of turn.")
	assert_eq(AbilityText.effect_of(retreat, "this enchantment"), "Choose one —\n"
		+ "• Create a 2/2 white Cat Beast creature token.\n"
		+ "• Put a +1/+1 counter on each creature you control. Each creature you control gains vigilance until end of turn.",
		"Before its mode is chosen, every mode and no trigger.")


func test_a_tokens_keyword_is_worded_after_with() -> void:
	var cat_soldier: MmCardDefinition = load("res://content/tokens/cat_soldier_1_1_white_vigilance.card") as MmCardDefinition
	var maker: MmCardDefinition = Scenario.free_tokens("Maker", cat_soldier, 2)

	var text: String = AbilityText.of_card(maker.abilities, maker.card_types, maker.supertypes, "Maker")

	assert_eq(text, "Create two 1/1 white Cat Soldier creature tokens with vigilance.")


func test_a_token_put_onto_the_battlefield_blocking_is_worded_after_its_keywords() -> void:
	# Brimaz, King of Oreskos's second ability, with "this creature" for its name (ADR 0023).
	var cat_soldier: MmCardDefinition = load("res://content/tokens/cat_soldier_1_1_white_vigilance.card") as MmCardDefinition
	var king: MmCardDefinition = Scenario.blocking_brimaz(cat_soldier)
	var litter: Array[MmEffect] = [Scenario.blocking_tokens(Scenario.cat(), 2)]
	var foliage: MmCardDefinition = Scenario.free_foliage()

	var one: String = AbilityText.of_card(king.abilities, king.card_types, king.supertypes, "Brimaz")
	var two: String = AbilityText.of_ability(Scenario.triggered(Scenario.blocks_a_creature(), litter), "this creature")
	var targeted: String = AbilityText.of_card(foliage.abilities, foliage.card_types, foliage.supertypes, "Foliage")

	assert_eq(one, "Whenever this creature blocks a creature, create a 1/1 white Cat Soldier creature token with vigilance that's blocking that creature.")
	assert_eq(two, "Whenever this creature blocks a creature, create two 1/1 white Cat creature tokens that are blocking that creature.")
	assert_eq(targeted, "Create a 1/1 white Cat creature token that's blocking target attacking creature.")


func test_a_tokens_keywords_are_listed_as_oracle_lists_them() -> void:
	var angel: MmCardDefinition = MmCardDefinition.new()
	angel.name = "Angel Token"
	angel.card_types = [MmCardTypes.CardType.CREATURE]
	angel.subtypes = ["Angel"]
	angel.color_indicator = [MmCardTypes.CardColor.WHITE]
	angel.power = 4
	angel.toughness = 4
	angel.abilities = [FlyingAbility.new(), VigilanceAbility.new()]
	var two: MmCardDefinition = Scenario.free_tokens("Two", angel)
	var three_angel: MmCardDefinition = angel.duplicate()
	three_angel.abilities = [FlyingAbility.new(), FirstStrikeAbility.new(), LifelinkAbility.new()]
	var three: MmCardDefinition = Scenario.free_tokens("Three", three_angel)

	assert_eq(AbilityText.of_card(two.abilities, two.card_types, two.supertypes, "Two"),
		"Create a 4/4 white Angel creature token with flying and vigilance.")
	assert_eq(AbilityText.of_card(three.abilities, three.card_types, three.supertypes, "Three"),
		"Create a 4/4 white Angel creature token with flying, first strike, and lifelink.")


func test_a_treasure_prints_as_cr_111_10a_words_it() -> void:
	var treasure: MmCardDefinition = load(TREASURE) as MmCardDefinition

	var text: String = AbilityText.of_card(treasure.abilities, treasure.card_types, treasure.supertypes, treasure.name)

	assert_eq(text, "{T}, Sacrifice this token: Add one mana of any color.")
	assert_eq(CardLook.of_definition(treasure).rules_text, text, "As its face prints it.")


func test_a_clue_prints_as_cr_111_10f_words_it_and_is_created_by_its_name() -> void:
	var clue: MmCardDefinition = load(CLUE) as MmCardDefinition
	var inspector: MmCardDefinition = Scenario.creature("Inspector", 1, 2,
		[Scenario.triggered(Scenario.enters(IsSourceFilter.new()), [Scenario.create_tokens(clue)])])

	assert_eq(AbilityText.of_card(clue.abilities, clue.card_types, clue.supertypes, clue.name),
		"{2}, Sacrifice this token: Draw a card.")
	assert_eq(AbilityText.of_card(inspector.abilities, inspector.card_types, inspector.supertypes, "Inspector"),
		"When this creature enters, create a Clue token.", "Investigate's meaning (CR 701.16a).")


func test_mana_of_one_of_some_colors_is_worded_as_oracle_words_it() -> void:
	var three: ActivatedAbility = Scenario.activated(null, [TapCost.new()],
		[Scenario.one_of_colors([MmMana.Type.GREEN, MmMana.Type.BLUE, MmMana.Type.RED])])
	var two: ActivatedAbility = Scenario.activated(null, [TapCost.new()],
		[Scenario.one_of_colors([MmMana.Type.WHITE, MmMana.Type.BLUE])])

	assert_eq(AbilityText.of_ability(three, "this land"), "{T}: Add {G}, {U}, or {R}.", "In the order printed.")
	assert_eq(AbilityText.of_ability(two, "this land"), "{T}: Add {W} or {U}.")
	assert_eq(AbilityText.option_of(three, "this land", MmMana.Type.BLUE), "{T}: Add {U}.", "ADR 0072.")


func test_an_option_row_says_which_color_its_activation_adds() -> void:
	# ADR 0072: each color is an action of its own, and its Option Menu row says which.
	var treasure: MmCardDefinition = load(TREASURE) as MmCardDefinition
	var ability: MmAbility = treasure.abilities[0]
	var noun: String = AbilityText.self_noun(treasure.card_types, treasure.name, treasure.abilities)

	assert_eq(AbilityText.option_of(ability, noun, MmMana.Type.WHITE), "{T}, Sacrifice this token: Add {W}.")
	assert_eq(AbilityText.option_of(ability, noun, MmMana.Type.GREEN), "{T}, Sacrifice this token: Add {G}.")
	assert_eq(AbilityText.option_of(ability, noun), "{T}, Sacrifice this token: Add one mana of any color.",
		"With no color chosen, as printed.")
	assert_eq(AbilityText.option_of(Scenario.tap_for_mana(MmMana.Type.RED, 1), "this land", MmMana.Type.WHITE),
		"{T}: Add {R}.", "A color chosen changes only mana of any color.")


func test_a_mode_with_a_counted_amount_says_what_x_is() -> void:
	var count: CountValue = CountValue.new()
	count.selection = Scenario.each(Scenario.all_of([Scenario.of_type(MmCardTypes.CardType.CREATURE), _yours()]))
	var damage: DealDamageEffect = Scenario.deal_damage(0, Scenario.targeted(0))
	damage.amount = count
	var spell: SpellAbility = Scenario.free_modal("Maneuver", [
		Scenario.ability_mode([Scenario.target(Scenario.of_type(MmCardTypes.CardType.CREATURE))], [damage]),
		Scenario.ability_mode([Scenario.target(Scenario.of_type(MmCardTypes.CardType.ENCHANTMENT))],
			[Scenario.destroy(Scenario.targeted(0))]),
	]).abilities[0] as SpellAbility

	assert_eq(AbilityText.mode_text(spell, 0, "Maneuver"),
		"Maneuver deals damage to target creature equal to the number of creatures you control.")


func test_a_summed_amount_reads_each_addend_joined_by_plus() -> void:
	var slash: MmCardDefinition = Scenario.free_slash("Slash")

	assert_eq(AbilityText.of_card(slash.abilities, slash.card_types, slash.supertypes, "Slash"),
		"Slash deals damage to target creature equal to the number of creatures you control"
		+ " plus the number of Equipment you control.")


func test_a_sum_of_three_reads_plus_between_each() -> void:
	var damage: DealDamageEffect = Scenario.deal_damage(0, Scenario.targeted(0))
	damage.amount = Scenario.sum([Scenario.count_yours(Scenario.of_type(CardType.CREATURE)),
		Scenario.count_yours(Scenario.of_type(CardType.LAND)), Scenario.constant(1)])
	var spell: MmCardDefinition = Scenario.instant("Sum", Scenario.mana_cost(0), [Scenario.any_target()], [damage])

	assert_eq(AbilityText.of_card(spell.abilities, spell.card_types, spell.supertypes, "Sum"),
		"Sum deals damage to any target equal to the number of creatures you control"
		+ " plus the number of lands you control plus 1.")


func test_a_toughness_defined_alone_leaves_the_power_unsaid() -> void:
	var defining: CharacteristicDefiningAbility = CharacteristicDefiningAbility.new()
	defining.toughness = Scenario.domain()
	var sprawler: MmCardDefinition = Scenario.creature("Sprawler", 1, 0, [defining])

	assert_eq(AbilityText.of_card(sprawler.abilities, sprawler.card_types, sprawler.supertypes, "Sprawler"),
		"This creature's toughness is equal to the number of basic land types among lands you control.")


func test_a_free_ability_costs_zero() -> void:
	var ability: ActivatedAbility = ActivatedAbility.new()
	ability.effects = [Scenario.gain_life(1, Scenario.you())]

	assert_eq(AbilityText.of_ability(ability, "this creature"), "{0}: You gain 1 life.")


func test_the_trigger_kinds_are_worded() -> void:
	var gain: Array[MmEffect] = [Scenario.gain_life(1, Scenario.you())]
	var creature: MmFilter = Scenario.of_type(CardType.CREATURE)
	var expected: Dictionary[String, MmTrigger] = {
		"At the beginning of each opponent's upkeep, you gain 1 life.": Scenario.at_step(MmTurn.Step.UPKEEP, Whose.OPPONENT),
		"At the beginning of your end step, you gain 1 life.": Scenario.at_step(MmTurn.Step.END, Whose.YOU),
		"When this creature enters, you gain 1 life.": Scenario.enters(IsSourceFilter.new()),
		"Whenever a creature you control enters, you gain 1 life.": Scenario.enters(creature, Whose.YOU),
		"Whenever another creature you control enters, you gain 1 life.":
			Scenario.enters(Scenario.all_of([creature, Scenario.is_not(IsSourceFilter.new())]), Whose.YOU),
		"Whenever a creature dies, you gain 1 life.": Scenario.dies(creature),
		"When this creature dies, you gain 1 life.": Scenario.dies(IsSourceFilter.new()),
		"When this creature leaves the battlefield, you gain 1 life.": Scenario.leaves(IsSourceFilter.new()),
		"Whenever a creature leaves the battlefield, you gain 1 life.": Scenario.leaves(creature),
		"Whenever you cast a creature spell, you gain 1 life.": Scenario.casts(creature, Whose.YOU),
		"Whenever an opponent casts a spell, you gain 1 life.": Scenario.casts(null, Whose.OPPONENT),
		"Whenever a player casts an artifact spell, you gain 1 life.": Scenario.casts(Scenario.of_type(CardType.ARTIFACT), Whose.ANY),
		"Whenever you cast a spell that targets this creature, you gain 1 life.": Scenario.casts(Scenario.targets_source(), Whose.YOU),
		"Whenever you cast a creature spell that targets a creature you control, you gain 1 life.":
			Scenario.casts(Scenario.all_of([creature, Scenario.targets(Scenario.all_of([creature, ControlledByFilter.new()]))]), Whose.YOU),
		"Whenever one or more creatures you control attack, you gain 1 life.": _attack(Whose.YOU),
		"Whenever one or more creatures an opponent controls attack, you gain 1 life.": _attack(Whose.OPPONENT),
		"Whenever one or more creatures a player controls attack, you gain 1 life.": _attack(Whose.ANY),
		"Whenever this creature attacks, you gain 1 life.": Scenario.attacks(),
		"Whenever one or more Cats you control attack, you gain 1 life.": Scenario.attacks(Scenario.has_subtype("Cat")),
		"Whenever one or more Cats an opponent controls attack, you gain 1 life.":
			Scenario.attacks(Scenario.has_subtype("Cat"), Whose.OPPONENT),
		"Whenever this creature blocks a creature, you gain 1 life.": Scenario.blocks_a_creature(),
		"Whenever a creature you control blocks a creature, you gain 1 life.":
			Scenario.blocks_a_creature(Scenario.creature_you_control()),
	}
	for text: String in expected:
		assert_eq(AbilityText.of_ability(Scenario.triggered(expected[text], gain), "this creature"), text)


func test_a_trigger_limited_to_once_each_turn_says_so_and_its_zone_changes_read_one_or_more() -> void:
	# With the limit, triggering for each object plays as "one or more" does, so it is
	# worded as Oracle words Tocasia's Welcome, Welcoming Vampire and Morbid Opportunist.
	var gain: Array[MmEffect] = [Scenario.gain_life(1, Scenario.you())]
	var creature: MmFilter = Scenario.of_type(CardType.CREATURE)
	var graveyard: ZoneChangeTrigger = ZoneChangeTrigger.new()
	graveyard.destination = ZoneChangeTrigger.Zone.GRAVEYARD
	graveyard.filter = creature
	var once: String = " This ability triggers only once each turn."
	var expected: Dictionary[String, MmTrigger] = {
		"Whenever one or more creatures you control with mana value 3 or less enter, you gain 1 life.":
			Scenario.enters(Scenario.all_of([creature, _yours(), Scenario.mana_value(3)])),
		"Whenever one or more lands you control enter, you gain 1 life.": Scenario.enters(Scenario.of_type(CardType.LAND), Whose.YOU),
		"Whenever one or more other creatures die, you gain 1 life.":
			Scenario.dies(Scenario.all_of([creature, Scenario.is_not(IsSourceFilter.new())])),
		"Whenever one or more creatures leave the battlefield, you gain 1 life.": Scenario.leaves(creature),
		"Whenever one or more creatures are put into a graveyard from anywhere, you gain 1 life.": graveyard,
		"When this creature enters, you gain 1 life.": Scenario.enters(IsSourceFilter.new()),
		"Whenever you cast a creature spell, you gain 1 life.": Scenario.casts(creature, Whose.YOU),
	}
	for text: String in expected:
		var limited: TriggeredAbility = Scenario.once_each_turn(Scenario.triggered(expected[text], gain))
		assert_eq(AbilityText.of_ability(limited, "this creature"), text + once)
	var unlimited: TriggeredAbility = Scenario.triggered(Scenario.dies(creature), gain)
	assert_eq(AbilityText.of_ability(unlimited, "this creature"), "Whenever a creature dies, you gain 1 life.")


func test_what_a_limited_trigger_does_leaves_out_its_limit() -> void:
	var welcome: TriggeredAbility = Scenario.welcome().abilities[0] as TriggeredAbility

	assert_eq(AbilityText.effect_of(welcome, "this enchantment"), "Draw a card.")


func test_a_search_by_a_target_player_names_them_and_their_library() -> void:
	# Engine ADR 0057's second addendum, as Fertilid's Favor words it.
	var onto: SearchLibraryEffect = Scenario.search(Scenario.basic_land_card(), 1, MmZone.Kind.BATTLEFIELD, false, true)
	onto.players = Scenario.targeted(0)
	var into: SearchLibraryEffect = Scenario.search(Scenario.basic_land_card())
	into.players = Scenario.targeted(0)

	assert_eq(_text(Scenario.sorcery("Favor", Scenario.mana_cost(0), [Scenario.target_player()], [onto])),
		"Target player searches their library for a basic land card, puts it onto the battlefield tapped, then shuffles.")
	assert_eq(_text(Scenario.sorcery("Favor", Scenario.mana_cost(0), [Scenario.target_player()], [into])),
		"Target player searches their library for a basic land card, reveals it, puts it into their hand, then shuffles.")


func test_shuffling_zones_into_a_library_names_whose_and_which_zones() -> void:
	# Timetwister's "Each player shuffles their hand and graveyard into their library" (CR 701.24).
	var each_player: ShuffleZonesIntoLibraryEffect = ShuffleZonesIntoLibraryEffect.new()
	each_player.players = Scenario.each(IsPlayerFilter.new())
	each_player.zones = [MmZone.Kind.HAND, MmZone.Kind.GRAVEYARD]
	var yours: ShuffleZonesIntoLibraryEffect = ShuffleZonesIntoLibraryEffect.new()
	yours.players = YouSelection.new()
	yours.zones = [MmZone.Kind.GRAVEYARD]

	assert_eq(_text(Scenario.sorcery("Twister", Scenario.mana_cost(0), [], [each_player])),
		"Each player shuffles their hand and graveyard into their library.")
	assert_eq(_text(Scenario.sorcery("Sweep", Scenario.mana_cost(0), [], [yours])), "Shuffle your graveyard into your library.")


func test_an_extra_turn_is_taken_after_this_one() -> void:
	# Time Walk's "Take an extra turn after this one." (CR 500.7).
	var yours: TakeExtraTurnEffect = TakeExtraTurnEffect.new()
	yours.players = YouSelection.new()
	var theirs: TakeExtraTurnEffect = TakeExtraTurnEffect.new()
	theirs.players = Scenario.targeted(0)

	assert_eq(_text(Scenario.sorcery("Walk", Scenario.mana_cost(0), [], [yours])), "Take an extra turn after this one.")
	assert_eq(_text(Scenario.sorcery("Gift", Scenario.mana_cost(0), [Scenario.target_player()], [theirs])),
		"Target player takes an extra turn after this one.")


func test_a_spell_with_two_effects_prints_two_sentences_and_calls_its_target_it_the_second_time() -> void:
	var spell: SpellAbility = SpellAbility.new()
	spell.targets = [Scenario.target(Scenario.of_type(CardType.CREATURE))]
	spell.effects = [Scenario.deal_damage(3, Scenario.targeted(0)), Scenario.deal_damage(1, Scenario.controller_of(Scenario.targeted(0)))]

	assert_eq(AbilityText.of_ability(spell, "Sample"), "Sample deals 3 damage to target creature. Sample deals 1 damage to its controller.")


func test_up_to_two_targets_each_get_a_pump_and_gain_a_keyword() -> void:
	# Karfell Kennel-Master's, as Oracle words it.
	var spell: SpellAbility = SpellAbility.new()
	spell.targets = [Scenario.up_to_targets(Scenario.of_type(CardType.CREATURE), 2)]
	spell.effects = [Scenario.until_end_of_turn(Scenario.modify_pt(1, 0, Scenario.targeted(0))),
		Scenario.until_end_of_turn(Scenario.gain_abilities([IndestructibleAbility.new()], Scenario.targeted(0)))]

	assert_eq(AbilityText.of_ability(spell, "Sample"),
		"Up to two target creatures each get +1/+0 and gain indestructible until end of turn.")


func test_none_minus_a_counted_amount_lowers_by_x_and_its_zero_takes_the_minus() -> void:
	# Monoist Circuit-Feeder's "-0/-X, where X is the number of artifacts you control".
	var artifacts: CountValue = CountValue.new()
	artifacts.selection = Scenario.each(Scenario.all_of([Scenario.of_type(CardType.ARTIFACT), _yours()]))
	var lowered: DifferenceValue = DifferenceValue.new()
	lowered.minuend = Scenario.constant(0)
	lowered.subtrahend = artifacts
	var lower: ModifyPowerToughnessContinuousEffect = ModifyPowerToughnessContinuousEffect.new()
	lower.affected = Scenario.targeted(0)
	lower.power = Scenario.constant(0)
	lower.toughness = lowered
	var spell: SpellAbility = SpellAbility.new()
	spell.targets = [Scenario.target(Scenario.of_type(CardType.CREATURE))]
	spell.effects = [Scenario.until_end_of_turn(lower)]

	assert_eq(AbilityText.of_ability(spell, "Sample"),
		"Target creature gets -0/-X until end of turn, where X is the number of artifacts you control.")


func test_a_pump_and_a_gain_of_different_targets_stay_two_sentences() -> void:
	var spell: SpellAbility = SpellAbility.new()
	spell.targets = [Scenario.target(Scenario.of_type(CardType.CREATURE)), Scenario.target(Scenario.of_type(CardType.CREATURE))]
	spell.effects = [Scenario.until_end_of_turn(Scenario.modify_pt(2, 1, Scenario.targeted(0))),
		Scenario.until_end_of_turn(Scenario.gain_abilities([FlyingAbility.new()], Scenario.targeted(1)))]

	assert_eq(AbilityText.of_ability(spell, "Sample"),
		"Target creature gets +2/+1 until end of turn. Target creature gains flying until end of turn.")


func test_an_instead_effect_says_its_usual_effect_then_if_its_condition_what_happens_instead() -> void:
	# Scythecat Cub's landfall ability, the target named again as "that creature".
	var plus: MmCounter.Kind = MmCounter.Kind.PLUS_ONE_PLUS_ONE
	var landfall: TriggeredAbility = Scenario.triggered(Scenario.enters(Scenario.of_type(CardType.LAND), Whose.YOU),
		[Scenario.instead(Scenario.times_resolved(2), Scenario.put_counters(plus, 1, Scenario.targeted(0)),
			Scenario.double_counters(plus, Scenario.targeted(0)))],
		[Scenario.target(Scenario.all_of([Scenario.of_type(CardType.CREATURE), _yours()]))])

	assert_eq(AbilityText.of_ability(landfall, "this creature"), "Whenever a land you control enters, put a +1/+1 counter on "
		+ "target creature you control. If this is the second time this ability has resolved this turn, double the number of "
		+ "+1/+1 counters on that creature instead.")
	assert_eq(AbilityText.effect_of(landfall, "Scythecat Cub"), "Put a +1/+1 counter on target creature you control. If this "
		+ "is the second time this ability has resolved this turn, double the number of +1/+1 counters on that creature instead.")


func test_where_a_spell_was_cast_from_is_said_as_oracle_says_it() -> void:
	# Secrets of the Key's and Otterball Antics's conditions (CR 601.2a).
	var from_graveyard: MmCardDefinition = Scenario.instant("Sample", Scenario.mana_cost(0), [],
		[Scenario.instead(Scenario.cast_from(MmZone.Kind.GRAVEYARD), Scenario.gain_life(1, Scenario.you()),
			Scenario.gain_life(2, Scenario.you()))])
	var not_from_hand: MmCardDefinition = Scenario.instant("Sample", Scenario.mana_cost(0), [],
		[Scenario.if_then(Scenario.cast_from(MmZone.Kind.HAND, true), Scenario.gain_life(1, Scenario.you()))])

	assert_eq(AbilityText.of_ability(from_graveyard.abilities[0], "Sample"),
		"You gain 1 life. If this spell was cast from a graveyard, you gain 2 life instead.")
	assert_eq(AbilityText.of_ability(not_from_hand.abilities[0], "Sample"),
		"If this spell was cast from anywhere other than your hand, you gain 1 life.")


func test_if_they_do_follows_unless_its_controller_pays() -> void:
	# Divert Disaster's ability, a Cat in place of its Lander.
	var divert: MmCardDefinition = Scenario.free_divert("Sample", 2)

	assert_eq(AbilityText.of_ability(divert.abilities[0], "Sample"),
		"Counter target spell unless its controller pays {2}. If they do, create a 1/1 white Cat creature token.")


func test_setting_colors_alone_says_the_colors() -> void:
	var paint: ContinuousStaticAbility = Scenario.continuous_static([Scenario.set_colors(
		[MmCardTypes.CardColor.GREEN, MmCardTypes.CardColor.WHITE], Scenario.attached())])
	var dye: MmCardDefinition = Scenario.creature_spell_until_end_of_turn("Sample",
		Scenario.set_colors([MmCardTypes.CardColor.BLACK], Scenario.targeted(0)))

	assert_eq(AbilityText.of_ability(paint, "Sample", "enchanted creature"), "Enchanted creature is white and green.")
	assert_eq(AbilityText.of_ability(dye.abilities[0], "Sample"), "Target creature becomes black until end of turn.")


func test_an_aura_that_keeps_its_creature_tapped_says_so_as_oracle_does() -> void:
	# Dramatic Accusation's abilities (CR 502.3, 701.24).
	var accusation: MmCardDefinition = Scenario.accusation("Sample")
	var colossus: MmCardDefinition = Scenario.creature("Colossus", 9, 9, [DoesntUntapAbility.new()])

	assert_eq(AbilityText.of_ability(accusation.abilities[2], "Sample", "enchanted creature"),
		"Enchanted creature doesn't untap during its controller's untap step.")
	assert_eq(AbilityText.of_ability(accusation.abilities[3], "Sample", "enchanted creature"),
		"{0}: Shuffle enchanted creature into its owner's library.")
	assert_eq(AbilityText.of_ability(colossus.abilities[0], "this creature"), "This creature doesn't untap during your untap step.")


func test_a_may_effect_says_you_may_then_what_it_does() -> void:
	# Leonin Snarecaster's ability (CR 603.5).
	var snare: TriggeredAbility = Scenario.triggered(Scenario.enters(IsSourceFilter.new()),
		[Scenario.may(Scenario.tap(Scenario.targeted(0)))], [Scenario.target(Scenario.of_type(CardType.CREATURE))])
	var spell: SpellAbility = SpellAbility.new()
	spell.effects = [Scenario.gain_life(2, Scenario.you()), Scenario.may(Scenario.draw_cards(1, Scenario.you()))]

	assert_eq(AbilityText.of_ability(snare, "this creature"), "When this creature enters, you may tap target creature.")
	assert_eq(AbilityText.effect_of(snare, "Leonin Snarecaster"), "You may tap target creature.")
	assert_eq(AbilityText.of_ability(spell, "Sample"), "You gain 2 life. You may draw a card.")


func test_what_a_may_effect_offers_is_worded_alone_for_the_question() -> void:
	# Game ADR 0060: "Leonin Snarecaster's ability: tap target creature?"
	var may: MayEffect = Scenario.may(Scenario.tap(Scenario.targeted(0)))
	var snare: TriggeredAbility = Scenario.triggered(Scenario.enters(IsSourceFilter.new()), [may],
		[Scenario.target(Scenario.of_type(CardType.CREATURE))])

	assert_eq(AbilityText.offered_words(snare, may.effect, "Leonin Snarecaster"), "tap target creature")


# --- {X} costs, entering with counters and "you may [cost]" (engine ADR 0076) ----------


func test_a_cost_with_x_prints_x_first() -> void:
	assert_eq(Scenario.x_cost(0, [MmMana.Type.WHITE]).describe(), "{X}{W}")
	assert_eq(ManaSymbols.pip_names(Scenario.x_cost(0, [MmMana.Type.WHITE])), ["x", "w"] as Array[String])
	assert_eq(ManaSymbols.pip_names(Scenario.x_cost()), ["x"] as Array[String], "{X} alone is not {X}{0}.")


func test_x_chosen_as_it_was_cast_reads_x_with_no_where() -> void:
	var bounty: MmCardDefinition = Scenario.x_gain()

	assert_eq(AbilityText.of_card(bounty.abilities, bounty.card_types, bounty.supertypes, "Bounty"), "You gain X life.")


func test_a_cost_of_counters_is_worded_by_how_many() -> void:
	assert_eq(AbilityText.cost_words(Scenario.remove_counters(), "this creature"), "Remove a +1/+1 counter from this creature")
	assert_eq(AbilityText.cost_words(Scenario.remove_counters(2, MmCounter.Kind.MINUS_ONE_MINUS_ONE), "this creature"),
		"Remove two -1/-1 counters from this creature")


func test_beginning_of_combat_is_worded_by_whose_turn() -> void:
	var gain: Array[MmEffect] = [Scenario.gain_life(1, Scenario.you())]
	var words: Dictionary = {
		MmTrigger.Whose.YOU: "At the beginning of combat on your turn, you gain 1 life.",
		MmTrigger.Whose.OPPONENT: "At the beginning of combat on each opponent's turn, you gain 1 life.",
		MmTrigger.Whose.ANY: "At the beginning of each combat, you gain 1 life.",
	}
	for whose: MmTrigger.Whose in words:
		var ability: TriggeredAbility = Scenario.triggered(Scenario.at_step(MmTurn.Step.BEGINNING_OF_COMBAT, whose), gain)
		assert_eq(AbilityText.of_ability(ability, "this creature"), words[whose])


func test_a_pay_x_effect_says_you_may_pay_x_then_if_you_do_what_it_does() -> void:
	# ADR 0061: X is the X paid, so no "where X is" follows.
	var seeking: SearchLibraryEffect = Scenario.search(Scenario.of_type(CardType.CREATURE))
	seeking.amount = Scenario.paid_x()
	var seeker: TriggeredAbility = Scenario.triggered(Scenario.enters(IsSourceFilter.new()), [Scenario.pay_x(seeking)])
	var gainer: TriggeredAbility = Scenario.triggered(Scenario.enters(IsSourceFilter.new()),
		[Scenario.pay_x(Scenario.gain_x_life()), Scenario.gain_x_life()])

	assert_eq(AbilityText.of_ability(seeker, "this creature"), "When this creature enters, you may pay {X}. If you do, "
		+ "search your library for up to X creature cards, reveal them, put them into your hand, then shuffle.")
	assert_eq(AbilityText.effect_of(gainer, "Sample"), "You may pay {X}. If you do, you gain X life. You gain X life.")


func test_the_times_an_ability_has_resolved_are_worded_as_ordinals() -> void:
	var expected: Dictionary[int, String] = {1: "first", 2: "second", 3: "third", 4: "fourth"}
	for times: int in expected:
		var ability: ActivatedAbility = ActivatedAbility.new()
		ability.effects = [Scenario.instead(Scenario.times_resolved(times), Scenario.gain_life(1, Scenario.you()),
			Scenario.gain_life(10, Scenario.you()))]

		assert_eq(AbilityText.of_ability(ability, "this creature"), "{0}: You gain 1 life. If this is the %s time this " % expected[times]
			+ "ability has resolved this turn, you gain 10 life instead.")


func test_a_player_named_again_in_an_instead_effect_is_that_player() -> void:
	var spell: SpellAbility = SpellAbility.new()
	spell.targets = [Scenario.target_player()]
	spell.effects = [Scenario.instead(LifeAtLeastStartingCondition.new(), Scenario.draw_cards(1, Scenario.targeted(0)),
		Scenario.draw_cards(2, Scenario.targeted(0)))]

	assert_eq(AbilityText.of_ability(spell, "Sample"), "Target player draws a card. If your life total is greater than or "
		+ "equal to your starting life total, that player draws two cards instead.")


func test_a_player_targeted_once_is_that_player_the_second_time() -> void:
	var spell: SpellAbility = SpellAbility.new()
	spell.targets = [Scenario.target_player()]
	spell.effects = [Scenario.draw_cards(1, Scenario.targeted(0)), Scenario.lose_life(2, Scenario.targeted(0))]

	assert_eq(AbilityText.of_ability(spell, "Sample"), "Target player draws a card. That player loses 2 life.")


func test_of_two_card_types_the_last_is_the_noun() -> void:
	var both: MmFilter = Scenario.all_of([Scenario.of_type(CardType.ARTIFACT), Scenario.of_type(CardType.CREATURE)])
	var spell: SpellAbility = SpellAbility.new()
	spell.targets = [Scenario.target(both)]
	spell.effects = [Scenario.destroy(Scenario.targeted(0))]

	assert_eq(AbilityText.of_ability(spell, "Sample"), "Destroy target artifact creature.")
	assert_eq(AbilityText.things(both), "artifact creatures")


func test_one_or_two_targets_that_each_deal_damage_equal_to_their_power() -> void:
	# Engine ADR 0014's third addendum, as Coordinated Clobbering words it.
	var clobber: MmCardDefinition = Scenario.free_clobber()

	assert_eq(_text(clobber), "Tap one or two target untapped creatures you control. They each deal damage to target creature an opponent controls equal to their power.")
	assert_eq(AbilityText.up_to_targets_words(2, 1), "one or two targets")
	assert_eq(AbilityText.up_to_targets_words(2), "up to two targets")


func test_damage_divided_among_one_or_two_of_any_target_names_no_noun() -> void:
	# Forked Bolt's Oracle wording (CR 115.4, engine ADR 0115's third addendum): "any target"
	# has no noun, so neither has "one or two targets".
	var bolt: MmCardDefinition = Scenario.free_forked_bolt()

	assert_eq(_text(bolt), "Forked Bolt deals 2 damage divided as you choose among one or two targets.")
	assert_eq(_text(Scenario.overloaded(bolt)), "Forked Bolt deals 2 damage to each creature and each player.")


func test_undying_is_a_keyword_each_instance_of_which_is_printed() -> void:
	# CR 702.93a. Each instance triggers (CR 603.2), so neither is redundant.
	var abilities: Array[MmAbility] = [UndyingAbility.new(), UndyingAbility.new()]

	assert_eq(AbilityText.of_card(abilities, [CardType.CREATURE], [], "Ghoul"), "Undying, undying")
	assert_true(AbilityText.is_keyword(abilities[0]))
	assert_eq(AbilityText.effect_of(abilities[0], "this creature"),
		"Return it to the battlefield under its owner's control with a +1/+1 counter on it.", "Its effect alone.")


func test_a_damage_increase_is_worded_as_oracle_words_one() -> void:
	# CR 614.1a: Furnace of Rath's "to a permanent or player", Torbran's "that much damage
	# plus 2". Cindercast Cuirass's Emblem.
	var yours: DamageIncreaseAbility = DamageIncreaseAbility.new()
	yours.sources = ControlledByFilter.new()
	yours.is_noncombat_only = true
	var any: DamageIncreaseAbility = DamageIncreaseAbility.new()
	any.amount = 2

	assert_eq(AbilityText.lines_of([yours] as Array[MmAbility], AbilityText.EMBLEM_NOUN),
		["If a source you control would deal noncombat damage to a permanent or player, it deals that much damage plus 1 instead."] as Array[String])
	assert_eq(AbilityText.of_ability(any, "this enchantment"),
		"If a source would deal damage to a permanent or player, it deals that much damage plus 2 instead.")


func test_becoming_a_copy_is_worded_as_the_mirroring_mod_says_it() -> void:
	# CR 707.2, 707.9b.
	var plain: CreateContinuousEffect = Scenario.become_copy(Scenario.targeted(0), false)
	var copying: ActivatedAbility = Scenario.activated(Scenario.mana_cost(0), [], [plain],
		[Scenario.target(Scenario.another_creature())])

	assert_eq(AbilityText.of_ability(Scenario.mirroring(Scenario.mana_cost(2)), "this creature"),
		"{2}: This creature becomes a copy of another target creature, except it has this ability. Activate only as a sorcery.")
	assert_eq(AbilityText.of_ability(copying, "this creature"), "{0}: This creature becomes a copy of another target creature.")


func test_a_card_in_a_graveyard_is_worded_with_whose_graveyard_it_is_in() -> void:
	var yours: SpellAbility = SpellAbility.new()
	yours.targets = [Scenario.your_dead_creature()]
	yours.effects = [Scenario.return_to_hand(Scenario.targeted(0))]
	var any: SpellAbility = SpellAbility.new()
	any.targets = [Scenario.target_graveyard_card()]
	any.effects = [Scenario.return_to_hand(Scenario.targeted(0))]
	var theirs: SpellAbility = SpellAbility.new()
	theirs.targets = [Scenario.target_graveyard_card(Scenario.owned_by(Whose.OPPONENT))]
	theirs.effects = [Scenario.return_to_hand(Scenario.targeted(0))]

	assert_eq(AbilityText.of_ability(yours, "Sample"), "Return target creature card from your graveyard to your hand.")
	assert_eq(AbilityText.of_ability(any, "Sample"), "Return target card from a graveyard to its owner's hand.")
	assert_eq(AbilityText.of_ability(theirs, "Sample"), "Return target card from an opponent's graveyard to its owner's hand.")
	assert_eq(AbilityText.things(Scenario.owned_by(Whose.YOU)), "permanents you own")


func test_exiling_another_target_and_returning_the_exiled_card_are_worded() -> void:
	var exiling: TriggeredAbility = Scenario.triggered(Scenario.enters(IsSourceFilter.new()),
		[Scenario.exile(Scenario.targeted(0))], [Scenario.another_nonland_permanent()])
	var returning: TriggeredAbility = Scenario.triggered(Scenario.leaves(IsSourceFilter.new()),
		[Scenario.return_to_battlefield(ExiledWithSourceSelection.new())])
	var another_creature: ActivatedAbility = ActivatedAbility.new()
	another_creature.targets = [Scenario.target(Scenario.all_of([Scenario.is_not(IsSourceFilter.new()), Scenario.of_type(CardType.CREATURE)]))]
	another_creature.effects = [Scenario.deal_damage(1, Scenario.targeted(0))]

	assert_eq(AbilityText.of_ability(exiling, "this enchantment"), "When this enchantment enters, exile another target nonland permanent.")
	assert_eq(AbilityText.of_ability(returning, "this enchantment"),
		"When this enchantment leaves the battlefield, return the exiled card to the battlefield under its owner's control.")
	assert_eq(AbilityText.of_ability(Scenario.exile_spell("Banish").abilities[0], "Banish"), "Exile target creature.")
	assert_eq(AbilityText.of_ability(another_creature, "this creature"), "{0}: This creature deals 1 damage to another target creature.")
	assert_eq(AbilityText.things(Scenario.is_not(IsPlayerFilter.new())), "permanents", "Anything but a player is a permanent.")


func test_a_card_put_on_the_bottom_of_a_library_is_worded_with_whose_library_it_is() -> void:
	# Landscaper Colos: "put target card from an opponent's graveyard on the bottom of their
	# library", "their" being its owner.
	var theirs: SpellAbility = SpellAbility.new()
	theirs.targets = [Scenario.target_graveyard_card(Scenario.owned_by(Whose.OPPONENT))]
	theirs.effects = [Scenario.put_on_bottom(Scenario.targeted(0))]
	var yours: SpellAbility = SpellAbility.new()
	yours.targets = [Scenario.your_dead_creature()]
	yours.effects = [Scenario.put_on_bottom(Scenario.targeted(0))]

	assert_eq(AbilityText.of_ability(theirs, "Sample"),
		"Put target card from an opponent's graveyard on the bottom of its owner's library.")
	assert_eq(AbilityText.of_ability(yours, "Sample"),
		"Put target creature card from your graveyard on the bottom of your library.")


func test_a_static_ability_says_has_and_is_where_an_effect_says_gains_and_becomes() -> void:
	var knights: EachSelection = Scenario.each_creature(Scenario.has_subtype("Knight"))
	var lord: ContinuousStaticAbility = Scenario.continuous_static([Scenario.gain_abilities([FlyingAbility.new()], knights)])
	var knighted: ContinuousStaticAbility = Scenario.continuous_static([Scenario.add_subtypes(["Knight"], SourceSelection.new())])
	var elves: ContinuousStaticAbility = Scenario.continuous_static([Scenario.add_subtypes(["Elf", "Warrior"], knights)])
	var spell: SpellAbility = SpellAbility.new()
	spell.targets = [Scenario.target(Scenario.of_type(CardType.CREATURE))]
	spell.effects = [Scenario.until_end_of_turn(Scenario.add_subtypes(["Knight"], Scenario.targeted(0)))]

	assert_eq(AbilityText.of_ability(lord, "this creature"), "Each Knight creature has flying.")
	assert_eq(AbilityText.of_ability(knighted, "this creature"), "This creature is a Knight in addition to its other types.")
	assert_eq(AbilityText.of_ability(elves, "this creature"), "Each Knight creature is an Elf Warrior in addition to its other types.")
	assert_eq(AbilityText.of_ability(spell, "Sample"), "Target creature becomes a Knight in addition to its other types until end of turn.")


func test_an_ability_a_target_gains_calls_the_target_by_its_kind_never_by_the_spells_name() -> void:
	# Enter the Enigma's "Target creature can't be blocked this turn.": the ability becomes
	# the creature's own, so its "this" is that creature.
	var spell: SpellAbility = SpellAbility.new()
	spell.targets = [Scenario.target(Scenario.of_type(CardType.CREATURE))]
	spell.effects = [Scenario.until_end_of_turn(Scenario.gain_abilities([CantBeBlockedAbility.new()], Scenario.targeted(0)))]

	assert_eq(AbilityText.of_ability(spell, "Sample"), "Target creature gains \"This creature can't be blocked.\" until end of turn.")


func test_all_five_basic_land_types_read_as_every_basic_land_type() -> void:
	# Nylea's Presence's last line (CR 305.7).
	var presence: MmCardDefinition = Scenario.aura("Presence", null,
		[Scenario.continuous_static([Scenario.every_basic_land_type(Scenario.attached())])])
	var four: MmCardDefinition = Scenario.aura("Four", null, [Scenario.continuous_static([
		Scenario.add_subtypes(["Plains", "Island", "Swamp", "Mountain"], Scenario.attached())])])
	var spell: SpellAbility = SpellAbility.new()
	spell.targets = [Scenario.target(Scenario.of_type(CardType.LAND))]
	spell.effects = [Scenario.until_end_of_turn(Scenario.every_basic_land_type(Scenario.targeted(0)))]

	assert_eq(AbilityText.of_card(presence.abilities, presence.card_types, presence.supertypes, presence.name),
		"Enchant land\nEnchanted land is every basic land type in addition to its other types.")
	assert_eq(AbilityText.of_ability(spell, "Sample"),
		"Target land becomes every basic land type in addition to its other types until end of turn.")
	assert_eq(AbilityText.of_card(four.abilities, four.card_types, four.supertypes, four.name),
		"Enchant land\nEnchanted land is a Plains Island Swamp Mountain in addition to its other types.",
		"Only all five read as every one.")


func test_a_static_ability_that_ends_in_a_quoted_ability_ends_with_the_quotation() -> void:
	# Oracle wording: the granted ability's own period closes the sentence, as Frondland
	# Felidar's does, so no second one follows the quotation mark.
	var tapper: ActivatedAbility = Scenario.activated(Scenario.mana_cost(1), [TapCost.new()],
		[Scenario.tap(Scenario.targeted(0))], [Scenario.target(Scenario.of_type(CardType.CREATURE))])
	var lord: ContinuousStaticAbility = Scenario.continuous_static([Scenario.gain_abilities([tapper], Scenario.each_creature())])
	var squire: ContinuousStaticAbility = Scenario.continuous_static([Scenario.gain_abilities([tapper], SourceSelection.new())],
		Scenario.condition(SourceSelection.new(), Scenario.has_counters(MmCounter.Kind.PLUS_ONE_PLUS_ONE, 1)))

	assert_eq(AbilityText.of_ability(lord, "this creature"), "Each creature has \"{1}, {T}: Tap target creature.\"")
	assert_eq(AbilityText.of_ability(squire, "this creature"),
		"As long as this creature has a +1/+1 counter on it, it has \"{1}, {T}: Tap target creature.\"")


func test_creatures_entering_with_more_counters_for_the_turn_say_until_end_of_turn_first() -> void:
	# Renata, Called to the Hunt's words for each creature, with "Until end of turn," first,
	# as Oracle words an effect that changes a rule for a while (engine ADR 0019's addendum).
	assert_eq(AbilityText.of_ability(Scenario.free_muster().abilities[0], "Muster"),
		"Until end of turn, each creature you control enters with an additional +1/+1 counter on it.")
	assert_eq(AbilityText.of_ability(Scenario.free_muster("Muster", 2).abilities[0], "Muster"),
		"Until end of turn, each creature you control enters with two additional +1/+1 counters on it.")


func test_an_ability_an_aura_or_equipment_gives_calls_its_source_what_it_is_attached_to() -> void:
	# Oracle wording, the Sorcerer Role's: the quoted ability is the enchanted creature's own,
	# so it says "this creature", never "this Aura" (engine ADR 0044's addendum).
	var attacks: AttackersDeclaredTrigger = AttackersDeclaredTrigger.new()
	attacks.filter = IsSourceFilter.new()
	var scry: ScryEffect = ScryEffect.new()
	scry.amount = Scenario.constant(1)
	var on_attack: TriggeredAbility = Scenario.triggered(attacks, [scry] as Array[MmEffect])
	var grant: ContinuousStaticAbility = Scenario.continuous_static([Scenario.gain_abilities([on_attack], AttachedToSelection.new())])
	var enchant_creature: EnchantAbility = EnchantAbility.new()
	enchant_creature.filter = Scenario.of_type(CardType.CREATURE)
	var enchant_land: EnchantAbility = EnchantAbility.new()
	enchant_land.filter = Scenario.of_type(CardType.LAND)
	var aura_types: Array[CardType] = [CardType.ENCHANTMENT]

	assert_eq(AbilityText.of_card([enchant_creature, grant] as Array[MmAbility], aura_types, [], "Sample"),
		"Enchant creature\nEnchanted creature has \"Whenever this creature attacks, scry 1.\"")
	assert_eq(AbilityText.of_card([enchant_land, grant] as Array[MmAbility], aura_types, [], "Sample"),
		"Enchant land\nEnchanted land has \"Whenever this land attacks, scry 1.\"", "By what it enchants.")
	assert_eq(AbilityText.of_ability(grant, "this Equipment"), "Equipped creature has \"Whenever this creature attacks, scry 1.\"")
	assert_eq(AbilityText.of_ability(Scenario.continuous_static([Scenario.gain_abilities([on_attack], SourceSelection.new())]),
		"this artifact"), "This artifact has \"Whenever this artifact attacks, scry 1.\"", "Its own source keeps its noun.")


func test_a_conditional_static_ability_is_one_sentence_that_calls_its_source_it_after_the_condition() -> void:
	var plus: MmCounter.Kind = MmCounter.Kind.PLUS_ONE_PLUS_ONE
	var squire: ContinuousStaticAbility = Scenario.continuous_static(
		[Scenario.gain_abilities([FlyingAbility.new()], SourceSelection.new()), Scenario.add_subtypes(["Knight"], SourceSelection.new())],
		Scenario.condition(SourceSelection.new(), Scenario.has_counters(plus, 3)))
	var one_counter: ContinuousStaticAbility = Scenario.continuous_static(
		[Scenario.modify_pt(1, 0, SourceSelection.new())], Scenario.condition(SourceSelection.new(), Scenario.has_counters(plus, 1)))

	assert_eq(AbilityText.of_ability(squire, "this creature"),
		"As long as this creature has three or more +1/+1 counters on it, it has flying and is a Knight in addition to its other types.")
	assert_eq(AbilityText.of_ability(one_counter, "this creature"), "As long as this creature has a +1/+1 counter on it, it gets +1/+0.")
	var brave: ContinuousStaticAbility = Scenario.continuous_static(
		[Scenario.modify_pt(1, 1, SourceSelection.new())], LifeAtLeastStartingCondition.new())
	assert_eq(AbilityText.of_ability(brave, "this creature"),
		"As long as your life total is greater than or equal to your starting life total, it gets +1/+1.")
	assert_eq(AbilityText.things(Scenario.all_of([Scenario.of_type(CardType.CREATURE), IsAttackingFilter.new()])), "attacking creatures")
	assert_eq(AbilityText.things(Scenario.all_of([Scenario.of_type(CardType.CREATURE), Scenario.is_not(IsAttackingFilter.new())])),
		"nonattacking creatures")
	assert_eq(AbilityText.things(Scenario.all_of([Scenario.of_type(CardType.CREATURE), IsBlockingFilter.new()])), "blocking creatures")
	assert_eq(AbilityText.things(Scenario.all_of([Scenario.of_type(CardType.CREATURE), Scenario.is_not(IsBlockingFilter.new())])),
		"nonblocking creatures")
	assert_eq(AbilityText.things(Scenario.attacking_or_blocking_creature()), "attacking or blocking creatures")
	assert_eq(AbilityText.of_ability(Scenario.free_outflank("Outflank").abilities[0], "Outflank"),
		"Outflank deals damage to target attacking or blocking creature equal to the number of creatures you control.")


func test_a_condition_on_toughness_alone_says_whose_toughness_it_is() -> void:
	var sturdy: ContinuousStaticAbility = Scenario.continuous_static([Scenario.gain_abilities([FlyingAbility.new()], SourceSelection.new())],
		Scenario.condition(SourceSelection.new(), Scenario.toughness(4, ToughnessFilter.Comparison.OR_GREATER)))

	assert_eq(AbilityText.of_ability(sturdy, "this creature"), "As long as this creature's toughness is 4 or greater, it has flying.")


func test_a_counter_filter_is_worded_after_its_noun() -> void:
	var plus: MmCounter.Kind = MmCounter.Kind.PLUS_ONE_PLUS_ONE
	var minus: MmCounter.Kind = MmCounter.Kind.MINUS_ONE_MINUS_ONE
	var expected: Dictionary[String, MmFilter] = {
		"Destroy each creature with a +1/+1 counter on it.": Scenario.has_counters(plus, 1),
		"Destroy each creature with three or more -1/-1 counters on it.": Scenario.has_counters(minus, 3),
		"Destroy each creature without a +1/+1 counter on it.": Scenario.is_not(Scenario.has_counters(plus, 1)),
		"Destroy each creature with fewer than two -1/-1 counters on it.": Scenario.is_not(Scenario.has_counters(minus, 2)),
	}
	for text: String in expected:
		var spell: SpellAbility = SpellAbility.new()
		spell.effects = [Scenario.destroy(Scenario.each_creature(expected[text]))]
		assert_eq(AbilityText.of_ability(spell, "Sample"), text)


## The look of the authored card in [param file_name], whichever set's folder it is in.
func _look(file_name: String) -> CardLook:
	for set_name: String in DirAccess.get_directories_at(SETS_ROOT):
		var path: String = "%s/%s/%s.card" % [SETS_ROOT, set_name, file_name]
		if ResourceLoader.exists(path):
			return CardLook.of_definition(load(path) as MmCardDefinition)
	return null


func test_exiling_the_top_card_to_play_it_reads_as_oracle_does() -> void:
	# Clockwork Percussionist's (engine ADR 0100), and "this turn".
	var exile: ExileTopOfLibraryEffect = ExileTopOfLibraryEffect.new()
	exile.amount = Scenario.constant(1)
	exile.players = YouSelection.new()
	var until_next: MayPlayExiledEffect = MayPlayExiledEffect.new()
	until_next.selection = MovedCardsSelection.new()
	var this_turn: MayPlayExiledEffect = MayPlayExiledEffect.new()
	this_turn.selection = MovedCardsSelection.new()
	this_turn.duration = MayPlayExiledEffect.Duration.THIS_TURN
	var two: ExileTopOfLibraryEffect = ExileTopOfLibraryEffect.new()
	two.amount = Scenario.constant(2)
	two.players = YouSelection.new()

	assert_eq(AbilityText.of_ability(Scenario.triggered(Scenario.dies(IsSourceFilter.new()), [exile, until_next]),
		"this creature"),
		"When this creature dies, exile the top card of your library. You may play it until the end of your next turn.")
	assert_eq(AbilityText.effect_of(Scenario.triggered(Scenario.dies(IsSourceFilter.new()), [exile, this_turn]),
		"this creature"), "Exile the top card of your library. You may play it this turn.")
	assert_eq(AbilityText.effect_of(Scenario.triggered(Scenario.dies(IsSourceFilter.new()), [two]), "this creature"),
		"Exile the top two cards of your library.")


func test_evolves_parts_are_worded_as_its_reminder_says() -> void:
	# CR 702.100a, as a Modification that copied its trigger, condition and effect would read.
	var evolve: EvolveAbility = EvolveAbility.new()
	var parts: TriggeredAbility = Scenario.triggered(evolve.trigger, evolve.effects, [], evolve.condition)

	assert_eq(AbilityText.of_ability(parts, "this creature"), "Whenever a creature you control enters, "
		+ "if that creature has greater power or toughness than this creature, put a +1/+1 counter on this creature.")


func test_a_power_bound_from_a_value_is_worded_inline_and_one_more_as_greater_than() -> void:
	var creature: MmFilter = Scenario.of_type(CardType.CREATURE)
	var its_power: PowerValue = PowerValue.new()
	its_power.selection = SourceSelection.new()
	var its_toughness: ToughnessValue = ToughnessValue.new()
	its_toughness.selection = SourceSelection.new()
	var greater: PowerFilter = Scenario.power_from(Scenario.sum([its_power, Scenario.constant(1)]), PowerFilter.Comparison.OR_GREATER)

	assert_eq(AbilityText.things(Scenario.all_of([creature, Scenario.power_from(Scenario.constant(2))])),
		"creatures with power 2 or less")
	assert_eq(AbilityText.things(Scenario.all_of([creature, Scenario.power_from(Scenario.domain())])),
		"creatures with power less than or equal to the number of basic land types among lands you control")
	assert_eq(AbilityText.things(Scenario.all_of([creature, greater])), "creatures with power greater than its power")
	assert_eq(AbilityText.things(Scenario.all_of([creature, Scenario.toughness_from(its_toughness, ToughnessFilter.Comparison.OR_GREATER)])),
		"creatures with toughness greater than or equal to its toughness", "\"It\" is the source, with no card to name it.")


func test_a_creature_attacking_alone_is_worded_as_exalted_reminds_it() -> void:
	var alone: AttackersDeclaredTrigger = AttackersDeclaredTrigger.new()
	alone.filter = Scenario.of_type(CardType.CREATURE)
	alone.alone = true
	var pump: CreateContinuousEffect = Scenario.until_end_of_turn(Scenario.modify_pt(1, 1, TriggeringObjectSelection.new()))

	assert_eq(AbilityText.of_ability(Scenario.triggered(alone, [pump]), "this creature"),
		"Whenever a creature you control attacks alone, that creature gets +1/+1 until end of turn.")


# --- Emblems and Potions (ADR 0036) ----------------------------------------------------

func test_a_sacrifice_effect_says_who_sacrifices_what() -> void:
	# Agent of the Fates's (CR 701.21a).
	var two_artifacts: SacrificeEffect = Scenario.sacrifice(Scenario.you(), Scenario.of_type(MmCardTypes.CardType.ARTIFACT), 2)

	assert_eq(AbilityText.of_ability(Scenario.free_edict().abilities[0], "this spell"), "Each opponent sacrifices a creature.")
	assert_eq(AbilityText.of_ability(Scenario.triggered(Scenario.enters(IsSourceFilter.new()), [two_artifacts]),
		"this creature"), "When this creature enters, sacrifice two artifacts.")


func test_an_ability_that_costs_less_by_another_value_says_what_x_is() -> void:
	var ability: ActivatedAbility = Scenario.regenerate_ability(Scenario.mana_cost(3))
	ability.generic_reduction = Scenario.count_yours(Scenario.of_type(CardType.ARTIFACT))

	assert_eq(AbilityText.of_ability(ability, "this creature"),
		"{3}: Regenerate this creature. This ability costs {X} less to activate, where X is the number of artifacts you control.")


func test_a_spell_that_costs_less_for_each_card_of_a_kind_in_your_graveyard_says_so() -> void:
	# Chitin Gravestalker's "for each artifact and/or creature card in your graveyard": "or"
	# means the same, since an artifact creature card is counted once either way.
	var filter: AnyOfFilter = Scenario.any_of([Scenario.of_type(CardType.ARTIFACT), Scenario.of_type(CardType.CREATURE)])
	var reduction: CostReductionAbility = Scenario.cost_reduction(Scenario.cards_in_graveyard(Whose.YOU, filter))
	var threshold: ValueAtLeastCondition = Scenario.at_least(Scenario.cards_in_graveyard(Whose.YOU, Scenario.of_type(CardType.CREATURE)), 3)
	var bird: ContinuousStaticAbility = Scenario.continuous_static([Scenario.modify_pt(1, 1, SourceSelection.new())], threshold)

	assert_eq(AbilityText.of_ability(reduction, "this spell"),
		"This spell costs {1} less to cast for each artifact or creature card in your graveyard.")
	assert_eq(AbilityText.of_ability(bird, "this creature"),
		"This creature gets +1/+1 as long as there are three or more creature cards in your graveyard.")


func test_a_spell_that_costs_less_by_another_value_says_what_x_is() -> void:
	var reduction: CostReductionAbility = Scenario.cost_reduction(Scenario.count_yours(Scenario.of_type(CardType.ARTIFACT)))

	assert_eq(AbilityText.of_ability(reduction, "this spell"),
		"This spell costs {X} less to cast, where X is the number of artifacts you control.")


func test_an_alternative_cost_says_what_is_paid_rather_than_the_mana_cost() -> void:
	# Zahid's (engine ADR 0093).
	var djinn: MmCardDefinition = Scenario.djinn()

	assert_eq(AbilityText.of_ability(djinn.abilities[0], "this spell"),
		"You may pay {3}{W} and tap an untapped artifact you control rather than pay this spell's mana cost.")


func test_a_reflexive_trigger_after_a_you_may_says_when_you_do_and_names_its_own_target() -> void:
	# Kishla Trawlers's (CR 603.12, engine ADR 0088).
	var trawler: MmCardDefinition = Scenario.trawler()
	var enters: TriggeredAbility = trawler.abilities[0] as TriggeredAbility
	var reflexive: TriggeredAbility = ((enters.effects[0] as MayPayEffect).effect as ReflexiveTriggerEffect).ability

	assert_eq(AbilityText.of_ability(enters, "this creature"), "When this creature enters, you may exile a creature card "
		+ "from your graveyard. When you do, return target instant or sorcery card from your graveyard to your hand.")
	assert_eq(AbilityText.effect_of(reflexive, "this creature"),
		"Return target instant or sorcery card from your graveyard to your hand.", "On the stack it says what it does.")
	assert_eq(AbilityText.of_ability(reflexive, "this creature"),
		"When you do, return target instant or sorcery card from your graveyard to your hand.")
	assert_eq(AbilityText.cost_words(Scenario.exile_from_graveyard(), "this creature"), "Exile a creature card from your graveyard")


func test_putting_a_card_from_the_hand_on_the_bottom_is_worded_as_oracle_does() -> void:
	# Fire Prophecy's (engine ADR 0088's tenth addendum).
	var prophecy: MmCardDefinition = Scenario.free_prophecy()

	assert_eq(AbilityText.of_card(prophecy.abilities, prophecy.card_types, prophecy.supertypes, "Prophecy"),
		"Prophecy deals 3 damage to target creature. You may put a card from your hand on the bottom of your library. "
		+ "If you do, draw a card.")
	assert_eq(AbilityText.cost_words(Scenario.put_from_hand_on_bottom(), "this spell"),
		"Put a card from your hand on the bottom of your library")


func test_equip_prints_as_a_keyword_with_its_cost_and_on_the_stack_as_what_it_does() -> void:
	var equip: EquipAbility = EquipAbility.new()
	equip.mana_cost = Scenario.mana_cost(1)

	assert_eq(AbilityText.of_ability(equip, "this artifact"), "Equip {1}")
	assert_true(AbilityText.is_keyword(equip))
	assert_eq(AbilityText.effect_of(equip, "this artifact"), "Attach this artifact to target creature you control.")


func test_on_the_stack_an_emblems_ability_reads_without_its_cost_or_restrictions() -> void:
	var electromancers: MmCardDefinition = load("res://content/emblems/electromancers_boon.card")

	assert_eq(AbilityText.effect_of(electromancers.abilities[0], AbilityText.EMBLEM_NOUN), "This emblem deals 3 damage to any target.")


func _yours() -> ControlledByFilter:
	var yours: ControlledByFilter = ControlledByFilter.new()
	yours.whose = Whose.YOU
	return yours


func _attack(whose: Whose) -> AttackersDeclaredTrigger:
	var trigger: AttackersDeclaredTrigger = AttackersDeclaredTrigger.new()
	trigger.whose = whose
	return trigger


func test_flashback_prints_its_cost_with_a_dash_when_it_is_more_than_mana() -> void:
	var life: Array[MmCost] = [Scenario.pay_life(3)]
	var creatures: Array[MmCost] = [Scenario.tap_creatures(3)]
	var one_creature: Array[MmCost] = [Scenario.tap_creatures(1)]
	var white: MmManaCost = Scenario.mana_cost(2, [MmMana.Type.WHITE])
	var blue: MmManaCost = Scenario.mana_cost(1, [MmMana.Type.BLUE])

	assert_eq(AbilityText.of_ability(Scenario.flashback(white), "Daydream"), "Flashback {2}{W}")
	assert_eq(AbilityText.of_ability(Scenario.flashback(blue, life), "Deep Analysis"), "Flashback—{1}{U}, Pay 3 life")
	assert_eq(AbilityText.of_ability(Scenario.flashback(null, creatures), "Group Project"),
		"Flashback—Tap three untapped creatures you control")
	assert_eq(AbilityText.of_ability(Scenario.flashback(null, one_creature), "Sample"), "Flashback—Tap an untapped creature you control")
	assert_true(AbilityText.is_keyword(Scenario.flashback(white)))


func test_escape_prints_its_cost_with_a_dash_and_other_cards_as_oracle_does() -> void:
	# CR 702.138a, engine ADR 0131, as Satyr's Cunning prints it.
	var two_others: Array[MmCost] = [Scenario.exile_other_cards(2)]
	var another: Array[MmCost] = [Scenario.exile_other_cards(1)]
	var red: MmManaCost = Scenario.mana_cost(2, [MmMana.Type.RED])

	assert_eq(AbilityText.of_ability(Scenario.escape(red, two_others), "Satyr's Cunning"),
		"Escape—{2}{R}, Exile two other cards from your graveyard")
	assert_eq(AbilityText.of_ability(Scenario.escape(null, another), "Sample"), "Escape—Exile another card from your graveyard")
	assert_eq(AbilityText.of_ability(Scenario.escape(red), "Sample"), "Escape—{2}{R}")
	assert_true(AbilityText.is_keyword(Scenario.escape(red, two_others)))


func test_reinforce_prints_its_count_and_cost_alone() -> void:
	# CR 702.77a, engine ADR 0114, as Hunting Triad prints it.
	var reinforce: ReinforceAbility = Scenario.reinforce(3, Scenario.mana_cost(3, [MmMana.Type.GREEN]))

	assert_eq(AbilityText.of_ability(reinforce, "Hunting Triad"), "Reinforce 3—{3}{G}")
	assert_true(AbilityText.is_keyword(reinforce))
	var spelled_out: ActivatedAbility = ActivatedAbility.new()
	spelled_out.mana_cost = reinforce.mana_cost
	spelled_out.costs = reinforce.costs
	spelled_out.targets = reinforce.targets
	spelled_out.effects = reinforce.effects
	spelled_out.is_activated_from_hand = true
	assert_eq(AbilityText.of_ability(spelled_out, "Hunting Triad"),
		"{3}{G}, Discard this card: Put three +1/+1 counters on target creature.", "What it stands for.")


func test_a_kindred_card_reads_kindred_before_its_other_card_type() -> void:
	# CR 308, engine ADR 0114: Hunting Triad's type line.
	var triad: MmCardDefinition = load("res://content/cards/morningtide/hunting_triad.card") as MmCardDefinition

	assert_eq(CardLook.of_definition(triad).type_line(), "Kindred Sorcery — Elf")


func test_cycling_prints_its_cost_alone() -> void:
	var cycling: CyclingAbility = Scenario.cycling(Scenario.mana_cost(2))

	var text: String = AbilityText.of_ability(cycling, "Lightshield Parry")

	assert_eq(text, "Cycling {2}", "CR 702.29a: what it does is its Reminder.")
	assert_true(AbilityText.is_keyword(cycling))
	var spelled_out: ActivatedAbility = ActivatedAbility.new()
	spelled_out.mana_cost = Scenario.mana_cost(2)
	spelled_out.costs = cycling.costs
	spelled_out.effects = cycling.effects
	assert_eq(AbilityText.of_ability(spelled_out, "Lightshield Parry"), "{2}, Discard this card: Draw a card.")
	assert_eq(AbilityText.of_card([Scenario.pump_spell("Parry", 2, 2).abilities[0], cycling] as Array[MmAbility],
		[MmCardTypes.CardType.INSTANT] as Array[MmCardTypes.CardType], [] as Array[MmCardTypes.Supertype], "Parry"),
		"Target creature gets +2/+2 until end of turn.\nCycling {2}")


func test_an_ability_that_works_from_the_graveyard_calls_its_card_this_card_from_your_graveyard() -> void:
	# Sanitarium Skeleton's (CR 113.6k, engine ADR 0094), and Cult Conscript's return.
	var skeleton: MmCardDefinition = Scenario.skeleton("Skeleton", Scenario.mana_cost(2, [MmMana.Type.BLACK]))
	var back: ActivatedAbility = Scenario.back_from_the_graveyard(Scenario.mana_cost(1, [MmMana.Type.BLACK]))
	back.effects = [Scenario.return_to_battlefield(SourceSelection.new())]

	assert_eq(AbilityText.of_card(skeleton.abilities, skeleton.card_types, skeleton.supertypes, "Skeleton"),
		"{2}{B}: Return this card from your graveyard to your hand.")
	assert_eq(AbilityText.option_of(skeleton.abilities[0], "this creature"), "{2}{B}: Return this card from your graveyard to your hand.")
	assert_eq(AbilityText.effect_of(skeleton.abilities[0], "this creature"), "Return this card from your graveyard to your hand.")
	assert_eq(AbilityText.of_ability(back, "this creature"), "{1}{B}: Return this card from your graveyard to the battlefield.")
	assert_eq(AbilityText.of_ability(Scenario.activated(Scenario.mana_cost(1), [], [Scenario.return_to_hand(SourceSelection.new())]),
		"this creature"), "{1}: Return this creature to its owner's hand.", "On the battlefield it is still the creature.")


func test_becoming_an_artifact_creature_with_a_base_power_and_toughness_is_one_clause_with_no_duration() -> void:
	# Bring to Life's (CR 205.1b, 611.2a, engine ADR 0091).
	var animate: MmCardDefinition = Scenario.free_animate()
	var both: Array[CardType] = [CardType.ARTIFACT, CardType.CREATURE]

	assert_eq(AbilityText.of_card(animate.abilities, animate.card_types, animate.supertypes, "Animate"),
		"Target noncreature artifact you control becomes a 0/0 artifact creature. Put four +1/+1 counters on it.")
	assert_eq(AbilityText.effect_of(_spell_of([Scenario.indefinitely(Scenario.add_card_types(both, Scenario.targeted(0)))]),
		"this"), "Target creature becomes an artifact creature.", "Alone, with no duration to say.")


## A spell targeting a creature that does [param effects].
func _spell_of(effects: Array[MmEffect]) -> SpellAbility:
	var spell: SpellAbility = SpellAbility.new()
	spell.targets = [Scenario.target(Scenario.of_type(CardType.CREATURE))]
	spell.effects = effects
	return spell


func test_explore_says_who_explores_and_a_map_is_created_by_its_name_alone() -> void:
	# CR 701.44a, 111.10, engine ADR 0090.
	var map: MmCardDefinition = Scenario.map()
	var scout: TriggeredAbility = Scenario.triggered(Scenario.enters(IsSourceFilter.new()), [Scenario.create_tokens(map)])

	assert_eq(AbilityText.of_card(map.abilities, map.card_types, map.supertypes, map.name),
		"{1}, {T}, Sacrifice this token: Target creature you control explores. Activate only as a sorcery.")
	assert_eq(AbilityText.of_ability(scout, "this creature"), "When this creature enters, create a Map token.")
	assert_eq(AbilityText.of_ability(Scenario.explorer().abilities[0], "this creature"),
		"When this creature enters, this creature explores.")


func test_a_food_is_created_by_its_name_alone_and_calls_itself_this_token() -> void:
	# CR 111.10b, as Tough Cookie creates one.
	var food: MmCardDefinition = load("res://content/tokens/food.card")
	var cookie: TriggeredAbility = Scenario.triggered(Scenario.enters(IsSourceFilter.new()), [Scenario.create_tokens(food)])

	assert_eq(AbilityText.of_card(food.abilities, food.card_types, food.supertypes, food.name),
		"{2}, {T}, Sacrifice this token: You gain 3 life.")
	assert_eq(AbilityText.of_ability(cookie, "this creature"), "When this creature enters, create a Food token.")


func test_a_lander_is_created_by_its_name_alone_and_calls_itself_this_token() -> void:
	# CR 111.10, as Galactic Wayfarer creates one.
	var lander: MmCardDefinition = load("res://content/tokens/lander.card")
	var wayfarer: TriggeredAbility = Scenario.triggered(Scenario.enters(IsSourceFilter.new()), [Scenario.create_tokens(lander)])

	assert_eq(AbilityText.of_card(lander.abilities, lander.card_types, lander.supertypes, lander.name),
		"{2}, {T}, Sacrifice this token: Search your library for a basic land card, put it onto the battlefield tapped, then shuffle.")
	assert_eq(AbilityText.of_ability(wayfarer, "this creature"), "When this creature enters, create a Lander token.")


func test_ward_prints_its_cost_alone_and_on_the_stack_as_what_it_does() -> void:
	var ward: WardAbility = Scenario.ward(Scenario.mana_cost(2))

	assert_eq(AbilityText.of_ability(ward, "this creature"), "Ward {2}", "CR 702.21a: what it does is its Reminder.")
	assert_true(AbilityText.is_keyword(ward))
	assert_eq(AbilityText.effect_of(ward, "this creature"), "Counter that spell or ability unless its controller pays {2}.")
	var spelled_out: TriggeredAbility = Scenario.triggered(ward.trigger, ward.effects)
	assert_eq(AbilityText.of_ability(spelled_out, "this creature"),
		"Whenever this creature becomes the target of a spell or ability an opponent controls, "
		+ "counter that spell or ability unless its controller pays {2}.")


func test_dealing_combat_damage_to_a_player_is_worded() -> void:
	# Briar Hydra's (CR 510.2).
	var hydra: TriggeredAbility = Scenario.triggered(Scenario.deals_combat_damage(),
		[Scenario.put_counters(MmCounter.Kind.PLUS_ONE_PLUS_ONE, 1, Scenario.targeted(0))],
		[Scenario.target(Scenario.creature_you_control())])

	assert_eq(AbilityText.of_ability(Scenario.triggered(Scenario.deals_combat_damage(),
		[Scenario.gain_life(1, Scenario.you())]), "this creature"),
		"Whenever this creature deals combat damage to a player, you gain 1 life.")
	assert_eq(AbilityText.of_ability(hydra, "this creature"),
		"Whenever this creature deals combat damage to a player, put a +1/+1 counter on target creature you control.")
	assert_eq(AbilityText.of_ability(Scenario.triggered(Scenario.deals_combat_damage(Scenario.of_type(CardType.CREATURE)),
		[Scenario.gain_life(1, Scenario.you())]), "Sample"),
		"Whenever a creature deals combat damage to a player, you gain 1 life.")


func test_becoming_tapped_is_worded() -> void:
	var gain: Array[MmEffect] = [Scenario.gain_life(1, Scenario.you())]
	var counter: Array[MmEffect] = [Scenario.put_counters(MmCounter.Kind.PLUS_ONE_PLUS_ONE, 1, TriggeringObjectSelection.new())]
	var creature: MmFilter = Scenario.of_type(CardType.CREATURE)

	assert_eq(AbilityText.of_ability(Scenario.triggered(Scenario.becomes_tapped(), gain), "this creature"),
		"Whenever this creature becomes tapped, you gain 1 life.")
	assert_eq(AbilityText.of_ability(Scenario.triggered(Scenario.becomes_tapped(creature, Whose.YOU), counter), "Sample"),
		"Whenever a creature you control becomes tapped, put a +1/+1 counter on that creature.")
	assert_eq(AbilityText.of_ability(Scenario.triggered(Scenario.becomes_tapped(creature, Whose.OPPONENT), gain), "Sample"),
		"Whenever a creature an opponent controls becomes tapped, you gain 1 life.")


func test_counters_being_put_on_a_permanent_are_worded_one_or_more() -> void:
	var gain: Array[MmEffect] = [Scenario.gain_life(1, Scenario.you())]
	var creature: MmFilter = Scenario.of_type(CardType.CREATURE)
	var minus: CountersPutTrigger = Scenario.counters_put(creature, Whose.OPPONENT, MmCounter.Kind.MINUS_ONE_MINUS_ONE)

	assert_eq(AbilityText.of_ability(Scenario.triggered(Scenario.counters_put(), gain), "this creature"),
		"Whenever one or more +1/+1 counters are put on this creature, you gain 1 life.")
	assert_eq(AbilityText.of_ability(Scenario.triggered(Scenario.counters_put(creature, Whose.YOU), gain), "Sample"),
		"Whenever one or more +1/+1 counters are put on a creature you control, you gain 1 life.")
	assert_eq(AbilityText.of_ability(Scenario.triggered(minus, gain), "Sample"),
		"Whenever one or more -1/-1 counters are put on a creature an opponent controls, you gain 1 life.")


func test_gaining_life_is_worded_for_whose_life() -> void:
	var draw: Array[MmEffect] = [Scenario.draw_cards(1, Scenario.you())]

	assert_eq(AbilityText.of_ability(Scenario.triggered(Scenario.life_gained(), draw), "this creature"),
		"Whenever you gain life, draw a card.")
	assert_eq(AbilityText.of_ability(Scenario.triggered(Scenario.life_gained(Whose.OPPONENT), draw), "Sample"),
		"Whenever an opponent gains life, draw a card.")
	assert_eq(AbilityText.of_ability(Scenario.triggered(Scenario.life_gained(Whose.ANY), draw), "Sample"),
		"Whenever a player gains life, draw a card.")


func test_an_nth_spell_each_turn_is_worded_with_its_ordinal() -> void:
	var gain: Array[MmEffect] = [Scenario.gain_life(1, Scenario.you())]

	assert_eq(AbilityText.of_ability(Scenario.triggered(Scenario.nth_spell(2), gain), "this creature"),
		"Whenever you cast your second spell each turn, you gain 1 life.")
	assert_eq(AbilityText.of_ability(Scenario.triggered(Scenario.nth_spell(3, Whose.OPPONENT), gain), "Sample"),
		"Whenever an opponent casts their third spell each turn, you gain 1 life.")
	assert_eq(AbilityText.of_ability(Scenario.triggered(Scenario.nth_spell(2, Whose.ANY), gain), "Sample"),
		"Whenever a player casts their second spell each turn, you gain 1 life.")


func test_a_card_drawn_is_worded_with_whose_and_any_ordinal() -> void:
	var gain: Array[MmEffect] = [Scenario.gain_life(1, Scenario.you())]

	assert_eq(AbilityText.of_ability(Scenario.triggered(Scenario.draws(2), gain), "this creature"),
		"Whenever you draw your second card each turn, you gain 1 life.")
	assert_eq(AbilityText.of_ability(Scenario.triggered(Scenario.draws(3, Whose.OPPONENT), gain), "Sample"),
		"Whenever an opponent draws their third card each turn, you gain 1 life.")
	assert_eq(AbilityText.of_ability(Scenario.triggered(Scenario.draws(), gain), "Sample"),
		"Whenever you draw a card, you gain 1 life.")
	assert_eq(AbilityText.of_ability(Scenario.triggered(Scenario.draws(0, Whose.ANY), gain), "Sample"),
		"Whenever a player draws a card, you gain 1 life.")


func test_a_spell_cast_during_whose_turn_says_so() -> void:
	var gain: Array[MmEffect] = [Scenario.gain_life(1, Scenario.you())]
	var theirs: SpellCastTrigger = Scenario.during_turn(Scenario.casts(null, Whose.OPPONENT), Whose.YOU)

	assert_eq(AbilityText.of_ability(Scenario.cutthroat().abilities[0], "this creature"),
		"Whenever you cast a spell during an opponent's turn, you gain 1 life.")
	assert_eq(AbilityText.of_ability(Scenario.triggered(theirs, gain), "Sample"),
		"Whenever an opponent casts a spell during your turn, you gain 1 life.")


func test_you_may_pay_mana_is_worded_with_its_symbols() -> void:
	var paying: MayPayEffect = Scenario.may_pay_mana(Scenario.mana_cost(1), Scenario.gain_life(3, Scenario.you()))

	assert_eq(AbilityText.of_ability(Scenario.triggered(Scenario.enters(IsSourceFilter.new()), [paying]), "this creature"),
		"When this creature enters, you may pay {1}. If you do, you gain 3 life.")


func test_discarding_is_worded_as_drawing_is() -> void:
	var rummage: SpellAbility = SpellAbility.new()
	rummage.effects = [Scenario.discard(), Scenario.discard(2, EachOpponentSelection.new())]

	assert_eq(AbilityText.of_ability(rummage, "Sample"), "Discard a card. Each opponent discards two cards.")


func test_typecycling_prints_its_type_attached_to_cycling_and_its_cost() -> void:
	var landcycling: CyclingAbility = Scenario.landcycling(Scenario.mana_cost(1, [MmMana.Type.GREEN]))
	var plains: HasSubtypeFilter = HasSubtypeFilter.new()
	plains.subtype = "Plains"
	var plainscycling: CyclingAbility = Scenario.cycling(Scenario.mana_cost(2))
	plainscycling.search = plains

	var text: String = AbilityText.of_ability(landcycling, "Topiary Panther")

	assert_eq(text, "Basic landcycling {1}{G}", "CR 702.29e: what it does is its Reminder.")
	assert_true(AbilityText.is_keyword(landcycling))
	assert_eq(AbilityText.of_ability(plainscycling, "Sample"), "Plainscycling {2}")
	var spelled_out: ActivatedAbility = ActivatedAbility.new()
	spelled_out.mana_cost = Scenario.mana_cost(1, [MmMana.Type.GREEN])
	spelled_out.costs = landcycling.costs
	spelled_out.effects = landcycling.effects
	assert_eq(AbilityText.of_ability(spelled_out, "Topiary Panther"),
		"{1}{G}, Discard this card: Search your library for a basic land card, reveal it, put it into your hand, then shuffle.")


func test_an_activated_ability_can_cost_life() -> void:
	var ability: ActivatedAbility = ActivatedAbility.new()
	ability.mana_cost = Scenario.mana_cost(1)
	ability.costs = [TapCost.new(), Scenario.pay_life(1)]
	ability.effects = [Scenario.draw_cards(1, Scenario.you())]

	assert_eq(AbilityText.of_ability(ability, "this artifact"), "{1}, {T}, Pay 1 life: Draw a card.")


func test_a_power_filter_is_worded_after_its_noun() -> void:
	var creature: MmFilter = Scenario.of_type(CardType.CREATURE)
	var greater: PowerFilter = Scenario.power(3, PowerFilter.Comparison.OR_GREATER)

	assert_eq(AbilityText.things(Scenario.all_of([creature, Scenario.power(2)])), "creatures with power 2 or less")
	assert_eq(AbilityText.things(Scenario.all_of([creature, greater])), "creatures with power 3 or greater")
	assert_eq(AbilityText.things(Scenario.all_of([creature, Scenario.is_not(greater)])), "creatures with power 2 or less",
		"Not 3 or greater is 2 or less.")



func test_a_toughness_filter_is_worded_after_its_noun() -> void:
	var creature: MmFilter = Scenario.of_type(CardType.CREATURE)
	var greater: ToughnessFilter = Scenario.toughness(4, ToughnessFilter.Comparison.OR_GREATER)

	assert_eq(AbilityText.things(Scenario.all_of([creature, greater])), "creatures with toughness 4 or greater")
	assert_eq(AbilityText.things(Scenario.all_of([creature, Scenario.toughness(2)])), "creatures with toughness 2 or less")
	assert_eq(AbilityText.things(Scenario.all_of([creature, Scenario.is_not(greater)])), "creatures with toughness 3 or less",
		"Not 4 or greater is 3 or less.")
	assert_eq(AbilityText.things(Scenario.all_of([creature, Scenario.is_not(Scenario.toughness(2))])),
		"creatures with toughness 3 or greater")


func test_a_bound_from_a_value_is_worded_inline_and_the_x_paid_as_x() -> void:
	var creature: MmFilter = Scenario.of_type(CardType.CREATURE)
	var domain_or_greater: ToughnessFilter = Scenario.toughness_from(Scenario.domain(), ToughnessFilter.Comparison.OR_GREATER)

	assert_eq(AbilityText.things(Scenario.all_of([creature, Scenario.is_not(domain_or_greater)])),
		"creatures with toughness less than the number of basic land types among lands you control")
	assert_eq(AbilityText.things(Scenario.all_of([creature, Scenario.toughness_from(Scenario.domain())])),
		"creatures with toughness less than or equal to the number of basic land types among lands you control",
		"A number in words is not followed by \"or less\".")
	assert_eq(AbilityText.things(Scenario.all_of([creature, Scenario.toughness_from(Scenario.constant(2))])),
		"creatures with toughness 2 or less")
	assert_eq(AbilityText.things(Scenario.all_of([creature, Scenario.toughness_from(Scenario.paid_x())])),
		"creatures with toughness X or less")
	assert_eq(AbilityText.things(Scenario.all_of([creature,
		Scenario.is_not(Scenario.mana_value_from(Scenario.domain(), ManaValueFilter.Comparison.OR_GREATER))])),
		"creatures with mana value less than the number of basic land types among lands you control")


func test_a_mana_value_filter_is_worded_after_its_noun() -> void:
	var greater: ManaValueFilter = Scenario.mana_value(4, ManaValueFilter.Comparison.OR_GREATER)
	var creature: MmFilter = Scenario.of_type(CardType.CREATURE)

	assert_eq(AbilityText.things(Scenario.all_of([creature, Scenario.mana_value(2)])), "creatures with mana value 2 or less")
	assert_eq(AbilityText.things(Scenario.all_of([creature, greater])), "creatures with mana value 4 or greater")
	assert_eq(AbilityText.things(Scenario.all_of([creature, Scenario.is_not(greater)])), "creatures with mana value 3 or less",
		"Not 4 or greater is 3 or less.")
	assert_eq(AbilityText.things(Scenario.all_of([creature, Scenario.is_not(Scenario.mana_value(2))])),
		"creatures with mana value 3 or greater")


func test_a_mana_value_filter_from_a_value_is_worded_with_its_number_or_x() -> void:
	var creature: MmFilter = Scenario.of_type(CardType.CREATURE)
	var x_or_less: ManaValueFilter = Scenario.mana_value_from(Scenario.paid_x())

	assert_eq(AbilityText.things(Scenario.all_of([creature, Scenario.mana_value_from(Scenario.constant(3))])),
		"creatures with mana value 3 or less")
	assert_eq(AbilityText.things(Scenario.all_of([creature, x_or_less])), "creatures with mana value X or less")
	assert_eq(AbilityText.things(Scenario.all_of([creature,
		Scenario.mana_value_from(Scenario.paid_x(), ManaValueFilter.Comparison.OR_GREATER)])), "creatures with mana value X or greater")
	assert_eq(AbilityText.things(Scenario.all_of([creature, Scenario.is_not(x_or_less)])), "creatures with mana value greater than X",
		"X can't have 1 taken off in words, so not X or less is greater than X.")
	var seeking: SearchLibraryEffect = Scenario.search(Scenario.all_of([Scenario.has_subtype("Equipment"), x_or_less]), 1,
		MmZone.Kind.BATTLEFIELD, false)
	var seeker: TriggeredAbility = Scenario.triggered(Scenario.enters(IsSourceFilter.new()), [Scenario.pay_x(seeking)])
	assert_eq(AbilityText.of_ability(seeker, "this creature"), "When this creature enters, you may pay {X}. If you do, "
		+ "search your library for an Equipment card with mana value X or less, put it onto the battlefield, then shuffle.")


func test_sacrificing_its_source_is_a_cost_named_as_the_source_calls_itself() -> void:
	var ability: MmAbility = Scenario.parcel().abilities[0]

	assert_eq(AbilityText.of_ability(ability, "this artifact"),
		"{0}, {T}, Sacrifice this artifact: This artifact deals 4 damage to target creature.", "CR 701.21a")


func test_mill_from_among_them_and_a_graveyard_count_are_worded_as_oracle_does() -> void:
	# Engine ADR 0080, after Most Decrepit Old Bird // Speak Secrets.
	assert_eq(_text(Scenario.threshold_bird()), "This creature gets +1/+1 as long as there are seven or more cards in your graveyard.")
	assert_eq(_text(Scenario.free_secrets()), "Mill four cards. Put an instant or sorcery card from among them into your hand.")
	assert_eq(_text(Scenario.free_mill("Glimpse", 1)), "Mill a card.")
	assert_eq(_text(Scenario.free_mill("Thought Scour", 2, true)), "Each opponent mills two cards.")


func _text(definition: MmCardDefinition) -> String:
	return CardLook.of_definition(definition).rules_text


func test_a_keyword_whose_instances_each_trigger_is_printed_each_time() -> void:
	# CR 702.108b: each instance of prowess triggers separately.
	var abilities: Array[MmAbility] = [ProwessAbility.new(), ProwessAbility.new()]

	assert_eq(AbilityText.of_card(abilities, [CardType.CREATURE], [], "Monk"), "Prowess, prowess")


func test_attacks_each_combat_if_able() -> void:
	# CR 508.1d, as Juggernaut's, and Feral's Augmentation.
	var abilities: Array[MmAbility] = [AttacksEachCombatAbility.new()]

	assert_eq(AbilityText.of_card(abilities, [CardType.CREATURE], [], "Wolf"), "This creature attacks each combat if able.")


func test_cant_block_this_turn() -> void:
	# CR 509.1a, Arena Athlete's Heroic.
	var scare: MmCardDefinition = Scenario.free_scare()

	assert_eq(AbilityText.of_card(scare.abilities, scare.card_types, scare.supertypes, "Scare"),
		"Target creature can't block this turn.")


func test_a_source_that_sacrifices_itself_is_it() -> void:
	# Engine ADR 0098's addendum: Heartfire Immolator's "It deals damage equal to its power".
	var power: PowerValue = PowerValue.new()
	power.selection = Scenario.sacrificed()
	var damage: DealDamageEffect = DealDamageEffect.new()
	damage.amount = power
	damage.recipients = Scenario.targeted(0)
	var ability: ActivatedAbility = Scenario.activated(Scenario.mana_cost(0), [SacrificeThisCost.new()], [damage],
		[Scenario.target(Scenario.of_type(MmCardTypes.CardType.CREATURE))])

	assert_eq(AbilityText.of_ability(ability, "this creature"),
		"{0}, Sacrifice this creature: This creature deals damage to target creature equal to its power.")


func test_sacrificing_the_permanent_that_grants_an_ability_names_it_mods_and_all() -> void:
	# Citizen's Crowbar: its own face names it, and so does the creature it equips, by the name
	# a Player View gives (MmObjectView.granting_names).
	var prying: ActivatedAbility = Scenario.activated(Scenario.mana_cost(0, [MmMana.Type.WHITE]),
		[TapCost.new(), SacrificeGrantingPermanentCost.new()], [Scenario.destroy(Scenario.targeted(0))],
		[Scenario.target(Scenario.any_of([Scenario.of_type(CardType.ARTIFACT), Scenario.of_type(CardType.ENCHANTMENT)]))])
	var static_ability: ContinuousStaticAbility = Scenario.continuous_static([Scenario.modify_pt(1, 1, Scenario.attached()),
		Scenario.gain_abilities([prying], Scenario.attached())])
	var no_supertypes: Array[MmCardTypes.Supertype] = []
	var granted: Array[MmAbility] = [prying]

	assert_eq(AbilityText.of_card([static_ability], [CardType.ARTIFACT], no_supertypes, "Citizen's Crowbar"),
		"Equipped creature gets +1/+1. Equipped creature has \"{W}, {T}, Sacrifice Citizen's Crowbar: Destroy target artifact or enchantment.\"")
	assert_eq(AbilityText.of_card(granted, [CardType.CREATURE], no_supertypes, "Citizen Token", {0: "Grand Crowbar"} as Dictionary[int, String]),
		"{W}, {T}, Sacrifice Grand Crowbar: Destroy target artifact or enchantment.")
	assert_eq(AbilityText.option_of(prying, "this creature", MmMana.NO_TYPE, "Grand Crowbar"),
		"{W}, {T}, Sacrifice Grand Crowbar: Destroy target artifact or enchantment.", "Its Option Menu row.")
