extends Node
## Wanted/police system. Maintains a number of police units equal to the wanted
## level, spawns them near the player, and decays the wanted level when the
## player evades all police for a few seconds.

const POLICE_PER_LEVEL := 1
const SPAWN_MIN_DIST := 22.0
const SPAWN_MAX_DIST := 34.0
const EVADE_DIST := 28.0
const EVADE_TIME := 8.0

const PoliceScript := preload("res://scripts/Police.gd")

var _police: Array[CharacterBody3D] = []
var _evade_timer := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	World.wanted_changed.connect(_on_wanted)
	print("[Wanted] ready")


func _on_wanted(level: int) -> void:
	_adjust_police(level)
	if level == 0:
		print("[Wanted] cleared")
	else:
		print("[Wanted] level %d -> %d police active" % [level, _police.size()])


func _process(delta: float) -> void:
	if World.wanted_level <= 0:
		_evade_timer = 0.0
		return

	# Decay if no police is close to the player.
	var player_pos := _player_pos()
	var any_near := false
	for p in _police:
		if is_instance_valid(p) and p.global_position.distance_to(player_pos) < EVADE_DIST:
			any_near = true
			break
	if not any_near:
		_evade_timer += delta
		if _evade_timer >= EVADE_TIME:
			_evade_timer = 0.0
			World.set_wanted(World.wanted_level - 1)
			World.show_hint("You lost them — wanted -1")
	else:
		_evade_timer = 0.0


func _adjust_police(level: int) -> void:
	var desired := level * POLICE_PER_LEVEL
	while _police.size() < desired:
		_spawn_police()
	while _police.size() > desired:
		var p: CharacterBody3D = _police.pop_back()
		if is_instance_valid(p):
			p.queue_free()


func _spawn_police() -> void:
	var p := CharacterBody3D.new()
	p.set_script(PoliceScript)
	var origin := _player_pos()
	var ang := _rng.randf_range(0, TAU)
	var r := _rng.randf_range(SPAWN_MIN_DIST, SPAWN_MAX_DIST)
	p.position = origin + Vector3(cos(ang), 0.5, sin(ang)) * r
	get_tree().current_scene.add_child(p)
	_police.append(p)


func _player_pos() -> Vector3:
	if World.player_in_vehicle and World.current_vehicle:
		return World.current_vehicle.global_position
	if World.player:
		return World.player.global_position
	return Vector3.ZERO
