extends GutTest
## Damage increases (CR 614.1a): "If a source you control would deal noncombat damage to a
## permanent or player, it deals that much damage plus 1 instead." A static ability of a
## permanent on the battlefield or of an Emblem in the command zone (CR 114.4), applied once to
## each damage event (CR 616.2), and ordered against a prevention shield by the player being
## damaged (CR 616.1).

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const Step := MmTurn.Step
const NO_CARDS: Array[MmCardDefinition] = []


func test_a_spell_you_control_deals_one_more_damage_to_a_player() -> void:
	var engine: MmEngine = _ready_with_emblem(NO_CARDS, NO_CARDS, [Scenario.free_shock("Shock", 3)])
	var villain: MmReference = MmReference.to_player(engine.villain().id)

	assert_eq(Scenario.cast_and_resolve(engine, "Shock", [villain]), "")

	assert_eq(engine.villain().life, 16, "3 damage plus 1, applied once.")


func test_two_damage_from_a_spell_you_control_destroys_a_three_three() -> void:
	var engine: MmEngine = _ready_with_emblem(NO_CARDS, [Scenario.creature("Ogre", 3, 3)], [Scenario.free_shock("Shock", 2)])
	var ogre: int = Scenario.permanent_named(engine, engine.villain().id, "Ogre")

	assert_eq(Scenario.cast_and_resolve(engine, "Shock", [MmReference.to_object(ogre)]), "")

	assert_eq(Scenario.permanent_named(engine, engine.villain().id, "Ogre"), -1, "3 damage on a 3/3.")
	assert_ne(Scenario.card_in_graveyard(engine, engine.villain(), "Ogre"), -1)


func test_an_ability_of_a_permanent_you_control_deals_one_more_damage() -> void:
	var ping: ActivatedAbility = Scenario.activated(Scenario.mana_cost(0), [TapCost.new()],
		[Scenario.deal_damage(1, Scenario.targeted(0))], [Scenario.any_target()])
	var engine: MmEngine = _ready_with_emblem([Scenario.creature("Pinger", 1, 1, [ping])], NO_CARDS, NO_CARDS)
	var pinger: int = Scenario.permanent_named(engine, engine.hero().id, "Pinger")

	assert_eq(Scenario.activate(engine, pinger, [MmReference.to_player(engine.villain().id)]), "")
	Scenario.resolve_stack(engine)

	assert_eq(engine.villain().life, 18)


func test_a_permanent_on_the_battlefield_with_it_increases_damage_too() -> void:
	var furnace: MmCardDefinition = Scenario.artifact("Furnace", [_increase()])
	var shock: MmCardDefinition = Scenario.free_shock("Shock", 3)
	var setup: MmEncounterSetup = Scenario.combat_setup([furnace], NO_CARDS, [shock])
	var engine: MmEngine = Scenario.permanents_ready_with(setup, [furnace], NO_CARDS, [shock], NO_CARDS, 3, Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")

	assert_eq(Scenario.cast_and_resolve(engine, "Shock", [MmReference.to_player(engine.villain().id)]), "")

	assert_eq(engine.villain().life, 16)


func test_combat_damage_is_not_increased() -> void:
	var bear: MmCardDefinition = Scenario.creature("Bear", 2, 2)
	var engine: MmEngine = _ready_with_emblem([bear], NO_CARDS, NO_CARDS, Step.DECLARE_ATTACKERS)

	assert_eq(Scenario.declare_attackers(engine, [Scenario.permanent_named(engine, engine.hero().id, "Bear")]), "")
	Scenario.play_until_step(engine, 3, Step.END_OF_COMBAT)

	assert_eq(engine.villain().life, 18, "Noncombat damage only.")


func test_damage_from_a_source_an_opponent_controls_is_not_increased() -> void:
	# Fight damage is noncombat: the Hero's Brute deals 2 plus 1, the Villain's Ogre its 3.
	var engine: MmEngine = _ready_with_emblem([Scenario.creature("Brute", 2, 5)], [Scenario.creature("Ogre", 3, 5)],
		[Scenario.free_fight("Fight")])
	var brute: int = Scenario.permanent_named(engine, engine.hero().id, "Brute")
	var ogre: int = Scenario.permanent_named(engine, engine.villain().id, "Ogre")

	assert_eq(Scenario.cast_and_resolve(engine, "Fight", [MmReference.to_object(brute), MmReference.to_object(ogre)]), "")

	assert_eq(Scenario.damage_on(engine, ogre), 3, "From a source the Hero controls.")
	assert_eq(Scenario.damage_on(engine, brute), 3, "From a source the Villain controls.")


func test_damage_a_source_you_control_deals_to_you_is_increased_too() -> void:
	var engine: MmEngine = _ready_with_emblem(NO_CARDS, NO_CARDS, [Scenario.free_shock("Shock", 2)])

	assert_eq(Scenario.cast_and_resolve(engine, "Shock", [MmReference.to_player(engine.hero().id)]), "")

	assert_eq(engine.hero().life, 17, "Any permanent or player.")


func test_no_damage_is_not_made_into_one() -> void:
	# CR 120.8: a source that would deal 0 damage deals no damage, so there is nothing to increase.
	var engine: MmEngine = _ready_with_emblem(NO_CARDS, NO_CARDS, [Scenario.free_shock("Fizzle", 0)])

	assert_eq(Scenario.cast_and_resolve(engine, "Fizzle", [MmReference.to_player(engine.villain().id)]), "")

	assert_eq(engine.villain().life, 20)


func test_with_a_shield_the_damaged_player_chooses_to_increase_first_and_is_dealt_the_rest() -> void:
	var engine: MmEngine = _shielded_villain_about_to_take_three()
	var decision: ChooseReplacementEffectDecision = engine.pending_decision() as ChooseReplacementEffectDecision
	assert_not_null(decision, "CR 616.1: the order matters, so it is asked.")
	if decision == null:
		return
	assert_eq(decision.player_id, engine.villain().id, "The player being dealt damage chooses.")
	assert_eq(decision.options.size(), 2)

	assert_eq(engine.submit(_option_of(decision, true)), "")
	Scenario.resolve_stack(engine)

	assert_eq(engine.villain().life, 19, "3 plus 1, less the 3 the shield prevents.")


func test_with_a_shield_the_damaged_player_chooses_to_prevent_first_and_nothing_is_left_to_increase() -> void:
	var engine: MmEngine = _shielded_villain_about_to_take_three()
	var decision: ChooseReplacementEffectDecision = engine.pending_decision() as ChooseReplacementEffectDecision
	assert_not_null(decision)
	if decision == null:
		return

	assert_eq(engine.submit(_option_of(decision, false)), "")
	Scenario.resolve_stack(engine)

	assert_eq(engine.villain().life, 20, "All 3 prevented, so no damage would be dealt.")


func test_two_damage_events_are_each_increased_once() -> void:
	var engine: MmEngine = _ready_with_emblem(NO_CARDS, NO_CARDS, [Scenario.damage_each_player("Quake", 1)])

	assert_eq(Scenario.cast_and_resolve(engine, "Quake"), "")

	assert_eq([engine.hero().life, engine.villain().life], [18, 18])


## "If a source you control would deal noncombat damage to a permanent or player, it deals
## that much damage plus 1 instead."
func _increase() -> DamageIncreaseAbility:
	var ability: DamageIncreaseAbility = DamageIncreaseAbility.new()
	ability.sources = ControlledByFilter.new()
	ability.is_noncombat_only = true
	ability.amount = 1
	return ability


## A game on Game Turn 3, at the first decision of [param step], where the Hero has an Emblem
## with _increase(), the players have cast [param hero_permanents] and
## [param villain_permanents], and the Hero holds [param hero_extras].
func _ready_with_emblem(hero_permanents: Array[MmCardDefinition], villain_permanents: Array[MmCardDefinition],
		hero_extras: Array[MmCardDefinition], step: MmTurn.Step = Step.PRECOMBAT_MAIN) -> MmEngine:
	var setup: MmEncounterSetup = Scenario.combat_setup(hero_permanents, villain_permanents, hero_extras)
	setup.hero.emblems = [Scenario.emblem("Ember", [_increase()])] as Array[MmCardDefinition]
	var engine: MmEngine = Scenario.permanents_ready_with(setup, hero_permanents, villain_permanents, hero_extras,
		NO_CARDS, 3, step)
	assert_not_null(engine, "No seed gave the needed hand.")
	return engine


## The Hero has shielded the Villain from the next 3 damage and cast a 3-damage Shock at
## them, and the Villain is asked which effect applies first.
func _shielded_villain_about_to_take_three() -> MmEngine:
	var engine: MmEngine = _ready_with_emblem(NO_CARDS, NO_CARDS, [Scenario.free_shield("Ward", 3), Scenario.free_shock("Shock", 3)])
	var villain: MmReference = MmReference.to_player(engine.villain().id)
	assert_eq(Scenario.cast_and_resolve(engine, "Ward", [villain]), "")
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Shock"), [villain]), "")
	Scenario.pass_to_replacement_choice(engine)
	return engine


## The index of the increase among [param decision]'s options, or of the other one.
func _option_of(decision: ChooseReplacementEffectDecision, is_increase: bool) -> int:
	for index: int in decision.options.size():
		if (decision.options[index].effect is DamageIncreaseReplacementEffect) == is_increase:
			return index
	return -1
