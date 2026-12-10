extends Enemy


# Nodes
@onready var cross: Node3D = $Cross
@onready var pexagon: Node3D = $Pexagon
@onready var aoa: Node3D = $AOA

# Runtime vars
var stamina: float = 0.0
var bullets: Array[Dictionary] = []

func _extended_process(delta: float) -> void:
	stamina -= delta
	if stamina <= 0.0 and abs(position.x) >= 22.0:
		var rindex: int = randi() % 5
		
		if rindex <= 1:
			stamina = 1.5
			attack_on_area()
		elif rindex == 2:
			stamina = 2.7
			shoot_pexagon(3)
		elif rindex == 3:
			stamina = 1.0
			shoot_cross()
			get_tree().create_timer(0.3).timeout.connect(shoot_cross)
		#else:
			#stamina = 2.5
			#scrap_the_maw()
	
	for dic in bullets:
		dic.get("node").position += dic.get("velocity") * delta / 0.016


func remove_bullet(dic: Dictionary) -> void:
	bullets.erase(dic)
	var node = dic.get("node")
	node.free()

#region Attacks
func attack_on_area() -> void:
	var aoa_dup = aoa.duplicate()
	get_parent().add_child(aoa_dup, true)
	var x_offset = sign(player.velocity.x) * sqrt(abs(player.velocity.x))
	aoa_dup.global_position = player.position + Vector3(x_offset, 0.0, maxf(player.velocity.z * 2, -3.0))
	aoa_dup.visible = true
	
	var icbm = aoa_dup.get_node("ICBM")
	var dic := {
		"node" = icbm,
		"velocity" = Vector3(0.0, -0.75, 0.0)
	};    bullets.append(dic)
	
	connect_area_3ds(icbm)
	
	get_tree().create_timer(0.62).timeout.connect(remove_bullet.bind(dic))
	get_tree().create_timer(0.7).timeout.connect(func() -> void: if aoa_dup: aoa_dup.free())

func shoot_pexagon(n: int) -> void:
	var pexagon_dup = pexagon.duplicate()
	get_parent().add_child(pexagon_dup, true)
	set_basics(pexagon_dup)
	
	var dic := {
		"node" = pexagon_dup,
		"velocity" = (player.global_position - global_position + Vector3(0.0, 0.1, player.velocity.z/1.5 - 0.0)).normalized() * 0.7
	};    bullets.append(dic)
	
	connect_area_3ds(pexagon_dup)
	
	get_tree().create_timer(3.0).timeout.connect(remove_bullet.bind(dic))
	if n > 1:
		get_tree().create_timer( 0.1 * sqrt(n) ).timeout.connect(shoot_pexagon.bind(n-1))

func shoot_cross() -> void:
	var cross_dup = cross.duplicate()
	get_parent().add_child(cross_dup, true)
	set_basics(cross_dup)
	
	var dic := {
		"node" = cross_dup,
		"velocity" = (player.global_position - global_position + Vector3(0.0, 0.1, player.velocity.z/2.0)).normalized() * 0.4
	};    bullets.append(dic)
	
	connect_area_3ds(cross_dup)
	
	get_tree().create_timer(3.0).timeout.connect(remove_bullet.bind(dic))
#endregion

#region Attack Function Helpers
func set_basics(node: Node3D) -> void:
	node.visible = true
	node.global_position = global_position
	node.look_at(player.position)
	node.rotation = Vector3(0.0, node.rotation.y, 0.0)
#endregion
