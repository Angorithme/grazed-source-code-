class_name Player
extends CharacterBody3D


const SENSITIVITY := 0.004
const MAX_PITCH := PI * 0.5 - 0.02


const ACTION_LEFT := &"a"
const ACTION_RIGHT := &"d"
const ACTION_FORWARD := &"w"
const ACTION_BACK := &"s"
const ACTION_SLIDE := &"c"
const ACTION_JUMP := &"ui_accept"
const ACTION_RELEASE_MOUSE := &"esc"


const WALL_PROBE_ANGLES := [-90.0, -45.0, 45.0, 90.0]
const WALL_STICK_SPEED := 2.0

@export_category("Movement")
@export var max_speed: float = 10.0
@export var ground_acceleration: float = 40.0
@export var ground_deceleration: float = 70.0
@export var ground_friction: float = 0.0
@export var air_acceleration: float = 45.0

@export var air_steer_rate: float = 6.0
@export var air_brake: float = 6.0
@export var air_control: float = 1.0
@export var gravity: float = 18.0
@export var fall_gravity_multiplier: float = 1.25
@export var jump_force: float = 10.0 # 10.0
@export var coyote_time: float = 0.12
@export var jump_buffer_time: float = 0.12

@export_category("Sliding")
@export var min_slide_velocity: float = 15.0
@export var slide_friction: float = 4.0
@export var slide_steer_rate: float = 1.5
@export var slam_boost: float = 1.35 # 1.3
@export var slide_jump_boost: float = 1.3
@export var slide_jump_speed_cap: float = 26.0

@export_category("Slamming")
@export var max_slam_speed: float = 15.0
@export var slam_acceleration: float = 15.0

@export_category("Wall Running")
@export var wall_run_speed: float = 9.5
@export var wall_run_acceleration: float = 25.0
@export var wall_run_min_speed: float = 4.0

@export var wall_run_gravity_scale: float = 0.2
@export var wall_run_max_fall_speed: float = 4.0
@export var wall_jump_push: float = 14.0
@export var wall_jump_force: float = 6.0
@export var wall_regrab_delay: float = 0.25

@export var wall_check_height: float = 1.0
@export var wall_check_distance: float = 0.9

@export_category("Camera")
@export var base_fov: float = 70.0
@export var fov_speed_scale: float = 1.3
@export var tilt_factor: float = 0.1
@export var strafe_tilt: float = 2.0
@export var wall_run_tilt: float = 8.0


# Sounds 'n' Streams
@onready var jump_sound: AudioStreamPlayer = $JumpSound
@onready var sliding_sound: AudioStreamPlayer = $SlidingSound

@onready var collision_shape_3d: CollisionShape3D = $CollisionShape3D
@onready var head: Node3D = $Head
@onready var camera_3d: Camera3D = $Head/Camera3D

enum State { NORMAL, SLIDE, SLAM, WALL_RUN }
var current_state: State = State.NORMAL
var previous_state: State = State.NORMAL

# Runtime vars
var last_slide_speed := 0.0
var look_pitch := 0.0
var camera_roll := 0.0
var coyote_timer := 0.0
var jump_buffer_timer := 0.0
var wall_cooldown_timer := 0.0
var wall_normal := Vector3.ZERO
var slam_impact_speed := 0.0


#region Setup ######################################################
func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	floor_snap_length = maxf(floor_snap_length, 0.4)


func toggle_mouse_capture() -> void:
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(ACTION_RELEASE_MOUSE):
		toggle_mouse_capture()
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var motion := event as InputEventMouseMotion
		head.rotate_y(-motion.relative.x * SENSITIVITY)
		look_pitch = clampf(look_pitch - motion.relative.y * SENSITIVITY, -MAX_PITCH, MAX_PITCH)
		camera_3d.rotation.x = look_pitch
		camera_roll -= motion.relative.x * SENSITIVITY * tilt_factor
#endregion


#region Camera ##############################################################
func _process(delta: float) -> void:
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	camera_effects(delta)


func camera_effects(delta: float) -> void:
	var smooth := 1.0 - exp(-19.0 * delta)

	var head_target := Vector3(0.0, 0.8 if current_state == State.SLIDE else 1.5, 0.0)
	head.position = head.position.lerp(head_target, smooth)

	var right := head.global_transform.basis.x
	var strafe := clampf(velocity.dot(right) / maxf(max_speed, 0.01), -1.5, 1.5)
	var roll_target := -strafe * deg_to_rad(strafe_tilt)
	if current_state == State.WALL_RUN:
		roll_target += -wall_normal.dot(right) * deg_to_rad(wall_run_tilt)
	camera_roll = lerpf(camera_roll, roll_target, smooth)
	camera_3d.rotation.z = camera_roll

  # FOV effects
	var speed := Vector2(velocity.x, velocity.z).length()
	var fov_target := base_fov + sqrt(maxf(speed - max_speed, 0.0) / 2.0) * fov_speed_scale
	if speed > 48.0:
		fov_target += sqrt(speed - 48.0) + 21.0
	camera_3d.fov = lerpf(camera_3d.fov, fov_target, 1.0 - exp(-8.0 * delta))


func update_sounds() -> void:
	if current_state == State.SLIDE and not sliding_sound.playing:
		sliding_sound.play()
	elif current_state != State.SLIDE and sliding_sound.playing:
		sliding_sound.stop()
#endregion


func _physics_process(delta: float) -> void:
	update_timers(delta)
	update_state()
	apply_gravity(delta)
	update_collision_shape(delta)
	update_sounds()
	match current_state:
		State.NORMAL: normal_movement(delta)
		State.SLIDE: slide_movement(delta)
		State.SLAM: slam_movement(delta)
		State.WALL_RUN: wall_run_movement(delta)

	move_and_slide()

func update_collision_shape(delta: float) -> void:
	if current_state == State.SLIDE:
		collision_shape_3d.shape.height = lerp(collision_shape_3d.shape.height, 0.5, delta * 20.0)
		collision_shape_3d.position.y = lerp(collision_shape_3d.position.y, 0.25, delta * 20.0)
	else:
		collision_shape_3d.shape.height = lerp(collision_shape_3d.shape.height, 2.0, delta * 20.0)
		collision_shape_3d.position.y = lerp(collision_shape_3d.position.y, 1.0, delta * 20.0)


#region Helpers #########################################################
func get_wish_dir() -> Vector3:
	var input_vec := Input.get_vector(ACTION_LEFT, ACTION_RIGHT, ACTION_FORWARD, ACTION_BACK)
	var yaw_basis := Basis(Vector3.UP, head.global_rotation.y)
	return yaw_basis * Vector3(input_vec.x, 0.0, input_vec.y)


func facing_2d() -> Vector2:
	var forward := -head.global_transform.basis.z
	return Vector2(forward.x, forward.z).normalized()


func update_timers(delta: float) -> void:
	if is_on_floor():
		coyote_timer = coyote_time
	else:
		coyote_timer = maxf(coyote_timer - delta, 0.0)

	if Input.is_action_just_pressed(ACTION_JUMP):
		if is_on_floor(): jump_sound.play()
		jump_buffer_timer = jump_buffer_time
	else:
		jump_buffer_timer = maxf(jump_buffer_timer - delta, 0.0)

	wall_cooldown_timer = maxf(wall_cooldown_timer - delta, 0.0)


func apply_gravity(delta: float) -> void:
	if is_on_floor():
		return
	var g_mult := 1.0
	if velocity.y < 0.0:
		g_mult = wall_run_gravity_scale if current_state == State.WALL_RUN else fall_gravity_multiplier
	velocity.y -= gravity * g_mult * delta
	if current_state == State.WALL_RUN:
		velocity.y = maxf(velocity.y, -wall_run_max_fall_speed)


func perform_jump() -> void:
	velocity.y = jump_force
	coyote_timer = 0.0
	jump_buffer_timer = 0.0
#endregion


#region State Nachine #################################################
func change_state(new_state: State) -> void:
	if new_state == current_state:
		return
	var old_state := current_state
	previous_state = old_state
	current_state = new_state
	match new_state:
		State.SLIDE: _enter_slide(old_state)
		State.SLAM: _enter_slam()
		State.WALL_RUN: _enter_wall_run()


func update_state() -> void:
	var on_floor := is_on_floor()
	var slide_held := Input.is_action_pressed(ACTION_SLIDE)
	var slide_pressed := Input.is_action_just_pressed(ACTION_SLIDE)

	match current_state:
		State.NORMAL:
			if on_floor:
				if slide_held:
					change_state(State.SLIDE)
			elif slide_pressed:
				change_state(State.SLAM)
			elif can_start_wall_run():
				change_state(State.WALL_RUN)
		State.SLIDE:
			if not slide_held or (not on_floor and coyote_timer <= 0.0):
				change_state(State.NORMAL)
		State.SLAM:
			if on_floor:
				slam_landed.emit(slam_impact_speed)
				change_state(State.SLIDE if slide_held else State.NORMAL)
		State.WALL_RUN:
			if on_floor:
				change_state(State.NORMAL)
			elif slide_pressed:
				change_state(State.SLAM)
			elif not probe_wall():
				change_state(State.NORMAL)
			elif Vector2(velocity.x, velocity.z).length() < wall_run_min_speed * 0.5:
				change_state(State.NORMAL)
#endregion


#region Normal movement ##################################################
func normal_movement(delta: float) -> void:
	var jumped := false
	if jump_buffer_timer > 0.0 and coyote_timer > 0.0:
		perform_jump()
		jumped = true

	var wish := get_wish_dir()
	if is_on_floor() and not jumped:
		ground_move(wish, delta)
	else:
		air_move(wish, delta)


func ground_move(wish: Vector3, delta: float) -> void:
	var horizontal := Vector2(velocity.x, velocity.z)

	var speed := horizontal.length()
	if speed > max_speed:
		var bled := lerpf(speed, max_speed, 1.0 - exp(-ground_friction * delta))
		horizontal *= bled / speed

	if wish.is_zero_approx():
		horizontal = horizontal.move_toward(Vector2.ZERO, ground_deceleration * delta)
	else:
		var target := Vector2(wish.x, wish.z) * max_speed
		horizontal = horizontal.move_toward(target, ground_acceleration * delta)

	velocity.x = horizontal.x
	velocity.z = horizontal.y


func air_move(wish: Vector3, delta: float) -> void:
	if wish.is_zero_approx():
		return

	var horizontal := Vector2(velocity.x, velocity.z)
	var wish_2d := Vector2(wish.x, wish.z)
	var speed := horizontal.length()

	if speed <= max_speed:
		horizontal = horizontal.move_toward(wish_2d * max_speed, air_acceleration * air_control * delta)
	else:
		var heading := horizontal / speed
		var wish_dir := wish_2d.normalized()
		var max_turn := air_steer_rate * air_control * delta
		heading = heading.rotated(clampf(heading.angle_to(wish_dir), -max_turn, max_turn))
		
    if heading.dot(wish_dir) < 0.0:
			speed = move_toward(speed, max_speed, air_brake * delta)
		horizontal = heading * speed

	velocity.x = horizontal.x
	velocity.z = horizontal.y
#endregion


#region Sliding #########################################################
func _enter_slide(from_state: State) -> void:
	var horizontal := Vector2(velocity.x, velocity.z)
	var heading := horizontal
	if heading.length() < 0.5:
		var wish := get_wish_dir()
		heading = Vector2(wish.x, wish.z) if not wish.is_zero_approx() else facing_2d()
	heading = heading.normalized()

	var speed := maxf(horizontal.length(), min_slide_velocity)
	if previous_state == State.SLAM: speed = maxf(speed, sqrt(last_slide_speed))
	if from_state == State.SLAM:
		speed *= slam_boost

	velocity.x = heading.x * speed
	velocity.z = heading.y * speed


func slide_movement(delta: float) -> void:
	var horizontal := Vector2(velocity.x, velocity.z)
	last_slide_speed = velocity.length()
	var speed := horizontal.length()
	var heading: Vector2 = horizontal / speed if speed > 0.01 else facing_2d()

	var wish := get_wish_dir()
	if not wish.is_zero_approx():
		var wish_2d := Vector2(wish.x, wish.z).normalized()
		var max_turn := slide_steer_rate * delta
		heading = heading.rotated(clampf(heading.angle_to(wish_2d), -max_turn, max_turn))

	speed = move_toward(speed, min_slide_velocity, slide_friction * delta)

	if jump_buffer_timer > 0.0 and coyote_timer > 0.0:
		speed = minf(speed * slide_jump_boost, maxf(slide_jump_speed_cap, speed))
		perform_jump()
		change_state(State.NORMAL)

	velocity.x = heading.x * speed
	velocity.z = heading.y * speed
#endregion


#region Slamming ##############################################################
func _enter_slam() -> void:
	velocity.y -= velocity.length()


func slam_movement(delta: float) -> void:
	var t := 1.0 - exp(-slam_acceleration * delta)
	var b := velocity.length() * delta / 15
	velocity.x = lerpf(velocity.x, 0.0, b)
	velocity.z = lerpf(velocity.z, 0.0, b)
	velocity.y = lerpf(velocity.y, minf(velocity.y, -max_slam_speed), t)

  slam_impact_speed = -velocity.y
#endregion


#region Wall running ###################################################
func probe_wall() -> bool:
	var space := get_world_3d().direct_space_state
	var origin := global_position + Vector3.UP * wall_check_height
	var yaw := head.global_rotation.y
	var closest := INF
	var found := false

	for angle_deg in WALL_PROBE_ANGLES:
		var dir := Vector3.FORWARD.rotated(Vector3.UP, yaw + deg_to_rad(angle_deg))
		var query := PhysicsRayQueryParameters3D.create(origin, origin + dir * wall_check_distance)
		query.collision_mask = collision_mask
		query.exclude = [get_rid()]
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			continue

		var normal: Vector3 = hit["normal"]
		if absf(normal.y) > 0.2:
			continue
		var dist := origin.distance_to(hit["position"])
		if dist < closest:
			closest = dist
			wall_normal = Vector3(normal.x, 0.0, normal.z).normalized()
			found = true

	return found


func can_start_wall_run() -> bool:
	if wall_cooldown_timer > 0.0:
		return false
	if Vector2(velocity.x, velocity.z).length() < wall_run_min_speed:
		return false
	var wish := get_wish_dir()
	if wish.is_zero_approx():
		return false
	if not probe_wall():
		return false

  return wish.dot(wall_normal) < 0.7


func _enter_wall_run() -> void:
	velocity.y = maxf(velocity.y, -wall_run_max_fall_speed)


func wall_run_movement(delta: float) -> void:
	var wish := get_wish_dir()
	var horizontal := Vector3(velocity.x, 0.0, velocity.z)

	var tangent := wall_normal.cross(Vector3.UP).normalized()
	var reference := horizontal if horizontal.length() > 0.5 else wish
	if tangent.dot(reference) < 0.0:
		tangent = -tangent

	var along := horizontal.dot(tangent)
	if wish.is_zero_approx():
		along = move_toward(along, 0.0, wall_run_acceleration * 0.5 * delta)
	else:
		along = move_toward(along, maxf(wall_run_speed, along), wall_run_acceleration * delta)

	if jump_buffer_timer > 0.0:
		velocity = tangent * along + wall_normal * wall_jump_push
		velocity.y = wall_jump_force
		jump_buffer_timer = 0.0
		wall_cooldown_timer = wall_regrab_delay
		change_state(State.NORMAL)
		return

	velocity.x = tangent.x * along - wall_normal.x * WALL_STICK_SPEED
	velocity.z = tangent.z * along - wall_normal.z * WALL_STICK_SPEED
#endregion
