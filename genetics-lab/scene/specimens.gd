# Small specimens for the garden: pea seedlings (green or albino), a DNA-gel lane for the
# codominant marker, a microscope view of starch grains, and the growing tray.
# All procedural, vertex coloured, one mesh each.
extends Reference

const MB = preload("res://scene/mesh_builder.gd")

const ALBINO = Color("e8e0bd")
const BAND = Color("7cf0c8")


# Young pea seedling. Peas are hypogeal: the seed (cotyledons) stays in the soil and the
# shoot emerges with small scale leaves, then the first leaves with stipules and leaflets.
# Albino (cc) seedlings make no chlorophyll: pale, then they wilt once the seed's food is gone.
static func seedling(albino: bool, seed_val: int) -> MeshInstance:
	var rng = RandomNumberGenerator.new()
	rng.seed = seed_val
	var b = MB.new()
	var stem_col = ALBINO.darkened(0.08) if albino else Assets.STEM
	var leaf_col = ALBINO if albino else Assets.LEAF
	var stip_col = ALBINO.lightened(0.05) if albino else Assets.STIPULE
	var h = 0.16 + rng.randf_range(-0.015, 0.015)
	var bend = 0.55 if albino else 0.06
	var pts = []
	var radii = []
	for i in 7:
		var t = i / 6.0
		var a = bend * t * t
		pts.append(Vector3(sin(a) * h * t, cos(a) * h * t, 0))
		radii.append(0.006 * (1.0 - 0.35 * t))
	b.tube(pts, radii, 6, stem_col, true)
	var top = pts[6]
	var d = (pts[6] - pts[5]).normalized()
	# two scale leaves low on the stem
	for k in 2:
		var p = pts[2 + k]
		var sd = Vector3(1 if k == 0 else -1, 0.6, 0.2).normalized()
		b.blade(p, sd, Vector3.FORWARD, 0.018, 0.008, stip_col, 0.1, 0.05, "narrow", 3)
	# first true leaf: pair of stipules, one pair of leaflets and a short tendril
	var droop = 0.5 if albino else 0.12
	for sg in [-1.0, 1.0]:
		var sd2 = Vector3(sg, 0.25, 0.25).normalized()
		b.blade(top - d * 0.01, sd2, Vector3.FORWARD, 0.04, 0.026, stip_col, 0.15, droop, "stipule", 4)
		var ld = (Vector3(sg * 0.8, 0.7, -0.2) + d * 0.3).normalized()
		b.blade(top + d * 0.012, ld, Vector3.FORWARD, 0.05, 0.03, leaf_col, 0.2, droop, "ovate", 5)
	b.tube([top, top + d * 0.03 + Vector3(0.01, 0, 0), top + d * 0.05 + Vector3(0.025, -0.005, 0)],
		[0.0015, 0.0012, 0.001], 4, leaf_col)
	var mi = MeshInstance.new()
	mi.mesh = b.commit()
	mi.material_override = Assets.mat_plant
	return mi


# One lane of an agarose gel under blue light. Shorter DNA fragments travel further from
# the well, so the "Short band" sits lower than the "Long band". Faces the camera.
static func gel_lane(phenotype: String) -> MeshInstance:
	var b = MB.new()
	var w = 0.09
	var h = 0.2
	_rect(b, Vector2(-w * 0.5 - 0.006, -0.006), Vector2(w * 0.5 + 0.006, h + 0.006), Color("39443f"), 0.0)
	_rect(b, Vector2(-w * 0.5, 0), Vector2(w * 0.5, h), Color("15252a"), 0.001)
	_rect(b, Vector2(-w * 0.32, h * 0.88), Vector2(w * 0.32, h * 0.94), Color("070d0f"), 0.002)
	if phenotype != "Short band":
		_rect(b, Vector2(-w * 0.38, h * 0.62), Vector2(w * 0.38, h * 0.68), BAND, 0.002)
	if phenotype != "Long band":
		_rect(b, Vector2(-w * 0.38, h * 0.22), Vector2(w * 0.38, h * 0.28), BAND, 0.002)
	var mi = MeshInstance.new()
	mi.mesh = b.commit()
	mi.material_override = Assets.mat_billboard
	return mi


# A round microscope view of starch grains from a seed. Faces the camera.
static func microscope_view(phenotype: String, seed_val: int) -> MeshInstance:
	var b = MB.new()
	var r = 0.07
	_disc_xy(b, Vector2.ZERO, r + 0.006, Color("3a4140"), 0.0, 28)
	_disc_xy(b, Vector2.ZERO, r, Color("e2dfcf"), 0.001, 28)
	var gr = 0.2 if phenotype.begins_with("Large") else (0.13 if phenotype.begins_with("Inter") else 0.075)
	var rng = RandomNumberGenerator.new()
	rng.seed = seed_val
	var step = gr * 2.15
	var y = -0.85
	var row = 0
	while y <= 0.85:
		var x = -0.85 + (step * 0.5 if row % 2 == 1 else 0.0)
		while x <= 0.85:
			var p = Vector2(x + rng.randf_range(-0.03, 0.03), y + rng.randf_range(-0.03, 0.03))
			if p.length() + gr < 0.93:
				var g = gr * rng.randf_range(0.85, 1.05)
				_disc_xy(b, p * r, g * r, Color("9c967c"), 0.002, 10)
				_disc_xy(b, p * r + Vector2(-0.3, 0.3) * g * r, g * r * 0.3, Color("f4f1e4"), 0.003, 6)
			x += step
		y += step * 0.87
		row += 1
	var mi = MeshInstance.new()
	mi.mesh = b.commit()
	mi.material_override = Assets.mat_billboard
	return mi


# Shallow growing tray of soil, size x by z, top at y = 0.
static func tray(size_x: float, size_z: float) -> MeshInstance:
	var b = MB.new()
	var hx = size_x * 0.5
	var hz = size_z * 0.5
	var rim = Color("2b3234")
	var soil = Color("3b2d22")
	var hgt = 0.05
	# sides
	var corners = [Vector3(-hx, 0, -hz), Vector3(hx, 0, -hz), Vector3(hx, 0, hz), Vector3(-hx, 0, hz)]
	for i in 4:
		var a = corners[i]
		var c = corners[(i + 1) % 4]
		var out = ((a + c) * 0.5).normalized()
		var v0 = b.vert(a + Vector3(0, -hgt, 0), out, rim.darkened(0.3))
		var v1 = b.vert(c + Vector3(0, -hgt, 0), out, rim.darkened(0.3))
		var v2 = b.vert(c + Vector3(0, 0.01, 0), out, rim)
		var v3 = b.vert(a + Vector3(0, 0.01, 0), out, rim)
		b.quad_out(v0, v1, v2, v3, out)
	var s0 = b.vert(Vector3(-hx, 0, -hz), Vector3.UP, soil)
	var s1 = b.vert(Vector3(hx, 0, -hz), Vector3.UP, soil.darkened(0.15))
	var s2 = b.vert(Vector3(hx, 0, hz), Vector3.UP, soil.lightened(0.05))
	var s3 = b.vert(Vector3(-hx, 0, hz), Vector3.UP, soil)
	b.quad_out(s0, s1, s2, s3, Vector3.UP)
	var mi = MeshInstance.new()
	mi.mesh = b.commit()
	mi.material_override = Assets.mat_solid
	return mi


static func _rect(b, p0: Vector2, p1: Vector2, col: Color, z: float) -> void:
	var n = Vector3(0, 0, 1)
	var a = b.vert(Vector3(p0.x, p0.y, z), n, col)
	var c = b.vert(Vector3(p1.x, p0.y, z), n, col)
	var d = b.vert(Vector3(p1.x, p1.y, z), n, col)
	var e = b.vert(Vector3(p0.x, p1.y, z), n, col)
	b.quad_out(a, c, d, e, n)


static func _disc_xy(b, center: Vector2, radius: float, col: Color, z: float, seg: int) -> void:
	var n = Vector3(0, 0, 1)
	var mid = b.vert(Vector3(center.x, center.y, z), n, col)
	var ring = []
	for i in seg:
		var a = TAU * i / seg
		ring.append(b.vert(Vector3(center.x + cos(a) * radius, center.y + sin(a) * radius, z), n, col))
	for i in seg:
		b.tri_out(mid, ring[i], ring[(i + 1) % seg], n)
