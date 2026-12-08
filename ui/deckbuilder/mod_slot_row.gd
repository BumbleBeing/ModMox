class_name ModSlotRow
extends RefCounted
## A card's Mod Slots as the Inspector draws them: a bubble for each, empty or filled by a
## green chip for a Mod or a red one for a Hex, in the order they were earned. A basic land
## has them like any card (A558). Each bubble is a 16 x 16 sprite from ui/sprites/mod_slots/.
## A Card Face shows none (the user's word, 2026-12-07; until then a row of them stood in the
## black border under its frame).

enum Slot { EMPTY, MOD, HEX }

const FOLDER: String = "res://ui/sprites/mod_slots/"
## A bubble sprite's width and height, and the bubble's inside it: the rest is the air
## between one bubble and the next.
const SPRITE: float = 16.0
const BUBBLE: float = 12.0
const MOD_CHIP: Color = Color("#4cc46a")
const HEX_CHIP: Color = Color("#e5484d")

## The sprites, kept loaded: a canvas only borrows a texture it is handed while drawing.
static var _textures: Array[Texture2D] = []


## What fills each of [param card]'s Mod Slots, in order.
static func slots_of(card: DeckbuilderCard) -> Array[Slot]:
	var result: Array[Slot] = []
	for index: int in card.mod_slots():
		if index >= card.mods.size():
			result.append(Slot.EMPTY)
		else:
			result.append(Slot.HEX if card.mods[index].is_hex else Slot.MOD)
	return result


## The color of a Mod's or a Hex's chip, for whatever is drawn beside the bubbles.
static func color_of(slot: Slot) -> Color:
	return HEX_CHIP if slot == Slot.HEX else MOD_CHIP


static func texture_of(slot: Slot) -> Texture2D:
	if _textures.is_empty():
		for name: String in ["empty", "mod", "hex"]:
			_textures.append(load(FOLDER + name + ".png") as Texture2D)
	return _textures[slot]


## Draws one Mod Slot on [param canvas], from inside its _draw(): its sprite, drawn so that
## the bubble in it is [param diameter] wide around [param middle].
static func draw_bubble(canvas: CanvasItem, middle: Vector2, diameter: float, slot: Slot) -> void:
	var sprite: float = diameter * SPRITE / BUBBLE
	canvas.draw_texture_rect(texture_of(slot), Rect2(middle - Vector2(sprite, sprite) / 2.0, Vector2(sprite, sprite)), false)
