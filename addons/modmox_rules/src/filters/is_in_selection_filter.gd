class_name IsInSelectionFilter
extends MmFilter
## Matches a player or Game Object that [member selection] finds, asked in the same context,
## and wrapped in a NotFilter "other than it", as Phalanx Tactics's "Each other creature you
## control gets +1/+1 until end of turn." says of its target with TargetSelection. Nothing
## matches once the Selection finds nothing, as when its target became illegal (CR 608.2b).

@export var selection: MmSelection


func matches(state: MmGameState, candidate: MmReference, context: MmEffectContext) -> bool:
	for found: MmReference in selection.select(state, context):
		if found.equals(candidate):
			return true
	return false
