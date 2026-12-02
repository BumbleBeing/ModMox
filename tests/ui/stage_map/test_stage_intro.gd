extends GutTest
## The Stage Intro (milestone 17): the Stage's name, its Tier Track (milestone 19),
## and its Boss; Continue opens the Stage Map.

var _run: Run
var _intro: StageIntro
var _went_to: Array[String] = []


func before_each() -> void:
	_went_to = []
	RunFlow.clear()
	_run = Run.debug(7)
	RunFlow.start(_run)


func after_each() -> void:
	RunFlow.clear()
	await wait_process_frames(2)


func _open() -> void:
	_intro = StageIntro.new()
	_intro.starts_itself = false
	_intro.navigate = func(scene: String) -> void: _went_to.append(scene)
	add_child_autofree(_intro)
	_intro.begin(_run)
	await wait_process_frames(1)


## S10: Continue opens the Stage Map.
func test_continue_opens_the_stage_map() -> void:
	await _open()

	_intro.button().pressed.emit()

	assert_eq(_went_to, [Screens.STAGE_MAP] as Array[String])
	assert_eq(RunFlow.back_from_deckbox, RunFlow.Screen.STAGE_MAP)


## Milestone 22 (ADR 0037 amended): a run opens here, with no visit to the Deckbox first.
func test_a_run_opens_here() -> void:
	RunFlow.clear()
	assert_eq(RunFlow.start(Run.debug(7)), RunFlow.Screen.STAGE_INTRO)
	assert_eq(Screens.scene(RunFlow.Screen.STAGE_INTRO), Screens.STAGE_INTRO)
	assert_true(ResourceLoader.exists(Screens.STAGE_INTRO))
	var scene: Node = (load(Screens.STAGE_INTRO) as PackedScene).instantiate()
	assert_true(scene is StageIntro)
	scene.free()
