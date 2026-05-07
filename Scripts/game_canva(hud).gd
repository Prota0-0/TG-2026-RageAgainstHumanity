extends CanvasLayer

@onready var anim: AnimationPlayer = $AnimationPlayer
@onready var prota: CharacterBody3D = $"../prota"
@onready var prota_health: Health = $"../prota/Health"
@onready var dash_icon: TextureRect = $dashIcon
@onready var velocidade: Label = $velocidade

func _ready() -> void:
	prota_health.health_depleted.connect(gameOver)
	Engine.time_scale = 1

func _process(_delta: float) -> void:
	velocidade.text = "Velocidade = %.1f" % prota.velocity.length()
	
	if Input.is_action_just_pressed("restart") and prota_health.isDead == true:
		get_tree().reload_current_scene()

func _on_prota_dashing(dashing: bool, cooldown: float) -> void:
	if dashing:
		dash_icon.modulate.a = 0.3
	else:
		var tween = create_tween()
		tween.tween_property(dash_icon, "modulate:a", 1.0, cooldown)


##GameOver
func gameOver() -> void:
	
	Engine.time_scale = 0.2
	anim.speed_scale = 1.0 / Engine.time_scale
	anim.play("GameOver")
	
