extends CanvasLayer

	#Segue o mouse se apertar com o botao esquerdo na tela
	#Nao segue se apertar esc
@onready var prota: CharacterBody3D = $"../prota"
var pausado: bool

func _ready() -> void:
	despausar()

func _on_button_pressed() -> void:
	despausar()
	
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		despausar()
	elif event.is_action_pressed("pause"):
		if get_tree().paused:
			despausar()
		else:
			pausar()
	if Input.is_action_just_pressed("restart") and pausado:
		get_tree().reload_current_scene()
	
func pausar():
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	visible = true
	get_tree().paused = true
	pausado = true
	
func despausar():
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	visible = false
	get_tree().paused = false
	pausado = false
