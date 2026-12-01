class_name MmSelection
extends Resource
## Who or what an effect applies to (ADR 0014). Effects never hold targets themselves;
## they ask a Selection, so "target creature" and "each creature" differ only in which
## Selection the effect uses, and a Modification can swap one for the other.


## The players and Game Objects this effect applies to, at the moment it resolves.
func select(_state: MmGameState, _context: MmEffectContext) -> Array[MmReference]:
	assert(false, "%s must override select()." % get_script().resource_path)
	return []


## Whether this Selection uses a target (CR 115). Only TargetSelection does.
func is_targeted() -> bool:
	return false


## The Game Objects among what this selects that still exist, in the order selected.
func select_objects(state: MmGameState, context: MmEffectContext) -> Array[MmGameObject]:
	var found: Array[MmGameObject] = []
	for reference: MmReference in select(state, context):
		var game_object: MmGameObject = state.object(reference.id) if reference.is_object() else null
		if game_object != null:
			found.append(game_object)
	return found


## The permanents among what this selects, those still on the battlefield, in the order
## selected.
func select_permanents(state: MmGameState, context: MmEffectContext) -> Array[MmGameObject]:
	var found: Array[MmGameObject] = []
	for game_object: MmGameObject in select_objects(state, context):
		if game_object.zone() == state.battlefield:
			found.append(game_object)
	return found
