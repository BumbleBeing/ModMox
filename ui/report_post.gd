class_name ReportPost
extends RefCounted
## What a Bug Report or a Misplay Report posts (game glossary; milestone 28, ADR 0074): one
## multipart post to the report's Discord webhook, which opens a thread of its own in a Forum
## channel, named by the report's Title. It goes under the webhook's own name with every
## mention turned off, so it pings no one. Its first message names the build, the Run Seed
## (none before a run), the system and the window, then the description. Attached: the Run
## Log, gzipped, which mid-encounter has that encounter's answers so far added to the copy
## sent; the picture of the game's window; and for a Misplay Report the AI Log of the last
## encounter played, gzipped. The post waits for Discord's answer, which names the new
## thread for Open thread.
##
## The webhooks' addresses and the server's ID are kept out of the public repository, as the
## Run Logs' webhook is (RunLogShare): each file is gitignored, and an export carries it with
## the other text files. Only a playtest build that carries a report's file offers it.

enum Kind { BUG, MISPLAY }

const BUG_WEBHOOK_FILE: String = "res://config/bug_report_webhook.txt"
const MISPLAY_WEBHOOK_FILE: String = "res://config/misplay_report_webhook.txt"
## The ID of the Discord server the reports' Forum channels are on, for Open thread.
const SERVER_ID_FILE: String = "res://config/discord_server_id.txt"
## Marks where each part of the post begins; it never appears in a part.
const BOUNDARY: String = "ModMoxReport5d1e8b4c"
## How long a post may take before it is given up, in seconds.
const TIMEOUT: float = 60.0
## The Run Seed a report made before a run has: none.
const NO_RUN: int = -1
const PICTURE_NAME: String = "screenshot.png"
const THREAD_URL: String = "https://discord.com/channels/%s/%s"


## The text of the file at [param path], trimmed, or "" when there is none: a webhook's
## address, or the server's ID.
static func read_file(path: String) -> String:
	if not FileAccess.file_exists(path):
		return ""
	return FileAccess.get_file_as_string(path).strip_edges()


## The first line of a report's message: "Demo 0.1.0 · Run Seed 2718281828 · Windows ·
## 1920 × 1080", with no Run Seed for [constant NO_RUN].
static func first_line(build: String, run_seed: int, system: String, window: String) -> String:
	if run_seed == NO_RUN:
		return "Demo %s · %s · %s" % [build, system, window]
	return "Demo %s · Run Seed %d · %s · %s" % [build, run_seed, system, window]


## The window as a report names it: its size, and "fullscreen" while it fills the screen.
static func window_words(size: Vector2i, is_fullscreen: bool) -> String:
	return "%d × %d%s" % [size.x, size.y, " fullscreen" if is_fullscreen else ""]


## The post of a report titled [param title], saying [param description] under [param header],
## to [param webhook_url], with [param files] attached, each a Dictionary of its "name", its
## "type" and its "bytes". It is a Dictionary of the "url", the "headers" and the "body" sent,
## with the "payload" the message is and the "files" attached, for a test to read.
static func request_for(webhook_url: String, title: String, description: String, header: String,
		files: Array[Dictionary]) -> Dictionary:
	var said: String = description.strip_edges()
	var payload: Dictionary = {
		"content": header if said == "" else "%s\n\n%s" % [header, said],
		"thread_name": title.strip_edges(),
		"allowed_mentions": {"parse": []},
	}
	var body: PackedByteArray = PackedByteArray()
	body.append_array(("--%s\r\nContent-Disposition: form-data; name=\"payload_json\"\r\n" % BOUNDARY).to_utf8_buffer())
	body.append_array(("Content-Type: application/json\r\n\r\n%s\r\n" % JSON.stringify(payload)).to_utf8_buffer())
	for index: int in files.size():
		var file: Dictionary = files[index]
		body.append_array(("--%s\r\nContent-Disposition: form-data; name=\"files[%d]\"; filename=\"%s\"\r\n" % [
			BOUNDARY, index, file["name"]]).to_utf8_buffer())
		body.append_array(("Content-Type: %s\r\n\r\n" % file["type"]).to_utf8_buffer())
		body.append_array(file["bytes"])
		body.append_array("\r\n".to_utf8_buffer())
	body.append_array(("--%s--\r\n" % BOUNDARY).to_utf8_buffer())
	return {
		"url": webhook_url + ("&" if webhook_url.contains("?") else "?") + "wait=true",
		"headers": PackedStringArray(["Content-Type: multipart/form-data; boundary=%s" % BOUNDARY]),
		"body": body,
		"payload": payload,
		"files": files,
	}


## Every line of [param run_log]: its file's, which a continued run's log holds from before it
## was continued, or, for a log kept in memory alone, those written through it.
static func lines_of(run_log: RunLog) -> Array[Dictionary]:
	if run_log.path != "" and FileAccess.file_exists(run_log.path):
		return RunLog.read(run_log.path)
	return run_log.lines()


## Whether [param run_log] says an encounter was begun.
static func has_played_an_encounter(run_log: RunLog) -> bool:
	if run_log == null:
		return false
	for line: Dictionary in lines_of(run_log):
		if line.get("kind") == "encounter_started":
			return true
	return false


## The Run Log a report sends: [param run_log] as it is, with [param answers], an encounter's
## answers so far, added as answer lines to the copy. The log itself is left as it is.
static func run_log_copy(run_log: RunLog, answers: Array) -> PackedByteArray:
	var copy: PackedByteArray = PackedByteArray()
	if run_log.path != "" and FileAccess.file_exists(run_log.path):
		copy = FileAccess.get_file_as_bytes(run_log.path)
	else:
		for line: Dictionary in run_log.lines():
			copy.append_array((RunLog.text_of(line) + "\n").to_utf8_buffer())
	for answer: Dictionary in answers:
		copy.append_array((RunLog.text_of(RunLog.line_of("answer", answer)) + "\n").to_utf8_buffer())
	return copy


## The Run Log's copy as a file attached, gzipped and named for the log's file.
static func run_log_file(run_log: RunLog, answers: Array) -> Dictionary:
	var name: String = run_log.path.get_file() if run_log.path != "" else "run_log%s" % RunLog.EXTENSION
	return {
		"name": name + ".gz", "type": "application/gzip",
		"bytes": run_log_copy(run_log, answers).compress(FileAccess.COMPRESSION_GZIP),
	}


## The file at [param path] attached, gzipped and named for it.
static func gzipped_file(path: String) -> Dictionary:
	return {
		"name": path.get_file() + ".gz", "type": "application/gzip",
		"bytes": FileAccess.get_file_as_bytes(path).compress(FileAccess.COMPRESSION_GZIP),
	}


## The AI Log a Misplay Report sends: of those in [param folder], the newest of the last
## Encounter Seed among [param lines], a Run Log's; "" when no encounter was begun or no AI
## Log of its seed is there. An AI Log is named for the time it was written and its Encounter
## Seed (AiLoggingAgent), so the newest of a seed is the last of its names.
static func ai_log_of(lines: Array[Dictionary], folder: String) -> String:
	var encounter_seed: String = ""
	for line: Dictionary in lines:
		if line.get("kind") == "encounter_started":
			encounter_seed = "%d" % int(line.get("encounter_seed", 0))
	if encounter_seed == "":
		return ""
	var found: Array[String] = []
	for file: String in DirAccess.get_files_at(folder):
		if file.ends_with(AiLoggingAgent.EXTENSION) and _seed_of(file) == encounter_seed:
			found.append(file)
	if found.is_empty():
		return ""
	found.sort()
	return folder.path_join(found[-1])


## The address of the thread Discord's [param answer] names, on the server [param server_id]
## names, or "" when the answer names none.
static func thread_url(server_id: String, answer: PackedByteArray) -> String:
	# A JSON of its own, which reads an answer that is not JSON without complaint.
	var json: JSON = JSON.new()
	if json.parse(answer.get_string_from_utf8()) != OK or typeof(json.data) != TYPE_DICTIONARY \
			or not (json.data as Dictionary).has("channel_id"):
		return ""
	return THREAD_URL % [server_id, str((json.data as Dictionary)["channel_id"])]


## The Encounter Seed an AI Log's [param file] name holds: what follows its time, which is
## "2026-12-01T17-37-21" and a dash, up to any number told apart by.
static func _seed_of(file: String) -> String:
	var time_length: int = "2026-12-01T17-37-21-".length()
	return file.trim_suffix(AiLoggingAgent.EXTENSION).substr(time_length).get_slice("-", 0)
