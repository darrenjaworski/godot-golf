extends Node

const TOTAL_HOLES := 9

var current_hole_index := 0
var strokes_this_hole := 0
var hole_results: Array = [] # Array of {strokes:int, par:int}
var wind := Vector2i.ZERO

func reset_round() -> void:
	current_hole_index = 0
	strokes_this_hole = 0
	hole_results.clear()
	wind = _generate_wind()

# One wind for the whole round, fixed on every hole. 70% horizontal
# (crosswind), 30% vertical -- which, since the course always runs
# tee-at-bottom to hole-at-top, reads as a tail/headwind. Magnitude (1-3)
# is severity.
func _generate_wind() -> Vector2i:
	var horizontal: bool = randf() < 0.7
	var dir: int = 1 if randf() < 0.5 else -1
	var severity: int = randi_range(1, 3)
	if horizontal:
		return Vector2i(dir * severity, 0)
	return Vector2i(0, dir * severity)

func record_hole(strokes: int, par: int) -> void:
	hole_results.append({"strokes": strokes, "par": par})

func total_strokes() -> int:
	var t := 0
	for r in hole_results:
		t += r.strokes
	return t

func total_par() -> int:
	var t := 0
	for r in hole_results:
		t += r.par
	return t
