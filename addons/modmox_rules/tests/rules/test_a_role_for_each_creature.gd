extends GutTest
## "For each of those creatures, create a Monster Role token attached to it", as Become
## Brutes says (CR 111.2, 303.4, engine ADR 0044's third addendum): a CreateTokenEffect with
## is_for_each_attached creates its tokens once for each permanent [member attached_to]
## finds, each attached to its own. Brutes is an instant costing {0}: "One or two target
## creatures each gain haste until end of turn. For each of those creatures, create a Role
## token attached to it."; its Role, made in code, has "Enchant creature", "Enchanted
## creature gets +1/+1" and "When this Aura is put into a graveyard, each opponent loses 1
## life."

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")


func test_each_of_two_creatures_gains_haste_and_gets_its_own_role() -> void:
	var engine: MmEngine = _hero_main([Scenario.creature("Bear", 2, 2), Scenario.creature("Wolf", 2, 2)], [_brutes()])
	var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Bear")
	var wolf: int = Scenario.permanent_named(engine, engine.hero().id, "Wolf")

	assert_eq(_brutes_on(engine, [bear, wolf]), "")

	var roles: Array[int] = Scenario.tokens_on_battlefield(engine)
	assert_eq(roles.size(), 2, "One Role for each.")
	var attached: Array[int] = []
	for role: int in roles:
		attached.append(engine.game_state().object(role).attached_to_object_id)
	attached.sort()
	var both: Array[int] = [bear, wolf]
	both.sort()
	assert_eq(attached, both, "Each attached to its own creature.")
	assert_eq(Scenario.pt(engine, bear), [3, 3])
	assert_eq(Scenario.pt(engine, wolf), [3, 3])
	for creature: int in both:
		var characteristics: MmCharacteristics = engine.game_state().characteristics_of(engine.game_state().object(creature))
		assert_true(characteristics.abilities.any(func(ability: MmAbility) -> bool: return ability is HasteAbility))


func test_one_creature_gets_one_role() -> void:
	var engine: MmEngine = _hero_main([Scenario.creature("Bear", 2, 2)], [_brutes()])
	var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Bear")

	assert_eq(_brutes_on(engine, [bear]), "")

	assert_eq(Scenario.tokens_on_battlefield(engine).size(), 1)
	assert_eq(Scenario.pt(engine, bear), [3, 3])


func test_a_target_gone_still_leaves_the_other_its_role() -> void:
	# CR 608.2b: the spell still resolves for the legal target, and does nothing to the other.
	var engine: MmEngine = _hero_main([Scenario.creature("Bear", 2, 2), Scenario.creature("Wolf", 2, 2)],
		[_brutes(), Scenario.free_destroy("Doom")])
	var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Bear")
	var wolf: int = Scenario.permanent_named(engine, engine.hero().id, "Wolf")
	assert_eq(_cast_brutes(engine, [bear, wolf]), "")

	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Doom"), [MmReference.to_object(wolf)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	var roles: Array[int] = Scenario.tokens_on_battlefield(engine)
	assert_eq(roles.size(), 1)
	assert_eq(engine.game_state().object(roles[0]).attached_to_object_id, bear)


func test_a_role_already_there_is_replaced_by_the_new_one() -> void:
	# The Role rule (CR 303.7): the newest of a player's Roles on a permanent stays.
	var engine: MmEngine = _hero_main([Scenario.creature("Bear", 2, 2), Scenario.creature("Wolf", 2, 2)],
		[Scenario.free_role(), _brutes()])
	var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Bear")
	var wolf: int = Scenario.permanent_named(engine, engine.hero().id, "Wolf")
	assert_eq(Scenario.cast_and_resolve(engine, "Price", [MmReference.to_object(bear)]), "")
	var first: int = Scenario.tokens_on_battlefield(engine)[0]

	assert_eq(_brutes_on(engine, [bear, wolf]), "")

	var roles: Array[int] = Scenario.tokens_on_battlefield(engine)
	assert_eq(roles.size(), 2)
	assert_false(roles.has(first))
	assert_eq(Scenario.pt(engine, bear), [3, 3])


func test_without_it_a_role_for_two_creatures_is_never_created() -> void:
	# "attached to" alone names one permanent; with two there is none to attach to.
	var engine: MmEngine = _hero_main([Scenario.creature("Bear", 2, 2), Scenario.creature("Wolf", 2, 2)], [_brutes(false)])
	var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Bear")
	var wolf: int = Scenario.permanent_named(engine, engine.hero().id, "Wolf")

	assert_eq(_brutes_on(engine, [bear, wolf]), "")

	assert_eq(Scenario.tokens_on_battlefield(engine).size(), 0)


# --- Helpers ---------------------------------------------------------------------------


## Brutes, with [param is_for_each] for its Role.
func _brutes(is_for_each: bool = true) -> MmCardDefinition:
	var haste: Array[MmAbility] = [HasteAbility.new()]
	var role: CreateTokenEffect = Scenario.created_attached(Scenario.role("Monster Role"), Scenario.targeted(0))
	role.is_for_each_attached = is_for_each
	return Scenario.instant("Brutes", Scenario.mana_cost(0),
		[Scenario.one_or_two_targets(Scenario.of_type(MmCardTypes.CardType.CREATURE))],
		[Scenario.until_end_of_turn(Scenario.gain_abilities(haste, Scenario.targeted(0))), role])


func _cast_brutes(engine: MmEngine, creatures: Array[int]) -> String:
	var error: String = engine.submit(Scenario.cast_index(engine.pending_decision() as PriorityDecision,
		Scenario.card_in_hand(engine, engine.hero(), "Brutes")))
	if error != "":
		return error
	var chosen: Array[MmReference] = []
	for creature: int in creatures:
		chosen.append(MmReference.to_object(creature))
	error = Scenario.choose_targets(engine, chosen)
	return error if error != "" else Scenario.auto_pay(engine)


func _brutes_on(engine: MmEngine, creatures: Array[int]) -> String:
	var error: String = _cast_brutes(engine, creatures)
	return error if error != "" else Scenario.resolve_stack(engine)


## The Hero in their main phase of Game Turn 3, with [param hero_permanents] cast on Game
## Turn 1 and [param hand] in hand.
func _hero_main(hero_permanents: Array[MmCardDefinition], hand: Array[MmCardDefinition]) -> MmEngine:
	var engine: MmEngine = Scenario.hero_main(hero_permanents, hand)
	assert_not_null(engine, "No seed gave the needed hands.")
	return engine
