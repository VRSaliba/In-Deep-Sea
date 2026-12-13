extends AnimatableBody2D


# You need to create Marker2d's per instance and assign them to this array via inspector for this code to work
@export var points: Array[Marker2D] = []   # Waypoints, in order
@export var speed := 150.0
@export var pause_time := 0.5
@export var loop := false                  # false = ping-pong, true = jump back to first point

# The sprite has 6 frames: 0, 1, 2 look to the left and 3, 4, 5 look to the right.
# One frame is picked at random when the platform is created and it never changes (like the coral).
# To look toward where it is going, the sprite is flipped horizontally when its frame looks the
# other way.
const FIRST_RIGHT_FRAME := 3

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D

var positions: Array[Vector2] = []
var index := 0
var step := 1
var pause_left := 0.0

var frame_looks_right := false # which way the picked frame looks by itself
var facing_right := true       # which way the platform is going

func _ready() -> void:
	# Same idea as the coral: pick a frame once and keep it
	animated_sprite.animation = "default"
	animated_sprite.stop()
	var frame_count := animated_sprite.sprite_frames.get_frame_count("default")
	animated_sprite.frame = randi_range(0, frame_count - 1)
	frame_looks_right = animated_sprite.frame >= FIRST_RIGHT_FRAME
	_update_flip()

	if points.size() < 2:
		push_warning("Moving platform needs at least 2 markers.")
		set_physics_process(false)
		return

	# Cache positions so the path stays fixed even if a marker is moved later
	for p in points:
		positions.append(p.global_position)

	global_position = positions[0]
	index = 0
	_advance()

func _advance() -> void:
	var next := index + step
	if next >= positions.size() or next < 0:
		if loop:
			next = 0
		else:
			step = -step
			next = index + step
	index = next

	# Look toward the next position (a purely vertical move keeps the current side)
	var dx := positions[index].x - global_position.x
	if absf(dx) > 0.01:
		facing_right = dx > 0.0
		_update_flip()

func _update_flip() -> void:
	animated_sprite.flip_h = facing_right != frame_looks_right

func _physics_process(delta: float) -> void:
	if pause_left > 0.0:
		pause_left -= delta
		return

	var goal := positions[index]
	global_position = global_position.move_toward(goal, speed * delta)

	if global_position.is_equal_approx(goal):
		# Only pause at the first and last marker
		var is_end := index == 0 or index == positions.size() - 1
		if is_end:
			pause_left = pause_time
		_advance()
