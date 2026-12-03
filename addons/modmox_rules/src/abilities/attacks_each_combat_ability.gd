class_name AttacksEachCombatAbility
extends StaticAbility
## "This creature attacks each combat if able." (CR 508.1d): a requirement on its controller's
## declaration of attackers, as Juggernaut has. While it can attack, its controller's
## declaration must include it (DeclareAttackersDecision.required_ids); a creature that is
## tapped, summoning sick or can't attack is not able to, so nothing is asked of it. Feral, a
## Hex, gives it.


func describe() -> String:
	return "this creature attacks each combat if able"
