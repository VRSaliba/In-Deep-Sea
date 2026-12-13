extends Node
## Debug helper to find out what causes the freezes / low framerate.
## Add it as an autoload (Project Settings > Globals), name it "PerfWatch".
## It prints to the Output panel, only in debug builds, and does nothing otherwise.
##
## It collects frame times silently and prints ONE summary line every WINDOW seconds, only if something
## looks wrong (or always, if you press F3). Printing is slow when the game runs from the editor, so the
## frames right after a print are left out of the statistics: they would only measure the print itself.

const WINDOW := 5.0              # seconds per summary
const LOW_FPS := 60.0            # a summary is always printed if the average fps is below this
const DROP_RATIO := 0.75         # ...or below this fraction of the best average so far
const SPIKE_MS := 25.0           # frames longer than this are listed in the summary
const HUGE_HITCH_SECONDS := 0.25 # a single frame this long is printed right away

var _deltas := PackedFloat32Array()
var _spikes: Array[String] = []
var _window_time := 0.0
var _process_sum := 0.0
var _process_max := 0.0
var _physics_max := 0.0
var _frames := 0
var _skip_frames := 0
var _best_avg_fps := 0.0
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
	print("[PerfWatch] a summary is printed every %d s when something looks wrong. F3 = print it always." % int(WINDOW))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F3:
		_verbose = not _verbose
		print("[PerfWatch] always-print %s" % ("ON" if _verbose else "OFF"))
		_skip_frames = 3


func _process(delta: float) -> void:
	if delta > HUGE_HITCH_SECONDS:
		print("[PerfWatch] HUGE HITCH: one frame took %d ms | scene: %s" % [int(delta * 1000.0), _scene_name()])
		_skip_frames = 3

	_window_time += delta
	if _skip_frames > 0:
		_skip_frames -= 1  # (the frame right after a print is not counted)
	else:
		_deltas.append(delta)
		_frames += 1
		var process_ms := Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		_process_sum += process_ms
		_process_max = maxf(_process_max, process_ms)
		_physics_max = maxf(_physics_max, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
		if delta * 1000.0 > SPIKE_MS and _spikes.size() < 8:
			_spikes.append("%d ms at %.1fs" % [int(delta * 1000.0), _window_time])

	if _window_time < WINDOW:
		return
	_report()
	_reset()


func _report() -> void:
	if _frames < 10:
		return
	var total := 0.0
	for d in _deltas:
		total += d
	var avg_fps := _frames / total
	var sorted := _deltas.duplicate()
	sorted.sort()
	var worst_ms := sorted[sorted.size() - 1] * 1000.0
	var one_percent_low_ms := sorted[int(sorted.size() * 0.99)] * 1000.0  # 99% of the frames were faster than this

	var bad := avg_fps < LOW_FPS or (_best_avg_fps > 0.0 and avg_fps < _best_avg_fps * DROP_RATIO) or worst_ms > 50.0
	_best_avg_fps = maxf(_best_avg_fps, avg_fps)
	if not (bad or _verbose):
		return

	print("[PerfWatch] %s | avg %d fps (best %d) | frame time: 99%% under %.1f ms, worst %d ms | process avg %.1f / max %.1f ms | physics max %.1f ms | scene: %s | nodes: %d | draw calls: %d | slow frames (>%d ms): %s" % [
		"PROBLEM" if bad else "OK",
		int(avg_fps),
		int(_best_avg_fps),
		one_percent_low_ms,
		int(worst_ms),
		_process_sum / _frames,
		_process_max,
		_physics_max,
		_scene_name(),
		int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		int(SPIKE_MS),
		"none" if _spikes.is_empty() else ", ".join(_spikes),
	])
	_skip_frames = 3  # leave out the frames right after this print


func _reset() -> void:
	_deltas.clear()
	_spikes.clear()
	_window_time = 0.0
	_process_sum = 0.0
	_process_max = 0.0
	_physics_max = 0.0
	_frames = 0


func _scene_name() -> String:
	var scene := get_tree().current_scene
	return scene.name if scene else "none"
