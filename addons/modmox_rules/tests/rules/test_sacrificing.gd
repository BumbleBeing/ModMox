extends GutTest
## "[players] sacrifice(s) [count] [filter]" as an effect (CR 701.21a), as Agent of the
## Fates's "each opponent sacrifices a creature of their choice": each player chooses that
## many of the permanents they control that match, as it resolves, and they move to their
## owners' graveyards all at once. A player is asked only when there is a choice. It is not
## destruction, so indestructible never stops it. When each player sacrifices, in turn order
## from the active player each player with a choice chooses, knowing the choices before
## theirs, and then everything chosen is sacrificed at once (CR 101.4, engine ADR 0088's
## addendum "each player sacrificing"). Each choice carries what the effect is already bound
## to sacrifice, and answers what a pick would sacrifice, so the screen can show both (game
## ADR 0127). Edict is an instant costing {0}, "Each opponent sacrifices a creature.", and
## Innocent Blood one costing {0}, "Each player sacrifices a creature."

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const Step := MmTurn.Step
const NO_CARDS: Array[MmCardDefinition] = []


func test_the_opponent_chooses_which_creature_and_it_goes_to_their_graveyard() -> void:
	var engine: MmEngine = _hero_main([Scenario.creature("Mine", 1, 1)],
		[Scenario.creature("Bear", 2, 2), Scenario.creature("Wolf", 3, 3)])
	var wolf: int = Scenario.permanent_named(engine, engine.villain().id, "Wolf")
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Edict")), "")
	assert_eq(Scenario.pass_to_permanents_choice(engine), "")

	var asked: ChoosePermanentsDecision = engine.pending_decision() as ChoosePermanentsDecision
	assert_eq(asked.player_id, engine.villain().id, "Each opponent chooses their own.")
	assert_eq(asked.purpose, ChoosePermanentsDecision.Purpose.SACRIFICE)
	assert_true(asked.is_for_effect, "Asked by an effect as it resolves, not paid as a cost.")
	assert_eq(asked.count, 1)
	assert_eq(asked.candidate_ids.size(), 2, "Only the Villain's creatures.")
	assert_eq(engine.submit([wolf] as Array[int]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_ne(Scenario.card_in_graveyard(engine, engine.villain(), "Wolf"), -1)
	assert_ne(Scenario.permanent_named(engine, engine.villain().id, "Bear"), -1)
	assert_ne(Scenario.permanent_named(engine, engine.hero().id, "Mine"), -1, "The caster sacrifices nothing.")
	var moved: Array[MmEvent] = Scenario.events_of(engine, ZoneChangeEvent).filter(func(event: MmEvent) -> bool:
		return (event as ZoneChangeEvent).object_id == wolf)
	assert_eq((moved[0] as ZoneChangeEvent).reason, ZoneChangeEvent.Reason.SACRIFICE)


func test_with_one_creature_it_is_sacrificed_without_asking() -> void:
	var engine: MmEngine = _hero_main(NO_CARDS, [Scenario.creature("Bear", 2, 2)])

	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Edict")), "")
	while not engine.game_state().stack.is_empty():
		assert_false(engine.pending_decision() is ChoosePermanentsDecision, "No choice to make.")
		assert_eq(Scenario.pass_priority(engine), "")

	assert_ne(Scenario.card_in_graveyard(engine, engine.villain(), "Bear"), -1)


func test_with_no_creature_nothing_happens() -> void:
	var engine: MmEngine = _hero_main([Scenario.creature("Mine", 1, 1)], NO_CARDS)
	var graveyard: int = engine.villain().graveyard.size()

	assert_eq(Scenario.cast_and_resolve(engine, "Edict"), "")

	assert_eq(engine.villain().graveyard.size(), graveyard)
	assert_ne(Scenario.permanent_named(engine, engine.hero().id, "Mine"), -1)


func test_an_indestructible_creature_is_sacrificed_all_the_same() -> void:
	var stone: MmCardDefinition = Scenario.creature("Stone", 2, 2, [IndestructibleAbility.new()])
	var engine: MmEngine = _hero_main(NO_CARDS, [stone])

	assert_eq(Scenario.cast_and_resolve(engine, "Edict"), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_ne(Scenario.card_in_graveyard(engine, engine.villain(), "Stone"), -1, "CR 701.21a: not destruction.")


func test_only_what_matches_the_filter_may_be_chosen() -> void:
	var lamp: MmCardDefinition = Scenario.artifact("Lamp", [])
	var engine: MmEngine = _hero_main(NO_CARDS, [lamp, Scenario.creature("Bear", 2, 2)])

	assert_eq(Scenario.cast_and_resolve(engine, "Edict"), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_ne(Scenario.card_in_graveyard(engine, engine.villain(), "Bear"), -1, "The only creature.")
	assert_ne(Scenario.permanent_named(engine, engine.villain().id, "Lamp"), -1)


func test_you_may_be_the_one_who_sacrifices() -> void:
	var own: MmCardDefinition = Scenario.instant("Offering", Scenario.mana_cost(0), [], [Scenario.sacrifice(Scenario.you())])
	var engine: MmEngine = _hero_main([Scenario.creature("Mine", 1, 1)], [Scenario.creature("Bear", 2, 2)], [own])

	assert_eq(Scenario.cast_and_resolve(engine, "Offering"), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_ne(Scenario.card_in_graveyard(engine, engine.hero(), "Mine"), -1)
	assert_ne(Scenario.permanent_named(engine, engine.villain().id, "Bear"), -1)


# --- Each player sacrificing ---------------------------------------------------------------------


func test_each_player_sacrifices_a_creature_they_choose_the_active_player_first() -> void:
	var engine: MmEngine = _hero_main([Scenario.creature("Mine", 1, 1), Scenario.creature("Pet", 1, 1)],
		[Scenario.creature("Bear", 2, 2), Scenario.creature("Wolf", 3, 3)], [Scenario.free_innocent_blood()])
	var pet: int = Scenario.permanent_named(engine, engine.hero().id, "Pet")
	var wolf: int = Scenario.permanent_named(engine, engine.villain().id, "Wolf")
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Innocent Blood")), "")
	assert_eq(Scenario.pass_to_permanents_choice(engine), "")

	var first: ChoosePermanentsDecision = engine.pending_decision() as ChoosePermanentsDecision
	assert_eq(first.player_id, engine.hero().id, "CR 101.4: the active player chooses first.")
	assert_eq(first.purpose, ChoosePermanentsDecision.Purpose.SACRIFICE)
	assert_true(first.is_for_effect, "Asked by an effect as it resolves, not paid as a cost.")
	assert_eq(first.count, 1)
	assert_eq(first.candidate_ids.size(), 2, "Only the Hero's creatures.")
	assert_eq(engine.submit([pet] as Array[int]), "")
	var second: ChoosePermanentsDecision = engine.pending_decision() as ChoosePermanentsDecision
	assert_not_null(second, "Then the other player chooses.")
	assert_eq(second.player_id, engine.villain().id)
	assert_eq(second.purpose, ChoosePermanentsDecision.Purpose.SACRIFICE)
	assert_eq(second.candidate_ids.size(), 2, "Only the Villain's creatures.")
	assert_eq(engine.submit([wolf] as Array[int]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_ne(Scenario.card_in_graveyard(engine, engine.hero(), "Pet"), -1)
	assert_ne(Scenario.card_in_graveyard(engine, engine.villain(), "Wolf"), -1)
	assert_ne(Scenario.permanent_named(engine, engine.hero().id, "Mine"), -1)
	assert_ne(Scenario.permanent_named(engine, engine.villain().id, "Bear"), -1)


func test_everything_each_player_chose_is_sacrificed_at_once() -> void:
	var engine: MmEngine = _hero_main([Scenario.creature("Mine", 1, 1), Scenario.creature("Pet", 1, 1)],
		[Scenario.creature("Bear", 2, 2), Scenario.creature("Wolf", 3, 3)], [Scenario.free_innocent_blood()])
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Innocent Blood")), "")
	assert_eq(Scenario.pass_to_permanents_choice(engine), "")
	assert_eq(engine.submit([Scenario.permanent_named(engine, engine.hero().id, "Pet")] as Array[int]), "")
	assert_eq(engine.submit([Scenario.permanent_named(engine, engine.villain().id, "Wolf")] as Array[int]), "")

	assert_eq(Scenario.resolve_stack(engine), "")

	var sacrificed: Array[ZoneChangeEvent] = Scenario.moves_with(engine, ZoneChangeEvent.Reason.SACRIFICE)
	assert_eq(sacrificed.size(), 2, "The Pet and the Wolf.")
	assert_eq(sacrificed[0].batch, sacrificed[1].batch, "CR 101.4: the choices in turn, then the sacrifices at once.")


func test_the_active_player_chooses_first_what_to_sacrifice_even_when_the_other_cast_it() -> void:
	var engine: MmEngine = _hero_main([Scenario.creature("Mine", 1, 1), Scenario.creature("Pet", 1, 1)],
		[Scenario.creature("Bear", 2, 2), Scenario.creature("Wolf", 3, 3)], [Scenario.free_innocent_blood()])
	assert_eq(Scenario.autoplay(engine, func(running: MmEngine) -> bool:
		return running.game_state().game_turn == 4 and running.pending_decision() is PriorityDecision \
			and running.pending_decision().player_id == running.hero().id), "")
	assert_eq(engine.game_state().active_player_id, engine.villain().id)

	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Innocent Blood")), "")
	assert_eq(Scenario.pass_to_permanents_choice(engine), "")

	assert_eq(engine.pending_decision().player_id, engine.villain().id, "CR 101.4: the active player first.")
	assert_eq(engine.submit([Scenario.permanent_named(engine, engine.villain().id, "Wolf")] as Array[int]), "")
	assert_eq(engine.pending_decision().player_id, engine.hero().id)


func test_once_the_one_player_with_a_choice_has_chosen_the_others_one_creature_goes_too() -> void:
	var engine: MmEngine = _hero_main([Scenario.creature("Mine", 1, 1), Scenario.creature("Pet", 1, 1)],
		[Scenario.creature("Bear", 2, 2)], [Scenario.free_innocent_blood()])
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Innocent Blood")), "")
	assert_eq(Scenario.pass_to_permanents_choice(engine), "")

	assert_eq(engine.pending_decision().player_id, engine.hero().id)
	assert_eq(engine.submit([Scenario.permanent_named(engine, engine.hero().id, "Pet")] as Array[int]), "")
	assert_false(engine.pending_decision() is ChoosePermanentsDecision, "The Villain has no choice to make.")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_ne(Scenario.card_in_graveyard(engine, engine.hero(), "Pet"), -1)
	assert_ne(Scenario.card_in_graveyard(engine, engine.villain(), "Bear"), -1)
	assert_ne(Scenario.permanent_named(engine, engine.hero().id, "Mine"), -1)
	var sacrificed: Array[ZoneChangeEvent] = Scenario.moves_with(engine, ZoneChangeEvent.Reason.SACRIFICE)
	assert_eq(sacrificed.size(), 2)
	assert_eq(sacrificed[0].batch, sacrificed[1].batch, "The one chosen and the one with no choice, at once.")


func test_when_each_player_sacrifices_with_no_choice_to_make_no_one_is_asked() -> void:
	var engine: MmEngine = _hero_main(NO_CARDS, [Scenario.creature("Bear", 2, 2)], [Scenario.free_innocent_blood()])

	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Innocent Blood")), "")
	while not engine.game_state().stack.is_empty():
		assert_false(engine.pending_decision() is ChoosePermanentsDecision, "No choice to make.")
		assert_eq(Scenario.pass_priority(engine), "")

	assert_ne(Scenario.card_in_graveyard(engine, engine.villain(), "Bear"), -1)
	assert_eq(Scenario.moves_with(engine, ZoneChangeEvent.Reason.SACRIFICE).size(), 1, "The Hero has nothing to sacrifice.")


func test_the_creature_whose_ability_makes_each_player_sacrifice_may_be_the_one_sacrificed() -> void:
	# The Hero's only nontoken creature is the Marauder.
	var make_cat: MmCardDefinition = Scenario.free_tokens("Make Cat", Scenario.cat())
	var engine: MmEngine = _hero_main(NO_CARDS, [Scenario.creature("Bear", 2, 2), Scenario.creature("Wolf", 3, 3)],
		[make_cat, _marauder()])
	assert_eq(Scenario.cast_and_resolve(engine, "Make Cat"), "")
	var cat: Array[int] = Scenario.tokens_on_battlefield(engine)
	assert_eq(Scenario.cast_and_resolve(engine, "Marauder"), "")
	assert_eq(Scenario.pass_to_permanents_choice(engine), "")

	assert_eq(engine.pending_decision().player_id, engine.villain().id, "The Hero's one nontoken creature goes unasked.")
	assert_eq(engine.submit([Scenario.permanent_named(engine, engine.villain().id, "Wolf")] as Array[int]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_ne(Scenario.card_in_graveyard(engine, engine.hero(), "Marauder"), -1)
	assert_eq(Scenario.tokens_on_battlefield(engine), cat, "Not a token.")
	assert_ne(Scenario.card_in_graveyard(engine, engine.villain(), "Wolf"), -1)
	assert_ne(Scenario.permanent_named(engine, engine.villain().id, "Bear"), -1)


func test_when_each_player_sacrifices_each_has_sacrificed_only_their_own() -> void:
	# "Whenever you sacrifice" (engine ADR 0098's addendum) and "the number of permanents you
	# sacrificed this turn" (engine ADR 0095's second addendum) see only a player's own.
	var engine: MmEngine = _hero_main([_altar("Altar"), Scenario.creature("Mine", 1, 1)], [Scenario.creature("Bear", 2, 2)],
		[Scenario.free_innocent_blood()])
	var life: int = engine.hero().life

	assert_eq(Scenario.cast_and_resolve(engine, "Innocent Blood"), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.moves_with(engine, ZoneChangeEvent.Reason.SACRIFICE).size(), 2)
	assert_eq(Scenario.triggers_of(engine, "Altar"), 1, "Only for the Hero's creature.")
	assert_eq(engine.hero().life, life + 1)
	assert_eq(engine.hero().permanents_sacrificed_this_turn, 1)
	assert_eq(engine.villain().permanents_sacrificed_this_turn, 1)


# --- What is bound to be sacrificed (game ADR 0127) ----------------------------------------------


func test_the_player_who_chooses_second_is_handed_what_the_first_chose() -> void:
	# CR 101.4b: each player knows the choices made before theirs.
	var engine: MmEngine = _hero_main([Scenario.creature("Mine", 1, 1), Scenario.creature("Pet", 1, 1)],
		[Scenario.creature("Bear", 2, 2), Scenario.creature("Wolf", 3, 3)], [Scenario.free_innocent_blood()])
	var pet: int = Scenario.permanent_named(engine, engine.hero().id, "Pet")
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Innocent Blood")), "")
	assert_eq(Scenario.pass_to_permanents_choice(engine), "")
	var first: ChoosePermanentsDecision = engine.pending_decision() as ChoosePermanentsDecision

	assert_eq(engine.submit([pet] as Array[int]), "")

	assert_eq(first.bound_ids, [] as Array[int], "Nothing was chosen before the first.")
	var second: ChoosePermanentsDecision = engine.pending_decision() as ChoosePermanentsDecision
	assert_eq(second.player_id, engine.villain().id)
	assert_eq(second.bound_ids, [pet] as Array[int], "The Hero's pick, which the Villain chooses knowing.")


func test_the_hero_choosing_second_is_handed_the_villains_pick() -> void:
	var engine: MmEngine = _hero_main([Scenario.creature("Mine", 1, 1), Scenario.creature("Pet", 1, 1)],
		[Scenario.creature("Bear", 2, 2), Scenario.creature("Wolf", 3, 3)], [Scenario.free_innocent_blood()])
	assert_eq(Scenario.autoplay(engine, func(running: MmEngine) -> bool:
		return running.game_state().game_turn == 4 and running.pending_decision() is PriorityDecision \
			and running.pending_decision().player_id == running.hero().id), "")
	var wolf: int = Scenario.permanent_named(engine, engine.villain().id, "Wolf")
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Innocent Blood")), "")
	assert_eq(Scenario.pass_to_permanents_choice(engine), "")

	assert_eq(engine.submit([wolf] as Array[int]), "")

	var second: ChoosePermanentsDecision = engine.pending_decision() as ChoosePermanentsDecision
	assert_eq(second.player_id, engine.hero().id)
	assert_eq(second.bound_ids, [wolf] as Array[int])


func test_what_a_player_with_no_choice_loses_is_bound_before_anyone_chooses() -> void:
	var engine: MmEngine = _hero_main([Scenario.creature("Mine", 1, 1), Scenario.creature("Pet", 1, 1)],
		[Scenario.creature("Bear", 2, 2)], [Scenario.free_innocent_blood()])
	var bear: int = Scenario.permanent_named(engine, engine.villain().id, "Bear")

	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Innocent Blood")), "")
	assert_eq(Scenario.pass_to_permanents_choice(engine), "")

	var asked: ChoosePermanentsDecision = engine.pending_decision() as ChoosePermanentsDecision
	assert_eq(asked.player_id, engine.hero().id)
	assert_eq(asked.bound_ids, [bear] as Array[int], "The Villain's one creature goes unasked.")


func test_the_marauder_its_controller_has_no_other_choice_but_is_bound_while_the_other_chooses() -> void:
	var engine: MmEngine = _hero_main(NO_CARDS, [Scenario.creature("Bear", 2, 2), Scenario.creature("Wolf", 3, 3)],
		[_marauder()])
	assert_eq(Scenario.cast_and_resolve(engine, "Marauder"), "")
	var marauder: int = Scenario.permanent_named(engine, engine.hero().id, "Marauder")

	assert_eq(Scenario.pass_to_permanents_choice(engine), "")

	var asked: ChoosePermanentsDecision = engine.pending_decision() as ChoosePermanentsDecision
	assert_eq(asked.player_id, engine.villain().id)
	assert_eq(asked.bound_ids, [marauder] as Array[int])


func test_what_a_pick_would_sacrifice_is_the_creature_picked() -> void:
	var engine: MmEngine = _hero_main([Scenario.creature("Mine", 1, 1), Scenario.creature("Pet", 1, 1)],
		[Scenario.creature("Bear", 2, 2), Scenario.creature("Wolf", 3, 3)], [Scenario.free_innocent_blood()])
	var pet: int = Scenario.permanent_named(engine, engine.hero().id, "Pet")

	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Innocent Blood")), "")
	assert_eq(Scenario.pass_to_permanents_choice(engine), "")

	var asked: ChoosePermanentsDecision = engine.pending_decision() as ChoosePermanentsDecision
	assert_eq(asked.sacrificed_with([pet] as Array[int]), [pet] as Array[int])
	assert_eq(asked.sacrificed_with([] as Array[int]), [] as Array[int])


func test_a_one_player_edict_binds_nothing_and_a_pick_sacrifices_only_itself() -> void:
	var engine: MmEngine = _hero_main([Scenario.creature("Mine", 1, 1)],
		[Scenario.creature("Bear", 2, 2), Scenario.creature("Wolf", 3, 3)])
	var wolf: int = Scenario.permanent_named(engine, engine.villain().id, "Wolf")

	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Edict")), "")
	assert_eq(Scenario.pass_to_permanents_choice(engine), "")

	var asked: ChoosePermanentsDecision = engine.pending_decision() as ChoosePermanentsDecision
	assert_eq(asked.bound_ids, [] as Array[int])
	assert_eq(asked.sacrificed_with([wolf] as Array[int]), [wolf] as Array[int])


## A 2/1 costing {0} with Accursed Marauder's "When this creature enters, each player
## sacrifices a nontoken creature of their choice."
func _marauder() -> MmCardDefinition:
	var nontoken_creature: AllOfFilter = Scenario.all_of([Scenario.of_type(MmCardTypes.CardType.CREATURE),
		Scenario.is_not(IsTokenFilter.new())])
	return Scenario.creature("Marauder", 2, 1, [Scenario.triggered(
		Scenario.enters(IsSourceFilter.new()), [Scenario.sacrifice(Scenario.each(IsPlayerFilter.new()), nontoken_creature)])])


## An enchantment costing {0}: "Whenever you sacrifice a creature, you gain 1 life."
func _altar(card_name: String) -> MmCardDefinition:
	var sacrificed: ZoneChangeTrigger = ZoneChangeTrigger.new()
	sacrificed.any_from_zone = false
	sacrificed.from_zone = MmZone.Kind.BATTLEFIELD
	sacrificed.any_to_zone = true
	sacrificed.is_sacrifice_only = true
	sacrificed.filter = Scenario.of_type(MmCardTypes.CardType.CREATURE)
	sacrificed.whose = MmTrigger.Whose.YOU
	var definition: MmCardDefinition = Scenario.vanilla(card_name)
	definition.card_types = [MmCardTypes.CardType.ENCHANTMENT]
	definition.mana_cost = Scenario.mana_cost(0)
	definition.abilities = [Scenario.triggered(sacrificed, [Scenario.gain_life(1, Scenario.you())])]
	return definition


## The Hero in their main phase of Game Turn 3 holding an Edict, or [param hero_extras], with
## [param hero_permanents] cast on Game Turn 1 and [param villain_permanents] on Game Turn 2.
func _hero_main(hero_permanents: Array[MmCardDefinition], villain_permanents: Array[MmCardDefinition],
		hero_extras: Array[MmCardDefinition] = [Scenario.free_edict()]) -> MmEngine:
	var engine: MmEngine = Scenario.hero_main(hero_permanents, hero_extras, villain_permanents)
	assert_not_null(engine, "No seed gave the needed hands.")
	return engine
