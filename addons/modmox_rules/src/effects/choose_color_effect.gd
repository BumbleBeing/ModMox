class_name ChooseColorEffect
extends MmEffect
## "Choose a color" (CR 608.2d, engine ADR 0119): as it begins its controller is asked a
## ChooseColorDecision, and the color chosen is kept for the effects after it, as Feat of
## Resistance's "the color of your choice" reads it through a
## ProtectionFromChosenColorContinuousEffect. It changes nothing itself.


func decision_as_it_begins(_state: MmGameState, context: MmEffectContext, stack_object_id: int) -> MmPendingDecision:
	return ChooseColorDecision.new(context.controller_id, stack_object_id)


## The color chosen, an MmCardTypes.CardColor.
func numbers_with_answer(_state: MmGameState, _context: MmEffectContext, answer: Variant) -> Array[int]:
	return [ChooseColorDecision.ALL[answer as int]]


func with_choice_made(context: MmEffectContext, worked_out: Array[int]) -> MmEffectContext:
	return context if worked_out.is_empty() else context.with_chosen_color(worked_out[0])


func next_batch(_state: MmGameState, _context: MmEffectContext, _step: int, _numbers: Array[int]) -> Array[MmEvent]:
	return []
