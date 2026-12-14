class_name ContentCards
extends RefCounted
## The Card Definitions authored in Content, one Card Spec file (.card, engine ADR 0130) each
## under a set's folder in content/cards/.

const FOLDER: String = "res://content/cards/"


## Every Card Definition in Content, by set folder and then by file name.
static func all() -> Array[MmCardDefinition]:
	var found: Array[MmCardDefinition] = []
	var sets: PackedStringArray = DirAccess.get_directories_at(FOLDER)
	sets.sort()
	for card_set: String in sets:
		var files: PackedStringArray = DirAccess.get_files_at(FOLDER + card_set)
		files.sort()
		for file: String in files:
			# A .card file is exported as it is, never remapped as a .tres is.
			if file.get_extension() == CardSpecLoader.EXTENSION:
				found.append(load(FOLDER + card_set + "/" + file) as MmCardDefinition)
	return found


## The path of every Card Spec file (.card) under [param folder], for the tools: each
## folder inside it first, then its own files in name order.
static func files_under(folder: String) -> PackedStringArray:
	var found: PackedStringArray = []
	for sub: String in DirAccess.get_directories_at(folder):
		found.append_array(files_under(folder + sub + "/"))
	var files: PackedStringArray = DirAccess.get_files_at(folder)
	files.sort()
	for file: String in files:
		if file.get_extension() == CardSpecLoader.EXTENSION:
			found.append(folder + file)
	return found
