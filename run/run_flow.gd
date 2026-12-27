class_name RunFlow
extends RefCounted
## Where a run goes between screens (milestones 16 and 17), kept here because a scene is made
## afresh each time it is opened. A run Begin Run began opens on Choose your Packs, where it is
## first saved (game ADR 0124); after the second Pack is taken the deckbuilder opens on the
## first Deck, the run saved on the first Stage Intro, which the deckbuilder's Exit goes on to
## (ADR 0037 amended). A debug run opens on the Stage Intro. Either goes on from there to the
## Stage Map. Arriving at an encounter there opens
## the Deckbox against its Villain, with Start; after a won encounter the Spoils screen
## (milestone 18) and then the Stage Map open, after a lost one the Stage Map at once, or
## the Deckbox against the Boss after losing to it. A beaten Boss's Spoils lead to the next
## Tier's Stage Intro, and the fifth Boss's to Run Won and then the main menu; losing the
## last Heart, at any Tier, leads to Run Lost and then the main menu (milestone 19). When the
## next Tier has no Ready Stage left, the Spoils' Continue asks instead: Next Stage opens the
## Stage Intro of one drawn among every Ready Stage, and End Run opens Run Won (milestone 29,
## ADR 0116). No run leads to the Credits, which only the main menu opens. Arriving at a Store opens the Store, and at a Workshop the Workshop, whose
## Leave returns to the Stage Map, and a click on its Node there opens it again until the Hero
## moves on (milestones 24 and 25). Arriving at a Trove stays on the Stage Map, which opens the
## Trove's window over itself until an Item is taken (milestone 26). Arriving at a Chaos Node
## that holds a Dilemma opens its scene, where a Choice is made and its one button returns to
## the Stage Map, or after a Choice that fights a Unique Villain opens the Deckbox against it
## (milestone 27); the Deckbox opened from the scene, where the Dilemma allows it, closes back
## to it.
##
## The run is saved as a snapshot each time one of its screens opens, never during an
## encounter, and Continue opens the Screen it was saved on (milestone 21, ADR 0074). An
## encounter quit starts over on Continue, dealt from the same Encounter Seed, since the
## snapshot was taken before the seed was drawn. Winning, losing or abandoning the run deletes
## the save and ends its Run Log, which is then handed to run_ended to be shared. A won run
## first pays the gold it still holds into the Vault (milestone 32, game ADR 0133).

## The screens a run moves between. RunFlow says which comes next and never which scene it
## is: only the GUI knows that, so the run knows nothing of the scene tree. NONE means
## staying where the Hero is.
enum Screen {
	NONE, MENU, DECKBOX, DECKBUILDER, STAGE_INTRO, STAGE_MAP, SPOILS, RUN_WON, RUN_LOST, CREDITS, STORE, WORKSHOP,
	CHAOS, CHOOSE_PACKS,
}

## The Run Log's words for the answers to whether to go on after a Boss (milestone 29).
const NEXT_STAGE: String = "next_stage"
const END_RUN: String = "end_run"
const AFTER_BOSS_OPTIONS: Array[String] = [NEXT_STAGE, END_RUN]

static var run: Run = null
## The Villain the Deckbox shows before an encounter, or null when it is opened to close.
static var villain: Villain = null
## Whether the deckbuilder is open from the Deckbox, and on which Deck (null for a new one).
static var is_editing: bool = false
static var deck_to_edit: Deck = null
## Where the Deckbox's Close goes.
static var back_from_deckbox: Screen = Screen.MENU
## Where the deckbuilder's Exit goes: the Deckbox it was opened from, or the first Stage Intro
## after Choose your Packs.
static var _after_editing: Screen = Screen.DECKBOX
## Where the run is saved, or "" to keep its snapshot in memory alone, as tests and the
## command line's debug runs do. use_storage() sets it.
static var save_path: String = ""
## Where Run Logs are written, or "" to keep a run's in memory alone.
static var log_folder: String = ""
## Where the Profile is kept, which a won run pays its gold into, or "" for none: nothing is
## then read or paid, as in tests, a replay of a Run Log and the command line's runs.
static var profile_path: String = ""
## What the Vault holds now that the run just won has paid in, for Run Won to say, or 0 when it
## paid nothing: it held no gold, it is a debug run, or the payment could not be written.
static var vault_after_win: int = 0
## Called with the Run Log's path when a run ends, to share it; nothing when it is empty.
static var run_ended: Callable = Callable()
## Whether a run with no file to save to keeps its last snapshot in memory, as a replay of a
## Run Log does to take a run up again where a Continue did. Off, such a run saves nothing.
static var remembers_saves: bool = false

## The Screen the run is on, as RunFlow last said, and whether an encounter is being played.
static var _screen: Screen = Screen.NONE
static var _is_in_encounter: bool = false
## The last snapshot, as plain data.
static var _last_save: Dictionary = {}


## Saves runs to [param path] and writes their Run Logs into [param folder]; "" keeps either
## in memory alone. Won runs pay into the Profile at [param profile], or with "" nowhere.
static func use_storage(path: String, folder: String, profile: String = "") -> void:
	save_path = path
	log_folder = folder
	profile_path = profile


## Forgets the run in hand. Where runs are saved, and what is saved there, stay.
static func clear() -> void:
	run = null
	villain = null
	is_editing = false
	deck_to_edit = null
	back_from_deckbox = Screen.MENU
	_after_editing = Screen.DECKBOX
	vault_after_win = 0
	_screen = Screen.NONE
	_is_in_encounter = false


## Begins [param new_run], in place of any run saved, with a Run Log of its own, and says
## which Screen opens, where the run is first saved: Choose your Packs for a run that takes
## Packs (game ADR 0124), and otherwise, a debug run, the Stage Intro.
static func start(new_run: Run) -> Screen:
	clear()
	SavedRun.delete(save_path)
	_last_save = {}
	run = new_run
	run.use_log(RunLog.begin(log_folder, run.run_seed))
	run.run_log.record("run_started", run.beginning)
	back_from_deckbox = Screen.STAGE_MAP
	return _saved_on(Screen.CHOOSE_PACKS if run.is_choosing_packs() else Screen.STAGE_INTRO)


## Takes the Pack at [param index] in the offer on Choose your Packs (Run.take_pack()) and says
## which Screen opens: NONE after the first, Choose your Packs staying for the second offer,
## saved there; after the second the deckbuilder on the first Deck, the run saved on the first
## Stage Intro, which the deckbuilder's Exit goes on to (ADR 0037 amended, CP12). A Pack that
## cannot be taken changes and saves nothing, and opens NONE.
static func take_pack(index: int) -> Screen:
	if run.take_pack(index) != "":
		return Screen.NONE
	if run.is_choosing_packs():
		_saved_on(Screen.CHOOSE_PACKS)
		return Screen.NONE
	_saved_on(Screen.STAGE_INTRO)
	is_editing = true
	deck_to_edit = run.deckbox.active()
	_after_editing = Screen.STAGE_INTRO
	return Screen.DECKBUILDER


## Takes up the run saved as [param data], which is of this build's format
## (SavedRun.is_current()), writing on in its Run Log, and says which Screen opens: the one it
## was saved on, the Deckbox against the Villain being met if that was the Deckbox.
static func continue_run(data: Dictionary) -> Screen:
	clear()
	var saved: SavedRun = SavedRun.from_data(data)
	run = saved.run
	var log_path: String = Run.log_path_of(data["run"])
	run.use_log(RunLog.new(log_path if log_folder != "" else ""))
	back_from_deckbox = saved.back_from_deckbox
	if saved.screen == Screen.DECKBOX and run.stage_visit != null and run.stage_visit.must_play():
		villain = run.stage_visit.meeting
	run.run_log.record("continued", {"screen": Screen.keys()[saved.screen]})
	_last_save = data
	_screen = saved.screen
	return saved.screen


## The last snapshot taken, as plain data, or an empty Dictionary before any.
static func last_save() -> Dictionary:
	return _last_save


## The Stage Intro is over; says which Screen opens: the Stage Map, which the Deckbox's
## Close now leads back to.
static func finish_intro() -> Screen:
	back_from_deckbox = Screen.STAGE_MAP
	return _saved_on(Screen.STAGE_MAP)


## The Deckbox opened from the Stage Map's Run Bar, with Close, or from [param from], the
## Store or the Workshop, whose Close then leads back there.
static func open_deckbox(from: Screen = Screen.STAGE_MAP) -> Screen:
	villain = null
	back_from_deckbox = from
	return _saved_on(Screen.DECKBOX)


## The Deckbox's Close; says which Screen opens: back_from_deckbox.
static func close_deckbox() -> Screen:
	return _saved_on(back_from_deckbox)


## The Hero has arrived at a Node; says which Screen opens: the Deckbox against its
## Villain if it is an encounter, the Store or the Workshop if it is one, a Chaos Node's scene
## if it holds a Dilemma, or NONE to stay on the Stage Map, which opens a Trove's window over
## itself.
static func arrive() -> Screen:
	if run.stage_visit.must_play():
		villain = run.stage_visit.meeting
		return _saved_on(Screen.DECKBOX)
	if _shop() != Screen.NONE:
		return _saved_on(_shop())
	if run.stage_visit.must_answer():
		back_from_deckbox = Screen.CHAOS
		return _saved_on(Screen.CHAOS)
	_saved_on(Screen.STAGE_MAP)
	return Screen.NONE


## A click on the Node the Hero stands on; says which Screen opens: the Store or the Workshop,
## as it was left, if they stand on one, or NONE.
static func open_shop() -> Screen:
	if _shop() == Screen.NONE:
		return Screen.NONE
	return _saved_on(_shop())


## The Store's or the Workshop's Leave; says which Screen opens: the Stage Map, which the
## Deckbox's Close now leads back to.
static func leave_shop() -> Screen:
	back_from_deckbox = Screen.STAGE_MAP
	return _saved_on(Screen.STAGE_MAP)


## Takes the Item at [param index] from the Trove the Hero stands on (Run.take_from_trove()),
## and saves the run on the Stage Map, which the Trove's window lies over and closes to
## (milestone 26). Says why not, changing and saving nothing.
static func take_from_trove(index: int) -> String:
	var refusal: String = run.take_from_trove(index)
	if refusal == "":
		_saved_on(Screen.STAGE_MAP)
	return refusal


## Makes the Choice at [param index] of the Dilemma the Hero stands on, with [param picked],
## the card picked when it needs one (Run.choose()), and saves the run on its scene, which now
## tells what happened (milestone 27). Says why not, changing and saving nothing.
static func choose(index: int, picked: DeckbuilderCard = null) -> String:
	var refusal: String = run.choose(index, picked)
	if refusal == "":
		_saved_on(Screen.CHAOS)
	return refusal


## The one button under what happened at a Chaos Node; says which Screen opens: the Deckbox
## against the Unique Villain a Choice fights, with Start, or the Stage Map, the Chaos Node
## passed, which the Deckbox's Close now leads back to.
static func finish_dilemma() -> Screen:
	if run.stage_visit.must_play():
		villain = run.stage_visit.meeting
		back_from_deckbox = Screen.STAGE_MAP
		return _saved_on(Screen.DECKBOX)
	back_from_deckbox = Screen.STAGE_MAP
	return _saved_on(Screen.STAGE_MAP)


## The Deckbox's Start: the encounter begins. Nothing is saved until it ends.
static func begin_encounter() -> void:
	_is_in_encounter = true


## Whether an encounter of the run is being played.
static func is_in_encounter() -> bool:
	return _is_in_encounter


## Counts the encounter's end and says which Screen opens next: Run Lost once the last
## Heart is gone, the run kept for it to show. [param record] is what the encounter logs: its
## answers, each with its words, then who won, the turns played, both players' life and the
## Hero's Potions used, by their places in the setup, which are used up, won or lost.
static func finish_encounter(won: bool, record: Dictionary = {}) -> Screen:
	_is_in_encounter = false
	var potions_used: Array = record.get("potions_used", [])
	if run.run_log != null:
		_log_answers(record)
		run.run_log.record("encounter_ended", {
			"won": won, "winner": record.get("winner", ""), "turns": record.get("turns", 0),
			"hero_life": record.get("hero_life", 0), "villain_life": record.get("villain_life", 0),
			"potions_used": potions_used,
		})
	run.held_potions.use_up(potions_used)
	run.record_encounter(won)
	villain = null
	if run.is_lost():
		_end("lost")
		return Screen.RUN_LOST
	if run.stage_visit.must_play():
		villain = run.stage_visit.meeting
		return _saved_on(Screen.DECKBOX)
	if run.last_spoils != null:
		return _saved_on(Screen.SPOILS)
	return _saved_on(Screen.STAGE_MAP)


## The Spoils screen is closed; says which Screen opens: Run Won after the fifth Boss, the
## next Tier's Stage Intro after any other Boss, its Stage entered, and otherwise the Stage
## Map.
static func finish_spoils() -> Screen:
	if run.is_won():
		_win()
		return Screen.RUN_WON
	if run.is_stage_beaten():
		run.enter_next_stage()
		return _saved_on(Screen.STAGE_INTRO)
	return _saved_on(Screen.STAGE_MAP)


## The Pause Menu's Quit to main menu, in a run: the run stays saved and the main menu opens.
## Away from an encounter it is saved where it was left first. An encounter is left unsaved,
## to start over on Continue, and [param record] logs its answers so far.
static func quit(record: Dictionary = {}) -> Screen:
	if run != null:
		var where: String = "ENCOUNTER" if _is_in_encounter else Screen.keys()[_screen]
		if _is_in_encounter:
			_log_answers(record)
			_log("encounter_quit")
		elif _screen != Screen.NONE:
			_saved_on(_screen)
		_log("quit", {"screen": where})
	clear()
	return Screen.MENU


## The Pause Menu's Abandon Run, once confirmed: the run ends as abandoned, its save is
## deleted, and the main menu opens. [param record] logs the answers of an encounter left.
static func abandon(record: Dictionary = {}) -> Screen:
	if run != null:
		if _is_in_encounter:
			_log_answers(record)
			_log("encounter_quit")
		_end("abandoned")
	clear()
	return Screen.MENU


## Whether the Spoils' Continue asks whether to go on, the next Tier having no Ready Stage
## left (ADR 0116), rather than going on by finish_spoils().
static func asks_whether_to_go_on() -> bool:
	return run != null and run.asks_whether_to_go_on()


## Next Stage, answering the Spoils' question: the run enters a Stage drawn among every Ready
## Stage at its next Tier, and its Stage Intro opens. The Run Log says so, with the options.
static func choose_next_stage() -> Screen:
	_log("after_boss", {"choice": NEXT_STAGE, "options": AFTER_BOSS_OPTIONS.duplicate()})
	run.go_on_to_next_stage()
	return _saved_on(Screen.STAGE_INTRO)


## End Run, answering the Spoils' question: the run is won with the Stages played so far, and
## Run Won opens. The Run Log says so, with the options, then ends "won".
static func choose_end_run() -> Screen:
	run.end_run()
	_win({"choice": END_RUN, "options": AFTER_BOSS_OPTIONS.duplicate()})
	return Screen.RUN_WON


## Run Won's Main Menu; the run is over, and the main menu opens (milestone 29: no run leads
## to the Credits).
static func finish_run_won() -> Screen:
	clear()
	return Screen.MENU


## Run Lost's Main Menu; the run is over, and the main menu opens.
static func finish_run_lost() -> Screen:
	clear()
	return Screen.MENU


## The Credits' Main Menu, the Credits opened from the main menu; the main menu opens.
static func finish_credits() -> Screen:
	clear()
	return Screen.MENU


## Opens [param deck] in the deckbuilder from the Deckbox, or a new Deck if it is null, and
## says which Screen that is.
static func edit(deck: Deck) -> Screen:
	is_editing = true
	deck_to_edit = deck
	_after_editing = Screen.DECKBOX
	return Screen.DECKBUILDER


## The deckbuilder's Exit; says which Screen opens: the Deckbox it was opened from, or the
## first Stage Intro after Choose your Packs.
static func finish_editing() -> Screen:
	var after: Screen = _after_editing
	is_editing = false
	deck_to_edit = null
	_after_editing = Screen.DECKBOX
	return _saved_on(after)


## The shop the Hero stands on, STORE or WORKSHOP, or NONE.
static func _shop() -> Screen:
	if run.store_stock() != null:
		return Screen.STORE
	if run.workshop_stock() != null:
		return Screen.WORKSHOP
	return Screen.NONE


## Saves the run on [param screen], to the file if there is one and in memory always, and
## says that Screen.
static func _saved_on(screen: Screen) -> Screen:
	_screen = screen
	if run == null or (save_path == "" and not remembers_saves):
		return screen
	_last_save = SavedRun.data_of(run, screen, back_from_deckbox)
	if save_path != "":
		SavedRun.write(_last_save, save_path)
	return screen


## Ends the run as won, once the gold it still holds is in the Vault (game ADR 0133), its Run
## Log given [param after_boss], the End Run that won it, if one did. When the gold can't be
## paid in, the run is not ended: its save, on the Spoils, and its Run Log stay as they are, and
## Continue wins it again.
static func _win(after_boss: Dictionary = {}) -> void:
	if not _pay_in():
		return
	if not after_boss.is_empty():
		_log("after_boss", after_boss)
	_end("won")


## Pays the gold the run still holds into the Vault, once however often the run is won. Returns
## false only when it owes gold that could not be written.
static func _pay_in() -> bool:
	if profile_path == "" or run.is_debug or run.gold <= 0:
		return true
	var profile: Profile = Profile.load_from(profile_path)
	if not profile.pay_in(run.gold, run.run_log.path.get_file() if run.run_log != null else ""):
		return false
	vault_after_win = profile.vault()
	return true


## Ends the run [param how] ("won", "lost" or "abandoned"): its save is deleted, its Run Log
## says so, and the log is handed on to be shared.
static func _end(how: String) -> void:
	SavedRun.delete(save_path)
	_last_save = {}
	_log("run_ended", {"how": how})
	if run.run_log != null and run.run_log.path != "" and run_ended.is_valid():
		run_ended.call(run.run_log.path)


static func _log(kind: String, fields: Dictionary = {}) -> void:
	if run != null and run.run_log != null:
		run.run_log.record(kind, fields)


## Logs each of an encounter's answers in [param record], a line each.
static func _log_answers(record: Dictionary) -> void:
	for answer: Dictionary in record.get("answers", []):
		_log("answer", answer)
