extends GutTest
## Courser of Kruphix's "Play with the top card of your library revealed." (ADR 0054's
## addendum). Courser is a 2/4 costing {0} with Courser of Kruphix's abilities, Lookout an
## enchantment costing {0} with Assemble the Players's. Cub is a 2/2 costing {0}, Kit a 1/1
## costing {W} that an Elf pays for, and Peek an instant costing {0}, "Target player draws a
## card."

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const Step := MmTurn.Step

## The setup _hero_main() last started from, for a replay.
var _setup: MmEncounterSetup = null


func test_with_a_courser_both_players_see_its_controllers_top_card() -> void:
	var engine: MmEngine = _hero_main([Scenario.courser(), _cub()], ["Cub"])
	var hero: MmPlayer = engine.hero()
	var villain: MmPlayer = engine.villain()

	var mine: MmPlayerView = engine.view_for(hero)
	var theirs: MmPlayerView = engine.view_for(villain)

	for view: MmPlayerView in [mine, theirs]:
		var top: MmObjectView = view.libraries[hero.id][0] as MmObjectView
		assert_not_null(top)
		assert_eq(top.id, hero.library.top().id)
		assert_eq(top.name, "Cub")
		assert_eq(view.libraries[hero.id].count(null), hero.library.size() - 1, "Only the top card.")
		assert_eq(view.library_top_revealed, {hero.id: true, villain.id: false} as Dictionary[int, bool])
		assert_eq(view.libraries[villain.id].count(null), villain.library.size(), "The Villain's library stays hidden.")
	assert_false(mine.looks_at_library_top, "Revealing is not Assemble's looking.")


func test_the_villains_courser_shows_the_hero_the_villains_top_card() -> void:
	var setup: MmEncounterSetup = Scenario.setup_with(Scenario.cycled([_cub()]), Scenario.cycled([Scenario.courser(), _cub()]))
	var engine: MmEngine = Scenario.permanents_ready_with(setup, [], [Scenario.courser()], [], [], 3, Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed cards.")
	var villain: MmPlayer = engine.villain()

	var mine: MmPlayerView = engine.view_for(engine.hero())

	assert_eq((mine.libraries[villain.id][0] as MmObjectView).id, villain.library.top().id)
	assert_true(mine.library_top_revealed[villain.id])


func test_a_draw_reveals_the_next_card_at_once_and_the_card_drawn_stays_known() -> void:
	var engine: MmEngine = _hero_main([Scenario.courser(), _cub(), _peek()], ["Cub"], [Scenario.courser()], [_peek()])
	var hero: MmPlayer = engine.hero()
	var drawn: int = hero.library.top().card_id

	assert_eq(Scenario.cast_and_resolve(engine, "Peek", [MmReference.to_player(hero.id)]), "")

	var card: MmGameObject = _in_hand_by_card(hero, drawn)
	assert_not_null(card, "The top card was drawn.")
	assert_true(card.is_known_to(engine.villain().id), "ADR 0057: the Villain saw it revealed as it went to the hand.")
	var theirs: MmPlayerView = engine.view_for(engine.villain())
	assert_has(_ids(theirs.known_in_hands[hero.id]), card.id, "So is the card of the Hero's draw step.")
	assert_eq((theirs.libraries[hero.id][0] as MmObjectView).id, hero.library.top().id, "The new top card, at once.")


func test_once_the_courser_is_gone_the_top_card_is_hidden_again() -> void:
	var doom: MmCardDefinition = Scenario.free_destroy("Doom")
	var engine: MmEngine = _hero_main([Scenario.courser(), _cub(), doom], ["Cub"], [Scenario.courser()], [doom])
	var hero: MmPlayer = engine.hero()
	var courser: int = Scenario.permanent_named(engine, hero.id, "Courser")

	assert_eq(Scenario.cast_and_resolve(engine, "Doom", [MmReference.to_object(courser)]), "")

	for view: MmPlayerView in [engine.view_for(hero), engine.view_for(engine.villain())]:
		assert_null(view.libraries[hero.id][0])
		assert_false(view.library_top_revealed[hero.id])


func test_while_a_spell_is_cast_from_a_revealed_top_the_next_card_waits_until_it_is_cast() -> void:
	var engine: MmEngine = _hero_main([Scenario.lookout(), Scenario.courser(), Scenario.elf(), _kit()], ["Kit", "Kit"],
		[Scenario.lookout(), Scenario.courser(), Scenario.elf()])
	var hero: MmPlayer = engine.hero()
	var top: int = hero.library.top().id
	var decision: PriorityDecision = engine.pending_decision() as PriorityDecision

	assert_eq(engine.submit(Scenario.cast_index(decision, top)), "")

	assert_true(engine.pending_decision() is PayManaDecision)
	var paying: MmPlayerView = engine.view_for(engine.villain())
	assert_false(paying.library_top_revealed[hero.id], "ADR 0054: the new top card is shown once the spell is cast.")
	assert_null(paying.libraries[hero.id][0])
	assert_eq(engine.cancel_cast(), "", "No undo barrier while it is paid for (ADR 0015).")
	assert_eq((engine.view_for(engine.villain()).libraries[hero.id][0] as MmObjectView).id, top)


func test_copies_and_replays_keep_what_was_revealed() -> void:
	var engine: MmEngine = _hero_main([Scenario.courser(), _cub(), _peek()], ["Cub"], [Scenario.courser()], [_peek()])
	assert_eq(Scenario.cast_and_resolve(engine, "Peek", [MmReference.to_player(engine.hero().id)]), "")

	var replayed: MmEngine = MmEngine.replay(_setup, engine.decision_log())

	assert_eq(replayed.fingerprint(), engine.fingerprint())


## A 2/2 creature costing {0}.
func _cub() -> MmCardDefinition:
	return Scenario.creature("Cub", 2, 2)


## A 1/1 creature costing {W}.
func _kit() -> MmCardDefinition:
	return Scenario.creature("Kit", 1, 1, [], Scenario.mana_cost(0, [MmMana.Type.WHITE]))


## An instant costing {0}: "Target player draws a card."
func _peek() -> MmCardDefinition:
	return Scenario.free_draw("Peek", 1)


## The Hero's first main phase of Game Turn 3, with [param hero_permanents] cast on Game
## Turn 1, [param hand] in hand, and the top of the Hero's library holding [param tops] in
## order. The Hero's deck cycles through [param deck].
func _hero_main(deck: Array[MmCardDefinition], tops: Array[String], hero_permanents: Variant = null,
		hand: Array[MmCardDefinition] = []) -> MmEngine:
	var permanents: Array[MmCardDefinition] = [deck[0]]
	if hero_permanents != null:
		permanents.assign(hero_permanents)
	var setup: MmEncounterSetup = Scenario.setup_with(Scenario.cycled(deck), Scenario.cycled([]))
	_setup = setup
	var engine: MmEngine = Scenario.top_ready(setup, permanents, hand, tops)
	assert_not_null(engine, "No seed gave the needed cards.")
	return engine


## The card of [param player]'s hand made from the card [param card_id], or null.
func _in_hand_by_card(player: MmPlayer, card_id: int) -> MmGameObject:
	for card: MmGameObject in player.hand.objects():
		if card.card_id == card_id:
			return card
	return null


func _ids(views: Array) -> Array[int]:
	var ids: Array[int] = []
	for seen: MmObjectView in views:
		ids.append(seen.id)
	return ids
