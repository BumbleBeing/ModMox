class_name MmMana
extends RefCounted
## One unit of mana in a mana pool (CR 106), remembering what produced it (ADR 0013).

## Saved card files store these as numbers: never change or reuse a value, only add new ones.
enum Type { WHITE = 0, BLUE = 1, BLACK = 2, RED = 3, GREEN = 4, COLORLESS = 5 }

## The letter used for each type in mana symbols, such as the R in {R}.
const SYMBOLS: Dictionary[Type, String] = {
	Type.WHITE: "W", Type.BLUE: "U", Type.BLACK: "B", Type.RED: "R", Type.GREEN: "G", Type.COLORLESS: "C",
}
## The five colors of mana in WUBRG order (CR 105.1, 106.1a), as "one mana of any color"
## offers them (ADR 0072).
const COLORS: Array[Type] = [Type.WHITE, Type.BLUE, Type.BLACK, Type.RED, Type.GREEN]
## No type of mana, where one may have been chosen: an activation of an ability that does
## not add mana of any color (ADR 0072).
const NO_TYPE: int = -1

var type: Type
## The object whose ability produced this mana.
var source_object_id: int


func _init(mana_type: Type, source_id: int) -> void:
	type = mana_type
	source_object_id = source_id


## The type of mana of [param color], as a creature tapped for convoke pays it (CR 702.51a,
## engine ADR 0113).
static func of_color(color: MmCardTypes.CardColor) -> Type:
	match color:
		MmCardTypes.CardColor.WHITE:
			return Type.WHITE
		MmCardTypes.CardColor.BLUE:
			return Type.BLUE
		MmCardTypes.CardColor.BLACK:
			return Type.BLACK
		MmCardTypes.CardColor.RED:
			return Type.RED
	return Type.GREEN


func describe() -> String:
	return "%s from object %d" % [Type.find_key(type), source_object_id]
