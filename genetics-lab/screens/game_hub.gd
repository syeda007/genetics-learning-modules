# Game hub: training (Punnett squares, training garden), the garden game with category
# choice (one or several, as in ASU), the quiz and the score summary.
# params: cats (preselected categories)
extends "res://screens/screen_base.gd"

const GG = preload("res://core/garden/garden_genes.gd")
const Challenges = preload("res://core/garden/challenges.gd")

var chosen = []
var cat_buttons = {}
var play_btn: Button


func build() -> void:
	add_bg()
	if not Progress.has_game():
		Progress.new_game("", "")
	var nm = Progress.data.name
	add_top_bar("Practice & quiz" + ((" · " + nm) if nm != "" else ""))
	chosen = params.get("cats", [])

	# score strip
	var strip = UI.panel(18, 10)
	strip.rect_position = Vector2(12, 68)
	strip.rect_size = Vector2(1000, 60)
	ui_root.add_child(strip)
	var sh = UI.hbox(14)
	strip.add_child(sh)
	var sc = UI.label("Score  %d" % Progress.score(), 24, UI.AMBER, "SemiBold")
	sc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sh.add_child(sc)
	var nb = Progress.data.badges.size()
	var mx = UI.label("of %d possible   ·   %d badge%s   ·   %d / %d varieties collected" % [
		Progress.max_score(), nb, "" if nb == 1 else "s", Progress.data.collection.size(), GG.all_varieties().size()], 16, UI.MUTED)
	mx.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sh.add_child(mx)
	sh.add_child(UI.spacer())
	sh.add_child(UI.button("Score summary", main, "go", ["score"], "secondary", Vector2(170, 44)))

	# three columns
	_training_card(Vector2(12, 140), Vector2(300, 450))
	_game_card(Vector2(324, 140), Vector2(390, 450))
	_quiz_card(Vector2(726, 140), Vector2(286, 450))


func _on_back() -> void:
	main.home()


func _card(pos: Vector2, size: Vector2, kicker: String, title: String, text: String) -> VBoxContainer:
	var p = UI.panel(18, 14)
	p.rect_position = pos
	p.rect_size = size
	ui_root.add_child(p)
	var v = UI.vbox(10)
	p.add_child(v)
	v.add_child(UI.label(kicker, 13, UI.TEAL, "SemiBold"))
	v.add_child(UI.label(title, 22, UI.IVORY, "SemiBold"))
	var l = UI.label(text, 15, UI.MUTED, "Regular", true)
	l.rect_min_size = Vector2(size.x - 36, 0)
	v.add_child(l)
	return v


func _training_card(pos: Vector2, size: Vector2) -> void:
	var v = _card(pos, size, "1 · PRACTISE", "Training", "Practise without points. Start with Punnett squares, then try each kind of inheritance in the training garden.")
	v.add_child(UI.button("Punnett square training", main, "go", ["punnett_training"], "secondary", Vector2(0, 60)))
	v.add_child(UI.button("Training garden", main, "go", ["garden", {"mode": "training"}], "secondary", Vector2(0, 60)))
	v.add_child(UI.label("AFTER THIS YOU CAN", 12, UI.TEAL, "SemiBold"))
	var lo = UI.rich("• predict 3:1, 1:2:1, 1:1 and 9:3:3:1\n• tell complete, incomplete and co-dominance apart\n• explain why a lethal allele gives 2:1\n• spot a new mutation in the offspring", 14, UI.MUTED)
	lo.rect_min_size = Vector2(size.x - 36, 0)
	v.add_child(lo)


func _game_card(pos: Vector2, size: Vector2) -> void:
	var v = _card(pos, size, "2 · PLAY", "Garden game", "Pick one or more categories. Breed your starter plants to solve challenges (+%d) and collect varieties (+%d). Finish a category: badge (+%d)." % [
		Progress.CHALLENGE_POINTS, Progress.VARIETY_POINTS, Progress.BADGE_POINTS])
	for c in GG.CATEGORIES:
		var b = UI.button("", self, "_toggle_cat", [c], "chip", Vector2(0, 48))
		b.pressed = chosen.has(c)
		var h = UI.hbox(8)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.rect_position = Vector2(12, 4)
		h.rect_size = Vector2(size.x - 60, 40)
		var badge = Progress.data.badges.has(c)
		var name_l = UI.label(GG.CATEGORY_INFO[c].name, 16, UI.IVORY, "SemiBold")
		name_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(name_l)
		h.add_child(UI.spacer())
		var prog = UI.label(("Badge  " if badge else "") + "%d/%d" % [Progress.solved_in(c), Challenges.count_in(c)], 15, UI.AMBER if badge else UI.MUTED, "SemiBold")
		prog.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(prog)
		b.add_child(h)
		v.add_child(b)
		cat_buttons[c] = b
	v.add_child(UI.spacer(false))
	play_btn = UI.button("", self, "_play", [], "primary", Vector2(0, 54))
	v.add_child(play_btn)
	_update_play()


func _toggle_cat(c: String) -> void:
	if chosen.has(c):
		chosen.erase(c)
	else:
		chosen.append(c)
	_update_play()


func _update_play() -> void:
	for c in cat_buttons:
		cat_buttons[c].pressed = chosen.has(c)
	play_btn.disabled = chosen.empty()
	play_btn.text = "Choose at least one category" if chosen.empty() else "Play %d categor%s  ›" % [chosen.size(), "y" if chosen.size() == 1 else "ies"]


func _play() -> void:
	if chosen.empty():
		return
	var ordered = []
	for c in GG.CATEGORIES:
		if chosen.has(c):
			ordered.append(c)
	Progress.play_categories(ordered)
	main.go("garden", {"mode": "game", "cats": ordered})


func _quiz_card(pos: Vector2, size: Vector2) -> void:
	var left = Progress.quiz_attempts_left()
	var v = _card(pos, size, "3 · TEST YOURSELF", "Quiz", "%d questions, %d points for each right answer. Every attempt adds to your score. Attempts left: %d of %d." % [
		Progress.QUIZ_QUESTIONS, Progress.QUIZ_POINTS, left, Progress.QUIZ_ATTEMPTS])
	if Progress.data.quiz_attempts.size() > 0:
		v.add_child(UI.label("Best so far: %d / %d" % [Progress.best_quiz(), Progress.QUIZ_QUESTIONS], 17, UI.GREEN, "SemiBold"))
		v.add_child(UI.label("Quiz points so far: %d" % (Progress.quiz_total() * Progress.QUIZ_POINTS), 15, UI.MUTED))
	var q = UI.button("Take the quiz" if left > 0 else "No attempts left", main, "go", ["quiz", {"mode": "quiz"}], "primary", Vector2(0, 58))
	q.disabled = left <= 0
	v.add_child(q)
	if not Progress.data.prequiz_done:
		v.add_child(UI.button("Pre-quiz  +%d" % Progress.PREQUIZ_POINTS, main, "go", ["quiz", {"mode": "pre"}], "secondary", Vector2(0, 54)))
	else:
		v.add_child(UI.label("Pre-quiz taken: %d / %d correct" % [Progress.data.prequiz_score, Progress.QUIZ_QUESTIONS], 15, UI.MUTED))
	v.add_child(UI.spacer(false))
	v.add_child(UI.button("New game or player", main, "go", ["game_start", {"step": "choose"}], "ghost", Vector2(0, 48)))
