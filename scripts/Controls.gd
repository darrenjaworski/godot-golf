extends Control

signal roll_pressed
signal nudge_pressed(n: int)
signal distance_changed(distance: int)
signal shoot_pressed
signal putt_in_pressed

@onready var info_label: Label = $VBox/InfoLabel
@onready var roll_btn: Button = $VBox/ActionRow/RollButton
@onready var nudge1_btn: Button = $VBox/ActionRow/Nudge1Button
@onready var nudge2_btn: Button = $VBox/ActionRow/Nudge2Button
@onready var minus_btn: Button = $VBox/ActionRow/MinusButton
@onready var plus_btn: Button = $VBox/ActionRow/PlusButton
@onready var distance_label: Label = $VBox/ActionRow/DistanceLabel
@onready var shoot_btn: Button = $VBox/ActionRow/ShootButton
@onready var putt_in_btn: Button = $VBox/ActionRow/PuttInButton

var max_distance := 0
var distance := 0
var _green_mode := false
var _gimme_mode := false
var _rolled_mode := false

func _ready() -> void:
	roll_btn.pressed.connect(func(): roll_pressed.emit())
	nudge1_btn.pressed.connect(func(): nudge_pressed.emit(1))
	nudge2_btn.pressed.connect(func(): nudge_pressed.emit(2))
	minus_btn.pressed.connect(_on_minus)
	plus_btn.pressed.connect(_on_plus)
	shoot_btn.pressed.connect(func(): shoot_pressed.emit())
	putt_in_btn.pressed.connect(func(): putt_in_pressed.emit())
	_update_visibility()
	reset_shot_controls()

func update_info(text: String) -> void:
	info_label.text = text

func set_green_mode(on: bool) -> void:
	_green_mode = on
	_update_visibility()

func set_gimme_mode(on: bool) -> void:
	_gimme_mode = on
	_update_visibility()

func _update_visibility() -> void:
	putt_in_btn.visible = _gimme_mode
	roll_btn.visible = not _gimme_mode and not _rolled_mode
	nudge1_btn.visible = _green_mode and not _gimme_mode and not _rolled_mode
	nudge2_btn.visible = _green_mode and not _gimme_mode and not _rolled_mode
	minus_btn.visible = not _gimme_mode and _rolled_mode
	distance_label.visible = not _gimme_mode and _rolled_mode
	plus_btn.visible = not _gimme_mode and _rolled_mode
	shoot_btn.visible = not _gimme_mode and _rolled_mode

func set_action_enabled(enabled: bool) -> void:
	roll_btn.disabled = not enabled
	nudge1_btn.disabled = not enabled
	nudge2_btn.disabled = not enabled

func set_distance_range(max_d: int, breakdown: String = "") -> void:
	max_distance = max_d
	distance = max_d
	distance_label.text = breakdown if breakdown != "" else str(distance)
	_rolled_mode = true
	_update_visibility()
	_set_distance_controls_enabled(true)

func reset_shot_controls() -> void:
	max_distance = 0
	distance = 0
	distance_label.text = "-"
	_rolled_mode = false
	_update_visibility()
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
