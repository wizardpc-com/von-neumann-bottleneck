extends SceneTree
## Every real map entry, scene and return destination in Test. No injected progress.
## Signals and the return controller isolate routing from mouse and save-dialog tests.

const TREE := "res://src/campaign/task_tree.tscn"
const OUTPUT := "res://.godot/journey-audit"
const DIMENSIONS := Vector2i(1280, 720)
var failures: int = 0
var visits: int = 0
var capture: bool = false

func _init() -> void:
	call_deferred("run")

func check(value: bool, message: String) -> bool:
	if not value:
		failures += 1
		push_error(message)
	return value

func settle() -> void:
	for frame: int in 6:
		await process_frame

# A geometry observation only. A hidden tab or folded panel can be intentional.
func exposure(control: Control) -> String:
	if not control.is_visible_in_tree(): return "hidden"
	var rect: Rect2 = control.get_global_rect()
	var clip: Rect2 = root.get_visible_rect()
	var ancestor: Node = control.get_parent()
	while ancestor != null:
		if ancestor is Control and ancestor.clip_contents:
			clip = clip.intersection(ancestor.get_global_rect())
		ancestor = ancestor.get_parent()
	if not clip.intersects(rect): return "outside"
	if clip.encloses(rect): return "inside"
	print("PARTIAL ", control.name, " rect=", rect, " clip=", clip)
	return "partial"

# Probe the text actually drawn at compact zoom, including numbering. Skip
# ellipsized strings because the missing suffix is ambiguous by design.
func audit_search(map: Control, locale: String) -> void:
	var zoom: float = map.canvas.magnification
	map.canvas.magnification = 0.60
	var tested: int = 0
	var missed: int = 0
	for row: Dictionary in map.rows:
		map.canvas.set_search(row.title)
		check(row.key in map.canvas.matching_keys(), "Full title missing from search " + row.key)
		var compact: String = map.canvas.node_text_layout(row).title
		if compact.ends_with("…"): continue
		tested += 1
		map.canvas.set_search(compact)
		if not row.key in map.canvas.matching_keys():
			missed += 1
			print("SEARCH_MISS ", JSON.stringify({"locale":locale, "key":row.key, "label":compact, "title":row.title}))
	map.canvas.set_search("")
	map.canvas.magnification = zoom
	print("SEARCH ", locale, " compact misses ", missed, "/", tested)

func visit(task: Dictionary, locale: String) -> void:
	var key: String = task.key
	var nav: Node = root.get_node("TaskNavigation")
	var map: Control = current_scene as Control
	if not check(map != null and map.scene_file_path == TREE, "Map missing before " + key): return
	map.canvas.task_selected.emit(key)
	await settle()
	if not check(map.selected.key == key and not map.enter_button.disabled, "Unavailable Test task " + key): return
	var title: String = map.detail_title.text
	check(exposure(map.enter_button) == "inside", "Map Enter clipped " + locale + "/" + key)
	map.enter_button.pressed.emit()
	await settle()
	if not check(is_instance_valid(current_scene) and current_scene.scene_file_path != TREE, "No destination for " + key): return
	var card: Control = current_scene.get("journey_context")
	if is_instance_valid(card):
		check(card.last_task == key and card.english == (locale == "en"), "Wrong task or language " + key)
		check(not card.base_action.is_empty() and not card.verify_label.text.is_empty(), "Missing guidance " + key)
		var action: Control = card.live_label if card.live_label.visible else card.action_label
		if task.domain == "creation": action = current_scene.next_step_label
		var receipt := {"key":key, "title":title, "locale":locale, "action":exposure(action),
			"verify":exposure(card.verify_label), "host":card.last_task}
		print("JOURNEY ", JSON.stringify(receipt))
		if capture:
			await RenderingServer.frame_post_draw
			var path: String = OUTPUT.path_join(locale + "-" + key.replace("/", "-") + ".png")
			var frame: Image = root.get_texture().get_image()
			if check(frame.get_size() == DIMENSIONS, "Unexpected frame size " + str(frame.get_size()) + " " + path):
				check(frame.save_png(path) == OK, "Capture failed " + path)
	else:
		check(false, "Missing context for " + key)
	if key == "service/one_plan":
		await audit_multiselect(current_scene, locale)
	if not check(nav.return_to_tree(), "Return refused for " + key): return
	await settle()
	if not check(is_instance_valid(current_scene) and current_scene.scene_file_path == TREE, "Return failed " + key): return
	check(current_scene.selected.key == key and current_scene.detail_title.text == title, "Selection lost " + key)
	visits += 1

# Probe both modifiers using viewport events. Do not emulate a physical trackpad
# or the OS's handling of Control-click as a secondary click.
func audit_multiselect(host: Control, locale: String) -> void:
	var groups: ItemList = host.group_list
	if not check(groups.item_count >= 2, "Missing service groups"): return
	for modifier: String in ["Ctrl", "Meta"]:
		groups.deselect_all()
		for index: int in 2:
			var point: Vector2 = groups.get_global_transform_with_canvas() * groups.get_item_rect(index).get_center()
			var motion := InputEventMouseMotion.new()
			motion.position = point
			motion.global_position = point
			root.push_input(motion,true)
			for down: bool in [true,false]:
				var click := InputEventMouseButton.new()
				click.position = point
				click.global_position = point
				click.button_index = MOUSE_BUTTON_LEFT
				click.ctrl_pressed = index == 1 and modifier == "Ctrl"
				click.meta_pressed = index == 1 and modifier == "Meta"
				click.pressed = down
				root.push_input(click,true)
				await process_frame
			if index == 0: check(groups.get_selected_items() == PackedInt32Array([0]), "Failed to reset service selection")
		var selected: PackedInt32Array = groups.get_selected_items()
		print("MULTI ", OS.get_name(), " ", locale, " ", modifier, " selected=", selected, " guide=", host.group_selection.text)
		if modifier == ("Meta" if OS.get_name() == "macOS" else "Ctrl"):
			check(selected == PackedInt32Array([0,1]), "Platform multiselect failed")

func run() -> void:
	if not check(OS.get_user_data_dir().replace("\\","/").contains("VonNeumannBottleneckChecks/"), "Requires isolated verifier profile"):
		quit(1)
		return
	capture = "--journey-audit-capture" in OS.get_cmdline_user_args()
	if capture and not check(DisplayServer.get_name() != "headless" and DirAccess.make_dir_recursive_absolute(OUTPUT) == OK, "Requires renderer and output directory"):
		quit(1)
		return
	var nav: Node = root.get_node("TaskNavigation")
	var save: Node = root.get_node("GlobalSave")
	var before: String = save.game_player_content.canonical_signature()
	check(root.get_node("GameMode").set_mode(&"test"), "Cannot enter Test")
	ProjectSettings.set_setting("game/edition", "test")
	root.content_scale_size = DIMENSIONS
	if capture:
		# A macOS fullscreen transition can finish after the first resize.
		await settle()
		for attempt: int in 5:
			if root.mode != Window.MODE_WINDOWED:
				root.mode = Window.MODE_WINDOWED
			await create_timer(1.0).timeout
			root.min_size = Vector2i.ZERO
			root.size = DIMENSIONS
			for frame: int in 12: await process_frame
			print("CAPTURE attempt=", attempt, " mode=", root.mode, " root=", root.size, " texture=", root.get_texture().get_size())
			if root.size == DIMENSIONS and root.get_texture().get_size() == Vector2(DIMENSIONS): break
		if not check(root.size == DIMENSIONS and root.get_texture().get_size() == Vector2(DIMENSIONS), "Window did not settle at 1280x720"):
			quit(1)
			return
	else:
		root.size = DIMENSIONS
	for locale: String in ["zh_CN", "en"]:
		root.get_node("Localization").set_locale(locale)
		check(change_scene_to_file(TREE) == OK, "Cannot open map")
		await settle()
		audit_search(current_scene, locale)
		var rows: Array[Dictionary] = nav.journey_tasks()
		var visited: Dictionary = {}
		for task: Dictionary in rows:
			await visit(task, locale)
			visited[task.key] = true
		check(visited.size() == 60, "Expected 60 distinct tasks " + locale)
		for task: Dictionary in nav.journey_tasks():
			check(not task.completed, "Visits granted progress " + str(task.key))
	await audit_test_tutorial(nav)
	check(save.game_player_content.canonical_signature() == before, "Game content changed in Test")
	check(visits == 120, "Incomplete round trips")
	print(("PASS: " if failures == 0 else "FAIL: ") + "bilingual Test map round trips %d/120" % visits)
	quit(0 if failures == 0 else 1)

# Compare an earned in-scene Test result with the map's own read-only view.
# Whether Test should retain it after leaving is an integration decision.
func audit_test_tutorial(nav: Node) -> void:
	if not check(nav.enter("hardware_foundations/tutorial"), "Tutorial re-entry failed"): return
	await settle()
	var host: Control = current_scene as Control
	host._on_connection_request(&"A_IN", 0, &"NOT_1", 0)
	host._on_connection_request(&"NOT_1", 0, &"LAMP", 0)
	host.input_a_button.button_pressed = true
	host._run_debug()
	host._on_disconnection_request(&"NOT_1", 0, &"LAMP", 0)
	host._on_connection_request(&"NOT_1", 0, &"LAMP", 0)
	await settle()
	var earned: bool = host.completed_levels.get(&"tutorial", false)
	check(earned, "Five tutorial actions must earn Test completion")
	host._open_campaign_map()
	await settle()
	if check(current_scene != null and current_scene.scene_file_path == TREE, "Tutorial map return failed"):
		check(current_scene.selected.key == "hardware_foundations/tutorial", "Wrong tutorial return target")
		print("TEST_TUTORIAL host=", earned, " map=", current_scene.selected.completed, " title=", current_scene.detail_title.text)
