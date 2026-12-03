class_name SpellsCastThisTurnValue
extends MmValue
## "The number of spells [players] have cast this turn", as Reverberating Summons's "At the
## beginning of each combat, if you've cast two or more spells this turn, this enchantment
## becomes a 3/3 Monk creature with haste" counts under a ValueAtLeastCondition (engine ADR
## 0095's third addendum): added up over every player selected, from the count each keeps
## (MmPlayer.spells_cast_this_turn), which holds every spell they cast this turn, from
## wherever it was cast (CR 601.2i), never a copy, which is not cast (CR 707.10), and which a
## new turn clears.

@export var players: MmSelection


func evaluate(state: MmGameState, context: MmEffectContext) -> int:
	var total: int = 0
	for found: MmReference in players.select(state, context):
		if found.is_player():
			total += state.player(found.id).spells_cast_this_turn
	return total
