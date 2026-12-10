extends Level


@export var skybox_material: ShaderMaterial = preload("res://assets/materials/skybox/skybox_1.tres")

var gen_script = preload("res://scripts/generation/gen_1.gd")

var tile_pool: Array[Dictionary] = [
	{ "weight": 7, "scene": "res://scenes/tiles/level1/long_tile.tscn" },
	{ "weight": 2, "scene": "res://scenes/tiles/level1/turn_right.tscn" },
	{ "weight": 2, "scene": "res://scenes/tiles/level1/turn_left.tscn" },
	{ "weight": 10, "scene": "res://scenes/tiles/level1/wall.tscn" },
	{ "weight": 10, "scene": "res://scenes/tiles/level1/prism_tile.tscn" },
	{ "weight": 10, "scene": "res://scenes/tiles/level1/down_tile.tscn" },
	{ "weight": 4, "scene": "res://scenes/tiles/level1/gap_tile.tscn" },
]

@onready var node_3d: Node3D = $CSGBox3D/Node3D
@onready var sprite_3d: Sprite3D = $Sprite3D

# Runtime variables
var current_scene: Node3D
var player: Player
var end_position: Vector3

func _ready() -> void:
	current_scene  = get_tree().current_scene
	player = current_scene.get_node("Player")
	
	var music_player: MusicPlayer = current_scene.get_node("CanvasLayer/MusicPlayer")
	music_player.play_track("Subspace Sequence", "Digital Descendant\n& Ageless Muse", "res://assets/music/Subspace Sequence(MP3_160K).mp3")
	
	var wd_gaster: WorldEnvironment = current_scene.get_node("WorldEnvironment")
	wd_gaster.environment.sky.sky_material = skybox_material
	
	gen_script = gen_script.new()
	end_position = gen_script._generate(node_3d, tile_pool)
	
	for node in node_3d.get_children():
		if node.name.to_int() != 0:
			var temp_sprite_3d: Sprite3D = node.get_node_or_null("Sprite3D")
			if temp_sprite_3d: temp_sprite_3d.free()
	
	sprite_3d.global_position = end_position + Vector3(0.0, 4.0, -5.0)


var cc: float = 0.0
func _process(delta: float) -> void:
	cc += delta
	sprite_3d.position.y += sin(cc) / 50
	
	if player.position.z < end_position.z:
		level_finished.emit()
