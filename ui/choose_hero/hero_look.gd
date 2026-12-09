class_name HeroLook
extends RefCounted
## What Choose your Hero shows of a Hero (milestone 22): its name, its Portrait, which pips are
## lit, and its Emblems and Starting Items, each a picture and a name. The demo's Heroes have
## no Emblem and no Starting Item, so both lists are empty and the screen reads "None".
## Later (milestones 33 and 34): a Status's Emblems and Barred Armor Slots, and Starting Items.

## The pips' letters, in WUBRG order, each a Hero Color's place in it.
const PIPS: Array[String] = ["w", "u", "b", "r", "g"]


## One entry of a list: a picture and a name.
class Entry extends RefCounted:
	var name: String
	var picture: Texture2D

	func _init(entry_name: String, entry_picture: Texture2D) -> void:
		name = entry_name
		picture = entry_picture


var name: String = ""
var portrait: Texture2D = null
## The letters of the pips lit, in WUBRG order: the Hero Color's alone, or all five for a
## Hero with none, whose first offer of Packs favors no color.
var lit_pips: Array[String] = []
var emblems: Array[Entry] = []
var starting_items: Array[Entry] = []


## How [param hero] is shown.
static func of(hero: NamedHero) -> HeroLook:
	var look: HeroLook = HeroLook.new()
	look.name = hero.name
	look.portrait = hero.portrait
	look.lit_pips = [PIPS[hero.hero_color]] as Array[String] if hero.has_hero_color() else PIPS.duplicate()
	return look
