# Procedural garden pea plant (Pisum sativum).
# Anatomy: zig-zag stem with nodes; at each node a pair of large leafy stipules and a
# compound leaf (leaflet pairs + branched, coiling tendrils); papilionaceous flowers
# (standard, two wings, keel) on peduncles; pods that develop from the oldest flowers.
#
# How the seven characters show on the plant:
#   stem_length     Tall: long internodes; Dwarf: short internodes (same number of nodes)
#   flower_position Axial: flowers/pods along the stem in leaf axils;
#                   Terminal: flowers/pods crowded at the top of the stem
#   flower_colour   Purple (violet standard, dark purple wings) / White
#   pod_shape       Inflated / Constricted (pinched between seeds)
#   pod_colour      Green / Yellow
#   seed_shape, seed_colour: seen on the seeds inside opened pods
#
# Plant origin is at soil level; +Y up. Units are roughly metres.
extends Spatial

const MB = preload("res://scene/mesh_builder.gd")
const Pod = preload("res://scene/pea_pod.gd")

const DEFAULT_PHENO = {
	"stem_length": "Tall", "flower_colour": "Purple", "flower_position": "Axial",
	"pod_shape": "Inflated", "pod_colour": "Green",
}

var pheno = {}
var detail = 1
var height = 0.0
var pods = []
var body: MeshInstance
var pot: MeshInstance
var pick_area: Area
var rng = RandomNumberGenerator.new()
var _pod_slots = []
var _tri_count = 0
# Organs (leaves, flowers, pods, seeds) are drawn ~1.7x life size so they stay legible on a
# 7-inch screen; stem heights keep realistic proportions (tall ~1.3 m, dwarf ~0.4 m).
var org = 1.7


# pod_seeds: Array (one entry per mature pod) of Arrays of seed dicts {shape, colour, genotype}.
func build(p_pheno: Dictionary, pod_seeds: Array = [], p_detail: int = 1, seed_val: int = 7,
		with_pot: bool = true, interactive: bool = true) -> void:
	for ch in get_children():
		ch.queue_free()
	pods.clear()
	_pod_slots.clear()
	pheno = DEFAULT_PHENO.duplicate()
	for k in p_pheno:
		pheno[k] = p_pheno[k]
	detail = p_detail
	rng.seed = seed_val

	var b = MB.new()
	_build_plant(b)
	_tri_count = b.tri_count()
	body = MeshInstance.new()
	body.mesh = b.commit()
	body.material_override = Assets.mat_plant
	add_child(body)

	if with_pot:
		_build_pot()

	for i in _pod_slots.size():
		var slot: Dictionary = _pod_slots[i]
		var pod = Pod.new()
		add_child(pod)
		pod.transform = Transform(slot.basis.scaled(Vector3.ONE * org), slot.pos)
		var seeds: Array = pod_seeds[i] if i < pod_seeds.size() else _default_seeds()
		pod.build({"pod_shape": pheno.pod_shape, "pod_colour": pheno.pod_colour, "seeds": seeds,
			"static": not interactive})
		pods.append(pod)

	if interactive:
		pick_area = Area.new()
		pick_area.collision_layer = 4
		pick_area.collision_mask = 0
		pick_area.monitoring = false
		var cs = CollisionShape.new()
		var box = BoxShape.new()
		box.extents = Vector3(0.2, height * 0.5 + 0.05, 0.2)
		cs.shape = box
		pick_area.add_child(cs)
		pick_area.translation = Vector3(0, height * 0.5, 0)
		pick_area.set_meta("pick", {"type": "plant", "plant": self})
		add_child(pick_area)


func triangle_count() -> int:
	var t = _tri_count
	return t


func _default_seeds() -> Array:
	var out = []
	for _i in 6:
		out.append({"shape": "Round", "colour": "Yellow", "genotype": ""})
	return out


func _jit(amount: float) -> float:
	return rng.randf_range(-amount, amount)


func _vary(c: Color, amount: float = 0.06) -> Color:
	return c.lightened(_jit(amount)) if rng.randf() > 0.5 else c.darkened(abs(_jit(amount)))


# --- plant --------------------------------------------------------------------

func _build_plant(b: MB) -> void:
	var tall: bool = pheno.stem_length == "Tall"
	var terminal: bool = pheno.flower_position == "Terminal"
	var n_nodes = 11 if detail > 0 else 9
	var seg = 6 if detail > 0 else 4

	# Stem nodes
	var nodes = [Vector3.ZERO]
	var leaf_dirs = [Vector3.RIGHT]
	for k in range(1, n_nodes + 1):
		var L = 0.125 if tall else 0.04
		if k <= 2:
			L *= 0.55
		if k >= n_nodes - 1:
			L *= 0.55
		if terminal and k >= n_nodes - 2:
			L *= 0.4
		var az = k * PI + 0.55 * sin(k * 1.3)
		var d = Vector3(cos(az), 0, sin(az))
		leaf_dirs.append(d)
		var zig = -d * (0.010 if tall else 0.005)
		nodes.append(nodes[k - 1] + Vector3(zig.x, L, zig.z + 0.003))
	height = nodes[n_nodes].y

	var radii = []
	for k in nodes.size():
		var f = float(k) / n_nodes
		var r = lerp(0.0105, 0.0048, f)
		if terminal and k >= n_nodes - 1:
			r = 0.0085   # fasciated (broadened) stem tip typical of terminal-flowered peas
		radii.append(r)
	var stem_cols = []
	for k in nodes.size():
		stem_cols.append(Assets.STEM.darkened(0.15 * (1.0 - float(k) / n_nodes)))
	b.tube(nodes, radii, seg, stem_cols, true)

	# Leaves and stipules
	for k in range(1, n_nodes):
		var s = 1.0
		if k <= 2:
			s = 0.35
		elif k <= 4:
			s = 0.85
		elif k == n_nodes - 2:
			s = 0.7
		elif k == n_nodes - 1:
			s = 0.45
		_stipules(b, nodes[k], leaf_dirs[k], s)
		if k > 2:
			var pairs = 1 if k < 5 else (2 if k < n_nodes - 1 else 1)
			_compound_leaf(b, nodes[k], leaf_dirs[k], s, pairs, 3 if k < 5 else 5)

	# Apex: a small folded young leaf
	var apex: Vector3 = nodes[n_nodes]
	b.blade(apex, Vector3(0.2, 1, 0).normalized(), Vector3.RIGHT, 0.03, 0.018, Assets.LEAF.lightened(0.15), 0.4, 0.0)
	b.blade(apex, Vector3(-0.2, 1, 0.1).normalized(), Vector3.RIGHT, 0.026, 0.016, Assets.LEAF.lightened(0.1), 0.4, 0.0)

	# Reproductive organs
	var fc = Assets.flower_colors(pheno.flower_colour)
	if terminal:
		_terminal_cluster(b, nodes, n_nodes, fc)
	else:
		var first = n_nodes - 7
		if pheno.get("stage", "") == "flowering":
			# younger plant in full flower, no pods yet (garden game: flower colour is the point)
			_peduncle_flowers(b, nodes[first + 1], leaf_dirs[first + 1], fc, 2)
			_peduncle_flowers(b, nodes[first + 2], leaf_dirs[first + 2], fc, 2)
		else:
			_peduncle_pods(b, nodes[first], leaf_dirs[first], 1)
			_peduncle_pods(b, nodes[first + 1], leaf_dirs[first + 1], 2)
			_peduncle_young_pod(b, nodes[first + 2], leaf_dirs[first + 2], fc)
		_peduncle_flowers(b, nodes[first + 3], leaf_dirs[first + 3], fc, 2)
		_peduncle_flowers(b, nodes[first + 4], leaf_dirs[first + 4], fc, 1)
		_peduncle_bud(b, nodes[first + 5], leaf_dirs[first + 5], fc)


func _stipules(b: MB, node: Vector3, d: Vector3, s: float) -> void:
	for sgn in [-1.0, 1.0]:
		var sd = d.rotated(Vector3.UP, sgn * 1.05)
		var dir = (sd * cos(0.4) + Vector3.UP * sin(0.4)).normalized()
		var face = (Vector3.UP * 0.55 + sd * 0.85).normalized()
		b.blade(node + sd * 0.003, dir, face, 0.072 * s * org, 0.056 * s * org,
			_vary(Assets.STIPULE), 0.22, 0.06, "stipule", 6 if detail > 0 else 4)


func _rachis_point(start: Vector3, r: Vector3, length: float, u: float) -> Vector3:
	return start + r * length * u + Vector3.DOWN * 0.28 * length * u * u


func _compound_leaf(b: MB, node: Vector3, d: Vector3, s: float, pairs: int, tendrils: int) -> void:
	var start = node + d * 0.006 + Vector3.UP * 0.004
	var r = (d * cos(0.75) + Vector3.UP * sin(0.75)).normalized()
	var length = 0.17 * s * org
	var pts = []
	var rr = []
	for i in 5:
		pts.append(_rachis_point(start, r, length, i / 4.0))
		rr.append(lerp(0.0042, 0.0022, i / 4.0))
	b.tube(pts, rr, 3, Assets.STEM)

	var fr = [0.55] if pairs == 1 else ([0.38, 0.72] if pairs == 2 else [0.3, 0.55, 0.8])
	var leaf_col = _vary(Assets.LEAF)
	for f in fr:
		var p = _rachis_point(start, r, length, f)
		var t = (_rachis_point(start, r, length, f + 0.05) - p).normalized()
		var side = t.cross(Vector3.UP).normalized()
		for sgn in [-1.0, 1.0]:
			var dir = (side * sgn * 0.85 + t * 0.45 + Vector3.UP * 0.12).normalized()
			var face = Vector3.UP.rotated(dir, rng.randf_range(-0.75, 0.75))
			b.blade(p, dir, face, 0.076 * s * org, 0.046 * s * org, _vary(leaf_col, 0.04), 0.18, 0.14,
				"ovate", 6 if detail > 0 else 4, leaf_col.darkened(0.12))

	# Tendrils: the leaf tip is modified into branched tendrils that coil around supports.
	var tip: Vector3 = pts[4]
	var t_end = (pts[4] - pts[3]).normalized()
	var side_e = t_end.cross(Vector3.UP).normalized()
	var count = tendrils if detail > 0 else 1
	for i in count:
		var dir: Vector3
		var origin = tip
		if i == 0:
			dir = (t_end + Vector3.UP * 0.25).normalized()
		else:
			var sgn = 1.0 if i % 2 == 1 else -1.0
			var level = (i + 1) / 2
			origin = _rachis_point(start, r, length, 1.0 - 0.07 * level)
			dir = (t_end * 0.7 + side_e * sgn * 0.65 + Vector3.UP * 0.15).normalized()
		_tendril(b, origin, dir, 0.1 * s * org * (1.0 if i == 0 else 0.85), sgn_of(i))


func sgn_of(i: int) -> float:
	return 1.0 if i % 2 == 0 else -1.0


func _tendril(b: MB, origin: Vector3, dir: Vector3, length: float, spin: float) -> void:
	var n = 14 if detail > 0 else 5
	var p1 = dir.cross(Vector3.UP)
	if p1.length_squared() < 0.001:
		p1 = Vector3.RIGHT
	p1 = p1.normalized()
	var p2 = dir.cross(p1).normalized()
	var pts = []
	var rr = []
	var straight = 0.5 if detail > 0 else 1.0
	var mid = Vector3.ZERO
	for j in range(n + 1):
		var u = float(j) / n
		var p: Vector3
		if u <= straight:
			p = origin + dir * (u * length) + Vector3.UP * (0.12 * length * u * u)
			mid = p
		else:
			var w = (u - straight) / (1.0 - straight)
			var phi = w * 3.4 * PI * spin
			var rc = 0.012 * length / 0.1 * (1.0 - 0.45 * w)
			p = mid + (p1 * (cos(phi) - 1.0) + p2 * sin(phi)) * rc + dir * (w * length * 0.28)
		pts.append(p)
		rr.append(lerp(0.0019, 0.0009, u))
	b.tube(pts, rr, 3, Assets.TENDRIL)


# --- flowers ------------------------------------------------------------------

func _flower(b: MB, base: Vector3, f: Vector3, fc: Dictionary, s: float = 1.0) -> void:
	f = f.normalized()
	var u = (Vector3.UP - f * f.dot(Vector3.UP)).normalized()
	var sd = f.cross(u).normalized()
	# Calyx (five fused green sepals)
	b.tube([base - f * 0.004, base + f * 0.011 * s], [0.0032 * s, 0.0072 * s], 5, Assets.CALYX)
	var c0 = base + f * 0.011 * s
	# Standard (banner): the large upright petal at the back
	b.blade(c0 + u * 0.003 * s, (u * 0.92 - f * 0.28).normalized(), f, 0.034 * s, 0.042 * s,
		fc.standard, -0.22, -0.12, "round", 6 if detail > 0 else 4, fc.standard.darkened(0.08))
	# Wings: two side petals
	for sgn in [-1.0, 1.0]:
		b.blade(c0 + sd * sgn * 0.003 * s, (f * 0.85 + sd * sgn * 0.3 + u * 0.22).normalized(),
			sd * sgn, 0.025 * s, 0.017 * s, fc.wing, 0.3, 0.05, "narrow", 5 if detail > 0 else 3)
	# Keel: two lower petals joined like a boat; it encloses the stamens and stigma,
	# which is why pea flowers normally pollinate themselves.
	for sgn in [-1.0, 1.0]:
		b.blade(c0 - u * 0.003 * s + sd * sgn * 0.0014 * s, (f * 0.9 - u * 0.22).normalized(),
			sd * sgn, 0.021 * s, 0.01 * s, fc.keel, 0.4, 0.05, "narrow", 4 if detail > 0 else 3)


func _bud(b: MB, base: Vector3, f: Vector3, fc: Dictionary) -> void:
	b.tube([base - f * 0.003 * org, base + f * 0.008 * org], [0.0028 * org, 0.0055 * org], 5, Assets.CALYX)
	var basis = _basis_from_x(f)
	b.ellipsoid(base + f * 0.015 * org, Vector3(0.011, 0.006, 0.0055) * org, 6, 4,
		fc.standard.linear_interpolate(Assets.CALYX, 0.45), basis)


func _peduncle(b: MB, node: Vector3, d: Vector3, length: float) -> Array:
	var origin = node + d * 0.007
	var dir = (d * 0.6 + Vector3.UP * 0.8).normalized()
	var pts = []
	for i in 4:
		var u = i / 3.0
		pts.append(origin + dir * length * u + d * 0.25 * length * u * u)
	b.tube(pts, [0.0024, 0.0021, 0.0019, 0.0017], 3, Assets.STEM)
	return [pts[3], (pts[3] - pts[2]).normalized()]


func _peduncle_flowers(b: MB, node: Vector3, d: Vector3, fc: Dictionary, count: int) -> void:
	var tip: Array = _peduncle(b, node, d, 0.075 * org)
	var side = d.cross(Vector3.UP).normalized()
	for i in count:
		var off = 0.0 if count == 1 else (-1.0 if i == 0 else 1.0)
		var f = (d * 0.85 + Vector3.DOWN * 0.15 + side * off * 0.55).normalized()
		var base: Vector3 = tip[0] + side * off * 0.006 * org + f * 0.008 * org
		b.tube([tip[0], base], [0.0014, 0.0012], 3, Assets.STEM)
		_flower(b, base, f, fc, org)


func _peduncle_bud(b: MB, node: Vector3, d: Vector3, fc: Dictionary) -> void:
	var tip: Array = _peduncle(b, node, d, 0.05 * org)
	_bud(b, tip[0], (d + Vector3.UP * 0.3).normalized(), fc)


func _basis_from_x(x: Vector3) -> Basis:
	x = x.normalized()
	var y = Vector3.UP - x * x.dot(Vector3.UP)
	if y.length_squared() < 0.001:
		y = Vector3.FORWARD
	y = y.normalized()
	var z = x.cross(y).normalized()
	return Basis(x, y, z)


func _peduncle_young_pod(b: MB, node: Vector3, d: Vector3, fc: Dictionary) -> void:
	var tip: Array = _peduncle(b, node, d, 0.07 * org)
	var hang = (d * 0.6 + Vector3.DOWN * 0.8).normalized()
	var basis = _basis_from_x(hang)
	b.tube([tip[0] - hang * 0.004, tip[0] + hang * 0.008], [0.002, 0.0055], 5, Assets.CALYX)
	# A young, still-flat pod with the withered standard petal at its base.
	b.blade(tip[0] + hang * 0.006 * org, hang, basis.y, 0.05 * org, 0.013 * org,
		Assets.pod_color(pheno.pod_colour).lightened(0.1), 0.35, 0.0, "narrow", 5)
	b.blade(tip[0] + hang * 0.004 * org, (basis.y - hang * 0.3).normalized(), hang, 0.016 * org, 0.018 * org,
		fc.standard.linear_interpolate(Color("b9a77e"), 0.55), -0.2, -0.1, "round", 3)


func _peduncle_pods(b: MB, node: Vector3, d: Vector3, count: int) -> void:
	var tip: Array = _peduncle(b, node, d, 0.07 * org)
	var side = d.cross(Vector3.UP).normalized()
	for i in count:
		var off = 0.0 if count == 1 else (-1.0 if i == 0 else 1.0)
		var hang = (d * 0.5 + Vector3.DOWN * 0.85 + side * off * 0.35).normalized()
		var basis = _basis_from_x(hang)
		_pod_slots.append({"pos": tip[0] + side * off * 0.004, "basis": basis})


func _terminal_cluster(b: MB, nodes: Array, n_nodes: int, fc: Dictionary) -> void:
	var apex: Vector3 = nodes[n_nodes]
	for i in 5:
		var az = i * TAU / 5.0 + 0.4
		var h = Vector3(cos(az), 0, sin(az))
		var dir = (h * 0.75 + Vector3.UP * 0.6).normalized()
		var end = apex - Vector3.UP * 0.01 + dir * 0.035 * org
		b.tube([apex - Vector3.UP * 0.012, end], [0.0022, 0.0016], 3, Assets.STEM)
		if i < 3:
			_flower(b, end + h * 0.004 * org, (h * 0.9 + Vector3.UP * 0.1).normalized(), fc, org)
		else:
			_bud(b, end, (h + Vector3.UP * 0.5).normalized(), fc)
	var below: Vector3 = nodes[n_nodes - 1]
	for i in 3:
		var az = 0.9 + i * 2.1
		var h = Vector3(cos(az), 0, sin(az))
		var start = below + Vector3.UP * 0.004
		var end = start + (h * 0.8 + Vector3.UP * 0.35).normalized() * 0.045 * org
		b.tube([start, end], [0.0022, 0.0018], 3, Assets.STEM)
		var hang = (h * 0.55 + Vector3.DOWN * 0.8).normalized()
		_pod_slots.append({"pos": end, "basis": _basis_from_x(hang)})


# --- pot ------------------------------------------------------------------------

func _build_pot() -> void:
	var b = MB.new()
	var seg = 18 if detail > 0 else 10
	var body_col = Color("23282a")
	var rim_col = Color("3a4143")
	b.lathe(Vector3.ZERO, [[0.0, -0.17], [0.072, -0.17], [0.085, -0.165], [0.108, -0.012],
		[0.116, -0.008], [0.116, 0.008], [0.104, 0.008]],
		seg, [body_col, body_col, body_col, body_col.lightened(0.05), rim_col, rim_col, rim_col])
	b.disc(Vector3(0, -0.006, 0), 0.105, seg, Color("3b2d22"), Color("2a2019"), 1)
	pot = MeshInstance.new()
	pot.mesh = b.commit()
	pot.material_override = Assets.mat_solid
	add_child(pot)
