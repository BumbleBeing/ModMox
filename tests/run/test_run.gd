extends GutTest
## The run's state (milestones 16 and 17): its Hearts and gold, the Active Deck and the
## encounter's setup built from it (ADRs 0025 and 0028), and the Stage the Run Seed rolls,
## with its map, its Boss and the Villains met on it (ADRs 0024 and 0026).

const ALPHA: String = "res://content/cards/alpha/%s.tres"


## T1: the same Run Seed gives the same Stage, map, Boss and Villains in order.
func test_the_same_run_seed_gives_the_same_stage_map_boss_and_villains() -> void:
	var first: Run = Run.debug(42)
	var second: Run = Run.debug(42)

	assert_eq(first.stage_visit.stage, second.stage_visit.stage)
	assert_eq(_describe(first.stage_visit.map), _describe(second.stage_visit.map))
	assert_eq(first.stage_visit.boss, second.stage_visit.boss)
	assert_eq(first.stage_visit.offsets, second.stage_visit.offsets)
	assert_eq(_walk(first), _walk(second))


func test_other_run_seeds_give_other_stages_and_maps() -> void:
	var stages: Dictionary[StageDefinition, bool] = {}
	var maps: Dictionary[String, bool] = {}
	for run_seed: int in 20:
		# Milestone 29: Kitty Keep alone is Ready, so every Stage is made Ready to vary them.
		var run: Run = Run.debug(run_seed, null, Run.FIRST_TIER, ContentStages.all())
		stages[run.stage_visit.stage] = true
		maps[_describe(run.stage_visit.map)] = true

	assert_gt(stages.size(), 1)
	assert_gt(maps.size(), 1)


func test_a_debug_run_starts_on_the_start_node_of_a_tier_one_stage() -> void:
	var run: Run = Run.debug(7)

	assert_eq(run.stage_visit.stage.tier, 1)
	assert_eq(run.stage_visit.node().kind, StageMap.Kind.START)
	assert_true(run.stage_visit.stage.bosses.has(run.stage_visit.boss))
	assert_false(run.is_won())


## T8 (milestone 17): beating the Boss beats the Stage; only the fifth wins the run
## (milestone 19).
func test_beating_the_boss_beats_the_stage() -> void:
	var run: Run = Run.debug(5)

	_walk(run)

	assert_true(run.is_stage_beaten())
	assert_false(run.is_won(), "A Tier 1 Boss does not win the run.")
	assert_eq(run.hearts, Run.STARTING_HEARTS)


func test_losing_to_the_boss_costs_a_heart_and_meets_it_again() -> void:
	var run: Run = Run.debug(5)
	while run.stage_visit.node().kind != StageMap.Kind.BOSS:
		if run.stage_visit.must_play():
			run.record_encounter(true)
		else:
			if run.stage_visit.must_take():
				run.take_from_trove(0)
			if run.stage_visit.must_answer():
				run.answer_in_passing()
			run.move_to(run.stage_visit.choices()[0])

	run.record_encounter(false)

	assert_eq(run.hearts, Run.STARTING_HEARTS - 1)
	assert_eq(run.stage_visit.meeting, run.stage_visit.boss)
	assert_false(run.is_won())


func test_each_encounter_gets_its_own_encounter_seed() -> void:
	var run: Run = Run.debug(5)
	var first: int = run.next_encounter_seed()
	var second: int = run.next_encounter_seed()
	assert_ne(first, second)
	var again: Run = Run.debug(5)
	assert_eq(again.next_encounter_seed(), first)


func test_walking_the_stage_does_not_change_the_encounter_seeds() -> void:
	var plain: Run = Run.debug(9)
	var busy: Run = Run.debug(9)

	_walk(busy)

	assert_eq(busy.next_encounter_seed(), plain.next_encounter_seed())


func test_a_win_keeps_the_hearts() -> void:
	var run: Run = Run.debug(1)
	run.record_encounter(true)
	assert_eq(run.hearts, Run.STARTING_HEARTS)


func test_a_loss_costs_a_heart_and_the_last_one_ends_the_run() -> void:
	var run: Run = Run.debug(1)
	run.record_encounter(false)
	assert_eq(run.hearts, Run.STARTING_HEARTS - 1)
	assert_false(run.is_lost())
	run.record_encounter(false)
	run.record_encounter(false)
	assert_eq(run.hearts, 0)
	assert_true(run.is_lost())
	run.record_encounter(false)
	assert_eq(run.hearts, 0)


func test_the_heros_setup_is_exactly_the_active_deck_with_fresh_basic_lands() -> void:
	var run: Run = Run.debug(3)
	var active: Deck = run.deckbox.active()
	var setup: MmPlayerSetup = run.hero_setup()
	assert_eq(setup.deck.size(), active.size())
	var owned: Array[MmRunCard] = []
	for id: int in active.card_ids:
		owned.append(run.collection.card(id).run_card)
	var lands: Dictionary[String, int] = {}
	for run_card: MmRunCard in setup.deck:
		if owned.has(run_card):
			owned.erase(run_card)
		else:
			assert_true(run_card.base.supertypes.has(MmCardTypes.Supertype.BASIC), run_card.base.name)
			lands[run_card.base.name] = lands.get(run_card.base.name, 0) + 1
	assert_true(owned.is_empty(), "every Run Card of the Deck is in the setup itself")
	assert_eq(lands, active.basic_lands)


func test_each_setup_gets_new_basic_lands() -> void:
	var run: Run = Run.debug(3)
	var first: MmPlayerSetup = run.hero_setup()
	var second: MmPlayerSetup = run.hero_setup()
	for run_card: MmRunCard in first.deck:
		if run_card.base.supertypes.has(MmCardTypes.Supertype.BASIC):
			assert_false(second.deck.has(run_card))


func test_a_modded_card_keeps_its_mods_in_the_setup() -> void:
	var run: Run = Run.debug(3)
	var card: DeckbuilderCard = run.collection.card(run.deckbox.active().card_ids[0])
	var mod: Mod = Mod.new()
	mod.name = "Ember"
	var symbol: AddManaCostModification = AddManaCostModification.new()
	symbol.cost = MmManaCost.new()
	symbol.cost.symbols = [MmMana.Type.RED] as Array[MmMana.Type]
	mod.mod_cost = symbol
	card.attach(mod)
	assert_true(run.hero_setup().deck.has(card.run_card))
	assert_true(card.run_card.modifications.has(symbol))


## Walks the Stage to its Boss and beats it: the first choice at every Node, every
## encounter won. Says which Villains were met, in order.
func _walk(run: Run) -> Array[String]:
	var met: Array[String] = []
	while not run.is_stage_beaten():
		if run.stage_visit.must_play():
			met.append(run.stage_visit.meeting.name)
			run.record_encounter(true)
		else:
			if run.stage_visit.must_take():
				run.take_from_trove(0)
			if run.stage_visit.must_answer():
				run.answer_in_passing()
			assert_eq(run.move_to(run.stage_visit.choices()[0]), "")
	return met


func _describe(map: StageMap) -> String:
	var lines: PackedStringArray = []
	for node: MapNode in map.nodes:
		lines.append("%d %d %d %s %d" % [node.row, node.column, node.kind, node.forward, node.side])
	return "\n".join(lines)
