extends "res://tests/test_global_save.gd"
## Sequential windows share chapter Autoloads. Only the per-service hardware state diverges.

class BackupFailureOnce extends "res://src/save/global_save.gd":
	var armed := false
	var saw_temporary := false

	func _remove_file(path: String) -> String:
		if armed and _global_path(path) == _global_path(storage_path + BACKUP_SUFFIX):
			armed = false
			saw_temporary = FileAccess.file_exists(storage_path + TEMP_SUFFIX)
			return "Injected backup removal failure"
		return super._remove_file(path)


func _run() -> void:
	game_mode = root.get_node("GameMode")
	system_chapter = root.get_node("SystemChapter")
	locality_chapter = root.get_node("LocalityChapter")
	game_mode.set_mode(&"game")
	test_directory = "user://global_save_conflicts_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	_empty_window_exit()
	_divergent_progress()
	_explicit_reset()
	_idle_window(false)
	_idle_window(true)
	_idle_primary_damage(false)
	_idle_primary_damage(true)
	_retry_backup_failure()
	for service: Node in services:
		service.free()
	services.clear()
	_reset_chapters()
	_remove_tree(ProjectSettings.globalize_path(test_directory).replace("\\", "/"))
	for failure: String in failures:
		push_error(failure)
	print("PASS: global save conflicts" if failures.is_empty() else "FAIL: global save conflicts (%d)" % failures.size())
	quit(0 if failures.is_empty() else 1)


func _profile(label: String) -> void:
	_reset_chapters()
	var directory := test_directory.path_join(label)
	_assert(DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory)) == OK, "Create isolated profile: " + label)
	save_path = directory.path_join("savegame_v1.json")
	workbench_path = directory.path_join("hardware_workbenches_v1.json")


func _disk() -> Dictionary:
	var files := {}
	for path: String in [save_path, save_path + ".bak", save_path + ".tmp"]:
		if FileAccess.file_exists(path):
			files[path] = FileAccess.get_file_as_bytes(path)
	return files


func _seed_distinct_backup(writer: Node) -> Dictionary:
	writer.load_game()
	writer.game_player_content.mark_completed(&"tutorial")
	_assert(writer.save_game(), "Seed tutorial backup")
	writer.game_player_content = _build_player([&"tutorial", &"half_adder"])
	_assert(writer.save_game(), "Seed HalfAdder primary")
	var committed := _disk()
	# Different progress makes a needless rotation observable even within one second.
	_assert(committed.has(save_path) and committed.has(save_path + ".bak")
		and committed[save_path] != committed[save_path + ".bak"], "Primary and backup must be distinct")
	return committed


func _idle_window(teardown: bool) -> void:
	var label := "idle_exit" if teardown else "idle_save"
	_profile(label)
	var writer = _service()
	var committed := _seed_distinct_backup(writer)
	var idle = _service()
	_assert(idle.load_game() and idle.game_player_content.completed_levels.has(&"half_adder"), label + ": open existing progress")
	if teardown:
		idle._exit_tree()
	else:
		_assert(idle.save_game(), label + ": unchanged ordinary save succeeds")
	_assert(_disk() == committed, label + ": unchanged window preserves all file bytes")
	writer.game_player_content = _build_player([&"tutorial", &"half_adder", &"full_adder"])
	_assert(writer.save_game(), label + ": active writer can advance without a reload")
	var reader = _service()
	_assert(reader.load_game() and reader.game_player_content.completed_levels.has(&"full_adder"), label + ": restart restores the active writer's progress")


func _idle_primary_damage(missing: bool) -> void:
	_profile("missing_primary" if missing else "corrupt_primary")
	var writer = _service()
	var committed := _seed_distinct_backup(writer)
	var idle = _service()
	_assert(idle.load_game(), "Load committed progress before external damage")
	if missing:
		_assert(DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path)) == OK, "Remove only the primary")
	else:
		_write_text(save_path, "{broken")
	var damaged := _disk()
	for attempt: int in 2:
		_assert(not idle.save_game() and not idle.last_error.is_empty(), "Idle save must report a lost primary on attempt %d" % attempt)
		_assert(_disk() == damaged and idle.game_player_content.completed_levels.has(&"half_adder"), "Keep the local recovery state and the original backup")
	_write_text(save_path, committed[save_path].get_string_from_utf8())
	_assert(idle.save_game() and idle.last_error.is_empty() and _disk() == committed, "Restoring the primary allows a clean retry without rotation")


func _retry_backup_failure() -> void:
	_profile("retry_backup")
	var writer := BackupFailureOnce.new()
	writer.configure_for_test(save_path, workbench_path)
	services.append(writer)
	var committed := _seed_distinct_backup(writer)
	writer.game_player_content = _build_player([&"tutorial", &"half_adder", &"full_adder"])
	var local: String = writer.game_player_content.canonical_signature()
	writer.armed = true
	_assert(not writer.save_game() and not writer.last_error.is_empty(), "Backup removal failure is reported")
	_assert(not writer.armed and writer.saw_temporary, "Failure occurs after writing the temporary file")
	var failed := _disk()
	_assert(failed.get(save_path) == committed.get(save_path) and failed.get(save_path + ".bak") == committed.get(save_path + ".bak"),
		"Failed rotation preserves the previous primary and backup")
	_assert(writer.game_player_content.canonical_signature() == local, "Failed rotation retains pending progress in memory")
	_assert(writer.save_game() and writer.last_error.is_empty(), "Same writer can retry without reloading after its own temporary write")
	var retried := _disk()
	_assert(not retried.has(save_path + ".tmp") and retried.get(save_path + ".bak") == committed.get(save_path),
		"Retry installs the pending save and rotates the previous primary once")
	var reader = _service()
	_assert(reader.load_game() and reader.game_player_content.completed_levels.has(&"full_adder"), "Restart restores the retried progress")


func _empty_window_exit() -> void:
	_profile("empty")
	var old = _service()
	var writer = _service()
	_assert(not old.load_game() and not writer.load_game() and _disk().is_empty(), "Both windows open an empty profile")
	writer.game_player_content.mark_completed(&"tutorial")
	_assert(writer.save_game(), "First window earns tutorial")
	writer.game_player_content = _build_player([&"tutorial", &"half_adder"])
	_assert(writer.save_game(), "Same window can advance and save again")
	var committed := _disk()
	_assert(committed.has(save_path) and committed.has(save_path + ".bak"), "Two commits leave a primary and backup")
	_assert(old.save_game() and old.save_game(), "A passive empty window can close without claiming another window's save")
	_assert(_disk() == committed, "Empty window quit save preserves the other window's files")
	old._exit_tree()
	_assert(_disk() == committed and not old.has_resume_progress(), "Empty teardown neither deletes nor adopts the new progress")
	var reader = _service()
	_assert(reader.load_game() and reader.game_player_content.completed_levels.has(&"half_adder"), "New progress survives restart after empty exit")


func _divergent_progress() -> void:
	_profile("divergent")
	var writer = _service()
	writer.load_game()
	writer.game_player_content.mark_completed(&"tutorial")
	_assert(writer.save_game(), "Commit common tutorial baseline")
	var old = _service()
	_assert(old.load_game(), "Second window loads the same tutorial")
	old.game_player_content = _build_player([&"tutorial", &"latch"])
	var local: String = old.game_player_content.canonical_signature()
	writer.game_player_content = _build_player([&"tutorial", &"half_adder"])
	_assert(writer.save_game(), "Other window commits the arithmetic branch")
	var committed := _disk()
	_assert(not old.save_game() and not old.last_error.is_empty(), "Divergent local work reports a save conflict")
	_assert(_disk() == committed, "Conflict preserves primary, backup and temporary bytes")
	_assert(not old.save_game(true) and _disk() == committed, "Forced retry cannot overwrite the new branch")
	_assert(old.game_player_content.canonical_signature() == local and old.game_player_content.completed_levels.has(&"latch"),
		"Rejected saves retain the local latch for rescue")
	_assert(old.load_game() and old.game_player_content.completed_levels.has(&"half_adder")
		and not old.game_player_content.completed_levels.has(&"latch"), "Explicit reload adopts the committed arithmetic branch")
	var idle = _service()
	_assert(idle.load_game(), "Idle window opens the arithmetic branch")
	old.game_player_content = _build_player([&"tutorial", &"half_adder", &"full_adder"])
	_assert(old.save_game(), "Reloaded window can commit further progress")
	committed = _disk()
	_assert(idle.save_game() and idle.save_game() and idle.last_error.is_empty(), "An idle window can close over newer valid progress")
	idle._exit_tree()
	_assert(_disk() == committed, "Idle older window cannot roll back newer progress during teardown")
	var reader = _service()
	_assert(reader.load_game() and reader.game_player_content.completed_levels.has(&"full_adder"), "Further progress survives restart")


func _explicit_reset() -> void:
	_profile("reset")
	var writer = _service()
	writer.load_game()
	writer.game_player_content.mark_completed(&"tutorial")
	_assert(writer.save_game(), "Commit progress before New Game")
	var old = _service()
	_assert(old.load_game(), "Older window sees the previous campaign")
	_assert(writer.start_new_game(false).ok and _disk().is_empty(), "Current owner can explicitly clear progression")
	var previous: String = old.game_player_content.canonical_signature()
	old.save_game()
	_assert(_disk().is_empty(), "An ordinary stale save cannot undo New Game")
	old._exit_tree()
	_assert(_disk().is_empty(), "A stale quit cannot resurrect the reset campaign")
	_assert(old.game_player_content.canonical_signature() == previous, "Reset in another window preserves local memory")
	_assert(not old.load_game() and not old.has_resume_progress(), "Reload acknowledges an explicitly empty profile")
	old.game_player_content.mark_completed(&"tutorial")
	_assert(old.save_game() and FileAccess.file_exists(save_path), "After reload, new progress can be saved normally")
