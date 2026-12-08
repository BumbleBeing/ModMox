extends GutTest
## What a snapshot carries while each player sacrifices, or keeps one and sacrifices the
## rest, in turn (game ADR 0127): what the effect is already bound to sacrifice, from the
## choice being asked, whoever's it is. So while the Villain thinks over its choice, the
## Hero's own losses are there to be shown. The Hero's deck cycles free Bears and the spell;
## the Villain's is free Wolves, all of which it casts.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const CastingAgent := preload("res://tests/ui/encounter/support/casting_agent.gd")
const Drive := preload("res://tests/ui/encounter/support/drive.gd")

var _snapshots: Array[EncounterSnapshot] = []


func before_each() -> void:
	_snapshots.clear()


func test_while_the_villain_thinks_over_its_sacrifice_the_heros_pick_is_bound() -> void:
	var presenter: EncounterPresenter = _asked_after_casting(Scenario.free_innocent_blood())
	var bears: Array[int] = _bears(presenter)
	presenter.changed.connect(_remember)

	assert_eq(presenter.answer([bears[0]]), "")
	presenter.wait_until_idle()

	var thinking: EncounterSnapshot = _thinking()
	assert_not_null(thinking, "The Villain chooses second.")
	assert_eq(thinking.bound_to_sacrifice, [bears[0]] as Array[int])
	assert_eq(presenter.snapshot().bound_to_sacrifice, [] as Array[int], "Once both have gone, nothing is bound.")


func test_while_the_villain_thinks_over_its_keep_the_rest_of_the_heros_is_bound() -> void:
	var presenter: EncounterPresenter = _asked_after_casting(Scenario.free_reckoning())
	var bears: Array[int] = _bears(presenter)
	presenter.changed.connect(_remember)

	assert_eq(presenter.answer([bears[0]]), "")
	presenter.wait_until_idle()

	var thinking: EncounterSnapshot = _thinking()
	assert_not_null(thinking, "The Villain keeps second.")
	assert_eq(thinking.bound_to_sacrifice, [bears[1]] as Array[int], "The Bear not kept.")


func test_the_hero_choosing_first_is_shown_nothing_bound_while_the_villain_has_a_choice() -> void:
	var presenter: EncounterPresenter = _asked_after_casting(Scenario.free_innocent_blood())

	var asked: EncounterSnapshot = presenter.snapshot()

	assert_true(asked.decision is ChoosePermanentsDecision)
	assert_eq(asked.bound_to_sacrifice, [] as Array[int])


func _remember(snapshot: EncounterSnapshot) -> void:
	_snapshots.append(snapshot)


## The first snapshot remembered with the Villain thinking, or null.
func _thinking() -> EncounterSnapshot:
	for snapshot: EncounterSnapshot in _snapshots:
		if snapshot.is_villain_thinking:
			return snapshot
	return null


## A presenter in the Hero's main phase of Game Turn 3, with two Bears of the Hero's and the
## Villain's Wolves on the battlefield, once the Hero has cast [param spell] and is asked
## their choice.
func _asked_after_casting(spell: MmCardDefinition) -> EncounterPresenter:
	var bear: MmCardDefinition = Scenario.creature("Bear", 2, 2)
	var cards: Array[MmCardDefinition] = Scenario.cycled([bear, bear.duplicate(), spell])
	var wolves: Array[MmCardDefinition] = Scenario.cycled([Scenario.creature("Wolf", 3, 3)])
	var chosen: MmEncounterSetup = null
	for encounter_seed: int in range(1, 40):
		chosen = Scenario.setup_with(cards, wolves, MmEncounterSetup.StartingPlayerRule.HERO_STARTS, encounter_seed)
		var held: Array[String] = Scenario.names(MmEngine.start(chosen), MmEngine.start(chosen).hero().hand)
		if held.count("Bear") >= 2 and held.has(spell.name):
			break
	var presenter: EncounterPresenter = EncounterPresenter.new(chosen, CastingAgent.new())
	presenter.set_auto_passing(false)
	presenter.start()
	presenter.wait_until_idle()
	if presenter.snapshot().decision is ChoosePlayOrDrawDecision:
		presenter.answer(ChoosePlayOrDrawDecision.Choice.PLAY)
		presenter.wait_until_idle()
	presenter.answer(KeepOrMulliganDecision.Choice.KEEP)
	presenter.wait_until_idle()
	_play_until_main(presenter, 1)
	_cast(presenter, "Bear")
	_cast(presenter, "Bear")
	_play_until_main(presenter, 3)
	_cast(presenter, spell.name)
	assert_true(presenter.snapshot().decision is ChoosePermanentsDecision, "The Hero chooses first.")
	return presenter


## Plays on, the Hero passing, until their main phase of Game Turn [param game_turn].
func _play_until_main(presenter: EncounterPresenter, game_turn: int) -> void:
	for attempt: int in 60:
		var snapshot: EncounterSnapshot = presenter.snapshot()
		if snapshot.view.game_turn == game_turn and snapshot.view.step == MmTurn.Step.PRECOMBAT_MAIN \
				and snapshot.decision is PriorityDecision and snapshot.view.stack.is_empty():
			return
		if snapshot.decision is PriorityDecision:
			presenter.pass_priority()
		else:
			presenter.answer(Scenario.default_answer(snapshot.decision))
		presenter.wait_until_idle()
	fail_test("Never reached the main phase of Game Turn %d." % game_turn)


## Casts the card named [param card_name] from the Hero's hand. The presenter passes for the
## Hero once it is on the stack, so it resolves.
func _cast(presenter: EncounterPresenter, card_name: String) -> void:
	var snapshot: EncounterSnapshot = presenter.snapshot()
	var priority: PriorityDecision = snapshot.decision as PriorityDecision
	for index: int in priority.actions.size():
		var cast: CastSpellAction = priority.actions[index] as CastSpellAction
		if cast != null and EncounterSnapshot.name_in(snapshot.view, cast.object_id) == card_name:
			assert_eq(presenter.answer(index), "")
			presenter.wait_until_idle()
			return
	fail_test("No cast of %s." % card_name)


func _bears(presenter: EncounterPresenter) -> Array[int]:
	var bears: Array[int] = Drive.permanents(presenter, "Bear")
	bears.sort()
	assert_eq(bears.size(), 2)
	return bears
