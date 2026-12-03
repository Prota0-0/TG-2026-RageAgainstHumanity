extends Node3D
var player = null
var tutorial_label = null

@export var tutorial_txt : String #Escreva pequenas frases
@export var tempo_palavras : float #Quanto demora pra escrever as palavras

# Called when the node enters the scene tree for the first time.
func _ready():
	player = get_tree().get_first_node_in_group("player")
	tutorial_label = $CanvasLayer/Label

func _on_tutorial_area_body_entered(body: Node3D) -> void:
	if body == player:
		tutorial_label.visible = true
		tutorial_label.text = tutorial_txt
		
		var tween = get_tree().create_tween()
		tween.tween_property(tutorial_label, "visible_ratio", 1, tempo_palavras)


func _on_tutorial_area_body_exited(body: Node3D) -> void:
	if body == player:
		tutorial_label.visible = false
		tutorial_label.visible_ratio = 0
