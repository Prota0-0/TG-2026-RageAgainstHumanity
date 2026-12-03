extends Area3D

# Exposes a file picker in the Inspector to select the next level
@export_file("*.tscn") var nextScenePath: String
@export var fadeDuration: float = 0.5

var isTransitioning: bool = false

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node3D) -> void:
	# Prevent triggering multiple times if the player re-enters while fading
	if isTransitioning:
		return
		print("AAAAAAAH")
		
	if body.is_in_group("player") and not nextScenePath.is_empty():
		print(isTransitioning)
		isTransitioning = true
		SceneTransition.change_scene(nextScenePath, fadeDuration)
		await get_tree().create_timer(fadeDuration+0.2).timeout 
		isTransitioning = false
