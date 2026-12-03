class_name CanBlockOnlyAbility
extends StaticAbility
## "This creature can block only [attackers]" (CR 509.1b), as the Drone token Station Monitor
## creates says: "This token can block only creatures with flying." A restriction on its own
## blocks, asked by CombatProcedure as blockers are declared, with the characteristics the
## attackers have then. A change afterward undoes no block. It is not a keyword.

## The creatures it may block, matched with this creature's controller as the controller and
## this creature as the source.
@export var attackers: MmFilter


## Whether [param blocker], the creature with this ability, may block [param attacker], as
## they are now.
func may_block(state: MmGameState, blocker: MmGameObject, attacker: MmGameObject) -> bool:
	var context: MmEffectContext = MmEffectContext.new(blocker.controller_id, blocker.id)
	return attackers == null or attackers.matches(state, MmReference.to_object(attacker.id), context)


func describe() -> String:
	return "this creature can block only some creatures"
