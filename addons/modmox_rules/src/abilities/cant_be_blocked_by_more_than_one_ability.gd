class_name CantBeBlockedByMoreThanOneAbility
extends StaticAbility
## "This creature can't be blocked by more than one creature", as Wolfrider's Saddle gives
## its equipped creature (CR 509.1b, engine ADR 0118): a restriction on the whole
## declaration of blockers, as menace's is, checked by DeclareBlockersDecision once every
## block is made. With menace as well, no number of blockers obeys both, so nothing can
## block it. It is not a keyword.


func describe() -> String:
	return "this creature can't be blocked by more than one creature"
