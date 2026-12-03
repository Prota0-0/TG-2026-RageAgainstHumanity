extends Node3D

@export var speed: float = 80.0
@export var impact_cleanup_delay: float = 1.0

@onready var mesh: Node3D = $MeshInstance3D
@onready var rayCast: RayCast3D = $RayCast3D
@onready var hitBox: Area3D = $HitBox
@onready var particles: GPUParticles3D = $GPUParticles3D

var hasHit: bool = false


func _ready() -> void:
	particles.emitting = false
	rayCast.enabled = true


func _physics_process(delta: float) -> void:
	if hasHit:
		return

	var step: float = speed * delta
	rayCast.target_position = Vector3(0.0, 0.0, -(step + 0.25))
	rayCast.force_raycast_update()

	if rayCast.is_colliding():
		# Move to exact impact point so visuals/particles sit cleanly on the wall
		print(rayCast.get_collider())
		global_position = rayCast.get_collision_point()
		handleImpact(rayCast.get_collision_normal())
		return

	global_position += -global_transform.basis.z * step


func handleImpact(normal: Vector3) -> void:
	hasHit = true
	mesh.visible = false

	if hitBox and rayCast.get_collider() is not HitBox:
		hitBox.set_deferred("monitoring", false)
		hitBox.set_deferred("monitorable", false)

	if particles:
		# Orient particles outward along the surface normal if needed
		if normal.length_squared() > 0.001:
			particles.look_at(global_position + normal, Vector3.UP)
		particles.emitting = true

	await get_tree().create_timer(impact_cleanup_delay).timeout
	queue_free()


func _on_timer_timeout() -> void:
	if not hasHit:
		queue_free()
