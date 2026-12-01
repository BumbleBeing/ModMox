extends GutTest
## Card art is looked up by the Card Definition's file name in content/art/, with its credits
## and focus point in one manifest (A233). A crop keeps the focus point centered unless that
## would show past the art's edge. A picture asked for is kept loaded, and worker threads
## load the art a screen asks for ahead of making its faces.


func test_a_card_with_art_uses_its_image_and_credits_its_artist() -> void:
	var library: ArtLibrary = ArtLibrary.new()

	assert_not_null(library.texture("grizzly_bears"))
	assert_eq(library.artist("grizzly_bears"), "Jeff A. Menges")


func test_a_card_without_art_has_no_image_and_no_artist() -> void:
	var library: ArtLibrary = ArtLibrary.new()

	assert_null(library.texture("no_such_card"))
	assert_eq(library.artist("no_such_card"), "")


func test_the_focus_point_defaults_to_the_middle() -> void:
	assert_eq(ArtLibrary.new().focus("no_such_card"), Vector2(0.5, 0.5))


func test_a_crop_covers_the_box_keeping_the_art_in_proportion() -> void:
	# Wide art in a square box: the full height, and as much width as keeps it square.
	var crop: Rect2 = ArtLibrary.crop(Vector2(200, 100), Vector2(50, 50), Vector2(0.5, 0.5))

	assert_eq(crop.size, Vector2(0.5, 1.0))
	assert_eq(crop.position, Vector2(0.25, 0.0), "Centered on the focus point.")


func test_a_crop_follows_the_focus_point() -> void:
	var crop: Rect2 = ArtLibrary.crop(Vector2(200, 100), Vector2(50, 50), Vector2(0.4, 0.5))

	assert_almost_eq(crop.get_center().x, 0.4, 0.0001)


func test_a_crop_stops_at_the_arts_edge() -> void:
	var left: Rect2 = ArtLibrary.crop(Vector2(200, 100), Vector2(50, 50), Vector2(0.0, 0.5))
	var right: Rect2 = ArtLibrary.crop(Vector2(200, 100), Vector2(50, 50), Vector2(1.0, 0.5))

	assert_eq(left.position.x, 0.0)
	assert_eq(right.end.x, 1.0)


func test_tall_art_in_a_wide_box_crops_its_height() -> void:
	var crop: Rect2 = ArtLibrary.crop(Vector2(100, 200), Vector2(100, 50), Vector2(0.5, 0.2))

	assert_eq(crop.size, Vector2(1.0, 0.25))
	assert_almost_eq(crop.position.y, 0.075, 0.0001)


func test_an_emblems_art_is_looked_up_in_its_own_folder_and_manifest() -> void:
	var library: ArtLibrary = ArtLibrary.new()

	assert_eq(ArtLibrary.emblem_key("diviners_boon"), "emblems/diviners_boon")
	assert_null(library.texture(ArtLibrary.emblem_key("no_such_emblem")), "None yet: the user supplies it.")
	assert_eq(library.artist(ArtLibrary.emblem_key("no_such_emblem")), "")
	for key: String in library.entries:
		assert_false(key.begins_with(ArtLibrary.EMBLEMS) and not FileAccess.file_exists(ArtLibrary.EMBLEM_MANIFEST))


## Loading a card's art takes about 7 ms, so a picture asked for is kept loaded: a screen
## that makes a card's face again, or another screen that shows the card, loads nothing.
func test_art_asked_for_is_kept_loaded() -> void:
	var library: ArtLibrary = ArtLibrary.new()
	assert_false(library.is_kept("grizzly_bears"), "Nothing is kept before it is asked for.")

	library.texture("grizzly_bears")

	assert_true(library.is_kept("grizzly_bears"))
	assert_eq(library.kept_count(), 1)


func test_a_card_without_art_keeps_nothing() -> void:
	var library: ArtLibrary = ArtLibrary.new()

	library.texture("no_such_card")

	assert_eq(library.kept_count(), 0)


func test_only_so_many_pictures_are_kept_and_the_one_asked_for_longest_ago_goes_first() -> void:
	var library: ArtLibrary = ArtLibrary.new()
	library.kept_limit = 2

	library.texture("grizzly_bears")
	library.texture("lightning_bolt")
	library.texture("serra_angel")

	assert_eq(library.kept_count(), 2)
	assert_false(library.is_kept("grizzly_bears"), "The first asked for is let go.")
	assert_true(library.is_kept("lightning_bolt"))
	assert_true(library.is_kept("serra_angel"))


func test_asking_for_a_kept_picture_again_keeps_it_longer() -> void:
	var library: ArtLibrary = ArtLibrary.new()
	library.kept_limit = 2

	library.texture("grizzly_bears")
	library.texture("lightning_bolt")
	library.texture("grizzly_bears")
	library.texture("serra_angel")

	assert_true(library.is_kept("grizzly_bears"), "Asked for again, it was no longer the oldest.")
	assert_false(library.is_kept("lightning_bolt"))


func test_forgetting_lets_every_kept_picture_go() -> void:
	var library: ArtLibrary = ArtLibrary.new()
	library.texture("grizzly_bears")

	library.forget_kept()

	assert_eq(library.kept_count(), 0)


## A screen asks for the art of the cards it is about to show, a worker thread loads it,
## and the screen makes each face once its art is ready: the load is off the frame.
func test_requested_art_loads_on_a_thread_and_is_ready_when_it_has() -> void:
	var library: ArtLibrary = ArtLibrary.new()
	assert_false(library.is_ready("grizzly_bears"), "Never asked for, it would have to be loaded.")

	library.request("grizzly_bears")

	assert_true(library.is_loading("grizzly_bears"))
	await wait_until(func() -> bool: return library.is_ready("grizzly_bears"), 5.0)
	assert_true(library.is_ready("grizzly_bears"))
	assert_not_null(library.texture("grizzly_bears"))
	assert_true(library.is_kept("grizzly_bears"))
	assert_false(library.is_loading("grizzly_bears"), "Taken from its thread, it is loading no longer.")


func test_art_asked_for_while_it_loads_is_waited_for() -> void:
	var library: ArtLibrary = ArtLibrary.new()

	library.request("lightning_bolt")
	var art: Texture2D = library.texture("lightning_bolt")

	assert_not_null(art)
	assert_false(library.is_loading("lightning_bolt"))


func test_kept_art_is_ready_and_is_not_loaded_again() -> void:
	var library: ArtLibrary = ArtLibrary.new()
	library.texture("grizzly_bears")

	library.request("grizzly_bears")

	assert_true(library.is_ready("grizzly_bears"))
	assert_false(library.is_loading("grizzly_bears"))


func test_a_card_without_art_is_ready_at_once_and_loads_nothing() -> void:
	var library: ArtLibrary = ArtLibrary.new()

	library.request("no_such_card")

	assert_true(library.is_ready("no_such_card"), "Its face shows its name in the art window.")
	assert_false(library.is_loading("no_such_card"))


## Art whose screen went away before its thread finished is still taken from the thread,
## when the next is asked for, so nothing is left loaded that the library does not count.
func test_art_no_one_came_back_for_is_taken_when_more_is_requested() -> void:
	var library: ArtLibrary = ArtLibrary.new()
	library.request("grizzly_bears")
	await wait_until(func() -> bool: return library.is_ready("grizzly_bears"), 5.0)

	library.request("lightning_bolt")

	assert_true(library.is_kept("grizzly_bears"))
	assert_false(library.is_loading("grizzly_bears"))
	library.texture("lightning_bolt")


## Game ADR 0112: a card's art is named after its file, which is named after the card.
func test_a_cards_art_key_is_its_name_in_snake_case_without_apostrophes() -> void:
	assert_eq(ArtLibrary.card_key("Brimaz, King of Oreskos"), "brimaz_king_of_oreskos")
	assert_eq(ArtLibrary.card_key("Gaea's Might"), "gaeas_might")
	assert_eq(ArtLibrary.card_key("White-Black"), "white_black")
	assert_true(ArtLibrary.shared().has_art("brimaz_king_of_oreskos"))
	assert_false(ArtLibrary.shared().has_art("white_black"))
	assert_false(ArtLibrary.shared().has_art(""))
