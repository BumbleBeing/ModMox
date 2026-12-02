extends GutTest
## The authored Emblems and Potions (ADR 0036, A516 and A517, milestone 17's Playtest Bolt,
## and each Armor's Emblem, game ADR 0106): what each one does when it is used in a game, so
## a changed default or a mis-saved file is caught.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const Step := MmTurn.Step
const EMBLEMS: String = "res://content/emblems/"
const POTIONS: String = "res://content/potions/"


func test_electromancers_boon_costs_red_and_deals_three_damage_once_each_game() -> void:
	var engine: MmEngine = _engine_with(MmMana.Type.RED, [load(EMBLEMS + "electromancers_boon.tres")] as Array[MmCardDefinition], [])
	Scenario.play_until_step(engine, 1, Step.PRECOMBAT_MAIN)
	var boon: int = engine.view_for(engine.hero()).command[0].id
	assert_false(_offers(engine, boon), "It costs {R}.")
	Scenario.play_first_land(engine)

	assert_eq(Scenario.activate(engine, boon, [MmReference.to_player(engine.villain().id)]), "")
	Scenario.resolve_stack(engine)
	Scenario.play_until_step(engine, 3, Step.UPKEEP)

	assert_eq(engine.villain().life, 17)
	assert_eq(engine.view_for(engine.hero()).command[0].name, "Electromancer's Boon")
	assert_false(_offers(engine, boon), "Only once each game, though it could be paid for at instant speed.")


func test_diviners_boon_costs_two_and_blue_and_draws_two_as_a_sorcery_once_each_game() -> void:
	var engine: MmEngine = _engine_with(MmMana.Type.BLUE, [load(EMBLEMS + "diviners_boon.tres")] as Array[MmCardDefinition], [])
	Scenario.play_until_step(engine, 3, Step.PRECOMBAT_MAIN, true)
	var boon: int = engine.view_for(engine.hero()).command[0].id
	Scenario.play_first_land(engine)
	assert_false(_offers(engine, boon), "Two lands do not pay {2}{U}.")
	Scenario.play_until_step(engine, 5, Step.UPKEEP, true)
	assert_false(_offers(engine, boon), "Only as a sorcery.")
	Scenario.play_until_step(engine, 5, Step.PRECOMBAT_MAIN, true)
	Scenario.play_first_land(engine)
	var hand_size: int = engine.hero().hand.size()

	assert_eq(Scenario.activate(engine, boon), "")
	Scenario.resolve_stack(engine)

	assert_eq(engine.hero().hand.size(), hand_size + 2)
	assert_eq(engine.view_for(engine.hero()).command[0].name, "Diviner's Boon")
	Scenario.play_until_step(engine, 7, Step.PRECOMBAT_MAIN, true)
	assert_false(_offers(engine, boon), "Only once each game.")


func test_seers_cuirass_scries_one_each_time_a_creature_you_control_deals_combat_damage_to_a_player() -> void:
	var engine: MmEngine = _engine_with(MmMana.Type.BLUE, [load(EMBLEMS + "seers_cuirass.tres")] as Array[MmCardDefinition], [])
	Scenario.play_until_step(engine, 1, Step.PRECOMBAT_MAIN)
	var emblem: int = engine.view_for(engine.hero()).command[0].id
	assert_eq(Scenario.cast_and_resolve(engine, "Bear"), "")
	var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Bear")
	Scenario.play_until_step(engine, 3, Step.DECLARE_ATTACKERS)

	assert_eq(Scenario.declare_attackers(engine, [bear]), "")
	assert_eq(Scenario.pass_to_scry(engine), "")

	var scry: ScryDecision = engine.pending_decision() as ScryDecision
	assert_eq(scry.card_ids.size(), 1, "Scry 1.")
	assert_eq(engine.game_state().object(scry.stack_object_id).source_object_id, emblem)
	assert_eq(engine.villain().life, 18, "After the Bear's combat damage.")
	assert_eq(engine.view_for(engine.hero()).command[0].name, "Seer's Cuirass")
	Scenario.play_until_step(engine, 5, Step.DECLARE_ATTACKERS)
	assert_eq(Scenario.declare_attackers(engine, [bear]), "")
	assert_eq(Scenario.pass_to_scry(engine), "", "Each time, not once each game.")
	assert_eq(engine.villain().life, 16)


func test_seers_helm_costs_one_and_blue_and_draws_one_as_a_sorcery_once_each_game() -> void:
	var engine: MmEngine = _engine_with(MmMana.Type.BLUE, [load(EMBLEMS + "seers_helm.tres")] as Array[MmCardDefinition], [])
	Scenario.play_until_step(engine, 1, Step.PRECOMBAT_MAIN)
	var emblem: int = engine.view_for(engine.hero()).command[0].id
	Scenario.play_first_land(engine)
	assert_false(_offers(engine, emblem), "One land does not pay {1}{U}.")
	Scenario.play_until_step(engine, 3, Step.PRECOMBAT_MAIN, true)
	Scenario.play_first_land(engine)
	Scenario.play_until_step(engine, 5, Step.UPKEEP, true)
	assert_false(_offers(engine, emblem), "Only as a sorcery, though two lands pay {1}{U}.")
	Scenario.play_until_step(engine, 5, Step.PRECOMBAT_MAIN)
	var hand_size: int = engine.hero().hand.size()

	assert_eq(Scenario.activate(engine, emblem), "", "Two lands pay {1}{U}.")
	Scenario.resolve_stack(engine)

	assert_eq(engine.hero().hand.size(), hand_size + 1)
	assert_eq(engine.view_for(engine.hero()).command[0].name, "Seer's Helm")
	Scenario.play_until_step(engine, 7, Step.PRECOMBAT_MAIN, true)
	assert_false(_offers(engine, emblem), "Only once each game.")


func test_seers_greaves_costs_blue_and_puts_a_sorcerer_role_on_your_creature_as_a_sorcery_once_each_game() -> void:
	var engine: MmEngine = _engine_with(MmMana.Type.BLUE, [load(EMBLEMS + "seers_greaves.tres")] as Array[MmCardDefinition], [])
	Scenario.play_until_step(engine, 1, Step.PRECOMBAT_MAIN)
	var emblem: int = engine.view_for(engine.hero()).command[0].id
	assert_eq(Scenario.cast_and_resolve(engine, "Bear"), "")
	var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Bear")
	assert_false(_offers(engine, emblem), "It costs {U}.")
	Scenario.play_first_land(engine)
	assert_true(_offers(engine, emblem), "One land pays {U}.")
	Scenario.play_until_step(engine, 3, Step.UPKEEP)
	assert_false(_offers(engine, emblem), "Only as a sorcery.")
	Scenario.play_until_step(engine, 3, Step.PRECOMBAT_MAIN)

	assert_eq(Scenario.activate(engine, emblem, [MmReference.to_object(bear)]), "")
	Scenario.resolve_stack(engine)

	var role: int = Scenario.tokens_on_battlefield(engine)[0]
	assert_eq(Scenario.now(engine, role).name, "Sorcerer Role")
	assert_eq(Scenario.now(engine, role).subtypes, ["Aura", "Role"] as Array[String])
	assert_eq(engine.game_state().object(role).attached_to_object_id, bear)
	assert_eq(Scenario.pt(engine, bear), [3, 3])
	var definition: MmCardDefinition = load("res://content/tokens/sorcerer_role.tres") as MmCardDefinition
	assert_eq(AbilityText.of_card(definition.abilities, definition.card_types, definition.supertypes, definition.name),
		"Enchant creature\nEnchanted creature gets +1/+1. Enchanted creature has \"Whenever this creature attacks, scry 1.\"")
	Scenario.pass_until_step(engine, Step.DECLARE_ATTACKERS)
	assert_eq(Scenario.declare_attackers(engine, [bear]), "")
	assert_eq(Scenario.pass_to_scry(engine), "")
	var scry: ScryDecision = engine.pending_decision() as ScryDecision
	assert_eq(scry.card_ids.size(), 1, "The Bear's own \"Whenever this creature attacks, scry 1.\"")
	assert_eq(engine.game_state().object(scry.stack_object_id).source_object_id, bear)
	Scenario.play_until_step(engine, 5, Step.PRECOMBAT_MAIN, true)
	assert_false(_offers(engine, emblem), "Only once each game.")


func test_lionsguard_helm_costs_one_and_white_and_reveals_a_creature_from_the_top_five_as_a_sorcery_once_each_game() -> void:
	var engine: MmEngine = _engine_with(MmMana.Type.WHITE, [load(EMBLEMS + "lionsguard_helm.tres")] as Array[MmCardDefinition], [])
	Scenario.play_until_step(engine, 1, Step.PRECOMBAT_MAIN)
	var emblem: int = engine.view_for(engine.hero()).command[0].id
	Scenario.play_first_land(engine)
	assert_false(_offers(engine, emblem), "One land does not pay {1}{W}.")
	Scenario.play_until_step(engine, 3, Step.PRECOMBAT_MAIN, true)
	Scenario.play_first_land(engine)
	Scenario.play_until_step(engine, 5, Step.UPKEEP, true)
	assert_false(_offers(engine, emblem), "Only as a sorcery, though two lands pay {1}{W}.")
	Scenario.play_until_step(engine, 5, Step.PRECOMBAT_MAIN)
	var top: Array[int] = engine.hero().library.object_ids().slice(0, 5)
	var hand: int = engine.hero().hand.size()

	assert_eq(Scenario.activate(engine, emblem), "", "Two lands pay {1}{W}.")
	Scenario.autoplay(engine, func(running: MmEngine) -> bool: return running.pending_decision() is ChooseLookedAtCardsDecision)
	var look: ChooseLookedAtCardsDecision = engine.pending_decision() as ChooseLookedAtCardsDecision
	assert_not_null(look)
	assert_eq(look.card_ids, top, "The top five.")
	assert_eq(look.most, 1)
	for id: int in top:
		assert_eq(look.candidate_ids.has(id), _characteristics(engine, id).has_card_type(MmCardTypes.CardType.CREATURE),
			"Only a creature card may be taken.")
	var bear: int = look.candidate_ids[0]
	assert_eq(engine.submit([bear]), "")

	assert_eq(engine.hero().hand.size(), hand + 1)
	assert_true(Scenario.names(engine, engine.hero().hand).has("Bear"))
	var taken: Array[bool] = []
	for event: MmEvent in Scenario.events_of(engine, ZoneChangeEvent):
		if (event as ZoneChangeEvent).reason == ZoneChangeEvent.Reason.LOOK:
			taken.append((event as ZoneChangeEvent).revealed)
	assert_eq(taken, [true] as Array[bool], "Revealed as it is put into the hand.")
	var library: Array[int] = engine.hero().library.object_ids()
	var bottom: Array[int] = library.slice(library.size() - 4)
	var rest: Array[int] = top.duplicate()
	rest.erase(bear)
	bottom.sort()
	rest.sort()
	assert_eq(bottom, rest, "The rest on the bottom.")
	assert_eq(engine.view_for(engine.hero()).command[0].name, "Lionsguard Helm")
	Scenario.play_until_step(engine, 7, Step.PRECOMBAT_MAIN, true)
	assert_false(_offers(engine, emblem), "Only once each game.")


func test_lionsguard_cuirass_costs_nothing_and_gives_creatures_entering_this_turn_a_counter_as_a_sorcery_once_each_game() -> void:
	var engine: MmEngine = _engine_with(MmMana.Type.WHITE, [load(EMBLEMS + "lionsguard_cuirass.tres")] as Array[MmCardDefinition], [])
	Scenario.play_until_step(engine, 1, Step.UPKEEP)
	var emblem: int = engine.view_for(engine.hero()).command[0].id
	assert_false(_offers(engine, emblem), "Only as a sorcery.")
	Scenario.play_until_step(engine, 1, Step.PRECOMBAT_MAIN)
	assert_true(_offers(engine, emblem), "It costs {0}, so with no land.")

	assert_eq(Scenario.activate(engine, emblem), "")
	Scenario.resolve_stack(engine)
	assert_eq(Scenario.cast_and_resolve(engine, "Bear"), "")

	var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Bear")
	assert_eq(Scenario.counters_on(engine, bear, MmCounter.Kind.PLUS_ONE_PLUS_ONE), 1)
	assert_eq(Scenario.pt(engine, bear), [3, 3])
	assert_eq(engine.view_for(engine.hero()).command[0].name, "Lionsguard Cuirass")
	Scenario.play_until_step(engine, 3, Step.PRECOMBAT_MAIN)
	assert_eq(engine.game_state().replacement_effects.size(), 0, "Until end of turn.")
	assert_false(_offers(engine, emblem), "Only once each game.")


func test_lionsguard_greaves_costs_white_and_puts_a_royal_role_on_your_creature_as_a_sorcery_once_each_game() -> void:
	var engine: MmEngine = _engine_with(MmMana.Type.WHITE, [load(EMBLEMS + "lionsguard_greaves.tres")] as Array[MmCardDefinition], [])
	Scenario.play_until_step(engine, 1, Step.PRECOMBAT_MAIN)
	var emblem: int = engine.view_for(engine.hero()).command[0].id
	assert_eq(Scenario.cast_and_resolve(engine, "Bear"), "")
	var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Bear")
	assert_false(_offers(engine, emblem), "It costs {W}.")
	Scenario.play_first_land(engine)
	assert_true(_offers(engine, emblem), "One land pays {W}.")
	Scenario.play_until_step(engine, 3, Step.UPKEEP)
	assert_false(_offers(engine, emblem), "Only as a sorcery.")
	Scenario.play_until_step(engine, 3, Step.PRECOMBAT_MAIN)
	assert_false(Scenario.now(engine, bear).has_ability(WardAbility))

	assert_eq(Scenario.activate(engine, emblem, [MmReference.to_object(bear)]), "")
	Scenario.resolve_stack(engine)

	var role: int = Scenario.tokens_on_battlefield(engine)[0]
	assert_eq(Scenario.now(engine, role).name, "Royal Role")
	assert_eq(Scenario.now(engine, role).subtypes, ["Aura", "Role"] as Array[String])
	assert_eq(engine.game_state().object(role).attached_to_object_id, bear)
	assert_eq(Scenario.pt(engine, bear), [3, 3])
	assert_true(Scenario.now(engine, bear).has_ability(WardAbility), "Enchanted creature has ward {1}.")
	var definition: MmCardDefinition = load("res://content/tokens/royal_role.tres") as MmCardDefinition
	assert_eq(AbilityText.of_card(definition.abilities, definition.card_types, definition.supertypes, definition.name),
		"Enchant creature\nEnchanted creature gets +1/+1. Enchanted creature has ward {1}.")
	Scenario.play_until_step(engine, 5, Step.PRECOMBAT_MAIN, true)
	assert_false(_offers(engine, emblem), "Only once each game.")


## The Husk, a free 0/0, dies as it enters, so it is a creature card in your graveyard. Grave
## Tide mills the opponent two Wolves, and is then an instant card in your graveyard.
func test_gravewatch_helm_costs_one_and_black_and_returns_a_creature_card_from_your_graveyard_as_a_sorcery_once_each_game() -> void:
	var hero_cards: Array[MmCardDefinition] = Scenario.cycled([Scenario.mana_land("Land", MmMana.Type.BLACK, 1),
		Scenario.creature("Husk", 0, 0), Scenario.free_mill("Grave Tide", 2, true)])
	var setup: MmEncounterSetup = Scenario.setup_with(hero_cards, Scenario.copies(Scenario.creature("Wolf", 2, 2), 40))
	setup.hero.emblems = [load(EMBLEMS + "gravewatch_helm.tres")] as Array[MmCardDefinition]
	setup.hero.maximum_hand_size = MmPlayerSetup.NO_MAXIMUM_HAND_SIZE
	var engine: MmEngine = Scenario.find_engine(setup, func(running: MmEngine) -> bool:
		if Scenario.keep_all(running) != "":
			return false
		var held: Array[String] = Scenario.names(running, running.hero().hand)
		return held.count("Land") >= 2 and held.has("Husk") and held.has("Grave Tide"))
	assert_not_null(engine, "No seed gave the needed hand.")
	var hero: MmPlayer = engine.hero()
	Scenario.play_until_step(engine, 1, Step.PRECOMBAT_MAIN)
	var emblem: int = engine.view_for(hero).command[0].id
	assert_eq(Scenario.cast_and_resolve(engine, "Grave Tide"), "")
	assert_eq(Scenario.names(engine, engine.villain().graveyard), ["Wolf", "Wolf"])
	assert_eq(Scenario.cast_and_resolve(engine, "Husk"), "")
	var husk: int = Scenario.card_in_graveyard(engine, hero, "Husk")
	assert_ne(husk, -1, "The 0/0 Husk died.")
	Scenario.play_first_land(engine)
	assert_false(_offers(engine, emblem), "One land does not pay {1}{B}.")
	Scenario.play_until_step(engine, 3, Step.PRECOMBAT_MAIN, true)
	Scenario.play_first_land(engine)
	Scenario.play_until_step(engine, 5, Step.UPKEEP, true)
	assert_false(_offers(engine, emblem), "Only as a sorcery, though two lands pay {1}{B}.")
	Scenario.play_until_step(engine, 5, Step.PRECOMBAT_MAIN)
	var husks_held: int = Scenario.names(engine, hero.hand).count("Husk")

	var decision: PriorityDecision = engine.pending_decision() as PriorityDecision
	assert_eq(engine.submit(Scenario.activate_index(decision, emblem)), "")
	var choice: ChooseTargetDecision = engine.pending_decision() as ChooseTargetDecision
	assert_not_null(choice, "It targets.")
	assert_eq(choice.candidates.size(), 1, "Only a creature card in your graveyard: not your Grave Tide, nor the opponent's Wolves.")
	assert_true(choice.candidates[0].equals(MmReference.to_object(husk)))
	assert_eq(Scenario.choose_target(engine, MmReference.to_object(husk)), "")
	assert_eq(Scenario.auto_pay(engine), "", "Two lands pay {1}{B}.")
	Scenario.resolve_stack(engine)

	assert_eq(Scenario.names(engine, hero.hand).count("Husk"), husks_held + 1)
	assert_eq(Scenario.names(engine, hero.graveyard), ["Grave Tide"])
	assert_eq(engine.view_for(hero).command[0].name, "Gravewatch Helm")
	assert_eq(Scenario.cast_and_resolve(engine, "Husk"), "")
	assert_ne(Scenario.card_in_graveyard(engine, hero, "Husk"), -1, "A creature card is in your graveyard again.")
	Scenario.play_until_step(engine, 7, Step.PRECOMBAT_MAIN, true)
	assert_false(_offers(engine, emblem), "Only once each game.")


## The Husk, a free 0/0, dies as it enters; both players have Husks. Grave Tide mills you three
## cards, putting creature cards into your graveyard without their dying.
func test_gravewatch_cuirass_drains_one_when_a_creature_you_control_dies_only_once_each_turn() -> void:
	var husk: MmCardDefinition = Scenario.creature("Husk", 0, 0)
	var setup: MmEncounterSetup = Scenario.setup_with(Scenario.cycled([husk, husk, Scenario.free_mill("Grave Tide", 3)]),
		Scenario.copies(husk, 40))
	setup.hero.emblems = [load(EMBLEMS + "gravewatch_cuirass.tres")] as Array[MmCardDefinition]
	setup.hero.maximum_hand_size = MmPlayerSetup.NO_MAXIMUM_HAND_SIZE
	var engine: MmEngine = Scenario.find_engine(setup, func(running: MmEngine) -> bool:
		if Scenario.keep_all(running) != "":
			return false
		var held: Array[String] = Scenario.names(running, running.hero().hand)
		return held.count("Husk") >= 3 and held.has("Grave Tide"))
	assert_not_null(engine, "No seed gave the needed hand.")
	var hero: MmPlayer = engine.hero()
	var villain: MmPlayer = engine.villain()
	Scenario.play_until_step(engine, 1, Step.PRECOMBAT_MAIN)
	var emblem: int = engine.view_for(hero).command[0].id
	assert_eq(Scenario.cast_and_resolve(engine, "Grave Tide"), "")
	assert_true(Scenario.names(engine, hero.graveyard).has("Husk"), "A creature card was milled.")
	assert_true(engine.game_state().stack.is_empty(), "A milled creature card did not die.")

	assert_eq(Scenario.cast_and_resolve(engine, "Husk"), "")

	assert_eq(engine.view_for(hero).stack.size(), 1, "The Husk died.")
	assert_eq(engine.game_state().object(engine.view_for(hero).stack[0].id).source_object_id, emblem)
	Scenario.resolve_stack(engine)
	assert_eq([villain.life, hero.life], [19, 21], "Each opponent loses 1 life, and you gain 1 life.")
	var dead: int = Scenario.names(engine, hero.graveyard).count("Husk")
	assert_eq(Scenario.cast_and_resolve(engine, "Husk"), "")
	assert_eq(Scenario.names(engine, hero.graveyard).count("Husk"), dead + 1, "A second Husk died.")
	assert_true(engine.game_state().stack.is_empty(), "Only once each turn.")
	Scenario.play_until_step(engine, 2, Step.PRECOMBAT_MAIN)
	assert_eq(Scenario.cast_and_resolve(engine, "Husk"), "", "The Villain casts a Husk of its own.")
	assert_eq(Scenario.names(engine, villain.graveyard), ["Husk"])
	assert_true(engine.game_state().stack.is_empty(), "Not a creature the Villain controls.")
	Scenario.play_until_step(engine, 3, Step.PRECOMBAT_MAIN)
	assert_eq(Scenario.cast_and_resolve(engine, "Husk"), "")
	Scenario.resolve_stack(engine)
	assert_eq([villain.life, hero.life], [18, 22], "Each turn, not once each game.")
	assert_eq(engine.view_for(hero).command[0].name, "Gravewatch Cuirass")


## The Villain casts a 3/3 Wolf of its own, so the Hero may curse either creature.
func test_gravewatch_greaves_costs_one_and_black_and_puts_a_cursed_role_on_any_creature_as_a_sorcery_once_each_game() -> void:
	var setup: MmEncounterSetup = Scenario.setup_with(
		Scenario.cycled([Scenario.mana_land("Land", MmMana.Type.BLACK, 1), Scenario.creature("Bear", 2, 2)]),
		Scenario.copies(Scenario.creature("Wolf", 3, 3), 40))
	setup.hero.emblems = [load(EMBLEMS + "gravewatch_greaves.tres")] as Array[MmCardDefinition]
	setup.hero.maximum_hand_size = MmPlayerSetup.NO_MAXIMUM_HAND_SIZE
	var engine: MmEngine = Scenario.find_engine(setup, func(running: MmEngine) -> bool:
		if Scenario.keep_all(running) != "":
			return false
		var held: Array[String] = Scenario.names(running, running.hero().hand)
		return held.count("Land") >= 2 and held.has("Bear"))
	assert_not_null(engine, "No seed gave the needed hand.")
	var hero: MmPlayer = engine.hero()
	Scenario.play_until_step(engine, 1, Step.PRECOMBAT_MAIN)
	var emblem: int = engine.view_for(hero).command[0].id
	assert_eq(Scenario.cast_and_resolve(engine, "Bear"), "")
	var bear: int = Scenario.permanent_named(engine, hero.id, "Bear")
	Scenario.play_first_land(engine)
	assert_false(_offers(engine, emblem), "One land does not pay {1}{B}.")
	Scenario.play_until_step(engine, 2, Step.PRECOMBAT_MAIN)
	assert_eq(Scenario.cast_and_resolve(engine, "Wolf"), "", "The Villain casts a Wolf.")
	var wolf: int = Scenario.permanent_named(engine, engine.villain().id, "Wolf")
	Scenario.play_until_step(engine, 3, Step.PRECOMBAT_MAIN)
	Scenario.play_first_land(engine)
	Scenario.play_until_step(engine, 5, Step.UPKEEP)
	assert_false(_offers(engine, emblem), "Only as a sorcery, though two lands pay {1}{B}.")
	Scenario.play_until_step(engine, 5, Step.PRECOMBAT_MAIN)

	var decision: PriorityDecision = engine.pending_decision() as PriorityDecision
	assert_eq(engine.submit(Scenario.activate_index(decision, emblem)), "")
	var choice: ChooseTargetDecision = engine.pending_decision() as ChooseTargetDecision
	assert_not_null(choice, "It targets.")
	var candidates: Array[int] = []
	for candidate: MmReference in choice.candidates:
		candidates.append(candidate.id)
	candidates.sort()
	assert_eq(candidates, [bear, wolf] if bear < wolf else [wolf, bear], "Any creature, the Hero's or the Villain's, and no land.")
	assert_eq(Scenario.choose_target(engine, MmReference.to_object(wolf)), "")
	assert_eq(Scenario.auto_pay(engine), "", "Two lands pay {1}{B}.")
	Scenario.resolve_stack(engine)

	assert_eq(Scenario.tokens_on_battlefield(engine).size(), 1, "The Role stays on the battlefield, attached.")
	if Scenario.tokens_on_battlefield(engine).is_empty():
		return
	var role: int = Scenario.tokens_on_battlefield(engine)[0]
	assert_eq(Scenario.now(engine, role).name, "Cursed Role")
	assert_eq(Scenario.now(engine, role).subtypes, ["Aura", "Role"] as Array[String])
	assert_eq(engine.game_state().object(role).attached_to_object_id, wolf)
	assert_eq(engine.game_state().object(role).controller_id, hero.id)
	assert_eq(Scenario.pt(engine, wolf), [1, 1], "The 3/3 Wolf has base power and toughness 1/1.")
	assert_eq(Scenario.pt(engine, bear), [2, 2])
	var definition: MmCardDefinition = load("res://content/tokens/cursed_role.tres") as MmCardDefinition
	assert_eq(AbilityText.of_card(definition.abilities, definition.card_types, definition.supertypes, definition.name),
		"Enchant creature\nEnchanted creature has base power and toughness 1/1.")
	assert_eq(engine.view_for(hero).command[0].name, "Gravewatch Greaves")
	Scenario.play_until_step(engine, 7, Step.PRECOMBAT_MAIN, true)
	assert_false(_offers(engine, emblem), "Only once each game.")


func test_cindercast_helm_costs_red_and_a_discard_and_draws_one_as_a_sorcery_once_each_game() -> void:
	var engine: MmEngine = _engine_with(MmMana.Type.RED, [load(EMBLEMS + "cindercast_helm.tres")] as Array[MmCardDefinition], [])
	var hero: MmPlayer = engine.hero()
	Scenario.play_until_step(engine, 1, Step.PRECOMBAT_MAIN)
	var emblem: int = engine.view_for(hero).command[0].id
	assert_false(_offers(engine, emblem), "No land pays {R}.")
	Scenario.play_first_land(engine)
	Scenario.play_until_step(engine, 3, Step.UPKEEP)
	assert_false(_offers(engine, emblem), "Only as a sorcery, though a land pays {R}.")
	Scenario.play_until_step(engine, 3, Step.PRECOMBAT_MAIN)
	var hand: Array[int] = hero.hand.object_ids()
	var graveyard: int = hero.graveyard.size()

	assert_eq(engine.submit(Scenario.activate_index(engine.pending_decision() as PriorityDecision, emblem)), "")
	var discard: ChooseCardsToDiscardDecision = engine.pending_decision() as ChooseCardsToDiscardDecision
	assert_not_null(discard, "Which card to discard, as it is paid.")
	if discard == null:
		return
	assert_eq(discard.count, 1)
	assert_eq(discard.candidate_ids, hand, "Any card in hand.")
	assert_eq(engine.submit([hand[0]]), "")
	assert_eq(Scenario.auto_pay(engine), "", "A land pays {R}.")
	Scenario.resolve_stack(engine)

	assert_eq(hero.hand.size(), hand.size(), "One discarded, one drawn.")
	assert_false(hero.hand.object_ids().has(hand[0]), "The discarded card left the hand.")
	assert_eq(hero.graveyard.size(), graveyard + 1)
	assert_eq(engine.view_for(hero).command[0].name, "Cindercast Helm")
	Scenario.play_until_step(engine, 5, Step.PRECOMBAT_MAIN, true)
	assert_false(_offers(engine, emblem), "Only once each game.")


func test_cindercast_cuirass_adds_one_to_each_noncombat_damage_the_heros_sources_deal_and_not_to_combat_damage() -> void:
	var setup: MmEncounterSetup = Scenario.setup_with(
		Scenario.cycled([Scenario.free_shock("Shock", 2), Scenario.creature("Bear", 2, 2)]),
		Scenario.cycled([Scenario.free_shock("Spark", 2)]))
	setup.hero.emblems = [load(EMBLEMS + "cindercast_cuirass.tres")] as Array[MmCardDefinition]
	setup.hero.maximum_hand_size = MmPlayerSetup.NO_MAXIMUM_HAND_SIZE
	var engine: MmEngine = Scenario.find_engine(setup, func(running: MmEngine) -> bool:
		if Scenario.keep_all(running) != "":
			return false
		var held: Array[String] = Scenario.names(running, running.hero().hand)
		return held.count("Shock") >= 2 and held.has("Bear"))
	assert_not_null(engine, "No seed gave the needed hand.")
	var villain: MmReference = MmReference.to_player(engine.villain().id)
	Scenario.play_until_step(engine, 1, Step.PRECOMBAT_MAIN)
	assert_eq(Scenario.cast_and_resolve(engine, "Bear"), "")
	var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Bear")

	assert_eq(Scenario.cast_and_resolve(engine, "Shock", [villain]), "")
	assert_eq(engine.villain().life, 17, "2 damage plus 1.")
	assert_eq(Scenario.cast_and_resolve(engine, "Shock", [villain]), "")
	assert_eq(engine.villain().life, 14, "Each time, with no limit.")
	Scenario.play_until_step(engine, 2, Step.PRECOMBAT_MAIN)
	assert_eq(Scenario.cast_and_resolve(engine, "Spark", [MmReference.to_player(engine.hero().id)]), "")
	assert_eq(engine.hero().life, 18, "A source the Villain controls is not increased.")

	Scenario.play_until_step(engine, 3, Step.DECLARE_ATTACKERS)
	assert_eq(Scenario.declare_attackers(engine, [bear]), "")
	Scenario.play_until_step(engine, 3, Step.END_OF_COMBAT)
	assert_eq(engine.villain().life, 12, "Combat damage is not increased.")
	assert_eq(engine.view_for(engine.hero()).command[0].name, "Cindercast Cuirass")


## The Villain casts a Wolf, which is no target. Doom destroys the Hero's Bear under its Role.
func test_cindercast_greaves_costs_red_and_puts_a_wicked_role_on_your_creature_as_a_sorcery_once_each_game() -> void:
	var setup: MmEncounterSetup = Scenario.setup_with(Scenario.cycled([Scenario.mana_land("Land", MmMana.Type.RED, 1),
		Scenario.creature("Bear", 2, 2), Scenario.free_destroy("Doom")]), Scenario.copies(Scenario.creature("Wolf", 2, 2), 40))
	setup.hero.emblems = [load(EMBLEMS + "cindercast_greaves.tres")] as Array[MmCardDefinition]
	setup.hero.maximum_hand_size = MmPlayerSetup.NO_MAXIMUM_HAND_SIZE
	var engine: MmEngine = Scenario.find_engine(setup, func(running: MmEngine) -> bool:
		if Scenario.keep_all(running) != "":
			return false
		var held: Array[String] = Scenario.names(running, running.hero().hand)
		return held.has("Land") and held.count("Bear") >= 2 and held.has("Doom"))
	assert_not_null(engine, "No seed gave the needed hand.")
	var hero: MmPlayer = engine.hero()
	Scenario.play_until_step(engine, 1, Step.PRECOMBAT_MAIN)
	var emblem: int = engine.view_for(hero).command[0].id
	assert_eq(Scenario.cast_and_resolve(engine, "Bear"), "")
	var bear: int = Scenario.permanent_named(engine, hero.id, "Bear")
	assert_false(_offers(engine, emblem), "It costs {R}.")
	Scenario.play_first_land(engine)
	assert_true(_offers(engine, emblem), "One land pays {R}.")
	Scenario.play_until_step(engine, 2, Step.PRECOMBAT_MAIN)
	assert_eq(Scenario.cast_and_resolve(engine, "Wolf"), "", "The Villain casts a Wolf.")
	Scenario.play_until_step(engine, 3, Step.UPKEEP)
	assert_false(_offers(engine, emblem), "Only as a sorcery.")
	Scenario.play_until_step(engine, 3, Step.PRECOMBAT_MAIN)

	var decision: PriorityDecision = engine.pending_decision() as PriorityDecision
	assert_eq(engine.submit(Scenario.activate_index(decision, emblem)), "")
	var choice: ChooseTargetDecision = engine.pending_decision() as ChooseTargetDecision
	assert_not_null(choice, "It targets.")
	if choice == null:
		return
	assert_eq(choice.candidates.size(), 1, "Only a creature you control, not the Villain's Wolf.")
	assert_eq(Scenario.choose_target(engine, MmReference.to_object(bear)), "")
	assert_eq(Scenario.auto_pay(engine), "")
	Scenario.resolve_stack(engine)

	assert_eq(Scenario.tokens_on_battlefield(engine).size(), 1, "The Role stays on the battlefield, attached.")
	if Scenario.tokens_on_battlefield(engine).is_empty():
		return
	var role: int = Scenario.tokens_on_battlefield(engine)[0]
	assert_eq(Scenario.now(engine, role).name, "Wicked Role")
	assert_eq(Scenario.now(engine, role).subtypes, ["Aura", "Role"] as Array[String])
	assert_eq(engine.game_state().object(role).attached_to_object_id, bear)
	assert_eq(Scenario.pt(engine, bear), [3, 3])
	var definition: MmCardDefinition = load("res://content/tokens/wicked_role.tres") as MmCardDefinition
	assert_eq(AbilityText.of_card(definition.abilities, definition.card_types, definition.supertypes, definition.name),
		"Enchant creature\nEnchanted creature gets +1/+1.\nWhen this Aura is put into a graveyard from the battlefield, each opponent loses 1 life.")
	assert_eq(Scenario.cast_and_resolve(engine, "Doom", [MmReference.to_object(bear)]), "")
	Scenario.resolve_stack(engine)
	assert_eq(engine.villain().life, 19, "The Role went to the graveyard with the Bear, and each opponent lost 1 life.")
	assert_eq(engine.view_for(hero).command[0].name, "Cindercast Greaves")
	Scenario.play_until_step(engine, 5, Step.PRECOMBAT_MAIN, true)
	assert_eq(Scenario.cast_and_resolve(engine, "Bear"), "", "A creature to target again.")
	assert_false(_offers(engine, emblem), "Only once each game.")


## The Hero's deck holds basic Forests, nonbasic Groves that also make green, and Bears.
func test_bramblewrought_helm_costs_one_and_green_and_finds_a_basic_land_as_a_sorcery_once_each_game() -> void:
	var setup: MmEncounterSetup = Scenario.setup_with(Scenario.cycled([Scenario.basic_land("Forest"),
		Scenario.mana_land("Grove", MmMana.Type.GREEN, 1), Scenario.creature("Bear", 2, 2)]), Scenario.cycled([]))
	setup.hero.emblems = [load(EMBLEMS + "bramblewrought_helm.tres")] as Array[MmCardDefinition]
	setup.hero.maximum_hand_size = MmPlayerSetup.NO_MAXIMUM_HAND_SIZE
	var engine: MmEngine = Scenario.find_engine(setup, func(running: MmEngine) -> bool:
		if Scenario.keep_all(running) != "":
			return false
		var held: Array[String] = Scenario.names(running, running.hero().hand)
		return held.count("Forest") + held.count("Grove") >= 2)
	assert_not_null(engine, "No seed gave the needed hand.")
	var hero: MmPlayer = engine.hero()
	Scenario.play_until_step(engine, 1, Step.PRECOMBAT_MAIN)
	var emblem: int = engine.view_for(hero).command[0].id
	Scenario.play_first_land(engine)
	assert_false(_offers(engine, emblem), "One land does not pay {1}{G}.")
	Scenario.play_until_step(engine, 3, Step.PRECOMBAT_MAIN, true)
	Scenario.play_first_land(engine)
	Scenario.play_until_step(engine, 5, Step.UPKEEP, true)
	assert_false(_offers(engine, emblem), "Only as a sorcery, though two lands pay {1}{G}.")
	Scenario.play_until_step(engine, 5, Step.PRECOMBAT_MAIN)
	var forests_held: int = Scenario.names(engine, hero.hand).count("Forest")
	var forests_in_library: int = Scenario.names(engine, hero.library).count("Forest")

	assert_eq(Scenario.activate(engine, emblem), "", "Two lands pay {1}{G}.")
	assert_eq(Scenario.pass_to_search(engine), "")
	var search: ChooseCardsInLibraryDecision = engine.pending_decision() as ChooseCardsInLibraryDecision
	assert_not_null(search, "It searches.")
	if search == null:
		return
	assert_eq(search.most, 1, "A basic land card.")
	var offered: Array[String] = []
	for card: int in search.candidate_ids:
		offered.append(engine.game_state().characteristics_of(engine.game_state().object(card)).name)
	assert_eq(offered.count("Forest"), forests_in_library, "Every basic land card in the library.")
	assert_eq(offered.size(), forests_in_library, "No nonbasic Grove, and no Bear.")
	var log_before: int = engine.game_state().event_log.size()
	assert_eq(engine.submit([search.candidate_ids[0]]), "")
	Scenario.resolve_stack(engine)

	assert_eq(Scenario.names(engine, hero.hand).count("Forest"), forests_held + 1, "Put into the hand.")
	var revealed: bool = false
	var events: Array[MmEvent] = engine.game_state().event_log
	for index: int in range(log_before, events.size()):
		var moved: ZoneChangeEvent = events[index] as ZoneChangeEvent
		if moved != null and moved.reason == ZoneChangeEvent.Reason.SEARCH:
			revealed = moved.revealed
	assert_true(revealed, "Revealed.")
	assert_eq(engine.view_for(hero).command[0].name, "Bramblewrought Helm")
	Scenario.play_until_step(engine, 7, Step.PRECOMBAT_MAIN, true)
	assert_false(_offers(engine, emblem), "Only once each game.")


## The Villain casts a Wolf of its own, and Kitten Call makes the Hero a 1/1 Cat token.
func test_bramblewrought_cuirass_gives_plus_one_and_trample_whenever_a_nontoken_creature_you_control_enters() -> void:
	var cat: MmCardDefinition = load("res://content/tokens/cat_1_1_white.tres") as MmCardDefinition
	var setup: MmEncounterSetup = Scenario.setup_with(
		Scenario.cycled([Scenario.creature("Bear", 2, 2), Scenario.free_tokens("Kitten Call", cat)]),
		Scenario.copies(Scenario.creature("Wolf", 2, 2), 40))
	setup.hero.emblems = [load(EMBLEMS + "bramblewrought_cuirass.tres")] as Array[MmCardDefinition]
	setup.hero.maximum_hand_size = MmPlayerSetup.NO_MAXIMUM_HAND_SIZE
	var engine: MmEngine = Scenario.find_engine(setup, func(running: MmEngine) -> bool:
		if Scenario.keep_all(running) != "":
			return false
		var held: Array[String] = Scenario.names(running, running.hero().hand)
		return held.count("Bear") >= 2 and held.has("Kitten Call"))
	assert_not_null(engine, "No seed gave the needed hand.")
	var hero: MmPlayer = engine.hero()
	Scenario.play_until_step(engine, 1, Step.PRECOMBAT_MAIN)
	var emblem: int = engine.view_for(hero).command[0].id
	assert_eq(Scenario.cast_and_resolve(engine, "Bear"), "")
	var bear: int = Scenario.permanent_named(engine, hero.id, "Bear")

	var choice: ChooseTargetDecision = engine.pending_decision() as ChooseTargetDecision
	assert_not_null(choice, "The Bear entering triggers it, and its target is asked.")
	if choice == null:
		return
	assert_eq(engine.game_state().object(choice.stack_object_id).source_object_id, emblem)
	assert_eq(Scenario.choose_target(engine, MmReference.to_object(bear)), "")
	Scenario.resolve_stack(engine)

	assert_eq(Scenario.pt(engine, bear), [3, 3])
	assert_true(Scenario.now(engine, bear).has_ability(TrampleAbility), "It gains trample.")
	Scenario.play_until_step(engine, 2, Step.PRECOMBAT_MAIN)
	assert_eq(Scenario.pt(engine, bear), [2, 2], "Until end of turn.")
	assert_false(Scenario.now(engine, bear).has_ability(TrampleAbility))
	assert_eq(Scenario.cast_and_resolve(engine, "Wolf"), "", "The Villain casts a Wolf.")
	var wolf: int = Scenario.permanent_named(engine, engine.villain().id, "Wolf")
	assert_true(engine.pending_decision() is PriorityDecision and engine.game_state().stack.is_empty(),
		"Not a creature the Hero controls.")
	Scenario.play_until_step(engine, 3, Step.PRECOMBAT_MAIN)
	assert_eq(Scenario.cast_and_resolve(engine, "Kitten Call"), "")
	assert_eq(Scenario.tokens_on_battlefield(engine).size(), 1, "A Cat token.")
	assert_true(engine.pending_decision() is PriorityDecision and engine.game_state().stack.is_empty(),
		"A token entering does not trigger it.")
	assert_eq(Scenario.cast_and_resolve(engine, "Bear"), "")
	choice = engine.pending_decision() as ChooseTargetDecision
	assert_not_null(choice, "Each time a nontoken creature enters.")
	if choice == null:
		return
	var candidates: Array[int] = []
	for candidate: MmReference in choice.candidates:
		candidates.append(candidate.id)
	assert_eq(candidates.size(), 3, "The two Bears and the Cat, creatures the Hero controls.")
	assert_false(candidates.has(wolf), "Not the Villain's Wolf.")
	assert_eq(Scenario.choose_target(engine, MmReference.to_object(bear)), "")
	Scenario.resolve_stack(engine)
	assert_eq(Scenario.pt(engine, bear), [3, 3])
	assert_eq(engine.view_for(hero).command[0].name, "Bramblewrought Cuirass")


## The Villain casts a Wolf, which is no target.
func test_bramblewrought_greaves_costs_green_and_puts_a_monster_role_on_your_creature_as_a_sorcery_once_each_game() -> void:
	var setup: MmEncounterSetup = Scenario.setup_with(Scenario.cycled([Scenario.mana_land("Land", MmMana.Type.GREEN, 1),
		Scenario.creature("Bear", 2, 2)]), Scenario.copies(Scenario.creature("Wolf", 2, 2), 40))
	setup.hero.emblems = [load(EMBLEMS + "bramblewrought_greaves.tres")] as Array[MmCardDefinition]
	setup.hero.maximum_hand_size = MmPlayerSetup.NO_MAXIMUM_HAND_SIZE
	var engine: MmEngine = Scenario.find_engine(setup, func(running: MmEngine) -> bool:
		if Scenario.keep_all(running) != "":
			return false
		var held: Array[String] = Scenario.names(running, running.hero().hand)
		return held.has("Land") and held.has("Bear"))
	assert_not_null(engine, "No seed gave the needed hand.")
	var hero: MmPlayer = engine.hero()
	Scenario.play_until_step(engine, 1, Step.PRECOMBAT_MAIN)
	var emblem: int = engine.view_for(hero).command[0].id
	assert_eq(Scenario.cast_and_resolve(engine, "Bear"), "")
	var bear: int = Scenario.permanent_named(engine, hero.id, "Bear")
	assert_false(_offers(engine, emblem), "It costs {G}.")
	Scenario.play_first_land(engine)
	assert_true(_offers(engine, emblem), "One land pays {G}.")
	Scenario.play_until_step(engine, 2, Step.PRECOMBAT_MAIN)
	assert_eq(Scenario.cast_and_resolve(engine, "Wolf"), "", "The Villain casts a Wolf.")
	Scenario.play_until_step(engine, 3, Step.UPKEEP)
	assert_false(_offers(engine, emblem), "Only as a sorcery.")
	Scenario.play_until_step(engine, 3, Step.PRECOMBAT_MAIN)
	assert_false(Scenario.now(engine, bear).has_ability(TrampleAbility))

	var decision: PriorityDecision = engine.pending_decision() as PriorityDecision
	assert_eq(engine.submit(Scenario.activate_index(decision, emblem)), "")
	var choice: ChooseTargetDecision = engine.pending_decision() as ChooseTargetDecision
	assert_not_null(choice, "It targets.")
	if choice == null:
		return
	assert_eq(choice.candidates.size(), 1, "Only a creature you control, not the Villain's Wolf.")
	assert_eq(Scenario.choose_target(engine, MmReference.to_object(bear)), "")
	assert_eq(Scenario.auto_pay(engine), "")
	Scenario.resolve_stack(engine)

	assert_eq(Scenario.tokens_on_battlefield(engine).size(), 1, "The Role stays on the battlefield, attached.")
	if Scenario.tokens_on_battlefield(engine).is_empty():
		return
	var role: int = Scenario.tokens_on_battlefield(engine)[0]
	assert_eq(Scenario.now(engine, role).name, "Monster Role")
	assert_eq(Scenario.now(engine, role).subtypes, ["Aura", "Role"] as Array[String])
	assert_eq(engine.game_state().object(role).attached_to_object_id, bear)
	assert_eq(Scenario.pt(engine, bear), [3, 3])
	assert_true(Scenario.now(engine, bear).has_ability(TrampleAbility), "Enchanted creature has trample.")
	var definition: MmCardDefinition = load("res://content/tokens/monster_role.tres") as MmCardDefinition
	assert_eq(AbilityText.of_card(definition.abilities, definition.card_types, definition.supertypes, definition.name),
		"Enchant creature\nEnchanted creature gets +1/+1. Enchanted creature has trample.")
	assert_eq(engine.view_for(hero).command[0].name, "Bramblewrought Greaves")
	Scenario.play_until_step(engine, 5, Step.PRECOMBAT_MAIN, true)
	assert_false(_offers(engine, emblem), "Only once each game.")


func test_playtest_bolt_costs_nothing_and_deals_twenty_damage_with_no_limit() -> void:
	var engine: MmEngine = _engine_with(MmMana.Type.RED, [load(EMBLEMS + "playtest_bolt.tres")] as Array[MmCardDefinition], [])
	Scenario.play_until_step(engine, 1, Step.PRECOMBAT_MAIN)
	var bolt: int = engine.view_for(engine.hero()).command[0].id

	assert_eq(Scenario.activate(engine, bolt, [MmReference.to_player(engine.villain().id)]), "", "It costs {0}.")
	Scenario.resolve_stack(engine)

	assert_eq(engine.villain().life, 0)
	assert_eq(engine.view_for(engine.hero()).command[0].name, "Playtest Bolt")


func test_playtest_bolt_can_be_activated_again_in_the_same_game() -> void:
	var engine: MmEngine = _engine_with(MmMana.Type.RED, [load(EMBLEMS + "playtest_bolt.tres")] as Array[MmCardDefinition], [])
	Scenario.play_until_step(engine, 1, Step.PRECOMBAT_MAIN)
	var bolt: int = engine.view_for(engine.hero()).command[0].id
	Scenario.cast_and_resolve(engine, "Bear")
	var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Bear")
	Scenario.activate(engine, bolt, [MmReference.to_object(bear)])
	Scenario.resolve_stack(engine)

	assert_eq(engine.hero().graveyard.size(), 1, "The Bear died.")
	assert_true(_offers(engine, bolt), "No limit on how often it is activated.")


func test_big_gulp_is_a_common_potion_that_gives_plus_two_plus_two_and_is_used_up() -> void:
	var big_gulp: MmCardDefinition = load(POTIONS + "big_gulp.tres")
	var engine: MmEngine = _engine_with(MmMana.Type.GREEN, [], [big_gulp] as Array[MmCardDefinition])
	Scenario.play_until_step(engine, 1, Step.PRECOMBAT_MAIN)
	Scenario.cast_and_resolve(engine, "Bear")
	var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Bear")
	var potion: MmObjectView = engine.view_for(engine.hero()).potions[0]

	assert_eq(Scenario.activate(engine, potion.id, [MmReference.to_object(bear)]), "")
	Scenario.resolve_stack(engine)

	assert_eq(potion.name, "Big Gulp")
	assert_null(potion.mana_cost, "A Potion has no mana cost.")
	assert_eq(big_gulp.rarity, MmCardDefinition.Rarity.COMMON)
	assert_eq(Scenario.pt(engine, bear), [4, 4] as Array[int])
	assert_eq(engine.used_potion_indexes(engine.hero()), [0] as Array[int])


func test_cardinale_is_a_common_potion_that_gives_target_creature_flying_until_end_of_turn_and_is_used_up() -> void:
	var cardinale: MmCardDefinition = load(POTIONS + "cardinale.tres")
	var engine: MmEngine = _engine_with(MmMana.Type.GREEN, [], [cardinale] as Array[MmCardDefinition])
	Scenario.play_until_step(engine, 1, Step.PRECOMBAT_MAIN)
	Scenario.cast_and_resolve(engine, "Bear")
	var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Bear")
	var potion: MmObjectView = engine.view_for(engine.hero()).potions[0]
	assert_false(Scenario.now(engine, bear).has_ability(FlyingAbility), "A Bear has no flying of its own.")

	assert_eq(Scenario.activate(engine, potion.id, [MmReference.to_object(bear)]), "")
	Scenario.resolve_stack(engine)

	assert_eq(potion.name, "Cardinale")
	assert_null(potion.mana_cost, "A Potion has no mana cost.")
	assert_eq(cardinale.rarity, MmCardDefinition.Rarity.COMMON)
	assert_true(Scenario.now(engine, bear).has_ability(FlyingAbility))
	assert_eq(Scenario.pt(engine, bear), [2, 2] as Array[int], "Flying alone, not Gift of the Fae's +2/+1.")
	assert_eq(engine.used_potion_indexes(engine.hero()), [0] as Array[int])
	Scenario.play_until_step(engine, 2, Step.UPKEEP)
	assert_false(Scenario.now(engine, bear).has_ability(FlyingAbility), "The flying ended with the turn.")


func test_demonic_brewtor_is_a_mythic_potion_that_finds_any_card_as_a_sorcery_and_is_used_up() -> void:
	var brewtor: MmCardDefinition = load(POTIONS + "demonic_brewtor.tres")
	var engine: MmEngine = _engine_with(MmMana.Type.BLACK, [], [brewtor] as Array[MmCardDefinition])
	var hero: MmPlayer = engine.hero()
	Scenario.play_until_step(engine, 1, Step.UPKEEP)
	var potion: MmObjectView = engine.view_for(hero).potions[0]
	assert_true(engine.pending_decision() is PriorityDecision and engine.pending_decision().player_id == hero.id)
	assert_false(_offers(engine, potion.id), "Only as a sorcery.")
	Scenario.play_until_step(engine, 1, Step.PRECOMBAT_MAIN)
	var bears_held: int = Scenario.names(engine, hero.hand).count("Bear")
	var library_size: int = hero.library.size()

	assert_eq(Scenario.activate(engine, potion.id), "")
	assert_eq(Scenario.pass_to_search(engine), "")
	var search: ChooseCardsInLibraryDecision = engine.pending_decision() as ChooseCardsInLibraryDecision
	assert_not_null(search, "It searches.")
	if search == null:
		return
	assert_eq(search.most, 1, "A card.")
	assert_eq(search.candidate_ids.size(), library_size, "Any card in the library, lands and Bears alike.")
	var bear: int = -1
	for card: int in search.candidate_ids:
		if engine.game_state().characteristics_of(engine.game_state().object(card)).name == "Bear":
			bear = card
	var log_before: int = engine.game_state().event_log.size()
	assert_eq(engine.submit([bear]), "")
	Scenario.resolve_stack(engine)

	assert_eq(potion.name, "Demonic Brewtor")
	assert_null(potion.mana_cost, "A Potion has no mana cost.")
	assert_eq(brewtor.rarity, MmCardDefinition.Rarity.MYTHIC)
	assert_eq(Scenario.names(engine, hero.hand).count("Bear"), bears_held + 1, "Put into the hand.")
	assert_eq(hero.library.size(), library_size - 1)
	var revealed: bool = true
	var shuffled: bool = false
	var events: Array[MmEvent] = engine.game_state().event_log
	for index: int in range(log_before, events.size()):
		var moved: ZoneChangeEvent = events[index] as ZoneChangeEvent
		if moved != null and moved.reason == ZoneChangeEvent.Reason.SEARCH:
			revealed = moved.revealed
		shuffled = shuffled or events[index] is ShuffleEvent
	assert_false(revealed, "Not revealed, as Demonic Tutor's isn't.")
	assert_true(shuffled, "Then shuffle.")
	assert_eq(engine.used_potion_indexes(hero), [0] as Array[int])


func test_diviners_delight_is_an_uncommon_potion_that_draws_a_card_and_is_used_up() -> void:
	var delight: MmCardDefinition = load(POTIONS + "diviners_delight.tres")
	var engine: MmEngine = _engine_with(MmMana.Type.BLUE, [], [delight] as Array[MmCardDefinition])
	var hero: MmPlayer = engine.hero()
	Scenario.play_until_step(engine, 1, Step.UPKEEP)
	var potion: MmObjectView = engine.view_for(hero).potions[0]
	assert_true(engine.pending_decision() is PriorityDecision and engine.pending_decision().player_id == hero.id)
	assert_true(_offers(engine, potion.id), "At instant speed, in the upkeep too.")
	var hand_size: int = hero.hand.size()
	var library_size: int = hero.library.size()
	var villain_hand_size: int = engine.villain().hand.size()

	assert_eq(Scenario.activate(engine, potion.id), "")
	Scenario.resolve_stack(engine)

	assert_eq(potion.name, "Diviner's Delight")
	assert_null(potion.mana_cost, "A Potion has no mana cost.")
	assert_eq(delight.rarity, MmCardDefinition.Rarity.UNCOMMON)
	assert_eq(hero.hand.size(), hand_size + 1, "One card drawn.")
	assert_eq(hero.library.size(), library_size - 1)
	assert_eq(engine.villain().hand.size(), villain_hand_size, "Only its holder draws.")
	assert_eq(engine.used_potion_indexes(hero), [0] as Array[int])


func test_fireball_fizz_is_an_uncommon_potion_that_deals_three_damage_to_any_target_and_is_used_up() -> void:
	var fizz: MmCardDefinition = load(POTIONS + "fireball_fizz.tres")
	var engine: MmEngine = _engine_with(MmMana.Type.RED, [], [fizz] as Array[MmCardDefinition])
	Scenario.play_until_step(engine, 1, Step.UPKEEP)
	var potion: MmObjectView = engine.view_for(engine.hero()).potions[0]
	assert_true(engine.pending_decision() is PriorityDecision and engine.pending_decision().player_id == engine.hero().id)
	assert_true(_offers(engine, potion.id), "At instant speed: a player is always there to target.")

	assert_eq(Scenario.activate(engine, potion.id, [MmReference.to_player(engine.villain().id)]), "")
	Scenario.resolve_stack(engine)

	assert_eq(potion.name, "Fireball Fizz")
	assert_null(potion.mana_cost, "A Potion has no mana cost.")
	assert_eq(fizz.rarity, MmCardDefinition.Rarity.UNCOMMON)
	assert_eq(engine.villain().life, 17)
	assert_eq(engine.used_potion_indexes(engine.hero()), [0] as Array[int])


## The Potion is gone once used, but its damage is still dealt by a source the Hero controls
## (engine ADRs 0008 and 0036), so Cindercast Cuirass's Emblem adds one to it.
func test_fireball_fizz_used_up_is_still_the_heros_source_so_cindercast_cuirass_adds_one() -> void:
	var fizz: MmCardDefinition = load(POTIONS + "fireball_fizz.tres")
	var engine: MmEngine = _engine_with(MmMana.Type.RED, [load(EMBLEMS + "cindercast_cuirass.tres")] as Array[MmCardDefinition],
		[fizz] as Array[MmCardDefinition])
	Scenario.play_until_step(engine, 1, Step.PRECOMBAT_MAIN)
	var potion: MmObjectView = engine.view_for(engine.hero()).potions[0]

	assert_eq(Scenario.activate(engine, potion.id, [MmReference.to_player(engine.villain().id)]), "")
	Scenario.resolve_stack(engine)

	assert_eq(engine.villain().life, 16, "3 damage plus 1.")


func test_forceful_swill_is_a_rare_potion_that_counters_target_spell_and_is_used_up() -> void:
	var swill: MmCardDefinition = load(POTIONS + "forceful_swill.tres")
	var engine: MmEngine = _engine_with_shock([swill] as Array[MmCardDefinition])
	assert_not_null(engine, "No seed dealt a Bear and a Shock.")
	if engine == null:
		return
	var hero: MmPlayer = engine.hero()
	Scenario.play_until_step(engine, 1, Step.PRECOMBAT_MAIN)
	var potion: MmObjectView = engine.view_for(hero).potions[0]
	assert_false(_offers(engine, potion.id), "CR 602.2b: no spell to target.")
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, hero, "Shock"), [MmReference.to_player(engine.villain().id)]), "")
	var shock: int = Scenario.stack_ids(engine)[0]
	assert_true(_offers(engine, potion.id), "At instant speed, with a spell on the stack.")

	assert_eq(Scenario.activate(engine, potion.id, [MmReference.to_object(shock)]), "")
	Scenario.resolve_stack(engine)

	assert_eq(potion.name, "Forceful Swill")
	assert_null(potion.mana_cost, "A Potion has no mana cost.")
	assert_eq(swill.rarity, MmCardDefinition.Rarity.RARE)
	assert_eq(engine.villain().life, 20, "The Shock was countered.")
	assert_true(Scenario.names(engine, hero.graveyard).has("Shock"), "Into its owner's graveyard.")
	assert_eq(engine.game_state().stack.size(), 0)
	assert_eq(engine.used_potion_indexes(hero), [0] as Array[int])


func test_fogbrew_is_a_common_potion_that_prevents_damage_dealt_to_and_dealt_by_target_creature_and_is_used_up() -> void:
	var fogbrew: MmCardDefinition = load(POTIONS + "fogbrew.tres")
	var engine: MmEngine = _engine_with_shock([fogbrew] as Array[MmCardDefinition])
	assert_not_null(engine, "No seed dealt a Bear and a Shock.")
	if engine == null:
		return
	Scenario.play_until_step(engine, 1, Step.PRECOMBAT_MAIN)
	Scenario.cast_and_resolve(engine, "Bear")
	var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Bear")
	Scenario.play_until_step(engine, 3, Step.PRECOMBAT_MAIN)
	var potion: MmObjectView = engine.view_for(engine.hero()).potions[0]

	assert_eq(Scenario.activate(engine, potion.id, [MmReference.to_object(bear)]), "")
	Scenario.resolve_stack(engine)
	assert_eq(Scenario.cast_and_resolve(engine, "Shock", [MmReference.to_object(bear)]), "")
	Scenario.play_until_step(engine, 3, Step.DECLARE_ATTACKERS)
	assert_eq(Scenario.declare_attackers(engine, [bear]), "")
	Scenario.pass_until_step(engine, Step.END_OF_COMBAT)

	assert_eq(potion.name, "Fogbrew")
	assert_null(potion.mana_cost, "A Potion has no mana cost.")
	assert_eq(fogbrew.rarity, MmCardDefinition.Rarity.COMMON)
	assert_eq(Scenario.damage_on(engine, bear), 0, "The Shock's 2 was prevented, so the Bear lives.")
	assert_eq(engine.villain().life, 20, "The Bear's combat damage was prevented too.")
	assert_eq(engine.used_potion_indexes(engine.hero()), [0] as Array[int])


func test_mind_hazy_is_a_common_potion_that_makes_each_opponent_discard_a_card_as_a_sorcery_and_is_used_up() -> void:
	var mind_hazy: MmCardDefinition = load(POTIONS + "mind_hazy.tres")
	var engine: MmEngine = _engine_with(MmMana.Type.BLACK, [], [mind_hazy] as Array[MmCardDefinition])
	Scenario.play_until_step(engine, 1, Step.UPKEEP)
	var potion: MmObjectView = engine.view_for(engine.hero()).potions[0]
	assert_true(engine.pending_decision() is PriorityDecision and engine.pending_decision().player_id == engine.hero().id)
	assert_false(_offers(engine, potion.id), "Only as a sorcery.")
	Scenario.play_until_step(engine, 1, Step.PRECOMBAT_MAIN)
	var hand_size: int = engine.villain().hand.size()

	assert_eq(Scenario.activate(engine, potion.id), "")
	Scenario.resolve_stack(engine)

	assert_eq(potion.name, "Mind Hazy")
	assert_null(potion.mana_cost, "A Potion has no mana cost.")
	assert_eq(mind_hazy.rarity, MmCardDefinition.Rarity.COMMON)
	assert_eq(engine.villain().hand.size(), hand_size - 1, "The Villain discarded a card.")
	assert_eq(engine.villain().graveyard.size(), 1)
	assert_eq(engine.hero().graveyard.size(), 0, "Only an opponent discards.")
	assert_eq(engine.used_potion_indexes(engine.hero()), [0] as Array[int])


func test_twinning_tonic_is_a_rare_potion_that_copies_target_creature_as_a_token_as_a_sorcery_and_is_used_up() -> void:
	var tonic: MmCardDefinition = load(POTIONS + "twinning_tonic.tres")
	var engine: MmEngine = _engine_with(MmMana.Type.GREEN, [], [tonic] as Array[MmCardDefinition])
	var hero: MmPlayer = engine.hero()
	Scenario.play_until_step(engine, 1, Step.PRECOMBAT_MAIN)
	Scenario.cast_and_resolve(engine, "Bear")
	var bear: int = Scenario.permanent_named(engine, hero.id, "Bear")
	var potion: MmObjectView = engine.view_for(hero).potions[0]
	Scenario.play_until_step(engine, 3, Step.UPKEEP)
	assert_true(engine.pending_decision() is PriorityDecision and engine.pending_decision().player_id == hero.id)
	assert_false(_offers(engine, potion.id), "Only as a sorcery, though there is a creature to target.")
	Scenario.play_until_step(engine, 3, Step.PRECOMBAT_MAIN)

	assert_eq(Scenario.activate(engine, potion.id, [MmReference.to_object(bear)]), "")
	Scenario.resolve_stack(engine)

	assert_eq(potion.name, "Twinning Tonic")
	assert_null(potion.mana_cost, "A Potion has no mana cost.")
	assert_eq(tonic.rarity, MmCardDefinition.Rarity.RARE)
	var tokens: Array[int] = Scenario.tokens_on_battlefield(engine)
	assert_eq(tokens.size(), 1, "One token.")
	if tokens.size() == 1:
		var twin: MmGameObject = engine.game_state().object(tokens[0])
		assert_eq(_characteristics(engine, twin.id).name, "Bear", "A copy of the Bear.")
		assert_eq(Scenario.pt(engine, twin.id), [2, 2] as Array[int])
		assert_eq(twin.controller_id, hero.id)
	assert_eq(engine.used_potion_indexes(hero), [0] as Array[int])


## Every Emblem in content/emblems/, an Armor's included (game ADR 0106), so a new one is
## checked without being listed here.
func test_an_authored_emblem_has_abilities_and_nothing_else() -> void:
	var files: PackedStringArray = DirAccess.get_files_at(EMBLEMS)
	assert_true(files.has("diviners_boon.tres"), "The scan found the Emblems.")
	for file: String in files:
		# An exported game lists a resource as "name.tres.remap".
		if not file.trim_suffix(".remap").ends_with(".tres"):
			continue
		var emblem: MmCardDefinition = load(EMBLEMS + file.trim_suffix(".remap"))

		assert_ne(emblem.name, "", file)
		assert_eq(emblem.card_types.size(), 0, "ADR 0011: \"Emblem\" is not a card type.")
		assert_null(emblem.mana_cost, file)
		assert_false(emblem.abilities.is_empty(), file)


## A game whose Hero has a deck of lands for [param type] and free 2/2 Bears, in turn.
func _engine_with(type: MmMana.Type, emblems: Array[MmCardDefinition], potions: Array[MmCardDefinition]) -> MmEngine:
	var setup: MmEncounterSetup = Scenario.setup_with(
		Scenario.cycled([Scenario.mana_land("Land", type, 1), Scenario.creature("Bear", 2, 2)]), Scenario.cycled([]))
	setup.hero.emblems = emblems
	setup.hero.potions = potions
	setup.hero.maximum_hand_size = MmPlayerSetup.NO_MAXIMUM_HAND_SIZE
	return Scenario.find_engine(setup, func(engine: MmEngine) -> bool:
		if Scenario.keep_all(engine) != "":
			return false
		var lands: int = 0
		var bears: int = 0
		for card: MmGameObject in engine.hero().hand.objects():
			if engine.game_state().characteristics_of(card).has_card_type(MmCardTypes.CardType.LAND):
				lands += 1
			else:
				bears += 1
		return lands >= 3 and bears >= 1)


## A game whose Hero has a deck of lands, free 2/2 Bears and free Shocks of 2, and holds
## [param potions], with a Bear and a Shock in their opening hand.
func _engine_with_shock(potions: Array[MmCardDefinition]) -> MmEngine:
	var setup: MmEncounterSetup = Scenario.setup_with(Scenario.cycled([Scenario.mana_land("Land", MmMana.Type.GREEN, 1),
		Scenario.creature("Bear", 2, 2), Scenario.free_shock("Shock", 2)]), Scenario.cycled([]))
	setup.hero.potions = potions
	return Scenario.find_engine(setup, func(engine: MmEngine) -> bool:
		return Scenario.keep_all(engine) == "" and Scenario.card_in_hand(engine, engine.hero(), "Bear") != -1 \
			and Scenario.card_in_hand(engine, engine.hero(), "Shock") != -1)


func _characteristics(engine: MmEngine, object_id: int) -> MmCharacteristics:
	return engine.game_state().characteristics_of(engine.game_state().object(object_id))


func _offers(engine: MmEngine, object_id: int) -> bool:
	var decision: PriorityDecision = engine.pending_decision() as PriorityDecision
	return decision != null and Scenario.activate_index(decision, object_id) != -1
