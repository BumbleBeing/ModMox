extends GutTest
## IsInSelectionFilter: whatever a Selection finds, and wrapped in a NotFilter "other than
## it", as Phalanx Tactics's "Target creature you control gets +2/+1 until end of turn. Each
## other creature you control gets +1/+1 until end of turn." says of its target.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const Step := MmTurn.Step
const CardType := MmCardTypes.CardType


func test_each_other_creature_you_control_leaves_out_the_target() -> void:
	var engine: MmEngine = _hero_main([Scenario.creature("Leader", 2, 2), Scenario.creature("Follower", 2, 2)],
		[Scenario.creature("Rival", 2, 2)], [_phalanx()])
	var hero_id: int = engine.hero().id
	var leader: int = Scenario.permanent_named(engine, hero_id, "Leader")

	Scenario.cast_and_resolve(engine, "Phalanx", [MmReference.to_object(leader)])

	assert_eq(Scenario.pt(engine, leader), [4, 3] as Array[int], "The target gets +2/+1 and not the +1/+1 as well.")
	assert_eq(Scenario.pt(engine, Scenario.permanent_named(engine, hero_id, "Follower")), [3, 3] as Array[int],
		"Each other creature you control gets +1/+1.")
	assert_eq(Scenario.pt(engine, Scenario.permanent_named(engine, engine.villain().id, "Rival")), [2, 2] as Array[int],
		"Not a creature you don't control.")


func test_a_creature_arriving_after_it_resolved_gets_nothing() -> void:
	var engine: MmEngine = _hero_main([Scenario.creature("Leader", 2, 2)], [], [_phalanx(), Scenario.creature("Latecomer", 2, 2)])
	var hero_id: int = engine.hero().id

	Scenario.cast_and_resolve(engine, "Phalanx", [MmReference.to_object(Scenario.permanent_named(engine, hero_id, "Leader"))])
	Scenario.cast_and_resolve(engine, "Latecomer")

	assert_eq(Scenario.pt(engine, Scenario.permanent_named(engine, hero_id, "Latecomer")), [2, 2] as Array[int],
		"CR 611.2c: what it affects is fixed as it resolves.")


func test_it_matches_what_its_selection_finds_players_too() -> void:
	var engine: MmEngine = _hero_main([], [], [])
	var state: MmGameState = engine.game_state()
	var context: MmEffectContext = MmEffectContext.new(engine.hero().id, 0)
	var is_you: IsInSelectionFilter = IsInSelectionFilter.new()
	is_you.selection = Scenario.you()

	assert_true(is_you.matches(state, MmReference.to_player(engine.hero().id), context))
	assert_false(is_you.matches(state, MmReference.to_player(engine.villain().id), context))
	assert_true(Scenario.is_not(is_you).matches(state, MmReference.to_player(engine.villain().id), context), "Other than you.")


## Phalanx Tactics as an instant costing {0}.
func _phalanx() -> MmCardDefinition:
	var the_target: IsInSelectionFilter = IsInSelectionFilter.new()
	the_target.selection = Scenario.targeted(0)
	var others: EachSelection = Scenario.each(Scenario.all_of([Scenario.creature_you_control(), Scenario.is_not(the_target)]))
	return Scenario.instant("Phalanx", Scenario.mana_cost(0), [Scenario.target(Scenario.creature_you_control())],
		[Scenario.until_end_of_turn(Scenario.modify_pt(2, 1, Scenario.targeted(0))),
		Scenario.until_end_of_turn(Scenario.modify_pt(1, 1, others))])


func _hero_main(hero_permanents: Array[MmCardDefinition], villain_permanents: Array[MmCardDefinition],
		hero_extras: Array[MmCardDefinition]) -> MmEngine:
	var no_cards: Array[MmCardDefinition] = []
	var setup: MmEncounterSetup = Scenario.combat_setup(hero_permanents, villain_permanents, hero_extras)
	var engine: MmEngine = Scenario.permanents_ready_with(setup, hero_permanents, villain_permanents, hero_extras, no_cards, 3,
		Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hands.")
	return engine
