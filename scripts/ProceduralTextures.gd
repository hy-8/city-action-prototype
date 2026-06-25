extends RefCounted
## Procedural ImageTexture helpers — no external assets. All textures are 256x256
## RGBA8, generated once and shared. Each function takes a seed_value so callers
## can get a stable-but-distinct texture per usage.
##
## Used as an instance (CityBuilder creates one and calls methods on it). No
## class_name because the headless first-launch doesn't have the class index yet.

const TEX_SIZE := 256


## Window-grid wall texture. base_color is the wall, lit_ratio is the fraction of
## windows that are lit (warm yellow). Dark windows read as cool blue-grey.
func make_window_texture(seed_value: int, base_color: Color, lit_ratio: float = 0.35) -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var img := Image.create(TEX_SIZE, TEX_SIZE, false, Image.FORMAT_RGBA8)
	img.fill(base_color)

	# Subtle wall noise (dirt / weathering).
	for y in TEX_SIZE:
		for x in TEX_SIZE:
			var n := rng.randf_range(-0.04, 0.04)
			var c := img.get_pixel(x, y)
			c.r = clampf(c.r + n, 0.0, 1.0)
			c.g = clampf(c.g + n, 0.0, 1.0)
			c.b = clampf(c.b + n, 0.0, 1.0)
			img.set_pixel(x, y, c)

	# Window grid: 5 cols x 6 rows in the middle band of the texture so the
	# top/bottom wrap around the box as solid roof/ground bands.
	var cols := 5
	var rows := 6
	var band_top := 0.20
	var band_bot := 0.80
	var band_h := (band_bot - band_top) * TEX_SIZE
	var cell_w := float(TEX_SIZE) / cols
	var cell_h := band_h / float(rows)
	var win_w := cell_w * 0.65
	var win_h := cell_h * 0.78

	for r in rows:
		# Offset every other row for a brick-like pattern.
		var row_offset := (cell_w * 0.5) if (r % 2 == 1) else 0.0
		for c in range(-1, cols + 1):
			var x := c * cell_w + (cell_w - win_w) * 0.5 - row_offset
			if x + win_w < 0.0 or x > TEX_SIZE:
				continue
			var y := band_top * TEX_SIZE + r * cell_h + (cell_h - win_h) * 0.5
			var color: Color
			if rng.randf() < lit_ratio:
				var warm := rng.randf()
				color = Color(0.95, 0.82 + warm * 0.1, 0.35 + warm * 0.2)
			else:
				color = Color(0.06, 0.08, 0.12)
			img.fill_rect(Rect2i(int(x), int(y), int(win_w), int(win_h)), color)

	return ImageTexture.create_from_image(img)


## Noisy concrete / generic surface.
func make_concrete_texture(seed_value: int, base_color: Color) -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var img := Image.create(TEX_SIZE, TEX_SIZE, false, Image.FORMAT_RGBA8)
	img.fill(base_color)
	for y in TEX_SIZE:
		for x in TEX_SIZE:
			var n := rng.randf_range(-0.08, 0.08)
			var c := img.get_pixel(x, y)
			c.r = clampf(c.r + n, 0.0, 1.0)
			c.g = clampf(c.g + n, 0.0, 1.0)
			c.b = clampf(c.b + n, 0.0, 1.0)
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


## Asphalt road with a dashed yellow center line.
func make_road_with_lane(seed_value: int) -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var img := Image.create(TEX_SIZE, TEX_SIZE, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.10, 0.10, 0.11))
	for y in TEX_SIZE:
		for x in TEX_SIZE:
			var n := rng.randf_range(-0.03, 0.03)
			var c := img.get_pixel(x, y)
			c.r = clampf(c.r + n, 0.0, 1.0)
			c.g = clampf(c.g + n, 0.0, 1.0)
			c.b = clampf(c.b + n, 0.0, 1.0)
			img.set_pixel(x, y, c)

	var line_color := Color(0.95, 0.88, 0.50)
	var line_w := TEX_SIZE * 0.03
	var line_x := TEX_SIZE * 0.5 - line_w * 0.5
	var dash_h := TEX_SIZE * 0.10
	var gap_h := TEX_SIZE * 0.08
	var y: float = 0.0
	while y < TEX_SIZE:
		var y_end: float = minf(y + dash_h, float(TEX_SIZE))
		img.fill_rect(Rect2i(int(line_x), int(y), int(line_w), int(y_end - y)), line_color)
		y += dash_h + gap_h

	return ImageTexture.create_from_image(img)
