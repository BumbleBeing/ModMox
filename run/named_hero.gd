class_name NamedHero
extends Resource
## A Named Hero (game glossary) as Content: a Hero chosen on Choose your Hero, its name, its
## Hero Color and its Portrait its own (milestone 22), one file each in content/heroes/. Its
## Pain Portrait is drawn beside its Portrait, and the Portrait with its eyes shut is found
## beside it by name (blink_path()), as every breathing Portrait's is. The demo's six have no
## Status and no Starting Item.
## Later (milestone 33): Statuses. Later (milestone 34): Starting Items, and more Heroes.
##
## Saved files leave out values equal to these defaults, so never change a default once
## Heroes exist; add a new property instead.

## The Hero Color of a Hero with none, such as Urza, whose deal favors no color.
const NO_HERO_COLOR: int = -1

## What the Hero is called: its Player Name in a run.
@export var name: String = ""
## Its Hero Color, one of MmCardTypes.CardColor, or NO_HERO_COLOR.
@export_enum("White:0", "Blue:1", "Black:2", "Red:3", "Green:4", "None:-1") var hero_color: int = NO_HERO_COLOR
## Its 32 × 32 Portrait.
@export var portrait: Texture2D
## Its 32 × 32 Pain Portrait, the Portrait hurt, drawn beside it by /draw-portrait.
@export var pain_portrait: Texture2D


## Whether the Hero has a Hero Color.
func has_hero_color() -> bool:
	return hero_color != NO_HERO_COLOR


## Where its Portrait with its eyes shut is: beside its Portrait, named after it
## ("<portrait>_blink.png").
func blink_path() -> String:
	return portrait.resource_path.get_basename() + "_blink.png" if portrait != null else ""


## What is wrong with the Hero as authored, a sentence each, or none.
func problems() -> Array[String]:
	var found: Array[String] = []
	if name.strip_edges() == "":
		found.append("A Hero needs a name.")
	if portrait == null:
		found.append("A Hero needs a Portrait.")
	if pain_portrait == null:
		found.append("A Hero needs a Pain Portrait.")
	if hero_color != NO_HERO_COLOR and not MmCardTypes.CardColor.values().has(hero_color):
		found.append("%d is not a Hero Color." % hero_color)
	return found
