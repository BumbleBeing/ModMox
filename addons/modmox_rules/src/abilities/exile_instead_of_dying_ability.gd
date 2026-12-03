class_name ExileInsteadOfDyingAbility
extends StaticAbility
## "If this creature would die, exile it instead" (CR 614.1a), as Gloomshrieker says: the
## lasting form of ExileInsteadOfDyingEffect's replacement. While its creature is on the
## battlefield, it generates an ExileInsteadOfDyingReplacementEffect locked to that creature,
## so whatever would put it into a graveyard from the battlefield (CR 700.4) puts it into
## exile instead. It never died, so its "dies" abilities never trigger.


## The replacement effect this ability generates for its creature as it would leave the
## battlefield.
func replacement() -> ExileInsteadOfDyingReplacementEffect:
	return ExileInsteadOfDyingReplacementEffect.new()


func describe() -> String:
	return "exile instead of dying"
