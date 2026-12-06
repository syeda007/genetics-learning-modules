# Score summary: total, breakdown, badges, collection and quiz attempts.
# (ASU offers a printable worksheet; this kiosk has no printer, so it is not included.)
extends "res://screens/screen_base.gd"

const GG = preload("res://core/garden/garden_genes.gd")
const Challenges = preload("res://core/garden/challenges.gd")
const TraitIcon = preload("res://ui/trait_icon.gd")


func build() -> void:
	add_bg()
	var nm = Progress.data.name
	add_top_bar("Score summary" + ((" · " + nm) if nm != "" else ""))

	# left: totals and breakdown
	var lp = UI.panel(20, 14)
	lp.rect_position = Vector2(12, 68)
	lp.rect_size = Vector2(420, 522)
	ui_root.add_child(lp)
	var lv = UI.vbox(8)
	lp.add_child(lv)
	lv.add_child(UI.label("TOTAL SCORE", 13, UI.TEAL, "SemiBold"))
	var h = UI.hbox(10)
	h.add_child(UI.label(str(Progress.score()), 48, UI.AMBER, "SemiBold"))
	var of = UI.label("of %d possible" % Progress.max_score(), 17, UI.MUTED)
	of.size_flags_vertical = Control.SIZE_SHRINK_END
	h.add_child(of)
	lv.add_child(h)
	for part in Progress.score_parts():
		var row = UI.hbox(8)
		var l = UI.label(part.label, 16, UI.IVORY)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		row.add_child(UI.label("%d / %d" % [part.points, part.max], 16, UI.IVORY, "SemiBold"))
		lv.add_child(row)
		lv.add_child(_bar(float(part.points) / max(part.max, 1)))
	lv.add_child(UI.spacer(false))
	var exp_text = Progress.data.experience if Progress.data.experience != "" else "not given"
	var q = "Experience: %s.   Pre-quiz: %s." % [exp_text, ("%d / %d" % [Progress.data.prequiz_score, Progress.QUIZ_QUESTIONS]) if Progress.data.prequiz_done else "not taken"]
	var att = []
	for a in Progress.data.quiz_attempts:
		att.append(str(a))
	q += "\nQuiz attempts: %s" % (PoolStringArray(att).join(", ") + " (out of %d each)" % Progress.QUIZ_QUESTIONS if att.size() > 0 else "none yet")
	var ql = UI.label(q, 15, UI.MUTED, "Regular", true)
	ql.rect_min_size = Vector2(380, 0)
	lv.add_child(ql)
	var note = UI.label("Scoring follows the ASU Garden Gene Genius structure; this lab's own challenges set the maximum.", 12, UI.DIM, "Italic", true)
	note.rect_min_size = Vector2(380, 0)
	lv.add_child(note)

	# right: badges and collection
	var rp = UI.panel(20, 14)
	rp.rect_position = Vector2(444, 68)
	rp.rect_size = Vector2(568, 522)
	ui_root.add_child(rp)
	var rv = UI.vbox(8)
	rp.add_child(rv)
	rv.add_child(UI.label("BADGES", 13, UI.TEAL, "SemiBold"))
	var bh = UI.hbox(8)
	for c in GG.CATEGORIES:
		var earned = Progress.data.badges.has(c)
		var p = UI.panel(10, 8, Color(UI.AMBER.r, UI.AMBER.g, UI.AMBER.b, 0.14) if earned else UI.SURFACE_2)
		p.add_stylebox_override("panel", UI.box(Color(UI.AMBER.r, UI.AMBER.g, UI.AMBER.b, 0.14) if earned else UI.SURFACE_2, 12, UI.AMBER if earned else UI.LINE, 2 if earned else 1, 10, 8))
		p.rect_min_size = Vector2(126, 74)
		var v = UI.vbox(2)
		var nl = UI.label(GG.CATEGORY_INFO[c].name, 13, UI.IVORY if earned else UI.MUTED, "SemiBold", true)
		nl.rect_min_size = Vector2(106, 0)
		v.add_child(nl)
		v.add_child(UI.label("Earned +%d" % Progress.BADGE_POINTS if earned else "%d / %d challenges" % [Progress.solved_in(c), Challenges.count_in(c)], 12, UI.AMBER if earned else UI.DIM))
		p.add_child(v)
		bh.add_child(p)
	rv.add_child(bh)
	rv.add_child(UI.label("COLLECTION  ·  %d of %d varieties" % [Progress.data.collection.size(), GG.all_varieties().size()], 13, UI.TEAL, "SemiBold"))
	var grid = GridContainer.new()
	grid.columns = 5
	grid.add_constant_override("hseparation", 8)
	grid.add_constant_override("vseparation", 8)
	rv.add_child(grid)
	for k in GG.all_varieties():
		var have = Progress.data.collection.has(k)
		var parts = GG.split_key(k)
		var g = GG.gene(parts[0])
		var cell = UI.panel(6, 4, UI.SURFACE_2 if have else UI.BG)
		cell.rect_min_size = Vector2(98, 92)
		var cv = UI.vbox(0)
		cv.alignment = BoxContainer.ALIGN_CENTER
		if have:
			var ic = TraitIcon.new().setup(parts[0], g.phenotype_of(parts[1]), 44)
			ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			cv.add_child(ic)
			var gl = UI.label(parts[1], 16, UI.IVORY, "SemiBold")
			gl.align = Label.ALIGN_CENTER
			cv.add_child(gl)
			var pl = UI.label(g.phenotype_of(parts[1]).replace(" grains", "").replace(" (dies)", ""), 11, UI.MUTED)
			pl.align = Label.ALIGN_CENTER
			pl.clip_text = true
			cv.add_child(pl)
		else:
			var ql2 = UI.label("?", 30, UI.DIM, "SemiBold")
			ql2.align = Label.ALIGN_CENTER
			cv.add_child(ql2)
			var cl = UI.label(GG.CATEGORY_INFO[GG.category_of_gene(parts[0])].name.split(" ")[0], 11, UI.DIM)
			cl.align = Label.ALIGN_CENTER
			cv.add_child(cl)
		cell.add_child(cv)
		grid.add_child(cell)


func _bar(frac: float) -> Control:
	var bg = ColorRect.new()
	bg.color = UI.SURFACE_3
	bg.rect_min_size = Vector2(380, 6)
	var fg = ColorRect.new()
	fg.color = UI.GREEN
	fg.rect_size = Vector2(380 * clamp(frac, 0, 1), 6)
	bg.add_child(fg)
	return bg
