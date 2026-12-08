extends GutTest
## "If you cast this spell during your main phase", as Tail Swipe says: true for a spell that
## was cast in a main phase, precombat or postcombat, of its controller's turn (CR 505.1). A
## step never ends while the stack holds anything (CR 500.2), so a spell resolves in the step
## it was cast in, and the condition is asked as it resolves. A copy of a spell was never cast
## (CR 707.10), so it is false for a copy. Rush is an instant costing {0}, "If you cast this
## spell during your main phase, you gain 1 life.", and Twin copies a spell.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const Step := MmTurn.Step


func test_cast_in_your_precombat_main_phase_it_was_cast_during_your_main_phase() -> void:
	var engine: MmEngine = _hero_ready([_rush()], 3, Step.PRECOMBAT_MAIN)
	var life: int = engine.hero().life

	assert_eq(_cast_and_resolve(engine, "Rush"), "")

	assert_eq(engine.hero().life, life + 1)


func test_cast_in_your_postcombat_main_phase_it_was_cast_during_your_main_phase() -> void:
	var engine: MmEngine = _hero_ready([_rush()], 3, Step.POSTCOMBAT_MAIN)
	var life: int = engine.hero().life

	assert_eq(_cast_and_resolve(engine, "Rush"), "")

	assert_eq(engine.hero().life, life + 1, "CR 505.1: either main phase.")


func test_cast_in_your_beginning_of_combat_step_it_was_not() -> void:
	var engine: MmEngine = _hero_ready([_rush()], 3, Step.BEGINNING_OF_COMBAT)
	var life: int = engine.hero().life

	assert_eq(_cast_and_resolve(engine, "Rush"), "")

	assert_eq(engine.hero().life, life)


func test_cast_in_an_opponents_main_phase_it_was_not() -> void:
	var engine: MmEngine = _hero_ready([_rush()], 4, Step.PRECOMBAT_MAIN)
	var life: int = engine.hero().life
	assert_eq(engine.game_state().active_player_id, engine.villain().id)
	assert_eq(Scenario.pass_priority(engine), "", "The Villain passes in their own main phase.")

	assert_eq(_cast_and_resolve(engine, "Rush"), "")

	assert_eq(engine.hero().life, life, "It is the Villain's main phase, not the Hero's.")


func test_a_copy_was_never_cast_so_it_was_not_cast_during_your_main_phase() -> void:
	var engine: MmEngine = _hero_ready([_rush(), Scenario.free_twin()], 3, Step.PRECOMBAT_MAIN)
	var life: int = engine.hero().life
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Rush")), "")
	var rush: int = Scenario.stack_ids(engine)[0]

	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Twin"), [MmReference.to_object(rush)]), "")
	Scenario.resolve_stack(engine)

	assert_eq(engine.hero().life, life + 1, "CR 707.10: the card from the hand gains 1, its copy nothing.")


## An instant costing {0}: "If you cast this spell during your main phase, you gain 1 life."
func _rush() -> MmCardDefinition:
	return Scenario.instant("Rush", Scenario.mana_cost(0), [],
		[Scenario.if_then(Scenario.cast_during_main_phase(), Scenario.gain_life(1, Scenario.you()))])


## Casts [param card_name] from the priority holder's hand and resolves the stack.
func _cast_and_resolve(engine: MmEngine, card_name: String) -> String:
	var error: String = Scenario.cast_and_resolve(engine, card_name)
	return error if error != "" else Scenario.resolve_stack(engine)


## Stops at the first decision of [param step] in [param game_turn], the Hero holding
## [param hand].
func _hero_ready(hand: Array[MmCardDefinition], game_turn: int, step: MmTurn.Step) -> MmEngine:
	var no_cards: Array[MmCardDefinition] = []
	var setup: MmEncounterSetup = Scenario.combat_setup(no_cards, no_cards, hand)
	var engine: MmEngine = Scenario.permanents_ready_with(setup, no_cards, no_cards, hand, no_cards, game_turn, step)
	assert_not_null(engine, "No seed gave the needed hands.")
	return engine
