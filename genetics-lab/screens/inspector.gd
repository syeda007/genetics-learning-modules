# Specimen bench: inspect one pea plant. Change its genotype for any of the seven
# characters and see the phenotype change on the plant; open pods to examine the seeds.
extends "res://screens/screen_base.gd"

const LabSet = preload("res://scene/lab_set.gd")
const PeaPlant = preload("res://scene/pea_plant.gd")
const TraitIcon = preload("res://ui/trait_icon.gd")
const Pea = preload("res://core/genetics/pea_traits.gd")
const Cross = preload("res://core/genetics/cross.gd")

const WHERE_TO_LOOK = {
	"seed_shape": "Open a pod and look at the seeds: round seeds are smooth, wrinkled seeds are dented.",
	"seed_colour": "Open a pod and look at the seed colour: yellow or green.",
	"flower_colour": "Look at the petals of the flowers.",
	"pod_shape": "Look at the pods: inflated pods are smooth and full; constricted pods are pinched between the seeds.",
	"pod_colour": "Look at the colour of the unripe pods.",
	"flower_position": "Axial: flowers and pods grow along the stem where the leaves join it. Terminal: they are bunched at the top of the stem.",
	"stem_length": "Compare the stem with the height scale. Tall and dwarf plants have the same number of nodes; dwarf plants have shorter gaps between them.",
}

var genotypes = {
	"seed_shape": "Rr", "seed_colour": "Yy", "flower_colour": "PP", "pod_shape": "II",
	"pod_colour": "GG", "flower_position": "AA", "stem_length": "TT",
}
var genes = {}
var rig
var lab
var plant
var ruler
var card_title: Label
var card_body: RichTextLabel
var pea_row: HBoxContainer  # the open pod's peas, drawn large
var rows = {}
var harvest = 1
var selected_pod = null


func build() -> void:
	for g in Pea.all_genes():
		genes[g.key] = g
	if params.has("genotypes"):
		for k in params.genotypes:
			genotypes[k] = params.genotypes[k]

	lab = LabSet.new()
	world.add_child(lab)
	lab.build({"pedestals": [Vector3(0.15, 0, 0)]})
	ruler = lab.add_ruler(Vector3(-0.2, 0, 0.05), 1.4)

	rig = add_orbit_camera()
	rig.min_distance = 0.2
	rig.max_distance = 3.0
	rig.connect("tapped", self, "_on_tap")
	rig.connect("double_tapped", self, "_on_double_tap")

	add_top_bar("Specimen bench: inspect a pea plant")
	_build_trait_panel()
	_build_card()
	_build_actions()
	_rebuild_plant()
	_frame_plant(true)
	_card_intro()
	# Test/demo hooks (used by the screenshot harness): open a pod / select a seed.
	if params.has("demo_pod"):
		yield(get_tree().create_timer(0.1), "timeout")
		var pod = plant.pods[int(params.demo_pod)]
		_select_pod(pod)
		if params.has("demo_seed"):
			yield(get_tree().create_timer(0.7), "timeout")
			_select_seed(pod, int(params.demo_seed))
	if params.has("demo_trait"):
		_explain_trait(params.demo_trait)


# --- UI -------------------------------------------------------------------------

func _build_trait_panel() -> void:
	var p = UI.panel(14, 10)
	p.rect_position = Vector2(12, 68)
	p.rect_size = Vector2(380, 522)
	ui_root.add_child(p)
	var v = UI.vbox(4)
	p.add_child(v)
	v.add_child(UI.label("This plant's genotype", 19, UI.IVORY, "SemiBold"))
	v.add_child(UI.label("Tap a genotype to change the plant.", 15, UI.MUTED))
	for key in Pea.ORDER:
		v.add_child(_trait_row(key))


func _trait_row(key: String) -> Control:
	var g = genes[key]
	var row = UI.hbox(8)
	row.rect_min_size = Vector2(0, 58)
	var icon = TraitIcon.new().setup(key, g.phenotype_of(genotypes[key]), 40)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(icon)
	var txt = UI.vbox(0)
	txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	txt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	txt.add_child(UI.label(g.name, 15, UI.MUTED))
	var ph = UI.label(g.phenotype_of(genotypes[key]), 18, UI.IVORY, "SemiBold")
	txt.add_child(ph)
	row.add_child(txt)
	var chips = []
	for geno in g.genotype_order():
		var c = UI.button(geno, self, "_on_chip", [key, geno], "chip", Vector2(54, 48))
		c.pressed = (geno == genotypes[key])
		c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(c)
		chips.append(c)
	rows[key] = {"icon": icon, "pheno": ph, "chips": chips}
	return row


func _build_card() -> void:
	var p = UI.panel(18, 14)
	p.rect_position = Vector2(700, 68)
	p.rect_size = Vector2(312, 404)
	ui_root.add_child(p)
	var v = UI.vbox(8)
	p.add_child(v)
	card_title = UI.label("", 20, UI.GREEN, "SemiBold", true)
	card_title.rect_min_size = Vector2(276, 0)
	v.add_child(card_title)
	pea_row = UI.hbox(2)
	v.add_child(pea_row)
	card_body = UI.rich("", 16)
	card_body.rect_min_size = Vector2(276, 0)
	v.add_child(card_body)


func _build_actions() -> void:
	var h = UI.hbox(10)
	h.rect_position = Vector2(700, 482)
	h.rect_size = Vector2(312, 108)
	ui_root.add_child(h)
	var v = UI.vbox(10)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	var whole = UI.button("Whole plant", self, "_on_double_tap", [Vector2.ZERO], "secondary", Vector2(0, 52))
	v.add_child(whole)
	var again = UI.button("Grow new pods", self, "_on_new_harvest", [], "secondary", Vector2(0, 52))
	v.add_child(again)


func _set_card(title: String, bbcode: String, pod = null, highlight: int = -1) -> void:
	card_title.text = title
	card_body.bbcode_text = bbcode
	for ch in pea_row.get_children():
		ch.queue_free()
	pea_row.visible = pod != null
	if pod == null:
		return
	for i in pod.seeds.size():
		var s = pod.seeds[i]
		var b = Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.rect_min_size = Vector2(44, 50)
		var hl = i == highlight
		b.add_stylebox_override("normal", UI.box(Color(1, 1, 1, 0.16 if hl else 0.04), 8, UI.AMBER if hl else Color(0, 0, 0, 0), 2 if hl else 0))
		b.add_stylebox_override("hover", UI.box(Color(1, 1, 1, 0.1), 8))
		b.add_stylebox_override("pressed", UI.box(Color(1, 1, 1, 0.16), 8, UI.AMBER, 2))
		b.connect("pressed", self, "_select_seed", [pod, i])
		var ic = TraitIcon.new().setup("pea", s.shape + "|" + s.colour, 42)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ic.rect_position = Vector2(1, 4)
		b.add_child(ic)
		pea_row.add_child(b)


# Expected seed phenotypes when this plant pollinates itself, e.g. "3/4 round, 1/4 wrinkled".
func _selfing_expectation(key: String) -> String:
	var res = Cross.cross([genes[key]], genotypes[key], genotypes[key])
	var parts = []
	for p in res.phenotypes:
		parts.append("%s %s" % [p.fraction, p.key.to_lower()])
	return "%s × %s → %s" % [genotypes[key], genotypes[key], PoolStringArray(parts).join(", ")]


func _c(text: String, col: Color) -> String:
	return "[color=%s]%s[/color]" % [UI.color_hex(col), text]


func _card_intro() -> void:
	_set_card("How to use the bench",
		"• [b]Drag[/b] to turn the plant, [b]pinch[/b] to zoom.\n" +
		"• [b]Tap a pod[/b] to open it and see the peas.\n" +
		"• [b]Tap a genotype[/b] on the left to change the plant.\n\n" +
		_c("Capital letter = dominant allele. Small letter = recessive allele.", UI.MUTED))


# --- plant ------------------------------------------------------------------------

func _phenotypes() -> Dictionary:
	var out = {}
	for k in Pea.ORDER:
		out[k] = genes[k].phenotype_of(genotypes[k])
	return out


# Seeds in the pods come from self-pollination of this plant, so each seed's genotype is
# drawn at random from the Punnett square of (this plant x itself) for the seed traits.
func _pod_seeds(n_pods: int) -> Array:
	var seed_genes = [genes.seed_shape, genes.seed_colour]
	var g = genotypes.seed_shape + genotypes.seed_colour
	var res = Cross.cross(seed_genes, g, g)
	var out = []
	for i in n_pods:
		var sim = Cross.simulate(res, 6, harvest * 101 + i * 7)
		var seeds = []
		for cell in sim.samples:
			seeds.append({"shape": cell.phenotypes[0], "colour": cell.phenotypes[1],
				"genotype": cell.genotype, "parts": cell.parts,
				"pollen": cell.top_gamete, "egg": cell.side_gamete})
		out.append(seeds)
	return out


func _rebuild_plant() -> void:
	if plant:
		plant.queue_free()
	selected_pod = null
	plant = PeaPlant.new()
	world.add_child(plant)
	plant.translation = Vector3(0.15, 0, 0)
	plant.build(_phenotypes(), _pod_seeds(4))


func _frame_plant(instant: bool = false) -> void:
	var h = 1.25 if genotypes.stem_length != "tt" else 0.42
	if genes.stem_length.phenotype_of(genotypes.stem_length) == "Dwarf":
		h = 0.42
	rig.frame(Vector3(0.15, h * 0.48, 0), 0.75 + h * 1.2, 0.35, -0.2, instant)


# --- interaction -------------------------------------------------------------------

func _on_chip(key: String, geno: String) -> void:
	var was_dwarf = genes.stem_length.phenotype_of(genotypes.stem_length) == "Dwarf"
	genotypes[key] = geno
	for c in rows[key].chips:
		c.pressed = (c.text == geno)
	var g = genes[key]
	var ph = g.phenotype_of(geno)
	rows[key].pheno.text = ph
	rows[key].icon.set_trait(key, ph)
	_rebuild_plant()
	var is_dwarf = genes.stem_length.phenotype_of(genotypes.stem_length) == "Dwarf"
	if key == "stem_length" and is_dwarf != was_dwarf:
		_frame_plant()
	_explain_trait(key)


func _explain_trait(key: String) -> void:
	var g = genes[key]
	var geno = genotypes[key]
	var ph = g.phenotype_of(geno)
	var D = g.alleles[0]
	var r = g.alleles[1]
	var why = ""
	match g.zygosity(geno):
		"homozygous dominant":
			why = "Two %s alleles (homozygous). %s is dominant, so the plant is %s." % [D, D, ph.to_lower()]
		"heterozygous":
			why = "One %s and one %s (heterozygous). %s is dominant and hides %s, so the plant is still %s." % [D, r, D, r, ph.to_lower()]
		_:
			why = "Two %s alleles (homozygous recessive). With no %s to hide it, the recessive trait shows: %s." % [r, D, ph.to_lower()]
	var extra = ""
	if key == "seed_shape" or key == "seed_colour":
		extra = "\n\n" + _c("Seed traits show in the seeds this plant produces. Open a pod: the seeds are its offspring.", UI.AMBER)
	_set_card("%s: %s → %s" % [g.name, geno, ph], why + "\n\n" + _c("Where to look: ", UI.TEAL) + WHERE_TO_LOOK[key] + extra)


func _on_new_harvest() -> void:
	harvest += 1
	_rebuild_plant()
	_frame_plant()
	_set_card("New pods grown",
		"The plant pollinated itself again. Each pea is a new offspring, so the mix of seeds changes by chance.\n\nTap a pod to compare.")


func _on_double_tap(_pos) -> void:
	if plant:
		for pod in plant.pods:
			pod.close()
	selected_pod = null
	_frame_plant()
	_card_intro()


func _on_tap(pos: Vector2) -> void:
	var hit = rig.pick(pos, 2)
	if hit.empty():
		hit = rig.pick(pos, 4)
	if hit.empty():
		return
	match hit.type:
		"pod":
			_select_pod(hit.pod)
		"seed":
			_select_seed(hit.pod, hit.index)
		"plant":
			_show_plant_summary()


func _select_pod(pod) -> void:
	if selected_pod and selected_pod != pod:
		selected_pod.close()
	selected_pod = pod
	pod.open()
	pod.set_seed_highlight(-1)
	var center = pod.global_transform.xform(Vector3(pod.length * 0.5, 0, 0))
	rig.frame(center, 0.62)
	var counts = {}
	for s in pod.seeds:
		counts[s.shape] = counts.get(s.shape, 0) + 1
		counts[s.colour] = counts.get(s.colour, 0) + 1
	var pc = genotypes.pod_colour
	var ps = genotypes.pod_shape
	_set_card("Pod: %s, %s" % [pod.pod_colour, pod.pod_shape],
		"Each pea is an [b]offspring[/b] of this plant pollinated by itself. (Pod colour %s and shape %s belong to the mother plant.)\n" % [pc, ps] +
		_c("In this pod: %d round, %d wrinkled · %d yellow, %d green" % [counts.get("Round", 0), counts.get("Wrinkled", 0), counts.get("Yellow", 0), counts.get("Green", 0)], UI.AMBER) +
		"\n[b]Expected:[/b]\n%s\n%s\n" % [_selfing_expectation("seed_shape"), _selfing_expectation("seed_colour")] +
		_c("6 peas is a small sample, so it rarely matches exactly. Tap a pea.", UI.MUTED), pod)


func _select_seed(pod, index: int) -> void:
	pod.set_seed_highlight(index)
	rig.frame(pod.seed_center_global(index), 0.22)
	var s = pod.seeds[index]
	var gs = genes.seed_shape
	var gc = genes.seed_colour
	var shape_g = s.parts[0]
	var col_g = s.parts[1]
	_set_card("Pea %d of %d: %s, %s" % [index + 1, pod.seeds.size(), s.shape, s.colour],
		"Genotype: [b]%s %s[/b]\n" % [shape_g, col_g] +
		"From the pollen: [color=%s][b]%s[/b][/color]     From the egg cell: [color=%s][b]%s[/b][/color]\n\n" % [
			UI.color_hex(UI.P1), s.get("pollen", "?"), UI.color_hex(UI.P2), s.get("egg", "?")] +
		"• %s: %s\n" % [shape_g, _short_reason(gs, shape_g)] +
		"• %s: %s\n" % [col_g, _short_reason(gc, col_g)] +
		_c("One allele of each gene came from the pollen, one from the egg cell; both from this plant (%s %s)." % [genotypes.seed_shape, genotypes.seed_colour], UI.MUTED), pod, index)


func _short_reason(g, geno: String) -> String:
	var ph = g.phenotype_of(geno).to_lower()
	match g.zygosity(geno):
		"homozygous dominant":
			return "two dominant alleles → %s" % ph
		"heterozygous":
			return "%s hides %s → %s" % [g.alleles[0], g.alleles[1], ph]
		_:
			return "two recessive alleles → %s" % ph


func _show_plant_summary() -> void:
	var ph = _phenotypes()
	_set_card("This plant",
		"%s stem · %s, %s flowers · %s, %s pods\n\n" % [ph.stem_length, ph.flower_colour, ph.flower_position.to_lower(), ph.pod_colour.to_lower(), ph.pod_shape.to_lower()] +
		"Genotype: [b]%s[/b]\n\n" % PoolStringArray([genotypes.seed_shape, genotypes.seed_colour, genotypes.flower_colour, genotypes.pod_shape, genotypes.pod_colour, genotypes.flower_position, genotypes.stem_length]).join(" ") +
		"Tap a pod to look inside.")

