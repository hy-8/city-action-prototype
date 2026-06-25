extends CharacterBody3D
## Police pursuit unit. Chases the player (on foot or in vehicle) using simple
## steering. Lightweight CharacterBody3D for stability. Flashing red/blue light.

const SPEED := 11.5
const TURN_RATE := 5.0
const GRAVITY := 9.8

var _light_a: OmniLight3D
var _light_b: OmniLight3D
var _flash_t := 0.0
var _stuck_t := 0.0
var _last_pos: Vector3


func _ready() -> void:
	add_to_group("police")
	_build_body()
	_last_pos = global_position


func _build_body() -> void:
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.8, 1.4, 3.8)
	col.shape = shape
	col.position.y = 0.7
	add_child(col)

	var body := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = Vector3(1.8, 0.8, 3.8)
	body.mesh = m
	body.position.y = 0.8
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.12, 0.14, 0.35)
	body.material_override = mat
	add_child(body)

	var cabin := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(1.5, 0.6, 1.8)
	cabin.mesh = cm
	cabin.position = Vector3(0, 1.35, -0.1)
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color(0.9, 0.9, 0.92)
	cabin.material_override = cmat
	add_child(cabin)

	_light_a = OmniLight3D.new()
	_light_a.light_color = Color(1.0, 0.1, 0.1)
	_light_a.light_energy = 2.0
	_light_a.omni_range = 10.0
	_light_a.position = Vector3(-0.5, 1.5, -0.2)
	add_child(_light_a)

	_light_b = OmniLight3D.new()
	_light_b.light_color = Color(0.1, 0.3, 1.0)
	_light_b.light_energy = 0.0
	_light_b.omni_range = 10.0
	_light_b.position = Vector3(0.5, 1.5, -0.2)
	add_child(_light_b)


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = 0.0

	var target := _player_pos()
	var to := target - global_position
	to.y = 0.0
	if to.length() > 0.5:
		var dir := to.normalized()
		velocity.x = dir.x * SPEED
		velocity.z = dir.z * SPEED
		var yaw := atan2(dir.x, dir.z)
		rotation.y = lerp_angle(rotation.y, yaw, TURN_RATE * delta)
	else:
		velocity.x = 0.0
		velocity.z = 0.0

	move_and_slide()

	# Stuck detection: nudge sideways if not making progress.
	if global_position.distance_to(_last_pos) < 0.5 and to.length() > 2.0:
		_stuck_t += delta
		if _stuck_t > 1.0:
			rotation.y += 1.5 * delta
			_stuck_t = 0.0
	else:
		_stuck_t = 0.0
	_last_pos = global_position

	# Flashing lights.
	_flash_t += delta
	if _flash_t > 0.25:
		_flash_t = 0.0
		var swap := _light_a.light_energy > 0.0
		_light_a.light_energy = 2.0 if not swap else 0.0
		_light_b.light_energy = 2.0 if swap else 0.0


func _player_pos() -> Vector3:
	if World.player_in_vehicle and World.current_vehicle:
		return World.current_vehicle.global_position
	if World.player:
		return World.player.global_position
	return global_position
