extends Node
## Global world state singleton (autoload "World").
## Holds cross-system references and signals so systems can talk without hard links.

# --- core references (assigned by Main.gd) ---
var player: CharacterBody3D
var camera_rig: Node3D
var city: Node3D

# --- vehicle state ---
var current_vehicle: VehicleBody3D = null
var player_in_vehicle: bool = false

# --- gameplay state ---
var wanted_level: int = 0
var time_of_day: float = 8.0  # hours in [0,24)

# --- signals ---
signal wanted_changed(level: int)
signal time_changed(hours: float)
signal vehicle_entered(vehicle: VehicleBody3D)
signal vehicle_exited()
signal mission_updated(text: String)
signal prompt_changed(text: String)
signal hint_message(text: String)


func set_wanted(level: int) -> void:
	level = clamp(level, 0, 3)
	if level != wanted_level:
		wanted_level = level
		emit_signal("wanted_changed", level)


func add_wanted(amount: int = 1) -> void:
	set_wanted(wanted_level + amount)


func set_time(hours: float) -> void:
	time_of_day = fposmod(hours, 24.0)
	emit_signal("time_changed", time_of_day)


func set_prompt(text: String) -> void:
	emit_signal("prompt_changed", text)


func set_mission(text: String) -> void:
	emit_signal("mission_updated", text)


func show_hint(text: String) -> void:
	emit_signal("hint_message", text)
