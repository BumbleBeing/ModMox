extends GutTest
## Every Mod and Hex in Content is well shaped (ADR 0029) and still reads as it did when it
## was added with /add-mod. ACCEPTED holds that text, so a later change to ModText or to a
## Modification's words shows here as a change to what a Mod says.

const CONTENT_ROOT: String = "res://content/mods/"
## Each Mod's file name and the text ModText wrote for it when it was accepted.
const ACCEPTED: Dictionary[String, String] = {
	"adaptive": "Modified card gains changeling.",
	"alert": "Modified card gains vigilance.",
	"ancient": "Modified card gains \"{T}, Pay 2 life: Add {C}{C}.\"",
	"aversive": "Modified card gains ward {1}.",
	"barbarians": "Modified card gains \"{R}, {T}, Sacrifice this land: This land deals 2 damage to any target.\"",
	"blossoming": "Modified card gains \"When this land enters, you gain 1 life.\"",
	"brazen": "Modified card gets +2/+1. It costs {1} more to cast.",
	"built": "Modified card gets +2/+2. It costs {2} more to cast.",
	"bulky": "Modified card gets +1/+1. It costs {1} more to cast.",
	"cabals": "Modified card gains \"{B}, {T}, Sacrifice this land: Target creature gets -2/-2 until end of turn.\"",
	"cataclysmic": "Modified card gains \"When this creature enters, each player chooses a creature they control, then "
		+ "sacrifices the rest.\" It costs {1}{W} more to cast.",
	"centaurs": "Modified card gains \"{G}, {T}, Sacrifice this land: Target creature gets +3/+3 until end of turn.\"",
	"cephalids": "Modified card gains \"{U}, {T}, Sacrifice this land: Target player draws three cards. That player "
		+ "discards three cards.\"",
	"chromatic": "Modified card gains \"{T}: Add {W}{U}{B}{R}{G}.\"",
	"complex": "Modified card costs {1} more to cast.",
	"confluent": "Modified card gains \"{T}, Pay 1 life: Add one mana of any color.\"",
	"craggy": "Modified card gains \"This land is a Mountain in addition to its other types.\"",
	"crazy": "Modified card gets +1/+0 and gains haste. It costs {R} more to cast.",
	"cutthroat": "Modified card gains \"Whenever a creature you control dies, each opponent loses 1 life. You gain 1 life.\" "
		+ "It costs {W/B} more to cast.",
	"deserted": "Modified card gains \"When this land enters, this land deals 1 damage to each opponent.\"",
	"dormant": "Modified card gains \"This permanent enters tapped.\"",
	"druidic": "Modified card gets +0/+1 and gains \"{T}: Add one mana of any of this creature's colors.\" and \"This "
		+ "creature is a Druid in addition to its other types.\"",
	"echoic": "Modified card gains flashback—{1} plus its mana cost.",
	"erupting": "Modified card gains \"Each creature you control has haste.\" and \"Whenever a creature you control enters, "
		+ "it deals 1 damage to each opponent.\" It costs {R} more to cast.",
	"experimental": "Modified card gains evolve.",
	"exploratory": "Modified card gains basic landcycling {2}.",
	"feeble": "Modified card gets -1/-1.",
	"feral": "Modified card gains \"This creature attacks each combat if able.\"",
	"finessing":"Modified card gains double strike. It costs {R/W} more to cast.",
	"firebreathing": "Modified card gains \"{R}: This creature gets +1/+0 until end of turn.\"",
	"flashy": "Modified card gains flash.",
	"gross": "Modified card gains menace.",
	"haunted": "Modified card gains \"When this creature dies, each opponent creates a 1/1 white and black Spirit creature "
		+ "token with flying.\"",
	"holy": "Modified card gets +1/+1 and gains flying and lifelink. It costs {W} more to cast.",
	"hunted": "Modified card gains \"When this creature enters, target opponent creates a 1/1 white Human creature token "
		+ "with lifelink.\"",
	"immaterial": "Modified card gains \"This creature can't be blocked.\"",
	"impervious": "Modified card gains indestructible. It costs {2} more to cast.",
	"inspiring": "Modified card gains \"When this creature enters, put a +1/+1 counter on each creature you control.\" "
		+ "It costs {1}{G/W} more to cast.",
	"khalni": "Modified card gains \"When this land enters, create a 0/1 green Plant creature token.\"",
	"lively": "Modified card gains lifelink. It costs {W/B} more to cast.",
	"lofty": "Modified card gets +1/+0 and gains flying. It costs {U} more to cast.",
	"looming": "Modified card gains \"When this land enters, target creature you control gains first strike until end of "
		+ "turn.\"",
	"marshy": "Modified card gains \"This land is a Swamp in addition to its other types.\"",
	"meadowy": "Modified card gains \"This land is a Plains in addition to its other types.\"",
	"mirroring": "Modified card gains \"{2}: This creature becomes a copy of another target creature, except it has "
		+ "this ability. Activate only as a sorcery.\"",
	"mundane": "Modified card gains \"This creature loses all abilities.\"",
	"mutable": "Modified card gains \"{1}: This land becomes a 2/2 creature with all creature types until end of turn.\"",
	"nomads":"Modified card gains \"{W}, {T}, Sacrifice this land: You gain 4 life.\"",
	"noxious": "Modified card gains deathtouch. It costs {B/G} more to cast.",
	"null": "Modified card gets +1/+1 and gains devoid.",
	"overgrown": "Modified card gets +2/+2. It costs {G} more to cast.",
	"overloaded": "Modified card has every \"target\" in its text changed to \"each.\" It costs {3} more to cast.",
	"pacifist": "Modified card gains defender.",
	"prismatic": "Modified card gains \"{1}, {T}: Add one mana of any color.\"",
	"protective": "Modified card gets +0/+1 and gains vigilance and lifelink. It costs {W} more to cast.",
	"repulsive": "Modified card gains \"When this creature enters, return another target creature to its owner's hand.\" "
		+ "It costs {U} more to cast.",
	"repurposed": "Modified card gains cycling {2}.",
	"rogues": "Modified card gains \"{4}, {T}: Target creature gains 'This creature can't be blocked.' until end of "
		+ "turn.\"",
	"scarred": "Modified card gains \"Damage isn't removed from this creature during cleanup steps.\"",
	"seagirt": "Modified card gains \"This land is an Island in addition to its other types.\"",
	"sejiri": "Modified card gains \"When this land enters, target creature you control gains protection from the "
		+ "color of your choice until end of turn.\"",
	"shady": "Modified card gains \"{B}: This creature gets +1/+1 until end of turn.\"",
	"sharp": "Modified card gets +2/+0. It costs {1} more to cast.",
	"sleepy": "Modified card gains \"Whenever this creature becomes tapped, put a stun counter on this creature.\"",
	"slippery": "Modified card gains hexproof. It costs {G/U} more to cast.",
	"sluggish": "Modified card gains \"Whenever this creature blocks or becomes blocked by a creature, that creature gains "
		+ "first strike until end of turn.\"",
	"smoldering": "Modified card gains \"When this land enters, target creature can't block this turn.\"",
	"soaring": "Modified card gains \"When this land enters, target creature you control gains flying until end of turn.\"",
	"spiny": "Modified card gets +0/+2. It costs {1} more to cast.",
	"steely": "Modified card gets +1/+2. It costs {1} more to cast.",
	"stompy": "Modified card gets +2/+0 and gains trample. It costs {G} more to cast.",
	"stormy": "Modified card gains storm. It costs {2} more to cast.",
	"strong": "Modified card gets +1/+0.",
	"sudden": "Modified card gains flash.",
	"tainted": "Modified card gains \"When this creature enters, you lose 2 life.\"",
	"tall": "Modified card gains reach.",
	"thespians": "Modified card gains \"{2}, {T}: This land becomes a copy of target land, except it has this ability.\"",
	"titanic": "Modified card gets +4/+3. It costs {1}{G} more to cast.",
	"tough": "Modified card gets +0/+1.",
	"turntimber": "Modified card gains \"When this land enters, target creature you control gets +1/+1 until end of "
		+ "turn.\"",
	"unstoppable": "Modified card gets +1/+1 and gains trample and deathtouch. It costs {B/G} more to cast.",
	"untouchable": "Modified card gains first strike and deathtouch. It costs {B} more to cast.",
	"vexing": "Modified card gains \"This spell can't be countered.\"",
	"vicious": "Modified card gets +1/+0 and gains menace and deathtouch. It costs {B} more to cast.",
	"vigorous": "Modified card gains \"When this land enters, if this land is tapped, untap this land.\"",
	"violent": "Modified card gets +1/+1 and gains haste and trample. It costs {R/G} more to cast.",
	"wasteful": "Modified card gains \"{T}, Sacrifice this land: Destroy target nonbasic land.\"",
	"weak": "Modified card gets -2/+0.",
	"wise": "Modified card gains \"When this creature enters, draw a card.\" It costs {U} more to cast.",
	"wooded": "Modified card gains \"This land is a Forest in addition to its other types.\"",
}


func test_every_mod_in_content_is_well_shaped() -> void:
	if _mod_files().is_empty():
		pass_test("No Mod is authored yet.")
	for file_name: String in _mod_files():
		var mod: Mod = _load(file_name)
		assert_not_null(mod, "%s is a Mod." % file_name)
		if mod != null:
			assert_eq(mod.problems(), [] as Array[String], file_name)


func test_every_mod_is_named_for_its_file_and_no_two_share_a_name() -> void:
	if _mod_files().is_empty():
		pass_test("No Mod is authored yet.")
	var seen: Dictionary[String, String] = {}
	for file_name: String in _mod_files():
		var mod: Mod = _load(file_name)
		if mod == null:
			continue
		assert_eq(file_name, mod.name.to_snake_case().replace("'", ""), "A Mod's file is named for it, apostrophes dropped.")
		assert_false(seen.has(mod.name), "%s and %s are both named %s." % [file_name, seen.get(mod.name, ""), mod.name])
		seen[mod.name] = file_name


func test_every_mod_reads_as_it_was_accepted() -> void:
	var files: Array[String] = _mod_files()
	if files.is_empty() and ACCEPTED.is_empty():
		pass_test("No Mod is authored yet.")
	for file_name: String in files:
		assert_true(ACCEPTED.has(file_name), "%s has no accepted text." % file_name)
		var mod: Mod = _load(file_name)
		if mod != null and ACCEPTED.has(file_name):
			assert_eq(ModText.of(mod), ACCEPTED[file_name], file_name)
	for file_name: String in ACCEPTED:
		assert_true(files.has(file_name), "Accepted text for %s, which has no file." % file_name)


func _load(file_name: String) -> Mod:
	return load(CONTENT_ROOT + file_name + ".tres") as Mod


## The file name of every Mod under CONTENT_ROOT, in order.
func _mod_files() -> Array[String]:
	var found: Array[String] = []
	if not DirAccess.dir_exists_absolute(CONTENT_ROOT):
		return found
	for file: String in DirAccess.get_files_at(CONTENT_ROOT):
		if file.ends_with(".tres"):
			found.append(file.get_basename())
	found.sort()
	return found
