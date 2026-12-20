extends SceneTree
## Run in a fresh verification copy with game/edition="test". Indices are
## one-based in live map order. No test fixture grants unlocks or progress.
const HUB := "res://src/ui/prototype_hub.tscn"
const MAP := "res://src/campaign/task_tree.tscn"
const SCENES := {
	"hardware_foundations":"res://src/hardware_foundations/hardware_foundations.tscn",
	"chapter_1":"res://src/system_lab/system_lab.tscn",
	"chapter_2":"res://src/ui/main.tscn",
	"chapter_3":"res://src/overlap_chapter/overlap_chapter.tscn",
	"chapter_4":"res://src/layout_chapter/layout_chapter.tscn",
	"representation":"res://experiments/representation_region/region.tscn",
	"service":"res://experiments/service_plan/lab.tscn",
	"prediction":"res://experiments/prediction/lab.tscn",
	"creation":"res://experiments/creation/workbench.tscn",
}
const BACK := {
	"hardware_foundations":"_open_campaign_map", "chapter_1":"_open_map",
	"chapter_2":"_show_chapter_map", "chapter_3":"_show_map", "chapter_4":"_leave",
}
const PROTECTED := ["savegame_v1.json", "representation-session.json",
	"service-session.json", "creation-candidate/session.json"]
var first := 1
var count := 0
var locale := "zh_CN"
var passed := 0
var step := "setup"
var deadline := 0
var failed := false
var expected := {}
var baseline: Dictionary
var resume_key: String
var nav: Node
var save: Node


func _init() -> void:
	var directory := OS.get_user_data_dir().replace("\\", "/").simplify_path()
	var custom := str(ProjectSettings.get_setting("application/config/custom_user_dir_name", ""))
	if (DisplayServer.get_name() != "headless"
			or not ProjectSettings.get_setting("application/config/use_custom_user_dir", false)
			or not custom.begins_with("VonNeumannBottleneckChecks/")
			or custom.split("/", false).size() < 3 or not directory.ends_with("/" + custom)
			or ProjectSettings.get_setting("game/edition", "") != "test"):
		_fail("requires headless isolated VonNeumannBottleneckChecks/<run>/<suite> Test project")
		return
	for arg: String in OS.get_cmdline_user_args():
		var value := arg.get_slice("=", 1)
		if arg.count("=") != 1:
			_fail("invalid argument " + arg)
			return
		if arg.begins_with("--locale=") and value in ["zh_CN", "en"]:
			locale = value
		elif arg.begins_with("--start=") and value.is_valid_int() and int(value) > 0:
			first = int(value)
		elif arg.begins_with("--count=") and value.is_valid_int() and int(value) > 0:
			count = int(value)
		else:
			_fail("invalid argument " + arg)
			return
	if count == 0: count = 61 - first
	if first > 60 or count > 61 - first:
		_fail("range outside 1..60")
		return
	_stage("startup")
	_run.call_deferred()


func _stage(label: String) -> void:
	step = label
	deadline = Time.get_ticks_msec() + 30000
	print("JOURNEY ", locale, " ", step)


func _process(_delta: float) -> bool:
	if not failed and deadline > 0 and Time.get_ticks_msec() > deadline:
		_fail("timeout")
	return false


func _fail(reason: String) -> void:
	if failed: return
	failed = true
	var path := current_scene.scene_file_path if is_instance_valid(current_scene) else "<none>"
	print("FAIL: verify-journey-entries ", locale, " ", step, " scene=", path,
		" passed=", passed, "/", count, " ", reason)
	quit(1)


func _arrive(path: String) -> bool:
	for frame: int in 600:
		await process_frame
		if current_scene == null or current_scene.scene_file_path != path: continue
		for settle: int in 6: await process_frame
		if current_scene != null and current_scene.scene_file_path == path: return true
		break
	_fail("transition timeout or unstable scene, expected " + path)
	return false


func _clean() -> bool:
	for file: String in PROTECTED:
		if FileAccess.file_exists("user://" + file) or FileAccess.file_exists("user://" + file + ".bak"):
			_fail("unexpected persisted file " + file)
			return false
	if save._save_snapshot().game != baseline or nav.last_visited_task != resume_key:
		_fail("Game progress or Continue changed")
		return false
	for row: Dictionary in nav.journey_tasks():
		if row.completed or row.get("evidence_status", "") == "unavailable":
			_fail("unexpected completion or unreadable evidence " + str(row.key))
			return false
	return true


func _read_catalog() -> Array[String]:
	var keys: Array[String] = []
	var file := FileAccess.open("res://docs/verification/20261021-narrative/task-mapping.csv", FileAccess.READ)
	if file == null:
		_fail("missing independent task mapping")
		return keys
	file.get_csv_line()
	while not file.eof_reached():
		var fields := file.get_csv_line()
		if fields.size() < 2: continue
		var domain := fields[1].get_slice("/", 0)
		if not expected.has(domain): expected[domain] = []
		expected[domain].append(fields[1])
	for row: Dictionary in current_scene.get("rows"):
		if not row.unlocked or row.completed or keys.has(row.key) or not expected.get(row.domain, []).has(row.key):
			_fail("invalid map entry " + str(row.key))
			return []
		keys.append(row.key)
	if keys.size() != 60: _fail("expected 60 distinct tasks, got " + str(keys.size()))
	return keys


func _identity(domain: String) -> String:
	match domain:
		"hardware_foundations", "chapter_1", "chapter_2":
			return domain + "/" + str(current_scene.get("current_level_id"))
		"chapter_3", "chapter_4":
			return domain + "/" + str(current_scene.get("level"))
	var index: int = current_scene.get("task")
	return expected[domain][index] if index >= 0 and index < expected[domain].size() else "invalid index " + str(index)


func _back_button(domain: String) -> Button:
	if not BACK.has(domain):
		return current_scene.find_child("Journey" if domain == "creation" else "CandidateHome", true, false) as Button
	for node: Node in current_scene.find_children("*", "Button", true, false):
		var button := node as Button
		if button.disabled or not button.pressed.is_connected(Callable(current_scene, BACK[domain])): continue
		if button.is_visible_in_tree(): return button
	return null


func _escape() -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = KEY_ESCAPE
		event.physical_keycode = KEY_ESCAPE
		event.pressed = pressed
		root.push_input(event, true)
		await process_frame


func _leave_tutorial() -> bool:
	var host := current_scene
	var demo := host.get("operation_demo") as Control
	if demo != null and demo.is_visible_in_tree() and demo.get("running"):
		await _escape()
		if not is_instance_valid(host) or current_scene != host or host.get("current_level_id") != &"tutorial":
			_fail("first Escape left the tutorial while the demo was active")
			return false
		if is_instance_valid(demo) and (demo.get("running") or demo.is_visible_in_tree()):
			_fail("first Escape did not dismiss the tutorial demo")
			return false
	await _escape()
	return true


func _run() -> void:
	nav = root.get_node("TaskNavigation")
	save = root.get_node("GlobalSave")
	var mode := root.get_node("GameMode")
	if not mode.is_test_mode() or not mode.edition_locked() or mode.developer_tools_enabled():
		_fail("expected locked Test edition")
		return
	root.get_node("Localization").set_locale(locale)
	if root.get_node("Localization").current_locale() != locale:
		_fail("locale mismatch")
		return
	baseline = save._save_snapshot().game.duplicate(true)
	resume_key = nav.last_visited_task
	if not _clean(): return
	if change_scene_to_file(HUB) != OK:
		_fail("cannot launch laboratory")
		return
	if not await _arrive(HUB): return
	var lab := current_scene.get_node_or_null("Laboratory")
	if lab == null:
		_fail("laboratory missing")
		return
	var local := current_scene.find_child("SharingLocalOnly", true, false) as Button
	if local != null and local.is_visible_in_tree():
		print("STARTUP dismiss local-only prompt with Escape")
		await _escape()
		if is_instance_valid(local) and local.is_visible_in_tree():
			_fail("startup sharing prompt still open")
			return
	lab.emit_signal("journey_requested")
	if not await _arrive(MAP): return
	var keys := _read_catalog()
	if failed: return
	for i: int in range(first - 1, first - 1 + count):
		var key := keys[i]
		var domain := key.get_slice("/", 0)
		var label := "%02d %s " % [i + 1, key]
		_stage(label + "select")
		current_scene.get("canvas").emit_signal("task_selected", key)
		await process_frame
		var enter := current_scene.get("enter_button") as Button
		if current_scene.get("selected").get("key", "") != key or enter == null or enter.disabled or not enter.is_visible_in_tree():
			_fail("map selection or Enter unavailable")
			return
		_stage(label + "enter")
		enter.pressed.emit()
		if not await _arrive(SCENES[domain]): return
		var actual := _identity(domain)
		var card := current_scene.get("journey_context") as Node
		if actual != key or card == null or card.get("last_task") != key or card.get("english") != (locale == "en") or not nav.pending.is_empty():
			_fail("host=" + actual + " card=" + str(card.get("last_task") if card != null else null) + " pending=" + str(nav.pending))
			return
		if not _clean(): return
		_stage(label + "return")
		var back := _back_button(domain)
		if key == "hardware_foundations/tutorial":
			if not await _leave_tutorial(): return
		elif back != null and not back.disabled and back.is_visible_in_tree():
			back.pressed.emit()
		else:
			_fail("no visible enabled map return control")
			return
		# Selecting a different contract can dirty the session before any edits.
		if current_scene != null and domain in ["representation", "service", "creation"]:
			var dialogs := {"representation":"UnsavedSessionDialog", "service":"UnsavedServiceDialog", "creation":"LeaveProtection"}
			var dialog := current_scene.find_child(dialogs[domain], true, false) as ConfirmationDialog
			if dialog != null and dialog.visible:
				print("DISCARD ", key)
				dialog.custom_action.emit(&"discard")
		elif current_scene != null and domain == "prediction":
			var confirm := current_scene.get_node_or_null("LeavePredictionDialog") as ConfirmationDialog
			if confirm != null and confirm.visible: confirm.confirmed.emit()
		if not await _arrive(MAP): return
		if current_scene.get("selected").get("key", "") != key:
			_fail("returned to wrong map selection " + str(current_scene.get("selected").get("key", "")))
			return
		if not _clean(): return
		passed += 1
		print("ENTRY_OK ", label, passed, "/", count)
	deadline = 0
	print("PASS: verify-journey-entries ", locale, " start=", first, " passed=", passed, "/", count)
	quit(0)
