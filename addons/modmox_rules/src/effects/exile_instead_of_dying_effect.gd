class_name ExileInsteadOfDyingEffect
extends MmEffect
## "If [affected] would die this turn, exile it instead" (CR 614.1a), as Malicious
## Malfunction's "If a creature would die this turn, exile it instead.": creates a
## replacement effect that lasts the turn (ExileInsteadOfDyingReplacementEffect), so a
## creature that would be put into a graveyard from the battlefield (CR 700.4) is put into
## exile instead, whatever puts it there.
##
## Given by "each", as "a creature" is, it is matched as the creature would die: an effect
## that changes the rules rather than characteristics also covers objects that arrive later
## (CR 611.2c). Given by a target, as "If target creature would die this turn", it is locked
## to that permanent as it resolves, and lost if the permanent changes zones (ADR 0008).

## Which creatures it exiles instead: "a creature" is an EachSelection.
@export var affected: MmSelection


func next_batch(state: MmGameState, context: MmEffectContext, step: int, _numbers: Array[int]) -> Array[MmEvent]:
	if step > 0:
		return []
	var replacement: ExileInsteadOfDyingReplacementEffect = ExileInsteadOfDyingReplacementEffect.new()
	var locked: Array[MmReference] = []
	if affected is EachSelection:
		replacement.filter = (affected as EachSelection).filter
	else:
		for permanent: MmGameObject in affected.select_permanents(state, context):
			locked.append(MmReference.to_object(permanent.id))
		if locked.is_empty():
			return []
	var source: MmGameObject = state.object_or_last_known(context.source_object_id)
	var source_card: int = MmGameObject.NO_CARD if source == null else source.card_id
	return [ReplacementEffectCreatedEvent.new(replacement, context.controller_id, context.source_object_id, source_card,
		locked, ActiveReplacementEffect.UNLIMITED, CreateContinuousEffect.Duration.UNTIL_END_OF_TURN)]


func selections() -> Array[MmSelection]:
	return [affected]
