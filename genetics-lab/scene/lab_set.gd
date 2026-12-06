# The laboratory environment: dark research-lab backdrop, specimen pedestals with a
# pool of light, one key light + ambient (GLES2: each extra light is an extra pass, so
# the "spotlight" look is faked with unshaded gradients instead of real lights).
extends Spatial

const MB = preload("res://scene/mesh_builder.gd")

var env: Environment
var key_light: DirectionalLight


func build(opts: Dictionary = {}) -> void:
	var we = WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = UI.BG
	env.ambient_light_color = Color("a8c8bb")
	env.ambient_light_energy = opts.get("ambient", 0.7)
	env.fog_enabled = true
	env.fog_color = UI.BG
	env.fog_depth_enabled = true
	env.fog_depth_begin = opts.get("fog_begin", 4.0)
	env.fog_depth_end = opts.get("fog_end", 11.0)
	env.fog_height_enabled = false
	we.environment = env
	add_child(we)

	key_light = DirectionalLight.new()
	key_light.light_color = Color("fff1dc")
	key_light.light_energy = opts.get("key", 1.2)
	key_light.shadow_enabled = false
	key_light.rotation_degrees = Vector3(-38, -32, 0)
	add_child(key_light)

	_backdrop(opts.get("backdrop_radius", 6.0))
	_floor()
	for p in opts.get("pedestals", [Vector3.ZERO]):
		add_pedestal(p, opts.get("pedestal_radius", 0.34))


func _backdrop(radius: float) -> void:
	# Curved cyclorama behind the specimen: charcoal with a faint green glow at plant height.
	var b = MB.new()
	var seg = 24
	var rows = [[-0.4, Color("123530")], [0.3, Color("1a463e")], [1.0, Color("21564b")],
		[1.7, Color("1a463e")], [3.2, Color("10302a")]]
	var prev = []
	for r in rows.size():
		var y: float = rows[r][0]
		var col: Color = rows[r][1]
		var row = []
		for i in range(seg + 1):
			var a = lerp(-2.4, 2.4, float(i) / seg)
			var center_glow = 1.0 - abs(float(i) / seg - 0.5) * 2.0
			var cc = col.linear_interpolate(col.lightened(0.12), center_glow * center_glow)
			row.append(b.vert(Vector3(sin(a) * radius, y, -cos(a) * radius), Vector3(-sin(a), 0, cos(a)), cc))
		if r > 0:
			for i in seg:
				var a0: int = prev[i]
				b.quad_out(a0, row[i], row[i + 1], prev[i + 1], -b.v[a0].normalized())
		prev = row
	var mi = MeshInstance.new()
	mi.mesh = b.commit()
	mi.material_override = Assets.mat_unshaded
	add_child(mi)

	# Faint horizontal scale lines on the backdrop: subtle "instrument" feel, not decoration.
	var lb = MB.new()
	for k in range(1, 4):
		var y = k * 0.5
		for i in range(seg):
			var a0 = lerp(-0.9, 0.9, float(i) / seg)
			var a1 = lerp(-0.9, 0.9, float(i + 1) / seg)
			var r2 = radius - 0.05
			var c = Color(0.6, 0.85, 0.8, 0.06)
			var p0 = Vector3(sin(a0) * r2, y, -cos(a0) * r2)
			var p1 = Vector3(sin(a1) * r2, y, -cos(a1) * r2)
			var up = Vector3(0, 0.004, 0)
			var i0 = lb.vert(p0 - up, Vector3.BACK, c)
			var i1 = lb.vert(p1 - up, Vector3.BACK, c)
			var i2 = lb.vert(p1 + up, Vector3.BACK, c)
			var i3 = lb.vert(p0 + up, Vector3.BACK, c)
			lb.quad_out(i0, i1, i2, i3, -p0)
	var lines = MeshInstance.new()
	lines.mesh = lb.commit()
	lines.material_override = Assets.mat_unshaded_alpha
	add_child(lines)


func _floor() -> void:
	var b = MB.new()
	b.disc(Vector3(0, -0.36, 0), 7.0, 32, Color("1f453d"), Color("113029"), 4)
	var mi = MeshInstance.new()
	mi.mesh = b.commit()
	mi.material_override = Assets.mat_unshaded
	add_child(mi)


func add_pedestal(pos: Vector3, radius: float = 0.34, parent: Node = null) -> void:
	var root = parent if parent != null else self
	# Specimen stage: dark plinth, thin teal light ring, warm pool of light around the pot.
	var b = MB.new()
	var top = -0.17
	var col = Color("27453e")
	b.lathe(Vector3.ZERO, [[radius * 1.05, -0.36], [radius, top - 0.012], [radius * 0.985, top], [0.0, top]],
		32, [col.darkened(0.3), col, col.lightened(0.08), col.lightened(0.08)])
	var mi = MeshInstance.new()
	mi.mesh = b.commit()
	mi.material_override = Assets.mat_unshaded
	mi.translation = pos
	root.add_child(mi)

	var ring = MB.new()
	var rr = radius * 0.995
	var seg = 48
	var prev = []
	for k in 2:
		var y = top - 0.004 + k * 0.004
		var row = []
		for i in seg:
			var a = TAU * i / seg
			row.append(ring.vert(Vector3(cos(a) * rr, y, sin(a) * rr), Vector3(cos(a), 0, sin(a)), Color(UI.TEAL.r, UI.TEAL.g, UI.TEAL.b, 0.9)))
		if k > 0:
			for i in seg:
				ring.quad_out(prev[i], row[i], row[(i + 1) % seg], prev[(i + 1) % seg], Vector3(cos(TAU * i / seg), 0, sin(TAU * i / seg)))
		prev = row
	var rmi = MeshInstance.new()
	rmi.mesh = ring.commit()
	rmi.material_override = Assets.mat_unshaded
	rmi.translation = pos
	root.add_child(rmi)

	var pool = MeshInstance.new()
	pool.mesh = Assets.light_pool_mesh(radius * 0.95, Color(1.0, 0.93, 0.78, 0.10))
	pool.material_override = Assets.mat_unshaded_alpha
	pool.translation = pos + Vector3(0, top + 0.002, 0)
	root.add_child(pool)


# Height scale beside a plant (metres). Meaningful for comparing tall and dwarf plants.
func add_ruler(pos: Vector3, max_m: float = 1.6) -> Spatial:
	var root = Spatial.new()
	root.translation = pos
	add_child(root)
	var b = MB.new()
	var c = Color(0.85, 0.9, 0.86, 0.35)
	_bar(b, Vector3(0, 0, 0), Vector3(0, max_m, 0), 0.0025, c)
	var steps = int(max_m / 0.1)
	for i in range(steps + 1):
		var y = i * 0.1
		var w = 0.035 if i % 5 == 0 else 0.016
		_bar(b, Vector3(0, y, 0), Vector3(-w, y, 0), 0.0018, c if i % 5 == 0 else Color(c.r, c.g, c.b, 0.2))
	var mi = MeshInstance.new()
	mi.mesh = b.commit()
	mi.material_override = Assets.mat_unshaded_alpha
	root.add_child(mi)
	for i in range(0, steps + 1, 5):
		var l = Label3D_compat(("%.1f m" % (i * 0.1)) if i > 0 else "0 m")
		l.translation = Vector3(0.05, i * 0.1, 0)
		root.add_child(l)
	return root


func _bar(b: MB, p0: Vector3, p1: Vector3, w: float, c: Color) -> void:
	var dir = (p1 - p0).normalized()
	var side = dir.cross(Vector3.BACK).normalized() * w
	var i0 = b.vert(p0 - side, Vector3.BACK, c)
	var i1 = b.vert(p1 - side, Vector3.BACK, c)
	var i2 = b.vert(p1 + side, Vector3.BACK, c)
	var i3 = b.vert(p0 + side, Vector3.BACK, c)
	b.quad_out(i0, i1, i2, i3, Vector3.BACK)


# Godot 3.6 has Label3D; it renders text as a camera-facing sprite (cheap, one quad).
func Label3D_compat(text: String) -> Spatial:
	var l = Label3D.new()
	l.text = text
	l.font = UI.font(28)
	l.pixel_size = 0.0011
	l.modulate = Color(0.85, 0.9, 0.86, 0.6)
	l.billboard = SpatialMaterial.BILLBOARD_ENABLED
	l.horizontal_alignment = Label3D.ALIGN_LEFT
	l.shaded = false
	return l
