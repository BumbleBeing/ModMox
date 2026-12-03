extends GutTest
## "Each player shuffles their hand and graveyard into their library, then draws seven
## cards." (Timetwister, CR 701.24): ShuffleZonesIntoLibraryEffect, then DrawCardsEffect.
## Every card in those zones goes to its owner's library at once, then each player's library
## is shuffled, even one that took no cards.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const Kind := MmZone.Kind
const Reason := ZoneChangeEvent.Reason


func test_each_player_shuffles_their_hand_and_graveyard_into_their_library_then_draws_seven() -> void:
	var engine: MmEngine = _hero_main([_twister(), Scenario.free_shock("Shock", 1)])
	assert_eq(Scenario.cast_and_resolve(engine, "Shock", [MmReference.to_player(engine.villain().id)]), "")
	var hero: MmPlayer = engine.hero()
	var villain: MmPlayer = engine.villain()
	assert_gt(hero.graveyard.size(), 0, "The Shock is in the Hero's graveyard.")
	var hero_cards: int = hero.library.size() + hero.hand.size() + hero.graveyard.size() - 1  # Less the Twister.
	var villain_cards: int = villain.library.size() + villain.hand.size() + villain.graveyard.size()

	assert_eq(Scenario.cast_and_resolve(engine, "Twister"), "")

	assert_eq(hero.hand.size(), 7)
	assert_eq(villain.hand.size(), 7)
	assert_eq(Scenario.names(engine, hero.graveyard), ["Twister"], "Only the Twister, after it resolved.")
	assert_eq(villain.graveyard.size(), 0)
	assert_eq(hero.library.size(), hero_cards - 7)
	assert_eq(villain.library.size(), villain_cards - 7)


func test_the_cards_go_together_from_both_zones_of_both_players() -> void:
	var engine: MmEngine = _hero_main([_twister(), Scenario.free_shock("Shock", 1)])
	assert_eq(Scenario.cast_and_resolve(engine, "Shock", [MmReference.to_player(engine.villain().id)]), "")
	var moving: int = engine.hero().hand.size() - 1 + engine.hero().graveyard.size() \
		+ engine.villain().hand.size() + engine.villain().graveyard.size()

	assert_eq(Scenario.cast_and_resolve(engine, "Twister"), "")

	var moves: Array[ZoneChangeEvent] = Scenario.moves_with(engine, Reason.SHUFFLE_INTO_LIBRARY)
	assert_eq(moves.size(), moving)
	var batches: Array[int] = []
	var from: Array[Kind] = []
	for moved: ZoneChangeEvent in moves:
		if not batches.has(moved.batch):
			batches.append(moved.batch)
		if not from.has(moved.from_zone_kind):
			from.append(moved.from_zone_kind)
		assert_eq(moved.to_zone_kind, Kind.LIBRARY)
		assert_eq(moved.to_owner_id, moved.from_owner_id, "Into its owner's library.")
	assert_eq(batches.size(), 1, "All at once.")
	assert_eq(from, [Kind.HAND, Kind.GRAVEYARD])


func test_each_library_is_shuffled_once_the_cards_are_in() -> void:
	var engine: MmEngine = _hero_main([_twister()])
	var before: int = engine.event_log().size()

	assert_eq(Scenario.cast_and_resolve(engine, "Twister"), "")

	var shuffled: Array[int] = []
	var last_move: int = -1
	var events: Array[MmEvent] = engine.event_log()
	for index: int in range(before, events.size()):
		var moved: ZoneChangeEvent = events[index] as ZoneChangeEvent
		if moved != null and moved.reason == Reason.SHUFFLE_INTO_LIBRARY:
			last_move = index
		var shuffle: ShuffleEvent = events[index] as ShuffleEvent
		if shuffle != null:
			assert_gt(index, last_move, "Shuffled after the cards went in.")
			shuffled.append(shuffle.owner_id)
	assert_eq(shuffled, [engine.hero().id, engine.villain().id], "Each player's library, once.")


func test_a_library_is_shuffled_even_when_no_card_goes_into_it() -> void:
	# The Hero has cast nothing, so their graveyard is empty.
	var engine: MmEngine = _hero_main([_sweep()])
	assert_eq(engine.hero().graveyard.size(), 0)
	var before: int = engine.event_log().size()

	assert_eq(Scenario.cast_and_resolve(engine, "Sweep"), "")

	var shuffles: int = 0
	var events: Array[MmEvent] = engine.event_log()
	for index: int in range(before, events.size()):
		var shuffle: ShuffleEvent = events[index] as ShuffleEvent
		if shuffle != null and shuffle.owner_id == engine.hero().id and shuffle.zone_kind == Kind.LIBRARY:
			shuffles += 1
	assert_eq(shuffles, 1)
	assert_eq(Scenario.moves_with(engine, Reason.SHUFFLE_INTO_LIBRARY).size(), 0)


func test_permanents_and_exile_are_left_alone() -> void:
	var engine: MmEngine = Scenario.hero_main([Scenario.creature("Bear", 2, 2)], [_twister(), Scenario.exile_spell("Banish")],
		[Scenario.creature("Wolf", 2, 2)])
	assert_not_null(engine, "No seed gave the needed cards.")
	var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Bear")
	var wolf: int = Scenario.permanent_named(engine, engine.villain().id, "Wolf")
	assert_eq(Scenario.cast_and_resolve(engine, "Banish", [MmReference.to_object(wolf)]), "")
	var exiled: int = Scenario.card_in_exile(engine, engine.villain(), "Wolf")
	assert_ne(exiled, -1)

	assert_eq(Scenario.cast_and_resolve(engine, "Twister"), "")

	assert_eq(Scenario.permanent_named(engine, engine.hero().id, "Bear"), bear, "The battlefield is not shuffled in.")
	assert_eq(Scenario.card_in_exile(engine, engine.villain(), "Wolf"), exiled, "Nor is exile.")


# --- Helpers ---------------------------------------------------------------------------


## A sorcery costing {0}: "Each player shuffles their hand and graveyard into their library,
## then draws seven cards."
func _twister() -> MmCardDefinition:
	var each_player: EachSelection = Scenario.each(IsPlayerFilter.new())
	return Scenario.sorcery("Twister", Scenario.mana_cost(0), [],
		[_shuffle_zones(each_player, [Kind.HAND, Kind.GRAVEYARD]), Scenario.draw_cards(7, Scenario.each(IsPlayerFilter.new()))])


## A sorcery costing {0}: "Shuffle your graveyard into your library."
func _sweep() -> MmCardDefinition:
	return Scenario.sorcery("Sweep", Scenario.mana_cost(0), [], [_shuffle_zones(YouSelection.new(), [Kind.GRAVEYARD])])


func _shuffle_zones(players: MmSelection, zones: Array[Kind]) -> ShuffleZonesIntoLibraryEffect:
	var effect: ShuffleZonesIntoLibraryEffect = ShuffleZonesIntoLibraryEffect.new()
	effect.players = players
	effect.zones = zones
	return effect


## The Hero's precombat main phase on Game Turn 3, holding [param hand].
func _hero_main(hand: Array[MmCardDefinition]) -> MmEngine:
	var none: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.hero_main(none, hand)
	assert_not_null(engine, "No seed gave the needed cards.")
	return engine
