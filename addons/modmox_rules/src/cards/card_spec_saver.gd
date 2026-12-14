@tool
class_name CardSpecSaver
extends ResourceFormatSaver
## Saves a Card Definition to a .card file as its Card Spec (ADR 0130), so ResourceSaver
## writes one as it writes a .tres. Its class_name registers it; any other extension is left
## to Godot's own savers. A Card Spec that would not read back as it was written, as one
## holding a part of a class the engine does not name would not, is refused and not saved.
##
## It names no other class but CardSpecLoader, registered as early (conventions, hard rule
## 11): it knows a Card Definition by its class's name and loads CardSpec by its path when it
## first saves one, so a pack loaded later, as a game's Patch is (game ADR 0132), can still
## change both.

## The class name of a Card Definition, which this saver writes.
const CARD_DEFINITION: StringName = &"MmCardDefinition"


func _recognize(resource: Resource) -> bool:
	return _is_card_definition(resource)


func _get_recognized_extensions(resource: Resource) -> PackedStringArray:
	if _is_card_definition(resource):
		return PackedStringArray([CardSpecLoader.EXTENSION])
	return PackedStringArray()


func _save(resource: Resource, path: String, _flags: int) -> Error:
	var card_spec: GDScript = load(CardSpecLoader.CARD_SPEC_PATH)
	var text: String = card_spec.write(resource)
	# A CardSpec, typed as its native base since this file names no other class.
	var again: RefCounted = card_spec.read(text)
	var problems: Array[String] = again.get("problems")
	if not problems.is_empty():
		push_error("%s was not saved to %s: its Card Spec would not read back (%s)" % [resource.get("name"), path,
			problems[0]])
		return ERR_INVALID_DATA
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(text)
	file.close()
	return OK


## Whether [param resource] is a Card Definition: its script, or a script it extends, is the
## class named CARD_DEFINITION.
static func _is_card_definition(resource: Resource) -> bool:
	var script: Script = resource.get_script() as Script
	while script != null:
		if script.get_global_name() == CARD_DEFINITION:
			return true
		script = script.get_base_script()
	return false
