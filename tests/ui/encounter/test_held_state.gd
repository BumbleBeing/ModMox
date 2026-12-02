extends GutTest
## What the Emblems and Potions buttons say (ADR 0032, A526): glowing while something
## could be used now, their own color while anything is left, and gray otherwise.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const HERO: int = MmEncounterSetup.HERO_PLAYER_ID
const Look := HeldState.Look


func test_the_button_glows_while_an_emblem_answers_a_click() -> void:
	var boon: MmObjectView = _held(7, [_once()])
	var view: MmPlayerView = MmPlayerView.new()
	view.viewer_id = HERO
	view.command = [boon]
	var clicks: DecisionClicks = DecisionClicks.of(PriorityDecision.new(HERO,
		[PassAction.new(), ActivateAbilityAction.new(7, 0)] as Array[MmAction]), view)

	assert_true(HeldState.is_usable(boon, clicks))
	assert_eq(HeldState.emblems_look([boon], clicks), Look.GLOWING)
	assert_false(HeldState.is_usable(boon, DecisionClicks.new()))


func _held(id: int, abilities: Array[MmAbility]) -> MmObjectView:
	var held: MmObjectView = MmObjectView.new()
	held.id = id
	held.controller_id = HERO
	held.abilities = abilities
	return held


func _once() -> ActivatedAbility:
	var ability: ActivatedAbility = Scenario.regenerate_ability(Scenario.mana_cost(0))
	ability.is_once_each_game = true
	return ability
