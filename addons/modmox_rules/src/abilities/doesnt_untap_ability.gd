class_name DoesntUntapAbility
extends StaticAbility
## "This creature doesn't untap during your untap step." (CR 502.3), as Dramatic Accusation
## gives what it enchants: "Enchanted creature doesn't untap during its controller's untap
## step." Every untap step of its controller leaves the permanent as it is for as long as it
## has the ability, unlike a Skipped Untap, which only the next one uses (ADR 0092's second
## addendum). Anything else may still untap it, and a stun counter on it is never removed,
## since it never would untap (CR 122.1d).


func describe() -> String:
	return "this permanent doesn't untap during your untap step"
