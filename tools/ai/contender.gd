class_name Contender
extends RefCounted
## One side of a Tournament (ADR 0123): an AI Profile and an AI Difficulty, under a name for
## its report. Both are kept as the settings that differ from the AI Profile's defaults and the
## named AI Difficulty's, so a Contender can be handed to a worker process as it is written in
## a Tournament's spec, and a fix behind a setting can be measured against the AI without it.

## A decision slower than this is warned of: an hour, so never.
const QUIET_DECISION_MS: int = 3600000

## How it is called in a Tournament's report.
var title: String = ""
## Its AI Difficulty, as the game names it: easy, normal or hard.
var difficulty_name: String = "normal"
## The settings it plays with that differ from the AI Profile's defaults or its AI
## Difficulty's, each named as the one it belongs to names it.
var settings: Dictionary[String, int] = {}


func _init(contender_title: String, difficulty: String, profile_settings: Dictionary[String, int] = {}) -> void:
	title = contender_title
	difficulty_name = difficulty
	settings = profile_settings.duplicate()


## A fresh AI Profile with its settings.
func profile() -> AiProfile:
	var made: AiProfile = AiProfile.new()
	for setting: String in settings:
		if setting in made:
			made.set(setting, settings[setting])
	return made


## Its AI Difficulty as the game loads it (EncounterRequest.villain_agent()), with its settings.
func difficulty() -> AiDifficulty:
	var loaded: AiDifficulty = load(_difficulty_path(difficulty_name)) as AiDifficulty
	var made: AiDifficulty = null
	for setting: String in settings:
		if setting in loaded:
			if made == null:
				made = loaded.duplicate() as AiDifficulty  # Never change a loaded Resource.
			made.set(setting, settings[setting])
	return loaded if made == null else made


## A FULL Agent playing as it does. It never warns of a slow decision, which changes no answer
## (A159) and would bury the Tournament's own lines under thousands of backtraces.
func agent() -> AiAgent:
	var played: AiProfile = profile()
	played.slow_decision_warning_ms = QUIET_DECISION_MS
	return AiAgent.new(played, AiAgent.Mode.FULL, difficulty())


## Why [param difficulty] and [param profile_settings] cannot make a Contender, or "".
static func problem_with(difficulty: String, profile_settings: Dictionary[String, int]) -> String:
	if not ResourceLoader.exists(_difficulty_path(difficulty)):
		return "There is no AI Difficulty named \"%s\"." % difficulty
	var profile_defaults: AiProfile = AiProfile.new()
	var difficulty_defaults: AiDifficulty = AiDifficulty.new()
	for setting: String in profile_settings:
		if not setting in profile_defaults and not setting in difficulty_defaults:
			return "Neither an AI Profile nor an AI Difficulty has a setting named \"%s\"." % setting
	return ""


## The settings written as "land_share_percent=40,life_danger_threshold=6".
static func settings_from_text(text: String) -> Dictionary[String, int]:
	var parsed: Dictionary[String, int] = {}
	for pair: String in text.split(",", false):
		var parts: PackedStringArray = pair.split("=")
		parsed[parts[0].strip_edges()] = parts[1].strip_edges().to_int() if parts.size() == 2 else 0
	return parsed


func to_dictionary() -> Dictionary:
	return {"title": title, "difficulty": difficulty_name, "settings": settings}


## [param data] as [method to_dictionary] wrote it, read back from JSON. Its values are open,
## since JSON keeps every number as a float.
static func from_dictionary(data: Dictionary) -> Contender:
	var read: Dictionary[String, int] = {}
	var written: Dictionary = data.get("settings", {})
	for setting: Variant in written:
		read[str(setting)] = int(written[setting])
	return Contender.new(str(data.get("title", "")), str(data.get("difficulty", "normal")), read)


static func _difficulty_path(difficulty: String) -> String:
	return "res://content/ai/difficulty_%s.tres" % difficulty
