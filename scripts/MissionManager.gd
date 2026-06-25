extends Node
## Mission flow: go to marker -> enter vehicle -> drive to destination ->
## trigger event -> complete. Drives HUD objective text via World.set_mission.

enum State { IDLE, GO_TO_VEHICLE, DRIVE_TO_DEST, EVENT, COMPLETE }

const ARRIVE_DIST := 7.0

var state: int = State.IDLE
var _start_pos: Vector3
var _dest_pos: Vector3
var _marker: Node3D
var _hint_timer := 0.0


func _ready() -> void:
	World.vehicle_entered.connect(_on_vehicle_entered)
	World.vehicle_exited.connect(_on_vehicle_exited)
	# Start slightly after world is built so vehicles exist.
	call_deferred("_start_mission")


func _start_mission() -> void:
	# Start marker at the player's car (named CarPlayer).
	var car := _find_car("CarPlayer")
	if car:
		_start_pos = car.global_position
	else:
		_start_pos = Vector3(0, 0, 25)
	_dest_pos = Vector3(-25, 0, -25)  # far intersection corner
	_spawn_marker(_start_pos, Color(0.2, 1.0, 0.4))
	state = State.GO_TO_VEHICLE
	World.set_mission("Reach the green marker and enter the car (E)")
	print("[Mission] started: go to vehicle at %s" % _start_pos)


func _process(_delta: float) -> void:
	match state:
		State.GO_TO_VEHICLE:
			if World.player and World.player.global_position.distance_to(_start_pos) < ARRIVE_DIST:
				World.show_hint("Enter the car: press E")
		State.DRIVE_TO_DEST:
			if World.player_in_vehicle and World.current_vehicle:
				var d := World.current_vehicle.global_position.distance_to(_dest_pos)
				if d < ARRIVE_DIST:
					_trigger_event()
		State.EVENT:
			_hint_timer -= _delta
			if _hint_timer <= 0:
				_complete()


func _on_vehicle_entered(_v: VehicleBody3D) -> void:
	if state == State.GO_TO_VEHICLE:
		_clear_marker()
		_spawn_marker(_dest_pos, Color(1.0, 0.85, 0.1))
		state = State.DRIVE_TO_DEST
		World.set_mission("Drive to the yellow destination marker")
		print("[Mission] driving to destination %s" % _dest_pos)


func _on_vehicle_exited() -> void:
	if state == State.DRIVE_TO_DEST:
		World.show_hint("Re-enter a car to continue the mission")


func _trigger_event() -> void:
	state = State.EVENT
	_hint_timer = 2.0
	World.set_mission("Package delivered — someone noticed you...")
	World.add_wanted(1)
	World.show_hint("Delivery complete! Heat +1")
	print("[Mission] event triggered at destination")


func _complete() -> void:
	state = State.COMPLETE
	_clear_marker()
	World.set_mission("Mission complete — free roam. (Press R to reset)")
	World.show_hint("Mission complete!")
	print("[Mission] complete")


func _spawn_marker(pos: Vector3, color: Color) -> void:
	_clear_marker()
	_marker = Node3D.new()
	var beam := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.6
	cyl.bottom_radius = 0.6
	cyl.height = 12.0
	beam.mesh = cyl
	beam.position = Vector3(0, 6, 0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 1.5
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color.a = 0.6
	beam.material_override = mat
	_marker.add_child(beam)
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = 1.5
	light.omni_range = 14.0
	light.position.y = 2.0
	_marker.add_child(light)
	_marker.add_to_group("mission_markers")
	get_tree().current_scene.add_child(_marker)
	_marker.global_position = pos


func _clear_marker() -> void:
	if _marker:
		_marker.queue_free()
		_marker = null


func _find_car(car_name: String) -> VehicleBody3D:
	for v in get_tree().get_nodes_in_group("vehicles"):
		if v.name == car_name:
			return v
	return null
