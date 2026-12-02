extends GutTest
## The ring round the Pinned card (13h, ADR 0033) is a child of what it rings.


func after_each() -> void:
	await wait_process_frames(2)


func test_the_ring_is_part_of_its_host_and_comes_off_again() -> void:
	var host: Control = Control.new()
	add_child_autofree(host)

	BorderEffects.add_pin(host, Vector2(100, 140))
	assert_true(BorderEffects.has_pin(host))
	var ring: Control = host.get_node(BorderEffects.PIN).get_child(0) as Control
	assert_eq(ring.position, Vector2(-4, -4))
	assert_eq(ring.size, Vector2(108, 148))
	assert_eq((host.get_node(BorderEffects.PIN) as Control).mouse_filter, Control.MOUSE_FILTER_IGNORE)

	BorderEffects.remove_pin(host)
	assert_false(BorderEffects.has_pin(host))
