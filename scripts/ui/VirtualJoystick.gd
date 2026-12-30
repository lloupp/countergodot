extends Control
# VirtualJoystick — drag anywhere in its rect; emits normalized vector (deadzone 0.15).
signal joystick_moved(v: Vector2)
var _knob: Control
var _touch_id := -1

func _ready() -> void:
	_knob = $Knob
func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.index == 0:
		_touch_id = event.index if event.pressed else -1
		_update(event.position)
	elif event is InputEventScreenDrag and event.index == _touch_id:
		_update(event.position)
func _update(pos: Vector2) -> void:
	var center := size * 0.5
	var delta := (pos - center) / (size.x * 0.5)
	if delta.length() > 1.0: delta = delta.normalized()
	if delta.length() < 0.15: delta = Vector2.ZERO
	joystick_moved.emit(delta)
	if _knob:
		_knob.position = center + delta * (size.x * 0.35) - _knob.size * 0.5
func reset() -> void:
	joystick_moved.emit(Vector2.ZERO)
