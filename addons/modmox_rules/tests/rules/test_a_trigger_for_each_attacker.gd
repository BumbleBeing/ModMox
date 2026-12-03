extends GutTest
## "Whenever a creature you control with power 2 or less attacks", as Raid Bombardment says
## (CR 508.3a, 603.2c, engine ADR 0017's third addendum): an AttackersDeclaredTrigger with
## is_each triggers once for each attacker that matches, each time with that attacker as
## "that creature".
## "The player that creature is attacking" is a DefendingPlayerSelection: one on one, the
## defending player. Bombard is an enchantment costing {0}: "Whenever a creature you control
## with power 2 or less attacks, this enchantment deals 1 damage to the player that creature
## is attacking."

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const Step := MmTurn.Step


func test_two_small_attackers_trigger_it_twice() -> void:
	var engine: MmEngine = _combat_ready([_bombard(), _bear("Ant"), _bear("Bee")], [])
	var life: int = engine.villain().life

	assert_eq(Scenario.declare_attackers(engine, _hero_creatures(engine)), "")

	assert_eq(Scenario.events_of(engine, AbilityTriggeredEvent).size(), 2, "Once for each.")
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_eq(engine.villain().life, life - 2)
	assert_eq(engine.hero().life, 20, "Never the attacking player.")


func test_only_the_attackers_that_match_trigger_it() -> void:
	var engine: MmEngine = _combat_ready([_bombard(), _bear("Ant"), Scenario.creature("Ogre", 3, 3)], [])

	assert_eq(Scenario.declare_attackers(engine, _hero_creatures(engine)), "")

	assert_eq(Scenario.stacked_abilities(engine).size(), 1, "Not for the Ogre, power 3.")


func test_one_big_attacker_triggers_nothing() -> void:
	var engine: MmEngine = _combat_ready([_bombard(), Scenario.creature("Ogre", 3, 3)], [])

	assert_eq(Scenario.declare_attackers(engine, _hero_creatures(engine)), "")

	assert_eq(Scenario.stacked_abilities(engine).size(), 0)


func test_that_creature_is_each_attacker_in_turn() -> void:
	var trigger: AttackersDeclaredTrigger = _each_attacker()
	var effects: Array[MmEffect] = [Scenario.until_end_of_turn(Scenario.modify_pt(1, 0, TriggeringObjectSelection.new()))]
	var banner: MmCardDefinition = Scenario.enchantment("Banner", [Scenario.triggered(trigger, effects)])
	var engine: MmEngine = _combat_ready([banner, _bear("Ant"), _bear("Bee")], [])
	var ant: int = Scenario.permanent_named(engine, engine.hero().id, "Ant")
	var bee: int = Scenario.permanent_named(engine, engine.hero().id, "Bee")

	assert_eq(Scenario.declare_attackers(engine, [ant, bee]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.pt(engine, ant), [3, 2], "Each gets its own +1/+0, once.")
	assert_eq(Scenario.pt(engine, bee), [3, 2])


func test_without_is_each_it_triggers_once() -> void:
	var engine: MmEngine = _combat_ready([_bombard(false), _bear("Ant"), _bear("Bee")], [])

	assert_eq(Scenario.declare_attackers(engine, _hero_creatures(engine)), "")

	assert_eq(Scenario.stacked_abilities(engine).size(), 1, "CR 603.2c: \"one or more\" is one event, one trigger.")


func test_the_villains_attackers_deal_it_to_the_hero() -> void:
	var engine: MmEngine = _combat_ready([], [_bombard(), _bear("Wolf")])
	Scenario.pass_until_step(engine, Step.END_OF_COMBAT)
	Scenario.play_until_step(engine, 4, Step.DECLARE_ATTACKERS)
	var life: int = engine.hero().life

	assert_eq(Scenario.declare_attackers(engine, [Scenario.permanent_named(engine, engine.villain().id, "Wolf")]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(engine.hero().life, life - 1, "The player the Wolf attacks.")


func test_outside_combat_the_defending_player_is_no_one() -> void:
	var engine: MmEngine = _combat_ready([_bear("Ant")], [])
	var context: MmEffectContext = MmEffectContext.new(engine.hero().id, 0)

	assert_eq(DefendingPlayerSelection.new().select(engine.game_state(), context).size(), 0, "No attackers declared yet.")
	assert_eq(Scenario.declare_attackers(engine, _hero_creatures(engine)), "")
	var defending: Array[MmReference] = DefendingPlayerSelection.new().select(engine.game_state(), context)
	assert_eq(defending.size(), 1)
	assert_true(defending[0].equals(MmReference.to_player(engine.villain().id)))


# --- Helpers ---------------------------------------------------------------------------


## Bombard, with [param is_each] for its trigger.
func _bombard(is_each: bool = true) -> MmCardDefinition:
	var trigger: AttackersDeclaredTrigger = _each_attacker()
	trigger.is_each = is_each
	var effects: Array[MmEffect] = [Scenario.deal_damage(1, DefendingPlayerSelection.new())]
	return Scenario.enchantment("Bombard", [Scenario.triggered(trigger, effects)])


## "Whenever a creature you control with power 2 or less attacks".
func _each_attacker() -> AttackersDeclaredTrigger:
	var trigger: AttackersDeclaredTrigger = AttackersDeclaredTrigger.new()
	trigger.filter = Scenario.power(2)
	trigger.is_each = true
	return trigger


func _bear(card_name: String) -> MmCardDefinition:
	return Scenario.creature(card_name, 2, 2)


func _combat_ready(hero_permanents: Array[MmCardDefinition], villain_permanents: Array[MmCardDefinition]) -> MmEngine:
	var engine: MmEngine = Scenario.combat_ready(hero_permanents, villain_permanents)
	assert_not_null(engine, "No seed gave the needed hands.")
	return engine


func _hero_creatures(engine: MmEngine) -> Array[int]:
	var found: Array[int] = []
	for game_object: MmGameObject in engine.game_state().battlefield.objects():
		if game_object.controller_id == engine.hero().id and game_object.definition.card_types.has(MmCardTypes.CardType.CREATURE):
			found.append(game_object.id)
	return found
