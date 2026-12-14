class_name EscapeAbility
extends StaticAbility
## The keyword "Escape—[cost]" (CR 702.138a, engine ADR 0131): its card may be cast from its
## owner's graveyard by paying this cost instead of its mana cost (an alternative cost,
## CR 118.9), with its card type's usual timing, as Satyr's Cunning's "Escape—{2}{R}, Exile
## two other cards from your graveyard." Unlike flashback, it changes nothing about where the
## spell goes as it leaves the stack: an escaped instant or sorcery goes to its owner's
## graveyard, and may escape again. The cost is [member mana_cost], null when it has no mana
## in it, and [member costs], whose choices are asked before the mana is paid, as a flashback
## cost's are (CR 601.2h). A card with flashback too may be cast with either (CR 118.9a).
# Later: "escapes with" and "if it escaped" (CR 702.138b-c) mark the spell as it is cast and
# carry the mark to its permanent, once a permanent card with escape needs them.

## The mana part of the escape cost, or null when it has none.
@export var mana_cost: MmManaCost = null
## Every other part of the escape cost, such as "Exile two other cards from your graveyard".
@export var costs: Array[MmCost] = []


func describe() -> String:
	return "escape (%d other costs)" % costs.size()
