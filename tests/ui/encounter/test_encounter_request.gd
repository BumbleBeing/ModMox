extends GutTest
## An encounter is asked for on the start form, from the command line, or by a run's Stage.


func test_the_villain_plays_at_the_requested_difficulty() -> void:
	var request: EncounterRequest = EncounterRequest.new()
	assert_false((request.villain_agent() as AiAgent).difficulty.uses_monte_carlo, "Easy has no rollouts.")

	request.difficulty = "hard"
	assert_eq((request.villain_agent() as AiAgent).difficulty.rollout_samples, 12)


func test_the_villain_plays_with_its_own_ai_profile() -> void:
	var request: EncounterRequest = EncounterRequest.new()
	var defaults: AiProfile = AiProfile.new()
	assert_eq((request.villain_agent() as AiAgent).profile.life_danger_threshold, defaults.life_danger_threshold,
		"Outside a run, the defaults.")

	request.villain = Villain.new()
	assert_eq((request.villain_agent() as AiAgent).profile.life_danger_threshold, defaults.life_danger_threshold,
		"A Villain with no AI Profile plays the defaults.")

	request.villain.ai_profile = AiProfile.new()
	request.villain.ai_profile.life_danger_threshold = 9
	assert_eq((request.villain_agent() as AiAgent).profile.life_danger_threshold, 9)


func test_the_ai_log_times_the_villains_answers() -> void:
	var folder: String = "user://test_encounter_request_ai_logs/"

	var agent: AiLoggingAgent = EncounterRequest.new().villain_agent(folder) as AiLoggingAgent

	assert_true(agent.clock.is_valid(), "The log says how long each answer took.")
	DirAccess.remove_absolute(agent.path)
	DirAccess.remove_absolute(folder)


func test_the_encounter_is_against_the_villain_met_in_front_of_the_stages_backdrop() -> void:
	var run: Run = Run.debug(3)
	_move_to_an_encounter(run)
	var villain: Villain = run.stage_visit.meeting

	var request: EncounterRequest = EncounterRequest.for_run(run)

	assert_eq(request.villain_setup, villain.setup_for_tier(1))
	assert_eq(request.setup().villain, villain.setups[0])
	assert_eq(request.villain_name, villain.name)
	assert_eq(request.villain_portrait, villain.sprite)
	assert_eq(request.villain_pain_portrait, villain.pain_sprite)
	assert_eq(request.backdrop, run.stage_visit.stage.backdrop())
	assert_eq(request.setup().hero, request.hero_setup)
	assert_eq(request.validate(), "")


func test_in_a_run_the_armor_worn_and_the_villain_met_name_their_emblems_pictures() -> void:
	var run: Run = Run.debug(3)
	_move_to_an_encounter(run)
	var worn: Armor = ContentArmor.named("seers_cuirass")
	var held: Armor = ContentArmor.named("seers_helm")
	run.held_armor.add(worn)
	run.held_armor.add(held)
	run.held_armor.put_on(worn)
	var met: Villain = run.stage_visit.meeting.duplicate() as Villain
	met.name = "Brimaz, King of Oreskos"
	met.emblems = [_emblem("Lion's Roar")] as Array[MmCardDefinition]
	run.stage_visit.meeting = met

	var request: EncounterRequest = EncounterRequest.for_run(run)
	var pictures: Dictionary[MmCardDefinition, EmblemPicture] = request.emblem_pictures()

	assert_eq(_names(request.setup().villain.emblems), ["Lion's Roar"] as Array[String])
	assert_eq(pictures[met.emblems[0]].art_key, "brimaz_king_of_oreskos")
	assert_null(pictures[met.emblems[0]].sprite)
	var worn_emblem: MmCardDefinition = load("res://content/emblems/seers_cuirass.card")
	assert_eq(pictures[worn_emblem].sprite, worn.icon)
	assert_false(pictures.has(load("res://content/emblems/seers_helm.card") as MmCardDefinition), "Held but not Worn.")
	assert_eq(pictures.size(), 2, "Playtest Bolt was granted none.")


func _emblem(emblem_name: String) -> MmCardDefinition:
	var emblem: MmCardDefinition = MmCardDefinition.new()
	emblem.name = emblem_name
	emblem.abilities = [FlyingAbility.new()] as Array[MmAbility]
	return emblem


func _names(definitions: Array[MmCardDefinition]) -> Array[String]:
	var names: Array[String] = []
	for definition: MmCardDefinition in definitions:
		names.append(definition.name)
	return names


func _move_to_an_encounter(run: Run) -> void:
	while not run.stage_visit.must_play():
		if run.stage_visit.must_take():
			run.take_from_trove(0)
		if run.stage_visit.must_answer():
			run.answer_in_passing()
		run.move_to(run.stage_visit.choices()[0])
