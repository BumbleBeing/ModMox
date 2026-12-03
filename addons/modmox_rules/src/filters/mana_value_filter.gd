class_name ManaValueFilter
extends MmFilter
## Matches a Game Object whose mana value is [member amount] or less, or [member amount] or
## greater (CR 202.3), such as "creature card with mana value 3 or less". It is read from
## the object's characteristics in any zone, so a card in a graveyard has one; a land has
## none, which is 0 (CR 202.3a). A player never matches. Given [member amount_value], it
## compares with that instead, worked out each time it is asked, as "with mana value X or
## less" reads the X paid (ADR 0061). With [member is_of_chosen_parity] it matches a mana
## value of the quality chosen as its spell resolved, odd or even, as Extinction Event's
## "with mana value of the chosen quality" (engine ADR 0119), zero being even, and nothing
## before a quality is chosen.

## Saved in Content, so values are explicit and only ever added.
enum Comparison { OR_LESS = 0, OR_GREATER = 1 }

@export var comparison: Comparison = Comparison.OR_LESS
@export var amount: int = 0
## The number to compare with in place of [member amount], such as the X paid; null for
## [member amount].
@export var amount_value: MmValue
## True for "of the chosen quality": odd or even, as chosen (engine ADR 0119), in place of
## [member comparison] and [member amount].
@export var is_of_chosen_parity: bool = false


func matches(state: MmGameState, candidate: MmReference, context: MmEffectContext) -> bool:
	var game_object: MmGameObject = object_of(state, candidate)
	if game_object == null:
		return false
	var mana_value: int = state.characteristics_of(game_object).mana_value()
	if is_of_chosen_parity:
		return context != null and context.chosen_parity != MmEffectContext.NO_PARITY \
			and ChooseOddOrEvenDecision.is_of_parity(mana_value, context.chosen_parity)
	var bound: int = amount_value.evaluate(state, context) if amount_value != null else amount
	return mana_value <= bound if comparison == Comparison.OR_LESS else mana_value >= bound
