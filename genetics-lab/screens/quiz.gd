# Pre-quiz and quiz: 6 questions with feedback on every choice.
# params: mode ("pre" | "quiz"), seed, answer (index to pre-select, for screenshots),
#         at (question index to jump to, for screenshots), finished (bool)
extends "res://screens/screen_base.gd"

const Quiz = preload("res://core/quiz/quiz_bank.gd")

var mode = "quiz"
var questions = []
var at = 0
var answers = []
var box: VBoxContainer
var answered = false
var finished = false
var choices_box: VBoxContainer


func build() -> void:
	add_bg()
	mode = params.get("mode", "quiz")
	add_top_bar("Pre-quiz" if mode == "pre" else "Quiz")
	var p = UI.panel(26, 18)
	p.rect_position = Vector2(112, 72)
	p.rect_size = Vector2(800, 516)
	ui_root.add_child(p)
	box = UI.vbox(10)
	p.add_child(box)
	if mode == "pre" and Progress.data.prequiz_done:
		_message("Pre-quiz already taken", "You took the pre-quiz and got %d of %d. It can only be taken once." % [Progress.data.prequiz_score, Progress.QUIZ_QUESTIONS])
		return
	if mode == "quiz" and Progress.quiz_attempts_left() <= 0:
		_message("No attempts left", "You have used all %d quiz attempts. Your best score was %d of %d." % [Progress.QUIZ_ATTEMPTS, Progress.best_quiz(), Progress.QUIZ_QUESTIONS])
		return
	var s = int(params.get("seed", OS.get_unix_time() % 100000 + Progress.data.quiz_attempts.size() * 977 + (31 if mode == "pre" else 0)))
	questions = Quiz.draw(Progress.QUIZ_QUESTIONS, s)
	at = int(params.get("at", 0))
	for _i in at:
		answers.append(-1)
	if params.get("finished", false):
		answers = []
		for q in questions:
			answers.append(q.answer if answers.size() % 3 != 1 else (q.answer + 1) % 4)
		_finish()
		return
	_show()
	if params.has("answer"):
		_answer(int(params.answer))


func _on_back() -> void:
	if not finished and answers.size() > 0:
		var body = open_modal("Leave the %s?" % ("pre-quiz" if mode == "pre" else "quiz"), Vector2(600, 260), "")
		var l = UI.label("Your answers so far will not be saved, and this attempt will not count.", 17, UI.IVORY, "Regular", true)
		l.rect_min_size = Vector2(550, 0)
		body.add_child(l)
		body.add_child(UI.spacer(false))
		var h = UI.hbox(10)
		var stay = UI.button("Keep going", self, "close_modal", [], "primary", Vector2(0, 54))
		stay.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(stay)
		var leave = UI.button("Leave", main, "back", [], "secondary", Vector2(0, 54))
		leave.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(leave)
		body.add_child(h)
		return
	main.back()


func _clear() -> void:
	for ch in box.get_children():
		ch.queue_free()


func _message(title: String, text: String) -> void:
	_clear()
	box.add_child(UI.label(title, 28, UI.IVORY, "SemiBold"))
	var l = UI.label(text, 18, UI.MUTED, "Regular", true)
	l.rect_min_size = Vector2(740, 0)
	box.add_child(l)
	box.add_child(UI.spacer(false))
	box.add_child(UI.button("Back to the garden game", self, "_to_hub", [], "primary", Vector2(0, 58)))


func _to_hub() -> void:
	main.history.clear()
	main.go("game_hub")


func _show() -> void:
	_clear()
	answered = false
	var q = questions[at]
	var head = UI.hbox(10)
	head.add_child(UI.label("QUESTION %d OF %d" % [at + 1, questions.size()], 13, UI.TEAL, "SemiBold"))
	head.add_child(UI.spacer())
	head.add_child(UI.label(Quiz.TYPES.get(q.type, "").to_upper(), 13, UI.AMBER, "SemiBold"))
	box.add_child(head)
	var dots = UI.hbox(6)
	for i in questions.size():
		var d = ColorRect.new()
		d.rect_min_size = Vector2(118, 5)
		d.color = UI.GREEN if i < at else (UI.AMBER if i == at else UI.LINE)
		dots.add_child(d)
	box.add_child(dots)
	var ql = UI.label(q.q, 21, UI.IVORY, "SemiBold", true)
	ql.rect_min_size = Vector2(746, 0)
	box.add_child(ql)
	var list = UI.vbox(8)
	choices_box = list
	for i in q.choices.size():
		var b = UI.button("%s   %s" % [["A", "B", "C", "D"][i], q.choices[i]], self, "_answer", [i], "secondary", Vector2(746, 54))
		b.align = Button.ALIGN_LEFT
		b.add_font_override("font", UI.font(17, "Medium"))
		b.clip_text = true
		list.add_child(b)
	box.add_child(list)


func _answer(i: int) -> void:
	if answered:
		return
	answered = true
	var q = questions[at]
	answers.append(i)
	var list = choices_box
	for k in list.get_child_count():
		var b = list.get_child(k)
		b.disabled = true
		if k == q.answer:
			b.add_stylebox_override("disabled", UI.box(UI.FOREST, 12, UI.GREEN, 2, 12, 8))
			b.add_color_override("font_color_disabled", UI.IVORY)
		elif k == i:
			b.add_stylebox_override("disabled", UI.box(Color(UI.DANGER.r, UI.DANGER.g, UI.DANGER.b, 0.25), 12, UI.DANGER, 2, 12, 8))
			b.add_color_override("font_color_disabled", UI.IVORY)
	var right = i == q.answer
	Sound.play("correct" if right else "wrong")
	var fb = q.why[i]
	if not right:
		fb += "\n[color=%s]Correct answer: %s.[/color] %s" % [UI.color_hex(UI.GREEN), q.choices[q.answer], q.why[q.answer].replace("Correct. ", "")]
	var r = UI.rich(fb, 16)
	r.rect_min_size = Vector2(746, 0)
	box.add_child(r)
	box.add_child(UI.spacer(false))
	var h = UI.hbox()
	h.add_child(UI.spacer())
	var last = at == questions.size() - 1
	h.add_child(UI.button("See my results ›" if last else "Next question ›", self, "_next", [], "primary", Vector2(220, 54)))
	box.add_child(h)


func _next() -> void:
	if at < questions.size() - 1:
		at += 1
		_show()
	else:
		_finish()


func _finish() -> void:
	finished = true
	var correct = 0
	for i in questions.size():
		if answers[i] == questions[i].answer:
			correct += 1
	var before = Progress.score()
	if mode == "pre":
		Progress.set_prequiz(correct)
	else:
		Progress.add_quiz_attempt(correct)
	var gained = Progress.score() - before
	Sound.play("complete")
	_clear()
	box.add_child(UI.label("RESULTS", 13, UI.TEAL, "SemiBold"))
	box.add_child(UI.label("You got %d of %d correct" % [correct, questions.size()], 30, UI.IVORY, "SemiBold"))
	var t = ""
	if mode == "pre":
		t = "Thanks for taking the pre-quiz: +%d points. Come back to the quiz after training and playing to see how much you have learned." % Progress.PREQUIZ_POINTS
	else:
		t = "Points added to your score: %d. Attempts left: %d." % [gained, Progress.quiz_attempts_left()]
	var l = UI.label(t, 17, UI.MUTED, "Regular", true)
	l.rect_min_size = Vector2(746, 0)
	box.add_child(l)
	for i in questions.size():
		var ok = answers[i] == questions[i].answer
		var row = UI.hbox(10)
		var mark = UI.label("Right" if ok else "Wrong", 15, UI.GREEN if ok else UI.DANGER, "SemiBold")
		mark.rect_min_size = Vector2(56, 0)
		row.add_child(mark)
		var ql = UI.label(questions[i].q, 15, UI.IVORY)
		ql.clip_text = true
		ql.rect_min_size = Vector2(680, 0)
		row.add_child(ql)
		box.add_child(row)
	box.add_child(UI.spacer(false))
	box.add_child(UI.button("Back to the garden game", self, "_to_hub", [], "primary", Vector2(0, 58)))
