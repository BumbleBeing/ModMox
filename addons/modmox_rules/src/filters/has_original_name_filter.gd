class_name HasOriginalNameFilter
extends MmFilter
## Matches a Game Object originally named [member original_name]: "originally named Charmed
## Stray", this game's reading of a printed "named Charmed Stray". A card goes by the name of
## its Original (ADR 0004), whatever Modifications have made of its own name. An object with
## no Original goes by its current name, matched exactly.

@export var original_name: String = ""


func matches(state: MmGameState, candidate: MmReference, _context: MmEffectContext) -> bool:
	var game_object: MmGameObject = object_of(state, candidate)
	return game_object != null and name_matched(state, game_object) == original_name


## The name [param game_object] goes by when a name is matched: its Original's, or with no
## Original its current name.
static func name_matched(state: MmGameState, game_object: MmGameObject) -> String:
	# The Original is not a characteristic: nothing in an encounter changes it.
	var original: MmCardDefinition = game_object.definition.original if game_object.definition != null else null
	if original != null:
		return original.name
	return state.characteristics_of(game_object).name
