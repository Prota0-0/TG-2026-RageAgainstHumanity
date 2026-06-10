extends CharacterBody3D

#Sinal pra avisar a UI de dash
signal dashing(dashing: bool, cooldown: float)

@export_category("Controle")
@export var sensibilidade : float = 0.25
@export var agachado_visao : float = 0.5
#Condicionais
var parado : bool
var andando : bool
var correndo : bool
var agachado : bool
var deslizando : bool
var pulando : bool

@export_category("Velocidades")
var velocidade : float = 0
@export var andando_velocidade : float = 5.0
@export var correndo_velocidade : float = 8.0
@export var agachado_velocidade : float = 3.0
@export var velocidade_deslizar : float = 13.0
@export var pulo_velocidade : float = 4.5
@export var lerp_velocidade : float = 7.0
@export var pulo_parede : int = 3

@export_category("Dashes")
var tempo_deslizar_max : float = 1
var vector_deslizar : Vector2 = Vector2.ZERO
var tempo_deslizar : float = 0

#FOV Variaveis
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

#Variáveis Tiro/Soco
@onready var gun_animTree = $head/Camera3D/Arm2/GunAnimTree
@onready var gun_barrel = $head/Camera3D/Arm2/GunBarrel
@onready var attack_spawn = $head/Camera3D/Arm2/AttackSpawn

var canAttack: bool = true
var canShoot: bool = true
var bullet = load("res://Scenes/PlayerBullet.tscn")
var attackHitbox = load("res://Scenes/attack_hitbox.tscn")
var instance

#Unhandled_input é chamado após o _input, dando prioridade para as ações de input como a da hud
func _unhandled_input(event: InputEvent) -> void:
	#Ao encontrar o movimento do mouse rotaciona a cabeça na direção do mouse baseado na sensibilidade. Tambem limita o Eixo X de movimentação
	if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED && event is InputEventMouseMotion:
		rotate_y(deg_to_rad(-event.relative.x) * sensibilidade)
		head.rotate_x(deg_to_rad(-event.relative.y) * sensibilidade)
		head.rotation.x = clamp(head.rotation.x, deg_to_rad(-85), deg_to_rad(85))
	if event.is_action_pressed("pause"):
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

#Physics_process para poder usar o delta e contar
func _physics_process(delta: float) -> void:
	# Recebe os botões de movimento
	var input_dir = Input.get_vector("left", "right", "up", "down")
	
	#Define as velocidade de corrida e agachado
	if Input.is_action_pressed("crouch") || deslizando:
		velocidade = agachado_velocidade
		head.position.y = lerp(head.position.y, posicao_cabeca - agachado_visao, delta * lerp_velocidade)
		colisao_agachado.disabled = false
		colisao_de_pe.disabled = true
		#logica de deslizar
		if correndo && input_dir != Vector2.ZERO:
			deslizando = true
			tempo_deslizar = tempo_deslizar_max
			vector_deslizar = input_dir
		#indicando condicionais de acoes
		parado = false
		correndo = false
		andando = false
		agachado = true
	#Verifica se tem algo acima para poder sair do agachado
	elif !verificar_teto.is_colliding():
		colisao_agachado.disabled = true
		colisao_de_pe.disabled = false
		head.position.y = lerp(head.position.y, posicao_cabeca, delta * lerp_velocidade)
		if Input.is_action_pressed("sprint"):
			velocidade = correndo_velocidade
			parado = false
			correndo = true
			andando = false
			agachado = false
		elif input_dir:
			velocidade = andando_velocidade
			parado = false
			correndo = false
			andando = true
			agachado = false
		else:
			parado = true
			correndo = false
			andando = false
			agachado = false
			
	#Contador pro deslizar
	if deslizando:
		tempo_deslizar -= delta
		camera.rotation.z = lerp(camera.rotation.z, -deg_to_rad(7.0), delta * lerp_velocidade)
		if velocity.length() <= andando_velocidade:
			deslizando = false
	else:
		camera.rotation.z = lerp(camera.rotation.z, 0.0, delta * lerp_velocidade)
	
	# Se não estiver no chão adiciona velocidade para baixo relativo a gravidade
	if not is_on_floor():
		velocity += get_gravity() * delta
	else:
		pulando = false

	# Cuida do pulo
	if Input.is_action_just_pressed("jump") && is_on_floor():
		velocity.y = pulo_velocidade
		deslizando = false
		pulando = true
	# Cuida do pulo na parede
	if Input.is_action_just_pressed("jump") && is_on_wall_only():
		var normal_colisao : Vector3 = get_last_slide_collision().get_normal()
		velocity.y = pulo_velocidade
		velocity += normal_colisao * pulo_parede
		
	# Troca o Get_Vector de Vector2 para Vector3 e faz seguir a visao da cabeca do jogador
	var direcao = (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if deslizando:
		direcao = (transform.basis * Vector3(vector_deslizar.x, 0, vector_deslizar.y)).normalized()
	if direcao:
		if deslizando:
			velocity.x = direcao.x * (tempo_deslizar + 0.1) * velocidade_deslizar
			velocity.z = direcao.z * (tempo_deslizar + 0.1) * velocidade_deslizar
		elif is_on_floor():
			velocity.x = direcao.x * velocidade
			velocity.z = direcao.z * velocidade
		else:
			velocity.x = lerp(velocity.x, direcao.x * velocidade, delta * 3.0)
			velocity.z = lerp(velocity.z, direcao.z * velocidade, delta * 3.0)
	# Se for zero transforma a velocidade lentamente em zero
	else:
		velocity.x = lerp(velocity.x, direcao.x * velocidade, delta * lerp_velocidade)
		velocity.z = lerp(velocity.z, direcao.z * velocidade, delta * lerp_velocidade)
	

	# Aumenta o Fov enquanto corre
	var velocity_clamped = clamp(velocity.length(), 0.5, velocidade * 2)
	var target_fov = base_fov + maximo_fov * velocity_clamped
	camera.fov = lerp(camera.fov, target_fov, delta * 8.0)
	
	#DashInput
	if Input.is_action_just_pressed("dash") && canDash && direcao:
		_do_dash()
	
	#Roda o dash
	if doDash:
		if correndo:
			velocity = direcao * correndo_velocidade * dashForce
		else:
			velocity = direcao * andando_velocidade * dashForce
		velocity.y = 0
	
	#Tiro
	if Input.is_action_just_pressed("Shoot") && canShoot:
		gun_animTree.set("parameters/conditions/shoot", true)
		instance = bullet.instantiate()
		instance.position = gun_barrel.global_position
		instance.transform.basis = gun_barrel.global_transform.basis
		get_parent().add_child(instance)
		canShoot = false
		await get_tree().create_timer(3).timeout
		canShoot = true
	
	if Input.is_action_just_pressed("Attack") && canAttack:
		gun_animTree.set("parameters/conditions/attack", true)
		canAttack = false
		instance = attackHitbox.instantiate()
		instance.position = attack_spawn.global_position
		instance.transform.basis = attack_spawn.global_transform.basis
		get_parent().add_child(instance)
		await get_tree().create_timer(0.75).timeout
		canAttack = true
		pass
	
	move_and_slide()
	
	
func _on_animation_finished():
	gun_animTree.set("parameters/conditions/attack", false)
	gun_animTree.set("parameters/conditions/shoot", false)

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
