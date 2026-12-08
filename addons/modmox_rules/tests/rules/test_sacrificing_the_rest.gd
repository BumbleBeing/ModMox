extends GutTest
## "Each player chooses a creature they control, then sacrifices the rest" (CR 701.21a), as
## Single Combat's: in turn order from the active player (CR 101.4), each player with more
## than one creature chooses the one they keep, and then every other creature is sacrificed,
## everyone's at once. A player with one creature or none is asked nothing. It is not
## destruction, so indestructible never stops it. Each choice carries what the effect is
## already bound to sacrifice, and answers what keeping a creature would sacrifice, so the
## screen can show both (game ADR 0127). Reckoning is an instant costing {0}, "Each player
## chooses a creature they control, then sacrifices the rest."

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const NO_CARDS: Array[MmCardDefinition] = []


func test_each_player_keeps_the_creature_they_chose_and_sacrifices_the_rest() -> void:
	var engine: MmEngine = _hero_main([Scenario.creature("Mine", 1, 1), Scenario.creature("Pet", 1, 1)],
		[Scenario.creature("Bear", 2, 2), Scenario.creature("Wolf", 3, 3), Scenario.creature("Ox", 1, 4)])
	var pet: int = Scenario.permanent_named(engine, engine.hero().id, "Pet")
	var wolf: int = Scenario.permanent_named(engine, engine.villain().id, "Wolf")
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Reckoning")), "")
	assert_eq(Scenario.pass_to_permanents_choice(engine), "")

	var first: ChoosePermanentsDecision = engine.pending_decision() as ChoosePermanentsDecision
	assert_eq(first.player_id, engine.hero().id, "CR 101.4: the active player chooses first.")
	assert_eq(first.purpose, ChoosePermanentsDecision.Purpose.KEEP)
	assert_true(first.is_for_effect, "Asked by an effect as it resolves, not paid as a cost.")
	assert_eq(first.count, 1)
	assert_eq(first.candidate_ids.size(), 2, "Only the Hero's creatures.")
	assert_eq(engine.submit([pet] as Array[int]), "")
	var second: ChoosePermanentsDecision = engine.pending_decision() as ChoosePermanentsDecision
	assert_not_null(second, "Then the other player chooses.")
	assert_eq(second.player_id, engine.villain().id)
	assert_eq(second.purpose, ChoosePermanentsDecision.Purpose.KEEP)
	assert_eq(second.candidate_ids.size(), 3, "Only the Villain's creatures.")
	assert_eq(engine.submit([wolf] as Array[int]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.permanents_named(engine, engine.hero().id, "Pet"), [pet] as Array[int])
	assert_eq(Scenario.permanents_named(engine, engine.villain().id, "Wolf"), [wolf] as Array[int])
	assert_ne(Scenario.card_in_graveyard(engine, engine.hero(), "Mine"), -1)
	assert_ne(Scenario.card_in_graveyard(engine, engine.villain(), "Bear"), -1)
	assert_ne(Scenario.card_in_graveyard(engine, engine.villain(), "Ox"), -1)


func test_every_creature_not_kept_is_sacrificed_in_one_batch() -> void:
	var engine: MmEngine = _hero_main([Scenario.creature("Mine", 1, 1), Scenario.creature("Pet", 1, 1)],
		[Scenario.creature("Bear", 2, 2), Scenario.creature("Wolf", 3, 3)])
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Reckoning")), "")
	assert_eq(Scenario.pass_to_permanents_choice(engine), "")
	assert_eq(engine.submit([Scenario.permanent_named(engine, engine.hero().id, "Pet")] as Array[int]), "")
	assert_eq(engine.submit([Scenario.permanent_named(engine, engine.villain().id, "Wolf")] as Array[int]), "")

	assert_eq(Scenario.resolve_stack(engine), "")

	var sacrificed: Array[ZoneChangeEvent] = Scenario.moves_with(engine, ZoneChangeEvent.Reason.SACRIFICE)
	assert_eq(sacrificed.size(), 2, "Mine and the Bear.")
	assert_eq(sacrificed[0].batch, sacrificed[1].batch, "CR 701.21a: everyone's at once.")


func test_the_active_player_chooses_first_even_when_the_other_cast_it() -> void:
	var engine: MmEngine = _hero_main([Scenario.creature("Mine", 1, 1), Scenario.creature("Pet", 1, 1)],
		[Scenario.creature("Bear", 2, 2), Scenario.creature("Wolf", 3, 3)])
	assert_eq(Scenario.autoplay(engine, func(running: MmEngine) -> bool:
		return running.game_state().game_turn == 4 and running.pending_decision() is PriorityDecision \
			and running.pending_decision().player_id == running.hero().id), "")
	assert_eq(engine.game_state().active_player_id, engine.villain().id)

	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Reckoning")), "")
	assert_eq(Scenario.pass_to_permanents_choice(engine), "")

	assert_eq(engine.pending_decision().player_id, engine.villain().id, "CR 101.4: the active player first.")
	assert_eq(engine.submit([Scenario.permanent_named(engine, engine.villain().id, "Wolf")] as Array[int]), "")
	assert_eq(engine.pending_decision().player_id, engine.hero().id)


func test_a_player_with_one_creature_keeps_it_without_being_asked() -> void:
	var engine: MmEngine = _hero_main([Scenario.creature("Mine", 1, 1)],
		[Scenario.creature("Bear", 2, 2), Scenario.creature("Wolf", 3, 3)])
	var mine: int = Scenario.permanent_named(engine, engine.hero().id, "Mine")
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Reckoning")), "")
	assert_eq(Scenario.pass_to_permanents_choice(engine), "")

	assert_eq(engine.pending_decision().player_id, engine.villain().id, "Only the Villain has a choice.")
	assert_eq(engine.submit([Scenario.permanent_named(engine, engine.villain().id, "Bear")] as Array[int]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.permanents_named(engine, engine.hero().id, "Mine"), [mine] as Array[int])
	assert_ne(Scenario.permanent_named(engine, engine.villain().id, "Bear"), -1)
	assert_ne(Scenario.card_in_graveyard(engine, engine.villain(), "Wolf"), -1)


func test_with_no_choice_to_make_no_one_is_asked_and_nothing_is_sacrificed() -> void:
	var engine: MmEngine = _hero_main(NO_CARDS, [Scenario.creature("Bear", 2, 2)])

	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Reckoning")), "")
	while not engine.game_state().stack.is_empty():
		assert_false(engine.pending_decision() is ChoosePermanentsDecision, "No choice to make.")
		assert_eq(Scenario.pass_priority(engine), "")

	assert_ne(Scenario.permanent_named(engine, engine.villain().id, "Bear"), -1)
	assert_eq(Scenario.moves_with(engine, ZoneChangeEvent.Reason.SACRIFICE).size(), 0)


func test_only_creatures_are_chosen_and_sacrificed() -> void:
	var engine: MmEngine = _hero_main(NO_CARDS,
		[Scenario.artifact("Lamp", []), Scenario.creature("Bear", 2, 2), Scenario.creature("Wolf", 3, 3)])
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Reckoning")), "")
	assert_eq(Scenario.pass_to_permanents_choice(engine), "")

	assert_eq((engine.pending_decision() as ChoosePermanentsDecision).candidate_ids.size(), 2, "Not the Lamp.")
	assert_eq(engine.submit([Scenario.permanent_named(engine, engine.villain().id, "Bear")] as Array[int]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_ne(Scenario.permanent_named(engine, engine.villain().id, "Lamp"), -1)
	assert_ne(Scenario.card_in_graveyard(engine, engine.villain(), "Wolf"), -1)


func test_an_indestructible_creature_not_kept_is_sacrificed_all_the_same() -> void:
	var stone: MmCardDefinition = Scenario.creature("Stone", 2, 2, [IndestructibleAbility.new()])
	var engine: MmEngine = _hero_main(NO_CARDS, [stone, Scenario.creature("Bear", 2, 2)])
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Reckoning")), "")
	assert_eq(Scenario.pass_to_permanents_choice(engine), "")

	assert_eq(engine.submit([Scenario.permanent_named(engine, engine.villain().id, "Bear")] as Array[int]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_ne(Scenario.card_in_graveyard(engine, engine.villain(), "Stone"), -1, "CR 701.21a: not destruction.")


func test_the_creature_whose_ability_it_is_may_be_the_one_kept() -> void:
	# "When this creature enters, each player chooses a creature they control, then
	# sacrifices the rest.", as a creature with the Mod Cataclysmic reads.
	var sweeper: MmCardDefinition = Scenario.creature("Sweeper", 3, 3,
		[Scenario.triggered(Scenario.enters(IsSourceFilter.new()), [Scenario.sacrifice_the_rest()])])
	var engine: MmEngine = _hero_main([Scenario.creature("Mine", 1, 1)], [Scenario.creature("Bear", 2, 2)], [sweeper])
	assert_eq(Scenario.cast_and_resolve(engine, "Sweeper"), "")
	assert_eq(Scenario.pass_to_permanents_choice(engine), "")
	var kept: int = Scenario.permanent_named(engine, engine.hero().id, "Sweeper")

	assert_eq(engine.pending_decision().player_id, engine.hero().id)
	assert_eq(engine.submit([kept] as Array[int]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.permanents_named(engine, engine.hero().id, "Sweeper"), [kept] as Array[int])
	assert_ne(Scenario.card_in_graveyard(engine, engine.hero(), "Mine"), -1)
	assert_ne(Scenario.permanent_named(engine, engine.villain().id, "Bear"), -1, "The Villain's one creature stays.")


# --- What is bound to be sacrificed (game ADR 0127) ----------------------------------------------


func test_the_player_who_keeps_second_is_handed_the_rest_of_the_first_players() -> void:
	# CR 101.4b: each player knows the choices made before theirs.
	var engine: MmEngine = _hero_main([Scenario.creature("Mine", 1, 1), Scenario.creature("Pet", 1, 1)],
		[Scenario.creature("Bear", 2, 2), Scenario.creature("Wolf", 3, 3), Scenario.creature("Ox", 1, 4)])
	var mine: int = Scenario.permanent_named(engine, engine.hero().id, "Mine")
	var pet: int = Scenario.permanent_named(engine, engine.hero().id, "Pet")
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Reckoning")), "")
	assert_eq(Scenario.pass_to_permanents_choice(engine), "")
	var first: ChoosePermanentsDecision = engine.pending_decision() as ChoosePermanentsDecision

	assert_eq(engine.submit([pet] as Array[int]), "")

	assert_eq(first.bound_ids, [] as Array[int], "Nothing was kept before the first.")
	var second: ChoosePermanentsDecision = engine.pending_decision() as ChoosePermanentsDecision
	assert_eq(second.player_id, engine.villain().id)
	assert_eq(second.bound_ids, [mine] as Array[int], "The Hero's creature not kept, none of the Villain's.")


func test_the_hero_keeping_second_is_handed_the_rest_of_the_villains() -> void:
	var engine: MmEngine = _hero_main([Scenario.creature("Mine", 1, 1), Scenario.creature("Pet", 1, 1)],
		[Scenario.creature("Bear", 2, 2), Scenario.creature("Wolf", 3, 3), Scenario.creature("Ox", 1, 4)])
	assert_eq(Scenario.autoplay(engine, func(running: MmEngine) -> bool:
		return running.game_state().game_turn == 4 and running.pending_decision() is PriorityDecision \
			and running.pending_decision().player_id == running.hero().id), "")
	var bear: int = Scenario.permanent_named(engine, engine.villain().id, "Bear")
	var wolf: int = Scenario.permanent_named(engine, engine.villain().id, "Wolf")
	var ox: int = Scenario.permanent_named(engine, engine.villain().id, "Ox")
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Reckoning")), "")
	assert_eq(Scenario.pass_to_permanents_choice(engine), "")

	assert_eq(engine.submit([wolf] as Array[int]), "")

	var second: ChoosePermanentsDecision = engine.pending_decision() as ChoosePermanentsDecision
	assert_eq(second.player_id, engine.hero().id)
	var rest: Array[int] = [bear, ox]
	rest.sort()
	assert_eq(second.bound_ids, rest)


func test_what_keeping_a_creature_would_sacrifice_is_every_other_one_of_its_player() -> void:
	var engine: MmEngine = _hero_main([Scenario.creature("Mine", 1, 1), Scenario.creature("Pet", 1, 1),
		Scenario.creature("Cub", 1, 1)], [Scenario.creature("Bear", 2, 2), Scenario.creature("Wolf", 3, 3)])
	var mine: int = Scenario.permanent_named(engine, engine.hero().id, "Mine")
	var pet: int = Scenario.permanent_named(engine, engine.hero().id, "Pet")
	var cub: int = Scenario.permanent_named(engine, engine.hero().id, "Cub")

	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Reckoning")), "")
	assert_eq(Scenario.pass_to_permanents_choice(engine), "")

	var asked: ChoosePermanentsDecision = engine.pending_decision() as ChoosePermanentsDecision
	var others: Array[int] = [mine, cub]
	others.sort()
	assert_eq(asked.sacrificed_with([pet] as Array[int]), others, "Never the other player's.")


func test_a_player_with_one_creature_keeps_it_so_nothing_of_theirs_is_bound() -> void:
	var engine: MmEngine = _hero_main([Scenario.creature("Mine", 1, 1)],
		[Scenario.creature("Bear", 2, 2), Scenario.creature("Wolf", 3, 3)])

	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Reckoning")), "")
	assert_eq(Scenario.pass_to_permanents_choice(engine), "")

	var asked: ChoosePermanentsDecision = engine.pending_decision() as ChoosePermanentsDecision
	assert_eq(asked.player_id, engine.villain().id)
	assert_eq(asked.bound_ids, [] as Array[int])


## The Hero in their main phase of Game Turn 3 holding a Reckoning, or [param hero_extras],
## with [param hero_permanents] cast on Game Turn 1 and [param villain_permanents] on Game
## Turn 2.
func _hero_main(hero_permanents: Array[MmCardDefinition], villain_permanents: Array[MmCardDefinition],
		hero_extras: Array[MmCardDefinition] = [Scenario.free_reckoning()]) -> MmEngine:
	var engine: MmEngine = Scenario.hero_main(hero_permanents, hero_extras, villain_permanents)
	assert_not_null(engine, "No seed gave the needed hands.")
	return engine
