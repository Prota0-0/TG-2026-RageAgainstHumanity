@tool
extends AnimatableBody3D

const time = 1.0
var normal

func abrir_porta() -> void:
	var abrir_tween = create_tween()
	abrir_tween.tween_property(self, "global_position", global_position + normal, time)
