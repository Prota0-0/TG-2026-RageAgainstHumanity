extends CanvasLayer

@onready var prota: CharacterBody3D = $"../prota"
@onready var dash_icon: TextureRect = $dashIcon
@onready var velocidade: Label = $velocidade

func _process(_delta: float) -> void:
	velocidade.text = "Velocidade = %.1f" % prota.velocity.length()

func _on_prota_dashing(dashing: bool, cooldown: float) -> void:
	if dashing:
		dash_icon.modulate.a = 0.3
	else:
		var tween = create_tween()
		tween.tween_property(dash_icon, "modulate:a", 1.0, cooldown)
