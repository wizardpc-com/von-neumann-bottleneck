extends SceneTree

const Cinematic = preload("res://src/ui/cinematic_player.gd")
var failures: Array[String] = []
var checks: int = 0


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	if not OS.get_user_data_dir().replace("\\", "/").contains("VonNeumannBottleneckChecks/"):
		push_error("Run cinematics checks through scripts/verify-project.py with an isolated profile.")
		quit(1)
		return
	var save: String = "user://eligibility.json"
	var bench: String = "user://eligibility_workbench.json"
	_check(Cinematic.new_player(save, bench), "A profile without player records is new.")
	for path: String in [save, save + ".bak", save + ".tmp", bench, bench + ".bak", "user://lab_state.cfg", "user://task_navigation.cfg"]:
		var file := FileAccess.open(path, FileAccess.WRITE)
		file.store_string("invalid or empty progress")
		file.close()
		_check(not Cinematic.new_player(save, bench), "Existing record suppresses opening even if empty, corrupt or backup-only: " + path)
		DirAccess.remove_absolute(path)
	_check(Cinematic.automated_launch(), "Automated launch is recognized.")
	_check(Cinematic.present_once(root, &"opening") == null and not FileAccess.file_exists(Cinematic.HISTORY_PATH), "Automation does not display or consume CGs.")
	_check(Cinematic.present_once(root, &"chapter5_complete") == null and not FileAccess.file_exists(Cinematic.HISTORY_PATH), "Automated chapter-five presentation does not consume history.")
	_check(Cinematic.take_once(&"opening"), "Opening can be consumed once.")
	Cinematic._consumed.clear()
	_check(not Cinematic.take_once(&"opening"), "History persists across a fresh process cache.")
	_check(Cinematic.take_once(&"prologue_complete"), "The two clips have independent history.")
	_check(Cinematic.take_once(&"chapter5_complete"), "Chapter five has independent viewing history.")
	Cinematic._consumed.clear()
	_check(not Cinematic.take_once(&"chapter5_complete"), "Chapter-five history survives a fresh process cache.")
	_check(Cinematic.take_once(&"journey_complete"), "Ending has independent viewing history.")
	Cinematic._consumed.clear()
	_check(not Cinematic.take_once(&"journey_complete"), "Ending history survives a fresh process cache.")
	_check(not Cinematic.take_once(&"unknown"), "Unknown clips do not write history.")
	var history_before: String = FileAccess.get_file_as_string(Cinematic.HISTORY_PATH)
	var global_save: Node = root.get_node("GlobalSave")
	global_save.configure_for_test("user://reset.json", "user://reset_workbench.json")
	var reset: Dictionary = global_save.start_new_game(false)
	_check(bool(reset.get("ok", false)) and FileAccess.get_file_as_string(Cinematic.HISTORY_PATH) == history_before, "New Game preserves viewing history separately from progression.")
	global_save.disk_write_allowed = false
	var origin := Button.new()
	root.add_child(origin)
	for id: StringName in [&"opening", &"prologue_complete", &"chapter5_complete", &"journey_complete"]:
		origin.grab_focus()
		var movie := Cinematic.new()
		movie.clip_id = id
		var ended: Array[bool] = []
		var natural_end: Array[bool] = []
		movie.finished.connect(func() -> void: ended.append(true))
		root.add_child(movie)
		movie.video.finished.connect(func() -> void: natural_end.append(true))
		_check(paused and movie.video.is_playing(), "%s loads and starts with the scene paused." % id)
		_check(movie.video.bus == &"Effects", "%s follows the existing global sound volume and mute bus." % id)
		_check(absf(movie.video.get_stream_length() - float(Cinematic.DURATIONS[id])) < 0.25, "%s has the complete authored runtime." % id)
		for property: Dictionary in movie.video.get_property_list():
			if property.name == "speed_scale":
				movie.video.set("speed_scale", 8.0)
		var deadline: int = Time.get_ticks_msec() + 65000
		while ended.is_empty() and Time.get_ticks_msec() < deadline:
			await process_frame
		_check(ended.size() == 1 and natural_end.size() == 1 and not paused, "%s reaches the decoder's natural end and releases pause exactly once." % id)
		_check(origin.has_focus(), "%s natural end restores the previous keyboard target." % id)
		print("Decoded CG: ", id, " natural_end=", natural_end.size())
		movie.queue_free()
		await process_frame
	origin.grab_focus()
	var skip := Cinematic.new()
	skip.clip_id = &"opening"
	root.add_child(skip)
	await process_frame
	_check(skip.skip_button.has_focus(), "The movie owns keyboard focus during playback.")
	for code: Key in [KEY_F10, KEY_F8]:
		await _key(code)
	_check(not is_instance_valid(root.get_node("WindowMode").settings_layer), "Settings shortcuts stay behind the cinematic.")
	_check(not root.get_node("PlaytestMoments").panel.visible and not root.get_node("OfflineFeedback").backdrop.visible, "Feedback shortcuts stay behind the cinematic.")
	ProjectSettings.set_setting("playtest/offline_tester", true)
	await _key(KEY_F8)
	_check(not root.get_node("OfflineFeedback").backdrop.visible, "Offline tester's polled F8 cannot open a hidden feedback panel.")
	ProjectSettings.set_setting("playtest/offline_tester", false)
	await _key(KEY_ESCAPE)
	_check(not paused and not skip.visible, "Escape skips and releases the modal.")
	_check(origin.has_focus(), "Escape returns keyboard focus to the invoking action.")
	skip.queue_free()
	await process_frame
	paused = true
	var button_skip := Cinematic.new()
	button_skip.clip_id = &"chapter5_complete"
	root.add_child(button_skip)
	await process_frame
	var replacement := Button.new()
	root.add_child(replacement)
	replacement.grab_focus()
	button_skip.skip_button.pressed.emit()
	_check(paused and not button_skip.visible, "Skip button restores a previously paused scene.")
	_check(replacement.has_focus(), "Finishing playback does not steal focus from a newer target.")
	replacement.queue_free()
	button_skip.queue_free()
	await process_frame
	paused = false
	origin.queue_free()
	var invalid := Cinematic.new()
	invalid.clip_id = &"invalid"
	root.add_child(invalid)
	await process_frame
	_check(not paused and not invalid.visible, "Missing media continues without trapping the player.")
	invalid.queue_free()
	await process_frame
	var closing := Cinematic.new()
	closing.clip_id = &"opening"
	root.add_child(closing)
	global_save.request_quit()
	_check(not paused and not closing.visible and global_save._failure_dialog.visible, "A failed save on window close releases CG before opening recovery controls.")
	global_save._failure_dialog.hide()
	closing.queue_free()
	await process_frame
	var autosaving := Cinematic.new()
	autosaving.clip_id = &"chapter5_complete"
	root.add_child(autosaving)
	global_save._show_save_failure()
	_check(not paused and not autosaving.visible and global_save._failure_dialog.visible, "An autosave failure releases CG before opening recovery controls.")
	autosaving.queue_free()
	await process_frame
	global_save._failure_dialog.hide()
	paused = true
	global_save._show_save_failure()
	_check(global_save._failure_dialog.can_process(), "Save recovery remains interactive when another modal owns pause.")
	global_save._choose_rescue_path()
	_check(global_save._failure_export.can_process() and global_save._failure_export.get_parent() == global_save._failure_dialog, "Rescue export is a nested, interactive recovery window while paused.")
	global_save._failure_export.file_selected.emit("user://cinematic-recovery.json")
	var rescued: Variant = JSON.parse_string(FileAccess.get_file_as_string("user://cinematic-recovery.json"))
	_check(rescued is Dictionary and int(rescued.get("recovery_format", 0)) == 1 and rescued.has("progress"), "The recovery picker exports the real recovery document while paused.")
	_check(not global_save.export_rescue(global_save.storage_path), "Recovery export cannot overwrite the actual player save.")
	global_save._failure_export.hide()
	global_save._failure_dialog.hide()
	paused = false
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	for frame: int in range(12):
		await process_frame
	_check(current_scene != null and current_scene.name == "PrototypeHub", "Automated startup enters the real laboratory homepage.")
	_check(FileAccess.get_file_as_string(Cinematic.HISTORY_PATH) == history_before, "Automated startup leaves viewing history unchanged.")
	current_scene.queue_free()
	for frame: int in range(4):
		await process_frame
	if failures.is_empty():
		print("PASS: cinematics ", checks, " checks, including all four complete Godot decoder playbacks")
	else:
		for failure: String in failures:
			push_error(failure)
	quit(0 if failures.is_empty() else 1)


func _key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	Input.parse_input_event(event)
	await process_frame
	event = event.duplicate()
	event.pressed = false
	Input.parse_input_event(event)
	await process_frame


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
