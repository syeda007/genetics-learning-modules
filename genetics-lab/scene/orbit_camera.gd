# Touch orbit camera. Input comes from a full-screen TouchSurface control placed behind
# the UI panels, so touches on buttons never rotate the scene.
#   1 finger drag : orbit      2 fingers : pinch zoom      tap : pick      double tap : reset
# Mouse (development): drag = orbit, wheel = zoom (mouse is emulated as touch).
extends Spatial

signal tapped(screen_pos)
signal double_tapped(screen_pos)
signal interacted

var camera: Camera
var target = Vector3(0, 0.6, 0)
var yaw = 0.4
var pitch = -0.12
var distance = 2.2
var min_distance = 0.12
var max_distance = 4.0
var min_pitch = -1.1
var max_pitch = 0.35
var auto_rotate = 0.0          # radians/sec while idle
var smooth = 10.0

var _t_target = target
var _t_yaw = yaw
var _t_pitch = pitch
var _t_distance = distance
var _touches = {}
var _press = {}
var _last_tap_time = 0
var _last_tap_pos = Vector2.ZERO
var _pinch_start = 0.0
var _pinch_dist0 = 0.0
var _idle = 0.0


func _ready() -> void:
	camera = Camera.new()
	camera.fov = 40
	camera.near = 0.02
	camera.far = 40.0
	add_child(camera)
	camera.current = true
	_apply(true)


func frame(p_target: Vector3, p_distance: float, p_yaw = null, p_pitch = null, instant: bool = false) -> void:
	_t_target = p_target
	_t_distance = clamp(p_distance, min_distance, max_distance)
	if p_yaw != null:
		_t_yaw = p_yaw
	if p_pitch != null:
		_t_pitch = clamp(p_pitch, min_pitch, max_pitch)
	if instant:
		target = _t_target
		distance = _t_distance
		yaw = _t_yaw
		pitch = _t_pitch
		_apply(true)


func _process(delta: float) -> void:
	_idle += delta
	if auto_rotate != 0.0 and _touches.empty() and _idle > 2.5:
		_t_yaw += auto_rotate * delta
	var k = 1.0 - exp(-smooth * delta)
	target = target.linear_interpolate(_t_target, k)
	yaw = lerp(yaw, _t_yaw, k)
	pitch = lerp(pitch, _t_pitch, k)
	distance = lerp(distance, _t_distance, k)
	_apply(false)


func _apply(_instant: bool) -> void:
	if camera == null:
		return
	var dir = Vector3(cos(pitch) * sin(yaw), -sin(pitch), cos(pitch) * cos(yaw))
	var pos = target + dir * distance
	camera.look_at_from_position(pos, target, Vector3.UP)


# Godot 3 only routes the release of touch index 0 to the GUI, so releases of other
# fingers (end of a pinch) are caught here. Handling a release twice is harmless.
func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and not event.pressed and _touches.has(event.index):
		handle_input(event)


# Called by TouchSurface._gui_input
func handle_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_touches[event.index] = event.position
			_press[event.index] = [event.position, OS.get_ticks_msec()]
			if _touches.size() == 2:
				_pinch_dist0 = _pinch_distance()
				_pinch_start = _t_distance
		else:
			if _press.has(event.index) and _touches.size() == 1:
				var p: Array = _press[event.index]
				var moved: float = (event.position - p[0]).length()
				var dt: int = OS.get_ticks_msec() - p[1]
				if moved < 14.0 and dt < 400:
					_on_tap(event.position)
			_touches.erase(event.index)
			_press.erase(event.index)
	elif event is InputEventScreenDrag:
		_touches[event.index] = event.position
		_idle = 0.0
		if _touches.size() == 1:
			if _press.has(event.index) and (event.position - _press[event.index][0]).length() < 8.0:
				return
			_t_yaw -= event.relative.x * 0.008
			_t_pitch = clamp(_t_pitch - event.relative.y * 0.006, min_pitch, max_pitch)
			emit_signal("interacted")
		elif _touches.size() == 2 and _pinch_dist0 > 1.0:
			var dnow = _pinch_distance()
			_t_distance = clamp(_pinch_start * _pinch_dist0 / max(dnow, 1.0), min_distance, max_distance)
			emit_signal("interacted")
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == BUTTON_WHEEL_UP:
			_t_distance = clamp(_t_distance * 0.9, min_distance, max_distance)
			_idle = 0.0
		elif event.button_index == BUTTON_WHEEL_DOWN:
			_t_distance = clamp(_t_distance * 1.1, min_distance, max_distance)
			_idle = 0.0


func _pinch_distance() -> float:
	var pts = _touches.values()
	if pts.size() < 2:
		return 0.0
	return (pts[0] - pts[1]).length()


func _on_tap(pos: Vector2) -> void:
	_idle = 0.0
	var now = OS.get_ticks_msec()
	if now - _last_tap_time < 320 and (pos - _last_tap_pos).length() < 40.0:
		_last_tap_time = 0
		emit_signal("double_tapped", pos)
		return
	_last_tap_time = now
	_last_tap_pos = pos
	emit_signal("tapped", pos)


# Ray-pick the closest Area on the given collision layer mask.
func pick(screen_pos: Vector2, mask: int) -> Dictionary:
	var from = camera.project_ray_origin(screen_pos)
	var to = from + camera.project_ray_normal(screen_pos) * 30.0
	var space = get_world().direct_space_state
	var hit = space.intersect_ray(from, to, [], mask, false, true)
	if hit.empty():
		return {}
	var col = hit.collider
	if col and col.has_meta("pick"):
		return col.get_meta("pick")
	return {}
