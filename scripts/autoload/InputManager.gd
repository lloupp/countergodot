# InputManager autoload — unified desktop/touch input for Player.
# Desktop: WASD/mouse via Input actions. Mobile: VirtualJoystick + TouchControls
# set state vars and queue look deltas; Player polls the same getters either way.
extends Node
signal fire_pressed()
signal fire_released()

var _move_vec := Vector2.ZERO
var _look_queue: Array[Vector2] = []
var _fire_held := false
var _jump_q := false
var _reload_q := false
var _switch_q := false
var _crouch_held_flag := false

func is_mobile() -> bool:
	return OS.has_feature("mobile") or DisplayServer.get_name() == "headless" and ProjectSettings.get_setting("display/window/handheld/orientation", "") != ""

func set_move(v: Vector2) -> void: _move_vec = v
func move_input() -> Vector2: return _move_vec
func queue_look(d: Vector2) -> void: _look_queue.append(d)
func consume_look() -> Vector2:
	var out := Vector2.ZERO
	for d in _look_queue: out += d
	_look_queue.clear(); return out
func set_fire(held: bool) -> void:
	if held and not _fire_held: fire_pressed.emit()
	if not held and _fire_held: fire_released.emit()
	_fire_held = held
func fire_held() -> bool: return _fire_held or Input.is_action_pressed("fire")
func jump_queued() -> bool:
	var q := _jump_q; _jump_q = false; return q
func queue_jump() -> void: _jump_q = true
func reload_queued() -> bool:
	var q := _reload_q; _reload_q = false; return q
func queue_reload() -> void: _reload_q = true
func switch_queued() -> bool:
	var q := _switch_q; _switch_q = false; return q
func queue_switch() -> void: _switch_q = true
func crouch_held() -> bool: return _crouch_held_flag
func set_crouch(held: bool) -> void: _crouch_held_flag = held
func _ready() -> void:
	for a in ["move_forward","move_back","move_left","move_right"]:
		if not InputMap.has_action(a):
			InputMap.add_action(a)
	InputMap.action_add_event("move_forward", _key(KEY_W))
	InputMap.action_add_event("move_back", _key(KEY_S))
	InputMap.action_add_event("move_left", _key(KEY_A))
	InputMap.action_add_event("move_right", _key(KEY_D))
	if not InputMap.has_action("jump"): InputMap.add_action("jump")
	InputMap.action_add_event("jump", _key(KEY_SPACE))
	for a in ["sprint","crouch","reload","switch_weapon","fire"]:
		if not InputMap.has_action(a): InputMap.add_action(a)

func _key(k: int) -> InputEventKey:
	var e := InputEventKey.new(); e.physical_keycode = k; return e
