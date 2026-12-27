extends GutTest
## The Profile (milestone 32, game ADR 0133): the file that keeps the Vault between runs. A
## missing one is an empty Vault, a damaged one is kept aside, and what a newer build wrote
## there survives (VA8).

const FOLDER: String = "user://test_profile/"
const PATH: String = FOLDER + "profile.json"


func before_each() -> void:
	DirAccess.make_dir_recursive_absolute(FOLDER)


func after_each() -> void:
	for folder: String in DirAccess.get_directories_at(FOLDER):
		DirAccess.remove_absolute(FOLDER + folder)
	for file: String in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER + file)
	DirAccess.remove_absolute(FOLDER)


## VA8: with no Profile the Vault is empty, and reading it makes no file.
func test_a_missing_profile_is_an_empty_vault() -> void:
	assert_eq(Profile.load_from(PATH).vault(), 0)
	assert_false(FileAccess.file_exists(PATH))


func test_gold_paid_in_adds_to_the_vault_and_is_kept() -> void:
	assert_true(Profile.load_from(PATH).pay_in(1240, "one.jsonl"))
	assert_true(Profile.load_from(PATH).pay_in(60, "two.jsonl"))

	assert_eq(Profile.load_from(PATH).vault(), 1300)


## VA5: the run that paid in last is not paid for again, but runs with no Run Log are never
## taken for one another.
func test_a_run_pays_in_once() -> void:
	Profile.load_from(PATH).pay_in(100, "one.jsonl")

	assert_true(Profile.load_from(PATH).pay_in(100, "one.jsonl"), "Its gold is in the Vault.")

	assert_eq(Profile.load_from(PATH).vault(), 100)
	Profile.load_from(PATH).pay_in(100, "")
	Profile.load_from(PATH).pay_in(100, "")
	assert_eq(Profile.load_from(PATH).vault(), 300)


## A run that paid in, was taken up again and went on pays only what it holds beyond that when
## it is won at last, and gives nothing back when it holds less.
func test_a_run_won_again_with_more_pays_the_rest() -> void:
	Profile.load_from(PATH).pay_in(1000, "earlier.jsonl")
	Profile.load_from(PATH).pay_in(300, "one.jsonl")

	Profile.load_from(PATH).pay_in(2000, "one.jsonl")
	assert_eq(Profile.load_from(PATH).vault(), 3000)
	Profile.load_from(PATH).pay_in(500, "one.jsonl")
	assert_eq(Profile.load_from(PATH).vault(), 3000)


## A Profile that is there but cannot be read, as one another program holds, is not taken for a
## missing or a damaged one: nothing is written over it. Nor over one left beside its file.
func test_a_profile_that_cannot_be_read_is_left_alone() -> void:
	for file: String in [PATH, PATH + ".writing"]:
		_write(file, "{\"vault\": 100}")
		FileAccess.set_unix_permissions(file, 0 as FileAccess.UnixPermissionFlags)

		assert_false(Profile.load_from(PATH).pay_in(50, "two.jsonl"), file)

		FileAccess.set_unix_permissions(file, FileAccess.UNIX_READ_OWNER | FileAccess.UNIX_WRITE_OWNER)
		assert_eq(DirAccess.get_files_at(FOLDER).size(), 1, "Nothing was set aside.")
		assert_eq(Profile.load_from(PATH).vault(), 100, file)
		DirAccess.remove_absolute(PATH)


## VA8: a damaged Profile is kept aside as it was, beside any before it, and a new one started.
func test_a_damaged_profile_is_kept_aside_and_a_new_one_started() -> void:
	var damaged: Array[String] = ["{\"vault\": 12", "", "[1, 2]", "{\"vault\": \"lots\"}", "{\"vault\": -5}",
		"{\"vault\": 5, \"vault_paid\": []}"]
	for index: int in damaged.size():
		_write(PATH, damaged[index])

		assert_eq(Profile.load_from(PATH).vault(), 0, damaged[index])
		assert_true(Profile.load_from(PATH).pay_in(7, ""), damaged[index])

		assert_eq(Profile.load_from(PATH).vault(), 7, damaged[index])
		assert_eq(FileAccess.get_file_as_string(FOLDER + "profile-damaged-%d.json" % (index + 1)), damaged[index])


## VA8: what a newer build keeps in the Profile is still there after this one pays in.
func test_a_newer_builds_fields_survive() -> void:
	_write(PATH, "{\"vault\": 40, \"hints_seen\": [\"store\"], \"unlocks\": {\"cards\": [\"a\"]}}")

	Profile.load_from(PATH).pay_in(2, "one.jsonl")

	var kept: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	assert_eq(int(kept["vault"]), 42)
	assert_eq(kept["hints_seen"], ["store"])
	assert_eq(kept["unlocks"], {"cards": ["a"]})


## A payment that cannot be written says so and leaves the Vault as it was.
func test_a_payment_that_cannot_be_written_changes_nothing() -> void:
	Profile.load_from(PATH).pay_in(100, "one.jsonl")
	DirAccess.make_dir_absolute(PATH + ".writing")
	var profile: Profile = Profile.load_from(PATH)

	assert_false(profile.pay_in(50, "two.jsonl"))

	assert_eq(profile.vault(), 100)
	assert_eq(Profile.load_from(PATH).vault(), 100)


## A Profile written whole beside its file but never put in its place, as a failed move on
## Windows leaves it, is put back; one left half written beside no file is not taken for one.
func test_a_profile_left_beside_its_file_is_put_back() -> void:
	_write(PATH + ".writing", "{\"vault\": 90, \"vault_paid_by\": \"one.jsonl\"}")

	var profile: Profile = Profile.load_from(PATH)

	assert_eq(profile.vault(), 90)
	assert_true(FileAccess.file_exists(PATH))
	DirAccess.remove_absolute(PATH)
	_write(PATH + ".writing", "{\"vault\": 9")
	assert_eq(Profile.load_from(PATH).vault(), 0)


## With no path, as tests, replays and the command line's runs have none, nothing is kept.
func test_with_no_path_nothing_is_kept() -> void:
	var profile: Profile = Profile.load_from("")

	assert_false(profile.pay_in(100, "one.jsonl"))
	assert_eq(profile.vault(), 0)


func _write(path: String, text: String) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()
