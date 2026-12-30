@icon("res://assets/icon.svg")
## NetworkManager singleton (autoload).
# ENet connection lifecycle for a peer-to-peer Team Deathmatch session.
#
#   Host  : `multiplayer.multiplayer_peer = create_server(port)`; server id is always 1,
#           becomes authoritative. It assigns joined peers to teams and broadcasts the
#           shared roster so every machine builds an identical actor set with matching
#           network_ids (see GameManager).
#   Joiner: `create_client(ip, port)` then waits for the host's synced roster via the
#           `broadcast_roster` RPC. Input and damage flow through @rpc functions defined on
#           this autoload whose NodePath ("/root/NetworkManager") is identical across every
#           peer, so signature matching always succeeds.
##
extends Node

signal server_ready(port: int)
signal client_connected()
signal connection_failed()

const DEFAULT_PORT := 7777

@export var max_clients: int = 4   # peers (not counting the host) the server accepts.

var _peer: ENetMultiplayerPeer


func _on_peer_connected(id: int) -> void:
	on_peer_connected.rpc(id)

func is_server() -> bool:
	return multiplayer.is_server() if multiplayer.has_method("is_server") else false


func get_unique_id() -> int:
	var id := -1
	if multiplayer.has_method("get_unique_id"):
		id = multiplayer.get_unique_id()
	return 1 if id < 0 else int(id)


# ---------------------------------------------------------------------------
# Connection lifecycle
# ---------------------------------------------------------------------------

## Host setup. Tracks peers via the MultiplayerAPI signals so the roster can be rebuilt
## whenever someone joins (see _on_peer_connected). @var is public for HUD/config UIs.
func initialize_server(port: int = DEFAULT_PORT) -> void:
	_peer = ENetMultiplayerPeer.new()
	var err := _peer.create_server(port, max_clients)
	if err != OK:
		printerr("[NetworkManager] create_server failed with error %d" % err)
		return

	multiplayer.multiplayer_peer = _peer
	multiplayer.peer_connected.connect(_on_peer_connected)
	server_ready.emit(port)


## Joiner setup. On success the host is asked to assign a team and sync its roster.
func initialize_client(host_ip: String, host_port: int = DEFAULT_PORT) -> void:
	_peer = ENetMultiplayerPeer.new()
	var err := _peer.create_client(host_ip, host_port)
	if err != OK:
		connection_failed.emit()
		return

	multiplayer.multiplayer_peer = _peer
	client_connected.emit()


func shutdown() -> void:
	multiplayer.multiplayer_peer = null


# ---------------------------------------------------------------------------
# Peer bookkeeping — the server assigns teams and rebroadcasts the roster.
# The authoritative `@rpc("authority")` on a single NodePath is identical across peers,
# so this self-calls only in one place but lands once per machine.
# ---------------------------------------------------------------------------

## Server side: turn an incoming human into a roster entry (team assignment delegated to
## TeamManager), then tell every peer to rebuild actors from the new roster JSON.
@rpc("authority", "call_local", "reliable")
func on_peer_connected(peer_id_from_net: int) -> void:
	if not is_server():
		return

	var name := str("Player_%d" % peer_id_from_net)
	get_node_or_null("/root/GameManager").add_human(int(peer_id_from_net), name, get_node_or_null("/root/TeamManager").assign_team_for_peer(peer_id_from_net))
	broadcast_roster.rpc(get_roster_json())


## Joiner side (optional): ask the host to assign a team and sync. Runs locally on every
## peer; only the server has meaningful logic because of `any_peer` + role checks above.
@rpc("any_peer", "call_local", "reliable")
func announce(peer_name := "") -> void:
	if multiplayer.get_remote_sender_id() == 1 and is_server():
		get_node_or_null("/root/GameManager").add_human(int(get_unique_id()), str(peer_name), get_node_or_null("/root/TeamManager").assign_team_for_peer(get_unique_id()))
		broadcast_roster.rpc(get_roster_json())


# ---------------------------------------------------------------------------
# Roster broadcast — deterministic payload shared by every machine.
# ---------------------------------------------------------------------------

func get_roster_json() -> String:
	return JSON.stringify(get_node_or_null("/root/GameManager").get_roster())


## Every peer adopts the same roster, then its PlayerController builds identical actors
## (see Player.gd / Bot.gd) using each actor's id as MultiplayerSynchronizer network_id.
@rpc("any_peer", "call_local", "reliable")
func broadcast_roster(json_text: String) -> void:
	get_node_or_null("/root/GameManager").set_roster(JSON.parse_string(json_text))
