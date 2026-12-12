extends CanvasLayer

@onready var stars_label: Label = $"Stars Label"
@onready var buttons: Array[Button] = []


func _ready() -> void:
	# Buttons in level order (rows of the two HBoxContainers).
	for row in [$VBoxContainer/HBoxContainer, $VBoxContainer/HBoxContainer2]:
		for child in row.get_children():
			buttons.append(child)

	for i in buttons.size():
		buttons[i].pressed.connect(_on_level_pressed.bind(i))

	Progress.progress_changed.connect(_refresh)
	_refresh()


# Debug shortcuts (editor / debug builds only).
# Create these actions in Project Settings > Input Map:
#   "debug_unlock_all" -> Page Up    "debug_reset_progress" -> Page Down
func _unhandled_input(event: InputEvent) -> void:
	if not OS.is_debug_build():
		return
	if InputMap.has_action("debug_unlock_all") and event.is_action_pressed("debug_unlock_all"):
		Progress.debug_give_all_stars()
	elif InputMap.has_action("debug_reset_progress") and event.is_action_pressed("debug_reset_progress"):
		Progress.reset_progress()


func _refresh() -> void:
	stars_label.text = "Stars: %d" % Progress.get_total_stars()

	for i in buttons.size():
		var button := buttons[i]
		if i >= Progress.get_level_count():
			button.disabled = true  # button exists in the scene but level isn't set up yet
			continue

		if Progress.is_level_unlocked(i):
			button.disabled = false
			button.text = "Level %d\n%d/3 stars" % [i + 1, Progress.get_stars(i)]
		else:
			button.disabled = true
			if not Progress.has_enough_stars(i):
				button.text = "Level %d\nLocked (%d stars)" % [i + 1, Progress.get_stars_required(i)]
			else:
				button.text = "Level %d\nLocked (finish level %d)" % [i + 1, i]


func _on_level_pressed(index: int) -> void:
	if Progress.is_level_unlocked(index):
		get_tree().change_scene_to_file(Progress.LEVELS[index]["scene"])


func _on_return_button_pressed() -> void:
	get_tree().change_scene_to_file("uid://dqkkx6p0x8npj")
