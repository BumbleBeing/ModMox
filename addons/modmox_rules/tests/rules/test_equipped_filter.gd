extends GutTest
## "Equipped" (CR 301.5): a permanent with an Equipment attached to it, as in "Equipped
## creatures you control get +1/+1" (Kemba, Kha Enduring), "As long as this creature is
## equipped, it has first strike and lifelink" (Sunspear Shikari) and "Equipped creatures
## you control gain indestructible until end of turn" (Resistance Reunited).

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const Step := MmTurn.Step
const CardType := MmCardTypes.CardType


func test_equipped_creatures_you_control_get_the_bonus_and_unequipped_ones_do_not() -> void:
	var engine: MmEngine = _hero_main([Scenario.kemba(), _bear(), _wolf(), Scenario.sword("Sword", 0)], [], [])
	var kemba: int = Scenario.permanent_named(engine, engine.hero().id, "Kemba")
	var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Bear")
	var wolf: int = Scenario.permanent_named(engine, engine.hero().id, "Wolf")
	var sword: int = Scenario.permanent_named(engine, engine.hero().id, "Sword")
	assert_eq(Scenario.pt(engine, bear), [2, 2], "Nothing is equipped yet.")

	Scenario.equip_and_resolve(engine, sword, bear)

	assert_eq(Scenario.pt(engine, bear), [3, 3])
	assert_eq(Scenario.pt(engine, wolf), [3, 3], "Unequipped.")
	assert_eq(Scenario.pt(engine, kemba), [2, 2], "Unequipped.")


func test_an_opponents_equipped_creature_does_not_get_the_bonus() -> void:
	var engine: MmEngine = _hero_main([_bear(), Scenario.sword("Sword", 0)], [Scenario.kemba()], [])
	var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Bear")
	var sword: int = Scenario.permanent_named(engine, engine.hero().id, "Sword")

	Scenario.equip_and_resolve(engine, sword, bear)

	assert_eq(Scenario.pt(engine, bear), [2, 2], "The Villain's Kemba gives only the Villain's creatures.")


func test_a_creature_with_two_equipment_is_equipped_once() -> void:
	var engine: MmEngine = _hero_main([Scenario.kemba(), _bear(), Scenario.sword("Sword", 0), Scenario.sword("Axe", 0)], [], [])
	var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Bear")

	Scenario.equip_and_resolve(engine, Scenario.permanent_named(engine, engine.hero().id, "Sword"), bear)
	Scenario.equip_and_resolve(engine, Scenario.permanent_named(engine, engine.hero().id, "Axe"), bear)

	assert_eq(Scenario.pt(engine, bear), [3, 3])


func test_it_never_matches_a_player_or_an_unattached_equipment() -> void:
	var engine: MmEngine = _hero_main([_bear(), Scenario.sword("Sword", 0)], [], [])
	var state: MmGameState = engine.game_state()
	var sword: int = Scenario.permanent_named(engine, engine.hero().id, "Sword")
	Scenario.equip_and_resolve(engine, sword, Scenario.permanent_named(engine, engine.hero().id, "Bear"))

	assert_false(Scenario.equipped().matches(state, MmReference.to_player(engine.hero().id), null))
	assert_false(Scenario.equipped().matches(state, _object(sword), null), "The Equipment itself is not equipped.")


func test_unequipped_matches_only_creatures_with_nothing_attached() -> void:
	var unequipped_anthem: MmCardDefinition = Scenario.enchantment("Banner",
		[Scenario.continuous_static([Scenario.modify_pt(1, 1, Scenario.each_creature(Scenario.is_not(Scenario.equipped())))])])
	var engine: MmEngine = _hero_main([unequipped_anthem, _bear(), _wolf(), Scenario.sword("Sword", 0)], [], [])
	var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Bear")
	var wolf: int = Scenario.permanent_named(engine, engine.hero().id, "Wolf")

	Scenario.equip_and_resolve(engine, Scenario.permanent_named(engine, engine.hero().id, "Sword"), bear)

	assert_eq(Scenario.pt(engine, bear), [2, 2])
	assert_eq(Scenario.pt(engine, wolf), [4, 4])


func test_as_long_as_it_is_equipped_it_has_first_strike_and_lifelink() -> void:
	var engine: MmEngine = _hero_main([Scenario.shikari(), Scenario.sword("Sword", 0)], [], [])
	var shikari: int = Scenario.permanent_named(engine, engine.hero().id, "Shikari")
	assert_false(Scenario.now(engine, shikari).has_ability(FirstStrikeAbility))
	assert_false(Scenario.now(engine, shikari).has_ability(LifelinkAbility))

	Scenario.equip_and_resolve(engine, Scenario.permanent_named(engine, engine.hero().id, "Sword"), shikari)

	assert_true(Scenario.now(engine, shikari).has_ability(FirstStrikeAbility))
	assert_true(Scenario.now(engine, shikari).has_ability(LifelinkAbility))


func test_it_loses_first_strike_and_lifelink_once_unequipped() -> void:
	var engine: MmEngine = _hero_main([Scenario.shikari(), _bear(), Scenario.sword("Sword", 0)], [], [])
	var shikari: int = Scenario.permanent_named(engine, engine.hero().id, "Shikari")
	var sword: int = Scenario.permanent_named(engine, engine.hero().id, "Sword")
	Scenario.equip_and_resolve(engine, sword, shikari)

	Scenario.equip_and_resolve(engine, sword, Scenario.permanent_named(engine, engine.hero().id, "Bear"))

	assert_false(Scenario.now(engine, shikari).has_ability(FirstStrikeAbility))
	assert_false(Scenario.now(engine, shikari).has_ability(LifelinkAbility))


func test_equipped_creatures_gain_indestructible_until_end_of_turn() -> void:
	var engine: MmEngine = _hero_main([_bear(), _wolf(), Scenario.sword("Sword", 0)], [],
		[Scenario.free_reunite(), Scenario.free_destroy("Murder")])
	var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Bear")
	var wolf: int = Scenario.permanent_named(engine, engine.hero().id, "Wolf")
	Scenario.equip_and_resolve(engine, Scenario.permanent_named(engine, engine.hero().id, "Sword"), bear)

	Scenario.cast_and_resolve(engine, "Reunite")

	assert_true(Scenario.now(engine, bear).has_ability(IndestructibleAbility))
	assert_false(Scenario.now(engine, wolf).has_ability(IndestructibleAbility))
	Scenario.cast_and_resolve(engine, "Murder", [_object(bear)])
	assert_eq(Scenario.permanents_named(engine, engine.hero().id, "Bear"), [bear])


func _object(id: int) -> MmReference:
	return MmReference.to_object(id)


func _bear() -> MmCardDefinition:
	return Scenario.creature("Bear", 2, 2)


func _wolf() -> MmCardDefinition:
	return Scenario.creature("Wolf", 3, 3)


func _hero_main(hero_permanents: Array[MmCardDefinition], villain_permanents: Array[MmCardDefinition],
		hero_extras: Array[MmCardDefinition]) -> MmEngine:
	var engine: MmEngine = Scenario.hero_main(hero_permanents, hero_extras, villain_permanents)
	assert_not_null(engine, "No seed gave the needed hands.")
	return engine
