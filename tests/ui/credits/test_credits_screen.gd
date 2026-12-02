extends GutTest
## The Credits (milestone 19, signed off as step 3 of prototypes/run_ends): the roll rising on
## its own at a fixed pace and holding on "Thanks for playing", Main Menu and Art
## Attribution at the top, and the Art Attribution page scrolled by the mouse wheel.

const SCREEN: Vector2 = Vector2(1920, 1080)

var _screen: CreditsScreen
var _went_to: Array[String] = []


func before_each() -> void:
	_went_to = []
	RunFlow.clear()


func after_each() -> void:
	RunFlow.clear()
	CreditsScreen.has_left = false
	StageMapScreen.has_left = false
	await wait_process_frames(2)


func _open() -> void:
	var viewport: SubViewport = SubViewport.new()
	viewport.size = Vector2i(SCREEN)
	viewport.gui_disable_input = false
	add_child_autofree(viewport)
	_screen = CreditsScreen.new()
	_screen.starts_itself = false
	_screen.navigate = func(scene: String) -> void: _went_to.append(scene)
	viewport.add_child(_screen)
	_screen.size = SCREEN
	_screen.set_process(false)
	_screen.begin()
	await wait_process_frames(2)


func _click(target: Control) -> void:
	var spot: Vector2 = target.get_global_rect().get_center()
	for pressed: bool in [true, false]:
		var click: InputEventMouseButton = InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		click.position = spot
		click.global_position = spot
		_screen.get_viewport().push_input(click)
	await wait_process_frames(1)


## The roll says what was agreed, Godot's license under "Made with Godot Engine".
func test_the_roll_says_what_was_agreed() -> void:
	await _open()
	var said: Array[String] = _screen.roll_texts()

	assert_eq(said[0], "ModMox")
	assert_has(said, "A game by Jackson 'BumbleBeing' Cmelak")
	assert_has(said, "Made with Godot Engine")
	assert_has(said, "This game uses Godot Engine, available under the following license:")
	assert_has(said, "Copyright (c) 2007-2014 Juan Linietsky, Ariel Manzur.")
	assert_has(said, "The artists whose work the game borrows are named under Art Attribution, at the top right.")
	assert_has(said, "Linux Libertine by Philipp H. Poll, under the SIL Open Font License")
	assert_has(said, "TeX Gyre Schola by the GUST e-foundry, under the GUST Font License")
	assert_true(said.has("ModMox is unofficial Fan Content permitted under the Fan Content Policy. Not approved/endorsed "
			+ "by Wizards. Portions of the materials used are property of Wizards of the Coast. ©Wizards of the Coast LLC."))
	assert_eq(said[-1], "Thanks for playing")
	assert_lt(said.find("Made with Godot Engine"), said.find("Copyright (c) 2007-2014 Juan Linietsky, Ariel Manzur."))


## S11: Main Menu on the Credits goes to the main menu, and any run is over.
func test_main_menu_goes_to_the_main_menu() -> void:
	RunFlow.start(Run.debug(3))
	await _open()

	await _click(_screen.main_menu_button())

	assert_eq(_went_to, [Screens.MENU] as Array[String])
	assert_null(RunFlow.run)
	assert_true(CreditsScreen.has_left)


func test_the_credits_are_their_scene() -> void:
	var scene: Node = (load(Screens.CREDITS) as PackedScene).instantiate()
	assert_true(scene is CreditsScreen)
	scene.free()
