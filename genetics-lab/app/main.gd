# Root of the application: screen router (one screen loaded at a time to save memory),
# fade transitions, back stack, performance overlay and a screenshot harness.
#
# Command-line options (after "--"):
#   --screen=<name>    open a screen directly (see SCREENS)
#   --params=<json>    parameters for that screen
#   --shot=<path.png>  save a screenshot after --frames frames, then quit
#   --frames=<n>       frames to wait before the screenshot (default 45)
#   --perf             show the performance overlay and log to user://perf_log.csv
#   --calls=<json>     [[method, args...], ...] called on the current screen, one every
#                      4 frames from frame 10 (to test button flows without touching)
extends Node

const SCREENS = {
	"entrance": "res://screens/entrance.gd",
	"inspector": "res://screens/inspector.gd",
	"cross_bench": "res://screens/cross_bench.gd",
	"monohybrid": "res://screens/monohybrid.gd",
	"dihybrid": "res://screens/dihybrid.gd",
	"garden": "res://screens/garden.gd",
	"punnett_training": "res://screens/punnett_training.gd",
	"game_start": "res://screens/game_start.gd",
	"game_hub": "res://screens/game_hub.gd",
	"quiz": "res://screens/quiz.gd",
	"score": "res://screens/score.gd",
	"settings": "res://screens/settings.gd",
}

var current: Node = null
var current_name = ""
var current_params = {}
var history = []
var _busy = false
var _fade: ColorRect
var _overlay: CanvasLayer
var _perf_label: Label
var _perf_on = false
var _perf_file: File
var _perf_accum = 0.0
var _args = {}
var _frame = 0


func _ready() -> void:
	VisualServer.set_default_clear_color(UI.BG)
	_overlay = CanvasLayer.new()
	_overlay.layer = 90
	add_child(_overlay)
	_fade = ColorRect.new()
	_fade.color = Color(UI.BG.r, UI.BG.g, UI.BG.b, 0.0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_preset(Control.PRESET_WIDE)
	_overlay.add_child(_fade)
	_perf_label = UI.label("", 13, Color(0.8, 1.0, 0.9, 0.85), "Medium")
	_perf_label.rect_position = Vector2(500, 2)
	_perf_label.rect_size = Vector2(280, 16)
	_perf_label.align = Label.ALIGN_RIGHT
	_perf_label.visible = false
	_overlay.add_child(_perf_label)

	_parse_args()
	if _args.has("perf") or Progress.settings.get("perf", false):
		set_perf(true)
	var params = {}
	if _args.has("params"):
		var parsed = JSON.parse(_args.params)
		if parsed.error == OK:
			params = parsed.result
	_switch(_args.get("screen", "entrance"), params, false)


func _parse_args() -> void:
	for a in OS.get_cmdline_args():
		if a.begins_with("--") and a.find("=") > 0:
			var kv: PoolStringArray = a.substr(2).split("=", true, 1)
			_args[kv[0]] = kv[1]
		elif a == "--perf":
			_args["perf"] = true


func go(screen: String, params: Dictionary = {}) -> void:
	if _busy:
		return
	if current_name != "":
		history.append({"name": current_name, "params": current_params})
	_switch(screen, params, true)


func back() -> void:
	if _busy:
		return
	if history.empty():
		_switch("entrance", {}, true)
		return
	var h: Dictionary = history.pop_back()
	_switch(h.name, h.params, true)


func home() -> void:
	history.clear()
	_switch("entrance", {}, true)


func _switch(screen: String, params: Dictionary, animate: bool) -> void:
	_busy = true
	if current != null:
		if animate:
			var tw = create_tween()
			tw.tween_property(_fade, "color:a", 1.0, 0.16)
			yield(tw, "finished")
		current.queue_free()
		current = null
		yield(get_tree(), "idle_frame")
	var scr: Node = load(SCREENS[screen]).new()
	scr.name = screen
	scr.set("main", self)
	scr.set("params", params)
	current = scr
	current_name = screen
	current_params = params
	add_child(scr)
	move_child(scr, 0)
	if animate:
		var tw2 = create_tween()
		tw2.tween_property(_fade, "color:a", 0.0, 0.22)
		yield(tw2, "finished")
	_busy = false


var _calls = null


func _run_call(i: int) -> void:
	if _calls == null:
		var parsed = JSON.parse(_args.calls)
		_calls = parsed.result if parsed.error == OK else []
	if i >= _calls.size() or current == null:
		return
	var c = _calls[i]
	var target = current
	if c[0] == "main":
		target = self
		c = c.slice(1, c.size() - 1)
	print("call: ", c)
	var args = c.slice(1, c.size() - 1) if c.size() > 1 else []
	for k in args.size():
		if typeof(args[k]) == TYPE_REAL and args[k] == int(args[k]):
			args[k] = int(args[k])
	target.callv(c[0], args)


# --- performance overlay -----------------------------------------------------------

func set_perf(on: bool) -> void:
	_perf_on = on
	_perf_label.visible = on
	if on and _perf_file == null:
		_perf_file = File.new()
		var path = "user://perf_log.csv"
		var exists = _perf_file.file_exists(path)
		if _perf_file.open(path, File.READ_WRITE if exists else File.WRITE) == OK:
			_perf_file.seek_end()
			if not exists:
				_perf_file.store_line("unix_time,screen,fps,frame_ms,static_mb,draw_calls,vertices,cpu_temp_c")
		else:
			_perf_file = null


func toggle_perf() -> void:
	set_perf(not _perf_on)
	Progress.set_setting("perf", _perf_on)


func _cpu_temp() -> String:
	var f = File.new()
	if f.open("/sys/class/thermal/thermal_zone0/temp", File.READ) == OK:
		var t = f.get_as_text().strip_edges()
		f.close()
		return "%.1f" % (float(t) / 1000.0)
	return ""


func _process(delta: float) -> void:
	_frame += 1
	if _args.has("calls") and _frame >= 10 and (_frame - 10) % 4 == 0:
		_run_call((_frame - 10) / 4)
	if _args.has("shot") and _frame == int(_args.get("frames", "45")):
		var img = get_viewport().get_texture().get_data()
		img.flip_y()
		img.save_png(_args.shot)
		print("screenshot saved: ", _args.shot)
		get_tree().quit()
	if not _perf_on:
		return
	_perf_accum += delta
	if _perf_accum < 0.5:
		return
	_perf_accum = 0.0
	var fps = Engine.get_frames_per_second()
	var mem = OS.get_static_memory_usage() / 1048576.0
	var dc = Performance.get_monitor(Performance.RENDER_DRAW_CALLS_IN_FRAME)
	var verts = Performance.get_monitor(Performance.RENDER_VERTICES_IN_FRAME)
	var temp = _cpu_temp()
	_perf_label.text = "%d fps  %.1f ms  %.0f MB  %d draws  %dk verts%s" % [
		fps, 1000.0 / max(fps, 1), mem, dc, verts / 1000, ("  %s°C" % temp) if temp != "" else ""]
	if _perf_file:
		_perf_file.store_line("%d,%s,%d,%.2f,%.1f,%d,%d,%s" % [OS.get_unix_time(), current_name, fps,
			1000.0 / max(fps, 1), mem, dc, verts, temp])
		_perf_file.flush()


# Test harness: a real left click (press + release) at a screen position, sent through the
# whole input pipeline (including touch emulation). Use with --calls=[["main","click",x,y]].
func click(x: float, y: float) -> void:
	for pressed in [true, false]:
		var e = InputEventMouseButton.new()
		e.button_index = BUTTON_LEFT
		e.pressed = pressed
		e.position = Vector2(x, y)
		e.global_position = Vector2(x, y)
		Input.parse_input_event(e)
