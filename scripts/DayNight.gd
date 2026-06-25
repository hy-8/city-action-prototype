extends Node
## Simple day/night cycle. Advances time and rotates the sun + tweaks sky/light.

const CYCLE_SECONDS := 180.0  # full 24h in 3 minutes (adjustable)

var sun: DirectionalLight3D
var environment: WorldEnvironment

var _sky_mat: ProceduralSkyMaterial


func _ready() -> void:
	if environment and environment.environment and environment.environment.sky:
		_sky_mat = environment.environment.sky.sky_material
	World.time_changed.connect(_on_time_changed)
	# Apply initial state.
	_apply(World.time_of_day)


func _process(delta: float) -> void:
	World.set_time(World.time_of_day + (24.0 / CYCLE_SECONDS) * delta)


func _on_time_changed(hours: float) -> void:
	_apply(hours)


func _apply(hours: float) -> void:
	if not sun:
		return
	# Sun angle: at 6h sun rises (east), 12h overhead, 18h sets, 0/24 midnight (below).
	var t := hours / 24.0
	var ang := t * TAU - PI / 2.0  # 6h -> 0 (horizon east)
	var dir := Vector3(sin(ang), -cos(ang), 0.25).normalized()
	# DirectionalLight points toward target; rotation set via look direction.
	sun.global_position = Vector3(0, 60, 0)
	sun.look_at(sun.global_position + dir, Vector3.UP)

	# Daylight factor: 1 at noon, 0 at midnight, smoothed.
	var elev: float = clamp(-dir.y, -1.0, 1.0)  # negative dir.y = sun above
	var day: float = clamp(elev, 0.0, 1.0)
	day = float(smoothstep(0.0, 0.25, day))
	sun.light_energy = lerp(0.05, 1.3, day)
	sun.light_color = lerp(Color(0.35, 0.45, 0.75), Color(1.0, 0.95, 0.85), day)

	# Ambient + sky color shift.
	if environment and environment.environment:
		var er := environment.environment
		er.ambient_light_energy = lerp(0.20, 0.75, day)
		er.ambient_light_color = lerp(Color(0.30, 0.35, 0.55), Color(0.85, 0.85, 0.95), day)
		# Denser fog at night so street lights punch through.
		er.volumetric_fog_density = lerp(0.012, 0.005, day)
		er.fog_density = lerp(0.008, 0.003, day)
	if _sky_mat:
		_sky_mat.sun_angle_max = 35.0
		_sky_mat.sky_top_color = lerp(Color(0.04, 0.06, 0.16), Color(0.20, 0.42, 0.68), day)
		_sky_mat.sky_horizon_color = lerp(Color(0.12, 0.14, 0.22), Color(0.72, 0.74, 0.78), day)

	# Street lights: 0.15 at noon, 1.6 at midnight (DayNight drives the group).
	var night := 1.0 - day
	for light in get_tree().get_nodes_in_group("street_lights"):
		if light is OmniLight3D:
			light.light_energy = lerp(0.15, 1.6, night)
