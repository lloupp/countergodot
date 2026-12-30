# HUD — health, ammo, score + kill feed. Reads GameManager each frame.
extends CanvasLayer
var _feed: Array[String] = []

func _process(_delta: float) -> void:
	$HealthLabel.text = "HP: %d" % _player_hp()
	$ScoreLabel.text = "BLUE %d - %d RED" % [get_node_or_null("/root/GameManager").score_for(0), get_node_or_null("/root/GameManager").score_for(1)]
	$KillFeed.text = "\n".join(_feed.slice(0, 5))
func _player_hp() -> int:
	var p := get_tree().get_first_node_in_group("local_player")
	return int(p.get("health")) if p else 100
func add_kill(k: String) -> void: _feed.push_front(k)
