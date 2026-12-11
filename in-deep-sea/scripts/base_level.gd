extends Node2D
class_name BaseLevel

# Change this path if you save level_ui.tscn somewhere else
const LEVEL_UI_SCENE := preload("res://scenes/level_ui.tscn")

## Position of this level in Progress.LEVELS (0 = Level 1, 1 = Level 2, ...).
## Leave at -1 to detect it automatically from this scene's file.
@export var level_index: int = -1

@onready var world_boundary: Area2D = $WorldBoundary
@onready var next_level_collision: Area2D = $NextLevelCollision

var level_ui: LevelUI
var time_elapsed: float = 0.0
var finished: bool = false

func _ready() -> void:
	if level_index < 0:
		level_index = Progress.find_level_index(scene_file_path)
	if level_index < 0:
		push_warning("%s is not in Progress.LEVELS, so its time and stars won't be saved." % scene_file_path)

	next_level_collision.body_entered.connect(_on_next_level_collision_body_entered)

	# Runs after the player's _ready, so the player already exists here
	level_ui = LEVEL_UI_SCENE.instantiate()
	add_child(level_ui)
	var player := get_tree().get_first_node_in_group("player") as Player
	if player:
		player.dash_ratio_changed.connect(level_ui.set_dash_ratio)

func _process(delta: float) -> void:
	if not finished:
		time_elapsed += delta
		level_ui.update_time(time_elapsed)

func _on_next_level_collision_body_entered(body: Node2D) -> void:
	if not (body is Player) or finished:
		return
	finished = true

	var result := {"stars": 0, "new_best_time": false}
	if level_index >= 0:
		result = Progress.complete_level(level_index, time_elapsed)

	level_ui.show_end_screen(time_elapsed, result)
	GlobalSignals.go_to_next_level_reached.emit(next_level_collision.next_level_reference)
