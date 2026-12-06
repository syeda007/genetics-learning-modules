# Lessons: short, plain-language explanations with an interactive visual each.
extends "res://screens/screen_base.gd"

const Lessons = preload("res://content/lessons.gd")
const LessonVisual = preload("res://ui/lesson_visual.gd")

var index = 0
var nav = []
var panel_box: VBoxContainer
var deeper_on = false


func build() -> void:
	var bg = ColorRect.new()
	bg.color = UI.BG
	bg.set_anchors_and_margins_preset(Control.PRESET_WIDE)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.add_child(bg)
	add_top_bar("Learn the basics")
	var nv = UI.vbox(4)
	nv.rect_position = Vector2(12, 68)
	nv.rect_size = Vector2(236, 522)
	ui_root.add_child(nv)
	for i in Lessons.LESSONS.size():
		var b = UI.button("%d  %s" % [i + 1, Lessons.LESSONS[i].title], self, "_open", [i], "chip", Vector2(236, 48))
		b.align = Button.ALIGN_LEFT
		b.add_font_override("font", UI.font(16, "Medium"))
		b.clip_text = true
		nv.add_child(b)
		nav.append(b)
	var p = UI.panel(20, 14)
	p.rect_position = Vector2(260, 68)
	p.rect_size = Vector2(752, 522)
	ui_root.add_child(p)
	panel_box = UI.vbox(8)
	p.add_child(panel_box)
	_open(int(params.get("lesson", 0)))
	if params.has("deeper"):
		_toggle_deeper()


func _open(i: int) -> void:
	index = i
	deeper_on = false
	for k in nav.size():
		nav[k].pressed = (k == i)
	_render()


func _render() -> void:
	for ch in panel_box.get_children():
		ch.queue_free()
	var L = Lessons.LESSONS[index]
	var src = {"ASU": "From the ASU reference", "PDF": "Mendel's experiments", "ext": "Lab extension"}
	panel_box.add_child(UI.label("LESSON %d OF %d  ·  %s" % [index + 1, Lessons.LESSONS.size(), src.get(L.source, "").to_upper()], 13, UI.TEAL, "SemiBold"))
	panel_box.add_child(UI.label(L.title, 26, UI.IVORY, "SemiBold"))
	if L.body != "":
		var body = UI.rich(L.body, 16)
		body.rect_min_size = Vector2(708, 0)
		panel_box.add_child(body)
	var area = Control.new()
	area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	area.rect_min_size = Vector2(708, 120)
	area.mouse_filter = Control.MOUSE_FILTER_PASS
	panel_box.add_child(area)
	if deeper_on and L.deeper != "":
		var dp = UI.panel(16, 12, Color(UI.AMBER.r, UI.AMBER.g, UI.AMBER.b, 0.08))
		dp.rect_size = Vector2(708, 0)
		area.add_child(dp)
		var dv = UI.vbox(6)
		dp.add_child(dv)
		dv.add_child(UI.label("Go deeper", 17, UI.AMBER, "SemiBold"))
		var dt = UI.rich(L.deeper, 16)
		dt.rect_min_size = Vector2(672, 0)
		dv.add_child(dt)
	else:
		var vis = LessonVisual.new()
		area.add_child(vis)
		vis.setup(L.visual, Vector2(708, 250))
	var bar = UI.hbox(10)
	if L.deeper != "":
		var d = UI.button("Back to picture" if deeper_on else "Go deeper", self, "_toggle_deeper", [], "secondary", Vector2(170, 54))
		bar.add_child(d)
	if L.has("try"):
		var t = UI.button(L["try"].label + "  ›", self, "_try", [], "secondary", Vector2(0, 54))
		bar.add_child(t)
	bar.add_child(UI.spacer())
	if index < Lessons.LESSONS.size() - 1:
		bar.add_child(UI.button("Next lesson  ›", self, "_open", [index + 1], "primary", Vector2(170, 54)))
	panel_box.add_child(bar)


func _toggle_deeper() -> void:
	deeper_on = not deeper_on
	_render()


func _try() -> void:
	var t = Lessons.LESSONS[index]["try"]
	main.go(t.screen, t.params)
