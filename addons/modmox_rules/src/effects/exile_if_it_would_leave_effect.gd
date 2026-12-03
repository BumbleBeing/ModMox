class_name ExileIfItWouldLeaveEffect
extends MmEffect
## "If [affected] would leave the battlefield, exile it instead of putting it anywhere else"
## (CR 614.1a), as unearth says (CR 702.84a): creates a replacement effect
## (ExileIfItWouldLeaveReplacementEffect) locked to each permanent [member affected] finds as
## it resolves. It never ends by itself, but once the permanent leaves the battlefield it is
## a new object (ADR 0008), which the effect no longer applies to. With no permanent found,
## nothing is created.

## The permanents it applies to: for unearth, the card just returned (MovedCardsSelection).
@export var affected: MmSelection


func next_batch(state: MmGameState, context: MmEffectContext, step: int, _numbers: Array[int]) -> Array[MmEvent]:
	if step > 0:
		return []
	var locked: Array[MmReference] = []
	for permanent: MmGameObject in affected.select_permanents(state, context):
		locked.append(MmReference.to_object(permanent.id))
	if locked.is_empty():
		return []
	var source: MmGameObject = state.object_or_last_known(context.source_object_id)
	var source_card: int = MmGameObject.NO_CARD if source == null else source.card_id
	return [ReplacementEffectCreatedEvent.new(ExileIfItWouldLeaveReplacementEffect.new(), context.controller_id,
		context.source_object_id, source_card, locked, ActiveReplacementEffect.UNLIMITED,
		CreateContinuousEffect.Duration.INDEFINITELY)]


func selections() -> Array[MmSelection]:
	return [affected]
