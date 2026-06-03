extends CharacterBody3D

var player = null
var state_machine

const SPEED = 4.0
const ATTACK_RANGE = 5

@export var player_path : NodePath

@onready var nav_agent = $NavigationAgent3D
@onready var anim_tree = $AnimationTree

func _ready():
	player = get_node(player_path)

func _process(delta):
	velocity = Vector3.ZERO
	state_machine = anim_tree.get("parameters/playback")
	
	##Arrumar
	#match state_machine.get_current_node():
		#"run":
			#Navigation

			#look_at(Vector3(player.global_position.x + velocity.x, global_position.y,
							#player.global_position.z + velocity.z), Vector3.UP)
		#"attack":
		
		
	nav_agent.set_target_position(player.global_transform.origin)
	var next_nav_point = nav_agent.get_next_path_position()
	velocity  = (next_nav_point - global_transform.origin).normalized() * SPEED
	look_at(Vector3(player.global_position.x, global_position.y, player.global_position.z), Vector3.UP)
	#Conditions
	
	
	anim_tree.set("parameter/conditions/attack", _target_in_range())
	anim_tree.set("parameter/conditions/run", !_target_in_range())
	
	
	move_and_slide()

func _target_in_range():
	return global_position.distance_to(player.global_position) < ATTACK_RANGE

func _hit_finished():
	player.hit()
