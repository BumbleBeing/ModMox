class_name TournamentSeed
extends RefCounted
## Plays one seed of a Tournament (ADR 0123): each of its Seed Pairs, the first contender as
## Hero and then as Villain, every encounter played to its end and replayed from its decision
## log, which must give the same final state.

## No real encounter comes near this many answers; reaching it means the AIs are stuck.
const DECISION_CAP: int = 6000


static func play(tournament: Tournament, encounter_seed: int) -> SeedResult:
	var result: SeedResult = SeedResult.new(encounter_seed)
	result.opponent = tournament.opponent_of(encounter_seed)
	for seed_pair_decks: PackedStringArray in tournament.decks_of(encounter_seed):
		for first_seat: int in [MmEncounterSetup.HERO_PLAYER_ID, MmEncounterSetup.VILLAIN_PLAYER_ID]:
			_play(tournament, encounter_seed, seed_pair_decks, first_seat, result)
	return result


static func _play(tournament: Tournament, encounter_seed: int, seed_pair_decks: PackedStringArray,
		first_seat: int, result: SeedResult) -> void:
	var first: Contender = tournament.contenders[Tournament.FIRST]
	var second: Contender = tournament.second_of(encounter_seed)
	var first_is_hero: bool = first_seat == MmEncounterSetup.HERO_PLAYER_ID
	var setup: MmEncounterSetup = MmEncounterSetup.new()
	setup.hero = _deck(seed_pair_decks[0] if first_is_hero else seed_pair_decks[1])
	setup.villain = _deck(seed_pair_decks[1] if first_is_hero else seed_pair_decks[0])
	setup.encounter_seed = encounter_seed
	var engine: MmEngine = MmEngine.start(setup)
	var agents: Dictionary[int, MmAgent] = {}
	agents[first_seat] = first.agent()
	agents[1 - first_seat] = second.agent()
	var driver: MmEncounterDriver = MmEncounterDriver.new(engine, agents)
	driver.decision_cap = DECISION_CAP
	driver.builds_views = false
	var status: MmEncounterDriver.Status = driver.run()
	var label: String = "seed %d, %s on %s against %s on %s, %s as %s" % [encounter_seed, first.title,
		seed_pair_decks[0], second.title, seed_pair_decks[1], first.title, "Hero" if first_is_hero else "Villain"]
	if status != MmEncounterDriver.Status.OVER:
		result.failures.append("%s: %s %s" % [label, MmEncounterDriver.Status.find_key(status), driver.rejection])
		return
	if MmEngine.replay(setup, engine.decision_log()).fingerprint() != engine.fingerprint():
		result.failures.append("%s: the replay differs." % label)
		return
	var winner_id: int = engine.game_state().winner_id
	var winner: int = Tournament.NOBODY
	if winner_id != MmGameState.NO_PLAYER:
		winner = Tournament.FIRST if winner_id == first_seat else Tournament.SECOND
	result.add_encounter(label, winner, engine.game_state().game_turn)


static func _deck(deck_name: String) -> MmPlayerSetup:
	return load(Tournament.DECKS_FOLDER + "%s.tres" % deck_name) as MmPlayerSetup
