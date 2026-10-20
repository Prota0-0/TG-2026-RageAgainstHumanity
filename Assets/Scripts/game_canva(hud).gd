extends CanvasLayer

@onready var anim: AnimationPlayer = $AnimationPlayer
@onready var prota: CharacterBody3D = $".." as CharacterBody3D
@onready var prota_health: Health = $"../health"
@onready var dash_icon: TextureRect = $dashIcon
@onready var speed: Label = $speed
@onready var isOn: Label = $isOn
@onready var playerStates: Node = $playerStates
var states: Array[bool]

func _ready() -> void:
	prota_health.health_depleted.connect(gameOver)
	Engine.time_scale = 1

func _process(_delta: float) -> void:
	speed.text = "speed = %.1f" % prota.velocity.length()

	if Input.is_action_just_pressed("restart") and prota_health.isDead == true:
		get_tree().reload_current_scene()

	var numero : int = 0
	states = [prota.idle, prota.walking, prota.sprinting, prota.crouching, prota.sliding, prota.jumping]
	for statesId in playerStates.get_children():
		if states[numero] == true:
			statesId.text = statesId.name + "= true"
		else:
			statesId.text = statesId.name + "= false"
		numero += 1

func _physics_process(_delta: float) -> void:
	if prota.is_on_floor():
		isOn.text = "No Chao"
	elif prota.is_on_wall():
		isOn.text = "Na Parede"
	else:
		isOn.text = "Em nada"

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
