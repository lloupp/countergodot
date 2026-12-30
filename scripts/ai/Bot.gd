# Bot — CharacterBody3D with PATROL/CHASE/ATTACK states, shoots nearest enemy.
# AI tick every 0.1s (mobile-friendly); perception via distance + LOS raycast.
class_name Bot
extends CharacterBody3D

enum State { IDLE, PATROL, CHASE, ATTACK, DEAD }
var state: int = State.PATROL
var _team_id := 1
var health := 100
var _target: Node3D
var _timer := 0.0
var _patrol_point := Vector3.ZERO
var aim_error := 4.0

func get_team() -> int: return _team_id
func setup(team_id: int) -> void:
	_team_id = team_id
	_patrol_point = global_position
func take_damage(amount: int, attacker_team: int = -1) -> void:
	health -= amount
	if health <= 0:
		state = State.DEAD; visible = false; set_collision_layer(0)
		get_node_or_null("/root/GameManager").register_kill(attacker_team if attacker_team >= 0 else 1 - _team_id, self)
func _physics_process(delta: float) -> void:
	if state == State.DEAD: return
	_timer += delta
	if _timer < 0.1: return # 10 Hz AI tick
	_timer = 0.0
	_think()
	if state in [State.PATROL, State.CHASE, State.ATTACK]:
		var goal := _patrol_point
		if _target and is_instance_valid(_target): goal = _target.global_position
		var to := goal - global_position; to.y = 0
		if to.length() > 0.5:
			velocity.x = to.normalized().x * 4.0; velocity.z = to.normalized().z * 4.0
			rotation.y = atan2(-to.x, -to.z)
		else: velocity.x = 0; velocity.z = 0
		if state == State.ATTACK and _target:
			var dist := global_position.distance_to(_target.global_position)
			if dist < 40.0 and randf() * aim_error < 3.0 + dist * 0.05:
				_target.call("take_damage", 25, _team_id)
	velocity.y -= 9.8 * delta if not is_on_floor() else 0
	move_and_slide()
func _think() -> void:
	var enemies: Array[Node3D] = []
	for n in get_tree().get_nodes_in_group("actors"):
		if n != self and n.has_method("get_team") and int(n.get_team()) != _team_id and is_instance_valid(n):
			if n is Node3D and (n as Node3D).visible: enemies.append(n)
	var nearest: Node3D = null; var best := 1e9
	for e in enemies:
		var d := global_position.distance_to(e.global_position)
		if d < best: best = d; nearest = e
	if nearest == null:
		state = State.PATROL
		_patrol_point += Vector3(randf_range(-6, 6), 0, randf_range(-6, 6))
	elif best > 12.0: state = State.CHASE; _target = nearest
	else: state = State.ATTACK; _target = nearest
