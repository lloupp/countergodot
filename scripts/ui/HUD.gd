# HUD — gameplay refs CS2/Valorant: score topo-centro, kill feed topo-direita,
# crosshair no centro da tela (à altura da cabeça).
extends CanvasLayer
var _feed: Array[String] = []

func _ready() -> void:
	# Position once (viewport may resize on mobile): anchors, not fixed pixels.
	$ScoreLabel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	$ScoreLabel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	$ScoreLabel.add_theme_font_size_override("font_size", 28)
	$KillFeed.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	$KillFeed.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	$KillFeed.add_theme_font_size_override("font_size", 18)
	$Crosshair.set_anchors_preset(Control.PRESET_CENTER)
	$Crosshair.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	$Crosshair.add_theme_font_size_override("font_size", 32)
	$HealthLabel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	$HealthLabel.add_theme_font_size_override("font_size", 24)

func _process(_delta: float) -> void:
	$HealthLabel.text = "HP: %d" % _player_hp()
	$ScoreLabel.text = "BLUE %d - %d RED" % [get_node_or_null("/root/GameManager").score_for(0), get_node_or_null("/root/GameManager").score_for(1)]
	$KillFeed.text = "\n".join(_feed.slice(0, 5))
func _player_hp() -> int:
	var p := get_tree().get_first_node_in_group("local_player")
	return int(p.get("health")) if p else 100
func add_kill(k: String) -> void: _feed.push_front(k)
