class_name DecisionClicks
extends RefCounted
## What clicking each object or player answers for a Pending Decision, and the Glow (game
## glossary) drawn from the same map: targets orange-red, mana sources blue, attackers and
## blockers to choose gold, abilities to activate purple, and everything else, such as cards
## that can be cast or played, green. What Auto-tap would tap, in the Tap Preview, or is
## tapping glows in a color of its own, so it does not read as a source to click. A thing
## with a click answer always glows. Cards to discard glow too, but are
## chosen with a CardPicks, which a click on a card of the hand builds.
##
## An object that offers more than one kind of thing has each kind, and its Glow is split
## between the colors of the first two: a permanent with a mana ability and another
## ability is purple and blue.
##
## A creature attacking or blocking glows gold until combat ends, though no decision offers
## it (glow_in_combat(), which the screen calls): alone, or as the second color of a split.
##
## A card in the Hero's graveyard that can be cast with flashback or escape is clicked in the
## Graveyard window, and its pile glows green (game ADR 0049); so is the top card of the
## Hero's library, cast with a permission, in the Library window (game ADR 0055). A card
## whose ability works in the graveyard is clicked there too, and its pile glows purple
## (engine ADR 0094).
##
## A card in hand that can be cast or played, or has an ability used from there, glows too,
## but one click on it answers nothing (A371): what it offers is kept apart, in
## hand_options_of(), for the Drag Card and a double-click.
##
## A mana ability that adds mana of any color offers a row of the Option Menu for each color,
## "Add {W}" to "Add {G}"; while the Hero pays by hand, a color that pays something still
## owed has a green Glow on its row (game ADR 0073).

## AUTO_TAP is never offered: it is the Glow of what Auto-tap would tap or is tapping.
enum Kind { TARGET, MANA, COMBAT, ABILITY, PLAY, OTHER, AUTO_TAP }

const COLORS: Dictionary[Kind, Color] = {
	Kind.TARGET: Color("#ff5a2a"),
	Kind.MANA: Color("#3aa0ff"),
	Kind.COMBAT: Color("#ffc83a"),
	Kind.ABILITY: Color("#b77cff"),
	Kind.PLAY: Color("#7be36a"),
	Kind.OTHER: Color("#7be36a"),
	Kind.AUTO_TAP: Color("#ff6ad5"),
}

## The kinds one object can have together, in the order its Glow shows them.
const SHARED: Array[Kind] = [Kind.PLAY, Kind.ABILITY, Kind.MANA]
## How many colors a Glow shows at most.
const MOST_COLORS: int = 2
## What the Option Menu row of one color of mana of any color reads, with that color's
## symbol: "Add {W}" (game ADR 0073).
const COLOR_ROW: String = "Add {%s}"
## The Option Menu row and the Info Panel text of tapping an artifact for improvise (engine
## ADR 0099), as the user chose them.
const IMPROVISE_ROW: String = "Improvise"
const IMPROVISE_TEXT: String = "Improvise: Tap this artifact to pay {1}."
## The Option Menu row and the Info Panel text of tapping a creature for convoke (engine ADR
## 0113), as the user chose them: "Convoke", or "Convoke {G}" for each color of a creature
## offered as more than one, and "Convoke: Tap this creature to pay {G}." or "{1}".
const CONVOKE_ROW: String = "Convoke"
const CONVOKE_COLOR_ROW: String = "Convoke {%s}"
const CONVOKE_TEXT: String = "Convoke: Tap this creature to pay {%s}."
## The row on a copy's target now, while new targets are chosen for it (engine ADR 0083's
## addendum), as the legend rule's row reads.
const KEEP_TEXT: String = "Keep"

## Player ID → the kind of Glow that player's panel has.
var players: Dictionary[int, Kind] = {}
## While paying a cost: mana type → the answer that spends one unit of it from the pool.
var pool_answers: Dictionary[MmMana.Type, int] = {}
## Player ID → the answer clicking that player's panel gives.
var player_answers: Dictionary[int, int] = {}
## The players a click on whose portrait picks them, or lets them go, as one of several
## targets rather than answering: Forked Bolt's "one or two targets" (engine ADR 0115's third
## addendum, game ADR 0022's addendum). Each glows as a target in [member players].
var pickable_players: Array[int] = []
## Of [member pickable_players], those the Hero has picked so far: the screen fills them in
## from its CardPicks, and each glows white, as a picked permanent does.
var picked_players: Array[int] = []

## Mana types whose pool button glows without taking a press: what Auto-tap is about to
## spend from the pool.
var pool_marks: Array[MmMana.Type] = []

## The Regions of the piles that hold a card a click answers on, the Hero's first, and how
## many answers are not in any pile.
var _piles: Array[String] = []
var _answers_elsewhere: int = 0
## The Region of each pile in _piles → the kind of its Glow.
var _pile_kinds: Dictionary[String, Kind] = {}
## Game Object ID → the ClickOptions clicking it offers, in answer order.
var _options: Dictionary[int, Array] = {}
## Game Object ID of a card in hand → the ClickOptions playing it offers, in answer order.
var _hand_options: Dictionary[int, Array] = {}
## Game Object ID of a card in hand → the ClickOptions its abilities offer, in answer order.
var _hand_abilities: Dictionary[int, Array] = {}
## Game Object ID → the kinds of Glow it has, in the order they are shown.
var _kinds: Dictionary[int, Array] = {}


## The clicks and Glow for [param decision] as the player whose [param view] this is sees
## it. A null decision (nobody is asking the viewer anything) offers and glows nothing.
static func of(decision: MmPendingDecision, view: MmPlayerView) -> DecisionClicks:
	var clicks: DecisionClicks = DecisionClicks.new()
	if decision == null:
		return clicks
	if decision is PriorityDecision:
		var actions: Array[MmAction] = (decision as PriorityDecision).actions
		for index: int in actions.size():
			var object_id: int = object_of(actions[index])
			if object_id == -1:
				continue
			if actions[index] is ActivateAbilityAction:
				clicks._add_ability(index, actions[index] as ActivateAbilityAction, view)
			else:
				clicks._add_play(index, actions[index], view)
	elif decision is PayManaDecision:
		var actions: Array[MmAction] = (decision as PayManaDecision).actions
		var pool: Array = view.mana_pools.get(view.viewer_id, [])
		for index: int in actions.size():
			var spend: PayWithManaAction = actions[index] as PayWithManaAction
			if actions[index] is ImproviseAction:
				clicks._add_improvise(index, actions[index] as ImproviseAction)
			elif actions[index] is ConvokeAction:
				clicks._add_convoke(index, actions[index] as ConvokeAction, actions)
			elif spend == null:
				clicks._add_ability(index, actions[index] as ActivateAbilityAction, view,
					decision as PayManaDecision)
			elif spend.unit_index < pool.size():
				var type: MmMana.Type = (pool[spend.unit_index] as MmMana).type
				if not clicks.pool_answers.has(type):
					clicks.pool_answers[type] = index
	elif decision is ChooseTargetDecision:
		var candidates: Array[MmReference] = (decision as ChooseTargetDecision).candidates
		# Engine ADR 0083's addendum, the user's words: a copy's target now reads "Keep".
		var kept: int = (decision as ChooseNewTargetDecision).kept if decision is ChooseNewTargetDecision else -1
		for index: int in candidates.size():
			if candidates[index].is_player():
				clicks.players[candidates[index].id] = Kind.TARGET
				clicks.player_answers[candidates[index].id] = index
			else:
				clicks.glow_as(candidates[index].id, Kind.TARGET)
				clicks._options[candidates[index].id] = [ClickOption.new(index, KEEP_TEXT if index == kept else "Target")]
		clicks._find_piles(candidates, view)
	elif decision is ChooseObjectDecision:
		# Chosen as a spell or ability resolves, and clicked as a target is.
		var choices: Array[MmReference] = (decision as ChooseObjectDecision).candidates
		for index: int in choices.size():
			clicks.glow_as(choices[index].id, Kind.TARGET)
			clicks._options[choices[index].id] = [ClickOption.new(index, "Choose")]
		# Engine ADR 0080: a card chosen from among the cards just milled is in a graveyard,
		# so its window opens, as for a target there (game ADR 0032).
		clicks._find_piles(choices, view)
	elif decision is ChooseLegendToKeepDecision:
		# CR 704.5j: one click keeps that legend, and the rest go.
		var legends: Array[int] = (decision as ChooseLegendToKeepDecision).candidate_ids
		for index: int in legends.size():
			clicks.glow_as(legends[index], Kind.TARGET)
			clicks._options[legends[index]] = [ClickOption.new(index, "Keep")]
	elif decision is DivideCombatDamageDecision:
		clicks._add_references((decision as DivideCombatDamageDecision).recipients, Kind.TARGET)
	elif decision is DeclareBlockersDecision:
		clicks._add_ids((decision as DeclareBlockersDecision).candidate_blocker_ids, Kind.COMBAT)
	elif decision is DeclareAttackersDecision:
		clicks._add_ids((decision as DeclareAttackersDecision).candidate_ids, Kind.COMBAT)
	elif decision is ChooseCardsToDiscardDecision:
		clicks._add_ids((decision as ChooseCardsToDiscardDecision).candidate_ids, Kind.OTHER)
	elif decision is ChooseTargetsDecision:
		# "Up to two targets": picked one click at a time with a CardPicks, answered by the
		# pick that leaves nothing more to pick or by the pass button. Cards in a graveyard,
		# as Blood Fountain's, are picked in its window, which opens by itself (game ADR
		# 0032's addendum).
		# A player, as Forked Bolt's "one or two targets" may be, is picked on their portrait
		# (game ADR 0022's addendum), and never taken for the object with the same ID number.
		var candidates: Array[MmReference] = (decision as ChooseTargetsDecision).candidates
		var targetable: Array[int] = []
		for candidate: MmReference in candidates:
			if candidate.is_player():
				clicks.players[candidate.id] = Kind.TARGET
				clicks.pickable_players.append(candidate.id)
			else:
				targetable.append(candidate.id)
		clicks._add_ids(targetable, Kind.TARGET)
		clicks._find_piles(candidates, view)
	elif decision is ChoosePermanentsDecision:
		# Picked one click at a time with a CardPicks, and confirmed with the pass button.
		clicks._add_ids((decision as ChoosePermanentsDecision).candidate_ids, Kind.OTHER)
	elif decision is ChooseCardsInLibraryDecision:
		# Selected in the Hero's Library window with a CardPicks, and confirmed with the
		# pass button. The window opens by itself, even with nothing to find (game ADR 0058).
		clicks._add_ids((decision as ChooseCardsInLibraryDecision).candidate_ids, Kind.OTHER)
		clicks._piles.append("hero_library")
		clicks._pile_kinds["hero_library"] = Kind.OTHER
	return clicks


## The Regions of the piles holding a card that a click answers on, such as
## "hero_graveyard": each glows, and its Zone Window is where the card is clicked.
func piles() -> Array[String]:
	return _piles


## The kind of the Glow of the pile in Region [param key]: TARGET for a target there, PLAY
## for a card to cast from there.
func pile_kind_of(key: String) -> Kind:
	return _pile_kinds.get(key, Kind.TARGET)


## Whether every answer is a card in a pile, so that nothing on the board can be clicked
## and the windows of those piles open by themselves.
func is_only_in_piles() -> bool:
	return not _piles.is_empty() and _answers_elsewhere == 0


## What glows while Auto-tap (game glossary) is paying for the Hero, a tap at a time: the
## sources [param left] has still to tap, and the pool mana it has still to spend. Nothing
## takes a click.
static func of_payment(left: PaymentPlan) -> DecisionClicks:
	var clicks: DecisionClicks = DecisionClicks.new()
	for object_id: int in left.source_ids:
		clicks.glow_as(object_id, Kind.AUTO_TAP)
	clicks.pool_marks = left.pool_types.duplicate()
	return clicks


## Finds which piles [param candidates] are in. Only a graveyard can hold one so far.
func _find_piles(candidates: Array[MmReference], view: MmPlayerView) -> void:
	var found: Dictionary[String, bool] = {}
	for candidate: MmReference in candidates:
		var key: String = ""
		for player_id: int in view.graveyards:
			for card: MmObjectView in view.graveyards[player_id]:
				if candidate.is_object() and card.id == candidate.id:
					key = EncounterLayout.pile_key(MmZone.Kind.GRAVEYARD, player_id == view.viewer_id)
		if key == "":
			_answers_elsewhere += 1
		else:
			found[key] = true
	for key: String in ["hero_graveyard", "villain_graveyard"]:
		if found.has(key):
			_piles.append(key)
			_pile_kinds[key] = Kind.TARGET


## The Game Object [param action] is about, or -1 for one about none (passing, or spending
## pool mana).
static func object_of(action: MmAction) -> int:
	if action is PlayLandAction:
		return (action as PlayLandAction).object_id
	if action is CastSpellAction:
		return (action as CastSpellAction).object_id
	if action is ActivateAbilityAction:
		return (action as ActivateAbilityAction).object_id
	if action is ImproviseAction:
		return (action as ImproviseAction).object_id
	if action is ConvokeAction:
		return (action as ConvokeAction).object_id
	return -1


static func color_of(kind: Kind) -> Color:
	return COLORS[kind]


## The Glow of a held card that letting go would play: its color, much lighter (A375).
static func bright_color_of(kind: Kind) -> Color:
	return COLORS[kind].lightened(0.55)


## The kinds of Glow Game Object [param object_id] has, in the order they are shown; none
## if it does not glow.
func kinds_of(object_id: int) -> Array[Kind]:
	var found: Array[Kind] = []
	found.assign(_kinds.get(object_id, []))
	return found


## The colors of Game Object [param object_id]'s Glow: none, one, or two for something
## that offers more than one kind of thing. With [param is_bright] each is the lighter
## color of a held card.
func colors_of(object_id: int, is_bright: bool = false) -> Array[Color]:
	var colors: Array[Color] = []
	for kind: Kind in kinds_of(object_id).slice(0, MOST_COLORS):
		colors.append(bright_color_of(kind) if is_bright else color_of(kind))
	return colors


## The colors of Game Object [param object_id]'s Glow while the Tap Preview (game glossary)
## shows [param plan]: as colors_of(), but the blue of mana is taken from what the plan
## leaves alone, and is Auto-tap's color on what it would tap. Everything else it offers
## keeps its color, so a permanent with an ability stays purple.
func preview_colors_of(object_id: int, plan: PaymentPlan) -> Array[Color]:
	var colors: Array[Color] = []
	for kind: Kind in kinds_of(object_id):
		if kind != Kind.MANA:
			colors.append(color_of(kind))
		elif plan.taps(object_id):
			colors.append(color_of(Kind.AUTO_TAP))
	return colors.slice(0, MOST_COLORS)


## Every Game Object that glows.
func glowing_ids() -> Array[int]:
	var ids: Array[int] = []
	ids.assign(_kinds.keys())
	return ids


## Makes Game Object [param object_id] glow as [param kind] alone, whatever it glowed as.
func glow_as(object_id: int, kind: Kind) -> void:
	_kinds[object_id] = [kind]


## Makes Game Object [param object_id], a creature attacking or blocking, glow gold after
## whatever else it glows as: what a click on it does keeps the first place, and with two
## such kinds its gold is not shown. Gold offers nothing, so no click answer comes with it.
## Call it once everything the decision offers has its kinds.
func glow_in_combat(object_id: int) -> void:
	var kinds: Array = _kinds.get(object_id, [])
	if not kinds.has(Kind.COMBAT):
		kinds.append(Kind.COMBAT)
	_kinds[object_id] = kinds


## What letting go of the card in hand that is Game Object [param object_id] offers:
## nothing, one thing, or several for the Option Menu. The ways to play it come first, each
## reading "Cast Hill Giant" or "Play Forest", then its abilities as they are printed.
func hand_options_of(object_id: int) -> Array[ClickOption]:
	var found: Array[ClickOption] = []
	found.assign(_hand_options.get(object_id, []) + _hand_abilities.get(object_id, []))
	return found


## What clicking Game Object [param object_id] offers: nothing, one answer, or several for
## the Option Menu.
func options_of(object_id: int) -> Array[ClickOption]:
	var found: Array[ClickOption] = []
	found.assign(_options.get(object_id, []))
	return found


## Every Game Object a click answers something on.
func clickable_ids() -> Array[int]:
	var ids: Array[int] = []
	ids.assign(_options.keys())
	return ids


## An ability that [param answer] activates: a permanent's is clicked on it, an Emblem's or
## a Potion's on its entry in its window, one of a card in hand is offered when the card is
## let go, and one of a card in the graveyard is clicked in the Graveyard window (engine ADR
## 0094). One color of mana of any color reads "Add {W}" and, while the Hero pays
## [param paying] by hand, glows when that color pays something still owed (game ADR 0073).
func _add_ability(answer: int, action: ActivateAbilityAction, view: MmPlayerView,
		paying: PayManaDecision = null) -> void:
	var text: String = "Ability %d" % (action.ability_index + 1)
	var is_mana: bool = false
	var permanent: MmObjectView = _find(view.battlefield, action.object_id)
	var in_hand: MmObjectView = _find(view.hand, action.object_id)
	# An Emblem or a Potion, used from its window (ADR 0032).
	var emblem: MmObjectView = _find(view.command, action.object_id)
	var potion: MmObjectView = _find(view.potions, action.object_id)
	var held: MmObjectView = emblem if emblem != null else potion
	var dead: MmObjectView = _find(view.graveyards.get(view.viewer_id, []), action.object_id)
	var seen: MmObjectView = permanent if permanent != null else (in_hand if in_hand != null else held)
	if seen == null:
		seen = dead
	if seen != null and action.ability_index < seen.abilities.size() and seen.abilities[action.ability_index] is ActivatedAbility:
		var ability: ActivatedAbility = seen.abilities[action.ability_index]
		is_mana = ability.is_mana_ability()
		# A row of the Option Menu reads as the ability is printed on the card.
		var noun: String = AbilityText.self_noun(seen.card_types, seen.name, seen.abilities)
		if held != null:
			noun = CardLook.noun_of(CardLook.Kind.EMBLEM if emblem != null else CardLook.Kind.POTION)
		text = AbilityText.option_of(ability, noun, action.mana_type, seen.granting_names.get(action.ability_index, ""))
	var option: ClickOption = ClickOption.new(answer, text, is_mana)
	if action.mana_type != MmMana.NO_TYPE:
		option.mana_type = action.mana_type
		option.row_text = COLOR_ROW % MmMana.SYMBOLS[action.mana_type as MmMana.Type]
		# At priority every color can be chosen, so none glows (game ADR 0073).
		option.has_glow = paying != null and ManaPayment.symbol_paid_by(action.mana_type as MmMana.Type,
			paying.remaining_symbols, paying.remaining_generic, paying.remaining_hybrid_symbols) != ManaPayment.CANNOT_PAY
	# What the Hero holds and can use now is green, as a card to play is (A537).
	_add_kind(action.object_id, Kind.MANA if is_mana else (Kind.PLAY if held != null else Kind.ABILITY))
	if permanent != null or held != null:
		_append(_options, action.object_id, option)
	elif in_hand != null:
		_append(_hand_abilities, action.object_id, option)
	elif dead != null:
		_add_to_pile(option, action.object_id, MmZone.Kind.GRAVEYARD, Kind.ABILITY)


## Tapping an artifact for improvise (engine ADR 0099), which [param answer] does: clicked on
## the artifact, which glows blue as a mana source does, and a row of its own beside any mana
## ability it has.
func _add_improvise(answer: int, action: ImproviseAction) -> void:
	var option: ClickOption = ClickOption.new(answer, IMPROVISE_TEXT, true)
	option.row_text = IMPROVISE_ROW
	_add_kind(action.object_id, Kind.MANA)
	_append(_options, action.object_id, option)


## Tapping a creature for convoke (engine ADR 0113), which [param answer] does: clicked on
## the creature, which glows blue as a mana source does, with a row of its own beside any
## mana ability it has, one for each color when it is offered as more than one among
## [param actions].
func _add_convoke(answer: int, action: ConvokeAction, actions: Array[MmAction]) -> void:
	var symbol: String = "1" if action.mana_type == MmMana.NO_TYPE else MmMana.SYMBOLS[action.mana_type as MmMana.Type]
	var option: ClickOption = ClickOption.new(answer, CONVOKE_TEXT % symbol, true)
	var ways: int = 0
	for other: MmAction in actions:
		if other is ConvokeAction and (other as ConvokeAction).object_id == action.object_id:
			ways += 1
	option.row_text = CONVOKE_COLOR_ROW % symbol if ways > 1 else CONVOKE_ROW
	_add_kind(action.object_id, Kind.MANA)
	_append(_options, action.object_id, option)


## Casting a card or playing it as a land, which [param answer] does. A card in the
## graveyard is cast with flashback or escape, and the top card of the library cast or played
## as a land with a permission, each clicked in its pile's window (game ADR 0049, 0055).
func _add_play(answer: int, action: MmAction, view: MmPlayerView) -> void:
	var object_id: int = object_of(action)
	var verb: String = "Play" if action is PlayLandAction else "Cast"
	_add_kind(object_id, Kind.PLAY)
	var card_name: String = EncounterSnapshot.name_in(view, object_id)
	var dead: MmObjectView = _find(view.graveyards.get(view.viewer_id, []), object_id)
	if dead != null:
		_add_pile_play(answer, object_id, _graveyard_row(dead, card_name, action as CastSpellAction), MmZone.Kind.GRAVEYARD)
		return
	if _find(view.libraries.get(view.viewer_id, []), object_id) != null:
		_add_pile_play(answer, object_id, "%s %s from the top of your library" % [verb, card_name], MmZone.Kind.LIBRARY)
		return
	var exiled: MmObjectView = _find(view.exiles.get(view.viewer_id, []), object_id)
	if exiled != null and (exiled.is_on_adventure or exiled.playable_by_player_id == view.viewer_id):
		# Engine ADR 0078, game ADR 0079: cast from the Exile window, as flashback is; and a
		# card exiled to be played (engine ADR 0100), a land "Play Mountain from exile", in
		# the user's words (game ADR 0101).
		_add_pile_play(answer, object_id, "%s %s from exile" % [verb, card_name], MmZone.Kind.EXILE)
		return
	var cast: CastSpellAction = action as CastSpellAction
	var in_hand: MmObjectView = _find(view.hand, object_id)
	if cast != null and cast.as_adventure and in_hand != null and in_hand.adventure != null:
		card_name = in_hand.adventure.name  # "Cast Gift of the Fae", after "Cast Faerie Guidemother".
	if cast != null and cast.is_bestowed:
		# Engine ADR 0089, the user's words: "Cast Nimbus Naiad with bestow", after "Cast
		# Nimbus Naiad", as "Cast Echo with flashback" reads.
		_append(_hand_options, object_id, ClickOption.new(answer, "Cast %s with bestow" % card_name))
		return
	if cast != null and cast.is_for_alternative_cost:
		# Engine ADR 0093, the user's words: "Cast Zahid, Djinn of the Lamp for its
		# alternative cost", after "Cast Zahid, Djinn of the Lamp".
		_append(_hand_options, object_id, ClickOption.new(answer, "Cast %s for its alternative cost" % card_name))
		return
	if cast != null and cast.is_overloaded:
		# Engine ADR 0126, the user's words: "Cast Rise and Shine with overload", after "Cast
		# Rise and Shine", as "Cast Nimbus Naiad with bestow" reads.
		_append(_hand_options, object_id, ClickOption.new(answer, "Cast %s with overload" % card_name))
		return
	var choice: AdditionalCostAbility = null if cast == null or in_hand == null else _additional_cost_choice(in_hand)
	if choice is KickerAbility and cast.is_for_other_additional_cost:
		# Engine ADR 0086's third addendum, the user's words: "Cast Cinderclasm with kicker",
		# after "Cast Cinderclasm", as "Cast Nimbus Naiad with bestow" reads.
		_append(_hand_options, object_id, ClickOption.new(answer, "Cast %s with kicker" % card_name))
		return
	if choice != null and (cast.is_for_other_additional_cost or not choice.is_optional):
		# Engine ADR 0086's second addendum, the user's words: "Cast Bayou Groff by sacrificing a
		# creature" and "Cast Bayou Groff by paying {3}".
		_append(_hand_options, object_id, ClickOption.new(answer, "Cast %s by %s" % [card_name,
			AbilityText.additional_cost_choice_words(choice, cast.is_for_other_additional_cost)]))
		return
	_append(_hand_options, object_id, ClickOption.new(answer, "%s %s" % [verb, card_name]))


## The row casting [param card], named [param card_name], from the graveyard: for its escape
## cost "Cast Satyr's Cunning with escape", in the user's words (engine ADR 0131, game ADR
## 0049's addendum), and otherwise with flashback (_flashback_row()).
static func _graveyard_row(card: MmObjectView, card_name: String, cast: CastSpellAction) -> String:
	if cast != null and cast.is_escaped:
		return "Cast %s with escape" % card_name
	return _flashback_row(card, card_name, cast)


## The row casting [param card], named [param card_name], with flashback reads: "Cast Echo
## with flashback", or for a card with more than one flashback each row with that flashback's
## own words, as the card prints them, in the user's words: "Cast Deep Analysis with
## flashback—{1}{U}, Pay 3 life" and "Cast Deep Analysis with flashback—{1} plus its mana
## cost" (engine ADR 0048's addendum).
static func _flashback_row(card: MmObjectView, card_name: String, cast: CastSpellAction) -> String:
	var flashbacks: Array[FlashbackAbility] = []
	for ability: MmAbility in card.abilities:
		if ability is FlashbackAbility:
			flashbacks.append(ability as FlashbackAbility)
	var index: int = 0 if cast == null else cast.flashback_index
	if flashbacks.size() < 2 or index >= flashbacks.size():
		return "Cast %s with flashback" % card_name
	var noun: String = AbilityText.self_noun(card.card_types, card.name, card.abilities)
	var words: String = AbilityText.of_ability(flashbacks[index], noun)
	return "Cast %s with %s" % [card_name, words.left(1).to_lower() + words.substr(1)]


## The additional cost of [param card] that offers a choice, "[costs] or [the other costs]",
## or null for a card with none.
static func _additional_cost_choice(card: MmObjectView) -> AdditionalCostAbility:
	for ability: MmAbility in card.abilities:
		var additional: AdditionalCostAbility = ability as AdditionalCostAbility
		if additional != null and additional.has_choice():
			return additional
	return null


## A card cast from the Hero's pile of [param zone_kind]: it is clicked in that pile's
## window, and the pile glows green.
func _add_pile_play(answer: int, object_id: int, text: String, zone_kind: MmZone.Kind) -> void:
	_add_to_pile(ClickOption.new(answer, text), object_id, zone_kind, Kind.PLAY)


## Offers [param option] on [param object_id], a card of the Hero's in the pile of
## [param zone_kind], which then glows [param kind] unless something before gave it a Glow.
func _add_to_pile(option: ClickOption, object_id: int, zone_kind: MmZone.Kind, kind: Kind) -> void:
	_append(_options, object_id, option)
	var key: String = EncounterLayout.pile_key(zone_kind, true)
	if not _piles.has(key):
		_piles.append(key)
		_pile_kinds[key] = kind
		_answers_elsewhere += 1  # Passing, at least: the window waits for a click on the pile.


## Gives [param object_id] the Glow of [param kind] beside any it has, kept in the order
## of SHARED.
func _add_kind(object_id: int, kind: Kind) -> void:
	var kinds: Array = _kinds.get(object_id, [])
	if kinds.has(kind):
		return
	kinds.append(kind)
	kinds.sort_custom(func(a: Kind, b: Kind) -> bool: return SHARED.find(a) < SHARED.find(b))
	_kinds[object_id] = kinds


static func _append(options: Dictionary[int, Array], object_id: int, option: ClickOption) -> void:
	if not options.has(object_id):
		options[object_id] = []
	(options[object_id] as Array).append(option)


## The card [param object_id] among [param zone]'s, which may hold nulls for cards unseen
## (a library), or null.
static func _find(zone: Array, object_id: int) -> MmObjectView:
	for entry: Variant in zone:
		var seen: MmObjectView = entry as MmObjectView
		if seen != null and seen.id == object_id:
			return seen
	return null


func _add_ids(ids: Array[int], kind: Kind) -> void:
	for id: int in ids:
		glow_as(id, kind)


func _add_references(references: Array[MmReference], kind: Kind) -> void:
	for reference: MmReference in references:
		if reference.is_player():
			players[reference.id] = kind
		else:
			glow_as(reference.id, kind)
