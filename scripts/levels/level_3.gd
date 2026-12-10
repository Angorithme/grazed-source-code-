extends Level


@export var skybox_material: ShaderMaterial = preload("res://assets/materials/skybox/skybox_3.tres")

var gen_script = preload("res://scripts/generation/gen_3.gd")

var tile_pool: Array[Dictionary] = [
	{ "weight": 40, "scene": "res://scenes/tiles/level3/long_tile.tscn" },
	{ "weight": 10, "scene": "res://scenes/tiles/level3/somehollow_tile.tscn" },
	{ "weight": 10, "scene": "res://scenes/tiles/level3/pillar_tile.tscn" },
	{ "weight": 5, "scene": "res://scenes/tiles/level3/stairup_tile.tscn" },
	{ "weight": 7, "scene": "res://scenes/tiles/level3/climb_tile.tscn" },
	{ "weight": 7, "scene": "res://scenes/tiles/level3/gd_spike_tile.tscn" },
	#{ "weight": 70, "scene": "res://scenes/tiles/level3/wallrun_tile.tscn" },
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
	music_player.play_track("Monolith", "Digital Descendant", "res://assets/music/Monolith(MP3_160K).mp3")
	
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
