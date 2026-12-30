# TouchControls — wires joystick + action buttons to InputManager.
extends CanvasLayer
var _last_touch_pos := Vector2.ZERO

func _ready() -> void:
	$VirtualJoystick.joystick_moved.connect(_on_joy)
	$Fire.pressed.connect(func(): InputManager.set_fire(true))
	$Fire.mouse_exited.connect(func(): InputManager.set_fire(false)) # fallback; real touch: button_down/up below
	$Jump.pressed.connect(func(): InputManager.queue_jump())
	$Reload.pressed.connect(func(): InputManager.queue_reload())
	$Switch.pressed.connect(func(): InputManager.queue_switch())
	$Crouch.pressed.connect(func(): InputManager.set_crouch(true))
func _on_joy(v: Vector2) -> void:
	InputManager.set_move(v)
func _input(event: InputEvent) -> void:
	# Look: drag outside joystick/buttons rotates camera (multi-touch via index).
	if event is InputEventScreenDrag and event.index != 0:
		InputManager.queue_look(event.relative * 0.01)
