@tool
class_name CardSpecLoader
extends ResourceFormatLoader
## Loads a .card file as the Card Definition its Card Spec spells (ADR 0130), so load() and
## the links of a .tres reach it as they reach a .tres, through Godot's cache: one shared,
## read-only definition for each path (ADR 0004). Its class_name registers it. A tool
## script, so the editor and the exporter know .card files as resources too.
##
## A .card file has no UID: Content names a card by its path, and a hand-written file
## carries nothing a person must not touch.
##
## It names no other class (conventions, hard rule 11). Godot registers it as it starts,
## before anything else is loaded, and whatever it named would stay as loaded then for the
## whole session, so a pack loaded later, as a game's Patch is (game ADR 0132), could never
## change CardSpec or the classes CardSpec names. It loads CardSpec by its path instead,
## when it first reads a card.

## The extension of a Card Spec file.
const EXTENSION: String = "card"
## The script of CardSpec, which reads and writes a Card Spec.
const CARD_SPEC_PATH: String = "res://addons/modmox_rules/src/cards/card_spec.gd"


func _get_recognized_extensions() -> PackedStringArray:
	return PackedStringArray([EXTENSION])


func _handles_type(type: StringName) -> bool:
	return type == &"Resource"


func _get_resource_type(path: String) -> String:
	return "Resource" if path.get_extension() == EXTENSION else ""


func _get_resource_script_class(path: String) -> String:
	return "MmCardDefinition" if path.get_extension() == EXTENSION else ""


func _get_resource_uid(_path: String) -> int:
	return ResourceUID.INVALID_ID


func _load(path: String, _original_path: String, _use_sub_threads: bool, _cache_mode: int) -> Variant:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return FileAccess.get_open_error()
	# A CardSpec, typed as its native base since this file names no other class.
	var spec: RefCounted = (load(CARD_SPEC_PATH) as GDScript).read(file.get_as_text())
	var definition: Resource = spec.get("definition")
	if definition == null:
		for problem: String in spec.get("problems"):
			push_error("%s: %s" % [path, problem])
		return ERR_PARSE_ERROR
	return definition
