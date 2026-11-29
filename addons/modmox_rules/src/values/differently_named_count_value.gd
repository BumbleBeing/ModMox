class_name DifferentlyNamedCountValue
extends MmValue
## "The number of differently named [selection]", as Fungal Colossus's "This spell costs {X}
## less to cast, where X is the number of differently named lands you control": each name
## among what [member selection] finds is counted once, from the current characteristics, so
## two Forests are one name and a Forest and a Mountain two (CR 201.2a). Only Game Objects have
## names; a player found is not counted.

@export var selection: MmSelection


func evaluate(state: MmGameState, context: MmEffectContext) -> int:
	var names: Array[String] = []
	for found: MmReference in selection.select(state, context):
		var game_object: MmGameObject = state.object_or_last_known(found.id) if found.is_object() else null
		if game_object == null:
			continue
		var object_name: String = state.characteristics_of(game_object).name
		if not names.has(object_name):
			names.append(object_name)
	return names.size()
