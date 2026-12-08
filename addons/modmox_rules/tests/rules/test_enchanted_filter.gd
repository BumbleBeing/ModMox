extends GutTest
## "Enchanted" (CR 303.4): a permanent with an Aura attached to it, whoever controls the Aura,
## as Nyx Herald's "target enchanted creature or enchantment creature you control" reads it.
## Charm and Blessing are Auras costing {0} with "Enchant creature"; Sword an Equipment
## costing {0} with equip {0}.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const CardType := MmCardTypes.CardType


func test_a_creature_with_its_controllers_aura_is_enchanted() -> void:
	var engine: MmEngine = _hero_main([], [_charm("Charm")])

	assert_eq(Scenario.cast_and_resolve(engine, "Charm", [_object(_bear(engine))]), "")

	assert_true(_is_enchanted(engine, _bear(engine)))
	assert_false(_is_enchanted(engine, _wolf(engine)), "Nothing is attached to the Wolf.")


func test_a_creature_with_another_players_aura_is_enchanted_too() -> void:
	# Unlike "modified" (CR 700.9), whoever controls the Aura.
	var engine: MmEngine = _hero_main([], [_charm("Charm")])

	assert_eq(Scenario.cast_and_resolve(engine, "Charm", [_object(_ogre(engine))]), "")

	assert_true(_is_enchanted(engine, _ogre(engine)), "The Hero's Charm on the Villain's Ogre.")


func test_an_equipped_creature_is_not_enchanted() -> void:
	var engine: MmEngine = _hero_main([Scenario.sword("Sword")], [])
	var sword: int = Scenario.permanent_named(engine, engine.hero().id, "Sword")

	assert_eq(Scenario.equip_and_resolve(engine, sword, _bear(engine)), "")

	assert_false(_is_enchanted(engine, _bear(engine)))


func test_a_noncreature_permanent_with_an_aura_is_enchanted() -> void:
	var engine: MmEngine = _hero_main([Scenario.enchantment("Totem", [])],
		[Scenario.aura("Gilding", Scenario.of_type(CardType.ENCHANTMENT))])
	var totem: int = Scenario.permanent_named(engine, engine.hero().id, "Totem")

	assert_eq(Scenario.cast_and_resolve(engine, "Gilding", [_object(totem)]), "")

	assert_true(_is_enchanted(engine, totem))


func test_it_stays_enchanted_while_one_of_its_two_auras_is_left() -> void:
	var engine: MmEngine = _hero_main([], [_charm("Charm"), _charm("Blessing"),
		Scenario.free_disenchant("Disenchant"), Scenario.free_disenchant("Shatter")])
	assert_eq(Scenario.cast_and_resolve(engine, "Charm", [_object(_bear(engine))]), "")
	assert_eq(Scenario.cast_and_resolve(engine, "Blessing", [_object(_bear(engine))]), "")

	assert_eq(Scenario.cast_and_resolve(engine, "Disenchant", [_object(_permanent(engine, "Charm"))]), "")
	assert_true(_is_enchanted(engine, _bear(engine)), "The Blessing is still on it.")

	assert_eq(Scenario.cast_and_resolve(engine, "Shatter", [_object(_permanent(engine, "Blessing"))]), "")
	assert_false(_is_enchanted(engine, _bear(engine)))


func test_it_never_matches_a_player_the_aura_itself_or_a_card_off_the_battlefield() -> void:
	var engine: MmEngine = _hero_main([], [_charm("Charm"), _charm("Blessing")])
	assert_eq(Scenario.cast_and_resolve(engine, "Charm", [_object(_bear(engine))]), "")
	var state: MmGameState = engine.game_state()
	var in_hand: int = Scenario.card_in_hand(engine, engine.hero(), "Blessing")

	assert_false(IsEnchantedFilter.new().matches(state, MmReference.to_player(engine.hero().id), null))
	assert_false(_is_enchanted(engine, _permanent(engine, "Charm")))
	assert_false(_is_enchanted(engine, in_hand))


func test_nyx_heralds_target_is_an_enchanted_creature_or_an_enchantment_creature_you_control() -> void:
	var centaur: MmCardDefinition = Scenario.creature("Centaur", 2, 3)
	centaur.card_types = [CardType.ENCHANTMENT, CardType.CREATURE]
	var engine: MmEngine = _hero_main([centaur], [_charm("Charm"), _charm("Blessing")])
	assert_eq(Scenario.cast_and_resolve(engine, "Charm", [_object(_bear(engine))]), "")
	assert_eq(Scenario.cast_and_resolve(engine, "Blessing", [_object(_ogre(engine))]), "")

	var legal: Array[MmReference] = Scenario.target(_herald_filter()).legal_targets(engine.game_state(),
		MmEffectContext.new(engine.hero().id, 0))

	var ids: Array[int] = []
	for reference: MmReference in legal:
		ids.append(reference.id)
	ids.sort()
	var expected: Array[int] = [_bear(engine), _permanent(engine, "Centaur")]
	expected.sort()
	assert_eq(ids, expected, "Not the plain Wolf, the Charm, or the Villain's enchanted Ogre.")


# --- Helpers ---------------------------------------------------------------------------


## "Enchanted creature or enchantment creature you control".
func _herald_filter() -> AllOfFilter:
	var yours: ControlledByFilter = ControlledByFilter.new()
	yours.whose = MmTrigger.Whose.YOU
	var creature: HasCardTypeFilter = Scenario.of_type(CardType.CREATURE)
	return Scenario.all_of([yours, Scenario.any_of([
		Scenario.all_of([Scenario.enchanted(), creature]),
		Scenario.all_of([Scenario.of_type(CardType.ENCHANTMENT), Scenario.of_type(CardType.CREATURE)])])])


## An Aura costing {0}: "Enchant creature".
func _charm(card_name: String) -> MmCardDefinition:
	return Scenario.aura(card_name, Scenario.of_type(CardType.CREATURE))


## The Hero in their main phase of Game Turn 3 with a Bear, a Wolf and [param permanents]
## cast on Game Turn 1, holding [param hand]; the Villain has an Ogre.
func _hero_main(permanents: Array[MmCardDefinition], hand: Array[MmCardDefinition]) -> MmEngine:
	var hero: Array[MmCardDefinition] = [Scenario.creature("Bear", 2, 2), Scenario.creature("Wolf", 3, 3)]
	hero.append_array(permanents)
	var engine: MmEngine = Scenario.hero_main(hero, hand, [Scenario.creature("Ogre", 3, 3)])
	assert_not_null(engine, "No seed gave the needed hands.")
	return engine


func _bear(engine: MmEngine) -> int:
	return Scenario.permanent_named(engine, engine.hero().id, "Bear")


func _wolf(engine: MmEngine) -> int:
	return Scenario.permanent_named(engine, engine.hero().id, "Wolf")


func _ogre(engine: MmEngine) -> int:
	return Scenario.permanent_named(engine, engine.villain().id, "Ogre")


func _permanent(engine: MmEngine, card_name: String) -> int:
	return Scenario.permanent_named(engine, engine.hero().id, card_name)


func _object(id: int) -> MmReference:
	return MmReference.to_object(id)


func _is_enchanted(engine: MmEngine, object_id: int) -> bool:
	return IsEnchantedFilter.new().matches(engine.game_state(), MmReference.to_object(object_id),
		MmEffectContext.new(engine.hero().id, 0))
