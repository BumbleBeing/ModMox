extends GutTest
## CardsInZoneSelection: "all [filter] cards from your graveyard", as Raise the Past's
## "Return all creature cards with mana value 2 or less from your graveyard to the
## battlefield." (engine ADR 0080's fifth addendum): each matching card in that zone of each
## player it names, in the zone's order, as CardsInZoneValue counts them.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const Step := MmTurn.Step
const CardType := MmCardTypes.CardType


func test_it_returns_each_matching_creature_card_of_yours_and_leaves_the_rest() -> void:
	var engine: MmEngine = _hero_main([Scenario.creature("Bear", 2, 2), Scenario.creature("Ogre", 3, 3)],
		[Scenario.creature("Rival", 2, 2)],
		[Scenario.free_shock("Shock", 3), Scenario.free_shock("Zap", 3), Scenario.free_shock("Jolt", 3), _raise()])
	var hero: MmPlayer = engine.hero()
	var villain: MmPlayer = engine.villain()
	Scenario.cast_and_resolve(engine, "Shock", [MmReference.to_object(Scenario.permanent_named(engine, hero.id, "Bear"))])
	Scenario.cast_and_resolve(engine, "Zap", [MmReference.to_object(Scenario.permanent_named(engine, hero.id, "Ogre"))])
	Scenario.cast_and_resolve(engine, "Jolt", [MmReference.to_object(Scenario.permanent_named(engine, villain.id, "Rival"))])

	Scenario.cast_and_resolve(engine, "Raise")

	assert_ne(Scenario.permanent_named(engine, hero.id, "Bear"), -1, "A creature card with power 2 or less returns.")
	assert_ne(Scenario.card_in_graveyard(engine, hero, "Ogre"), -1, "One with power 3 stays.")
	assert_ne(Scenario.card_in_graveyard(engine, hero, "Shock"), -1, "A noncreature card stays.")
	assert_ne(Scenario.card_in_graveyard(engine, villain, "Rival"), -1, "Only your graveyard.")


func test_the_cards_return_together() -> void:
	var engine: MmEngine = _hero_main([Scenario.creature("Bear", 2, 2), Scenario.creature("Cub", 1, 1)], [],
		[Scenario.free_shock("Shock", 3), Scenario.free_shock("Zap", 3), _raise()])
	var hero: MmPlayer = engine.hero()
	Scenario.cast_and_resolve(engine, "Shock", [MmReference.to_object(Scenario.permanent_named(engine, hero.id, "Bear"))])
	Scenario.cast_and_resolve(engine, "Zap", [MmReference.to_object(Scenario.permanent_named(engine, hero.id, "Cub"))])
	var before: int = Scenario.events_of(engine, ZoneChangeEvent).size()

	Scenario.cast_and_resolve(engine, "Raise")

	var returned: Array[int] = []
	for event: MmEvent in Scenario.events_of(engine, ZoneChangeEvent).slice(before):
		var move: ZoneChangeEvent = event as ZoneChangeEvent
		if move.to_zone_kind == MmZone.Kind.BATTLEFIELD:
			returned.append(move.batch)
	assert_eq(returned.size(), 2, "Both creature cards return.")
	assert_eq(returned[0], returned[1], "All at once, in one batch.")


func test_it_finds_the_cards_of_the_zone_and_player_it_names() -> void:
	var engine: MmEngine = _hero_main([Scenario.creature("Bear", 2, 2)], [Scenario.creature("Rival", 2, 2)],
		[Scenario.free_shock("Shock", 3), Scenario.free_shock("Zap", 3)])
	var hero: MmPlayer = engine.hero()
	var villain: MmPlayer = engine.villain()
	Scenario.cast_and_resolve(engine, "Shock", [MmReference.to_object(Scenario.permanent_named(engine, hero.id, "Bear"))])
	Scenario.cast_and_resolve(engine, "Zap", [MmReference.to_object(Scenario.permanent_named(engine, villain.id, "Rival"))])
	var theirs: CardsInZoneSelection = CardsInZoneSelection.new()
	theirs.whose = MmTrigger.Whose.OPPONENT
	theirs.filter = Scenario.of_type(CardType.CREATURE)

	var found: Array[MmReference] = theirs.select(engine.game_state(), MmEffectContext.new(hero.id, 0))

	assert_eq(found.size(), 1)
	assert_eq(found[0].id, Scenario.card_in_graveyard(engine, villain, "Rival"), "An opponent's creature card.")


func test_in_exile_a_players_cards_are_those_they_own() -> void:
	var engine: MmEngine = _hero_main([Scenario.creature("Bear", 2, 2)], [Scenario.creature("Rival", 2, 2)],
		[Scenario.exile_spell("Banish"), Scenario.exile_spell("Expel")])
	var hero: MmPlayer = engine.hero()
	Scenario.cast_and_resolve(engine, "Banish", [MmReference.to_object(Scenario.permanent_named(engine, hero.id, "Bear"))])
	Scenario.cast_and_resolve(engine, "Expel", [MmReference.to_object(Scenario.permanent_named(engine, engine.villain().id, "Rival"))])
	var yours: CardsInZoneSelection = CardsInZoneSelection.new()
	yours.zone = MmZone.Kind.EXILE
	var everyones: CardsInZoneSelection = CardsInZoneSelection.new()
	everyones.zone = MmZone.Kind.EXILE
	everyones.whose = MmTrigger.Whose.ANY
	var context: MmEffectContext = MmEffectContext.new(hero.id, 0)

	var found: Array[MmReference] = yours.select(engine.game_state(), context)

	assert_eq(found.size(), 1, "Exile is shared, and only the Bear is the Hero's.")
	assert_eq(engine.game_state().object(found[0].id).owner_id, hero.id)
	assert_eq(everyones.select(engine.game_state(), context).size(), 2, "Each card once.")


## Raise the Past as a sorcery costing {0}, power 2 or less standing in for its mana value,
## since every card in a scenario costs {0}.
func _raise() -> MmCardDefinition:
	var low: CardsInZoneSelection = CardsInZoneSelection.new()
	low.filter = Scenario.all_of([Scenario.of_type(CardType.CREATURE), Scenario.power(2)])
	return Scenario.sorcery("Raise", Scenario.mana_cost(0), [], [Scenario.return_to_battlefield(low)])


func _hero_main(hero_permanents: Array[MmCardDefinition], villain_permanents: Array[MmCardDefinition],
		hero_extras: Array[MmCardDefinition]) -> MmEngine:
	var no_cards: Array[MmCardDefinition] = []
	var setup: MmEncounterSetup = Scenario.combat_setup(hero_permanents, villain_permanents, hero_extras)
	var engine: MmEngine = Scenario.permanents_ready_with(setup, hero_permanents, villain_permanents, hero_extras, no_cards, 3,
		Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hands.")
	return engine
