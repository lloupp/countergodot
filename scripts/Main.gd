# Main — loads Level, spawns local Player + bots from GameManager roster (offline fallback).
extends Node3D

func _ready() -> void:
	var level := preload("res://scenes/Level.tscn").instantiate()
	add_child(level)
	var hud = preload("res://scenes/UI/HUD.tscn").instantiate()
	add_child(hud)
	var gm := get_node_or_null("/root/GameManager")
	# Respawn markers must be registered or nobody comes back after dying.
	for team_id in [0, 1]:
		var markers_node := level.get_node_or_null("Spawns_%d" % team_id)
		if gm and markers_node:
			gm.register_spawns(team_id, markers_node.get_children())
	if gm:
		gm.player_died.connect(_on_player_died.bind(hud))
		gm.match_over.connect(_on_match_over)
	# Offline default: host is BLUE; register so respawns/score work without a peer.
	var net := get_node_or_null("/root/NetworkManager")
	if net and not net.is_server():
		get_node_or_null("/root/TeamManager").register_self("Host", 0)
	if gm and gm.get_roster().is_empty():
		# Solo 3v3: the player plus two blue bots against three red bots.
		gm.set_roster([
			{"id": 1, "team": 0, "kind": "human", "name": "Player_1"},
			{"id": 2, "team": 0, "kind": "bot", "name": "Bot_Blue_1"},
			{"id": 3, "team": 0, "kind": "bot", "name": "Bot_Blue_2"},
			{"id": 4, "team": 1, "kind": "bot", "name": "Bot_Red_1"},
			{"id": 5, "team": 1, "kind": "bot", "name": "Bot_Red_2"},
			{"id": 6, "team": 1, "kind": "bot", "name": "Bot_Red_3"},
		])
	var spawn_index := {0: 0, 1: 0}
	var local_human_assigned := false
	for entry in gm.get_roster():
		var kind := str(entry.get("kind", "bot"))
		var team_id := int(entry["team"])
		var spawn_position := _spawn_for(team_id, level, int(spawn_index[team_id]))
		spawn_index[team_id] = int(spawn_index[team_id]) + 1
		if kind == "human":
			var p = preload("res://scenes/Player.tscn").instantiate()
			add_child(p)
			p.global_position = spawn_position
			# Only the first human on this machine reads local input; remote
			# copies are driven by their owner peer.
			var is_local := not local_human_assigned
			local_human_assigned = true
			p.setup(int(entry["id"]), team_id, is_local)
			p.face_yaw(-PI / 2.0 if team_id == 0 else PI / 2.0)
		elif kind == "bot":
			var b = preload("res://scenes/Bot.tscn").instantiate()
			add_child(b)
			b.global_position = spawn_position
			b.rotation.y = -PI / 2.0 if team_id == 0 else PI / 2.0
			b.setup(team_id, int(entry["id"]))

func _spawn_for(team_id: int, level: Node, index: int = 0) -> Vector3:
	var markers := level.get_node_or_null("Spawns_%d" % team_id)
	if markers and markers.get_child_count() > 0:
		return (markers.get_child(index % markers.get_child_count()) as Node3D).global_position
	return Vector3(-14 if team_id == 0 else 14, 1.2, 0)

func _on_player_died(attacker_team_id: int, victim_team_id: int, _victim: Node, hud: Node) -> void:
	if hud and hud.has_method("add_kill"):
		hud.add_kill("%s eliminou %s" % [
			"BLUE" if attacker_team_id == 0 else "RED",
			"BLUE" if victim_team_id == 0 else "RED",
		])

func _on_match_over(winner_team_id: int) -> void:
	var end_screen = preload("res://scenes/UI/EndScreen.tscn").instantiate()
	add_child(end_screen)
	var label := end_screen.get_node_or_null("WinnerLabel")
	if label:
		label.text = "%s WINS!" % ("BLUE" if winner_team_id == 0 else "RED")
	var back := end_screen.get_node_or_null("BackButton")
	if back:
		back.pressed.connect(func() -> void:
			get_tree().change_scene_to_file("res://scenes/UI/MainMenu.tscn"))
