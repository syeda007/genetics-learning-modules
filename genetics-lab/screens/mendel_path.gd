# Mendel's experiments: a guided path through Mendel's work on one characteristic (any of the
# seven: the student picks it, stem height by default), one stage after another, so a student
# never has to go back to learn the next idea. Shown here for stem height:
#
#   1 Pure line     tall TT × tall TT          -> all tall: a pure line breeds true
#   2 Pure × pure   pure tall TT × pure dwarf tt -> F1: all Tt, all tall
#   3 F1 × F1       Tt × Tt                    -> F2: 1 TT : 2 Tt : 1 tt, 3 tall : 1 dwarf
#   4 Test cross    a tall F2 plant (genes hidden) × dwarf tt -> its genes show in the children
#   Free cross      opens the cross bench (any parents, two traits, chi-square) on the same trait
#
# Every stage runs the same way, with as little text as possible:
#   PARENTS   two 3D plants, each with a card above it (height, genotype, phenotype, gametes).
#             The student taps the plant (or card) that will be the female seed parent; the
#             other becomes the male pollen parent. Then they predict: how many of 4 tall?
#   CROSS     pollen flies to the seed parent, the gametes drop into the Punnett square and
#             its 4 boxes fill.
#   CHILDREN  the camera glides to the 4 children growing from the soil; their cards fan out
#             from the Punnett square. Phenotype and genotype ratios, the prediction checked,
#             one key idea, then Next.
# Four children per cross, one for each Punnett box, so the ratio always shows. Children with
# the same genotype (Tt from T egg + t pollen, or t egg + T pollen) light up together.
# Peas have flowers with both male and female parts: "female" and "male" here are the roles
# Mendel gave the two plants (he removed the stamens of the seed parent and dusted on pollen).
#
# params: trait (a Pea trait key), stage (0..3),
#         mystery ("TT"|"Tt": fixes the test-cross plant as pure or hybrid, for tests)
extends "res://screens/screen_base.gd"

const Pea = preload("res://core/genetics/pea_traits.gd")
const Cross = preload("res://core/genetics/cross.gd")
const TraitIcon = preload("res://ui/trait_icon.gd")
const PunnettGrid = preload("res://ui/punnett_grid.gd")
const CardFan = preload("res://ui/card_fan.gd")
const SexSymbol = preload("res://ui/sex_symbol.gd")
const LabSet = preload("res://scene/lab_set.gd")
const PeaPlant = preload("res://scene/pea_plant.gd")

const STAGE_CHIPS = ["Pure line", "Pure × pure", "F1 × F1", "Test cross"]
const SEED_TRAITS = ["seed_shape", "seed_colour"]
const KIDS = ["CHILDREN", "F1 CHILDREN", "F2 CHILDREN", "TEST-CROSS CHILDREN"]
const HEIGHT_M = {"Tall": "about 1.3 m", "Dwarf": "about 0.4 m"}

# One fixed camera view for the parents and one for the children: the "shift" glides between.
const VIEW_PARENTS = Vector3(-3.2, 0.62, 0.0)
const VIEW_CHILDREN = Vector3(1.2, 0.62, 0.0)
const VIEW_DIST = 4.3
const VIEW_PITCH = -0.12
const PARENT_X = [505.0, 835.0]                 # screen x of the parent plants and cards
const CHILD_X = [409.0, 577.0, 745.0, 913.0]    # screen x of the children and their cards
const SOIL_Y = 540.0                            # screen y of soil level

var trait = "stem_length"
var gene
var stage = 0
var reached = 0
var phase = "parents"      # parents -> crossing -> children (-> done)
var parents = []
var female = -1            # which parent (0 or 1) is the seed parent; -1 until the student picks
var guess = -1             # predicted number of tall children out of 4
var deduced = ""           # test cross: the student's answer, "TT" or "Tt"
var mystery = ""
var fixed_mystery = ""
var result = {}
var children = []          # the 4 Punnett boxes, row by row
var inspected = -1

var lab
var rig
var plant_root: Spatial
var parent_pos = []
var child_pos = []
var discs = []
var rulers = []
var mat_on: SpatialMaterial
var mat_same: SpatialMaterial

var left: VBoxContainer
var overlay: Control
var parent_cards = []
var gamete_views = []
var fan
var pg
var hint: Label
var stage_chips = []


func build() -> void:
	trait = params.get("trait", "stem_length")
	if not Pea.ORDER.has(trait):
		trait = "stem_length"
	gene = Pea.gene(trait)
	randomize()
	stage = int(clamp(int(params.get("stage", 0)), 0, 3))
	reached = stage
	fixed_mystery = params.get("mystery", "")

	lab = LabSet.new()
	world.add_child(lab)
	lab.build({"pedestals": []})
	plant_root = Spatial.new()
	world.add_child(plant_root)
	rig = add_orbit_camera()
	rig.min_distance = 1.2
	rig.max_distance = 7.0
	rig.connect("tapped", self, "_on_tap")
	mat_on = _flat_mat(UI.AMBER)
	mat_same = _flat_mat(Color(UI.AMBER.r, UI.AMBER.g, UI.AMBER.b, 0.45))
	_place_plants()

	add_top_bar("")
	var seg = UI.hbox(4)
	for i in STAGE_CHIPS.size():
		var b = UI.button("%d  %s" % [i + 1, STAGE_CHIPS[i]], self, "_goto", [i], "chip", Vector2(0, 44))
		b.add_font_override("font", UI.font(15, "SemiBold"))
		b.add_stylebox_override("disabled", UI.box(Color(UI.SURFACE.r, UI.SURFACE.g, UI.SURFACE.b, 0.5), 12, UI.LINE, 1, 8, 6))
		b.add_color_override("font_color_disabled", UI.DIM)
		seg.add_child(b)
		stage_chips.append(b)
	var fc = UI.button("Free cross  ›", self, "_free_cross", [], "secondary", Vector2(0, 44))
	fc.add_font_override("font", UI.font(15, "SemiBold"))
	seg.add_child(fc)
	top_bar.add_child(seg)
	top_bar.move_child(seg, 2)

	var lp = UI.panel(14, 12)
	lp.rect_position = Vector2(12, 68)
	lp.rect_size = Vector2(288, 522)
	ui_root.add_child(lp)
	left = UI.vbox(6)
	lp.add_child(left)

	overlay = Control.new()
	overlay.set_anchors_preset(Control.PRESET_WIDE)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.add_child(overlay)
	fan = CardFan.new()
	fan.rect_position = Vector2(300, 64)
	fan.rect_size = Vector2(724, 250)
	fan.fan_center = Vector2(CHILD_X[0] + CHILD_X[3], 0) * 0.5 - Vector2(300, 0) + Vector2(0, 110)
	fan.spacing = CHILD_X[1] - CHILD_X[0]
	fan.connect("card_pressed", self, "_on_card")
	ui_root.add_child(fan)
	hint = UI.label("", 14, UI.DIM, "SemiBold")
	hint.rect_position = Vector2(312, 572)
	hint.rect_size = Vector2(700, 20)
	hint.align = Label.ALIGN_RIGHT
	ui_root.add_child(hint)

	_start_stage(true)


func _flat_mat(c: Color) -> SpatialMaterial:
	var m = SpatialMaterial.new()
	m.flags_unshaded = true
	m.flags_transparent = c.a < 1.0
	m.albedo_color = c
	return m


# Plants are placed where the two camera views show them under their cards.
func _place_plants() -> void:
	rig.frame(VIEW_CHILDREN, VIEW_DIST, 0.0, VIEW_PITCH, true)
	for x in CHILD_X:
		child_pos.append(_ground(Vector2(x, SOIL_Y), -0.19))
	rig.frame(VIEW_PARENTS, VIEW_DIST, 0.0, VIEW_PITCH, true)
	for x in PARENT_X:
		parent_pos.append(_ground(Vector2(x, SOIL_Y - 18), 0.0))
	rulers.append(lab.add_ruler(parent_pos[0] + Vector3(-0.42, 0, -0.12), 1.5))
	rulers.append(lab.add_ruler(child_pos[0] + Vector3(-0.36, 0, -0.12), 1.5))


func _ground(screen: Vector2, y: float) -> Vector3:
	var cam = rig.camera
	var o = cam.project_ray_origin(screen)
	var d = cam.project_ray_normal(screen)
	if abs(d.y) < 0.001:
		return Vector3(o.x, y, 0.0)
	return o + d * ((y - o.y) / d.y)


func _after(seconds: float, method: String, binds: Array = []) -> void:
	var tw = create_tween()
	tw.tween_interval(seconds)
	tw.tween_callback(self, method, binds)


func _clear(box: Node) -> void:
	for ch in box.get_children():
		ch.queue_free()


# --- the chosen characteristic: alleles and words ------------------------------------------------

func _d() -> String:
	return gene.alleles[0]


func _r() -> String:
	return gene.alleles[1]


func _dom() -> String:
	return gene.phenotype_of(_d() + _d())


func _rec() -> String:
	return gene.phenotype_of(_r() + _r())


func _title(s: int) -> String:
	if s == 1:
		return "%s × %s" % [_dom(), _rec().to_lower()]
	return STAGE_CHIPS[s]


func _goal(s: int) -> String:
	var dl = _dom().to_lower()
	var rl = _rec().to_lower()
	match s:
		0:
			return "Two pure %s plants. Can a %s child appear?" % [dl, rl]
		1:
			return "Pure %s × pure %s. What will the children look like?" % [dl, rl]
		2:
			return "Cross two F1 hybrids. Does %s come back?" % rl
	return "A %s F2 plant: %s or %s? Cross it with a %s plant to find out." % [dl, _d() + _d(), _d() + _r(), rl]


func _idea(s: int) -> String:
	match s:
		0:
			return "Like × like gives only like: a pure line breeds true."
		1:
			return "%s is hidden, not lost: every F1 child is %s." % [_rec(), _d() + _r()]
	return "%s returns when two hidden %s alleles meet (%s)." % [_rec(), _r(), _r() + _r()]


# What the card says under the look: real height for stem length, else the characteristic.
func _sub(look: String) -> String:
	return HEIGHT_M[look] if trait == "stem_length" else gene.name


func _stem(look: String) -> String:
	return look if trait == "stem_length" else "Tall"


func _look_label(look: String, size: int) -> Label:
	return UI.label(look, size if look.length() <= 8 else size - 4, UI.IVORY, "SemiBold")


# --- stages ------------------------------------------------------------------------------------

func _stage_parents() -> Array:
	var dd = _d() + _d()
	var dr = _d() + _r()
	var rr = _r() + _r()
	var pd = "Pure " + _dom().to_lower()
	var pr = "Pure " + _rec().to_lower()
	match stage:
		0:
			return [{"geno": dd, "name": pd}, {"geno": dd, "name": pd}]
		1:
			return [{"geno": dd, "name": pd}, {"geno": rr, "name": pr}]
		2:
			return [{"geno": dr, "name": "F1 hybrid"}, {"geno": dr, "name": "F1 hybrid"}]
	# One of the three dominant-looking F2 plants, at random (1 in 3 is pure). Genes hidden.
	if mystery == "":
		var pure = randi() % 3 == 0
		if fixed_mystery != "":
			pure = fixed_mystery == "TT"
		mystery = dd if pure else dr
	return [{"geno": mystery, "name": _dom() + " F2", "hidden": true}, {"geno": rr, "name": pr}]


func _start_stage(first: bool = false) -> void:
	phase = "parents"
	female = -1
	guess = -1
	deduced = ""
	inspected = -1
	result = {}
	children = []
	pg = null
	parents = _stage_parents()
	fan.clear()
	for ch in plant_root.get_children():
		ch.queue_free()
	discs = []
	for i in 2:
		_add_parent_plant(i)
	for r in rulers:
		r.visible = trait == "stem_length"    # a height scale only helps for stem height
	rig.smooth = 10.0 if first else 2.4
	rig.frame(VIEW_PARENTS, VIEW_DIST, 0.0, VIEW_PITCH, first)
	if not first:
		_after(2.5, "_smooth_back")
	_render_stepper()
	_render_parent_cards(0.15 if first else 0.9)
	_render_left()
	hint.text = "Tap a plant to make it the seed parent   ·   drag to turn"


func _smooth_back() -> void:
	rig.smooth = 10.0


func _goto(i: int) -> void:
	if i > reached or phase == "crossing":
		_render_stepper()
		return
	if i == 3 and stage != 3:
		mystery = ""
	stage = i
	_start_stage()


func _set_trait(t: String) -> void:
	if phase != "parents" or t == trait:
		_render_left()
		return
	trait = t
	gene = Pea.gene(t)
	mystery = ""
	_start_stage()


# The cross bench, on the same characteristic. Coming back returns to this stage.
func _free_cross() -> void:
	params["trait"] = trait
	params["stage"] = stage
	main.go("cross_bench", {"traits": [trait], "p1": _d() + _r(), "p2": _d() + _r()})


func _next() -> void:
	if stage >= STAGE_CHIPS.size() - 1:
		_finish()
		return
	stage += 1
	reached = max(reached, stage)
	if stage == 3:
		mystery = ""
	_start_stage()


func _render_stepper() -> void:
	for i in stage_chips.size():
		stage_chips[i].pressed = i == stage and phase != "done"
		stage_chips[i].disabled = i > reached


# --- 3D ----------------------------------------------------------------------------------------

func _add_parent_plant(i: int) -> void:
	var pos = parent_pos[i]
	lab.add_pedestal(pos, 0.24, plant_root)
	var plant = PeaPlant.new()
	plant_root.add_child(plant)
	plant.translation = pos
	var look = gene.phenotype_of(parents[i].geno)
	plant.build({trait: look}, [], 0, 11 + i * 5 + stage * 3, true, false)
	_add_seed(plant, look, i)
	_pick_area(pos, _stem(look), {"type": "parent", "index": i})


# Seed shape and colour belong to the seed itself: show the pea each plant grew from.
func _add_seed(plant: Spatial, look: String, variant: int) -> void:
	if not SEED_TRAITS.has(trait):
		return
	var mi = MeshInstance.new()
	var round_shape = look != "Wrinkled"
	var colour = look if trait == "seed_colour" else "Yellow"
	mi.mesh = Assets.seed_mesh(round_shape, colour, variant)
	mi.material_override = Assets.mat_seed
	mi.scale = Vector3.ONE * 0.055
	mi.translation = Vector3(0.07, 0.02, 0.09)   # on the soil, at the front of the pot
	plant.add_child(mi)


func _pick_area(pos: Vector3, look: String, meta: Dictionary) -> void:
	var a = Area.new()
	a.collision_layer = 8
	a.collision_mask = 0
	a.monitoring = false
	var cs = CollisionShape.new()
	var box = BoxShape.new()
	box.extents = Vector3(0.22, 0.7 if look == "Tall" else 0.25, 0.22)
	cs.shape = box
	a.add_child(cs)
	a.translation = pos + Vector3(0, box.extents.y, 0)
	a.set_meta("pick", meta)
	plant_root.add_child(a)


func _build_children_3d() -> void:
	discs = []
	for i in children.size():
		var pos = child_pos[i]
		var look = children[i].phenotype
		var plant = PeaPlant.new()
		plant_root.add_child(plant)
		plant.translation = pos
		plant.build({trait: look}, [], 0, 30 + i + stage * 7, true, false)
		_add_seed(plant, look, i + 2)
		# the children grow up out of the soil, one after another
		plant.scale = Vector3.ONE * 0.02
		var tw = plant.create_tween()
		tw.tween_property(plant, "scale", Vector3.ONE, 0.9).set_delay(0.45 + i * 0.16) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		var m = CylinderMesh.new()
		m.top_radius = 0.2
		m.bottom_radius = 0.2
		m.height = 0.008
		m.radial_segments = 24
		var d = MeshInstance.new()
		d.mesh = m
		d.translation = pos + Vector3(0, -0.165, 0)
		d.visible = false
		plant_root.add_child(d)
		discs.append(d)
		_pick_area(pos, _stem(look), {"type": "child", "index": i})


func _on_tap(pos: Vector2) -> void:
	var hit = rig.pick(pos, 8)
	if hit.empty():
		return
	if hit.type == "parent" and phase == "parents":
		_choose_female(hit.index)
	elif hit.type == "child" and (phase == "children" or phase == "done"):
		fan.lift(hit.index)
		_inspect(hit.index)


# --- cards ---------------------------------------------------------------------------------------

func _role(i: int) -> int:
	# 0 = female seed parent, 1 = male pollen parent, -1 = not chosen yet
	if female < 0:
		return -1
	return 0 if female == i else 1


func _role_color(i: int) -> Color:
	var r = _role(i)
	return UI.IVORY if r < 0 else (UI.P1 if r == 0 else UI.P2)


func _render_parent_cards(delay: float = -1.0) -> void:
	for c in parent_cards:
		c.queue_free()
	parent_cards = []
	gamete_views = []
	for i in 2:
		var c = _parent_card(i)
		overlay.add_child(c)
		c.rect_position = Vector2(PARENT_X[i] - 118, 76)
		parent_cards.append(c)
		if delay >= 0.0:
			c.modulate.a = 0.0
			var tw = c.create_tween().set_parallel(true)
			tw.tween_property(c, "modulate:a", 1.0, 0.35).set_delay(delay + i * 0.12)
			tw.tween_property(c, "rect_position:y", 76.0, 0.5).from(46.0).set_delay(delay + i * 0.12) \
				.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _card_box(border: Color, width: int) -> StyleBoxFlat:
	return UI.box(Color(UI.SURFACE_2.r, UI.SURFACE_2.g, UI.SURFACE_2.b, 0.95), 16, border, width, 12, 10)


func _parent_card(i: int) -> PanelContainer:
	var p = parents[i]
	var role = _role(i)
	var col = _role_color(i)
	var look = gene.phenotype_of(p.geno)
	var card = PanelContainer.new()
	card.add_stylebox_override("panel", _card_box(UI.LINE if role < 0 else col, 1 if role < 0 else 3))
	card.rect_min_size = Vector2(236, 0)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.connect("gui_input", self, "_on_parent_card_input", [i])
	var v = UI.vbox(5)
	card.add_child(v)
	var rr = UI.hbox(6)
	if role < 0:
		rr.add_child(SexSymbol.new().setup(false, UI.DIM, 18))
		rr.add_child(UI.label("Tap: seed parent?", 14, UI.DIM, "SemiBold"))
	else:
		rr.add_child(SexSymbol.new().setup(role == 1, col, 20))
		rr.add_child(UI.label("SEED PARENT" if role == 0 else "POLLEN PARENT", 14, col, "SemiBold"))
	v.add_child(rr)
	var h = UI.hbox(10)
	h.add_child(TraitIcon.new().setup(trait, look, 42))
	var lv = UI.vbox(0)
	lv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lv.add_child(_look_label(look, 22))
	lv.add_child(UI.label("%s · %s" % [p.name, _sub(look)], 13, UI.MUTED))
	h.add_child(lv)
	v.add_child(h)
	v.add_child(_row("Genotype", _geno_view(p.geno, "", p.get("hidden", false)), 84))
	v.add_child(_row("Phenotype", _look_label(look, 17), 84))
	var gv = _gametes_view(p, col)
	gamete_views.append(gv)
	v.add_child(_row("Gametes", gv, 84))
	v.add_child(_badge(p.geno, p.get("hidden", false), false))
	return card


func _child_card(i: int) -> PanelContainer:
	var cell = children[i]
	var look = cell.phenotype
	var card = PanelContainer.new()
	card.add_stylebox_override("panel", _child_box(i))
	card.rect_size = Vector2(152, 186)
	var v = UI.vbox(4)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(v)
	v.add_child(UI.label("CHILD %d" % (i + 1), 12, UI.DIM, "SemiBold"))
	var h = UI.hbox(6)
	h.add_child(TraitIcon.new().setup(trait, look, 36))
	var lv = UI.vbox(0)
	lv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lv.add_child(_look_label(look, 19))
	lv.add_child(UI.label(_sub(look), 11, UI.MUTED))
	h.add_child(lv)
	v.add_child(h)
	v.add_child(_row("Genotype", _geno_view(cell.genotype, cell.top_gamete, false), 68))
	v.add_child(_row("Phenotype", _look_label(look, 15), 68))
	v.add_child(_badge(cell.genotype, false, true))
	return card


func _child_box(i: int) -> StyleBoxFlat:
	if i == inspected:
		return _card_box(UI.AMBER, 3)
	if inspected >= 0 and children[i].genotype == children[inspected].genotype:
		return _card_box(Color(UI.AMBER.r, UI.AMBER.g, UI.AMBER.b, 0.6), 2)
	return _card_box(UI.LINE, 1)


func _row(name: String, value: Control, w: float) -> HBoxContainer:
	var h = UI.hbox(4)
	var l = UI.label(name, 13, UI.DIM, "SemiBold")
	l.rect_min_size = Vector2(w, 0)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(l)
	h.add_child(value)
	return h


# Genotype letters. For a child, each allele is coloured by the parent it came from
# (seed parent teal, pollen parent amber); egg = the allele from the seed parent.
func _geno_view(geno: String, egg: String, hidden: bool) -> HBoxContainer:
	var h = UI.hbox(1)
	var cols = [UI.IVORY, UI.IVORY]
	if egg != "":
		cols = [UI.P1, UI.P2] if geno[0] == egg else [UI.P2, UI.P1]
	h.add_child(UI.label(geno[0], 19, cols[0], "SemiBold"))
	h.add_child(UI.label("?" if hidden else geno[1], 19, UI.AMBER if hidden else cols[1], "SemiBold"))
	return h


func _gametes_view(p: Dictionary, col: Color) -> HBoxContainer:
	var h = UI.hbox(6)
	var g = p.geno
	var list = [g[0]]
	if p.get("hidden", false):
		list = [g[0], "?"]
	elif g[0] != g[1]:
		list = [g[0], g[1]]
	for k in list.size():
		if k > 0:
			var o = UI.label("or", 13, UI.DIM)
			o.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			h.add_child(o)
		h.add_child(UI.label(list[k], 19, UI.AMBER if list[k] == "?" else col, "SemiBold"))
	return h


func _badge(geno: String, hidden: bool, short: bool) -> Control:
	var text = ""
	var col = UI.GREEN
	if hidden:
		text = "Genes hidden"
		col = UI.DIM
	elif gene.is_homozygous(geno):
		text = "Pure line" if short else "Pure line · homozygous"
	else:
		text = "Hybrid" if short else "Hybrid · heterozygous"
		col = UI.AMBER
	var p = PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_horizontal = 0  # shrink to the start
	p.add_stylebox_override("panel", UI.box(Color(col.r, col.g, col.b, 0.16), 10, Color(col.r, col.g, col.b, 0.6), 1, 8, 2))
	p.add_child(UI.label(text, 13, col, "SemiBold"))
	return p


func _on_parent_card_input(event: InputEvent, i: int) -> void:
	if event is InputEventMouseButton and event.button_index == BUTTON_LEFT and not event.pressed:
		_choose_female(i)


func _choose_female(i: int) -> void:
	if phase != "parents" or female == i:
		return
	female = i
	Sound.play("click")
	_render_parent_cards()
	_render_left()


# --- left panel --------------------------------------------------------------------------------

func _render_left() -> void:
	_clear(left)
	match phase:
		"parents":
			_render_left_parents()
		"crossing", "children":
			_render_left_children()


func _render_left_parents() -> void:
	left.add_child(UI.label("CHARACTERISTIC · " + gene.name.to_upper(), 13, UI.TEAL, "SemiBold"))
	var tr = UI.hbox(3)
	for t in Pea.ORDER:
		var tb = UI.button("", self, "_set_trait", [t], "chip", Vector2(34, 38))
		tb.pressed = t == trait
		var tg = Pea.gene(t)
		var ic = TraitIcon.new().setup(t, tg.phenotype_of(tg.alleles[0] + tg.alleles[0]), 26)
		ic.rect_position = Vector2(4, 6)
		ic.rect_size = Vector2(26, 26)
		tb.add_child(ic)
		tr.add_child(tb)
	left.add_child(tr)
	left.add_child(UI.label("%d · %s" % [stage + 1, _title(stage)], 22, UI.IVORY, "SemiBold"))
	var g = UI.label(_goal(stage), 15, UI.MUTED, "Regular", true)
	g.rect_min_size = Vector2(260, 0)
	left.add_child(g)
	left.add_child(_step_line("1", "Pick the seed parent", female >= 0))
	if stage < 3:
		left.add_child(_step_line("2", "How many of 4 children will be %s?" % _dom().to_lower(), guess >= 0))
		for n in [4, 3, 2, 1, 0]:
			left.add_child(_guess_button(n))
	else:
		left.add_child(_step_line("2", "Its genes are hidden: %s ?" % _d(), true))
	left.add_child(UI.spacer(false))
	var b = UI.button("Cross", self, "_cross", [], "primary", Vector2(0, 52))
	b.disabled = female < 0 or (stage < 3 and guess < 0)
	left.add_child(b)


func _step_line(num: String, text: String, done: bool) -> HBoxContainer:
	var h = UI.hbox(8)
	var dot = PanelContainer.new()
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var c = UI.GREEN if done else UI.DIM
	dot.add_stylebox_override("panel", UI.box(Color(c.r, c.g, c.b, 0.9 if done else 0.25), 11, Color(0, 0, 0, 0), 0, 7, 1))
	dot.size_flags_vertical = 0  # shrink to the start
	var n = UI.label(num, 14, UI.BG if done else UI.IVORY, "SemiBold")
	n.align = Label.ALIGN_CENTER
	dot.add_child(n)
	h.add_child(dot)
	var l = UI.label(text, 15, UI.IVORY if not done else UI.MUTED, "SemiBold", true)
	l.rect_min_size = Vector2(226, 0)
	h.add_child(l)
	return h


func _guess_button(n: int) -> Button:
	var b = UI.button("", self, "_guess", [n], "chip", Vector2(260, 34))
	b.pressed = guess == n
	var h = UI.hbox(2)
	h.set_anchors_preset(Control.PRESET_WIDE)
	h.margin_left = 10
	h.margin_right = -10
	for k in 4:
		var ic = TraitIcon.new().setup(trait, _dom() if k < n else _rec(), 24)
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(ic)
	h.add_child(UI.spacer())
	var l = UI.label("%d %s" % [n, _dom().to_lower()], 16, UI.IVORY, "SemiBold")
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(l)
	b.add_child(h)
	return b


func _guess(n: int) -> void:
	if phase != "parents":
		return
	guess = n
	_render_left()


# "♀ TT × ♂ tt" with the stage name: always shows which cross the children came from.
func _left_head() -> HBoxContainer:
	var h = UI.hbox(4)
	var t = UI.label(KIDS[stage], 13, UI.TEAL, "SemiBold")
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(t)
	h.add_child(UI.spacer())
	for k in 2:
		var i = female if k == 0 else 1 - female
		if k == 1:
			var x = UI.label("×", 16, UI.DIM, "SemiBold")
			h.add_child(x)
		var s = SexSymbol.new().setup(k == 1, UI.P1 if k == 0 else UI.P2, 16)
		s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(s)
		h.add_child(_geno_view(parents[i].geno, "", parents[i].get("hidden", false) and deduced == ""))
	return h


func _add_square(done: bool) -> void:
	var holder = Control.new()
	holder.rect_min_size = Vector2(260, 226)
	holder.mouse_filter = Control.MOUSE_FILTER_PASS
	left.add_child(holder)
	pg = PunnettGrid.new()
	pg.rect_position = Vector2(17, 0)
	pg.rect_size = Vector2(226, 226)
	pg.mouse_filter = Control.MOUSE_FILTER_STOP
	pg.top_label = "Eggs · seed parent"
	pg.side_label = "Pollen"
	holder.add_child(pg)
	pg.setup(result)
	pg.connect("cell_selected", self, "_on_cell")
	if done:
		pg.fill_all()
		for k in pg.appear.size():
			pg.appear[k] = 0.99    # shown at once (the grid fades the last step itself)
		if inspected >= 0:
			pg.select(inspected / 2, inspected % 2)
	else:
		pg.show_heads = false


func _render_left_children() -> void:
	left.add_child(_left_head())
	_add_square(phase != "crossing")
	if phase == "crossing":
		return
	left.add_child(_ratio_row("PHENOTYPE · HOW THEY LOOK", _ratio_text(result.phenotypes, result.phenotypic_ratio)))
	left.add_child(_ratio_row("GENOTYPE · THEIR GENES", _ratio_text(result.genotypes, result.genotypic_ratio)))
	if stage == 3 and deduced == "":
		var q = UI.label("So the %s parent was…" % _dom().to_lower(), 16, UI.IVORY, "SemiBold")
		left.add_child(q)
		var h = UI.hbox(8)
		for g in [_d() + _d(), _d() + _r()]:
			var b = UI.button(g, self, "_deduce", [g], "secondary", Vector2(126, 46))
			b.add_font_override("font", UI.font(20, "SemiBold"))
			h.add_child(b)
		left.add_child(h)
		return
	var fb = UI.rich(_feedback(), 14, UI.IVORY)
	fb.rect_min_size = Vector2(260, 0)
	left.add_child(fb)
	left.add_child(UI.spacer(false))
	var nb = UI.button("Next: %s  ›" % _title(stage + 1) if stage < 3 else "Finish  ›", self, "_next", [], "primary", Vector2(0, 50))
	left.add_child(nb)


func _ratio_row(title: String, text: String) -> VBoxContainer:
	var v = UI.vbox(0)
	v.add_child(UI.label(title, 11, UI.DIM, "SemiBold"))
	v.add_child(UI.label(text, 17, UI.IVORY, "SemiBold"))
	return v


# Counts out of the 4 children, e.g. "3 Tall : 1 Dwarf", or "All 4 Tt"; the reduced ratio is
# added when it differs ("2 Tall : 2 Dwarf  (1 : 1)").
func _ratio_text(shares: Array, ratio: String) -> String:
	if shares.size() == 1:
		return "All 4 %s" % shares[0].key
	var parts = []
	var counts = []
	for s in shares:
		parts.append("%d %s" % [s.count, s.key])
		counts.append(str(s.count))
	var t = PoolStringArray(parts).join(" : ")
	if PoolStringArray(counts).join(":") != ratio:
		t += "  (%s)" % ratio.replace(":", " : ")
	return t


func _tall_count() -> int:
	var n = 0
	for c in children:
		if c.phenotype == _dom():
			n += 1
	return n


func _feedback() -> String:
	var t = ""
	if stage < 3:
		var n = _tall_count()
		if guess == n:
			t = "[color=%s]You said %d %s: right![/color]" % [UI.color_hex(UI.GREEN), guess, _dom().to_lower()]
		else:
			t = "[color=%s]You said %d %s. It is %d.[/color]" % [UI.color_hex(UI.AMBER), guess, _dom().to_lower(), n]
		return t + "\n" + _idea(stage)
	var g = parents[female if parents[female].get("hidden", false) else 1 - female].geno
	if deduced == g:
		t = "[color=%s]Right: it was %s.[/color]" % [UI.color_hex(UI.GREEN), g]
	else:
		t = "[color=%s]It was %s.[/color]" % [UI.color_hex(UI.AMBER), g]
	var dl = _dom().to_lower()
	var rl = _rec().to_lower()
	if not gene.is_homozygous(g):
		return t + "\nA %s child appeared, so the %s parent had a hidden %s to give." % [rl, dl, _r()]
	return t + "\nNo %s child: the %s parent had no %s to give." % [rl, dl, _r()]


func _deduce(g: String) -> void:
	deduced = g
	var real = parents[female if parents[female].get("hidden", false) else 1 - female].geno
	Sound.play("correct" if g == real else "wrong")
	_render_left()


# --- the cross: pollen -> gametes -> Punnett square -> the shift to the children -------------

func _cross() -> void:
	if phase != "parents" or female < 0 or (stage < 3 and guess < 0):
		return
	phase = "crossing"
	result = Cross.cross([gene], parents[female].geno, parents[1 - female].geno)
	children = []
	for row in result.grid:
		for cell in row:
			children.append(cell)
	hint.text = ""
	_render_stepper()
	var tw = create_tween()
	tw.tween_callback(self, "_anim_pollen")
	tw.tween_interval(0.95)
	tw.tween_callback(self, "_show_square")
	tw.tween_interval(0.9)
	for i in 4:
		tw.tween_callback(self, "_fill_box", [i])
		tw.tween_interval(0.3)
	tw.tween_interval(0.3)
	tw.tween_callback(self, "_shift_to_children")
	tw.tween_interval(1.8)
	tw.tween_callback(self, "_show_results")


func _plant_mid(i: int) -> Vector2:
	var h = 0.75 if _stem(gene.phenotype_of(parents[i].geno)) == "Tall" else 0.22
	return rig.camera.unproject_position(parent_pos[i] + Vector3(0, h, 0))


func _anim_pollen() -> void:
	Sound.play("whoosh")
	var a = _plant_mid(1 - female)
	var b = _plant_mid(female)
	for k in 3:
		var dot = Panel.new()
		var r = 9.0 - k * 2.5
		dot.add_stylebox_override("panel", UI.box(Color(1.0, 0.88, 0.42, 1.0 - k * 0.25), int(r)))
		dot.rect_size = Vector2(r, r) * 2.0
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dot.rect_position = a - dot.rect_size * 0.5
		overlay.add_child(dot)
		var tw = dot.create_tween()
		tw.tween_method(self, "_pollen_step", 0.0, 1.0, 0.8, [dot, a, b]).set_delay(k * 0.06) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(dot, "modulate:a", 0.0, 0.15)
		tw.tween_callback(dot, "queue_free")


func _pollen_step(t: float, dot: Control, a: Vector2, b: Vector2) -> void:
	var p = a.linear_interpolate(b, t) + Vector2(0, -110.0 * sin(PI * t))
	dot.rect_position = p - dot.rect_size * 0.5


func _show_square() -> void:
	_render_left()
	_after(0.05, "_fly_gametes")


# Each parent's gametes fly from its card to the edge of the Punnett square.
func _fly_gametes() -> void:
	if pg == null or gamete_views.size() < 2:
		return
	var cs = pg.cell_size()
	var o = pg.band + pg.header
	var base = pg.rect_global_position
	for k in 2:
		var src_f = gamete_views[female].rect_global_position + gamete_views[female].rect_size * 0.5
		var src_m = gamete_views[1 - female].rect_global_position + gamete_views[1 - female].rect_size * 0.5
		var dst_f = base + Vector2(o + (k + 0.5) * cs, pg.band + pg.header * 0.5)
		var dst_m = base + Vector2(pg.band + pg.header * 0.5, o + (k + 0.5) * cs)
		_fly_letter(result.top_gametes[k], UI.P1, src_f, dst_f, k * 0.12)
		_fly_letter(result.side_gametes[k], UI.P2, src_m, dst_m, 0.08 + k * 0.12)
	_after(0.75, "_heads_on")


func _fly_letter(text: String, col: Color, a: Vector2, b: Vector2, delay: float) -> void:
	var l = UI.label(text, 26, col, "SemiBold")
	ui_root.add_child(l)
	l.rect_size = l.get_combined_minimum_size()
	l.rect_pivot_offset = l.rect_size * 0.5
	l.rect_position = a - l.rect_size * 0.5
	var tw = l.create_tween()
	tw.tween_property(l, "rect_position", b - l.rect_size * 0.5, 0.55).set_delay(delay) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.12)
	tw.tween_callback(l, "queue_free")


func _heads_on() -> void:
	if pg:
		pg.show_heads = true
		pg.update()
		Sound.play("click")


func _fill_box(i: int) -> void:
	if pg:
		pg.fill(i / 2, i % 2)
		Sound.play("click")


# The dramatic shift: parent cards rise away, the camera glides to the children, who grow out
# of the soil while their cards fan out from the Punnett square.
func _shift_to_children() -> void:
	Sound.play("breed")
	for c in parent_cards:
		var tw = c.create_tween().set_parallel(true)
		tw.tween_property(c, "rect_position:y", c.rect_position.y - 50.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(c, "modulate:a", 0.0, 0.4)
		tw.chain().tween_callback(c, "queue_free")
	parent_cards = []
	gamete_views = []
	rig.smooth = 2.2
	rig.frame(VIEW_CHILDREN, VIEW_DIST, 0.0, VIEW_PITCH)
	_after(2.6, "_smooth_back")
	_build_children_3d()
	var cards = []
	for i in children.size():
		cards.append(_child_card(i))
	var from = pg.rect_global_position + pg.rect_size * 0.5 if pg else Vector2(150, 300)
	fan.set_cards(cards, from)


func _show_results() -> void:
	phase = "children"
	_render_left()
	if stage < 3:
		Sound.play("correct" if guess == _tall_count() else "wrong")
	hint.text = "Tap a child (card, plant or box) to compare"


# --- looking at one child --------------------------------------------------------------------

func _on_card(i: int) -> void:
	_inspect(i)


func _on_cell(r: int, c: int) -> void:
	if phase == "children" or phase == "done":
		fan.lift(r * 2 + c)
		_inspect(r * 2 + c)


func _inspect(i: int) -> void:
	if children.empty():
		return
	inspected = i
	for k in fan.cards.size():
		fan.cards[k].add_stylebox_override("panel", _child_box(k))
	for k in discs.size():
		var same = children[k].genotype == children[i].genotype
		discs[k].visible = same
		discs[k].material_override = mat_on if k == i else mat_same
	if pg:
		pg.select(i / 2, i % 2)
	var twins = []
	for k in children.size():
		if children[k].genotype == children[i].genotype:
			twins.append(str(k + 1))
	var cell = children[i]
	if twins.size() > 1:
		hint.text = "Children %s: all %s (counted together)" % [PoolStringArray(twins).join(", "), cell.genotype]
	else:
		hint.text = "Child %d: %s egg + %s pollen = %s" % [i + 1, cell.top_gamete, cell.side_gamete, cell.genotype]


# --- the end of the path ------------------------------------------------------------------------

func _finish() -> void:
	phase = "done"
	reached = STAGE_CHIPS.size() - 1
	_render_stepper()
	Sound.play("complete")
	_clear(left)
	left.add_child(UI.label("MENDEL'S PATH · DONE", 13, UI.GREEN, "SemiBold"))
	left.add_child(UI.label("What you found", 24, UI.IVORY, "SemiBold"))
	var dd = _d() + _d()
	var dr = _d() + _r()
	var dl = _dom().to_lower()
	var rl = _rec().to_lower()
	for f in [["Pure line", "%s × %s: all %s" % [dd, dd, dl]], [_title(1), "F1: all %s, all %s" % [dr, dl]],
			["F1 × F1", "F2: 3 %s : 1 %s" % [dl, rl]], ["Test cross", "a %s child reveals %s" % [rl, _r()]]]:
		var v = UI.vbox(0)
		v.add_child(UI.label(f[0].to_upper(), 11, UI.TEAL, "SemiBold"))
		v.add_child(UI.label(f[1], 16, UI.IVORY, "SemiBold"))
		left.add_child(v)
	left.add_child(UI.spacer(false))
	var b = UI.button("Two traits at once  ›", self, "_two_traits", [], "primary", Vector2(0, 50))
	left.add_child(b)
	var row = UI.hbox(6)
	var sa = UI.button("Start again", self, "_goto", [0], "secondary", Vector2(0, 44))
	sa.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sa)
	var fc = UI.button("Free cross", self, "_free_cross", [], "secondary", Vector2(0, 44))
	fc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(fc)
	left.add_child(row)
	left.add_child(UI.button("Practice & quiz", main, "go", ["game_hub"], "ghost", Vector2(0, 40)))
	hint.text = ""


func _two_traits() -> void:
	main.go("cross_bench", {"traits": ["seed_shape", "seed_colour"], "p1": "RrYy", "p2": "RrYy"})
