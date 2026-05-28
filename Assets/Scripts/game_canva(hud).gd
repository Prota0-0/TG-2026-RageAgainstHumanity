extends CanvasLayer

@onready var anim: AnimationPlayer = $AnimationPlayer
@onready var prota: CharacterBody3D = $".." as CharacterBody3D
@onready var prota_health: Health = $"../Health"
@onready var dash_icon: TextureRect = $dashIcon
@onready var velocidade: Label = $velocidade
@onready var estado_atual: Label = $EstadoAtual
@onready var estados_player: Node = $EstadosPlayer
var estados: Array[bool]

func _ready() -> void:
	prota_health.health_depleted.connect(gameOver)
	Engine.time_scale = 1

func _process(_delta: float) -> void:
	velocidade.text = "Velocidade = %.1f" % prota.velocity.length()
	
	if Input.is_action_just_pressed("restart") and prota_health.isDead == true:
		get_tree().reload_current_scene()
		
	var numero : int = 0
	estados = [prota.parado, prota.andando, prota.correndo, prota.agachado, prota.deslizando, prota.pulando]
	for textos in estados_player.get_children():
		if estados[numero] == true:
			textos.text = textos.name + "= true"
		else:
			textos.text = textos.name + "= false"
		numero += 1
		
func _physics_process(_delta: float) -> void:
	if prota.is_on_floor():
		estado_atual.text = "No Chao"
	elif prota.is_on_wall():
		estado_atual.text = "Na Parede"
	else:
		estado_atual.text = "Em nada"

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
