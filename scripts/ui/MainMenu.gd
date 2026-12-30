# MainMenu — initial menu, built in code (like CS:GO / Valorant):
# full-screen photo background, logo top-left, big left menu buttons,
# news card bottom-right, version + update status bottom.
# Solo = offline 3v3 vs bots (Main.tscn fallback roster); Host/Join = ENet 7777.
extends CanvasLayer

const ORANGE := Color(0.96, 0.58, 0.09)
const PANEL := Color(0.05, 0.06, 0.08, 0.82)

var _update_status: Label
var _update_btn: Button
var _version_label: Label

func _ready() -> void:
	_build()
	_update_btn.pressed.connect(_on_update)
	_update_status.text = UpdateManager.status_text()
	UpdateManager.update_checked.connect(_refresh_update)
	UpdateManager.check_update()
	# Debug capture: res://menu_print.png after 2s (harmless in-game).
	await get_tree().create_timer(2.0).timeout
	if is_instance_valid(get_viewport()):
		get_viewport().get_texture().get_image().save_png("res://menu_print.png")

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept"):
		_solo()
	elif event.is_action_pressed("ui_up"):
		pass
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_H: _host()
			KEY_J: _join()
			KEY_U: _on_update()
			KEY_ESCAPE: get_tree().quit()

func _build() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)

	# --- Background photo (free, Picsum/Unsplash) + dark overlay ---
	var bg := TextureRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.texture = load("res://assets/menu/menu_bg.jpg")
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	root.add_child(bg)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0, 0, 0, 0.45)
	root.add_child(dim)

	# --- Logo (top-left, CS-style orange/white) ---
	var logo := VBoxContainer.new()
	logo.set_anchors_preset(Control.PRESET_TOP_LEFT)
	logo.position = Vector2(48, 40)
	logo.add_theme_constant_override("separation", 0)
	root.add_child(logo)
	var t1 := _label("COUNTER", 64, ORANGE)
	t1.add_theme_constant_override("line_spacing", 0)
	logo.add_child(t1)
	logo.add_child(_label("GODOT", 64, Color.WHITE))
	logo.add_child(_label("3v3 TEAM DEATHMATCH  •  50 KILLS  •  HOST / JOIN", 16, Color(0.85, 0.85, 0.85)))

	# --- Left menu buttons ---
	var menu := VBoxContainer.new()
	menu.set_anchors_preset(Control.PRESET_TOP_LEFT)
	menu.position = Vector2(48, 260)
	menu.custom_minimum_size = Vector2(360, 0)
	menu.add_theme_constant_override("separation", 12)
	root.add_child(menu)
	menu.add_child(_btn("▶  JOGAR SOLO  (vs bots)", _solo))
	menu.add_child(_btn("HOST  —  servidor 7777", _host))
	var join_row := HBoxContainer.new()
	join_row.add_theme_constant_override("separation", 8)
	menu.add_child(join_row)
	var ip := LineEdit.new()
	ip.name = "IPField"
	ip.placeholder_text = "IP do host  (127.0.0.1)"
	ip.custom_minimum_size = Vector2(210, 48)
	ip.add_theme_font_size_override("font_size", 18)
	join_row.add_child(ip)
	join_row.add_child(_btn("ENTRAR", _join))
	_update_btn = _btn("🔄  ATUALIZAR", func(): pass)  # connected once in _ready()
	menu.add_child(_update_btn)
	_update_status = _label("Verificando atualização...", 15, Color(1, 1, 1))
	menu.add_child(_update_status)
	menu.add_child(_btn("SAIR", func(): get_tree().quit()))

	# --- News card (bottom-right) ---
	var news := PanelContainer.new()
	news.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	news.position = Vector2(-420, -210)
	news.custom_minimum_size = Vector2(380, 170)
	news.add_theme_stylebox_override("panel", _stylebox(PANEL, 6))
	root.add_child(news)
	var nv := VBoxContainer.new()
	nv.add_theme_constant_override("separation", 6)
	news.add_child(nv)
	nv.add_child(_label("NOVO  •  MENU INICIAL + ATUALIZAR", 16, ORANGE))
	nv.add_child(_label("Fundo de cidade, botões grandes, checagem de versão\nonline e abertura do download da nova versão.", 15, Color.WHITE))
	var thumb := TextureRect.new()
	thumb.texture = load("res://assets/menu/news_thumb.jpg")
	thumb.custom_minimum_size = Vector2(340, 70)
	thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	nv.add_child(thumb)

	# --- Bottom bar: version + credits ---
	var bar := HBoxContainer.new()
	bar.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	bar.position = Vector2(48, -36)
	root.add_child(bar)
	_version_label = _label("v1.0.0  •  code 1", 14, Color(0.8, 0.8, 0.8))
	bar.add_child(_version_label)
	bar.add_child(_label("   Fotos: Picsum/Unsplash (grátis)  •  Pistola: Kenney CC0", 14, Color(0.7, 0.7, 0.7)))

	# Menu music (CC0, if present)
	if ResourceLoader.exists("res://assets/sounds/661248__magmadiverrr__video-game-menu-music.ogg"):
		var music := AudioStreamPlayer.new()
		music.stream = load("res://assets/sounds/661248__magmadiverrr__video-game-menu-music.ogg")
		add_child(music)
		music.play()

func _label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color.BLACK)
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	return l

func _btn(text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 52)
	b.add_theme_font_size_override("font_size", 20)
	b.add_theme_stylebox_override("normal", _stylebox(Color(0.08, 0.09, 0.12, 0.88), 4))
	b.add_theme_stylebox_override("hover", _stylebox(Color(0.96, 0.58, 0.09, 0.95), 4))
	b.add_theme_stylebox_override("pressed", _stylebox(Color(0.7, 0.4, 0.05, 1), 4))
	b.add_theme_stylebox_override("focus", _stylebox(Color(0.96, 0.58, 0.09, 0.6), 4))
	b.add_theme_color_override("font_hover_color", Color.BLACK)
	b.pressed.connect(on_press)
	return b

func _stylebox(c: Color, radius: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.corner_radius_top_left = radius
	s.corner_radius_top_right = radius
	s.corner_radius_bottom_left = radius
	s.corner_radius_bottom_right = radius
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s

# --- Actions ---
func _solo() -> void:
	# Offline: Main.tscn builds the fallback roster (1 human + bots).
	get_tree().change_scene_to_file("res://scenes/Main.tscn")

func _host() -> void:
	NetworkManager.initialize_server(7777)
	TeamManager.register_self("Host", 0)
	get_tree().change_scene_to_file("res://scenes/Main.tscn")

func _join() -> void:
	var ip := "127.0.0.1"
	var field := find_child("IPField", true, false) as LineEdit
	if field and field.text != "":
		ip = field.text
	NetworkManager.initialize_client(ip, 7777)
	get_tree().change_scene_to_file("res://scenes/Main.tscn")

func _on_update() -> void:
	if UpdateManager.has_update():
		UpdateManager.open_download()
	else:
		UpdateManager.check_update()
	_refresh_update()

func _refresh_update(_code: int = 0, _is_newer: bool = false) -> void:
	_update_status.text = UpdateManager.status_text()
	_update_btn.text = "⬇  ATUALIZAR — v%s disponível" % UpdateManager.latest_name if UpdateManager.has_update() else "🔄  ATUALIZAR"
