class_name Enemy
extends Node3D

# Nodes
@onready var sprite_3d: Sprite3D = $Sprite3D

# Runtime vars
var current_scene: Node3D
var player: Player
var is_on_right: bool = false

func _ready() -> void:
	current_scene = get_tree().current_scene
	player = current_scene.get_node("Player")

var cc: float = 0.0
func _process(delta: float) -> void:
	# Temporary Phase Changer
	cc += delta
	var ct: int = int(floor(cc)) % 10
	
	if ct < 5: is_on_right = true
	else: is_on_right = false
	
	update_position(delta)
	_extended_process(delta)

func _extended_process(delta: float) -> void:
	pass

func update_position(delta: float) -> void:
	var x: float = 25.0 if is_on_right else -25.0
	var objective_global_pos = player.position + Vector3(x, 10.0, -50.0)
	global_position = global_position.lerp(objective_global_pos, delta * 2.0)
	#rotation.z = deg_to_rad( lerp(rotation.z, -x + position.x, delta * 10.0) )


func connect_area_3ds(node: Node3D) -> void:
	for v in node.get_children(true):
		if "body_entered" in v:
			v.body_entered.connect(check_hit)

func check_hit(body: Node3D) -> void:
	if body is Player:
		Status.damage(1)
