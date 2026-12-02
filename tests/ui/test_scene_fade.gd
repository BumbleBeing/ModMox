extends GutTest
## Scene Fade: the screen fades to black, the scene is swapped, and it fades back in, all
## in SceneFade.SECONDS. The swap is handed in, so these tests never leave the test
## runner's scene.

var _swaps: int = 0
var _alpha_at_swap: float = -1.0
var _fade: SceneFade = null


func before_each() -> void:
	_swaps = 0
	_alpha_at_swap = -1.0
	_fade = null


func after_each() -> void:
	if is_instance_valid(_fade):
		_fade.queue_free()


func _swap() -> void:
	_swaps += 1
	_alpha_at_swap = _fade.curtain().color.a


func _play() -> SceneFade:
	_fade = SceneFade.play(get_tree(), _swap)
	return _fade


func test_it_fades_back_in_and_is_gone_once_its_time_is_up() -> void:
	var began: int = Time.get_ticks_msec()
	_play()
	await _fade.finished
	var took: float = (Time.get_ticks_msec() - began) / 1000.0
	assert_between(took, SceneFade.SECONDS - 0.05, SceneFade.SECONDS + 0.2)
	assert_almost_eq(_fade.curtain().color.a, 0.0, 0.01)
	await wait_process_frames(2)
	assert_false(is_instance_valid(_fade), "It takes itself away.")
	assert_null(SceneFade.playing_in(get_tree()))


func test_it_does_not_wait_for_ever_on_a_scene_that_is_always_slow() -> void:
	_play()
	await _fade.swapped
	var began: int = Time.get_ticks_msec()
	while is_instance_valid(_fade) and _fade.curtain().color.a >= 1.0:
		OS.delay_msec(100)
		await wait_process_frames(1)
	var held: float = (Time.get_ticks_msec() - began) / 1000.0
	assert_between(held, SceneFade.LONGEST_HOLD - 0.15, SceneFade.LONGEST_HOLD + 0.3)


func test_it_is_drawn_over_everything_and_stops_the_mouse_over_the_whole_window() -> void:
	_play()
	assert_eq(_fade.layer, SceneFade.LAYER)
	assert_gt(SceneFade.LAYER, 100)
	assert_eq(_fade.curtain().mouse_filter, Control.MOUSE_FILTER_STOP)
	await wait_process_frames(1)
	assert_true(_fade.curtain().get_global_rect().encloses(get_viewport().get_visible_rect()))


func test_it_lives_on_the_window_so_the_swap_does_not_take_it_away() -> void:
	_play()
	assert_eq(_fade.get_parent(), get_tree().root)


func test_it_runs_while_the_game_is_paused() -> void:
	_play()
	assert_eq(_fade.process_mode, Node.PROCESS_MODE_ALWAYS)


func test_a_second_change_while_one_is_fading_is_dropped() -> void:
	_play()
	var again: SceneFade = SceneFade.play(get_tree(), _swap)
	assert_eq(again, _fade, "The one already playing is handed back.")
	await _fade.finished
	assert_eq(_swaps, 1)


func test_keys_pressed_during_a_fade_go_no_further() -> void:
	_play()
	var key: InputEventKey = InputEventKey.new()
	key.keycode = KEY_SPACE
	key.pressed = true
	get_viewport().push_input(key)
	assert_true(get_viewport().is_input_handled())
