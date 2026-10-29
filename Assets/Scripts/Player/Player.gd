extends CharacterBody3D

#Sinal pra avisar a UI de dash
signal dashing(dashing: bool, cooldown: float)

@export_category("Controle")
@export var mouseSens : float = 0.25
@export var crounchinDepth : float = 0.5
#Condicionais
var idle : bool
var walking : bool
var sprinting : bool
var crouching : bool
var sliding : bool
var jumping : bool

@export_category("Jump")
@export var jumpingOnWallSpeed : float = 9.0 # Increased from 3 for a noticeable push
@export var wallJumpUpSpeed : float = 5.5
@export var wallSlideGravity : float = 2.0
@export var maxSameWallJumps : int = 3
var lastWallNormal : Vector3 = Vector3.ZERO
var sameWallJumpCount : int = 0
var wallSliding : bool = false
var currentWallNormal : Vector3 = Vector3.ZERO

@export_category("speeds")
var speed : float = 0
@export var walkingSpeed : float = 5.0
@export var sprintingSpeed : float = 8.0
@export var crouchingSpeed : float = 3.0
@export var slideSpeed : float = 13.0
@export var jumpingSpeed : float = 4.5
@export var lerpSpeed : float = 7.0

@export_category("Dashes")
var slideTimerMax : float = 1
var slideVector : Vector2 = Vector2.ZERO
var slideTimer : float = 0

#FOV Variaveis
@export_category("FOV")
@export var baseFov : float = 75
@export var maxFov : float = 1.5

#Variáveis do Dash
@export_category("Dash")
@export var dashForce: int = 3
@export var dashCooldown: int = 1
var canDash: bool = true
var doDash: bool = false

#Seta a variavel para para o calculo da camera
@onready var camera: Camera3D = $head/Camera3D
@onready var head: Node3D = $head
@onready var standingCollision: CollisionShape3D = $standingCollision
@onready var crounchingCollision: CollisionShape3D = $crounchingCollision
@onready var cellingCheck: RayCast3D = $cellingCheck
@onready var headPosition = head.position.y

#Variáveis Tiro/Soco
@onready var gunAnimTree = $head/Camera3D/Arm2/GunAnimTree
@onready var gunBarrel = $head/Camera3D/Arm2/GunBarrel
@onready var attackSpawn = $head/Camera3D/Arm2/AttackSpawn

var canAttack: bool = true
var canShoot: bool = true
var bullet = load("res://Scenes/PlayerBullet.tscn")
var attackHitbox = load("res://Scenes/attack_hitbox.tscn")
var instance

#Unhandled_input é chamado após o _input, dando prioridade para as ações de input como a da hud
func _unhandled_input(event: InputEvent) -> void:
	#Ao encontrar o movimento do mouse rotaciona a cabeça na direção do mouse baseado na mouseSens. Tambem limita o Eixo X de movimentação
	if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED && event is InputEventMouseMotion:
		rotate_y(deg_to_rad(-event.relative.x) * mouseSens)
		head.rotate_x(deg_to_rad(-event.relative.y) * mouseSens)
		head.rotation.x = clamp(head.rotation.x, deg_to_rad(-85), deg_to_rad(85))
	if event.is_action_pressed("pause"):
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

#Physics_process para poder usar o delta e contar
func _physics_process(delta: float) -> void:
	# Recebe os botões de movimento
	var input_dir = Input.get_vector("left", "right", "up", "down").normalized()
	
	#Define as speed de corrida e crouching
	if Input.is_action_pressed("crouch") || sliding:
		speed = crouchingSpeed
		head.position.y = lerp(head.position.y, headPosition - crounchinDepth, delta * lerpSpeed)
		crounchingCollision.disabled = false
		standingCollision.disabled = true
		#logica de sliding
		if sprinting && input_dir != Vector2.ZERO:
			sliding = true
			slideTimer = slideTimerMax
			slideVector = input_dir
		#indicando condicionais de acoes
		idle = false
		sprinting = false
		walking = false
		crouching = true
	#Verifica se tem algo acima para poder sair do crouching
	elif !cellingCheck.is_colliding():
		crounchingCollision.disabled = true
		standingCollision.disabled = false
		head.position.y = lerp(head.position.y, headPosition, delta * lerpSpeed)
		if Input.is_action_pressed("sprint"):
			speed = sprintingSpeed
			idle = false
			sprinting = true
			walking = false
			crouching = false
		elif input_dir:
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
			
	#Contador pro sliding
	if sliding:
		slideTimer -= delta
		camera.rotation.z = lerp(camera.rotation.z, -deg_to_rad(7.0), delta * lerpSpeed)
		if velocity.length() <= walkingSpeed:
			sliding = false
	else:
		camera.rotation.z = lerp(camera.rotation.z, 0.0, delta * lerpSpeed)
	
	# Troca o Get_Vector de Vector2 para Vector3 e faz seguir a depth da cabeca do jogador
	var direction = global_transform.basis * Vector3(input_dir.x, 0, input_dir.y)
	if sliding:
		direction = (transform.basis * Vector3(slideVector.x, 0, slideVector.y)).normalized()
		
	# Se não estiver no chão adiciona speed para baixo relativo a gravidade
	if not is_on_floor():
		if is_on_wall_only():
			wallSliding = true
			sliding = false
			currentWallNormal = get_wall_normal()
			# Desliza suavemente na parede mesmo sem apertar teclas
			velocity.y = lerp(velocity.y, -wallSlideGravity, delta * lerpSpeed)
		else:
			wallSliding = false
			velocity += get_gravity() * delta
	else:
		wallSliding = false
		jumping = false
		sameWallJumpCount = 0
		lastWallNormal = Vector3.ZERO

	# Jump normal e Wall Jump
	if Input.is_action_just_pressed("jump"):
		# Cuida do jumping
		if is_on_floor():
			velocity.y = jumpingSpeed
			sliding = false
			jumping = true
		# Cuida do jumping na wall
		elif wallSliding:
			if lastWallNormal == Vector3.ZERO or currentWallNormal.dot(lastWallNormal) < 0.8:
				sameWallJumpCount = 0
				lastWallNormal = currentWallNormal
			
			if sameWallJumpCount < maxSameWallJumps:
				sameWallJumpCount += 1
				wallSliding = false
				jumping = true
				sliding = false
					
				var lookDir = -head.global_transform.basis.z
				lookDir.y = 0.0
				var jumpDir = (currentWallNormal + lookDir.normalized() * 0.5).normalized()
					
				velocity.x = jumpDir.x * jumpingOnWallSpeed
				velocity.z = jumpDir.z * jumpingOnWallSpeed
				velocity.y = wallJumpUpSpeed
				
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
	# Se for zero transforma a speed lentamente em zero
	else:
		var currentLerp = lerpSpeed if is_on_floor() else 1.5
		velocity.x = lerp(velocity.x, direction.x * speed, delta * currentLerp)
		velocity.z = lerp(velocity.z, direction.z * speed, delta * currentLerp)
	

	# Aumenta o Fov enquanto corre
	var velocity_clamped = clamp(velocity.length(), 0.5, speed * 2)
	var target_fov = baseFov + maxFov * velocity_clamped
	camera.fov = lerp(camera.fov, target_fov, delta * 8.0)
	
	#DashInput
	if Input.is_action_just_pressed("dash") && canDash && direction:
		_doDash()
	
	#Roda o dash
	if doDash:
		if sprinting:
			velocity = direction * sprintingSpeed * dashForce
		else:
			velocity = direction * walkingSpeed * dashForce
		velocity.y = 0
	
	#Tiro
	if Input.is_action_just_pressed("Shoot") && canShoot:
		gunAnimTree.set("parameters/conditions/shoot", true)
		instance = bullet.instantiate()
		instance.position = gunBarrel.global_position
		instance.transform.basis = gunBarrel.global_transform.basis
		get_parent().add_child(instance)
		canShoot = false
		await get_tree().create_timer(3).timeout
		canShoot = true
	
	if Input.is_action_just_pressed("Attack") && canAttack:
		gunAnimTree.set("parameters/conditions/attack", true)
		canAttack = false
		instance = attackHitbox.instantiate()
		instance.position = attackSpawn.global_position
		instance.transform.basis = attackSpawn.global_transform.basis
		get_parent().add_child(instance)
		await get_tree().create_timer(0.75).timeout
		canAttack = true
		pass
	
	move_and_slide()
	
	
func _on_animation_finished():
	gunAnimTree.set("parameters/conditions/attack", false)
	gunAnimTree.set("parameters/conditions/shoot", false)

#Timer do Dash
func _doDash() -> void:
	canDash = false
	doDash = true
	
	dashing.emit(doDash, dashCooldown)
	#Quanto time dura o Dash
	var dashDuration = 0.2
	await get_tree().create_timer(dashDuration).timeout
	doDash = false
	
	dashing.emit(doDash, dashCooldown)
	await get_tree().create_timer(dashCooldown).timeout
	canDash = true
