extends GutTest
## Milestone 21: how a Run Log reaches the game's makers (ADR 0074). At a run's end a
## playtest build whose player agreed posts the log, gzipped, to the Discord webhook, as a
## file attached to a message; a developer build, a player who said no, or a build with no
## webhook posts nothing. The request is checked here without being sent.

const FOLDER: String = "user://test_run_log_share/"
const LOG: String = FOLDER + "2026-11-21T19-30-05-2718281828.jsonl"
const SETTINGS: String = FOLDER + "settings.cfg"
const WEBHOOK: String = "https://discord.com/api/webhooks/1/abc"


func before_each() -> void:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	var run_log: RunLog = RunLog.new(LOG)
	run_log.record("run_log", {"format": RunLog.FORMAT, "build": "0.0.1", "run_seed": 2718281828})
	run_log.record("node_chosen", {"node": 3, "options": [2, 3]})
	run_log.record("run_ended", {"how": "lost"})


func after_each() -> void:
	for file: String in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER + file)
	DirAccess.remove_absolute(FOLDER)


## S9: only a playtest build whose player agreed, with a webhook, sends.
func test_only_a_playtest_build_whose_player_agreed_with_a_webhook_sends() -> void:
	var agreed: GameSettings = GameSettings.new()
	agreed.has_answered_sharing = true
	agreed.is_sharing_run_logs = true
	var refused: GameSettings = GameSettings.new()
	refused.has_answered_sharing = true
	var unasked: GameSettings = GameSettings.new()

	assert_true(RunLogShare.should_send(true, agreed, WEBHOOK))
	assert_false(RunLogShare.should_send(false, agreed, WEBHOOK), "A developer build never posts.")
	assert_false(RunLogShare.should_send(true, refused, WEBHOOK))
	assert_false(RunLogShare.should_send(true, unasked, WEBHOOK))
	assert_false(RunLogShare.should_send(true, agreed, ""), "No webhook, no post.")


## S10: the answer to the opt-in is kept in the settings file; before it is given, the player
## has not been asked.
func test_the_answer_to_sharing_is_kept_in_the_settings() -> void:
	var settings: GameSettings = GameSettings.load_from(SETTINGS)
	assert_false(settings.has_answered_sharing)
	assert_false(settings.is_sharing_run_logs)

	settings.has_answered_sharing = true
	settings.is_sharing_run_logs = true
	settings.save_to(SETTINGS)
	var read: GameSettings = GameSettings.load_from(SETTINGS)

	assert_true(read.has_answered_sharing)
	assert_true(read.is_sharing_run_logs)
	read.is_sharing_run_logs = false
	read.save_to(SETTINGS)
	assert_true(GameSettings.load_from(SETTINGS).has_answered_sharing)
	assert_false(GameSettings.load_from(SETTINGS).is_sharing_run_logs)
