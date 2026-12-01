class_name ContentHeroes
extends RefCounted
## The Named Heroes authored in Content, one file each in content/heroes/ (milestone 22).

const FOLDER: String = "res://content/heroes/"
## The Hero a debug run plays as, and an encounter asked for on the command line.
const URZA: String = "urza"


## Every Named Hero in Content, in the order Choose your Hero steps through them: by Hero
## Color, white, blue, black, red and green, then those with none, each color's by name.
static func all() -> Array[NamedHero]:
	var found: Array[NamedHero] = []
	if not DirAccess.dir_exists_absolute(FOLDER):
		return found
	for file: String in DirAccess.get_files_at(FOLDER):
		# An exported game lists a resource as "name.tres.remap".
		var hero: String = file.trim_suffix(".remap")
		if hero.ends_with(".tres"):
			found.append(load(FOLDER + hero) as NamedHero)
	found.sort_custom(func(first: NamedHero, second: NamedHero) -> bool:
		if first.hero_color != second.hero_color:
			return _place_of(first) < _place_of(second)
		return first.name.naturalnocasecmp_to(second.name) < 0)
	return found


## The Named Hero in Content whose file is named [param file_name], without its extension,
## or null.
static func named(file_name: String) -> NamedHero:
	var path: String = FOLDER + file_name + ".tres"
	if not ResourceLoader.exists(path):
		return null
	return load(path) as NamedHero


## Urza, whom a debug run plays as.
static func urza() -> NamedHero:
	return named(URZA)


## Where a Hero's Hero Color comes among the colors: WUBRG, then none.
static func _place_of(hero: NamedHero) -> int:
	return hero.hero_color if hero.has_hero_color() else MmCardTypes.CardColor.size()
