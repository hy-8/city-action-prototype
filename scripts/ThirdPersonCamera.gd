extends Node3D
## Third-person orbit camera. Follows World.player (or current vehicle) and
## orbits with the mouse (click-drag) or arrow keys.

const MIN_PITCH := -1.2
const MAX_PITCH := 0.4
const DEFAULT_DIST := 6.0
const HEIGHT := 1.6
const LERP_SPEED := 10.0

var yaw: float = PI
var pitch: float = -0.35
var dist: float = DEFAULT_DIST

var _cam: Camera3D
var _dragging: bool = false


func _ready() -> void:
	_cam = Camera3D.new()
	_cam.fov = 65.0
	_cam.near = 0.1
	_cam.far = 600.0
	add_child(_cam)
	_cam.current = true
	_update_transform(true)


func get_yaw() -> float:
	return yaw


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_dragging = event.pressed
	elif event is InputEventMouseMotion and _dragging:
		yaw -= event.relative.x * 0.005
		pitch -= event.relative.y * 0.005
		pitch = clamp(pitch, MIN_PITCH, MAX_PITCH)


func _process(delta: float) -> void:
	# Keyboard orbit.
	var kx := Input.get_action_strength("cam_right") - Input.get_action_strength("cam_left")
	var ky := Input.get_action_strength("cam_up") - Input.get_action_strength("cam_down")
	yaw -= kx * 1.8 * delta
	pitch -= ky * 1.2 * delta
	pitch = clamp(pitch, MIN_PITCH, MAX_PITCH)

	# Zoom while driving.
	if World.player_in_vehicle and World.current_vehicle:
		var spd := World.current_vehicle.linear_velocity.length()
		dist = lerp(dist, DEFAULT_DIST + clamp(spd * 0.25, 0.0, 4.0), 2.0 * delta)
	else:
		dist = lerp(dist, DEFAULT_DIST, 3.0 * delta)

	_update_transform(false, delta)


func _update_transform(instant: bool, delta: float = 0.0) -> void:
	var target_pos: Vector3
	if World.player_in_vehicle and World.current_vehicle:
		target_pos = World.current_vehicle.global_position + Vector3.UP * 1.2
	else:
		target_pos = World.player.global_position + Vector3.UP * HEIGHT

	var offset := Vector3(
		sin(yaw) * cos(pitch),
		sin(-pitch),
		cos(yaw) * cos(pitch)
	) * dist
	var desired := target_pos + offset

	if instant:
		global_position = desired
	else:
		global_position = global_position.lerp(desired, LERP_SPEED * delta)
	_cam.look_at(target_pos, Vector3.UP)
