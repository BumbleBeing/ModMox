class_name MmGameState
extends RefCounted
## Everything true about an encounter at one moment: players, zones, Game Objects, the
## Game RNG and the event log. Changes happen only through perform() (ADR 0007).

const NO_PLAYER: int = -1

## Players indexed by ID. Exactly two (ADR 0001).
var players: Array[MmPlayer] = []
var battlefield: MmZone = MmZone.new(MmZone.Kind.BATTLEFIELD)
## The top of the stack is its last object.
var stack: MmZone = MmZone.new(MmZone.Kind.STACK)
var exile: MmZone = MmZone.new(MmZone.Kind.EXILE)
var command: MmZone = MmZone.new(MmZone.Kind.COMMAND)
var game_rng: MmRng
var starting_player_id: int = NO_PLAYER
## The count of all turns begun by either player; 0 during the pregame.
var game_turn: int = 0
var active_player_id: int = NO_PLAYER
var step: MmTurn.Step = MmTurn.Step.NONE
## The current combat; empty outside combat.
var combat: MmCombat = MmCombat.new()
## Whether the encounter has ended (CR 104), and who won: MmGameState.NO_PLAYER for a draw.
var is_over: bool = false
var winner_id: int = NO_PLAYER
## Triggered abilities waiting to be put on the stack, in the order they triggered.
var pending_triggers: Array[PendingTrigger] = []
## Delayed triggered abilities waiting for their event, in the order they were created
## (CR 603.7, engine ADR 0103). Each triggers once and is gone.
var delayed_triggers: Array[DelayedTrigger] = []
## Continuous effects created by resolved spells and abilities, until they end (CR 611.2).
var continuous_effects: Array[ActiveContinuousEffect] = []
## Replacement and prevention effects created by resolved spells and abilities, in the
## order they were created, until they end or are used up (ADR 0019).
var replacement_effects: Array[ActiveReplacementEffect] = []
## The batch waiting for a replacement choice, or null (A143). Nothing else can be
## performed until it is answered.
var suspended_batch: SuspendedBatch = null
## ADR 0056: each time an ability resolved this turn, in order. Cleared as each turn begins.
var _ability_resolutions: Array[AbilityResolution] = []
## ADR 0095: every permanent put into a graveyard from the battlefield this turn, by the ID
## it had there, in the order they went. Each is found as it last existed with
## object_or_last_known(). Cleared as each turn begins.
var _died_this_turn: Array[int] = []
## Engine ADR 0095's fourth addendum: every permanent that left the battlefield this turn, for
## any zone, by the ID it had there, in the order they went. Cleared as each turn begins.
var _left_battlefield_this_turn: Array[int] = []
## Engine ADR 0050's fourth addendum: every spell cast this turn, frozen as it became cast
## (CR 601.2i), by its ID on the stack, in the order cast. Cleared as each turn begins.
var _spells_cast_this_turn: Dictionary[int, MmGameObject] = {}
## CR 615.12: the Game Turn in which damage can't be prevented, as Stomp says; 0 for none.
## Read with can_damage_be_prevented().
var damage_unpreventable_in_game_turn: int = 0
## CR 500.7: the players who are to take extra turns, in the order the turns were added. The
## last is taken first. Read with next_extra_turn_player_id().
var _extra_turns: Array[int] = []
## Every event performed, in order. Read-only outside perform(). Events never change once
## applied, so copies of the state share them.
var event_log: Array[MmEvent] = []

var _objects: Dictionary[int, MmGameObject] = {}
var _run_cards: Dictionary[int, MmRunCard] = {}
## The Card Identity of each card by its flattened Card Definition, which a copy of the card
## shares (copiable_values_of()), so the copy can be traced back to it.
var _card_ids_by_definition: Dictionary[MmCardDefinition, int] = {}
var _next_object_id: int = 1
var _next_card_id: int = 1
var _next_batch: int = 0
## Objects that have left the battlefield, frozen with their last-known information.
var _departed: Dictionary[int, MmGameObject] = {}
## ADR 0018: the layer engine's results for the battlefield and command zone, kept until
## the next event. Not game state: copies start without it.
var _layer_results: Dictionary[int, MmCharacteristics] = {}
var _layer_results_valid: bool = false
var _computing_layers: bool = false
## What each Card Definition asked about so far has printed (printed_of()), frozen and shared:
## a definition never changes during an encounter (conventions, hard rule 7). Not game state
## either, but a copy starts with what was worked out so far.
var _printed: Dictionary[MmCardDefinition, MmCharacteristics] = {}
## What an overloaded spell of each Card Definition asked about so far has
## (overloaded_of()), frozen and shared as _printed's are (engine ADR 0126).
var _overloaded: Dictionary[MmCardDefinition, MmCharacteristics] = {}


## Builds the starting state of an encounter, or an empty state when [param setup] is null
## (used only by duplicate_state()).
func _init(setup: MmEncounterSetup) -> void:
	if setup == null:
		return
	game_rng = MmRng.for_game(setup.encounter_seed)
	players.append(MmPlayer.new(MmEncounterSetup.HERO_PLAYER_ID, setup.hero))
	players.append(MmPlayer.new(MmEncounterSetup.VILLAIN_PLAYER_ID, setup.villain))
	# CR 103.2: each deck becomes its owner's library, in deck order until shuffled.
	# This is the game's starting state rather than a change, so it is not an event.
	for player: MmPlayer in players:
		var player_setup: MmPlayerSetup = _setup_of(setup, player)
		for run_card: MmRunCard in player_setup.deck:
			var card_id: int = _next_card_id
			_next_card_id += 1
			_run_cards[card_id] = run_card
			var flattened: MmCardDefinition = run_card.flatten()
			_card_ids_by_definition[flattened] = card_id
			player.library.insert(create_object(card_id, player.id, flattened), MmZone.BOTTOM)
	# ADR 0011 and CR 114: each player's Emblems start in the command zone. An Emblem is not
	# a card, so it has no Card Identity.
	for player: MmPlayer in players:
		var player_setup: MmPlayerSetup = _setup_of(setup, player)
		for emblem: MmCardDefinition in player_setup.emblems:
			command.insert(create_object(MmGameObject.NO_CARD, player.id, emblem), MmZone.BOTTOM)
	# ADR 0036: Potions start there too, after every Emblem, each knowing its place in its
	# owner's list.
	for player: MmPlayer in players:
		var player_setup: MmPlayerSetup = _setup_of(setup, player)
		for index: int in player_setup.potions.size():
			var potion: MmGameObject = create_object(MmGameObject.NO_CARD, player.id, player_setup.potions[index])
			potion.potion_index = index
			command.insert(potion, MmZone.BOTTOM)


## An independent copy of this state: changing one never affects the other. Used for undo
## checkpoints and, later, AI lookahead.
func duplicate_state() -> MmGameState:
	var copy: MmGameState = MmGameState.new(null)
	for player: MmPlayer in players:
		copy.players.append(player.duplicate_without_objects())
	var original_zones: Array[MmZone] = _all_zones()
	var copied_zones: Array[MmZone] = copy._all_zones()
	for index: int in original_zones.size():
		for game_object: MmGameObject in original_zones[index].objects():
			var copied: MmGameObject = game_object.duplicate_object()
			copy._objects[copied.id] = copied
			copied_zones[index].insert(copied, MmZone.BOTTOM)
	copy.game_rng = game_rng.duplicate_stream()
	copy.starting_player_id = starting_player_id
	copy.game_turn = game_turn
	copy.active_player_id = active_player_id
	copy.step = step
	copy.combat = combat.duplicate_combat()
	copy.is_over = is_over
	copy.winner_id = winner_id
	copy.pending_triggers = pending_triggers.duplicate()  # Pending triggers never change.
	copy.delayed_triggers = delayed_triggers.duplicate()  # Nor do delayed ones.
	copy._departed = _departed.duplicate()  # Departed objects are frozen.
	copy._ability_resolutions = _ability_resolutions.duplicate()  # Resolutions never change.
	copy._died_this_turn = _died_this_turn.duplicate()
	copy._left_battlefield_this_turn = _left_battlefield_this_turn.duplicate()
	copy._spells_cast_this_turn = _spells_cast_this_turn.duplicate()  # Frozen, so shared.
	copy.damage_unpreventable_in_game_turn = damage_unpreventable_in_game_turn
	copy._extra_turns = _extra_turns.duplicate()
	copy._next_batch = _next_batch
	copy.continuous_effects = continuous_effects.duplicate()  # Active effects never change.
	copy.replacement_effects = replacement_effects.duplicate()  # Nor do these.
	copy.suspended_batch = null if suspended_batch == null else suspended_batch.copy_for(copy)
	copy.event_log = event_log.duplicate()
	copy._run_cards = _run_cards.duplicate()  # Run Cards are read-only during an encounter.
	copy._card_ids_by_definition = _card_ids_by_definition.duplicate()  # So are their definitions.
	copy._next_object_id = _next_object_id
	copy._next_card_id = _next_card_id
	copy._printed = _printed.duplicate()  # Kept characteristics never change.
	copy._overloaded = _overloaded.duplicate()
	return copy


## ADR 0020: re-deals the cards [param viewer_id] cannot see, for a Simulation Copy. The
## other player's hand and library are pooled and dealt back at random into the same
## places, and so is the viewer's own library, so every zone keeps its size and objects keep
## their IDs. The pool is sorted before shuffling, so two states that differ only in how
## those cards are arranged are re-dealt identically. This builds an imagined state rather
## than changing the game, so like the starting state (CR 103.2) it is not an event.
## Only what the viewer's Player View hides is re-dealt: a Known Card, in a library or the
## other player's hand (ADR 0057), or a top card the viewer may look at (ADR 0054), stays
## where it is, and the pool is the rest. With [param is_searching], the viewer is looking
## through their own library (ADR 0057), so it is not re-dealt at all; the cards of
## [param looked_at_ids], which a pending surveil shows them (ADR 0068), stay too.
func randomize_hidden_cards(viewer_id: int, rng: MmRng, is_searching: bool = false, looked_at_ids: Array[int] = []) -> void:
	var other: MmPlayer = opponent_of(viewer_id)
	var unseen: Array[MmGameObject] = []
	for card: MmGameObject in other.hand.objects():
		if not card.is_known_to(viewer_id):
			unseen.append(card)
	unseen.append_array(_unseen_in_library(other.id, viewer_id))
	_redeal(unseen, rng)
	if not is_searching:
		var unseen_own: Array[MmGameObject] = []
		for card: MmGameObject in _unseen_in_library(viewer_id, viewer_id):
			if not looked_at_ids.has(card.id):
				unseen_own.append(card)
		_redeal(unseen_own, rng)


## The IDs of the cards in [param owner_id]'s library that [param viewer_id] sees: their
## Known Cards, the top card while it is the viewer's own and they may look at it, and the
## top card while it is revealed to everyone.
func seen_library_ids(owner_id: int, viewer_id: int) -> Dictionary[int, bool]:
	var seen: Dictionary[int, bool] = {}
	var library: MmZone = player(owner_id).library
	for card: MmGameObject in library.objects():
		if card.is_known_to(viewer_id):
			seen[card.id] = true
	if not library.is_empty() and (reveals_library_top(owner_id) or (owner_id == viewer_id and sees_library_top(viewer_id))):
		seen[library.top().id] = true
	return seen


## Whether [param player_id] may look at the top card of their own library now: while they
## control a permanent with LookAtTopOfLibraryAbility, except while a spell is being cast
## from the top of that library, until it becomes cast (ADR 0054).
func sees_library_top(player_id: int) -> bool:
	return _controls_ability(player_id, LookAtTopOfLibraryAbility) and not _is_casting_from_library(player_id)


## Whether [param owner_id] plays with the top card of their library revealed now: while they
## control a permanent with RevealTopOfLibraryAbility, except while a spell is being cast from
## the top of that library, until it becomes cast (ADR 0054's addendum).
func reveals_library_top(owner_id: int) -> bool:
	return _controls_ability(owner_id, RevealTopOfLibraryAbility) and not _is_casting_from_library(owner_id)


func _controls_ability(player_id: int, ability_class: Script) -> bool:
	for permanent: MmGameObject in battlefield.objects():
		if permanent.controller_id == player_id and characteristics_of(permanent).has_ability(ability_class):
			return true
	return false


## Whether a spell owned by [param player_id] is being cast from their library: until it
## becomes cast, its owner sees no new top card (ADR 0054).
func _is_casting_from_library(player_id: int) -> bool:
	for item: MmGameObject in stack.objects():
		if item.is_being_cast_from_library and item.owner_id == player_id:
			return true
	return false


func _unseen_in_library(owner_id: int, viewer_id: int) -> Array[MmGameObject]:
	var seen: Dictionary[int, bool] = seen_library_ids(owner_id, viewer_id)
	var unseen: Array[MmGameObject] = []
	for card: MmGameObject in player(owner_id).library.objects():
		if not seen.has(card.id):
			unseen.append(card)
	return unseen


func player(id: int) -> MmPlayer:
	return players[id]


## The other player. Encounters are strictly 1v1 (ADR 0001).
func opponent_of(id: int) -> MmPlayer:
	return players[1 - id]


## Both players, starting player first (CR 101.4 turn order).
func turn_order() -> Array[MmPlayer]:
	assert(starting_player_id != NO_PLAYER, "The starting player has not been determined yet.")
	return [player(starting_player_id), opponent_of(starting_player_id)]


## The zone of [param kind] owned by [param owner_id] (MmZone.NO_OWNER for shared zones).
## Where [param card], a spell, goes as it leaves the stack for its owner's graveyard: there,
## or into exile if it was cast with flashback (CR 702.34a), which replaces every way it
## could leave, or cast by an effect that exiles it instead of putting it into a graveyard
## (engine ADR 0104). Nothing else could apply instead, so no one is asked (CR 616.1).
func graveyard_from_stack(card: MmGameObject) -> MmZone:
	return exile if card.cast_with_flashback or card.exiled_instead_of_graveyard else player(card.owner_id).graveyard


func zone(kind: MmZone.Kind, owner_id: int) -> MmZone:
	match kind:
		MmZone.Kind.LIBRARY:
			return player(owner_id).library
		MmZone.Kind.HAND:
			return player(owner_id).hand
		MmZone.Kind.GRAVEYARD:
			return player(owner_id).graveyard
		MmZone.Kind.BATTLEFIELD:
			return battlefield
		MmZone.Kind.STACK:
			return stack
		MmZone.Kind.EXILE:
			return exile
	return command


## The Game Object with [param id], or null if it no longer exists.
func object(id: int) -> MmGameObject:
	return _objects.get(id, null) as MmGameObject


## The Run Card a card came from, for presentation and rewards. Null for an object that is
## not a card.
func run_card_of(game_object: MmGameObject) -> MmRunCard:
	return run_card(game_object.card_id)


## The Run Card with Card Identity [param card_id], or null if there is none.
func run_card(card_id: int) -> MmRunCard:
	return _run_cards.get(card_id, null) as MmRunCard


## The Card Identity of the card whose definition [param definition] is: for a copy of a
## spell, and the token a copy becomes or a token copy of a permanent, which share the
## copied card's definition (copiable_values_of()), the card that was copied.
## MmGameObject.NO_CARD for a Token Definition or anything else no card was made from.
## For presentation, such as calling a copy by its card's Modded Name.
func card_id_made_from(definition: MmCardDefinition) -> int:
	return _card_ids_by_definition.get(definition, MmGameObject.NO_CARD)


## The current characteristics of [param game_object]. The only place, together with
## MmCharacteristics.printed(), that reads a Card Definition's fields (ADR 0009). What it
## answers with may be shared and kept: copy() it before changing anything.
func characteristics_of(game_object: MmGameObject) -> MmCharacteristics:
	if game_object.last_known_characteristics != null:
		return game_object.last_known_characteristics  # CR 608.2h
	if game_object.definition == null:
		# CR 113.7a: an ability on the stack has no characteristics of its own beyond what
		# the GUI needs to name it.
		var ability_view: MmCharacteristics = MmCharacteristics.new()
		ability_view.name = "%s ability" % game_object.source_name
		return ability_view
	var holder: MmZone = game_object.zone()
	if holder != battlefield and holder != command:
		return LayerEngine.outside_the_battlefield(self, game_object)
	# ADR 0018: worked out for everything at once, layer by layer, and kept until the next
	# event. While that is happening, this answers with the layers applied so far.
	if not _computing_layers and not _layer_results_valid:
		_layer_results = LayerEngine.compute(self)
		_layer_results_valid = true
	if _layer_results.has(game_object.id):
		return _layer_results[game_object.id]
	return printed_of(game_object.definition)


## What [param definition] has printed (MmCharacteristics.printed()), worked out the first
## time it is asked about and kept, since a definition never changes during an encounter. It
## is shared and its lists are read-only: copy() it before changing anything.
func printed_of(definition: MmCardDefinition) -> MmCharacteristics:
	var kept: MmCharacteristics = _printed.get(definition, null)
	if kept == null:
		kept = MmCharacteristics.printed(definition)
		kept.freeze()
		_printed[definition] = kept
	return kept


## What an overloaded spell of [param definition] has (CR 702.96a, engine ADR 0126): its
## printed characteristics with every "target" of its spell ability changed to "each"
## (OverloadRules.overloaded_characteristics()), worked out the first time it is asked about
## and kept, as printed_of()'s are. It is shared and its lists are read-only.
func overloaded_of(definition: MmCardDefinition) -> MmCharacteristics:
	var kept: MmCharacteristics = _overloaded.get(definition, null)
	if kept == null:
		kept = OverloadRules.overloaded_characteristics(definition)
		kept.freeze()
		_overloaded[definition] = kept
	return kept


## The copiable values of [param game_object] (CR 707.2), as a copy of it is made: what its
## definition gives it, before any continuous effect, counter or status. A token's Token
## Definition (CR 111.3), or a card as its Run Card's Modifications made it (ADR 0004). For
## a permanent a copy effect has made a copy of something, what that effect fixed, its
## exception included (CR 707.9b): the latest such effect's, which applies last (CR 613.7).
## Null for an ability on the stack, which has none (CR 113.7a). The definition is never
## changed (ADR 0004), so a copy shares it, and a copy of the copy has the same values.
func copiable_values_of(game_object: MmGameObject) -> MmCardDefinition:
	var copying: ActiveContinuousEffect = _copy_effect_on(game_object)
	return game_object.definition if copying == null else copying.copied_values


## For a permanent a copy effect has made a copy of something: what its copiable values were
## first made from, a card's definition or a Token Definition, however many copies lie
## between. Null for anything else. For presentation, such as drawing it as what it copies.
func copied_from(game_object: MmGameObject) -> MmCardDefinition:
	var copying: ActiveContinuousEffect = _copy_effect_on(game_object)
	return null if copying == null else copying.copied_from


## CR 302.6: whether [param game_object] is a creature whose controller has not controlled
## it continuously since their most recent turn began. Such a creature cannot attack or pay
## {T} in a cost. A creature with haste never is, for these rules.
func is_summoning_sick(game_object: MmGameObject) -> bool:
	var characteristics: MmCharacteristics = characteristics_of(game_object)
	if game_object.zone() != battlefield or not characteristics.has_card_type(MmCardTypes.CardType.CREATURE):
		return false
	if characteristics.has_ability(HasteAbility):
		return false  # CR 702.10b
	return game_object.controlled_since_game_turn >= player(game_object.controller_id).latest_turn_game_turn


## Performs [param event] through the pipeline: replacement, then apply, then log, then
## triggers (ADR 0007). For callers that cannot stop for a decision (A145).
func perform(event: MmEvent) -> void:
	perform_together([event])


## Performs [param events] as one simultaneous batch (ADR 0017), as state-based actions and
## combat damage are (CR 704.3, 510.2). Triggers are looked for once, after all of them.
## For callers that cannot stop for a decision: nothing they perform may need a replacement
## choice (A145).
func perform_together(events: Array[MmEvent]) -> void:
	perform_resumably(events)
	# Later: make each such caller resumable when a card first replaces its events, as
	# Island Sanctuary would the draw step's draw.
	assert(suspended_batch == null, "A replacement choice came up where the engine cannot stop for one.")


## Performs [param events] as one batch, stopping part-way if a replacement choice is
## needed (A143). The caller must then check is_batch_suspended() and stop too; the batch
## carries on when choose_replacement_effect() is answered.
func perform_resumably(events: Array[MmEvent]) -> void:
	assert(suspended_batch == null, "A batch is waiting for a replacement choice.")
	_next_batch += 1
	_continue_batch(SuspendedBatch.new(_next_batch, TriggerDetection.observers(self), events))


## Whether a batch is waiting for a replacement choice.
func is_batch_suspended() -> bool:
	return suspended_batch != null


## The replacement choice the suspended batch is waiting for (CR 616.1).
func replacement_decision() -> ChooseReplacementEffectDecision:
	var event: MmEvent = suspended_batch.next_event()
	return ChooseReplacementEffectDecision.new(ReplacementRules.affected_player_id(self, event), event, suspended_batch.choices)


## Drops a batch that is waiting for a replacement choice, so that what it still had to do
## never happens. For a concession (CR 104.3a), which ends the encounter whatever is waiting.
func abandon_suspended_batch() -> void:
	suspended_batch = null


## Applies option [param index] of the replacement decision, and carries on with the batch.
func choose_replacement_effect(index: int) -> void:
	var batch: SuspendedBatch = suspended_batch
	suspended_batch = null
	_replace_next(batch, batch.choices[index])
	_continue_batch(batch)


## The object with [param id], or its frozen last-known version if it has left the
## battlefield (CR 608.2h) or is a Potion used up (ADR 0036's addendum), or a spell cast this turn that has left the stack as it became
## cast (engine ADR 0050's fourth addendum), or null.
func object_or_last_known(id: int) -> MmGameObject:
	var live: MmGameObject = object(id)
	if live != null:
		return live
	if _departed.has(id):
		return _departed[id]
	return _spells_cast_this_turn.get(id, null) as MmGameObject


## Cache only, for LayerEngine: answer characteristics queries from [param in_progress]
## while the layers are being applied.
func begin_layer_computation(in_progress: Dictionary[int, MmCharacteristics]) -> void:
	_layer_results = in_progress
	_computing_layers = true


## Cache only, for LayerEngine: the layers are all applied.
func end_layer_computation() -> void:
	_computing_layers = false


## Event-only: the next timestamp (CR 613.7). Object IDs come from the same counter, so an
## object's ID is its first timestamp (A117, A127), and an Aura or Equipment takes a new one
## each time it becomes attached (CR 613.7e), using up an ID.
func next_timestamp() -> int:
	var timestamp: int = _next_object_id
	_next_object_id += 1
	return timestamp


## Event-only: a continuous effect starts.
func add_continuous_effect(active: ActiveContinuousEffect) -> void:
	continuous_effects.append(active)


## Event-only: a replacement or prevention effect starts.
func add_replacement_effect(active: ActiveReplacementEffect) -> void:
	replacement_effects.append(active)


## Event-only: [param amount] of the shield created at [param timestamp] is used. It ends
## once nothing is left.
func use_replacement_effect(timestamp: int, amount: int) -> void:
	for index: int in replacement_effects.size():
		var active: ActiveReplacementEffect = replacement_effects[index]
		if active.timestamp == timestamp:
			var left: int = active.remaining - amount
			if left > 0:
				replacement_effects[index] = active.with_remaining(left)
			else:
				replacement_effects.remove_at(index)
			return
	assert(false, "No replacement effect has timestamp %d." % timestamp)


## Event-only: every replacement effect with [param duration] ends. Returns how many did.
func end_replacement_effects(duration: CreateContinuousEffect.Duration) -> int:
	var staying: Array[ActiveReplacementEffect] = []
	for active: ActiveReplacementEffect in replacement_effects:
		if active.duration != duration:
			staying.append(active)
	var ending: int = replacement_effects.size() - staying.size()
	replacement_effects = staying
	return ending


## Event-only: the continuous effect a resolved spell or ability created at
## [param timestamp] ends (ADR 0109).
func end_continuous_effect(timestamp: int) -> void:
	var staying: Array[ActiveContinuousEffect] = []
	for active: ActiveContinuousEffect in continuous_effects:
		if not (active.is_locked and active.timestamp == timestamp):
			staying.append(active)
	continuous_effects = staying


## Event-only: every continuous effect with [param duration] ends. Returns how many did.
func end_continuous_effects(duration: CreateContinuousEffect.Duration) -> int:
	var ending: int = 0
	var staying: Array[ActiveContinuousEffect] = []
	for active: ActiveContinuousEffect in continuous_effects:
		if active.duration == duration:
			ending += 1
		else:
			staying.append(active)
	continuous_effects = staying
	return ending


## Event-only: records a triggered ability that has triggered.
func add_pending_trigger(pending: PendingTrigger) -> void:
	pending_triggers.append(pending)


## Event-only: a pending trigger goes on the stack or is removed.
func remove_pending_trigger(pending: PendingTrigger) -> void:
	pending_triggers.erase(pending)


## Event-only: records a delayed triggered ability just created (engine ADR 0103).
func add_delayed_trigger(delayed: DelayedTrigger) -> void:
	delayed_triggers.append(delayed)


## Event-only: a delayed triggered ability has triggered, and is gone (CR 603.7c).
func remove_delayed_trigger(delayed: DelayedTrigger) -> void:
	delayed_triggers.erase(delayed)


## How many times ability [param ability_index] of the object [param source_object_id] has
## resolved this turn (ADR 0056). The object may have left the battlefield since.
func times_resolved_this_turn(source_object_id: int, ability_index: int) -> int:
	var count: int = 0
	for resolution: AbilityResolution in _ability_resolutions:
		if resolution.is_of(source_object_id, ability_index):
			count += 1
	return count


## Event-only: ability [param ability_index] of the object [param source_object_id] has
## resolved.
func record_ability_resolution(source_object_id: int, ability_index: int) -> void:
	_ability_resolutions.append(AbilityResolution.new(source_object_id, ability_index))


## Event-only: a new turn forgets the abilities that resolved in the last one.
func clear_ability_resolutions() -> void:
	_ability_resolutions.clear()


## The IDs of the permanents put into a graveyard from the battlefield this turn, the
## creatures among them having died (CR 700.4, ADR 0095), in the order they went. Each has
## left, so find it as it last existed with object_or_last_known().
func died_this_turn() -> Array[int]:
	return _died_this_turn.duplicate()


## Event-only: the permanent [param object_id] has been put into a graveyard from the
## battlefield.
func record_death(object_id: int) -> void:
	_died_this_turn.append(object_id)


## The IDs of the permanents that left the battlefield this turn, for any zone, tokens too, in
## the order they went: revolt's "a permanent left the battlefield under your control this
## turn" (engine ADR 0095's fourth addendum). Each has left, so find it as it last existed with
## object_or_last_known().
func left_battlefield_this_turn() -> Array[int]:
	return _left_battlefield_this_turn.duplicate()


## Event-only: the permanent [param object_id] has left the battlefield.
func record_leaving_battlefield(object_id: int) -> void:
	_left_battlefield_this_turn.append(object_id)


## The spells cast this turn, each frozen as it became cast (CR 601.2i), in the order cast,
## by every player: "if you've cast another instant or sorcery spell this turn" (engine ADR
## 0050's fourth addendum). Its controller is who cast it.
func spells_cast_this_turn() -> Array[MmGameObject]:
	var spells: Array[MmGameObject] = []
	spells.assign(_spells_cast_this_turn.values())
	return spells


## The spell the object [param object_id] is or was, frozen as it became cast this turn
## (CR 601.2i): the object itself while it is a spell cast this turn, on the stack or since
## gone, or for a permanent that a cast spell became, that spell (CR 608.3,
## MmGameObject.cast_spell_object_id), whether the permanent is still on the battlefield or
## has left it. Null for anything that no player cast this turn, a copy of a spell among them
## (CR 707.10) (engine ADR 0083's fifth addendum).
func cast_spell_of(object_id: int) -> MmGameObject:
	if _spells_cast_this_turn.has(object_id):
		return _spells_cast_this_turn[object_id]
	var found: MmGameObject = object_or_last_known(object_id)
	if found == null or found.cast_spell_object_id == 0:
		return null
	return _spells_cast_this_turn.get(found.cast_spell_object_id, null) as MmGameObject


## Event-only: keeps the spell [param spell], frozen with its characteristics now, as it
## becomes cast.
func record_spell_cast(spell: MmGameObject) -> void:
	var kept: MmGameObject = spell.duplicate_object()
	kept.freeze_last_known(characteristics_of(spell))
	_spells_cast_this_turn[spell.id] = kept


## Event-only: a new turn forgets the spells cast in the last one.
func clear_spells_cast() -> void:
	_spells_cast_this_turn.clear()


## Event-only: a new turn forgets what died, and what left the battlefield, in the last one.
func clear_deaths() -> void:
	_died_this_turn.clear()
	_left_battlefield_this_turn.clear()


## Event-only: keeps [param leaving], frozen, as it leaves the battlefield or a graveyard, or
## as a Potion is used up (ADR 0036's addendum), with the batch it left in.
func record_departure(leaving: MmGameObject) -> void:
	leaving.departed_in_batch = _next_batch
	_departed[leaving.id] = leaving


## The objects that left the battlefield or a graveyard, or were Potions used up, in the
## same batch as [param departed], itself among them, in ID order, as they last existed (CR
## 603.10a). None for an object that has not left.
func departed_with(departed: MmGameObject) -> Array[MmGameObject]:
	var found: Array[MmGameObject] = []
	if departed.departed_in_batch == 0:
		return found
	var ids: Array[int] = _departed.keys()
	ids.sort()
	for id: int in ids:
		if _departed[id].departed_in_batch == departed.departed_in_batch:
			found.append(_departed[id])
	return found


## Draws [param count] cards for a player, one at a time from the top (CR 121.2), each
## offered to replacement effects first (engine ADR 0097).
func draw_cards(player_id: int, count: int) -> void:
	for _index: int in count:
		perform(DrawCardEvent.new(player_id))


## The event of [param player_id] drawing their top card now.
func draw_event(player_id: int) -> MmEvent:
	var drawer: MmPlayer = player(player_id)
	if drawer.library.is_empty():
		# CR 121.4: the attempt is recorded, and the player loses at the next check (704.5b).
		return EmptyLibraryDrawEvent.new(player_id)
	return ZoneChangeEvent.new(drawer.library.top(), drawer.hand, MmZone.BOTTOM, ZoneChangeEvent.Reason.DRAW)


## Event-only: the encounter ends with [param winning_player_id] winning, or
## MmGameState.NO_PLAYER for a draw.
func end_encounter(winning_player_id: int) -> void:
	is_over = true
	winner_id = winning_player_id


## Event-only (and initial setup): creates a Game Object with the next free ID.
func create_object(card_id: int, owner_id: int, definition: MmCardDefinition) -> MmGameObject:
	var created: MmGameObject = MmGameObject.new(_next_object_id, card_id, owner_id, definition)
	_next_object_id += 1
	_objects[created.id] = created
	return created


## Whether damage can be prevented right now: false for the rest of a Game Turn in which a
## DamageCantBePreventedEffect resolved (CR 615.12).
func can_damage_be_prevented() -> bool:
	return damage_unpreventable_in_game_turn == 0 or damage_unpreventable_in_game_turn != game_turn


## Event-only: damage can't be prevented in [param in_game_turn] (CR 615.12).
func forbid_damage_prevention_in(in_game_turn: int) -> void:
	damage_unpreventable_in_game_turn = in_game_turn


## Event-only: [param player_id] takes an extra turn after this one, before any extra turn
## added earlier (CR 500.7).
func add_extra_turn(player_id: int) -> void:
	_extra_turns.append(player_id)


## Event-only: the next extra turn begins, so it is no longer to come.
func take_extra_turn() -> void:
	assert(not _extra_turns.is_empty(), "No extra turn is to come.")
	_extra_turns.pop_back()


## The player who takes the next extra turn, the one added last (CR 500.7), or NO_PLAYER when
## none is to come.
func next_extra_turn_player_id() -> int:
	return NO_PLAYER if _extra_turns.is_empty() else _extra_turns.back()


## Event-only: the object has left its zone and stops existing (CR 400.7).
func retire_object(game_object: MmGameObject) -> void:
	_objects.erase(game_object.id)


## A hash of the whole state, equal for two states exactly when they match.
func fingerprint() -> String:
	var lines: PackedStringArray = PackedStringArray()
	lines.append("starting player %d" % starting_player_id)
	lines.append("game turn %d active %d step %d" % [game_turn, active_player_id, step])
	lines.append("game rng %s" % game_rng.describe_state())
	lines.append(combat.describe())
	lines.append("over %s winner %d batch %d departed %d" % [is_over, winner_id, _next_batch, _departed.size()])
	for pending: PendingTrigger in pending_triggers:
		lines.append("pending " + pending.describe())
	for delayed: DelayedTrigger in delayed_triggers:
		lines.append("delayed " + delayed.describe())
	for resolution: AbilityResolution in _ability_resolutions:
		lines.append("resolved " + resolution.describe())
	for object_id: int in _died_this_turn:
		lines.append("died %d" % object_id)
	for object_id: int in _left_battlefield_this_turn:
		lines.append("left %d" % object_id)
	for spell_id: int in _spells_cast_this_turn:
		lines.append("cast %d" % spell_id)
	if damage_unpreventable_in_game_turn != 0:
		lines.append("damage unpreventable in %d" % damage_unpreventable_in_game_turn)
	for player_id: int in _extra_turns:
		lines.append("extra turn %d" % player_id)
	for active: ActiveContinuousEffect in continuous_effects:
		lines.append("continuous " + active.describe())
	for active: ActiveReplacementEffect in replacement_effects:
		lines.append("replacement " + active.describe())
	if suspended_batch != null:
		lines.append("suspended " + suspended_batch.describe())
	lines.append("next ids %d %d" % [_next_object_id, _next_card_id])
	for each_player: MmPlayer in players:
		var mana: PackedStringArray = PackedStringArray()
		for unit: MmMana in each_player.mana_pool():
			mana.append(unit.describe())
		lines.append("player %d life %d mulligans %d turn %d since %d lands %d+%d spells %d drawn %d attacked %s gained %d life lost %d sacrificed %d empty draw %s lost %s %d mana [%s]" % [
			each_player.id, each_player.life, each_player.mulligans_taken, each_player.turn_number,
			each_player.latest_turn_game_turn, each_player.lands_played_this_turn, each_player.additional_land_plays_this_turn,
			each_player.spells_cast_this_turn, each_player.cards_drawn_this_turn, each_player.has_attacked_this_turn,
			each_player.life_gained_this_turn, each_player.life_lost_this_turn, each_player.permanents_sacrificed_this_turn,
			each_player.has_drawn_from_empty_library, each_player.has_lost, each_player.loss_reason, ", ".join(mana)])
	for each_zone: MmZone in _all_zones():
		var entries: PackedStringArray = PackedStringArray()
		for game_object: MmGameObject in each_zone.objects():
			var target_text: PackedStringArray = PackedStringArray()
			for target: MmReference in game_object.targets:
				target_text.append("none" if target == null else target.describe())
			entries.append("%d:%d:%s:%d:%s:%d:%d:%d:%d:%d:%d:[%s]" % [game_object.id, game_object.card_id, characteristics_of(game_object).name,
				game_object.controller_id, "tapped" if game_object.is_tapped else "untapped", game_object.damage_marked,
				game_object.controlled_since_game_turn, game_object.source_card_id, game_object.source_ability_index,
				game_object.triggering_player_id, game_object.triggering_object_id, ",".join(target_text)])
			if game_object.was_dealt_deathtouch_damage:
				entries.append("deathtouch damage on %d" % game_object.id)
			for kind: MmCounter.Kind in MmCounter.KINDS:
				if game_object.counters_of(kind) > 0:
					entries.append("%d has %d %s" % [game_object.id, game_object.counters_of(kind), MmCounter.label(kind)])
			if not game_object.spent_ability_indexes.is_empty():
				entries.append("%d spent %s" % [game_object.id, game_object.spent_ability_indexes])
			if game_object.source_potion_index != MmGameObject.NOT_A_POTION:
				entries.append("%d from potion %d" % [game_object.id, game_object.source_potion_index])
			if game_object.is_potion():
				entries.append("%d potion %d" % [game_object.id, game_object.potion_index])
			if not game_object.known_to_player_ids.is_empty():
				entries.append("%d known to %s" % [game_object.id, game_object.known_to_player_ids])
			if game_object.exiled_with_object_id != 0:
				entries.append("%d exiled with %d" % [game_object.id, game_object.exiled_with_object_id])
			if game_object.returns_when_exiler_leaves:
				entries.append("%d returns when its exiler leaves" % game_object.id)
			if game_object.attached_to_object_id != 0:
				entries.append("%d attached to %d" % [game_object.id, game_object.attached_to_object_id])
			if game_object.timestamp != game_object.id:
				entries.append("%d timestamp %d" % [game_object.id, game_object.timestamp])
			if game_object.default_controller_id != game_object.owner_id:
				entries.append("%d entered under %d" % [game_object.id, game_object.default_controller_id])
			if game_object.is_token:
				entries.append("%d token" % game_object.id)
			if game_object.is_copy:
				entries.append("%d copy" % game_object.id)
			if game_object.exerted_by_player_id != NO_PLAYER:
				entries.append("%d exerted by %d" % [game_object.id, game_object.exerted_by_player_id])
			if game_object.skips_next_untap:
				entries.append("%d skips next untap" % game_object.id)
			if game_object.cant_block_in_game_turn != 0:
				entries.append("%d can't block in %d" % [game_object.id, game_object.cant_block_in_game_turn])
			if game_object.playable_by_player_id != NO_PLAYER:
				entries.append("%d playable by %d through %d" % [game_object.id, game_object.playable_by_player_id,
					game_object.playable_through_game_turn])
			if game_object.cast_with_flashback:
				entries.append("%d flashback" % game_object.id)
			if game_object.exiled_instead_of_graveyard:
				entries.append("%d exiled instead of graveyard" % game_object.id)
			if game_object.is_adventure_spell:
				entries.append("%d adventure spell" % game_object.id)
			if game_object.is_on_adventure:
				entries.append("%d on an adventure" % game_object.id)
			if game_object.is_bestowed:
				entries.append("%d bestowed" % game_object.id)
			if game_object.is_overloaded:
				entries.append("%d overloaded" % game_object.id)
			if game_object.cast_from_zone_kind != MmGameObject.NOT_CAST:
				entries.append("%d cast from %d" % [game_object.id, game_object.cast_from_zone_kind])
			if game_object.cast_spell_object_id != 0:
				entries.append("%d was spell %d" % [game_object.id, game_object.cast_spell_object_id])
			if game_object.cast_from_library:
				entries.append("%d from library%s" % [game_object.id, " casting" if game_object.is_being_cast_from_library else ""])
			for index: int in game_object.permission_used_game_turn:
				entries.append("%d permission %d used turn %d for %s" % [game_object.id, index,
					game_object.permission_used_game_turn[index], game_object.permission_used_spell_name[index]])
			for index: int in game_object.triggered_game_turn:
				entries.append("%d ability %d triggered turn %d" % [game_object.id, index, game_object.triggered_game_turn[index]])
			for index: int in game_object.activated_game_turn:
				entries.append("%d ability %d activated turn %d" % [game_object.id, index, game_object.activated_game_turn[index]])
			for player_id: int in game_object.targeted_game_turn:
				entries.append("%d targeted by %d turn %d" % [game_object.id, player_id, game_object.targeted_game_turn[player_id]])
			if game_object.chosen_creature_type != "":
				entries.append("%d chose %s" % [game_object.id, game_object.chosen_creature_type])
			if game_object.chosen_x != 0:
				entries.append("%d X %d" % [game_object.id, game_object.chosen_x])
			if not game_object.divided_shares.is_empty():
				entries.append("%d divided %s" % [game_object.id, game_object.divided_shares])
			if not game_object.overloaded_amounts.is_empty():
				entries.append("%d overloaded amounts %s" % [game_object.id, game_object.overloaded_amounts])
			if not game_object.sacrificed_object_ids.is_empty():
				entries.append("%d sacrificed %s" % [game_object.id, game_object.sacrificed_object_ids])
			if game_object.excess_damage_dealt != 0:
				entries.append("%d excess damage %d" % [game_object.id, game_object.excess_damage_dealt])
		lines.append("%s [%s]" % [each_zone.describe(), ", ".join(entries)])
	return "\n".join(lines).sha256_text()


## [param player]'s part of [param setup].
static func _setup_of(setup: MmEncounterSetup, player: MmPlayer) -> MmPlayerSetup:
	return setup.hero if player.id == MmEncounterSetup.HERO_PLAYER_ID else setup.villain


## Gives [param places] the cards they hold, shuffled among them.
func _redeal(places: Array[MmGameObject], rng: MmRng) -> void:
	var cards: Array[MmGameObject] = places.duplicate()
	cards.sort_custom(func(first: MmGameObject, second: MmGameObject) -> bool: return first.card_id < second.card_id)
	var contents: Array = []
	for card: MmGameObject in cards:
		contents.append([card.card_id, card.definition])
	rng.shuffle_in_place(contents)
	for index: int in places.size():
		places[index].card_id = contents[index][0]
		places[index].definition = contents[index][1]


func _all_zones() -> Array[MmZone]:
	var zones: Array[MmZone] = []
	for each_player: MmPlayer in players:
		zones.append_array([each_player.library, each_player.hand, each_player.graveyard])
	zones.append_array([battlefield, stack, exile, command])
	return zones


## Performs the batch's events in order. Before each is applied, it is offered to the
## replacement and prevention effects that apply to it (CR 614, 615); what replaces it
## takes its place and is offered to the rest (CR 616.1, 616.2).
func _continue_batch(batch: SuspendedBatch) -> void:
	while batch.has_next_event():
		var event: MmEvent = batch.next_event()
		var choices: Array[ActiveReplacementEffect] = ReplacementRules.applicable(self, event, batch.next_applied_keys())
		var drawing: DrawCardEvent = event as DrawCardEvent
		if choices.is_empty() and drawing != null:
			# Engine ADR 0097: nothing replaces the draw, so it is the draw of the top card now.
			batch.resolve_next_event(drawing.drawn(self))
			continue
		if choices.is_empty():
			batch.take_next_event()
			event.batch = batch.number
			event.apply(self)
			_layer_results_valid = false
			event_log.append(event)
			batch.performed.append(event)
			continue
		var chosen: ActiveReplacementEffect = ReplacementRules.automatic_choice(choices)
		if chosen == null:
			batch.choices = choices
			suspended_batch = batch
			return
		_replace_next(batch, chosen)
	TriggerDetection.detect(self, batch.performed, batch.before)
	# CR 613.1b, ADR 0109: control is brought up to date at once, as a batch of its own, before
	# anything else happens. Nothing replaces these events, so it never stops for a choice.
	var controlling: Array[MmEvent] = ControlRules.changes(self)
	if not controlling.is_empty():
		perform_resumably(controlling)
	# CR 610.3: a card exiled until its source leaves comes back immediately after, as a batch
	# of its own (ADR 0065).
	var returning: Array[MmEvent] = ExileUntilRules.returns(self)
	if not returning.is_empty():
		perform_resumably(returning)


## The copy effect whose values [param game_object] has, or null: the latest one on it, since
## it applies last (CR 613.7). Effects are kept in the order they began, which is timestamp
## order.
func _copy_effect_on(game_object: MmGameObject) -> ActiveContinuousEffect:
	var latest: ActiveContinuousEffect = null
	for active: ActiveContinuousEffect in continuous_effects:
		if active.copied_values != null and active.affected_ids.has(game_object.id):
			latest = active
	return latest


func _replace_next(batch: SuspendedBatch, chosen: ActiveReplacementEffect) -> void:
	var event: MmEvent = batch.next_event()
	batch.replace_next_event(chosen.effect.replace(self, event, chosen), chosen.key())
