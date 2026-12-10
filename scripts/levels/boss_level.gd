extends Level

@export var calm_skybox_material: ShaderMaterial = preload("res://assets/materials/skybox/calm_skybox.tres")
@export var angry_skybox_material: ShaderMaterial = preload("res://assets/materials/skybox/angry_skybox.tres")

const OUTER_RADIUS := 512
const INNER_RADIUS := 16

@onready var boss: Boss = $Boss
@onready var outer_ring: Node3D = $OuterRing

@onready var red_outline: Control = $Control/RedOutline
@onready var end_screen: CanvasLayer = $EndScreen
@onready var panel: Panel = $EndScreen/Panel

# Runtime variables
var current_scene: Node3D
var player: Player
var max_z: float

func _ready() -> void:
	current_scene  = get_tree().current_scene
	player = current_scene.get_node("Player")
	
	var music_player: MusicPlayer = current_scene.get_node("CanvasLayer/MusicPlayer")
	music_player.play_track("Find Your Flame", "Digital Descendant\n& Hongmika", "res://assets/music/FIND YOUR FLAME (feat. _hongmika)(MP3_160K).mp3")
	
	var wd_gaster: WorldEnvironment = current_scene.get_node("WorldEnvironment")
	wd_gaster.environment.sky.sky_material = calm_skybox_material
	outer_ring.generate_ring(OUTER_RADIUS)
	
	Status.player_reseted.connect(boss.reset)
	boss.phase_changed.connect(boss_phase_changed)
	
	
	await boss.boss_died
	var tween1 := get_tree().create_tween()
	panel.modulate = Color(1.0, 1.0, 1.0, 0.0)
	end_screen.visible = true
	tween1.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween1.tween_property(panel, "modulate", Color(1.0, 1.0, 1.0, 1.0), 1.0)
	
	music_player.play_track("Subspace Sequence", "Digital Descendant\n& Ageless Muse", "res://assets/music/Subspace Sequence(MP3_160K).mp3")

func boss_phase_changed(phase: int) -> void:
	print("phase", phase)
	if phase == Boss.Phase.ENRAGED:
		change_skybox(true)
		change_outline(true)
	else:
		change_skybox(false)
		change_outline(false)

func change_skybox(angry: bool) -> void:
	var wd_gaster: WorldEnvironment = current_scene.get_node("WorldEnvironment")
	if angry:
		wd_gaster.environment.sky.sky_material = angry_skybox_material
	else:
		wd_gaster.environment.sky.sky_material = calm_skybox_material

func change_outline(angry: bool) -> void:
	if angry:
		red_outline.scale = Vector2(1.3, 1.3)
		red_outline.visible = true
		var tween = get_tree().create_tween()
		tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tween.tween_property(red_outline, "scale", Vector2(1.0, 1.0), 0.4)
	else:
		red_outline.scale = Vector2(1.0, 1.0)
		var tween = get_tree().create_tween()
		tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tween.tween_property(red_outline, "scale", Vector2(1.3, 1.3), 0.3)
		tween.tween_callback(func() -> void: red_outline.visible = false)
