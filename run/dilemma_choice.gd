class_name DilemmaChoice
extends Resource
## One of a Dilemma's answers (game glossary: Choice), a button under its words reading only
## what the Hero does, and what may happen after it: one fall, or two or more left to chance.
##
## Saved files leave out values equal to these defaults, so never change a default once
## Dilemmas exist; add a new property instead.

@export var words: String = ""
@export var falls: Array[DilemmaFall] = []


## Whether it leaves its Consequences to chance.
func is_left_to_chance() -> bool:
	return falls.size() > 1


## Every Consequence any of its falls may bring, in order.
func every_consequence() -> Array[Consequence]:
	var found: Array[Consequence] = []
	for fall: DilemmaFall in falls:
		found.append_array(fall.consequences)
	return found
