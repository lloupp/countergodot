@icon("res://assets/icon.svg")
## Player (CharacterBody3D) — first-person TDM actor.
# Input is abstracted through InputManager (desktop keys / touch); physics, health,
# death/respawn and shooting live here. Only the local copy reads input: remote
# copies are driven by their owner peer, never by the local keyboard/joystick.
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
@export var stand_head_height := 1.6
@export var crouch_head_height := 1.0
var mouse_sensitivity := 0.01
var health: int = 100
var max_health: int = 100
var dead := false
var _actor_id: int = -1
var _team_id: int = 1
var local_player := false
var _head: Node3D
var _camera: Camera3D
var _weapons: Node
var _shape: CollisionShape3D
var _capsule: CapsuleShape3D
var _stand_capsule_height := 1.8
var _saved_collision_layer := 2
var _yaw := 0.0
var _pitch := 0.0
var _last_attacker := 1

func get_team() -> int: return _team_id
func is_local() -> bool: return local_player

## Called by Main after positioning. `is_local_player` must be false for remote
## peers so their copy never consumes local input.
func setup(actor_id: int, team_id: int, is_local_player: bool = true) -> void:
	_actor_id = actor_id
	_team_id = team_id
	local_player = is_local_player
	add_to_group("actors")
	if local_player:
		add_to_group("local_player")
	elif is_in_group("local_player"):
		remove_from_group("local_player")
	_yaw = rotation.y
	if _camera:
		_camera.current = local_player

## Face a world yaw (spawn orientation) without the camera snapping back on the
## first mouse/touch look.
func face_yaw(yaw: float) -> void:
	_yaw = yaw
	rotation.y = yaw

func _ready() -> void:
	_head = $Head
	_camera = $Head/Camera3D
	_weapons = $WeaponsManager
	_shape = $CollisionShape3D
	_saved_collision_layer = collision_layer
	if _shape and _shape.shape is CapsuleShape3D:
		# Duplicate so crouching does not shrink every instance sharing the resource.
		_capsule = (_shape.shape as CapsuleShape3D).duplicate()
		_shape.shape = _capsule
		_stand_capsule_height = _capsule.height
	_weapons.set_owner_ref(self)
	_yaw = rotation.y
	_camera.current = local_player

func _unhandled_input(event: InputEvent) -> void:
	if not local_player or dead:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_look(event.relative * mouse_sensitivity)

func _look(delta_vec: Vector2) -> void:
	_yaw -= delta_vec.x
	_pitch = clampf(_pitch - delta_vec.y, -1.45, 1.45)
	rotation.y = _yaw
	if _head:
		_head.rotation.x = _pitch

func take_damage(amount: int, attacker_team: int = -1) -> void:
	if dead or health <= 0:
		return
	if attacker_team == _team_id:
		return # No friendly fire.
	_last_attacker = attacker_team if attacker_team >= 0 else 1 - _team_id
	health = max(0, health - amount)
	health_changed.emit(health, max_health)
	if health <= 0:
		die()

func die() -> void:
	if dead:
		return
	dead = true
	visible = false
	set_collision_layer(0)
	velocity = Vector3.ZERO
	died.emit()
	var gm := get_node_or_null("/root/GameManager")
	if gm and gm.has_method("on_actor_died"):
		gm.on_actor_died(_actor_id, _last_attacker, self)

## Restore the actor at a spawn point (called by GameManager after respawn_time).
func respawn(spawn_position: Vector3) -> void:
	global_position = spawn_position
	velocity = Vector3.ZERO
	health = max_health
	dead = false
	visible = true
	set_collision_layer(_saved_collision_layer)
	face_yaw(-PI / 2.0 if spawn_position.x < 0.0 else PI / 2.0)
	_pitch = 0.0
	if _head:
		_head.rotation.x = 0.0
	health_changed.emit(health, max_health)

func _physics_process(delta: float) -> void:
	if dead or not local_player:
		return
	# Analog magnitude is preserved: a light joystick tilt walks slowly.
	var input_vec := Vector2.ZERO
	if InputManager:
		input_vec = InputManager.move_input()
	var dir3 := Vector3(input_vec.x, 0, -input_vec.y) # joystick y up = forward
	if Input.is_action_pressed("move_forward"): dir3.z -= 1.0
	if Input.is_action_pressed("move_back"): dir3.z += 1.0
	if Input.is_action_pressed("move_left"): dir3.x -= 1.0
	if Input.is_action_pressed("move_right"): dir3.x += 1.0
	if dir3.length() > 1.0:
		dir3 = dir3.normalized()
	var flat := global_transform.basis * dir3
	flat.y = 0.0
	var crouching := Input.is_action_pressed("crouch") or (InputManager and InputManager.crouch_held())
	var speed := movement_speed
	if crouching:
		speed = crouch_speed
	elif Input.is_action_pressed("sprint"):
		speed = sprint_speed
	velocity.x = flat.x * speed
	velocity.z = flat.z * speed
	_update_crouch(crouching, delta)
	var gravity := float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))
	if is_on_floor():
		if velocity.y < 0.0:
			velocity.y = 0.0
		# Jump only on a fresh press/tap: holding the button does not bunny-hop.
		if Input.is_action_just_pressed("jump") or (InputManager and InputManager.jump_queued()):
			velocity.y = jump_velocity
	else:
		velocity.y -= gravity * delta
	move_and_slide()
	if InputManager:
		var ld: Vector2 = InputManager.consume_look()
		if ld != Vector2.ZERO:
			_look(ld)
	if Input.is_action_pressed("fire") or (InputManager and InputManager.fire_held()):
		_weapons.try_fire(self)
	elif Input.is_action_just_pressed("reload") or (InputManager and InputManager.reload_queued()):
		_weapons.reload()
	elif Input.is_action_just_pressed("switch_weapon") or (InputManager and InputManager.switch_queued()):
		_weapons.next_weapon()

func _update_crouch(crouching: bool, delta: float) -> void:
	var target_head := crouch_head_height if crouching else stand_head_height
	if _head:
		_head.position.y = lerpf(_head.position.y, target_head, clampf(delta * 10.0, 0.0, 1.0))
	if _capsule and _shape:
		var target_height := _stand_capsule_height * 0.62 if crouching else _stand_capsule_height
		_capsule.height = lerpf(_capsule.height, target_height, clampf(delta * 10.0, 0.0, 1.0))
		_shape.position.y = _capsule.height * 0.5
