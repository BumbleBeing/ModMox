class_name CantAttackAbility
extends StaticAbility
## "This creature can't attack." (CR 508.1a): a restriction on its controller's declaration of
## attackers, so it is never among them, as Cooped Up gives what it enchants with
## CantBlockAbility: "Enchanted creature can't attack or block." It is not a keyword, so
## unlike defender (CR 702.3b) nothing that looks for defender sees it.


func describe() -> String:
	return "this creature can't attack"
