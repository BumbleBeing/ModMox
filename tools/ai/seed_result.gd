class_name SeedResult
extends RefCounted
## What one seed of a Tournament came to (ADR 0123): for each of its encounters, which
## contender won and on which Game Turn; and for each that did not end cleanly or did not
## replay exactly, why. A worker writes it as a line of JSON and the Tournament reads it back.

var encounter_seed: int = 0
## Which of the Tournament's opponents played second, when it plays a Nash Mixture
## (Tournament.opponents), or -1.
var opponent: int = -1
## How each encounter is named in the report, without its winner.
var labels: Array[String] = []
## Who won each encounter: Tournament.FIRST, SECOND or NOBODY.
var winners: Array[int] = []
var game_turns: Array[int] = []
## A line for each encounter that did not end cleanly or did not replay exactly. A seed with
## any is not counted.
var failures: Array[String] = []


func _init(seed_number: int) -> void:
	encounter_seed = seed_number


func add_encounter(label: String, winner: int, game_turn: int) -> void:
	labels.append(label)
	winners.append(winner)
	game_turns.append(game_turn)


## The first contender's score a game over the seed's encounters (TournamentScore).
func score() -> float:
	if winners.is_empty():
		return 0.0
	var total: float = 0.0
	for index: int in winners.size():
		total += TournamentScore.of_encounter(winners[index], Tournament.FIRST, game_turns[index])
	return total / winners.size()


func to_dictionary() -> Dictionary:
	return {"seed": encounter_seed, "opponent": opponent, "labels": labels, "winners": winners,
		"game_turns": game_turns, "failures": failures}


## [param data] as [method to_dictionary] wrote it, read back from JSON. Its values are open,
## since JSON keeps every number as a float.
static func from_dictionary(data: Dictionary) -> SeedResult:
	var result: SeedResult = SeedResult.new(int(data.get("seed", 0)))
	result.opponent = int(data.get("opponent", -1))
	var labels_read: Array = data.get("labels", [])
	var winners_read: Array = data.get("winners", [])
	var turns_read: Array = data.get("game_turns", [])
	for index: int in winners_read.size():
		result.add_encounter(str(labels_read[index]), int(winners_read[index]), int(turns_read[index]))
	for failure: Variant in data.get("failures", []):
		result.failures.append(str(failure))
	return result
