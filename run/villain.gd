class_name Villain
extends Resource
## A Villain (ADR 0024) as Content: who the Hero meets in an encounter. It holds no Rank of
## its own; its Rank is the list of the Stage it is met through. Saved in content/villains/.
##
## Saved files leave out values equal to these defaults, so never change a default once
## Villains exist; add a new property instead.

## How many setups a Villain whose deck grows with the Tier has: one for each Tier.
const TIERS: int = 5

## What the Villain is called on the screen.
@export var name: String = ""
## Its 32 × 32 Portrait.
@export var sprite: Texture2D
## Its 32 × 32 Pain Portrait, the Portrait hurt, drawn beside it by /draw-portrait; null for
## a Villain that has none. Nothing shows it yet.
@export var pain_sprite: Texture2D
## One setup, played at every Tier, or five, one for each Tier. Each is the same resource a
## deck file is, so starting life needs no field here (ADR 0011).
@export var setups: Array[MmPlayerSetup] = []
## The Emblems that are the Villain's own (game ADR 0112), held at every Tier after any its
## setup holds. Each is authored here, in the Villain's file: a name, which is its title,
## and its abilities, and nothing else (ADR 0011).
@export var emblems: Array[MmCardDefinition] = []
## How it plays, when it should play unlike the rest; null for the default.
@export var ai_profile: AiProfile
## Later (the demo's updates, moved from milestone 24): the Spoils only this Villain gives.
@export var spoils: Array[Resource] = []
## Whether it is The Doppelganger (milestone 27, a Unique Villain): it plays a copy of the
## Hero's Active Deck as its encounter starts, Mods and Hexes included, and nothing else of the
## Hero's, and its Portraits are the Hero's own, flipped and darkened. It holds no setup.
@export var copies_hero: bool = false


## The setup the Villain plays at [param tier], from 1 to 5: its setup for that Tier, or with
## Emblems of its own, a copy of that setup holding them after the setup's.
func setup_for_tier(tier: int) -> MmPlayerSetup:
	var setup: MmPlayerSetup = setups[0] if setups.size() == 1 else setups[clampi(tier, 1, TIERS) - 1]
	if emblems.is_empty():
		return setup
	# The setup is a deck file's, shared by everything that loads it, so it is never changed.
	var held: MmPlayerSetup = setup.duplicate() as MmPlayerSetup
	held.emblems = setup.emblems.duplicate()
	held.emblems.append_array(emblems)
	return held


## Why this Villain cannot be played, or "" if it can.
func validate() -> String:
	if copies_hero:
		return "" if setups.is_empty() else "The Doppelganger plays the Hero's deck, so it holds no setup."
	if setups.size() != 1 and setups.size() != TIERS:
		return "A Villain has one setup or %d, not %d." % [TIERS, setups.size()]
	for index: int in emblems.size():
		if emblems[index] == null:
			return "Emblem %d is missing." % index
		if emblems[index].name == "":
			return "Emblem %d needs a title." % index
		if emblems[index].abilities.is_empty():
			return "The Emblem %s needs at least one ability." % emblems[index].name
	return ""
