extends CharacterBody3D

var player = null
var state_machine

var isOnLOS: bool
var outOfReach: bool
var chaseTime = 5
var chasing: bool

const SPEED = 4.0
const ATTACK_RANGE = 15

@export var player_path : NodePath

@onready var chaseTimer = $Timer
@onready var nav_agent = $NavigationAgent3D
@onready var anim_tree = $AnimationTree

func _ready():
	player = get_node(player_path)
	state_machine = anim_tree.get("parameters/playback")

func _process(_delta: float) -> void:
	velocity = Vector3.ZERO
	
	match state_machine.get_current_node():
		"Idle":
			anim_tree.set("parameters/conditions/idle", !isOnLOS)
			anim_tree.set("parameters/conditions/run", isOnLOS)
		"Run":
			#Navigation
			nav_agent.set_target_position(player.global_transform.origin)
			var next_nav_point = nav_agent.get_next_path_position()
			velocity = (next_nav_point - global_transform.origin).normalized() * SPEED
			look_at(Vector3(next_nav_point.x + velocity.x, global_position.y, next_nav_point.z + velocity.z), Vector3.UP)
			
			anim_tree.set("parameters/conditions/attack", _target_in_range())
			
			
			move_and_slide()
		"Attack":
			look_at(Vector3(player.global_position.x, global_position.y, player.global_position.z), Vector3.UP)
			anim_tree.set("parameters/conditions/run", !_target_in_range())
		"Death":
			pass

func _target_in_range():
	return global_position.distance_to(player.global_position) < ATTACK_RANGE


func _on_enemy_area_body_entered(body: Node3D) -> void:
	if body == player:
		print(body)
		var direction = global_position.direction_to(body.global_position)
		
		var facing = global_transform.basis.tdotz(direction)
		const fov = cos(deg_to_rad(110))
		if facing < fov:
			isOnLOS = true
			print("Vê")
			chasing = true
		else:
			isOnLOS = false
			print("Não vê")
		
		print(facing)


func _on_chase_area_body_exited(body: Node3D) -> void:
	if body == player && chasing == true:
		print("OutOfReach")
		chaseTimer.start(chaseTime)
		
		

func _on_chase_area_body_entered(body: Node3D) -> void:
	if body == player && chasing:
		print("NotOutOfReach")
		chaseTimer.stop()
		

func _on_timer_timeout() -> void:
	anim_tree.set("parameters/conditions/idle", true)
	print("Chase Ended")
	chasing = false
	isOnLOS = false
	pass # Replace with function body.
