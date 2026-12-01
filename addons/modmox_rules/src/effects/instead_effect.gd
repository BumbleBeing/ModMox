class_name InsteadEffect
extends MmEffect
## "[effect]. If [condition], [instead] instead." (CR 608.2c): one effect or the other,
## chosen by a condition checked once, as the effect begins on resolution. Unlike a
## triggered ability's intervening "if" (CR 603.4), it never stops anything from
## triggering or resolving. A decision of the effect that happens, such as Lofty Denial's
## "unless its controller pays {4}", is asked as that effect would ask it alone; the other
## effect's never is.

@export var condition: MmCondition
## What happens while the condition does not hold.
@export var effect: MmEffect
## What happens instead while it does.
@export var instead: MmEffect


## The decision of the effect that happens, as that effect asks it, as Lofty Denial's
## "counter that spell unless its controller pays {4} instead" asks the spell's controller
## whether to pay {4}. The other effect's decision is never asked.
func decision_as_it_begins(state: MmGameState, context: MmEffectContext, stack_object_id: int) -> MmPendingDecision:
	return _happening(state, context).decision_as_it_begins(state, context, stack_object_id)


## Which effect happens, then that effect's own numbers (CR 608.2h). The first number is 1
## for [member instead] and 0 for [member effect].
func numbers(state: MmGameState, context: MmEffectContext) -> Array[int]:
	var holds: bool = condition.is_true(state, context)
	var worked_out: Array[int] = [1 if holds else 0]
	worked_out.append_array((instead if holds else effect).numbers(state, context))
	return worked_out


## As numbers(), with the numbers of the effect that happens worked out from [param answer]
## to its own decision. [param answer] is a Variant because it is whatever that decision
## takes.
func numbers_with_answer(state: MmGameState, context: MmEffectContext, answer: Variant) -> Array[int]:
	var holds: bool = condition.is_true(state, context)
	var worked_out: Array[int] = [1 if holds else 0]
	worked_out.append_array((instead if holds else effect).numbers_with_answer(state, context, answer))
	return worked_out


func next_batch(state: MmGameState, context: MmEffectContext, step: int, worked_out: Array[int]) -> Array[MmEvent]:
	var chosen: MmEffect = instead if worked_out[0] == 1 else effect
	return chosen.next_batch(state, context, step, worked_out.slice(1))


## Both effects' Selections: either may target, so both count for what the ability
## targets.
# Later: a choice made on resolution (a ChosenSelection) is asked even when its effect is
# not the one that happens, once a card has one in either effect.
func selections() -> Array[MmSelection]:
	var all: Array[MmSelection] = effect.selections()
	all.append_array(instead.selections())
	return all


func adds_mana() -> bool:
	return effect.adds_mana() or instead.adds_mana()


## An "unless its controller pays" of either effect, as Lofty Denial's: only the one that
## happens is asked, so a payment of the other is never made.
func is_unless_paid() -> bool:
	return effect.is_unless_paid() or instead.is_unless_paid()


## The effect that happens: [member instead] while the condition holds, [member effect]
## otherwise.
func _happening(state: MmGameState, context: MmEffectContext) -> MmEffect:
	return instead if condition.is_true(state, context) else effect
