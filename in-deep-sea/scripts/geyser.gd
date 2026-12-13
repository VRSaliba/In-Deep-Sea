extends Area2D

@onready var jump_collision: CollisionShape2D = $"Jump collision"
@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D

@export var jump_force: float = 1500

func _on_jump_area_body_entered(body: Node2D) -> void:
	if body is Player:
		# The push goes where the geyser points ("up" in its own local space), so a geyser that
		# is rotated (or flipped) in the level pushes the player that way instead of always up.
		var push_direction := global_transform.basis_xform(Vector2.UP).normalized()
		(body as Player).step_on_geyser(push_direction, jump_force)
		animated_sprite.play("default")
