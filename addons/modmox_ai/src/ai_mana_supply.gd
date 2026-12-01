class_name AiManaSupply
extends RefCounted
## Mana that could still be made: so many units, counted by the set of types each could be.
## A Forest is one unit that is green, a land with "{T}: Add {B}, {R}, or {G}." one unit that
## is any of the three, and an artifact tapped for improvise one unit of no type, which pays
## generic mana only. The payment planner asks an AiManaDemand whether a supply covers it.
## A set of types is a number with one bit for each MmMana.Type.

## The bits of the five colors in a set of types.
const COLORS: int = 0b11111

## How many units it holds.
var total: int = 0
var _sets: PackedInt32Array = PackedInt32Array()
var _counts: PackedInt32Array = PackedInt32Array()


## The set holding only [param type], or the empty set for MmMana.NO_TYPE.
static func set_of(type: int) -> int:
	return 0 if type < 0 else 1 << type


## Adds [param units] units that could each be any type in [param types], or takes them
## away when [param units] is negative.
func add(types: int, units: int) -> void:
	if units == 0:
		return
	total += units
	var at: int = _sets.find(types)
	if at == -1:
		_sets.append(types)
		_counts.append(units)
	else:
		_counts[at] += units


func copy() -> AiManaSupply:
	var supply: AiManaSupply = new()
	supply.total = total
	supply._sets = _sets.duplicate()
	supply._counts = _counts.duplicate()
	return supply


## How many units could be of some type in [param types].
func units_of(types: int) -> int:
	var units: int = 0
	for index: int in _sets.size():
		if (_sets[index] & types) != 0:
			units += _counts[index]
	return units


## How many of the five colors some unit could be.
func colors() -> int:
	var made: int = 0
	for index: int in _sets.size():
		if _counts[index] > 0:
			made |= _sets[index]
	var count: int = 0
	for type: MmMana.Type in MmMana.COLORS:
		if (made & set_of(type)) != 0:
			count += 1
	return count


## The colors each unit could be, added up over the units: a land of three colors counts
## three and a Forest one, so keeping the land that makes more colors counts for more.
func color_reach() -> int:
	var reach: int = 0
	for index: int in _sets.size():
		for type: MmMana.Type in MmMana.COLORS:
			if (_sets[index] & set_of(type)) != 0:
				reach += _counts[index]
	return reach
