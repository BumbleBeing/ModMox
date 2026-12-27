class_name MmEngine
extends RefCounted
## The rules engine's whole public interface for one encounter. Start it from an Encounter
## Setup, then answer each Pending Decision until none remains (ADR 0003).
##
## An AI Agent looks ahead on Simulation Copies of an engine (ADR 0020): engines driven like
## this one, whose hidden cards are re-dealt at random and which keep no undo checkpoints.
##
## Recent decisions can be undone back to the last undo barrier (ADR 0015). The engine
## keeps a checkpoint copy of itself at each barrier; undoing restores that copy and
## replays the decisions made since, minus the undone ones. Callers only ever see the
## result: after an undo, read the views again rather than animating anything.

## Tags mid-encounter saves (ADR 0010). Bump it whenever a change could make an existing
## decision log replay differently.
const VERSION: String = "0.11.0"
## The first entry of a concession in the decision log: ["concede", player ID]. No answer
## to a Pending Decision ever has this shape.
const CONCEDE: String = "concede"

## How an encounter ended, for the game around the engine.
enum Outcome { IN_PROGRESS, HERO_WON, VILLAIN_WON, DRAW }

var _state: MmGameState
var _pregame: PregameProcedure
var _turns: TurnProcedure
var _pregame_over: bool = false
var _pending: MmPendingDecision = null
## Every accepted answer, in order. Plain data, so it can be saved (ADR 0010). Undone
## answers are removed, so saves and replays never see them.
var _decision_log: Array = []
## Where in the decision log the cast in progress began, or -1.
var _cast_started_at: int = -1

## ADR 0020: whether this is a Simulation Copy, and whether it stopped because a cast that
## began before it was copied could no longer be finished.
var _is_simulation: bool = false
var _has_failed: bool = false
## A Simulation Copy's decision log holds only its own answers; this many came before it.
var _decisions_before_copy: int = 0
## Where every AI RNG of this encounter derives from (ADR 0006).
var _ai_seed: int = 0

var _checkpoint_state: MmGameState
var _checkpoint_pregame: PregameProcedure
var _checkpoint_turns: TurnProcedure
var _checkpoint_pregame_over: bool = false
var _checkpoint_pending: MmPendingDecision = null
var _checkpoint_log_size: int = 0
var _replaying: bool = false


## Starts an encounter and runs it to the first decision.
static func start(setup: MmEncounterSetup) -> MmEngine:
	return MmEngine.new(setup)


## Starts an encounter and feeds it [param answers] in order, as when loading a save.
static func replay(setup: MmEncounterSetup, answers: Array) -> MmEngine:
	var engine: MmEngine = MmEngine.new(setup)
	for answer: Variant in answers:
		var error: String = engine._replay_entry(answer)
		if error != "":
			push_error("Replay stopped: answer %s was rejected: %s" % [answer, error])
			break
	return engine


func _init(setup: MmEncounterSetup) -> void:
	if setup == null:
		return  # simulation_copy() fills in the rest.
	var error: String = setup.validate()
	assert(error == "", "Invalid Encounter Setup: " + error)
	_state = MmGameState.new(setup)
	_pregame = PregameProcedure.new(_state, setup.starting_player_rule)
	_turns = TurnProcedure.new(_state)
	_ai_seed = MmRng.ai_seed_for(setup.encounter_seed)
	_advance()
	_take_checkpoint()


## The decision the engine is waiting on, or null if none.
func pending_decision() -> MmPendingDecision:
	return _pending


## Answers the pending decision. Returns "" when accepted. Returns the reason when the
## answer is illegal, in which case nothing changes and the same decision stays pending.
## The answer is a Variant because each kind of decision takes a different shape.
func submit(answer: Variant) -> String:
	if is_over():
		return "The encounter is over."
	if _pending == null:
		return "No decision is pending."
	var error: String = _pending.validate(answer)
	if error != "":
		return error
	var answered: MmPendingDecision = _pending
	var events_before: int = _state.event_log.size()
	var was_casting: bool = is_casting()
	var stored: Variant = (answer as Array).duplicate(true) if answer is Array else answer
	if _is_simulation and not _replaying and _begins_action(answered, stored):
		# ADR 0020: a Simulation Copy keeps no undo barriers, only a checkpoint before each
		# action, so a cast that cannot be finished can still be rewound (CR 728).
		_take_checkpoint()
	_decision_log.append(stored)
	_pending = null
	if _pregame_over:
		_turns.apply_answer(answered, stored)
	else:
		_pregame.apply_answer(answered, stored)
	_advance()
	if not was_casting and is_casting():
		_cast_started_at = _decision_log.size() - 1
	if _turns.needs_rewind():
		if _is_simulation and _cast_started_at < _checkpoint_log_size:
			# The cast began before this copy was made, so it cannot be rewound here.
			_has_failed = true
			_pending = null
			return ""
		# CR 728: a cast that can no longer be finished is rewound as if it never began.
		_undo_to(_cast_started_at)
		return ""
	if not is_casting():
		_cast_started_at = -1
	if not _replaying and not _is_simulation and _is_undo_barrier(answered, events_before):
		_take_checkpoint()
	return ""


## CR 104.3a: [param player] concedes, at any time, even while the other player is
## deciding. Conceding is final. Returns "" when done, or why it cannot happen.
func concede(player: MmPlayer) -> String:
	if is_over():
		return "The encounter is over."
	_decision_log.append([CONCEDE, player.id])
	_state.abandon_suspended_batch()
	_state.perform(PlayerLostEvent.new(player.id, MmPlayer.LossReason.CONCEDED))
	_state.perform(EncounterEndedEvent.new(_state.opponent_of(player.id).id))
	_pending = null
	_cast_started_at = -1
	if not _replaying:
		_take_checkpoint()
	return ""


## Whether the encounter has ended. Then nothing more can be answered or undone.
func is_over() -> bool:
	return _state.is_over


## How the encounter ended so far. Names the Hero and Villain, so it is for presentation
## and the game around the engine only (ADR 0005).
func outcome() -> Outcome:
	if not _state.is_over:
		return Outcome.IN_PROGRESS
	if _state.winner_id == MmGameState.NO_PLAYER:
		return Outcome.DRAW
	return Outcome.HERO_WON if _state.winner_id == MmEncounterSetup.HERO_PLAYER_ID else Outcome.VILLAIN_WON


## The Potions [param player] has used so far, each by its place in that player's list in
## the Encounter Setup, in the order they were used (ADR 0036). For the game around the
## engine, which deletes those Items.
func used_potion_indexes(player: MmPlayer) -> Array[int]:
	var used: Array[int] = []
	for event: MmEvent in _state.event_log:
		var potion_used: PotionUsedEvent = event as PotionUsedEvent
		if potion_used != null and potion_used.player_id == player.id:
			used.append(potion_used.potion_index)
	return used


## Whether there is a decision that can be undone. Never in a Simulation Copy.
func can_undo() -> bool:
	return not _is_simulation and not is_over() and _decision_log.size() > _checkpoint_log_size


## Undoes the most recent decision. Returns "" when done, or why it cannot be undone.
func undo() -> String:
	if is_over():
		return "The encounter is over."
	if not can_undo():
		return "Nothing can be undone past this point."
	_undo_to(_decision_log.size() - 1)
	return ""


## Whether a spell is being cast or an ability activated: its targets or payment are
## still being chosen.
func is_casting() -> bool:
	return _pregame_over and _turns.is_casting()


## Abandons the spell or ability being cast, putting everything back as it was before it
## began, including any lands tapped for it (CR 728).
func cancel_cast() -> String:
	if not is_casting():
		return "Nothing is being cast."
	if _cast_started_at < _checkpoint_log_size:
		return "This cast began before this Simulation Copy was made."
	_undo_to(_cast_started_at)
	return ""


## The player representing the human's character. For setup and presentation only.
func hero() -> MmPlayer:
	return _state.player(MmEncounterSetup.HERO_PLAYER_ID)


## The player representing the adversary. For setup and presentation only.
func villain() -> MmPlayer:
	return _state.player(MmEncounterSetup.VILLAIN_PLAYER_ID)


## What [param player] may legally see.
func view_for(player: MmPlayer) -> MmPlayerView:
	var priority_player_id: int = _pending.player_id if _pending is PriorityDecision else MmGameState.NO_PLAYER
	return MmPlayerView.build(_state, player.id, priority_player_id, _is_searching(player.id), _looked_at_by(player.id))


## Whether [param player_id] is searching their library now: a search is pending for them
## (ADR 0057). Nothing on the game state says so; the decision does.
func _is_searching(player_id: int) -> bool:
	return _pending is ChooseCardsInLibraryDecision and _pending.player_id == player_id


## The cards of [param player_id]'s own library they are looking at now: those a pending
## surveil of theirs names (ADR 0068), or a pending look at the top cards (CR 701.20e), or
## the card a search of theirs found while they are asked where it goes (engine ADR 0057's
## third addendum), or those it found while they are asked whether to pay for one to enter
## untapped (ADR 0052). Nothing on the game state says so; the decision does.
func _looked_at_by(player_id: int) -> Array[int]:
	var surveil: SurveilDecision = _pending as SurveilDecision
	if surveil != null and surveil.player_id == player_id:
		return surveil.card_ids
	var look: ChooseLookedAtCardsDecision = _pending as ChooseLookedAtCardsDecision
	if look != null and look.player_id == player_id:
		return look.card_ids
	var asked: ChooseYesOrNoDecision = _pending as ChooseYesOrNoDecision
	if asked != null and asked.player_id == player_id:
		if asked.found_object_id != 0:
			var found: Array[int] = [asked.found_object_id]
			return found
		return asked.moving_object_ids
	var none: Array[int] = []
	return none


## The Run Card with Card Identity [param card_id], as an MmObjectView's card_id or
## source_card_id names it, or null if there is none. For presentation only, such as finding
## a card's art; ask only about cards a Player View has shown (ADR 0005).
func run_card(card_id: int) -> MmRunCard:
	return _state.run_card(card_id)


## The full game state. Read-only: change it only by answering decisions. An undo
## replaces it, so fetch it again afterwards rather than keeping it.
func game_state() -> MmGameState:
	return _state


## A copy of every event performed so far, in order.
func event_log() -> Array[MmEvent]:
	return _state.event_log.duplicate()


## A copy of every accepted answer so far, in order. A Simulation Copy's holds only the
## answers given to it.
func decision_log() -> Array:
	return _decision_log.duplicate(true)


## How many answers have been accepted in this encounter, including, for a Simulation Copy,
## those given before it was copied. Undone answers do not count.
func decision_count() -> int:
	return _decisions_before_copy + _decision_log.size()


## How many of those answers are settled: behind the last undo barrier, where no undo,
## canceled cast or rewind can reach them (ADR 0015). Once the encounter is over, every one.
## The game works out what each settled answer gives the Run Log as the encounter goes.
func settled_decision_count() -> int:
	return decision_count() if is_over() else _decisions_before_copy + _checkpoint_log_size


## Whether this is a Simulation Copy (ADR 0020).
func is_simulation() -> bool:
	return _is_simulation


## Whether this Simulation Copy stopped because a cast that began before it was copied
## could no longer be paid for. Nothing more can be answered then.
func has_failed() -> bool:
	return _has_failed


## A Simulation Copy of this engine as [param viewer_id] might imagine it (ADR 0020), to be
## driven with submit() like the real one without affecting it. Unless
## [param keeps_hidden_cards], the cards that player cannot see are re-dealt at random from
## [param rng]: the other player's hand and library together, and their own library. The
## Game RNG is reseeded from [param rng] either way, so the copy never predicts the real
## draws. A copy keeps no undo checkpoints and starts with an empty event log.
func simulation_copy(viewer_id: int, rng: MmRng, keeps_hidden_cards: bool = false) -> MmEngine:
	var copy: MmEngine = MmEngine.new(null)
	copy._state = _state.duplicate_state()
	copy._state.event_log = []
	if not keeps_hidden_cards:
		# ADR 0057 and 0068: a pending search or surveil names the cards looked at, so they stay.
		copy._state.randomize_hidden_cards(viewer_id, rng, _is_searching(viewer_id), _looked_at_by(viewer_id))
	copy._state.game_rng = MmRng.new(rng.next_seed())
	copy._pregame = _pregame.copy_for(copy._state)
	copy._turns = _turns.copy_for(copy._state)
	copy._pregame_over = _pregame_over
	copy._pending = _pending  # Decisions never change, so sharing one is safe.
	copy._is_simulation = true
	copy._decisions_before_copy = decision_count()
	copy._ai_seed = rng.next_seed()
	# No checkpoint yet: the first comes before the copy's first action. A cast already in
	# progress began before the copy and cannot be rewound on it.
	return copy


## What an Agent for [param player_id] may use to look ahead from the decision pending now
## (ADR 0020). Make a new one for each decision.
func simulation_source_for(player_id: int) -> MmSimulationSource:
	return MmSimulationSource.new(self, player_id, _ai_seed, not _is_simulation)


## A hash of the game state and the pending decision, equal exactly when they match.
func fingerprint() -> String:
	var pending: String = "none" if _pending == null else _pending.describe()
	return (_state.fingerprint() + "\npending " + pending).sha256_text()


## Feeds one decision log entry back in, as when loading a save: an answer, or a concession.
func _replay_entry(entry: Variant) -> String:
	if entry is Array and (entry as Array).size() == 2 and (entry as Array)[0] is String and (entry as Array)[0] == CONCEDE:
		return concede(_state.player((entry as Array)[1] as int))
	return submit(entry)


## Whether [param answer] to [param answered] begins a cast or an activation.
func _begins_action(answered: MmPendingDecision, answer: Variant) -> bool:
	var priority: PriorityDecision = answered as PriorityDecision
	return priority != null and not (priority.actions[answer as int] is PassAction)


## Runs the engine until the next decision: the pregame first, then turns.
func _advance() -> void:
	if not _pregame_over:
		_pending = _pregame.next_decision()
		_pregame_over = _pending == null
	if _pregame_over:
		_pending = _turns.next_decision()


## ADR 0015: a point that cannot fairly be undone past. Hidden information was revealed (a
## search shows the searcher their library, a surveil the cards surveilled) or
## randomness used (a draw, a shuffle), something left the stack, or the other player now
## has a decision. A card cast from the top of a library is the exception: its owner sees
## no new top card until it becomes cast (ADR 0054), so the barrier comes then, and the
## cast can still be canceled or rewound (CR 728) while it is paid for.
func _is_undo_barrier(answered: MmPendingDecision, events_before: int) -> bool:
	if _pending == null or _pending.player_id != answered.player_id:
		return true
	# The player now sees cards: a searcher their whole library (ADR 0057), or the cards
	# surveilled (ADR 0068) or looked at (CR 701.20e).
	if _pending is ChooseCardsInLibraryDecision or _pending is SurveilDecision or _pending is ChooseLookedAtCardsDecision:
		return true
	for index: int in range(events_before, _state.event_log.size()):
		var event: MmEvent = _state.event_log[index]
		if event is ShuffleEvent or event is AbilityLeftStackEvent:
			return true
		var cast: SpellCastEvent = event as SpellCastEvent
		if cast != null and _was_cast_from_library(cast.spell_id):
			return true
		var moved: ZoneChangeEvent = event as ZoneChangeEvent
		if moved == null:
			continue
		var is_cast_from_library: bool = moved.from_zone_kind == MmZone.Kind.LIBRARY and moved.reason == ZoneChangeEvent.Reason.CAST
		if moved.from_zone_kind == MmZone.Kind.STACK or (moved.from_zone_kind == MmZone.Kind.LIBRARY and not is_cast_from_library):
			return true
	return false


func _was_cast_from_library(spell_id: int) -> bool:
	var spell: MmGameObject = _state.object(spell_id)
	return spell != null and spell.cast_from_library


func _take_checkpoint() -> void:
	_checkpoint_state = _state.duplicate_state()
	_checkpoint_pregame = _pregame.copy_for(_checkpoint_state)
	_checkpoint_turns = _turns.copy_for(_checkpoint_state)
	_checkpoint_pregame_over = _pregame_over
	_checkpoint_pending = _pending  # Decisions never change, so sharing one is safe.
	_checkpoint_log_size = _decision_log.size()


## Restores the checkpoint and replays the decisions after it, up to [param log_size].
func _undo_to(log_size: int) -> void:
	assert(log_size >= _checkpoint_log_size, "Cannot undo past the last undo barrier.")
	var to_replay: Array = _decision_log.slice(_checkpoint_log_size, log_size)
	_state = _checkpoint_state.duplicate_state()
	_pregame = _checkpoint_pregame.copy_for(_state)
	_turns = _checkpoint_turns.copy_for(_state)
	_pregame_over = _checkpoint_pregame_over
	_pending = _checkpoint_pending
	_decision_log.resize(_checkpoint_log_size)
	_cast_started_at = -1
	_replaying = true
	for answer: Variant in to_replay:
		var error: String = submit(answer)
		assert(error == "", "Replaying an undo window failed: " + error)
	_replaying = false
