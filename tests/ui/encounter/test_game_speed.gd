extends GutTest
## Game Speed: one setting that scales every wait, move, flight and fade together (13d-2).


func test_a_speed_is_read_back_from_its_name_and_anything_else_is_normal() -> void:
	for speed: GameSpeed.Speed in GameSpeed.ALL:
		assert_eq(GameSpeed.named(GameSpeed.name_of(speed)), speed)
	assert_eq(GameSpeed.named("fast"), GameSpeed.Speed.FAST, "Whatever its capitals.")
	assert_eq(GameSpeed.named("Ludicrous"), GameSpeed.Speed.NORMAL)
	assert_eq(GameSpeed.named(""), GameSpeed.Speed.NORMAL)
	assert_eq(GameSpeed.named("Instant"), GameSpeed.Speed.NORMAL, "A speed the game no longer has.")
