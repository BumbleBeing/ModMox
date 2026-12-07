class_name SourceSelection
extends MmSelection
## "This": the spell's own object, or the permanent or Emblem an ability came from. Selects
## nothing once that object no longer exists.
## With [member is_as_it_last_existed] it is a spell's own cast trigger's "this spell" or "it",
## as Sage of the Skies and storm say it: the spell as it last existed (CR 113.7a, 608.2h),
## found even once it has left, as a spell cast this turn is (MmGameState.object_or_last_known(),
## engine ADR 0083's addendum). It is also a "dies" ability's "this permanent", the permanent
## as it last existed on the battlefield, as modular counts its counters (engine ADR 0125).

## True to find the source as it last existed once it no longer exists.
@export var is_as_it_last_existed: bool = false


func select(state: MmGameState, context: MmEffectContext) -> Array[MmReference]:
	var source: MmGameObject = state.object_or_last_known(context.source_object_id) if is_as_it_last_existed \
		else state.object(context.source_object_id)
	if source == null:
		return []
	return [MmReference.to_object(context.source_object_id)]
