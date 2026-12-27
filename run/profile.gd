class_name Profile
extends RefCounted
## Everything kept between runs (game glossary, game ADR 0133): so far the Vault, and which run
## paid into it last. It is one JSON file, apart from the saved run, and unlike a saved run no
## build refuses or deletes it. It names no format: a build only ever adds a field, and one it
## does not know is kept as it stands. A damaged file is renamed and kept beside it, and a new
## one is started.
##
## Load it again each time it is needed: what is held here is what the file said then.

## Where the game keeps its Profile. Tests use another.
const PATH: String = "user://profile.json"
## The Vault's gold.
const VAULT: String = "vault"
## The run that paid into the Vault last, by the file name of its Run Log. Only one run is saved
## at a time, so only the last could be won twice.
const VAULT_PAID_BY: String = "vault_paid_by"
## How much of the Vault's gold that run paid.
const VAULT_PAID: String = "vault_paid"
## The file it is written to before it is put in its place.
const WRITING: String = ".writing"
## What a damaged file is renamed, by the file's name, a number and its extension.
const DAMAGED: String = "%s-damaged-%d.%s"
## Putting the new file in place is tried again a few times, as PatchLoader does, since on
## Windows a virus scanner may hold it for a moment.
const RENAME_ATTEMPTS: int = 10
const RENAME_WAIT_MSEC: int = 20

var _path: String = ""
var _data: Dictionary = {}
## Whether the file may be written: not over one that is there but could not be read or moved
## aside, which may hold a Vault.
var _may_write: bool = true


## The Profile kept at [param path], an empty one when there is no file, or when it is damaged
## and is set aside. With no path nothing is read, nor ever written.
static func load_from(path: String) -> Profile:
	var profile: Profile = Profile.new()
	profile._path = path
	profile._may_write = path != ""
	if path != "":
		profile._recover()
		profile._read()
	return profile


## The gold in the Vault.
func vault() -> int:
	return int(_data.get(VAULT, 0))


## Puts [param gold] into the Vault, all that the run whose Run Log is named [param run_name]
## holds. The run that paid in last, won again, pays only what it holds beyond what it paid
## then; a run with no Run Log ("") is never taken for it. Returns whether the run's gold is in
## the Vault: false, with nothing changed, when it could not be written.
func pay_in(gold: int, run_name: String) -> bool:
	var has_paid: bool = run_name != "" and run_name == str(_data.get(VAULT_PAID_BY, ""))
	var paid_before: int = int(_data.get(VAULT_PAID, 0)) if has_paid else 0
	if has_paid and gold <= paid_before:
		return true
	var paid: Dictionary = _data.duplicate(true)
	paid[VAULT] = vault() + gold - paid_before
	paid[VAULT_PAID_BY] = run_name
	paid[VAULT_PAID] = gold
	if not _write(paid):
		return false
	_data = paid
	return true


func _read() -> void:
	if not FileAccess.file_exists(_path):
		return
	var file: FileAccess = FileAccess.open(_path, FileAccess.READ)
	if file == null:
		# Held by another program, not damaged: it is left alone.
		_may_write = false
		return
	var found: Dictionary = _data_in(file.get_as_text())
	file.close()
	if found.is_empty():
		_may_write = _set_aside()
		return
	_data = found["data"]


## Puts back a Profile that was written whole beside its file but never put in its place: on
## Windows, Godot removes the old file before it moves the new one in, and the move can fail.
func _recover() -> void:
	var writing: String = _path + WRITING
	if FileAccess.file_exists(_path) or not FileAccess.file_exists(writing):
		return
	var file: FileAccess = FileAccess.open(writing, FileAccess.READ)
	if file == null:
		# The only copy there is, held by another program: it is not written over.
		_may_write = false
		return
	var found: Dictionary = _data_in(file.get_as_text())
	file.close()
	if found.is_empty():
		return
	if DirAccess.rename_absolute(writing, _path) != OK:
		_data = found["data"]
		_may_write = false


## What the Profile's [param text] holds, as {"data": Dictionary}, or an empty Dictionary when
## it is damaged: not a JSON object, or its gold no amount of gold.
static func _data_in(text: String) -> Dictionary:
	var json: JSON = JSON.new()
	if json.parse(text) != OK or typeof(json.data) != TYPE_DICTIONARY:
		return {}
	var data: Dictionary = json.data
	for key: String in [VAULT, VAULT_PAID]:
		var gold: Variant = data.get(key, 0)  # Read from JSON: anything at all.
		if typeof(gold) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(gold) or gold < 0:
			return {}
	return {"data": data}


## Renames the damaged file, keeping any set aside before it. Returns whether it is out of the
## way.
func _set_aside() -> bool:
	var number: int = 1
	while FileAccess.file_exists(_damaged_path(number)):
		number += 1
	return DirAccess.rename_absolute(_path, _damaged_path(number)) == OK


func _damaged_path(number: int) -> String:
	return DAMAGED % [_path.get_basename(), number, _path.get_extension()]


## Writes [param data] whole or not at all: beside the file first, read back, since a full disk
## can leave it empty without an error, then put in its place.
func _write(data: Dictionary) -> bool:
	if not _may_write:
		return false
	DirAccess.make_dir_recursive_absolute(_path.get_base_dir())
	var writing: String = _path + WRITING
	var text: String = JSON.stringify(data, "\t", false, true)
	var file: FileAccess = FileAccess.open(writing, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(text)
	file.close()
	if FileAccess.get_file_as_string(writing) != text:
		DirAccess.remove_absolute(writing)
		return false
	for attempt: int in RENAME_ATTEMPTS:
		if DirAccess.rename_absolute(writing, _path) == OK:
			return true
		OS.delay_msec(RENAME_WAIT_MSEC)
	# With the old file gone, the one beside it is the only copy, which _recover() puts back.
	if FileAccess.file_exists(_path):
		DirAccess.remove_absolute(writing)
	return false
