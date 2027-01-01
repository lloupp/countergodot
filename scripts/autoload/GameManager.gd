@icon("res://assets/icon.svg")
## GameManager singleton (autoload).
# Central game state shared by every machine in a session: team enum, scores, win
# condition, deterministic actor roster (humans + bots) and respawn scheduling.
#
# The roster is pure data ({id, team, kind, name}) so both machines build an identical
# set of actors using each id as the MultiplayerSynchronizer network_id. Only the server
# ever mutates the roster (via add_human); peers adopt it through broadcast_roster().
##
extends Node

signal score_changed(team_id: int)
signal player_died(attacker_team_id: int, victim_team_id: int, victim_node: Node)
signal match_over(winner_team_id: int)

enum Team { BLUE = 0, RED = 1 }

const TEAM_BLUE := Team.BLUE
const TEAM_RED := Team.RED
## Each team can host at most this many actors (players + bots). Exposed for config UIs.
@export var max_players_per_team: int = 4
## First team to reach this many kills wins.
@export var max_kills: int = 50
## Time a dead actor waits before respawning (seconds).
@export var respawn_time: float = 3.0

var score: Array[int] = [0, 0]         # indexed by Team enum value.
# Server-only join order of humans; used only to derive the deterministic roster.
var _humans_entries: Array[Dictionary] = []
# Canonical actor list sorted by id (JSON export / peer adoption).
var _roster: Array[Dictionary] = []
# Spawn markers per team, populated from the level via register_spawns().
var _spawns: Array = [[], [] ]        # indexed by Team enum value.
var _respawning: Dictionary = {}      # victim node -> true, guards duplicate respawns.


func is_match_over() -> bool:
	return score[TEAM_BLUE] >= max_kills or score[TEAM_RED] >= max_kills


# ---------------------------------------------------------------------------
# Roster (humans + deterministic bots) — pure data, identical across peers.
# ---------------------------------------------------------------------------

## Server only: register a newly joined human at the next id slot and rebuild with bots.
func add_human(peer_id_from_net: int, name: String, team_id := -1) -> void:
	if not multiplayer.is_server():
		return

	var assigned_team := TEAM_BLUE if team_id < 0 else team_id
	_humans_entries.append({"peer": int(peer_id_from_net), "team": assigned_team})
	rebalance_bots()


## Deterministically rebuild the roster from current humans + balanced bots. Both machines
## reach identical results because this is a pure function of _humans_entries and caps.
func rebalance_bots() -> void:
	var hb := 0
	var br := 0
	for e in _humans_entries:
		if int(e["team"]) == TEAM_BLUE:
			hb += 1
		else:
			br += 1

	# When few humans are present, seed a decent bot squad so the fight stays fun solo.
	var target: int = max(hb, br)
	if hb + br < 4:
		target = max(target, 3)
	target = clamp(target, 0, max_players_per_team)

	var out: Array[Dictionary] = []
	for i in _humans_entries.size():
		out.append({"id": i + 1, "team": int(_humans_entries[i]["team"]), "kind": "human", "name": str("Player_%d" % (_humans_entries[i]["peer"] + 1))})

	var next_id := out.size() + 1
	for k in range(clamp(target - hb, 0, max_players_per_team)):
		out.append({"id": next_id + k, "team": TEAM_BLUE, "kind": "bot", "name": str("Bot_Blue_%d" % (k + 1))})
	for k in range(clamp(target - br, 0, max_players_per_team)):
		out.append({"id": next_id + out.size() + k, "team": TEAM_RED, "kind": "bot", "name": str("Bot_Red_%d" % (k + 1))})

	sort_by_id(out)
	_roster = out


## Populate the roster from a parsed JSON payload (joiner adopts server's list).
func set_roster(actor_list: Array) -> void:
	if actor_list is Array and len(actor_list) >= 0:
		var normalized: Array[Dictionary] = []
		for e in actor_list:
			if e is Dictionary and e.has("id") and e.has("team"):
				normalized.append({"id": int(e["id"]), "team": int(e["team"]), "kind": str(e.get("kind", "bot")), "name": str(e.get("name", ""))})
		sort_by_id(normalized)
		_roster = normalized


func get_roster() -> Array[Dictionary]:
	return _roster.duplicate(true)


# ---------------------------------------------------------------------------
# Scoring & kills (server-authoritative resolution; broadcast to all machines).
# ---------------------------------------------------------------------------

func score_for(team_id: int) -> int:
	return score[team_id]


## Resolve a kill. `friendly_fire` toggles ally scoring on the default no-friendly-fire
## match where same-team "kills" are ignored entirely.
func register_kill(attacker_team_id: int, victim_node: Node, friendly_fire := false) -> void:
	if is_match_over():
		return

	var victim_team_id := team_of(victim_node)

	if attacker_team_id == victim_team_id:
		if not friendly_fire:
			return  # Same-team kills blocked entirely.
		score[attacker_team_id] -= 1       # Friendly-fire penalty on ally kill.
	else:
		score[attacker_team_id] += 1

	score_changed.emit(attacker_team_id)
	player_died.emit(attacker_team_id, victim_team_id, victim_node)
	match_over_detected(victim_node)


## Single entry point for every death (player or bot): score + respawn together,
## so a kill always counts and the victim always comes back.
func on_actor_died(actor_id: int, attacker_team_id: int, victim_node: Node) -> void:
	register_kill(attacker_team_id, victim_node)
	request_respawn(actor_id, victim_node)


func match_over_detected(_victim_node: Node = null) -> void:
	if is_match_over():
		var winner := TEAM_BLUE if score[TEAM_BLUE] >= max_kills else TEAM_RED
		match_over.emit(winner)


# ---------------------------------------------------------------------------
# Match lifecycle helpers (called by Main.tscn / NetworkManager).
# ---------------------------------------------------------------------------

func register_spawns(team_id: int, markers: Array) -> void:
	_spawns[team_id] = markers


## Server-only convenience used on match start to seed the host's own player.
func init_match_self(name: String, team_id := Team.BLUE) -> void:
	if multiplayer.is_server():
		add_human(multiplayer.get_unique_id(), name, team_id)


# ---------------------------------------------------------------------------
# Respawn (runs locally on both machines; ids/network_ids are identical everywhere).
# ---------------------------------------------------------------------------

## Schedule a respawn for the node owned by this actor. Runs locally on every machine so
## both peers return their copy to the same spot at the same time (ids are identical).
func request_respawn(actor_id: int, victim_node: Node) -> void:
	if victim_node == null or _respawning.has(victim_node):
		return
	_respawning[victim_node] = true
	var team := team_of(victim_node)

	await get_tree().create_timer(respawn_time).timeout
	_respawning.erase(victim_node)
	_spawn_actor(actor_id, team, victim_node)


func _spawn_actor(actor_id: int, team_id: int, victim_node: Node) -> void:
	if not is_instance_valid(victim_node) or not victim_node.is_inside_tree():
		return

	var markers: Array = _spawns[team_id]
	var spawn_position := Vector3(-14.0 if team_id == TEAM_BLUE else 14.0, 1.2, 0.0)
	if not markers.is_empty():
		# Deterministic marker selection based on actor id — identical across machines.
		var size: int = markers.size()
		var rot := respawn_rotation(team_id)
		var idx: int = 0 if size <= 1 else (actor_id + rot) % size
		var marker: Node3D = markers[idx]
		if is_instance_valid(marker):
			spawn_position = marker.global_position
	# The actor restores itself: health, visibility, collision and state.
	if victim_node.has_method("respawn"):
		victim_node.call("respawn", spawn_position)
	elif victim_node is Node3D:
		(victim_node as Node3D).global_position = spawn_position
		(victim_node as Node3D).visible = true


# ---------------------------------------------------------------------------
# Helpers.
# ---------------------------------------------------------------------------

## Rotate through a team's spawn markers over successive respawns for variety while staying
## deterministic (same actor id + same rotation on both machines).
func respawn_rotation(team_id: int) -> int:
	_rotations[team_id] = _rotations[team_id] + 1 if _rotations.has(team_id) else 0
	return _rotations[team_id] % max(1, len(_spawns[team_id]))


var _rotations: Array = [0, 0]   # index by team enum value.

func sort_by_id(list: Array[Dictionary]) -> void:
	list.sort_custom(func(a, b) -> bool: return int(a["id"]) < int(b["id"]))


static func team_of(node: Node) -> int:
	if node == null or not node.has_method("get_team"):
		return TEAM_RED
	var t: int = node.call("get_team")
	if t is int:
		return t
	return Team.BLUE
