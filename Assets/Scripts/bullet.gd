extends Node3D

var SPEED = 100.0

@onready var mesh = $MeshInstance3D
@onready var rayCast = $RayCast3D
@onready var hitBox = $HitBox
@onready var particles = $GPUParticles3D

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta):
	position += transform.basis * Vector3(0, 0, -SPEED) * delta
	if rayCast.is_colliding():
		mesh.visible = false
		await get_tree().create_timer(1.0).timeout
		queue_free()


func _on_timer_timeout() -> void:
	queue_free()
