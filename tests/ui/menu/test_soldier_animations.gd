extends GutTest
## The Menu Soldier's animations: each lasts seven seconds and starts and ends on the neutral
## frame, standing still as long at one end as at the other; the idles are Transition
## Animations, the keywords' looks Effect Animations, and each Effect Animation flashes its
## color on the way in and out.

const IDLES: Array[String] = ["lookout", "doze", "cheer"]
const KEYWORDS: Array[String] = [
	"boost", "lifelink", "deathtouch", "flying", "reach", "vigilance", "haste", "defender",
	"first_strike", "double_strike", "trample", "indestructible", "protection", "menace",
]
## The palette's bright blue (tools/sprites/modmox.gpl), protection's outermost ring.
const OUTER_RING: Color = Color8(74, 166, 224)


func test_every_frame_named_is_a_built_sprite() -> void:
	var frames: Array[String] = SoldierAnimations.frames()

	assert_has(frames, SoldierAnimations.NEUTRAL)
	for frame: String in frames:
		assert_true(ResourceLoader.exists(SoldierAnimations.SPRITES % frame), frame)
		assert_eq(frames.count(frame), 1, "%s is listed once" % frame)
	for animation: String in _every_animation():
		for step: Array in SoldierAnimations.steps_of(SoldierAnimations.timeline_of(animation)):
			assert_has(frames, step[0], "%s shows %s" % [animation, step[0]])


func _every_animation() -> Array:
	return SoldierAnimations.TRANSITIONS.keys() + SoldierAnimations.EFFECTS.keys()
