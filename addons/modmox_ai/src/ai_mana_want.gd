class_name AiManaWant
extends RefCounted
## Something else a player could spend mana on: a card they could cast, or an activated
## ability they could pay for. The payment planner counts the wants each way of paying
## leaves payable (AiPaymentSearch). Timing is not weighed: a sorcery counts in the other
## player's turn too.

## What each way of paying for it asks, as a card with an Adventure has two.
var ways: Array[AiManaDemand] = []
## How many alike the player has, as two copies of one card in hand.
var copies: int = 1
## The permanent whose own {T} is in its cost, or 0. Tapped for mana it pays for nothing,
## and its own mana never pays for it (CR 107.5).
var tapped_source_id: int = 0


## The least mana any way of paying for it takes.
func least() -> int:
	var least_total: int = ways[0].total
	for way: AiManaDemand in ways:
		least_total = mini(least_total, way.total)
	return least_total


## The first of its [member ways] that [param supply] could pay together with [param spent],
## what is already set aside for other wants, or null. [param spent] may be null.
func way_paid_by(supply: AiManaSupply, spent: AiManaDemand = null) -> AiManaDemand:
	for way: AiManaDemand in ways:
		var asked: AiManaDemand = way if spent == null else spent.plus(way)
		if asked.is_covered_by(supply):
			return asked
	return null


## Whether it is paid for the same ways as [param other].
func is_like(other: AiManaWant) -> bool:
	if tapped_source_id != other.tapped_source_id or ways.size() != other.ways.size():
		return false
	for index: int in ways.size():
		if not ways[index].is_like(other.ways[index]):
			return false
	return true
