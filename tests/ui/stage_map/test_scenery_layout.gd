extends GutTest
## Scenery (ADR 0038, milestone 17): the Stage Map places each Stage's Scenery Kinds at
## random from the run's scenery seed, under its rules: wholly on the Map Backdrop, clear of
## every Node's edge by 40 pixels and every link by 16, and clear of each other.

const SEEDS: int = 25


## A Kind [param side] pixels square at [param scale], placing [param least] to [param most].
func _kind(side: int, scale: int, least: int, most: int, frames: int = 1) -> SceneryKind:
	var kind: SceneryKind = SceneryKind.new()
	kind.name = "Test %d" % side
	for frame: int in frames:
		var image: Image = Image.create_empty(side, side, false, Image.FORMAT_RGBA8)
		image.fill(Color(frame / 4.0, 0.5, 0.5))
		kind.frames.append(ImageTexture.create_from_image(image))
	kind.scale = scale
	kind.least = least
	kind.most = most
	kind.frames_per_second = 4.0 if frames > 1 else 0.0
	return kind


## A Kind is valid only with frames of one size, a scale and a count that make sense.
func test_a_kind_says_why_it_cannot_be_placed() -> void:
	assert_eq(_kind(16, 3, 1, 2, 2).validate(), "")
	assert_ne(_kind(16, 3, 3, 2).validate(), "", "Its least is above its most.")
	assert_ne(_kind(16, 0, 1, 2).validate(), "", "No scale.")
	var none: SceneryKind = _kind(16, 3, 1, 2)
	none.frames = []
	assert_ne(none.validate(), "", "No picture.")
	var uneven: SceneryKind = _kind(16, 3, 1, 2)
	uneven.frames.append(_kind(8, 3, 1, 2).frames[0])
	assert_ne(uneven.validate(), "", "Frames of two sizes.")
	var unmoving: SceneryKind = _kind(16, 3, 1, 2, 2)
	unmoving.frames_per_second = 0.0
	assert_ne(unmoving.validate(), "", "Frames but no rate.")
