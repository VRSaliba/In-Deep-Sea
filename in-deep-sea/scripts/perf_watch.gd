extends Node
## Debug helper to find out what causes the freezes / low framerate.
## Add it as an autoload (Project Settings > Globals), name it "PerfWatch".
## It prints to the Output panel, only in debug builds, and does nothing otherwise.
##
## - Every second it compares the fps with the best fps seen so far. If it dropped by a quarter or more
##   it prints a "DROP" line.
## - F3 turns on/off a line every second no matter what ("VERBOSE"), to compare a good run with a bad one.
## - A single frame longer than 100 ms is reported as a HITCH.

const DROP_RATIO := 0.75
const HITCH_SECONDS := 0.1

var _timer := 0.0
var _frames := 0
var _worst := 0.0        # longest frame in the last second
var _best_fps := 0.0
var _verbose := false


func _ready() -> void:
	if not OS.is_debug_build():
		queue_free()
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	print("[PerfWatch] renderer=%s | gpu=%s | vsync=%d | screen_refresh=%.0f Hz | physics_ticks=%d | max_fps=%d | version=%s" % [
		RenderingServer.get_current_rendering_method(),
		RenderingServer.get_video_adapter_name(),
		DisplayServer.window_get_vsync_mode(),
		DisplayServer.screen_get_refresh_rate(),
		Engine.physics_ticks_per_second,
		Engine.max_fps,
		Engine.get_version_info()["string"],
	])
	print("[PerfWatch] F3 = print a line every second (press again to stop)")


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F3:
		_verbose = not _verbose
		print("[PerfWatch] verbose %s" % ("ON" if _verbose else "OFF"))


func _process(delta: float) -> void:
	if delta > HITCH_SECONDS:
		print("[PerfWatch] HITCH: one frame took %d ms | scene: %s" % [int(delta * 1000.0), _scene_name()])

	_frames += 1
	_worst = maxf(_worst, delta)
	_timer += delta
	if _timer < 1.0:
		return

	var fps := _frames / _timer
	_timer = 0.0
	_frames = 0
	var worst_ms := _worst * 1000.0
	_worst = 0.0

	var dropped := _best_fps > 0.0 and fps < _best_fps * DROP_RATIO
	_best_fps = maxf(_best_fps, fps)
	if not (dropped or _verbose):
		return

	print("[PerfWatch] %s fps %d (best so far %d) | worst frame %d ms | scene: %s | process: %.1f ms | physics: %.1f ms | focus: %s | nodes: %d | draw calls: %d | physics objects: %d | cpu particles: %d" % [
		"DROP" if dropped else "VERBOSE",
		int(fps),
		int(_best_fps),
		int(worst_ms),
		_scene_name(),
		Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
		str(get_window().has_focus()),
		int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		int(Performance.get_monitor(Performance.PHYSICS_2D_ACTIVE_OBJECTS)),
		_count_cpu_particles(),
	])


func _count_cpu_particles() -> int:
	var scene := get_tree().current_scene
	return scene.find_children("*", "CPUParticles2D", true, false).size() if scene else 0


func _scene_name() -> String:
	var scene := get_tree().current_scene
	return scene.name if scene else "none"
