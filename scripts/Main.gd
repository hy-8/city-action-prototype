extends Node3D
## Main scene root. Orchestrates construction of the world and wires systems.
## All child nodes are built procedurally in code so the project is verifiable
## through logs and source files (text-based workflow, per project rules).

const PlayerScript := preload("res://scripts/Player.gd")
const CameraRigScript := preload("res://scripts/ThirdPersonCamera.gd")
const CityBuilderScript := preload("res://scripts/CityBuilder.gd")
const DayNightScript := preload("res://scripts/DayNight.gd")
const HUDScript := preload("res://scripts/HUD.gd")
const MissionManagerScript := preload("res://scripts/MissionManager.gd")
const WantedSystemScript := preload("res://scripts/WantedSystem.gd")
const CarScript := preload("res://scripts/Car.gd")
const PedestrianScript := preload("res://scripts/Pedestrian.gd")
const TrafficCarScript := preload("res://scripts/TrafficCar.gd")

var sun: DirectionalLight3D
var env: WorldEnvironment
var city: Node3D
var player: CharacterBody3D
var camera_rig: Node3D
var hud: CanvasLayer
var day_night: Node
var mission_manager: Node
var wanted_system: Node

var _frame_log_timer := 0.0


func _ready() -> void:
	randomize()
	_build_environment()
	_build_world()
	_build_player()
	_build_camera()
	_build_systems()
	_spawn_initial_vehicles()
	_spawn_npcs()
	_log_startup()


func _build_environment() -> void:
	# Sky / atmosphere environment with mid-realistic PBR + post-processing.
	env = WorldEnvironment.new()
	var er := Environment.new()
	er.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.20, 0.42, 0.68)
	sky_mat.sky_horizon_color = Color(0.72, 0.74, 0.78)
	sky_mat.ground_bottom_color = Color(0.08, 0.08, 0.10)
	sky_mat.ground_horizon_color = Color(0.30, 0.30, 0.32)
	sky_mat.sun_angle_max = 30.0
	sky_mat.sun_curve = 0.15
	sky.sky_material = sky_mat
	er.sky = sky
	er.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	er.ambient_light_energy = 0.6
	er.tonemap_mode = Environment.TONE_MAPPER_ACES
	er.tonemap_exposure = 1.0
	# Soft bloom: lit windows and bulbs get a gentle glow, doesn't crush FPS.
	er.glow_enabled = true
	er.glow_intensity = 0.35
	er.glow_strength = 1.0
	er.glow_bloom = 0.25
	er.glow_hdr_threshold = 1.0
	# SSAO for grounding / contact shadows; cheap radius.
	er.ssao_enabled = true
	er.ssao_radius = 1.0
	er.ssao_intensity = 1.0
	er.ssao_power = 1.5
	# Subtle distance fog.
	er.fog_enabled = true
	er.fog_light_color = Color(0.65, 0.70, 0.75)
	er.fog_density = 0.004
	# Volumetric fog for night atmosphere / light shafts (DayNight adjusts).
	er.volumetric_fog_enabled = true
	er.volumetric_fog_density = 0.008
	er.volumetric_fog_length = 80.0
	er.volumetric_fog_albedo = Color(0.70, 0.75, 0.80)
	env.environment = er
	add_child(env)

	# Sun (controlled by DayNight).
	sun = DirectionalLight3D.new()
	sun.light_energy = 1.0
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 120.0
	add_child(sun)


func _build_world() -> void:
	# City builder creates ground, roads, buildings, props.
	city = Node3D.new()
	city.name = "City"
	city.set_script(CityBuilderScript)
	add_child(city)
	World.city = city


func _build_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Player"
	player.set_script(PlayerScript)
	player.position = Vector3(0, 1.0, 8.0)
	add_child(player)
	World.player = player


func _build_camera() -> void:
	camera_rig = Node3D.new()
	camera_rig.name = "CameraRig"
	camera_rig.set_script(CameraRigScript)
	add_child(camera_rig)
	World.camera_rig = camera_rig


func _build_systems() -> void:
	# Day/night cycle drives sun + environment.
	day_night = Node.new()
	day_night.name = "DayNight"
	day_night.set_script(DayNightScript)
	day_night.sun = sun
	day_night.environment = env
	add_child(day_night)

	# Wanted/police system.
	wanted_system = Node.new()
	wanted_system.name = "WantedSystem"
	wanted_system.set_script(WantedSystemScript)
	add_child(wanted_system)

	# Mission system.
	mission_manager = Node.new()
	mission_manager.name = "MissionManager"
	mission_manager.set_script(MissionManagerScript)
	add_child(mission_manager)

	# HUD (UI overlay).
	hud = CanvasLayer.new()
	hud.name = "HUD"
	hud.set_script(HUDScript)
	add_child(hud)


func _log_startup() -> void:
	print("========================================")
	print("[Main] City Action Prototype started")
	print("[Main] Godot version: ", Engine.get_version_info()["string"])
	print("[Main] Player at: ", player.position)
	print("[Main] Systems: DayNight, WantedSystem, MissionManager, HUD")
	print("[Main] Controls:")
	print("   ON FOOT: WASD move | Shift run | Space jump | E enter vehicle")
	print("   DRIVING: W/S throttle | A/D steer | Space handbrake | E exit")
	print("   Camera: arrows or click-drag | T toggle time | R reset")
	print("   Debug: B +wanted | V clear wanted")
	print("========================================")


func _spawn_initial_vehicles() -> void:
	# Player's car on the nearest horizontal road, facing along +X.
	_spawn_car(Vector3(0, 1.0, 25.0), deg_to_rad(-90.0), Color(0.85, 0.15, 0.18), "CarPlayer")
	# A couple of parked cars on vertical roads.
	_spawn_car(Vector3(25.0, 1.0, -10.0), deg_to_rad(0.0), Color(0.2, 0.4, 0.8), "CarParked1")
	_spawn_car(Vector3(-25.0, 1.0, 15.0), deg_to_rad(0.0), Color(0.95, 0.95, 0.9), "CarParked2")
	print("[Main] Spawned %d vehicles" % get_tree().get_nodes_in_group("vehicles").size())


func _spawn_car(pos: Vector3, rot_y: float, color: Color, car_name: String) -> VehicleBody3D:
	var car := VehicleBody3D.new()
	car.set_script(CarScript)
	car.name = car_name
	car.position = pos
	car.rotation.y = rot_y
	add_child(car)
	car.set_body_color(color)
	return car


func _spawn_npcs() -> void:
	const PED_COUNT := 10
	const TRAFFIC_COUNT := 4
	var rng := RandomNumberGenerator.new()
	rng.seed = 1337
	for i in PED_COUNT:
		var p := CharacterBody3D.new()
		p.set_script(PedestrianScript)
		p.position = Vector3(rng.randf_range(-70, 70), 1.0, rng.randf_range(-70, 70))
		add_child(p)
	for i in TRAFFIC_COUNT:
		var t := CharacterBody3D.new()
		t.set_script(TrafficCarScript)
		t.position = Vector3(rng.randf_range(-70, 70), 1.0, rng.randf_range(-70, 70))
		add_child(t)
	print("[Main] Spawned %d pedestrians, %d traffic cars" % [PED_COUNT, TRAFFIC_COUNT])


func _process(delta: float) -> void:
	# Periodic status log every ~5s for text-based debugging.
	_frame_log_timer += delta
	if _frame_log_timer >= 5.0:
		_frame_log_timer = 0.0
		var veh := "on-foot"
		if World.player_in_vehicle and World.current_vehicle:
			veh = "driving %s @ %.0f km/h" % [World.current_vehicle.name,
					World.current_vehicle.linear_velocity.length() * 3.6]
		print("[Main] t=%.1f pos=%s %s wanted=%d time=%.1fh fps=%.0f" % [
			Time.get_ticks_msec() / 1000.0,
			_player_pos_str(),
			veh, World.wanted_level, World.time_of_day, Engine.get_frames_per_second()])


func _player_pos_str() -> String:
	if World.player_in_vehicle and World.current_vehicle:
		return str(World.current_vehicle.position)
	return str(player.position)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("debug_reset"):
		_reset_player()
	elif event.is_action_pressed("toggle_time"):
		# Snap time forward by 6 hours for quick testing.
		World.set_time(World.time_of_day + 6.0)
		print("[Main] Time -> %.1fh" % World.time_of_day)
	elif event.is_action_pressed("debug_wanted"):
		World.add_wanted(1)
		print("[Main] Debug: wanted -> %d" % World.wanted_level)
	elif event.is_action_pressed("debug_clear_wanted"):
		World.set_wanted(0)
		print("[Main] Debug: wanted cleared")


func _reset_player() -> void:
	if World.player_in_vehicle and World.current_vehicle:
		World.current_vehicle.exit_vehicle()
	player.position = Vector3(0, 1.0, 8.0)
	player.velocity = Vector3.ZERO
	print("[Main] Player reset to spawn")
