extends Node3D
## 4-way traffic light at an intersection. Two poles (NS-facing and EW-facing)
## cycle in lockstep: NS green/yellow while EW is red, then EW green/yellow.
## TrafficCar queries is_red_for(is_ns) to decide whether to brake.

const GREEN_TIME := 5.0
const YELLOW_TIME := 1.0

enum State { GREEN, YELLOW, RED }

var _state_ns: int = State.GREEN
var _state_ew: int = State.RED
var _timer: float = 0.0

# 3 light meshes per direction: [red, yellow, green]
var _lights_ns: Array = []
var _lights_ew: Array = []


func _ready() -> void:
	add_to_group("traffic_lights")
	_build()
	_update_lights()


func _build() -> void:
	# NS-facing pole on the +X side of the intersection.
	_lights_ns = _make_pole(Vector3(4.5, 0, 0))
	# EW-facing pole on the +Z side of the intersection.
	_lights_ew = _make_pole(Vector3(0, 0, 4.5))


func _make_pole(offset: Vector3) -> Array:
	var lights: Array = []
	# Pole.
	var pole_mi := MeshInstance3D.new()
	var pole_mesh := CylinderMesh.new()
	pole_mesh.top_radius = 0.08
	pole_mesh.bottom_radius = 0.12
	pole_mesh.height = 5.0
	pole_mi.mesh = pole_mesh
	pole_mi.material_override = _mat(Color(0.15, 0.15, 0.18), 0.7, 0.4)
	pole_mi.position = offset + Vector3(0, 2.5, 0)
	add_child(pole_mi)

	# Light housing.
	var box_mi := MeshInstance3D.new()
	var box_mesh := BoxMesh.new()
	box_mesh.size = Vector3(0.4, 1.2, 0.3)
	box_mi.mesh = box_mesh
	box_mi.material_override = _mat(Color(0.05, 0.05, 0.06), 0.6, 0.5)
	box_mi.position = offset + Vector3(0, 5.3, 0)
	add_child(box_mi)

	# 3 emissive spheres: red (top), yellow (mid), green (bottom).
	var colors := [Color(0.9, 0.1, 0.1), Color(0.9, 0.7, 0.1), Color(0.1, 0.8, 0.2)]
	for i in 3:
		var light_mi := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 0.13
		sphere.height = 0.26
		light_mi.mesh = sphere
		var mat := _mat(colors[i], 0.0, 0.3)
		mat.emission_enabled = true
		mat.emission = colors[i]
		mat.emission_energy_multiplier = 0.0
		light_mi.material_override = mat
		light_mi.position = offset + Vector3(0, 5.75 - i * 0.4, 0.20)
		add_child(light_mi)
		lights.append(light_mi)

	return lights


func _mat(color: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metallic
	m.roughness = roughness
	return m


func _process(delta: float) -> void:
	_timer += delta
	if _state_ns == State.GREEN and _timer >= GREEN_TIME:
		_state_ns = State.YELLOW
		_timer = 0.0
	elif _state_ns == State.YELLOW and _timer >= YELLOW_TIME:
		_state_ns = State.RED
		_state_ew = State.GREEN
		_timer = 0.0
	elif _state_ew == State.GREEN and _timer >= GREEN_TIME:
		_state_ew = State.YELLOW
		_timer = 0.0
	elif _state_ew == State.YELLOW and _timer >= YELLOW_TIME:
		_state_ew = State.RED
		_state_ns = State.GREEN
		_timer = 0.0
	_update_lights()


func _update_lights() -> void:
	if _lights_ns.size() == 3:
		_set_emission(_lights_ns[0], _state_ns == State.RED)
		_set_emission(_lights_ns[1], _state_ns == State.YELLOW)
		_set_emission(_lights_ns[2], _state_ns == State.GREEN)
	if _lights_ew.size() == 3:
		_set_emission(_lights_ew[0], _state_ew == State.RED)
		_set_emission(_lights_ew[1], _state_ew == State.YELLOW)
		_set_emission(_lights_ew[2], _state_ew == State.GREEN)


func _set_emission(mi: MeshInstance3D, on: bool) -> void:
	if mi and mi.material_override is StandardMaterial3D:
		(mi.material_override as StandardMaterial3D).emission_energy_multiplier = 2.5 if on else 0.0


## True if this light is red or yellow for the given direction.
func is_red_for(is_ns: bool) -> bool:
	if is_ns:
		return _state_ns == State.RED or _state_ns == State.YELLOW
	return _state_ew == State.RED or _state_ew == State.YELLOW


## For HUD/debug: "green" / "yellow" / "red".
func state_for(is_ns: bool) -> String:
	var s: int = _state_ns if is_ns else _state_ew
	match s:
		State.GREEN: return "green"
		State.YELLOW: return "yellow"
		_: return "red"
