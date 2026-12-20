# Monohybrid cross: one of Mendel's seven pea characteristics followed from pure parents to
# the F2 generation, explained step by step. A step opens only when the one before is done.
#
#   Choose         the 7 characteristics as cards; the student taps one.
#                  Only the part of the plant that shows the characteristic is shown: a seed
#                  for seed shape and colour, a flower for flower colour, a pod for pod shape
#                  and colour, the whole plant for stem length and flower position.
#   1 Parents      parent 1 (pure dominant, e.g. TT) on its own; slide to parent 2 (pure
#                  recessive, tt). Allele balls above each, a box below it.
#   Each cross     gametes form, pollen travels, the Punnett square draws itself in the middle
#                  and its boxes fill. Then the square explains itself step by step
#                  (gametes, fertilisation, genotypes, phenotypes) before the children grow.
#   2 F1           4 children, all Tt (heterozygous), all looking dominant. Then two F1
#                  plants become the parents (slide between them) and are crossed.
#   3 F2           1 TT : 2 Tt : 1 tt and 3 dominant : 1 recessive.
#   4 Probability  explained on the Punnett square: each box 1/4, the sum rule (3/4, 1/4,
#                  1/2), a chance among only some plants (2/3), and Mendel's real counts.
#
# Allele balls: a dominant allele is a filled ball, a recessive allele an open ring; the colour
# says which parent it came from (seed parent teal, pollen parent amber).
# The Genotype / Phenotype switch at the top of the side panel shows ONE view everywhere:
# genotypes (alleles, homozygous / heterozygous, genotypic ratio) or phenotypes (looks,
# phenotypic ratio).
# Pea flowers have both male and female parts: "seed parent" and "pollen parent" are the roles
# Mendel gave the two plants (he removed the stamens of the seed parent and dusted on pollen).
#
# The dihybrid cross (screens/dihybrid.gd) extends this screen: everything that depends on
# the number of genes goes through the "hooks" marked below, which it overrides.
#
# params: trait (a Pea trait key: skips the choosing screen)
extends "res://screens/screen_base.gd"

const Pea = preload("res://core/genetics/pea_traits.gd")
const Cross = preload("res://core/genetics/cross.gd")
const Mendel = preload("res://content/mendel_data.gd")
const TraitIcon = preload("res://ui/trait_icon.gd")
const SexSymbol = preload("res://ui/sex_symbol.gd")
const Ball = preload("res://ui/allele_ball.gd")
const RatioBar = preload("res://ui/ratio_bar.gd")
const PunnettStage = preload("res://ui/punnett_stage.gd")
const LabSet = preload("res://scene/lab_set.gd")
const PeaPlant = preload("res://scene/pea_plant.gd")
const Pod = preload("res://scene/pea_pod.gd")
const MB = preload("res://scene/mesh_builder.gd")

const STEPS = ["Parents", "F1", "F2", "Probability"]
const SEED_TRAITS = ["seed_shape", "seed_colour"]
const POD_TRAITS = ["pod_shape", "pod_colour"]
const PLANT_TRAITS = ["stem_length", "flower_position"]

# Camera views (yaw 0, slight downward pitch). Plants are placed where these views show them.
const PITCH = -0.12
const BOTH_VIEW = Vector3(-3.0, 0.95, 0.0)
const BOTH_DIST = 4.6
const KIDS_VIEW = Vector3(1.6, 0.9, 0.0)
const KIDS_DIST = 4.3
const CAR_DIST = 2.6
const PICK_VIEW = Vector3(-1.0, 0.8, 0.0)

# Screen layout (1024 x 600). The stage is the part right of the side panel.
const STAGE_X = 662.0                 # middle of the stage
const BOTH_X = [522.0, 802.0]         # parents side by side (during the cross)
const CHILD_X = [409.0, 577.0, 745.0, 913.0]
const SOIL_Y = 466.0
const KID_SOIL_Y = 478.0
const HEAD_Y = 80.0
const KID_HEAD_Y = 162.0
const FOOT_Y = 474.0
const KID_FOOT_Y = 492.0
const SQ_Y = 318.0                    # middle of the big Punnett square
const PICK_W = 232.0
const PICK_H = 206.0

var phase = "pick"        # pick | exp
var trait = "stem_length"
var gene
var traits = []           # the characteristics followed (one here, two in the dihybrid cross)
var step = 0              # 0..3, the chip lit in the top bar
var reached = 0
var gen = 0               # 0: crossing the pure parents; 1: crossing two F1 plants
var sub = "view"          # view | crossing | square | kids | prob | done
var mode = "geno"         # what is shown everywhere: geno | pheno
var idx = 0               # parent shown in the carousel
var seen = [true, false]
var busy = false
var parents = []
var result = {}
var kids = []             # the 4 children shown: {genotype, phenotype, ...}
var inspected = -1
var beat = 0
var narr = 0
var t_time = 0.0
var spinners = []         # seeds, flowers and pods turn slowly on their stands
var sq_scale = 1.2

var lab
var rig
var parent_root: Spatial
var kid_root: Spatial
var parent_pos = []
var kid_pos = []
var car_view = []
var car_mpp = 0.0

var swipe: Control
var shade: ColorRect
var pick_root: Control
var pick_cards = []
var track_layer: Control
var tracks = []           # {holder, content, pos, y, kind, build: [method, args]}
var left_panel: PanelContainer
var left: VBoxContainer
var arrows = []
var arrow_labels = []
var stage_dim: ColorRect
var fx: Control
var banner: Control
var square
var sq_label: Label
var gam = [[], []]
var pairs = []
var step_chips = []
var stepper: HBoxContainer
var cross_btn: Button
var _sw_start = Vector2.ZERO
var _sw_on = false


func build() -> void:
	randomize()
	lab = LabSet.new()
	world.add_child(lab)
	lab.build({"pedestals": []})
	parent_root = Spatial.new()
	world.add_child(parent_root)
	kid_root = Spatial.new()
	world.add_child(kid_root)
	rig = OrbitCamera.new()
	world.add_child(rig)
	rig.min_distance = 1.0
	rig.max_distance = 7.0
	_measure_views()

	swipe = Control.new()
	swipe.set_anchors_preset(Control.PRESET_WIDE)
	swipe.mouse_filter = Control.MOUSE_FILTER_STOP
	swipe.connect("gui_input", self, "_on_swipe")
	ui_root.add_child(swipe)
	shade = ColorRect.new()
	shade.color = Color(0.03, 0.09, 0.08, 0.5)
	shade.set_anchors_preset(Control.PRESET_WIDE)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.add_child(shade)
	track_layer = _layer()
	left_panel = UI.panel(14, 12)
	left_panel.rect_position = Vector2(12, 68)
	left_panel.rect_size = Vector2(288, 522)
	ui_root.add_child(left_panel)
	left = UI.vbox(8)
	left_panel.add_child(left)
	for k in 2:
		var b = UI.button("‹" if k == 0 else "›", self, "_slide_by", [-1 if k == 0 else 1], "secondary", Vector2(58, 58))
		b.add_font_override("font", UI.font(34, "SemiBold"))
		b.rect_position = Vector2(318 if k == 0 else 948, 262)
		ui_root.add_child(b)
		arrows.append(b)
		var l = UI.label("", 13, UI.MUTED, "SemiBold")
		l.align = Label.ALIGN_CENTER
		l.rect_position = Vector2(298 if k == 0 else 928, 324)
		l.rect_size = Vector2(98, 20)
		ui_root.add_child(l)
		arrow_labels.append(l)
	stage_dim = ColorRect.new()
	stage_dim.color = Color(0.02, 0.06, 0.05, 0.84)
	stage_dim.rect_position = Vector2(306, 62)
	stage_dim.rect_size = Vector2(718, 538)
	stage_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage_dim.visible = false
	ui_root.add_child(stage_dim)
	fx = _layer()
	pick_root = _layer()

	add_top_bar(_title())
	title_label.add_font_override("font", UI.font(20, "SemiBold"))
	stepper = UI.hbox(2)
	for i in STEPS.size():
		if i > 0:
			var sep = UI.label("›", 18, UI.DIM)
			sep.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			stepper.add_child(sep)
		var c = PanelContainer.new()
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		c.set_meta("lit", false)
		c.add_child(UI.label("%d  %s" % [i + 1, STEPS[i]], 15, UI.IVORY, "SemiBold"))
		stepper.add_child(c)
		step_chips.append(c)
	top_bar.add_child(stepper)
	top_bar.move_child(stepper, 3)
	var sp2 = UI.spacer()
	top_bar.add_child(sp2)
	top_bar.move_child(sp2, 4)
	_open()


# --- hooks: the parts that depend on how many genes are followed ------------------------------

func _title() -> String:
	return "Monohybrid cross"


func _open() -> void:
	var t = params.get("trait", "")
	if Pea.ORDER.has(t):
		_start(t, true)
	else:
		_show_picker(true)


func _sq_beats() -> Array:
	return ["gametes", "fert", "geno", "pheno"]


func _pr_beats() -> Array:
	return ["each", "dom", "rec", "het", "given", "real"]


func _p_genos() -> Array:
	return [_d() + _d(), _r() + _r()]


func _f1_genos() -> Array:
	return [_d() + _r(), _d() + _r()]


func _look(geno: String) -> String:
	return gene.phenotype_of(geno)


# [trait key, look] for each characteristic: what the pictures show.
func _looks(geno: String) -> Array:
	return [[trait, gene.phenotype_of(geno)]]


func _kid_ball() -> float:
	return 40.0


func _parent_ball() -> float:
	return 54.0


# The 4 children shown after a cross, and the Punnett boxes each one comes from.
func _make_kids() -> void:
	kids = []
	for row in result.grid:
		for c in row:
			var k = c.duplicate()
			k["cells"] = [kids.size()]
			kids.append(k)


func _zyg(geno: String, short: bool) -> Array:
	var hom = gene.is_homozygous(geno)
	if hom:
		return ["Homozygous" if short else "Homozygous · pure line", UI.GREEN]
	return ["Heterozygous" if short else "Heterozygous · hybrid", UI.AMBER]


# --- set-up -------------------------------------------------------------------------------------

func _layer() -> Control:
	var c = Control.new()
	c.set_anchors_preset(Control.PRESET_WIDE)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.add_child(c)
	return c


# Plants sit where the fixed camera views show them; the carousel view of each parent is
# solved so that the parent stands in the middle of the stage.
func _measure_views() -> void:
	rig.frame(KIDS_VIEW, KIDS_DIST, 0.0, PITCH, true)
	for x in CHILD_X:
		kid_pos.append(_ground(Vector2(x, KID_SOIL_Y), -0.19))
	rig.frame(BOTH_VIEW, BOTH_DIST, 0.0, PITCH, true)
	for x in BOTH_X:
		parent_pos.append(_ground(Vector2(x, SOIL_Y), 0.0))
	for p in parent_pos:
		lab.add_pedestal(p, 0.24, world)
	car_mpp = 2.0 * CAR_DIST * tan(deg2rad(rig.camera.fov * 0.5)) / 600.0
	for p in parent_pos:
		car_view.append(_solve_view(p, Vector2(STAGE_X, SOIL_Y)))


func _ground(screen: Vector2, y: float) -> Vector3:
	var cam = rig.camera
	var o = cam.project_ray_origin(screen)
	var d = cam.project_ray_normal(screen)
	if abs(d.y) < 0.001:
		return Vector3(o.x, y, 0.0)
	return o + d * ((y - o.y) / d.y)


func _solve_view(world_pt: Vector3, screen: Vector2) -> Vector3:
	var t = world_pt + Vector3(0, 0.8, 0)
	for _k in 8:
		rig.frame(t, CAR_DIST, 0.0, PITCH, true)
		var e = screen - rig.camera.unproject_position(world_pt)
		t.x -= e.x * car_mpp
		t.y += e.y * car_mpp
	return t


func _after(seconds: float, method: String, binds: Array = []) -> void:
	var tw = create_tween()
	tw.tween_interval(seconds)
	tw.tween_callback(self, method, binds)


func _clear(box: Node) -> void:
	for ch in box.get_children():
		box.remove_child(ch)
		ch.queue_free()


func _smooth(v: float) -> void:
	rig.smooth = v


func _process(delta: float) -> void:
	t_time += delta
	if phase == "pick" and not busy:
		for k in pick_cards.size():
			var c = pick_cards[k]
			c.rect_position.y = c.get_meta("y") + sin(t_time * 1.5 + k * 0.9) * 3.5
	var live = []
	for sp in spinners:
		if is_instance_valid(sp):
			# seeds turn right round; flowers and pods rock gently, so their side view stays in sight
			if sp.get_meta("rock"):
				sp.rotation.y = sin(t_time * 0.7 + sp.get_meta("phase")) * 0.55
			else:
				sp.rotation.y += delta * 0.5
			live.append(sp)
	spinners = live
	if rig == null or rig.camera == null:
		return
	var cam = rig.camera
	for t in tracks:
		var h = t.holder
		if not is_instance_valid(h):
			continue
		var p = cam.unproject_position(t.pos)
		var w = max(t.content.rect_size.x, t.content.get_combined_minimum_size().x)
		h.rect_position = Vector2(round(p.x - w * 0.5), t.y)
		var a = clamp((p.x - 330.0) / 70.0, 0.0, 1.0) * clamp((1070.0 - p.x) / 70.0, 0.0, 1.0)
		h.modulate.a = a
		h.visible = a > 0.01
	if sub == "view" and not seen[1] and arrows.size() > 1 and arrows[1].visible:
		var s = 1.0 + 0.07 * max(0.0, sin(t_time * 4.0))
		arrows[1].rect_pivot_offset = arrows[1].rect_size * 0.5
		arrows[1].rect_scale = Vector2(s, s)


# --- the chosen characteristic -----------------------------------------------------------------

func _d() -> String:
	return gene.alleles[0]


func _r() -> String:
	return gene.alleles[1]


func _dom() -> String:
	return gene.phenotype_of(_d() + _d())


func _rec() -> String:
	return gene.phenotype_of(_r() + _r())


func _is_dom(letter: String) -> bool:
	return letter != "_" and letter == letter.to_upper()


func _parent_name(i: int) -> String:
	if gen == 0:
		return "Parent %d" % (i + 1)
	return "F1 plant " + ("A" if i == 0 else "B")


func _gen_name() -> String:
	return "F1" if gen == 0 else "F2"


func _n_boxes() -> int:
	return result.grid.size() * result.grid[0].size()


# --- choosing a characteristic ---------------------------------------------------------------

func _picker_text() -> Array:
	return ["Choose one characteristic",
		"Follow it from pure parents to the F2, see how a Punnett square works and work out the chances."]


func _show_picker(first: bool = false) -> void:
	phase = "pick"
	busy = false
	sub = "view"
	_clear_stage()
	left_panel.visible = false
	stepper.visible = false
	for k in 2:
		arrows[k].visible = false
		arrow_labels[k].visible = false
	shade.visible = true
	shade.modulate.a = 1.0
	rig.auto_rotate = 0.05
	rig.smooth = 10.0 if first else 2.0
	rig.frame(PICK_VIEW, 5.4, 0.35, -0.16, first)
	_clear(pick_root)
	pick_cards = []
	pick_root.visible = true
	pick_root.modulate.a = 1.0

	var pt = _picker_text()
	var h = UI.label(pt[0], 30, UI.IVORY, "SemiBold")
	h.align = Label.ALIGN_CENTER
	h.rect_size = Vector2(1024, 40)
	pick_root.add_child(h)
	var s = UI.label(pt[1], 16, UI.MUTED)
	s.align = Label.ALIGN_CENTER
	s.rect_size = Vector2(1024, 24)
	pick_root.add_child(s)
	for k in 2:
		var l = [h, s][k]
		l.modulate.a = 0.0
		var tw = l.create_tween().set_parallel(true)
		tw.tween_property(l, "rect_position", Vector2(0, [72.0, 114.0][k]), 0.6).from(Vector2(0, [52.0, 96.0][k])) \
			.set_delay(0.05 + k * 0.08).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(l, "modulate:a", 1.0, 0.5).set_delay(0.05 + k * 0.08)

	for i in Pea.ORDER.size():
		var card = _pick_card(i)
		var pos = Vector2(27 + i * (PICK_W + 14), 154) if i < 4 else Vector2(150 + (i - 4) * (PICK_W + 14), 374)
		card.rect_position = pos
		card.set_meta("y", pos.y)
		pick_root.add_child(card)
		pick_cards.append(card)
		card.rect_pivot_offset = Vector2(PICK_W, PICK_H) * 0.5
		card.modulate.a = 0.0
		card.rect_scale = Vector2(0.7, 0.7)
		var tw = card.create_tween().set_parallel(true)
		tw.tween_property(card, "rect_scale", Vector2.ONE, 0.6).set_delay(0.2 + i * 0.07) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(card, "modulate:a", 1.0, 0.35).set_delay(0.2 + i * 0.07)


func _pick_box(hover: bool) -> StyleBoxFlat:
	var s = UI.box(UI.SURFACE_2 if not hover else UI.SURFACE_3, 20, UI.GREEN if hover else UI.LINE, 2 if hover else 1, 12, 12)
	s.shadow_color = Color(0, 0, 0, 0.35)
	s.shadow_size = 10 if hover else 6
	return s


func _pick_card(i: int) -> PanelContainer:
	var t = Pea.ORDER[i]
	var g = Pea.gene(t)
	var d = g.alleles[0]
	var r = g.alleles[1]
	var card = PanelContainer.new()
	card.add_stylebox_override("panel", _pick_box(false))
	card.rect_min_size = Vector2(PICK_W, PICK_H)
	card.rect_size = card.rect_min_size
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.connect("gui_input", self, "_on_pick_input", [i])
	card.connect("mouse_entered", self, "_pick_hover", [i, true])
	card.connect("mouse_exited", self, "_pick_hover", [i, false])
	var v = UI.vbox(6)
	v.alignment = BoxContainer.ALIGN_CENTER
	card.add_child(v)
	var icons = UI.hbox(4)
	icons.alignment = BoxContainer.ALIGN_CENTER
	icons.add_child(TraitIcon.new().setup(t, g.phenotype_of(d + d), 80))
	var vs = UI.label("vs", 15, UI.DIM, "SemiBold")
	vs.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icons.add_child(vs)
	icons.add_child(TraitIcon.new().setup(t, g.phenotype_of(r + r), 80))
	v.add_child(icons)
	var n = UI.label(g.name, 21, UI.IVORY, "SemiBold")
	n.align = Label.ALIGN_CENTER
	v.add_child(n)
	var bh = UI.hbox(5)
	bh.alignment = BoxContainer.ALIGN_CENTER
	for k in 2:
		var a = d if k == 0 else r
		if k == 1:
			bh.add_child(UI.label("  ", 10))
		var b = Ball.new().setup(a, UI.GREEN, k == 0, 24)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bh.add_child(b)
		var l = UI.label(g.phenotype_of(a + a), 14, UI.MUTED, "SemiBold")
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bh.add_child(l)
	v.add_child(bh)
	return card


func _pick_hover(i: int, on: bool) -> void:
	if phase != "pick" or busy or i >= pick_cards.size():
		return
	var c = pick_cards[i]
	c.add_stylebox_override("panel", _pick_box(on or _picked(i)))
	var tw = c.create_tween()
	tw.tween_property(c, "rect_scale", Vector2.ONE * (1.05 if on else 1.0), 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _picked(_i: int) -> bool:
	return false


func _on_pick_input(event: InputEvent, i: int) -> void:
	if event is InputEventMouseButton and event.button_index == BUTTON_LEFT and not event.pressed:
		_pick(i)


func _pick(i: int) -> void:
	if phase != "pick" or busy:
		return
	_zoom_cards([i], [Pea.ORDER[i]])


# The chosen card(s) move to the middle and grow; the others fade; then the experiment opens.
func _zoom_cards(chosen_idx: Array, arg) -> void:
	busy = true
	Sound.play("found")
	var w = (PICK_W + 20) * chosen_idx.size() - 20
	var k = 0
	for j in chosen_idx.size():
		var chosen = pick_cards[chosen_idx[j]]
		pick_root.move_child(chosen, pick_root.get_child_count() - 1)
		chosen.add_stylebox_override("panel", _pick_box(true))
		var x = (1024 - w) * 0.5 + j * (PICK_W + 20)
		var tw = chosen.create_tween().set_parallel(true)
		tw.tween_property(chosen, "rect_position", Vector2(x, (600 - PICK_H) * 0.5 + 20), 0.55) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(chosen, "rect_scale", Vector2.ONE * (1.25 if chosen_idx.size() == 1 else 1.1), 0.55) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for i in pick_cards.size():
		if chosen_idx.has(i):
			continue
		var c = pick_cards[i]
		var t2 = c.create_tween().set_parallel(true)
		t2.tween_property(c, "modulate:a", 0.0, 0.3).set_delay(k * 0.03)
		t2.tween_property(c, "rect_scale", Vector2.ONE * 0.8, 0.3).set_delay(k * 0.03)
		k += 1
	for l in pick_root.get_children():
		if l is Label:
			l.create_tween().tween_property(l, "modulate:a", 0.0, 0.3)
	var t3 = create_tween()
	t3.tween_interval(0.85)
	t3.tween_property(pick_root, "modulate:a", 0.0, 0.3)
	t3.tween_callback(self, "_start", [arg, false])


# --- the experiment ----------------------------------------------------------------------------

func _set_traits(t) -> void:
	trait = t
	gene = Pea.gene(t)
	traits = [t]


func _start(t, instant: bool = false) -> void:
	_set_traits(t)
	phase = "exp"
	step = 0
	reached = 0
	gen = 0
	_clear(pick_root)
	pick_cards = []
	pick_root.visible = false
	if instant:
		shade.visible = false
	else:
		var tw = shade.create_tween()
		tw.tween_property(shade, "modulate:a", 0.0, 0.6)
		tw.tween_callback(shade, "hide")
	rig.auto_rotate = 0.0
	left_panel.visible = true
	stepper.visible = true
	if not instant:
		for c in [left_panel, stepper]:
			c.modulate.a = 0.0
			c.create_tween().tween_property(c, "modulate:a", 1.0, 0.5).set_delay(0.3)
	_begin_view(_p_genos(), instant)


func _begin_view(genos: Array, instant: bool) -> void:
	sub = "view"
	idx = 0
	seen = [true, false]
	inspected = -1
	busy = false
	_clear_fx()
	parents = [{"geno": genos[0]}, {"geno": genos[1]}]
	_build_parents()
	rig.smooth = 10.0 if instant else 1.8
	rig.frame(car_view[0], CAR_DIST, 0.0, PITCH, instant)
	if not instant:
		_after(2.8, "_smooth", [6.0])
	_render_stepper()
	_render_left()
	_render_arrows()


func _on_back() -> void:
	if phase == "exp":
		if not busy:
			_show_picker()
		return
	main.back()


func _render_stepper() -> void:
	for i in step_chips.size():
		var c = step_chips[i]
		var l = c.get_child(0)
		var done = i < step or (i == step and sub == "done")
		var cur = i == step and not done
		var st
		if done:
			st = UI.box(Color(UI.FOREST.r, UI.FOREST.g, UI.FOREST.b, 0.85), 12, UI.GREEN, 1, 10, 6)
			l.add_color_override("font_color", UI.IVORY)
		elif cur:
			st = UI.box(UI.SURFACE_3, 12, UI.AMBER, 2, 10, 6)
			l.add_color_override("font_color", UI.IVORY)
		else:
			st = UI.box(Color(UI.SURFACE.r, UI.SURFACE.g, UI.SURFACE.b, 0.5), 12, UI.LINE, 1, 10, 6)
			l.add_color_override("font_color", UI.DIM)
		c.add_stylebox_override("panel", st)
		# a chip that has just become the current step bounces once
		if cur and not c.get_meta("lit"):
			c.rect_pivot_offset = c.rect_size * 0.5
			var tw = c.create_tween()
			tw.tween_property(c, "rect_scale", Vector2.ONE * 1.12, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_property(c, "rect_scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		c.set_meta("lit", cur)


func _render_arrows() -> void:
	var on = phase == "exp" and sub == "view"
	for k in 2:
		arrows[k].visible = on
		arrow_labels[k].visible = on
		arrows[k].rect_scale = Vector2.ONE
	if not on:
		return
	arrows[0].disabled = idx == 0
	arrows[1].disabled = idx == 1
	arrow_labels[0].text = _parent_name(0) if idx == 1 else ""
	arrow_labels[1].text = _parent_name(1) if idx == 0 else ""


# --- 3D specimens and the boxes that follow them ---------------------------------------------

func _build_parents() -> void:
	for ch in parent_root.get_children():
		ch.queue_free()
	_clear_tracks("parent")
	for i in 2:
		var plant = _specimen(parents[i].geno, 11 + i * 5 + gen * 3, true)
		parent_root.add_child(plant)
		plant.translation = parent_pos[i]
		_grow(plant, 0.25 + i * 0.15)
		_track("parent", parent_pos[i], HEAD_Y, "_head", [parents[i].geno, _pcols(i), _parent_ball()], 0.45 + i * 0.1)
		_track("parent", parent_pos[i], FOOT_Y, "_parent_box", [i], 0.6 + i * 0.1)


func _build_kids() -> void:
	for i in 4:
		var plant = _specimen(kids[i].genotype, 30 + i + gen * 7, false)
		kid_root.add_child(plant)
		plant.translation = kid_pos[i]
		_grow(plant, 0.9 + i * 0.16)


func _free_kids() -> void:
	for ch in kid_root.get_children():
		ch.queue_free()
	_clear_tracks("kid")


func _grow(plant: Spatial, delay: float) -> void:
	plant.scale = Vector3.ONE * 0.02
	var tw = plant.create_tween()
	tw.tween_property(plant, "scale", Vector3.ONE, 0.9).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# What the student looks at: only the part of the plant that shows the characteristic(s),
# large and slowly turning (a seed, a flower, a pod, or two of them side by side), or the
# whole plant when stem length or flower position is followed, as the plant itself shows it.
func _specimen(geno: String, seed_val: int, on_pedestal: bool) -> Spatial:
	var looks = {}
	for p in _looks(geno):
		looks[p[0]] = p[1]
	var root = Spatial.new()
	var whole = false
	for t in looks:
		if PLANT_TRAITS.has(t):
			whole = true
	if whole:
		var pheno = {}
		for t in looks:
			if not SEED_TRAITS.has(t):
				pheno[t] = looks[t]
		var plant = PeaPlant.new()
		root.add_child(plant)
		plant.build(pheno, [], 0, seed_val, true, false)
		var has_seed = false
		for t in looks:
			if SEED_TRAITS.has(t):
				has_seed = true
		if has_seed:
			# the seed this plant grew from, large, in front of the pot
			var s = _seed_node(looks.get("seed_shape", "Round"), looks.get("seed_colour", "Yellow"), seed_val)
			s.scale = Vector3.ONE * 0.4
			s.translation = Vector3(0.2, 0.05, 0.12)
			root.add_child(s)
		return root
	var organs = []
	var seedy = looks.has("seed_shape") or looks.has("seed_colour")
	if seedy:
		organs.append(_seed_node(looks.get("seed_shape", "Round"), looks.get("seed_colour", "Yellow"), seed_val))
	if looks.has("flower_colour"):
		organs.append(_flower_node(looks.flower_colour))
	if looks.has("pod_shape") or looks.has("pod_colour"):
		organs.append(_pod_node(looks.get("pod_shape", "Inflated"), looks.get("pod_colour", "Green")))
	for k in organs.size():
		var spin = Spatial.new()
		var two = organs.size() > 1
		spin.translation = Vector3((k - 0.5) * 0.42 if two else 0.0, 0.4 if on_pedestal else 0.48, 0)
		spin.scale = Vector3.ONE * (0.7 if two else 1.0)
		spin.set_meta("phase", (seed_val % 7) * 0.9 + k)
		spin.set_meta("rock", organs[k].get_meta("rock"))
		root.add_child(spin)
		spin.add_child(organs[k])
		spinners.append(spin)
	return root


func _seed_node(shape: String, colour: String, variant: int) -> Spatial:
	var mi = MeshInstance.new()
	mi.mesh = Assets.seed_mesh(shape != "Wrinkled", colour, variant)
	mi.material_override = Assets.mat_seed
	mi.scale = Vector3.ONE * 0.24
	mi.rotation = Vector3(0.3, 0, 0.2)
	var n = Spatial.new()
	n.add_child(mi)
	n.set_meta("rock", false)
	return n


func _flower_node(colour: String) -> Spatial:
	var b = MB.new()
	var maker = PeaPlant.new()
	maker._flower(b, Vector3.ZERO, Vector3(1, -0.1, 0.35), Assets.flower_colors(colour), 1.0)
	maker.free()
	var mi = MeshInstance.new()
	mi.mesh = b.commit()
	mi.material_override = Assets.mat_plant
	mi.scale = Vector3.ONE * 11.0
	mi.translation = Vector3(-0.12, -0.16, 0)
	var n = Spatial.new()
	n.add_child(mi)
	n.set_meta("rock", true)
	return n


func _pod_node(shape: String, colour: String) -> Spatial:
	var n = Spatial.new()
	var pod = Pod.new()
	n.add_child(pod)
	pod.build({"pod_shape": shape, "pod_colour": colour, "static": true})
	pod.scale = Vector3.ONE * 5.6
	pod.translation = Vector3(-0.28, -0.05, 0)
	pod.rotation.z = 0.12
	n.set_meta("rock", true)
	return n


# A 2D box that stays above (or below) a 3D specimen as the camera moves.
func _track(kind: String, pos: Vector3, y: float, method: String, args: Array, delay: float = -1.0) -> Control:
	var h = Control.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.rect_position = Vector2(-2000, y)
	track_layer.add_child(h)
	var content = callv(method, args)
	h.add_child(content)
	tracks.append({"holder": h, "content": content, "pos": pos, "y": y, "kind": kind, "build": [method, args]})
	if delay >= 0.0:
		_pop(content, delay)
	return content


func _clear_tracks(kind: String = "") -> void:
	var keep = []
	for t in tracks:
		if kind == "" or t.kind == kind:
			if is_instance_valid(t.holder):
				t.holder.queue_free()
		else:
			keep.append(t)
	tracks = keep


# The Genotype / Phenotype switch: every box is rebuilt to show the chosen view.
func _refresh_tracks() -> void:
	for t in tracks:
		if not is_instance_valid(t.holder):
			continue
		t.content.queue_free()
		t.content = callv(t.build[0], t.build[1])
		t.holder.add_child(t.content)
		_pop(t.content, 0.0, 0.85)


func _pop(c: Control, delay: float, from: float = 0.6) -> void:
	c.rect_pivot_offset = c.get_combined_minimum_size() * 0.5
	c.modulate.a = 0.0
	c.rect_scale = Vector2.ONE * from
	var tw = c.create_tween().set_parallel(true)
	tw.tween_property(c, "modulate:a", 1.0, 0.3).set_delay(delay)
	tw.tween_property(c, "rect_scale", Vector2.ONE, 0.5).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _pcols(i: int) -> Array:
	var out = []
	for _k in parents[i].geno.length():
		out.append(UI.P1 if i == 0 else UI.P2)
	return out


# Each allele of child i in the colour of the parent it came from.
func _kcols(i: int) -> Array:
	var c = kids[i]
	var out = []
	if not c.has("parts"):
		for _k in c.genotype.length():
			out.append(UI.IVORY)
		return out
	for gi in c.parts.size():
		var p = c.parts[gi]
		var first_top = p[0] == c.top_gamete[gi]
		out.append(UI.P1 if first_top else UI.P2)
		out.append(UI.P2 if first_top else UI.P1)
	return out


# Above a specimen: its allele balls (Genotype) or its look (Phenotype).
func _head(geno: String, cols: Array, size: float) -> Control:
	var h = UI.hbox(5)
	if mode == "geno":
		for k in geno.length():
			if k == 2:
				h.add_child(UI.label(" ", 8))
			var letter = geno[k]
			var col = UI.DIM if letter == "_" else cols[k]
			h.add_child(Ball.new().setup(letter, col, _is_dom(letter), size))
		return h
	var p = PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lk = _looks(geno)
	var c = _class_col(_look(geno))
	p.add_stylebox_override("panel", UI.box(Color(0.07, 0.15, 0.135, 0.9), int(size * 0.5), c, 2, 12, 2))
	var row = UI.hbox(6)
	for pr in lk:
		var ic = TraitIcon.new().setup(pr[0], pr[1], size * 0.8)
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(ic)
	var l = UI.label(_look(geno), int(size * 0.4) if lk.size() == 1 else int(max(13.0, size * 0.34)), UI.IVORY, "SemiBold")
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(l)
	p.add_child(row)
	h.add_child(p)
	return h


func _card_box(border: Color, width: int) -> StyleBoxFlat:
	return UI.box(Color(UI.SURFACE_2.r, UI.SURFACE_2.g, UI.SURFACE_2.b, 0.95), 16, border, width, 12, 9)


func _letters(geno: String, cols: Array, size: int) -> HBoxContainer:
	var h = UI.hbox(1)
	for k in geno.length():
		h.add_child(UI.label(geno[k], size, UI.DIM if geno[k] == "_" else cols[k], "SemiBold"))
	return h


# What a box says about a genotype or a look, in the view the switch shows.
func _value(geno: String, cols: Array, big: bool) -> HBoxContainer:
	var row = UI.hbox(8)
	if mode == "geno":
		var lt = _letters(geno, cols, 28 if big else 22)
		lt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(lt)
		var b = _badge(geno, not big)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(b)
	else:
		var lk = _looks(geno)
		for pr in lk:
			var ic = TraitIcon.new().setup(pr[0], pr[1], (32 if big else 28) if lk.size() == 1 else (26 if big else 22))
			ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(ic)
		var look = _look(geno)
		var size = (22 if big else 17) if look.length() <= 8 else ((18 if big else 14) if look.length() <= 12 else (15 if big else 12))
		var ll = UI.label(look, size, UI.IVORY, "SemiBold")
		ll.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(ll)
	return row


func _parent_box(i: int) -> Control:
	var col = UI.P1 if i == 0 else UI.P2
	var card = PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_stylebox_override("panel", _card_box(col, 2))
	card.rect_min_size = Vector2(252, 0)
	var v = UI.vbox(4)
	card.add_child(v)
	var hd = UI.hbox(6)
	var sx = SexSymbol.new().setup(i == 1, col, 16)
	sx.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hd.add_child(sx)
	hd.add_child(UI.label("%s · %s" % [_parent_name(i).to_upper(), "SEED PARENT" if i == 0 else "POLLEN PARENT"], 12, col, "SemiBold"))
	v.add_child(hd)
	v.add_child(UI.label("GENOTYPE" if mode == "geno" else "PHENOTYPE", 11, UI.GREEN, "SemiBold"))
	var val = _value(parents[i].geno, _pcols(i), true)
	if mode == "geno" and parents[i].geno.length() > 2:
		var b = val.get_child(1)
		val.remove_child(b)
		v.add_child(val)
		v.add_child(b)
	else:
		v.add_child(val)
	return card


func _kid_box(i: int) -> Control:
	var card = PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.add_stylebox_override("panel", _kid_style(i))
	card.rect_min_size = Vector2(150, 0)
	card.connect("gui_input", self, "_on_kid_input", [i])
	var v = UI.vbox(3)
	card.add_child(v)
	v.add_child(UI.label(_kid_kicker(i), 11, UI.DIM, "SemiBold"))
	var val = _value(kids[i].genotype, _kcols(i), false)
	if mode == "geno":
		# the letters, then homozygous / heterozygous under them
		var b = val.get_child(1)
		val.remove_child(b)
		v.add_child(val)
		v.add_child(b)
	else:
		v.add_child(val)
	return card


func _kid_kicker(i: int) -> String:
	return "%s CHILD %d" % [_gen_name(), i + 1]


func _kid_style(i: int) -> StyleBoxFlat:
	if i == inspected:
		return _card_box(UI.AMBER, 3)
	if inspected >= 0 and _same(i, inspected):
		return _card_box(Color(UI.AMBER.r, UI.AMBER.g, UI.AMBER.b, 0.6), 2)
	return _card_box(UI.LINE, 1)


# Same genotype (Genotype view) or same look (Phenotype view).
func _same(a: int, b: int) -> bool:
	if mode == "geno":
		return kids[a].genotype == kids[b].genotype
	return kids[a].phenotype == kids[b].phenotype


func _badge(geno: String, short: bool) -> Control:
	var z = _zyg(geno, short)
	var col = z[1]
	var p = PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_horizontal = 0
	p.add_stylebox_override("panel", UI.box(Color(col.r, col.g, col.b, 0.16), 10, Color(col.r, col.g, col.b, 0.6), 1, 8, 2))
	p.add_child(UI.label(z[0], 12, col, "SemiBold"))
	return p


func _on_kid_input(event: InputEvent, i: int) -> void:
	if event is InputEventMouseButton and event.button_index == BUTTON_LEFT and not event.pressed:
		_inspect(i)


# A child is picked: the children like it light up.
func _inspect(i: int) -> void:
	if sub != "kids" or kids.empty():
		return
	inspected = i
	for t in tracks:
		if t.kind == "kid" and t.build[0] == "_kid_box" and is_instance_valid(t.content):
			t.content.add_stylebox_override("panel", _kid_style(t.build[1][0]))
	Sound.play("click")


# --- the carousel of parents -----------------------------------------------------------------

func _on_swipe(event: InputEvent) -> void:
	if phase != "exp" or sub != "view" or busy:
		_sw_on = false
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_sw_start = event.position
			_sw_on = true
		elif _sw_on:
			_sw_on = false
			var dx = event.position.x - _sw_start.x
			if dx < -60.0:
				_slide(idx + 1)
			elif dx > 60.0:
				_slide(idx - 1)
			else:
				_slide(idx)
	elif event is InputEventScreenDrag and _sw_on:
		var dx = event.position.x - _sw_start.x
		rig.smooth = 16.0
		rig.frame(car_view[idx] + Vector3(-dx * car_mpp, 0, 0), CAR_DIST, 0.0, PITCH)


func _slide_by(d: int) -> void:
	_slide(idx + d)


func _slide(i: int) -> void:
	if sub != "view" or busy:
		return
	i = int(clamp(i, 0, 1))
	var changed = i != idx
	idx = i
	var first = not seen[i]
	seen[i] = true
	rig.smooth = 4.0
	rig.frame(car_view[idx], CAR_DIST, 0.0, PITCH)
	if changed:
		Sound.play("whoosh")
	_render_arrows()
	if first:
		_render_left()
		if cross_btn:
			cross_btn.rect_pivot_offset = cross_btn.rect_size * 0.5
			var tw = cross_btn.create_tween()
			tw.tween_property(cross_btn, "rect_scale", Vector2.ONE * 1.08, 0.2).set_delay(0.4)
			tw.tween_property(cross_btn, "rect_scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# --- side panel ----------------------------------------------------------------------------------

func _render_left() -> void:
	_clear(left)
	cross_btn = null
	match sub:
		"view":
			_left_view()
		"crossing":
			_left_crossing()
		"square":
			_left_square()
		"kids":
			_left_kids()
		"prob":
			_left_prob()
		"done":
			_left_done()


func _left_trait() -> void:
	var h = UI.hbox(8)
	h.add_child(TraitIcon.new().setup(trait, _dom(), 36))
	var v = UI.vbox(0)
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.add_child(UI.label(gene.name, 18, UI.IVORY, "SemiBold"))
	v.add_child(UI.label("%s (%s) or %s (%s)" % [_dom(), _d(), _rec().to_lower(), _r()], 13, UI.MUTED))
	h.add_child(v)
	left.add_child(h)


func _left_toggle() -> void:
	var h = UI.hbox(6)
	for m in ["geno", "pheno"]:
		var b = UI.button("Genotype" if m == "geno" else "Phenotype", self, "_set_mode", [m], "chip", Vector2(0, 40))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_font_override("font", UI.font(16, "SemiBold"))
		b.pressed = mode == m
		h.add_child(b)
	left.add_child(h)


func _set_mode(m: String) -> void:
	if m == mode:
		_render_left()
		return
	mode = m
	_apply_mode()
	_render_left()


# Shows the chosen view everywhere: boxes, balls, the Punnett square and its notes.
func _apply_mode() -> void:
	_refresh_tracks()
	if square and is_instance_valid(square):
		square.set_pheno(mode == "pheno")
		if sub == "square":
			_square_notes(_sq_beats()[beat])
		elif sub == "prob" or sub == "done":
			_prob_notes(_pr_beats()[beat], true)


func _wrap(text: String, size: int, col: Color, weight: String = "Regular") -> Label:
	var l = UI.label(text, size, col, weight, true)
	l.rect_min_size = Vector2(258, 0)
	return l


func _view_text() -> Array:
	if gen == 0:
		return ["Meet the parents", "Two pure-breeding plants: one %s, one %s. Each has two alleles of the gene. Slide to see each one." % [
			_dom().to_lower(), _rec().to_lower()]]
	return ["Cross two F1 plants", "Two F1 children are now the parents. Both are %s and look %s. Slide to see each one." % [
		_d() + _r(), _dom().to_lower()]]


func _left_view() -> void:
	_left_trait()
	_left_toggle()
	left.add_child(UI.label("STEP %d · %s" % [step + 1, "PARENTS" if gen == 0 else "F1 × F1"], 13, UI.TEAL, "SemiBold"))
	var vt = _view_text()
	left.add_child(UI.label(vt[0], 22, UI.IVORY, "SemiBold"))
	left.add_child(_wrap(vt[1], 15, UI.MUTED))
	for i in 2:
		var what = parents[i].geno if mode == "geno" else _look(parents[i].geno)
		left.add_child(_check_line(seen[i], "%s · %s" % [_parent_name(i), what]))
	left.add_child(UI.spacer(false))
	if seen[1]:
		cross_btn = UI.button("Cross them  ›", self, "_cross_pressed", [], "primary", Vector2(0, 56))
	else:
		cross_btn = UI.button("Slide to %s first" % _parent_name(1).to_lower(), self, "_slide_by", [1], "secondary", Vector2(0, 56))
		cross_btn.add_font_override("font", UI.font(16, "SemiBold"))
	left.add_child(cross_btn)


func _check_line(done: bool, text: String) -> HBoxContainer:
	var h = UI.hbox(8)
	var dot = PanelContainer.new()
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var c = UI.GREEN if done else UI.DIM
	dot.add_stylebox_override("panel", UI.box(Color(c.r, c.g, c.b, 0.9 if done else 0.25), 9, Color(0, 0, 0, 0), 0, 9, 9))
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(dot)
	var l = UI.label(text, 16 if text.length() < 26 else 14, UI.IVORY if done else UI.MUTED, "SemiBold")
	h.add_child(l)
	return h


func _narration() -> Array:
	return [
		["Gametes form", "Each parent puts one of its two alleles into each gamete."],
		["Pollination", "Pollen carries the male gametes to the seed parent."],
		["Fertilisation", "Each egg can meet each pollen gamete: the Punnett square shows every meeting."],
		["The children grow", "Each child shows the alleles it got."],
	]


func _left_crossing() -> void:
	_left_trait()
	_left_toggle()
	left.add_child(UI.label("CROSSING  %s × %s" % [parents[0].geno, parents[1].geno], 13, UI.TEAL, "SemiBold"))
	var nar = _narration()
	for k in nar.size():
		var on = k == narr - 1
		var done = k < narr - 1
		var v = UI.vbox(2)
		var h = UI.hbox(8)
		var dot = PanelContainer.new()
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var c = UI.AMBER if on else (UI.GREEN if done else UI.DIM)
		dot.add_stylebox_override("panel", UI.box(Color(c.r, c.g, c.b, 0.95 if (on or done) else 0.25), 11, Color(0, 0, 0, 0), 0, 7, 1))
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var n = UI.label(str(k + 1), 13, UI.BG if (on or done) else UI.IVORY, "SemiBold")
		n.align = Label.ALIGN_CENTER
		dot.add_child(n)
		h.add_child(dot)
		h.add_child(UI.label(nar[k][0], 17, UI.IVORY if (on or done) else UI.DIM, "SemiBold"))
		v.add_child(h)
		if on:
			v.add_child(_wrap(nar[k][1], 14, UI.MUTED))
		left.add_child(v)
		if on:
			_pop(v, 0.0, 0.9)


func _narrate(k: int) -> void:
	narr = k
	_render_left()


# An explanation step: title, text, progress dots and one button. Used by the Punnett
# square and probability steps.
func _left_explain(kicker: String, k: int, n: int, title: String, text: String, button: String, method: String) -> void:
	_left_toggle()
	var h = UI.hbox(5)
	var kl = UI.label(kicker, 13, UI.TEAL, "SemiBold")
	kl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(kl)
	h.add_child(UI.spacer())
	for j in n:
		var dot = PanelContainer.new()
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var c = UI.AMBER if j == k else (UI.GREEN if j < k else UI.DIM)
		dot.add_stylebox_override("panel", UI.box(Color(c.r, c.g, c.b, 0.9 if j <= k else 0.3), 5, Color(0, 0, 0, 0), 0, 5, 5))
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(dot)
	left.add_child(h)
	var t = _wrap(title, 21, UI.IVORY, "SemiBold")
	left.add_child(t)
	var x = _wrap(text, 16, UI.MUTED)
	left.add_child(x)
	_pop(t, 0.0, 0.92)
	_pop(x, 0.08, 0.95)
	left.add_child(UI.spacer(false))
	left.add_child(UI.button(button, self, method, [], "primary", Vector2(0, 54)))


func _left_kids() -> void:
	_left_trait()
	_left_toggle()
	left.add_child(UI.label(_kids_kicker(), 13, UI.TEAL, "SemiBold"))
	left.add_child(_ratio_box())
	left.add_child(_wrap("Tap a child to find the others like it.", 14, UI.DIM))
	left.add_child(UI.spacer(false))
	if gen == 0:
		left.add_child(UI.button("Cross two F1 plants  ›", self, "_to_f1_cross", [], "primary", Vector2(0, 54)))
	else:
		left.add_child(UI.button("Probability  ›", self, "_start_prob", [], "primary", Vector2(0, 54)))


func _kids_kicker() -> String:
	return "%s · 4 CHILDREN OF %s × %s" % [_gen_name(), parents[0].geno, parents[1].geno]


# The ratio in the view the switch shows: words, a growing bar and what it means.
func _ratio_box() -> PanelContainer:
	var p = PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_stylebox_override("panel", UI.box(Color(0.07, 0.15, 0.135, 0.7), 14, UI.LINE, 1, 12, 10))
	var v = UI.vbox(6)
	p.add_child(v)
	v.add_child(UI.label("GENOTYPIC RATIO" if mode == "geno" else "PHENOTYPIC RATIO", 12, UI.GREEN, "SemiBold"))
	var w = _ratio_words()
	var wl = UI.label(w, 22 if w.length() < 22 else 17, UI.IVORY, "SemiBold", true)
	wl.rect_min_size = Vector2(234, 0)
	v.add_child(wl)
	var bar = RatioBar.new().setup(_ratio_parts(), 22.0)
	v.add_child(bar)
	bar.call_deferred("grow", 0.15)
	var nl = UI.label(_ratio_note(), 14, UI.MUTED, "Regular", true)
	nl.rect_min_size = Vector2(234, 0)
	v.add_child(nl)
	return p


func _ratio_parts() -> Array:
	var parts = []
	for s in (result.genotypes if mode == "geno" else result.phenotypes):
		parts.append({"n": s.count, "label": s.key, "col": _class_col(s.key)})
	return parts


func _ratio_note() -> String:
	if mode == "geno":
		return "All heterozygous: one allele from each parent." if gen == 0 else \
			"%s and %s are homozygous; %s is heterozygous." % [_d() + _d(), _r() + _r(), _d() + _r()]
	return ("All look like the %s parent." % _dom().to_lower()) if gen == 0 else ("%s comes back in 1 of 4." % _rec())


func _ratio_words() -> String:
	var shares = result.genotypes if mode == "geno" else result.phenotypes
	if shares.size() == 1:
		return "All %d %s" % [shares[0].count, shares[0].key]
	var words = []
	for s in shares:
		words.append("%d %s" % [s.count, s.key])
	return PoolStringArray(words).join(" : ")


# Colour of a genotype or a look: homozygous dominant / dominant look green, heterozygous
# amber, homozygous recessive / recessive look teal.
func _class_col(key: String) -> Color:
	if key.length() == 2 and gene.is_allele(key[0]) and gene.is_allele(key[1]):
		if not gene.is_homozygous(key):
			return UI.AMBER
		return UI.GREEN if key[0] == _d() else UI.TEAL
	return UI.GREEN if key == _dom() else UI.TEAL


# --- the cross --------------------------------------------------------------------------------

func _cross_pressed() -> void:
	if busy or sub != "view" or not seen[1]:
		return
	_run_cross()


func _dim(on: bool) -> void:
	if on:
		if not stage_dim.visible:
			stage_dim.visible = true
			stage_dim.modulate.a = 0.0
		stage_dim.create_tween().tween_property(stage_dim, "modulate:a", 1.0, 0.4)
	elif stage_dim.visible:
		var tw = stage_dim.create_tween()
		tw.tween_property(stage_dim, "modulate:a", 0.0, 0.4)
		tw.tween_callback(stage_dim, "hide")


func _meet_gap() -> float:
	return 0.4 if _n_boxes() <= 4 else 0.11


func _run_cross() -> void:
	busy = true
	sub = "crossing"
	narr = 0
	inspected = -1
	result = Cross.cross(_genes(), parents[0].geno, parents[1].geno)
	_make_kids()
	_free_kids()
	_render_arrows()
	_render_left()
	rig.smooth = 3.0
	rig.frame(BOTH_VIEW, BOTH_DIST, 0.0, PITCH)
	var tw = create_tween()
	tw.tween_interval(1.1)
	tw.tween_callback(self, "_fx_gametes")
	tw.tween_interval(1.6)
	tw.tween_callback(self, "_fx_pollen")
	tw.tween_interval(1.1)
	tw.tween_callback(self, "_fx_meet")
	tw.tween_interval(1.5 + _n_boxes() * _meet_gap() + 0.8)
	tw.tween_callback(self, "_enter_square")


func _genes() -> Array:
	var out = []
	for t in traits:
		out.append(Pea.gene(t))
	return out


func _fx_ball(letter: String, col: Color, size: float, center: Vector2) -> Control:
	var b = Ball.new().setup(letter, col, _is_dom(letter), size)
	fx.add_child(b)
	b.rect_position = center - b.rect_size * 0.5
	return b


# A gamete (or a genotype) as a row of balls, centred on a point.
func _fx_chip(letters: String, cols: Array, size: float, center: Vector2) -> Control:
	var c = Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var w = letters.length() * size + (letters.length() - 1) * 3
	c.rect_size = Vector2(w, size)
	c.rect_pivot_offset = c.rect_size * 0.5
	for j in letters.length():
		var b = Ball.new().setup(letters[j], cols[j] if j < cols.size() else cols[0], _is_dom(letters[j]), size)
		b.rect_position = Vector2(j * (size + 3), 0)
		c.add_child(b)
	fx.add_child(c)
	c.rect_position = center - c.rect_size * 0.5
	return c


func _center(c: Control) -> Vector2:
	return c.rect_global_position + c.rect_size * c.rect_scale * 0.5


func _fly(node: Control, to_center: Vector2, dur: float, delay: float = 0.0) -> SceneTreeTween:
	var tw = node.create_tween()
	tw.tween_property(node, "rect_position", to_center - node.rect_size * 0.5, dur).set_delay(delay) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	return tw


# A ring that spreads out and fades.
func _fx_ring(center: Vector2, col: Color, size: float = 80.0) -> void:
	var r = Panel.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_stylebox_override("panel", UI.box(Color(0, 0, 0, 0), int(size * 0.5), col, 3))
	r.rect_size = Vector2(size, size)
	r.rect_pivot_offset = r.rect_size * 0.5
	r.rect_position = center - r.rect_size * 0.5
	r.rect_scale = Vector2.ONE * 0.4
	fx.add_child(r)
	var tw = r.create_tween().set_parallel(true)
	tw.tween_property(r, "rect_scale", Vector2.ONE * 1.4, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(r, "modulate:a", 0.0, 0.55)
	tw.chain().tween_callback(r, "queue_free")


# 1 Gametes: each parent's alleles leave it and are shared out into its gametes (one allele
# of each gene per gamete).
func _fx_gametes() -> void:
	_narrate(1)
	Sound.play("whoosh")
	gam = [[], []]
	for i in 2:
		for t in tracks:
			if t.kind == "parent" and t.build[0] == "_head" and t.pos == parent_pos[i]:
				t.content.create_tween().tween_property(t.content, "modulate:a", 0.0, 0.25)
		var list = result.top_gametes if i == 0 else result.side_gametes
		var col = UI.P1 if i == 0 else UI.P2
		var m = list.size()
		var size = 46.0 if list[0].length() == 1 else 26.0
		var step_x = 92.0 if m == 2 else 64.0
		var base = Vector2(BOTH_X[i], HEAD_Y + 27)
		for k in m:
			var cols = []
			for _j in list[k].length():
				cols.append(col)
			var chip = _fx_chip(list[k], cols, size, base)
			_fly(chip, base + Vector2((k - (m - 1) * 0.5) * step_x, 66), 0.7, 0.1 + k * 0.05)
			gam[i].append(chip)
		var kinds = []
		for gm in list:
			if not kinds.has(gm):
				kinds.append(gm)
		var l = UI.label("gametes: " + (("all " + kinds[0]) if kinds.size() == 1 else PoolStringArray(kinds).join(", ")), 15, UI.IVORY, "SemiBold")
		var lp = PanelContainer.new()
		lp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lp.add_stylebox_override("panel", UI.box(Color(0.045, 0.11, 0.1, 0.85), 10, Color(0, 0, 0, 0), 0, 10, 3))
		lp.add_child(l)
		fx.add_child(lp)
		lp.rect_position = base + Vector2(-lp.get_combined_minimum_size().x * 0.5, 100)
		_pop(lp, 0.6)


# 2 Pollination: pollen grains arc from the pollen parent to the seed parent.
func _fx_pollen() -> void:
	_narrate(2)
	Sound.play("whoosh")
	var a = Vector2(BOTH_X[1], 280)
	var b = Vector2(BOTH_X[0], 280)
	for k in 6:
		var dot = Panel.new()
		var r = 8.0 - k * 0.9
		dot.add_stylebox_override("panel", UI.box(Color(1.0, 0.88, 0.42, 1.0 - k * 0.1), int(r)))
		dot.rect_size = Vector2(r, r) * 2.0
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dot.rect_position = a - dot.rect_size * 0.5
		fx.add_child(dot)
		var tw = dot.create_tween()
		tw.tween_method(self, "_pollen_step", 0.0, 1.0, 0.85, [dot, a, b, 120.0 + k * 10.0]).set_delay(k * 0.05) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(dot, "modulate:a", 0.0, 0.15)
		tw.tween_callback(dot, "queue_free")
	for chip in gam[1]:
		var tw2 = chip.create_tween()
		tw2.tween_property(chip, "rect_scale", Vector2.ONE * 1.2, 0.3)
		tw2.tween_property(chip, "rect_scale", Vector2.ONE, 0.5)


func _pollen_step(t: float, dot: Control, a: Vector2, b: Vector2, arc: float) -> void:
	var p = a.linear_interpolate(b, t) + Vector2(0, -arc * sin(PI * t))
	dot.rect_position = p - dot.rect_size * 0.5


# 3 Fertilisation: the Punnett square draws itself in the middle, each parent's gametes fly to
# its edge, and every box fills with one egg and one pollen gamete.
func _fx_meet() -> void:
	_narrate(3)
	pairs = []
	for lp in fx.get_children():
		if lp is PanelContainer:
			_fade_node(lp)
	_dim(true)
	square = PunnettStage.new()
	square.setup(result, traits)
	square.set_pheno(false)
	fx.add_child(square)
	sq_scale = 1.2 if square.n <= 2 else 1.0
	square.rect_position = Vector2(STAGE_X, SQ_Y) - square.rect_size * 0.5
	square.rect_scale = Vector2.ONE * sq_scale * 0.6
	var tw = square.create_tween().set_parallel(true)
	tw.tween_property(square, "rect_scale", Vector2.ONE * sq_scale, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(square, "lines", 1.0, 0.9)
	var n = square.n
	for i in 2:
		for k in n:
			var chip = gam[i][k]
			fx.move_child(chip, fx.get_child_count() - 1)
			var head_k = k if i == 0 else n + k
			var t2 = _fly(chip, _sq_global(square.head_center(head_k)), 0.55, 0.7 + k * 0.06 + i * 0.12)
			t2.tween_callback(square, "set_head", [1.0, head_k])
			t2.tween_callback(chip, "queue_free")
	var bsize = square.r_cell * 2.0 * sq_scale
	var gap = _meet_gap()
	for i in n * n:
		var r = i / n
		var c = i % n
		var egg = _fx_chip(square.tops[c], _same_cols(square.tops[c], UI.P1), bsize, _sq_global(square.head_center(c)))
		var pol = _fx_chip(square.sides[r], _same_cols(square.sides[r], UI.P2), bsize, _sq_global(square.head_center(n + r)))
		var to = _sq_global(square.cell_center(i))
		var d = 1.5 + i * gap
		for k in 2:
			var b = [egg, pol][k]
			b.modulate.a = 0.0
			var tb = b.create_tween()
			tb.tween_property(b, "modulate:a", 1.0, 0.1).set_delay(d)
			tb.tween_property(b, "rect_position", to + Vector2(0, (k - 0.5) * bsize) - b.rect_size * 0.5, 0.45) \
				.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		_after(d + 0.55, "_meet_flash", [i])
		pairs.append([egg, pol])
	Sound.play("click")


func _same_cols(letters: String, col: Color) -> Array:
	var out = []
	for _j in letters.length():
		out.append(col)
	return out


# A point inside the big square, on screen (the square is scaled about its middle).
func _sq_global(p: Vector2) -> Vector2:
	var piv = square.rect_pivot_offset
	return square.rect_position + piv + (p - piv) * sq_scale


func _meet_flash(i: int) -> void:
	if square == null or not is_instance_valid(square) or i >= pairs.size():
		return
	for b in pairs[i]:
		if is_instance_valid(b):
			b.queue_free()
	square.set_fill(1.0, i)
	_fx_ring(_sq_global(square.cell_center(i)), UI.IVORY, 110.0 if square.n <= 2 else 70.0)
	if square.n <= 2 or i % 3 == 0:
		Sound.play("click")


func _fade_node(n: Node) -> void:
	if not is_instance_valid(n):
		return
	var tw = n.create_tween()
	tw.tween_property(n, "modulate:a", 0.0, 0.35)
	tw.tween_callback(n, "queue_free")


# --- the Punnett square explains itself -------------------------------------------------------

func _add_sq_label() -> void:
	sq_label = UI.label("", 24 if square.n <= 2 else 22, UI.IVORY, "SemiBold")
	sq_label.align = Label.ALIGN_CENTER
	sq_label.rect_size = Vector2(700, 34)
	sq_label.rect_position = Vector2(STAGE_X - 350, SQ_Y + square.rect_size.y * sq_scale * 0.5 + 4)
	sq_label.rect_pivot_offset = sq_label.rect_size * 0.5
	fx.add_child(sq_label)


func _enter_square() -> void:
	for p in pairs:
		for b in p:
			if is_instance_valid(b):
				b.queue_free()
	pairs = []
	for i in square.n * square.n:
		square.set_fill(1.0, i)
	sub = "square"
	step = gen + 1
	reached = max(reached, step)
	busy = false
	beat = 0
	_add_sq_label()
	_render_stepper()
	_play_beat()


func _square_text(kind: String) -> Array:
	var d = _d()
	var r = _r()
	var dl = _dom().to_lower()
	var rl = _rec().to_lower()
	if gen == 0:
		match kind:
			"gametes":
				return ["Each parent makes one kind of gamete",
					"Parent 1 (%s) can only give %s. Parent 2 (%s) can only give %s. A gamete carries just ONE allele." % [d + d, d, r + r, r]]
			"fert":
				return ["Each box is one egg + one pollen",
					"Read down and across: every box gets %s from the egg and %s from the pollen. 4 boxes = 4 children." % [d, r]]
			"geno":
				return ["Genotype: all %s" % (d + r),
					"Every child has two different alleles, %s and %s: it is heterozygous (a hybrid)." % [d, r]]
		return ["Phenotype: all %s" % dl,
			"%s is dominant: one %s is enough to look %s. The %s allele is hidden, not lost." % [d, d, dl, r]]
	match kind:
		"gametes":
			return ["Each F1 parent makes two kinds of gamete",
				"An F1 plant is %s, so half its gametes carry %s and half carry %s (1/2 each)." % [d + r, d, r]]
		"fert":
			return ["Any egg can meet any pollen",
				"2 kinds of egg × 2 kinds of pollen = 4 boxes, 4 equally likely children."]
		"geno":
			return ["Genotypes: 1 %s : 2 %s : 1 %s" % [d + d, d + r, r + r],
				"%s turns up twice: %s egg + %s pollen, or %s egg + %s pollen." % [d + r, d, r, r, d]]
	return ["Phenotypes: 3 %s : 1 %s" % [dl, rl],
		"Every box with at least one %s looks %s. Only %s, with no %s, looks %s." % [d, dl, r + r, d, rl]]


# The fixed state of the square for one step of the explanation, in the current view.
func _square_notes(kind: String) -> void:
	square.reset_notes()
	sq_label.text = ""
	match kind:
		"gametes":
			for k in square.n * 2:
				square.head_caps[k] = "1/%d" % square.n
		"fert":
			for i in square.n * square.n:
				square.captions[i] = "%s + %s" % [square.cells[i].top, square.cells[i].side]
		"geno", "pheno":
			for i in square.n * square.n:
				var cell = square.cells[i]
				var key = cell.geno if mode == "geno" else _look(cell.geno)
				var c = _class_col(key)
				square.tints[i] = Color(c.r, c.g, c.b, 0.24)
				if mode == "geno":
					square.captions[i] = _zyg(cell.geno, true)[0]
				else:
					square.captions[i] = _look(cell.geno)
			sq_label.text = _ratio_words().replace(" : ", "  :  ")
	square.update()


# Which view a step of the explanation needs ("" keeps the current one).
func _beat_view(kind: String) -> String:
	return kind if kind == "geno" or kind == "pheno" else ""


func _play_beat() -> void:
	var kind = _sq_beats()[beat]
	var v = _beat_view(kind)
	if v != "" and v != mode:
		mode = v
		_refresh_tracks()
		square.set_pheno(mode == "pheno")
	_square_notes(kind)
	_render_left()
	var n = square.n
	match kind:
		"gametes":
			for k in n * 2:
				_after(0.1 + k * 0.12, "_ring_at", [square.head_center(k), UI.P1 if k < n else UI.P2])
			Sound.play("whoosh")
		"fert":
			for i in n * n:
				_after(0.1 + i * (0.3 if n <= 2 else 0.08), "_ring_at", [square.cell_center(i), UI.IVORY])
		_:
			var saved = square.tints.duplicate()
			for i in n * n:
				square.tints[i] = Color(0, 0, 0, 0)
			square.update()
			var gap = 0.22 if n <= 2 else 0.07
			for i in n * n:
				_after(0.15 + i * gap, "_tint_box", [i, saved[i], beat])
			_after(0.4 + n * n * gap, "_label_pop")


func _ring_at(local: Vector2, col: Color) -> void:
	if square == null or not is_instance_valid(square):
		return
	_fx_ring(_sq_global(local), col, 90.0 if square.n <= 2 else 60.0)
	if square.n <= 2:
		Sound.play("click")


func _tint_box(i: int, c: Color, b: int) -> void:
	if square == null or not is_instance_valid(square) or sub != "square" or beat != b:
		return
	square.set_tint(i, c)
	if c.a > 0.0:
		_fx_ring(_sq_global(square.cell_center(i)), Color(c.r, c.g, c.b, 1.0), 110.0 if square.n <= 2 else 70.0)
	if square.n <= 2 or i % 4 == 0:
		Sound.play("click")


func _label_pop() -> void:
	if sq_label == null or not is_instance_valid(sq_label):
		return
	var tw = sq_label.create_tween()
	tw.tween_property(sq_label, "rect_scale", Vector2.ONE * 1.15, 0.15)
	tw.tween_property(sq_label, "rect_scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _left_square() -> void:
	var beats = _sq_beats()
	var tx = _square_text(beats[beat])
	var last = beat >= beats.size() - 1
	_left_explain("%s · PUNNETT SQUARE" % _gen_name(), beat, beats.size(), tx[0], tx[1],
		("See the %s children grow  ›" % _gen_name()) if last else "Next  ›", "_see_kids" if last else "_next_beat")


func _next_beat() -> void:
	if sub != "square" or beat >= _sq_beats().size() - 1:
		return
	beat += 1
	_play_beat()


# The boxes become the children: their alleles fly to the child they belong to, which grows.
func _see_kids() -> void:
	if sub != "square" or busy:
		return
	busy = true
	sub = "crossing"
	narr = 4
	_render_left()
	Sound.play("breed")
	_dim(false)
	pairs = []
	var kb = _kid_ball()
	for i in 4:
		var p = []
		var srcs = kids[i].cells
		for j in srcs.size():
			var cell = srcs[j]
			var bl = square.balls(cell)
			var letters = ""
			var cols = []
			for x in bl:
				letters += x[0]
				cols.append(x[1])
			var chip = _fx_chip(letters, cols, kb * (1.0 if srcs.size() == 1 else 0.6), _sq_global(square.cell_center(cell)))
			var to = Vector2(CHILD_X[i], KID_HEAD_Y + kb * 0.5)
			_fly(chip, to, 1.1, 0.35 + i * 0.1 + j * 0.06)
			p.append(chip)
		pairs.append(p)
	var sq = square
	square = null
	var tw = sq.create_tween().set_parallel(true)
	tw.tween_property(sq, "rect_scale", Vector2.ONE * sq_scale * 0.6, 0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_property(sq, "modulate:a", 0.0, 0.5)
	tw.chain().tween_callback(sq, "queue_free")
	if sq_label:
		_fade_node(sq_label)
		sq_label = null
	_build_kids()
	rig.smooth = 2.4
	rig.frame(KIDS_VIEW, KIDS_DIST, 0.0, PITCH)
	_after(1.9, "_kids_land")
	_after(2.7, "_show_kids")


func _kids_land() -> void:
	for p in pairs:
		for b in p:
			if is_instance_valid(b):
				b.queue_free()
	pairs = []
	for i in 4:
		var hd = _track("kid", kid_pos[i], KID_HEAD_Y, "_head", [kids[i].genotype, _kcols(i), _kid_ball()])
		if mode != "geno" or kids[i].cells.size() > 1:
			_pop(hd, 0.0)
		_track("kid", kid_pos[i], KID_FOOT_Y, "_kid_box", [i], 0.15 + i * 0.12)


func _show_kids() -> void:
	sub = "kids"
	busy = false
	_render_stepper()
	_render_left()
	_show_banner()
	Sound.play("found")


func _banner_text() -> Array:
	if gen == 0:
		return ["F1: every child is %s, a heterozygous hybrid" % (_d() + _r()),
			"%s is dominant, so all look %s. %s is hidden, not lost." % [_d(), _dom().to_lower(), _rec()]]
	return ["F2: %s comes back in 1 child of 4" % _rec().to_lower(),
		"When two %s alleles meet (%s), nothing hides them: the plant is %s." % [_r(), _r() + _r(), _rec().to_lower()]]


# The one idea of this generation, across the top of the stage.
func _show_banner() -> void:
	_hide_banner()
	var bt = _banner_text()
	banner = PanelContainer.new()
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.add_stylebox_override("panel", UI.box(Color(0.045, 0.11, 0.1, 0.88), 16, UI.AMBER, 1, 16, 8))
	var v = UI.vbox(2)
	banner.add_child(v)
	v.add_child(UI.label(bt[0], 18, UI.AMBER, "SemiBold"))
	v.add_child(UI.label(bt[1], 14, UI.IVORY))
	fx.add_child(banner)
	banner.rect_size = banner.get_combined_minimum_size()
	banner.rect_position = Vector2(STAGE_X - banner.rect_size.x * 0.5, 72)
	_pop(banner, 0.1, 0.9)


func _hide_banner() -> void:
	if banner and is_instance_valid(banner):
		_fade_node(banner)
	banner = null


func _to_f1_cross() -> void:
	if busy:
		return
	_hide_banner()
	gen = 1
	_begin_view(_f1_genos(), false)


func _clear_fx() -> void:
	_clear(fx)
	square = null
	banner = null
	sq_label = null
	pairs = []
	gam = [[], []]
	stage_dim.visible = false


func _clear_stage() -> void:
	for ch in parent_root.get_children():
		ch.queue_free()
	for ch in kid_root.get_children():
		ch.queue_free()
	_clear_tracks()
	_clear_fx()


# --- probability, explained on the Punnett square ---------------------------------------------

func _start_prob() -> void:
	if busy:
		return
	_hide_banner()
	step = 3
	reached = 3
	sub = "prob"
	beat = 0
	_dim(true)
	square = PunnettStage.new()
	square.setup(result, traits)
	square.set_pheno(mode == "pheno")
	fx.add_child(square)
	sq_scale = 1.2 if square.n <= 2 else 1.0
	square.rect_position = Vector2(STAGE_X, SQ_Y) - square.rect_size * 0.5
	square.rect_scale = Vector2.ONE * sq_scale * 0.7
	var tw = square.create_tween().set_parallel(true)
	tw.tween_property(square, "rect_scale", Vector2.ONE * sq_scale, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(square, "lines", 1.0, 0.7)
	for k in square.n * 2:
		tw.tween_method(square, "set_head", 0.0, 1.0, 0.3, [k]).set_delay(0.3 + k * 0.05)
	for i in square.n * square.n:
		tw.tween_method(square, "set_fill", 0.0, 1.0, 0.3, [i]).set_delay(0.5 + i * 0.04)
	_add_sq_label()
	_render_stepper()
	_render_left()
	_after(1.0, "_play_prob", [0])


# For a probability step: the boxes that count (pool), the ones that answer it (hit), the
# line under the square, and the view it needs.
func _boxes(kind: String) -> Dictionary:
	var doms = []
	var recs = []
	var hets = []
	for i in 4:
		var g = result.grid[i / 2][i % 2]
		if g.phenotype == _dom():
			doms.append(i)
		else:
			recs.append(i)
		if not gene.is_homozygous(g.genotype):
			hets.append(i)
	match kind:
		"each":
			return {"pool": [0, 1, 2, 3], "hit": [0, 1, 2, 3], "label": "Each box:  1/4  =  25%", "view": ""}
		"dom":
			return {"pool": [0, 1, 2, 3], "hit": doms, "label": "1/4 + 1/4 + 1/4  =  3/4  =  75%", "view": "pheno"}
		"rec":
			return {"pool": [0, 1, 2, 3], "hit": recs, "label": "1/4  =  25%", "view": "pheno"}
		"het":
			return {"pool": [0, 1, 2, 3], "hit": hets, "label": "1/4 + 1/4  =  2/4  =  1/2  =  50%", "view": "geno"}
		"given":
			return {"pool": doms, "hit": hets, "label": "2 of the 3 %s boxes  =  2/3  ≈  67%%" % _dom().to_lower(), "view": "geno"}
	var c = Mendel.MONO[trait].counts
	return {"pool": [0, 1, 2, 3], "hit": [], "view": "pheno",
		"label": "Mendel: %d : %d  =  %.2f : 1" % [c[0], c[1], float(c[0]) / c[1]]}


func _prob_text(kind: String) -> Array:
	var dl = _dom().to_lower()
	var rl = _rec().to_lower()
	var dr = _d() + _r()
	match kind:
		"each":
			return ["Every box is equally likely",
				"An F2 child comes from one of the 4 boxes, and each box has the same chance: 1 in 4, written 1/4."]
		"dom":
			return ["Chance of a %s plant: 3/4" % dl,
				"3 boxes give a %s plant. Add their chances: 1/4 + 1/4 + 1/4 = 3/4. Adding chances for \"this OR that\" is the sum rule." % dl]
		"rec":
			return ["Chance of a %s plant: 1/4" % rl,
				"Only the %s box gives a %s plant. 1 box of 4: the chance is 1/4." % [_r() + _r(), rl]]
		"het":
			return ["Chance of %s: 1/2" % dr,
				"2 boxes are %s: 1/4 + 1/4 = 2/4 = 1/2. Half of the F2 plants are hybrids, just like their parents." % dr]
		"given":
			return ["A %s plant: is it %s?" % [dl, dr],
				"If we already know the plant is %s, the %s box is ruled out. 2 of the 3 boxes left are %s: chance 2/3." % [dl, _r() + _r(), dr]]
	var c = Mendel.MONO[trait].counts
	return ["Real plants follow the chances",
		"Mendel counted %d %s and %d %s F2 plants: %.2f : 1. The chances say 3 : 1; real counts come close, not exact." % [
			c[0], dl, c[1], rl, float(c[0]) / c[1]]]


# The fixed state of the square for a probability step; counted: the answer is shown.
func _prob_notes(kind: String, counted: bool) -> void:
	if square == null or not is_instance_valid(square):
		return
	var bx = _boxes(kind)
	var frac = "1/%d" % (square.n * square.n)
	square.reset_notes()
	for i in square.n * square.n:
		if not bx.pool.has(i):
			square.marks[i] = 2
		elif counted and bx.hit.has(i) and kind != "each":
			square.marks[i] = 1
		if kind == "each" or (counted and bx.hit.has(i)):
			square.captions[i] = frac
	square.set_pheno(mode == "pheno")
	square.update()
	sq_label.text = bx.label if counted else ""


func _count_gap() -> float:
	return 0.45 if square.n <= 2 else 0.16


func _play_prob(b: int) -> void:
	if sub != "prob" or b != beat:
		return
	var kind = _pr_beats()[beat]
	var bx = _boxes(kind)
	if bx.view != "" and bx.view != mode:
		mode = bx.view
		_refresh_tracks()
		_render_left()
	_prob_notes(kind, false)
	var gap = _count_gap()
	var k = 0
	for i in bx.hit:
		_after(0.35 + k * gap, "_count_box", [i, beat])
		k += 1
	_after(0.45 + k * gap, "_count_done", [beat])


func _count_box(i: int, b: int) -> void:
	if square == null or sub != "prob" or b != beat:
		return
	if _pr_beats()[b] != "each":
		square.marks[i] = 1
	square.captions[i] = "1/%d" % (square.n * square.n)
	square.update()
	_fx_ring(_sq_global(square.cell_center(i)), UI.GREEN, 110.0 if square.n <= 2 else 70.0)
	Sound.play("click")


func _count_done(b: int) -> void:
	if square == null or sub != "prob" or b != beat:
		return
	_prob_notes(_pr_beats()[b], true)
	_label_pop()


func _left_prob() -> void:
	var beats = _pr_beats()
	var tx = _prob_text(beats[beat])
	var last = beat >= beats.size() - 1
	_left_explain("STEP 4 · PROBABILITY", beat, beats.size(), tx[0], tx[1],
		"What you learned  ›" if last else "Next  ›", "_finish" if last else "_next_prob")


func _next_prob() -> void:
	if sub != "prob" or beat >= _pr_beats().size() - 1:
		return
	beat += 1
	_render_left()
	_play_prob(beat)


func _finish() -> void:
	if sub != "prob":
		return
	sub = "done"
	_prob_notes(_pr_beats()[beat], true)
	_render_stepper()
	_render_left()
	Sound.play("complete")
	_confetti(Vector2(STAGE_X, 260))


func _done_facts() -> Array:
	var dd = _d() + _d()
	var dr = _d() + _r()
	var rr = _r() + _r()
	return [["F1  (%s × %s)" % [dd, rr], "all %s, all %s" % [dr, _dom().to_lower()]],
		["F2  (%s × %s)" % [dr, dr], "1 %s : 2 %s : 1 %s  ·  3 : 1" % [dd, dr, rr]]]


func _outcomes() -> String:
	return "• tell genotype from phenotype\n• explain why the F1 all look %s\n• fill a Punnett square from gametes\n• explain 1 : 2 : 1 and 3 : 1\n• work out chances from the boxes" % _dom().to_lower()


func _left_done() -> void:
	left.add_child(UI.label("%s · DONE" % _title().to_upper(), 13, UI.GREEN, "SemiBold"))
	left.add_child(UI.label("What you learned", 23, UI.IVORY, "SemiBold"))
	for f in _done_facts():
		var v = UI.vbox(0)
		v.add_child(UI.label(f[0], 12, UI.TEAL, "SemiBold"))
		v.add_child(UI.label(f[1], 16 if f[1].length() < 30 else 14, UI.IVORY, "SemiBold"))
		left.add_child(v)
	left.add_child(UI.label("YOU CAN NOW", 12, UI.TEAL, "SemiBold"))
	var outcomes = UI.rich(_outcomes(), 15, UI.IVORY)
	outcomes.rect_min_size = Vector2(258, 0)
	left.add_child(outcomes)
	left.add_child(UI.spacer(false))
	left.add_child(UI.button("Try another", self, "_show_picker", [], "primary", Vector2(0, 52)))


func _confetti(center: Vector2) -> void:
	var cols = [UI.GREEN, UI.AMBER, UI.TEAL, UI.IVORY]
	for k in 28:
		var p = ColorRect.new()
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.color = cols[k % cols.size()]
		p.rect_size = Vector2(8, 12) if k % 2 == 0 else Vector2(10, 6)
		p.rect_pivot_offset = p.rect_size * 0.5
		p.rect_position = center
		fx.add_child(p)
		var ang = randf() * TAU
		var dist = 120.0 + randf() * 200.0
		var mid = center + Vector2(cos(ang), sin(ang) * 0.6 - 0.5) * dist
		var tw = p.create_tween()
		tw.set_parallel(true)
		tw.tween_property(p, "rect_position", mid, 0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(p, "rect_rotation", randf() * 720.0 - 360.0, 1.6)
		tw.chain().tween_property(p, "rect_position:y", mid.y + 160.0 + randf() * 80.0, 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(p, "modulate:a", 0.0, 1.0)
		tw.chain().tween_callback(p, "queue_free")
