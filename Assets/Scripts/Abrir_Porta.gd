@tool
extends AnimatableBody3D

var time : int = 2
@export var direita : bool

func _func_godot_apply_properties(entity_properties: Dictionary) -> void:
	direita = entity_properties["direita"] as bool

func _ready() -> void:
	if not Engine.is_editor_hint():
		abrir_porta()
	
func abrir_porta() -> void:
	var aabb: AABB = get_child(0).mesh.get_aabb()
	var tamanho: float = (aabb.size.z * scale.z) * 0.75
	var abrir_tween = create_tween()
	abrir_tween.tween_property(self, "global_position:z", global_position.z + (tamanho if direita else -tamanho), time)
