class_name CostReductionAbility
extends StaticAbility
## A static ability of a spell that makes it cost less to cast (CR 601.2f): "This spell costs
## {1} less to cast for each [amount]", as Leyline Binding's "for each basic land type among
## lands you control" is. It takes off generic mana only, as much as [member amount] comes
## to for the caster, never less than none (CR 107.1b). A kind of reduction that works out
## its mana another way, such as affinity, is a subclass that overrides reduction(). The
## cast takes the mana off the cost being paid, the mana cost or an alternative cost, by
## CR 118.7 (see MmManaCost.reduced_by()). The spell's mana value never changes (CR 202.3).
## With a [member condition] it is "This spell costs {N} less to cast if [condition]", as
## Gigastorm Titan's "if you've cast another spell this turn" (engine ADR 0050's addendum):
## it takes [member amount] off only while the condition is true for the caster as the cast
## begins, with the spell as its source. One whose condition reads the spell's own targets, as
## Luminous Rebuke's "if it targets a tapped creature" (TargetsCondition, engine ADR 0050's
## second addendum), is taken off once they are chosen instead (is_for_targets()).

## How much generic mana it takes off, worked out with the caster as "you" and the spell as
## its source. Unused by a subclass that overrides reduction().
@export var amount: MmValue
## When it takes its mana off, or null for always.
@export var condition: MmCondition = null


## The mana [param spell] costs less for [param player_id] to cast right now, or null for
## none. [param spell] is the card being cast, in the zone it is cast from or on the stack.
func reduction(state: MmGameState, spell: MmGameObject, player_id: int) -> MmManaCost:
	if condition != null and not condition.is_true(state, MmEffectContext.new(player_id, spell.id)):
		return MmManaCost.new()
	return reduction_while_met(state, spell, player_id)


## The mana it takes off while its condition holds, whether or not it holds now, as for a
## target [param player_id] could still choose. Unused by a subclass that overrides
## reduction().
func reduction_while_met(state: MmGameState, spell: MmGameObject, player_id: int) -> MmManaCost:
	var reduced: MmManaCost = MmManaCost.new()
	if amount != null:
		reduced.generic = maxi(0, amount.evaluate(state, MmEffectContext.new(player_id, spell.id)))
	return reduced


## Whether its condition reads the spell's own targets, so a cast takes it off once they are
## chosen (CR 601.2f, engine ADR 0050's third addendum) rather than as the cast begins.
func is_for_targets() -> bool:
	return condition is TargetsCondition


func describe() -> String:
	return "cost reduction"
