class_name MusicPlayer
extends Control

@onready var disk_rect: TextureRect = $Panel/TextureRect
@onready var label: Label = $Panel/Label

# Runtime vars
var current_music_player: AudioStreamPlayer

func _ready() -> void:
	position.x += 350

func _process(delta: float) -> void:
	if not visible: return
	disk_rect.rotation_degrees += 17 * delta

func play_track(_name: String, composer: String, path: String) -> void:
	stop_track()
	
	label.text = "'%s'\nby %s" % [_name, composer]
	current_music_player = AudioStreamPlayer.new()
	current_music_player.stream = load(path)
	
	add_child(current_music_player)
	current_music_player.volume_db = -20.0
	var tween := get_tree().create_tween()
	tween.tween_property(current_music_player, "volume_db", 0.0, 0.5)
	current_music_player.play()
	
	var ui_tween := get_tree().create_tween()
	ui_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	ui_tween.tween_property(self, "position", position - Vector2(350, 0), 1.0)
	ui_tween.tween_property(self, "position", position, 1.0).set_delay(3.0)

func stop_track() -> void:
	if not current_music_player: return
	var tween := get_tree().create_tween()
	tween.tween_property(current_music_player, "volume_db", -20.0, 0.5)
	tween.tween_callback(current_music_player.free)
