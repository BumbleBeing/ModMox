extends GutTest
## The game's window (game ADR 0111): only ever a Window Size, a whole number of times a
## Backdrop's picture, so that the pixel art's pixels are even and text is sharp. The sizes
## offered are those that fit the screen, and a player who has chosen none gets the largest.


func test_a_window_size_is_a_whole_number_of_times_a_backdrops_picture() -> void:
	assert_eq(GameWindow.size_of(4), Vector2i(1280, 720))
	assert_eq(GameWindow.size_of(5), Vector2i(1600, 900))
	assert_eq(GameWindow.size_of(6), Vector2i(1920, 1080))
	assert_eq(GameWindow.size_of(GameWindow.SMALLEST), MainMenu.MIN_WINDOW, "The smallest is the main menu's.")


func test_a_window_size_is_written_as_its_width_and_height() -> void:
	assert_eq(GameWindow.name_of(5), "1600 × 900")
	assert_eq(GameWindow.name_of(4), "1280 × 720")


func test_the_room_is_what_the_desktop_and_the_title_bar_leave() -> void:
	assert_eq(GameWindow.room_in(Vector2i(1920, 1080), Vector2i(1920, 1053), Vector2i(0, 37)), Vector2i(1919, 1016))


func test_the_room_is_never_the_whole_screen() -> void:
	assert_eq(GameWindow.room_in(Vector2i(1920, 1080), Vector2i(1920, 1080), Vector2i.ZERO), Vector2i(1919, 1079),
		"A window as large as the screen is what fullscreen is for.")


func test_the_sizes_offered_are_those_that_fit() -> void:
	assert_eq(GameWindow.scales_for(Vector2i(1919, 1016)), [4, 5] as Array[int], "A 1080p screen.")
	assert_eq(GameWindow.scales_for(Vector2i(2559, 1380)), [4, 5, 6, 7] as Array[int], "A 1440p screen.")
	assert_eq(GameWindow.scales_for(Vector2i(3839, 2100)), [4, 5, 6, 7, 8, 9, 10, 11] as Array[int], "A 4K screen.")
	assert_eq(GameWindow.scales_for(Vector2i(1600, 900)), [4, 5] as Array[int], "One that only just fits is offered.")
	assert_eq(GameWindow.scales_for(Vector2i(2559, 1016)), [4, 5] as Array[int], "It must fit both ways.")


func test_the_smallest_is_offered_even_where_it_does_not_fit() -> void:
	assert_eq(GameWindow.scales_for(Vector2i(1365, 700)), [4] as Array[int])
	assert_eq(GameWindow.scales_for(Vector2i.ZERO), [4] as Array[int], "With no screen at all, as in a test.")


func test_a_player_who_has_chosen_no_size_gets_the_largest_that_fits() -> void:
	assert_eq(GameWindow.scale_in_use(GameWindow.LARGEST, Vector2i(1919, 1016)), 5)
	assert_eq(GameWindow.scale_in_use(GameWindow.LARGEST, Vector2i(2559, 1380)), 7)


func test_a_chosen_size_is_kept_while_it_fits() -> void:
	assert_eq(GameWindow.scale_in_use(4, Vector2i(1919, 1016)), 4)
	assert_eq(GameWindow.scale_in_use(7, Vector2i(1919, 1016)), 5, "Chosen on a larger screen: the largest that fits here.")
	assert_eq(GameWindow.scale_in_use(3, Vector2i(1919, 1016)), 5, "Never smaller than the smallest.")


func test_with_no_display_the_window_is_left_alone() -> void:
	var settings: GameSettings = GameSettings.new()
	settings.is_fullscreen = true
	var size: Vector2i = get_window().size
	var mode: Window.Mode = get_window().mode

	GameWindow.apply(get_window(), settings)

	assert_eq(get_window().mode, mode)
	assert_eq(get_window().size, size)
