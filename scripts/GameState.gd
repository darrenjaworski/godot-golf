extends Node

const TOTAL_HOLES := 9

var current_hole_index := 0
var strokes_this_hole := 0
var hole_results: Array = [] # Array of {strokes:int, par:int}

func reset_round() -> void:
	current_hole_index = 0
	strokes_this_hole = 0
	hole_results.clear()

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
