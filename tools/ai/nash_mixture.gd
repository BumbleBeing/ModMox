class_name NashMixture
extends RefCounted
## The Nash Mixture of a Calibration Pool (glossary "Nash Mixture", ADR 0123): the blend of its
## members that no single member beats. A pool's table holds, for each pair of members, the
## first's score a game against the second, and a Tournament's scores are zero-sum, so the table
## is antisymmetric and the game between members is symmetric. Its Nash Mixture is then a
## minimax strategy, found exactly by the simplex method.

## Differences smaller than this are taken as rounding.
const EPSILON: float = 1e-12


## The chance of each member of [param table] in its Nash Mixture, summing to 1. Where several
## mixtures are equally good, the simplex method's rule for ties (Bland's) gives the one it
## reaches first, which leans to earlier members.
static func of(table: Array[PackedFloat64Array]) -> PackedFloat64Array:
	var size: int = table.size()
	var chances: PackedFloat64Array = PackedFloat64Array()
	chances.resize(size)
	if size == 0:
		return chances
	# The mixture minimises the most any member scores against it. With every score raised to at
	# least 1, that is: maximise the sum of y, keeping each member's score against y at most 1;
	# the mixture is y over its sum. y = 0 meets every bound, so the slack variables start it.
	var lowest: float = 0.0
	for row: PackedFloat64Array in table:
		for score: float in row:
			lowest = minf(lowest, score)
	var shift: float = 1.0 - lowest
	var columns: int = 2 * size + 1  # The members, a slack for each bound, and the bound.
	var rows: Array[PackedFloat64Array] = []
	for member: int in size:
		var row: PackedFloat64Array = PackedFloat64Array()
		row.resize(columns)
		for opponent: int in size:
			row[opponent] = table[member][opponent] + shift
		row[size + member] = 1.0
		row[columns - 1] = 1.0
		rows.append(row)
	var objective: PackedFloat64Array = PackedFloat64Array()
	objective.resize(columns)
	for opponent: int in size:
		objective[opponent] = -1.0
	rows.append(objective)  # The last row: what each column would add to the sum, negated.
	var basis: PackedInt32Array = PackedInt32Array()
	for member: int in size:
		basis.append(size + member)
	while true:
		var entering: int = -1
		for column: int in columns - 1:
			if rows[size][column] < -EPSILON:
				entering = column
				break
		if entering == -1:
			break
		var leaving: int = -1
		var best_ratio: float = INF
		for row_index: int in size:
			var coefficient: float = rows[row_index][entering]
			if coefficient <= EPSILON:
				continue
			var ratio: float = rows[row_index][columns - 1] / coefficient
			if ratio < best_ratio - EPSILON or (absf(ratio - best_ratio) <= EPSILON and basis[row_index] < basis[leaving]):
				best_ratio = ratio
				leaving = row_index
		_pivot(rows, leaving, entering)
		basis[leaving] = entering
	var total: float = 0.0
	for row_index: int in size:
		if basis[row_index] < size:
			chances[basis[row_index]] = rows[row_index][columns - 1]
			total += rows[row_index][columns - 1]
	for member: int in size:
		chances[member] /= total
	return chances


## What [param member] scores a game against [param mixture]: its scores against each member,
## weighed by their chances.
static func score_against(table: Array[PackedFloat64Array], member: int, mixture: PackedFloat64Array) -> float:
	var score: float = 0.0
	for opponent: int in mixture.size():
		score += table[member][opponent] * mixture[opponent]
	return score


## The member that does best against [param mixture], the one a Calibration offers: of those
## within rounding of the best, the one the mixture plays most, then the earliest.
static func best_against(table: Array[PackedFloat64Array], mixture: PackedFloat64Array) -> int:
	var best: int = 0
	for member: int in range(1, table.size()):
		var gap: float = score_against(table, member, mixture) - score_against(table, best, mixture)
		if gap > 1e-9 or (absf(gap) <= 1e-9 and mixture[member] > mixture[best] + 1e-9):
			best = member
	return best


## Makes [param pivot_column] basic in [param pivot_row], the objective row among the others.
static func _pivot(rows: Array[PackedFloat64Array], pivot_row: int, pivot_column: int) -> void:
	var row: PackedFloat64Array = rows[pivot_row].duplicate()
	var pivot: float = row[pivot_column]
	for column: int in row.size():
		row[column] /= pivot
	rows[pivot_row] = row
	for row_index: int in rows.size():
		if row_index != pivot_row:
			rows[row_index] = _less(rows[row_index], row, rows[row_index][pivot_column])


## [param from] less [param times] times [param row].
static func _less(from: PackedFloat64Array, row: PackedFloat64Array, times: float) -> PackedFloat64Array:
	var result: PackedFloat64Array = from.duplicate()
	for column: int in result.size():
		result[column] -= times * row[column]
	return result
