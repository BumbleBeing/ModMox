class_name RunLog
extends RefCounted
## The Run Log (game glossary, ADR 0074): every choice made in a run, written a line at a
## time as the run goes, so a game that stops keeps everything before it. Each line is a
## JSON object whose "kind" says what it records. The first names the log's format, the
## build that wrote it and the Run Seed; with them the log replays the run exactly
## (tools/run_log/replay.gd). It never resumes a run: that is the saved run's job.
##
## The kinds of line, each with what it holds:
## - run_log: format, build, run_seed, time.
## - run_started: how the run began ("new" from Choose your Hero, or "debug"), and what it
##   began with: hero, the path of the Named Hero it plays as (milestone 22), and for a debug
##   run, stage and tier.
## - pack_taken: pack, the place of the Pack taken in the offer on Choose your Packs; path, its
##   path; and offered, the paths of the three offered, in order (game ADR 0124).
## - node_chosen: node, the Node walked to, and options, those it could have been.
## - deck_saved: deck, its place in the Deckbox, and its name, card_ids and basic_lands.
## - deck_duplicated and deck_deleted: deck, its place. active_deck: deck, its place.
## - mod_applied: mod, its path; card, the identity of the card it went on; base, that card's
##   Card Definition.
## - armor_put_on: armor, its path, and slot, its Armor Slot ("HELM"). armor_taken_off: slot,
##   and armor, the path of what was Worn there.
## - store_bought: good, its place in the stock of the Store the Hero stands on; name, its
##   name; and price, what was paid (milestone 24).
## - card_sold: card, the identity of the card sold; name, its Modded Name; and price, what
##   the shop paid (milestone 24), at a Store or a Workshop (format 8).
## - workshop_bought: good, its place in the stock of the Workshop the Hero stands on; name, the
##   Mod's name; and price, what was paid (milestone 25).
## - mod_removed: card, the identity of the card a Removal took a Mod or Hex off; name, its
##   Modded Name before; slot, the Mod Slot; mod, the path of what came off; and price.
## - card_duplicated: card, the identity of the card duplicated; name, its Modded Name; price,
##   what was paid; and copy, the identity of the new card.
## - item_sold: item, the path of the Mod, Potion or Armor sold from the Satchel; and price,
##   what the shop paid (milestone 25).
## - trove_taken: item, the place of the Item taken among those the Trove the Hero stands on
##   offers; path, its path; offered, the paths of the Items offered, in order; and put_on,
##   whether an Armor taken was put on, its Armor Slot being empty (milestone 26).
## - dilemma_chosen: dilemma, the path of the Dilemma the Chaos Node the Hero stands on holds;
##   choice, the place of the Choice made; options, for each Choice whether it could be taken;
##   fall, the place of the fall it brought, fixed on arrival; and picked, the identity of the
##   card the Hero picked for it, or -1 (milestone 27).
## - encounter_started: villain, encounter_seed, and the Deck played (deck, card_ids,
##   basic_lands).
## - answer: by ("hero" or "villain"), decision, the decision's words, answer, as given, and
##   for a choice from a list options, how many there were, and chosen, the words of the one
##   chosen. A concession is an answer of its own: ["concede", player ID] (ADR 0010).
## - encounter_ended: won, winner, turns, hero_life, villain_life, and potions_used, the
##   places in the Hero's setup of the Potions used (milestone 24), which the Satchel loses.
## - encounter_quit: the encounter was left for the main menu, to start over on Continue.
## - quit: screen, where the run was left. continued: screen, where it was taken up again.
## - after_boss: choice, "next_stage" or "end_run", and options, both, asked on the Spoils
##   screen once a Boss before the fifth is beaten and the next Tier has no Ready Stage left
##   (milestone 29, ADR 0116).
## - run_ended: how ("won", "lost" or "abandoned").

## Bump it whenever a line changes what it holds. 2: encounter_ended holds potions_used
## (milestone 24). 3: store_bought and card_sold (milestone 24). 4: workshop_bought,
## mod_removed, card_duplicated and item_sold (milestone 25). 5: run_started names the Hero,
## and a run begins "new" (milestone 22). 6: after_boss (milestone 29). 7: trove_taken, and the
## Hero cannot move on from a Trove until an Item is taken (milestone 26). 8: card_sold at a
## Workshop too, for a quarter of the card's Store price, and item_sold a Mod at a Store too
## (changed after milestone 29). 9: dilemma_chosen, and the Hero cannot move on from a Chaos
## Node until its Dilemma is answered (milestone 27). 10: pack_taken, and a new run begins on
## Choose your Packs with 200 gold in place of a deal from the Starting Pool (game ADR 0124).
const FORMAT: int = 10
## Where the game keeps its Run Logs. Tests use another.
const FOLDER: String = "user://run_logs/"
const EXTENSION: String = ".jsonl"

## The file the log is written to, or "" for a log kept in memory alone.
var path: String = ""

var _lines: Array[Dictionary] = []


func _init(file_path: String = "") -> void:
	path = file_path


## A new log for a run with [param run_seed], in a file of its own in [param folder] named
## for the time and the Run Seed, or in memory alone when [param folder] is "". Its first
## line names its format and build.
static func begin(folder: String, run_seed: int) -> RunLog:
	var file_path: String = ""
	if folder != "":
		DirAccess.make_dir_recursive_absolute(folder)
		var base_name: String = file_name(Time.get_datetime_string_from_system(), run_seed)
		file_path = folder.path_join(base_name)
		var number: int = 2
		while FileAccess.file_exists(file_path):
			file_path = folder.path_join(base_name.trim_suffix(EXTENSION) + "-%d%s" % [number, EXTENSION])
			number += 1
	var made: RunLog = RunLog.new(file_path)
	made.record("run_log", {
		"format": FORMAT, "build": SavedRun.build(), "run_seed": run_seed,
		"time": Time.get_datetime_string_from_system(),
	})
	return made


## A log's file name: the time it began and the Run Seed. A time's colons become dashes, which
## every system allows in a name.
static func file_name(time: String, run_seed: int) -> String:
	return "%s-%d%s" % [time.replace(":", "-"), run_seed, EXTENSION]


## Writes a line of [param kind] holding [param fields].
func record(kind: String, fields: Dictionary = {}) -> void:
	var line: Dictionary = line_of(kind, fields)
	_lines.append(line)
	if path == "":
		return
	var file: FileAccess = FileAccess.open(path, FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
	if file == null:
		return
	file.seek_end()
	file.store_line(text_of(line))
	file.close()


## The line of [param kind] holding [param fields], as record() writes it.
static func line_of(kind: String, fields: Dictionary = {}) -> Dictionary:
	var line: Dictionary = {"kind": kind}
	line.merge(fields)
	return line


## [param line] as its file holds it, without the line's end.
static func text_of(line: Dictionary) -> String:
	return JSON.stringify(line, "", false, true)


## The lines written through this log since it was made, in order.
func lines() -> Array[Dictionary]:
	return _lines.duplicate()


## Every line of the log at [param file_path], in order; a line that cannot be read is left
## out.
static func read(file_path: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if not FileAccess.file_exists(file_path):
		return found
	for text: String in FileAccess.get_file_as_string(file_path).split("\n", false):
		var json: JSON = JSON.new()
		if json.parse(text) == OK and typeof(json.data) == TYPE_DICTIONARY:
			found.append(json.data)
	return found
