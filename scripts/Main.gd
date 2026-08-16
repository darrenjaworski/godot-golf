extends Control

const Terrain = preload("res://scripts/Terrain.gd")
const HoleGenerator = preload("res://scripts/HoleGenerator.gd")

@onready var board: Control = $BoardArea
@onready var controls = $ControlsBar
@onready var message_panel: Control = $MessagePanel
@onready var message_label: Label = $MessagePanel/CenterContainer/Card/VBox/MessageLabel
@onready var continue_btn: Button = $MessagePanel/CenterContainer/Card/VBox/ContinueButton

var has_aim := false
var can_aim := true
var current_lie: int = Terrain.Type.TEE
var current_par := 3
var round_over := false

func _ready() -> void:
	GameState.reset_round()
	board.board_tapped.connect(_on_board_tapped)
	controls.roll_pressed.connect(_on_roll)
	controls.nudge_pressed.connect(_on_nudge)
	controls.distance_changed.connect(_on_distance_changed)
	controls.shoot_pressed.connect(_on_shoot)
	controls.putt_in_pressed.connect(_on_putt_in)
	continue_btn.pressed.connect(_on_continue)
	message_panel.visible = false
	_start_hole()

func _start_hole() -> void:
	var data := HoleGenerator.generate()
	current_par = data.par
	GameState.strokes_this_hole = 0
	board.load_hole(data)
	board.set_wind(GameState.wind)
	current_lie = Terrain.Type.TEE
	has_aim = false
	can_aim = true
	controls.reset_shot_controls()
	controls.set_action_enabled(false)
	controls.set_green_mode(false)
	controls.set_gimme_mode(false)
	_update_hud()

func _is_gimme_range() -> bool:
	if board.ball_pos == board.hole_pos:
		return false
	var steps: Array = board.line_cells(board.ball_pos, board.hole_pos, 10)
	return steps.size() > 0 and steps.size() <= 2

func _format_diff(diff: int) -> String:
	return "E" if diff == 0 else ("+%d" % diff if diff > 0 else str(diff))

func _update_hud() -> void:
	var round_diff: String = _format_diff(GameState.total_strokes() - GameState.total_par())
	controls.update_info("Hole %d/%d (%s)   Par %d   Strokes %d" % [
		GameState.current_hole_index + 1, GameState.TOTAL_HOLES, round_diff, current_par, GameState.strokes_this_hole
	])

func _on_board_tapped(cell: Vector2i) -> void:
	if not can_aim or cell == board.ball_pos:
		return
	has_aim = true
	board.set_aim(cell)
	controls.set_action_enabled(true)

const TEE_BOOST := 2
const FAIRWAY_BOOST := 1
const ROUGH_BOOST := 0
const BUNKER_PENALTY := -1

func _on_roll() -> void:
	if not has_aim:
		return
	var bonus := 0
	if current_lie == Terrain.Type.TEE:
		bonus = TEE_BOOST
	elif current_lie == Terrain.Type.FAIRWAY:
		bonus = FAIRWAY_BOOST
	elif current_lie == Terrain.Type.ROUGH:
		bonus = ROUGH_BOOST
	elif current_lie == Terrain.Type.BUNKER:
		bonus = BUNKER_PENALTY
	var base_roll := randi_range(1, 6)
	var roll := base_roll + bonus
	var rolled_max: int = max(1, min(roll, board.aim_line.size()))
	can_aim = false
	controls.set_action_enabled(false)
	# Only show the roll breakdown when it wasn't floored/capped -- once the
	# distance to the target (or the roll-can't-go-below-1 rule) clips it,
	# showing "5 + 2" would imply more distance than is actually usable.
	var breakdown := ""
	if roll == rolled_max:
		if bonus > 0:
			breakdown = "%d + %d" % [base_roll, bonus]
		elif bonus < 0:
			breakdown = "%d - %d" % [base_roll, -bonus]
	controls.set_distance_range(rolled_max, breakdown)
	board.set_highlight_count(rolled_max)

func _on_nudge(n: int) -> void:
	if not has_aim:
		return
	var d: int = max(1, min(n, board.aim_line.size()))
	can_aim = false
	controls.set_action_enabled(false)
	_resolve_shot(d)

func _on_distance_changed(d: int) -> void:
	board.set_highlight_count(d)

func _on_shoot() -> void:
	_resolve_shot(controls.distance)

const WIND_MIN_DISTANCE := 2
const WIND_CHANCE_PER_SEVERITY := 0.15

func _resolve_shot(distance: int) -> void:
	var line: Array = board.aim_line
	var traveled: Array = []
	var start_pos: Vector2i = board.ball_pos
	var landed: Vector2i = start_pos
	var blocked_by_woods := false

	# Water and bunkers don't interrupt flight -- the ball can fly clean over
	# them. Only woods physically blocks the path. Whether a hazard actually
	# matters depends on where the shot ends up, checked after the loop.
	for i in min(distance, line.size()):
		var cell: Vector2i = line[i]
		var t: int = board.terrain_at(cell)
		if t == Terrain.Type.WOODS:
			blocked_by_woods = true
			break
		traveled.append(cell)
		landed = cell

	var water_hit: bool = not traveled.is_empty() and board.terrain_at(landed) == Terrain.Type.WATER

	# Wind only has a shot at shoving a shot around once it's travelled a
	# real distance -- short taps and putts are unaffected.
	var wind_blown := false
	var wind_target: Vector2i = landed
	if not water_hit and not traveled.is_empty() and distance > WIND_MIN_DISTANCE:
		var severity: int = maxi(absi(board.wind.x), absi(board.wind.y))
		if severity > 0 and randf() < WIND_CHANCE_PER_SEVERITY * severity:
			wind_blown = true
			wind_target = Vector2i(
				clampi(landed.x + board.wind.x, 0, board.cols - 1),
				clampi(landed.y + board.wind.y, 0, board.rows - 1)
			)
			if board.terrain_at(wind_target) == Terrain.Type.WATER:
				water_hit = true

	GameState.strokes_this_hole += 1
	if water_hit:
		GameState.strokes_this_hole += 1

	var history_path: Array = traveled.duplicate()
	if wind_blown:
		history_path.append(wind_target)
	board.record_shot(start_pos, history_path)
	controls.reset_shot_controls()
	board.clear_aim()

	await board.animate_ball_along(traveled)

	if water_hit:
		# Drop at the last dry tile before the hazard -- either along this
		# shot's own path, or (if wind is what blew it into the water) the
		# dry spot it was resting at right before the gust hit.
		var drop_pos := start_pos
		if wind_blown:
			drop_pos = landed
		else:
			for i in range(traveled.size() - 1, -1, -1):
				if board.terrain_at(traveled[i]) != Terrain.Type.WATER:
					drop_pos = traveled[i]
					break
		await get_tree().create_timer(0.2).timeout
		board.set_ball_pos(drop_pos)
		landed = drop_pos
		current_lie = board.terrain_at(landed)
	elif wind_blown:
		await get_tree().create_timer(0.15).timeout
		board.set_ball_pos(wind_target)
		landed = wind_target
		current_lie = board.terrain_at(landed)
	else:
		current_lie = board.terrain_at(landed)

	has_aim = false
	can_aim = true
	_update_hud()

	if landed == board.hole_pos and not water_hit and not blocked_by_woods:
		_hole_complete()
	else:
		var on_green: bool = current_lie == Terrain.Type.GREEN
		controls.set_green_mode(on_green)
		controls.set_gimme_mode(on_green and _is_gimme_range())

func _on_putt_in() -> void:
	var start_pos: Vector2i = board.ball_pos
	var path: Array = board.line_cells(start_pos, board.hole_pos, 10)
	GameState.strokes_this_hole += 1
	has_aim = false
	can_aim = true
	board.clear_aim()
	board.record_shot(start_pos, path)
	board.set_ball_pos(board.hole_pos)
	current_lie = Terrain.Type.GREEN
	_update_hud()
	_hole_complete()

func _hole_complete() -> void:
	GameState.record_hole(GameState.strokes_this_hole, current_par)
	var diff_text: String = _format_diff(GameState.strokes_this_hole - current_par)
	_show_message("Hole %d complete!\n%d strokes (Par %d, %s)" % [
		GameState.current_hole_index + 1, GameState.strokes_this_hole, current_par, diff_text
	], "Next Hole")

func _show_message(text: String, btn_text: String) -> void:
	message_label.text = text
	continue_btn.text = btn_text
	message_panel.visible = true

func _on_continue() -> void:
	message_panel.visible = false
	if round_over:
		round_over = false
		GameState.reset_round()
		_start_hole()
		return
	GameState.current_hole_index += 1
	if GameState.current_hole_index >= GameState.TOTAL_HOLES:
		_show_round_summary()
	else:
		_start_hole()

func _show_round_summary() -> void:
	round_over = true
	var total_s := GameState.total_strokes()
	var total_p := GameState.total_par()
	var diff_text: String = _format_diff(total_s - total_p)
	_show_message("Round complete!\nTotal: %d (Par %d, %s)" % [total_s, total_p, diff_text], "New Round")
