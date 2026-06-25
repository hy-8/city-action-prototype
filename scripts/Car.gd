extends VehicleBody3D
## Drivable arcade car (original placeholder). VehicleBody3D + 4 wheels.
## Enter/exit handled here; Player.gd triggers via interaction.

const MAX_STEER := 0.55          # radians
const STEER_SPEED := 3.5
const ENGINE_FORCE := 140.0
const REVERSE_FORCE := 70.0
const BRAKE_FORCE := 60.0
const HANDBRAKE_FORCE := 140.0
const MAX_SPEED := 30.0          # m/s (~108 km/h)
const MAX_REVERSE_SPEED := 8.0

var occupied := false

var _body_mesh: MeshInstance3D
var _fl: VehicleWheel3D
var _fr: VehicleWheel3D
var _rl: VehicleWheel3D
var _rr: VehicleWheel3D
var _steer_cur := 0.0
var _driver: CharacterBody3D
var _orig_parent: Node


func _ready() -> void:
	add_to_group("vehicles")
	mass = 1400.0
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, -0.35, 0)
	linear_damp = 0.4
	angular_damp = 1.2

	# Body collision box.
	var col := CollisionShape3D.new()
	var bshape := BoxShape3D.new()
	bshape.size = Vector3(1.9, 0.7, 4.0)
	col.shape = bshape
	col.position.y = 0.85
	add_child(col)

	# Body visual.
	_body_mesh = MeshInstance3D.new()
	var bmesh := BoxMesh.new()
	bmesh.size = Vector3(1.9, 0.7, 4.0)
	_body_mesh.mesh = bmesh
	_body_mesh.position.y = 0.85
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.85, 0.15, 0.18)
	mat.metallic = 0.7
	mat.metallic_specular = 0.5
	mat.roughness = 0.3
	_body_mesh.material_override = mat
	add_child(_body_mesh)

	# Cabin.
	var cabin := MeshInstance3D.new()
	var cmesh := BoxMesh.new()
	cmesh.size = Vector3(1.6, 0.6, 2.0)
	cabin.mesh = cmesh
	cabin.position = Vector3(0, 1.45, -0.2)
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color(0.12, 0.14, 0.18)
	cmat.metallic = 0.4
	cmat.roughness = 0.2
	cabin.material_override = cmat
	add_child(cabin)

	# Wheels (front steer, rear drive).
	_fl = _make_wheel(Vector3(-0.95, 0.45, -1.4), true, false)
	_fr = _make_wheel(Vector3(0.95, 0.45, -1.4), true, false)
	_rl = _make_wheel(Vector3(-0.95, 0.45, 1.4), false, true)
	_rr = _make_wheel(Vector3(0.95, 0.45, 1.4), false, true)


func _make_wheel(pos: Vector3, steer: bool, drive: bool) -> VehicleWheel3D:
	var w := VehicleWheel3D.new()
	w.position = pos
	w.use_as_steering = steer
	w.use_as_traction = drive
	w.wheel_radius = 0.45
	w.wheel_rest_length = 0.45
	w.suspension_stiffness = 40.0
	w.suspension_travel = 0.25
	w.damping_compression = 0.6
	w.damping_relaxation = 0.8
	w.wheel_friction_slip = 1.6
	w.wheel_roll_influence = 0.2
	add_child(w)

	# Wheel visual: cylinder with axis along X (VehicleWheel roll axis).
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.45
	cyl.bottom_radius = 0.45
	cyl.height = 0.3
	mi.mesh = cyl
	mi.rotation_degrees.z = 90.0
	var wmat := StandardMaterial3D.new()
	wmat.albedo_color = Color(0.07, 0.07, 0.08)
	wmat.metallic = 0.4
	wmat.roughness = 0.55
	mi.material_override = wmat
	w.add_child(mi)
	return w


func _physics_process(_delta: float) -> void:
	if not occupied:
		# Idle: gentle brake so parked cars don't roll.
		_rl.brake = 5.0
		_rr.brake = 5.0
		return

	# Steering (A/D), smoothed.
	var steer_input := Input.get_action_strength("move_left") - Input.get_action_strength("move_right")
	# Reverse steering feel when backing up.
	var fwd := -global_transform.basis.z.dot(linear_velocity)
	var steer_target := steer_input * MAX_STEER
	if fwd < -1.0:
		steer_target = -steer_target
	_steer_cur = lerp(_steer_cur, steer_target, STEER_SPEED * _delta)
	_fl.steering = _steer_cur
	_fr.steering = _steer_cur

	# Throttle (W forward / S reverse-brake).
	var throttle := Input.get_action_strength("move_forward") - Input.get_action_strength("move_back")
	var handbrake := Input.is_action_pressed("handbrake")

	_rl.engine_force = 0.0
	_rr.engine_force = 0.0
	_rl.brake = 0.0
	_rr.brake = 0.0
	_fl.brake = 0.0
	_fr.brake = 0.0

	if handbrake:
		_rl.brake = HANDBRAKE_FORCE
		_rr.brake = HANDBRAKE_FORCE
	elif throttle > 0.01:
		if fwd < MAX_SPEED:
			_rl.engine_force = throttle * ENGINE_FORCE
			_rr.engine_force = throttle * ENGINE_FORCE
	elif throttle < -0.01:
		# Brake first if moving forward, then reverse.
		if fwd > 1.0:
			_rl.brake = BRAKE_FORCE
			_rr.brake = BRAKE_FORCE
			_fl.brake = BRAKE_FORCE * 0.6
			_fr.brake = BRAKE_FORCE * 0.6
		elif fwd > -MAX_REVERSE_SPEED:
			_rl.engine_force = throttle * REVERSE_FORCE
			_rr.engine_force = throttle * REVERSE_FORCE
	else:
		# Engine braking.
		_rl.brake = 6.0
		_rr.brake = 6.0


func set_body_color(color: Color) -> void:
	if _body_mesh and _body_mesh.material_override is StandardMaterial3D:
		(_body_mesh.material_override as StandardMaterial3D).albedo_color = color


func enter_vehicle(p: CharacterBody3D) -> void:
	occupied = true
	_driver = p
	_orig_parent = p.get_parent()
	_orig_parent.remove_child(p)
	add_child(p)
	p.position = Vector3(0, -5.0, 0)
	p.visible = false
	World.current_vehicle = self
	World.player_in_vehicle = true
	World.set_prompt("")
	print("[Car] entered %s" % name)
	if World.has_signal("vehicle_entered"):
		World.emit_signal("vehicle_entered", self)


func exit_vehicle() -> void:
	if not occupied:
		return
	occupied = false
	var p: CharacterBody3D = _driver
	_driver = null
	if p:
		var exit_pos := global_position + (global_transform.basis.x.normalized() * 2.2) + Vector3.UP * 0.5
		remove_child(p)
		_orig_parent.add_child(p)
		p.global_position = exit_pos
		p.visible = true
		p.velocity = Vector3.ZERO
	World.current_vehicle = null
	World.player_in_vehicle = false
	World.set_prompt("")
	print("[Car] exited %s" % name)
	if World.has_signal("vehicle_exited"):
		World.emit_signal("vehicle_exited")
