class_name AiManaWants
extends RefCounted
## Finds what else a player could spend mana on (AiManaWant), so the payment planner can
## weigh what each way of paying leaves payable. It reads the game as that player sees it:
## their own hand, graveyard and permanents, the cards they may play from exile, and the
## top card of their library while something lets them cast it. A want that costs no mana
## is left out, since every way of paying leaves it payable.


## The cards [param player_id] could cast for mana: the cards in their hand, by any of the
## ways a card may be cast from there, the cards with flashback or escape in their graveyard,
## the cards they may play from exile, and the top card of their library with a permission.
## Copies of one card are one want.
static func spells(state: MmGameState, player_id: int) -> Array[AiManaWant]:
	var wants: Array[AiManaWant] = []
	var player: MmPlayer = state.player(player_id)
	for card: MmGameObject in MmGameObject.sort_by_id(player.hand.objects()):
		_add(wants, _spell(state, player_id, card, true))
	for card: MmGameObject in MmGameObject.sort_by_id(player.graveyard.objects()):
		if CastProcedure.may_be_cast_from_graveyard(state.characteristics_of(card)):
			_add(wants, _spell(state, player_id, card, false))
	for card: MmGameObject in MmGameObject.sort_by_id(state.exile.objects()):
		# Engine ADR 0100 and 0078: with a permission to play it, or its owner's on an adventure.
		if card.may_be_played_by(player_id, state.game_turn) or (card.is_on_adventure and card.owner_id == player_id):
			_add(wants, _spell(state, player_id, card, false))
	var top: MmGameObject = player.library.top()
	if top != null and not CastProcedure.top_of_library_permission(state, player_id, top).is_empty():
		_add(wants, _spell(state, player_id, top, false))  # ADR 0054.
	return wants


## The activated abilities with mana in their cost that [param player_id] could pay for,
## wherever they work from (ManaPayment.sorted_sources_of()): not a mana ability, not Spent,
## and with every other cost payable now. One whose {T} taps [param tapping_source_id], the
## permanent the cost being paid taps, is left out: it is used up either way.
static func abilities(state: MmGameState, player_id: int, tapping_source_id: int) -> Array[AiManaWant]:
	var wants: Array[AiManaWant] = []
	for source: MmGameObject in ManaPayment.sorted_sources_of(state, player_id):
		var source_abilities: Array[MmAbility] = state.characteristics_of(source).abilities
		for index: int in source_abilities.size():
			var ability: ActivatedAbility = source_abilities[index] as ActivatedAbility
			if ability == null or ability.mana_cost == null or ability.is_mana_ability():
				continue
			if not ability.works_in(state, source) or ability.is_spent_on(source, index, state.game_turn) \
					or not ability.is_attachment_allowed(state, source) \
					or not ability.is_condition_met(state, source, player_id) or not ability.can_pay_costs(state, source):
				continue
			var tapped_id: int = ability.tapping_source_id(source)
			if tapped_id != 0 and tapped_id == tapping_source_id:
				continue
			var want: AiManaWant = _want_for(ability.mana_to_pay(state, source))
			if want != null:
				want.tapped_source_id = tapped_id
				_add(wants, want)
	return wants


## What the land [param player_id] may still play this turn would add to their mana: for
## each different land in their hand that would enter untapped, the types its mana could be
## (x, a set as AiManaSupply.set_of() makes) and how many units (y). Empty if they may play
## no land this turn or hold none.
static func lands_to_play(state: MmGameState, player_id: int) -> Array[Vector2i]:
	var lands: Array[Vector2i] = []
	var player: MmPlayer = state.player(player_id)
	# CR 305.2: only in their own main phase, so not once the last one is over.
	if state.active_player_id != player_id or state.step > MmTurn.Step.POSTCOMBAT_MAIN:
		return lands
	for card: MmGameObject in MmGameObject.sort_by_id(player.hand.objects()):
		var characteristics: MmCharacteristics = state.characteristics_of(card)
		if not characteristics.has_card_type(MmCardTypes.CardType.LAND) or characteristics.has_ability(EntersTappedAbility):
			continue
		var made: Vector2i = _made_by_land(state, card, characteristics)
		if not lands.has(made):
			lands.append(made)
	if not lands.is_empty() and player.lands_played_this_turn >= TurnProcedure.land_plays_allowed(state, player):
		lands.clear()
	return lands


## The want casting [param card] is, or null for a land, a card with no cost to pay, or one
## that some way of casting pays no mana for. [param from_hand]: by each way a card may be
## cast from the hand, its Adventure, its bestow cost, its alternative cost and its overload
## cost too (engine ADR 0126); from a graveyard, by each of its flashbacks (engine ADR 0048's
## addendum) and its escape (engine ADR 0131).
static func _spell(state: MmGameState, player_id: int, card: MmGameObject, from_hand: bool) -> AiManaWant:
	var characteristics: MmCharacteristics = state.characteristics_of(card)
	if not card.is_card() or characteristics.has_card_type(MmCardTypes.CardType.LAND):
		return null
	var costs: Array[MmManaCost] = [CastProcedure.least_mana_to_pay(state, player_id, card)]
	if from_hand and characteristics.adventure != null:
		costs.append(CastProcedure.least_mana_to_pay(state, player_id, card, true))
	if from_hand and BestowRules.bestow_of(characteristics) != null:
		costs.append(CastProcedure.least_mana_to_pay(state, player_id, card, false, true))
	if from_hand and CastProcedure.alternative_cost_of(characteristics) != null:
		costs.append(CastProcedure.least_mana_to_pay(state, player_id, card, false, false, true))
	if from_hand and OverloadRules.overload_of(characteristics) != null:
		costs.append(CastProcedure.least_mana_to_pay(state, player_id, card, false, false, false, false, 0, true))
	if card.zone().kind == MmZone.Kind.GRAVEYARD:
		for index: int in range(1, CastProcedure.flashbacks_of(characteristics).size()):
			costs.append(CastProcedure.least_mana_to_pay(state, player_id, card, false, false, false, false, index))
		if CastProcedure.escape_of(characteristics) != null:
			costs.append(CastProcedure.least_mana_to_pay(state, player_id, card, false, false, false, false, 0, false, true))
	var want: AiManaWant = AiManaWant.new()
	for cost: MmManaCost in costs:
		if cost == null:
			continue
		var asked: AiManaDemand = AiManaDemand.of_cost(cost)
		if asked.total == 0:
			return null
		want.ways.append(asked)
	return null if want.ways.is_empty() else want


## The want paying [param cost] is, or null when it is no mana at all.
static func _want_for(cost: MmManaCost) -> AiManaWant:
	if cost == null:
		return null
	var asked: AiManaDemand = AiManaDemand.of_cost(cost)
	if asked.total == 0:
		return null
	var want: AiManaWant = AiManaWant.new()
	want.ways.append(asked)
	return want


## Adds [param want] to [param wants], as one more copy of a want like it if there is one.
static func _add(wants: Array[AiManaWant], want: AiManaWant) -> void:
	if want == null:
		return
	for known: AiManaWant in wants:
		if known.is_like(want):
			known.copies += 1
			return
	wants.append(want)


## The types the mana of the land card [param card] could be once played, and how many
## units: what its mana abilities that cost only {T} add.
static func _made_by_land(state: MmGameState, card: MmGameObject, characteristics: MmCharacteristics) -> Vector2i:
	var types: int = 0
	var most_units: int = 0
	var context: MmEffectContext = MmEffectContext.new(card.owner_id, card.id)
	for ability: MmAbility in characteristics.abilities:
		var activated: ActivatedAbility = ability as ActivatedAbility
		if activated == null or not activated.is_mana_ability() or activated.mana_cost != null \
				or activated.costs.size() != 1 or not activated.has_tap_cost():
			continue
		var units: int = 0
		for effect: MmEffect in activated.effects:
			var add_mana: AddManaEffect = effect as AddManaEffect
			if add_mana == null:
				continue
			for type: MmMana.Type in add_mana.possible_types(state, card):
				types |= AiManaSupply.set_of(type)
			units += add_mana.amount.evaluate(state, context)
		most_units = maxi(most_units, units)
	return Vector2i(types, most_units)
