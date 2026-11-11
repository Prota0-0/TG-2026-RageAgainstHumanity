class_name Health
extends Node

signal max_health_changed(diff: int)
signal health_changed(diff: int)
signal health_depleted

@export var max_health: int = 1: set = set_max_health, get = get_max_health
@export var invulnerability: bool = false: set = set_invulnerability, get = get_invulnerabilty
@export var ifBoss: bool = false
@export_file("*.tscn") var boss_defeat_scene: String

var isDead: bool = false
var invulnerabilty_timer: Timer = null

@onready var health: int = max_health: set = set_health, get = get_health

func set_max_health(value: int):
	var clamped_value = 1 if value <= 0 else value
	
	if not clamped_value == max_health:
		var difference = clamped_value - max_health
		max_health = value
		max_health_changed.emit(difference)
		
		if health > max_health:
			health = max_health

func get_max_health() -> int:
	return max_health

func set_invulnerability(_value: bool):
	pass

func get_invulnerabilty() -> bool:
	return invulnerability

func set_speedrary_invulnerability(time: float):
	if invulnerabilty_timer == null:
		invulnerabilty_timer = Timer.new()
		invulnerabilty_timer.one_shot = true
		add_child(invulnerabilty_timer)
	
	if invulnerabilty_timer.timeout.is_connected(set_invulnerability):
		invulnerabilty_timer.timeout.disconnect(set_invulnerability)
	
	invulnerabilty_timer.set_wait_time(time)
	invulnerabilty_timer.timeout.connect(set_invulnerability.bind(false))
	invulnerability = true
	invulnerabilty_timer.start()

func set_health(value: int):
	var clamped_value = clampi(value, 0, max_health)
	
	if clamped_value < health and invulnerability:
		return
	
	if clamped_value != health:
		var difference = clamped_value - health
		health = value
		health_changed.emit(difference)
		
		if health <= 0:
			health_depleted.emit()
			isDead = true
			
			if ifBoss and boss_defeat_scene != "":
				SceneTransition.change_scene(boss_defeat_scene, 1)
	print(health)

func get_health() -> int:
	return health
