extends GutTest
## The filter bar draws a Collection Filter: a toggle for each color, card type, mana value
## and rarity, the sort order and how many cards are showing.

var _bar: FilterBar


func after_each() -> void:
	await wait_process_frames(2)


func test_clicking_a_toggle_changes_the_filter_and_says_so() -> void:
	var filter: CollectionFilter = CollectionFilter.new()
	_show(filter)
	watch_signals(_bar)

	_bar.press("color:r")
	_bar.press("multicolor")
	_bar.press("type:Instant")
	_bar.press("mana:6")
	_bar.press("rarity:power_nine")

	assert_eq(filter.colors, [MmCardTypes.CardColor.RED] as Array[MmCardTypes.CardColor])
	assert_true(filter.multicolor)
	assert_eq(filter.card_types, [MmCardTypes.CardType.INSTANT] as Array[MmCardTypes.CardType])
	assert_eq(filter.mana_values, [6] as Array[int])
	assert_eq(filter.rarities, [MmCardDefinition.Rarity.POWER_NINE] as Array[MmCardDefinition.Rarity])
	assert_signal_emit_count(_bar, "changed", 5)
	assert_eq(_icon_alpha("color:r"), 1.0)

	_bar.press("color:r")

	assert_eq(filter.colors.size(), 0, "A second click turns it off.")
	assert_almost_eq(_icon_alpha("color:r"), FilterBar.OFF_ALPHA, 0.001)


func test_typing_in_the_search_box_changes_the_filter() -> void:
	var filter: CollectionFilter = CollectionFilter.new()
	_show(filter)
	watch_signals(_bar)

	_bar.search_box().text = "knight"
	_bar.search_box().text_changed.emit("knight")

	assert_eq(filter.search, "knight")
	assert_signal_emit_count(_bar, "changed", 1)
	assert_false(_is_clear_disabled())


func test_clear_turns_everything_off_and_keeps_the_sort_order() -> void:
	var filter: CollectionFilter = CollectionFilter.new()
	filter.search = "bear"
	filter.colorless = true
	filter.rarities = [MmCardDefinition.Rarity.RARE]
	filter.sort_key = CollectionFilter.SortKey.TYPE
	_show(filter, 3)

	_bar.press("clear")

	assert_false(filter.is_active())
	assert_eq(filter.sort_key, CollectionFilter.SortKey.TYPE)
	assert_eq(_bar.search_box().text, "")
	assert_almost_eq(_icon_alpha("colorless"), FilterBar.OFF_ALPHA, 0.001)
	assert_almost_eq(_icon_alpha("rarity:rare"), FilterBar.OFF_ALPHA, 0.001)
	assert_true(_is_clear_disabled())


func _show(filter: CollectionFilter, shown: int = 111) -> void:
	_bar = FilterBar.new()
	add_child_autofree(_bar)
	_bar.setup(filter, shown, 111)


func _icon_alpha(key: String) -> float:
	return (_bar.toggle(key).get_child(0) as Control).modulate.a


func _is_clear_disabled() -> bool:
	return (_bar.toggle("clear") as Button).disabled
