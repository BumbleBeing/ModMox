extends GutTest
## Milestone 21: a Run Log replays its run exactly (ADR 0074), the Villain's answers fed back
## so the AI never runs, and a log that has been tampered with is caught at the first line
## that does not hold.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const TroveWalk := preload("res://tests/support/trove_walk.gd")
const FOLDER: String = "user://test_run_replay/"
const SAVE: String = FOLDER + "run.json"
const LOGS: String = FOLDER + "logs/"
const KITTY_KEEP: String = "res://content/stages/kitty_keep.tres"


func before_each() -> void:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	RunFlow.clear()
	RunFlow.use_storage(SAVE, LOGS)


func after_each() -> void:
	RunFlow.clear()
	RunFlow.use_storage("", "")
	RunFlow.remembers_saves = false
	for folder: String in [LOGS, FOLDER]:
		for file: String in DirAccess.get_files_at(folder):
			DirAccess.remove_absolute(folder + file)
		DirAccess.remove_absolute(folder)


## S8: a short run (Nodes walked, a Deck saved and made Active, Armor put on, taken off and put
## on again (A9, milestone 23), an encounter won, one quit and continued, then lost) replays
## from its Run Log to the same run.
func test_a_run_log_replays_to_the_same_run() -> void:
	var played: Run = _play_a_short_run()

	var replay: RunReplay = RunReplay.replay(_log())

	assert_false(played.held_armor.worn().is_empty(), "The run ended with Armor Worn.")
	assert_eq(replay.reason, "", "The replay holds at every line.")
	assert_eq(replay.line, -1)
	assert_eq(_state_of(replay.run), _state_of(played))


## CP8: a Run Log of a run begun on Choose your Packs, quit and continued between its picks,
## its first Deck renamed in the deckbuilder that opens after them, replays to the same
## Collection and Deck.
func test_a_run_begun_on_choose_your_packs_replays_to_the_same_deck() -> void:
	var run: Run = Run.begin(33, ContentHeroes.named("liliana"))
	RunFlow.start(run)
	RunFlow.take_pack(1)
	RunFlow.quit()
	RunFlow.continue_run(SavedRun.read(SAVE))
	run = RunFlow.run
	RunFlow.take_pack(2)
	var deck: Deck = run.deckbox.active()
	deck.name = "Liliana's"
	run.deckbox.save(deck)
	RunFlow.finish_editing()
	RunFlow.finish_intro()
	_walk_to_an_encounter(run)
	_play(run, true)

	var replay: RunReplay = RunReplay.replay(_log())

	assert_eq(replay.reason, "", "The replay holds at every line.")
	assert_eq(replay.run.hero, run.hero)
	assert_eq(replay.run.deckbox.active().name, "Liliana's")
	assert_eq(_state_of(replay.run), _state_of(run))


## CP8: a log whose Packs offered were changed is caught at that line.
func test_changed_packs_offered_are_caught_at_their_line() -> void:
	RunFlow.start(Run.begin(33, ContentHeroes.named("koth")))
	RunFlow.take_pack(0)
	var lines: Array[Dictionary] = _log()
	var index: int = _first(lines, "pack_taken")
	lines[index]["offered"] = (lines[index]["offered"] as Array).slice(1) + [lines[index]["offered"][0]]

	var replay: RunReplay = RunReplay.replay(lines)

	assert_eq(replay.line, index)
	assert_string_contains(replay.reason, "Packs")


## A Run Log of the format before Choose your Packs, whose new runs were dealt from the
## Starting Pool, is refused.
func test_a_log_of_an_older_format_is_refused() -> void:
	RunFlow.start(Run.begin(33, ContentHeroes.named("koth")))
	var lines: Array[Dictionary] = _log()
	lines[0]["format"] = 9

	var replay: RunReplay = RunReplay.replay(lines)

	assert_eq(replay.line, 0)
	assert_string_contains(replay.reason, "format")


## S8: a log whose Encounter Seed was changed is caught at that line.
func test_a_changed_encounter_seed_is_caught_at_its_line() -> void:
	_play_a_short_run()
	var lines: Array[Dictionary] = _log()
	var index: int = _first(lines, "encounter_started")
	lines[index]["encounter_seed"] = int(lines[index]["encounter_seed"]) + 1

	var replay: RunReplay = RunReplay.replay(lines)

	assert_eq(replay.line, index)
	assert_string_contains(replay.reason, "Encounter Seed")


## S8: a log whose Node's options were changed is caught at that line.
func test_changed_options_are_caught_at_their_line() -> void:
	_play_a_short_run()
	var lines: Array[Dictionary] = _log()
	var index: int = _first(lines, "node_chosen")
	lines[index]["options"] = [99]

	var replay: RunReplay = RunReplay.replay(lines)

	assert_eq(replay.line, index)


## S8: a log whose encounter ended otherwise than its answers say is caught at its end.
func test_a_changed_ending_is_caught_at_its_line() -> void:
	_play_a_short_run()
	var lines: Array[Dictionary] = _log()
	var index: int = _first(lines, "encounter_ended")
	lines[index]["turns"] = int(lines[index]["turns"]) + 5

	var replay: RunReplay = RunReplay.replay(lines)

	assert_eq(replay.line, index)


## P2 (milestone 24): a log whose encounter used other Potions than its answers say is caught
## at its end, since the Potions held would then differ.
func test_changed_potions_used_are_caught_at_their_line() -> void:
	_play_a_short_run()
	var lines: Array[Dictionary] = _log()
	var index: int = _first(lines, "encounter_ended")
	lines[index]["potions_used"] = [0]

	var replay: RunReplay = RunReplay.replay(lines)

	assert_eq(replay.line, index)
	assert_string_contains(replay.reason, "potions_used")


## SR8 (milestone 24): a run that sells cards and buys at a Store, opens the Deckbox there,
## quits and continues at the Store, and then plays on, replays to the same run.
func test_buying_and_selling_at_a_store_replays() -> void:
	var played: Run = _shop_and_play_on()

	var replay: RunReplay = RunReplay.replay(_log())

	assert_eq(replay.reason, "", "The replay holds at every line.")
	assert_eq(replay.line, -1)
	assert_eq(_state_of(replay.run), _state_of(played))


## SR8: a purchase logged at another price than the good's is caught at its line.
func test_a_changed_price_is_caught_at_its_line() -> void:
	_shop_and_play_on()
	var lines: Array[Dictionary] = _log()
	var index: int = _first(lines, "store_bought")
	lines[index]["price"] = int(lines[index]["price"]) + 5

	var replay: RunReplay = RunReplay.replay(lines)

	assert_eq(replay.line, index)
	assert_string_contains(replay.reason, "price")


## SR8: a sale of a card the Collection does not hold is caught at its line.
func test_a_sale_of_a_card_not_held_is_caught_at_its_line() -> void:
	_shop_and_play_on()
	var lines: Array[Dictionary] = _log()
	var index: int = _first(lines, "card_sold")
	lines[index]["card"] = 99999

	var replay: RunReplay = RunReplay.replay(lines)

	assert_eq(replay.line, index)


## WR8 (milestone 25): a run that buys a Mod at a Workshop, puts it on a card and takes it off
## again, takes a Mod off a basic land, duplicates a card, sells from the Satchel and sells a
## card (changed after milestone 29), opens the Deckbox there, quits and continues at the
## Workshop, and then plays on, replays to the same run.
func test_shopping_at_a_workshop_replays() -> void:
	var played: Run = _work_and_play_on()

	var replay: RunReplay = RunReplay.replay(_log())

	assert_eq(replay.reason, "", "The replay holds at every line.")
	assert_eq(replay.line, -1)
	assert_eq(_state_of(replay.run), _state_of(played))


## WR8: each Workshop line that does not hold is caught at its line: a Mod bought under another
## name, a Removal from a Mod Slot that holds nothing, a Duplication at another price, and a
## sale from the Satchel or of a card at another price.
func test_a_workshop_line_that_does_not_hold_is_caught_at_its_line() -> void:
	_work_and_play_on()
	var tampered: Dictionary = {
		"workshop_bought": ["name", "Nothing"], "mod_removed": ["slot", 2], "card_duplicated": ["price", 1],
		"item_sold": ["price", 9999], "card_sold": ["price", 9999],
	}
	for kind: String in tampered:
		var lines: Array[Dictionary] = _log()
		var index: int = _first(lines, kind)
		assert_ne(index, -1, "the log has a %s line" % kind)
		lines[index][tampered[kind][0]] = tampered[kind][1]

		var replay: RunReplay = RunReplay.replay(lines)

		assert_eq(replay.line, index, kind)
		RunFlow.clear()
		RunFlow.use_storage("", "")


## A run walked onto its first Workshop, where the Hero sells every Mythic Mod held from the
## Satchel, buys the cheapest Mod, puts it on a card it fits, takes it off again, puts Nomad's on a Forest and takes it off, duplicates a
## card and sells a Potion, an Armor and a Mod from the Satchel; opens and closes the Deckbox,
## quits and continues, sells another Mod; then on to the first encounter, won.
## K10 (milestone 29): going on past a Boss with Next Stage replays from the Run Log, the
## Stage drawn the same.
func test_next_stage_after_a_boss_replays() -> void:
	var played: Run = _go_on_past_the_boss()

	var replay: RunReplay = RunReplay.replay(_log())

	assert_eq(replay.reason, "", "The replay holds at every line.")
	assert_eq(replay.run.stage_visit.tier, 2)
	assert_eq(_state_of(replay.run), _state_of(played))


## VA6 (milestone 32): a new run won with End Run pays into the Vault, and its Run Log replays
## to the same win and pays nothing in.
func test_a_replay_of_a_won_run_pays_nothing_into_the_vault() -> void:
	var profile: String = FOLDER + "profile.json"
	RunFlow.use_storage(SAVE, LOGS, profile)
	var run: Run = Run.begin(12, ContentHeroes.urza())
	RunFlow.start(run)
	RunFlow.take_pack(0)
	RunFlow.take_pack(0)
	RunFlow.finish_editing()
	RunFlow.finish_intro()
	_win_the_stage(run)
	RunFlow.choose_end_run()
	var held: int = Profile.load_from(profile).vault()
	assert_eq(held, run.gold)
	assert_gt(held, 0)

	var replay: RunReplay = RunReplay.replay(_log())

	assert_eq(replay.reason, "", "The replay holds at every line.")
	assert_true(replay.run.is_won())
	assert_eq(replay.run.gold, run.gold)
	assert_eq(Profile.load_from(profile).vault(), held)


## K10: a log whose after_boss options were changed is caught at that line.
func test_changed_after_boss_options_are_caught_at_their_line() -> void:
	_go_on_past_the_boss()
	var lines: Array[Dictionary] = _log()
	var index: int = _first(lines, "after_boss")
	lines[index]["options"] = ["next_stage"]

	var replay: RunReplay = RunReplay.replay(lines)

	assert_eq(replay.line, index)
	assert_string_contains(replay.reason, "choices")


## Engine ADR 0130: a Run Log written while Card Definitions and Potions were .tres files, before
## they became Card Specs, still replays to the same run, each path it names in content/cards/,
## potions/, emblems/ or tokens/ read as the .card that replaced it: here the cards Mods went
## on, a basic land among them, and a Potion sold from the Satchel.
func test_a_log_written_before_card_specs_replays_to_the_same_run() -> void:
	var played: Run = _work_and_play_on()
	var lines: Array[Dictionary] = _log_before_card_specs()
	var old_paths: Array[String] = _kinds_naming_a_tres_card_definition(lines)
	assert_has(old_paths, "mod_applied", "The cards Mods went on are named by .tres paths.")
	assert_has(old_paths, "item_sold", "The Potion sold is named by its .tres path.")

	var replay: RunReplay = RunReplay.replay(lines)

	assert_eq(replay.reason, "", "The replay holds at every line.")
	assert_eq(replay.line, -1)
	assert_eq(_state_of(replay.run), _state_of(played))


## Engine ADR 0130: a Trove's offer and take logged while Potions were .tres files still replay
## to the same run, the Items offered matched to those the Trove offers now as .card files.
func test_a_trove_logged_before_card_specs_replays_to_the_same_run() -> void:
	var played: Run = _take_from_a_trove()
	var lines: Array[Dictionary] = _log_before_card_specs()
	assert_has(_kinds_naming_a_tres_card_definition(lines), "trove_taken",
		"The Trove's Items are named by .tres paths.")

	var replay: RunReplay = RunReplay.replay(lines)

	assert_eq(replay.reason, "", "The replay holds at every line.")
	assert_eq(replay.line, -1)
	assert_eq(_state_of(replay.run), _state_of(played))


## Plays Kitty Keep to its Boss, every encounter won, goes on with Next Stage and walks a
## Node into the Stage drawn.
func _go_on_past_the_boss() -> Run:
	var run: Run = Run.debug(12, load(KITTY_KEEP) as StageDefinition)
	RunFlow.start(run)
	RunFlow.finish_intro()
	_win_the_stage(run)
	RunFlow.choose_next_stage()
	RunFlow.finish_intro()
	if run.stage_visit.must_take():
		run.take_from_trove(0)
	if run.stage_visit.must_answer():
		run.answer_in_passing()
	run.move_to(run.stage_visit.choices()[0])
	RunFlow.arrive()
	return run


## Walks [param run] to its Boss, every encounter won: on the Boss's Spoils, which ask whether
## to go on.
func _win_the_stage(run: Run) -> void:
	while not run.is_stage_beaten():
		_walk_to_an_encounter(run)
		_play(run, true)
		if not run.is_stage_beaten():
			RunFlow.finish_spoils()
	assert_true(RunFlow.asks_whether_to_go_on())


## A debug run walked onto its first Trove, which offers Potions, every encounter on the way
## won; it takes the Trove's first Item and walks on a Node.
func _take_from_a_trove() -> Run:
	var run: Run = TroveWalk.a_run_with_a_trove()
	RunFlow.start(run)
	RunFlow.finish_intro()
	while run.stage_visit.node().kind != StageMap.Kind.TROVE:
		if run.stage_visit.must_play():
			_play(run, true)
			if run.last_spoils != null:
				RunFlow.finish_spoils()
			continue
		if run.stage_visit.must_answer():
			assert_eq(run.answer_in_passing(), "")
			RunFlow.finish_dilemma()
			continue
		var next: int = run.stage_visit.choices()[0]
		for id: int in run.stage_visit.choices():
			if run.stage_visit.map.leads_to(id, StageMap.Kind.TROVE):
				next = id
				break
		assert_eq(run.move_to(next), "")
		RunFlow.arrive()
		if run.store_stock() != null or run.workshop_stock() != null:
			RunFlow.leave_shop()
	assert_eq(RunFlow.take_from_trove(0), "")
	assert_eq(run.move_to(run.stage_visit.choices()[0]), "")
	RunFlow.arrive()
	return RunFlow.run


func _work_and_play_on() -> Run:
	var run: Run = Run.debug(21, load(KITTY_KEEP) as StageDefinition)
	RunFlow.start(run)
	RunFlow.finish_intro()
	_walk_to(run, StageMap.Kind.WORKSHOP)
	assert_eq(RunFlow.arrive(), RunFlow.Screen.WORKSHOP)
	# The gold to spend, from selling every Mythic Mod held, logged as the rest is.
	for mod: Mod in run.held_mods.kinds():
		if mod.rarity == Mod.Rarity.MYTHIC:
			assert_eq(run.sell_item(mod), "")
	var good: StoreGood = _cheapest_mod(run)
	assert_eq(run.buy(good), "")
	var card: DeckbuilderCard = _a_card_it_fits(run, good.mod)
	assert_true(run.held_mods.apply(good.mod, card, run.collection))
	assert_eq(run.remove_mod(card, 0), "")
	# A6 (ADR 0029, amended on 2026-12-07): a free basic land takes a Mod as the Satchel offers
	# it, among the Mod's candidates, and joins the Collection in no Deck.
	var nomads: Mod = load("res://content/mods/nomads.tres") as Mod
	var forest: DeckbuilderCard = null
	for candidate: DeckbuilderCard in run.held_mods.candidates(nomads, run.collection, run.basic_lands):
		if not run.collection.owns(candidate) and candidate.run_card.base.name == "Forest":
			forest = candidate
	assert_true(run.held_mods.apply(nomads, forest, run.collection))
	# The Forest goes in a Deck, logged, so that the Removal gives the Deck a free Forest back.
	var deck: Deck = run.deckbox.decks()[0]
	deck.card_ids.append(forest.id)
	run.deckbox.put(deck)
	assert_eq(run.remove_mod(forest, 0), "")
	assert_eq(run.duplicate_card(run.collection.cards()[0]), "")
	assert_eq(run.sell_item(run.held_potions.kinds()[0]), "")
	assert_eq(run.sell_item(run.held_armor.kinds()[0]), "")
	assert_eq(run.sell_item(run.held_mods.kinds()[0]), "")
	assert_eq(run.sell(_a_rare(run)), "")
	RunFlow.open_deckbox(RunFlow.Screen.WORKSHOP)
	RunFlow.close_deckbox()
	RunFlow.quit()
	assert_eq(RunFlow.continue_run(SavedRun.read(SAVE)), RunFlow.Screen.WORKSHOP)
	run = RunFlow.run
	assert_eq(run.sell_item(run.held_mods.kinds()[0]), "")
	RunFlow.leave_shop()
	_walk_to_an_encounter(run)
	_play(run, true)
	return RunFlow.run


## Moves [param run]'s Hero, on its Start Node, to the Node of [param kind] beside it.
func _walk_to(run: Run, kind: StageMap.Kind) -> void:
	for id: int in run.stage_visit.choices():
		if run.stage_visit.map.nodes[id].kind == kind:
			run.move_to(id)
			return


## The cheapest Mod the Workshop has not sold.
func _cheapest_mod(run: Run) -> StoreGood:
	var found: StoreGood = null
	for good: StoreGood in run.workshop_stock().goods():
		if not good.is_sold and (found == null or good.price() < found.price()):
			found = good
	return found


## The first card of the Collection [param mod] can go on.
func _a_card_it_fits(run: Run, mod: Mod) -> DeckbuilderCard:
	for card: DeckbuilderCard in run.collection.cards():
		if mod.is_applicable_to(card):
			return card
	return null


func _forest() -> MmRunCard:
	var land: MmRunCard = MmRunCard.new()
	land.base = load("res://content/cards/alpha/forest.card") as MmCardDefinition
	return land


## A run walked onto its first Store, where the Hero sells six Rare cards and buys the
## cheapest good, opens and closes the Deckbox, quits and continues, sells one more card and
## buys again if it can; then on to the first encounter, won.
func _shop_and_play_on() -> Run:
	var run: Run = Run.debug(21, load(KITTY_KEEP) as StageDefinition)
	RunFlow.start(run)
	RunFlow.finish_intro()
	for id: int in run.stage_visit.choices():
		if run.stage_visit.map.nodes[id].kind == StageMap.Kind.STORE:
			run.move_to(id)
	assert_eq(RunFlow.arrive(), RunFlow.Screen.STORE)
	for count: int in 6:
		assert_eq(run.sell(_a_rare(run)), "")
	assert_eq(run.buy(_cheapest(run)), "")
	RunFlow.open_deckbox(RunFlow.Screen.STORE)
	RunFlow.close_deckbox()
	RunFlow.quit()
	assert_eq(RunFlow.continue_run(SavedRun.read(SAVE)), RunFlow.Screen.STORE)
	run = RunFlow.run
	assert_eq(run.sell(_a_rare(run)), "")
	if _cheapest(run) != null and _cheapest(run).price() <= run.gold:
		run.buy(_cheapest(run))
	RunFlow.leave_shop()
	_walk_to_an_encounter(run)
	_play(run, true)
	return RunFlow.run


## The first Rare card in [param run]'s Collection.
func _a_rare(run: Run) -> DeckbuilderCard:
	for card: DeckbuilderCard in run.collection.cards():
		if card.run_card.base.rarity == MmCardDefinition.Rarity.RARE:
			return card
	return null


## The cheapest good the Store has not sold.
func _cheapest(run: Run) -> StoreGood:
	var found: StoreGood = null
	for good: StoreGood in run.store_stock().goods():
		if not good.is_sold and (found == null or good.price() < found.price()):
			found = good
	return found


## A run walked to its first encounter, which the Hero wins when the Villain concedes on Game
## Turn 3, with a Deck saved and made Active and the first Armor held put on on the way; then
## on to the next with the Armor taken off and put on again, quit partway and continued, and
## lost when the Hero concedes.
func _play_a_short_run() -> Run:
	var run: Run = Run.debug(21, load(KITTY_KEEP) as StageDefinition)
	RunFlow.start(run)
	RunFlow.finish_intro()
	var deck: Deck = run.deckbox.decks()[0]
	deck.basic_lands["Forest"] = deck.basic_lands.get("Forest", 0) + 1
	run.deckbox.put(deck)
	run.deckbox.set_active(deck)
	assert_false(run.held_armor.kinds().is_empty(), "A debug run holds the Armor in Content.")
	var armor: Armor = run.held_armor.kinds()[0]
	run.held_armor.put_on(armor)
	_walk_to_an_encounter(run)
	_play(run, true)
	RunFlow.finish_spoils()
	run.held_armor.take_off(armor.slot)
	run.held_armor.put_on(armor)
	_walk_to_an_encounter(run)
	RunFlow.begin_encounter()
	var request: EncounterRequest = EncounterRequest.for_run(run)
	var engine: MmEngine = MmEngine.start(request.setup())
	Scenario.play_until_game_turn(engine, 2, true)
	RunFlow.quit(EncounterPresenter.record_of(request.setup(), engine.decision_log()))
	RunFlow.continue_run(SavedRun.read(SAVE))
	_play(RunFlow.run, false)
	return RunFlow.run


## Plays the encounter the run's Hero is meeting to Game Turn 3, when [param won] has the
## Villain concede, and otherwise the Hero.
func _play(run: Run, won: bool) -> void:
	RunFlow.begin_encounter()
	var request: EncounterRequest = EncounterRequest.for_run(run)
	var setup: MmEncounterSetup = request.setup()
	var engine: MmEngine = MmEngine.start(setup)
	Scenario.play_until_game_turn(engine, 3, true)
	engine.concede(engine.villain() if won else engine.hero())
	RunFlow.finish_encounter(won, EncounterPresenter.record_of(setup, engine.decision_log()))


func _walk_to_an_encounter(run: Run) -> void:
	while not run.stage_visit.must_play():
		if run.stage_visit.must_take():
			run.take_from_trove(0)
		if run.stage_visit.must_answer():
			run.answer_in_passing()
		run.move_to(run.stage_visit.choices()[0])
		RunFlow.arrive()


func _log() -> Array[Dictionary]:
	var files: PackedStringArray = DirAccess.get_files_at(LOGS)
	assert_eq(files.size(), 1)
	return RunLog.read(LOGS + files[0])


## The run's Run Log as a build before engine ADR 0130 wrote it, written to a file of its own
## and read back: every path it names of a Card Definition in content/cards/, potions/,
## emblems/ or tokens/ the .tres file that Card Definition was then.
func _log_before_card_specs() -> Array[Dictionary]:
	var files: PackedStringArray = DirAccess.get_files_at(LOGS)
	assert_eq(files.size(), 1)
	var card_spec_path: RegEx = RegEx.create_from_string(
		"(\"res://content/(?:cards|potions|emblems|tokens)/[^\"]*)\\.%s\"" % CardSpecLoader.EXTENSION)
	var old_log: String = FOLDER + "before_card_specs" + RunLog.EXTENSION
	var file: FileAccess = FileAccess.open(old_log, FileAccess.WRITE)
	file.store_string(card_spec_path.sub(FileAccess.get_file_as_string(LOGS + files[0]), "$1.tres\"", true))
	file.close()
	return RunLog.read(old_log)


## The kinds of [param lines] that name a Card Definition in content/cards/, potions/, emblems/
## or tokens/ by a .tres path, one for each such line.
func _kinds_naming_a_tres_card_definition(lines: Array[Dictionary]) -> Array[String]:
	var tres_path: RegEx = RegEx.create_from_string(
		"\"res://content/(?:cards|potions|emblems|tokens)/[^\"]*\\.tres\"")
	var kinds: Array[String] = []
	for line: Dictionary in lines:
		if tres_path.search(JSON.stringify(line)) != null:
			kinds.append(str(line["kind"]))
	return kinds


func _first(lines: Array[Dictionary], kind: String) -> int:
	for index: int in lines.size():
		if lines[index]["kind"] == kind:
			return index
	return -1


## Everything [param run] holds but where its log is written.
func _state_of(run: Run) -> Dictionary:
	var data: Dictionary = run.to_data()
	data.erase("run_log")
	return data
