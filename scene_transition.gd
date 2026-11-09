extends CanvasLayer

@onready var color_rect: ColorRect = $ColorRect

func _ready() -> void:
	# Start fully transparent when the game launches
	color_rect.modulate.a = 0.0

func change_scene(target_scene: String, duration: float = 0.5) -> void:
	# Block accidental clicks while fading
	color_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	
	# 1. Fade out to black
	var tween_out := create_tween()
	tween_out.tween_property(color_rect, "modulate:a", 1.0, duration)
	await tween_out.finished
	
	# 2. Switch to the new scene while the screen is black
	get_tree().change_scene_to_file(target_scene)
	
	# 3. Fade back in to transparent
	var tween_in := create_tween()
	tween_in.tween_property(color_rect, "modulate:a", 0.0, duration)
	await tween_in.finished
	
	# Restore mouse input
	color_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
