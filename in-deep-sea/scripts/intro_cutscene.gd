extends Control
## Plays the intro video, then goes to the title screen.
## Any key, mouse button, gamepad button or screen touch skips it.
## Set this scene as the project's Main Scene (Project Settings > Application > Run)
## so it plays when the game starts.

## Scene to load when the video ends or is skipped (this is the title screen)
@export var next_scene := "uid://dqkkx6p0x8npj"

@onready var video: VideoStreamPlayer = $AspectRatioContainer/VideoStreamPlayer

var _leaving := false


func _ready() -> void:
	video.finished.connect(_leave)
	# In case autoplay is off, or the video was stopped by a scene change
	if not video.is_playing():
		video.play()


func _input(event: InputEvent) -> void:
	if _leaving:
		return
	# Only "presses" skip it: moving the mouse or releasing a key doesn't
	var pressed := false
	if event is InputEventKey:
		pressed = event.pressed and not event.echo
	elif event is InputEventMouseButton or event is InputEventJoypadButton or event is InputEventScreenTouch:
		pressed = event.pressed
	if pressed:
		get_viewport().set_input_as_handled()  # the press must not reach the title screen
		_leave()


func _leave() -> void:
	if _leaving:
		return
	_leaving = true
	video.stop()
	get_tree().change_scene_to_file(next_scene)
