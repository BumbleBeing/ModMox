extends GutTest
## "The greatest mana value among [selection]" is a GreatestManaValueValue, as Emissary Escort's
## "This creature gets +X/+0, where X is the greatest mana value among other artifacts you
## control": the largest mana value (CR 202.3) of anything the Selection finds right now, read
## from its current characteristics, and 0 when it finds nothing. The Escort is a 0/4 artifact
## creature with that ability (Scenario.escort()); the Hero's costs {2}, as the card does, and
## is put onto the battlefield with Artifact Fetch, a sorcery costing {0} that finds up to
## three artifact or creature cards. One, Three and Five are artifacts of those mana values.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const Step := MmTurn.Step
const ARTIFACT: MmCardTypes.CardType = MmCardTypes.CardType.ARTIFACT
const CREATURE: MmCardTypes.CardType = MmCardTypes.CardType.CREATURE


func test_with_no_other_artifact_x_is_zero() -> void:
	var engine: MmEngine = _hero_main([])

	assert_eq(Scenario.fetch_lands(engine, ["Escort"], "Artifact Fetch"), "")

	assert_eq(_escort_pt(engine), [0, 4], "Nothing found is 0, and its own mana value of 2 is not among the others.")


func test_x_is_the_greatest_mana_value_not_their_sum() -> void:
	var engine: MmEngine = _hero_main([_relic("One", 1), _relic("Three", 3)])

	assert_eq(Scenario.fetch_lands(engine, ["Escort", "One", "Three"], "Artifact Fetch"), "")

	assert_eq(_escort_pt(engine), [3, 4])


func test_a_token_with_no_mana_cost_counts_zero() -> void:
	var engine: MmEngine = _hero_main([], [Scenario.free_tokens("Assemble", Scenario.thopter())])
	assert_eq(Scenario.fetch_lands(engine, ["Escort"], "Artifact Fetch"), "")

	assert_eq(Scenario.cast_and_resolve(engine, "Assemble"), "")

	assert_eq(Scenario.tokens_on_battlefield(engine).size(), 1)
	assert_eq(_escort_pt(engine), [0, 4], "CR 111.3, 202.3a: a token with no mana cost has mana value 0.")


func test_a_token_copy_counts_the_mana_value_of_what_it_copies() -> void:
	var engine: MmEngine = _hero_main([_relic("Three", 3)], [_clone(), _shatter()])
	assert_eq(Scenario.fetch_lands(engine, ["Escort", "Three"], "Artifact Fetch"), "")
	var three: MmReference = MmReference.to_object(Scenario.permanent_named(engine, engine.hero().id, "Three"))

	assert_eq(Scenario.cast_and_resolve(engine, "Clone", [three]), "")
	assert_eq(Scenario.cast_and_resolve(engine, "Shatter", [three]), "")

	assert_eq(Scenario.tokens_on_battlefield(engine).size(), 1)
	assert_eq(_escort_pt(engine), [3, 4], "CR 707.2: its mana cost is a copiable value, so the token's mana value is 3.")


func test_a_permanent_that_entered_as_a_copy_counts_the_mana_value_of_what_it_copies() -> void:
	var engine: MmEngine = _hero_main([_relic("Three", 3)], [Scenario.mirrormade(), _shatter()])
	assert_eq(Scenario.fetch_lands(engine, ["Escort", "Three"], "Artifact Fetch"), "")
	var three: int = Scenario.permanent_named(engine, engine.hero().id, "Three")

	_cast_mirrormade_as_a_copy_of(engine, three)
	assert_eq(Scenario.cast_and_resolve(engine, "Shatter", [MmReference.to_object(three)]), "")

	assert_eq(Scenario.permanents_named(engine, engine.hero().id, "Three").size(), 1, "Only the copy is left.")
	assert_eq(_escort_pt(engine), [3, 4], "CR 707.2: the enchantment costing {0} entered as a Three, mana value 3.")


func test_x_in_a_mana_cost_counts_zero_on_the_battlefield() -> void:
	var birds: Array[MmCardDefinition] = [Scenario.mana_bird(), Scenario.mana_bird()]
	var engine: MmEngine = _hero_main([], [_x_relic()], birds)
	assert_eq(Scenario.fetch_lands(engine, ["Escort"], "Artifact Fetch"), "")

	assert_eq(Scenario.cast_with_x(engine, Scenario.card_in_hand(engine, engine.hero(), "X Relic"), 3), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_ne(Scenario.permanent_named(engine, engine.hero().id, "X Relic"), -1)
	assert_eq(_escort_pt(engine), [1, 4], "CR 202.3e: X is 0 off the stack, so {X}{1} has mana value 1 there.")


func test_an_adventurer_counts_its_creatures_mana_value_alone() -> void:
	var engine: MmEngine = _hero_main([_guide()])

	assert_eq(Scenario.fetch_lands(engine, ["Escort", "Guide"], "Artifact Fetch"), "")

	assert_eq(_escort_pt(engine), [1, 4], "CR 715.4: its Adventure's {3} is not its mana value off the stack.")


func test_x_changes_as_artifacts_come_and_go() -> void:
	var engine: MmEngine = _hero_main([_relic("Three", 3), _relic("Five", 5)],
		[_fetch("Second Fetch"), _shatter("Shatter"), _shatter("Smash")])
	assert_eq(Scenario.fetch_lands(engine, ["Escort", "Three"], "Artifact Fetch"), "")
	assert_eq(_escort_pt(engine), [3, 4])

	assert_eq(Scenario.fetch_lands(engine, ["Five"], "Second Fetch"), "")
	assert_eq(_escort_pt(engine), [5, 4], "CR 611.3a: it applies to the artifacts there are now.")

	assert_eq(_destroy(engine, "Shatter", "Five"), "")
	assert_eq(_escort_pt(engine), [3, 4])

	assert_eq(_destroy(engine, "Smash", "Three"), "")
	assert_eq(_escort_pt(engine), [0, 4])


func test_only_the_artifacts_its_controller_controls_count() -> void:
	var engine: MmEngine = _hero_main([_relic("Five", 5)], [], [], [Scenario.escort()])

	assert_eq(Scenario.fetch_lands(engine, ["Escort", "Five"], "Artifact Fetch"), "")

	assert_eq(_escort_pt(engine), [5, 4])
	assert_eq(_escort_pt(engine, engine.villain()), [0, 4], "The Hero's Five and Escort are not the Villain's.")


func test_a_creature_an_effect_makes_an_artifact_counts() -> void:
	var engine: MmEngine = _hero_main([Scenario.creature("Four", 4, 4, [], Scenario.mana_cost(4))], [_rust()])
	assert_eq(Scenario.fetch_lands(engine, ["Escort", "Four"], "Artifact Fetch"), "")
	assert_eq(_escort_pt(engine), [0, 4], "Not yet an artifact.")

	var four: MmReference = MmReference.to_object(Scenario.permanent_named(engine, engine.hero().id, "Four"))
	assert_eq(Scenario.cast_and_resolve(engine, "Rust", [four]), "")

	assert_eq(_escort_pt(engine), [4, 4], "CR 613.4c: layer 4 made it an artifact before layer 7c counts it.")


# --- Helpers ---------------------------------------------------------------------------


## An artifact named [param card_name] with mana value [param mana_value].
func _relic(card_name: String, mana_value: int) -> MmCardDefinition:
	var definition: MmCardDefinition = Scenario.artifact(card_name, [])
	definition.mana_cost = Scenario.mana_cost(mana_value)
	return definition


## An artifact costing {X}{1}.
func _x_relic() -> MmCardDefinition:
	var definition: MmCardDefinition = Scenario.artifact("X Relic", [])
	definition.mana_cost = Scenario.x_cost(1)
	return definition


## Scenario.adventurer() as an artifact creature: Guide costs {1}, its Adventure Gift {3}.
func _guide() -> MmCardDefinition:
	var definition: MmCardDefinition = Scenario.adventurer(Scenario.mana_cost(1), Scenario.mana_cost(3))
	definition.card_types = [ARTIFACT, CREATURE]
	return definition


## A sorcery costing {0}: "Search your library for up to three artifact and/or creature
## cards, put them onto the battlefield, then shuffle."
func _fetch(card_name: String = "Artifact Fetch") -> MmCardDefinition:
	var found: MmFilter = Scenario.any_of([Scenario.of_type(ARTIFACT), Scenario.of_type(CREATURE)])
	return Scenario.free_seek(card_name, Scenario.search(found, 3, MmZone.Kind.BATTLEFIELD))


## An instant costing {0}: "Destroy target artifact."
func _shatter(card_name: String = "Shatter") -> MmCardDefinition:
	return Scenario.instant(card_name, Scenario.mana_cost(0), [Scenario.target(Scenario.of_type(ARTIFACT))],
		[Scenario.destroy(Scenario.targeted(0))])


## An instant costing {0}: "Create a token that's a copy of target artifact."
func _clone() -> MmCardDefinition:
	var copy: CreateTokenCopyEffect = CreateTokenCopyEffect.new()
	copy.selection = Scenario.targeted(0)
	return Scenario.instant("Clone", Scenario.mana_cost(0), [Scenario.target(Scenario.of_type(ARTIFACT))], [copy])


## An instant costing {0}: "Target creature becomes an artifact in addition to its other
## types.", with no duration (CR 611.2a).
func _rust() -> MmCardDefinition:
	return Scenario.instant("Rust", Scenario.mana_cost(0), [Scenario.target(Scenario.of_type(CREATURE))],
		[Scenario.indefinitely(Scenario.add_card_types([ARTIFACT], Scenario.targeted(0)))])


## Casts [param card_name] (a _shatter()) at the Hero's permanent named [param target_name].
func _destroy(engine: MmEngine, card_name: String, target_name: String) -> String:
	var target: int = Scenario.permanent_named(engine, engine.hero().id, target_name)
	return Scenario.cast_and_resolve(engine, card_name, [MmReference.to_object(target)])


## Casts the Hero's Mirrormade and has it enter as a copy of [param copied].
func _cast_mirrormade_as_a_copy_of(engine: MmEngine, copied: int) -> void:
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Mirrormade")), "")
	while engine.pending_decision() is PriorityDecision and not engine.game_state().stack.is_empty():
		assert_eq(Scenario.pass_priority(engine), "")
	assert_eq(engine.submit(ChooseYesOrNoDecision.Choice.YES), "")
	var which: ChooseObjectDecision = engine.pending_decision() as ChooseObjectDecision
	assert_not_null(which)
	for index: int in which.candidates.size():
		if which.candidates[index].id == copied:
			assert_eq(engine.submit(index), "")
	assert_eq(Scenario.resolve_stack(engine), "")


## The power and toughness of [param controller]'s Escort, the Hero's unless another player
## is given.
func _escort_pt(engine: MmEngine, controller: MmPlayer = null) -> Array[int]:
	var player: MmPlayer = controller if controller != null else engine.hero()
	return Scenario.pt(engine, Scenario.permanent_named(engine, player.id, "Escort"))


## Stops in the Hero's precombat main phase of Game Turn 3, holding Artifact Fetch and
## [param hand], with [param hero_permanents] cast in Game Turn 1 and [param villain_permanents]
## in Game Turn 2. The Hero's library holds an Escort costing {2} and [param library].
func _hero_main(library: Array[MmCardDefinition], hand: Array[MmCardDefinition] = [],
		hero_permanents: Array[MmCardDefinition] = [], villain_permanents: Array[MmCardDefinition] = []) -> MmEngine:
	var held: Array[MmCardDefinition] = [_fetch()]
	held.append_array(hand)
	var deck: Array[MmCardDefinition] = held.duplicate()
	deck.append(Scenario.escort("Escort", Scenario.mana_cost(2)))
	deck.append_array(library)
	var setup: MmEncounterSetup = Scenario.combat_setup(hero_permanents, villain_permanents, deck)
	var engine: MmEngine = Scenario.permanents_ready_with(setup, hero_permanents, villain_permanents, held,
		[] as Array[MmCardDefinition], 3, Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hands.")
	return engine
