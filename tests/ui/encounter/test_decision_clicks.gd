extends GutTest
## What clicking each thing answers for a Pending Decision, and the Glow drawn from the same
## map: targets orange-red, mana sources blue, everything else green.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const HERO: int = MmEncounterSetup.HERO_PLAYER_ID
const VILLAIN: int = MmEncounterSetup.VILLAIN_PLAYER_ID
const LAND_ID: int = 5


func test_no_decision_glows_nothing() -> void:
	var glow: DecisionClicks = DecisionClicks.of(null, _view())

	assert_eq(glow.glowing_ids().size(), 0)
	assert_eq(glow.players.size(), 0)
	assert_eq(glow.clickable_ids().size(), 0)
	assert_eq(glow.player_answers.size(), 0)


func test_paying_mana_glows_sources_blue_and_maps_each_pool_color_to_its_first_unit() -> void:
	var view: MmPlayerView = _view()
	view.mana_pools[HERO] = [MmMana.new(MmMana.Type.RED, 1), MmMana.new(MmMana.Type.GREEN, 1), MmMana.new(MmMana.Type.RED, 1)]
	var decision: PayManaDecision = PayManaDecision.new(HERO, [
		PayWithManaAction.new(0), PayWithManaAction.new(1), PayWithManaAction.new(2), ActivateAbilityAction.new(LAND_ID, 0),
	] as Array[MmAction], 1, [] as Array[MmMana.Type])

	var glow: DecisionClicks = DecisionClicks.of(decision, view)

	assert_eq(_kinds(glow), {LAND_ID: [DecisionClicks.Kind.MANA]})
	assert_eq(glow.pool_answers, {MmMana.Type.RED: 0, MmMana.Type.GREEN: 1}, "The answer that spends one unit of each color.")


func test_at_priority_a_land_answers_with_its_mana_ability_and_cards_in_hand_do_not_answer() -> void:
	var decision: PriorityDecision = PriorityDecision.new(HERO, [
		PassAction.new(), PlayLandAction.new(7), CastSpellAction.new(8), ActivateAbilityAction.new(LAND_ID, 0),
	] as Array[MmAction])

	var clicks: DecisionClicks = DecisionClicks.of(decision, _view())

	assert_eq(clicks.clickable_ids(), [LAND_ID] as Array[int], "One click on a card in hand answers nothing (A371).")
	var options: Array[ClickOption] = clicks.options_of(LAND_ID)
	assert_eq(options.size(), 1)
	assert_eq(options[0].answer, 3, "The index of the land's ability among the actions.")
	assert_true(options[0].is_mana)
	assert_eq(options[0].text, "{T}: Add {G}.", "As the ability is printed (A333).")
	assert_eq(clicks.options_of(7).size(), 0)
	assert_eq(clicks.options_of(99).size(), 0, "Something that is not offered has no answer.")


func test_a_card_in_hand_offers_to_be_cast_or_played_apart_from_what_a_click_answers() -> void:
	var view: MmPlayerView = _view()
	view.hand = [_card(7, "Forest"), _card(8, "Hill Giant"), _card(9, "Zap")]
	var decision: PriorityDecision = PriorityDecision.new(HERO, [
		PassAction.new(), PlayLandAction.new(7), CastSpellAction.new(8), ActivateAbilityAction.new(LAND_ID, 0),
	] as Array[MmAction])

	var clicks: DecisionClicks = DecisionClicks.of(decision, view)

	assert_eq(clicks.hand_options_of(7).size(), 1)
	assert_eq(clicks.hand_options_of(7)[0].answer, 1, "The index of playing the Forest among the actions.")
	assert_eq(clicks.hand_options_of(7)[0].text, "Play Forest")
	assert_false(clicks.hand_options_of(7)[0].is_mana)
	assert_eq(clicks.hand_options_of(8)[0].answer, 2)
	assert_eq(clicks.hand_options_of(8)[0].text, "Cast Hill Giant")
	assert_eq(_kinds(clicks)[7], [DecisionClicks.Kind.PLAY])
	assert_eq(_kinds(clicks)[8], [DecisionClicks.Kind.PLAY])
	assert_eq(clicks.hand_options_of(9).size(), 0, "A card that cannot be cast offers nothing")
	assert_false(clicks.glowing_ids().has(9), "and does not glow.")
	assert_eq(clicks.hand_options_of(LAND_ID).size(), 0, "A permanent's ability is not played from the hand.")
	assert_eq(clicks.options_of(7).size(), 0)
	assert_eq(clicks.options_of(8).size(), 0)


func test_a_card_with_two_ways_to_be_played_offers_both_in_answer_order() -> void:
	var view: MmPlayerView = _view()
	view.hand = [_card(8, "Dryad Arbor")]
	var decision: PriorityDecision = PriorityDecision.new(HERO, [
		CastSpellAction.new(8), PassAction.new(), PlayLandAction.new(8),
	] as Array[MmAction])

	var options: Array[ClickOption] = DecisionClicks.of(decision, view).hand_options_of(8)

	assert_eq(options.size(), 2)
	assert_eq([options[0].answer, options[1].answer], [0, 2])
	assert_eq([options[0].text, options[1].text], ["Cast Dryad Arbor", "Play Dryad Arbor"])


func test_nothing_is_played_from_the_hand_outside_priority() -> void:
	var view: MmPlayerView = _view()
	view.hand = [_card(7, "Forest")]

	assert_eq(DecisionClicks.of(ChooseCardsToDiscardDecision.new(HERO, 1, [7] as Array[int]), view).hand_options_of(7).size(), 0)
	assert_eq(DecisionClicks.of(null, view).hand_options_of(7).size(), 0)


func test_a_permanent_whose_ability_is_not_offered_has_no_answer_and_no_glow() -> void:
	# A tapped land, or a creature that came in this turn: the engine does not offer it.
	var decision: PriorityDecision = PriorityDecision.new(HERO, [PassAction.new()] as Array[MmAction])

	var clicks: DecisionClicks = DecisionClicks.of(decision, _view())

	assert_eq(clicks.options_of(LAND_ID).size(), 0)
	assert_false(clicks.glowing_ids().has(LAND_ID))


func test_an_emblems_ability_is_answered_by_a_click_and_glows_green() -> void:
	# ADR 0032, A537: clicked on its entry in the Emblems window, and green as a card to
	# play is, not the purple of a permanent's ability.
	var view: MmPlayerView = _view()
	view.command = [_held(30, "Storm", [_ping()])]
	var decision: PriorityDecision = PriorityDecision.new(HERO, [
		PassAction.new(), ActivateAbilityAction.new(30, 0),
	] as Array[MmAction])

	var clicks: DecisionClicks = DecisionClicks.of(decision, view)

	assert_eq(clicks.options_of(30).size(), 1)
	assert_eq(clicks.options_of(30)[0].answer, 1)
	assert_eq(clicks.options_of(30)[0].text, "{T}: This emblem deals 1 damage to any target.")
	assert_eq(_kinds(clicks), {30: [DecisionClicks.Kind.PLAY]})


func test_an_emblem_with_several_usable_abilities_offers_each() -> void:
	var view: MmPlayerView = _view()
	view.command = [_held(30, "Storm", [_ping(), FlyingAbility.new(), Scenario.regenerate_ability(Scenario.mana_cost(0))])]
	var decision: PriorityDecision = PriorityDecision.new(HERO, [
		PassAction.new(), ActivateAbilityAction.new(30, 0), ActivateAbilityAction.new(30, 2),
	] as Array[MmAction])

	var clicks: DecisionClicks = DecisionClicks.of(decision, view)

	assert_eq(clicks.options_of(30).size(), 2, "The Option Menu's rows.")
	assert_eq(clicks.options_of(30)[1].answer, 2)
	assert_eq(clicks.options_of(30)[1].text, "{0}: Regenerate this emblem.")


func test_each_half_of_reconfigure_has_its_own_row_and_the_card_calls_itself_this_permanent() -> void:
	var view: MmPlayerView = _view()
	var abilities: Array[MmAbility] = [Scenario.regenerate_ability(Scenario.mana_cost(0))]
	abilities.append_array(Scenario.reconfigure(Scenario.mana_cost(2)))
	var sash: MmObjectView = _permanent(40, abilities)
	sash.card_types = [MmCardTypes.CardType.ARTIFACT]
	view.battlefield.append(sash)
	var decision: PriorityDecision = PriorityDecision.new(HERO, [
		PassAction.new(), ActivateAbilityAction.new(40, 0), ActivateAbilityAction.new(40, 1), ActivateAbilityAction.new(40, 2),
	] as Array[MmAction])

	var clicks: DecisionClicks = DecisionClicks.of(decision, view)

	var rows: Array = clicks.options_of(40).map(func(option: ClickOption) -> String: return option.text)
	assert_eq(rows, ["{0}: Regenerate this permanent.", "Reconfigure {2}: attach", "Reconfigure {2}: unattach"])


func test_a_potion_is_answered_by_a_click_glows_green_and_reads_without_a_cost() -> void:
	var view: MmPlayerView = _view()
	var potion: MmObjectView = _held(31, "Big Gulp", (load("res://content/potions/big_gulp.card") as MmCardDefinition).abilities)
	potion.potion_index = 0
	view.potions = [potion]
	var decision: PriorityDecision = PriorityDecision.new(HERO, [
		PassAction.new(), ActivateAbilityAction.new(31, 0),
	] as Array[MmAction])

	var clicks: DecisionClicks = DecisionClicks.of(decision, view)

	assert_eq(clicks.options_of(31).size(), 1)
	assert_eq(clicks.options_of(31)[0].text, "Target creature gets +2/+2 until end of turn.")
	assert_eq(_kinds(clicks), {31: [DecisionClicks.Kind.PLAY]})


func test_an_emblem_or_potion_that_cannot_be_used_offers_nothing() -> void:
	var view: MmPlayerView = _view()
	view.command = [_held(30, "Storm", [_ping()])]

	var clicks: DecisionClicks = DecisionClicks.of(PriorityDecision.new(HERO, [PassAction.new()] as Array[MmAction]), view)

	assert_eq(clicks.options_of(30).size(), 0)
	assert_eq(clicks.glowing_ids().size(), 0)


func test_an_ability_that_is_not_a_mana_ability_glows_purple_and_says_what_it_does() -> void:
	var view: MmPlayerView = _view()
	view.battlefield.append(_permanent(6, [_ping()]))
	var decision: PriorityDecision = PriorityDecision.new(HERO, [
		PassAction.new(), ActivateAbilityAction.new(6, 0),
	] as Array[MmAction])

	var clicks: DecisionClicks = DecisionClicks.of(decision, view)

	assert_eq(_kinds(clicks), {6: [DecisionClicks.Kind.ABILITY]})
	assert_eq(clicks.options_of(6)[0].answer, 1)
	assert_false(clicks.options_of(6)[0].is_mana)
	assert_eq(clicks.options_of(6)[0].text, "{T}: This creature deals 1 damage to any target.")


func test_a_permanent_with_two_abilities_has_two_answers_in_order_and_glows_for_each_kind_it_offers() -> void:
	var view: MmPlayerView = _view()
	view.battlefield.append(_permanent(6, [Scenario.tap_for_mana(MmMana.Type.RED, 1), _ping()]))
	view.battlefield.append(_permanent(7, [_ping(), Scenario.tap_for_mana(MmMana.Type.RED, 1)]))
	view.battlefield.append(_permanent(8, [Scenario.tap_for_mana(MmMana.Type.RED, 1), Scenario.tap_for_mana(MmMana.Type.BLUE, 1)]))
	view.battlefield.append(_permanent(9, [_ping(), _ping()]))
	var decision: PriorityDecision = PriorityDecision.new(HERO, [
		PassAction.new(), ActivateAbilityAction.new(6, 0), ActivateAbilityAction.new(6, 1),
		ActivateAbilityAction.new(7, 0), ActivateAbilityAction.new(7, 1),
		ActivateAbilityAction.new(8, 0), ActivateAbilityAction.new(8, 1),
		ActivateAbilityAction.new(9, 0), ActivateAbilityAction.new(9, 1),
	] as Array[MmAction])

	var clicks: DecisionClicks = DecisionClicks.of(decision, view)

	assert_eq(clicks.options_of(6).size(), 2)
	assert_eq(clicks.options_of(6)[0].answer, 1)
	assert_eq(clicks.options_of(6)[1].answer, 2)
	assert_eq(clicks.options_of(6)[1].text, "{T}: This creature deals 1 damage to any target.")
	var both: Array = [DecisionClicks.Kind.ABILITY, DecisionClicks.Kind.MANA]
	assert_eq(_kinds(clicks)[6], both, "Mana first, then another ability: both kinds, the ability's first.")
	assert_eq(_kinds(clicks)[7], both, "The same pair whichever the engine lists first.")
	assert_eq(_kinds(clicks)[8], [DecisionClicks.Kind.MANA], "Blue alone when mana is all it offers.")
	assert_eq(_kinds(clicks)[9], [DecisionClicks.Kind.ABILITY], "Each kind once, however many abilities.")
	assert_eq(clicks.colors_of(6), [DecisionClicks.color_of(DecisionClicks.Kind.ABILITY), DecisionClicks.color_of(DecisionClicks.Kind.MANA)] as Array[Color])
	assert_eq(clicks.colors_of(8), [DecisionClicks.color_of(DecisionClicks.Kind.MANA)] as Array[Color])
	assert_eq(clicks.colors_of(99).size(), 0, "Nothing offered, no Glow.")


func test_a_card_in_hand_offers_its_abilities_after_the_ways_to_play_it() -> void:
	var view: MmPlayerView = _view()
	view.hand = [_in_hand(7, "Cycler", [Scenario.cycling(Scenario.mana_cost(2))]), _in_hand(9, "Only Ability", [Scenario.tap_for_mana(MmMana.Type.RED, 1)])]
	var decision: PriorityDecision = PriorityDecision.new(HERO, [
		ActivateAbilityAction.new(7, 0), PassAction.new(), CastSpellAction.new(7), ActivateAbilityAction.new(9, 0),
	] as Array[MmAction])

	var clicks: DecisionClicks = DecisionClicks.of(decision, view)
	var options: Array[ClickOption] = clicks.hand_options_of(7)

	assert_eq(options.size(), 2)
	assert_eq([options[0].text, options[1].text], ["Cast Cycler", "Cycling {2}"])
	assert_eq([options[0].answer, options[1].answer], [2, 0])
	assert_eq(clicks.hand_options_of(9).size(), 1, "A card with only an ability is let go to use it.")
	assert_eq(clicks.hand_options_of(9)[0].answer, 3)
	assert_true(clicks.hand_options_of(9)[0].is_mana)
	assert_eq(clicks.options_of(7).size(), 0, "One click on a card in hand still answers nothing (A371).")
	assert_eq(clicks.clickable_ids().size(), 0)


func test_while_paying_each_source_answers_with_its_own_step() -> void:
	var view: MmPlayerView = _view()
	view.battlefield.append(_permanent(6, [Scenario.tap_for_mana(MmMana.Type.RED, 1)]))
	view.mana_pools[HERO] = [MmMana.new(MmMana.Type.RED, 1)]
	var decision: PayManaDecision = PayManaDecision.new(HERO, [
		PayWithManaAction.new(0), ActivateAbilityAction.new(LAND_ID, 0), ActivateAbilityAction.new(6, 0),
	] as Array[MmAction], 2, [] as Array[MmMana.Type])

	var clicks: DecisionClicks = DecisionClicks.of(decision, view)

	assert_eq(clicks.options_of(LAND_ID)[0].answer, 1)
	assert_eq(clicks.options_of(6)[0].answer, 2)
	assert_eq(clicks.pool_answers, {MmMana.Type.RED: 0})
	assert_eq(decision.validate(clicks.options_of(6)[0].answer), "")


func test_while_paying_an_artifact_improvises_blue_and_one_with_mana_offers_both() -> void:
	# Engine ADR 0099: tapping an artifact for improvise pays {1} of a spell with improvise.
	var view: MmPlayerView = _view()
	view.battlefield.append_array([_permanent(6, []), _permanent(7, [Scenario.tap_for_mana(MmMana.Type.RED, 1)])])
	var decision: PayManaDecision = PayManaDecision.new(HERO, [
		ActivateAbilityAction.new(7, 0), ImproviseAction.new(6), ImproviseAction.new(7),
	] as Array[MmAction], 2, [] as Array[MmMana.Type])

	var clicks: DecisionClicks = DecisionClicks.of(decision, view)

	assert_eq(clicks.options_of(6).size(), 1)
	assert_eq(clicks.options_of(6)[0].answer, 1)
	assert_eq(clicks.options_of(6)[0].row_text, "Improvise")
	assert_eq(clicks.options_of(6)[0].text, "Improvise: Tap this artifact to pay {1}.")
	assert_eq(_kinds(clicks)[6], [DecisionClicks.Kind.MANA])
	assert_eq(clicks.options_of(7).map(func(option: ClickOption) -> int: return option.answer), [0, 2])
	assert_eq(DecisionClicks.object_of(ImproviseAction.new(6)), 6)


func test_while_paying_a_creature_convokes_blue_with_a_row_for_each_color_it_is_offered_as() -> void:
	# Engine ADR 0113, the user's words: "Convoke", "Convoke {G}", "Convoke: Tap this creature
	# to pay {G}."
	var view: MmPlayerView = _view()
	view.battlefield.append_array([_permanent(6, []), _permanent(7, []), _permanent(8, [])])
	var decision: PayManaDecision = PayManaDecision.new(HERO, [
		ConvokeAction.new(6, MmMana.Type.GREEN), ConvokeAction.new(7, MmMana.Type.WHITE), ConvokeAction.new(7, MmMana.Type.GREEN),
		ConvokeAction.new(8, MmMana.NO_TYPE),
	] as Array[MmAction], 1, [MmMana.Type.GREEN, MmMana.Type.WHITE] as Array[MmMana.Type])

	var clicks: DecisionClicks = DecisionClicks.of(decision, view)

	assert_eq(clicks.options_of(6)[0].row_text, "Convoke")
	assert_eq(clicks.options_of(6)[0].text, "Convoke: Tap this creature to pay {G}.")
	assert_eq(clicks.options_of(7).map(func(option: ClickOption) -> String: return option.row_text), ["Convoke {W}", "Convoke {G}"])
	assert_eq(clicks.options_of(8)[0].text, "Convoke: Tap this creature to pay {1}.")
	assert_eq(_kinds(clicks)[6], [DecisionClicks.Kind.MANA])
	assert_eq(DecisionClicks.object_of(ConvokeAction.new(7, MmMana.Type.WHITE)), 7)


func test_a_creature_in_combat_glows_gold_after_whatever_else_it_glows_as() -> void:
	var view: MmPlayerView = _view()
	view.battlefield.append(_permanent(6, [Scenario.tap_for_mana(MmMana.Type.RED, 1), _ping()]))
	view.battlefield.append(_permanent(9, [_ping()]))
	var clicks: DecisionClicks = DecisionClicks.of(PriorityDecision.new(HERO, [
		PassAction.new(), ActivateAbilityAction.new(6, 0), ActivateAbilityAction.new(6, 1), ActivateAbilityAction.new(9, 0),
	] as Array[MmAction]), view)
	var gold: Color = DecisionClicks.color_of(DecisionClicks.Kind.COMBAT)
	var blue: Color = DecisionClicks.color_of(DecisionClicks.Kind.MANA)
	var purple: Color = DecisionClicks.color_of(DecisionClicks.Kind.ABILITY)

	clicks.glow_in_combat(9)
	clicks.glow_in_combat(6)
	clicks.glow_in_combat(40)
	clicks.glow_in_combat(40)

	assert_eq(clicks.colors_of(9), [purple, gold] as Array[Color], "What a click does first, then gold.")
	assert_eq(clicks.colors_of(40), [gold] as Array[Color], "Offered nothing, it is gold alone,")
	assert_eq(clicks.kinds_of(40), [DecisionClicks.Kind.COMBAT] as Array[DecisionClicks.Kind], "and only once.")
	assert_true(clicks.options_of(40).is_empty(), "Gold comes with no click answer.")
	assert_eq(clicks.colors_of(6), [purple, blue] as Array[Color], "Three kinds show the first two: what it offers.")
	assert_eq(clicks.preview_colors_of(6, PaymentPlan.new()), [purple, gold] as Array[Color],
		"When the Tap Preview takes its blue away, gold has room.")


func test_while_auto_tap_pays_what_is_left_to_tap_glows_and_nothing_takes_a_click() -> void:
	var left: PaymentPlan = PaymentPlan.new()
	left.add_source(LAND_ID)
	left.add_pool(MmMana.Type.RED)

	var clicks: DecisionClicks = DecisionClicks.of_payment(left)

	assert_eq(clicks.kinds_of(LAND_ID), [DecisionClicks.Kind.AUTO_TAP] as Array[DecisionClicks.Kind])
	assert_true(clicks.options_of(LAND_ID).is_empty())
	assert_true(clicks.clickable_ids().is_empty())
	assert_eq(clicks.pool_marks, [MmMana.Type.RED] as Array[MmMana.Type])
	assert_true(clicks.pool_answers.is_empty(), "A marked color is shown, not offered.")


func test_while_targeting_each_candidate_answers_with_its_index_and_nothing_else_does() -> void:
	var decision: ChooseTargetDecision = ChooseTargetDecision.new(HERO, 20, 0,
		[MmReference.to_player(HERO), MmReference.to_player(VILLAIN), MmReference.to_object(11)] as Array[MmReference])

	var clicks: DecisionClicks = DecisionClicks.of(decision, _view())

	assert_eq(clicks.player_answers, {HERO: 0, VILLAIN: 1})
	assert_eq(clicks.clickable_ids(), [11] as Array[int])
	assert_eq(clicks.options_of(11)[0].answer, 2)
	assert_eq(clicks.options_of(LAND_ID).size(), 0, "A permanent that is not a candidate.")
	assert_eq(decision.validate(clicks.options_of(11)[0].answer), "")


func test_a_choice_made_on_resolution_glows_and_answers_as_a_target_does() -> void:
	var decision: ChooseObjectDecision = ChooseObjectDecision.new(HERO, 20, 0, Scenario.of_type(MmCardTypes.CardType.CREATURE),
		[MmReference.to_object(11), MmReference.to_object(12)] as Array[MmReference])

	var clicks: DecisionClicks = DecisionClicks.of(decision, _view())

	assert_eq(_kinds(clicks), {11: [DecisionClicks.Kind.TARGET], 12: [DecisionClicks.Kind.TARGET]})
	assert_eq(clicks.options_of(12)[0].answer, 1)
	assert_eq(clicks.options_of(12)[0].text, "Choose")
	assert_eq(clicks.options_of(LAND_ID).size(), 0, "A permanent that is not a candidate.")
	assert_eq(clicks.players.size(), 0)
	assert_eq(decision.validate(clicks.options_of(11)[0].answer), "")


func test_each_legend_the_legend_rule_asks_about_glows_and_one_click_keeps_it() -> void:
	var decision: ChooseLegendToKeepDecision = ChooseLegendToKeepDecision.new(HERO, "Legend", [11, 12] as Array[int])

	var clicks: DecisionClicks = DecisionClicks.of(decision, _view())

	assert_eq(_kinds(clicks), {11: [DecisionClicks.Kind.TARGET], 12: [DecisionClicks.Kind.TARGET]})
	assert_eq(clicks.options_of(12).size(), 1)
	assert_eq(clicks.options_of(12)[0].answer, 1)
	assert_eq(clicks.options_of(12)[0].text, "Keep")
	assert_eq(clicks.options_of(LAND_ID).size(), 0, "A permanent that is not a candidate.")
	assert_eq(decision.validate(clicks.options_of(11)[0].answer), "")


func test_a_kind_with_no_input_of_its_own_glows_but_gives_no_click_answers() -> void:
	var attackers: DecisionClicks = DecisionClicks.of(DeclareAttackersDecision.new(HERO, [3, 4] as Array[int]), _view())
	var discard: DecisionClicks = DecisionClicks.of(ChooseCardsToDiscardDecision.new(HERO, 1, [1, 2] as Array[int]), _view())
	var divide: DecisionClicks = DecisionClicks.of(DivideCombatDamageDecision.new(HERO, 3, 4,
		[MmReference.to_object(9), MmReference.to_player(VILLAIN)] as Array[MmReference], [2] as Array[int]), _view())

	assert_eq(attackers.glowing_ids().size(), 2)
	assert_eq(attackers.clickable_ids().size(), 0)
	assert_eq(discard.clickable_ids().size(), 0)
	assert_eq(divide.clickable_ids().size(), 0)
	assert_eq(divide.player_answers.size(), 0)


func test_a_target_in_a_graveyard_marks_the_pile_it_is_in() -> void:
	var view: MmPlayerView = _view()
	view.graveyards = {HERO: [_card(30, "Scathe Zombies"), _card(31, "Terror")], VILLAIN: [_card(40, "Hill Giant")]}
	var decision: ChooseTargetDecision = ChooseTargetDecision.new(HERO, 20, 0, [MmReference.to_object(30)] as Array[MmReference])

	var clicks: DecisionClicks = DecisionClicks.of(decision, view)

	assert_eq(clicks.piles(), ["hero_graveyard"] as Array[String])
	assert_true(clicks.is_only_in_piles(), "Every answer is a card in a pile.")
	assert_eq(clicks.options_of(30)[0].answer, 0)
	assert_eq(clicks.options_of(31).size(), 0, "A card there that is not a candidate.")


func test_targets_in_both_graveyards_mark_both_piles_the_heros_first() -> void:
	var view: MmPlayerView = _view()
	view.graveyards = {HERO: [_card(30, "Scathe Zombies")], VILLAIN: [_card(40, "Hill Giant")]}
	var decision: ChooseTargetDecision = ChooseTargetDecision.new(HERO, 20, 0,
		[MmReference.to_object(40), MmReference.to_object(30)] as Array[MmReference])

	var clicks: DecisionClicks = DecisionClicks.of(decision, view)

	assert_eq(clicks.piles(), ["hero_graveyard", "villain_graveyard"] as Array[String])
	assert_true(clicks.is_only_in_piles())


func test_a_choice_between_the_battlefield_and_a_graveyard_is_not_only_in_piles() -> void:
	var view: MmPlayerView = _view()
	view.graveyards = {HERO: [_card(30, "Scathe Zombies")], VILLAIN: []}
	var permanent: ChooseTargetDecision = ChooseTargetDecision.new(HERO, 20, 0,
		[MmReference.to_object(LAND_ID), MmReference.to_object(30)] as Array[MmReference])
	var player: ChooseTargetDecision = ChooseTargetDecision.new(HERO, 20, 0,
		[MmReference.to_player(VILLAIN), MmReference.to_object(30)] as Array[MmReference])

	assert_eq(DecisionClicks.of(permanent, view).piles(), ["hero_graveyard"] as Array[String])
	assert_false(DecisionClicks.of(permanent, view).is_only_in_piles())
	assert_false(DecisionClicks.of(player, view).is_only_in_piles())


func test_no_pile_is_marked_when_nothing_in_one_answers() -> void:
	var view: MmPlayerView = _view()
	view.graveyards = {HERO: [_card(30, "Scathe Zombies")], VILLAIN: []}
	var decision: ChooseTargetDecision = ChooseTargetDecision.new(HERO, 20, 0, [MmReference.to_object(LAND_ID)] as Array[MmReference])

	assert_eq(DecisionClicks.of(decision, view).piles(), [] as Array[String])
	assert_false(DecisionClicks.of(decision, view).is_only_in_piles())
	assert_false(DecisionClicks.of(null, view).is_only_in_piles(), "Nothing answers at all.")


func _ping() -> ActivatedAbility:
	var ability: ActivatedAbility = ActivatedAbility.new()
	ability.costs = [TapCost.new()]
	ability.targets = [Scenario.any_target()]
	ability.effects = [Scenario.deal_damage(1, Scenario.targeted(0))]
	return ability


func test_a_card_with_bestow_offers_a_second_row_that_casts_it_with_bestow() -> void:
	# Engine ADR 0089, the user's words.
	var view: MmPlayerView = _view()
	view.hand = [_card(30, "Nimbus Naiad")]
	var decision: PriorityDecision = PriorityDecision.new(HERO, [PassAction.new(), CastSpellAction.new(30),
		CastSpellAction.new(30, false, true)] as Array[MmAction])

	var clicks: DecisionClicks = DecisionClicks.of(decision, view)

	var rows: Array[String] = []
	for option: ClickOption in clicks.hand_options_of(30):
		rows.append(option.text)
	assert_eq(rows, ["Cast Nimbus Naiad", "Cast Nimbus Naiad with bestow"] as Array[String])
	assert_eq(clicks.hand_options_of(30)[1].answer, 2)


func test_a_card_with_a_choice_of_additional_costs_offers_a_row_for_each_choice() -> void:
	# Engine ADR 0086's second addendum, the user's words: "Cast Bayou Groff by sacrificing a
	# creature" and "Cast Bayou Groff by paying {3}".
	var view: MmPlayerView = _view()
	var groff: MmObjectView = _card(30, "Bayou Groff")
	groff.abilities = Scenario.groff().abilities
	view.hand = [groff]
	var decision: PriorityDecision = PriorityDecision.new(HERO, [PassAction.new(), CastSpellAction.new(30),
		CastSpellAction.new(30, false, false, false, true)] as Array[MmAction])

	var clicks: DecisionClicks = DecisionClicks.of(decision, view)

	var rows: Array[String] = []
	for option: ClickOption in clicks.hand_options_of(30):
		rows.append(option.text)
	assert_eq(rows, ["Cast Bayou Groff by sacrificing a creature", "Cast Bayou Groff by paying {3}"] as Array[String])
	assert_eq(clicks.hand_options_of(30)[1].answer, 2)


func test_a_card_with_an_optional_additional_cost_offers_a_second_row_that_pays_it() -> void:
	# Engine ADR 0086's third addendum, the user's words: "Cast Voltage Surge" and "Cast
	# Voltage Surge by sacrificing an artifact".
	var view: MmPlayerView = _view()
	var surge: MmObjectView = _card(30, "Voltage Surge")
	var costs: Array[MmCost] = [Scenario.sacrifice_permanents(1, Scenario.of_type(MmCardTypes.CardType.ARTIFACT))]
	surge.abilities = [Scenario.optional_additional_cost(costs)]
	view.hand = [surge]
	var decision: PriorityDecision = PriorityDecision.new(HERO, [PassAction.new(), CastSpellAction.new(30),
		CastSpellAction.new(30, false, false, false, true)] as Array[MmAction])

	var clicks: DecisionClicks = DecisionClicks.of(decision, view)

	var rows: Array[String] = []
	for option: ClickOption in clicks.hand_options_of(30):
		rows.append(option.text)
	assert_eq(rows, ["Cast Voltage Surge", "Cast Voltage Surge by sacrificing an artifact"] as Array[String])
	assert_eq(clicks.hand_options_of(30)[1].answer, 2)


func test_a_card_with_kicker_offers_a_second_row_that_casts_it_kicked() -> void:
	# Engine ADR 0086's third addendum, the user's words: "Cast Cinderclasm with kicker".
	var view: MmPlayerView = _view()
	var clasm: MmObjectView = _card(30, "Cinderclasm")
	clasm.abilities = [Scenario.kicker(Scenario.mana_cost(0, [MmMana.Type.RED]))]
	view.hand = [clasm]
	var decision: PriorityDecision = PriorityDecision.new(HERO, [PassAction.new(), CastSpellAction.new(30),
		CastSpellAction.new(30, false, false, false, true)] as Array[MmAction])

	var clicks: DecisionClicks = DecisionClicks.of(decision, view)

	var rows: Array[String] = []
	for option: ClickOption in clicks.hand_options_of(30):
		rows.append(option.text)
	assert_eq(rows, ["Cast Cinderclasm", "Cast Cinderclasm with kicker"] as Array[String])


func test_a_card_with_an_alternative_cost_offers_a_second_row_that_casts_it_for_that_cost() -> void:
	# Engine ADR 0093, the user's words.
	var view: MmPlayerView = _view()
	view.hand = [_card(30, "Zahid, Djinn of the Lamp")]
	var decision: PriorityDecision = PriorityDecision.new(HERO, [PassAction.new(), CastSpellAction.new(30),
		CastSpellAction.new(30, false, false, true)] as Array[MmAction])

	var clicks: DecisionClicks = DecisionClicks.of(decision, view)

	var rows: Array[String] = []
	for option: ClickOption in clicks.hand_options_of(30):
		rows.append(option.text)
	assert_eq(rows, ["Cast Zahid, Djinn of the Lamp", "Cast Zahid, Djinn of the Lamp for its alternative cost"] as Array[String])
	assert_eq(clicks.hand_options_of(30)[1].answer, 2)


func test_a_card_cast_from_the_graveyard_is_clicked_in_its_window_and_its_pile_glows_green() -> void:
	var view: MmPlayerView = _view()
	view.graveyards[HERO] = [_card(30, "Daydream")]
	var decision: PriorityDecision = PriorityDecision.new(HERO, [PassAction.new(), CastSpellAction.new(30)] as Array[MmAction])

	var clicks: DecisionClicks = DecisionClicks.of(decision, view)

	assert_eq(clicks.piles(), ["hero_graveyard"] as Array[String], "Game ADR 0049: its pile glows.")
	assert_eq(clicks.pile_kind_of("hero_graveyard"), DecisionClicks.Kind.PLAY, "Green, as a card to play is.")
	assert_false(clicks.is_only_in_piles(), "Passing is an answer too, so its window waits for a click on the pile.")
	assert_eq(clicks.options_of(30).size(), 1, "Clicked once in the window, it is cast.")
	assert_eq(clicks.options_of(30)[0].answer, 1)
	assert_eq(clicks.options_of(30)[0].text, "Cast Daydream with flashback")
	assert_eq(clicks.hand_options_of(30).size(), 0, "It is not in the hand.")
	assert_eq(_kinds(clicks), {30: [DecisionClicks.Kind.PLAY]})


func test_a_card_with_flashback_and_escape_has_a_click_in_its_window_for_each_cast() -> void:
	# Engine ADR 0131, game ADR 0049's addendum: each is its own cast, clicked as flashback is.
	var view: MmPlayerView = _view()
	var cunning: MmObjectView = _card(30, "Cunning")
	var two_others: Array[MmCost] = [Scenario.exile_other_cards(2)]
	cunning.abilities = [Scenario.flashback(Scenario.mana_cost(1)), Scenario.escape(Scenario.mana_cost(2), two_others)]
	view.graveyards[HERO] = [cunning]
	var decision: PriorityDecision = PriorityDecision.new(HERO, [PassAction.new(), CastSpellAction.new(30),
		CastSpellAction.new(30, false, false, false, false, 0, false, true)] as Array[MmAction])

	var clicks: DecisionClicks = DecisionClicks.of(decision, view)

	assert_eq(clicks.piles(), ["hero_graveyard"] as Array[String])
	assert_eq(clicks.pile_kind_of("hero_graveyard"), DecisionClicks.Kind.PLAY)
	var answers: Array[int] = []
	for option: ClickOption in clicks.options_of(30):
		answers.append(option.answer)
	assert_eq(answers, [1, 2] as Array[int], "One click casts it with flashback, the other for its escape cost.")
	assert_eq(clicks.hand_options_of(30).size(), 0, "It is not in the hand.")


func test_an_ability_of_a_card_in_the_graveyard_is_clicked_in_its_window_and_its_pile_glows_purple() -> void:
	# Engine ADR 0094: Sanitarium Skeleton's, clicked as flashback is (game ADR 0049).
	var view: MmPlayerView = _view()
	var skeleton: MmObjectView = _card(30, "Skeleton")
	skeleton.card_types = [MmCardTypes.CardType.CREATURE]
	skeleton.abilities = [Scenario.back_from_the_graveyard(Scenario.mana_cost(2, [MmMana.Type.BLACK]))]
	view.graveyards[HERO] = [skeleton]
	var decision: PriorityDecision = PriorityDecision.new(HERO, [PassAction.new(), ActivateAbilityAction.new(30, 0)] as Array[MmAction])

	var clicks: DecisionClicks = DecisionClicks.of(decision, view)

	assert_eq(clicks.piles(), ["hero_graveyard"] as Array[String], "Its pile glows.")
	assert_eq(clicks.pile_kind_of("hero_graveyard"), DecisionClicks.Kind.ABILITY, "Purple, as an ability to activate is.")
	assert_false(clicks.is_only_in_piles(), "Passing is an answer too, so its window waits for a click on the pile.")
	assert_eq(clicks.options_of(30).size(), 1, "Clicked once in the window, it is activated.")
	assert_eq(clicks.options_of(30)[0].answer, 1)
	assert_eq(clicks.options_of(30)[0].text, "{2}{B}: Return this card from your graveyard to your hand.")
	assert_eq(clicks.hand_options_of(30).size(), 0, "It is not in the hand.")
	assert_eq(_kinds(clicks), {30: [DecisionClicks.Kind.ABILITY]})


func test_the_top_card_of_the_library_is_clicked_in_its_window_and_its_pile_glows_green() -> void:
	# Game ADR 0055: cast with a permission, as flashback is from the graveyard.
	var view: MmPlayerView = _view()
	view.libraries[HERO] = [_card(31, "Savannah Lions"), null, null]
	view.looks_at_library_top = true
	var decision: PriorityDecision = PriorityDecision.new(HERO, [PassAction.new(), CastSpellAction.new(31)] as Array[MmAction])

	var clicks: DecisionClicks = DecisionClicks.of(decision, view)

	assert_eq(clicks.piles(), ["hero_library"] as Array[String])
	assert_eq(clicks.pile_kind_of("hero_library"), DecisionClicks.Kind.PLAY)
	assert_false(clicks.is_only_in_piles(), "Its window waits for a click on the pile.")
	assert_eq(clicks.options_of(31).size(), 1)
	assert_eq(clicks.options_of(31)[0].answer, 1)
	assert_eq(clicks.options_of(31)[0].text, "Cast Savannah Lions from the top of your library")
	assert_eq(clicks.hand_options_of(31).size(), 0, "It is not in the hand.")


func test_a_land_on_top_of_the_library_is_played_in_its_window_as_a_card_on_top_is_cast() -> void:
	# Engine ADR 0054's addendum: Courser of Kruphix's land play, as game ADR 0055's cast.
	var view: MmPlayerView = _view()
	view.libraries[HERO] = [_card(31, "Forest"), null, null]
	view.library_top_revealed[HERO] = true
	var decision: PriorityDecision = PriorityDecision.new(HERO, [PassAction.new(), PlayLandAction.new(31)] as Array[MmAction])

	var clicks: DecisionClicks = DecisionClicks.of(decision, view)

	assert_eq(clicks.piles(), ["hero_library"] as Array[String])
	assert_eq(clicks.pile_kind_of("hero_library"), DecisionClicks.Kind.PLAY)
	assert_eq(clicks.options_of(31).size(), 1)
	assert_eq(clicks.options_of(31)[0].answer, 1)
	assert_eq(clicks.options_of(31)[0].text, "Play Forest from the top of your library")
	assert_eq(clicks.hand_options_of(31).size(), 0, "It is not in the hand.")


func test_permanents_to_pick_for_a_cost_glow_green_and_are_picked_on_the_board() -> void:
	var decision: ChoosePermanentsDecision = ChoosePermanentsDecision.new(HERO, 20, 3, [3, 4, 6, 7] as Array[int], null)

	var clicks: DecisionClicks = DecisionClicks.of(decision, _view())

	assert_eq(_kinds(clicks), {3: [DecisionClicks.Kind.OTHER], 4: [DecisionClicks.Kind.OTHER],
		6: [DecisionClicks.Kind.OTHER], 7: [DecisionClicks.Kind.OTHER]})
	assert_eq(clicks.clickable_ids().size(), 0, "A click picks it (CardPicks), and answers nothing alone.")


func test_up_to_targets_in_a_graveyard_glow_as_targets_and_mark_the_pile_they_are_in() -> void:
	# Blood Fountain's "up to two target creature cards from your graveyard" (engine ADR 0014's
	# addendum): picked in the Graveyard window, which opens by itself (game ADR 0032's addendum).
	var view: MmPlayerView = _view()
	view.graveyards = {HERO: [_card(30, "Scathe Zombies"), _card(31, "Terror"), _card(32, "Hill Giant")], VILLAIN: []}
	var candidates: Array[MmReference] = [MmReference.to_object(30), MmReference.to_object(32)]
	var decision: ChooseTargetsDecision = ChooseTargetsDecision.new(HERO, 20, 0, candidates, 2)

	var clicks: DecisionClicks = DecisionClicks.of(decision, view)

	assert_eq(clicks.piles(), ["hero_graveyard"] as Array[String])
	assert_true(clicks.is_only_in_piles(), "Every answer is a card in a pile.")
	assert_eq(_kinds(clicks), {30: [DecisionClicks.Kind.TARGET], 32: [DecisionClicks.Kind.TARGET]})
	assert_eq(clicks.clickable_ids().size(), 0, "A click picks it (CardPicks), and answers nothing alone.")


func test_up_to_targets_that_may_be_players_glow_on_their_portraits_and_answer_nothing_alone() -> void:
	# Forked Bolt's "one or two targets" (engine ADR 0115's third addendum): each player is
	# picked on their portrait, and the Villain, player 1, is never taken for object 1.
	var candidates: Array[MmReference] = [MmReference.to_player(HERO), MmReference.to_player(VILLAIN), MmReference.to_object(11)]
	var decision: ChooseTargetsDecision = ChooseTargetsDecision.new(HERO, 20, 0, candidates, 2, 1)

	var clicks: DecisionClicks = DecisionClicks.of(decision, _view())

	assert_eq(clicks.players, {HERO: DecisionClicks.Kind.TARGET, VILLAIN: DecisionClicks.Kind.TARGET})
	assert_eq(clicks.player_answers.size(), 0, "A click on a portrait picks that player (CardPicks).")
	assert_eq(_kinds(clicks), {11: [DecisionClicks.Kind.TARGET]}, "Only the permanent glows as an object.")


func test_a_treasure_has_a_row_for_each_color_in_wubrg_order_reading_add_and_its_symbol() -> void:
	# Game ADR 0073: the engine offers an action for each color (engine ADR 0072), and each
	# is a row of the Option Menu reading "Add {W}", worded in full for the Info Panel.
	var view: MmPlayerView = _view()
	view.battlefield.append(_treasure(40))
	var actions: Array[MmAction] = [PassAction.new()]
	actions.append_array(ActivateAbilityAction.each_for(40, 0, _treasure(40).abilities[0] as ActivatedAbility))

	var clicks: DecisionClicks = DecisionClicks.of(PriorityDecision.new(HERO, actions), view)

	var options: Array[ClickOption] = clicks.options_of(40)
	assert_eq(options.map(func(option: ClickOption) -> String: return option.row_text),
		["Add {W}", "Add {U}", "Add {B}", "Add {R}", "Add {G}"])
	assert_eq(options.map(func(option: ClickOption) -> String: return option.text), [
		"{T}, Sacrifice this token: Add {W}.", "{T}, Sacrifice this token: Add {U}.",
		"{T}, Sacrifice this token: Add {B}.", "{T}, Sacrifice this token: Add {R}.",
		"{T}, Sacrifice this token: Add {G}.",
	])
	assert_eq(options.map(func(option: ClickOption) -> int: return option.answer), [1, 2, 3, 4, 5])
	assert_eq(options.map(func(option: ClickOption) -> int: return option.mana_type),
		[MmMana.Type.WHITE, MmMana.Type.BLUE, MmMana.Type.BLACK, MmMana.Type.RED, MmMana.Type.GREEN])
	assert_true(options.all(func(option: ClickOption) -> bool: return option.is_mana))
	assert_eq(_kinds(clicks), {40: [DecisionClicks.Kind.MANA]}, "One source of mana, glowing blue.")


## A Treasure on the battlefield, as content/tokens/treasure.card makes it.
func _treasure(id: int) -> MmObjectView:
	var definition: MmCardDefinition = load("res://content/tokens/treasure.card") as MmCardDefinition
	var seen: MmObjectView = _card(id, definition.name)
	seen.card_types = definition.card_types.duplicate()
	seen.abilities = definition.abilities.duplicate()
	seen.is_token = true
	return seen


## A creature on the battlefield with [param abilities].
func _permanent(id: int, abilities: Array[MmAbility]) -> MmObjectView:
	var seen: MmObjectView = MmObjectView.new()
	seen.id = id
	seen.name = "Pinger"
	seen.card_types = [MmCardTypes.CardType.CREATURE]
	seen.abilities = abilities
	return seen


## Game Object ID → the kinds of Glow it has, in order.
func _kinds(clicks: DecisionClicks) -> Dictionary:
	var kinds: Dictionary = {}
	for id: int in clicks.glowing_ids():
		var found: Array = []
		found.assign(clicks.kinds_of(id))
		kinds[id] = found
	return kinds


## A card in hand with [param abilities] that can be used from there.
func _in_hand(id: int, card_name: String, abilities: Array[MmAbility]) -> MmObjectView:
	var seen: MmObjectView = _card(id, card_name)
	seen.card_types = [MmCardTypes.CardType.CREATURE]
	seen.abilities = abilities
	return seen


## An Emblem or a Potion: abilities and no card type.
func _held(id: int, held_name: String, abilities: Array[MmAbility]) -> MmObjectView:
	var seen: MmObjectView = _card(id, held_name)
	seen.abilities = abilities
	return seen


func _card(id: int, card_name: String) -> MmObjectView:
	var seen: MmObjectView = MmObjectView.new()
	seen.id = id
	seen.name = card_name
	return seen


func _view() -> MmPlayerView:
	var view: MmPlayerView = MmPlayerView.new()
	view.viewer_id = HERO
	var land: MmObjectView = MmObjectView.new()
	land.id = LAND_ID
	land.abilities = [Scenario.tap_for_mana(MmMana.Type.GREEN, 1)]
	view.battlefield = [land]
	return view
