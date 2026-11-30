extends GutTest
## SacrificeGrantingPermanentCost: "Sacrifice [the permanent that grants this ability]", as
## the ability Citizen's Crowbar gives equipped creature says: "{W}, {T}, Sacrifice Citizen's
## Crowbar: Destroy target artifact or enchantment." The creature has the ability and taps
## for it; what is sacrificed is the Crowbar whose static ability gives it, so with two on one
## creature each ability sacrifices its own. A Player View names that permanent, Mods and all,
## so the creature's face can say what it sacrifices.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const Step := MmTurn.Step
const CardType := MmCardTypes.CardType


func test_it_sacrifices_the_equipment_and_not_the_creature() -> void:
	var engine: MmEngine = _hero_main([Scenario.creature("Bear", 2, 2), _crowbar("Crowbar")], [_relic()])
	var hero: MmPlayer = engine.hero()
	var bear: int = Scenario.permanent_named(engine, hero.id, "Bear")
	assert_eq(Scenario.equip_and_resolve(engine, Scenario.permanent_named(engine, hero.id, "Crowbar"), bear), "")
	var relic: int = Scenario.permanent_named(engine, engine.villain().id, "Relic")

	assert_eq(Scenario.activate(engine, bear, [MmReference.to_object(relic)]), "")
	Scenario.resolve_stack(engine)

	assert_ne(Scenario.card_in_graveyard(engine, hero, "Crowbar"), -1, "The Crowbar is sacrificed.")
	assert_eq(Scenario.permanent_named(engine, hero.id, "Bear"), bear, "The creature stays.")
	assert_true(engine.game_state().object(bear).is_tapped, "{T} is the creature's.")
	assert_eq(Scenario.pt(engine, bear), [2, 2] as Array[int], "With the Crowbar gone, so is its +1/+1.")
	assert_ne(Scenario.card_in_graveyard(engine, engine.villain(), "Relic"), -1, "The ability resolves.")


func test_with_two_on_one_creature_each_ability_sacrifices_its_own() -> void:
	var engine: MmEngine = _hero_main([Scenario.creature("Bear", 2, 2), _crowbar("Crowbar"), _crowbar("Prybar")], [_relic()])
	var hero: MmPlayer = engine.hero()
	var bear: int = Scenario.permanent_named(engine, hero.id, "Bear")
	var crowbar: int = Scenario.permanent_named(engine, hero.id, "Crowbar")
	var prybar: int = Scenario.permanent_named(engine, hero.id, "Prybar")
	assert_eq(Scenario.equip_and_resolve(engine, crowbar, bear), "")
	assert_eq(Scenario.equip_and_resolve(engine, prybar, bear), "")
	var granted: Array[MmAbility] = Scenario.now(engine, bear).abilities
	assert_eq(granted.size(), 2, "One ability from each.")
	var second_is_prybars: bool = granted[1] == _granted_by(engine, prybar)

	assert_eq(Scenario.activate_ability(engine, bear, 1), "")
	assert_eq(Scenario.choose_target(engine, MmReference.to_object(Scenario.permanent_named(engine, engine.villain().id, "Relic"))), "")
	Scenario.resolve_stack(engine)

	var sacrificed: String = "Prybar" if second_is_prybars else "Crowbar"
	var kept: String = "Crowbar" if second_is_prybars else "Prybar"
	assert_ne(Scenario.card_in_graveyard(engine, hero, sacrificed), -1, "The one that gave the ability activated.")
	assert_eq(Scenario.attached_to(engine, Scenario.permanent_named(engine, hero.id, kept)), bear, "The other stays on.")


func test_a_player_view_names_the_permanent_that_grants_it_mods_and_all() -> void:
	var cards: Array[MmCardDefinition] = [Scenario.creature("Bear", 2, 2), _crowbar("Crowbar")]
	var no_cards: Array[MmCardDefinition] = []
	var setup: MmEncounterSetup = Scenario.combat_setup(cards, no_cards)
	for run_card: MmRunCard in setup.hero.deck:
		if run_card.base.name == "Crowbar":
			var rename: ChangeNameModification = ChangeNameModification.new()
			rename.new_name = "Grand Crowbar"
			run_card.modifications.append(rename)
	var on_battlefield: Array[MmCardDefinition] = [Scenario.vanilla("Bear"), Scenario.vanilla("Grand Crowbar")]
	var engine: MmEngine = Scenario.permanents_ready_with(setup, on_battlefield, no_cards, no_cards, no_cards, 3, Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hands.")
	var hero: MmPlayer = engine.hero()
	var bear: int = Scenario.permanent_named(engine, hero.id, "Bear")
	assert_eq(Scenario.equip_and_resolve(engine, Scenario.permanent_named(engine, hero.id, "Grand Crowbar"), bear), "")

	var view: MmObjectView = MmObjectView.of(engine.game_state(), engine.game_state().object(bear))

	assert_eq(view.granting_names, {0: "Grand Crowbar"} as Dictionary[int, String], "Its first ability, by its Modded Name.")


func test_without_the_permanent_that_grants_it_it_cant_be_paid() -> void:
	var engine: MmEngine = _hero_main([Scenario.creature("Bear", 2, 2)], [])
	var bear: MmGameObject = engine.game_state().object(Scenario.permanent_named(engine, engine.hero().id, "Bear"))

	assert_false(SacrificeGrantingPermanentCost.new().can_pay(engine.game_state(), bear, engine.hero().id),
		"No permanent gives Bear an ability with this cost.")


## Citizen's Crowbar's second and third abilities as an Equipment costing {0}, its granted
## ability free but for {T} and the sacrifice: "Equipped creature gets +1/+1 and has "{0},
## {T}, Sacrifice [this]: Destroy target artifact or enchantment." Equip {0}"
func _crowbar(card_name: String) -> MmCardDefinition:
	var prying: ActivatedAbility = Scenario.activated(Scenario.mana_cost(0), [TapCost.new(), SacrificeGrantingPermanentCost.new()],
		[Scenario.destroy(Scenario.targeted(0))],
		[Scenario.target(Scenario.any_of([Scenario.of_type(CardType.ARTIFACT), Scenario.of_type(CardType.ENCHANTMENT)]))])
	var definition: MmCardDefinition = Scenario.artifact(card_name, [
		Scenario.continuous_static([Scenario.modify_pt(1, 1, Scenario.attached()), Scenario.gain_abilities([prying], Scenario.attached())]),
		Scenario.equip(Scenario.mana_cost(0))])
	definition.subtypes = ["Equipment"]
	return definition


## The ability [param equipment_id]'s static ability gives what it is attached to.
func _granted_by(engine: MmEngine, equipment_id: int) -> MmAbility:
	var anthem: ContinuousStaticAbility = Scenario.now(engine, equipment_id).abilities[0] as ContinuousStaticAbility
	return (anthem.effects[1] as GainAbilitiesContinuousEffect).abilities[0]


func _relic() -> MmCardDefinition:
	return Scenario.enchantment("Relic", [])


func _hero_main(hero_permanents: Array[MmCardDefinition], villain_permanents: Array[MmCardDefinition]) -> MmEngine:
	var no_cards: Array[MmCardDefinition] = []
	var setup: MmEncounterSetup = Scenario.combat_setup(hero_permanents, villain_permanents)
	var engine: MmEngine = Scenario.permanents_ready_with(setup, hero_permanents, villain_permanents, no_cards, no_cards, 3,
		Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hands.")
	return engine
