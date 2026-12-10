class_name Gen1
extends RefCounted

static var max_tile_count: int = 30
static var tile_parent: Node3D

# Runtime variables
static var last_end_vec: Vector3

static func _generate(node_3d: Node3D, tile_pool: Array[Dictionary]) -> Vector3:
	tile_parent = node_3d
	generate_map(node_3d, tile_pool)
	return last_end_vec


static func generate_map(node_3d: Node3D, tile_pool: Array[Dictionary]) -> void:
	var current_tile_count: int = 0
	var current_node_3d: Node3D = node_3d
	
	while current_tile_count < max_tile_count:
		current_node_3d = generate_tile(current_node_3d, tile_pool)
		if not current_node_3d: break
		
		current_tile_count += 1

static func get_max_weight(tile_pool: Array[Dictionary]) -> int:
	var max_weight: int = 0
	for v: Dictionary in tile_pool:
		max_weight += v.get("weight")
	return max_weight

static func get_tile_by_weight(n: int, tile_pool: Array[Dictionary]) -> Dictionary:
	var max_weight: int = 0
	for v: Dictionary in tile_pool:
		var weight: int = v.get("weight")
		if n >= max_weight and n < weight + max_weight:
			return v
		max_weight += weight
	return {}

static func generate_tile(node_3d: Node3D, tile_pool: Array[Dictionary]) -> Node3D:
	var max_weight: int = get_max_weight(tile_pool)
	var random_number: int = randi() % max_weight
	
	var tile_dic: Dictionary = get_tile_by_weight(random_number, tile_pool)
	if tile_dic == {}: return null
	
	var scene: Node3D = load(tile_dic.get("scene")).instantiate()
	setup_decorations(scene)
	tile_parent.add_child(scene, true)
	
	var start_node: Node3D = scene.get_node("StartNode")
	var end_node: Node3D = scene.get_node("EndNode")
	
	var position_effect: Vector3 = scene.position - start_node.position
	scene.global_position = node_3d.global_position + position_effect
	
	last_end_vec = end_node.global_position
	return end_node


static func setup_decorations(scene: Node3D) -> void:
	var decorations := scene.get_node_or_null("Decorations")
	if not decorations: return
	
	var size := 3
	for deco: Node3D in decorations.get_children():
		var random_int := randi() % size
		if random_int != 0:
			deco.free()
