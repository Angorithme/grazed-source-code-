extends Level


@export var skybox_material: ShaderMaterial = preload("res://assets/materials/skybox/skybox_2.tres")

var gen_script = preload("res://scripts/generation/gen_2.gd")

var tile_pool: Array[Dictionary] = [
	{ "weight": 50, "scene": "res://scenes/tiles/level2/long_tile.tscn" },
	{ "weight": 5, "scene": "res://scenes/tiles/level2/stairdown_tile.tscn" },
	{ "weight": 4, "scene": "res://scenes/tiles/level2/ramp_right_tile.tscn" },
	{ "weight": 4, "scene": "res://scenes/tiles/level2/ramp_left_tile.tscn" },
	{ "weight": 17, "scene": "res://scenes/tiles/level2/intersection_tile.tscn" },
	# OBSTACLES
	{ "weight": 9, "scene": "res://scenes/tiles/level2/jumpad_tile.tscn" },
	{ "weight": 5, "scene": "res://scenes/tiles/level2/windmill_tile.tscn" },
	{ "weight": 6, "scene": "res://scenes/tiles/level2/windmill2_tile.tscn" },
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
	music_player.play_track("Void Breaker", "Digital Descendant", "res://assets/music/Void Breaker(MP3_160K).mp3")
	
	
	var wd_gaster: WorldEnvironment = current_scene.get_node("WorldEnvironment")
	wd_gaster.environment.sky.sky_material = skybox_material
	
	gen_script = gen_script.new()
	end_position = gen_script._generate(node_3d, tile_pool)
	
	sprite_3d.global_position = end_position + Vector3(0.0, 4.0, 0.0)

var cc: float = 0.0
func _process(delta: float) -> void:
	cc += delta
	sprite_3d.position.y += sin(cc) / 50
	
	if player.position.z < end_position.z:
		level_finished.emit()
