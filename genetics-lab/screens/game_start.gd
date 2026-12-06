# Start of the garden game (ASU's verified flow: optional name, a self-report of
# experience, then an optional pre-quiz worth 50 points, offered once).
# params: step ("choose", "name", "experience", "prequiz")
extends "res://screens/screen_base.gd"

const Keyboard = preload("res://ui/keyboard.gd")

const EXPERIENCE = [
	["None yet", "I am new to genetics."],
	["A little", "I met it at school."],
	["Some", "I studied it in college or university."],
	["A lot", "I use genetics in my studies or work."],
]

var step = "choose"
var box: VBoxContainer
var player_name = ""
var name_label: Label
var experience = ""


func build() -> void:
	add_bg()
	add_top_bar("Garden game")
	var p = UI.panel(28, 20)
	p.rect_position = Vector2(112, 72)
	p.rect_size = Vector2(800, 512)
	ui_root.add_child(p)
	box = UI.vbox(12)
	p.add_child(box)
	step = params.get("step", "choose" if Progress.has_game() else "name")
	_render()


func _clear() -> void:
	for ch in box.get_children():
		ch.queue_free()


func _render() -> void:
	_clear()
	match step:
		"choose":
			_choose()
		"name":
			_name()
		"experience":
			_experience()
		"prequiz":
			_prequiz()


func _heading(kicker: String, title: String, text: String) -> void:
	box.add_child(UI.label(kicker, 13, UI.TEAL, "SemiBold"))
	box.add_child(UI.label(title, 28, UI.IVORY, "SemiBold"))
	if text != "":
		var l = UI.label(text, 17, UI.MUTED, "Regular", true)
		l.rect_min_size = Vector2(740, 0)
		box.add_child(l)


func _choose() -> void:
	var nm = Progress.data.name if Progress.data.name != "" else "Player"
	_heading("WELCOME BACK", "Continue your garden?",
		"A saved game was found for %s (score %d). One game is saved on this device." % [nm, Progress.score()])
	var c = UI.button("Continue as %s" % nm, self, "_continue", [], "primary", Vector2(740, 64))
	box.add_child(c)
	box.add_child(UI.button("Start a new game", self, "_confirm_new", [], "secondary", Vector2(740, 60)))


func _continue() -> void:
	main.go("game_hub")


func _confirm_new() -> void:
	var body = open_modal("Start a new game?", Vector2(620, 300), "")
	var l = UI.label("This deletes the saved game on this device: its score, collection, badges and quiz attempts. This cannot be undone.", 17, UI.IVORY, "Regular", true)
	l.rect_min_size = Vector2(570, 0)
	body.add_child(l)
	body.add_child(UI.spacer(false))
	var h = UI.hbox(10)
	var keep = UI.button("Keep my game", self, "close_modal", [], "secondary", Vector2(0, 56))
	keep.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(keep)
	var del = UI.button("Delete and start again", self, "_start_new", [], "primary", Vector2(0, 56))
	del.add_stylebox_override("normal", UI.box(Color(UI.DANGER.r, UI.DANGER.g, UI.DANGER.b, 0.3), 12, UI.DANGER, 1, 20, 10))
	del.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(del)
	body.add_child(h)


func _start_new() -> void:
	close_modal()
	Progress.delete_game()
	step = "name"
	_render()


func _name() -> void:
	_heading("STEP 1 OF 3", "What should we call you?", "Optional. Your name is only stored on this device, to show on your score summary.")
	var field = UI.panel(16, 8, UI.SURFACE_2)
	name_label = UI.label(player_name if player_name != "" else "Type your name", 24, UI.IVORY if player_name != "" else UI.DIM, "SemiBold")
	field.add_child(name_label)
	box.add_child(field)
	var kb = Keyboard.new()
	kb.text = player_name
	kb.connect("text_changed", self, "_on_name")
	box.add_child(kb)
	var h = UI.hbox(10)
	h.add_child(UI.button("Skip", self, "_next_from_name", [true], "ghost", Vector2(120, 52)))
	h.add_child(UI.spacer())
	h.add_child(UI.button("Next ›", self, "_next_from_name", [false], "primary", Vector2(160, 52)))
	box.add_child(h)


func _on_name(t: String) -> void:
	player_name = t
	name_label.text = t if t != "" else "Type your name"
	name_label.add_color_override("font_color", UI.IVORY if t != "" else UI.DIM)


func _next_from_name(skip: bool) -> void:
	if skip:
		player_name = ""
	step = "experience"
	_render()


func _experience() -> void:
	_heading("STEP 2 OF 3", "How much genetics have you studied?", "There is no wrong answer. It helps you compare your quiz results later.")
	for e in EXPERIENCE:
		var b = UI.button("", self, "_pick_experience", [e[0]], "secondary", Vector2(740, 64))
		var h = UI.hbox(14)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.rect_position = Vector2(18, 8)
		h.rect_size = Vector2(700, 48)
		h.add_child(UI.label(e[0], 20, UI.IVORY, "SemiBold"))
		var d = UI.label(e[1], 16, UI.MUTED)
		d.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(d)
		b.add_child(h)
		box.add_child(b)


func _pick_experience(e: String) -> void:
	experience = e
	Progress.new_game(player_name, experience)
	step = "prequiz"
	_render()


func _prequiz() -> void:
	_heading("STEP 3 OF 3", "Take the pre-quiz?",
		"6 quick questions to see what you already know. You get %d points just for taking it, whatever your answers. You can only take the pre-quiz once." % Progress.PREQUIZ_POINTS)
	box.add_child(UI.spacer(false))
	var h = UI.hbox(10)
	var skip = UI.button("Skip for now", self, "_skip_prequiz", [], "secondary", Vector2(0, 60))
	skip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(skip)
	var take = UI.button("Take the pre-quiz  +%d" % Progress.PREQUIZ_POINTS, self, "_take_prequiz", [], "primary", Vector2(0, 60))
	take.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(take)
	box.add_child(h)


func _skip_prequiz() -> void:
	main.history.clear()
	main.go("game_hub")


func _take_prequiz() -> void:
	main.go("quiz", {"mode": "pre"})
