extends GutTest
## The slow check of ADR 0026: maps for thousands of map seeds, every one valid, with how
## many attempts they took. It runs only on request; a suite run leaves map validity to
## test_stage_map_generator.gd:
##   MODMOX_MAP_SEEDS=2000 tools/test.sh -gselect=test_stage_map_soak


func test_every_map_seed_gets_a_valid_map() -> void:
	var seeds: int = OS.get_environment("MODMOX_MAP_SEEDS").to_int()
	if seeds <= 0:
		pass_test("Run with MODMOX_MAP_SEEDS=n to build that many maps.")
		return
	var attempts: Array[int] = []
	var reasons: Dictionary[String, int] = {}

	for map_seed: int in range(1, seeds + 1):
		var failures: Array[String] = []
		var map: StageMap = StageMapGenerator.generate(map_seed, failures)
		assert_not_null(map, "map seed %d" % map_seed)
		if map == null:
			continue
		assert_eq(StageMapGenerator.validate(map), "", "map seed %d" % map_seed)
		attempts.append(map.attempts)
		for reason: String in failures:
			reasons[reason] = reasons.get(reason, 0) + 1

	attempts.sort()
	var total: int = 0
	for count: int in attempts:
		total += count
	gut.p("Map seeds: %d. Attempts per map: mean %.1f, median %d, worst %d." % [
		seeds, float(total) / attempts.size(), attempts[attempts.size() / 2], attempts[-1]])
	for reason: String in reasons:
		gut.p("  thrown away %d times: %s" % [reasons[reason], reason])
