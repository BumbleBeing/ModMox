extends GutTest
## "If excess damage was dealt this way", as Orbital Plunge says: "Orbital Plunge deals 6
## damage to target creature. If excess damage was dealt this way, create a Lander token."
## Excess damage is damage dealt to a creature beyond lethal damage: beyond its toughness less
## the damage already marked on it, or beyond 1 from a source with deathtouch (CR 120.4a,
## 120.10, 702.2c). Only damage dealt counts, after prevention and increases, and an
## indestructible creature is dealt it too. It reads only what the spell or ability itself
## dealt (engine ADR 0128). Plunge is a sorcery costing {0}, "Plunge deals 6 damage to target
## creature. If excess damage was dealt this way, create a 1/1 white Cat token."

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const CardType := MmCardTypes.CardType
const NO_CARDS: Array[MmCardDefinition] = []


func test_six_damage_to_a_creature_with_toughness_five_is_excess_and_makes_a_token() -> void:
	var engine: MmEngine = _plunge_main([Scenario.creature("Wall", 0, 5)])

	assert_eq(_plunge(engine, "Wall"), "")

	assert_eq(_tokens_of(engine, engine.hero().id), 1, "6 is 1 more than the 5 that is lethal.")
	assert_eq(Scenario.permanent_named(engine, engine.villain().id, "Wall"), -1)


func test_exactly_lethal_damage_is_no_excess() -> void:
	var engine: MmEngine = _plunge_main([Scenario.creature("Wall", 0, 6)])

	assert_eq(_plunge(engine, "Wall"), "")

	assert_eq(_tokens_of(engine, engine.hero().id), 0, "6 is lethal to a 0/6 and no more.")
	assert_eq(Scenario.permanent_named(engine, engine.villain().id, "Wall"), -1, "It is destroyed all the same.")


func test_damage_short_of_lethal_is_no_excess() -> void:
	var engine: MmEngine = _plunge_main([Scenario.creature("Wall", 0, 7)])

	assert_eq(_plunge(engine, "Wall"), "")

	assert_eq(_tokens_of(engine, engine.hero().id), 0)
	assert_ne(Scenario.permanent_named(engine, engine.villain().id, "Wall"), -1)


func test_damage_already_marked_makes_less_damage_lethal() -> void:
	# CR 120.10: a 0/7 with 2 damage marked is dealt lethal damage by 5, so 1 of the 6 is excess.
	var engine: MmEngine = _plunge_main([Scenario.creature("Wall", 0, 7)], [Scenario.free_shock("Shock", 2)])
	var wall: int = Scenario.permanent_named(engine, engine.villain().id, "Wall")
	assert_eq(Scenario.cast_and_resolve(engine, "Shock", [MmReference.to_object(wall)]), "")

	assert_eq(_plunge(engine, "Wall"), "")

	assert_eq(_tokens_of(engine, engine.hero().id), 1)


func test_an_indestructible_creature_is_dealt_excess_damage_too() -> void:
	var engine: MmEngine = _plunge_main([Scenario.creature("Wall", 0, 3, [IndestructibleAbility.new()])])

	assert_eq(_plunge(engine, "Wall"), "")

	assert_eq(_tokens_of(engine, engine.hero().id), 1, "Excess is measured against toughness, not destruction.")
	assert_ne(Scenario.permanent_named(engine, engine.villain().id, "Wall"), -1, "CR 702.12b: it survives.")


func test_prevented_damage_is_never_dealt_so_it_is_no_excess() -> void:
	# A shield of 1 leaves 5 dealt to a 0/5: lethal, and no more.
	var engine: MmEngine = _plunge_main([Scenario.creature("Wall", 0, 5)], [Scenario.free_shield("Shield", 1)])
	var wall: int = Scenario.permanent_named(engine, engine.villain().id, "Wall")
	assert_eq(Scenario.cast_and_resolve(engine, "Shield", [MmReference.to_object(wall)]), "")

	assert_eq(_plunge(engine, "Wall"), "")

	assert_eq(_tokens_of(engine, engine.hero().id), 0, "CR 615.1: only the 5 not prevented is dealt.")


func test_what_a_shield_lets_through_is_still_dealt_this_way() -> void:
	# A shield of 1 leaves 5 dealt to a 0/4: the smaller damage that replaces the 6 is the
	# Plunge's, so its 1 excess counts.
	var engine: MmEngine = _plunge_main([Scenario.creature("Wall", 0, 4)], [Scenario.free_shield("Shield", 1)])
	var wall: int = Scenario.permanent_named(engine, engine.villain().id, "Wall")
	assert_eq(Scenario.cast_and_resolve(engine, "Shield", [MmReference.to_object(wall)]), "")

	assert_eq(_plunge(engine, "Wall"), "")

	assert_eq(_tokens_of(engine, engine.hero().id), 1)


func test_a_damage_increase_is_part_of_the_damage_dealt() -> void:
	# CR 614.1a: 6 plus 1 to a 0/6 is 1 excess, where 6 alone was none.
	var walls: Array[MmCardDefinition] = [Scenario.creature("Wall", 0, 6)]
	var hand: Array[MmCardDefinition] = [Scenario.free_plunge()]
	var setup: MmEncounterSetup = Scenario.combat_setup(NO_CARDS, walls, hand)
	setup.hero.emblems = [Scenario.emblem("Ember", [_increase()])] as Array[MmCardDefinition]
	var engine: MmEngine = Scenario.permanents_ready_with(setup, NO_CARDS, walls, hand, NO_CARDS, 3,
		MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")

	assert_eq(_plunge(engine, "Wall"), "")

	assert_eq(_tokens_of(engine, engine.hero().id), 1)


func test_from_a_source_with_deathtouch_one_damage_is_lethal_and_the_rest_is_excess() -> void:
	# CR 120.4a, 702.2c: 2 deathtouch damage to a 0/4 is 1 excess, from an ability whose source
	# is a creature, not the ability itself.
	var viper: MmCardDefinition = Scenario.creature("Viper", 1, 1, [DeathtouchAbility.new(),
		Scenario.activated(Scenario.mana_cost(0), [], [Scenario.deal_damage(2, Scenario.targeted(0)),
			Scenario.if_then(Scenario.excess_damage(), Scenario.gain_life(1, Scenario.you()))],
			[Scenario.target(Scenario.of_type(CardType.CREATURE))])])
	var engine: MmEngine = Scenario.hero_main([viper], NO_CARDS, [Scenario.creature("Wall", 0, 4)])
	assert_not_null(engine, "No seed gave the needed board.")
	var life: int = engine.hero().life
	var wall: int = Scenario.permanent_named(engine, engine.villain().id, "Wall")

	assert_eq(Scenario.activate(engine, Scenario.permanent_named(engine, engine.hero().id, "Viper"),
		[MmReference.to_object(wall)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(engine.hero().life, life + 1, "Excess damage was dealt, so its controller gains 1 life.")


func test_excess_dealt_by_another_spell_is_not_dealt_this_way() -> void:
	var engine: MmEngine = _plunge_main([Scenario.creature("Wall", 0, 7), Scenario.creature("Pawn", 0, 1)],
		[Scenario.free_shock("Shock", 9)])
	var pawn: int = Scenario.permanent_named(engine, engine.villain().id, "Pawn")
	assert_eq(Scenario.cast_and_resolve(engine, "Shock", [MmReference.to_object(pawn)]), "")

	assert_eq(_plunge(engine, "Wall"), "")

	assert_eq(_tokens_of(engine, engine.hero().id), 0, "The Shock's excess is the Shock's, not the Plunge's.")


func test_overloaded_excess_to_two_creatures_still_makes_one_token() -> void:
	# CR 702.96b: "each creature". Whether excess damage was dealt is one question, however
	# many creatures it was dealt to.
	var overloaded: MmCardDefinition = Scenario.overloaded(Scenario.free_plunge(), "Plunge")
	var engine: MmEngine = Scenario.hero_main(NO_CARDS, [overloaded],
		[Scenario.creature("Wall", 0, 2), Scenario.creature("Pawn", 0, 3)])
	assert_not_null(engine, "No seed gave the needed hand.")

	assert_eq(Scenario.cast_and_resolve(engine, "Plunge"), "")

	assert_eq(_tokens_of(engine, engine.hero().id), 1)
	assert_eq(Scenario.permanent_named(engine, engine.villain().id, "Wall"), -1)
	assert_eq(Scenario.permanent_named(engine, engine.villain().id, "Pawn"), -1)


## The Hero's precombat main phase on Game Turn 3, holding a Plunge and [param extras], the
## Villain having cast [param villain_permanents].
func _plunge_main(villain_permanents: Array[MmCardDefinition], extras: Array[MmCardDefinition] = []) -> MmEngine:
	var hand: Array[MmCardDefinition] = [Scenario.free_plunge()]
	hand.append_array(extras)
	var engine: MmEngine = Scenario.hero_main(NO_CARDS, hand, villain_permanents)
	assert_not_null(engine, "No seed gave the needed hand.")
	return engine


## Casts the Plunge at the Villain's permanent named [param card_name] and lets it resolve.
func _plunge(engine: MmEngine, card_name: String) -> String:
	var target: int = Scenario.permanent_named(engine, engine.villain().id, card_name)
	return Scenario.cast_and_resolve(engine, "Plunge", [MmReference.to_object(target)])


## How many tokens [param player_id] controls.
func _tokens_of(engine: MmEngine, player_id: int) -> int:
	return Scenario.tokens_on_battlefield(engine).filter(func(id: int) -> bool:
		return engine.game_state().object(id).controller_id == player_id).size()


## "If a source you control would deal noncombat damage to a permanent or player, it deals
## that much damage plus 1 instead."
func _increase() -> DamageIncreaseAbility:
	var ability: DamageIncreaseAbility = DamageIncreaseAbility.new()
	ability.sources = ControlledByFilter.new()
	ability.is_noncombat_only = true
	ability.amount = 1
	return ability
