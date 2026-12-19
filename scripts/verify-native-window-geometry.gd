extends SceneTree

var failures: Array[String] = []

func _init() -> void:
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		push_error(message)

func run() -> void:
	if DisplayServer.get_name() == "headless" or not OS.get_user_data_dir().replace("\\", "/").contains("VonNeumannBottleneckChecks/"):
		push_error("Native display and isolated verification profile required")
		quit(2)
		return
	var mode: Node = root.get_node("WindowMode")
	await create_timer(1.0).timeout
	if OS.get_name() == "Windows":
		mode._save_window_geometry()
		var initial := ConfigFile.new()
		check(initial.load("user://presentation.cfg") == OK and not initial.has_section_key("window", "position"),
				"Fresh fullscreen startup should not invent a window position")
	var usable: Rect2i = DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
	var preferred: Vector2i = mode._minimum_pixels()
	var expected_minimum := Vector2i(mini(preferred.x, int(usable.size.x * 0.9)), mini(preferred.y, int(usable.size.y * 0.9)))
	check(root.min_size == expected_minimum, "Root Window minimum must match configured native minimum")
	mode._windowed_size = Vector2i(1280, 720)
	mode._windowed_position = usable.position + Vector2i(30, 50)
	mode._has_windowed_rect = true
	var maximum := Vector2i(maxi(1280, int(usable.size.x * 0.9)), maxi(720, int(usable.size.y * 0.9)))
	var expected_size := Vector2i(clampi(1280, mini(preferred.x, usable.size.x), mini(maximum.x, usable.size.x)), clampi(720, mini(preferred.y, usable.size.y), mini(maximum.y, usable.size.y)))
	var expected_position := Vector2i(clampi(usable.position.x + 30, usable.position.x, usable.end.x - expected_size.x), clampi(usable.position.y + 50, usable.position.y, usable.end.y - expected_size.y))
	mode._leave_fullscreen()
	if OS.get_name() == "Windows":
		var inset := DisplayServer.window_get_position() - DisplayServer.window_get_position_with_decorations()
		var frame := DisplayServer.window_get_size_with_decorations() - DisplayServer.window_get_size()
		expected_size = expected_size.min(usable.size - frame)
		expected_position = mode._windowed_position.clamp(usable.position + inset, usable.end + inset - frame - expected_size)
	check(root.size == expected_size, "Windowed restore uses the expected clamped dimensions")
	check(root.position == expected_position, "Windowed move must synchronize root Window immediately")
	# The next presentation setting must not see stale fullscreen dimensions.
	check(root.size == DisplayServer.window_get_size(), "Windowed resize must synchronize root Window immediately")
	var restored_size: Vector2i = expected_size
	mode._configure_minimum_window()
	check(root.size == restored_size, "Applying minimum size must preserve the just-restored windowed size")
	await create_timer(1.0).timeout
	check(root.size == DisplayServer.window_get_size(), "Settled windowed native and root sizes agree")
	mode._enter_fullscreen()
	await create_timer(1.0).timeout
	check(mode.is_fullscreen(), "Fullscreen transition completes")
	check(root.size == DisplayServer.window_get_size(), "Settled fullscreen native and root sizes agree")
	mode._leave_fullscreen()
	await create_timer(1.0).timeout
	check(not mode.is_fullscreen(), "Windowed return completes")
	check(root.size == restored_size, "Fullscreen round trip retains the remembered windowed size")
	if OS.get_name() == "Windows":
		await verify_windows_restore(mode)
	if failures.is_empty():
		print("PASS: native root minimum, immediate geometry synchronization and fullscreen round-trip retention")
	quit(0 if failures.is_empty() else 1)


func verify_windows_restore(mode: Node) -> void:
	var settings := ConfigFile.new()
	settings.set_value("window", "fullscreen", false)
	settings.set_value("window", "size", Vector2i(1600, 900))
	for screen: int in range(DisplayServer.get_screen_count()):
		var work := DisplayServer.screen_get_usable_rect(screen)
		for position: Vector2i in [work.position, work.end - Vector2i.ONE]:
			settings.set_value("window", "position", position)
			mode._restore_window_geometry(settings)
			for frame: int in range(8): await process_frame
			var outer := Rect2i(DisplayServer.window_get_position_with_decorations(),
					DisplayServer.window_get_size_with_decorations())
			print("Screen ", screen, " work area ", work, " restored frame ", outer)
			check(root.mode == Window.MODE_WINDOWED and work.encloses(outer),
					"Restore must keep the entire frame on the saved screen")
			mode.toggle_fullscreen()
			for frame: int in range(8): await process_frame
	mode._save_window_geometry()
	root.mode = Window.MODE_MINIMIZED
	for frame: int in range(5): await process_frame
	check(root.mode == Window.MODE_MINIMIZED, "Minimize reached the native window")
	mode._save_window_geometry()
	var persisted := ConfigFile.new()
	check(persisted.load("user://presentation.cfg") == OK and persisted.get_value("window", "fullscreen", false),
			"Minimizing must not overwrite the last fullscreen preference")
