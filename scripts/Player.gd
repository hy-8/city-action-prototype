extends CharacterBody3D
## Third-person player controller (original placeholder character).
## Handles walking, running, jumping, facing, and vehicle interaction.

const WALK_SPEED := 3.5
const RUN_SPEED := 7.5
const ACCEL := 14.0
const FRICTION := 12.0
const JUMP_VELOCITY := 5.2
const TURN_RATE := 12.0

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)

var _body: MeshInstance3D
var _nearby_vehicle: VehicleBody3D = null


func _ready() -> void:
	add_to_group("player")

	# Collision capsule.
	var col := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.4
	shape.height = 1.8
	col.shape = shape
	col.position.y = 0.9
	add_child(col)

	# Placeholder body: capsule with a distinct color.
	_body = MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.4
	cap.height = 1.8
	_body.mesh = cap
	_body.position.y = 0.9
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.25, 0.62, 0.95)
	_body.material_override = mat
	add_child(_body)

	# Head marker for orientation.
	var head := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.22
	sph.height = 0.44
	head.mesh = sph
	head.position.y = 1.75
	var hmat := StandardMaterial3D.new()
	hmat.albedo_color = Color(0.95, 0.85, 0.3)
	head.material_override = hmat
	_body.add_child(head)

	# Facing direction arrow on chest.
	var nose := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.12, 0.12, 0.35)
	nose.mesh = box
	nose.position = Vector3(0, 0, 0.45)
	var nmat := StandardMaterial3D.new()
	nmat.albedo_color = Color(0.95, 0.2, 0.2)
	nose.material_override = nmat
	_body.add_child(nose)


func _physics_process(delta: float) -> void:
	if World.player_in_vehicle:
		# Park player inside vehicle, keep invisible & non-colliding.
		visible = false
		velocity = Vector3.ZERO
		return
	visible = true

	# Gravity.
	if not is_on_floor():
		velocity.y -= gravity * delta

	# Jump.
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	# Movement input relative to camera yaw.
	var input := Vector2.ZERO
	input.x = Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
	input.y = Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")
	var running := Input.is_action_pressed("sprint")

	var cam_yaw := _camera_yaw()
	var forward := Vector3(sin(cam_yaw), 0.0, cos(cam_yaw))
	var right := Vector3(forward.z, 0.0, -forward.x)
	# forward/right are the camera's "to-camera" basis in world space; the
	# player should move along the camera's look-at vector (-forward), so flip
	# input.y. A/D are already correct because "right" is the camera's right.
	var wish := (forward * input.y + right * input.x)
	var wish_speed := 0.0
	if wish.length() > 0.01:
		wish = wish.normalized()
		wish_speed = RUN_SPEED if running else WALK_SPEED

	# Horizontal accel/friction.
	var hvel := Vector2(velocity.x, velocity.z)
	var target := Vector2(wish.x, wish.z) * wish_speed
	var rate := ACCEL if wish_speed > 0.01 else FRICTION
	hvel = hvel.move_toward(target, rate * delta)
	velocity.x = hvel.x
	velocity.z = hvel.y

	move_and_slide()

	# Face movement direction.
	if wish.length() > 0.01:
		var target_yaw := atan2(wish.x, wish.z)
		_body.rotation.y = lerp_angle(_body.rotation.y, target_yaw, TURN_RATE * delta)

	_update_vehicle_proximity()


func _camera_yaw() -> float:
	if World.camera_rig and World.camera_rig.has_method("get_yaw"):
		return World.camera_rig.get_yaw()
	return rotation.y


func _update_vehicle_proximity() -> void:
	_nearby_vehicle = null
	var best_dist := 3.5
	for v in get_tree().get_nodes_in_group("vehicles"):
		if not v is VehicleBody3D:
			continue
		if v.get("occupied"):
			continue
		var d := global_position.distance_to(v.global_position)
		if d < best_dist:
			best_dist = d
			_nearby_vehicle = v

	if _nearby_vehicle:
		World.set_prompt("Press E to enter vehicle")
		if Input.is_action_just_pressed("interact"):
			_nearby_vehicle.enter_vehicle(self)
			_nearby_vehicle = null
	else:
		World.set_prompt("")
