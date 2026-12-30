# Main — loads Level, spawns local Player + bots from GameManager roster (offline fallback).
extends Node3D

func _ready() -> void:
	var level := preload("res://scenes/Level.tscn").instantiate()
	add_child(level)
	add_child(preload("res://scenes/UI/HUD.tscn").instantiate())
	# Offline default: host is BLUE; register so respawns/score work without a peer.
	if not get_node_or_null("/root/NetworkManager").is_server():
		get_node_or_null("/root/TeamManager").register_self("Host", 0)
	print("ROOT:", get_tree().root.get_children())
	var gm := get_node_or_null("/root/GameManager")
	var roster: Array = gm.get_roster() if gm else []
	if roster.is_empty():
		# Deterministic solo fill: host + bots to 3v3 (respecting max_players_per_team=4)
		var humans := 0; var blues := 0
		for e in get_node_or_null("/root/GameManager").get_roster():
			if str(e.get("kind")) == "human": humans += 1
			if int(e.get("team", 0)) == 0: blues += 1
		if humans == 0:
			# No server yet: build roster manually (tests/offline)
			get_node_or_null("/root/GameManager").set_roster([{"id": 1, "team": 0, "kind": "human", "name": "Player_1"},
				{"id": 2, "team": 1, "kind": "bot", "name": "Bot_Red_1"},
				{"id": 3, "team": 0, "kind": "bot", "name": "Bot_Blue_1"},
				{"id": 4, "team": 1, "kind": "bot", "name": "Bot_Red_2"}])
	for entry in get_node_or_null("/root/GameManager").get_roster():
		var kind := str(entry.get("kind", "bot"))
		if kind == "human":
			var p = preload("res://scenes/Player.tscn").instantiate()
			add_child(p)
			p.setup(int(entry["id"]), int(entry["team"])); p.rotation.y = -PI/2 if int(entry["team"]) == 0 else PI/2
			p.global_position = _spawn_for(int(entry["team"]), level)
		elif kind == "bot":
			var b = preload("res://scenes/Bot.tscn").instantiate()
			add_child(b); b.setup(int(entry["team"]))
			b.global_position = _spawn_for(int(entry["team"]), level)

func _spawn_for(team_id: int, level: Node) -> Vector3:
	var markers := level.get_node_or_null("Spawns_%d" % team_id)
	if markers and markers.get_child_count() > 0:
		return (markers.get_child(0) as Node3D).global_position
	return Vector3(-8 if team_id == 0 else 8, 1.2, 0)
