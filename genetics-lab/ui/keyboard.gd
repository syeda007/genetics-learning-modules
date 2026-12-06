# On-screen keyboard for the kiosk (no physical keyboard on the Pi). Letters, space,
# backspace. Emits text_changed with the full text.
extends VBoxContainer

signal text_changed(text)

const ROWS = ["QWERTYUIOP", "ASDFGHJKL", "ZXCVBNM"]

var text = ""
var max_length = 20
var _shift = true


func _ready() -> void:
	add_constant_override("separation", 6)
	for r in ROWS.size():
		var h = UI.hbox(6)
		h.alignment = BoxContainer.ALIGN_CENTER
		for ch in ROWS[r]:
			var b = UI.button(ch, self, "_key", [ch], "secondary", Vector2(60, 52))
			b.add_font_override("font", UI.font(20, "SemiBold"))
			h.add_child(b)
		if r == 2:
			var bs = UI.button("⌫  Delete", self, "_back", [], "secondary", Vector2(126, 52))
			h.add_child(bs)
		add_child(h)
	var last = UI.hbox(6)
	last.alignment = BoxContainer.ALIGN_CENTER
	last.add_child(UI.button("-", self, "_key", ["-"], "secondary", Vector2(60, 52)))
	last.add_child(UI.button("Space", self, "_key", [" "], "secondary", Vector2(360, 52)))
	last.add_child(UI.button("Clear", self, "_clear", [], "secondary", Vector2(126, 52)))
	add_child(last)


func _key(ch: String) -> void:
	if text.length() >= max_length:
		return
	var c = ch if (_shift or ch == " " or ch == "-") else ch.to_lower()
	text += c
	_shift = ch == " " or ch == "-"
	emit_signal("text_changed", text)


func _back() -> void:
	if text.length() > 0:
		text = text.substr(0, text.length() - 1)
	_shift = text == "" or text.ends_with(" ") or text.ends_with("-")
	emit_signal("text_changed", text)


func _clear() -> void:
	text = ""
	_shift = true
	emit_signal("text_changed", text)
