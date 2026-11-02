extends CharacterBody3D

var player = null

@onready var enemyHealth: Health = $Health
@export var collider: Node3D
@export var hitBox: Node3D

const SPEED = 4.0
const ATTACK_RANGE = 15

#Navegação
@onready var chaseTimer = $Timer
@onready var nav_agent = $NavigationAgent3D
var isOnLOS: bool
var outOfReach: bool
var chaseTime = 5
var chasing: bool

#Animação
var state_machine
@onready var anim_tree = $AnimationTree
var isDead: bool = false

#Tiro
@onready var barrel = $Canon/RayCast3D
var bullet = load("res://Scenes/EnemyBullet.tscn")
var instance
var canShoot: bool = true

func _ready():
	player = get_tree().get_first_node_in_group("player")
	state_machine = anim_tree.get("parameters/playback")

func _process(_delta: float) -> void:
	velocity = Vector3.ZERO
	
	#death
	if enemyHealth.isDead:
		collider.process_mode = PROCESS_MODE_DISABLED
		hitBox.process_mode = PROCESS_MODE_DISABLED
		anim_tree.set("parameters/conditions/die", true)
		return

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
	if not chaseTimer.is_inside_tree():
		return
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

func _shoot():
	if canShoot:
		instance = bullet.instantiate()
		instance.position = barrel.global_position
		instance.transform.basis = barrel.global_transform.basis
		get_parent().add_child(instance)
		canShoot = false
		await get_tree().create_timer(1.0).timeout
		canShoot = true
