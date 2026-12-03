class_name ChooseOddOrEvenEffect
extends MmEffect
## "Choose odd or even" (CR 608.2d, engine ADR 0119): as it begins its controller is asked a
## ChooseOddOrEvenDecision, and the answer is kept for the effects after it, as Extinction
## Event's "mana value of the chosen quality" reads it through a ManaValueFilter with
## is_of_chosen_parity. It changes nothing itself.


func decision_as_it_begins(_state: MmGameState, context: MmEffectContext, stack_object_id: int) -> MmPendingDecision:
	return ChooseOddOrEvenDecision.new(context.controller_id, stack_object_id)


## The Choice made: odd or even.
func numbers_with_answer(_state: MmGameState, _context: MmEffectContext, answer: Variant) -> Array[int]:
	return [answer as int]


func with_choice_made(context: MmEffectContext, worked_out: Array[int]) -> MmEffectContext:
	return context if worked_out.is_empty() else context.with_chosen_parity(worked_out[0])


func next_batch(_state: MmGameState, _context: MmEffectContext, _step: int, _numbers: Array[int]) -> Array[MmEvent]:
	return []
