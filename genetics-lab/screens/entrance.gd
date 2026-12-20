# Opening screen: the lab, with a real pea plant as the hero object, and the main menu.
extends "res://screens/screen_base.gd"

const LabSet = preload("res://scene/lab_set.gd")
const PeaPlant = preload("res://scene/pea_plant.gd")

var rig
var plant


func build() -> void:
	var lab = LabSet.new()
	world.add_child(lab)
	lab.build({"pedestals": [Vector3(0.55, 0, 0)]})

	plant = PeaPlant.new()
	world.add_child(plant)
	plant.translation = Vector3(0.55, 0, 0)
	plant.build({})

	rig = add_orbit_camera()
	rig.min_distance = 0.6
	rig.max_distance = 3.2
	rig.auto_rotate = 0.12
	rig.frame(Vector3(0.2, 0.52, 0), 2.2, 0.3, -0.16, true)
	rig.connect("tapped", self, "_on_tap")

	# Left column: identity + menu
	var col = UI.vbox(14)
	col.rect_position = Vector2(48, 54)
	col.rect_size = Vector2(430, 500)
	ui_root.add_child(col)
	col.add_child(UI.label("PISUM SATIVUM  ·  MENDELIAN GENETICS", 14, UI.TEAL, "SemiBold"))
	var title = UI.label("THE GENETICS\nLABORATORY", 42, UI.IVORY, "SemiBold")
	col.add_child(title)
	var sub = UI.label("Study Mendel's garden pea. Look closely at its traits, cross two plants and watch inheritance happen.", 17, UI.MUTED, "Regular", true)
	sub.rect_min_size = Vector2(400, 0)
	col.add_child(sub)
	col.add_child(UI.spacer(false))

	var menu = UI.vbox(6)
	menu.add_child(_menu_button("1", "Pea plant", "See the 7 traits; change alleles; open pods", "inspector"))
	menu.add_child(_menu_button("2", "Monohybrid cross", "One trait: parents, F1, F2 and probability", "monohybrid"))
	menu.add_child(_menu_button("3", "Dihybrid cross", "Two traits: independent assortment, 9 : 3 : 3 : 1", "dihybrid"))
	menu.add_child(_menu_button("4", "Practice & quiz", "Garden challenges, Punnett problems, quiz", "game_hub"))
	col.add_child(menu)

	var foot = UI.hbox(10)
	foot.rect_position = Vector2(470, 546)
	foot.rect_size = Vector2(540, 44)
	ui_root.add_child(foot)
	foot.add_child(UI.spacer())
	var hint = UI.label("Drag to turn the plant  ·  tap it to inspect", 15, UI.DIM)
	hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(hint)
	foot.add_child(UI.button("Glossary", self, "show_glossary", [""], "ghost", Vector2(110, 44)))
	foot.add_child(UI.button("Settings", self, "_open", ["settings"], "ghost", Vector2(110, 44)))


func _menu_button(num: String, title: String, sub: String, screen: String) -> Button:
	var b = UI.button("", self, "_open", [screen], "secondary", Vector2(410, 58))
	var h = UI.hbox(14)
	h.set_anchors_preset(Control.PRESET_WIDE)
	h.margin_left = 16
	h.margin_right = -16
	b.add_child(h)
	var n = UI.label(num, 26, UI.GREEN, "SemiBold")
	n.rect_min_size = Vector2(26, 0)
	n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(n)
	var v = UI.vbox(0)
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.add_child(UI.label(title, 20, UI.IVORY, "SemiBold"))
	v.add_child(UI.label(sub, 14, UI.MUTED))
	h.add_child(v)
	h.add_child(UI.spacer())
	var arrow = UI.label("›", 30, UI.DIM)
	arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(arrow)
	return b


func _open(screen: String) -> void:
	main.go(screen)


func _on_tap(pos: Vector2) -> void:
	var hit: Dictionary = rig.pick(pos, 4 | 2)
	if not hit.empty():
		main.go("inspector")
