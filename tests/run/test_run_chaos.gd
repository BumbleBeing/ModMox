extends GutTest
## DR1 to DR8 and DR10 (milestone 27, game ADR 0110): the Chaos Node in a run. Arriving draws a
## Dilemma and fixes everything it leaves to chance, from a stream of the Chaos Node's own; a
## Choice that can be taken applies its fixed fall's Consequences at once; the Hero cannot move
## on, and the Deckbox is shut, until a Choice is made; and all of it is saved.

const Sample := preload("res://tests/support/dilemma_sample.gd")
const Walk := preload("res://tests/support/chaos_walk.gd")
const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")


func before_each() -> void:
	RunFlow.clear()


func after_each() -> void:
	RunFlow.clear()
	RunFlow.use_storage("", "")


## DR1: the same Run Seed and Choices give the same Dilemma, with the same falls and random
## cards.
func test_the_same_run_seed_gives_the_same_dilemma_falls_and_cards() -> void:
	var dilemmas: Array[Dilemma] = _several()
	var run: Run = Walk.at_chaos(dilemmas)
	var again: Run = Walk.at_chaos(dilemmas)

	assert_not_null(run.chaos_visit())
	assert_eq(run.chaos_visit().dilemma, again.chaos_visit().dilemma)
	assert_eq(run.chaos_visit().falls, again.chaos_visit().falls)
	assert_eq(str(run.chaos_visit().drawn), str(again.chaos_visit().drawn))


## DR1: the Chaos Node draws from a stream of its own, leaving every other stream alone.
func test_a_chaos_node_leaves_every_other_stream_alone() -> void:
	var rolled: RunRandom = RunRandom.new(11)
	var untouched: RunRandom = RunRandom.new(11)
	var dilemma: Dilemma = ChaosVisit.draw(_several(), 1, [], func(_d: Dilemma) -> bool: return true, rolled)
	ChaosVisit.fix(dilemma, 1, [_held_bears()], rolled, [load(Sample.GRIZZLY_BEARS)], [], [], [])

	for stream: String in [RunRandom.STORE_STOCK, RunRandom.TROVE, RunRandom.SPOILS_GOLD, RunRandom.SPOILS_ITEM,
			RunRandom.VILLAINS, RunRandom.ENCOUNTER_SEEDS]:
		assert_eq(rolled.pick(stream, 1000000), untouched.pick(stream, 1000000), stream)


## DR2: only Dilemmas allowed at the Tier are drawn.
func test_only_dilemmas_allowed_at_the_tier_are_drawn() -> void:
	var early: Dilemma = _one("Early")
	early.tiers = [1, 2]
	var late: Dilemma = _one("Late")
	late.tiers = [4, 5]
	var random: RunRandom = RunRandom.new(5)

	for index: int in 50:
		assert_eq(ChaosVisit.draw([early, late] as Array[Dilemma], 4, [], _always, random), late)
		assert_eq(ChaosVisit.draw([early, late] as Array[Dilemma], 2, [], _always, random), early)


## DR2: a Rare Dilemma is drawn a quarter as often as a Common one.
func test_a_rare_dilemma_is_drawn_a_quarter_as_often_as_a_common_one() -> void:
	var common: Dilemma = _one("Common")
	var rare: Dilemma = _one("Rare")
	rare.is_rare = true
	var random: RunRandom = RunRandom.new(9)
	var rares: int = 0
	var draws: int = 5000

	for index: int in draws:
		if ChaosVisit.draw([common, rare] as Array[Dilemma], 1, [], _always, random) == rare:
			rares += 1

	# 1 in 5: a quarter of a Common one's 4.
	assert_almost_eq(rares * 100.0 / draws, 20.0, 2.5)


## DR2: none seen before is drawn while an unseen one can be; then the seen ones evenly, but
## never the last one seen.
func test_seen_dilemmas_wait_until_none_is_unseen_and_never_the_last_one_seen() -> void:
	var first: Dilemma = _one("First")
	var second: Dilemma = _one("Second")
	var third: Dilemma = _one("Third")
	var all: Array[Dilemma] = [first, second, third]
	var random: RunRandom = RunRandom.new(2)

	for index: int in 50:
		assert_eq(ChaosVisit.draw(all, 1, [first, second] as Array[Dilemma], _always, random), third)
	var counts: Dictionary[Dilemma, int] = {}
	for index: int in 3000:
		var drawn: Dilemma = ChaosVisit.draw(all, 1, [first, third, second] as Array[Dilemma], _always, random)
		counts[drawn] = counts.get(drawn, 0) + 1
	assert_false(counts.has(second), "the last one seen")
	assert_almost_eq(counts.get(first, 0) * 100.0 / 3000, 50.0, 3.0, "evenly")


## DR3: a Dilemma with no Choice that can be taken is never drawn.
func test_a_dilemma_with_no_choice_that_can_be_taken_is_never_drawn() -> void:
	var costly: Dilemma = Sample.dilemma("Costly", [Sample.choice("Pay", [Sample.gold(-500)])])
	var free: Dilemma = _one("Free")
	var run: Run = Walk.a_run_with_chaos([costly, free])
	run.gold = 0

	assert_false(run.can_take_any(costly))
	for index: int in 30:
		assert_eq(ChaosVisit.draw([costly, free] as Array[Dilemma], 1, [], run.can_take_any, RunRandom.new(index)), free)


## DR3: a Choice is off that would cost gold not held, an Item not held, or the last Heart,
## even only by chance; one that gives a Heart at three stays on.
func test_a_choice_is_off_that_would_cost_what_is_not_held() -> void:
	var gulp: MmCardDefinition = load(Sample.BIG_GULP) as MmCardDefinition
	var dilemma: Dilemma = Sample.dilemma("Costs", [
		Sample.choice("Pay", [Sample.gold(-40)]),
		Sample.choice("Drink", [Sample.item_lost(gulp)]),
		Sample.chance("Risk it", [Sample.fall(90, [Sample.gold(10)]), Sample.fall(10, [Sample.hearts(-1)])]),
		])
	var heal: Dilemma = Sample.dilemma("Heal", [Sample.choice("Rest", [Sample.hearts(1)])])
	var run: Run = Walk.a_run_with_chaos([dilemma])
	run.gold = 39
	run.hearts = 1
	while run.held_potions.count_of(gulp) > 0:
		run.held_potions.remove(gulp)

	assert_false(run.is_choice_on(dilemma, 0), "39 gold held of 40")
	assert_false(run.is_choice_on(dilemma, 1), "no Big Gulp held")
	assert_false(run.is_choice_on(dilemma, 2), "the last Heart, only by chance")
	run.gold = 40
	run.held_potions.add(gulp)
	run.hearts = 2
	assert_true(run.is_choice_on(dilemma, 0))
	assert_true(run.is_choice_on(dilemma, 1))
	assert_true(run.is_choice_on(dilemma, 2))
	run.hearts = 3
	assert_true(run.is_choice_on(heal, 0), "a Heart at three Hearts")


## DR4: gold is written at Tier 1 and grows with the Tier; Hearts never go above three.
func test_gold_grows_with_the_tier_and_hearts_never_go_above_three() -> void:
	var dilemma: Dilemma = Sample.dilemma("Gifts", [Sample.choice("Take", [Sample.gold(40), Sample.hearts(1)])])
	var run: Run = Walk.at_chaos([dilemma])
	var gold: int = run.gold
	run.hearts = 3

	assert_eq(run.choose(0), "")

	assert_eq(run.gold, gold + SpoilsRoll.grown_gold(40, run.stage_visit.tier))
	assert_eq(run.hearts, 3, "never above three")


## DR4: a card gained as named, and a random one from the Tier's Store Pool; an Item gained as
## named, and a random one.
func test_cards_and_items_are_gained_as_named_or_at_random() -> void:
	var bears: MmCardDefinition = load(Sample.GRIZZLY_BEARS) as MmCardDefinition
	var gulp: MmCardDefinition = load(Sample.BIG_GULP) as MmCardDefinition
	var dilemma: Dilemma = Sample.dilemma("Finds", [Sample.choice("Take", [
		Sample.card_gained(bears), Sample.card_gained(), Sample.item_gained(gulp), Sample.item_gained()])])
	var run: Run = Walk.at_chaos([dilemma])
	var cards: int = run.collection.cards().size()
	var gulps: int = run.held_potions.count_of(gulp)
	var pool: Array[MmCardDefinition] = ContentStorePools.pool(run.stage_visit.tier)
	var random_card: MmCardDefinition = run.chaos_visit().drawn[0][1]
	var random_item: Resource = run.chaos_visit().drawn[0][3]

	assert_eq(run.choose(0), "")

	assert_eq(run.collection.cards().size(), cards + 2)
	var newest: Array[DeckbuilderCard] = run.collection.cards().slice(cards)
	assert_eq(newest[0].run_card.base, bears)
	assert_eq(newest[1].run_card.base, random_card)
	assert_true(pool.has(random_card), "from the Tier's Store Pool")
	assert_not_null(random_item)
	assert_eq(run.chaos_visit().items_gained, [gulp, random_item] as Array[Resource])
	assert_eq(run.held_potions.count_of(gulp), gulps + 1 + (1 if random_item == gulp else 0))


## DR4 and DR5: a card lost at random is from the Active Deck, the one fixed on arrival, and it
## leaves the Collection and every Deck.
func test_a_card_lost_at_random_is_the_one_fixed_on_arrival() -> void:
	var dilemma: Dilemma = Sample.dilemma("Thief", [Sample.choice("Let it go", [Sample.card_lost()])])
	var run: Run = Walk.at_chaos([dilemma])
	var fixed: int = run.chaos_visit().drawn[0][0]

	assert_true(run.deckbox.active().card_ids.has(fixed), "from the Active Deck")
	assert_eq(run.choose(0), "")

	assert_null(run.collection.card(fixed))
	for deck: Deck in run.deckbox.decks():
		assert_false(deck.card_ids.has(fixed), deck.name)
	assert_eq(run.chaos_visit().touched[0]["what"], ChaosVisit.LOST)


## DR4: a card lost by the Hero's pick is the one picked, and the Choice needs one.
func test_a_card_lost_by_pick_is_the_one_picked() -> void:
	var dilemma: Dilemma = Sample.dilemma("Toll", [Sample.choice("Pay with a card", [Sample.card_lost(true)])])
	var run: Run = Walk.at_chaos([dilemma])
	var picked: DeckbuilderCard = run.collection.cards()[3]

	assert_ne(run.choose(0), "", "no card picked")
	assert_true(run.chaos_visit().is_unanswered())
	assert_eq(run.choose(0, picked), "")
	assert_false(run.collection.owns(picked))


## DR4: a Hex goes on a random card of the Active Deck or the Hero's pick, and a Mod only on a
## random one, each a card it is applicable to.
func test_a_hex_and_a_mod_go_on_a_card() -> void:
	var sharp: Mod = load(Sample.SHARP) as Mod
	var mundane: Mod = load(Sample.MUNDANE) as Mod
	var dilemma: Dilemma = Sample.dilemma("Smith", [
		Sample.choice("Random", [Sample.mod_on_card(sharp), Sample.mod_on_card(mundane)]),
		Sample.choice("Picked", [Sample.mod_on_card(mundane, true)])])
	var run: Run = Walk.at_chaos([dilemma])
	var sharp_on: int = run.chaos_visit().drawn[0][0]
	var hex_on: int = run.chaos_visit().drawn[0][1]

	assert_eq(run.choose(0), "")

	assert_true(run.collection.card(sharp_on).mods.has(sharp))
	assert_true(run.collection.card(hex_on).mods.has(mundane))
	assert_eq(run.chaos_visit().touched[0]["what"], ChaosVisit.MODIFIED)
	assert_eq(run.chaos_visit().touched[1]["what"], ChaosVisit.HEXED)
	var again: Run = Walk.at_chaos([dilemma])
	var takes: DeckbuilderCard = null
	for card: DeckbuilderCard in again.collection.cards():
		if mundane.is_applicable_to(card):
			takes = card
			break
	assert_eq(again.choose(1, takes), "")
	assert_true(takes.mods.has(mundane))


## DR4: two Mods or Hexes of one fall land on two different cards, as two losses do.
func test_two_mods_of_one_fall_land_on_different_cards() -> void:
	var dilemma: Dilemma = Sample.dilemma("Gremlin", [Sample.choice("Let it finish",
		[Sample.mod_on_card(load(Sample.MUNDANE) as Mod), Sample.mod_on_card(load(Sample.SHARP) as Mod)])])
	var held: Array[DeckbuilderCard] = [_held_bears(1), _held_bears(2)]

	for run_seed: int in 20:
		var drawn: Array = ChaosVisit.fix(dilemma, 1, held, RunRandom.new(run_seed), [], [], [], []).drawn[0]
		assert_ne(drawn[0], drawn[1], "Run Seed %d" % run_seed)


## DR5: a Choice left to chance falls as it was fixed on arrival.
func test_a_choice_left_to_chance_falls_as_fixed_on_arrival() -> void:
	var dilemma: Dilemma = Sample.dilemma("Wager", [Sample.chance("Bet", [
		Sample.fall(50, [Sample.gold(40)], "Won."), Sample.fall(50, [Sample.gold(-10)], "Lost.")])])
	for run_seed: int in [1, 2, 3, 4]:
		# Gold enough to lose, or the Wager cannot be drawn (DR3).
		var run: Run = Walk.a_run_with_chaos([dilemma], run_seed)
		run.gold = 100
		Walk.to_the_chaos(run)
		run.gold = 100
		var fall: int = run.chaos_visit().falls[0]

		assert_eq(run.choose(0), "")

		var won: bool = fall == 0
		assert_eq(run.gold, 100 + (SpoilsRoll.grown_gold(40, 1) if won else -SpoilsRoll.grown_gold(10, 1)))
		assert_eq(run.chaos_visit().told(), "Won." if won else "Lost.")


## DR6: a Starting Condition for the next encounter is in that encounter's setup, and gone after
## it, won or lost.
func test_a_starting_condition_lasts_for_the_next_encounter_only() -> void:
	var dilemma: Dilemma = Sample.dilemma("Blessing", [Sample.choice("Kneel", [
		Sample.next_encounter(Sample.more_life(5))])])
	for won: bool in [true, false]:
		var run: Run = Walk.at_chaos([dilemma])
		var life: int = run.hero_setup().starting_life

		assert_eq(run.choose(0), "")

		assert_eq(run.hero_setup().starting_life, life + 5, "in the next encounter")
		run.record_encounter(won)
		assert_eq(run.hero_setup().starting_life, life, "gone after it, won %s" % won)


## DR7: until a Choice is made the Hero cannot move on and the Deckbox is shut; afterward both
## work. A Dilemma that offers a Unique Villain's encounter leaves the Deckbox open.
func test_the_hero_cannot_move_on_and_the_deckbox_is_shut_until_a_choice() -> void:
	var run: Run = Walk.at_chaos([_one("Locked")])

	assert_eq(run.stage_visit.choices(), [] as Array[int])
	assert_true(run.is_deckbox_shut())
	assert_eq(run.choose(0), "")
	assert_false(run.stage_visit.choices().is_empty(), "free to move on")
	assert_false(run.is_deckbox_shut())

	var villain: Villain = Villain.new()
	villain.copies_hero = true
	var fight: Dilemma = Sample.dilemma("Mirror", [Sample.choice("Fight", [Sample.fight(villain)]), Sample.choice("Walk")])
	var fought: Run = Walk.at_chaos([fight])
	assert_false(fought.is_deckbox_shut(), "it offers a Unique Villain's encounter")
	assert_eq(fought.stage_visit.choices(), [] as Array[int])


## DR7, kept when Mods came to be applied from the Satchel (ADR 0029 amended on 2026-12-07, ADR
## 0110): the Satchel stays open at a Chaos Node, but no Mod is applied from it while the Deckbox
## is shut, since a Mod could fill the Mod Slot that a Hex fixed on arrival is waiting for.
func test_no_mod_is_applied_while_the_deckbox_is_shut() -> void:
	var run: Run = Walk.at_chaos([_one("Locked")])

	assert_false(run.can_apply_mods())
	assert_eq(run.choose(0), "")
	assert_true(run.can_apply_mods())

	var villain: Villain = Villain.new()
	villain.copies_hero = true
	var fight: Dilemma = Sample.dilemma("Mirror", [Sample.choice("Fight", [Sample.fight(villain)]), Sample.choice("Walk")])
	assert_true(Walk.at_chaos([fight]).can_apply_mods(), "its Deckbox is open, so Mods are applied as anywhere")


## DR8: the drawn Dilemma, its falls and whether it was answered are saved while the Hero
## stands on it.
func test_the_dilemma_is_saved_while_the_hero_stands_on_it() -> void:
	var dilemma: Dilemma = _saved(_several()[1])
	var run: Run = Walk.at_chaos([dilemma])
	var unanswered: Run = Run.from_data(JSON.parse_string(JSON.stringify(run.to_data())))

	assert_eq(unanswered.chaos_visit().dilemma, dilemma)
	assert_eq(unanswered.chaos_visit().falls, run.chaos_visit().falls)
	assert_eq(str(unanswered.chaos_visit().drawn), str(run.chaos_visit().drawn))
	assert_true(unanswered.chaos_visit().is_unanswered())
	assert_eq(unanswered.dilemmas_seen, [dilemma] as Array[Dilemma])

	assert_eq(run.choose(0), "")
	var answered: Run = Run.from_data(JSON.parse_string(JSON.stringify(run.to_data())))
	assert_eq(answered.chaos_visit().chosen, 0)
	assert_eq(answered.chaos_visit().touched.size(), run.chaos_visit().touched.size())
	assert_eq(answered.gold, run.gold)


## DR10: arriving opens the scene, its button returns to the Stage Map, and a click on an
## answered Chaos Node does nothing.
func test_arriving_opens_the_scene_and_its_button_returns_to_the_map() -> void:
	var run: Run = Walk.a_run_with_chaos([_saved(_one("Scene"))])
	RunFlow.start(run)
	RunFlow.finish_intro()
	Walk.to_the_chaos(run)

	assert_eq(RunFlow.arrive(), RunFlow.Screen.CHAOS)
	assert_eq(RunFlow.choose(0), "")
	assert_eq(RunFlow.finish_dilemma(), RunFlow.Screen.STAGE_MAP)
	assert_eq(RunFlow.open_shop(), RunFlow.Screen.NONE, "a click on the answered Node")


## DR9: every Choice is logged with the Choices it was made from, and replayed.
func test_the_run_log_replays_a_choice() -> void:
	var dilemma: Dilemma = _logged()
	var played: Run = _choose_through_run_flow(dilemma)

	var replay: RunReplay = RunReplay.replay(played.run_log.lines(), [dilemma])

	assert_eq(replay.reason, "", "The replay holds at every line.")
	assert_eq(replay.line, -1)
	assert_eq(replay.run.collection.to_data(), played.collection.to_data())
	assert_eq(replay.run.gold, played.gold)
	assert_eq(replay.run.stage_visit.current, played.stage_visit.current)


## DR9: a Choice that does not hold, its options or its fall changed, is caught at its line.
func test_a_changed_choice_is_caught_at_its_line() -> void:
	var dilemma: Dilemma = _logged()
	var played: Run = _choose_through_run_flow(dilemma)
	var lines: Array[Dictionary] = played.run_log.lines()
	var index: int = -1
	for place: int in lines.size():
		if lines[place]["kind"] == "dilemma_chosen":
			index = place
	assert_ne(index, -1)
	var changed: Array[Dictionary] = []
	for line: Dictionary in lines:
		changed.append(line.duplicate(true))
	changed[index]["options"] = [true, false]

	var replay: RunReplay = RunReplay.replay(changed, [dilemma])

	assert_eq(replay.line, index)
	assert_string_contains(replay.reason, "could be taken")


## A Chaos Node with no Dilemma that can be drawn holds nothing, and the Hero moves on.
func test_a_chaos_node_with_nothing_to_draw_lets_the_hero_move_on() -> void:
	var run: Run = Walk.at_chaos([])

	assert_eq(run.stage_visit.node().kind, StageMap.Kind.CHAOS)
	assert_null(run.chaos_visit())
	assert_false(run.stage_visit.choices().is_empty())


func _always(_dilemma: Dilemma) -> bool:
	return true


func _one(title: String) -> Dilemma:
	return Sample.dilemma(title, [Sample.choice("Go on")])


func _several() -> Array[Dilemma]:
	return [
		Sample.dilemma("Wager", [Sample.chance("Bet", [Sample.fall(50, [Sample.gold(40)]), Sample.fall(50, [Sample.gold(-10)])]),
			Sample.choice("Walk away")]),
		Sample.dilemma("Thief", [Sample.choice("Let it go", [Sample.card_lost(), Sample.card_gained()])]),
		Sample.dilemma("Grove", [Sample.choice("Rest", [Sample.hearts(1)])]),
	]


## A plain card held, for drawing against.
func _held_bears(id: int = 1) -> DeckbuilderCard:
	var run_card: MmRunCard = MmRunCard.new()
	run_card.base = load(Sample.GRIZZLY_BEARS) as MmCardDefinition
	return DeckbuilderCard.new(id, run_card)


## [param dilemma] saved to a file and loaded back, so that a saved run can name it by its path.
func _saved(dilemma: Dilemma) -> Dilemma:
	var path: String = "user://test_run_chaos_%s.tres" % dilemma.title.to_lower()
	ResourceSaver.save(dilemma, path)
	return ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_REPLACE) as Dilemma


## A Dilemma saved to a file, for a Run Log to name: one Choice has the Hero pick a card to lose,
## the other gives gold.
func _logged() -> Dilemma:
	return _saved(Sample.dilemma("Logged", [
		Sample.choice("Pay with a card", [Sample.card_lost(true)]), Sample.choice("Take the coin", [Sample.gold(10)])]))


## A debug run, logged in memory, walked through RunFlow onto a Chaos Node holding
## [param dilemma], each encounter on the way played through the engine and won, where the Hero
## picks a card to lose, and then on a Node.
func _choose_through_run_flow(dilemma: Dilemma) -> Run:
	var run: Run = Walk.a_run_with_chaos([dilemma])
	RunFlow.start(run)
	RunFlow.finish_intro()
	while run.stage_visit.node().kind != StageMap.Kind.CHAOS:
		if run.stage_visit.must_play():
			_play(run)
			if run.last_spoils != null:
				RunFlow.finish_spoils()
			continue
		if run.stage_visit.must_take():
			assert_eq(RunFlow.take_from_trove(0), "")
			continue
		var next: int = run.stage_visit.choices()[0]
		for id: int in run.stage_visit.choices():
			if run.stage_visit.map.leads_to(id, StageMap.Kind.CHAOS):
				next = id
				break
		assert_eq(run.move_to(next), "")
		RunFlow.arrive()
		if run.store_stock() != null or run.workshop_stock() != null:
			RunFlow.leave_shop()
	assert_not_null(run.chaos_visit())
	assert_eq(RunFlow.choose(0, run.collection.cards()[2]), "")
	assert_eq(RunFlow.finish_dilemma(), RunFlow.Screen.STAGE_MAP)
	assert_eq(run.move_to(run.stage_visit.choices()[0]), "")
	RunFlow.arrive()
	return run


## Plays the encounter the run's Hero is meeting to Game Turn 3, when the Villain concedes.
func _play(run: Run) -> void:
	RunFlow.begin_encounter()
	var request: EncounterRequest = EncounterRequest.for_run(run)
	var setup: MmEncounterSetup = request.setup()
	var engine: MmEngine = MmEngine.start(setup)
	Scenario.play_until_game_turn(engine, 3, true)
	engine.concede(engine.villain())
	RunFlow.finish_encounter(true, EncounterPresenter.record_of(setup, engine.decision_log()))


## DG1: The Doppelganger plays a copy of the Hero's Active Deck as it stands when the encounter
## starts, Mods and Hexes included, and nothing else of the Hero's.
func test_the_doppelganger_plays_a_copy_of_the_active_deck() -> void:
	var doppelganger: Villain = load(ContentStages.DOPPELGANGER) as Villain
	var dilemma: Dilemma = Sample.saved(Sample.dilemma("Mirror", [
		Sample.choice("Fight", [Sample.fight(doppelganger)]), Sample.choice("Walk away")]))
	var run: Run = Walk.at_chaos([dilemma])
	var sharp: Mod = load(Sample.SHARP) as Mod
	var modded: DeckbuilderCard = run.collection.card(run.deckbox.active().card_ids[0])
	modded.attach(sharp)
	assert_eq(run.choose(0), "")
	assert_eq(run.stage_visit.meeting, doppelganger)

	var request: EncounterRequest = EncounterRequest.for_run(run)

	var hero: MmPlayerSetup = run.hero_setup()
	assert_eq(request.villain_setup.deck.size(), hero.deck.size())
	for index: int in hero.deck.size():
		assert_eq(request.villain_setup.deck[index].base, hero.deck[index].base)
		assert_ne(request.villain_setup.deck[index], hero.deck[index], "a Run Card of its own")
	assert_eq(request.villain_setup.deck[0].modifications, modded.run_card.modifications, "Mods included")
	assert_eq(request.villain_setup.emblems, [] as Array[MmCardDefinition], "none of the Hero's Emblems")
	assert_eq(request.villain_setup.potions, [] as Array[MmCardDefinition], "none of the Hero's Potions")
	assert_eq(request.villain_portrait, run.hero.portrait)
	assert_true(request.is_villain_mirror)
	assert_eq(request.card_names[request.villain_setup.deck[0]], modded.card_name())


## DG3 and DG4: at one Heart the fight is off; a win pays an Elite's gold at the Tier and
## Mirroring, every time, and no cards; the Chaos Node is passed either way, a loss costing a
## Heart.
func test_the_doppelganger_pays_an_elites_gold_and_mirroring() -> void:
	var doppelganger: Villain = load(ContentStages.DOPPELGANGER) as Villain
	var dilemma: Dilemma = Sample.saved(Sample.dilemma("Mirror", [
		Sample.choice("Fight", [Sample.fight(doppelganger)]), Sample.choice("Walk away")]))
	dilemma.is_rare = true
	var mirroring: Mod = load(Sample.MIRRORING) as Mod
	for won: bool in [true, false]:
		var run: Run = Walk.at_chaos([dilemma])
		run.hearts = 1
		assert_false(run.is_choice_on(dilemma, 0), "at one Heart")
		run.hearts = 3
		var gold: int = run.gold
		var cards: int = run.collection.cards().size()
		var mirrorings: int = run.held_mods.count_of(mirroring)
		assert_eq(run.choose(0), "")

		run.record_encounter(won)

		assert_false(run.stage_visit.must_play(), "passed, won %s" % won)
		assert_false(run.stage_visit.choices().is_empty())
		if won:
			var tier: int = run.stage_visit.tier
			assert_between(run.gold - gold, SpoilsRoll.grown_gold(SpoilsRoll.GOLD[StageMap.Kind.ELITE].x, tier),
				SpoilsRoll.grown_gold(SpoilsRoll.GOLD[StageMap.Kind.ELITE].y, tier))
			assert_eq(run.held_mods.count_of(mirroring), mirrorings + 1)
			assert_eq(run.collection.cards().size(), cards, "no cards")
		else:
			assert_eq(run.hearts, 2)
