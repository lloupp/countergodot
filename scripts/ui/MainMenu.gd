# MainMenu — Host (server 7777) / Join (IP) / Quit; large touch-friendly buttons.
extends CanvasLayer
func _ready() -> void:
	$HostButton.pressed.connect(_host)
	$JoinButton.pressed.connect(_join)
	$QuitButton.pressed.connect(func(): get_tree().quit())
func _host() -> void:
	NetworkManager.initialize_server(7777)
	TeamManager.register_self("Host", 0)
	get_tree().change_scene_to_file("res://scenes/Main.tscn")
func _join() -> void:
	var ip := $IPField.text if $IPField else "127.0.0.1"
	if ip == "": ip = "127.0.0.1"
	NetworkManager.initialize_client(ip, 7777)
	get_tree().change_scene_to_file("res://scenes/Main.tscn")
