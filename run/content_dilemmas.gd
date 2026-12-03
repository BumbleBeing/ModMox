class_name ContentDilemmas
extends RefCounted
## The Dilemmas authored in Content, one file each in content/dilemmas/ (milestone 27), added
## with /add-dilemma.

const FOLDER: String = "res://content/dilemmas/"


## Every Dilemma in Content, by file name.
static func all() -> Array[Dilemma]:
	var found: Array[Dilemma] = []
	if not DirAccess.dir_exists_absolute(FOLDER):
		return found
	var files: PackedStringArray = DirAccess.get_files_at(FOLDER)
	files.sort()
	for file: String in files:
		# An exported game lists a resource as "name.tres.remap".
		var dilemma: String = file.trim_suffix(".remap")
		if dilemma.ends_with(".tres"):
			found.append(load(FOLDER + dilemma) as Dilemma)
	return found


## The names of the cards whose art a Dilemma in Content shows, its own picture's and each of
## its falls', each once: what tools/art/fetch_art.gd fetches for Dilemmas, and Art Attribution
## credits.
static func art_names() -> Array[String]:
	var names: Array[String] = []
	for dilemma: Dilemma in all():
		var named: Array[String] = [dilemma.art]
		for choice: DilemmaChoice in dilemma.choices:
			for fall: DilemmaFall in choice.falls:
				named.append(fall.art)
		for card_name: String in named:
			if card_name != "" and not names.has(card_name):
				names.append(card_name)
	return names
