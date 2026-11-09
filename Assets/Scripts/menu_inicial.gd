extends Node

@export_file("*.tscn") var nextScenePath: String
@export var fadeDuration: float = 0.5
var isTransitioning

func _on_comecar_pressed() -> void:
	if isTransitioning:
		return
		
	if not nextScenePath.is_empty():
		isTransitioning = true
		SceneTransition.change_scene(nextScenePath, fadeDuration)

func _on_opcoes_pressed() -> void:
	pass # Replace with function body.
