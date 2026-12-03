extends GutTest
## "{0}: This land becomes a 2/2 creature with all creature types until end of turn.", as
## Mutavault and the Mutable Mod say: an effect that makes an object every creature type for
## a while (ADR 0075's addendum), in layer 4 (CR 613.1d, 205.3m). It sets the same flag
## changeling does, so the object keeps its own subtypes and has every creature type besides.
## The Vault is a land with that ability, at {0} so that nothing has to be paid.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const CardType := MmCardTypes.CardType


func test_the_land_becomes_a_two_two_creature_of_every_type_and_is_still_a_land() -> void:
	var engine: MmEngine = _main_with([], [])
	var vault: int = Scenario.permanent_named(engine, engine.hero().id, "Vault")

	_animate(engine, vault)

	var now: MmCharacteristics = Scenario.now(engine, vault)
	assert_eq(now.card_types, [CardType.LAND, CardType.CREATURE] as Array[CardType], "CR 205.1b: still a land.")
	assert_eq(Scenario.pt(engine, vault), [2, 2])
	assert_true(now.is_every_creature_type)
	for creature_type: String in ["Cat", "Goblin", CreatureTypes.ALL[-1]]:
		assert_true(now.has_subtype(creature_type), creature_type)
	assert_false(now.has_subtype("Forest"), "A land type is no creature type (CR 205.3i).")


func test_it_gets_the_bonus_of_a_cat_lord() -> void:
	var engine: MmEngine = _main_with([_banner("Cat")], [])
	var vault: int = Scenario.permanent_named(engine, engine.hero().id, "Vault")

	_animate(engine, vault)

	assert_eq(Scenario.pt(engine, vault), [3, 3])


func test_at_the_next_turn_it_is_a_land_of_no_creature_type_again() -> void:
	var engine: MmEngine = _main_with([], [])
	var vault: int = Scenario.permanent_named(engine, engine.hero().id, "Vault")
	_animate(engine, vault)

	Scenario.play_until_game_turn(engine, 4)

	var now: MmCharacteristics = Scenario.now(engine, vault)
	assert_eq(now.card_types, [CardType.LAND] as Array[CardType])
	assert_false(now.is_every_creature_type)
	assert_false(now.has_subtype("Cat"))


func test_a_later_effect_setting_its_creature_types_wins() -> void:
	# CR 613.7: within layer 4, effects apply in timestamp order.
	var engine: MmEngine = _main_with([], [_werewolf_curse()])
	var vault: int = Scenario.permanent_named(engine, engine.hero().id, "Vault")
	_animate(engine, vault)

	assert_eq(Scenario.cast_and_resolve(engine, "Curse", [MmReference.to_object(vault)]), "")

	var now: MmCharacteristics = Scenario.now(engine, vault)
	assert_false(now.is_every_creature_type)
	assert_true(now.has_subtype("Werewolf"))
	assert_false(now.has_subtype("Cat"))


func test_after_losing_all_abilities_it_is_still_every_creature_type() -> void:
	# CR 613.1d, 613.1f: no ability makes it every creature type, so layer 6 takes nothing away.
	var engine: MmEngine = _main_with([_banner("Cat")], [_hush()])
	var vault: int = Scenario.permanent_named(engine, engine.hero().id, "Vault")
	_animate(engine, vault)

	assert_eq(Scenario.cast_and_resolve(engine, "Hush", [MmReference.to_object(vault)]), "")

	assert_true(Scenario.now(engine, vault).has_subtype("Cat"))
	assert_eq(Scenario.pt(engine, vault), [3, 3])


func test_both_players_see_that_it_is_every_creature_type() -> void:
	var engine: MmEngine = _main_with([], [])
	var vault: int = Scenario.permanent_named(engine, engine.hero().id, "Vault")
	_animate(engine, vault)

	for player: MmPlayer in [engine.hero(), engine.villain()]:
		for seen: MmObjectView in engine.view_for(player).battlefield:
			if seen.id == vault:
				assert_true(seen.is_every_creature_type)


func test_it_is_saved_with_its_card() -> void:
	var path: String = "user://test_becoming_every_creature_type.tres"
	assert_eq(ResourceSaver.save(_vault(), path), OK)

	var loaded: MmCardDefinition = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as MmCardDefinition

	var effects: Array[MmEffect] = (loaded.abilities[0] as ActivatedAbility).effects
	assert_true((effects[1] as CreateContinuousEffect).continuous is EveryCreatureTypeContinuousEffect)
	DirAccess.remove_absolute(path)


# --- Helpers ---------------------------------------------------------------------------


## A land: "{0}: This land becomes a 2/2 creature with all creature types until end of turn."
func _vault() -> MmCardDefinition:
	var definition: MmCardDefinition = Scenario.vanilla("Vault")
	definition.card_types = [CardType.LAND]
	var this: SourceSelection = SourceSelection.new()
	definition.abilities = [Scenario.activated(Scenario.mana_cost(0), [], [
		Scenario.until_end_of_turn(Scenario.add_card_types([CardType.CREATURE], this)),
		Scenario.until_end_of_turn(Scenario.every_creature_type(this)),
		Scenario.until_end_of_turn(Scenario.set_pt(2, 2, this)),
	])]
	return definition


## Activates the Vault's ability and lets it resolve.
func _animate(engine: MmEngine, vault: int) -> void:
	assert_eq(Scenario.activate(engine, vault), "")
	assert_eq(Scenario.resolve_stack(engine), "")


## An enchantment costing {0}: "[subtype] creatures you control get +1/+1."
func _banner(subtype: String) -> MmCardDefinition:
	var yours: ControlledByFilter = ControlledByFilter.new()
	return Scenario.enchantment(subtype + " Banner", [Scenario.continuous_static([Scenario.modify_pt(1, 1,
		Scenario.each_creature(Scenario.all_of([Scenario.has_subtype(subtype), yours])))])])


## "Target creature becomes a Werewolf until end of turn."
func _werewolf_curse() -> MmCardDefinition:
	return Scenario.creature_spell_until_end_of_turn("Curse", Scenario.set_creature_types(["Werewolf"], Scenario.targeted(0)))


## "Target creature loses all abilities until end of turn."
func _hush() -> MmCardDefinition:
	return Scenario.creature_spell_until_end_of_turn("Hush", Scenario.lose_all_abilities(Scenario.targeted(0)))


## The Hero's [param hero_permanents] on the battlefield, with [param hero_extras] in hand, in
## the Hero's main phase, the Vault just played as their land for the turn.
func _main_with(hero_permanents: Array[MmCardDefinition], hero_extras: Array[MmCardDefinition]) -> MmEngine:
	var hand: Array[MmCardDefinition] = [_vault()]
	hand.append_array(hero_extras)
	var engine: MmEngine = Scenario.hero_main(hero_permanents, hand)
	assert_not_null(engine, "No seed gave the needed hand.")
	if engine == null:
		return null
	var in_hand: int = Scenario.card_in_hand(engine, engine.hero(), "Vault")
	assert_eq(engine.submit(Scenario.play_land_index(engine.pending_decision() as PriorityDecision, in_hand)), "")
	return engine
