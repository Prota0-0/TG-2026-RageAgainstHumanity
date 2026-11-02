extends CanvasLayer

# Referencias de Nos
@onready var anim: AnimationPlayer = $AnimationPlayer
@onready var prota: CharacterBody3D = $".." as CharacterBody3D
@onready var protaHealth: Health = $"../health"
@onready var dashIcon: TextureRect = $dashIcon
@onready var speed: Label = $speed
@onready var isOn: Label = $isOn
@onready var playerStates: Node = $playerStates

var states: Array[bool] = []
var dashTween: Tween


func _ready() -> void:
	Engine.time_scale = 1.0
	protaHealth.health_depleted.connect(_game_over)


func _process(_delta: float) -> void:
	_handle_restart()
	_update_speed_label()
	_update_surface_label()
	_update_state_labels()


# ==============================================================================
# ATUALIZACAO DO HUD E DEBUG
# ==============================================================================
func _update_speed_label() -> void:
	speed.text = "speed = %.1f" % prota.velocity.length()

func _update_surface_label() -> void:
	if prota.is_on_floor():
		isOn.text = "On Floor"
	elif prota.is_on_wall():
		isOn.text = "On Wall"
	else:
		isOn.text = "On Nothing"


func _update_state_labels() -> void:
	states = [
		prota.idle,
		prota.walking,
		prota.sprinting,
		prota.crouching,
		prota.sliding,
		prota.jumping
	]
	
	var state_nodes: Array[Node] = playerStates.get_children()
	var count: int = min(states.size(), state_nodes.size())
	
	for i in range(count):
		var label_node: Label = state_nodes[i] as Label
		if label_node:
			label_node.text = "%s = %s" % [label_node.name, str(states[i])]


# ==============================================================================
# FEEDBACK DE DASH
# ==============================================================================
func _on_prota_dashing(dashing: bool, cooldown: float) -> void:
	if dashTween and dashTween.is_running():
		dashTween.kill()
		
	if dashing:
		dashIcon.modulate.a = 0.3
	else:
		dashTween = create_tween()
		dashTween.tween_property(dashIcon, "modulate:a", 1.0, cooldown)


# ==============================================================================
# FLUXO DE JOGO (GAME OVER E RESTART)
# ==============================================================================
func _handle_restart() -> void:
	if Input.is_action_just_pressed("restart") and protaHealth.isDead:
		Engine.time_scale = 1.0
		get_tree().reload_current_scene()


func _game_over() -> void:
	Engine.time_scale = 0.2
	anim.speed_scale = 1.0 / Engine.time_scale
	anim.play("GameOver")
