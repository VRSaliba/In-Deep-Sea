extends Node
## Autoload (Project Settings > Globals > Autoload), name it "Progress".
## Holds the level list, star thresholds, best results, unlock rules and saving.

signal progress_changed

const SAVE_PATH := "user://progress.json"
const LEVELS_PER_SET := 2   # levels unlocked together
const STARS_STEP := 4       # each new set costs 4 more stars than the previous
const MAX_STARS := 3

## Order here = order on the map screen. Keep each "id" stable once you ship,
## because the save file uses it (you can freely add levels at the end).
## times = seconds needed for [3 stars, 2 stars, 1 star]. These are placeholders, tune them!
const LEVELS: Array[Dictionary] = [
	{"id": "level_1", "scene": "uid://esv4e8s4h3q6",  "times": [30.0, 50.0, 70.0]},
	{"id": "level_2", "scene": "uid://1w83hqlrkygx",  "times": [30.0, 50.0, 70.0]},
	{"id": "level_3", "scene": "uid://bfibno4vuqco2",  "times": [30.0, 50.0, 70.0]},
	{"id": "level_4", "scene": "uid://g7err3hw88kq", "times": [30.0, 50.0, 70.0]},
	{"id": "level_5", "scene": "uid://bp4dhjutnry7f",  "times": [30.0, 50.0, 70.0]},
	{"id": "level_6", "scene": "uid://bb3r8y47nu31c", "times": [30.0, 50.0, 70.0]},
	{"id": "level_7", "scene": "uid://m0qe81y5yc6a", "times": [30.0, 50.0, 70.0]},
	{"id": "level_8", "scene": "uid://ku4kt6dr4tfq", "times": [30.0, 50.0, 70.0]},
]

var stars: Dictionary = {}       # level id -> best stars (0..3)
var best_times: Dictionary = {}  # level id -> best time in seconds


func _ready() -> void:
	load_progress()


# ---------- Queries ----------

func get_level_count() -> int:
	return LEVELS.size()


func get_stars(index: int) -> int:
	return stars.get(LEVELS[index]["id"], 0)


func get_best_time(index: int) -> float:
	return best_times.get(LEVELS[index]["id"], -1.0)  # -1 = never finished


## Derived from the dictionary so it can never get out of sync.
func get_total_stars() -> int:
	var total := 0
	for s in stars.values():
		total += int(s)
	return total


## Level index 0,1 -> 0 | 2,3 -> 4 | 4,5 -> 8 | 6,7 -> 12 ...
func get_stars_required(index: int) -> int:
	return STARS_STEP * (index / LEVELS_PER_SET)


## True once the level has been finished at least once (even with 0 stars).
func is_level_completed(index: int) -> bool:
	return best_times.has(LEVELS[index]["id"])


## The star requirement is met (levels 1-2 need 0, 3-4 need 4, ...).
func has_enough_stars(index: int) -> bool:
	return get_total_stars() >= get_stars_required(index)


## Every level (except the first) needs the previous level finished.
func is_previous_level_done(index: int) -> bool:
	if index == 0:
		return true
	return is_level_completed(index - 1)


func is_level_unlocked(index: int) -> bool:
	return has_enough_stars(index) and is_previous_level_done(index)


## Finds which entry of LEVELS uses this scene file (e.g. a BaseLevel's scene_file_path).
## Returns -1 if the scene isn't listed.
func find_level_index(scene_path: String) -> int:
	for i in LEVELS.size():
		var uid := ResourceUID.text_to_id(LEVELS[i]["scene"])
		if ResourceUID.has_id(uid) and ResourceUID.get_id_path(uid) == scene_path:
			return i
	return -1


func get_stars_for_time(index: int, time: float) -> int:
	var thresholds: Array = LEVELS[index]["times"]
	for i in thresholds.size():
		if time <= thresholds[i]:
			return 3 - i
	return 0


# ---------- Called by the levels ----------

## Call when the player finishes a level. Returns info for your end-of-level screen.
func complete_level(index: int, time: float) -> Dictionary:
	var id: String = LEVELS[index]["id"]
	var earned := get_stars_for_time(index, time)
	var old_stars := get_stars(index)
	var old_time := get_best_time(index)

	var result := {
		"stars": earned,
		"new_best_stars": earned > old_stars,
		"new_best_time": old_time < 0.0 or time < old_time,
	}

	if earned > old_stars:
		stars[id] = earned
	if result["new_best_time"]:
		best_times[id] = time
	result["best_time"] = best_times[id]  # the best time after this run (this run's, if it is a new best)

	save_progress()
	progress_changed.emit()
	return result


# ---------- Saving ----------

func save_progress() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("Could not save progress: %s" % error_string(FileAccess.get_open_error()))
		return
	file.store_string(JSON.stringify({"stars": stars, "best_times": best_times}))


func load_progress() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if typeof(data) != TYPE_DICTIONARY:
		return
	# JSON turns numbers into floats, so convert stars back to int.
	for id in data.get("stars", {}):
		stars[id] = int(data["stars"][id])
	best_times = data.get("best_times", {})


## Debug only: 3 stars on every level (unlocks everything).
func debug_give_all_stars() -> void:
	for level in LEVELS:
		stars[level["id"]] = MAX_STARS
		if not best_times.has(level["id"]):
			best_times[level["id"]] = level["times"][0]
	save_progress()
	progress_changed.emit()


func reset_progress() -> void:
	stars.clear()
	best_times.clear()
	save_progress()
	progress_changed.emit()
