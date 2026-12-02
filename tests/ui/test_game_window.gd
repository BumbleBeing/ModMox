extends GutTest
## The game's window (game ADR 0111): only ever a Window Size, a whole number of times a
## Backdrop's picture, so that the pixel art's pixels are even and text is sharp. The sizes
## offered are those that fit the screen, and a player who has chosen none gets the largest.


func test_the_sizes_offered_are_those_that_fit() -> void:
	assert_eq(GameWindow.scales_for(Vector2i(1919, 1016)), [4, 5] as Array[int], "A 1080p screen.")
	assert_eq(GameWindow.scales_for(Vector2i(2559, 1380)), [4, 5, 6, 7] as Array[int], "A 1440p screen.")
	assert_eq(GameWindow.scales_for(Vector2i(3839, 2100)), [4, 5, 6, 7, 8, 9, 10, 11] as Array[int], "A 4K screen.")
	assert_eq(GameWindow.scales_for(Vector2i(1600, 900)), [4, 5] as Array[int], "One that only just fits is offered.")
	assert_eq(GameWindow.scales_for(Vector2i(2559, 1016)), [4, 5] as Array[int], "It must fit both ways.")


func test_a_player_who_has_chosen_no_size_gets_the_largest_that_fits() -> void:
	assert_eq(GameWindow.scale_in_use(GameWindow.LARGEST, Vector2i(1919, 1016)), 5)
	assert_eq(GameWindow.scale_in_use(GameWindow.LARGEST, Vector2i(2559, 1380)), 7)
