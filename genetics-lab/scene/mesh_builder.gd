# Minimal fast mesh builder (pool arrays -> ArrayMesh) with vertex colours.
# Triangles are given in any order; tri_out() fixes winding so faces point outward,
# so closed shapes work with back-face culling (Godot front faces are clockwise).
extends Reference

var v = PoolVector3Array()
var n = PoolVector3Array()
var c = PoolColorArray()
var idx = PoolIntArray()


func vert(p: Vector3, nrm: Vector3, col: Color) -> int:
	v.append(p)
	n.append(nrm)
	c.append(col)
	return v.size() - 1


func tri(a: int, b: int, d: int) -> void:
	idx.append(a)
	idx.append(b)
	idx.append(d)


# Add triangle so its geometric normal points along `outward`.
func tri_out(a: int, b: int, d: int, outward: Vector3) -> void:
	var fn: Vector3 = (v[d] - v[a]).cross(v[b] - v[a])
	if fn.dot(outward) >= 0.0:
		tri(a, b, d)
	else:
		tri(a, d, b)


func quad_out(a: int, b: int, d: int, e: int, outward: Vector3) -> void:
	tri_out(a, b, d, outward)
	tri_out(a, d, e, outward)


func tri_count() -> int:
	return idx.size() / 3


# Recompute smooth normals from faces (used for displaced shapes such as wrinkled seeds).
func smooth_normals() -> void:
	var acc = []
	acc.resize(v.size())
	for i in v.size():
		acc[i] = Vector3.ZERO
	for t in range(0, idx.size(), 3):
		var a = idx[t]
		var b = idx[t + 1]
		var d = idx[t + 2]
		var fn: Vector3 = (v[d] - v[a]).cross(v[b] - v[a])
		acc[a] += fn
		acc[b] += fn
		acc[d] += fn
	for i in v.size():
		n[i] = acc[i].normalized() if acc[i].length_squared() > 0.0 else Vector3.UP


func commit(mesh: ArrayMesh = null) -> ArrayMesh:
	var arr = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_INDEX] = idx
	var m: ArrayMesh = mesh if mesh != null else ArrayMesh.new()
	if v.size() > 0:
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


# --- primitives ---------------------------------------------------------------

# Tube through points with per-point radius. colors: Color or Array of Color (per point).
func tube(pts: Array, radii: Array, seg: int, colors, cap_end: bool = false) -> void:
	if pts.size() < 2:
		return
	var t0: Vector3 = (pts[1] - pts[0]).normalized()
	var ref = Vector3.UP if abs(t0.dot(Vector3.UP)) < 0.9 else Vector3.RIGHT
	var nrm = t0.cross(ref).normalized()
	var prev_ring = []
	for i in pts.size():
		var t: Vector3
		if i == 0:
			t = (pts[1] - pts[0])
		elif i == pts.size() - 1:
			t = (pts[i] - pts[i - 1])
		else:
			t = (pts[i + 1] - pts[i - 1])
		t = t.normalized()
		nrm = (nrm - t * nrm.dot(t))
		if nrm.length_squared() < 1e-8:
			nrm = t.cross(Vector3.RIGHT)
		nrm = nrm.normalized()
		var bin = t.cross(nrm)
		var col: Color = colors[i] if typeof(colors) == TYPE_ARRAY else colors
		var ring = []
		for s in seg:
			var a = TAU * s / seg
			var dir: Vector3 = nrm * cos(a) + bin * sin(a)
			ring.append(vert(pts[i] + dir * radii[i], dir, col))
		if i > 0:
			for s in seg:
				var s2 = (s + 1) % seg
				var a0: int = prev_ring[s]
				var a1: int = prev_ring[s2]
				var b0: int = ring[s]
				var b1: int = ring[s2]
				var mid: Vector3 = (v[a0] + v[b1]) * 0.5
				var out: Vector3 = mid - (pts[i] + pts[i - 1]) * 0.5
				quad_out(a0, b0, b1, a1, out)
		prev_ring = ring
	if cap_end:
		var last: Vector3 = pts[pts.size() - 1]
		var tip_dir: Vector3 = (last - pts[pts.size() - 2]).normalized()
		var col2: Color = colors[pts.size() - 1] if typeof(colors) == TYPE_ARRAY else colors
		var tip = vert(last + tip_dir * radii[radii.size() - 1] * 0.6, tip_dir, col2)
		for s in seg:
			tri_out(prev_ring[s], prev_ring[(s + 1) % seg], tip, tip_dir)


# Flat leaf/petal blade along `dir` from `base`, facing `up`. Double-sided material expected.
# shape: "ovate" (leaflets, stipules), "round" (standard petal), "narrow" (wings, sepals)
func blade(base: Vector3, dir: Vector3, up: Vector3, length: float, width: float,
		col: Color, cup: float = 0.15, droop: float = 0.1, shape: String = "ovate",
		steps: int = 6, edge_col = null) -> void:
	dir = dir.normalized()
	var side = dir.cross(up).normalized()
	var nrm = side.cross(dir).normalized()
	var cols = [-1.0, -0.45, 0.0, 0.45, 1.0]
	var prev = []
	for i in range(steps + 1):
		var t = float(i) / steps
		var w: float
		match shape:
			"round":
				w = width * sqrt(max(0.0, sin(PI * pow(t, 0.7))))
			"narrow":
				w = width * sin(PI * pow(t, 0.9))
			"stipule":
				w = width * sin(PI * pow(t, 0.55))
			_:
				w = width * sin(PI * pow(t, 0.72))
		var row = []
		for s in cols:
			var p: Vector3 = base + dir * (t * length) + side * (s * w * 0.5)
			p += nrm * (cup * width * s * s - droop * length * t * t)
			var cc: Color = col
			if edge_col != null and abs(s) > 0.9:
				cc = edge_col
			elif s == 0.0:
				cc = col.lightened(0.08)
			var nn: Vector3 = (nrm - side * (s * cup * 0.8)).normalized()
			row.append(vert(p, nn, cc))
		if i > 0:
			for k in range(cols.size() - 1):
				quad_out(prev[k], row[k], row[k + 1], prev[k + 1], nrm)
		prev = row


# Ellipsoid / sphere with optional radial displacement function owner.func(dir)->scale.
func ellipsoid(center: Vector3, radii: Vector3, lon: int, lat: int, col: Color,
		basis: Basis = Basis(), disp_owner: Object = null, disp_method: String = "",
		color_owner: Object = null, color_method: String = "") -> void:
	var rows = []
	for j in range(lat + 1):
		var th = PI * j / lat
		var row = []
		for i in lon:
			var ph = TAU * i / lon
			var d = Vector3(sin(th) * cos(ph), cos(th), sin(th) * sin(ph))
			var s = 1.0
			if disp_owner != null:
				s = disp_owner.call(disp_method, d)
			var lp = Vector3(d.x * radii.x, d.y * radii.y, d.z * radii.z) * s
			var cc = col
			if color_owner != null:
				cc = color_owner.call(color_method, d, col)
			var nn = Vector3(d.x / radii.x, d.y / radii.y, d.z / radii.z).normalized()
			row.append(vert(center + basis.xform(lp), basis.xform(nn).normalized(), cc))
		rows.append(row)
	for j in range(1, lat + 1):
		for i in lon:
			var i2 = (i + 1) % lon
			var a: int = rows[j - 1][i]
			var b: int = rows[j][i]
			var d2: int = rows[j][i2]
			var e: int = rows[j - 1][i2]
			var mid: Vector3 = (v[a] + v[d2]) * 0.5
			var out: Vector3 = mid - center
			if j > 1:
				tri_out(a, b, d2, out)
			if j < lat:
				tri_out(a, d2, e, out)


# Vertical surface of revolution: profile = [[radius, y], ...] bottom to top.
func lathe(center: Vector3, profile: Array, seg: int, colors, inward: bool = false) -> void:
	var rows = []
	for k in profile.size():
		var r: float = profile[k][0]
		var y: float = profile[k][1]
		var col: Color = colors[k] if typeof(colors) == TYPE_ARRAY else colors
		var row = []
		for i in seg:
			var a = TAU * i / seg
			var d = Vector3(cos(a), 0, sin(a))
			var nn = d * (-1.0 if inward else 1.0)
			row.append(vert(center + d * r + Vector3(0, y, 0), nn, col))
		rows.append(row)
	for k in range(1, profile.size()):
		for i in seg:
			var i2 = (i + 1) % seg
			var a: int = rows[k - 1][i]
			var b: int = rows[k][i]
			var d2: int = rows[k][i2]
			var e: int = rows[k - 1][i2]
			var mid: Vector3 = (v[a] + v[d2]) * 0.5
			var out = Vector3(mid.x - center.x, 0, mid.z - center.z)
			if inward:
				out = -out
			if profile[k][0] < 0.0001 and profile[k - 1][0] < 0.0001:
				continue
			# flat rings (same y): face up or down
			if abs(profile[k][1] - profile[k - 1][1]) < 0.00001:
				out = Vector3.UP if profile[k][0] < profile[k - 1][0] else Vector3.DOWN
			quad_out(a, b, d2, e, out)


# Flat disc facing up (or down) with radial colour gradient (inner -> outer).
func disc(center: Vector3, radius: float, seg: int, inner: Color, outer: Color,
		rings: int = 1, face_up: bool = true) -> void:
	var up = Vector3.UP if face_up else Vector3.DOWN
	var mid = vert(center, up, inner)
	var prev = []
	for r in range(1, rings + 1):
		var f = float(r) / rings
		var row = []
		for i in seg:
			var a = TAU * i / seg
			row.append(vert(center + Vector3(cos(a), 0, sin(a)) * radius * f, up, inner.linear_interpolate(outer, f)))
		for i in seg:
			var i2 = (i + 1) % seg
			if r == 1:
				tri_out(mid, row[i], row[i2], up)
			else:
				quad_out(prev[i], row[i], row[i2], prev[i2], up)
		prev = row
