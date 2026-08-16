extends Control

const Terrain = preload("res://scripts/Terrain.gd")

signal board_tapped(cell: Vector2i)

var cols := 0
var rows := 0
var grid: Array = []
var tee := Vector2i.ZERO
var hole_pos := Vector2i.ZERO
var ball_pos := Vector2i.ZERO

var tile_size := 0.0
var origin := Vector2.ZERO

var aim_line: Array = []
var highlight_count := 0
var shot_history: Array = []

var wind := Vector2i.ZERO
var _wind_time := 0.0

func load_hole(data: Dictionary) -> void:
	cols = data.cols
	rows = data.rows
	grid = data.grid
	tee = data.tee
	hole_pos = data.hole
	ball_pos = tee
	aim_line = []
	highlight_count = 0
	shot_history = []
	_recalc_layout()
	queue_redraw()

# Wind is set once per round (see GameState), not per hole.
func set_wind(w: Vector2i) -> void:
	wind = w
	queue_redraw()

func _process(delta: float) -> void:
	if wind == Vector2i.ZERO:
		return
	_wind_time += delta
	queue_redraw()

# Keeps a shot's traveled path visible (faded) after it resolves, so the
# whole hole's shot history stays on the board.
func record_shot(from: Vector2i, cells: Array) -> void:
	if cells.is_empty():
		return
	shot_history.append({"from": from, "cells": cells})
	queue_redraw()

func _recalc_layout() -> void:
	if cols == 0 or rows == 0:
		return
	var avail := size
	tile_size = min(avail.x / cols, avail.y / rows)
	var grid_px := Vector2(tile_size * cols, tile_size * rows)
	origin = (avail - grid_px) * 0.5

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_recalc_layout()
		queue_redraw()

func cell_rect(c: Vector2i) -> Rect2:
	return Rect2(origin + Vector2(c.x * tile_size, c.y * tile_size), Vector2(tile_size, tile_size))

func cell_center(c: Vector2i) -> Vector2:
	return cell_rect(c).get_center()

func terrain_at(c: Vector2i) -> int:
	if c.y < 0 or c.y >= rows or c.x < 0 or c.x >= cols:
		return -1
	return grid[c.y][c.x]

func in_bounds(c: Vector2i) -> bool:
	return c.x >= 0 and c.x < cols and c.y >= 0 and c.y < rows

# Steps a unit vector from `from` toward `to`, collecting the grid cells
# crossed (clipped to the board), stopping as soon as `to` itself is reached
# so the aim line never overshoots the tapped tile.
func line_cells(from: Vector2i, to: Vector2i, max_len: int) -> Array:
	var cells: Array = []
	if from == to:
		return cells
	var dir: Vector2 = Vector2(to - from).normalized()
	var pos := Vector2(from)
	var last := from
	for i in max_len:
		pos += dir
		var c := Vector2i(roundi(pos.x), roundi(pos.y))
		if not in_bounds(c):
			break
		if c != last:
			cells.append(c)
			last = c
			if c == to:
				break
	return cells

func set_aim(target: Vector2i) -> void:
	aim_line = line_cells(ball_pos, target, 40)
	highlight_count = aim_line.size()
	queue_redraw()

func clear_aim() -> void:
	aim_line = []
	highlight_count = 0
	queue_redraw()

func set_highlight_count(n: int) -> void:
	highlight_count = clampi(n, 0, aim_line.size())
	queue_redraw()

func set_ball_pos(pos: Vector2i) -> void:
	ball_pos = pos
	queue_redraw()

func animate_ball_along(cells: Array) -> void:
	for c in cells:
		ball_pos = c
		queue_redraw()
		await get_tree().create_timer(0.12).timeout

func _draw() -> void:
	if cols == 0:
		return
	for y in rows:
		for x in cols:
			var c := Vector2i(x, y)
			var t: int = grid[y][x]
			var rect := cell_rect(c)
			draw_rect(rect, Terrain.fill_color(t))
			_draw_tile_pattern(t, rect)
			draw_rect(rect, Terrain.INK, false, 1.5)
	_draw_shot_history()
	_draw_aim_line()
	_draw_hole()
	_draw_ball()

func _draw_tile_pattern(t: int, rect: Rect2) -> void:
	match t:
		Terrain.Type.ROUGH:
			_draw_hatch(rect)
		Terrain.Type.BUNKER:
			_draw_dots(rect)
		Terrain.Type.WOODS:
			_draw_trees(rect)
		Terrain.Type.WATER:
			_draw_waves(rect)
		Terrain.Type.TEE:
			_draw_tee_marker(rect)
		_:
			pass

func _draw_hatch(rect: Rect2) -> void:
	var step: float = rect.size.y / 4.0
	var y: float = rect.position.y + step * 0.5
	while y < rect.position.y + rect.size.y:
		draw_line(
			Vector2(rect.position.x + 2, y),
			Vector2(rect.position.x + rect.size.x - 2, y - rect.size.y * 0.35),
			Terrain.INK, 1.0
		)
		y += step

func _draw_dots(rect: Rect2) -> void:
	var offsets := [Vector2(0.25, 0.3), Vector2(0.6, 0.25), Vector2(0.4, 0.6), Vector2(0.75, 0.65), Vector2(0.2, 0.75)]
	for o in offsets:
		var p: Vector2 = rect.position + Vector2(rect.size.x * o.x, rect.size.y * o.y)
		draw_circle(p, rect.size.x * 0.06, Terrain.INK)

func _draw_trees(rect: Rect2) -> void:
	var offsets := [Vector2(0.3, 0.4), Vector2(0.65, 0.6)]
	for o in offsets:
		var base: Vector2 = rect.position + Vector2(rect.size.x * o.x, rect.size.y * o.y)
		var r: float = rect.size.x * 0.16
		draw_circle(base, r, Color(0.3, 0.45, 0.28))
		draw_circle(base, r, Terrain.INK, false, 1.5)
		draw_line(base + Vector2(0, r * 0.8), base + Vector2(0, r * 1.6), Terrain.INK, 1.5)

func _draw_waves(rect: Rect2) -> void:
	var step: float = rect.size.y / 3.0
	var y: float = rect.position.y + step * 0.5
	while y < rect.position.y + rect.size.y:
		var pts := PackedVector2Array()
		var segs := 5
		for i in segs + 1:
			var fx: float = rect.position.x + rect.size.x * (float(i) / segs)
			var fy: float = y + sin(float(i) / segs * TAU) * rect.size.y * 0.07
			pts.append(Vector2(fx, fy))
		for i in pts.size() - 1:
			draw_line(pts[i], pts[i + 1], Terrain.INK, 1.2)
		y += step

func _draw_tee_marker(rect: Rect2) -> void:
	var c := rect.get_center()
	draw_line(c, c + Vector2(0, -rect.size.y * 0.2), Terrain.INK, 1.5)
	draw_circle(c + Vector2(0, -rect.size.y * 0.22), rect.size.x * 0.05, Terrain.INK)

func _draw_shot_history() -> void:
	for shot in shot_history:
		var prev: Vector2 = cell_center(shot.from)
		var cells: Array = shot.cells
		for c in cells:
			var p := cell_center(c)
			draw_dashed_line(prev, p, Color(Terrain.INK, 0.22), 1.5, 5.0)
			prev = p
		var land := cell_center(cells[cells.size() - 1])
		draw_circle(land, tile_size * 0.08, Color(Terrain.INK, 0.3))

func _draw_aim_line() -> void:
	if aim_line.is_empty():
		return
	var prev := cell_center(ball_pos)
	for i in aim_line.size():
		var c: Vector2i = aim_line[i]
		var p := cell_center(c)
		var chosen: bool = i < highlight_count
		var col: Color = Terrain.INK if chosen else Color(Terrain.INK, 0.35)
		var w: float = 2.0 if chosen else 1.2
		draw_dashed_line(prev, p, col, w, 6.0)
		draw_circle(p, tile_size * 0.05, col)
		prev = p
	if highlight_count > 0:
		var land := cell_center(aim_line[highlight_count - 1])
		draw_circle(land, tile_size * 0.22, Terrain.INK, false, 1.5)

func _draw_hole() -> void:
	var c := cell_center(hole_pos)
	var base: Vector2 = c + Vector2(0, tile_size * 0.15)
	draw_circle(base, tile_size * 0.12, Terrain.INK)
	var pole_top: Vector2 = c - Vector2(0, tile_size * 0.35)
	draw_line(base, pole_top, Terrain.INK, 2.0)

	# The flag leans + wiggles toward the wind's axis/direction, with the
	# amount scaled by severity -- a visual read of both at a glance.
	var severity: int = maxi(absi(wind.x), absi(wind.y))
	var wind_dir := Vector2(sign(wind.x), sign(wind.y))
	var lean: float = tile_size * 0.09 * severity
	var wobble: float = sin(_wind_time * (0.6 + severity * 0.3)) * tile_size * 0.02 * severity
	var flag_offset: Vector2 = wind_dir * (lean + wobble)

	var flag := PackedVector2Array([
		pole_top,
		pole_top + Vector2(tile_size * 0.22, tile_size * 0.08) + flag_offset,
		pole_top + Vector2(0, tile_size * 0.16) + flag_offset,
	])
	draw_colored_polygon(flag, Color(0.72, 0.22, 0.16))

func _draw_ball() -> void:
	var c := cell_center(ball_pos)
	var r: float = tile_size * 0.26
	draw_circle(c, r, Color(0.99, 0.98, 0.94))
	draw_circle(c, r, Terrain.INK, false, 1.8)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if tile_size <= 0:
			return
		var local: Vector2 = event.position
		var gx := int((local.x - origin.x) / tile_size)
		var gy := int((local.y - origin.y) / tile_size)
		var c := Vector2i(gx, gy)
		if in_bounds(c):
			board_tapped.emit(c)
