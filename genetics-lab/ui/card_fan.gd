# Card fan: cards spread in a gentle arc, like a hand of playing cards. This is the lab's
# Godot version of a web "card fan carousel" (React + GSAP), rebuilt with Godot tweens so it
# runs on the Raspberry Pi:
#   - cards spring out from one point (e.g. the Punnett square) into their places, one by one
#   - the card under the finger or mouse lifts, and its neighbours lean away
#   - tapping a card emits card_pressed(index)
# The owner builds the cards (any Controls with a fixed rect_size) and passes them in.
extends Control

signal card_pressed(index)

var spacing = 168.0       # px between neighbouring card centres
var max_rot = 7.0         # degrees of tilt of the outermost cards
var max_drop = 16.0       # px the outermost cards sit lower than the middle ones
var fan_center = Vector2.ZERO   # centre of the fan, in this node's coordinates
var cards = []
var lifted = -1
var busy = false          # true while cards are flying in (hover is ignored)
var _leave = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func clear() -> void:
	for c in cards:
		if is_instance_valid(c):
			c.queue_free()
	cards = []
	lifted = -1


# from_global: where the cards fly out from (screen position); Vector2.INF places them at once.
func set_cards(list: Array, from_global: Vector2 = Vector2.INF) -> void:
	clear()
	cards = list
	for i in cards.size():
		var c = cards[i]
		add_child(c)
		c.rect_pivot_offset = c.rect_size * 0.5
		c.mouse_filter = Control.MOUSE_FILTER_STOP
		c.connect("gui_input", self, "_on_card_input", [i])
		c.connect("mouse_entered", self, "_on_enter", [i])
		c.connect("mouse_exited", self, "_on_exit", [i])
	_restack()
	if from_global == Vector2.INF:
		_layout(false)
	else:
		_fly_in(from_global - rect_global_position)


# Where card i sits, given which card (if any) is lifted.
func slot(i: int, hover: int = -1) -> Dictionary:
	var n = cards.size()
	var mid = (n - 1) * 0.5
	var d = 0.0 if n < 2 else (i - mid) / mid      # -1 (left end) .. 1 (right end)
	var pos = fan_center + Vector2((i - mid) * spacing, max_drop * d * d)
	var rot = max_rot * d
	var sc = 1.0 - 0.05 * abs(d)
	if hover >= 0:
		if i == hover:
			pos.y -= 18.0
			sc *= 1.07
			rot *= 0.3
		else:
			var dist = abs(i - hover)
			var side = 1.0 if i > hover else -1.0
			pos.x += side * 26.0 / dist
			rot += side * 2.5 / dist
	return {"pos": pos, "rot": rot, "scale": sc}


# Lift one card (e.g. when its plant is tapped in 3D); -1 lowers all.
func lift(i: int) -> void:
	if busy or i == lifted:
		return
	lifted = i
	_restack()
	_layout(true)


func _tween(c: Control) -> SceneTreeTween:
	if c.has_meta("tw"):
		var old = c.get_meta("tw")
		if old and old.is_valid():
			old.kill()
	var tw = c.create_tween().set_parallel(true)
	c.set_meta("tw", tw)
	return tw


func _layout(animate: bool) -> void:
	for i in cards.size():
		var c = cards[i]
		var s = slot(i, lifted)
		var p = s.pos - c.rect_size * 0.5
		if not animate:
			c.rect_position = p
			c.rect_rotation = s.rot
			c.rect_scale = Vector2.ONE * s.scale
			continue
		var delay = 0.02 * abs(i - (lifted if lifted >= 0 else (cards.size() - 1) * 0.5))
		var tw = _tween(c)
		tw.tween_property(c, "rect_position", p, 0.4).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(c, "rect_rotation", s.rot, 0.4).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(c, "rect_scale", Vector2.ONE * s.scale, 0.4).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _fly_in(origin: Vector2) -> void:
	busy = true
	lifted = -1
	var last = 0.0
	for i in cards.size():
		var c = cards[i]
		var s = slot(i)
		c.rect_position = origin - c.rect_size * 0.5
		c.rect_scale = Vector2.ONE * 0.3
		c.rect_rotation = -25.0
		c.modulate.a = 0.0
		var d = 0.1 + i * 0.12
		var tw = _tween(c)
		tw.tween_property(c, "rect_position", s.pos - c.rect_size * 0.5, 0.8).set_delay(d).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(c, "rect_scale", Vector2.ONE * s.scale, 0.8).set_delay(d).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(c, "rect_rotation", s.rot, 1.1).set_delay(d).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(c, "modulate:a", 1.0, 0.25).set_delay(d)
		last = d + 1.1
	var t = create_tween()
	t.tween_interval(last)
	t.tween_callback(self, "_settled")


func _settled() -> void:
	busy = false


# Middle cards on top, the lifted card above everything.
func _restack() -> void:
	var order = range(cards.size())
	order.sort_custom(self, "_further_first")
	for i in order:
		cards[i].raise()
	if lifted >= 0 and lifted < cards.size():
		cards[lifted].raise()


func _further_first(a: int, b: int) -> bool:
	var mid = (cards.size() - 1) * 0.5
	return abs(a - mid) > abs(b - mid)


func _on_card_input(event: InputEvent, i: int) -> void:
	if event is InputEventMouseButton and event.button_index == BUTTON_LEFT and not event.pressed:
		if not busy:
			lift(i)
		emit_signal("card_pressed", i)


func _on_enter(i: int) -> void:
	_leave = 0.0
	lift(i)


func _on_exit(_i: int) -> void:
	# lower the card only if the pointer has not moved straight onto another card
	_leave = 0.06
	set_process(true)


func _process(delta: float) -> void:
	if _leave <= 0.0:
		set_process(false)
		return
	_leave -= delta
	if _leave <= 0.0:
		lift(-1)
