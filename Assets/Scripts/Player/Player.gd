extends CharacterBody3D

# Sinal pra avisar a UI de dash
signal dashing(dashing: bool, cooldown: float)

@export_category("Audio")
@export var stepInterval : float = 2.0 # Distance traveled between steps
@export var normalVolumeDb : float = 0.0
@export var crouchVolumeDb : float = -8.0
var stepDistance : float = 0.0
@onready var footStepPlayer: AudioStreamPlayer = $footSteps

@export_category("Controle")
@export var mouseSens : float = 0.25
@export var crounchinDepth : float = 0.5

# Condicionais de estado
var idle : bool
var walking : bool
var sprinting : bool
var crouching : bool
var sliding : bool
var jumping : bool

@export_category("Jump")
@export var jumpingOnWallSpeed : float = 9.0
@export var wallJumpUpSpeed : float = 5.5
@export var wallSlideGravity : float = 2.0
@export var maxSameWallJumps : int = 3
@export var wallDetectDistance : float = 0.25
var lastWallNormal : Vector3 = Vector3.ZERO
var sameWallJumpCount : int = 0

@export_category("speeds")
var speed : float = 0.0
@export var walkingSpeed : float = 5.0
@export var sprintingSpeed : float = 8.0
@export var crouchingSpeed : float = 3.0
@export var slideSpeed : float = 13.0
@export var jumpingSpeed : float = 4.5
@export var lerpSpeed : float = 7.0

@export_category("Slide")
var slideTimerMax : float = 1.0
var slideVector : Vector3 = Vector3.ZERO
var slideTimer : float = 0.0

@export_category("FOV")
@export var baseFov : float = 75.0
@export var maxFov : float = 1.5

@export_category("Dash")
@export var dashForce : int = 3
@export var dashCooldown : int = 1
var canDash : bool = true
var doDash : bool = false
var dashDirection : Vector3 = Vector3.ZERO

# Referencias de Nos
@onready var camera: Camera3D = $head/Camera3D
@onready var head: Node3D = $head
@onready var standingCollision: CollisionShape3D = $standingCollision
@onready var crounchingCollision: CollisionShape3D = $crounchingCollision
@onready var cellingCheck: RayCast3D = $cellingCheck
@onready var headPosition : float = head.position.y

# Referencias de Tiro/Soco
@onready var gunAnimTree = $head/Camera3D/Arm2/GunAnimTree
@onready var gunBarrel = $head/Camera3D/Arm2/GunBarrel
@onready var attackSpawn = $head/Camera3D/Arm2/AttackSpawn

var canAttack : bool = true
var canShoot : bool = true
const BULLET_SCENE = preload("res://Scenes/PlayerBullet.tscn")
const ATTACK_HITBOX_SCENE = preload("res://Scenes/attack_hitbox.tscn")


func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func _unhandled_input(event: InputEvent) -> void:
	if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED and event is InputEventMouseMotion:
		rotate_y(deg_to_rad(-event.relative.x) * mouseSens)
		head.rotate_x(deg_to_rad(-event.relative.y) * mouseSens)
		head.rotation.x = clamp(head.rotation.x, deg_to_rad(-85), deg_to_rad(85))
		
	if event.is_action_pressed("pause"):
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	elif event is InputEventMouseButton and event.pressed and Input.get_mouse_mode() == Input.MOUSE_MODE_VISIBLE:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func _physics_process(delta: float) -> void:
	var input_dir : Vector2 = Input.get_vector("left", "right", "up", "down").normalized()
	
	_handle_stance_and_slide(input_dir, delta)
	
	var direction : Vector3 = _get_movement_direction(input_dir)
	var wall_normal : Vector3 = _get_nearby_wall_normal()
	var near_wall : bool = not is_on_floor() and wall_normal != Vector3.ZERO
	
	_handle_gravity_and_wall_slide(direction, wall_normal, near_wall, delta)
	_handle_horizontal_movement(direction, delta)
	_handle_jump_and_wall_jump(wall_normal, near_wall)
	_handle_dash(direction)
	_handle_combat()
	_update_camera_effects(delta)
	
	move_and_slide()
	_handle_footsteps(delta)


# ==============================================================================
# ESTADOS DE MOVIMENTO (CROUCH, SPRINT, SLIDE)
# ==============================================================================
func _handle_stance_and_slide(input_dir: Vector2, delta: float) -> void:
	if Input.is_action_pressed("crouch") or sliding:
		speed = crouchingSpeed
		head.position.y = lerp(head.position.y, headPosition - crounchinDepth, delta * lerpSpeed)
		crounchingCollision.disabled = false
		standingCollision.disabled = true
		
		# Inicia o slide salvando a direcao global para nao curvar com a camera
		if sprinting and input_dir != Vector2.ZERO and not sliding:
			sliding = true
			slideTimer = slideTimerMax
			slideVector = (global_transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
			
		idle = false
		sprinting = false
		walking = false
		crouching = true
		
	elif not cellingCheck.is_colliding():
		crounchingCollision.disabled = true
		standingCollision.disabled = false
		head.position.y = lerp(head.position.y, headPosition, delta * lerpSpeed)
		
		if Input.is_action_pressed("sprint") and input_dir != Vector2.ZERO:
			speed = sprintingSpeed
			idle = false
			sprinting = true
			walking = false
			crouching = false
		elif input_dir != Vector2.ZERO:
			speed = walkingSpeed
			idle = false
			sprinting = false
			walking = true
			crouching = false
		else:
			idle = true
			sprinting = false
			walking = false
			crouching = false

	# Atualiza o timer do slide usando apenas a velocidade horizontal
	if sliding:
		slideTimer -= delta
		var horizontal_speed : float = Vector2(velocity.x, velocity.z).length()
		if slideTimer <= 0.0 or horizontal_speed <= walkingSpeed:
			sliding = false


func _get_movement_direction(input_dir: Vector2) -> Vector3:
	if sliding:
		return slideVector
	return (global_transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()


func _handle_horizontal_movement(direction: Vector3, delta: float) -> void:
	if direction:
		if sliding:
			velocity.x = direction.x * (slideTimer + 0.1) * slideSpeed
			velocity.z = direction.z * (slideTimer + 0.1) * slideSpeed
		elif is_on_floor():
			velocity.x = direction.x * speed
			velocity.z = direction.z * speed
			
		else:
			velocity.x = lerp(velocity.x, direction.x * speed, delta * 3.0)
			velocity.z = lerp(velocity.z, direction.z * speed, delta * 3.0)
	else:
		var current_lerp : float = lerpSpeed if is_on_floor() else 1.5
		velocity.x = lerp(velocity.x, 0.0, delta * current_lerp)
		velocity.z = lerp(velocity.z, 0.0, delta * current_lerp)


# ==============================================================================
# GRAVIDADE, PULO E WALL JUMP (ESTILO ULTRAKILL)
# ==============================================================================
func _handle_gravity_and_wall_slide(direction: Vector3, wall_normal: Vector3, near_wall: bool, delta: float) -> void:
	# Se aproximar de uma parede diferente, reseta o limite de 3 pulos imediatamente
	if near_wall and (lastWallNormal == Vector3.ZERO or wall_normal.dot(lastWallNormal) < 0.8):
		sameWallJumpCount = 0
		lastWallNormal = wall_normal

	var pressing_into_wall : bool = near_wall and direction.dot(wall_normal) < -0.2

	if not is_on_floor():
		if pressing_into_wall and velocity.y < 0.0 and sameWallJumpCount < maxSameWallJumps:
			velocity.y = lerp(velocity.y, -wallSlideGravity, delta * lerpSpeed)
		else:
			velocity += get_gravity() * delta
	else:
		jumping = false
		sameWallJumpCount = 0
		lastWallNormal = Vector3.ZERO


func _handle_jump_and_wall_jump(wall_normal: Vector3, near_wall: bool) -> void:
	if not Input.is_action_just_pressed("jump"):
		return

	if is_on_floor():
		velocity.y = jumpingSpeed
		sliding = false
		jumping = true
	elif near_wall and sameWallJumpCount < maxSameWallJumps:
		sameWallJumpCount += 1
		jumping = true
		sliding = false
		
		var look_dir : Vector3 = -head.global_transform.basis.z
		look_dir.y = 0.0
		var jump_dir : Vector3 = (wall_normal + look_dir.normalized() * 0.5).normalized()
		
		velocity.x = jump_dir.x * jumpingOnWallSpeed
		velocity.z = jump_dir.z * jumpingOnWallSpeed
		velocity.y = wallJumpUpSpeed


func _get_nearby_wall_normal() -> Vector3:
	if is_on_wall():
		return get_wall_normal()
	
	var check_dirs : Array[Vector3] = [
		global_transform.basis.x,
		-global_transform.basis.x,
		global_transform.basis.z,
		-global_transform.basis.z
	]
	
	for dir in check_dirs:
		var collision : KinematicCollision3D = move_and_collide(dir * wallDetectDistance, true)
		if collision and abs(collision.get_normal().y) < 0.3:
			return collision.get_normal()
			
	return Vector3.ZERO


# ==============================================================================
# DASH
# ==============================================================================
func _handle_dash(direction: Vector3) -> void:
	if Input.is_action_just_pressed("dash") and canDash and direction != Vector3.ZERO:
		_do_dash(direction)
	
	if doDash:
		velocity = dashDirection * sprintingSpeed * dashForce
		velocity.y = 0.0


func _do_dash(dir: Vector3) -> void:
	canDash = false
	doDash = true
	dashDirection = dir.normalized()
	sliding = false
	
	dashing.emit(doDash, dashCooldown)
	var dash_duration : float = 0.2
	await get_tree().create_timer(dash_duration).timeout
	doDash = false
	
	dashing.emit(doDash, dashCooldown)
	await get_tree().create_timer(dashCooldown).timeout
	canDash = true


# ==============================================================================
# COMBATE (TIRO E ATAQUE CORPO A CORPO)
# ==============================================================================
var attacking : bool
var shooting : bool
func _handle_combat() -> void:
	if Input.is_action_just_pressed("Shoot") and canShoot:
		_shoot()
	
	if Input.is_action_just_pressed("Attack") and canAttack:
		_attack()


func _shoot() -> void:
	if attacking == false:
		canShoot = false
		shooting = true
		gunAnimTree.set("parameters/conditions/shoot", true)
		
		var bullet_instance = BULLET_SCENE.instantiate()
		get_parent().add_child(bullet_instance)
		bullet_instance.global_transform = gunBarrel.global_transform
		
		await get_tree().create_timer(1.5).timeout
		canShoot = true
		shooting = false
	else:
		return	


func _attack() -> void:
	
	if shooting == false:
		canAttack = false
		attacking = true
		gunAnimTree.set("parameters/conditions/attack", true)
		
		var attack_instance = ATTACK_HITBOX_SCENE.instantiate()
		get_parent().add_child(attack_instance)
		attack_instance.global_transform = attackSpawn.global_transform
		await get_tree().create_timer(0.5).timeout
		canAttack = true
		attacking = false
	else:
		return	


func _on_animation_finished() -> void:
	gunAnimTree.set("parameters/conditions/attack", false)
	gunAnimTree.set("parameters/conditions/shoot", false)


# ==============================================================================
# EFEITOS DE CAMERA (TILT E FOV)
# ==============================================================================
func _update_camera_effects(delta: float) -> void:
	# Tilt da camera durante o slide
	if sliding:
		camera.rotation.z = lerp(camera.rotation.z, -deg_to_rad(7.0), delta * lerpSpeed)
	else:
		camera.rotation.z = lerp(camera.rotation.z, 0.0, delta * lerpSpeed)

	# FOV dinamico baseado na velocidade
	var velocity_clamped : float = clamp(velocity.length(), 0.5, speed * 2.0)
	var target_fov : float = baseFov + maxFov * velocity_clamped
	camera.fov = lerp(camera.fov, target_fov, delta * 8.0)
	
# ==============================================================================
# AUDIO (PASSOS)
# ==============================================================================
func _handle_footsteps(delta: float) -> void:
	var horizontal_speed : float = Vector2(get_real_velocity().x, get_real_velocity().z).length()
	var should_play : bool = is_on_floor() and not jumping and not sliding and not doDash and horizontal_speed >= 0.5

	if should_play:
		footStepPlayer.volume_db = crouchVolumeDb if crouching else normalVolumeDb
		footStepPlayer.pitch_scale = 1.3 if sprinting else (0.75 if crouching else 1.0)
		if not footStepPlayer.playing:
			footStepPlayer.play()
	elif footStepPlayer.playing:
		footStepPlayer.stop()
