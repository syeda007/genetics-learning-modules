# Base class for screens: a 3D world, a UI layer, a top bar and the glossary overlay.
extends Node

const Glossary = preload("res://content/glossary.gd")
const TouchSurface = preload("res://scene/touch_surface.gd")
const OrbitCamera = preload("res://scene/orbit_camera.gd")

var main
var params = {}
var world: Spatial
var ui_layer: CanvasLayer
var ui_root: Control
var top_bar: HBoxContainer
var title_label: Label
var _glossary_layer: Control


func _ready() -> void:
	world = Spatial.new()
	world.name = "World"
	add_child(world)
	ui_layer = CanvasLayer.new()
	ui_layer.layer = 10
	add_child(ui_layer)
	ui_root = Control.new()
	ui_root.theme = UI.theme
	ui_root.set_anchors_preset(Control.PRESET_WIDE)
	ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(ui_root)
	build()
	call_deferred("_animate_in")


# Panels fade and grow in one after another when a screen opens. (Only modulate and scale
# are animated: moving a panel's position would change its size in Godot 3.)
func _animate_in() -> void:
	var k = 0
	for c in ui_root.get_children():
		if not (c is PanelContainer) or not c.visible:
			continue
		c.rect_pivot_offset = c.rect_size * 0.5
		c.rect_scale = Vector2.ONE * 0.96
		c.modulate.a = 0.0
		var tw = c.create_tween().set_parallel(true)
		tw.tween_property(c, "rect_scale", Vector2.ONE, 0.35).set_delay(0.05 * k).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(c, "modulate:a", 1.0, 0.3).set_delay(0.05 * k)
		k += 1


func build() -> void:
	pass


# Adds a touch surface (behind all UI) bound to a new orbit camera; returns the camera rig.
func add_orbit_camera() -> Spatial:
	var rig = OrbitCamera.new()
	world.add_child(rig)
	var surface = TouchSurface.new()
	surface.camera_rig = rig
	ui_root.add_child(surface)
	ui_root.move_child(surface, 0)
	return rig


func add_top_bar(title: String, show_back: bool = true) -> HBoxContainer:
	top_bar = UI.hbox(8)
	top_bar.rect_position = Vector2(12, 8)
	top_bar.rect_size = Vector2(1000, 52)
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if show_back:
		var back = UI.button("‹  Back", self, "_on_back", [], "secondary", Vector2(112, 52))
		top_bar.add_child(back)
	title_label = UI.label(title, 22, UI.IVORY, "SemiBold")
	title_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top_bar.add_child(title_label)
	top_bar.add_child(UI.spacer())
	var gl = UI.button("Glossary", self, "show_glossary", [""], "secondary", Vector2(120, 52))
	top_bar.add_child(gl)
	if show_back:
		var home = UI.button("Home", self, "_on_home", [], "secondary", Vector2(96, 52))
		top_bar.add_child(home)
	ui_root.add_child(top_bar)
	return top_bar


func set_title(t: String) -> void:
	if title_label:
		title_label.text = t


func _on_back() -> void:
	main.back()


func _on_home() -> void:
	main.home()


# --- glossary overlay ------------------------------------------------------------

func show_glossary(focus_term: String = "") -> void:
	if _glossary_layer:
		_glossary_layer.queue_free()
	_glossary_layer = Control.new()
	_glossary_layer.set_anchors_preset(Control.PRESET_WIDE)
	_glossary_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	ui_root.add_child(_glossary_layer)
	var dim = ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_WIDE)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_glossary_layer.add_child(dim)

	var p = UI.panel(22, 16, UI.SURFACE_2)
	p.rect_position = Vector2(112, 30)
	p.rect_size = Vector2(800, 540)
	_glossary_layer.add_child(p)
	var v = UI.vbox(10)
	p.add_child(v)
	var head = UI.hbox()
	head.add_child(UI.label("Glossary", 26, UI.IVORY, "SemiBold"))
	head.add_child(UI.spacer())
	head.add_child(UI.button("Close", self, "hide_glossary", [], "primary", Vector2(110, 52)))
	v.add_child(head)
	v.add_child(UI.label("Plain-language meanings of the words used in this lab.", 16, UI.MUTED))

	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.scroll_horizontal_enabled = false
	scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	v.add_child(scroll)
	var list = UI.vbox(12)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.mouse_filter = Control.MOUSE_FILTER_PASS
	scroll.add_child(list)
	var focus_node: Control = null
	for entry in Glossary.TERMS:
		var row = UI.vbox(2)
		row.mouse_filter = Control.MOUSE_FILTER_PASS
		var is_focus: bool = focus_term != "" and entry[0].to_lower() == focus_term.to_lower()
		row.add_child(UI.label(entry[0], 20, UI.GREEN if not is_focus else UI.AMBER, "SemiBold"))
		var d = UI.label(entry[1], 17, UI.IVORY, "Regular", true)
		d.rect_min_size = Vector2(720, 0)
		row.add_child(d)
		if entry.size() > 2:
			var ex = UI.label("Example: " + entry[2], 16, UI.MUTED, "Italic", true)
			ex.rect_min_size = Vector2(720, 0)
			row.add_child(ex)
		list.add_child(row)
		if is_focus:
			focus_node = row
	if focus_node:
		yield(get_tree(), "idle_frame")
		yield(get_tree(), "idle_frame")
		scroll.scroll_vertical = int(focus_node.rect_position.y)


func hide_glossary() -> void:
	if _glossary_layer:
		_glossary_layer.queue_free()
		_glossary_layer = null


# --- helpers shared by the 2D screens ------------------------------------------------

func add_bg() -> Control:
	var bg = load("res://ui/gradient_bg.gd").new()
	ui_root.add_child(bg)
	ui_root.move_child(bg, 0)
	return bg


var _modal: Control
var _toast: Control
var toast_center_x = 512.0
var toast_y = 520.0


# A dimmed full-screen dialog. Returns the content VBox (below the title row).
func open_modal(title: String, size: Vector2 = Vector2(760, 520), close_text: String = "Close") -> VBoxContainer:
	close_modal()
	_modal = Control.new()
	_modal.set_anchors_preset(Control.PRESET_WIDE)
	_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	ui_root.add_child(_modal)
	var dim = ColorRect.new()
	dim.color = Color(0, 0, 0, 0.62)
	dim.set_anchors_preset(Control.PRESET_WIDE)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_modal.add_child(dim)
	var p = UI.panel(22, 16, UI.SURFACE_2)
	p.rect_position = (Vector2(1024, 600) - size) * 0.5
	p.rect_size = size
	_modal.add_child(p)
	var v = UI.vbox(10)
	p.add_child(v)
	var h = UI.hbox()
	var t = UI.label(title, 24, UI.IVORY, "SemiBold")
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.clip_text = true
	h.add_child(t)
	if close_text != "":
		h.add_child(UI.button(close_text, self, "close_modal", [], "primary", Vector2(110, 52)))
	v.add_child(h)
	var body = UI.vbox(10)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(body)
	return body


func close_modal() -> void:
	if _modal:
		_modal.queue_free()
		_modal = null


func modal_open() -> bool:
	return _modal != null


# Scrollable list container for long modal content.
func scroll_box(parent: Control) -> VBoxContainer:
	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.scroll_horizontal_enabled = false
	scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	parent.add_child(scroll)
	var list = UI.vbox(10)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.mouse_filter = Control.MOUSE_FILTER_PASS
	scroll.add_child(list)
	return list


# A short message that appears at the bottom of the screen and fades out.
func toast(text: String, col: Color = UI.GREEN, seconds: float = 2.6) -> void:
	if _toast:
		_toast.queue_free()
	var p = UI.panel(20, 10, UI.SURFACE_3)
	p.add_stylebox_override("panel", UI.box(UI.SURFACE_3, 14, col, 2, 20, 10))
	var l = UI.label(text, 18, UI.IVORY, "SemiBold")
	p.add_child(l)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.add_child(p)
	_toast = p
	yield(get_tree(), "idle_frame")
	if not is_instance_valid(p):
		return
	p.rect_size = p.get_combined_minimum_size()
	p.rect_position = Vector2(toast_center_x - p.rect_size.x * 0.5, toast_y)
	var tw = create_tween()
	tw.tween_interval(seconds)
	tw.tween_property(p, "modulate:a", 0.0, 0.4)
	tw.tween_callback(p, "queue_free")
