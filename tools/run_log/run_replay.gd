class_name RunReplay
extends RefCounted
## Replays a Run Log (milestone 21, ADR 0074): the run begun as its log says, then every line
## done again through RunFlow and the Run, each checked against what the log says came of it.
## An encounter is replayed from its answers, the Villain's among them, so the AI never runs.
## A Continue takes the run up from the last snapshot the replay itself took, as the game
## took it up from the last one it saved. The first line that does not hold stops the replay
## and is named, with why.

## The line that did not hold, counting the first as 0, or -1 when every line held.
var line: int = -1
## Why it did not hold, or "".
var reason: String = ""
## The run as the replay left it.
var run: Run = null

var _screen: RunFlow.Screen = RunFlow.Screen.NONE
var _request: EncounterRequest = null
var _answers: Array = []
var _dilemmas: Array[Dilemma] = []


## The replay of the Run Log whose [param lines] are given, in order, its Chaos Nodes drawing
## from [param dilemmas], or from Content's when none are given, as the game's do.
static func replay(lines: Array[Dictionary], dilemmas: Array[Dilemma] = []) -> RunReplay:
	var made: RunReplay = RunReplay.new()
	RunFlow.clear()
	RunFlow.use_storage("", "")
	RunFlow.remembers_saves = true
	made._dilemmas = dilemmas
	made._play(lines)
	RunFlow.remembers_saves = false
	if made.run == null:
		made.run = RunFlow.run
	RunFlow.clear()
	return made


func _play(lines: Array[Dictionary]) -> void:
	if lines.size() < 2 or lines[0].get("kind") != "run_log" or lines[1].get("kind") != "run_started":
		_stop(0, "A Run Log begins with its run_log and run_started lines.")
		return
	if int(lines[0].get("format", -1)) != RunLog.FORMAT:
		_stop(0, "The log is of format %s; this build replays format %d." % [lines[0].get("format"), RunLog.FORMAT])
		return
	var begun: Dictionary = lines[1]
	var hero_path: String = str(begun.get("hero", ""))
	if not ResourceLoader.exists(SavedRun.current_path(hero_path)) or not SavedRun.content_at(hero_path) is NamedHero:
		_stop(1, "There is no Named Hero at \"%s\"." % hero_path)
		return
	var begun_run: Run = null
	match str(begun.get("how")):
		"new":
			begun_run = Run.begin(int(lines[0]["run_seed"]), SavedRun.content_at(hero_path) as NamedHero)
		"debug":
			var stage_path: String = str(begun.get("stage", ""))
			var stage: StageDefinition = SavedRun.content_at(stage_path) as StageDefinition if stage_path != "" else null
			begun_run = Run.debug(int(lines[0]["run_seed"]), stage, int(begun.get("tier", Run.FIRST_TIER)))
		_:
			_stop(1, "A run begun as \"%s\" cannot be replayed." % begun.get("how"))
			return
	if not _dilemmas.is_empty():
		begun_run.dilemmas = _dilemmas
	_screen = RunFlow.start(begun_run)
	for index: int in range(2, lines.size()):
		var refusal: String = _replay_line(lines[index])
		if refusal != "":
			_stop(index, refusal)
			return


## Does again what [param logged] records, and says why it does not hold, or "".
func _replay_line(logged: Dictionary) -> String:
	var playing: Run = RunFlow.run
	match str(logged.get("kind")):
		"node_chosen":
			var moved: String = _go_to(RunFlow.Screen.STAGE_MAP)
			if moved != "":
				return moved
			var options: Array[int] = _ints(logged["options"])
			if options != playing.stage_visit.choices():
				return "The Nodes to choose from were %s, not %s." % [playing.stage_visit.choices(), options]
			var refusal: String = playing.move_to(int(logged["node"]))
			if refusal != "":
				return refusal
			var arrived: RunFlow.Screen = RunFlow.arrive()
			_screen = RunFlow.Screen.STAGE_MAP if arrived == RunFlow.Screen.NONE else arrived
		"pack_taken":
			return _take_pack(playing, logged)
		"deck_saved":
			return _save_deck(playing, logged)
		"deck_duplicated", "deck_deleted", "active_deck":
			var deck: Deck = _deck(playing, logged)
			if deck == null:
				return "There is no Deck %s." % logged.get("deck")
			match str(logged["kind"]):
				"deck_duplicated":
					playing.deckbox.duplicate_deck(deck)
				"deck_deleted":
					playing.deckbox.delete(deck)
				_:
					playing.deckbox.set_active(deck)
		"mod_applied":
			return _apply_mod(playing, logged)
		"armor_put_on":
			if not playing.held_armor.put_on(SavedRun.content_at(str(logged["armor"])) as Armor):
				return "%s is not held, so it cannot be put on." % logged["armor"]
		"armor_taken_off":
			var worn: Armor = playing.held_armor.worn_in(Armor.Slot.get(str(logged["slot"]), -1) as Armor.Slot)
			if worn == null or worn.resource_path != str(logged["armor"]):
				return "%s was not Worn in the %s slot." % [logged["armor"], logged["slot"]]
			playing.held_armor.take_off(worn.slot)
		"store_bought":
			return _buy(playing, logged)
		"card_sold":
			return _sell(playing, logged)
		"workshop_bought":
			return _buy(playing, logged)
		"mod_removed":
			return _remove_mod(playing, logged)
		"card_duplicated":
			return _duplicate(playing, logged)
		"item_sold":
			return _sell_item(playing, logged)
		"trove_taken":
			return _take_from_trove(playing, logged)
		"dilemma_chosen":
			return _choose(playing, logged)
		"encounter_started":
			return _start_encounter(playing, logged)
		"answer":
			_answers.append(_whole(logged["answer"]))
		"encounter_ended":
			return _end_encounter(logged)
		"encounter_quit":
			_request = null
			_answers.clear()
		"quit":
			var where: String = str(logged.get("screen", ""))
			if where != "ENCOUNTER":
				var moved: String = _go_to(RunFlow.Screen.get(where, RunFlow.Screen.NONE) as RunFlow.Screen)
				if moved != "":
					return moved
			RunFlow.quit()
			_screen = RunFlow.Screen.MENU
		"continued":
			_screen = RunFlow.continue_run(RunFlow.last_save())
			if RunFlow.Screen.keys()[_screen] != str(logged.get("screen")):
				return "The run was taken up on %s, not %s." % [RunFlow.Screen.keys()[_screen], logged.get("screen")]
		"after_boss":
			return _answer_after_boss(logged)
		"run_ended":
			return _end_run(str(logged.get("how")))
		_:
			return "There is no kind of line called \"%s\"." % logged.get("kind")
	return ""


## Moves on through the Screens that lead only one way until the run is on [param wanted],
## as the player did by pressing their one button. Says why not, or "".
func _go_to(wanted: RunFlow.Screen) -> String:
	for step: int in 8:
		if _screen == wanted:
			return ""
		match _screen:
			RunFlow.Screen.SPOILS when not RunFlow.asks_whether_to_go_on():
				_screen = RunFlow.finish_spoils()
			RunFlow.Screen.DECKBUILDER:
				_screen = RunFlow.finish_editing()
			RunFlow.Screen.STAGE_INTRO:
				_screen = RunFlow.finish_intro()
			RunFlow.Screen.DECKBOX when RunFlow.villain == null:
				_screen = RunFlow.close_deckbox()
			RunFlow.Screen.STAGE_MAP when wanted == RunFlow.Screen.DECKBOX:
				_screen = RunFlow.open_deckbox()
			RunFlow.Screen.STAGE_MAP when wanted == RunFlow.Screen.STORE and RunFlow.run.store_stock() != null:
				_screen = RunFlow.open_shop()
			RunFlow.Screen.STAGE_MAP when wanted == RunFlow.Screen.WORKSHOP and RunFlow.run.workshop_stock() != null:
				_screen = RunFlow.open_shop()
			RunFlow.Screen.STORE, RunFlow.Screen.WORKSHOP when wanted == RunFlow.Screen.DECKBOX:
				_screen = RunFlow.open_deckbox(_screen)
			RunFlow.Screen.STORE, RunFlow.Screen.WORKSHOP:
				_screen = RunFlow.leave_shop()
			RunFlow.Screen.CHAOS when wanted == RunFlow.Screen.DECKBOX and RunFlow.run.stage_visit.must_answer():
				_screen = RunFlow.open_deckbox(RunFlow.Screen.CHAOS)
			RunFlow.Screen.CHAOS when not RunFlow.run.stage_visit.must_answer():
				_screen = RunFlow.finish_dilemma()
			_:
				break
	return "The run was on %s, which does not lead to %s." % [
		RunFlow.Screen.keys()[_screen], RunFlow.Screen.keys()[wanted]]


## Moves on to the shop [param playing]'s Hero stands on, a Workshop or else a Store, where a
## card or an Item is sold. Says why not, or "".
func _go_to_shop(playing: Run) -> String:
	return _go_to(RunFlow.Screen.WORKSHOP if playing.workshop_stock() != null else RunFlow.Screen.STORE)


## Takes the Pack at the place in the offer on Choose your Packs that [param logged] names,
## which must be offered among the same three, in the same order (game ADR 0124). After the
## second the deckbuilder is open on the first Deck, as it was.
func _take_pack(playing: Run, logged: Dictionary) -> String:
	var moved: String = _go_to(RunFlow.Screen.CHOOSE_PACKS)
	if moved != "":
		return moved
	if not playing.is_choosing_packs():
		return "There were no Packs to take."
	var offered: Array[String] = SavedRun.paths_of(playing.pack_offers.offer())
	var logged_offered: Array[String] = []
	logged_offered.assign(logged.get("offered", []))
	if offered != logged_offered:
		return "The Packs offered were %s, not %s." % [offered, logged_offered]
	var index: int = int(logged["pack"])
	if index < 0 or index >= offered.size() or offered[index] != str(logged["path"]):
		return "The Pack taken was not %s." % logged["path"]
	var screen: RunFlow.Screen = RunFlow.take_pack(index)
	_screen = RunFlow.Screen.CHOOSE_PACKS if screen == RunFlow.Screen.NONE else screen
	return ""


func _save_deck(playing: Run, logged: Dictionary) -> String:
	var index: int = int(logged["deck"])
	var decks: Array[Deck] = playing.deckbox.decks()
	var deck: Deck = Deck.new() if index == -1 or index == decks.size() else _deck(playing, logged)
	if deck == null:
		return "There is no Deck %d." % index
	deck.name = str(logged["name"])
	deck.card_ids = _ints(logged["card_ids"])
	deck.basic_lands.clear()
	var lands: Dictionary = logged["basic_lands"]
	for land: String in lands:
		deck.basic_lands[land] = int(lands[land])
	playing.deckbox.put(deck)
	return ""


func _deck(playing: Run, logged: Dictionary) -> Deck:
	var index: int = int(logged.get("deck", -1))
	var decks: Array[Deck] = playing.deckbox.decks()
	return decks[index] if index >= 0 and index < decks.size() else null


func _apply_mod(playing: Run, logged: Dictionary) -> String:
	var id: int = int(logged["card"])
	var card: DeckbuilderCard = playing.collection.card(id)
	if card == null:
		# A basic land takes its identity with its first Mod (A558).
		var land: MmRunCard = MmRunCard.new()
		land.base = SavedRun.content_at(str(logged["base"])) as MmCardDefinition
		card = DeckbuilderCard.new(0, land)
	if not playing.held_mods.apply(SavedRun.content_at(str(logged["mod"])) as Mod, card, playing.collection):
		return "The Mod could not be applied."
	if card.id != id:
		return "The card the Mod went on became %d, not %d." % [card.id, id]
	return ""


## Buys the good at the place in the Store's stock, or the Workshop's, that [param logged]
## names, which must be the good it names at the price it says (milestones 24 and 25).
func _buy(playing: Run, logged: Dictionary) -> String:
	var at_workshop: bool = str(logged["kind"]) == "workshop_bought"
	var moved: String = _go_to(RunFlow.Screen.WORKSHOP if at_workshop else RunFlow.Screen.STORE)
	if moved != "":
		return moved
	var goods: Array[StoreGood] = playing.workshop_stock().goods() if at_workshop else playing.store_stock().goods()
	var place: int = int(logged["good"])
	if place < 0 or place >= goods.size():
		return "The shop has no good %d." % place
	var good: StoreGood = goods[place]
	if good.name() != str(logged["name"]):
		return "Good %d is %s, not %s." % [place, good.name(), logged["name"]]
	if good.price() != int(logged["price"]):
		return "%s's price is %d, not %s." % [good.name(), good.price(), logged["price"]]
	return playing.buy(good)


## Sells the card [param logged] names, which must be the card it names, at the shop the Hero
## stands on, for the price it says (milestone 24; at a Workshop too since the change after
## milestone 29).
func _sell(playing: Run, logged: Dictionary) -> String:
	var moved: String = _go_to_shop(playing)
	if moved != "":
		return moved
	var card: DeckbuilderCard = playing.collection.card(int(logged["card"]))
	if card == null:
		return "The Collection holds no card %s." % logged["card"]
	if card.card_name() != str(logged["name"]):
		return "Card %s is %s, not %s." % [logged["card"], card.card_name(), logged["name"]]
	if Prices.sale_of_card(card) != int(logged["price"]):
		return "%s sells for the price of %d, not %s." % [card.card_name(), Prices.sale_of_card(card), logged["price"]]
	return playing.sell(card)


## Takes off the Mod or Hex in the Mod Slot of the card [param logged] names, which must be
## the card it names with what it says in that slot, for the price it says (milestone 25).
func _remove_mod(playing: Run, logged: Dictionary) -> String:
	var moved: String = _go_to(RunFlow.Screen.WORKSHOP)
	if moved != "":
		return moved
	var card: DeckbuilderCard = playing.collection.card(int(logged["card"]))
	if card == null:
		return "The Collection holds no card %s." % logged["card"]
	if card.card_name() != str(logged["name"]):
		return "Card %s is %s, not %s." % [logged["card"], card.card_name(), logged["name"]]
	var slot: int = int(logged["slot"])
	if slot < 0 or slot >= card.mods.size() or card.mods[slot].resource_path != str(logged["mod"]):
		return "%s has no %s in Mod Slot %d." % [card.card_name(), logged["mod"], slot]
	if Prices.REMOVAL != int(logged["price"]):
		return "A Removal costs %d, not %s." % [Prices.REMOVAL, logged["price"]]
	return playing.remove_mod(card, slot)


## Duplicates the card [param logged] names, which must be the card it names, for the price it
## says, the copy taking the identity it says (milestone 25).
func _duplicate(playing: Run, logged: Dictionary) -> String:
	var moved: String = _go_to(RunFlow.Screen.WORKSHOP)
	if moved != "":
		return moved
	var card: DeckbuilderCard = playing.collection.card(int(logged["card"]))
	if card == null:
		return "The Collection holds no card %s." % logged["card"]
	if card.card_name() != str(logged["name"]):
		return "Card %s is %s, not %s." % [logged["card"], card.card_name(), logged["name"]]
	if Prices.of_card(card) != int(logged["price"]):
		return "Duplicating %s costs %d, not %s." % [card.card_name(), Prices.of_card(card), logged["price"]]
	if playing.collection.next_id() != int(logged["copy"]):
		return "The copy would be card %d, not %s." % [playing.collection.next_id(), logged["copy"]]
	return playing.duplicate_card(card)


## Sells from the Satchel the Item [param logged] names, at the shop the Hero stands on, for the
## price it says (milestone 25).
func _sell_item(playing: Run, logged: Dictionary) -> String:
	var moved: String = _go_to_shop(playing)
	if moved != "":
		return moved
	var item: Resource = SavedRun.content_at(str(logged["item"]))
	if item == null:
		return "There is no Item %s." % logged["item"]
	if Prices.sale_of_item(item) != int(logged["price"]):
		return "%s sells for %d, not %s." % [logged["item"], Prices.sale_of_item(item), logged["price"]]
	return playing.sell_item(item)


## Takes from the Trove the Hero stands on the Item [param logged] names, which must be offered
## among the same Items in the same order, and put on or not as it says (milestone 26).
func _take_from_trove(playing: Run, logged: Dictionary) -> String:
	var moved: String = _go_to(RunFlow.Screen.STAGE_MAP)
	if moved != "":
		return moved
	if playing.trove_offer() == null:
		return "There is no Trove offering Items where the Hero stands."
	var items: Array[Resource] = playing.trove_offer().items()
	var offered: Array[String] = SavedRun.paths_of(items)
	var said: Array[String] = []
	for path: Variant in logged.get("offered", []):
		said.append(SavedRun.current_path(str(path)))
	if offered != said:
		return "The Trove offered %s, not %s." % [offered, said]
	var index: int = int(logged["item"])
	if index < 0 or index >= items.size() or offered[index] != SavedRun.current_path(str(logged["path"])):
		return "The Trove's Item %d is not %s." % [index, logged["path"]]
	var item: Resource = items[index]
	var puts_on: bool = item is Armor and playing.held_armor.worn_in((item as Armor).slot) == null
	if puts_on != bool(logged.get("put_on", false)):
		return "%s would %sbe put on." % [logged["path"], "" if puts_on else "not "]
	return RunFlow.take_from_trove(index)


## Makes the Choice [param logged] names at the Chaos Node the Hero stands on (milestone 27),
## whose Dilemma must be the one logged, with the same Choices on, falling as logged, with the
## card logged as picked.
func _choose(playing: Run, logged: Dictionary) -> String:
	var moved: String = _go_to(RunFlow.Screen.CHAOS)
	if moved != "":
		return moved
	var visit: ChaosVisit = playing.chaos_visit()
	if visit == null or not visit.is_unanswered():
		return "There is no Dilemma to answer where the Hero stands."
	if SavedRun.path_of(visit.dilemma) != str(logged["dilemma"]):
		return "The Dilemma drawn was %s, not %s." % [SavedRun.path_of(visit.dilemma), logged["dilemma"]]
	var options: Array = []
	for index: int in visit.dilemma.choices.size():
		options.append(playing.is_choice_on(visit.dilemma, index))
	if str(options) != str(logged["options"]):
		return "The Choices that could be taken were %s, not %s." % [options, logged["options"]]
	var index: int = int(logged["choice"])
	if index < 0 or index >= visit.falls.size() or visit.falls[index] != int(logged["fall"]):
		return "Choice %d fell otherwise than as fall %s." % [index, logged["fall"]]
	var picked_id: int = int(logged.get("picked", -1))
	var picked: DeckbuilderCard = playing.collection.card(picked_id) if picked_id != -1 else null
	if picked_id != -1 and picked == null:
		return "The Collection holds no card %d to pick." % picked_id
	return RunFlow.choose(index, picked)


func _start_encounter(playing: Run, logged: Dictionary) -> String:
	if not playing.stage_visit.must_play():
		return "There is no encounter to begin here."
	var villain: String = playing.stage_visit.meeting.resource_path
	if villain != str(logged["villain"]):
		return "The Villain met was %s, not %s." % [villain, logged["villain"]]
	RunFlow.begin_encounter()
	_request = EncounterRequest.for_run(playing)
	_answers.clear()
	if _request.encounter_seed != int(logged["encounter_seed"]):
		return "The Encounter Seed was %d, not %s." % [_request.encounter_seed, logged["encounter_seed"]]
	return ""


func _end_encounter(logged: Dictionary) -> String:
	if _request == null:
		return "No encounter had begun."
	var record: Dictionary = EncounterPresenter.record_of(_request.setup(), _answers)
	for answer: Dictionary in record["answers"]:
		if answer.has("refused"):
			return "An answer was refused: %s" % answer["refused"]
	for key: String in ["winner", "turns", "hero_life", "villain_life", "potions_used"]:
		if str(record[key]) != str(_whole(logged.get(key))):
			return "The encounter ended with %s %s, not %s." % [key, record[key], logged.get(key)]
	_request = null
	_screen = RunFlow.finish_encounter(bool(logged["won"]), {"potions_used": record["potions_used"]})
	return ""


## Answers the Spoils' question whether to go on as [param logged] says (milestone 29), which
## must be asked there, with the options it names.
func _answer_after_boss(logged: Dictionary) -> String:
	if _screen != RunFlow.Screen.SPOILS or not RunFlow.asks_whether_to_go_on():
		return "The run did not ask whether to go on."
	var options: Array[String] = []
	for option: Variant in logged.get("options", []):
		options.append(str(option))
	if options != RunFlow.AFTER_BOSS_OPTIONS:
		return "The choices were %s, not %s." % [RunFlow.AFTER_BOSS_OPTIONS, options]
	match str(logged.get("choice")):
		RunFlow.NEXT_STAGE:
			_screen = RunFlow.choose_next_stage()
		RunFlow.END_RUN:
			_screen = RunFlow.choose_end_run()
		_:
			return "There is no choice called \"%s\"." % logged.get("choice")
	return ""


func _end_run(how: String) -> String:
	match how:
		"abandoned":
			run = RunFlow.run
			RunFlow.abandon()
		"won":
			var moved: String = _go_to(RunFlow.Screen.RUN_WON)
			if moved != "":
				return moved
		"lost":
			if _screen != RunFlow.Screen.RUN_LOST:
				return "The run had not been lost."
	return ""


func _stop(at: int, why: String) -> void:
	line = at
	reason = why
	run = RunFlow.run


static func _ints(values: Array) -> Array[int]:
	var found: Array[int] = []
	for value: Variant in values:
		found.append(int(value))
	return found


## [param value] with every number made whole again: JSON reads each back as a float, and an
## answer is whole numbers and lists of them (ADR 0010).
static func _whole(value: Variant) -> Variant:
	if typeof(value) == TYPE_FLOAT:
		return int(value)
	if typeof(value) == TYPE_ARRAY:
		var made: Array = []
		for entry: Variant in value:
			made.append(_whole(entry))
		return made
	return value
