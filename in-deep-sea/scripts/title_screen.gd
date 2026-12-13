extends CanvasLayer

## The intro cutscene scene, played again when the menu stays idle
@export_file("*.tscn") var cutscene_scene := "res://scenes/intro_cutscene.tscn"

# A Timer node called "IdleTimer" must be a child of this scene. In the Inspector set its
# Wait Time to the seconds of inactivity. (One Shot and Autostart are set from code.)
@onready var idle_timer: Timer = $IdleTimer

var _idle_enabled := false


func _ready() -> void:
	if not ResourceLoader.exists(cutscene_scene):
		push_error("Title screen: cutscene scene not found (%s). Choose it in the Inspector (Cutscene Scene)." % cutscene_scene)
		return
	idle_timer.one_shot = true
	idle_timer.timeout.connect(_on_idle_timer_timeout)
	idle_timer.start()
	_idle_enabled = true
	print("[Title screen] idle cutscene in %.0f seconds without input" % idle_timer.wait_time)


func _input(event: InputEvent) -> void:
	if not _idle_enabled:
		return
	# Tiny mouse movements (a sensor that is never perfectly still) don't count as activity
	var activity := event is InputEventKey or event is InputEventMouseButton \
			or event is InputEventJoypadButton or event is InputEventScreenTouch
	if event is InputEventMouseMotion and event.relative.length() >= 3.0:
		activity = true
	# A stick that rests slightly off-center must not count as activity
	if event is InputEventJoypadMotion and absf(event.axis_value) > 0.5:
		activity = true
	# Any activity restarts the countdown
	if activity:
		idle_timer.start()


func _on_idle_timer_timeout() -> void:
	get_tree().change_scene_to_file(cutscene_scene)


func _on_start_button_pressed() -> void:
	get_tree().change_scene_to_file("uid://ks4llyj7r8e0")

func _on_exit_button_pressed() -> void:
	get_tree().quit()
