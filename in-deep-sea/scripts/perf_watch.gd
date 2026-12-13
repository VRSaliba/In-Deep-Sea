extends Node
## Debug helper to find out what causes the freezes / low framerate.
## Add it as an autoload (Project Settings > Globals), name it "PerfWatch".
## It prints to the Output panel, only in debug builds, and does nothing otherwise.

const LOW_FPS := 40.0          # a report is printed every second while the fps is below this
const HITCH_SECONDS := 0.1     # a single frame longer than this is reported as a hitch

var _timer := 0.0


func _ready() -> void:
	if not OS.is_debug_build():
		queue_free()
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	print("[PerfWatch] renderer=%s | gpu=%s | vsync=%d | physics_ticks=%d | max_fps=%d | version=%s" % [
		RenderingServer.get_current_rendering_method(),
		RenderingServer.get_video_adapter_name(),
		DisplayServer.window_get_vsync_mode(),
		Engine.physics_ticks_per_second,
		Engine.max_fps,
		Engine.get_version_info()["string"],
	])


func _process(delta: float) -> void:
	if delta > HITCH_SECONDS:
		print("[PerfWatch] HITCH: one frame took %d ms | scene: %s" % [int(delta * 1000.0), _scene_name()])

	_timer += delta
	if _timer < 1.0:
		return
	_timer = 0.0

	var fps := Engine.get_frames_per_second()
	if fps >= LOW_FPS:
		return

	var scene := get_tree().current_scene
	var cpu_particles := 0
	var gpu_particles := 0
	if scene:
		cpu_particles = scene.find_children("*", "CPUParticles2D", true, false).size()
		gpu_particles = scene.find_children("*", "GPUParticles2D", true, false).size()

	print("[PerfWatch] LOW FPS %d | scene: %s | process: %.1f ms | physics: %.1f ms | nodes: %d (orphans: %d) | draw calls: %d | objects drawn: %d | physics objects: %d | collision pairs: %d | particles: %d cpu, %d gpu" % [
		int(fps),
		_scene_name(),
		Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
		int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)),
		int(Performance.get_monitor(Performance.PHYSICS_2D_ACTIVE_OBJECTS)),
		int(Performance.get_monitor(Performance.PHYSICS_2D_COLLISION_PAIRS)),
		cpu_particles,
		gpu_particles,
	])


func _scene_name() -> String:
	var scene := get_tree().current_scene
	return scene.name if scene else "none"
