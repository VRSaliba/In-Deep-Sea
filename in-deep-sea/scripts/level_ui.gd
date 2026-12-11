extends CanvasLayer
class_name LevelUI
## In-level HUD: running timer, dash bar and the end-of-level screen.
## Created by BaseLevel, so levels don't need to contain any UI nodes.

const MAP_SELECTION_SCENE := "uid://ks4llyj7r8e0"

@onready var time_label: Label = $Root/TimeLabel
@onready var dash_bar: ProgressBar = $Root/DashBar
@onready var end_screen: VBoxContainer = $Root/EndScreen
@onready var final_time_label: Label = $Root/EndScreen/FinalTimeLabel
@onready var stars_label: Label = $Root/EndScreen/StarsLabel
@onready var restart_button: Button = $Root/EndScreen/Buttons/RestartButton
@onready var map_selection_button: Button = $Root/EndScreen/Buttons/MapSelectionButton
@onready var continue_button: Button = $Root/EndScreen/Buttons/ContinueButton
@onready var pause_button: Button = $Root/PauseButton
@onready var pause_menu: Control = $Root/PauseMenu
@onready var resume_button: Button = $Root/PauseMenu/Menu/ResumeButton
@onready var pause_map_button: Button = $Root/PauseMenu/Menu/MapButton

# False once the level is finished (the end screen has its own buttons)
var can_pause := true

# Own style box, so we don't modify the shared theme's progress bar style
var _dash_fill := StyleBoxFlat.new()


func _ready() -> void:
	end_screen.hide()
	dash_bar.add_theme_stylebox_override("fill", _dash_fill)
	set_dash_ratio(1.0)

	restart_button.pressed.connect(_on_restart_pressed)
	map_selection_button.pressed.connect(_on_map_selection_pressed)
	continue_button.pressed.connect(_on_continue_pressed)

	pause_button.pressed.connect(func(): set_paused(true))
	resume_button.pressed.connect(func(): set_paused(false))
	pause_map_button.pressed.connect(_on_map_selection_pressed)


func _exit_tree() -> void:
	# Never leave the game paused when this level goes away
	get_tree().paused = false


# "ui_cancel" is Esc by default (Project Settings > Input Map)
func _unhandled_input(event: InputEvent) -> void:
	if can_pause and event.is_action_pressed("ui_cancel"):
		set_paused(not get_tree().paused)
		get_viewport().set_input_as_handled()


func set_paused(value: bool) -> void:
	get_tree().paused = value
	pause_menu.visible = value
	pause_button.visible = not value
	if value:
		resume_button.grab_focus()


static func format_time(seconds: float) -> String:
	var total_ms := int(seconds * 1000.0)
	return "%02d:%02d.%03d" % [total_ms / 60000, (total_ms / 1000) % 60, total_ms % 1000]


func update_time(seconds: float) -> void:
	time_label.text = format_time(seconds)


func set_dash_ratio(ratio: float) -> void:
	dash_bar.value = ratio
	_dash_fill.bg_color = Color.RED.lerp(Color.GREEN, ratio)


## result = the Dictionary returned by Progress.complete_level()
func show_end_screen(seconds: float, result: Dictionary) -> void:
	can_pause = false
	pause_button.hide()
	time_label.hide()
	final_time_label.text = "Time spent on this level: " + format_time(seconds)

	var text := "Stars: %d/3" % result.get("stars", 0)
	if result.get("new_best_time", false):
		text += "  (new best time!)"
	stars_label.text = text

	end_screen.show()


func _on_restart_pressed() -> void:
	get_tree().reload_current_scene()


func _on_map_selection_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(MAP_SELECTION_SCENE)


func _on_continue_pressed() -> void:
	GlobalSignals.go_to_next_level_button_pressed.emit()
