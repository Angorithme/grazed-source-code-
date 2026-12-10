extends Enemy


@onready var sprite_3d_1: Sprite3D = $Sprite3D
@onready var sprite_3d_2: Sprite3D = $Sprite3D2

@onready var scrapping: Node3D = $Scrapping
@onready var walls: Node3D = $Walls
@onready var hole_wall: Node3D = $HoleWall

# Runtime vars
var bullets: Array[Node3D]
var invert_positions := false

var rindex := 0
var stamina := 0.0
func _process(delta: float) -> void:
	stamina += delta
	if rindex < 0: rindex = randi() % 3
	
	if rindex == 1 and stamina > 1.5:
		stamina = 0.0
		rindex = -1
		push_walls()
	elif rindex == 2 and stamina > 1.5:
		stamina = -1.5
		rindex = -1
		hole_the_wall()
	elif stamina > 2.5:
		stamina = -0.5
		rindex = -1
		scrap_the_maw()
	scrap_the_maw_process(delta)
	push_walls_process(delta)
	hole_the_wall_process(delta)

func _physics_process(delta: float) -> void:
	cc += delta
	if cc > 5.0:
		cc = 0.0
		invert_positions = not invert_positions
	var lerp_factor = 0.1 * delta / 0.016
	global_position = global_position.lerp(player.global_position + Vector3(0.0, 7.0, -25.0), lerp_factor) 
	var pos1 := Vector3(-10.0 if invert_positions else 10.0, 0.0, 0.0)
	var pos2 := Vector3(10.0 if invert_positions else -10.0, 0.0, 0.0)
	sprite_3d_1.position = sprite_3d_1.position.lerp(pos1, lerp_factor)
	sprite_3d_2.position = sprite_3d_2.position.lerp(pos2, lerp_factor)


func hole_the_wall() -> void:
	var dup: Node3D = hole_wall.duplicate()
	dup.visible = true
	get_parent().add_child(dup, true)
	dup.global_position = Vector3(get_parent().global_position.x, round(player.position.y/5)*5, player.position.z + player.velocity.z - 50.0)
	
	bullets.append(dup)
	
	connect_area_3ds(dup)
	get_tree().create_timer(10.0).timeout.connect(dup.free)
func hole_the_wall_process(delta : float) -> void:
	for blt in bullets:
		if blt and "HoleWall" in blt.name:
			blt.position.z += 4.0 * delta

func push_walls() -> void:
	var wall_dup: Node3D = walls.duplicate()
	wall_dup.visible = true
	get_parent().add_child(wall_dup, true)
	wall_dup.global_position = Vector3(get_parent().global_position.x, player.position.y, player.position.z + player.velocity.z - 50.0)
	
	bullets.append(wall_dup)
	
	connect_area_3ds(wall_dup)
	get_tree().create_timer(8.0).timeout.connect(wall_dup.free)
func push_walls_process(delta: float) -> void:
	for blt in bullets:
		if blt and "Walls" in blt.name:
			blt.position.z += 9.0 * delta

func scrap_the_maw() -> void:
	var scrap_dup = scrapping.duplicate()
	scrap_dup.visible = true
	get_parent().add_child(scrap_dup, true)
	scrap_dup.global_position = Vector3(get_parent().global_position.x + randf() * 7, round(player.position.y/5)*5, player.position.z - 30 + player.velocity.z/2)
	
	bullets.append(scrap_dup)
	
	connect_area_3ds(scrap_dup)
	get_tree().create_timer(5.0).timeout.connect(scrap_dup.free)
func scrap_the_maw_process(delta: float) -> void:
	for blt in bullets:
		if blt and "Scrapping" in blt.name:
			blt.position.z += 9.0 * delta
