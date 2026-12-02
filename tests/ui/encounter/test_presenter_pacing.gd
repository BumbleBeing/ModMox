extends GutTest
## Pacing in the Encounter Presenter: the Villain's next answer is held back until the Hero
## has had time to read what the last one did (A357 to A359), by a clock handed in from
## outside so that nothing here sleeps through a wait.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const DefaultAnswerAgent := preload("res://addons/modmox_rules/tests/support/default_answer_agent.gd")
const SlowAgent := preload("res://tests/ui/encounter/support/slow_agent.gd")
const Rule := MmEncounterSetup.StartingPlayerRule
const ACTION: int = 500
const MANA: int = 270
const STEP: int = 100
const HANG: int = 500
const HERO: int = MmEncounterSetup.HERO_PLAYER_ID
const VILLAIN: int = MmEncounterSetup.VILLAIN_PLAYER_ID

var _now: int = 0
var _snapshots: Array[EncounterSnapshot] = []
## What the clock said when each of _snapshots was handed out.
var _times: Array[int] = []


func before_each() -> void:
	_now = 1000
	_snapshots.clear()
	_times.clear()


func test_the_clock_is_the_real_one_unless_another_is_handed_in() -> void:
	var presenter: EncounterPresenter = EncounterPresenter.new(Scenario.setup(), DefaultAnswerAgent.new())

	var before: int = Time.get_ticks_msec()
	var read: int = presenter.clock.call()

	assert_between(read, before, Time.get_ticks_msec())


func test_the_hero_is_asked_the_moment_the_villains_answer_is_collected() -> void:
	var presenter: EncounterPresenter = _paced(Scenario.setup(Rule.VILLAIN_CHOOSES), DefaultAnswerAgent.new())
	presenter.changed.connect(_remember)
	presenter.start()

	for step: int in 40:
		if presenter.snapshot().decision != null:
			break
		_expect_collected_after(presenter, Pacing.wait_for(presenter.snapshot().events, ACTION, MANA))

	var last: EncounterSnapshot = _snapshots.back()
	assert_not_null(last.decision, "The snapshot that shows the Villain's last answer already asks the Hero.")
	assert_eq(last, presenter.snapshot())
	assert_eq(presenter.answer(-1) == "The Villain is thinking.", false, "And an answer is taken at once.")


func test_waiting_until_idle_and_conceding_do_not_wait() -> void:
	var presenter: EncounterPresenter = _paced(Scenario.setup(Rule.VILLAIN_CHOOSES), DefaultAnswerAgent.new())
	presenter.start()
	_let_the_villain_answer(presenter)
	presenter.poll()
	assert_true(presenter.is_villain_thinking())

	presenter.wait_until_idle()
	assert_not_null(presenter.snapshot().decision, "Leaving the screen never sits through a wait.")
	assert_false(presenter.is_villain_answer_ready(), "Nobody is thinking, so no answer is waiting.")

	var other: EncounterPresenter = _paced(Scenario.setup(Rule.VILLAIN_CHOOSES), DefaultAnswerAgent.new())
	other.start()
	_let_the_villain_answer(other)
	other.poll()
	assert_true(other.is_villain_thinking())
	assert_eq(other.concede(), "")
	assert_true(other.snapshot().is_over())


func test_waiting_until_idle_sits_through_no_step() -> void:
	var presenter: EncounterPresenter = _stepped()
	presenter.start()
	_play_until(presenter, _is_held)

	presenter.wait_until_idle()

	assert_false(presenter.is_passing_for_hero())
	assert_true(presenter.snapshot().decision != null or presenter.snapshot().is_over(), "The Hero is asked, with the clock standing still.")


func test_an_undo_is_taken_while_a_step_is_shown() -> void:
	var presenter: EncounterPresenter = _stepped()
	presenter.start()
	_play_until(presenter, func(snapshot: EncounterSnapshot) -> bool: return _is_held.call(snapshot) and snapshot.can_undo)
	if not presenter.snapshot().can_undo:
		pass_test("The Hero had nothing to undo in this game.")
		return

	assert_eq(presenter.undo(), "")

	assert_true(presenter.snapshot().is_rewind)
	presenter.wait_until_idle()


func test_with_the_hold_key_down_the_heros_ability_is_held_not_passed() -> void:
	var presenter: EncounterPresenter = _hanging(_fountain_setup())
	presenter.is_hold_key_down = true

	_activate_fountain(presenter)

	assert_false(presenter.is_passing_for_hero())
	assert_true(presenter.snapshot().is_holding_priority, "The Hero has priority over their own ability.")
	assert_true(presenter.snapshot().decision is PriorityDecision)


func test_a_pass_the_hero_makes_that_would_resolve_too_soon_is_put_off() -> void:
	var presenter: EncounterPresenter = _hanging(_fountain_setup())
	var asked: EncounterSnapshot = _asked_over_the_villains_young_trigger(presenter)

	assert_eq(presenter.pass_priority(), "")
	var held: EncounterSnapshot = presenter.snapshot()
	assert_true(_is_held.call(held), "The click is taken, and the pass put off.")
	assert_true(presenter.is_passing_for_hero())
	assert_eq(held.view.stack.size(), asked.view.stack.size())
	_now += HANG - 1
	presenter.poll()
	assert_eq(presenter.snapshot(), held)
	_now += 1
	presenter.poll()

	assert_lt(presenter.snapshot().view.stack.size(), asked.view.stack.size(), "Now it resolved.")
	presenter.wait_until_idle()


func test_a_pass_the_hero_made_that_is_put_off_stays_made_when_a_setting_changes() -> void:
	var presenter: EncounterPresenter = _hanging(_fountain_setup())
	var asked: EncounterSnapshot = _asked_over_the_villains_young_trigger(presenter)
	assert_eq(presenter.pass_priority(), "")

	presenter.set_auto_tapping(true)

	assert_true(presenter.is_passing_for_hero(), "The Hero is not asked again.")
	assert_true(_is_held.call(presenter.snapshot()))
	_now += HANG - 1
	presenter.poll()
	assert_eq(presenter.snapshot().view.stack.size(), asked.view.stack.size(), "Still for the whole hangtime.")
	_now += 1
	presenter.poll()
	assert_lt(presenter.snapshot().view.stack.size(), asked.view.stack.size(), "Then the pass is made.")
	presenter.wait_until_idle()


func test_waiting_until_idle_sits_through_no_hangtime() -> void:
	var presenter: EncounterPresenter = _hanging(_fountain_setup())
	_activate_fountain(presenter)

	presenter.wait_until_idle()

	assert_true(presenter.snapshot().view.stack.is_empty())
	assert_true(presenter.snapshot().decision != null or presenter.snapshot().is_over())


func _clock() -> int:
	return _now


## Between two decks of lands and free draw spells, the Hero holding an Emblem with
## "{0}: You gain 1 life." and each player one with "At the beginning of your upkeep, you
## gain 1 life."
func _fountain_setup() -> MmEncounterSetup:
	var forest: MmCardDefinition = Scenario.basic_land("Forest")
	var deck: Array[MmCardDefinition] = Scenario.cycled([forest, Scenario.free_draw("Peek", 1)])
	var setup: MmEncounterSetup = Scenario.setup_with(deck, deck)
	var fountain: ActivatedAbility = ActivatedAbility.new()
	fountain.mana_cost = Scenario.mana_cost(0)
	fountain.effects = [Scenario.gain_life(1, YouSelection.new())]
	setup.hero.emblems = [Scenario.emblem("Fountain", [fountain]), _spring()]
	setup.villain.emblems = [_spring()]
	return setup


func _spring() -> MmCardDefinition:
	var upkeep: StepBeganTrigger = Scenario.at_step(MmTurn.Step.UPKEEP, MmTrigger.Whose.YOU)
	return Scenario.emblem("Spring", [Scenario.triggered(upkeep, [Scenario.gain_life(1, YouSelection.new())])])


## Starts [param presenter] and plays on, the clock standing still, until the Hero has
## priority with the Villain's upkeep trigger, which the Villain has passed, still young on
## top of the stack. Returns the snapshot that asks them.
func _asked_over_the_villains_young_trigger(presenter: EncounterPresenter) -> EncounterSnapshot:
	presenter.start()
	for tick: int in 400:
		var snapshot: EncounterSnapshot = presenter.snapshot()
		if snapshot.decision is PriorityDecision and not snapshot.view.stack.is_empty() \
				and snapshot.view.stack.back().controller_id == VILLAIN:
			break
		if snapshot.is_villain_thinking:
			_let_the_villain_answer(presenter)
			presenter.poll()
			if presenter.snapshot() == snapshot:
				_now += HANG
		elif snapshot.decision != null:
			presenter.answer(Scenario.default_answer(snapshot.decision))
		else:
			_now += HANG
			presenter.poll()
	var asked: EncounterSnapshot = presenter.snapshot()
	assert_true(asked.view.stack.back().ability is TriggeredAbility, "The Villain's upkeep trigger.")
	return asked


## A presenter that hangs what is on the stack and waits for nothing else, remembering its
## snapshots.
func _hanging(setup: MmEncounterSetup) -> EncounterPresenter:
	var presenter: EncounterPresenter = EncounterPresenter.new(setup, DefaultAnswerAgent.new())
	presenter.clock = _clock
	presenter.hang_wait_msec = HANG
	presenter.changed.connect(_remember)
	return presenter


## Plays on to the Hero's first chance to activate the Fountain, and activates it.
func _activate_fountain(presenter: EncounterPresenter) -> void:
	presenter.start()
	presenter.wait_until_idle()
	for attempt: int in 30:
		var priority: PriorityDecision = presenter.snapshot().decision as PriorityDecision
		if priority != null and Scenario.action_index(priority, _is_activation) != -1:
			break
		presenter.answer(Scenario.default_answer(presenter.snapshot().decision))
		presenter.wait_until_idle()
	var offered: PriorityDecision = presenter.snapshot().decision as PriorityDecision
	assert_eq(presenter.answer(Scenario.action_index(offered, _is_activation)), "")
	while presenter.snapshot().decision is PayManaDecision:
		assert_eq(presenter.answer(0), "", "Paying for {0}.")


func _is_activation(action: MmAction) -> bool:
	return action is ActivateAbilityAction


func _remember(snapshot: EncounterSnapshot) -> void:
	_snapshots.append(snapshot)
	_times.append(_now)


## A snapshot that asks nobody anything while the encounter goes on: the Hero is about to be
## passed for.
func _is_held(snapshot: EncounterSnapshot) -> bool:
	return snapshot.decision == null and not snapshot.is_villain_thinking and not snapshot.is_over()


## A presenter that holds steps and nothing else, between two decks of lands, remembering
## its snapshots.
func _stepped() -> EncounterPresenter:
	var forest: MmCardDefinition = Scenario.basic_land("Forest")
	var presenter: EncounterPresenter = EncounterPresenter.new(
			Scenario.setup_with(Scenario.copies(forest, 40), Scenario.copies(forest, 40)), DefaultAnswerAgent.new())
	presenter.clock = _clock
	presenter.step_wait_msec = STEP
	presenter.changed.connect(_remember)
	return presenter


## Plays on, the Hero answering as a person would, never sooner than the step wait, until
## the snapshot is one [param is_there] accepts or the encounter is over.
func _play_until(presenter: EncounterPresenter, is_there: Callable) -> void:
	for turn: int in 2000:
		var snapshot: EncounterSnapshot = presenter.snapshot()
		if snapshot.is_over() or is_there.call(snapshot):
			return
		_now += STEP
		if snapshot.is_villain_thinking:
			_let_the_villain_answer(presenter)
			presenter.poll()
		elif snapshot.decision != null:
			presenter.answer(Scenario.default_answer(snapshot.decision))
		else:
			presenter.poll()
	fail_test("The encounter never got there.")


func _paced(setup: MmEncounterSetup, agent: MmAgent) -> EncounterPresenter:
	var presenter: EncounterPresenter = EncounterPresenter.new(setup, agent)
	presenter.clock = _clock
	presenter.action_wait_msec = ACTION
	presenter.mana_wait_msec = MANA
	return presenter


## Waits, in real time, for the thought in progress to end. Nothing is collected.
func _let_the_villain_answer(presenter: EncounterPresenter) -> void:
	for attempt: int in 2000:
		if presenter.is_villain_answer_ready():
			return
		OS.delay_msec(2)
	fail_test("The Villain never answered.")


## The Villain's answer is held back until [param wait] milliseconds have gone by on the
## clock, and collected then.
func _expect_collected_after(presenter: EncounterPresenter, wait: int) -> void:
	var shown: EncounterSnapshot = presenter.snapshot()
	_let_the_villain_answer(presenter)
	if wait > 0:
		_now += wait - 1
		presenter.poll()
		assert_eq(presenter.snapshot(), shown, "Held back for %d ms." % wait)
		_now += 1
	presenter.poll()
	assert_ne(presenter.snapshot(), shown, "Collected after %d ms." % wait)
