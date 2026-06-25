extends CharacterBody3D
## Lightweight traffic AI. Drives along the city road graph (segments from
## CityBuilder), keeps to a lane, and stops for obstacles ahead (player vehicle
## or other traffic). Uses CharacterBody3D for stability (no heavy physics).

const SPEED := 8.0
const TURN_SPEED := 6.0
const ARRIVE_DIST := 3.0
const STOP_DIST := 6.5
const LANE_OFFSET := 2.2
const GRAVITY := 9.8

var _from: Vector3
var _to: Vector3
var _dir: Vector3 = Vector3.FORWARD
var _speed_mul := 1.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	add_to_group("traffic")
	_rng.seed = hash(str(global_position) + str(Time.get_ticks_msec()))
	_build_body()
	_pick_start_segment()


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
	var palette := [Color(0.2, 0.5, 0.7), Color(0.7, 0.7, 0.7), Color(0.8, 0.8, 0.2),
			Color(0.5, 0.2, 0.6), Color(0.3, 0.6, 0.3)]
	mat.albedo_color = palette[_rng.randi() % palette.size()]
	body.material_override = mat
	add_child(body)

	var cabin := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(1.5, 0.6, 1.8)
	cabin.mesh = cm
	cabin.position = Vector3(0, 1.35, -0.1)
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color(0.1, 0.1, 0.12)
	cabin.material_override = cmat
	add_child(cabin)


func _pick_start_segment() -> void:
	var segs: Array = World.city.road_segments
	if segs.is_empty():
		return
	var s: Dictionary = segs[_rng.randi() % segs.size()]
	_set_segment(s)


func _set_segment(s: Dictionary) -> void:
	_from = s["a"]
	_to = s["b"]
	var raw := _to - _from
	raw.y = 0.0
	_dir = raw.normalized()
	# Lane offset to the right of travel direction.
	var right := Vector3(_dir.z, 0.0, -_dir.x)
	var offset := right * LANE_OFFSET
	global_position = _from + offset + Vector3(0, 0.5, 0)
	rotation.y = atan2(_dir.x, _dir.z)


func _physics_process(delta: float) -> void:
	# Gravity (keep on ground).
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = 0.0

	# Obstacle check ahead -> slow or stop.
	_speed_mul = _compute_speed_mul()

	var desired := _dir * SPEED * _speed_mul
	velocity.x = desired.x
	velocity.z = desired.z
	move_and_slide()

	# Reached destination intersection -> pick next segment.
	if global_position.distance_to(_to) < ARRIVE_DIST:
		_advance_segment()


func _compute_speed_mul() -> float:
	var ahead := global_position + _dir * STOP_DIST
	var blocked := false
	for node in get_tree().get_nodes_in_group("vehicles"):
		if node == self:
			continue
		if _ahead_blocked(node.global_position, ahead):
			blocked = true
			break
	if not blocked:
		for node in get_tree().get_nodes_in_group("traffic"):
			if node == self:
				continue
			if _ahead_blocked(node.global_position, ahead):
				blocked = true
				break
	if not blocked and _is_approaching_red_light():
		blocked = true
	return 0.0 if blocked else 1.0


## True if a red/yellow light is straight ahead within braking range.
func _is_approaching_red_light() -> bool:
	# Car direction is mostly along Z (NS) or along X (EW); pick whichever axis
	# dominates and ask the nearest traffic light in that direction.
	var is_ns := absf(_dir.z) > absf(_dir.x)
	for light in get_tree().get_nodes_in_group("traffic_lights"):
		var dist := global_position.distance_to(light.global_position)
		if dist > 14.0 or dist < 0.5:
			continue
		var to_light: Vector3 = light.global_position - global_position
		to_light.y = 0.0
		if to_light.normalized().dot(_dir) < 0.5:
			continue
		if light.is_red_for(is_ns):
			return true
	return false


func _ahead_blocked(other_pos: Vector3, ahead_point: Vector3) -> bool:
	var rel := other_pos - global_position
	rel.y = 0.0
	var dist := rel.length()
	if dist > STOP_DIST or dist < 0.1:
		return false
	var dot := rel.normalized().dot(_dir)
	return dot > 0.6


func _advance_segment() -> void:
	var segs: Array = World.city.road_segments
	var candidates: Array = []
	var reverse_to := _from
	for s in segs:
		var a: Vector3 = s["a"]
		var b: Vector3 = s["b"]
		if a.distance_to(_to) < 0.5 or b.distance_to(_to) < 0.5:
			# Skip the segment we just came from (its other end is reverse_to).
			if a.distance_to(reverse_to) < 0.5 and b.distance_to(_to) < 0.5:
				continue
			if b.distance_to(reverse_to) < 0.5 and a.distance_to(_to) < 0.5:
				continue
			candidates.append(s)
	if candidates.is_empty():
		candidates = segs
	if candidates.is_empty():
		return
	var s: Dictionary = candidates[_rng.randi() % candidates.size()]
	# Orient so we leave from _to.
	if (s["a"] as Vector3).distance_to(_to) > 0.5:
		# swap so a == _to
		s = {"a": s["b"], "b": s["a"], "axis": s["axis"]}
	_set_segment(s)
