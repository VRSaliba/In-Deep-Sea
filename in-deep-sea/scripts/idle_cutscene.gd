extends Node
## Add it as a child of the title screen (or any menu).
## If nothing is pressed or moved for `idle_seconds`, the intro cutscene plays again.

@export var idle_seconds := 60.0
## The intro cutscene scene
@export_file("*.tscn") var cutscene_scene := ""

var _idle := 0.0


func _ready() -> void:
	if cutscene_scene.is_empty():
		push_warning("IdleCutscene: choose the cutscene scene in the Inspector.")
		set_process(false)


func _process(delta: float) -> void:
	_idle += delta
	if _idle >= idle_seconds:
		set_process(false)
		get_tree().change_scene_to_file(cutscene_scene)


func _input(event: InputEvent) -> void:
	var activity := event is InputEventKey or event is InputEventMouseButton \
			or event is InputEventMouseMotion or event is InputEventJoypadButton \
			or event is InputEventScreenTouch
	# A stick that rests slightly off-center must not count as activity
	if event is InputEventJoypadMotion and absf(event.axis_value) > 0.5:
		activity = true
	if activity:
		_idle = 0.0
