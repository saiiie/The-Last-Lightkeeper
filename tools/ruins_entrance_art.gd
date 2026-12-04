extends SceneTree

## Generates the Forest-side Ruins entrance pixel art.
## Run: godot --headless --path . --script res://tools/ruins_entrance_art.gd

const OUT := "res://assets/environment/ruins/"
const OUTLINE := Color("#10131c")
const CRACK := Color("#161a26")
const DARK := Color("#262c3d")
const MID := Color("#3a4259")
const LIGHT := Color("#55607d")
const HIGH := Color("#76829f")
const MOSS := Color("#3d5733")
const MOSS_LIGHT := Color("#62803f")
const GLOW := Color("#8fb6dc")

var rng := RandomNumberGenerator.new()
var _noise := {}


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	_flagstones("Flagstones-Cracked", 120, 60, 0.08, 11)
	_flagstones("Flagstones-Broken", 96, 52, 0.3, 23)
	_marker("Stone-Marker", 46, false, 5)
	_marker("Stone-Marker-Broken", 30, true, 9)
	_threshold()
	_socket_glow()
	print("Ruins entrance art written to ", OUT)
	quit()


func _value(x: float, y: float, cell: float, seed_value: int) -> float:
	var gx := floori(x / cell)
	var gy := floori(y / cell)
	var fx := x / cell - gx
	var fy := y / cell - gy
	var a := _corner(gx, gy, seed_value)
	var b := _corner(gx + 1, gy, seed_value)
	var c := _corner(gx, gy + 1, seed_value)
	var d := _corner(gx + 1, gy + 1, seed_value)
	return lerpf(lerpf(a, b, fx), lerpf(c, d, fx), fy)


func _corner(x: int, y: int, seed_value: int) -> float:
	var key := Vector3i(x, y, seed_value)
	if not _noise.has(key):
		var r := RandomNumberGenerator.new()
		r.seed = hash(key)
		_noise[key] = r.randf()
	return _noise[key]


func _put(img: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, c)


func _solid_at(img: Image, x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height() and img.get_pixel(x, y).a > 0.5


## Darkens every opaque pixel that touches transparency so shapes read on the trail.
func _outline(img: Image) -> void:
	var edge: Array[Vector2i] = []
	for y in img.get_height():
		for x in img.get_width():
			if not _solid_at(img, x, y):
				continue
			for o: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				if not _solid_at(img, x + o.x, y + o.y):
					edge.append(Vector2i(x, y))
					break
	for p in edge:
		img.set_pixelv(p, OUTLINE)


func _save(img: Image, name: String) -> void:
	img.save_png(OUT + name + ".png")


func _flagstones(name: String, w: int, h: int, missing: float, seed_value: int) -> void:
	rng.seed = seed_value
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	# Rows of stones with jittered heights and joints.
	var rows: Array = []
	var y := 0
	while y < h:
		var row_h := rng.randi_range(9, 13)
		var cuts: Array[int] = [rng.randi_range(-18, 0)]
		while cuts[-1] < w:
			cuts.append(cuts[-1] + rng.randi_range(14, 26))
		var tones: Array = []
		for i in cuts.size():
			var tone := MID.lerp(LIGHT, rng.randf_range(0.0, 0.7)).lerp(DARK, rng.randf_range(0.0, 0.3))
			tones.append([tone, rng.randf() < missing, rng.randf() < 0.35, rng.randi_range(0, 99)])
		rows.append([y, mini(y + row_h, h), cuts, tones])
		y += row_h
	for row: Array in rows:
		var cuts: Array = row[2]
		for i in cuts.size() - 1:
			var stone: Array = row[3][i]
			var x0: int = cuts[i]
			var x1: int = cuts[i + 1]
			for py in range(row[0], row[1]):
				for px in range(maxi(x0, 0), mini(x1, w)):
					var nx := (px - w * 0.5) / (w * 0.5)
					var ny := (py - h * 0.5) / (h * 0.5)
					if nx * nx + ny * ny > 1.0 - _value(px, py, 7.0, seed_value) * 0.45:
						continue
					var gap: bool = px == x0 or py == row[0]
					if stone[1]:
						# A lifted stone leaves a hollow of soil and moss.
						if _value(px, py, 3.0, seed_value + 1) > 0.6:
							_put(img, px, py, MOSS)
						continue
					if gap:
						_put(img, px, py, MOSS if _value(px, py, 4.0, seed_value + 2) > 0.58 else CRACK)
						continue
					var c: Color = stone[0]
					if py == row[0] + 1:
						c = c.lerp(HIGH, 0.45)
					elif py == row[1] - 1 or px == x1 - 1:
						c = c.lerp(DARK, 0.5)
					c = c.lerp(DARK, (_value(px, py, 2.0, seed_value + 3) - 0.5) * 0.35)
					_put(img, px, py, c)
			if stone[2] and not stone[1]:
				_crack(img, rng.randi_range(maxi(x0, 0) + 2, mini(x1, w) - 2), row[0] + 2, row[1] - 1)
	_outline_soft(img)
	_save(img, name)


func _crack(img: Image, x: int, y0: int, y1: int) -> void:
	for y in range(y0, y1):
		if _solid_at(img, x, y) and img.get_pixel(x, y) != MOSS:
			img.set_pixel(x, y, CRACK)
		x += rng.randi_range(-1, 1)


## Paving sits flat in the ground, so only darken its rim slightly instead of outlining it.
func _outline_soft(img: Image) -> void:
	var copy := img.duplicate() as Image
	for y in img.get_height():
		for x in img.get_width():
			if not _solid_at(copy, x, y):
				continue
			if not _solid_at(copy, x, y + 1) or not _solid_at(copy, x + 1, y):
				img.set_pixel(x, y, img.get_pixel(x, y).lerp(OUTLINE, 0.55))


func _marker(name: String, h: int, broken: bool, seed_value: int) -> void:
	rng.seed = seed_value
	var w := 24
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var base := h - 3
	var cx := 12.0
	for y in h:
		for x in w:
			var dx := x - cx + 0.5
			var top := 1.0
			if broken:
				top = 3.0 + _value(x, 0, 3.0, seed_value) * 6.0
			if y < top or y > base:
				continue
			var hw := 9.0 - float(y) / h * -1.0
			if not broken and y < 10:
				hw = sqrt(maxf(0.0, 81.0 - pow(10.0 - y, 2.0)))
			if absf(dx) > hw:
				continue
			var c := MID
			if dx < -hw + 3.0:
				c = LIGHT
			if dx < -hw + 1.5:
				c = HIGH
			if dx > hw - 3.0:
				c = DARK
			c = c.lerp(DARK, (_value(x, y, 3.0, seed_value + 1) - 0.5) * 0.5)
			var surface := top + (0.0 if broken else 0.0)
			if (y < surface + 3.0 + _value(x, y, 2.0, seed_value + 2) * 3.0) or (y > base - 5 and _value(x, y, 3.0, seed_value + 3) > 0.45):
				c = MOSS_LIGHT if dx < 0.0 else MOSS
			if broken and y < top + 2.0:
				c = HIGH.lerp(MID, 0.4)
			_put(img, x, y, c)
	# A carved broken ring, the Lightkeepers' mark, faintly lit.
	if not broken:
		var ring := Vector2(cx, 21)
		for y in h:
			for x in w:
				var p := Vector2(x + 0.5, y + 0.5) - ring
				var d := p.length()
				if absf(d - 4.2) < 0.75 and not (p.x > 0.5 and p.y < -0.5):
					_put(img, x, y, CRACK)
				elif absf(d - 3.0) < 0.5 and not (p.x > 0.5 and p.y < -0.5):
					_put(img, x, y, GLOW.lerp(MID, 0.55))
		_crack(img, 15, 28, base - 3)
	else:
		_crack(img, 9, 10, base - 2)
	_outline(img)
	# Ground shadow.
	for x in range(3, w - 3):
		for y in range(base, h):
			if not _solid_at(img, x, y):
				_put(img, x, y, Color(0, 0, 0, 0.35))
	_save(img, name)


func _threshold() -> void:
	rng.seed = 41
	var w := 128
	var h := 122
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var center := Vector2(64, 58)
	var inner := 33.0
	var outer := 56.0
	# Sealed door: a dark slab filling the arch.
	for y in range(24, 106):
		for x in range(31, 97):
			var p := Vector2(x + 0.5, y + 0.5)
			if y < center.y and p.distance_to(center) > inner:
				continue
			var c := DARK.lerp(MID, 0.25)
			if x == 63 or x == 64:
				c = CRACK
			elif y == 88 or y == 89:
				c = CRACK if y == 88 else DARK
			elif x == 65:
				c = c.lerp(LIGHT, 0.3)
			c = c.lerp(OUTLINE, (_value(x, y, 4.0, 3) - 0.5) * 0.4)
			_put(img, x, y, c)
	# The socket where the broken seal ring fits, with a faint carved ring around it.
	var socket := Vector2(64, 72)
	for y in range(56, 90):
		for x in range(46, 82):
			var p := Vector2(x + 0.5, y + 0.5) - socket
			var d := p.length()
			var notch := p.x > 1.0 and p.y < -1.0 and p.x < 6.0
			if d < 4.5:
				_put(img, x, y, MID)
			elif d < 7.5 and not notch:
				_put(img, x, y, OUTLINE)
			elif d < 8.5:
				_put(img, x, y, LIGHT if p.y < 0 else DARK)
			elif absf(d - 12.0) < 0.6:
				_put(img, x, y, GLOW.lerp(DARK, 0.55))
	var door_img := img.duplicate() as Image
	# Pillars of stacked blocks.
	for pillar: int in [8, 97]:
		for y in range(36, 106):
			var course := (y - 36) / 9
			var joint := pillar + (11 if course % 2 == 0 else 6)
			for x in range(pillar, pillar + 23):
				var c := MID
				if x < pillar + 3:
					c = LIGHT
				elif x > pillar + 19:
					c = DARK
				if (y - 36) % 9 == 0:
					c = HIGH.lerp(MID, 0.4)
				elif (y - 36) % 9 == 8 or x == joint:
					c = CRACK
				c = c.lerp(DARK, (_value(x, y, 3.0, 5) - 0.5) * 0.4)
				if y > 96 and _value(x, y, 3.0, 6) > 0.5:
					c = MOSS
				_put(img, x, y, c)
	# Arch of wedge stones, with a keystone and one missing chunk.
	for y in range(0, int(center.y) + 1):
		for x in range(8, 120):
			var p := Vector2(x + 0.5, y + 0.5) - center
			var d := p.length()
			if d < inner or d > outer:
				continue
			var angle := rad_to_deg(atan2(-p.y, p.x))
			if angle > 128.0 and angle < 146.0 and d > inner + 9.0 + _value(x, y, 3.0, 7) * 6.0:
				continue
			var keystone := absf(angle - 90.0) < 7.0
			var c := LIGHT if keystone else MID
			if d > outer - 2.0 or (d < inner + 2.0):
				c = c.lerp(DARK if p.x > 0 else HIGH, 0.5)
			if keystone and absf(angle - 90.0) > 6.0:
				c = CRACK
			elif not keystone and fmod(angle + 90.0, 15.0) < 1.6:
				c = CRACK
			c = c.lerp(DARK, (_value(x, y, 3.0, 8) - 0.5) * 0.45)
			if d > outer - 7.0 and _value(x, y, 4.0, 9) > 0.55:
				c = MOSS_LIGHT if p.x < 0 else MOSS
			_put(img, x, y, c)
	# Carved ring on the keystone.
	for y in range(14, 28):
		for x in range(56, 72):
			if absf(Vector2(x + 0.5, y + 0.5).distance_to(Vector2(64, 21)) - 3.0) < 0.6:
				_put(img, x, y, GLOW.lerp(MID, 0.45))
	# Moss hanging over the door from the arch.
	for vine in 9:
		var vx := rng.randi_range(36, 92)
		var angle_y := center.y - sqrt(maxf(0.0, inner * inner - pow(vx - center.x, 2.0)))
		var length := rng.randi_range(3, 12)
		for i in length:
			_put(img, vx + (1 if i > length / 2 and vine % 2 == 0 else 0), int(angle_y) + i, MOSS if i % 3 else MOSS_LIGHT)
	# Two worn steps.
	for step: Array in [[4, 124, 111, 121], [14, 114, 105, 111]]:
		for y in range(step[2], step[3]):
			for x in range(step[0], step[1]):
				var c := MID
				if y == step[2]:
					c = HIGH.lerp(MID, 0.35)
				elif y == step[3] - 1:
					c = DARK
				if (x - step[0]) % 21 == 0:
					c = CRACK
				c = c.lerp(DARK, (_value(x, y, 3.0, 10) - 0.5) * 0.4)
				if _value(x, y, 4.0, 11) > 0.66:
					c = MOSS
				_put(img, x, y, c)
	_outline(img)
	_save(img, "Sealed-Threshold")
	_door_layers(img, door_img)


## A soft ring laid over the door socket and drawn additively, so it reads in the dark.
func _socket_glow() -> void:
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	var center := Vector2(16, 16)
	for y in 32:
		for x in 32:
			var p := Vector2(x + 0.5, y + 0.5) - center
			var d := p.length()
			var notch := p.x > 1.0 and p.y < -1.0 and p.x < 6.0 and d < 9.0
			var ring := clampf(1.0 - absf(d - 8.0) / 1.2, 0.0, 1.0)
			var halo := clampf(1.0 - absf(d - 10.0) / 5.0, 0.0, 1.0) * 0.35
			var a := 0.0 if notch else maxf(ring, halo)
			if a > 0.02:
				img.set_pixel(x, y, Color(GLOW, snappedf(a, 0.25)))
	_save(img, "Seal-Socket-Glow")


## Splits the threshold into layers for the opening animation: the stone frame,
## two door halves, the dark doorway behind them, and the light from inside.
func _door_layers(full: Image, door_img: Image) -> void:
	var w := full.get_width()
	var h := full.get_height()
	var frame := full.duplicate() as Image
	var left := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var right := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var doorway := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var light := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var top := h
	var bottom := 0
	for y in h:
		for x in w:
			if door_img.get_pixel(x, y).a > 0.5:
				top = mini(top, y)
				bottom = maxi(bottom, y)
	for y in h:
		for x in w:
			var c := door_img.get_pixel(x, y)
			if c.a < 0.5:
				continue
			var t := float(y - top) / float(bottom - top)
			doorway.set_pixel(x, y, OUTLINE.lerp(Color("#1c2436"), t * 0.8))
			var fall := clampf(1.0 - absf(x - 64.0) / 34.0, 0.0, 1.0) * (0.25 + t * 0.75)
			light.set_pixel(x, y, Color(GLOW, snappedf(fall, 0.125)))
			if full.get_pixel(x, y) != c:
				continue
			frame.set_pixel(x, y, Color(0, 0, 0, 0))
			# Each half gets a dark edge where it meets the other.
			if x < 64:
				left.set_pixel(x, y, OUTLINE if x == 63 else c)
			else:
				right.set_pixel(x, y, OUTLINE if x == 64 else c)
	_save(frame, "Threshold-Frame")
	_save(left, "Ruins-Door-Left")
	_save(right, "Ruins-Door-Right")
	_save(doorway, "Ruins-Doorway")
	_save(light, "Ruins-Doorway-Light")
