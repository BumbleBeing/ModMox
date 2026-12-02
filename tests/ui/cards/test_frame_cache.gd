extends GutTest
## Baked Frames are kept on disk between runs, so a Frame is composed once per player and
## not once per session. A kept Frame is used only if it was baked from the same frame
## images by the same code.

const FOLDER: String = "user://test_frame_cache/"

var _folder_before: String


func before_each() -> void:
	_folder_before = FrameCache.folder
	FrameCache.folder = FOLDER
	_empty_folder()
	FrameBaker.forget_baked()


func after_each() -> void:
	_empty_folder()
	DirAccess.remove_absolute(FOLDER)
	FrameCache.folder = _folder_before
	FrameBaker.forget_baked()


func test_a_damaged_file_is_ignored_and_the_frame_is_baked_again() -> void:
	var spec: FrameSpec = _spec(["b"])
	DirAccess.make_dir_recursive_absolute(FOLDER)
	var file: FileAccess = FileAccess.open(FrameCache.path_of(spec.key(), FrameBaker.stamp()), FileAccess.WRITE)
	file.store_string("not a frame")
	file.close()

	assert_null(FrameCache.load_image(spec.key(), FrameBaker.stamp()))
	var baked: Image = FrameBaker.image(spec)

	assert_eq(baked.get_size(), CardGeometry.BAKE_SIZE)
	assert_not_null(FrameCache.load_image(spec.key(), FrameBaker.stamp()), "The good one replaced it.")


func test_a_kept_image_of_the_wrong_size_is_not_used() -> void:
	var small: Image = Image.create_empty(10, 10, false, Image.FORMAT_RGBA8)
	FrameCache.save_image("card1:r", FrameBaker.stamp(), small)

	assert_null(FrameCache.load_image("card1:r", FrameBaker.stamp()))


func _spec(letters: Array[String], is_creature: bool = false) -> FrameSpec:
	var spec: FrameSpec = FrameSpec.new()
	spec.letters = letters
	spec.is_creature = is_creature
	return spec


func _empty_folder() -> void:
	if not DirAccess.dir_exists_absolute(FOLDER):
		return
	for file: String in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER + file)
