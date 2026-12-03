class_name CantBeBlockedByAbility
extends StaticAbility
## "This creature can't be blocked by [blockers]" (CR 509.1b), as Brushfire Elemental's
## "can't be blocked by creatures with power 2 or less", and with a NotFilter "This creature
## can't be blocked except by [blockers]", as Gingerbrute's "except by creatures with haste":
## a restriction on each blocker, as skulk is, asked by CombatProcedure as blockers are
## declared, with the characteristics they have then. A change afterward undoes no block.
## Each instance restricts on its own. It is not a keyword.

## The creatures that can't block it, matched with this creature's controller as the
## controller and this creature as the source.
@export var blockers: MmFilter


## Whether [param blocker] is one of the creatures that can't block [param attacker], the
## creature with this ability, as they are now.
func keeps_from_blocking(state: MmGameState, attacker: MmGameObject, blocker: MmGameObject) -> bool:
	var context: MmEffectContext = MmEffectContext.new(attacker.controller_id, attacker.id)
	return blockers != null and blockers.matches(state, MmReference.to_object(blocker.id), context)


func describe() -> String:
	return "this creature can't be blocked by some creatures"
