extends CharacterBody3D
## Simple wandering pedestrian NPC. Picks random waypoints, walks toward them,
## collides with buildings (so it stays out of walls), and flees when there is
## an active wanted level near it. Lightweight: no navigation server.

const WALK_SPEED := 1.5
const FLEE_SPEED := 4.2
const ARRIVE_DIST := 2.0
const REPICK_TIME := 7.0
const FLEE_RADIUS := 18.0
const CITY_HALF := 80.0

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)

var _target: Vector3
var _timer := 0.0
var _fleeing := false
var _hit_cd := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	add_to_group("pedestrians")
	_rng.seed = hash(str(global_position) + str(Time.get_ticks_msec()))
	_build_body()
	_pick_target()


func _build_body() -> void:
	var col := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.3
	shape.height = 1.6
	col.shape = shape
	col.position.y = 0.8
	add_child(col)

	var mi := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.3
	cap.height = 1.6
	mi.mesh = cap
	mi.position.y = 0.8
	var mat := StandardMaterial3D.new()
	var palette := [Color(0.8, 0.3, 0.3), Color(0.3, 0.6, 0.8), Color(0.9, 0.8, 0.4),
			Color(0.4, 0.7, 0.4), Color(0.7, 0.4, 0.8), Color(0.85, 0.85, 0.85)]
	mat.albedo_color = palette[_rng.randi() % palette.size()]
	mi.material_override = mat
	add_child(mi)


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = 0.0

	_fleeing = false
	if World.wanted_level > 0 and World.player:
		var d := global_position.distance_to(World.player.global_position)
		if d < FLEE_RADIUS:
			_fleeing = true

	var speed := FLEE_SPEED if _fleeing else WALK_SPEED
	if _fleeing:
		var away := (global_position - World.player.global_position)
		away.y = 0.0
		_target = global_position + away.normalized() * 12.0
	elif global_position.distance_to(_target) < ARRIVE_DIST:
		_pick_target()

	var to := _target - global_position
	to.y = 0.0
	if to.length() > 0.1:
		var dir := to.normalized()
		velocity.x = dir.x * speed
		velocity.z = dir.z * speed
		var yaw := atan2(dir.x, dir.z)
		rotation.y = lerp_angle(rotation.y, yaw, 8.0 * delta)
	else:
		velocity.x = 0.0
		velocity.z = 0.0

	move_and_slide()

	_timer += delta
	if _timer > REPICK_TIME:
		_timer = 0.0
		_pick_target()

	_hit_cd = max(0.0, _hit_cd - delta)
	# Hit-and-run: being struck by a fast vehicle raises the wanted level.
	if _hit_cd <= 0.0:
		for v in get_tree().get_nodes_in_group("vehicles"):
			if not v is VehicleBody3D:
				continue
			if global_position.distance_to(v.global_position) < 1.9 \
					and v.linear_velocity.length() > 4.0:
				World.add_wanted(1)
				World.show_hint("Hit and run! Wanted +1")
				_hit_cd = 6.0
				_fleeing = true
				break


func _pick_target() -> void:
	_target = Vector3(
		_rng.randf_range(-CITY_HALF, CITY_HALF),
		0.0,
		_rng.randf_range(-CITY_HALF, CITY_HALF))
