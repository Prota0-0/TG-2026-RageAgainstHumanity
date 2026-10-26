extends CanvasLayer

@onready var anim: AnimationPlayer = $AnimationPlayer
@onready var prota: CharacterBody3D = $".." as CharacterBody3D
@onready var prota_health: Health = $"../health"
@onready var dash_icon: TextureRect = $dashIcon
@onready var speed: Label = $speed
@onready var estado_atual: Label = $isOn
@onready var estados_player: Node = $playerStates
var estados: Array[bool]
@onready var protaHealth: Health = $"../health"
@onready var dashIcon: TextureRect = $dashIcon
@onready var isOn: Label = $isOn
@onready var playerStates: Node = $playerStates
var states: Array[bool]

func _ready() -> void:
	protaHealth.health_depleted.connect(gameOver)
	Engine.time_scale = 1

func _process(_delta: float) -> void:
	speed.text = "speed = %.1f" % prota.velocity.length()
	
	if Input.is_action_just_pressed("restart") and protaHealth.isDead == true:
		get_tree().reload_current_scene()
		
	var numero : int = 0
	estados = [prota.idle, prota.walking, prota.sprinting, prota.crouching, prota.sliding, prota.jumping]
	for textos in estados_player.get_children():
		if estados[numero] == true:
			textos.text = textos.name + "= true"
			
	var currentState : int = 0
	states = [prota.idle, prota.walking, prota.sprinting, prota.crouching, prota.sliding, prota.jumping]
	for stateId in playerStates.get_children():
		if states[currentState] == true:
			stateId.text = stateId.name + "= true"
			
		else:
			stateId.text = stateId.name + "= false"
		currentState += 1
		
func _physics_process(_delta: float) -> void:
	if prota.is_on_floor():
		isOn.text = "On Floor"
	elif prota.is_on_wall():
		isOn.text = "On Wall"
	else:
		isOn.text = "On Nothing"

func _on_prota_dashing(dashing: bool, cooldown: float) -> void:
	if dashing:
		dashIcon.modulate.a = 0.3
	else:
		var tween = create_tween()
		tween.tween_property(dashIcon, "modulate:a", 1.0, cooldown)

##GameOver
func gameOver() -> void:
	Engine.time_scale = 0.2
	anim.speed_scale = 1.0 / Engine.time_scale
	anim.play("GameOver")
