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
