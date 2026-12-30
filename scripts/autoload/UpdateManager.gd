## UpdateManager — autoload. Checks a remote version.json and powers the menu's
## "ATUALIZAR" button. Keep VERSION_CODE in sync with export_presets.cfg
## (version/code + version/name) — if they diverge, `has_update()` never fires.
## Publish: bump both, re-export, then put the same numbers in version.json.
extends Node

signal update_available(latest_code: int, latest_name: String)
signal update_checked(latest_code: int, is_newer: bool)

const VERSION_CODE := 2
const VERSION_NAME := "1.0.1"
## Edit these two URLs to your real repo / release page.
const CHECK_URL := "https://raw.githubusercontent.com/lloupp/countergodot/main/version.json"
const DOWNLOAD_URL := "https://github.com/lloupp/countergodot/releases/latest"

var latest_code := VERSION_CODE
var latest_name := VERSION_NAME
var download_url := DOWNLOAD_URL
var checking := false
var last_error := ""

func _ready() -> void:
	# Non-blocking: menu calls check_update() itself; this keeps the singleton ready.
	pass

func has_update() -> bool:
	return latest_code > VERSION_CODE

func status_text() -> String:
	if checking:
		return "Verificando atualização..."
	if has_update():
		return "Nova versão disponível: v%s!" % latest_name
	if latest_code > 0:
		return "Atualizado — você está na versão mais recente (v%s)." % VERSION_NAME
	return "Versão local v%s (code %d)." % [VERSION_NAME, VERSION_CODE]

func open_download() -> void:
	if has_update() or download_url != "":
		OS.shell_open(download_url if download_url != "" else DOWNLOAD_URL)

## GET version.json -> {version_code, version_name, download_url}. Falls back to the
## bundled res://version.json when offline (so the button still works in the editor).
func check_update() -> void:
	if checking:
		return
	checking = true
	last_error = ""
	var req := HTTPRequest.new()
	req.timeout = 5.0
	add_child(req)
	req.request_completed.connect(_on_done.bind(req))
	req.request(CHECK_URL, ["Accept: application/json"])

func _on_done(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray, req: HTTPRequest) -> void:
	checking = false
	if result == 0 and code >= 200 and code < 300:
		_parse(body.get_string_from_utf8())
	elif ResourceLoader.exists("res://version.json"):
		_parse(FileAccess.get_file_as_string("res://version.json"))
	else:
		last_error = "offline"
		req.queue_free()
		update_checked.emit(latest_code, false)

func _parse(text: String) -> void:
	var data: Variant = JSON.parse_string(text)
	if data is Dictionary and int(data.get("version_code", VERSION_CODE)) >= 0:
		latest_code = int(data["version_code"])
		latest_name = str(data.get("version_name", VERSION_NAME))
		download_url = str(data.get("download_url", DOWNLOAD_URL))
		if has_update():
			update_available.emit(latest_code, latest_name)
	update_checked.emit(latest_code, has_update())
