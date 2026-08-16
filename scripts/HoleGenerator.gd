extends RefCounted

const Terrain = preload("res://scripts/Terrain.gd")

# Grid is intentionally kept narrow x tall to match a portrait viewport with
# no camera movement -- the whole hole must always fit on one screen.
const MIN_COLS := 6
const MAX_COLS := 8
const MIN_ROWS := 11
const MAX_ROWS := 15

static func generate() -> Dictionary:
	var cols := randi_range(MIN_COLS, MAX_COLS)
	var rows := randi_range(MIN_ROWS, MAX_ROWS)

	var grid: Array = []
	for y in rows:
		var row: Array = []
		for x in cols:
			row.append(Terrain.Type.ROUGH)
		grid.append(row)

	# The board is only 4-6 columns wide, so picking tee.x and hole.x fully
	# independently often lands them in (or near) the same column by sheer
	# chance. Force them onto opposite halves of the width instead, so
	# there's always a real horizontal offset and the fairway actually
	# doglegs instead of running straight.
	var min_x := 1
	var max_x := cols - 2
	@warning_ignore("integer_division")
	var left_max: int = min_x + (max_x - min_x) / 2
	var right_min: int = left_max + 1
	var tee_x := randi_range(min_x, max_x)
	var hole_x: int = randi_range(right_min, max_x) if tee_x <= left_max else randi_range(min_x, left_max)

	var tee := Vector2i(tee_x, rows - 1)
	# Keep the hole one row off the top edge so there's an actual tile up
	# there for the green buffer to occupy, instead of the hole sitting
	# flush against the grid boundary with nothing above it.
	var hole := Vector2i(hole_x, 1)

	# Carve a winding path from tee to hole, always moving toward row 0, so a
	# beatable route is guaranteed before any hazards are placed.
	var path: Array = []
	var cur := tee
	path.append(cur)
	while cur.y > hole.y:
		var dx := 0
		if cur.x < hole.x:
			dx = 1
		elif cur.x > hole.x:
			dx = -1
		if randf() < 0.35:
			dx = [-1, 0, 1].pick_random()
		var next_x: int = clampi(cur.x + dx, 1, cols - 2)
		cur = Vector2i(next_x, cur.y - 1)
		path.append(cur)

	# Widen the path into a fairway corridor.
	for p in path:
		for ox in range(-1, 2):
			var gx: int = p.x + ox
			var gy: int = p.y
			if gx >= 0 and gx < cols and gy >= 0 and gy < rows:
				grid[gy][gx] = Terrain.Type.FAIRWAY

	# Green blob around the hole.
	for oy in range(-1, 2):
		for ox in range(-1, 2):
			var gx: int = hole.x + ox
			var gy: int = hole.y + oy
			if gx >= 0 and gx < cols and gy >= 0 and gy < rows:
				grid[gy][gx] = Terrain.Type.GREEN

	grid[tee.y][tee.x] = Terrain.Type.TEE

	# Keep hazards at least one tile clear of the green (which itself covers
	# a 1-tile radius around the hole), so the pin always has a real buffer
	# and never has water/bunker/woods sitting flush against the green.
	const HAZARD_SAFE_RADIUS := 3
	_scatter(grid, cols, rows, Terrain.Type.WATER, 2, hole, HAZARD_SAFE_RADIUS)
	_scatter(grid, cols, rows, Terrain.Type.BUNKER, 3, hole, HAZARD_SAFE_RADIUS)
	_scatter(grid, cols, rows, Terrain.Type.WOODS, 4, hole, HAZARD_SAFE_RADIUS)

	var par := clampi(int(ceil(float(path.size()) / 7.0)) + 2, 3, 5)

	return {
		"cols": cols,
		"rows": rows,
		"grid": grid,
		"tee": tee,
		"hole": hole,
		"par": par,
	}

static func _scatter(grid: Array, cols: int, rows: int, type: int, cluster_count: int, hole: Vector2i, safe_radius: int) -> void:
	for i in cluster_count:
		var seed_x := randi_range(0, cols - 1)
		var seed_y := randi_range(0, rows - 1)
		if grid[seed_y][seed_x] != Terrain.Type.ROUGH:
			continue
		if maxi(absi(seed_x - hole.x), absi(seed_y - hole.y)) < safe_radius:
			continue
		var blob_size := randi_range(2, 4)
		var cx := seed_x
		var cy := seed_y
		for b in blob_size:
			var near_hole: bool = maxi(absi(cx - hole.x), absi(cy - hole.y)) < safe_radius
			if cx >= 0 and cx < cols and cy >= 0 and cy < rows and grid[cy][cx] == Terrain.Type.ROUGH and not near_hole:
				grid[cy][cx] = type
			cx = clampi(cx + randi_range(-1, 1), 0, cols - 1)
			cy = clampi(cy + randi_range(-1, 1), 0, rows - 1)
