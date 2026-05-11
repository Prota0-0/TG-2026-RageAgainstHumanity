extends CharacterBody3D

signal dashing(dashing: bool, cooldown: float)

@export_category("Controle")
@export var sensibilidade : float = 0.25
#Condicionais
@export var mover_camera : bool = true
@export var agachado_visao : float = 0.5
var correndo : bool

#Variavais de velocidade
@export_category("Velocidades")
var velocidade
var velocidade_pulando
@export var andando_velocidade : float = 9
@export var correndo_velocidade : float = 12
@export var agachado_velocidade : float = 5
@export var pulo_velocidade : float = 4.5
@export var lerp_velocidade : float = 7.0
@export var pulo_parede : int = 3

#FOV Variaveiswasdw
@export_category("FOV")
@export var base_fov : float = 75
@export var maximo_fov  : float = 1.5

#Variáveis do Dash
@export_category("Dash")
@export var dashForce: int = 3
@export var dashCooldown: int = 1
var canDash: bool = true
var doDash: bool = false

#Seta a variavel para para o calculo da camera
@onready var camera: Camera3D = $head/Camera3D
@onready var head: Node3D = $head
@onready var colisao_de_pe: CollisionShape3D = $colisadoDePe
@onready var colisao_agachado: CollisionShape3D = $colisaoAgachado
@onready var verificar_teto: RayCast3D = $VerificarTeto
@onready var posicao_cabeca = head.position.y

#Unhandled_input é chamado após o _input, dando prioridade para as ações de input como a da hud
func _unhandled_input(event: InputEvent) -> void:
	#Ao encontrar o movimento do mouse rotaciona a cabeça na direção do mouse baseado na sensibilidade. Tambem limita o Eixo X de movimentação
	if mover_camera and event is InputEventMouseMotion:
		rotate_y(deg_to_rad(-event.relative.x) * sensibilidade)
		head.rotate_x(deg_to_rad(-event.relative.y) * sensibilidade)
		head.rotation.x = clamp(head.rotation.x, deg_to_rad(-85), deg_to_rad(85))

#Physics_process para poder usar o delta e contar
func _physics_process(delta: float) -> void:
	
	#Define as velocidade de corrida e agachado
	if Input.is_action_pressed("crouch"):
		velocidade = agachado_velocidade
		head.position.y = lerp(head.position.y, posicao_cabeca - agachado_visao, delta * lerp_velocidade)
		colisao_agachado.disabled = false
		colisao_de_pe.disabled = true
	elif !verificar_teto.is_colliding():
		colisao_agachado.disabled = true
		colisao_de_pe.disabled = false
		head.position.y = lerp(head.position.y, posicao_cabeca, delta * lerp_velocidade)
		if Input.is_action_pressed("sprint"):
			velocidade = correndo_velocidade
			correndo = true
		else:
			velocidade = andando_velocidade
			correndo = false
	
	# Se não estiver no chão adiciona velocidade para baixo relativo a gravidade
	if not is_on_floor():
		velocity += get_gravity() * delta

	# Cuida do pulo
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocidade_pulando = velocity
		velocity.y = pulo_velocidade
	# Cuida do pulo na parede
	if Input.is_action_just_pressed("jump") and is_on_wall_only():
		var normal_colisao = get_last_slide_collision().get_normal()
		if velocidade_pulando.x == 0 and velocidade_pulando.z == 0:
			velocidade_pulando = -normal_colisao * velocidade
		
		velocity = velocidade_pulando.bounce(normal_colisao)
		velocity.y = pulo_velocidade
		
		velocidade_pulando = velocity
		
	
	# Recebe os botões de movimento
	var input_dir = Input.get_vector("left", "right", "up", "down")
	# Troca o Get_Vector de Vector2 para Vector3 e faz seguir a visao da cabeca do jogador
	var direcao = (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if direcao:
		velocity.x = direcao.x * velocidade
		velocity.z = direcao.z * velocidade
	#Se for zero transforma a velocidade lentamente em zero
	else:
		velocity.x = lerp(velocity.x, direcao.x * velocidade, delta * lerp_velocidade)
		velocity.z = lerp(velocity.z, direcao.z * velocidade, delta * lerp_velocidade)
	

	# Aumenta o Fov enquanto corre
	var velocity_clamped = clamp(velocity.length(), 0.5, velocidade * 2)
	var target_fov = base_fov + maximo_fov * velocity_clamped
	camera.fov = lerp(camera.fov, target_fov, delta * 8.0)
	
	#DashInput
	if Input.is_action_just_pressed("dash") and canDash and direcao:
		_do_dash()
	
	#Roda o dash
	if doDash:
		if correndo:
			velocity = direcao * correndo_velocidade * dashForce
		else:
			velocity = direcao * andando_velocidade * dashForce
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
