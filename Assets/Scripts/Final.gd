extends CanvasLayer

@export var tutorial_txt : String #Escreva pequenas frases
@export var tempo_palavras : float #Quanto demora pra escrever as palavras
@export_file("*.tscn") var nextScenePath: String
@export var fadeDuration: float = 0.5

@onready var label: Label = $Label
@onready var button: Button = $Button

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	button.visible = false
	label.text = tutorial_txt
		
	var tween = get_tree().create_tween()
	tween.tween_property(label, "visible_ratio", 1, tempo_palavras)
	await get_tree().create_timer(tempo_palavras+1).timeout
	button.visible = true


func _on_button_pressed() -> void:
	get_tree().change_scene_to_file(nextScenePath)
