class_name MmFilter
extends Resource
## A condition a player or Game Object either meets or does not, such as "is a creature"
## (ADR 0002). Filters combine with AllOfFilter (and), AnyOfFilter (or) and NotFilter, so
## one vocabulary serves targeting, "each" effects, static abilities and searches.

## For permanent_ids(): the permanents of every player.
const ANY_CONTROLLER: int = -2


## Whether [param candidate] meets this condition right now.
func matches(_state: MmGameState, _candidate: MmReference, _context: MmEffectContext) -> bool:
	assert(false, "%s must override matches()." % get_script().resource_path)
	return false


## The Game Object [param candidate] names, as it last existed if it has left (CR 608.2h),
## or null for a player or an object that is gone.
static func object_of(state: MmGameState, candidate: MmReference) -> MmGameObject:
	return state.object_or_last_known(candidate.id) if candidate.is_object() else null


## The IDs, in ascending order, of the permanents [param controller_id] controls that
## [param filter] matches in [param context]: every one of them for no filter, and whoever
## controls them for ANY_CONTROLLER.
static func permanent_ids(state: MmGameState, filter: MmFilter, context: MmEffectContext, controller_id: int) -> Array[int]:
	var found: Array[int] = []
	for permanent: MmGameObject in state.battlefield.objects():
		if controller_id != ANY_CONTROLLER and permanent.controller_id != controller_id:
			continue
		if filter == null or filter.matches(state, MmReference.to_object(permanent.id), context):
			found.append(permanent.id)
	found.sort()
	return found
