# Autoload "Assets": shared materials, botanical colours and cached procedural meshes.
# Sharing materials/meshes keeps draw-call state changes and GPU memory low on the Pi.
extends Node

const MB = preload("res://scene/mesh_builder.gd")

# Botanical colours (used by both 3D meshes and 2D trait icons so they always match).
const LEAF = Color("6a9d57")
const LEAF_DARK = Color("4f7f44")
const STEM = Color("74a35a")
const STIPULE = Color("66a056")
const TENDRIL = Color("8ab565")
const SEED_YELLOW = Color("e0c262")
const SEED_GREEN = Color("8fae4c")
const POD_GREEN = Color("5f9c3c")
const POD_YELLOW = Color("d8c053")
const FLOWER_PURPLE_STANDARD = Color("b48fd0")
const FLOWER_PURPLE_WING = Color("6c2b70")
const FLOWER_WHITE_STANDARD = Color("f4f1e7")
const FLOWER_WHITE_WING = Color("e9e6dc")
const KEEL = Color("e3e5d6")
const CALYX = Color("6aa24c")

var mat_plant: SpatialMaterial      # vertex-coloured, double sided (leaves, petals, pods)
var mat_solid: SpatialMaterial      # vertex-coloured, back-face culled (pots, seeds)
var mat_seed: SpatialMaterial
var mat_unshaded: SpatialMaterial   # backdrop, floor glow, rulers (no lighting cost)
var mat_unshaded_alpha: SpatialMaterial
var mat_highlight: SpatialMaterial
var mat_billboard: SpatialMaterial  # unshaded, turns to face the camera (gel lanes, microscope views)

var _seed_meshes = {}


func _enter_tree() -> void:
	mat_plant = _vc_material(true)
	mat_plant.roughness = 0.85
	mat_solid = _vc_material(false)
	mat_solid.roughness = 0.7
	mat_seed = _vc_material(false)
	mat_seed.roughness = 0.75
	mat_seed.metallic_specular = 0.3
	mat_unshaded = _vc_material(false)
	mat_unshaded.flags_unshaded = true
	mat_unshaded_alpha = _vc_material(true)
	mat_unshaded_alpha.flags_unshaded = true
	mat_unshaded_alpha.flags_transparent = true
	mat_billboard = _vc_material(true)
	mat_billboard.flags_unshaded = true
	mat_billboard.params_billboard_mode = SpatialMaterial.BILLBOARD_FIXED_Y
	mat_highlight = SpatialMaterial.new()
	mat_highlight.flags_unshaded = true
	mat_highlight.flags_transparent = true
	mat_highlight.albedo_color = Color(0.55, 0.85, 0.8, 0.35)
	mat_highlight.params_cull_mode = SpatialMaterial.CULL_FRONT


func _vc_material(double_sided: bool) -> SpatialMaterial:
	var m = SpatialMaterial.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	if double_sided:
		m.params_cull_mode = SpatialMaterial.CULL_DISABLED
	return m


func seed_color(seed_colour_phenotype: String) -> Color:
	return SEED_YELLOW if seed_colour_phenotype == "Yellow" else SEED_GREEN


func pod_color(pod_colour_phenotype: String) -> Color:
	return POD_GREEN if pod_colour_phenotype == "Green" else POD_YELLOW


func flower_colors(flower_colour_phenotype: String) -> Dictionary:
	if flower_colour_phenotype == "Purple":
		return {"standard": FLOWER_PURPLE_STANDARD, "wing": FLOWER_PURPLE_WING, "keel": KEEL.linear_interpolate(FLOWER_PURPLE_STANDARD, 0.25)}
	return {"standard": FLOWER_WHITE_STANDARD, "wing": FLOWER_WHITE_WING, "keel": KEEL}


# --- seeds ------------------------------------------------------------------------

# Unit-radius pea seed mesh (round or wrinkled), cached; a few variants per type so a
# tray of seeds does not look cloned.
func seed_mesh(round_shape: bool, seed_colour_phenotype: String, variant: int = 0) -> ArrayMesh:
	var key = "%s_%s_%d" % [round_shape, seed_colour_phenotype, variant % 3]
	if _seed_meshes.has(key):
		return _seed_meshes[key]
	var gen = SeedShape.new(round_shape, variant)
	var b = MB.new()
	var col = seed_color(seed_colour_phenotype)
	var radii = Vector3(1.0, 0.92, 0.96) if round_shape else Vector3(1.0, 0.82, 0.9)
	b.ellipsoid(Vector3.ZERO, radii, 14 if round_shape else 18, 10 if round_shape else 13, col,
		Basis(), gen, "disp", gen, "tint")
	if not round_shape:
		b.smooth_normals()
	var m = b.commit()
	_seed_meshes[key] = m
	return m


class SeedShape:
	extends Reference
	var round_shape = true
	var dents = []

	func _init(r: bool, variant: int) -> void:
		round_shape = r
		var rng = RandomNumberGenerator.new()
		rng.seed = 1234 + variant * 77 + (0 if r else 999)
		var count = 0 if r else 16
		for _i in count:
			var d = Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized()
			dents.append([d, rng.randf_range(0.12, 0.24), rng.randf_range(0.3, 0.55)])

	# Wrinkled peas: the seed loses water unevenly as it dries, leaving irregular dents and
	# angular ridges. Round seeds are smooth and nearly spherical.
	func disp(d: Vector3) -> float:
		if round_shape:
			return 1.0 + 0.012 * sin(d.x * 5.0 + d.z * 3.0)
		var s = 1.0
		for dent in dents:
			var cosang: float = d.dot(dent[0])
			var w: float = dent[2]
			if cosang > 1.0 - w:
				var k = (cosang - (1.0 - w)) / w
				s -= dent[1] * k * k
		return s

	func tint(d: Vector3, col: Color) -> Color:
		# Hilum: the small scar where the seed was attached to the pod.
		if d.dot(Vector3(0, 0, 1)) > 0.975:
			return col.darkened(0.3)
		return col.darkened(0.08 * (1.0 - d.y)) if round_shape else col.darkened(0.12 * (1.0 - disp(d)))


# Pre-built glow quad texture-free: radial "pool of light" disc used under specimens.
func light_pool_mesh(radius: float, center_col: Color) -> ArrayMesh:
	var b = MB.new()
	b.disc(Vector3.ZERO, radius, 40, center_col, Color(center_col.r, center_col.g, center_col.b, 0.0), 6)
	return b.commit()
