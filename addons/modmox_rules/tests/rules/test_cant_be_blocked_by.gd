extends GutTest
## "This creature can't be blocked by [filter]" (CR 509.1b), as Brushfire Elemental's
## "can't be blocked by creatures with power 2 or less", and "can't be blocked except by
## [filter]" with a NotFilter, as Gingerbrute's "except by creatures with haste": a
## restriction on each blocker, as skulk is, asked as blockers are declared.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const Step := MmTurn.Step


func test_a_creature_the_filter_matches_cant_block_it_and_one_it_doesnt_can() -> void:
	var engine: MmEngine = Scenario.combat_ready([_ember()], [_bear(), Scenario.creature("Ogre", 3, 3)])
	var ember: int = Scenario.permanent_named(engine, engine.hero().id, "Ember")
	var bear: int = Scenario.permanent_named(engine, engine.villain().id, "Bear")
	var ogre: int = Scenario.permanent_named(engine, engine.villain().id, "Ogre")
	Scenario.declare_attackers(engine, [ember])

	assert_eq(Scenario.pass_to_blockers(engine), "")

	var decision: DeclareBlockersDecision = engine.pending_decision() as DeclareBlockersDecision
	assert_false(decision.blockable_by_blocker.has(bear), "The Bear's power is 2 or less.")
	assert_eq(decision.blockable_by_blocker[ogre], [ember])
	var before: String = engine.fingerprint()
	assert_ne(engine.submit([[bear, ember]]), "")
	assert_eq(engine.fingerprint(), before)
	assert_eq(engine.submit([[ogre, ember]]), "")


func test_alone_against_creatures_it_matches_it_asks_for_no_blockers() -> void:
	var engine: MmEngine = Scenario.combat_ready([_ember()], [_bear(), _bear()])
	Scenario.declare_attackers(engine, [Scenario.permanent_named(engine, engine.hero().id, "Ember")])

	Scenario.pass_until_step(engine, Step.DECLARE_BLOCKERS)

	assert_true(engine.pending_decision() is PriorityDecision, "Neither Bear can block it.")
	Scenario.pass_until_step(engine, Step.END_OF_COMBAT)
	assert_eq(engine.villain().life, 19)


func test_except_by_only_a_creature_the_filter_matches_can_block_it() -> void:
	var sprinter: MmCardDefinition = _sprinter([_except_by_haste()])
	var goblin: MmCardDefinition = Scenario.creature("Goblin", 1, 1, [HasteAbility.new()])
	var engine: MmEngine = Scenario.combat_ready([sprinter], [_bear(), goblin])
	var attacker: int = Scenario.permanent_named(engine, engine.hero().id, "Sprinter")
	var bear: int = Scenario.permanent_named(engine, engine.villain().id, "Bear")
	var hasty: int = Scenario.permanent_named(engine, engine.villain().id, "Goblin")
	Scenario.declare_attackers(engine, [attacker])

	assert_eq(Scenario.pass_to_blockers(engine), "")

	var decision: DeclareBlockersDecision = engine.pending_decision() as DeclareBlockersDecision
	assert_false(decision.blockable_by_blocker.has(bear), "The Bear has no haste.")
	assert_eq(decision.blockable_by_blocker[hasty], [attacker])


func test_gained_until_end_of_turn_it_lasts_only_this_turn() -> void:
	# Gingerbrute's "{1}: This creature can't be blocked this turn except by creatures with
	# haste.", for {0} here.
	var gained: Array[MmAbility] = [_except_by_haste()]
	var dash: ActivatedAbility = ActivatedAbility.new()
	dash.mana_cost = Scenario.mana_cost(0)
	dash.effects = [Scenario.until_end_of_turn(Scenario.gain_abilities(gained, SourceSelection.new()))]
	var no_cards: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.hero_main([_sprinter([dash])], no_cards, [_bear()])
	assert_not_null(engine, "No seed gave the needed hands.")
	var attacker: int = Scenario.permanent_named(engine, engine.hero().id, "Sprinter")

	assert_eq(Scenario.activate(engine, attacker), "")
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_true(Scenario.now(engine, attacker).has_ability(CantBeBlockedByAbility))
	assert_eq(Scenario.pass_until_step(engine, Step.DECLARE_ATTACKERS), "")
	Scenario.declare_attackers(engine, [attacker])
	Scenario.pass_until_step(engine, Step.DECLARE_BLOCKERS)

	assert_true(engine.pending_decision() is PriorityDecision, "The Bear can't block it this turn.")
	assert_eq(Scenario.play_until_game_turn(engine, engine.game_state().game_turn + 1), "")
	assert_false(Scenario.now(engine, attacker).has_ability(CantBeBlockedByAbility), "CR 514.2")


## A 1/1 with "This creature can't be blocked by creatures with power 2 or less."
func _ember() -> MmCardDefinition:
	var low_power: PowerFilter = PowerFilter.new()
	low_power.amount = 2
	var filter: MmFilter = Scenario.all_of([Scenario.of_type(MmCardTypes.CardType.CREATURE), low_power])
	return Scenario.creature("Ember", 1, 1, [Scenario.cant_be_blocked_by(filter)])


## "This creature can't be blocked except by creatures with haste."
func _except_by_haste() -> CantBeBlockedByAbility:
	var hasty: HasAbilityFilter = HasAbilityFilter.new()
	hasty.ability_kind = HasteAbility
	var creatures_with_haste: MmFilter = Scenario.all_of([Scenario.of_type(MmCardTypes.CardType.CREATURE), hasty])
	return Scenario.cant_be_blocked_by(Scenario.is_not(creatures_with_haste))


## A 1/1 named Sprinter with [param abilities].
func _sprinter(abilities: Array[MmAbility]) -> MmCardDefinition:
	return Scenario.creature("Sprinter", 1, 1, abilities)


func _bear() -> MmCardDefinition:
	return Scenario.creature("Bear", 2, 2)
