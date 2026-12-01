class_name EmblemPicture
extends RefCounted
## What an Emblem is drawn with, as said by what granted it (game ADR 0112): a Magic card's
## art, or a sprite, 32 × 32 pixel art drawn with hard edges. An Armor's Emblem is drawn with
## its Armor Icon, and a Villain's with the art of the card of the Villain's name, or with its
## Portrait when there is no such art. An Emblem granted no picture keeps its own art, named
## after its file (ADR 0033).

## The card art to draw, as ArtLibrary names it; "" when a sprite is drawn.
var art_key: String = ""
## The sprite to draw in place of art; null when art is drawn.
var sprite: Texture2D = null


## The art of the card whose art is named [param key].
static func of_art(key: String) -> EmblemPicture:
	var picture: EmblemPicture = EmblemPicture.new()
	picture.art_key = key
	return picture


## [param texture], an Armor Icon or a Portrait.
static func of_sprite(texture: Texture2D) -> EmblemPicture:
	var picture: EmblemPicture = EmblemPicture.new()
	picture.sprite = texture
	return picture


## The picture of an Emblem [param armor] grants: its Armor Icon.
static func of_armor(armor: Armor) -> EmblemPicture:
	return of_sprite(armor.icon)


## The picture of an Emblem [param villain] holds: the art of the Magic card of its name,
## which is also what its own file is named after, or its Portrait when Content has no art
## for such a card.
static func of_villain(villain: Villain) -> EmblemPicture:
	for key: String in [ArtLibrary.card_key(villain.name), villain.resource_path.get_file().get_basename()]:
		if ArtLibrary.shared().has_art(key):
			return of_art(key)
	return of_sprite(villain.sprite)


## Adds to [param pictures] the picture of each Emblem the [param worn] Armor grants.
static func add_armor(pictures: Dictionary[MmCardDefinition, EmblemPicture], worn: Array[Armor]) -> void:
	for armor: Armor in worn:
		for condition: StartingCondition in armor.starting_conditions:
			var granting: EmblemStartingCondition = condition as EmblemStartingCondition
			if granting != null and granting.emblem != null:
				pictures[granting.emblem] = of_armor(armor)


## Adds to [param pictures] the picture of each Emblem that is [param villain]'s own.
static func add_villain(pictures: Dictionary[MmCardDefinition, EmblemPicture], villain: Villain) -> void:
	if villain.emblems.is_empty():
		return
	var picture: EmblemPicture = of_villain(villain)
	for emblem: MmCardDefinition in villain.emblems:
		pictures[emblem] = picture
