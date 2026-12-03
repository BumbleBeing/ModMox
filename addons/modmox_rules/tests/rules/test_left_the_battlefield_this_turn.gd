extends GutTest
## "If a permanent left the battlefield under your control this turn", as Renegade Rallier's
## revolt says (engine ADR 0095's fourth addendum): true while some permanent its controller
## controlled has left the battlefield this turn, for any zone, a token too, each seen as it
## last existed there. Rallier is a 3/2 costing {0}: "When this creature enters, if a
## permanent left the battlefield under your control this turn, return target permanent
## card with mana value 2 or less from your graveyard to the battlefield." Squire is a 1/1
## costing {0}; Bounce, Doom and Kittens are instants costing {0}.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const Step := MmTurn.Step


func test_with_one_of_your_creatures_gone_rallier_returns_a_permanent_card() -> void:
	var engine: MmEngine = _hero_main()
	var squire: int = Scenario.permanent_named(engine, engine.hero().id, "Squire")
	assert_eq(Scenario.cast_and_resolve(engine, "Doom", [MmReference.to_object(squire)]), "")

	assert_eq(Scenario.cast_and_resolve(engine, "Rallier"), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.triggers_of(engine, "Rallier"), 1)
	assert_ne(Scenario.permanent_named(engine, engine.hero().id, "Squire"), -1, "Back on the battlefield.")


func test_with_nothing_gone_this_turn_rallier_triggers_not_at_all() -> void:
	var engine: MmEngine = _hero_main()
	var squire: int = Scenario.permanent_named(engine, engine.hero().id, "Squire")
	assert_eq(Scenario.cast_and_resolve(engine, "Doom", [MmReference.to_object(squire)]), "")
	assert_eq(Scenario.play_until_step(engine, engine.game_state().game_turn + 2, Step.PRECOMBAT_MAIN), "")

	assert_eq(Scenario.cast_and_resolve(engine, "Rallier"), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.triggers_of(engine, "Rallier"), 0, "CR 603.4: the Squire left last turn.")
	assert_eq(Scenario.permanent_named(engine, engine.hero().id, "Squire"), -1)


func test_a_permanent_returned_to_its_owners_hand_has_left_under_your_control_and_not_an_opponents() -> void:
	var engine: MmEngine = _hero_main()
	var revolt: LeftBattlefieldThisTurnCondition = _revolt()
	var hero: MmEffectContext = MmEffectContext.new(engine.hero().id, 0)
	var villain: MmEffectContext = MmEffectContext.new(engine.villain().id, 0)
	assert_false(revolt.is_true(engine.game_state(), hero), "Nothing has left yet.")

	assert_eq(Scenario.cast_and_resolve(engine, "Bounce",
		[MmReference.to_object(Scenario.permanent_named(engine, engine.hero().id, "Squire"))]), "")

	assert_true(revolt.is_true(engine.game_state(), hero))
	assert_false(revolt.is_true(engine.game_state(), villain))
	assert_eq(Scenario.play_until_game_turn(engine, engine.game_state().game_turn + 1), "")
	assert_false(revolt.is_true(engine.game_state(), hero), "A new turn forgets it.")


func test_a_token_that_dies_has_left_the_battlefield_too() -> void:
	var engine: MmEngine = _hero_main()
	var revolt: LeftBattlefieldThisTurnCondition = _revolt()
	assert_eq(Scenario.cast_and_resolve(engine, "Kittens"), "")
	var cat: int = Scenario.tokens_on_battlefield(engine)[0]

	assert_eq(Scenario.cast_and_resolve(engine, "Doom", [MmReference.to_object(cat)]), "")

	assert_true(revolt.is_true(engine.game_state(), MmEffectContext.new(engine.hero().id, 0)))


func test_a_copy_and_a_replay_remember_what_left() -> void:
	var engine: MmEngine = _hero_main()
	assert_eq(Scenario.cast_and_resolve(engine, "Bounce",
		[MmReference.to_object(Scenario.permanent_named(engine, engine.hero().id, "Squire"))]), "")

	var copy: MmEngine = engine.simulation_copy(engine.hero().id, MmRng.new(1))

	assert_true(_revolt().is_true(copy.game_state(), MmEffectContext.new(engine.hero().id, 0)))
	assert_eq(copy.game_state().left_battlefield_this_turn(), engine.game_state().left_battlefield_this_turn())


## "a permanent left the battlefield under your control this turn"
func _revolt() -> LeftBattlefieldThisTurnCondition:
	var revolt: LeftBattlefieldThisTurnCondition = LeftBattlefieldThisTurnCondition.new()
	revolt.whose = MmTrigger.Whose.YOU
	return revolt


func _rallier() -> MmCardDefinition:
	var returned: TargetRequirement = Scenario.target_graveyard_card(Scenario.all_of([Scenario.permanent_card(),
		Scenario.mana_value(2), Scenario.owned_by(MmTrigger.Whose.YOU)]))
	var back: Array[MmEffect] = [Scenario.return_to_battlefield(Scenario.targeted(0))]
	return Scenario.creature("Rallier", 3, 2,
		[Scenario.triggered(Scenario.enters(IsSourceFilter.new()), back, [returned], _revolt())])


## The Hero's precombat main phase on Game Turn 3 with a Squire, holding Rallier, Bounce,
## Doom and Kittens.
func _hero_main() -> MmEngine:
	var hand: Array[MmCardDefinition] = [_rallier(), Scenario.free_bounce("Bounce"), Scenario.free_destroy("Doom"),
		Scenario.free_tokens("Kittens", Scenario.cat())]
	var engine: MmEngine = Scenario.hero_main([Scenario.creature("Squire", 1, 1)], hand)
	assert_not_null(engine, "No seed gave the needed hands.")
	return engine
