extends CharacterBody3D
#https://youtu.be/A3HLeyaBCq4?si=o71uzM7SJ_aY8HDR

#Variavais de velocidade
var speed
@export_category("Controle")
var mover_camera : bool = true
@export var pulo_parede : int = 3

@export_category("Velocidades")
@export var velocidade_andando : float = 5
@export var velocidade_correndo : float = 20
@export var velocidade_pulo : float = 4.5
@export var sensibilidade : float = 0.004

#FOV Variaveis
@export_category("FOV")
@export var BASE_FOV : int = 75
@export var FOV_CHANGE  : float = 1.5

#Seta a variavel para para o calculo da camera
@onready var camera: Camera3D = $head/Camera3D
@onready var head: Node3D = $head

#Variáveis do Dash
@export_category("Dash")
@export var dashForce = 0
@export var dashCooldown = 0
var canDash = true
var doDash = false


func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _unhandled_input(event: InputEvent) -> void:
	#Segue o mouse se apertar com o botao esquerdo na tela
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
		mover_camera = true
	#Nao segue se apertar esc
	if Input.is_key_pressed(KEY_ESCAPE):
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		mover_camera = false
	
	#Ao encontrar o movimento do mouse rotaciona a cabeça na direção do mouse baseado na sensibilidade. Tambem limita o Eixo X de movimentação
	if mover_camera and event is InputEventMouseMotion:
		rotate_y(-event.relative.x * sensibilidade)
		head.rotate_x(-event.relative.y * sensibilidade)
		head.rotation.x = clamp(head.rotation.x, deg_to_rad(-85), deg_to_rad(85))

	#Reinicia o jogo
	if Input.is_action_just_pressed("restart"):
		get_tree().reload_current_scene()
		
func _process(delta: float) -> void:
	$"../GameCanva(HUD)/Label".text = "Velocidade: " + str(velocity.normalized())

#Physics_process para poder usar o delta e contar
func _physics_process(delta: float) -> void:
	# Se não estiver no chão adiciona velocidade para baixo relativo a gravidade
	if not is_on_floor():
		velocity += get_gravity() * delta
		
	#DashInput
	if Input.is_action_just_pressed("dash") and canDash:
		_do_dash()
		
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
	else:
		speed = velocidade_andando
	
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
	
	# Dash
	if doDash:
		var dashDir = direction
		velocity = dashDir * dashForce * 3
		velocity.y = 0
	
	move_and_slide()

#Timer do Dash
func _do_dash() -> void:
	canDash = false
	doDash = true
	
	#Quanto tempo dura o Dash
	var dashDuration = 0.2
	await get_tree().create_timer(0.2).timeout
	doDash = false
	
	await get_tree().create_timer(dashCooldown).timeout
	canDash = true
	
	pass
