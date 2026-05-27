extends CanvasLayer
	#Segue o mouse se apertar com o botao esquerdo na tela
	#Nao segue se apertar esc
	#Reinicia o jogo no pause
@onready var prota: CharacterBody3D = $"../prota"
var pausado: bool

func _ready() -> void:
	despausar()

func _on_button_pressed() -> void:
	despausar()
	
func _input(_event: InputEvent) -> void:
	if Input.is_action_just_pressed("pause"):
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
	prota.mover_camera = false
	pausado = true
	
func despausar():
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	visible = false
	get_tree().paused = false
	prota.mover_camera = true
	pausado = false
