extends GutTest
## A card's Frame is worked out from its characteristics alone (ADR 0009), as a stack of
## layers from the card frame guide.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const ALPHA: String = "res://content/cards/alpha/%s.tres"


# --- Hybrid cards (engine ADR 0077) -------------------------------------------------


func test_a_hybrid_symbols_pip_is_named_for_its_two_colors_after_the_plain_ones() -> void:
	assert_eq(ManaSymbols.pip_names(Scenario.hybrid_cost(4, [[MmMana.Type.BLACK, MmMana.Type.RED]], [MmMana.Type.RED])),
		["4", "r", "br"] as Array[String])
	assert_eq(ManaSymbols.image_for("{B/R}"), "br", "In rules text too.")


func test_mana_cost_pips_come_generic_first_then_each_symbol() -> void:
	assert_eq(ManaSymbols.pip_names(Scenario.mana_cost(2, [MmMana.Type.RED, MmMana.Type.RED])), ["2", "r", "r"] as Array[String])
	assert_eq(ManaSymbols.pip_names(Scenario.mana_cost(0)), ["0"] as Array[String])
	assert_eq(ManaSymbols.pip_names(Scenario.mana_cost(0, [MmMana.Type.GREEN])), ["g"] as Array[String])
	assert_eq(ManaSymbols.pip_names(null), [] as Array[String], "No mana cost is not {0}.")


# --- Enchantments -------------------------------------------------------------------
