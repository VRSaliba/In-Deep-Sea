extends CharacterBody2D
class_name Player

@onready var camera: Camera2D = $Camera2D

# The HUD (LevelUI) listens to this; the player no longer knows about any UI nodes.
signal dash_ratio_changed(ratio: float)

# The body and the arm are two separate Spine skeletons.
# Adjust the paths to match your scene tree.
@onready var spine: SpineSprite = $CleitinhoInDeepSea      # The body
@onready var arm_pivot: Node2D = $ArmPivot                  # Place this node on the shoulder
@onready var arm: SpineSprite = $ArmPivot/Arm               # The arm skeleton; its origin sits on the pivot

@onready var harpoon: Sprite2D = $Harpoon

# SpineBoneNode that follows the gun bone ("arpao") of the arm skeleton, and the tip of the gun.
# The rope leaves from the muzzle, and the gun's direction is used to aim the arm.
@onready var gun_bone: Node2D = $ArmPivot/Arm/GunBone
@onready var muzzle: Marker2D = $ArmPivot/Arm/GunBone/Muzzle

# Bone nodes of the ARM skeleton: shoulder and hand (the line between them is the direction of the arm)
@onready var shoulder_bone: Node2D = $ArmPivot/Arm/ShoulderBone
@onready var hand_bone: Node2D = $ArmPivot/Arm/HandBone
# Shoulder bone of the BODY skeleton: the arm is attached to it, so the shoulder follows the body's animations
@onready var body_shoulder_bone: Node2D = $CleitinhoInDeepSea/ShoulderBone

# While hooked, the arm (and the gun) are turned to point exactly at the hook, whatever the animation
# does. These control how fast that blends in and out.
@export var hook_aim_blend_speed := 12.0
var hook_aim_blend := 0.0

# Smooths the arm's aim angle (the mouse position in the world shakes a little while the camera
# moves). Higher = follows the mouse tighter, lower = smoother. 0 turns smoothing off.
@export var aim_smoothing_speed := 40.0
var aim_angle_smoothed := 0.0
var aim_angle_ready := false
const FACING_DEADZONE := 6.0  # px: the mouse/hook has to be this far to one side to turn the body

# The hand turns the gun until it is parallel to the arm. This limits how far it may turn (degrees).
@export var max_gun_extra_rotation := 90.0
var gun_spine_bone  # SpineBone of the gun ("arpao"), rotated from code
var gun_pose_getter := ""   # method that gives the object holding the rotation ("" = the bone itself)
var gun_rot_get := ""
var gun_rot_set := ""
var gun_setup_rotation := 0.0
var gun_extra_rotation := 0.0

# The harpoon sitting in the gun is the "seta" slot/attachment; it is hidden while the harpoon is hooked
const GUN_ARROW_SLOT := "seta"
const GUN_ARROW_ATTACHMENT := "seta"

# Where the muzzle is relative to the player's origin (updated every rendered frame).
# The rope physics uses it too, so the rope really starts at the muzzle.
var rope_origin_offset := Vector2.ZERO

# ============================================================
#  MOVEMENT
# ============================================================
@export var speed := 640.0
@export var jump_speed := 800.0
@export var gravity := 1400.0

# Horizontal feel
@export var ground_accel := 3200.0
@export var ground_friction := 4750.0
@export var ground_brake := 6500.0
@export var air_accel := 1400.0
@export var air_friction := 200.0
@export var air_brake := 2000.0
@export var swing_coast_friction := 300.0

# Variable jump
@export var jump_release_gravity := 4.0
@export var jump_release_duration := 0.15

# Coyote & buffer
@export var coyote_time := 0.125
@export var jump_buffer_time := 0.1

# ============================================================
#  DASH
# ============================================================
@export var dash_speed := 1200.0
@export var dash_duration := 0.2
@export var dash_push_factor := 0.8
@export var dash_falloff_speed := 1500.0
@onready var dash_cooldown: Timer = $"Dash Cooldown"
@export var dash_cooldown_ground := 0.35
@export var dash_cooldown_air := 1.0

var dash_cooldown_total: float = 1.0

# ============================================================
#  GRAPPLE / SWING
# ============================================================
@onready var ray: RayCast2D = $RayCast2D
@onready var rope: Line2D = $Line2D

@export var rope_max_length := 1250.0
@export var rope_min_length := 20.0
@export var reel_speed := 400.0
@export var spring_stiffness := 150.0
@export var spring_damping := 12
@export var swing_gravity_scale := 1.5
@export var swing_input_influence := 1.25
@export var swing_max_speed := 4000.0
@export var wall_drag_rate := 5.0
@export var swing_air_drag := 0.015

@export var dash_rope_stiffness_scale := 3.0
@export var dash_rope_damping_scale := 3.0

var grapple_target: Node2D = null
var grapple_local_offset := Vector2.ZERO

# Rope look. "Tension" = how close the rope is to its stretch limit (0 = loose, 1 = stretched)
@export var rope_color_loose := Color(1.0, 1.0, 1.0)
@export var rope_color_taut := Color(1.0, 0.1, 0.1)
@export var rope_width_loose := 5.0
@export var rope_width_taut := 2.0
@export var rope_slack_ratio := 0.95     # distance / rope_length at or below this = fully loose
@export var rope_stretch_ratio := 1.1    # distance / rope_length at or above this = fully stretched
@export var rope_visual_smooth := 12.0   # How fast the color and width follow the tension
var rope_tension := 0.0

# ============================================================
#  CAMERA ZOOM
# ============================================================
@export var zoom_max_speed := 2000.0
@export var min_zoom := 0.45
@export var max_zoom := 0.65
@export var zoom_smooth := 3.5
@export var grapple_pan_factor := 0.5
@export var pan_smooth := 8.0

# ============================================================
#  ARM AIMING
# ============================================================
# The arm skeleton is rotated as a whole around the pivot.
# Rotation 0 must make the arm point to the right in the arm's own art;
# if it points somewhere else, set this offset (radians, e.g. deg_to_rad(90)).
const ARM_ROTATION_OFFSET := 0.0

# ============================================================
#  ANIMATION
# ============================================================
# Both skeletons (body and arm) use the same animation names.
# Blending between animations uses the default mix set on each SpineSkeletonDataResource.
const ANIM_IDLE := "idle"
const ANIM_RUN := "loop_run"
const ANIM_RUN_OUT := "out_run"
const ANIM_AIR := "jump"
const ANIM_HOOK_IN := "in_arpao"
const ANIM_HOOK_LOOP := "loop_arpao"
const ANIM_HOOK_OUT := "out_arpao"

enum AnimState { NONE, IDLE, RUN, AIR, HOOKED }
var anim_state := AnimState.NONE

var base_scale := Vector2.ONE        # Body scale without the left/right flip
var arm_base_scale := Vector2.ONE    # Arm scale without the up/down flip
var jump_anim_active := false        # True after a real jump, until the player lands

# ============================================================
#  STATE
# ============================================================
var can_dash := true
var dash_timer := 0.0
var dash_direction := Vector2.ZERO

var release_timer := 0.0
var jump_was_pressed := false
var coyote_timer := 0.0
var jump_buffer_timer := 0.0

var is_grappling := false
var grapple_anchor := Vector2.ZERO
var rope_length := 0.0

var was_on_floor := false

# --- VFX (see vfx.gd) ---
const FEET_OFFSET := Vector2(0, 85)          # from the player's origin to the soles of the feet
const LAND_VFX_MIN_SPEED := 200.0            # slower falls make no landing effect
const LAND_VFX_MAX_SPEED := 1000.0           # at this speed the landing effect is at full strength
var grapple_normal := Vector2.UP             # direction of the surface the hook is stuck in
var dash_trail: CPUParticles2D
## Above this speed the player leaves a trail of bubbles (walking is 640, jumping 800, dashing 1200)
@export var trail_speed_threshold := 900.0

var can_cut_jump := false

var prev_pos := Vector2.ZERO
var curr_pos := Vector2.ZERO

var dead := false

func _ready() -> void:
	add_to_group("player")

	GlobalSignals.player_died.connect(die)
	GlobalSignals.trampoline_collided.connect(step_on_trampoline)
	GlobalSignals.go_to_next_level_reached.connect(collided_with_next_level_portal)

	camera.make_current()
	ray.enabled = true

	rope.top_level = true
	rope.global_position = Vector2.ZERO
	rope.add_point(Vector2.ZERO)
	rope.add_point(Vector2.ZERO)
	rope.width = rope_width_loose

	prev_pos = global_position
	curr_pos = global_position

	harpoon.top_level = true
	harpoon.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	harpoon.hide()

	base_scale = Vector2(absf(spine.scale.x), spine.scale.y)
	arm_base_scale = Vector2(arm.scale.x, absf(arm.scale.y))

	# The arm is rotated and flipped from _process, so physics interpolation must not smooth it
	arm_pivot.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

	# Rotating the gun bone has to happen after the animation is applied and before
	# the final bone positions are calculated, otherwise the animation overwrites it
	_setup_gun_rotation()
	if gun_spine_bone:
		arm.before_world_transforms_change.connect(_on_arm_before_world_transforms_change)
	# Trail that follows the player during a dash; it is the first child so it is drawn behind the body
	dash_trail = Vfx.create_dash_trail()
	add_child(dash_trail)
	move_child(dash_trail, 0)

	# Update order every frame: body skeleton (0) -> arm skeleton (1) -> bone nodes (1-2) -> the player (10).
	# The player goes last, so the arm and the rope are placed from this frame's bone positions.
	process_priority = 10

	dash_ratio_changed.emit(1.0)

# The method names for a bone's rotation differ between spine-godot versions (the 4.3 runtime
# moved them into pose objects), so this looks for a working pair instead of assuming one.
func _setup_gun_rotation() -> void:
	var skeleton := arm.get_skeleton()
	if skeleton == null:
		return
	var bone = skeleton.find_bone("arpao")
	if bone == null:
		push_warning("Gun bone 'arpao' not found in the arm skeleton")
		return

	var holder_getters := ["get_applied_pose", "get_pose", "get_local_pose", ""]
	var rotation_pairs := [
		["get_rotation", "set_rotation"],
		["get_local_rotation", "set_local_rotation"],
		["get_applied_rotation", "set_applied_rotation"],
	]
	for getter in holder_getters:
		var holder = bone if getter == "" else (bone.call(getter) if bone.has_method(getter) else null)
		if holder == null:
			continue
		for pair in rotation_pairs:
			if holder.has_method(pair[0]) and holder.has_method(pair[1]):
				gun_spine_bone = bone
				gun_pose_getter = getter
				gun_rot_get = pair[0]
				gun_rot_set = pair[1]
				gun_setup_rotation = holder.call(gun_rot_get)
				return

	# Nothing matched: list what the bone offers, so the right names can be added above
	var names: Array = []
	for m in bone.get_method_list():
		names.append(m["name"])
	push_warning("Couldn't find how to rotate a SpineBone. The gun won't be turned parallel to the arm. Methods on SpineBone: %s" % ", ".join(names))

func _on_arm_before_world_transforms_change(_sprite) -> void:
	if gun_spine_bone == null:
		return
	var holder = gun_spine_bone if gun_pose_getter == "" else gun_spine_bone.call(gun_pose_getter)
	if holder:
		holder.call(gun_rot_set, gun_setup_rotation + gun_extra_rotation)

func die() -> void:
	if dead:
		return
	dead = true
	_release_grapple()
	visible = false
	set_process(false)
	set_physics_process(false)
	set_process_input(false)
	await get_tree().create_timer(1).timeout
	get_tree().reload_current_scene()

func _process(delta: float) -> void:
	# The player is drawn at draw_pos (physics-interpolated), but global_position is the raw
	# physics position. The mouse and the hook are in on-screen coordinates, so anything
	# compared with them has to use the drawn position, i.e. raw position + interp_offset.
	var draw_pos := prev_pos.lerp(curr_pos, Engine.get_physics_interpolation_fraction())
	var interp_offset := draw_pos - global_position

	if not level_finished:
		_update_facing(interp_offset)   # after the finish the character stops turning too
	_update_arm_and_rope(delta, interp_offset)

	# --- Dash cooldown bar ---
	if not can_dash and not dash_cooldown.is_stopped():
		dash_ratio_changed.emit(1.0 - (dash_cooldown.time_left / dash_cooldown_total))

func _update_arm_and_rope(delta: float, interp_offset: Vector2) -> void:
	# Everything that is a child of the player (the arm included) is drawn smoothed by the
	# engine automatically, so the arm only has to be placed relative to the raw position.
	# interp_offset converts to "where it is on screen", for things that don't follow the
	# player: the mouse, the rope.

	# The arm hangs from the BODY's shoulder, wherever the body animation puts it.
	# Both are in the same raw space: no smoothing added here, the engine adds it to both.
	arm_pivot.global_position = body_shoulder_bone.global_position

	_update_arm_aim(delta, interp_offset)

	# The rope starts at the muzzle. The physics uses the raw offset from the player,
	# the drawn rope uses the position as seen on screen.
	rope_origin_offset = muzzle.global_position - global_position
	var rope_origin := muzzle.global_position + interp_offset
	if is_grappling:
		rope.set_point_position(0, rope_origin)
		rope.set_point_position(1, grapple_anchor)
		harpoon.global_position = grapple_anchor
		_update_rope_look(rope_origin, delta)

func _update_rope_look(draw_pos: Vector2, delta: float) -> void:
	var target := 0.0
	if rope_length > 0.0:
		var ratio := draw_pos.distance_to(grapple_anchor) / rope_length
		target = clampf(inverse_lerp(rope_slack_ratio, rope_stretch_ratio, ratio), 0.0, 1.0)

	# Smooth it so the rope doesn't flicker between physics ticks
	rope_tension = lerpf(rope_tension, target, 1.0 - exp(-rope_visual_smooth * delta))

	rope.default_color = rope_color_loose.lerp(rope_color_taut, rope_tension)
	rope.width = lerpf(rope_width_loose, rope_width_taut, rope_tension)

func _physics_process(delta: float) -> void:
	_handle_grapple_input()

	if is_grappling:
		_update_grapple_anchor()
		_update_grapple_movement(delta)
	else:
		_update_walking_movement(delta)

	var fall_speed := velocity.y
	move_and_slide()

	var landed := is_on_floor() and not was_on_floor
	was_on_floor = is_on_floor()
	if landed and fall_speed > LAND_VFX_MIN_SPEED and not level_finished:
		var strength := clampf(inverse_lerp(LAND_VFX_MIN_SPEED, LAND_VFX_MAX_SPEED, fall_speed), 0.0, 1.0)
		Vfx.land(self, global_position + FEET_OFFSET, strength)
	if landed and not can_dash:
		dash_cooldown.stop()
		can_dash = true
		dash_ratio_changed.emit(1.0)

	# Speed trail: bubbles keep coming out behind the player while he moves faster than
	# trail_speed_threshold (a dash counts too), and stop when he slows down
	var fast := velocity.length() > trail_speed_threshold
	dash_trail.emitting = (fast or dash_timer > 0.0) and not level_finished
	if dash_trail.emitting:
		var trail_dir := velocity if velocity.length() > 1.0 else dash_direction
		dash_trail.direction = -trail_dir.normalized()

	_handle_collisions()
	_update_camera(delta)
	_update_animation()

	prev_pos = curr_pos
	curr_pos = global_position

# ============================================================
#  FACING (Spine has no flip_h, so we flip the body's scale)
# ============================================================

func _face_left(left: bool) -> void:
	if _is_facing_left() != left:
		aim_angle_ready = false  # the arm turns with the body, so it must not swing across
	spine.scale.x = -base_scale.x if left else base_scale.x

func _is_facing_left() -> bool:
	return spine.scale.x < 0.0

# The ONE place that decides which way the character looks. The arm doesn't decide anything
# on its own: it is mirrored together with the body and limited to the side the body faces.
# (While hooked it only depends on where the hook is, see the first lines of the function.)
func _update_facing(interp_offset: Vector2) -> void:
	# While hooked the character always looks toward the hook (movement input and dashes don't matter)
	if is_grappling:
		var hook_dx := grapple_anchor.x - (global_position.x + interp_offset.x)
		if absf(hook_dx) > FACING_DEADZONE:
			_face_left(hook_dx < 0.0)
		return
	var move_input := _axis("move_left", "move_right")
	if move_input != 0.0:
		# Movement input always wins
		_face_left(move_input < 0.0)
	elif dash_timer > 0.0 and dash_direction.x != 0.0:
		# During a dash, face the dash direction
		_face_left(dash_direction.x < 0.0)
	else:
		# Otherwise face the mouse
		var dx := get_global_mouse_position().x - (global_position.x + interp_offset.x)
		if absf(dx) > FACING_DEADZONE:
			_face_left(dx < 0.0)

# ============================================================
#  ARM AIMING (the whole arm node rotates around its pivot)
# ============================================================

func _update_arm_aim(delta: float, interp_offset: Vector2) -> void:
	# Where the shoulder is on screen (the mouse position is in on-screen coordinates)
	var origin := arm_pivot.global_position + interp_offset
	var target := grapple_anchor if is_grappling else get_global_mouse_position()
	var aim := target - origin
	if aim.length() < 1.0:
		return

	# The arm can only point to the side the body faces (up to straight up / straight down).
	# If the target is behind the body, it stays at the limit closest to the target.
	var facing_left := _is_facing_left()
	var local_aim := Vector2(-aim.x if facing_left else aim.x, aim.y)  # x > 0 = in front of the body
	var local_angle := -PI / 2.0 if aim.y <= 0.0 else PI / 2.0
	if local_aim.x > 0.0:
		local_angle = local_aim.angle()
	var angle := wrapf(PI - local_angle, -PI, PI) if facing_left else local_angle

	# Smooth the aim angle (after the level is finished the arm stays exactly where it was)
	if level_finished and aim_angle_ready:
		angle = aim_angle_smoothed
	elif aim_smoothing_speed > 0.0 and aim_angle_ready:
		angle = lerp_angle(aim_angle_smoothed, angle, 1.0 - exp(-aim_smoothing_speed * delta))
	aim_angle_smoothed = angle
	aim_angle_ready = true

	# The arm is mirrored exactly when the body is (the art is mirrored to keep it upright)
	arm.scale.y = -arm_base_scale.y if facing_left else arm_base_scale.y

	# Pin the arm skeleton's own shoulder to the pivot. Its animations move the shoulder
	# (jump, stop running...), but the shoulder has to stay on the body.
	arm.position = -arm.transform.basis_xform(shoulder_bone.position)

	var blend_step := 1.0 - exp(-hook_aim_blend_speed * delta)
	hook_aim_blend = lerpf(hook_aim_blend, 1.0 if is_grappling else 0.0, blend_step)

	var arm_vec := hand_bone.position - shoulder_bone.position
	var rot := angle + ARM_ROTATION_OFFSET
	if arm_vec.length_squared() > 0.0001:
		# While hooked, cancel the angle the animation poses the arm at (the hook ones
		# especially), so the arm points exactly at the hook. When not hooked the animations
		# play as drawn, rotated around the shoulder.
		var arm_in_pivot := arm.transform.basis_xform(arm_vec).angle()
		rot -= hook_aim_blend * arm_in_pivot

		# Turn the gun (rotated from _on_arm_before_world_transforms_change) until it is
		# parallel to the arm. Both angles are in the arm's own space, where Godot's
		# rotation is the opposite direction of Spine's, hence the minus sign.
		if gun_spine_bone:
			var wanted_extra := 0.0
			if is_grappling:
				var diff := wrapf(arm_vec.angle() - gun_bone.transform.x.angle(), -PI, PI)
				wanted_extra = gun_extra_rotation - rad_to_deg(diff)
			gun_extra_rotation = clampf(lerpf(gun_extra_rotation, wanted_extra, blend_step), -max_gun_extra_rotation, max_gun_extra_rotation)

	arm_pivot.global_rotation = rot

# ============================================================
#  ANIMATION
# ============================================================

# One state machine drives both skeletons, so the body and the arm stay in sync
func _update_animation() -> void:
	# The jump flag only lasts until the player lands or hooks onto something
	if is_grappling or (is_on_floor() and velocity.y >= 0.0):
		jump_anim_active = false

	var desired := AnimState.IDLE
	if is_grappling:
		desired = AnimState.HOOKED
	elif not is_on_floor():
		# Only play the jump animation after a real jump (not when falling off a ledge)
		desired = AnimState.AIR if jump_anim_active else AnimState.IDLE
	elif _axis("move_left", "move_right") != 0.0:
		desired = AnimState.RUN

	if desired == anim_state:
		return

	var previous := anim_state
	anim_state = desired
	_play_state_animation(spine, desired, previous)
	_play_state_animation(arm, desired, previous)

func _play_state_animation(sprite: SpineSprite, desired: AnimState, previous: AnimState) -> void:
	var state = sprite.get_animation_state()
	if state == null:
		return

	# The animation that plays for the new state (after any "out" animation)
	var next_name := ANIM_IDLE
	var next_loop := true
	match desired:
		AnimState.RUN:
			next_name = ANIM_RUN
		AnimState.AIR:
			next_name = ANIM_AIR
			next_loop = false

	if desired == AnimState.HOOKED:
		state.set_animation(ANIM_HOOK_IN, false, 0)
		state.add_animation(ANIM_HOOK_LOOP, 0.0, true, 0)
	elif previous == AnimState.HOOKED:
		# Retract the harpoon, then continue with the new state
		state.set_animation(ANIM_HOOK_OUT, false, 0)
		state.add_animation(next_name, 0.0, next_loop, 0)
	elif previous == AnimState.RUN and desired == AnimState.IDLE:
		# Stop running, then idle
		state.set_animation(ANIM_RUN_OUT, false, 0)
		state.add_animation(next_name, 0.0, next_loop, 0)
	else:
		state.set_animation(next_name, next_loop, 0)

# ============================================================
#  WALKING SYSTEM
# ============================================================

func _update_walking_movement(delta: float) -> void:
	if is_on_floor() and velocity.y >= 0.0:
		coyote_timer = coyote_time
	else:
		coyote_timer -= delta

	if jump_buffer_timer > 0.0:
		jump_buffer_timer -= delta

	if not is_on_floor():
		var g := gravity
		if release_timer > 0.0 and velocity.y < 0:
			g *= jump_release_gravity
			release_timer -= delta
		velocity.y += g * delta

	if can_cut_jump and jump_was_pressed and not _pressed("jump") and velocity.y < 0:
		release_timer = jump_release_duration
	jump_was_pressed = _pressed("jump")

	if velocity.y >= 0.0:
		can_cut_jump = false

	_try_dash()

	if dash_timer > 0.0:
		dash_timer -= delta
	else:
		var direction := _axis("move_left", "move_right")
		var current_speed := absf(velocity.x)

		if direction != 0.0 and signf(direction) != signf(velocity.x) and velocity.x != 0.0:
			var rate = ground_brake if is_on_floor() else air_brake
			velocity.x = move_toward(velocity.x, direction * speed, rate * delta)
		elif direction != 0.0 and current_speed > speed:
			var coast_rate = ground_friction if is_on_floor() else swing_coast_friction
			velocity.x = move_toward(velocity.x, direction * speed, coast_rate * delta)
		elif direction != 0.0:
			var rate = ground_accel if is_on_floor() else air_accel
			velocity.x = move_toward(velocity.x, direction * speed, rate * delta)
		elif current_speed > speed:
			var coast_rate = ground_friction if is_on_floor() else swing_coast_friction
			velocity.x = move_toward(velocity.x, 0.0, coast_rate * delta)
		else:
			var rate = ground_friction if is_on_floor() else air_friction
			velocity.x = move_toward(velocity.x, 0.0, rate * delta)

	if _just_pressed("jump"):
		jump_buffer_timer = jump_buffer_time

	if coyote_timer > 0.0 and jump_buffer_timer > 0.0:
		velocity.y = -jump_speed
		release_timer = 0.0
		jump_was_pressed = true
		can_cut_jump = true
		jump_anim_active = true
		coyote_timer = 0.0
		jump_buffer_timer = 0.0
		Vfx.jump(self, global_position + FEET_OFFSET)

		if not can_dash:
			dash_cooldown.stop()
			can_dash = true
			dash_ratio_changed.emit(1.0)

# ============================================================
#  GRAPPLE / SWING SYSTEM
# ============================================================

# Where the rope leaves the gun, in world space (used by the rope physics)
func _rope_origin() -> Vector2:
	return global_position + rope_origin_offset

func _update_grapple_anchor() -> void:
	if grapple_target == null:
		return
	if not is_instance_valid(grapple_target):
		_release_grapple()
		return
	grapple_anchor = grapple_target.to_global(grapple_local_offset)

func _update_grapple_movement(delta: float) -> void:
	_try_dash()

	if dash_timer > 0.0:
		dash_timer -= delta

		var dash_to_anchor := grapple_anchor - _rope_origin()
		var dash_dist := dash_to_anchor.length()
		var dash_stretch := dash_dist - rope_length
		if dash_stretch > 0.0 and dash_dist > 0.001:
			var dash_rope_dir := dash_to_anchor / dash_dist
			velocity += dash_rope_dir * dash_stretch * spring_stiffness * dash_rope_stiffness_scale * delta
			var dash_radial := velocity.dot(-dash_rope_dir)
			if dash_radial > 0.0:
				velocity += dash_rope_dir * dash_radial * spring_damping * dash_rope_damping_scale * delta
		return

	velocity.y += gravity * swing_gravity_scale * delta

	var adjust := _axis("reel_in", "reel_out")
	var to_anchor := grapple_anchor - _rope_origin()
	var dist := to_anchor.length()
	var rope_dir := to_anchor / dist if dist > 0.001 else Vector2.ZERO
	var rigid := false

	if adjust != 0.0:
		if dist >= rope_length - 2.0:
			var new_len := clampf(dist + adjust * reel_speed * delta, rope_min_length, rope_max_length)
			rigid = (adjust < 0.0 and new_len < dist) or (adjust > 0.0 and new_len > dist)
			rope_length = new_len
		else:
			rope_length = clampf(rope_length + adjust * reel_speed * delta, rope_min_length, rope_max_length)

	if rigid:
		var radial := velocity.dot(rope_dir)
		velocity += rope_dir * (-adjust * reel_speed - radial)
	else:
		var stretch := dist - rope_length
		if stretch > 0.0:
			velocity += rope_dir * stretch * spring_stiffness * delta
			var radial_vel := velocity.dot(-rope_dir)
			if radial_vel > 0.0:
				velocity += rope_dir * radial_vel * spring_damping * delta

	var direction := _axis("move_left", "move_right")
	if direction != 0.0:
		velocity.x += direction * swing_input_influence * speed * delta
	else:
		velocity *= exp(-swing_air_drag * delta)

	if is_on_wall() or is_on_floor() or is_on_ceiling():
		velocity *= exp(-wall_drag_rate * delta)

	if velocity.length() > swing_max_speed:
		velocity = velocity.normalized() * swing_max_speed

# ============================================================
#  DASH
# ============================================================

func _try_dash() -> void:
	if _just_pressed("dash") and dash_timer <= 0.0 and can_dash:
		can_dash = false
		dash_cooldown_total = dash_cooldown_ground if is_on_floor() else dash_cooldown_air
		dash_cooldown.start(dash_cooldown_total)
		dash_ratio_changed.emit(0.0)
		var dir := Vector2(_axis("move_left", "move_right"), 0.0)
		if dir == Vector2.ZERO:
			dir = Vector2.LEFT if _is_facing_left() else Vector2.RIGHT
		dash_direction = dir
		dash_timer = dash_duration
		_perform_dash()
		Vfx.dash_burst(self, global_position, dash_direction)

func _perform_dash() -> void:
	var current_speed := absf(velocity.x)
	var dash_factor := 1.0 - (current_speed / dash_falloff_speed) * 0.8
	velocity.x += dash_direction.x * dash_speed * maxf(dash_factor, 0.0)
	velocity.x = clampf(velocity.x, -swing_max_speed, swing_max_speed)

# ============================================================
#  SHARED
# ============================================================

# Set from _unhandled_input, so clicks on UI buttons (pause, end screen...) never shoot the harpoon
var grapple_requested := false

func _unhandled_input(event: InputEvent) -> void:
	if not level_finished and event.is_action_pressed("grapple"):
		grapple_requested = true

# The harpoon stays hooked only while the grapple button is held
func _handle_grapple_input() -> void:
	if grapple_requested:
		grapple_requested = false
		if not is_grappling:
			_try_grapple()
	elif is_grappling and not _pressed("grapple"):
		_release_grapple()

func _try_grapple() -> void:
	var aim_dir := (get_global_mouse_position() - global_position).normalized()
	ray.rotation = aim_dir.angle()
	ray.target_position = Vector2(rope_max_length, 0)
	ray.force_raycast_update()

	if ray.is_colliding():
		is_grappling = true
		grapple_anchor = ray.get_collision_point()
		grapple_normal = ray.get_collision_normal()

		grapple_target = ray.get_collider() as Node2D
		if grapple_target:
			grapple_local_offset = grapple_target.to_local(grapple_anchor)

		rope_length = _rope_origin().distance_to(grapple_anchor)
		rope_length = minf(rope_length, rope_max_length)
		dash_timer = 0.0
		rope_tension = 0.0
		rope.default_color = rope_color_loose
		rope.width = rope_width_loose
		rope.show()
		harpoon.global_position = grapple_anchor
		harpoon.global_rotation = (grapple_anchor - _rope_origin()).angle()
		harpoon.show()
		_set_gun_arrow_visible(false)
		Vfx.hook_attach(self, grapple_anchor, grapple_normal)

func _release_grapple() -> void:
	if is_grappling and not level_finished:
		Vfx.hook_detach(self, grapple_anchor, grapple_normal)
	is_grappling = false
	rope_length = 0.0
	grapple_target = null
	rope.hide()
	harpoon.hide()
	_set_gun_arrow_visible(true)

# The harpoon in the gun is hidden while it is hooked onto something
func _set_gun_arrow_visible(show_arrow: bool) -> void:
	var skeleton := arm.get_skeleton()
	if skeleton == null:
		return
	skeleton.set_attachment(GUN_ARROW_SLOT, GUN_ARROW_ATTACHMENT if show_arrow else "")

func _handle_collisions() -> void:
	for i in get_slide_collision_count():
		var c = get_slide_collision(i)
		var collider = c.get_collider()
		if collider is RigidBody2D:
			collider.apply_central_impulse(-c.get_normal() * velocity.length() * dash_push_factor)

func _update_camera(delta: float) -> void:
	var current_speed := velocity.length()
	var t := clampf(current_speed / zoom_max_speed, 0.0, 1.0)
	var target_zoom := lerpf(max_zoom, min_zoom, t)
	var new_zoom := lerpf(camera.zoom.x, target_zoom, 1.0 - exp(-zoom_smooth * delta))
	camera.zoom = Vector2(new_zoom, new_zoom)

	var target_offset := Vector2.ZERO
	if is_grappling:
		target_offset = (grapple_anchor - global_position) * grapple_pan_factor

	camera.offset = camera.offset.lerp(target_offset, 1.0 - exp(-pan_smooth * delta))

func _on_dash_cooldown_timeout() -> void:
	can_dash = true
	if visible:
		dash_ratio_changed.emit(1.0)

func step_on_trampoline(jump_force: float) -> void:
	velocity.y = -jump_force
	jump_anim_active = true
	can_cut_jump = false
	release_timer = 0.0
	coyote_timer = 0.0
	jump_buffer_timer = 0.0

# A geyser pushes the player in the direction it points. Only the part of the velocity along
# that direction is replaced, so an upward geyser behaves exactly like step_on_trampoline
# (vertical speed replaced, horizontal speed kept), and a sideways one sets the horizontal
# speed and keeps the vertical one.
func step_on_geyser(direction: Vector2, force: float) -> void:
	velocity = velocity - velocity.project(direction) + direction * force
	jump_anim_active = direction.y < -0.3   # only play the jump animation when pushed upwards
	can_cut_jump = false
	release_timer = 0.0
	coyote_timer = 0.0
	jump_buffer_timer = 0.0

# Called when the player reaches the end of the level. The character stays visible but is
# frozen in place (no input, no movement, no effects).
func collided_with_next_level_portal(_next_level_reference: String) -> void:
	level_finished = true
	jump_buffer_timer = 0.0   # a jump that was already buffered must not fire
	grapple_requested = false
	dash_trail.emitting = false
	_release_grapple()        # no effect plays, because level_finished is already set
	velocity = Vector2.ZERO
	_update_animation()       # one last update (idle, or the air pose), the physics step won't do it anymore
	set_physics_process(false)

# ============================================================
#  INPUT (everything the player presses goes through these, so it can be switched off)
# ============================================================

var level_finished := false

func _axis(negative_action: StringName, positive_action: StringName) -> float:
	return 0.0 if level_finished else Input.get_axis(negative_action, positive_action)

func _pressed(action: StringName) -> bool:
	return false if level_finished else Input.is_action_pressed(action)

func _just_pressed(action: StringName) -> bool:
	return false if level_finished else Input.is_action_just_pressed(action)
