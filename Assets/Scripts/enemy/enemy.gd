extends CharacterBody3D

var player = null

@onready var enemyHealth: Health = $Health
@export var collider: Node3D
@export var hitBox: Node3D

const SPEED = 4.0
const ATTACK_RANGE = 15.0

#Nawgação
@onready var chaseTimer = $Timer
@onready var nav_agent = $NavigationAgent3D
var isOnLOS: bool = false
var outOfReach: bool = false
var chaseTime = 5
var chasing: bool = false
var inFovArea: bool = false

#Animação
var state_machine
@onready var anim_tree = $AnimationTree
var isDead: bool = false

#Tiro
@onready var barrel = $Canon/RayCast3D
@onready var audio_player: AudioStreamPlayer3D = $AudioStreamPlayer3D
@export var shootSound = preload("res://Assets/SFX/inimigo/Laser inimigo.wav")
@export var deathSound = preload("res://Assets/SFX/Prota/porrada foda.wav")
var bullet = load("res://Scenes/EnemyBullet.tscn")
var instance
var canShoot: bool = true

func _ready():
	player = get_tree().get_first_node_in_group("player")
	state_machine = anim_tree.get("parameters/playback")

func _process(_delta: float) -> void:
	velocity = Vector3.ZERO
	
	#Death
	if enemyHealth.isDead:
		if not isDead:
			die()
		return

	if player == null:
		player = get_tree().get_first_node_in_group("player")
		if player == null:
			return

	var inRange 	= _target_in_range()

	match state_machine.get_current_node():
		"Idle":
			if inFovArea and not chasing:
				_check_fov()
			anim_tree.set("parameters/conditions/idle", not isOnLOS)
			anim_tree.set("parameters/conditions/run", isOnLOS and not inRange)
			anim_tree.set("parameters/conditions/attack", isOnLOS and inRange)
		"Run":
			nav_agent.set_target_position(player.global_transform.origin)
			var next_nav_point = nav_agent.get_next_path_position()
			velocity = (next_nav_point - global_transform.origin).normalized() * SPEED
			var look_target = Vector3(next_nav_point.x + velocity.x, global_position.y, next_nav_point.z + velocity.z)
			if global_position.distance_squared_to(look_target) > 0.001:
				look_at(look_target, Vector3.UP)
			
			anim_tree.set("parameters/conditions/idle", not isOnLOS)
			anim_tree.set("parameters/conditions/run", isOnLOS and not inRange)
			anim_tree.set("parameters/conditions/attack", isOnLOS and inRange)
			move_and_slide()
		"Attack":
			var look_target = Vector3(player.global_position.x, global_position.y, player.global_position.z)
			if global_position.distance_squared_to(look_target) > 0.001:
				look_at(look_target, Vector3.UP)
			await get_tree().create_timer(1).timeout
				
			anim_tree.set("parameters/conditions/idle", not isOnLOS)
			anim_tree.set("parameters/conditions/run", isOnLOS and not inRange)
			anim_tree.set("parameters/conditions/attack", isOnLOS and inRange)
			_shoot()
		"playing dead", "Death":
			pass

func _target_in_range() -> bool:
	return global_position.distance_to(player.global_position) < ATTACK_RANGE

func _check_fov() -> void:
	if player == null:
		return
	var direction = global_position.direction_to(player.global_position)
	var facing = global_transform.basis.tdotz(direction)
	const fov = cos(deg_to_rad(110))
	if facing < fov:
		isOnLOS = true
		chasing = true
	else:
		isOnLOS = false

func _on_enemy_area_body_entered(body: Node3D) -> void:
	if body == player:
		inFovArea = true
		_check_fov()

func _on_enemy_area_body_exited(body: Node3D) -> void:
	if body == player:
		inFovArea = false

func _on_chase_area_body_exited(body: Node3D) -> void:
	if not is_inside_tree() or not chaseTimer.is_inside_tree():
		return
	if body == player and chasing:
		print("OutOfReach")
		chaseTimer.start(chaseTime)

func _on_chase_area_body_entered(body: Node3D) -> void:
	if body == player and chasing:
		print("NotOutOfReach")
		chaseTimer.stop()

func _on_timer_timeout() -> void:
	anim_tree.set("parameters/conditions/idle", true)
	anim_tree.set("parameters/conditions/run", false)
	anim_tree.set("parameters/conditions/attack", false)
	print("Chase Ended")
	chasing = false
	isOnLOS = false

func _shoot():
	if canShoot:
			canShoot = false
			instance = bullet.instantiate()
			get_tree().current_scene.add_child(instance)
			
			if audio_player:
				audio_player.stream = shootSound
				audio_player.play()
				
			instance.global_transform = barrel.global_transform
			await get_tree().create_timer(1).timeout
			if is_inside_tree():
				canShoot = true

func die() -> void:
	isDead = true
	if collider is CollisionShape3D:
		collider.set_deferred("disabled", true)
	hitBox.set_deferred("monitorable", false)
	$HurtBox.set_deferred("monitoring", false)
	set_process(false)
	anim_tree.set("parameters/conditions/die", true)
	if audio_player and deathSound:
		audio_player.stream = deathSound
		audio_player.play()
	if audio_player and audio_player.playing:
		await audio_player.finished
	anim_tree.active = false
	$corpo.reparent(get_parent(), true)
	queue_free()
