extends Control

@export var delay_time: float = 0.05
@export var drift_distance: float = 60.0
@export var duration: float = 1.0

@onready var texture_rect: TextureRect = $TextureRect

var delta_counter: float = 0.0

func _ready() -> void:
	delta_counter = delay_time

func _process(delta: float) -> void:
	if not visible: return
	
	delta_counter -= delta
	if delta_counter <= 0.0:
		delta_counter = delay_time
		create_ball()

func create_ball() -> void:
	var dup: TextureRect = texture_rect.duplicate()
	add_child(dup)
	
	# Make sure anchors/offsets don't fight custom size/position
	dup.set_anchors_preset(Control.PRESET_TOP_LEFT)
	
	# Randomize size safely based on original texture size
	var original_size = texture_rect.size
	if original_size == Vector2.ZERO:
		original_size = texture_rect.custom_minimum_size # Fallback if size isn't initialized yet
	
	dup.size = original_size / randf_range(1.0, 2.0)
	
	# Generate a random angle in radians (0 to TAU / 360 degrees)
	var r: float = randf() * TAU
	dup.rotation = r
	
	# Correct polar coordinates: cos for X, sin for Y
	var direction = Vector2(cos(r), sin(r))
	
	# Spawn near the center of the original texture rect, adjusted for the duplicate's size
	var center_offset = (original_size * 0.5) - (dup.size * 0.5)
	dup.position = texture_rect.position + center_offset + (direction * 20.0)
	
	# Calculate where it should drift towards
	var target_position = dup.position + (direction * drift_distance)
	
	# Create a clean parallel Tween
	var tween = create_tween().set_parallel(true)
	tween.set_trans(Tween.TRANS_QUAD)
	tween.set_ease(Tween.EASE_OUT)
	
	tween.tween_property(dup, "size", Vector2.ZERO, duration)
	tween.tween_property(dup, "rotation", dup.rotation + randf_range(-1.0, 1.0), duration)
	tween.tween_property(dup, "position", target_position, duration)
	
	# Safely delete the node when the animation finishes
	tween.finished.connect(dup.queue_free)
