class_name ContentPacks
extends RefCounted
## The Packs authored in Content, one file each in content/packs/ (game ADR 0124), added with
## /add-pack.

const FOLDER: String = "res://content/packs/"


## Every Pack in Content, by name.
static func all() -> Array[Pack]:
	var found: Array[Pack] = []
	if not DirAccess.dir_exists_absolute(FOLDER):
		return found
	for file: String in DirAccess.get_files_at(FOLDER):
		# An exported game lists a resource as "name.tres.remap".
		var pack: String = file.trim_suffix(".remap")
		if pack.ends_with(".tres"):
			found.append(load(FOLDER + pack) as Pack)
	found.sort_custom(func(first: Pack, second: Pack) -> bool:
		return first.name.naturalnocasecmp_to(second.name) < 0)
	return found


## The Pack in Content whose file is named [param file_name], without its extension, or null.
static func named(file_name: String) -> Pack:
	var path: String = FOLDER + file_name + ".tres"
	if not ResourceLoader.exists(path):
		return null
	return load(path) as Pack
