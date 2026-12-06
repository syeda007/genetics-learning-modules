# The garden: choose two parent plants, breed them, and look at a garden of 8 offspring.
#   mode "training": every variety of a category is available; guidance, no points.
#   mode "game":     parents come from your collection; challenges, collecting, badges.
# Matches ASU's verified garden structure (categories, starter plants, collection,
# challenges, garden stats with Punnett square, genotype and phenotype outcomes).
#
# params: mode, cats (game), cat, p1, p2 (variety keys), breed (bool), tap (index),
#         stats (bool), seed (int)
extends "res://screens/screen_base.gd"

const GG = preload("res://core/garden/garden_genes.gd")
const GSim = preload("res://core/garden/garden_sim.gd")
const Challenges = preload("res://core/garden/challenges.gd")
const LabSet = preload("res://scene/lab_set.gd")
const PeaPlant = preload("res://scene/pea_plant.gd")
const Spec = preload("res://scene/specimens.gd")
const TraitIcon = preload("res://ui/trait_icon.gd")
const PunnettGrid = preload("res://ui/punnett_grid.gd")

const N_OFFSPRING = 8

const TRAINING_TIPS = {
	"complete": [
		"Cross PP with pp. What colour are ALL the offspring? (They are all Pp.)",
		"Now cross two Pp plants. White flowers come back, about 1 in 4.",
		"Cross Pp with pp (a test cross): expect about half purple, half white.",
	],
	"incomplete": [
		"The seeds of RR and Rr both look round, but the starch grains differ.",
		"Cross RR with rr: every seed is Rr with intermediate grains.",
		"Cross two Rr plants: large, intermediate and small grains in about 1 : 2 : 1.",
	],
	"codominance": [
		"Marker: cross SS with LL. Every offspring shows BOTH bands (SL).",
		"Marker: cross SL with SL to see 1 short : 2 both : 1 long.",
		"Seedlings: cross Cc with Cc. About 1 in 4 seedlings is albino (cc) and dies.",
	],
	"mutation": [
		"Cross pp with pp many times. Usually all white, but now and then a purple mutant appears.",
		"Open Garden stats: a mutant is a plant the Punnett square did not predict.",
		"In nature mutations are far rarer than here (often about 1 in 100,000 per gene).",
	],
}

var mode = "training"
var cats = []
var cat = "complete"
var p1 = ""
var p2 = ""
var garden = {}
var garden_seed = 1
var selected = -1
var challenge = {}
var hint_on = false
var lab
var rig
var plants_root: Spatial
var left_box: VBoxContainer
var info_box: VBoxContainer
var _new_labels = []


func build() -> void:
	mode = params.get("mode", "training")
	if mode == "game":
		cats = params.get("cats", Progress.data.played if not Progress.data.played.empty() else ["complete"])
		if cats.empty():
			cats = ["complete"]
		cat = params.get("cat", cats[0])
		Progress.play_categories(cats)
	else:
		cat = params.get("cat", "complete")
	garden_seed = int(params.get("seed", OS.get_ticks_msec() % 100000))

	lab = LabSet.new()
	world.add_child(lab)
	lab.build({"pedestals": []})
	plants_root = Spatial.new()
	world.add_child(plants_root)
	rig = add_orbit_camera()
	rig.min_distance = 0.4
	rig.max_distance = 3.5
	rig.connect("tapped", self, "_on_tap")

	add_top_bar("")
	toast_center_x = 677.0
	toast_y = 418.0
	var lp = UI.panel(14, 12)
	lp.rect_position = Vector2(12, 68)
	lp.rect_size = Vector2(318, 522)
	ui_root.add_child(lp)
	left_box = UI.vbox(8)
	lp.add_child(left_box)

	var ip = UI.panel(16, 10)
	ip.rect_position = Vector2(342, 478)
	ip.rect_size = Vector2(670, 112)
	ui_root.add_child(ip)
	info_box = UI.vbox(4)
	ip.add_child(info_box)

	_set_category(cat, false)
	if params.has("p1"):
		p1 = params.p1
	if params.has("p2"):
		p2 = params.p2
	_render_left()
	if params.get("breed", false):
		_breed()
		if params.has("tap"):
			_select(int(params.tap))
		if params.get("stats", false):
			_show_stats()
	else:
		_build_empty_tray()
		_info_idle()


# --- categories and parents ------------------------------------------------------

func _set_category(c: String, rerender: bool = true) -> void:
	cat = c
	hint_on = false
	var name = GG.CATEGORY_INFO[cat].name
	set_title(("Training garden · " if mode == "training" else "Garden game · ") + name)
	var avail = _available()
	p1 = avail[0] if avail.size() > 0 else ""
	p2 = ""
	for k in avail:
		if k != p1 and _gene_of(k) == _gene_of(p1):
			p2 = k
			break
	if p2 == "":
		p2 = p1
	if mode == "game":
		challenge = Progress.next_challenge(cat)
	garden = {}
	selected = -1
	if rerender:
		_render_left()
		_build_empty_tray()
		_info_idle()


# Varieties that can be chosen as parents now.
func _available(gene_key: String = "") -> Array:
	var out = []
	var pool = GG.all_varieties() if mode == "training" else Progress.data.collection
	for k in GG.all_varieties():
		if not pool.has(k) or not GG.can_be_parent(k):
			continue
		var g = _gene_of(k)
		if GG.category_of_gene(g) != cat:
			continue
		if gene_key != "" and g != gene_key:
			continue
		out.append(k)
	return out


func _gene_of(k: String) -> String:
	return GG.split_key(k)[0] if k != "" else ""


func _geno_of(k: String) -> String:
	return GG.split_key(k)[1]


func variety_name(k: String) -> String:
	var g = GG.gene(_gene_of(k))
	var geno = _geno_of(k)
	var ph = g.phenotype_of(geno)
	match g.key:
		"flower", "mflower":
			return "%s flowers" % ph
		"seedling":
			return "Albino seedling" if ph.begins_with("Albino") else ("Green seedling" + (" (carrier)" if geno == "Cc" else ""))
	return ph


# --- left panel ------------------------------------------------------------------

func _render_left() -> void:
	for ch in left_box.get_children():
		ch.queue_free()
	var list = cats if mode == "game" else GG.CATEGORIES
	if list.size() > 1:
		var row = UI.hbox(4)
		for c in list:
			var short = {"complete": "Compl.", "incomplete": "Incompl.", "codominance": "Codom.", "mutation": "Mutation"}
			var b = UI.button(short[c], self, "_set_category", [c], "chip", Vector2(0, 40))
			b.add_font_override("font", UI.font(12, "SemiBold"))
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.pressed = c == cat
			b.clip_text = true
			row.add_child(b)
		left_box.add_child(row)

	if mode == "game":
		_render_challenge()
	else:
		left_box.add_child(UI.label("WHAT TO TRY", 13, UI.TEAL, "SemiBold"))
		var tips = ""
		for t in TRAINING_TIPS[cat]:
			tips += "•  " + t + "\n"
		var r = UI.rich(tips.strip_edges(), 14)
		r.rect_min_size = Vector2(290, 0)
		left_box.add_child(r)

	left_box.add_child(UI.spacer(false))
	left_box.add_child(UI.label("PARENT PLANTS", 13, UI.TEAL, "SemiBold"))
	left_box.add_child(_parent_row(1, p1))
	var x = UI.label("×  crossed with", 14, UI.MUTED)
	left_box.add_child(x)
	left_box.add_child(_parent_row(2, p2))
	var row2 = UI.hbox(8)
	var breed = UI.button("Breed parents" if garden.empty() else "Breed again", self, "_breed", [], "primary", Vector2(0, 54))
	breed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row2.add_child(breed)
	var st = UI.button("Stats", self, "_show_stats", [], "secondary", Vector2(96, 54))
	st.disabled = garden.empty()
	row2.add_child(st)
	left_box.add_child(row2)


func _render_challenge() -> void:
	var total = Challenges.count_in(cat)
	var done = Progress.solved_in(cat)
	var badge = Progress.data.badges.has(cat)
	left_box.add_child(UI.label("CHALLENGES %d / %d%s" % [done, total, "  ·  BADGE EARNED" if badge else ""], 13, UI.AMBER if badge else UI.TEAL, "SemiBold"))
	if challenge.empty():
		var l = UI.label("All challenges in this category are solved. Keep breeding to complete your collection.", 15, UI.IVORY, "Regular", true)
		l.rect_min_size = Vector2(290, 0)
		left_box.add_child(l)
		return
	var t = UI.label(challenge.text, 16, UI.IVORY, "SemiBold", true)
	t.rect_min_size = Vector2(290, 0)
	left_box.add_child(t)
	var row = UI.hbox(6)
	var hb = UI.button("Hide hint" if hint_on else "Hint", self, "_toggle_hint", [], "secondary", Vector2(0, 40))
	hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(hb)
	var sk = UI.button("Skip ›", self, "_skip_challenge", [], "secondary", Vector2(0, 40))
	sk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sk)
	left_box.add_child(row)
	if hint_on:
		var h = UI.label(challenge.hint, 15, UI.AMBER, "Italic", true)
		h.rect_min_size = Vector2(290, 0)
		left_box.add_child(h)


func _toggle_hint() -> void:
	hint_on = not hint_on
	_render_left()


func _skip_challenge() -> void:
	var list = []
	for c in Challenges.CHALLENGES:
		if c.cat == cat and not Progress.is_solved(c.id):
			list.append(c)
	if list.size() <= 1:
		toast("This is the only unsolved challenge here.", UI.AMBER)
		return
	var i = list.find(challenge)
	for k in list.size():
		if list[k].id == challenge.get("id", ""):
			i = k
	challenge = list[(i + 1) % list.size()]
	hint_on = false
	_render_left()


func _parent_row(which: int, k: String) -> Control:
	var b = Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.rect_min_size = Vector2(290, 64)
	b.add_stylebox_override("normal", UI.box(UI.SURFACE_2, 12, UI.P1 if which == 1 else UI.P2, 2, 10, 6))
	b.add_stylebox_override("hover", UI.box(UI.SURFACE_3, 12, UI.P1 if which == 1 else UI.P2, 2, 10, 6))
	b.add_stylebox_override("pressed", UI.box(UI.SURFACE_3, 12, UI.P1 if which == 1 else UI.P2, 3, 10, 6))
	b.connect("pressed", self, "_pick_parent", [which])
	b.connect("pressed", UI, "_click")
	var h = UI.hbox(10)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.rect_position = Vector2(10, 6)
	h.rect_size = Vector2(270, 52)
	b.add_child(h)
	if k == "":
		h.add_child(UI.label("No plant available", 16, UI.MUTED))
		return b
	var icon = TraitIcon.new().setup(_gene_of(k), GG.gene(_gene_of(k)).phenotype_of(_geno_of(k)), 48)
	h.add_child(icon)
	var v = UI.vbox(0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(UI.label("Parent %d" % which, 13, UI.P1 if which == 1 else UI.P2, "SemiBold"))
	v.add_child(UI.label(variety_name(k), 16, UI.IVORY, "SemiBold"))
	h.add_child(v)
	h.add_child(UI.spacer())
	var pair = UI.allele_pair(_geno_of(k), UI.P1 if which == 1 else UI.P2, -1, 20)
	pair.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(pair)
	return b


func _pick_parent(which: int) -> void:
	var gene_key = "" if which == 1 else _gene_of(p1)
	var avail = _available(gene_key)
	var body = open_modal("Choose Parent %d" % which, Vector2(720, 470))
	var msg = "Tap a plant. " + ("Only plants in your collection can be parents." if mode == "game" else "All plants of this category are available in the training garden.")
	if which == 2:
		msg += " Parent 2 must have the same gene as Parent 1."
	var ml = UI.label(msg, 15, UI.MUTED, "Regular", true)
	ml.rect_min_size = Vector2(670, 0)
	body.add_child(ml)
	var grid = GridContainer.new()
	grid.columns = 3
	grid.add_constant_override("hseparation", 10)
	grid.add_constant_override("vseparation", 10)
	body.add_child(grid)
	for k in avail:
		var b = UI.button("", self, "_on_parent_chosen", [which, k], "secondary", Vector2(214, 88))
		var h = UI.hbox(8)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.rect_position = Vector2(10, 8)
		h.rect_size = Vector2(196, 72)
		b.add_child(h)
		h.add_child(TraitIcon.new().setup(_gene_of(k), GG.gene(_gene_of(k)).phenotype_of(_geno_of(k)), 52))
		var v = UI.vbox(2)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(UI.label(_geno_of(k), 22, UI.IVORY, "SemiBold"))
		var nl = UI.label(variety_name(k), 14, UI.MUTED, "Regular", true)
		nl.rect_min_size = Vector2(124, 0)
		v.add_child(nl)
		h.add_child(v)
		grid.add_child(b)
	if mode == "game":
		var hint = UI.label("Breed plants and tap the ones marked NEW to add more varieties to your collection.", 14, UI.AMBER, "Italic", true)
		hint.rect_min_size = Vector2(670, 0)
		body.add_child(hint)


func _on_parent_chosen(which: int, k: String) -> void:
	if which == 1:
		p1 = k
		if _gene_of(p2) != _gene_of(p1):
			var same = _available(_gene_of(p1))
			p2 = same[1] if same.size() > 1 else same[0]
	else:
		p2 = k
	close_modal()
	_render_left()


# --- breeding --------------------------------------------------------------------

func _breed() -> void:
	if p1 == "" or p2 == "":
		return
	var gk = _gene_of(p1)
	var rate = GG.MUTATION_RATE if GG.category_of_gene(gk) == "mutation" else 0.0
	garden_seed += 1
	var s = garden_seed if mode == "training" or params.has("seed") else Progress.next_garden_seed()
	garden = GSim.breed(GG.gene(gk), _geno_of(p1), _geno_of(p2), N_OFFSPRING, s, rate)
	if not garden.ok:
		toast(garden.error, UI.DANGER)
		garden = {}
		return
	Sound.play("breed")
	selected = -1
	_build_garden_3d()
	_info_idle()
	if mode == "game":
		_check_challenge()
	_render_left()


func _check_challenge() -> void:
	if challenge.empty():
		return
	var ctx = {"gene_key": _gene_of(p1), "p1": garden.result.parent1.genotype,
		"p2": garden.result.parent2.genotype, "result": garden.result, "offspring": garden.offspring}
	if not Challenges.check(challenge, ctx):
		return
	var badge = Progress.solve(challenge.id)
	if badge != "":
		Sound.play("complete")
		toast("Challenge solved! +%d   ·   Badge earned: %s! +%d" % [Progress.CHALLENGE_POINTS, GG.CATEGORY_INFO[badge].name, Progress.BADGE_POINTS], UI.AMBER, 3.6)
	else:
		Sound.play("correct")
		toast("Challenge solved! +%d points" % Progress.CHALLENGE_POINTS, UI.GREEN)
	challenge = Progress.next_challenge(cat)
	hint_on = false


# --- 3D garden ---------------------------------------------------------------------

func _display() -> String:
	var gk = _gene_of(p1)
	return GG.DEFS[gk].info.display if gk != "" else "plant"


func _spacing() -> Vector2:
	match _display():
		"plant":
			return Vector2(0.42, 0.42)
		"seed":
			return Vector2(0.21, 0.44)
		"gel":
			return Vector2(0.2, 0.46)
		_:
			return Vector2(0.17, 0.22)


func _slot(i: int) -> Vector3:
	var s = _spacing()
	return Vector3(((i % 4) - 1.5) * s.x, -0.3, ((i / 4) - 0.5) * s.y)


func _clear_3d() -> void:
	for ch in plants_root.get_children():
		ch.queue_free()
	_new_labels.clear()


func _build_empty_tray() -> void:
	_clear_3d()
	var s = _spacing()
	var t = Spec.tray(s.x * 4 + 0.08, s.y * 2 + 0.1)
	t.translation = Vector3(0, -0.3, 0)
	plants_root.add_child(t)
	_frame_camera(true)


func _frame_camera(instant: bool = false) -> void:
	var s = _spacing()
	var d = s.x * 5.6 + 0.4
	var h = 0.0
	match _display():
		"plant":
			h = 0.18
		"seed":
			h = 0.0
		"gel":
			h = 0.1
		_:
			h = -0.03
	# shift the target so the garden sits in the screen area right of the left panel
	var pitch = {"plant": -0.3, "seed": -0.5, "gel": -0.58}.get(_display(), -0.45)
	rig.frame(Vector3(-0.17 * d, -0.3 + h - 0.04 * d, 0.0), d, 0.0, pitch, instant)


func _build_garden_3d() -> void:
	_build_empty_tray()
	var disp = _display()
	for i in garden.offspring.size():
		var o = garden.offspring[i]
		var pos = _slot(i)
		var top = 0.1
		match disp:
			"plant":
				var plant = PeaPlant.new()
				plants_root.add_child(plant)
				plant.translation = pos
				plant.build({"flower_colour": o.phenotype, "stem_length": "Dwarf", "stage": "flowering"}, [], 0, garden_seed * 13 + i, false, false)
				top = plant.height + 0.06
				_add_area(pos + Vector3(0, plant.height * 0.5, 0), Vector3(0.13, plant.height * 0.5 + 0.03, 0.13), i)
			"seed":
				var round_seed = o.genotype != "rr"
				var mi = MeshInstance.new()
				mi.mesh = Assets.seed_mesh(round_seed, "Yellow", i)
				mi.material_override = Assets.mat_seed
				mi.scale = Vector3.ONE * 0.034
				mi.translation = pos + Vector3(0, 0.03, 0)
				mi.rotation = Vector3(0.4 * i, 1.3 * i, 0)
				plants_root.add_child(mi)
				var mv = Spec.microscope_view(o.phenotype, i + 1)
				mv.translation = pos + Vector3(0, 0.14, -0.04)
				plants_root.add_child(mv)
				top = 0.25
				_add_area(pos + Vector3(0, 0.1, 0), Vector3(0.08, 0.13, 0.06), i)
			"gel":
				var sd = Spec.seedling(false, i + 3)
				sd.translation = pos
				plants_root.add_child(sd)
				var lane = Spec.gel_lane(o.phenotype)
				lane.translation = pos + Vector3(0, 0.17, -0.02)
				lane.scale = Vector3.ONE * 0.8
				plants_root.add_child(lane)
				top = 0.43
				_add_area(pos + Vector3(0, 0.2, 0), Vector3(0.08, 0.22, 0.06), i)
			_:
				var sd2 = Spec.seedling(o.lethal, i + 3)
				sd2.translation = pos
				plants_root.add_child(sd2)
				top = 0.22
				_add_area(pos + Vector3(0, 0.1, 0), Vector3(0.07, 0.11, 0.07), i)
		if mode == "game" and not Progress.data.collection.has(o.key):
			var l = Label3D.new()
			l.text = "NEW"
			l.font = UI.font(26, "SemiBold")
			l.pixel_size = 0.0012
			l.modulate = UI.AMBER
			l.billboard = SpatialMaterial.BILLBOARD_ENABLED
			l.shaded = false
			l.translation = pos + Vector3(0, top, 0)
			plants_root.add_child(l)
			_new_labels.append({"index": i, "label": l})
	_frame_camera()


func _add_area(pos: Vector3, ext: Vector3, index: int) -> void:
	var a = Area.new()
	a.collision_layer = 8
	a.collision_mask = 0
	a.monitoring = false
	var cs = CollisionShape.new()
	var box = BoxShape.new()
	box.extents = ext
	cs.shape = box
	a.add_child(cs)
	a.translation = pos
	a.set_meta("pick", {"type": "offspring", "index": index})
	plants_root.add_child(a)


func _on_tap(pos: Vector2) -> void:
	if garden.empty() or modal_open():
		return
	var hit = rig.pick(pos, 8)
	if hit.empty() or hit.get("type", "") != "offspring":
		return
	_select(hit.index)


# --- info panel --------------------------------------------------------------------

func _clear_info() -> void:
	for ch in info_box.get_children():
		ch.queue_free()


func _info_idle() -> void:
	_clear_info()
	var t = ""
	if garden.empty():
		t = "Choose two parent plants on the left, then tap [b]Breed parents[/b]. You will get a garden of %d offspring." % N_OFFSPRING
	else:
		t = "Tap any offspring to see its genotype%s. Drag to turn the view, pinch to zoom. [b]Stats[/b] compares this garden with the Punnett square." % (" and collect it" if mode == "game" else "")
	var r = UI.rich(t, 16)
	r.rect_min_size = Vector2(636, 0)
	info_box.add_child(r)
	info_box.add_child(UI.label(_honesty_note(), 13, UI.DIM, "Italic", true))


func _honesty_note() -> String:
	match _gene_of(p1):
		"marker":
			return "Model: the DNA marker is a teaching model of real codominant markers used in pea genetics."
		"starch":
			return "Real: the pea R gene controls starch-grain size. Seeds and microscope views are enlarged."
		"seedling":
			return "Real: chlorophyll-deficient (albino) seedlings occur in peas; they die when the seed's food runs out."
		"mflower":
			return "Mutation rate shown about 4 in 100 per gamete, far higher than in nature, so you can see it."
	return "Real: pea flower colour (gene A / bHLH, here written P/p). Only flower colour differs in this garden."


func _select(i: int) -> void:
	if garden.empty() or i < 0 or i >= garden.offspring.size():
		return
	selected = i
	var o = garden.offspring[i]
	var g = garden.gene
	_clear_info()
	var h = UI.hbox(12)
	h.add_child(TraitIcon.new().setup(g.key, o.phenotype, 60))
	var v = UI.vbox(3)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(UI.label("Offspring %d:  %s  ·  %s" % [i + 1, variety_name(o.key), g.zygosity(o.genotype)], 17, UI.IVORY, "SemiBold"))
	# where each allele came from: each parent passes on ONE of its two alleles
	var res = garden.result
	var row = UI.hbox(6)
	row.add_child(_small("Parent 1", UI.P1))
	row.add_child(UI.allele_pair(res.parent1.genotype, UI.P1, int(o.get("p1_index", -1)), 17))
	row.add_child(_small("+", UI.MUTED))
	row.add_child(_small("Parent 2", UI.P2))
	row.add_child(UI.allele_pair(res.parent2.genotype, UI.P2, int(o.get("p2_index", -1)), 17))
	row.add_child(_small("→", UI.MUTED))
	var got = UI.hbox(0)
	got.add_child(UI.label(o.get("from_p1", ""), 22, UI.P1, "SemiBold"))
	got.add_child(UI.label(o.get("from_p2", ""), 22, UI.P2, "SemiBold"))
	row.add_child(got)
	v.add_child(row)
	var note = ""
	if o.lethal:
		note += "[color=%s]Lethal: this seedling cannot survive.[/color] " % UI.color_hex(UI.DANGER)
	if o.mutated:
		note += "[color=%s]Mutant![/color] A p allele changed into P on the way. " % UI.color_hex(UI.AMBER)
	if not o.predicted:
		note += "The Punnett square did not predict this genotype."
	if note == "":
		note = "Highlighted: the allele each parent passed on (in its pollen or egg cell)."
	var r = UI.rich(note, 14, UI.MUTED)
	r.rect_min_size = Vector2(420, 0)
	v.add_child(r)
	h.add_child(v)
	if mode == "game":
		var have = Progress.data.collection.has(o.key)
		var b = UI.button("In collection" if have else "Collect  +%d" % Progress.VARIETY_POINTS, self, "_collect", [i], "secondary" if have else "primary", Vector2(150, 54))
		b.disabled = have
		h.add_child(b)
	info_box.add_child(h)


func _collect(i: int) -> void:
	var o = garden.offspring[i]
	if Progress.collect(o.key):
		Sound.play("found")
		toast("Added to your collection: %s (%s)  +%d" % [variety_name(o.key), o.genotype, Progress.VARIETY_POINTS], UI.GREEN)
		for nl in _new_labels:
			if garden.offspring[nl.index].key == o.key and is_instance_valid(nl.label):
				nl.label.queue_free()
	_select(i)
	_render_left()


# --- garden stats --------------------------------------------------------------------

func _show_stats() -> void:
	if garden.empty():
		return
	var res = garden.result
	var g = garden.gene
	var body = open_modal("Garden stats · %s × %s" % [res.parent1.genotype, res.parent2.genotype], Vector2(900, 540))
	var h = UI.hbox(18)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(h)
	var left = UI.vbox(6)
	h.add_child(left)
	left.add_child(UI.label("Punnett square (expected)", 17, UI.GREEN, "SemiBold"))
	var grid = PunnettGrid.new()
	grid.rect_min_size = Vector2(300, 300)
	grid.rect_size = Vector2(300, 300)
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.add_child(grid)
	grid.setup(res)
	grid.fill_all()

	var right = UI.vbox(6)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(right)
	right.add_child(UI.label("Expected vs. your garden (%d offspring)" % garden.offspring.size(), 17, UI.GREEN, "SemiBold"))
	var obs_geno = {}
	var obs_pheno = {}
	for o in garden.offspring:
		obs_geno[o.genotype] = obs_geno.get(o.genotype, 0) + 1
		obs_pheno[o.phenotype] = obs_pheno.get(o.phenotype, 0) + 1
	right.add_child(_row(["Genotype", "Expected", "In garden"], UI.MUTED, 14))
	var seen = []
	for gt in res.genotypes:
		seen.append(gt.key)
		right.add_child(_row([gt.key, "%s  (%s)" % [gt.fraction, UI.pct(gt.percent)], str(obs_geno.get(gt.key, 0))], UI.IVORY, 16))
	for k in obs_geno:
		if not seen.has(k):
			right.add_child(_row([k, "not predicted", str(obs_geno[k])], UI.AMBER, 16))
	right.add_child(_gap(6))
	right.add_child(_row(["Phenotype", "Expected", "In garden"], UI.MUTED, 14))
	var seenp = []
	for p in res.phenotypes:
		seenp.append(p.key)
		right.add_child(_row([p.key, "%s  (%s)" % [p.fraction, UI.pct(p.percent)], str(obs_pheno.get(p.key, 0))], UI.IVORY, 16))
	for k in obs_pheno:
		if not seenp.has(k):
			right.add_child(_row([k, "not predicted", str(obs_pheno[k])], UI.AMBER, 16))
	right.add_child(_gap(6))
	var notes = "Ratios: genotype [b]%s[/b], phenotype [b]%s[/b]. " % [res.genotypic_ratio, res.phenotypic_ratio]
	notes += "With only %d offspring, chance can make your garden differ from the expected ratio; that is normal." % garden.offspring.size()
	if res.lethal_count > 0:
		var dead = 0
		for o in garden.offspring:
			if o.lethal:
				dead += 1
		var surv = []
		for gt in res.genotypes:
			if not g.is_lethal(gt.key):
				surv.append("%d %s" % [gt.count, gt.key])
		notes += "\n[color=%s]Lethal allele:[/color] %d of %d boxes (%s) are lethal. In your garden %d seedling(s) died. Survivors are expected in the ratio %s." % [
			UI.color_hex(UI.DANGER), res.lethal_count, res.total, UI.pct(100.0 * res.lethal_count / res.total), dead, PoolStringArray(surv).join(" : ")]
	var muts = 0
	for o in garden.offspring:
		if o.mutated:
			muts += 1
	if GG.category_of_gene(g.key) == "mutation":
		notes += "\n[color=%s]Mutation:[/color] %d plant(s) in this garden carry a new mutation. Mutations are random, so the Punnett square cannot predict them." % [UI.color_hex(UI.AMBER), muts]
	var nr = UI.rich(notes, 15)
	nr.rect_min_size = Vector2(500, 0)
	right.add_child(nr)


func _row(cells: Array, col: Color, size: int) -> HBoxContainer:
	var h = UI.hbox(6)
	var widths = [170, 170, 100]
	for i in cells.size():
		var l = UI.label(str(cells[i]), size, col, "SemiBold" if i == 0 else "Regular")
		l.rect_min_size = Vector2(widths[i], 0)
		l.clip_text = true
		h.add_child(l)
	return h


func _gap(h: float) -> Control:
	var c = Control.new()
	c.rect_min_size = Vector2(0, h)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func _small(t: String, col: Color) -> Label:
	var l = UI.label(t, 14, col, "SemiBold")
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l

