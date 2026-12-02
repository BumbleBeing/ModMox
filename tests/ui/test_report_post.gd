extends GutTest
## Milestone 28: what a Bug Report or a Misplay Report posts (ReportPost). The post opens a
## thread named by its Title in a Discord Forum channel, under the webhook's own name with
## every mention turned off; its first message names the build, the Run Seed, the system and
## the window, then the description; the Run Log goes gzipped, mid-encounter with that
## encounter's answers so far added to the copy, and a Misplay Report's AI Log is the newest
## of the last Encounter Seed.

const FOLDER: String = "user://test_report_post/"
const AI_LOGS: String = FOLDER + "ai_logs/"
const WEBHOOK: String = "https://discord.com/api/webhooks/1/abc"


func before_each() -> void:
	DirAccess.make_dir_recursive_absolute(AI_LOGS)


func after_each() -> void:
	for folder: String in [AI_LOGS, FOLDER]:
		for file: String in DirAccess.get_files_at(folder):
			DirAccess.remove_absolute(folder + file)
		DirAccess.remove_absolute(folder)


## R6: the first line names the build, the Run Seed, the system and the window; before a
## run it has no Run Seed.
func test_the_first_line_names_the_build_the_run_seed_the_system_and_the_window() -> void:
	assert_eq(ReportPost.first_line("0.1.0", 2718281828, "Windows", "1920 × 1080"),
		"Demo 0.1.0 · Run Seed 2718281828 · Windows · 1920 × 1080")
	assert_eq(ReportPost.first_line("0.1.0", ReportPost.NO_RUN, "Linux", "1280 × 720"),
		"Demo 0.1.0 · Linux · 1280 × 720")


## R6: the window is its size, and "fullscreen" after it while it fills the screen.
func test_the_window_is_its_size_and_fullscreen_when_it_is() -> void:
	assert_eq(ReportPost.window_words(Vector2i(1920, 1080), false), "1920 × 1080")
	assert_eq(ReportPost.window_words(Vector2i(2560, 1440), true), "2560 × 1440 fullscreen")


## R6: the post waits for Discord's answer, opens a thread named by the Title trimmed, says
## the first line, a blank line and the description, turns every mention off and gives no
## name, so it is posted under the webhook's own.
func test_the_post_opens_a_thread_named_by_the_title_with_every_mention_off() -> void:
	var request: Dictionary = ReportPost.request_for(WEBHOOK, "  Cards vanish  ", "  They went away.  ",
		"Demo 0.1.0 · Linux · 1280 × 720", [] as Array[Dictionary])

	assert_eq(request["url"], WEBHOOK + "?wait=true")
	var payload: Dictionary = request["payload"]
	assert_eq(payload["thread_name"], "Cards vanish")
	assert_eq(payload["content"], "Demo 0.1.0 · Linux · 1280 × 720\n\nThey went away.")
	assert_eq(payload["allowed_mentions"], {"parse": []})
	assert_false(payload.has("username"), "No name: the webhook's own shows.")
	assert_false(payload.has("avatar_url"))


## R6: with no description the message is its first line alone.
func test_with_no_description_the_message_is_its_first_line_alone() -> void:
	var request: Dictionary = ReportPost.request_for(WEBHOOK, "Cards vanish", "   ", "Demo 0.1.0 · Linux · 1280 × 720",
		[] as Array[Dictionary])

	assert_eq(request["payload"]["content"], "Demo 0.1.0 · Linux · 1280 × 720")


## R6: a webhook whose address already asks something gets wait=true after an ampersand.
func test_a_webhook_with_a_query_gets_wait_after_an_ampersand() -> void:
	var request: Dictionary = ReportPost.request_for(WEBHOOK + "?x=1", "Title", "", "Demo", [] as Array[Dictionary])

	assert_eq(request["url"], WEBHOOK + "?x=1&wait=true")


## R6, R7: the body is one multipart form: the message as payload_json, then each file
## attached under its name and type.
func test_the_body_is_one_multipart_form_of_the_message_and_the_files() -> void:
	var files: Array[Dictionary] = [
		{"name": "run.jsonl.gz", "type": "application/gzip", "bytes": "LOGBYTES".to_utf8_buffer()},
		{"name": "screenshot.png", "type": "image/png", "bytes": "PNGBYTES".to_utf8_buffer()},
	]

	var request: Dictionary = ReportPost.request_for(WEBHOOK, "Title", "", "Demo", files)

	var headers: PackedStringArray = request["headers"]
	assert_eq(headers, PackedStringArray(["Content-Type: multipart/form-data; boundary=%s" % ReportPost.BOUNDARY]))
	var body: String = (request["body"] as PackedByteArray).get_string_from_utf8()
	assert_string_contains(body, "name=\"payload_json\"\r\nContent-Type: application/json\r\n\r\n%s\r\n"
		% JSON.stringify(request["payload"]))
	assert_string_contains(body, "name=\"files[0]\"; filename=\"run.jsonl.gz\"\r\nContent-Type: application/gzip\r\n\r\nLOGBYTES\r\n")
	assert_string_contains(body, "name=\"files[1]\"; filename=\"screenshot.png\"\r\nContent-Type: image/png\r\n\r\nPNGBYTES\r\n")
	assert_true(body.ends_with("--%s--\r\n" % ReportPost.BOUNDARY))
	assert_eq(request["files"], files)


## R9: the Run Log's copy has the encounter's answers so far added as answer lines and
## nothing else, and the log on disk is left as it was.
func test_the_run_logs_copy_adds_the_answers_so_far_and_leaves_the_file_alone() -> void:
	var run_log: RunLog = RunLog.begin(FOLDER, 7)
	run_log.record("encounter_started", {"encounter_seed": 5})
	var before: PackedByteArray = FileAccess.get_file_as_bytes(run_log.path)
	var answers: Array = [{"by": "hero", "decision": "Keep or mulligan?", "answer": 0}]

	var copy: PackedByteArray = ReportPost.run_log_copy(run_log, answers)

	assert_eq(FileAccess.get_file_as_bytes(run_log.path), before, "The file is untouched.")
	var lines: Array[Dictionary] = _lines_of(copy)
	assert_eq(lines.slice(0, -1), RunLog.read(run_log.path))
	assert_eq(lines[-1], {"kind": "answer", "by": "hero", "decision": "Keep or mulligan?", "answer": 0.0})


## R9: a Run Log kept in memory alone is copied from its lines.
func test_a_run_log_kept_in_memory_is_copied_from_its_lines() -> void:
	var run_log: RunLog = RunLog.begin("", 7)
	run_log.record("node_chosen", {"node": 3})

	var lines: Array[Dictionary] = _lines_of(ReportPost.run_log_copy(run_log, []))

	assert_eq(lines.size(), 2)
	assert_eq(lines[1], {"kind": "node_chosen", "node": 3.0})


## R7: the Run Log goes gzipped, named for its file.
func test_the_run_log_goes_gzipped_and_named_for_its_file() -> void:
	var run_log: RunLog = RunLog.begin(FOLDER, 7)

	var file: Dictionary = ReportPost.run_log_file(run_log, [])

	assert_eq(file["name"], run_log.path.get_file() + ".gz")
	assert_eq(file["type"], "application/gzip")
	var bytes: PackedByteArray = file["bytes"]
	assert_eq(bytes.decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP), FileAccess.get_file_as_bytes(run_log.path))


## R2, R10: whether a Run Log says an encounter was played is read from its file as well as
## from what was written since it was opened, so a continued run knows it too.
func test_a_run_logs_encounters_are_read_from_its_file_too() -> void:
	var first: RunLog = RunLog.begin(FOLDER, 7)
	assert_false(ReportPost.has_played_an_encounter(first))
	first.record("encounter_started", {"encounter_seed": 5})
	var continued: RunLog = RunLog.new(first.path)
	continued.record("continued", {"screen": "STAGE_MAP"})

	assert_true(ReportPost.has_played_an_encounter(first))
	assert_true(ReportPost.has_played_an_encounter(continued))
	assert_eq(ReportPost.lines_of(continued).size(), 3)


## R10: the AI Log sent is the newest of the last Encounter Seed the Run Log names; with no
## encounter, or none of that seed on disk, there is none.
func test_the_ai_log_is_the_newest_of_the_last_encounter_seed() -> void:
	for name: String in ["2026-12-01T10-00-00-5.log", "2026-12-01T11-00-00-5.log", "2026-12-01T12-00-00-15.log",
			"2026-12-01T13-00-00-6.log"]:
		_write(AI_LOGS + name, "AI Log")
	# JSON reads every number back as a float.
	var lines: Array[Dictionary] = [
		{"kind": "encounter_started", "encounter_seed": 6.0}, {"kind": "encounter_started", "encounter_seed": 5.0},
	]

	assert_eq(ReportPost.ai_log_of(lines, AI_LOGS), AI_LOGS + "2026-12-01T11-00-00-5.log")
	assert_eq(ReportPost.ai_log_of([] as Array[Dictionary], AI_LOGS), "")
	assert_eq(ReportPost.ai_log_of([{"kind": "encounter_started", "encounter_seed": 9.0}] as Array[Dictionary], AI_LOGS), "")


## R12: the thread is found in Discord's answer, and Open thread's address is the server's
## and the thread's; an answer that says none gives none.
func test_the_thread_is_found_in_discords_answer() -> void:
	var answer: PackedByteArray = JSON.stringify({"id": "111", "channel_id": "222"}).to_utf8_buffer()

	assert_eq(ReportPost.thread_url("999", answer), "https://discord.com/channels/999/222")
	assert_eq(ReportPost.thread_url("999", "not json".to_utf8_buffer()), "")


## R1: a webhook's address is read from its file, trimmed, and is "" with no file.
func test_a_webhook_is_read_from_its_file() -> void:
	_write(FOLDER + "hook.txt", "  %s\n" % WEBHOOK)

	assert_eq(ReportPost.read_file(FOLDER + "hook.txt"), WEBHOOK)
	assert_eq(ReportPost.read_file(FOLDER + "none.txt"), "")


func _lines_of(bytes: PackedByteArray) -> Array[Dictionary]:
	var lines: Array[Dictionary] = []
	for text: String in bytes.get_string_from_utf8().split("\n", false):
		lines.append(JSON.parse_string(text))
	return lines


func _write(path: String, text: String) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()
