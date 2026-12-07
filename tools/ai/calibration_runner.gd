extends SceneTree
## Runs a Calibration (ADR 0123): each of its Tournaments in a folder of its own, played by
## worker processes, until it is over, then writes its report and the AI Profile it offers.
## Start it with tools/ai/calibration.sh, which runs it under tools/guarded.sh:
##
##   GODOT=... tools/ai/calibration.sh
##
## Options:
##   --name=               its folder under .godot/calibrations/ (the date and time). Giving the
##                         name of one stopped part way takes it up again, with the options it
##                         began with.
##   --first-seed=         the search's first seed (1000001, past the seeds Tournaments have used)
##   --workers=            how many worker processes play each Tournament's seeds (5)
##   --stretch-steps=      SPSA steps that make a challenger (20)
##   --seed-pairs-a-step=  Seed Pairs each step plays (5)
##   --failures-to-stop=   challengers in a row that fail to join before it stops searching (10)
##   --table-seed-pairs=   the fewest Seed Pairs two members play before their score is used (100)
##   --learning-rate=      how far a step moves each weight (0.2)
##
## Its folder holds calibration.json, its options; a folder for each Tournament, named for its
## place and what it is; report.txt, rewritten as each Tournament is decided; and once both final
## checks pass, candidate.tres, the AI Profile it offers, holding only what differs from the
## defaults. Nothing in the repo changes until the user accepts it.

const FOLDERS: String = "res://.godot/calibrations/"
const DEFAULT_WORKERS: int = 5
## Past the seeds the fix Tournaments of 2026-12-06 used.
const DEFAULT_FIRST_SEED: int = 1000001
## How often the workers' files are read, in seconds.
const POLL_SECONDS: float = 1.0

var _calibration: Calibration
var _path: String = ""
var _workers: int = DEFAULT_WORKERS
## The Tournament the workers are playing, and its folder.
var _tournament: Tournament
var _folder: TournamentFolder
var _since_poll: float = 0.0


func _initialize() -> void:
	Engine.max_fps = 10  # It only waits for the workers' files.
	var options: Dictionary[String, String] = _options(OS.get_cmdline_user_args())
	var name: String = options.get("name", Time.get_datetime_string_from_system().replace(":", "."))
	_path = ProjectSettings.globalize_path(FOLDERS + name + "/")
	_workers = maxi(options.get("workers", str(DEFAULT_WORKERS)).to_int(), 1)
	if FileAccess.file_exists(_path + "calibration.json"):
		_calibration = Calibration.from_options(
			JSON.parse_string(FileAccess.get_file_as_string(_path + "calibration.json")) as Dictionary)
		print("Taking up the Calibration in %s." % _path)
	else:
		_calibration = _begin(options)
	print("Calibrating at Easy on %d decks from seed %d, %d workers. Its files are in %s" % [
		_calibration.decks.size(), _calibration.first_seed, _workers, _path])
	_advance()


func _process(delta: float) -> bool:
	if _tournament == null:
		return false
	_since_poll += delta
	if _since_poll < POLL_SECONDS:
		return false
	_since_poll = 0.0
	_folder.read_into(_tournament)
	if not _tournament.is_decided() and _folder.is_stuck(_tournament):
		_folder.read_into(_tournament)
		if not _tournament.is_decided() and _folder.is_stuck(_tournament):
			printerr("The worker playing seed %d stopped before %s was decided; see its output above." % [
				_tournament.next_seed(), _folder.path])
			_folder.stop_workers()
			quit(1)
			_tournament = null
			return false
	if _tournament.is_decided():
		_folder.stop_workers()
		_take(_tournament, _folder)
		_tournament = null
		_advance()
	return false


func _begin(options: Dictionary[String, String]) -> Calibration:
	var decks: Array[String] = Tournament.content_decks()
	var calibration: Calibration = Calibration.new(decks,
		maxi(options.get("first-seed", str(DEFAULT_FIRST_SEED)).to_int(), 1), Calibration.tuned_for(decks))
	if options.has("stretch-steps"):
		calibration.stretch_steps = maxi(options["stretch-steps"].to_int(), 1)
	if options.has("seed-pairs-a-step"):
		calibration.seed_pairs_a_step = maxi(options["seed-pairs-a-step"].to_int(), 1)
	if options.has("failures-to-stop"):
		calibration.failures_to_stop = maxi(options["failures-to-stop"].to_int(), 1)
	if options.has("table-seed-pairs"):
		calibration.table_seed_pairs = maxi(options["table-seed-pairs"].to_int(), 1)
	if options.has("learning-rate"):
		calibration.learning_rate = options["learning-rate"].to_float()
	DirAccess.make_dir_recursive_absolute(_path)
	var file: FileAccess = FileAccess.open(_path + "calibration.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(calibration.to_options(), "\t", true, true))
	file.close()
	return calibration


## Takes in every Tournament whose folder already holds its verdict, then starts the workers on
## the next one, or finishes once the Calibration is over.
func _advance() -> void:
	while not _calibration.is_over():
		var tournament: Tournament = _calibration.next_tournament()
		var folder: TournamentFolder = TournamentFolder.new(_path + _calibration.tournament_name())
		folder.read_into(tournament)
		if tournament.is_decided():
			_take(tournament, folder)
			continue
		if not folder.has_spec():
			folder.write_spec(tournament)
		_tournament = tournament
		_folder = folder
		_folder.start_workers(_workers)
		return
	_finish()


func _take(tournament: Tournament, folder: TournamentFolder) -> void:
	var name: String = _calibration.tournament_name()
	if not FileAccess.file_exists(folder.path + "report.txt"):
		folder.write_report(tournament.report())
		print("%s %s: %s" % [Time.get_datetime_string_from_system(), name, tournament.summary()])
	_calibration.take(tournament)
	_write_report()


func _write_report() -> void:
	var report: FileAccess = FileAccess.open(_path + "report.txt", FileAccess.WRITE)
	report.store_string(_calibration.report() + "\n")
	report.close()


func _finish() -> void:
	_write_report()
	var candidate: AiProfile = _calibration.candidate_profile()
	if candidate != null:
		ResourceSaver.save(candidate, _path + "candidate.tres")
	print(_calibration.report())
	print("The report is in %sreport.txt" % _path)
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
