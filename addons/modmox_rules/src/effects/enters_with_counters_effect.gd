class_name EntersWithCountersEffect
extends MmEffect
## "Until end of turn, each [card type] you control enters with an additional [amount] [kind]
## counter on it", as Lionsguard Cuirass's Emblem says (CR 614.1c, 122.6): creates a
## replacement effect that lasts the turn (ADR 0019's addendum). It changes a rule rather than
## characteristics, so it reaches each such permanent that enters under its controller later
## in the turn, a token too, and none already on the battlefield (CR 611.2c). How many
## counters is worked out as it resolves (CR 608.2h).
## Later: another duration, and "each other" or a narrower Filter, once a card says so.

@export var kind: MmCounter.Kind = MmCounter.Kind.PLUS_ONE_PLUS_ONE
## How many more counters each one enters with.
@export var amount: MmValue
## What enters with them: each permanent of this card type its controller would control.
@export var card_type: MmCardTypes.CardType = MmCardTypes.CardType.CREATURE


func numbers(state: MmGameState, context: MmEffectContext) -> Array[int]:
	return [amount.evaluate(state, context)]


func next_batch(state: MmGameState, context: MmEffectContext, step: int, worked_out: Array[int]) -> Array[MmEvent]:
	if step > 0 or worked_out[0] <= 0:
		return []
	var fixed: ConstantValue = ConstantValue.new()
	fixed.value = worked_out[0]
	var replacement: EntersWithCountersReplacementEffect = EntersWithCountersReplacementEffect.new()
	replacement.kind = kind
	replacement.amount = fixed
	replacement.is_for_each_entering = true
	replacement.card_type = card_type
	var source: MmGameObject = state.object_or_last_known(context.source_object_id)
	var source_card: int = MmGameObject.NO_CARD if source == null else source.card_id
	return [ReplacementEffectCreatedEvent.new(replacement, context.controller_id, context.source_object_id, source_card,
		[] as Array[MmReference], ActiveReplacementEffect.UNLIMITED, CreateContinuousEffect.Duration.UNTIL_END_OF_TURN)]
