class_name ConvokeAbility
extends StaticAbility
## The keyword convoke (CR 702.51a, engine ADR 0113): "Your creatures can help cast this
## spell. Each creature you tap while casting this spell pays for {1} or one mana of that
## creature's color." It works only as its card is cast: while the spell's mana is paid, each
## untapped creature its caster controls may be tapped to pay one generic mana or one mana of
## a color it has (ConvokeAction), never a {C} symbol, since colorless is no color. Tapping
## one is not its {T}, so a creature with summoning sickness may (CR 302.6). Cost reductions
## are taken off first (CR 601.2f), and the spell's mana value never changes (CR 202.3). A
## second instance changes nothing (CR 702.51c). It does nothing on the battlefield.


func describe() -> String:
	return "convoke"
