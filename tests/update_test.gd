extends SceneTree

const Updates = preload("res://boot_updates.gd")
const EXPECTED_URL := "https://github.com/JoshM1134/BootMan/releases/tag/v0.10.0"

class FakeOpener extends Updates:
	var opened: Array[String] = []
	var outcome: Error = OK
	func _open_release(url: String) -> Error:
		opened.append(url)
		return outcome

func _initialize() -> void:
	call_deferred("run")


func apk(filename: String, state := "uploaded", size := 1048576) -> Dictionary:
	return {"name": filename, "state": state, "size": size,
		"browser_download_url": "https://malicious.example/unrelated.apk"}


func release(tag: String, assets: Array, draft := false, prerelease := true) -> Dictionary:
	return {"tag_name": tag, "assets": assets, "draft": draft, "prerelease": prerelease,
		"body": "[Untrusted release notes](https://malicious.example)",
		"html_url": "https://malicious.example/"}


func find_button(node: Node, label: String) -> Button:
	if node is Button and node.text.begins_with(label):
		return node
	for child in node.get_children():
		var button := find_button(child, label)
		if button:
			return button
	return null


func run() -> void:
	var good := release("v0.10.0", [apk("Boot-Man-v0.10-debug.apk")])
	var payload := [
		release("v0.6.0", [apk("Boot-Man-v0.6-debug.apk")]),
		release("v0.9.0", [apk("Boot-Man-v0.9-debug.apk")], false, false),
		good,
		release("v8.1.0", [apk("Boot-Man-v8.1-debug.apk", "starter")]),
		release("v8.1.0", [apk("Boot-Man-v8.1-debug.apk", "uploaded", 0)]),
		release("v8.3.0", [apk("Boot-Man-v8.2-debug.apk")]),
		release("v8.4.1", [apk("Boot-Man-v8.4-debug.apk")]),
		release("v8.6.0", [apk("Boot-Man-FPS-v8.6-debug.apk")]),
		release("v8.7.0", [apk("Boot-Man-v8.7-debug.apk.exe")]),
		release("v8.8.0", [apk("Boot-Man-v8.8/Fake-debug.apk")]),
		release("v8.9.0", [apk("Boot-Man-v8.9-debug.apk")], true),
		release("v8.10.0/../../malicious.example", [apk("Boot-Man-v8.10-debug.apk")]),
		release("v8.11.0\n", [apk("Boot-Man-v8.11-debug.apk")]),
		release("v08.12.0", [apk("Boot-Man-v8.12-debug.apk")]),
		release("v8.13.0-beta", [apk("Boot-Man-v8.13-debug.apk")]),
		release("v888888888888888.1.0", [apk("Boot-Man-v8.1-debug.apk")]),
		{"tag_name": "v10.0.0", "assets": [apk("Boot-Man-v10.0-debug.apk")]},
		{"tag_name": "v9.0.0", "draft": "false", "assets": [apk("Boot-Man-v9.0-debug.apk")]},
		null,
	]
	var selected := Updates.find_newer_release(payload, Updates.LOCAL_TAG)
	assert(selected.tag == "v0.10.0" and selected.apk == "Boot-Man-v0.10-debug.apk")
	assert(selected.url == EXPECTED_URL)
	assert(Updates.find_newer_release(payload, "v0.10.0").is_empty())
	assert(Updates.find_newer_release(payload, "v1.0.0").is_empty())
	assert(Updates.find_newer_release(payload, "0.6.0").is_empty())
	assert(Updates.find_newer_release({}, Updates.LOCAL_TAG).is_empty())
	var major_patch := Updates.find_newer_release([
		release("v0.50.0", [apk("Boot-Man-v0.50-debug.apk")]),
		release("v1.2.4", [apk("Boot-Man-v1.2.4.apk")]),
		release("v1.2.3", [apk("Boot-Man-v1.2.3-debug.apk")]),
	], Updates.LOCAL_TAG)
	assert(major_patch.tag == "v1.2.4")

	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var included := main.get_node("BootUpdates")
	assert(included.get_child_count() == 0, "No networking in the desktop/headless test runner.")
	assert(not included._started)
	var fake := FakeOpener.new()
	main.add_child(fake)
	await process_frame
	var body := JSON.stringify(payload).to_utf8_buffer()
	fake._request_completed(HTTPRequest.RESULT_TIMEOUT, 200, [], body)
	fake._request_completed(HTTPRequest.RESULT_SUCCESS, 403, [], body)
	fake._request_completed(HTTPRequest.RESULT_SUCCESS, 429, [], body)
	fake._request_completed(HTTPRequest.RESULT_SUCCESS, 302, [], body)
	fake._request_completed(HTTPRequest.RESULT_SUCCESS, 200, [], "{bad JSON".to_utf8_buffer())
	assert(fake.get_child_count() == 0 and fake.opened.is_empty())

	# A slow response in gameplay is deferred until the real title comes back, not Help.
	main._help()
	fake._request_completed(HTTPRequest.RESULT_SUCCESS, 200, [], body)
	await process_frame
	assert(fake._notice == null)
	main._start()
	await process_frame
	assert(fake._notice == null)
	main._menu()
	await process_frame
	assert(fake._notice.visible and fake.opened.is_empty())
	assert(fake._detail.text.contains("v0.10.0") and not fake._detail.text.contains("malicious"))
	fake.outcome = ERR_CANT_OPEN
	find_button(fake._notice, "Update").pressed.emit()
	assert(fake.opened == [EXPECTED_URL] and fake._notice.visible)
	assert(fake._detail.text == "Couldn't open your browser. Try again or choose Later.")
	fake.outcome = OK
	find_button(fake._notice, "Update").pressed.emit()
	assert(fake.opened == [EXPECTED_URL, EXPECTED_URL] and not fake._notice.visible)
	main._start()
	await process_frame
	main._menu()
	await process_frame
	assert(not fake._notice.visible)

	# A separate app session: Later suppresses re-show across title transitions without opening anything.
	var later_case := FakeOpener.new()
	main.add_child(later_case)
	await process_frame
	later_case._request_completed(HTTPRequest.RESULT_SUCCESS, 200, [], body)
	assert(later_case._notice.visible and later_case.opened.is_empty())
	main._help()
	await process_frame
	assert(not later_case._notice.visible)
	main._menu()
	await process_frame
	assert(later_case._notice.visible)
	find_button(later_case._notice, "Later").pressed.emit()
	main._start()
	await process_frame
	main._menu()
	await process_frame
	assert(not later_case._notice.visible and later_case.opened.is_empty())

	print("PASS: Android-only startup guard; numeric release precedence; known uploaded nonempty APK; draft, redirect, invalid and offline response filters; title-only prompt; no untrusted URLs; Update and Later flows")
	quit()
