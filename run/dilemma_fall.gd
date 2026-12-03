class_name DilemmaFall
extends Resource
## What happened after a Choice of a Dilemma (milestone 27): its words telling it, the word on
## its one button, its Consequences and a picture of its own. A Choice that leaves its
## Consequences to chance has two or more falls, each with its odds; one that does not has one.
##
## Saved files leave out values equal to these defaults, so never change a default once
## Dilemmas exist; add a new property instead.

## Out of a hundred, how likely this fall is among its Choice's.
@export var odds: int = 100
## What happened, as the Hero reads it once the Choice is made. It may hold a Dilemma's
## stand-ins, such as {stake}.
@export_multiline var words: String = ""
## The word on the one button under the words, such as "Continue".
@export var button: String = "Continue"
## A Magic card's name, for its art, or "" for none of its own.
@export var art: String = ""
## A Villain, for its Portrait, or null for none of its own.
@export var portrait: Villain = null
@export var consequences: Array[Consequence] = []


## Whether it has a picture of its own, in place of its Dilemma's.
func has_picture() -> bool:
	return art != "" or portrait != null
