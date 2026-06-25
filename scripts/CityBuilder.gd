extends Node3D
## Procedurally builds a small original city district: ground, roads, sidewalks,
## buildings, street lights and simple props. All geometry is placeholder.

const CELL := 50.0          # block + road pitch
const BLOCK := 40.0         # buildable block size
const ROAD_W := 10.0        # road width (= CELL - BLOCK)
const GRID_N := 3           # GRID_N x GRID_N blocks
const SIDEWALK_H := 0.2

const ProceduralTexturesScript := preload("res://scripts/ProceduralTextures.gd")
var _ptx := ProceduralTexturesScript.new()

# Road graph for traffic/pedestrian AI (assigned in _ready).
var intersections: Array[Vector3] = []
var road_segments: Array[Dictionary] = []

var _mats: Dictionary


func _ready() -> void:
	_init_materials()
	_build_ground()
	_build_roads()
	for ix in range(GRID_N):
		for iz in range(GRID_N):
			_build_block(_cell_origin(ix, iz))
	_build_street_lights()
	_build_traffic_lights()
	print("[City] Built %d blocks, %d intersections, %d road segments" % [
		GRID_N * GRID_N, intersections.size(), road_segments.size()])


func _cell_origin(ix: int, iz: int) -> Vector3:
	# Center the grid on origin.
	var off := (GRID_N - 1) * 0.5 * CELL
	return Vector3(ix * CELL - off, 0.0, iz * CELL - off)


func _intersection_pos(ix: int, iz: int) -> Vector3:
	# Intersections sit at cell corners -> (GRID_N+1) x (GRID_N+1).
	var off := (GRID_N) * 0.5 * CELL
	return Vector3(ix * CELL - off, 0.0, iz * CELL - off)


func _init_materials() -> void:
	# Ground: dark noisy earth.
	_mats["ground"] = _pbr(_ptx.make_concrete_texture(1, Color(0.13, 0.15, 0.11)),
			0.0, 0.95)
	# Road: asphalt with dashed yellow center line.
	_mats["road"] = _pbr(_ptx.make_road_with_lane(2), 0.0, 0.85)
	# Sidewalk: light grey concrete.
	_mats["sidewalk"] = _pbr(_ptx.make_concrete_texture(3, Color(0.55, 0.55, 0.58)),
			0.0, 0.78)
	# Lane line color (kept for compatibility).
	_mats["line"] = _pbr(null, 0.0, 0.5, Color(0.95, 0.90, 0.55))

	# 5 building palettes with unique window textures. Each texture bakes in the
	# wall color, so a building picks one of 5 and gets matching windows.
	var bcolors: Array[Color] = [
		Color(0.65, 0.58, 0.50),  # warm beige
		Color(0.50, 0.52, 0.55),  # cool grey
		Color(0.72, 0.62, 0.52),  # tan
		Color(0.58, 0.50, 0.55),  # mauve
		Color(0.45, 0.52, 0.55),  # teal-grey
	]
	var btex: Array[Texture2D] = []
	for i in bcolors.size():
		btex.append(_ptx.make_window_texture(100 + i, bcolors[i], 0.32))
	_mats["building_tex"] = btex
	_mats["roof"] = _pbr(_ptx.make_concrete_texture(7, Color(0.30, 0.30, 0.32)),
			0.4, 0.6)
	_mats["prop_metal"] = _pbr(null, 0.65, 0.45, Color(0.18, 0.18, 0.20))
	_mats["prop_wood"] = _pbr(null, 0.0, 0.75, Color(0.38, 0.24, 0.14))
	_mats["lamp"] = _pbr(null, 0.65, 0.4, Color(0.25, 0.25, 0.27))


func _pbr(tex: Texture2D, metallic: float, roughness: float,
		albedo: Color = Color.WHITE, emissive: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	if tex:
		m.albedo_texture = tex
	m.albedo_color = albedo
	m.metallic = metallic
	m.metallic_specular = 0.5
	m.roughness = roughness
	if emissive:
		m.emission_enabled = true
		m.emission = Color(1.0, 0.85, 0.5)
		m.emission_energy_multiplier = 1.5
	return m


func _build_ground() -> void:
	var size := GRID_N * CELL + ROAD_W * 4
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(size, size)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mats["ground"]
	add_child(mi)
	# Collision so the player has a floor.
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(size, 1.0, size)
	col.shape = shape
	col.position.y = -0.5
	var sb := StaticBody3D.new()
	sb.add_child(col)
	add_child(sb)


func _build_roads() -> void:
	var span := GRID_N * CELL
	var road_mesh := BoxMesh.new()
	road_mesh.size = Vector3(span + ROAD_W, 0.02, ROAD_W)
	# Horizontal roads (along X) at each intersection row.
	for iz in range(GRID_N + 1):
		var p := _intersection_pos(0, iz)
		_place_box(road_mesh, _mats["road"], Vector3(0, 0.01, p.z), Vector3.ZERO)
	# Vertical roads (along Z).
	var road_mesh_v := BoxMesh.new()
	road_mesh_v.size = Vector3(ROAD_W, 0.02, span + ROAD_W)
	for ix in range(GRID_N + 1):
		var p := _intersection_pos(ix, 0)
		_place_box(road_mesh_v, _mats["road"], Vector3(p.x, 0.01, 0), Vector3.ZERO)

	# Record intersections + segments for AI.
	for ix in range(GRID_N + 1):
		for iz in range(GRID_N + 1):
			intersections.append(_intersection_pos(ix, iz))
	for ix in range(GRID_N + 1):
		for iz in range(GRID_N):
			road_segments.append({"a": _intersection_pos(ix, iz), "b": _intersection_pos(ix, iz + 1), "axis": "z"})
	for iz in range(GRID_N + 1):
		for ix in range(GRID_N):
			road_segments.append({"a": _intersection_pos(ix, iz), "b": _intersection_pos(ix + 1, iz), "axis": "x"})


func _build_block(origin: Vector3) -> void:
	# Sidewalk slab covering the block.
	var sw_mesh := BoxMesh.new()
	sw_mesh.size = Vector3(BLOCK, SIDEWALK_H, BLOCK)
	_place_box(sw_mesh, _mats["sidewalk"], origin + Vector3(0, SIDEWALK_H / 2, 0), Vector3.ZERO)

	# A few buildings inside the block, leaving a margin.
	var margin := 4.0
	var inner := BLOCK - margin * 2
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(str(origin))
	# Subdivide block into 2x2 building plots.
	var half := inner * 0.5
	var plots := [
		Vector2(-half * 0.5, -half * 0.5),
		Vector2(half * 0.5, -half * 0.5),
		Vector2(-half * 0.5, half * 0.5),
		Vector2(half * 0.5, half * 0.5),
	]
	var btex: Array = _mats["building_tex"]
	for pv in plots:
		var w := half * 0.42 + rng.randf_range(-2.0, 2.0)
		var d := half * 0.42 + rng.randf_range(-2.0, 2.0)
		var h := rng.randf_range(8.0, 28.0)
		var bpos := origin + Vector3(pv.x, h / 2, pv.y)
		var bmesh := BoxMesh.new()
		bmesh.size = Vector3(w, h, d)
		# Per-building material clones the shared texture so UVs can be tuned
		# per-building without affecting siblings.
		var bmat := _pbr(btex[rng.randi() % btex.size()], 0.0, 0.78)
		bmat.uv1_scale = Vector3(max(1.0, w * 0.4), max(1.0, h * 0.4), 1.0)
		_place_box(bmesh, bmat, bpos, Vector3.ZERO, true)

		# 35% chance of a rooftop water tank / utility box.
		if rng.randf() < 0.35:
			var tank_h := rng.randf_range(0.8, 1.6)
			var tank_w := w * rng.randf_range(0.18, 0.32)
			var tank_d := d * rng.randf_range(0.18, 0.32)
			var tank_pos := bpos + Vector3(
					rng.randf_range(-w * 0.25, w * 0.25),
					h * 0.5 + tank_h * 0.5,
					rng.randf_range(-d * 0.25, d * 0.25))
			var tank_mesh := BoxMesh.new()
			tank_mesh.size = Vector3(tank_w, tank_h, tank_d)
			_place_box(tank_mesh, _mats["roof"], tank_pos, Vector3.ZERO)

	_build_props(origin, rng)


## Sidewalk props scattered inside the block: bench, trash can, planter, mailbox.
## rng is shared with the building step so positions are deterministic per block.
func _build_props(origin: Vector3, rng: RandomNumberGenerator) -> void:
	var margin := 5.0
	var inner := BLOCK - margin * 2
	var half := inner * 0.5
	var wood: Material = _mats["prop_wood"]
	var metal: Material = _mats["prop_metal"]

	# Bench.
	if rng.randf() < 0.65:
		var bx := rng.randf_range(-half, half)
		var bz := -half + 1.2
		var bpos := origin + Vector3(bx, 0, bz)
		var seat := MeshInstance3D.new()
		var seat_mesh := BoxMesh.new()
		seat_mesh.size = Vector3(1.6, 0.08, 0.5)
		seat.mesh = seat_mesh
		seat.material_override = wood
		seat.position = bpos + Vector3(0, 0.45, 0)
		add_child(seat)
		for sx in [-1, 1]:
			var leg := MeshInstance3D.new()
			var leg_mesh := BoxMesh.new()
			leg_mesh.size = Vector3(0.08, 0.4, 0.4)
			leg.mesh = leg_mesh
			leg.material_override = metal
			leg.position = bpos + Vector3(sx * 0.7, 0.2, 0)
			add_child(leg)

	# Trash can.
	if rng.randf() < 0.55:
		var cx := rng.randf_range(-half, half)
		var cz := half - 1.2
		var cpos := origin + Vector3(cx, 0, cz)
		var can := MeshInstance3D.new()
		var can_mesh := CylinderMesh.new()
		can_mesh.top_radius = 0.3
		can_mesh.bottom_radius = 0.28
		can_mesh.height = 0.9
		can.mesh = can_mesh
		can.material_override = metal
		can.position = cpos + Vector3(0, 0.45, 0)
		add_child(can)

	# Planter (box + green sphere "shrub").
	if rng.randf() < 0.5:
		var px := -half + 1.5
		var pz := rng.randf_range(-half, half)
		var ppos := origin + Vector3(px, 0, pz)
		var planter := MeshInstance3D.new()
		var planter_mesh := BoxMesh.new()
		planter_mesh.size = Vector3(0.8, 0.5, 0.8)
		planter.mesh = planter_mesh
		planter.material_override = _pbr(null, 0.0, 0.85, Color(0.42, 0.32, 0.24))
		planter.position = ppos + Vector3(0, 0.25, 0)
		add_child(planter)
		var shrub := MeshInstance3D.new()
		var shrub_mesh := SphereMesh.new()
		shrub_mesh.radius = 0.45
		shrub_mesh.height = 0.85
		shrub.mesh = shrub_mesh
		shrub.material_override = _pbr(null, 0.0, 0.65, Color(0.22, 0.42, 0.20))
		shrub.position = ppos + Vector3(0, 0.7, 0)
		add_child(shrub)

	# Mailbox (post + box).
	if rng.randf() < 0.4:
		var mx := half - 1.5
		var mz := rng.randf_range(-half, half)
		var mpos := origin + Vector3(mx, 0, mz)
		var post := MeshInstance3D.new()
		var post_mesh := CylinderMesh.new()
		post_mesh.top_radius = 0.05
		post_mesh.bottom_radius = 0.06
		post_mesh.height = 1.2
		post.mesh = post_mesh
		post.material_override = metal
		post.position = mpos + Vector3(0, 0.6, 0)
		add_child(post)
		var mbox := MeshInstance3D.new()
		var mbox_mesh := BoxMesh.new()
		mbox_mesh.size = Vector3(0.45, 0.32, 0.65)
		mbox.mesh = mbox_mesh
		mbox.material_override = _pbr(null, 0.4, 0.45, Color(0.30, 0.20, 0.16))
		mbox.position = mpos + Vector3(0, 1.35, 0)
		add_child(mbox)


func _build_street_lights() -> void:
	var pole_mesh := CylinderMesh.new()
	pole_mesh.top_radius = 0.08
	pole_mesh.bottom_radius = 0.12
	pole_mesh.height = 5.0
	var bulb_mesh := SphereMesh.new()
	bulb_mesh.radius = 0.18
	bulb_mesh.height = 0.36
	var bulb_mat := _pbr(null, 0.0, 0.3, Color(1.0, 0.92, 0.70), true)
	for ix in range(GRID_N + 1):
		for iz in range(GRID_N + 1):
			if (ix + iz) % 2 != 0:
				continue
			var p := _intersection_pos(ix, iz)
			p += Vector3(ROAD_W * 0.5, 0, ROAD_W * 0.5)
			# Pole.
			_place_box(pole_mesh, _mats["lamp"], p + Vector3(0, 2.5, 0), Vector3.ZERO)
			# Visible bulb (emissive — picks up bloom at night).
			var bulb_mi := MeshInstance3D.new()
			bulb_mi.mesh = bulb_mesh
			bulb_mi.material_override = bulb_mat
			bulb_mi.position = p + Vector3(0, 4.8, 0)
			add_child(bulb_mi)
			# Actual light source. DayNight drives the energy via the
			# "street_lights" group so the city glows at night, dims by day.
			var light := OmniLight3D.new()
			light.light_color = Color(1.0, 0.85, 0.55)
			light.light_energy = 1.5
			light.omni_range = 14.0
			light.omni_attenuation = 1.5
			light.position = p + Vector3(0, 4.8, 0)
			light.add_to_group("street_lights")
			add_child(light)


const TrafficLightScript := preload("res://scripts/TrafficLight.gd")


func _build_traffic_lights() -> void:
	# Stagger start offset so neighbouring intersections don't cycle in lockstep.
	var rng := RandomNumberGenerator.new()
	rng.seed = 424242
	for ix in range(GRID_N + 1):
		for iz in range(GRID_N + 1):
			var light := Node3D.new()
			light.set_script(TrafficLightScript)
			light.position = _intersection_pos(ix, iz)
			# Phase 0..1 of the 12s cycle.
			light._timer = rng.randf() * 12.0
			add_child(light)


func _place_box(mesh: Mesh, mat: Material, pos: Vector3, _rot: Vector3, collide: bool = false) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	add_child(mi)
	if collide:
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = mesh.size
		col.shape = shape
		col.position = pos
		var sb := StaticBody3D.new()
		sb.add_child(col)
		add_child(sb)
