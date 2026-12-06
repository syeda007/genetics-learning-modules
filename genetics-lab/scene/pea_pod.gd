# A pea pod (legume) built from two valves that open along the suture to show the seeds.
# Pod shape (inflated / constricted) and pod colour are maternal tissue: they follow the
# genotype of the plant the pod grows on. The seeds inside are the next generation.
# Local axes: +X runs from the stalk to the tip, +Y is the dorsal (upper) suture.
extends Spatial

const MB = preload("res://scene/mesh_builder.gd")

signal opened
signal closed

var length = 0.11
var height = 0.017
var thick = 0.0115
var pod_shape = "Inflated"
var pod_colour = "Green"
var seeds = []          # [{shape, colour, genotype}]
var seed_nodes = []
var is_open = false
var pick_area: Area
var _pivots = []
var _seed_shapes = []
var _hinge_y = 0.0


func build(p: Dictionary) -> void:
	pod_shape = p.get("pod_shape", "Inflated")
	pod_colour = p.get("pod_colour", "Green")
	seeds = p.get("seeds", [])
	length = p.get("length", length)
	var col: Color = Assets.pod_color(pod_colour)
	_hinge_y = height * 0.72
	var steps = 34 if pod_shape == "Constricted" else 18
	if p.get("static", false):
		# Display-only pod (offspring rows): both valves + calyx in ONE mesh = one draw call.
		var sb = MB.new()
		for side in [1, -1]:
			_valve(sb, side, 24 if pod_shape == "Constricted" else 12, col, 0.0)
		sb.tube([Vector3(-0.012, 0, 0), Vector3(0.002, 0, 0)], [0.002, 0.006], 5, Assets.CALYX)
		var smi = MeshInstance.new()
		smi.mesh = sb.commit()
		smi.material_override = Assets.mat_plant
		add_child(smi)
		return
	for side in [1, -1]:
		var pivot = Spatial.new()
		pivot.translation = Vector3(0, _hinge_y, 0)
		add_child(pivot)
		var b = MB.new()
		_valve(b, side, steps, col, -_hinge_y)
		var mi = MeshInstance.new()
		mi.mesh = b.commit()
		mi.material_override = Assets.mat_plant
		pivot.add_child(mi)
		_pivots.append(pivot)
	# Calyx left at the stalk end after flowering.
	var cb = MB.new()
	cb.tube([Vector3(-0.012, 0, 0), Vector3(0.002, 0, 0)], [0.002, 0.006], 5, Assets.CALYX)
	var calyx = MeshInstance.new()
	calyx.mesh = cb.commit()
	calyx.material_override = Assets.mat_plant
	add_child(calyx)
	_build_seeds()
	_build_pick_area()


func _prof(t: float) -> float:
	var tt = clamp(t * 0.97 + 0.015, 0.0, 1.0)
	return pow(sin(PI * tt), 0.42)


func _constriction(t: float) -> float:
	if pod_shape != "Constricted" or seeds.empty():
		return 1.0
	var u = (t - 0.08) / 0.84
	if u <= 0.0 or u >= 1.0:
		return 0.55
	return 0.42 + 0.58 * abs(sin(PI * seeds.size() * u))


func _yc(t: float) -> float:
	return -0.05 * length * sin(PI * t)


func _a(t: float) -> float:
	var m = _constriction(t)
	return height * _prof(t) * (0.8 + 0.2 * m)


func _b(t: float) -> float:
	var base = thick if pod_shape == "Inflated" else thick * 0.95
	return base * _prof(t) * _constriction(t)


func _valve(b: MB, side: int, steps: int, col: Color, y_offset: float) -> void:
	var th_steps = 7
	var prev = []
	for i in range(steps + 1):
		var t = float(i) / steps
		var a = max(_a(t), 0.0004)
		var bb = max(_b(t), 0.0004)
		var yc = _yc(t)
		var row = []
		for k in range(th_steps + 1):
			var th = PI * k / th_steps
			var p = Vector3(t * length, yc + a * cos(th) + y_offset, side * bb * sin(th))
			var nrm = Vector3(0, cos(th) / a, side * sin(th) / bb).normalized()
			var cc = col
			if k == 0 or k == th_steps:
				cc = col.darkened(0.12)          # sutures
			elif k == th_steps / 2:
				cc = col.lightened(0.07)         # light catches the belly
			row.append(b.vert(p, nrm, cc))
		if i > 0:
			for k in range(th_steps):
				var out = Vector3(0, cos(PI * (k + 0.5) / th_steps), side * sin(PI * (k + 0.5) / th_steps))
				b.quad_out(prev[k], row[k], row[k + 1], prev[k + 1], out)
		prev = row


func seed_positions() -> Array:
	var out = []
	var n = seeds.size()
	for i in n:
		var t = 0.08 + (i + 0.5) / float(n) * 0.84
		var r = min(_a(t) * 0.85, thick * 0.92)
		out.append([Vector3(t * length, _yc(t), 0), r])
	return out


func _build_seeds() -> void:
	var pos = seed_positions()
	for i in seeds.size():
		var s: Dictionary = seeds[i]
		var mi = MeshInstance.new()
		mi.mesh = Assets.seed_mesh(s.shape == "Round", s.colour, i)
		mi.material_override = Assets.mat_seed
		mi.translation = pos[i][0]
		mi.scale = Vector3.ONE * pos[i][1]
		mi.rotation = Vector3(0.3 * i, 1.1 * i, 0.0)
		mi.visible = false
		add_child(mi)
		var area = Area.new()
		area.collision_layer = 2
		area.collision_mask = 0
		area.monitoring = false
		var cs = CollisionShape.new()
		var sh = SphereShape.new()
		sh.radius = pos[i][1] * 1.35
		cs.shape = sh
		cs.disabled = true
		area.add_child(cs)
		area.translation = pos[i][0]
		area.set_meta("pick", {"type": "seed", "pod": self, "index": i})
		add_child(area)
		seed_nodes.append(mi)
		_seed_shapes.append(cs)


func _build_pick_area() -> void:
	pick_area = Area.new()
	pick_area.collision_layer = 2
	pick_area.collision_mask = 0
	pick_area.monitoring = false
	var cs = CollisionShape.new()
	var box = BoxShape.new()
	box.extents = Vector3(length * 0.5, height * 1.6, thick * 2.2)
	cs.shape = box
	pick_area.add_child(cs)
	pick_area.translation = Vector3(length * 0.5, _yc(0.5), 0)
	pick_area.set_meta("pick", {"type": "pod", "pod": self})
	add_child(pick_area)


func open(animated: bool = true) -> void:
	if is_open:
		return
	is_open = true
	for s in seed_nodes:
		s.visible = true
	for cs in _seed_shapes:
		cs.disabled = false
	_animate(1.3, animated)
	emit_signal("opened")


func close(animated: bool = true) -> void:
	if not is_open:
		return
	is_open = false
	for cs in _seed_shapes:
		cs.disabled = true
	_animate(0.0, animated)
	emit_signal("closed")
	if animated:
		yield(get_tree().create_timer(0.45), "timeout")
	if not is_open:
		for s in seed_nodes:
			s.visible = false


func _animate(angle: float, animated: bool) -> void:
	for i in _pivots.size():
		var target = -angle if i == 0 else angle
		if animated:
			var tw = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw.tween_property(_pivots[i], "rotation:x", target, 0.5)
		else:
			_pivots[i].rotation.x = target


func set_seed_highlight(index: int) -> void:
	var pos = seed_positions()
	for i in seed_nodes.size():
		var base: float = pos[i][1]
		var target = base * (1.35 if i == index else 1.0)
		var tw = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(seed_nodes[i], "scale", Vector3.ONE * target, 0.25)
		tw.parallel().tween_property(seed_nodes[i], "translation:z", (0.006 if i == index else 0.0), 0.25)


func seed_center_global(index: int) -> Vector3:
	return seed_nodes[index].global_transform.origin
