class_name TournamentFolder
extends RefCounted
## The folder a Tournament is played in (ADR 0123): its spec.json, which worker processes read,
## and a file of their results for each worker, one line of JSON a seed. Reading a folder again
## takes up a Tournament stopped part way.

const WORKER_SCRIPT: String = "res://tools/ai/tournament_runner.gd"

## Its absolute path, ending in "/".
var path: String = ""
var _workers: Array[int] = []
## How many complete lines of each worker file have been read.
var _lines_read: Dictionary[String, int] = {}


func _init(folder_path: String) -> void:
	path = folder_path if folder_path.ends_with("/") else folder_path + "/"


func has_spec() -> bool:
	return FileAccess.file_exists(path + "spec.json")


## The Tournament its spec.json describes.
func read_spec() -> Tournament:
	return Tournament.from_spec(JSON.parse_string(FileAccess.get_file_as_string(path + "spec.json")) as Dictionary)


## Makes the folder and writes [param tournament]'s spec.json into it.
func write_spec(tournament: Tournament) -> void:
	DirAccess.make_dir_recursive_absolute(path)
	var spec: FileAccess = FileAccess.open(path + "spec.json", FileAccess.WRITE)
	spec.store_string(tournament.spec_text())
	spec.close()


## Records into [param tournament] every seed the workers have finished since the last time.
func read_into(tournament: Tournament) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for file: String in DirAccess.get_files_at(path):
		if not (file.begins_with("worker_") and file.ends_with(".jsonl")):
			continue
		var lines: PackedStringArray = FileAccess.get_file_as_string(path + file).split("\n")
		# The last piece is what follows the last newline: a line still being written, or "".
		var complete: int = lines.size() - 1
		for index: int in range(_lines_read.get(file, 0), complete):
			var data: Variant = JSON.parse_string(lines[index])  # A line of JSON: open by nature.
			if data is Dictionary:
				tournament.record(SeedResult.from_dictionary(data as Dictionary))
		_lines_read[file] = maxi(complete, _lines_read.get(file, 0))


## Starts [param count] worker processes on its spec.json.
func start_workers(count: int) -> void:
	for index: int in count:
		_workers.append(OS.create_process(OS.get_executable_path(), ["--headless", "--path",
			ProjectSettings.globalize_path("res://"), "-s", WORKER_SCRIPT, "--", "--worker",
			"--folder=" + path, "--index=%d" % index, "--workers=%d" % count]))


## Whether the worker that plays [param tournament]'s next uncounted seed has stopped, so the
## Tournament can go no further. A worker whose seeds are all played stops by itself, as one
## does when a fixed number of seeds leaves it none, and that is no reason to wait.
func is_stuck(tournament: Tournament) -> bool:
	if _workers.is_empty():
		return false
	var worker: int = (tournament.next_seed() - tournament.first_seed) % _workers.size()
	return not OS.is_process_running(_workers[worker])


func stop_workers() -> void:
	for pid: int in _workers:
		if OS.is_process_running(pid):
			OS.kill(pid)
	_workers.clear()


## Writes [param text] to report.txt.
func write_report(text: String) -> void:
	var report: FileAccess = FileAccess.open(path + "report.txt", FileAccess.WRITE)
	report.store_string(text + "\n")
	report.close()
