class_name Boss
extends Node3D

signal boss_died
signal phase_changed

enum Phase { SCARED, ENRAGED }

# Configuration
@export_category("Tile Generation")
@export var BALL_COOLDOWN: float = 3.5
@export var GRID_SIZE: float = 10.0

@export_category("Boss Stats")
@export var HEALTH_POINTS: int = 3
@export var SHIELD_POINTS: int = 3
@export var SPEED: float = 18.0 # 17.0
@export var MISSING_HEALTH_SPEED_MULTIPLIER: float = 5.0
@export var SHOCKWAVE_STRENGTH: float = 40.0
@export var SHOCKWAVE_RADIUS: float = 80.0


const tile_dictionary: Array[Dictionary] = [
	{"weight": 50, "scene": "res://scenes/tiles/boss_level/tile.tscn"},
	{"weight": 5, "scene": "res://scenes/tiles/boss_level/jumpad.tscn"},
	{"weight": 3, "scene": "res://scenes/tiles/boss_level/hole.tscn"},
	{"weight": 1, "scene": "res://scenes/tiles/boss_level/beam.tscn"},
]


# Nodes
@onready var hitbox: Area3D = $Hitbox
@onready var points: Node3D = $Points
@onready var orb: Node3D = $Orb
@onready var shield_mesh: MeshInstance3D = $ShieldMesh

@onready var smash_sfx: AudioStreamPlayer3D = $SmashSFX
@onready var orb_collected_sfx: AudioStreamPlayer = $OrbCollectedSFX
@onready var enraged_sfx: AudioStreamPlayer = $EnragedSFX
@onready var scared_sfx: AudioStreamPlayer = $ScaredSFX
@onready var roar_sfx: AudioStreamPlayer = $RoarSFX

# Runtime vars
var processed_tile_dictionary: Dictionary
var processed_max_weight: int
var chunks: Dictionary
var tiles: Array[Node3D]

var current_phase: Phase = Phase.SCARED
var current_shield_points: int = SHIELD_POINTS
var current_health_points: int = HEALTH_POINTS
var current_scene: Node3D
var player: Player
var tiles_node: Node3D
var indicator_label: Label

# Functions
func _ready() -> void:
	current_scene = get_tree().current_scene
	player = current_scene.get_node("Player")
	tiles_node = get_parent().get_node("Tiles")
	indicator_label = get_parent().get_node("Indicator")
	indicator_label.text = "Collect the Orbs"
	
	var ab := create_processed_tile_dictionary(tile_dictionary)
	processed_max_weight = ab[0]
	processed_tile_dictionary = ab[1]
	
	hitbox.body_entered.connect(player_hit_boss)

func reset() -> void:
	for cx in chunks.keys():
		for cz in chunks[cx].keys():
			remove_chunk(cx, cz)
	for v in tiles_node.get_children():
		v.free()
	shield_mesh.visible = true
	current_health_points = HEALTH_POINTS
	current_shield_points = SHIELD_POINTS
	position = Vector3(0, 0, 10.0)

func _physics_process(delta: float) -> void:
	match current_phase:
		Phase.SCARED:
			if position.length() > get_parent().OUTER_RADIUS:
				enraged_sfx.play()
				current_phase = Phase.ENRAGED
				phase_changed.emit(Phase.ENRAGED)
				create_shockwave()
				destroy_all_orbs()
				indicator_label.text = "Run to the Center!"
		Phase.ENRAGED:
			if position.length() < get_parent().INNER_RADIUS:
				scared_sfx.play()
				current_phase = Phase.SCARED
				phase_changed.emit(Phase.SCARED)
				if current_shield_points == 0:
					indicator_label.text = "Hit the Boss!"
				else:
					indicator_label.text = "Collect the Orbs"
	
	_map_process()
	_movement_process(delta)
	_attack_process(delta)

func _movement_process(delta: float) -> void:
	var dir := (player.position - global_position).normalized()
	if current_phase == Phase.SCARED and global_position.distance_to(player.position) > 30.0:
		if position.length() > (player.position - GameManager._current_level.position).length(): dir = -position.normalized()
	
	var speed_multiplier := SPEED + (MISSING_HEALTH_SPEED_MULTIPLIER * (3-current_health_points))
	var objective := dir * speed_multiplier
	if current_phase == Phase.SCARED: position -= objective * delta
	else: position += objective * delta
	position.y = 5.0

#region Boss Functions #########################################################
var cc := 0.0
func _attack_process(delta: float) -> void:
	if current_shield_points > 0 and current_phase != Phase.ENRAGED: cc += delta
	if cc > BALL_COOLDOWN:
		cc = 0.0
		create_orb()

func player_hit_boss(body) -> void:
	if not body is Player: return
	
	if current_shield_points <= 0 and current_phase != Phase.ENRAGED:
		shield_mesh.visible = true
		current_shield_points = SHIELD_POINTS
		
		
		current_health_points -= 1
		if current_health_points <= 0:
			roar_sfx.play()
			boss_died.emit()
		else: 
			enraged_sfx.play()
			current_phase = Phase.ENRAGED
			phase_changed.emit(current_phase)
			create_shockwave()
			destroy_all_orbs()
			indicator_label.text = "Run to the Center!"

func create_orb() -> void:
	var point = points.get_children()[randi() % points.get_children().size()]
	var orb_dup = orb.duplicate()
	tiles_node.add_child(orb_dup, true)
	orb_dup.global_position = point.global_position
	orb_dup.position.y = 4
	orb_dup.visible = true
	var area_3d: Area3D = orb_dup.get_node("Area3D")
	area_3d.body_entered.connect(orb_collected.bind(orb_dup))

func orb_collected(body: Node3D, orb_dup: Node3D) -> void:
	orb_collected_sfx.stop()
	orb_collected_sfx.pitch_scale = 1.52 + (SHIELD_POINTS - current_shield_points) / 2.0
	orb_collected_sfx.play()
	
	if body is Player:
		orb_dup.queue_free()
		current_shield_points -= 1
		
		if current_shield_points <= 0:
			shields_lost()

func shields_lost() -> void:
	shield_mesh.visible = false
	destroy_all_orbs()
	indicator_label.text = "Hit the Boss!"

func destroy_all_orbs() -> void:
	for v in tiles_node.get_children():
		if "Orb" in v.name: v.queue_free()

func create_shockwave() -> void:
	var csg_torus := CSGTorus3D.new()
	csg_torus.position = position
	csg_torus.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_parent().add_child(csg_torus)
	
	if global_position.distance_to(player.position) < SHOCKWAVE_RADIUS:
		player.current_state = player.State.NORMAL
		var vel := (player.position - global_position).normalized()
		vel.y = 0.0
		player.velocity = vel * SHOCKWAVE_STRENGTH + Vector3.UP * SHOCKWAVE_STRENGTH
	
	
	var tween1 := get_tree().create_tween()
	var tween2 := get_tree().create_tween()
	var tween3 := get_tree().create_tween()
	tween1.tween_property(csg_torus, "outer_radius", SHOCKWAVE_RADIUS, 0.3)
	tween2.tween_property(csg_torus, "inner_radius", SHOCKWAVE_RADIUS/2, 0.3)
	tween3.tween_property(csg_torus, "transparency", 1.0, 0.4)
	tween3.stop()
	tween2.tween_callback(tween3.play).set_delay(0.1)
	tween3.tween_callback(csg_torus.free)
#endregion

#region Map Generation #########################################################
func _map_process() -> void:
	for node_3d: Node3D in points.get_children():
		var cx = round( ( node_3d.position.x + position.x ) / GRID_SIZE )
		var cz = round( ( node_3d.position.z + position.z ) / GRID_SIZE )
		
		# Generate a tile
		if current_phase == Phase.SCARED:
			if chunks.has(cx) and chunks[cx].has(cz): continue
			if not chunks.has(cx): chunks[cx] = {}
			chunks[cx][cz] = generate_chunk(cx, cz)
		else:
			if chunks.has(cx) and chunks[cx].has(cz):
				remove_chunk(cx, cz)


func remove_chunk(cx, cz) -> void:
	if chunks[cx][cz]:
		var tile: Node3D = chunks[cx][cz]
		tile.free()
	chunks[cx].erase(cz)
	var dup: AudioStreamPlayer3D = smash_sfx.duplicate()
	add_child(dup)
	dup.play()
	dup.pitch_scale = 1.0 + randf()/10
	dup.finished.connect(dup.queue_free)


func generate_chunk(cx, cz) -> Node3D:
	var tile_dic := get_random_tile_dic(processed_max_weight, processed_tile_dictionary)
	var scene_path: String = tile_dic.get("scene")
	var tile: Node3D = load(scene_path).instantiate()
	tiles_node.add_child(tile)
	tile.position = Vector3(cx * GRID_SIZE, 0.0, cz * GRID_SIZE)
	
	var decorations := tile.get_node_or_null("Decorations")
	if decorations:
		var deco_size := decorations.get_children().size() + 10
		for deco in decorations.get_children():
			var random_index := randi() % deco_size
			if random_index != 0: deco.free() 
	return tile

func create_processed_tile_dictionary(temp_tiles: Array[Dictionary]) -> Array:
	var processed_tiles: Dictionary
	var max_weight := 0
	
	for tile: Dictionary in temp_tiles:
		max_weight += tile.get("weight")
		processed_tiles[max_weight] = tile
	return [max_weight, processed_tiles]

func get_random_tile_dic(max_weight: int, processed_tiles: Dictionary) -> Dictionary:
	var random_index = randi() % max_weight
	for weight in processed_tiles.keys():
		if random_index < weight:
			return processed_tiles[weight]
	return {}
#endregion
