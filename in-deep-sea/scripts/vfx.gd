class_name Vfx
## Small particle effects made entirely in code (no art needed).
## All of them are one-shot CPUParticles2D that remove themselves when they finish,
## and they work in world space, so they stay where they were spawned.
## Colors and sizes are at the top so they are easy to tweak.

const BUBBLE_COLOR := Color(0.75, 0.93, 1.0, 0.9)    # pale cyan, like bubbles
const DUST_COLOR := Color(0.62, 0.78, 0.88, 0.75)    # stirred up sand/silt
const DASH_COLOR := Color(0.85, 0.97, 1.0, 0.7)      # dash streaks
const CHIP_COLOR := Color(0.9, 0.95, 1.0, 1.0)       # rock chips when the hook hits
const RING_COLOR := Color(0.8, 0.95, 1.0, 0.8)       # shockwave ring

static var _dot: Texture2D
static var _ring: Texture2D


# ---------- The effects ----------

## 1) Jump: a few bubbles rising from the feet.
static func jump(context: Node, feet: Vector2) -> void:
	var p := _make(context, feet, 0.7, 7)
	p.texture = _ring_texture()
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(26, 2)
	p.direction = Vector2.UP
	p.spread = 55.0
	p.initial_velocity_min = 50.0
	p.initial_velocity_max = 130.0
	p.gravity = Vector2(0, -60)
	p.scale_amount_min = 0.25
	p.scale_amount_max = 0.5
	p.color = BUBBLE_COLOR
	p.color_ramp = _fade_out()
	_start(context, p)


## 2) Landing: puffs of silt spreading sideways. Bigger fall = bigger puff (strength 0..1).
static func land(context: Node, feet: Vector2, strength: float) -> void:
	for side in [-1.0, 1.0]:
		var p := _make(context, feet, 0.5, int(lerpf(4.0, 9.0, strength)))
		p.texture = _dot_texture()
		p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		p.emission_rect_extents = Vector2(14, 2)
		p.direction = Vector2(side, -0.2)
		p.spread = 20.0
		p.initial_velocity_min = lerpf(60.0, 110.0, strength)
		p.initial_velocity_max = lerpf(120.0, 240.0, strength)
		p.damping_min = 90.0
		p.damping_max = 140.0
		p.gravity = Vector2(0, -30)
		p.scale_amount_min = 0.35
		p.scale_amount_max = 0.8
		p.scale_amount_curve = _shrink()
		p.color = DUST_COLOR
		p.color_ramp = _fade_out()
		_start(context, p)


## 3a) Dash: a burst of streaks behind the player at the moment of the dash.
static func dash_burst(context: Node, center: Vector2, dash_dir: Vector2) -> void:
	var p := _make(context, center, 0.35, 12)
	p.texture = _dot_texture()
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(8, 70)
	p.direction = Vector2(-signf(dash_dir.x), 0.0)
	p.spread = 12.0
	p.initial_velocity_min = 150.0
	p.initial_velocity_max = 320.0
	p.damping_min = 200.0
	p.damping_max = 300.0
	p.gravity = Vector2.ZERO
	p.scale_amount_min = 0.3
	p.scale_amount_max = 0.7
	p.scale_amount_curve = _shrink()
	p.color = DASH_COLOR
	p.color_ramp = _fade_out()
	_start(context, p)


## 3b) Speed trail: follows the player while he is fast (or dashing). Add it as a child of
## the player once and switch `emitting` on and off; set `direction` to the opposite of the movement.
static func create_dash_trail() -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.emitting = false
	p.amount = 20
	p.lifetime = 0.3
	p.local_coords = false
	p.texture = _dot_texture()
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 45.0
	p.direction = Vector2.LEFT
	p.spread = 8.0
	p.initial_velocity_min = 10.0
	p.initial_velocity_max = 50.0
	p.gravity = Vector2.ZERO
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.0
	p.scale_amount_curve = _shrink()
	p.color = DASH_COLOR
	p.color_ramp = _fade_out()
	return p


## 4) Hook attaching: a ring expands and chips fly off the surface (normal = surface direction).
static func hook_attach(context: Node, point: Vector2, normal: Vector2) -> void:
	_ring_pulse(context, point, 0.3, 0.4, 2.2)
	var p := _make(context, point, 0.45, 10)
	p.texture = _dot_texture()
	p.direction = normal
	p.spread = 65.0
	p.initial_velocity_min = 120.0
	p.initial_velocity_max = 280.0
	p.damping_min = 80.0
	p.damping_max = 140.0
	p.gravity = Vector2(0, 500)
	p.scale_amount_min = 0.15
	p.scale_amount_max = 0.35
	p.color = CHIP_COLOR
	p.color_ramp = _fade_out()
	_start(context, p)


## 5) Hook detaching: a smaller, softer puff and a few bubbles floating away.
static func hook_detach(context: Node, point: Vector2, normal: Vector2) -> void:
	_ring_pulse(context, point, 0.25, 0.3, 1.3)
	var p := _make(context, point, 0.5, 5)
	p.texture = _ring_texture()
	p.direction = normal
	p.spread = 80.0
	p.initial_velocity_min = 30.0
	p.initial_velocity_max = 90.0
	p.damping_min = 50.0
	p.damping_max = 90.0
	p.gravity = Vector2(0, -70)
	p.scale_amount_min = 0.2
	p.scale_amount_max = 0.4
	p.color = BUBBLE_COLOR
	p.color_ramp = _fade_out()
	_start(context, p)


# ---------- Helpers ----------

static func _ring_pulse(context: Node, point: Vector2, life: float, from_scale: float, to_scale: float) -> void:
	var p := _make(context, point, life, 1)
	p.texture = _ring_texture()
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 0.0
	p.initial_velocity_max = 0.0
	p.scale_amount_min = to_scale
	p.scale_amount_max = to_scale
	# scale grows from from_scale/to_scale up to 1 over the particle's life
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, from_scale / to_scale))
	grow.add_point(Vector2(1.0, 1.0))
	p.scale_amount_curve = grow
	p.color = RING_COLOR
	p.color_ramp = _fade_out()
	_start(context, p)


static func _make(context: Node, pos: Vector2, life: float, count: int) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.emitting = false
	p.explosiveness = 1.0
	p.amount = count
	p.lifetime = life
	p.local_coords = false
	p.set_meta("spawn_position", pos)
	# The effect is placed once and never moves, so it must not be physics-interpolated:
	# interpolation would slide a new node in from the level's (0, 0)
	p.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	p.z_index = 10  # in front of the level
	return p


static func _start(context: Node, p: CPUParticles2D) -> void:
	var scene := context.get_tree().current_scene
	if scene == null:
		p.queue_free()
		return
	# Place it BEFORE adding it to the level, so it never exists at (0, 0)
	var spawn: Vector2 = p.get_meta("spawn_position")
	var scene_2d := scene as Node2D
	p.position = scene_2d.to_local(spawn) if scene_2d else spawn
	scene.add_child(p)
	p.restart()
	p.emitting = true
	context.get_tree().create_timer(p.lifetime + 0.3).timeout.connect(p.queue_free)


static func _fade_out() -> Gradient:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	return g


static func _shrink() -> Curve:
	var c := Curve.new()
	c.add_point(Vector2(0.0, 1.0))
	c.add_point(Vector2(1.0, 0.0))
	return c


# A soft round dot (white in the middle, transparent at the edge)
static func _dot_texture() -> Texture2D:
	if _dot == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 32
		t.height = 32
		_dot = t
	return _dot


# A thin ring with a small highlight, like a bubble
static func _ring_texture() -> Texture2D:
	if _ring == null:
		var size := 48
		var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
		var c := (size - 1) / 2.0
		for y in size:
			for x in size:
				var d := Vector2(x - c, y - c).length() / c  # 0 at the center, 1 at the edge
				var a := 0.0
				if d <= 1.0:
					a = clampf(1.0 - absf(d - 0.85) / 0.12, 0.0, 1.0)  # thin ring
				# highlight in the upper left
				var h := Vector2(x - c * 0.6, y - c * 0.6).length() / c
				a = maxf(a, clampf(1.0 - h / 0.22, 0.0, 1.0) * 0.7)
				img.set_pixel(x, y, Color(1, 1, 1, a))
		_ring = ImageTexture.create_from_image(img)
	return _ring
