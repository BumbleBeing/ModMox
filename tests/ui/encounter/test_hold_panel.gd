extends GutTest
## The Hold Panel says "Holding Priority" in large type, and only while the Hold Key is down.

const BOX: Rect2 = Rect2(352, 6, 300, 68)


func test_it_takes_no_clicks() -> void:
	assert_eq(_panel().mouse_filter, Control.MOUSE_FILTER_IGNORE)


func _panel() -> HoldPanel:
	var panel: HoldPanel = HoldPanel.new()
	add_child_autofree(panel)
	panel.place(BOX)
	return panel
