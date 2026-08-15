extends Control

const Terrain = preload("res://scripts/Terrain.gd")
const HoleGenerator = preload("res://scripts/HoleGenerator.gd")

@onready var board: Control = $BoardArea
@onready var controls = $ControlsPanel
@onready var info_label: Label = $HUD/InfoLabel
@onready var message_panel: Control = $MessagePanel
@onready var message_label: Label = $MessagePanel/CenterContainer/VBox/MessageLabel
@onready var continue_btn: Button = $MessagePanel/CenterContainer/VBox/ContinueButton

const CLUB_MULTIPLIER := {"Driver": 3, "Iron": 2, "Wedge": 1, "Putter": 1}

var selected_club := "Iron"
var has_aim := false
var can_aim := true
var current_lie: int = Terrain.Type.TEE
var current_par := 3
var round_over := false

func _ready() -> void:
	GameState.reset_round()
	board.board_tapped.connect(_on_board_tapped)
	controls.club_selected.connect(_on_club_selected)
	controls.roll_pressed.connect(_on_roll)
	controls.nudge_pressed.connect(_on_nudge)
	controls.distance_changed.connect(_on_distance_changed)
	controls.shoot_pressed.connect(_on_shoot)
	continue_btn.pressed.connect(_on_continue)
	message_panel.visible = false
	_start_hole()

func _start_hole() -> void:
	var data := HoleGenerator.generate()
	current_par = data.par
	GameState.strokes_this_hole = 0
	board.load_hole(data)
	current_lie = Terrain.Type.TEE
	selected_club = "Iron"
	has_aim = false
	can_aim = true
	controls.reset_shot_controls()
	controls.set_action_enabled(false)
	controls.set_clubs_enabled(false)
	controls.set_putter_mode(false)
	_update_hud()

func _update_hud() -> void:
	info_label.text = "Hole %d/%d   Par %d   Strokes %d" % [
		GameState.current_hole_index + 1, GameState.TOTAL_HOLES, current_par, GameState.strokes_this_hole
	]

func _on_board_tapped(cell: Vector2i) -> void:
	if not can_aim or cell == board.ball_pos:
		return
	has_aim = true
	board.set_aim(cell)
	controls.set_action_enabled(true)

func _on_club_selected(club: String) -> void:
	selected_club = club
	controls.set_putter_mode(club == "Putter")

func _on_roll() -> void:
	if not has_aim:
		return
	var die_max := 6
	if current_lie == Terrain.Type.ROUGH:
		die_max = 4
	elif current_lie == Terrain.Type.BUNKER and selected_club != "Wedge":
		die_max = 2
	var roll := randi_range(1, die_max)
	var mult: int = CLUB_MULTIPLIER[selected_club]
	var rolled_max: int = max(1, min(roll * mult, board.aim_line.size()))
	can_aim = false
	controls.set_action_enabled(false)
	controls.set_distance_range(rolled_max)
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

func _resolve_shot(distance: int) -> void:
	var line: Array = board.aim_line
	var traveled: Array = []
	var start_pos: Vector2i = board.ball_pos
	var landed: Vector2i = start_pos
	var water_hit := false
	var blocked_by_woods := false

	for i in min(distance, line.size()):
		var cell: Vector2i = line[i]
		var t: int = board.terrain_at(cell)
		if t == Terrain.Type.WOODS and selected_club != "Driver":
			blocked_by_woods = true
			break
		traveled.append(cell)
		landed = cell
		if t == Terrain.Type.WATER:
			water_hit = true
			break

	GameState.strokes_this_hole += 1
	if water_hit:
		GameState.strokes_this_hole += 1

	controls.reset_shot_controls()
	board.clear_aim()

	await board.animate_ball_along(traveled)

	if water_hit:
		await get_tree().create_timer(0.2).timeout
		board.set_ball_pos(start_pos)
		landed = start_pos
	else:
		current_lie = board.terrain_at(landed)

	has_aim = false
	can_aim = true
	_update_hud()

	if landed == board.hole_pos and not water_hit and not blocked_by_woods:
		_hole_complete()
	else:
		var on_green: bool = current_lie == Terrain.Type.GREEN
		controls.set_clubs_enabled(on_green)
		controls.set_putter_mode(on_green)
		selected_club = "Putter" if on_green else "Iron"

func _hole_complete() -> void:
	GameState.record_hole(GameState.strokes_this_hole, current_par)
	var diff: int = GameState.strokes_this_hole - current_par
	var diff_text: String = "E" if diff == 0 else ("+%d" % diff if diff > 0 else str(diff))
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
	var diff := total_s - total_p
	var diff_text: String = "E" if diff == 0 else ("+%d" % diff if diff > 0 else str(diff))
	_show_message("Round complete!\nTotal: %d (Par %d, %s)" % [total_s, total_p, diff_text], "New Round")
