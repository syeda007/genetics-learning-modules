# Full-screen transparent control that forwards touches to the orbit camera.
# Put it FIRST in the UI root so panels and buttons added later sit on top of it.
extends Control

var camera_rig


func _ready() -> void:
	set_anchors_and_margins_preset(Control.PRESET_WIDE)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _gui_input(event: InputEvent) -> void:
	if camera_rig == null:
		return
	# Touch events (real or emulated from the mouse) drive the camera; the mouse wheel zooms.
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		camera_rig.handle_input(event)
		accept_event()
	elif event is InputEventMouseButton and (event.button_index == BUTTON_WHEEL_UP or event.button_index == BUTTON_WHEEL_DOWN):
		camera_rig.handle_input(event)
		accept_event()
