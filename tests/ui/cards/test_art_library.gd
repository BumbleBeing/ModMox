extends GutTest
## Card art is looked up by the Card Definition's file name in content/art/, with its credits
## and focus point in one manifest (A233). A crop keeps the focus point centered unless that
## would show past the art's edge. A picture asked for is kept loaded, and worker threads
## load the art a screen asks for ahead of making its faces.


func test_a_card_without_art_has_no_image_and_no_artist() -> void:
	var library: ArtLibrary = ArtLibrary.new()

	assert_null(library.texture("no_such_card"))
	assert_eq(library.artist("no_such_card"), "")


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
