extends Node

const PlayerContentStateType = preload("res://src/content/player_content_state.gd")
const ReusableComponentType = preload("res://src/circuit/reusable_component.gd")
const LogicCircuitType = preload("res://src/circuit/logic_circuit.gd")
const LogicComponentType = preload("res://src/circuit/logic_component.gd")
const HalfAdderTestBenchType = preload("res://src/circuit/half_adder_test_bench.gd")
const PrologueSimulatorType = preload("res://src/circuit/prologue_simulator.gd")
const PrologueLevelCatalogType = preload("res://src/hardware_foundations/prologue_level_catalog.gd")
const CircuitWorkbenchStoreType = preload("res://src/hardware_foundations/circuit_workbench_store.gd")
const VisualLayout = preload("res://src/hardware_foundations/component_visual_layout.gd")
const Migration = preload("res://src/save/stable_signature_migration.gd")

const SCHEMA_VERSION: int = 2
const WRITER_VERSION: int = 2
const DEFAULT_STORAGE_PATH: String = "user://savegame_v1.json"
const DEFAULT_WORKBENCH_PATH: String = "user://hardware_workbenches_v1.json"
const GAME_NAMESPACE: StringName = &"game"
const TEMP_SUFFIX: String = ".tmp"
const BACKUP_SUFFIX: String = ".bak"
const REUSABLE_KINDS: Array[StringName] = [
	LogicComponentType.KIND_HALF_ADDER,
	LogicComponentType.KIND_FULL_ADDER,
	LogicComponentType.KIND_ALU1,
	LogicComponentType.KIND_SR_LATCH,
	LogicComponentType.KIND_REGISTER1,
	LogicComponentType.KIND_REGISTER4,
	LogicComponentType.KIND_ALU4,
	LogicComponentType.KIND_RAM2X4,
	LogicComponentType.KIND_TINY_COMPUTER,
]

var storage_path: String = DEFAULT_STORAGE_PATH
var workbench_storage_path: String = DEFAULT_WORKBENCH_PATH
var game_player_content = PlayerContentStateType.new()
var last_error: String = ""
var last_warning: String = ""
var disk_write_allowed: bool = true
var loaded_save: bool = false
var _loaded_from_backup: bool = false
var _observed_files: Dictionary = {}
var _saved_game: Dictionary = {}
var _suspend_saves: bool = false
var _signals_bound: bool = false
var _legacy_signatures: bool = false
var recovery_notice: StringName = &""
var recovery_details: String = ""
var _failure_dialog: AcceptDialog
var _failure_export: FileDialog
var _reported_save_error: String = ""
var workbench_write_error: String = ""


func _ready() -> void:
	_bind_persistent_sources()
	var arguments: PackedStringArray = OS.get_cmdline_args()
	arguments.append_array(OS.get_cmdline_user_args())
	if "--reset-local-test-state" in arguments and not OS.has_feature("free_candidate"):
		var reset_result: Dictionary = start_new_game(false)
		if bool(reset_result.get("ok", false)):
			print("Global Game save reset; telemetry exports remain untouched.")
		else:
			push_error("Global Game save reset failed: %s" % String(reset_result.get("error", "unknown error")))
	elif _is_automated_launch(arguments):
		disk_write_allowed = false
	else:
		get_tree().auto_accept_quit = false
		load_game()


func _exit_tree() -> void:
	if not _suspend_saves:
		save_game()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and not get_tree().auto_accept_quit:
		# Persistent candidate scenes own their separate unsaved-session dialog.
		# Their own close notification handles it; do not preempt it with campaign quit.
		if not get_tree().get_nodes_in_group("candidate_quit_owners").is_empty(): return
		request_quit()
	elif what == NOTIFICATION_APPLICATION_PAUSED:
		get_tree().call_group("workspace_owners", "flush_workspace")
		save_game()


func configure_for_test(p_storage_path: String, p_workbench_storage_path: String) -> void:
	storage_path = p_storage_path
	workbench_storage_path = p_workbench_storage_path
	_observed_files.clear()
	_saved_game.clear()
	last_error = ""
	last_warning = ""
	disk_write_allowed = true
	loaded_save = false
	_loaded_from_backup = false
	_suspend_saves = false
	_legacy_signatures = false
	recovery_notice = &""
	recovery_details = ""
	_set_game_player_content(PlayerContentStateType.new())


func load_game() -> bool:
	_suspend_saves = true
	_observed_files = _disk_revision()
	_saved_game.clear()
	last_error = ""
	last_warning = ""
	disk_write_allowed = true
	loaded_save = false
	_loaded_from_backup = false
	recovery_notice = &""
	recovery_details = ""
	_legacy_signatures = false
	_reset_game_domains()
	var result: Dictionary = _read_save(storage_path)
	var status: StringName = StringName(result.get("status", &"corrupt"))
	if status == &"unreadable": return _recovery_failed(result.error)
	if status == &"unknown_schema":
		last_error = String(result.get("error", "Unsupported future save schema."))
		disk_write_allowed = false
		recovery_notice=&"save.recovery.newer"
		_suspend_saves = false
		return false
	if status in [&"missing", &"corrupt"]:
		var backup_result: Dictionary = _read_save(storage_path + BACKUP_SUFFIX)
		var backup_status: StringName = StringName(backup_result.get("status", &"corrupt"))
		if backup_status == &"unreadable": return _recovery_failed(backup_result.error)
		if status == &"missing" and FileAccess.file_exists(storage_path + TEMP_SUFFIX):
			# A crash between the rotation and install renames leaves no primary.
			# Keep both originals before a normal save can reuse the temporary path.
			var temporary := _read_save(storage_path + TEMP_SUFFIX)
			if temporary.status == &"unreadable": return _recovery_failed(temporary.error)
			if temporary.status == &"unknown_schema" or backup_status == &"unknown_schema":
				_recovery_failed("Unsupported interrupted global save version.")
				recovery_notice = &"save.recovery.newer"
				return false
			if temporary.status != &"ok" and backup_status != &"ok":
				return _recovery_failed("No valid interrupted global save snapshot.")
			for path: String in [storage_path + TEMP_SUFFIX, storage_path + BACKUP_SUFFIX]:
				var preserved := Migration.preserve_file(path)
				if not preserved.ok: return _recovery_failed(preserved.error)
				if not preserved.path.is_empty(): recovery_details += preserved.path + "\n"
			if temporary.status == &"ok":
				result = temporary
				last_warning = "Recovered the interrupted global save temporary file."
		if result.status != &"ok" and backup_status != &"ok":
			if status == &"missing":
				if backup_status != &"missing":
					last_error = String(backup_result.get("error", "Global save backup is corrupt."))
					disk_write_allowed = false
				_suspend_saves = false
				return false
			last_error = String(result.get("error", "Global save is corrupt."))
			disk_write_allowed = false
			_suspend_saves = false
			return false
		if result.status != &"ok":
			if status == &"corrupt":
				var original := Migration.preserve_file(storage_path)
				if not original.ok: return _recovery_failed(original.error)
				recovery_details += original.path + "\n"
			result = backup_result
			_loaded_from_backup = true
			last_warning = "Recovered the previous valid global save backup."
	var snapshot: Dictionary = result.get("data", {})
	_legacy_signatures = int(snapshot.get("signature_version", 1)) == 1
	if _legacy_signatures:
		# Preserve both recovery candidates before either can be rotated by saving.
		for path: String in [storage_path, storage_path + BACKUP_SUFFIX]:
			var backup: Dictionary = Migration.preserve_file(path)
			if not bool(backup.get("ok", false)):
				return _recovery_failed(String(backup.get("error", "Legacy backup failed.")))
			if not String(backup.get("path", "")).is_empty():
				recovery_details += String(backup["path"]) + "\n"
	var workbenches := CircuitWorkbenchStoreType.new(workbench_storage_path)
	if not workbenches.disk_write_allowed:
		return _recovery_failed(workbenches.last_error)
	if not workbenches.migration_backup_path.is_empty():
		recovery_details += workbenches.migration_backup_path + "\n"
	_apply_save(snapshot)
	# Recovered and migrated files still need to be installed on the next write.
	if status == &"ok" and not _legacy_signatures:
		_saved_game = _save_snapshot().game.duplicate(true)
	loaded_save = true
	_suspend_saves = false
	if _legacy_signatures:
		var missing: Array[String] = _missing_progress(snapshot)
		recovery_notice = &"save.recovery.complete" if missing.is_empty() else &"save.recovery.partial"
		if not missing.is_empty():
			last_warning += " Not restored: %s." % ", ".join(missing)
		recovery_details += last_warning
		if not _write_save(_save_snapshot()):
			return _recovery_failed(last_error)
	_legacy_signatures = false
	return has_resume_progress()


func _missing_progress(snapshot: Dictionary) -> Array[String]:
	var missing: Array[String] = []
	var previous: Dictionary = snapshot.get("game", {})
	var current: Dictionary = _save_snapshot()["game"]
	for domain: String in ["hardware", "system", "locality"]:
		if not previous.get(domain) is Dictionary:
			continue
		var requested: Dictionary = _level_set(previous[domain].get("completed_levels", []))
		var restored: Dictionary = _level_set(current[domain].get("completed_levels", []))
		for level: StringName in requested:
			if not restored.has(level):
				missing.append("%s/%s" % [domain, level])
	return missing


func _recovery_failed(error: String) -> bool:
	last_error = error
	recovery_notice = &"save.recovery.failed"
	recovery_details += error
	disk_write_allowed = false
	_suspend_saves = false
	return false


func save_game(force: bool = false) -> bool:
	var success: bool = _save_game_impl(force)
	if not workbench_write_error.is_empty():
		last_error=workbench_write_error
		success=false
	if success:
		_reported_save_error = ""
	elif is_inside_tree() and not _is_automated_launch(OS.get_cmdline_args()) and not _autoload(&"GameMode").is_test_mode():
		if last_error.is_empty(): last_error = "Writing is disabled for this save."
		if _reported_save_error != last_error:
			_reported_save_error = last_error
			call_deferred("_show_save_failure")
	return success

func _save_game_impl(force: bool = false) -> bool:
	for name: StringName in [&"SystemChapter",&"LocalityChapter"]:
		var chapter: Node=_autoload(name)
		if chapter==null: continue
		for workspace: Dictionary in chapter.game_workspaces.values():
			if JSON.stringify(workspace).length()>100000:
				last_error="Workspace exceeds the save size limit; export recovery before shortening it."
				return false
	if storage_path.is_empty():
		return true
	if not disk_write_allowed:
		return false
	var snapshot := _save_snapshot()
	# Repeated close and flush notifications must not rotate a useful backup away.
	if not force and snapshot.game == _saved_game:
		last_error = ""
		return _writer_compatible(false)
	if not force and not has_resume_progress() and not _has_saved_overlap_drafts():
		# A second idle window may still have the empty profile it opened.
		if not loaded_save: return true
		if not _writer_compatible() or not _preserve_pending_save(): return false
		var removal_errors: Array[String] = []
		for path: String in [storage_path, storage_path + TEMP_SUFFIX, storage_path + BACKUP_SUFFIX]:
			var remove_error: String = _remove_file(path)
			if not remove_error.is_empty():
				removal_errors.append(remove_error)
		last_error = ", ".join(removal_errors)
		if removal_errors.is_empty():
			loaded_save = false
			_saved_game.clear()
			_observed_files = _disk_revision()
		return removal_errors.is_empty()
	var success: bool = _write_save(snapshot)
	if success:
		loaded_save = true
	return success


func _has_saved_overlap_drafts() -> bool:
	var overlap := _autoload(&"OverlapChapter")
	var layout := _autoload(&"LayoutChapter")
	var system := _autoload(&"SystemChapter")
	var locality := _autoload(&"LocalityChapter")
	if (system != null and not system.game_workspaces.is_empty()) or (locality != null and not locality.game_workspaces.is_empty()): return true
	return (overlap != null and not overlap.game_drafts.is_empty()) or (layout != null and (not layout.game_drafts.is_empty() or not layout.game_named.is_empty()))


func has_resume_progress() -> bool:
	var system_chapter := _autoload(&"SystemChapter")
	var locality_chapter := _autoload(&"LocalityChapter")
	return (
		not game_player_content.completed_levels.is_empty()
		or (system_chapter != null and not system_chapter.game_completed.is_empty())
		or (locality_chapter != null and not locality_chapter.game_completed.is_empty())
	)


func continue_scene_path() -> String:
	var navigation: Node = _autoload(&"TaskNavigation")
	var recent: bool = navigation!=null and not navigation.last_visited_task.is_empty()
	return "res://src/campaign/task_tree.tscn" if has_resume_progress() or _has_saved_overlap_drafts() or recent else ""

func _disk_revision() -> Dictionary:
	# Compare bytes, since two windows can save within the same timestamp.
	var files := {}
	for path: String in [storage_path, storage_path + BACKUP_SUFFIX, storage_path + TEMP_SUFFIX]:
		files[path] = FileAccess.get_sha256(path) if FileAccess.file_exists(path) else null
	return files


func _writer_compatible(will_write: bool = true) -> bool:
	for path: String in [storage_path, storage_path + BACKUP_SUFFIX, storage_path + TEMP_SUFFIX]:
		var file := _read_save(path)
		if not will_write and path == storage_path and file.status in [&"missing", &"corrupt"] \
				and (has_resume_progress() or _has_saved_overlap_drafts()):
			last_error = _autoload(&"Localization").text(&"save.failure.changed")
			return false
		if file.status == &"unreadable":
			last_error = file.error
			return false
		if file.status == &"unknown_schema":
			disk_write_allowed=false
			last_error="A newer or unknown save requires a compatible game version. Writing is disabled."
			return false
	if will_write and not _observed_files.is_empty() and _observed_files != _disk_revision():
		last_error = _autoload(&"Localization").text(&"save.failure.changed")
		return false
	return true


func start_new_game(clear_game_workbenches: bool) -> Dictionary:
	if not disk_write_allowed or not _writer_compatible():
		return {"ok":false,"workbenches_cleared":false,"error":last_error}
	var overlap := _autoload(&"OverlapChapter")
	var layout := _autoload(&"LayoutChapter")
	var retained_layout: Dictionary = layout.game_snapshot() if layout != null and not clear_game_workbenches else {}
	var retained_drafts: Dictionary = overlap.game_drafts.duplicate(true) if overlap != null and not clear_game_workbenches else {}
	_suspend_saves = true
	var removal_errors: Array[String] = []
	for path: String in [storage_path, storage_path + TEMP_SUFFIX, storage_path + BACKUP_SUFFIX]:
		var remove_error: String = _remove_file(path)
		if not remove_error.is_empty():
			removal_errors.append(remove_error)
	if not removal_errors.is_empty():
		last_error = ", ".join(removal_errors)
		_suspend_saves = false
		return {"ok": false, "workbenches_cleared": false, "error": last_error}
	_observed_files = _disk_revision()
	_saved_game.clear()
	var workbenches_cleared: bool = not clear_game_workbenches
	var workbench_error: String = ""
	if clear_game_workbenches:
		var store := CircuitWorkbenchStoreType.new(workbench_storage_path)
		workbenches_cleared = store.clear_namespace(GAME_NAMESPACE)
		workbench_error = store.last_error if not workbenches_cleared else ""
	_reset_game_domains()
	last_error = workbench_error
	last_warning = ""
	recovery_notice = &""
	recovery_details = ""
	disk_write_allowed = true
	loaded_save = false
	_loaded_from_backup = false
	if overlap != null: overlap.game_drafts = retained_drafts
	if layout != null and not retained_layout.is_empty():
		layout.game_drafts = retained_layout.drafts
		layout.game_named = retained_layout.named
	_suspend_saves = false
	if (not retained_drafts.is_empty() or _has_saved_overlap_drafts()) and not save_game(true):
		return {"ok": false, "workbenches_cleared": workbenches_cleared, "error": last_error}
	return {
		"ok": workbench_error.is_empty(),
		"workbenches_cleared": workbenches_cleared,
		"error": workbench_error,
	}


func _save_snapshot() -> Dictionary:
	var system_chapter := _autoload(&"SystemChapter")
	var locality_chapter := _autoload(&"LocalityChapter")
	return {
		"schema_version": SCHEMA_VERSION,
		"minimum_writer_version": WRITER_VERSION,
		"signature_version": Migration.VERSION,
		"saved_at_utc": Time.get_datetime_string_from_system(true),
		"game": {
			"hardware": game_player_content.manifest_snapshot(),
			"system": system_chapter.game_snapshot() if system_chapter != null else {},
			"locality": locality_chapter.game_snapshot() if locality_chapter != null else {},
			"layout": _autoload(&"LayoutChapter").game_snapshot() if _autoload(&"LayoutChapter") != null else {},
			"overlap": _autoload(&"OverlapChapter").game_snapshot() if _autoload(&"OverlapChapter") != null else {},
		},
	}


func _apply_save(snapshot: Dictionary) -> void:
	var system_chapter := _autoload(&"SystemChapter")
	var locality_chapter := _autoload(&"LocalityChapter")
	var game_value: Variant = snapshot.get("game", {})
	var game: Dictionary = game_value if game_value is Dictionary else {}
	var hardware_value: Variant = game.get("hardware", {})
	var hardware: Dictionary = hardware_value if hardware_value is Dictionary else {}
	_set_game_player_content(_restore_hardware(hardware))
	var hardware_gate_ready: bool = bool(game_player_content.completed_levels.get(&"load_store", false))
	var system_value: Variant = game.get("system", {})
	var system: Dictionary = system_value if system_value is Dictionary else {}
	if _legacy_signatures:
		system = _rebind_legacy_system(system, hardware)
	if system_chapter != null:
		system_chapter.restore_game(system, game_player_content.component_library, hardware_gate_ready)
	var locality_value: Variant = game.get("locality", {})
	var locality: Dictionary = locality_value if locality_value is Dictionary else {}
	if locality_chapter != null:
		locality_chapter.restore_game(
			locality,
			system_chapter != null and bool(system_chapter.game_completed.get(&"bottleneck", false))
		)

	var overlap := _autoload(&"OverlapChapter")
	if overlap != null:
		var value: Variant = game.get("overlap", {})
		overlap.restore_game(value if value is Dictionary else {},
			locality_chapter != null and bool(locality_chapter.game_completed.get(&"capstone", false)))

	var layout := _autoload(&"LayoutChapter")
	if layout != null:
		var value: Variant = game.get("layout", {})
		layout.restore_game(value if value is Dictionary else {},
			locality_chapter != null and bool(locality_chapter.game_completed.get(&"capstone", false)))


func _restore_hardware(manifest: Dictionary):
	var restored = PlayerContentStateType.new()
	if int(manifest.get("schema_version", 0)) != 1:
		return restored
	var requested: Dictionary[StringName, bool] = _level_set(manifest.get("completed_levels", []))
	var designs: Dictionary[StringName, Dictionary] = _design_index(manifest.get("designs", []))
	var catalog := PrologueLevelCatalogType.new()
	var store := CircuitWorkbenchStoreType.new(workbench_storage_path)
	var rejected: Array[String] = []
	for level_id: StringName in catalog.level_ids():
		if not bool(requested.get(level_id, false)):
			continue
		if not _dependencies_completed(level_id, restored.completed_levels, catalog):
			rejected.append(String(level_id))
			continue
		if level_id in [&"tutorial", &"load_store"]:
			restored.mark_completed(level_id)
			continue
		if level_id in [&"selector", &"delay", &"selector4", &"parity", &"alarm"]:
			var verified: bool = false
			for scheme: String in store.workbench_names(GAME_NAMESPACE, level_id):
				var circuit: LogicCircuit = _circuit_from_workbench(store.workbench_snapshot(GAME_NAMESPACE, level_id, scheme))
				if circuit != null and _library_bindings_match(circuit, restored.component_library) \
						and _official_passes(level_id, circuit, restored.component_library, catalog):
					verified = true
					break
			if verified:
				restored.mark_completed(level_id)
			else:
				rejected.append(String(level_id))
			continue
		var reusable = _restore_reusable(level_id, designs, restored.component_library, catalog, store)
		if reusable == null:
			rejected.append(String(level_id))
			continue
		restored.install_reusable(level_id, reusable, catalog)
	if not rejected.is_empty():
		last_warning = "Ignored progression without current provenance: %s." % ", ".join(rejected)
	return restored


func _restore_reusable(
		level_id: StringName,
		designs: Dictionary[StringName, Dictionary],
		library: Dictionary,
		catalog,
		store
	):
	var generated_names: Dictionary[StringName, bool] = {}
	for recipe: Dictionary in catalog.generated_rewards(level_id):
		generated_names[StringName(recipe.get("name", &""))] = true
	var base_rewards: Array[StringName] = []
	for reward_name: StringName in catalog.reward_names(level_id):
		if not generated_names.has(reward_name):
			base_rewards.append(reward_name)
	if base_rewards.size() != 1:
		return null
	var component_name: StringName = base_rewards[0]
	var saved_design: Dictionary = designs.get(component_name, {})
	if (
		saved_design.is_empty()
		or StringName(saved_design.get("source_level", &"")) != level_id
		or String(saved_design.get("source_signature", "")).is_empty()
	):
		return null
	var definition: Dictionary = catalog.definition(level_id, library)
	var behavior_kind: StringName = (
		LogicComponentType.KIND_HALF_ADDER
		if level_id == &"half_adder"
		else StringName(definition.get("seal_kind", &""))
	)
	if (
		behavior_kind.is_empty()
		or StringName(saved_design.get("component_name", &"")) != component_name
		or StringName(saved_design.get("behavior_kind", &"")) != behavior_kind
	):
		return null
	var source_signature: String = String(saved_design.get("source_signature", ""))
	if _legacy_signatures:
		source_signature = Migration.normalize_signature(source_signature)
	for workbench_name: String in store.workbench_names(GAME_NAMESPACE, level_id):
		var circuit: LogicCircuit = _circuit_from_workbench(
			store.workbench_snapshot(GAME_NAMESPACE, level_id, workbench_name)
		)
		if circuit == null or circuit.canonical_signature() != source_signature:
			continue
		if not _library_bindings_match(circuit, library):
			continue
		if not _official_passes(level_id, circuit, library, catalog):
			continue
		var restored = ReusableComponentType.new(component_name, behavior_kind, level_id, circuit)
		var visual: Variant = saved_design.get("visual_snapshot", {})
		if visual is Dictionary and VisualLayout.is_valid(visual, restored.source_signature):
			restored.visual_snapshot = visual.duplicate(true)
		return restored
	return null


func _rebind_legacy_system(system: Dictionary, hardware: Dictionary) -> Dictionary:
	var designs: Dictionary[StringName, Dictionary] = _design_index(hardware.get("designs", []))
	var old_cpu: Array[String] = []
	var new_cpu: Array[String] = []
	var old_ram: String = ""
	var new_ram: String = ""
	for name: StringName in [&"TinyComputer", &"ALU4", &"Register4", &"RAM2x4"]:
		var verified = game_player_content.component_library.get(name)
		var old_signature: String = String(designs.get(name, {}).get("source_signature", ""))
		if verified == null or old_signature.is_empty() or Migration.normalize_signature(old_signature) != verified.source_signature:
			return system
		if name == &"RAM2x4":
			old_ram = old_signature
			new_ram = verified.source_signature
		else:
			old_cpu.append(old_signature)
			new_cpu.append(verified.source_signature)
	old_cpu.sort()
	new_cpu.sort()
	if String(system.get("cpu_source_signature", "")) != "|".join(old_cpu).sha256_text() or String(system.get("ram_source_signature", "")) != old_ram:
		return system
	var result: Dictionary = system.duplicate(true)
	result["cpu_source_signature"] = "|".join(new_cpu).sha256_text()
	result["ram_source_signature"] = new_ram
	return result


func _circuit_from_workbench(snapshot: Dictionary) -> LogicCircuit:
	if int(snapshot.get("schema_version", 0)) != 1:
		return null
	var circuit := LogicCircuitType.new()
	for component_value: Variant in snapshot.get("components", []):
		if not component_value is Dictionary:
			return null
		var component = LogicComponentType.from_dictionary(component_value)
		if component == null or not circuit.add_component(component):
			return null
	for wire_value: Variant in snapshot.get("wires", []):
		if not wire_value is Dictionary:
			return null
		var wire := wire_value as Dictionary
		var diagnostic: Dictionary = circuit.connect_ports_detailed(
			StringName(wire.get("from", wire.get("from_component", &""))),
			int(wire.get("from_port", 0)),
			StringName(wire.get("to", wire.get("to_component", &""))),
			int(wire.get("to_port", 0))
		)
		if not diagnostic.is_empty():
			return null
	return circuit


func _library_bindings_match(circuit: LogicCircuit, library: Dictionary) -> bool:
	for component: LogicComponent in circuit.components.values():
		if component.kind not in REUSABLE_KINDS:
			continue
		var library_name := StringName(component.properties.get("library_name", &""))
		var source_signature: String = String(component.properties.get("source_signature", ""))
		var definition = library.get(library_name)
		if (
			library_name.is_empty()
			or definition == null
			or definition.behavior_kind != component.kind
			or String(definition.source_signature) != source_signature
		):
			return false
	return true


func _official_passes(level_id: StringName, circuit: LogicCircuit, library: Dictionary, catalog) -> bool:
	if level_id == &"half_adder":
		return bool(HalfAdderTestBenchType.new().run_official(circuit).get("passed", false))
	var definition: Dictionary = catalog.definition(level_id, library)
	var steps: Array = definition.get("official_steps", [])
	if definition.is_empty() or steps.is_empty():
		return false
	return bool(PrologueSimulatorType.new().run_sequence(
		circuit, steps, bool(definition.get("allow_feedback", false))
	).get("passed", false))


func _dependencies_completed(level_id: StringName, completed: Dictionary, catalog) -> bool:
	for dependency: StringName in catalog.dependencies(level_id):
		if not bool(completed.get(dependency, false)):
			return false
	return true


func _design_index(source: Variant) -> Dictionary[StringName, Dictionary]:
	var result: Dictionary[StringName, Dictionary] = {}
	if source is Array:
		for design_value: Variant in source:
			if not design_value is Dictionary:
				continue
			var design := design_value as Dictionary
			var component_name := StringName(design.get("component_name", &""))
			if not component_name.is_empty() and not result.has(component_name):
				result[component_name] = design.duplicate(true)
	return result


func _level_set(source: Variant) -> Dictionary[StringName, bool]:
	var result: Dictionary[StringName, bool] = {}
	if source is Array:
		for level_id: Variant in source:
			result[StringName(level_id)] = true
	return result


func _reset_game_domains() -> void:
	_set_game_player_content(PlayerContentStateType.new())
	var system_chapter := _autoload(&"SystemChapter")
	var locality_chapter := _autoload(&"LocalityChapter")
	if system_chapter != null:
		system_chapter.restore_game({}, {}, false)
	if locality_chapter != null:
		locality_chapter.restore_game({}, false)
	var overlap := _autoload(&"OverlapChapter")
	if overlap != null: overlap.restore_game({}, false)
	var layout := _autoload(&"LayoutChapter")
	if layout != null: layout.restore_game({}, false)


func _set_game_player_content(next_state) -> void:
	if _signals_bound and game_player_content != null:
		var old_callback := Callable(self, "_on_persistent_state_changed")
		if game_player_content.persistent_state_changed.is_connected(old_callback):
			game_player_content.persistent_state_changed.disconnect(old_callback)
	game_player_content = next_state
	if _signals_bound:
		var callback := Callable(self, "_on_persistent_state_changed")
		if not game_player_content.persistent_state_changed.is_connected(callback):
			game_player_content.persistent_state_changed.connect(callback)


func _bind_persistent_sources() -> void:
	_signals_bound = true
	_set_game_player_content(game_player_content)
	var callback := Callable(self, "_on_persistent_state_changed")
	var system_chapter := _autoload(&"SystemChapter")
	var locality_chapter := _autoload(&"LocalityChapter")
	if system_chapter != null and not system_chapter.persistent_state_changed.is_connected(callback):
		system_chapter.persistent_state_changed.connect(callback)
	if locality_chapter != null and not locality_chapter.persistent_state_changed.is_connected(callback):
		locality_chapter.persistent_state_changed.connect(callback)

	var overlap := _autoload(&"OverlapChapter")
	if overlap != null and not overlap.persistent_state_changed.is_connected(callback):
		overlap.persistent_state_changed.connect(callback)

	var layout := _autoload(&"LayoutChapter")
	if layout != null and not layout.persistent_state_changed.is_connected(callback):
		layout.persistent_state_changed.connect(callback)


func _on_persistent_state_changed() -> void:
	var game_mode := _autoload(&"GameMode")
	if _suspend_saves or (game_mode != null and game_mode.is_test_mode()):
		return
	save_game()


func _autoload(node_name: StringName) -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	return tree.root.get_node_or_null(NodePath(String(node_name))) if tree != null else null


func _read_save(path: String) -> Dictionary:
	var absolute_path: String = _global_path(path)
	if not FileAccess.file_exists(absolute_path):
		return {"status": &"missing"}
	var file := FileAccess.open(absolute_path, FileAccess.READ)
	if file == null:
		return {"status": &"unreadable", "error": "Could not open global save."}
	var contents := file.get_as_text()
	if file.get_error() not in [OK, ERR_FILE_EOF]:
		return {"status": &"unreadable", "error": "Could not read global save."}
	var parser := JSON.new()
	if parser.parse(contents) != OK:
		return {"status": &"corrupt", "error": "Global save contains invalid JSON."}
	var parsed: Variant = parser.data
	if not parsed is Dictionary:
		return {"status": &"corrupt", "error": "Global save is not a JSON object."}
	var snapshot := parsed as Dictionary
	for marker: String in ["schema_version", "minimum_writer_version", "signature_version"]:
		var version: Variant = snapshot.get(marker, 1)
		if not (version is int or version is float) or float(version) != floorf(float(version)):
			return {"status": &"unknown_schema", "error": "Unsupported global save version marker."}
	var schema_version: int = int(snapshot.get("schema_version", 0))
	if schema_version not in [1, SCHEMA_VERSION] or int(snapshot.get("minimum_writer_version",1)) > WRITER_VERSION:
		return {
			"status": &"unknown_schema",
			"error": "Unsupported global save schema %d." % schema_version,
		}
	if int(snapshot.get("signature_version", 1)) not in [1, Migration.VERSION]:
		return {"status": &"unknown_schema", "error": "Unsupported global save signature version."}
	for key: String in snapshot:
		if key not in ["schema_version","signature_version","saved_at_utc","game","minimum_writer_version"]:
			return {"status":&"unknown_schema","error":"Unknown save fields; writing is disabled."}
	if not snapshot.get("game") is Dictionary:
		return {"status": &"corrupt", "error": "Global save has no Game object."}
	var known_domains: Dictionary = _save_snapshot().game
	for key: String in snapshot.get("game",{}):
		if key not in ["hardware","system","locality","overlap","layout"]:
			return {"status":&"unknown_schema","error":"Unknown chapter data; writing is disabled."}
		var domain: Variant = snapshot.game[key]
		if domain is Dictionary:
			var chapter_version: Variant = domain.get("schema_version", 1)
			if chapter_version != null and (not (chapter_version is int or chapter_version is float) or chapter_version > 1):
				return {"status":&"unknown_schema","error":"Newer chapter schema; writing is disabled."}
			for field: String in domain:
				if not known_domains[key].has(field):
					return {"status":&"unknown_schema","error":"Unknown chapter fields; writing is disabled."}
	# Scan all future-version markers before classifying damage as recoverable.
	for key: String in snapshot.game:
		var chapter: Variant = snapshot.game[key]
		if not chapter is Dictionary:
			return {"status": &"corrupt", "error": "Invalid chapter object: " + key}
		if chapter.get("schema_version", 1) != 1:
			return {"status": &"corrupt", "error": "Invalid chapter version: " + key}
		for field: String in chapter:
			var shape: Variant = known_domains[key][field]
			if (shape is Dictionary or shape is Array) and typeof(chapter[field]) != typeof(shape):
				return {"status": &"corrupt", "error": "Invalid chapter field: " + key + "/" + field}
		for level: Variant in chapter.get("completed_levels", []):
			if not level is String:
				return {"status": &"corrupt", "error": "Invalid completed level in " + key}
	var hardware: Dictionary = snapshot.game.get("hardware", {})
	if hardware.get("schema_version") != 1 or not hardware.get("completed_levels") is Array or not hardware.get("designs") is Array:
		return {"status": &"corrupt", "error": "Invalid hardware manifest."}
	return {"status": &"ok", "data": snapshot.duplicate(true)}


func _preserve_pending_save() -> bool:
	# A valid pending save can coexist with a committed primary or a recovered backup.
	var temporary := storage_path + TEMP_SUFFIX
	if not FileAccess.file_exists(temporary) or _read_save(temporary).status != &"ok": return true
	var preserved := Migration.preserve_file(temporary)
	if not preserved.ok: last_error = preserved.error
	return preserved.ok


func _write_save(snapshot: Dictionary) -> bool:
	if not disk_write_allowed or not _writer_compatible() or not _preserve_pending_save(): return false
	var target: String = _global_path(storage_path)
	var temporary: String = target + TEMP_SUFFIX
	var backup: String = target + BACKUP_SUFFIX
	var directory_error: Error = DirAccess.make_dir_recursive_absolute(target.get_base_dir())
	if directory_error != OK and directory_error != ERR_ALREADY_EXISTS:
		last_error = "Could not create the global save directory."
		return false
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		last_error = "Could not create the temporary global save."
		return false
	var encoded := JSON.stringify(snapshot, "\t", false, true)
	file.store_string(encoded)
	file.flush()
	var write_error: Error=file.get_error()
	file.close()
	if write_error != OK:
		last_error="Writing the temporary global save failed: " + error_string(write_error)
		if _remove_file(temporary).is_empty(): _observed_files[storage_path + TEMP_SUFFIX] = null
		return false
	# Record only our own transaction's changes so an interrupted rotation is retryable.
	if _observed_files.is_empty(): _observed_files = _disk_revision()
	_observed_files[storage_path + TEMP_SUFFIX] = encoded.sha256_text()
	if _disk_revision() != _observed_files:
		last_error = _autoload(&"Localization").text(&"save.failure.changed")
		return false
	if StringName(_read_save(temporary).get("status", &"corrupt")) != &"ok":
		last_error = "Temporary global save validation failed."
		if _remove_file(temporary).is_empty(): _observed_files[storage_path + TEMP_SUFFIX] = null
		return false
	if _loaded_from_backup:
		var corrupt_remove_error: String = _remove_file(target)
		if not corrupt_remove_error.is_empty():
			last_error = corrupt_remove_error
			return false
		_observed_files[storage_path] = null
	elif FileAccess.file_exists(target):
		var stale_backup_error: String = _remove_file(backup)
		if not stale_backup_error.is_empty():
			last_error = stale_backup_error
			return false
		_observed_files[storage_path + BACKUP_SUFFIX] = null
		var backup_error: Error = DirAccess.rename_absolute(target, backup)
		if backup_error != OK:
			last_error = "Could not rotate the previous global save: %s" % error_string(backup_error)
			return false
		_observed_files[storage_path + BACKUP_SUFFIX] = _observed_files[storage_path]
		_observed_files[storage_path] = null
	var replace_error: Error = DirAccess.rename_absolute(temporary, target)
	if replace_error != OK:
		if not FileAccess.file_exists(target) and FileAccess.file_exists(backup):
			if DirAccess.rename_absolute(backup, target) == OK:
				_observed_files[storage_path] = _observed_files[storage_path + BACKUP_SUFFIX]
				_observed_files[storage_path + BACKUP_SUFFIX] = null
		last_error = "Could not install the new global save: %s" % error_string(replace_error)
		return false
	last_error = ""
	_loaded_from_backup = false
	_observed_files[storage_path] = _observed_files[storage_path + TEMP_SUFFIX]
	_observed_files[storage_path + TEMP_SUFFIX] = null
	_saved_game = snapshot.game.duplicate(true)
	return true


func _remove_file(path: String) -> String:
	if path.is_empty():
		return ""
	var absolute_path: String = _global_path(path)
	if not FileAccess.file_exists(absolute_path):
		return ""
	var remove_error: Error = DirAccess.remove_absolute(absolute_path)
	return "" if remove_error == OK else "%s: %s" % [absolute_path, error_string(remove_error)]


func _global_path(path: String) -> String:
	if path.begins_with("user://") or path.begins_with("res://"):
		return ProjectSettings.globalize_path(path).replace("\\", "/")
	return path.replace("\\", "/")


func _is_automated_launch(arguments: PackedStringArray) -> bool:
	if "--script" in arguments or DisplayServer.get_name() == "headless":
		return true
	for argument: String in arguments:
		if argument.begins_with("--capture"):
			return true
	return false


func request_quit() -> void:
	get_tree().call_group("cinematic_playback", "_finish")
	for owner: Node in get_tree().get_nodes_in_group("workspace_owners"):
		if owner.has_method("can_leave_workbench"):
			if not owner.can_leave_workbench(): return
		elif owner.has_method("flush_workspace"):
			owner.flush_workspace()
	if save_game():
		_suspend_saves = true
		get_tree().quit()
	else:
		_show_save_failure()

## A rejected departure must explain the failure even if an earlier autosave
## already reported it. Test workbenches do not mutate Game write-error state.
func report_workbench_departure_failure(error: String) -> void:
	last_error = error
	if not _is_automated_launch(OS.get_cmdline_args()):
		call_deferred("_show_save_failure")


func _show_save_failure() -> void:
	if not is_inside_tree(): return
	get_tree().call_group("cinematic_playback", "_finish")
	if not is_instance_valid(_failure_dialog):
		_failure_dialog=AcceptDialog.new()
		_failure_dialog.process_mode=Node.PROCESS_MODE_ALWAYS
		_failure_dialog.name="SaveFailureDialog"
		_failure_dialog.min_size=Vector2i(520,230)
		get_tree().root.add_child(_failure_dialog)
		_failure_dialog.add_button(_autoload(&"Localization").text(&"save.failure.export"),false,"export")
		_failure_dialog.add_button(_autoload(&"Localization").text(&"save.failure.quit"),false,"quit")
		_failure_dialog.custom_action.connect(func(action: StringName) -> void:
			if action==&"quit":
				_suspend_saves = true
				get_tree().quit()
			elif action==&"export": _choose_rescue_path())
	_failure_dialog.title=_autoload(&"Localization").text(&"save.failure.title")
	_failure_dialog.dialog_text=_autoload(&"Localization").text(&"save.failure.body")+"\n\n"+last_error
	_failure_dialog.ok_button_text=_autoload(&"Localization").text(&"save.failure.stay")
	_failure_dialog.popup_centered()

func _choose_rescue_path() -> void:
	if is_instance_valid(_failure_export): _failure_export.queue_free()
	_failure_export=FileDialog.new()
	_failure_export.process_mode=Node.PROCESS_MODE_ALWAYS
	_failure_export.access=FileDialog.ACCESS_FILESYSTEM
	_failure_export.file_mode=FileDialog.FILE_MODE_SAVE_FILE
	_failure_export.filters=PackedStringArray(["*.json ; Recovery data"])
	_failure_export.current_file="vnb-recovery-"+str(int(Time.get_unix_time_from_system()))+".json"
	_failure_dialog.add_child(_failure_export)
	_failure_export.file_selected.connect(func(path: String) -> void:
		if export_rescue(path):
			_failure_dialog.dialog_text=_autoload(&"Localization").text(&"save.failure.exported")+"\n"+path
		else:
			_failure_dialog.dialog_text=_autoload(&"Localization").text(&"save.failure.export_failed"))
	_failure_export.popup_centered_ratio(0.7)

func export_rescue(path: String) -> bool:
	if path.is_empty(): return false
	var destination: String = _global_path(path).simplify_path()
	for protected: String in [storage_path, workbench_storage_path]:
		var normal: String = _global_path(protected).simplify_path()
		if destination in [normal, normal+".bak", normal+".tmp"]: return false
	get_tree().call_group("workspace_owners", "flush_workspace")
	var data: Dictionary={"recovery_format":1,"progress":_save_snapshot()}
	var current_workbenches: Array = []
	for owner: Node in get_tree().get_nodes_in_group("workspace_owners"):
		if owner.has_method("workbench_recovery_data"): current_workbenches.append(owner.workbench_recovery_data())
	data["current_workbenches"]=current_workbenches
	# Keep rescue separate from normal saves; never bypass a future-writer guard.
	if FileAccess.file_exists(_global_path(workbench_storage_path)):
		data["workbenches_file"]=FileAccess.get_file_as_string(_global_path(workbench_storage_path))
	var file := FileAccess.open(path,FileAccess.WRITE)
	if file==null: return false
	file.store_string(JSON.stringify(data,"\t",false,true));file.flush()
	var success: bool=file.get_error()==OK
	file.close()
	return success
