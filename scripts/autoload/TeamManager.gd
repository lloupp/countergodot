@icon("res://assets/icon.svg")
## TeamManager singleton (autoload).
# Determines which team a connected peer joins so both machines agree on every player's
# side. Assignment is deterministic and server-authoritative; the host registers itself as
# TEAM_BLUE first, then each joiner goes to whichever team currently has fewer peers.
##
extends Node

signal team_assigned(peer_id: int, team_id: int)

enum Team { BLUE = 0, RED = 1 }

const TEAM_BLUE := Team.BLUE
const TEAM_RED := Team.RED

# peer id -> assigned team (server-authoritative mapping; mirrors GameManager humans).
var _peer_teams: Dictionary = {}


func is_server() -> bool:
	return get_node_or_null("/root/NetworkManager").is_server() if get_node_or_null("/root/NetworkManager").has_method("is_server") else false


## Host side: mark the server's own player as TEAM_BLUE and seed the roster so it is counted.
func register_self(player_name := "Host", team_id := Team.BLUE) -> void:
	if not is_server():
		return

	var id: int = get_node_or_null("/root/NetworkManager").get_unique_id() if true else 1
	_peer_teams[id] = team_id
	get_node_or_null("/root/GameManager").init_match_self(str(player_name), team_id)


## Server-only deterministic assignment for a newly connected peer. @var is public so HUD/UIs
## can read per-peer teams later if desired.
@export var balance_friendly_fire_disabled := true

func assign_team_for_peer(peer_id: int, name := "") -> int:
	if not is_server():
		return TEAM_BLUE

	var blue := _count(TEAM_BLUE)
	var red := _count(Team.RED)

	# Add to the smaller team; on a tie keep the host's side (BLUE) stable.
	var chosen := Team.RED if blue > red else Team.BLUE
	_peer_teams[int(peer_id)] = chosen
	team_assigned.emit(int(peer_id), chosen)
	return chosen


func _count(team_id: int) -> int:
	var n := 0
	for peer in _peer_teams.keys():
		var t = _peer_teams[peer]
		if int(t) == team_id:
			n += 1
	return n


func get_team_for_peer(peer_id: int) -> int:
	return int(_peer_teams.get(int(peer_id), Team.BLUE))


## Reset the mapping so a new match starts clean. @var exposed for menu "back to options".
@export var last_match_ready := false

func reset() -> void:
	_peer_teams.clear()
