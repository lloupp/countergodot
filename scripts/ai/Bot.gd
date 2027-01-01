# Bot — CharacterBody3D with PATROL/CHASE/ATTACK states.
# Decisions run on a 10 Hz tick (mobile-friendly), but movement runs every physics
# frame, so the bot really travels at move_speed. Perception needs line of sight
# (raycast), a field of view and a max range: no seeing through walls.
class_name Bot
extends CharacterBody3D

enum State { IDLE, PATROL, CHASE, ATTACK, DEAD }

@export var move_speed := 4.0
@export var perception_range := 28.0
@export var fov_degrees := 110.0
@export var attack_range := 16.0
@export var preferred_range := 7.0
@export var patrol_radius := 8.0
@export var fire_interval := 0.28
@export var shot_damage := 14
## Hit chance at point blank; it falls with distance (see _hit_chance).
@export var base_hit_chance := 0.7
@export var memory_time := 3.0

var state: int = State.PATROL
var health := 100
var max_health := 100
var dead := false
var _team_id := 1
var _actor_id := -1
var _target: Node3D
var _target_visible := false
var _last_seen_pos := Vector3.ZERO
var _last_seen_at := -100.0
var _think_timer := 0.0
var _fire_timer := 0.0
var _strafe_dir := 1.0
var _strafe_timer := 0.0
var _home := Vector3.ZERO
var _patrol_point := Vector3.ZERO
var _saved_collision_layer := 2
var _shot_sound: AudioStreamPlayer3D

func get_team() -> int: return _team_id

## Called by Main after positioning, so home/patrol start at the real spawn.
func setup(team_id: int, actor_id: int = -1) -> void:
	_team_id = team_id
	_actor_id = actor_id
	_home = global_position
	_patrol_point = global_position
	add_to_group("actors")

func _ready() -> void:
	_saved_collision_layer = collision_layer
	if _home == Vector3.ZERO:
		_home = global_position
		_patrol_point = global_position
	_shot_sound = AudioStreamPlayer3D.new()
	_shot_sound.stream = load("res://assets/sounds/smg.wav")
	_shot_sound.max_distance = 40.0
	add_child(_shot_sound)

func take_damage(amount: int, attacker_team: int = -1) -> void:
	if dead or health <= 0:
		return
	if attacker_team == _team_id:
		return # No friendly fire.
	health = max(0, health - amount)
	if health <= 0:
		die(attacker_team if attacker_team >= 0 else 1 - _team_id)

func die(attacker_team: int) -> void:
	if dead:
		return
	dead = true
	state = State.DEAD
	visible = false
	set_collision_layer(0)
	velocity = Vector3.ZERO
	_target = null
	_target_visible = false
	var gm := get_node_or_null("/root/GameManager")
	if gm and gm.has_method("on_actor_died"):
		gm.on_actor_died(_actor_id, attacker_team, self)

## Restore the bot at a spawn point (called by GameManager after respawn_time).
func respawn(spawn_position: Vector3) -> void:
	global_position = spawn_position
	_home = spawn_position
	_patrol_point = spawn_position
	velocity = Vector3.ZERO
	health = max_health
	dead = false
	state = State.PATROL
	visible = true
	set_collision_layer(_saved_collision_layer)
	_target = null
	_target_visible = false
	rotation.y = -PI / 2.0 if spawn_position.x < 0.0 else PI / 2.0

func _physics_process(delta: float) -> void:
	if dead:
		return
	_think_timer -= delta
	if _think_timer <= 0.0:
		_think_timer = 0.1 # 10 Hz decisions; movement below is every frame.
		_think()
	_fire_timer -= delta
	_move(delta)
	if state == State.ATTACK and _target_visible and _target and is_instance_valid(_target):
		_try_shoot()

func _move(delta: float) -> void:
	var goal := _patrol_point
	var stop_distance := 0.6
	if state == State.CHASE:
		goal = _last_seen_pos
	elif state == State.ATTACK and _target and is_instance_valid(_target):
		goal = _target.global_position
		stop_distance = preferred_range
	var to := goal - global_position
	to.y = 0.0
	var dist := to.length()
	var desired := Vector3.ZERO
	if dist > stop_distance:
		desired = to.normalized() * move_speed
	elif state == State.ATTACK and _target_visible:
		# Strafe sideways at combat range instead of pushing into the player.
		_strafe_timer -= delta
		if _strafe_timer <= 0.0:
			_strafe_timer = randf_range(0.8, 1.6)
			_strafe_dir = -_strafe_dir
		var side := Vector3(-to.z, 0, to.x).normalized() if dist > 0.01 else Vector3.RIGHT
		desired = side * _strafe_dir * move_speed * 0.55
	desired = _avoid_obstacles(desired)
	desired += _separation()
	velocity.x = desired.x
	velocity.z = desired.z
	# Face movement, or the target while attacking.
	var face := to
	if state == State.ATTACK and _target and is_instance_valid(_target):
		face = _target.global_position - global_position
		face.y = 0.0
	if face.length() > 0.1:
		var target_yaw := atan2(-face.x, -face.z)
		rotation.y = lerp_angle(rotation.y, target_yaw, clampf(delta * 8.0, 0.0, 1.0))
	var gravity := float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))
	if is_on_floor():
		if velocity.y < 0.0:
			velocity.y = 0.0
	else:
		velocity.y -= gravity * delta
	move_and_slide()

## Simple steering: if a wall/crate is right ahead, slide along it instead of
## pushing into it forever. (Arena is open; this covers crates and corners.)
func _avoid_obstacles(desired: Vector3) -> Vector3:
	if desired.length() < 0.1:
		return desired
	var dir := desired.normalized()
	var from := global_position + Vector3(0, 1.0, 0)
	var query := PhysicsRayQueryParameters3D.create(from, from + dir * 1.8, 1, [get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return desired
	var normal: Vector3 = hit.get("normal", Vector3.UP)
	normal.y = 0.0
	if normal.length() < 0.1:
		return desired
	var slide := desired - normal.normalized() * desired.dot(normal.normalized())
	if slide.length() < 0.5:
		# Head-on: pick a side and go around.
		slide = Vector3(-dir.z, 0, dir.x) * move_speed * _strafe_dir
	return slide.normalized() * move_speed if slide.length() > move_speed else slide

func _separation() -> Vector3:
	var push := Vector3.ZERO
	for n in get_tree().get_nodes_in_group("actors"):
		if n == self or not (n is Node3D) or not (n as Node3D).visible:
			continue
		var away := global_position - (n as Node3D).global_position
		away.y = 0.0
		var d := away.length()
		if d > 0.01 and d < 1.4:
			push += away.normalized() * (1.4 - d) * 2.0
	return push

func _think() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	var best: Node3D = null
	var best_dist := perception_range
	for n in get_tree().get_nodes_in_group("actors"):
		if n == self or not (n is Node3D) or not n.has_method("get_team"):
			continue
		if int(n.get_team()) == _team_id or not (n as Node3D).visible:
			continue
		if bool(n.get("dead")):
			continue
		var d := global_position.distance_to((n as Node3D).global_position)
		if d >= best_dist:
			continue
		if not _can_see(n as Node3D, d):
			continue
		best = n
		best_dist = d
	if best:
		_target = best
		_target_visible = true
		_last_seen_pos = best.global_position
		_last_seen_at = now
		state = State.ATTACK if best_dist <= attack_range else State.CHASE
		return
	_target_visible = false
	if _target and is_instance_valid(_target) and now - _last_seen_at <= memory_time:
		state = State.CHASE # Go check the last seen spot, then give up.
		if global_position.distance_to(_last_seen_pos) < 1.2:
			_target = null
			state = State.PATROL
			_pick_patrol_point()
	else:
		_target = null
		state = State.PATROL
		if global_position.distance_to(_patrol_point) < 0.8:
			_pick_patrol_point()

func _pick_patrol_point() -> void:
	# Patrol stays around the bot's own spawn instead of drifting across the map.
	var offset := Vector3(randf_range(-patrol_radius, patrol_radius), 0, randf_range(-patrol_radius, patrol_radius))
	_patrol_point = _home + offset
	_patrol_point.x = clampf(_patrol_point.x, -18.0, 18.0)
	_patrol_point.z = clampf(_patrol_point.z, -18.0, 18.0)
	_patrol_point.y = _home.y

func _can_see(other: Node3D, dist: float) -> bool:
	if dist > perception_range:
		return false
	var to := other.global_position - global_position
	to.y = 0.0
	if dist > 3.0 and to.length() > 0.01:
		var forward := -global_transform.basis.z
		forward.y = 0.0
		var angle := rad_to_deg(forward.normalized().angle_to(to.normalized()))
		if angle > fov_degrees * 0.5:
			return false
	return _has_line_of_sight(other)

func _has_line_of_sight(other: Node3D) -> bool:
	var from := global_position + Vector3(0, 1.5, 0)
	var to := other.global_position + Vector3(0, 1.2, 0)
	# Layer 1 = world geometry, layer 2 = actors.
	var query := PhysicsRayQueryParameters3D.create(from, to, 1 | 2, [get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return true
	return hit.get("collider") == other

func _hit_chance(dist: float) -> float:
	# Accuracy falls with distance: ~70% close, ~30% at attack_range.
	return clampf(base_hit_chance - dist * 0.025, 0.15, base_hit_chance)

func _try_shoot() -> void:
	if _fire_timer > 0.0:
		return
	var dist := global_position.distance_to(_target.global_position)
	if dist > attack_range or not _has_line_of_sight(_target):
		_target_visible = false
		return
	_fire_timer = fire_interval
	var hit := randf() < _hit_chance(dist)
	var end := _target.global_position + Vector3(0, 1.2, 0)
	if not hit:
		end += Vector3(randf_range(-1.2, 1.2), randf_range(-0.4, 0.8), randf_range(-1.2, 1.2))
	_draw_tracer(global_position + Vector3(0, 1.4, 0), end)
	if _shot_sound:
		_shot_sound.play()
	if hit and _target.has_method("take_damage"):
		_target.call("take_damage", shot_damage, _team_id)

func _draw_tracer(from: Vector3, to: Vector3) -> void:
	if DisplayServer.get_name() == "headless":
		return # Visual only; the dummy renderer cannot draw runtime meshes.
	var length := from.distance_to(to)
	if length < 0.1:
		return
	var box := BoxMesh.new()
	box.size = Vector3(0.03, 0.03, length)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.85, 0.3)
	box.material = mat
	var line := MeshInstance3D.new()
	line.mesh = box
	line.top_level = true
	add_child(line)
	line.global_position = (from + to) * 0.5
	line.look_at(to, Vector3.UP)
	get_tree().create_timer(0.06).timeout.connect(line.queue_free)
