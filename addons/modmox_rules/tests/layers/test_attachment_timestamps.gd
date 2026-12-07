extends GutTest
## An Aura or Equipment receives a new timestamp each time it becomes attached (CR 613.7e),
## and its static abilities' effects have that timestamp (CR 613.7a), so within a layer they
## apply after everything older (CR 613.7; engine ADR 0018's addendum on attaching). A
## Greatsword, "Equipped creature gets +3/+1 and has trample", gives trample to a creature
## under a Scream, "Enchanted creature loses all abilities and has base power and toughness
## 0/2", only when it became attached after the Scream.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const Step := MmTurn.Step


func test_an_equipment_attached_after_the_loss_gives_its_ability() -> void:
	var engine: MmEngine = _hero_main([_bear(), Scenario.greatsword()], [Scenario.scream()])
	var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Bear")
	var greatsword: int = Scenario.permanent_named(engine, engine.hero().id, "Greatsword")
	assert_eq(Scenario.cast_and_resolve(engine, "Scream", [MmReference.to_object(bear)]), "")
	assert_lt(greatsword, Scenario.permanent_named(engine, engine.hero().id, "Scream"), "The Greatsword entered first.")

	assert_eq(Scenario.equip_and_resolve(engine, greatsword, bear), "")

	assert_true(Scenario.now(engine, bear).has_ability(TrampleAbility), "CR 613.7e: it became attached after the loss.")
	assert_eq(Scenario.pt(engine, bear), [3, 3])


func test_an_equipment_attached_before_the_loss_loses_its_ability_with_the_rest() -> void:
	var engine: MmEngine = _hero_main([_bear(), Scenario.greatsword()], [Scenario.scream()])
	var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Bear")
	assert_eq(Scenario.equip_and_resolve(engine, Scenario.permanent_named(engine, engine.hero().id, "Greatsword"), bear), "")
	assert_true(Scenario.now(engine, bear).has_ability(TrampleAbility))

	assert_eq(Scenario.cast_and_resolve(engine, "Scream", [MmReference.to_object(bear)]), "")

	assert_false(Scenario.now(engine, bear).has_ability(TrampleAbility))
	assert_eq(Scenario.pt(engine, bear), [3, 3])


func test_equipping_the_creature_it_is_already_on_gives_no_new_timestamp() -> void:
	# CR 701.3b: attaching it to what it is already attached to does nothing.
	var engine: MmEngine = _hero_main([_bear(), Scenario.greatsword()], [Scenario.scream()])
	var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Bear")
	var greatsword: int = Scenario.permanent_named(engine, engine.hero().id, "Greatsword")
	Scenario.equip_and_resolve(engine, greatsword, bear)
	assert_eq(Scenario.cast_and_resolve(engine, "Scream", [MmReference.to_object(bear)]), "")
	var timestamp: int = engine.game_state().object(greatsword).timestamp

	assert_eq(Scenario.equip_and_resolve(engine, greatsword, bear), "")

	assert_eq(Scenario.attached_to(engine, greatsword), bear)
	assert_eq(engine.game_state().object(greatsword).timestamp, timestamp)
	assert_false(Scenario.now(engine, bear).has_ability(TrampleAbility))


func test_moving_the_equipment_away_and_back_gives_its_ability_again() -> void:
	var engine: MmEngine = _hero_main([_bear(), _wolf(), Scenario.greatsword()], [Scenario.scream()])
	var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Bear")
	var wolf: int = Scenario.permanent_named(engine, engine.hero().id, "Wolf")
	var greatsword: int = Scenario.permanent_named(engine, engine.hero().id, "Greatsword")
	Scenario.equip_and_resolve(engine, greatsword, bear)
	assert_eq(Scenario.cast_and_resolve(engine, "Scream", [MmReference.to_object(bear)]), "")
	assert_false(Scenario.now(engine, bear).has_ability(TrampleAbility))

	assert_eq(Scenario.equip_and_resolve(engine, greatsword, wolf), "")
	assert_true(Scenario.now(engine, wolf).has_ability(TrampleAbility))
	assert_eq(Scenario.equip_and_resolve(engine, greatsword, bear), "")

	assert_true(Scenario.now(engine, bear).has_ability(TrampleAbility))
	assert_false(Scenario.now(engine, wolf).has_ability(TrampleAbility))


func test_an_equipment_moved_from_another_creature_gives_its_ability() -> void:
	var engine: MmEngine = _hero_main([_bear(), _wolf(), Scenario.greatsword()], [Scenario.scream()])
	var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Bear")
	var wolf: int = Scenario.permanent_named(engine, engine.hero().id, "Wolf")
	var greatsword: int = Scenario.permanent_named(engine, engine.hero().id, "Greatsword")
	Scenario.equip_and_resolve(engine, greatsword, wolf)
	assert_eq(Scenario.cast_and_resolve(engine, "Scream", [MmReference.to_object(bear)]), "")

	assert_eq(Scenario.equip_and_resolve(engine, greatsword, bear), "")

	assert_true(Scenario.now(engine, bear).has_ability(TrampleAbility))
	assert_false(Scenario.now(engine, wolf).has_ability(TrampleAbility))
	assert_eq(Scenario.pt(engine, bear), [3, 3])
	assert_eq(Scenario.pt(engine, wolf), [2, 2])


func test_a_creature_that_loses_all_its_own_abilities_still_gets_what_its_equipment_grants() -> void:
	# As the Mundane Hex's "This creature loses all abilities": its timestamp is the creature's,
	# and becoming attached always comes after the creature entered.
	var engine: MmEngine = _hero_main([Scenario.greatsword()], [_mundane()])
	var greatsword: int = Scenario.permanent_named(engine, engine.hero().id, "Greatsword")
	assert_eq(Scenario.cast_and_resolve(engine, "Mundane"), "")
	var mundane: int = Scenario.permanent_named(engine, engine.hero().id, "Mundane")
	assert_lt(greatsword, mundane, "The Greatsword entered first.")

	assert_eq(Scenario.equip_and_resolve(engine, greatsword, mundane), "")

	assert_true(Scenario.now(engine, mundane).has_ability(TrampleAbility))


func test_power_and_toughness_are_the_same_whichever_came_first() -> void:
	# CR 613.4: the base 0/2 is set in layer 7b and the +3/+1 added in 7c, whatever the
	# timestamps.
	for equipped_first: bool in [true, false]:
		var engine: MmEngine = _hero_main([_bear(), Scenario.greatsword()], [Scenario.scream()])
		var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Bear")
		var greatsword: int = Scenario.permanent_named(engine, engine.hero().id, "Greatsword")

		if equipped_first:
			Scenario.equip_and_resolve(engine, greatsword, bear)
		assert_eq(Scenario.cast_and_resolve(engine, "Scream", [MmReference.to_object(bear)]), "")
		if not equipped_first:
			Scenario.equip_and_resolve(engine, greatsword, bear)

		assert_eq(Scenario.pt(engine, bear), [3, 3], "Equipped first: %s" % equipped_first)


func test_reconfiguring_gives_the_equipment_a_new_timestamp_too() -> void:
	var engine: MmEngine = _hero_main([_bear(), _gauntlet()], [Scenario.scream()])
	var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Bear")
	var gauntlet: int = Scenario.permanent_named(engine, engine.hero().id, "Gauntlet")
	assert_eq(Scenario.cast_and_resolve(engine, "Scream", [MmReference.to_object(bear)]), "")

	assert_eq(Scenario.equip_and_resolve(engine, gauntlet, bear), "")

	assert_eq(Scenario.attached_to(engine, gauntlet), bear)
	assert_true(Scenario.now(engine, bear).has_ability(LifelinkAbility))


func test_an_aura_that_enters_attached_has_its_id_as_its_timestamp() -> void:
	# CR 613.7d, 613.7e: it enters and becomes attached at once, as a new object.
	var engine: MmEngine = _hero_main([_bear()], [Scenario.scream()])
	var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Bear")

	assert_eq(Scenario.cast_and_resolve(engine, "Scream", [MmReference.to_object(bear)]), "")

	var scream: int = Scenario.permanent_named(engine, engine.hero().id, "Scream")
	assert_eq(Scenario.attached_to(engine, scream), bear)
	assert_eq(engine.game_state().object(scream).timestamp, scream)


func test_a_copy_of_the_state_keeps_the_new_timestamp_and_replays_are_exact() -> void:
	var hero_cards: Array[MmCardDefinition] = [_bear(), Scenario.greatsword()]
	var hand: Array[MmCardDefinition] = [Scenario.scream()]
	var no_cards: Array[MmCardDefinition] = []
	var setup: MmEncounterSetup = Scenario.combat_setup(hero_cards, no_cards, hand)
	var original: MmEngine = Scenario.permanents_ready_with(setup, hero_cards, no_cards, hand, no_cards, 3, Step.PRECOMBAT_MAIN)
	assert_not_null(original, "No seed gave the needed hands.")
	var bear: int = Scenario.permanent_named(original, original.hero().id, "Bear")
	var greatsword: int = Scenario.permanent_named(original, original.hero().id, "Greatsword")
	assert_eq(Scenario.cast_and_resolve(original, "Scream", [MmReference.to_object(bear)]), "")
	assert_eq(Scenario.equip_and_resolve(original, greatsword, bear), "")

	var copy: MmGameState = original.game_state().duplicate_state()

	assert_eq(copy.object(greatsword).timestamp, original.game_state().object(greatsword).timestamp)
	assert_true(copy.characteristics_of(copy.object(bear)).has_ability(TrampleAbility))
	assert_eq(copy.fingerprint(), original.game_state().fingerprint())
	Scenario.play_until_game_turn(original, 5)
	var replayed: MmEngine = MmEngine.replay(setup, original.decision_log())
	assert_eq(replayed.fingerprint(), original.fingerprint())


func test_two_states_that_differ_only_in_the_order_two_equipment_were_attached_have_different_fingerprints() -> void:
	var sword_first: MmEngine = _hero_main([_bear(), Scenario.sword("Sword"), Scenario.sword("Axe", 2)], [])
	var axe_first: MmEngine = _hero_main([_bear(), Scenario.sword("Sword"), Scenario.sword("Axe", 2)], [])
	assert_eq(sword_first.fingerprint(), axe_first.fingerprint())
	_equip_in_order(sword_first, ["Sword", "Axe"])
	_equip_in_order(axe_first, ["Axe", "Sword"])

	# A new turn forgets which abilities resolved, which would tell the two apart on its own.
	Scenario.play_until_game_turn(sword_first, 4)
	Scenario.play_until_game_turn(axe_first, 4)

	assert_eq(Scenario.pt(sword_first, Scenario.permanent_named(sword_first, sword_first.hero().id, "Bear")),
		Scenario.pt(axe_first, Scenario.permanent_named(axe_first, axe_first.hero().id, "Bear")))
	assert_ne(sword_first.fingerprint(), axe_first.fingerprint())


func _bear() -> MmCardDefinition:
	return Scenario.creature("Bear", 2, 2)


func _wolf() -> MmCardDefinition:
	return Scenario.creature("Wolf", 2, 2)


## A 2/2 costing {0} with "This creature loses all abilities", as the Mundane Hex gives one.
func _mundane() -> MmCardDefinition:
	return Scenario.creature("Mundane", 2, 2, [Scenario.continuous_static([Scenario.lose_all_abilities(SourceSelection.new())])])


## A 1/1 artifact creature Equipment costing {0}, after Leech Gauntlet: "Equipped creature
## has lifelink. Reconfigure {0}". Its abilities are the grant, then reconfigure's two.
func _gauntlet() -> MmCardDefinition:
	var definition: MmCardDefinition = Scenario.sash("Gauntlet")
	definition.abilities[0] = Scenario.continuous_static([Scenario.gain_abilities([LifelinkAbility.new()], Scenario.attached())])
	return definition


## Equips the Hero's Equipment named in [param names] to the Bear, in that order.
func _equip_in_order(engine: MmEngine, names: Array[String]) -> void:
	var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Bear")
	for equipment: String in names:
		assert_eq(Scenario.equip_and_resolve(engine, Scenario.permanent_named(engine, engine.hero().id, equipment), bear), "")


func _hero_main(hero_permanents: Array[MmCardDefinition], hand: Array[MmCardDefinition]) -> MmEngine:
	var engine: MmEngine = Scenario.hero_main(hero_permanents, hand)
	assert_not_null(engine, "No seed gave the needed hands.")
	return engine
