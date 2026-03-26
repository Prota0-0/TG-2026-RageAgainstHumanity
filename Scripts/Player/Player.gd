extends CharacterBody3D
#https://youtu.be/A3HLeyaBCq4?si=o71uzM7SJ_aY8HDR

#Variavais de velocidade
var speed
@export var VELOCIDADE_ANDANDO = 5.0
@export var VELOCIDADE_CORRENDO = 20.0
@export var JUMP_VELOCITY = 4.8
@export var SENSITIVITY = 0.004

#FOV Variaveis
@export var BASE_FOV = 75.0
@export var FOV_CHANGE = 1.5

#Define a gravidade do jogo (Por padrão é 9.8)
var gravity = 9.8

#Seta as variaveis para para o calculo da camera
@onready var head = $Head
@onready var camera = $Head/Camera3D

#Pega o mouse ao iniciar o jogo
func _ready():
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

#Ao encontrar o movimento do mouse rotaciona a cabeça na direção do mouse. Tambem limita o Eixo X de movimentação
func _unhandled_input(event):
	if event is InputEventMouseMotion:
		head.rotate_y(-event.relative.x * SENSITIVITY)
		camera.rotate_x(-event.relative.y * SENSITIVITY)
		camera.rotation.x = clamp(camera.rotation.x, deg_to_rad(-40), deg_to_rad(60))

#Physics_process para poder usar o delta e contar
func _physics_process(delta):
	# Se não estiver no chão adiciona velocidade para baixo relativo a gravidade
	if not is_on_floor():
		velocity.y -= gravity * delta
	
	# Cuida do pulo
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = JUMP_VELOCITY
	# Cuida do pulo na parede
	if Input.is_action_just_pressed("jump") and is_on_wall():
		velocity.y = JUMP_VELOCITY
		velocity.x = get_wall_normal().x * speed
		velocity.z = get_wall_normal().z * speed
		
	if Input.is_action_pressed("sprint"):
		speed = VELOCIDADE_CORRENDO
	else:
		speed = VELOCIDADE_ANDANDO

	if Input.is_action_just_pressed("restart"):
		get_tree().reload_current_scene()
	
	# Recebe os botões de movimento e adiciona velocidade e 
	var input_dir = Input.get_vector("left", "right", "up", "down")
	var direction = (head.transform.basis * transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if is_on_floor():
		if direction:
			velocity.x = direction.x * speed
			velocity.z = direction.z * speed
		else:
			velocity.x = lerp(velocity.x, direction.x * speed, delta * 7.0)
			velocity.z = lerp(velocity.z, direction.z * speed, delta * 7.0)
	else:
		velocity.x = lerp(velocity.x, direction.x * speed, delta * 3.0)
		velocity.z = lerp(velocity.z, direction.z * speed, delta * 3.0)
	
	# FOV
	var velocity_clamped = clamp(velocity.length(), 0.5, speed * 2)
	var target_fov = BASE_FOV + FOV_CHANGE * velocity_clamped
	camera.fov = lerp(camera.fov, target_fov, delta * 8.0)
	
	move_and_slide()
