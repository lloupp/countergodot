@icon("res://assets/icon.svg")
## Player (CharacterBody3D) — first-person TDM actor.
# Input is abstracted through InputManager (desktop keys / touch); physics, health,
# death/respawn and shooting live here. Remote copies are driven by the owner peer.
class_name PlayerActor
extends CharacterBody3D

signal died
signal health_changed(new_hp: int, max_hp: int)
signal weapon_changed(current_node: Node3D)

const TEAM_BLUE := 0
const TEAM_RED := 1
@export var movement_speed := 5.0
@export var sprint_speed := 8.0
@export var crouch_speed := 2.6
@export var jump_velocity := 4.3
var mouse_sensitivity := 0.01
var health: int = 100
var max_health: int = 100
var _actor_id: int = -1
var _team_id: int = 1
var local_player := false
var _head: Node3D
var _camera: Camera3D
var _weapons: Node
var _yaw := 0.0
var _pitch := 0.0

func get_team() -> int: return _team_id
func is_local() -> bool: return local_player or multiplayer.get_unique_id() == multiplayer.multiplayer_authority if has_node("..") else local_player
func setup(actor_id: int, team_id: int) -> void:
	_actor_id = actor_id; _team_id = team_id; local_player = true
	if not is_zero_approx(_yaw): pass
func _ready() -> void:
	_head = $Head; _camera = $Head/Camera3D; _weapons = $WeaponsManager
	_weapons.set_owner_ref(self)
	rotation.y = 0.0
func _unhandled_input(event: InputEvent) -> void:
	if not local_player: return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_look(event.relative * mouse_sensitivity)
func _look(delta_vec: Vector2) -> void:
	_yaw -= delta_vec.x; _pitch = clampf(_pitch - delta_vec.y, -1.45, 1.45)
	rotation.y = _yaw
	if _head: _head.rotation.x = _pitch
var _last_attacker := 1
func take_damage(amount: int, attacker_team: int = -1) -> void:
	_last_attacker = attacker_team if attacker_team >= 0 else 1
	if health <= 0: return
	health = max(0, health - amount)
	health_changed.emit(health, max_health)
	if health <= 0:
		die()
func die() -> void:
	visible = false; set_collision_layer(0); died.emit()
	pass # score handled by Bot/GameManager in Main
	pass
func _physics_process(delta: float) -> void:
	var input_vec := Vector2.ZERO
	if InputManager: input_vec = InputManager.move_input()
	var dir3 := Vector3(input_vec.x, 0, -input_vec.y) # joystick y up = forward
	if Input.is_action_pressed("move_forward"): dir3.z -= 1.0
	if Input.is_action_pressed("move_back"): dir3.z += 1.0
	if Input.is_action_pressed("move_left"): dir3.x -= 1.0
	if Input.is_action_pressed("move_right"): dir3.x += 1.0
	var flat := (global_transform.basis * dir3).normalized() if dir3.length_squared() > 0 else Vector3.ZERO
	var speed := movement_speed
	if Input.is_action_pressed("crouch") or InputManager and InputManager.crouch_held(): speed = crouch_speed
	elif Input.is_action_pressed("sprint"): speed = sprint_speed
	velocity.x = flat.x * speed; velocity.z = flat.z * speed
	if is_on_floor():
		if (Input.is_action_pressed("jump") or (InputManager and InputManager.jump_queued())): velocity.y = jump_velocity
	else:
		velocity.y -= 9.8 * delta
	move_and_slide()
	# Touch look consumed via InputManager.look_delta queue
	if InputManager:
		var ld: Vector2 = InputManager.consume_look()
		if ld != Vector2.ZERO: _look(ld)
	if Input.is_action_pressed("fire") or (InputManager and InputManager.fire_held()):
		_weapons.try_fire(self)
	elif Input.is_action_just_pressed("reload") or (InputManager and InputManager.reload_queued()):
		_weapons.reload()
	elif Input.is_action_just_pressed("switch_weapon") or (InputManager and InputManager.switch_queued()):
		_weapons.next_weapon()