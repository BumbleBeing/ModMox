class_name CardSpecCheck
extends RefCounted
## How the card tool's `check` command reports on a Card Spec file (engine ADR 0130), for a
## person writing a card by hand: the card's rules text, the text the game shows, or each
## problem that kept the file from being read, with the file and its line. A Potion's and an
## Emblem's are worded as the Hero holds them, naming itself "this potion" or "this emblem"
## (engine ADR 0036).

## How far a card's rules text stands in, under its file.
const INDENT: String = "    "

## Whether the file was refused, or had problems that kept it from being read.
var has_failed: bool = false
## What to print, in order.
var lines: PackedStringArray = []


## The report on [param text], the contents of the file at [param path]: the card's name and
## its rules text (an Adventurer card's Adventure's too), or each problem, as
## "res://…x.card: line 4: …". A file that is not a .card is refused unread.
static func of(path: String, text: String) -> CardSpecCheck:
	var check: CardSpecCheck = CardSpecCheck.new()
	if path.get_extension() != CardSpecLoader.EXTENSION:
		check.has_failed = true
		check.lines.append("%s: not a Card Spec: only a .%s file is checked" % [path, CardSpecLoader.EXTENSION])
		return check
	var spec: CardSpec = CardSpec.read(text)
	if spec.definition == null:
		check.has_failed = true
		for problem: String in spec.problems:
			check.lines.append("%s: %s" % [path, problem])
		return check
	var look: CardLook = CardLook.of_definition(spec.definition)
	if _held_kind(path) != CardLook.Kind.CARD:
		look.rules_text = "\n".join(AbilityText.lines_of(look.abilities, CardLook.noun_of(_held_kind(path))))
	check.lines.append("%s: %s" % [path, look.name])
	check._append_rules_text(look)
	if look.adventure != null:
		check.lines.append("%sAdventure: %s" % [INDENT.left(2), look.adventure.name])
		check._append_rules_text(look.adventure)
	return check


## The report on the file at [param path], read as of() reads it; a file that is not there
## fails, and one that is not a .card is refused unread.
static func of_file(path: String) -> CardSpecCheck:
	if path.get_extension() != CardSpecLoader.EXTENSION:
		return of(path, "")
	if not FileAccess.file_exists(path):
		var check: CardSpecCheck = CardSpecCheck.new()
		check.has_failed = true
		check.lines.append("%s: there is no such file" % path)
		return check
	return of(path, FileAccess.get_file_as_string(path))


## What the file at [param path] is to the Hero: a Potion or an Emblem held, or a card.
static func _held_kind(path: String) -> CardLook.Kind:
	if path.begins_with(ContentPotions.FOLDER):
		return CardLook.Kind.POTION
	if path.begins_with(EncounterRequest.EMBLEMS):
		return CardLook.Kind.EMBLEM
	return CardLook.Kind.CARD


func _append_rules_text(look: CardLook) -> void:
	if look.rules_text == "":
		lines.append(INDENT + "(no rules text)")
		return
	for line: String in look.rules_text.split("\n"):
		lines.append(INDENT + line)
