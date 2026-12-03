class_name SameNameFilter
extends MmFilter
## Matches a Game Object with the same original name as one that [member selection] finds,
## asked in the same context (CR 201.2), as Pattern Matcher's "a card with the same name as
## another creature you control" says with an EachSelection, and words "with the same
## original name as" (ADR 0004's addendum). Each goes by the name a printed "named" matches:
## its Original's, or with no Original its current name. An object with no name shares it
## with nothing (CR 201.2a).

@export var selection: MmSelection


func matches(state: MmGameState, candidate: MmReference, context: MmEffectContext) -> bool:
	var game_object: MmGameObject = object_of(state, candidate)
	if game_object == null:
		return false
	var name: String = HasOriginalNameFilter.name_matched(state, game_object)
	if name == "":
		return false
	for found: MmReference in selection.select(state, context):
		var other: MmGameObject = object_of(state, found)
		if other != null and HasOriginalNameFilter.name_matched(state, other) == name:
			return true
	return false
