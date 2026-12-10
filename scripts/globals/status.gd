extends Node

signal player_reseted

# Settings
var max_health: int = 3
var invincibility_time: float = 3.0

# Nodes
var current_scene: Node3D
var player: Player
var health_label: Label

# Runtime vars
var free_fall: bool = false
var last_height: float = 0.0
var health: int = 1
var invincibility_delta: float = 0.0

func _ready() -> void:
	health_label = get_tree().current_scene.get_node("CanvasLayer/Control/Panel/Label")
	
	health = max_health
	update_hitpoint_ui()
	current_scene = get_tree().current_scene
	player = current_scene.get_node("Player")

func _physics_process(delta: float) -> void:
	invincibility_delta = max(invincibility_delta - delta, 0.0)
	if player.is_on_floor():
		free_fall = false
		last_height = player.position.y
	elif player.position.y < last_height - 40.0 and not free_fall:
		reset_player()

func damage(n : int = 1) -> void:
	if invincibility_delta > 0.0: return
	invincibility_delta += invincibility_time
	
	health = max(health - n, 0)
	update_hitpoint_ui()
	if health == 0:
		reset_player()
	
	player.get_node("HurtSound").play()

func heal(n: int = 1) -> void:
	health = mini(health + n, max_health)
	update_hitpoint_ui()

func reset_player() -> void:
	health = max_health
	update_hitpoint_ui()
	player.position = GameManager._current_level.position
	player.velocity = Vector3.ZERO
	
	player_reseted.emit()

# UI ########################################
func update_hitpoint_ui() -> void:
	health_label.text = str(health)
