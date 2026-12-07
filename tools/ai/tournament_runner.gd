extends SceneTree
## Plays a Tournament (ADR 0123) with worker processes, each playing every Nth seed, and
## prints its verdict. Start it with tools/ai/tournament.sh, which runs it under
## tools/guarded.sh, so the workers share the guard's caps:
##
##   GODOT=... tools/ai/tournament.sh --a=normal --b=easy
##
## Options:
##   --a=, --b=       each contender's AI Difficulty: easy, normal or hard (normal and easy)
##   --trial=, --b-trial=  settings for one contender that differ from its AI Profile's defaults
##                    or its AI Difficulty's, such as "life_danger_threshold=6,rollout_samples=8"
##   --pairing=       mirror (each seed one deck on both sides) or cross (two decks, each
##                    contender on both); mirror unless told
##   --claim=         gain (the first must show a gain) or no_loss; gain unless told
##   --first-seed=    the first seed (1)
##   --workers=       how many worker processes play the seeds (5)
##   --name=          its folder under .godot/tournaments/ (the date and time). Giving the name
##                    of one stopped part way resumes it, with the options it began with.
##
## Each worker writes a line of JSON for each seed it plays to its own file in the folder, and
## this process reads them back in seed order, so the verdict is the same with any number of
## workers. The report is written to report.txt there.

const FOLDERS: String = "res://.godot/tournaments/"
const DEFAULT_WORKERS: int = 5
## How often the workers' files are read, in seconds.
const POLL_SECONDS: float = 1.0
## How many more seeds are counted between progress lines.
const PROGRESS_EVERY: int = 25

var _tournament: Tournament
var _folder: TournamentFolder
var _since_poll: float = 0.0
var _last_progress: int = 0


func _initialize() -> void:
	var options: Dictionary[String, String] = _options(OS.get_cmdline_user_args())
	if options.has("worker"):
		_work(options)
		return
	Engine.max_fps = 10  # It only waits for the workers' files.
	var problem: String = _begin(options)
	if problem != "":
		printerr(problem)
		quit(2)


func _process(delta: float) -> bool:
	if _tournament == null:
		return false
	_since_poll += delta
	if _since_poll < POLL_SECONDS:
		return false
	_since_poll = 0.0
	_folder.read_into(_tournament)
	if _tournament.next_seed() - _tournament.first_seed >= _last_progress + PROGRESS_EVERY:
		_last_progress = _tournament.next_seed() - _tournament.first_seed
		print("%d seeds: %s scores %+.3f a game (ratio %.2f)" % [_tournament.sequential_test.count,
			_tournament.contenders[Tournament.FIRST].title, _tournament.sequential_test.mean(),
			_tournament.sequential_test.log_likelihood_ratio()])
	if not _tournament.is_decided() and _folder.is_stuck(_tournament):
		_folder.read_into(_tournament)
		if not _tournament.is_decided() and _folder.is_stuck(_tournament):
			printerr("The worker playing seed %d stopped before the Tournament was decided; see its output above."
				% _tournament.next_seed())
			_finish(1)
			return false
	if _tournament.is_decided():
		_finish(0 if _tournament.failures.is_empty() else 1)
	return false


## Sets up the Tournament the options describe, or takes up the one in the named folder, and
## starts its workers. Returns why it cannot, or "".
func _begin(options: Dictionary[String, String]) -> String:
	var folder_name: String = options.get("name", Time.get_datetime_string_from_system().replace(":", "."))
	_folder = TournamentFolder.new(ProjectSettings.globalize_path(FOLDERS + folder_name + "/"))
	if _folder.has_spec():
		_tournament = _folder.read_spec()
		print("Taking up the Tournament in %s." % _folder.path)
	else:
		var problem: String = _tournament_from(options)
		if problem != "":
			return problem
		_folder.write_spec(_tournament)
	_folder.read_into(_tournament)
	if _tournament.is_decided():
		_finish(0 if _tournament.failures.is_empty() else 1)
		return ""
	var workers: int = maxi(options.get("workers", str(DEFAULT_WORKERS)).to_int(), 1)
	print("%s against %s, %s: %d workers, from seed %d. Its files are in %s" % [
		_tournament.contenders[Tournament.FIRST].title, _tournament.contenders[Tournament.SECOND].title,
		Tournament.Pairing.find_key(_tournament.pairing).to_lower(), workers, _tournament.next_seed(), _folder.path])
	_folder.start_workers(workers)
	return ""


func _tournament_from(options: Dictionary[String, String]) -> String:
	var first_trial: Dictionary[String, int] = Contender.settings_from_text(options.get("trial", ""))
	var second_trial: Dictionary[String, int] = Contender.settings_from_text(options.get("b-trial", ""))
	var first_level: String = options.get("a", "normal")
	var second_level: String = options.get("b", "easy")
	for problem: String in [Contender.problem_with(first_level, first_trial),
			Contender.problem_with(second_level, second_trial)]:
		if problem != "":
			return problem
	var pairings: Dictionary[String, Tournament.Pairing] = {
		"mirror": Tournament.Pairing.MIRROR, "cross": Tournament.Pairing.CROSS_DECK}
	var claims: Dictionary[String, Tournament.Claim] = {
		"gain": Tournament.Claim.GAIN, "no_loss": Tournament.Claim.NO_LOSS}
	var pairing: String = options.get("pairing", "mirror")
	var claim: String = options.get("claim", "gain")
	if not pairings.has(pairing):
		return "--pairing is mirror or cross, not \"%s\"." % pairing
	if not claims.has(claim):
		return "--claim is gain or no_loss, not \"%s\"." % claim
	var contenders: Array[Contender] = [
		Contender.new(_title(first_level, options.get("trial", "")), first_level, first_trial),
		Contender.new(_title(second_level, options.get("b-trial", "")), second_level, second_trial)]
	if contenders[0].title == contenders[1].title:
		contenders[0].title += " A"
		contenders[1].title += " B"
	_tournament = Tournament.new(contenders, pairings[pairing], claims[claim], Tournament.content_decks(),
		maxi(options.get("first-seed", "1").to_int(), 1))
	return ""


## Stops the workers, writes the report and ends with [param status].
func _finish(status: int) -> void:
	_folder.stop_workers()
	_folder.write_report(_tournament.report())
	print("\n".join([_tournament.summary()] + _tournament.failures))
	print("Every encounter is listed in %sreport.txt" % _folder.path)
	_tournament = null
	quit(status)


## A worker: plays seed first + index, first + index + workers, ... of the Tournament in
## --folder, skipping any seed a file there already has, until it is stopped.
func _work(options: Dictionary[String, String]) -> void:
	var folder: String = options.get("folder", "")
	var index: int = options.get("index", "0").to_int()
	var workers: int = maxi(options.get("workers", "1").to_int(), 1)
	var tournament: Tournament = TournamentFolder.new(folder).read_spec()
	var played: Dictionary[int, bool] = {}
	for file: String in DirAccess.get_files_at(folder):
		if file.begins_with("worker_") and file.ends_with(".jsonl"):
			for line: String in FileAccess.get_file_as_string(folder + file).split("\n", false):
				var data: Variant = JSON.parse_string(line)  # A line of JSON: open by nature.
				if data is Dictionary:
					played[int((data as Dictionary).get("seed", 0))] = true
	var path: String = folder + "worker_%d.jsonl" % index
	var out: FileAccess = FileAccess.open(path, FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
	out.seek_end()
	# The coordinator stops it once the Tournament is decided.
	var last_seed: int = tournament.last_seed()
	var encounter_seed: int = tournament.first_seed + index
	while encounter_seed <= last_seed:
		if not played.has(encounter_seed):
			out.store_string(JSON.stringify(TournamentSeed.play(tournament, encounter_seed).to_dictionary()) + "\n")
			out.flush()
		encounter_seed += workers
	out.close()
	quit(0)


## "--key=value" and "--flag" arguments, by key.
static func _options(arguments: PackedStringArray) -> Dictionary[String, String]:
	var options: Dictionary[String, String] = {}
	for argument: String in arguments:
		var bare: String = argument.trim_prefix("--")
		var equals: int = bare.find("=")
		if equals == -1:
			options[bare] = ""
		else:
			options[bare.substr(0, equals)] = bare.substr(equals + 1)
	return options


static func _title(level: String, trial: String) -> String:
	return level if trial == "" else "%s [%s]" % [level, trial]
