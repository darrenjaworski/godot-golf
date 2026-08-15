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

func load_hole(data: Dictionary) -> void:
	cols = data.cols
	rows = data.rows
	grid = data.grid
	tee = data.tee
	hole_pos = data.hole
	ball_pos = tee
	aim_line = []
	highlight_count = 0
	_recalc_layout()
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
# crossed (clipped to the board) up to max_len cells.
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
			draw_rect(cell_rect(c), Terrain.color(grid[y][x]))
	for i in aim_line.size():
		var c: Vector2i = aim_line[i]
		var col := Color(1, 1, 1, 0.28) if i < highlight_count else Color(1, 1, 1, 0.1)
		draw_rect(cell_rect(c), col)
	draw_circle(cell_center(hole_pos), tile_size * 0.18, Color(0, 0, 0))
	draw_circle(cell_center(ball_pos), tile_size * 0.28, Color(1, 1, 1))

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
