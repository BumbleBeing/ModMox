class_name AiManaDemand
extends RefCounted
## What a mana cost asks of the mana that pays it: so many units in all, so many symbols
## that one type alone pays, and its hybrid symbols, which either of two types pays. The
## payment planner asks whether an AiManaSupply covers it, to know what a way of paying
## leaves castable. {X} counts as nothing: a spell with {X} can be cast with X as 0.

## How many units of mana pay it.
var total: int = 0
var _generic: int = 0
## How many symbols each MmMana.Type alone pays, by type.
var _plain: PackedInt32Array = PackedInt32Array([0, 0, 0, 0, 0, 0])
## Each hybrid symbol, as the set of its two types (AiManaSupply.set_of()).
var _hybrids: PackedInt32Array = PackedInt32Array()
## Every set of types that some of its symbols need, and how many symbols only that set
## pays: what is_covered_by() checks.
var _sets: PackedInt32Array = PackedInt32Array()
var _needs: PackedInt32Array = PackedInt32Array()


## What [param cost] asks.
static func of_cost(cost: MmManaCost) -> AiManaDemand:
	return of_owed(cost.generic, cost.symbols, cost.hybrid_symbols)


## What a cost of [param generic] generic mana, [param symbols] and [param hybrids] asks, as
## a PayManaDecision says what is still owed.
static func of_owed(generic: int, symbols: Array[MmMana.Type], hybrids: Array[Vector2i]) -> AiManaDemand:
	var demand: AiManaDemand = new()
	demand._generic = generic
	for symbol: MmMana.Type in symbols:
		demand._plain[symbol] += 1
	for hybrid: Vector2i in hybrids:
		demand._hybrids.append(AiManaSupply.set_of(hybrid.x) | AiManaSupply.set_of(hybrid.y))
	demand._count_needs()
	return demand


## What this and [param other] ask together, as two cards cast one after the other do.
func plus(other: AiManaDemand) -> AiManaDemand:
	var demand: AiManaDemand = new()
	demand._generic = _generic + other._generic
	for type: int in _plain.size():
		demand._plain[type] = _plain[type] + other._plain[type]
	demand._hybrids = _hybrids.duplicate()
	demand._hybrids.append_array(other._hybrids)
	demand._count_needs()
	return demand


## Whether it asks the same as [param other].
func is_like(other: AiManaDemand) -> bool:
	return _generic == other._generic and _plain == other._plain and _hybrids == other._hybrids


## Whether the mana in [param supply] could pay it, each unit paying one symbol it may.
## Exact (Hall's theorem): there are enough units in all, and for every set of types,
## at least as many units that could be one of them as symbols that only they pay.
func is_covered_by(supply: AiManaSupply) -> bool:
	if supply.total < total:
		return false
	for index: int in _sets.size():
		if supply.units_of(_sets[index]) < _needs[index]:
			return false
	return true


## Works out [member _sets] and [member _needs] from the symbols.
func _count_needs() -> void:
	var asked: int = 0
	total = _generic + _hybrids.size()
	for type: int in _plain.size():
		total += _plain[type]
		if _plain[type] > 0:
			asked |= AiManaSupply.set_of(type)
	for hybrid: int in _hybrids:
		asked |= hybrid
	# Every set of types inside the ones asked for, largest first.
	var types: int = asked
	while types > 0:
		var needed: int = 0
		for type: int in _plain.size():
			if (types & AiManaSupply.set_of(type)) != 0:
				needed += _plain[type]
		for hybrid: int in _hybrids:
			if (hybrid & ~types) == 0:
				needed += 1
		if needed > 0:
			_sets.append(types)
			_needs.append(needed)
		types = (types - 1) & asked
