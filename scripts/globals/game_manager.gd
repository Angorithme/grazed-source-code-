extends Node


# Settings
const free_fall_time := 1.0

# Runtime vars
var current_scene: Node3D
var player: Player

var levels: Array[Dictionary] = [
	{ "scene": "res://scenes/levels/level_1.tscn" },
	{ "scene": "res://scenes/levels/level_2.tscn" },
	{ "scene": "res://scenes/levels/level_3.tscn" },
	{ "scene": "res://scenes/levels/boss_level.tscn" }
]

# Runtime variables
var current_level_index: int = 0
var _current_level: Level

func _ready() -> void:
	current_scene = get_tree().current_scene
	player = current_scene.get_node("Player")
	game_loop()

func game_loop() -> void:
	var level_dic: Dictionary = levels.get(current_level_index)
	
	var level_scene: Level = load_level(level_dic)
	_current_level = level_scene
	
	player.current_state = player.State.SLAM
	Status.free_fall = true
	
	level_scene.position = player.position + Vector3.DOWN * 100
	
	await level_scene.level_finished
	
	player.current_state = player.State.SLAM
	Status.free_fall = true
	
	await get_tree().create_timer(free_fall_time).timeout
	
	var tween1 := get_tree().create_tween()
	tween1.tween_property(level_scene, "position", level_scene.position + Vector3.UP * 10000, 4.0)
	tween1.tween_callback(level_scene.free)
	
	current_level_index += 1
	if current_level_index >= levels.size(): # Game Ended...
		current_level_index = 0
	game_loop()

func load_level(dic: Dictionary) -> Node3D:
	var path: String = dic.get("scene")
	var level_scene = load(path).instantiate()
	level_scene.position = player.position + Vector3.DOWN * 100.0
	current_scene.add_child(level_scene)
	return level_scene
