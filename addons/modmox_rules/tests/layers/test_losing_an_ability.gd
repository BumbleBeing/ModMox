extends GutTest
## "[affected] loses [abilities]" (layer 6, CR 613.1f), as Rebel Salvo's "Rebel Salvo deals 5
## damage to target creature. That permanent loses indestructible until end of turn." An
## effect that removes an ability removes every instance of it, and of an effect that adds
## it and one that removes it the most recent prevails (CR 113.10, 613.7; engine ADR 0018,
## "losing a named ability"). Salvo is that spell as an instant costing {0}.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")


func test_the_damage_is_dealt_and_then_indestructible_is_lost_in_the_same_resolution() -> void:
	var engine: MmEngine = _hero_main([], [_statue()], [Scenario.free_salvo()])
	var statue: int = Scenario.permanent_named(engine, engine.villain().id, "Statue")
	var before: int = engine.event_log().size()

	assert_eq(Scenario.cast_and_resolve(engine, "Salvo", [MmReference.to_object(statue)]), "")

	var events: Array[MmEvent] = engine.event_log().slice(before)
	var damaged: int = _first_index(events, func(event: MmEvent) -> bool:
		return event is DamageEvent and (event as DamageEvent).recipient.id == statue)
	var lost: int = _first_index(events, func(event: MmEvent) -> bool:
		return event is ContinuousEffectCreatedEvent and (event as ContinuousEffectCreatedEvent).continuous is LoseAbilitiesContinuousEffect)
	var resolved: int = _first_index(events, func(event: MmEvent) -> bool:
		return event is ZoneChangeEvent and (event as ZoneChangeEvent).reason == ZoneChangeEvent.Reason.RESOLVED)
	var destroyed: int = _first_index(events, func(event: MmEvent) -> bool:
		return event is ZoneChangeEvent and (event as ZoneChangeEvent).object_id == statue)
	assert_ne(damaged, -1)
	assert_gt(lost, damaged, "The damage is dealt first, then the loss.")
	assert_gt(resolved, lost, "Both in the one resolution.")
	assert_gt(destroyed, resolved, "CR 704.3: state-based actions are checked only once it has resolved.")


func test_an_indestructible_creature_dealt_lethal_damage_dies_as_state_based_actions_are_checked() -> void:
	var engine: MmEngine = _hero_main([], [_statue()], [Scenario.free_salvo(), Scenario.free_shock("Blast", 5)])
	var statue: int = Scenario.permanent_named(engine, engine.villain().id, "Statue")

	assert_eq(Scenario.cast_and_resolve(engine, "Blast", [MmReference.to_object(statue)]), "")
	assert_eq(Scenario.damage_on(engine, statue), 5, "CR 702.12b: lethal damage alone does not destroy it.")
	assert_eq(Scenario.cast_and_resolve(engine, "Salvo", [MmReference.to_object(statue)]), "")

	assert_eq(Scenario.permanent_named(engine, engine.villain().id, "Statue"), -1, "CR 704.5g")
	assert_ne(Scenario.card_in_graveyard(engine, engine.villain(), "Statue"), -1)


func test_indestructible_from_an_equipment_is_lost_and_the_equipment_keeps_its_own() -> void:
	var engine: MmEngine = _hero_main([Scenario.creature("Bear", 2, 2), _kaldra()], [], [Scenario.free_salvo()])
	var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Bear")
	var kaldra: int = Scenario.permanent_named(engine, engine.hero().id, "Kaldra")
	assert_eq(Scenario.equip_and_resolve(engine, kaldra, bear), "")
	assert_true(Scenario.now(engine, bear).has_ability(IndestructibleAbility))

	assert_eq(Scenario.cast_and_resolve(engine, "Salvo", [MmReference.to_object(bear)]), "")

	assert_eq(Scenario.permanent_named(engine, engine.hero().id, "Bear"), -1)
	assert_eq(Scenario.attached_to(engine, kaldra), 0, "CR 704.5n")
	assert_true(Scenario.now(engine, kaldra).has_ability(IndestructibleAbility), "The Equipment was not its target.")


func test_indestructible_gained_earlier_this_turn_is_lost() -> void:
	# As Bladed Battle-Fan's trigger or Resistance Reunited gives it: the Salvo's effect is later.
	var engine: MmEngine = _hero_main([Scenario.creature("Bear", 2, 2)], [], [_shield(), Scenario.free_salvo()])
	var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Bear")
	assert_eq(Scenario.cast_and_resolve(engine, "Shield", [MmReference.to_object(bear)]), "")
	assert_true(Scenario.now(engine, bear).has_ability(IndestructibleAbility))

	assert_eq(Scenario.cast_and_resolve(engine, "Salvo", [MmReference.to_object(bear)]), "")

	assert_eq(Scenario.permanent_named(engine, engine.hero().id, "Bear"), -1)


func test_every_instance_is_lost() -> void:
	var engine: MmEngine = _hero_main([_statue()], [], [_shield(), Scenario.free_salvo()])
	var statue: int = Scenario.permanent_named(engine, engine.hero().id, "Statue")
	assert_eq(Scenario.cast_and_resolve(engine, "Shield", [MmReference.to_object(statue)]), "")
	assert_eq(_indestructibles(engine, statue), 2, "Its own and the one it gained.")

	assert_eq(Scenario.cast_and_resolve(engine, "Salvo", [MmReference.to_object(statue)]), "")

	assert_eq(Scenario.permanent_named(engine, engine.hero().id, "Statue"), -1, "CR 113.10: both are gone.")


func test_indestructible_gained_after_the_loss_is_kept() -> void:
	for shielded: bool in [false, true]:
		var engine: MmEngine = _hero_main([_wall()], [], [Scenario.free_salvo(), _shield(), Scenario.free_shock("Shock", 1)])
		var wall: int = Scenario.permanent_named(engine, engine.hero().id, "Wall")
		assert_eq(Scenario.cast_and_resolve(engine, "Salvo", [MmReference.to_object(wall)]), "")
		assert_false(Scenario.now(engine, wall).has_ability(IndestructibleAbility))
		assert_true(Scenario.now(engine, wall).has_ability(FlyingAbility), "Only indestructible is lost.")
		if shielded:
			assert_eq(Scenario.cast_and_resolve(engine, "Shield", [MmReference.to_object(wall)]), "")
			assert_true(Scenario.now(engine, wall).has_ability(IndestructibleAbility), "CR 613.7: the later effect applies last.")

		assert_eq(Scenario.cast_and_resolve(engine, "Shock", [MmReference.to_object(wall)]), "")

		var survived: bool = Scenario.permanent_named(engine, engine.hero().id, "Wall") != -1
		assert_eq(survived, shielded, "6 damage on a 0/6 kills it only while it has no indestructible.")


func test_indestructible_from_an_equipment_attached_after_the_loss_is_kept() -> void:
	# CR 613.7e: the Equipment gets a new timestamp as it becomes attached, later than the loss.
	var engine: MmEngine = _hero_main([_wall(), _kaldra()], [], [Scenario.free_salvo(), Scenario.free_shock("Shock", 1)])
	var wall: int = Scenario.permanent_named(engine, engine.hero().id, "Wall")
	var kaldra: int = Scenario.permanent_named(engine, engine.hero().id, "Kaldra")
	assert_eq(Scenario.cast_and_resolve(engine, "Salvo", [MmReference.to_object(wall)]), "")
	assert_false(Scenario.now(engine, wall).has_ability(IndestructibleAbility))

	assert_eq(Scenario.equip_and_resolve(engine, kaldra, wall), "")

	assert_eq(_indestructibles(engine, wall), 1, "The Equipment's, and not its own, which the loss still takes.")
	assert_eq(Scenario.cast_and_resolve(engine, "Shock", [MmReference.to_object(wall)]), "")
	assert_ne(Scenario.permanent_named(engine, engine.hero().id, "Wall"), -1, "6 damage on a 0/6 with indestructible.")


func test_the_loss_ends_at_end_of_turn() -> void:
	var engine: MmEngine = _hero_main([_wall()], [], [Scenario.free_salvo()])
	var wall: int = Scenario.permanent_named(engine, engine.hero().id, "Wall")
	assert_eq(Scenario.cast_and_resolve(engine, "Salvo", [MmReference.to_object(wall)]), "")
	assert_false(Scenario.now(engine, wall).has_ability(IndestructibleAbility))

	Scenario.play_until_game_turn(engine, 4)

	assert_true(Scenario.now(engine, wall).has_ability(IndestructibleAbility), "CR 514.2: it ended in cleanup.")
	assert_eq(engine.game_state().continuous_effects.size(), 0)
	assert_eq(Scenario.events_of(engine, ContinuousEffectsEndedEvent).size(), 1)


## A 2/2 with indestructible.
func _statue() -> MmCardDefinition:
	return Scenario.creature("Statue", 2, 2, [IndestructibleAbility.new()])


## A 0/6 with indestructible and flying, which 5 damage does not kill.
func _wall() -> MmCardDefinition:
	return Scenario.creature("Wall", 0, 6, [IndestructibleAbility.new(), FlyingAbility.new()])


## An Equipment costing {0}: "Indestructible. Equipped creature has indestructible. Equip {0}".
func _kaldra() -> MmCardDefinition:
	var definition: MmCardDefinition = Scenario.artifact("Kaldra", [IndestructibleAbility.new(),
		Scenario.continuous_static([Scenario.gain_abilities([IndestructibleAbility.new()], Scenario.attached())]),
		Scenario.equip(Scenario.mana_cost(0))])
	definition.subtypes = ["Equipment"]
	return definition


## An instant costing {0}: "Target creature gains indestructible until end of turn."
func _shield() -> MmCardDefinition:
	return Scenario.creature_spell_until_end_of_turn("Shield", Scenario.gain_abilities([IndestructibleAbility.new()], Scenario.targeted(0)))


## How many instances of indestructible [param object_id] has now.
func _indestructibles(engine: MmEngine, object_id: int) -> int:
	return Scenario.now(engine, object_id).abilities.filter(func(ability: MmAbility) -> bool:
		return ability is IndestructibleAbility).size()


## The index of the first of [param events] that [param matches], or -1.
func _first_index(events: Array[MmEvent], matches: Callable) -> int:
	for index: int in events.size():
		if matches.call(events[index]):
			return index
	return -1


func _hero_main(hero_permanents: Array[MmCardDefinition], villain_permanents: Array[MmCardDefinition],
		hand: Array[MmCardDefinition]) -> MmEngine:
	var engine: MmEngine = Scenario.hero_main(hero_permanents, hand, villain_permanents)
	assert_not_null(engine, "No seed gave the needed hands.")
	return engine
