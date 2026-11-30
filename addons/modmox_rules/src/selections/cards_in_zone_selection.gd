class_name CardsInZoneSelection
extends MmSelection
## "All [filter] cards from [whose] [zone]", as Raise the Past's "Return all creature cards
## with mana value 2 or less from your graveyard to the battlefield." (engine ADR 0080's fifth
## addendum): each card in that zone of each player [member whose] names, relative to the
## controller, that matches [member filter], players in turn order and each zone in its own
## order, as CardsInZoneValue counts them. A null filter is every card there. In a zone the
## players share, such as exile, a player's cards are those they own, so none is found twice.
## It does not target, so it never keeps a spell from resolving.

@export var zone: MmZone.Kind = MmZone.Kind.GRAVEYARD
@export var whose: MmTrigger.Whose = MmTrigger.Whose.YOU
@export var filter: MmFilter = null


func select(state: MmGameState, context: MmEffectContext) -> Array[MmReference]:
	var found: Array[MmReference] = []
	for player: MmPlayer in state.players:
		if not MmTrigger.is_whose(whose, player.id, context):
			continue
		for card: MmGameObject in state.zone(zone, player.id).objects():
			if card.owner_id != player.id:
				continue  # A shared zone holds every player's cards.
			var candidate: MmReference = MmReference.to_object(card.id)
			if filter == null or filter.matches(state, candidate, context):
				found.append(candidate)
	return found
