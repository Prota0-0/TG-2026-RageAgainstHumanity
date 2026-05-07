extends CharacterBody3D
#https://youtu.be/A3HLeyaBCq4?si=o71uzM7SJ_aY8HDR
signal dashing(dashing: bool, cooldown: float)
@export_category("Controle")
@export var sensibilidade : float = 0.25
var mover_camera : bool = true

#Condicionais
var correndo : bool

#Variavais de velocidade
@export_category("Velocidades")
var speed
@export var velocidade_andando : float = 5
@export var velocidade_correndo : float = 20
@export var velocidade_pulo : float = 4.5
@export var pulo_parede : int = 3

#FOV Variaveiswasdw
@export_category("FOV")
@export var BASE_FOV : int = 75
@export var FOV_CHANGE  : float = 1.5

#Variáveis do Dash
@export_category("Dash")
@export var dashForce: int = 20
@export var dashCooldown: int = 1
var canDash: bool = true
var doDash: bool = false

#Seta a variavel para para o calculo da camera
@onready var camera: Camera3D = $head/Camera3D
@onready var head: Node3D = $head

#Unhandled_input é chamado após o _input, dando prioridade para as ações de input como a da hud
func _unhandled_input(event: InputEvent) -> void:
	#Ao encontrar o movimento do mouse rotaciona a cabeça na direção do mouse baseado na sensibilidade. Tambem limita o Eixo X de movimentação
	if mover_camera and event is InputEventMouseMotion:
		rotate_y(deg_to_rad(-event.relative.x) * sensibilidade)
		head.rotate_x(deg_to_rad(-event.relative.y) * sensibilidade)
		head.rotation.x = clamp(head.rotation.x, deg_to_rad(-85), deg_to_rad(85))

	#Reinicia o jogo
	if Input.is_action_just_pressed("restart"):
		get_tree().reload_current_scene()

#Physics_process para poder usar o delta e contar
func _physics_process(delta: float) -> void:
	# Se não estiver no chão adiciona velocidade para baixo relativo a gravidade
	if not is_on_floor():
		velocity += get_gravity() * delta

	# Cuida do pulo
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = velocidade_pulo
	# Cuida do pulo na parede
	if Input.is_action_just_pressed("jump") and is_on_wall():
		velocity.y = velocidade_pulo
		velocity.x = get_wall_normal().x * speed * pulo_parede
		velocity.z = get_wall_normal().z * speed * pulo_parede
		
	#Define as velocidade de corrida
	if Input.is_action_pressed("sprint"):
		speed = velocidade_correndo
		correndo = true
	else:
		speed = velocidade_andando
		correndo = false
	
	# Recebe os botões de movimento
	var input_dir = Input.get_vector("left", "right", "up", "down")
	# Troca o Get_Vector de Vector2 para Vector3 e faz seguir a visao da cabeca do jogador
	var direction = (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if is_on_floor():
		if direction:
			velocity.x = direction.x * speed
			velocity.z = direction.z * speed
		#Se for zero transforma a velocidade lentamente em zero
		else:
			velocity.x = lerp(velocity.x, direction.x * speed, delta * 7.0)
			velocity.z = lerp(velocity.z, direction.z * speed, delta * 7.0)
	else:
		velocity.x = lerp(velocity.x, direction.x * speed, delta * 7.0)
		velocity.z = lerp(velocity.z, direction.z * speed, delta * 7.0)
	# FOV
	var velocity_clamped = clamp(velocity.length(), 0.5, speed * 2)
	var target_fov = BASE_FOV + FOV_CHANGE * velocity_clamped
	camera.fov = lerp(camera.fov, target_fov, delta * 8.0)
	
	#DashInput
	if Input.is_action_just_pressed("dash") and canDash and direction:
		_do_dash()
	
	# Dash
	if doDash:
		if correndo:
			velocity = direction * velocidade_correndo * dashForce
		else:
			velocity = direction * velocidade_andando * dashForce
		velocity.y = 0
	
	move_and_slide()

#Timer do Dash
func _do_dash() -> void:
	canDash = false
	doDash = true
	
	dashing.emit(doDash, dashCooldown)
	#Quanto tempo dura o Dash
	var dashDuration = 0.2
	await get_tree().create_timer(dashDuration).timeout
	doDash = false
	
	dashing.emit(doDash, dashCooldown)
	await get_tree().create_timer(dashCooldown).timeout
	canDash = true
