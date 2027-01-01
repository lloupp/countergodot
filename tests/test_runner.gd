extends Node

var _ok := true

func _check(cond: bool, name: String) -> void:
	if not cond:
		_ok = false
		printerr(name, " FAIL")
	else:
		print(name, " OK")

func _ready() -> void:
	# T5: score increment
	GameManager.score = [0, 0]
	var dummy = Node.new()
	add_child(dummy)
	GameManager.register_kill(0, dummy) # team_of default RED=1 != BLUE -> +1
	_check(GameManager.score[0] == 1, "T5 score")
	# T8: InputManager touch queue
	InputManager.set_move(Vector2(0.5, -0.5))
	_check(InputManager.move_input() == Vector2(0.5, -0.5), "T8 input queue")
	InputManager.set_move(Vector2.ZERO)

	# Arena floor + spawn markers so physics/respawn behave like a match.
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = 1
	var floor_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(60, 1, 60)
	floor_shape.shape = box
	floor_body.add_child(floor_shape)
	floor_body.position = Vector3(0, -0.5, 0)
	add_child(floor_body)
	for team_id in [0, 1]:
		var marker := Marker3D.new()
		marker.position = Vector3(-14 if team_id == 0 else 14, 1.2, 0)
		add_child(marker)
		GameManager.register_spawns(team_id, [marker])
	GameManager.respawn_time = 0.2
	GameManager.score = [0, 0]

	# Death -> score -> respawn, for a bot killed by BLUE and the player killed by RED.
	var bot = preload("res://scenes/Bot.tscn").instantiate()
	add_child(bot)
	bot.global_position = Vector3(14, 1.2, 0)
	bot.setup(1, 4)
	var player = preload("res://scenes/Player.tscn").instantiate()
	add_child(player)
	player.global_position = Vector3(-14, 1.2, 0)
	player.setup(1, 0, true)
	await get_tree().physics_frame
	await get_tree().physics_frame
	bot.take_damage(999, 0)
	bot.take_damage(999, 0) # repeated damage must not double-count the kill
	_check(GameManager.score[0] == 1 and not bot.visible, "T9 bot death scores once")
	player.take_damage(999, 1)
	_check(GameManager.score[1] == 1 and player.dead, "T10 player death scores")
	await get_tree().create_timer(0.6).timeout
	_check(bot.visible and bot.health == bot.max_health and not bot.dead, "T11 bot respawned restored")
	_check(player.visible and player.health == player.max_health and not player.dead, "T12 player respawned restored")
	_check(absf(player.global_position.x + 14.0) < 2.0, "T13 player respawned at own spawn")

	# Bot perception: wall blocks sight, open ground does not; accuracy falls with range.
	bot.global_position = Vector3(0, 1.2, 0)
	bot.rotation.y = -PI / 2.0 # face +X
	player.global_position = Vector3(8, 1.2, 0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	_check(bot._can_see(player, 8.0), "T14 bot sees exposed enemy")
	var wall := StaticBody3D.new()
	wall.collision_layer = 1
	var wall_shape := CollisionShape3D.new()
	var wall_box := BoxShape3D.new()
	wall_box.size = Vector3(1, 4, 6)
	wall_shape.shape = wall_box
	wall.add_child(wall_shape)
	wall.position = Vector3(4, 2, 0)
	add_child(wall)
	await get_tree().physics_frame
	await get_tree().physics_frame
	_check(not bot._can_see(player, 8.0), "T15 wall blocks bot sight")
	_check(bot._hit_chance(2.0) > bot._hit_chance(14.0), "T16 accuracy falls with distance")

	print("TESTS PASS" if _ok else "TESTS FAIL")
	get_tree().quit(0 if _ok else 1)
