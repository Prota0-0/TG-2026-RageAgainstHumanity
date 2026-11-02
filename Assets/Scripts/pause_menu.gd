extends CanvasLayer

	#Segue o mouse se apertar com o botao esquerdo na tela
	#Nao segue se apertar esc
@onready var prota: CharacterBody3D = $".."
var paused: bool

func _ready() -> void:
	_unpause()

func _on_button_pressed() -> void:
	_unpause()
	
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		_unpause()
	elif event.is_action_pressed("pause"):
		if get_tree().paused:
			_unpause()
		else:
			_pause()
	if Input.is_action_just_pressed("restart") and paused:
		get_tree().reload_current_scene()
	
func _pause():
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	visible = true
	get_tree().paused = true
	paused = true
	
func _unpause():
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	visible = false
	get_tree().paused = false
	paused = false
