class_name HurtBox
extends Area3D


signal received_damage(damage: int)

@export var health: Health

func _ready():
	connect("area_entered", _on_area_entered)

func _on_area_entered(area: Area3D) -> void:
	if area is HitBox:
		health.health -= area.damage
		received_damage.emit(area.damage)
