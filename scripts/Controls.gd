extends Control

signal club_selected(club: String)
signal roll_pressed
signal nudge_pressed(n: int)
signal distance_changed(distance: int)
signal shoot_pressed

@onready var driver_btn: Button = $VBox/ClubRow/DriverButton
@onready var iron_btn: Button = $VBox/ClubRow/IronButton
@onready var wedge_btn: Button = $VBox/ClubRow/WedgeButton
@onready var putter_btn: Button = $VBox/ClubRow/PutterButton
@onready var roll_btn: Button = $VBox/RollButton
@onready var nudge_row: HBoxContainer = $VBox/NudgeRow
@onready var nudge1_btn: Button = $VBox/NudgeRow/Nudge1Button
@onready var nudge2_btn: Button = $VBox/NudgeRow/Nudge2Button
@onready var minus_btn: Button = $VBox/DistanceRow/MinusButton
@onready var plus_btn: Button = $VBox/DistanceRow/PlusButton
@onready var distance_label: Label = $VBox/DistanceRow/DistanceLabel
@onready var shoot_btn: Button = $VBox/ShootButton

var max_distance := 0
var distance := 0

func _ready() -> void:
	driver_btn.pressed.connect(func(): club_selected.emit("Driver"))
	iron_btn.pressed.connect(func(): club_selected.emit("Iron"))
	wedge_btn.pressed.connect(func(): club_selected.emit("Wedge"))
	putter_btn.pressed.connect(func(): club_selected.emit("Putter"))
	roll_btn.pressed.connect(func(): roll_pressed.emit())
	nudge1_btn.pressed.connect(func(): nudge_pressed.emit(1))
	nudge2_btn.pressed.connect(func(): nudge_pressed.emit(2))
	minus_btn.pressed.connect(_on_minus)
	plus_btn.pressed.connect(_on_plus)
	shoot_btn.pressed.connect(func(): shoot_pressed.emit())
	set_putter_mode(false)
	reset_shot_controls()

func set_clubs_enabled(on_green: bool) -> void:
	driver_btn.disabled = on_green
	iron_btn.disabled = on_green
	wedge_btn.disabled = on_green
	putter_btn.disabled = not on_green

func set_putter_mode(on: bool) -> void:
	nudge1_btn.visible = on
	nudge2_btn.visible = on

func set_action_enabled(enabled: bool) -> void:
	roll_btn.disabled = not enabled
	nudge1_btn.disabled = not enabled
	nudge2_btn.disabled = not enabled

func set_distance_range(max_d: int) -> void:
	max_distance = max_d
	distance = max_d
	distance_label.text = str(distance)
	_set_distance_controls_enabled(true)

func reset_shot_controls() -> void:
	max_distance = 0
	distance = 0
	distance_label.text = "-"
	_set_distance_controls_enabled(false)

func _set_distance_controls_enabled(enabled: bool) -> void:
	minus_btn.disabled = not enabled
	plus_btn.disabled = not enabled
	shoot_btn.disabled = not enabled

func _on_minus() -> void:
	distance = clampi(distance - 1, 1, max_distance)
	distance_label.text = str(distance)
	distance_changed.emit(distance)

func _on_plus() -> void:
	distance = clampi(distance + 1, 1, max_distance)
	distance_label.text = str(distance)
	distance_changed.emit(distance)
