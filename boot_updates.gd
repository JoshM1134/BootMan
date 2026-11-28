extends Node
## A single Android startup check. Gameplay and saved data never depend on it.

const LOCAL_TAG := "v0.8.0"
const REPO := "JoshM1134/BootMan"
const API_URL := "https://api.github.com/repos/" + REPO + "/releases?per_page=100"
const RELEASE_ROOT := "https://github.com/" + REPO + "/releases/tag/"
const TITLE_SCRIPT := "res://title_menu.gd"
const CREAM := Color("f3e9c9")
const ORANGE := Color("ff884d")
const MINT := Color("8cb6a5")
const DARK := Color("112a2b")
const VERSION_PATTERN := "^v(0|[1-9][0-9]{0,8})\\.(0|[1-9][0-9]{0,8})\\.(0|[1-9][0-9]{0,8})$"

var _root: Node
var _menu_overlay: Control
var _notice: ColorRect
var _detail: Label
var _pending := ""
var _dismissed := false
var _started := false


func _ready() -> void:
	# A scene child's ready runs before the main script builds its menu.
	call_deferred("_wire")


func _wire() -> void:
	_root = get_parent()
	_menu_overlay = _root.get("overlay") as Control
	if is_instance_valid(_menu_overlay):
		_menu_overlay.child_entered_tree.connect(_refresh.unbind(1), CONNECT_DEFERRED)
		_menu_overlay.child_exiting_tree.connect(_refresh.unbind(1), CONNECT_DEFERRED)
		_menu_overlay.visibility_changed.connect(_refresh, CONNECT_DEFERRED)
	if OS.has_feature("android") and not Engine.is_editor_hint() and DisplayServer.get_name() != "headless":
		_check_once()


func _check_once() -> void:
	if _started:
		return
	_started = true
	var request := HTTPRequest.new()
	request.timeout = 7.0
	request.use_threads = true
	request.max_redirects = 0
	request.body_size_limit = 2 * 1024 * 1024
	add_child(request)
	request.request_completed.connect(func(result: int, code: int, reply_headers: PackedStringArray, body: PackedByteArray) -> void:
		_request_completed(result, code, reply_headers, body)
		request.queue_free()
	, CONNECT_ONE_SHOT)
	var headers := PackedStringArray(["Accept: application/vnd.github+json", "User-Agent: Boot-Man-Android/" + LOCAL_TAG.substr(1)])
	if request.request(API_URL, headers, HTTPClient.METHOD_GET) != OK:
		request.queue_free()


func _request_completed(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	# Offline, rate limiting, unexpected redirects, malformed data and timeouts are silent.
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		return
	var parser := JSON.new()
	if parser.parse(body.get_string_from_utf8()) != OK:
		return
	var release := find_newer_release(parser.data, LOCAL_TAG)
	if release.is_empty():
		return
	_pending = release.tag
	_refresh()


static func find_newer_release(payload: Variant, local_tag: String) -> Dictionary:
	if not payload is Array:
		return {}
	var version_re := RegEx.create_from_string(VERSION_PATTERN)
	var current := _parse_tag(local_tag, version_re)
	if current.x < 0:
		return {}
	var best := {}
	for value in payload:
		if not value is Dictionary:
			continue
		var draft: Variant = value.get("draft")
		if not draft is bool or draft:
			continue
		var tag: Variant = value.get("tag_name")
		if not tag is String:
			continue
		var version := _parse_tag(tag, version_re)
		if not _is_newer(version, current):
			continue
		var asset := _matching_apk(value.get("assets"), version)
		if asset.is_empty():
			continue
		best = {"tag": tag, "apk": asset, "url": RELEASE_ROOT + tag}
		current = version
	return best


static func _parse_tag(tag: String, version_re: RegEx) -> Vector3i:
	# Also reject any unconsumed bytes (in particular CR/LF after the final digit).
	var parsed := version_re.search(tag)
	if not parsed or parsed.get_string() != tag:
		return Vector3i(-1, -1, -1)
	return Vector3i(parsed.get_string(1).to_int(), parsed.get_string(2).to_int(), parsed.get_string(3).to_int())


static func _is_newer(a: Vector3i, b: Vector3i) -> bool:
	if a.x != b.x:
		return a.x > b.x
	if a.y != b.y:
		return a.y > b.y
	return a.z > b.z


static func _matching_apk(value: Variant, version: Vector3i) -> String:
	if not value is Array:
		return ""
	var prefix := "Boot-Man-v%d.%d" % [version.x, version.y]
	var full := prefix + ".%d" % version.z
	var allowed := [full + "-debug.apk", full + ".apk"]
	if version.z == 0:
		allowed.append_array([prefix + "-debug.apk", prefix + ".apk"])
	for known in allowed:
		for asset in value:
			if not asset is Dictionary or asset.get("name") != known or asset.get("state") != "uploaded":
				continue
			var size: Variant = asset.get("size")
			if (size is int or size is float) and size > 0:
				return known
	return ""


func _on_title() -> bool:
	if not is_instance_valid(_menu_overlay) or not _menu_overlay.visible or _root.get("mode") != "menu":
		return false
	for child in _menu_overlay.get_children():
		var script: Script = child.get_script()
		if script and script.resource_path == TITLE_SCRIPT:
			return true
	return false


func _refresh() -> void:
	var show_notice := not _pending.is_empty() and not _dismissed and _on_title()
	if show_notice and not is_instance_valid(_notice):
		_build_notice()
	if is_instance_valid(_notice):
		_notice.visible = show_notice


func _build_notice() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	_notice = ColorRect.new()
	_notice.color = Color(0.025, 0.07, 0.08, 0.79)
	_notice.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(_notice)
	_notice.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_notice.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := Panel.new()
	panel.custom_minimum_size = Vector2(624, 346)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.add_theme_stylebox_override("panel", _style(DARK, MINT))
	center.add_child(panel)
	var stripe := ColorRect.new()
	stripe.color = ORANGE
	stripe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stripe.position = Vector2(24, 23)
	stripe.size = Vector2(576, 5)
	panel.add_child(stripe)
	_label(panel, "DEAD LETTER DEPOT   /   DISPATCH", Vector2(24, 46), Vector2(576, 34), 19, MINT)
	_label(panel, "UPDATE AVAILABLE", Vector2(24, 91), Vector2(576, 59), 42, CREAM)
	_detail = _label(panel, "Boot Man %s is ready.\nDownload the Android update on GitHub." % _pending, Vector2(24, 160), Vector2(576, 75), 25, CREAM)
	_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail.size = Vector2(576, 75)
	_button(panel, "Later", Vector2(24, 255), Vector2(192, 67), DARK, CREAM, _later)
	_button(panel, "Update  →", Vector2(231, 255), Vector2(369, 67), ORANGE, DARK, _update)


func _style(fill: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_corner_radius_all(8)
	style.set_border_width_all(2)
	return style


func _label(parent: Control, content: String, pos: Vector2, dimensions: Vector2, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = content
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	label.position = pos
	label.size = dimensions
	return label


func _button(parent: Control, content: String, pos: Vector2, dimensions: Vector2, fill: Color, color: Color, callback: Callable) -> void:
	var button := Button.new()
	button.text = content
	button.add_theme_font_size_override("font_size", 27)
	for state in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
		button.add_theme_color_override(state, color)
	button.add_theme_stylebox_override("normal", _style(fill, MINT))
	button.add_theme_stylebox_override("hover", _style(fill.lightened(0.12), MINT))
	button.add_theme_stylebox_override("pressed", _style(fill.darkened(0.13), MINT))
	button.add_theme_stylebox_override("focus", _style(Color.TRANSPARENT, CREAM))
	button.pressed.connect(callback)
	parent.add_child(button)
	button.position = pos
	button.size = dimensions


func _later() -> void:
	_dismissed = true
	_refresh()


func _update() -> void:
	if _dismissed or _pending.is_empty() or not _on_title():
		return
	# Open the first-party release in the browser only after a deliberate tap.
	# Do not read or open URLs supplied in external JSON, download in-app, or install.
	if _open_release(RELEASE_ROOT + _pending) == OK:
		_later()
	else:
		_detail.text = "Couldn't open your browser. Try again or choose Later."


func _open_release(url: String) -> Error:
	return OS.shell_open(url)
