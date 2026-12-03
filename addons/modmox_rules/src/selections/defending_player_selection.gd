class_name DefendingPlayerSelection
extends MmSelection
## "Defending player" (CR 506.2), as Tormentor's Helm says, and "the player that creature is
## attacking", as Raid Bombardment says: one on one there is one defending player, and every
## attacker attacks them (game ADR 0040, engine ADR 0017's third addendum). Nothing outside
## combat, before attackers are declared or after combat ends.
# Later: the player or planeswalker one creature attacks, once there are planeswalkers or
# more than one opponent (ADR 0001).


func select(state: MmGameState, _context: MmEffectContext) -> Array[MmReference]:
	var found: Array[MmReference] = []
	if state.combat.defending_player_id != MmGameState.NO_PLAYER:
		found.append(MmReference.to_player(state.combat.defending_player_id))
	return found
