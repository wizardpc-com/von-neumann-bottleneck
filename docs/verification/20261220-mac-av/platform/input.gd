extends SceneTree
## Native renderer, synthetic viewport input only. No OS hooks or clipboard use.
const Lab = preload("res://src/lab/lab_home.gd")
var checks := 0
var failures := 0
var language := ""

func _init() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	checks += 1
	print("OK " if ok else "FAIL ", language, " ", message)
	if not ok: failures += 1

func settle(count: int = 5) -> void:
	for frame: int in count: await process_frame

func key(code: Key, character: int = 0) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.unicode = character if down else 0
		event.pressed = down
		root.push_input(event, true)
		await process_frame

func click(point: Vector2, button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	var move := InputEventMouseMotion.new()
	move.position = point
	move.global_position = point
	root.push_input(move, true)
	await process_frame
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.global_position = point
		event.button_index = button
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if down and button == MOUSE_BUTTON_LEFT else 0
		event.pressed = down
		root.push_input(event, true)
		await physics_frame
	await settle()

func type_sample(field: LineEdit, label: String) -> void:
	check(field.has_focus() and field.is_visible_in_tree(), label + " has keyboard focus")
	await key(KEY_A, 97)
	await key(KEY_NONE, 0x7f13)
	await key(KEY_NONE, 0x5b58)
	check(field.has_focus() and field.text == "a缓存", label + " receives three Unicode scalars")
	await key(KEY_BACKSPACE)
	check(field.text == "a缓", label + " removes one scalar on Backspace")
	# A committed string may travel separately from individual key events.
	# Deliver only fixed test text and log boolean routing results.
	if root.has_method("push_text_input"):
		root.call("push_text_input", "总线")
		await settle(2)
		var delivered := field.text.contains("总线")
		print("TEXT ", label, " embedded=", field.get_viewport() != root, " root_commit=", delivered, " replaced=", field.text == "总线", " focused=", field.has_focus())
		if not delivered and field.get_viewport() != root:
			field.get_viewport().call("push_text_input", "总线")
			await settle(2)
			print("TEXT ", label, " embedded_commit=", field.text.contains("总线"), " replaced=", field.text == "总线")
		check(delivered, label + " receives root viewport text commit")
	else:
		print("SKIP No public viewport text dispatch on this engine")

func test_map() -> void:
	var map := current_scene
	if map == null or map.scene_file_path != root.get_node("TaskNavigation").MAP_SCENE:
		check(false, "Map opens via terminal mouse")
		return
	var canvas: Control = map.canvas
	var point := canvas.get_global_rect().get_center()
	var local := canvas.size * 0.5
	var initial: float = canvas.magnification
	var anchor: Vector2 = (local - canvas.pan) / initial
	var pinch := InputEventMagnifyGesture.new()
	pinch.position = point
	pinch.factor = 1.1 if initial < 1.45 else 0.9
	root.push_input(pinch, true)
	await settle()
	check(is_equal_approx(canvas.magnification, initial * pinch.factor), "Map pinch changes scale")
	var after: Vector2 = (local - canvas.pan) / canvas.magnification
	check(after.distance_to(anchor) < 0.1, "Pinch keeps world point under cursor")
	var before: Vector2 = canvas.pan
	var pan := InputEventPanGesture.new()
	pan.position = point
	pan.delta = Vector2(1.25, -0.75)
	root.push_input(pan, true)
	await settle()
	check(canvas.pan.distance_to(before - pan.delta * 18) < 0.1, "Map receives fractional two-axis pan")
	var scale: float = canvas.magnification
	await click(point, MOUSE_BUTTON_WHEEL_UP if scale < 1.5 else MOUSE_BUTTON_WHEEL_DOWN)
	check(not is_equal_approx(scale, canvas.magnification), "Map wheel changes scale")
	var field: LineEdit = map.search
	await click(field.get_global_rect().get_center())
	await type_sample(field, "Map search")

func visit() -> void:
	root.get_node("Localization").set_locale(language)
	change_scene_to_file("res://src/ui/prototype_hub.tscn")
	await settle(16)
	var lab := current_scene.get_node("Laboratory") as Lab
	if lab.room_focus:
		lab.leave_terminal()
		await settle(10)
	print("Native window=", root.size, " logical=", root.get_visible_rect().size, " scale=", root.get_stretch_transform().get_scale(), " foreground=", root.has_focus())
	var screen: MeshInstance3D = lab.room._screen
	var point: Vector2 = lab.room.camera.unproject_position(screen.to_global(screen.get_aabb().get_center()))
	point *= lab.room.size / Vector2(lab.room.viewport.size)
	await click(lab.room.get_global_transform_with_canvas() * point)
	check(lab.room_focus and lab.terminal.visible, "Mouse opens terminal through glass")
	if not lab.room_focus: return
	await key(KEY_ESCAPE)
	await settle()
	check(lab.room.visible and not lab.room_focus, "Escape returns to room")
	await key(KEY_ENTER)
	await settle()
	check(lab.room_focus and lab.terminal.visible, "Enter wakes terminal")
	var original := root.gui_get_focus_owner()
	await key(KEY_TAB)
	var next := root.gui_get_focus_owner()
	check(next != null and next != original and lab.terminal.is_ancestor_of(next), "Tab advances within terminal")
	var button := lab.terminal.secondary.get_node("TerminalHandbook") as Button
	await click(button.get_global_rect().get_center())
	var book: Control = current_scene.terminology_handbook
	check(book.is_open() and lab.terminal_pages.active(), "Mouse opens embedded handbook")
	if not book.is_open(): return
	await type_sample(book.search_edit, "Embedded handbook search")
	await key(KEY_ESCAPE)
	await settle()
	check(not book.is_open() and lab.room_focus and lab.terminal.visible, "Escape closes only handbook")
	if book.is_open(): return
	button = lab.terminal.secondary.get_node("TerminalJourney") as Button
	await click(button.get_global_rect().get_center())
	await create_timer(0.3).timeout
	await settle(10)
	await test_map()

func _run() -> void:
	if not OS.get_user_data_dir().replace("\\", "/").contains("VonNeumannBottleneckChecks/") or DisplayServer.get_name() == "headless":
		push_error("Use a rendered isolated verification project")
		quit(1)
		return
	ProjectSettings.set_setting("game/reduced_motion", true)
	for locale: String in ["zh_CN", "en"]:
		language = locale
		await visit()
	if current_scene != null: current_scene.queue_free()
	await settle(12)
	print("PASS: " if failures == 0 else "FAIL: ", "native viewport input, checks=", checks, " failures=", failures)
	quit(0 if failures == 0 else 1)
