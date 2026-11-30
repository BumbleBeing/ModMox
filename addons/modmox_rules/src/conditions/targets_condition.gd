class_name TargetsCondition
extends MmCondition
## "If it targets [filter]", as Luminous Rebuke's "This spell costs {3} less to cast if it
## targets a tapped creature." (CR 601.2f, engine ADR 0050's third addendum): true while the
## spell or ability whose context asks, the context's source, has a chosen target that matches
## [member filter], each target as it is now. A card not yet on the stack targets nothing, so
## it is false as a cast begins: CastProcedure takes a reduction with it off once the targets
## are chosen, and could_be_met() says whether some target could earn it.

@export var filter: MmFilter


func is_true(state: MmGameState, context: MmEffectContext) -> bool:
	var asking: MmGameObject = state.object(context.source_object_id)
	if asking == null:
		return false
	for target: MmReference in asking.targets:
		if filter.matches(state, target, context):
			return true
	return false


## Whether a legal target of one of [param requirements] would make it true, as a spell's
## caster could choose it now.
func could_be_met(state: MmGameState, requirements: Array[TargetRequirement], context: MmEffectContext) -> bool:
	for requirement: TargetRequirement in requirements:
		for candidate: MmReference in requirement.legal_targets(state, context):
			if filter.matches(state, candidate, context):
				return true
	return false
