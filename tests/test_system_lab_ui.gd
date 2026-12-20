extends SceneTree

const UiTypographyType = preload("res://src/ui/ui_typography.gd")

var failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	preload("res://src/lab/lab_features.gd").classic = true # verifies the classic Home/tutorial surfaces
	preload("res://src/lab/lab_features.gd").core_journey = true
	var game_mode: Node = root.get_node("GameMode")
	var chapter: Node = root.get_node("SystemChapter")
	var game_cpu_source: String = String(chapter.get("cpu_source_signature"))
	var game_ram_source: String = String(chapter.get("ram_source_signature"))
	game_mode.call("set_mode", &"game")
	var hub_scene: PackedScene = load("res://src/ui/prototype_hub.tscn")
	var hub: Control = hub_scene.instantiate()
	root.add_child(hub)
	for _hub_frame: int in range(2):
		await process_frame
	_assert(not ResourceLoader.exists("res://src/demo/demo_menu.tscn") and root.get_node_or_null("DemoProgress") == null and hub.get("mainline_button") == null, "The removed eight-task fork must have no loadable menu, progress autoload or hub entry.")
	var navigation: Node = root.get_node("TaskNavigation")
	var journey: Control = load(navigation.MAP_SCENE).instantiate(); root.add_child(journey)
	journey.call("_select", "chapter_1/assembly")
	_assert((navigation.call("tasks") as Array).size() == 40 and journey.get("selected").get("key", "") == "chapter_1/assembly", "The shared journey preserves all forty core tasks and the exact Chapter 1 target.")
	_assert((journey.get("enter_button") as Button).disabled and not navigation.call("enter", "chapter_1/assembly"), "Game mode must gate the actual Chapter 1 task until the prologue provenance handoff.")
	journey.queue_free(); await process_frame
	hub.call("_open_hub_navigation")
	_assert(hub.get("terminology_handbook") != null, "Chapter selection must expose the shared terminology handbook.")
	var save_actions: Control = hub.get("save_actions")
	var continue_button: Button = hub.get("continue_button")
	var new_game_button: Button = hub.get("new_game_button")
	_assert(
		save_actions.visible and continue_button.disabled and new_game_button.visible,
		"A fresh Game-mode hub must show New Game and a disabled Continue without exposing false progress."
	)
	new_game_button.pressed.emit()
	await process_frame
	_assert(
		(hub.get("new_game_overlay") as Control).visible
		and not (hub.get("new_game_clear_workbenches") as CheckBox).button_pressed,
		"New Game must require explicit confirmation and preserve Game workbenches by default."
	)
	hub.call("_close_new_game_confirmation")
	var hub_fullscreen: Control = hub.get("fullscreen_button")
	_assert(hub.get_global_rect().encloses(hub_fullscreen.get_global_rect()), "The unified hub must keep its fullscreen action completely on screen.")
	game_mode.call("set_mode", &"test")
	await process_frame
	journey = load(navigation.MAP_SCENE).instantiate(); root.add_child(journey)
	journey.call("_select", "chapter_1/assembly")
	_assert(not (journey.get("enter_button") as Button).disabled, "Test mode must expose the actual Chapter 1 task immediately.")
	journey.queue_free(); await process_frame
	_assert(not save_actions.visible, "Test mode must hide player-facing Continue/New Game controls from the QA session.")
	_assert(not bool(chapter.call("capture_prologue", {})), "Test mode must not fabricate or overwrite Game-mode prologue provenance.")
	current_scene = hub
	(hub.find_child("HubBrowseJourney", true, false) as Button).pressed.emit()
	for frame: int in range(6): await process_frame
	await _check_journey_route("chapter_1/assembly", "assembly")
	chapter.call("reset_test_progress")

	var scene: PackedScene = load("res://src/system_lab/system_lab.tscn")
	await _check_mission_pager(scene)
	chapter.call("reset_test_progress")
	var main: Control = scene.instantiate()
	root.add_child(main)
	for _frame: int in range(5):
		await process_frame
	_assert(main.get("terminology_handbook") != null, "Chapter 1 must expose the shared terminology handbook.")
	var clock_period_control: SpinBox = main.get("clock_period_control")
	_assert(
		clock_period_control != null
		and clock_period_control.name == "PlaybackFrequencyControl"
		and is_equal_approx(clock_period_control.value, 2.0)
		and clock_period_control.suffix == "Hz",
		"Chapter 1 must expose the shared editable playback-frequency control."
	)
	clock_period_control.value = 10.0
	_assert(is_equal_approx(float(main.get("clock_period_seconds")), 0.1), "Chapter 1 playback Hz must update presentation duration only.")

	var map_view = main.get("map_view")
	var map_buttons: Dictionary = map_view.get("level_buttons")
	_assert(map_buttons.size() == 7, "Chapter map must expose five original investigations and two optional tasks.")
	for button: Button in map_buttons.values():
		_assert(not button.disabled, "Test mode must unlock every system chapter level.")
	_assert(
		String(chapter.get("cpu_source_signature")) == game_cpu_source
		and String(chapter.get("ram_source_signature")) == game_ram_source,
		"Test provenance must not overwrite player Game-mode source signatures."
	)

	main.call("_start_level", &"assembly")
	await process_frame
	var graph: GraphEdit = main.get("graph")
	_assert(graph.get_connection_list().is_empty(), "Assembly must begin laid out but unwired.")
	main.call("_run_official")
	var missing_routes: String = (main.get("test_status_label") as Label).text
	_assert("RAM → BUS" in missing_routes and "BUS → CPU" in missing_routes, "A failed assembly run must name the two read-back segments instead of only reporting a missing-route count.")
	main.call("_auto_connect")
	await process_frame
	_assert(graph.get_connection_list().size() == 6, "Standard wiring must visibly create the six authoritative typed routes.")
	_assert(main.call("_topology_from_graph").is_valid(), "The simulation topology must be exported from the displayed graph.")
	_assert(graph.connection_lines_thickness == 0.0 and float(graph.get("settled_wire_thickness")) >= 6.0, "Chapter 1 must hide the native duplicate stroke and draw one player-colored route.")
	var system_port_image: Image = main.theme.get_icon("port", "GraphNode").get_image()
	_assert(system_port_image.get_width() == 24 and system_port_image.get_used_rect().size.x <= 13, "Chapter 1 ports must use the same compact visual disk without shrinking their GraphEdit interaction canvas.")
	var backward_route_found: bool = false
	for connection: Dictionary in graph.get_connection_list():
		var route_curve: PackedVector2Array = graph.call("connection_curve", connection)
		if route_curve.size() != 6 or route_curve[0].x <= route_curve[-1].x:
			continue
		var from_node: GraphNode = graph.get_node(NodePath(String(connection["from_node"])))
		var to_node: GraphNode = graph.get_node(NodePath(String(connection["to_node"])))
		var from_rect: Rect2 = graph.call("displayed_node_rect", from_node)
		var to_rect: Rect2 = graph.call("displayed_node_rect", to_node)
		var device_bottom: float = maxf(from_rect.end.y, to_rect.end.y)
		_assert(route_curve[2].y > device_bottom and route_curve[3].y > device_bottom, "Reverse-flow data must route below both devices instead of crossing their visible surfaces.")
		backward_route_found = true
	_assert(backward_route_found, "The read-data lane must exercise the explicit reverse-flow route.")
	var first_connection: Dictionary = graph.get_connection_list()[0]
	var first_curve: PackedVector2Array = graph.call("connection_curve", first_connection)
	var color_hover := InputEventMouseMotion.new()
	color_hover.position = first_curve[first_curve.size() / 2]
	graph.call("_gui_input", color_hover)
	main.call("_set_active_system_wire_color", 4)
	main.call("_color_hovered_system_wire", false)
	_assert(graph.call(
		"get_connection_color_index",
		first_connection["from_node"], first_connection["from_port"],
		first_connection["to_node"], first_connection["to_port"]
	) == 4, "The visible Chapter 1 palette must recolor the exact hovered route segment.")
	var first_lane: StringName = main.call("_system_connection_lane", first_connection)
	main.call("_set_active_system_wire_color", 5)
	main.call("_color_hovered_system_wire", true)
	var colored_lane_members: int = 0
	for connection: Dictionary in graph.get_connection_list():
		if main.call("_system_connection_lane", connection) != first_lane:
			continue
		_assert(graph.call(
			"get_connection_color_index",
			connection["from_node"], connection["from_port"],
			connection["to_node"], connection["to_port"]
		) == 5, "Ctrl+E semantics must recolor every displayed segment in the hovered request/write/read lane.")
		colored_lane_members += 1
	_assert(colored_lane_members == 2, "Every Chapter 1 logical lane must contain the two real CPU–Bus and Bus–RAM segments.")
	main.call("_save_level_session")
	var session: Dictionary = (main.get("level_sessions") as Dictionary)[main.call("_level_session_key", &"assembly")]
	var saved_custom_color: bool = false
	for connection: Dictionary in session.get("connections", []):
		saved_custom_color = saved_custom_color or int(connection.get("color_index", -1)) == 5
	_assert(saved_custom_color, "Chapter 1 session state must preserve player-selected route colors separately from topology evidence.")

	graph.scroll_offset = Vector2(240.0, 160.0)
	var scroll_before_pan: Vector2 = graph.scroll_offset
	_key_down(main, KEY_D)
	_assert(graph.scroll_offset.is_equal_approx(scroll_before_pan), "Chapter 1 WASD input must not use fixed-distance key-repeat jumps.")
	for _pan_slice: int in range(15):
		main.call("_process", 1.0 / 60.0)
	_key_up(main, KEY_D)
	_assert(is_equal_approx(graph.scroll_offset.x - scroll_before_pan.x, 180.0), "Chapter 1 held-key camera motion must be smooth and frame-delta based.")
	var scroll_after_pan_release: Vector2 = graph.scroll_offset
	main.call("_process", 0.25)
	_assert(graph.scroll_offset.is_equal_approx(scroll_after_pan_release), "Chapter 1 key release must stop camera movement immediately.")
	_key_down(main, KEY_D)
	main.call("_notification", MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT)
	main.call("_process", 0.10)
	_key_up(main, KEY_D)
	_assert(graph.scroll_offset.is_equal_approx(scroll_after_pan_release), "Chapter 1 application focus loss must clear held movement state.")
	_key_down(main, KEY_A)
	main.call("_process", 0.25)
	_key_up(main, KEY_A)
	_assert(graph.scroll_offset.is_equal_approx(scroll_before_pan), "Opposite Chapter 1 camera motion must restore the view without moving hardware; before=%s after=%s." % [scroll_before_pan, graph.scroll_offset])
	main.call("_open_instrument", &"program")
	var program_editor: CodeEdit = main.get("editor")
	program_editor.grab_focus()
	_key_down(main, KEY_D)
	main.call("_process", 0.10)
	_key_up(main, KEY_D)
	_assert(graph.scroll_offset.is_equal_approx(scroll_before_pan), "Chapter 1 program editing must not move the canvas with WASD.")
	var system_focus_click := InputEventMouseButton.new()
	system_focus_click.button_index = MOUSE_BUTTON_LEFT
	system_focus_click.pressed = true
	main.call("_on_system_graph_gui_input", system_focus_click)
	_key_down(main, KEY_D)
	main.call("_process", 0.10)
	_key_up(main, KEY_D)
	_assert(graph.scroll_offset.x > scroll_before_pan.x and root.gui_get_focus_owner() == graph, "Clicking the Chapter 1 canvas after program editing must restore responsive WASD immediately.")
	graph.scroll_offset = Vector2.ZERO
	await process_frame

	var device_nodes: Dictionary = main.get("device_nodes")
	var device_surfaces: Dictionary = main.get("device_surfaces")
	for child: Node in (device_nodes[&"CPU"] as GraphNode).get_children():
		if child is Label:
			_assert((child as Label).mouse_filter == Control.MOUSE_FILTER_IGNORE, "Chapter 1 labels must pass left-drag gestures through to the whole movable device body.")
	var cpu_rect: Rect2 = graph.call("displayed_node_rect", device_nodes[&"CPU"])
	var bus_rect: Rect2 = graph.call("displayed_node_rect", device_nodes[&"BUS"])
	_drag_select(graph, cpu_rect.position - Vector2(32.0, 20.0), bus_rect.end + Vector2(4.0, 4.0), false)
	_assert((device_nodes[&"CPU"] as GraphNode).selected and (device_nodes[&"BUS"] as GraphNode).selected and not (device_nodes[&"RAM"] as GraphNode).selected, "Chapter 1 empty-canvas marquee selection must match the prologue replacement-selection rule.")
	_assert(bool((device_surfaces[&"CPU"] as Control).get("selection_active")), "A selected Chapter 1 device must highlight its actual procedural surface.")
	var shift_toggle := InputEventMouseButton.new()
	shift_toggle.button_index = MOUSE_BUTTON_LEFT
	shift_toggle.pressed = true
	shift_toggle.shift_pressed = true
	shift_toggle.position = (device_nodes[&"BUS"] as GraphNode).size * 0.5
	main.call("_on_system_device_gui_input", shift_toggle, &"BUS")
	_assert((device_nodes[&"CPU"] as GraphNode).selected and not (device_nodes[&"BUS"] as GraphNode).selected, "Shift-click must toggle one Chapter 1 device without clearing the rest of the selection.")

	main.call("_set_selected_system_devices", [&"CPU", &"BUS"] as Array[StringName])
	var cpu_position_before: Vector2 = (device_nodes[&"CPU"] as GraphNode).position_offset
	var bus_position_before: Vector2 = (device_nodes[&"BUS"] as GraphNode).position_offset
	main.call("_on_system_begin_node_move")
	(device_nodes[&"CPU"] as GraphNode).position_offset += Vector2(34.0, 18.0)
	(device_nodes[&"BUS"] as GraphNode).position_offset += Vector2(34.0, 18.0)
	main.call("_on_system_end_node_move")
	_shortcut(main, KEY_Z)
	_assert((device_nodes[&"CPU"] as GraphNode).position_offset.is_equal_approx(cpu_position_before) and (device_nodes[&"BUS"] as GraphNode).position_offset.is_equal_approx(bus_position_before), "Ctrl+Z history must restore a moved Chapter 1 selection as one edit.")
	_shortcut(main, KEY_Y)
	_assert((device_nodes[&"CPU"] as GraphNode).position_offset.is_equal_approx(cpu_position_before + Vector2(34.0, 18.0)) and (device_nodes[&"BUS"] as GraphNode).position_offset.is_equal_approx(bus_position_before + Vector2(34.0, 18.0)), "Ctrl+Y history must reapply the complete selected-group movement.")
	main.call("_save_level_session")
	var moved_session: Dictionary = (main.get("level_sessions") as Dictionary)[main.call("_level_session_key", &"assembly")]
	_assert((moved_session.get("positions", {}) as Dictionary).get("CPU", Vector2.ZERO).is_equal_approx(cpu_position_before + Vector2(34.0, 18.0)), "Chapter 1 level sessions must retain the player's final component layout.")
	_assert(not moved_session.has("editor_history") and not moved_session.has("redo_history"), "Chapter 1 sessions must not persist the operation chain.")

	_shortcut(main, KEY_A)
	_assert((main.call("_selected_system_device_ids") as Array).size() == 3, "Ctrl+A must select all three Chapter 1 system devices.")
	_key(main, KEY_DELETE)
	_assert(graph.get_connection_list().is_empty() and device_nodes.size() == 3, "Delete must clear routes incident to selected fixed system slots without making CPU, Bus, or RAM unrecoverable.")
	main.call("_undo_system_edit")
	_assert(graph.get_connection_list().size() == 6, "One Undo must restore all routes removed from a Chapter 1 selection.")

	var cpu_center: Vector2 = graph.call("displayed_node_rect", device_nodes[&"CPU"]).get_center()
	_right_drag_erase(graph, [cpu_center])
	_assert(graph.get_connection_list().size() == 3 and device_nodes.has(&"CPU"), "Right-clicking a fixed Chapter 1 device must remove its three incident routes while preserving the typed slot.")
	main.call("_undo_system_edit")
	_assert(graph.get_connection_list().size() == 6, "One Undo must atomically restore routes removed by a right-button device stroke.")

	var erase_connection: Dictionary = graph.get_connection_list()[0]
	var erase_curve: PackedVector2Array = graph.call("connection_curve", erase_connection)
	var erase_segment: int = _longest_path_segment(erase_curve)
	var erase_start: Vector2 = erase_curve[erase_segment]
	var erase_finish: Vector2 = erase_curve[erase_segment + 1]
	var erase_midpoint: Vector2 = erase_start.lerp(erase_finish, 0.5)
	var erase_normal: Vector2 = (erase_finish - erase_start).orthogonal().normalized()
	_right_drag_erase(graph, [erase_midpoint + erase_normal * 10.0])
	_assert(graph.get_connection_list().size() == 6, "The Chapter 1 eraser must use the cursor tip, not the broader hover radius.")
	_right_drag_erase(graph, [erase_midpoint])
	_assert(graph.get_connection_list().size() == 5, "Touching the rendered Chapter 1 route must delete exactly that route.")
	_shortcut(main, KEY_Z)
	_assert(graph.get_connection_list().size() == 6, "A route erased with the right mouse button must be undoable.")
	_shortcut(main, KEY_Z, true)
	_assert(graph.get_connection_list().size() == 5, "Ctrl+Shift+Z must remain a Chapter 1 redo alias consistent with the prologue editor.")
	_shortcut(main, KEY_Z)
	var topology_before_erase_stroke: String = main.call("_topology_from_graph").canonical_signature()
	var stroke_connections: Array[Dictionary] = graph.get_connection_list()
	var stroke_points: Array[Vector2] = []
	for stroke_connection: Dictionary in stroke_connections.slice(0, 2):
		var stroke_curve: PackedVector2Array = graph.call("connection_curve", stroke_connection)
		var stroke_segment: int = _longest_path_segment(stroke_curve)
		stroke_points.append(stroke_curve[stroke_segment].lerp(stroke_curve[stroke_segment + 1], 0.5))
	_right_drag_erase(graph, stroke_points)
	_assert(graph.get_connection_list().size() <= 4, "One held-right Chapter 1 sweep must continuously erase every rendered route crossed by its sampled path.")
	main.call("_undo_system_edit")
	_assert(graph.get_connection_list().size() == 6 and main.call("_topology_from_graph").canonical_signature() == topology_before_erase_stroke, "One Undo must atomically restore the exact topology removed by a continuous Chapter 1 erase stroke.")

	var instruments: Dictionary = main.get("instrument_windows")
	var mission_window: Control = instruments[&"mission"]
	var mission_minimize: Button = mission_window.find_child("MinimizeButton", true, false)
	_assert(not mission_minimize.visible and (main.get("mission_title_label") as Label).get_theme_font_size("font_size") == UiTypographyType.TITLE_SIZE and (main.get("mission_body_label") as RichTextLabel).get_theme_font_size("font_size") == UiTypographyType.BODY_SIZE, "Chapter 1 Mission must use the shared title/body sizes and omit minimization.")
	_assert((main.get("mission_previous_button") as Button).disabled and not (main.get("mission_continue_button") as Button).disabled, "Chapter 1 Mission must open on the first authored narrative page with forward navigation available.")
	(main.get("mission_continue_button") as Button).pressed.emit()
	_assert(int(main.get("mission_page")) == 1 and not (main.get("mission_previous_button") as Button).disabled, "Chapter 1 Mission must allow returning after advancing to the next narrative page.")
	(main.get("mission_continue_button") as Button).pressed.emit()
	_assert(not mission_window.visible and root.gui_get_focus_owner() == graph, "The last briefing action must return input focus to the workbench without changing the level.")
	main.call("_open_instrument", &"mission")
	main.call("_open_instrument", &"parts")
	main.call("_open_instrument", &"program")
	main.call("_open_instrument", &"profiler")
	_assert(
		(instruments[&"mission"] as Control).visible
		and (instruments[&"parts"] as Control).visible
		and (instruments[&"program"] as Control).visible
		and (instruments[&"profiler"] as Control).visible,
		"Mission, Parts, Program, and Profiler windows must coexist."
	)
	await _test_overlapping_window_input(main)
	var program_window: Control = instruments[&"program"]
	var old_position: Vector2 = program_window.position
	program_window.call("move_by", Vector2(35.0, 22.0))
	_assert(not program_window.position.is_equal_approx(old_position), "A system instrument must be draggable.")
	var remembered_program_position: Vector2 = program_window.position
	var remembered_program_size: Vector2 = program_window.size
	var program_button: Button = (main.get("instrument_open_buttons") as Dictionary)[&"program"]
	program_button.pressed.emit()
	_assert(not program_window.visible, "The active Chapter 1 Program button must close its window.")
	program_button.pressed.emit()
	_assert(program_window.visible and program_window.position.is_equal_approx(remembered_program_position) and program_window.size.is_equal_approx(remembered_program_size), "Reopening a Chapter 1 tool must restore its remembered position and size.")
	program_window.call("set_minimized", true)
	_assert(bool(program_window.get("minimized")), "A system instrument must be minimizable.")
	program_window.call("set_minimized", false)

	var editor: CodeEdit = main.get("editor")
	var original_source: String = editor.text
	editor.text = original_source + "\nnot valid"
	main.call("_on_program_changed")
	await process_frame
	_assert(bool(main.get("draft_dirty")) and (main.get("official_run_button") as Button).disabled, "An edited draft must not silently change executable code.")
	main.call("_run_official")
	_assert(main.get("latest_receipt") == null, "Running with an unapplied draft must not create evidence.")
	editor.text = original_source
	main.call("_on_program_changed")
	await process_frame
	main.call("_apply_program")
	_assert(not bool(main.get("draft_dirty")) and String(main.get("applied_program_source")) == original_source, "Confirm & Apply must make the exact valid draft executable.")

	main.call("_run_official")
	await process_frame
	var assembly_receipt = main.get("latest_receipt")
	_assert(assembly_receipt != null and assembly_receipt.all_passed, "Assembly official tests must produce a passing receipt.")
	_assert(bool(chapter.call("completed_levels").get(&"assembly", false)), "A passing wired assembly must unlock progression.")
	_assert(not main.run_comparison.visible,"A first correct run has no invented comparison.")
	main.call("_run_official")
	_assert(main.run_comparison.visible and main.run_comparison.text.contains(str(assembly_receipt.metrics.total_cycles)),"A second complete run compares real receipt totals.")
	var conclusion_button: Button = main.get("conclusion_button")
	_assert(
		not (main.get("level_completion_overlay") as Control).visible and conclusion_button.visible,
		"Completing a run must leave its Trace observable and expose the finding as an explicit next action."
	)
	var test_conclusion: Button = main.get("test_conclusion_button")
	_assert(test_conclusion.visible, "A passing task exposes its conclusion directly beside the test results")
	test_conclusion.pressed.emit()
	_assert((main.get("level_completion_overlay") as Control).visible, "Test-bench finding action opens the existing completion summary")
	main.call("_dismiss_level_completion")
	var trace = (main.get("latest_official_traces") as Array)[0]
	var request_event = trace.events[0]
	graph.zoom = 0.74
	graph.scroll_offset = Vector2(148.0, 92.0)
	for _transform_frame: int in range(2):
		await process_frame
	var exact_path: PackedVector2Array = main.call("_event_path", request_event)
	main.call("_show_event", request_event, 0.5)
	var overlay = main.get("trace_overlay")
	_assert(exact_path.size() >= 2 and _paths_equal(overlay.get("path"), exact_path), "Request animation must use the exact current GraphEdit connection curves.")
	var cpu_node: GraphNode = (main.get("device_nodes") as Dictionary)[&"CPU"]
	var overlay_start: Vector2 = overlay.get_global_transform().affine_inverse() * (cpu_node.get_global_transform() * cpu_node.get_output_port_position(0))
	_assert(exact_path[0].is_equal_approx(overlay_start), "The animated curve must begin on the displayed port after GraphEdit scroll and zoom transforms.")
	_assert(String((main.get("device_state_labels") as Dictionary)[&"CPU"].text) == _t(&"system.device.cpu_wait"), "Memory traffic must visibly put the actual CPU component into WAIT.")
	main.set("playback_running", false)
	var paused_signature: String = trace.canonical_signature()
	graph.zoom = 0.91
	graph.scroll_offset += Vector2(60.0, 24.0)
	for _paused_frame: int in range(3):
		await process_frame
	_assert(_paths_equal(overlay.get("path"), main.call("_event_path", request_event)), "Paused Trace geometry must follow zoom and pan without an extra playback step.")
	_assert(main.get("displayed_event") == request_event and is_equal_approx(float(main.get("displayed_event_progress")), 0.5) and trace.canonical_signature() == paused_signature, "Refreshing paused geometry must keep the exact displayed event, progress and authoritative evidence unchanged.")
	var topology_signature: String = main.call("_topology_from_graph").canonical_signature()
	(main.get("device_nodes") as Dictionary)[&"BUS"].position_offset += Vector2(75.0, 45.0)
	await process_frame
	_assert(main.call("_topology_from_graph").canonical_signature() == topology_signature, "Screen geometry must not change system identity or timing.")
	var moved_path: PackedVector2Array = main.call("_event_path", request_event)
	_assert(not _paths_equal(moved_path, exact_path), "Moving a component must update the exact visual route used by playback.")
	for _moved_frame: int in range(3):
		await process_frame
	_assert(_paths_equal(overlay.get("path"), moved_path), "Dragging a device while paused must immediately relocate the displayed Trace to its actual ports.")

	# Observe the ordinary controlled comparison while the transport is offline.
	var playtest: Node = root.get_node("PlaytestData")
	playtest.set_local_recording(true)
	_assert(playtest.start_session(),"The headless fixture starts the same local session as ordinary play.")
	var transport := preload("res://src/playtest/remote_feedback.gd").new()
	transport.state_path = "user://cpu_completion_"+str(Time.get_ticks_usec())+".json"
	transport.endpoint = "http://127.0.0.1:1/v1"
	transport._load_state()
	_assert(transport.set_sharing_mode("basic"),"The isolated receiver records the Basic choice.")
	playtest.event_appended.connect(transport._on_event)
	await _complete_comparison(main, chapter, &"cpu_speed", &"cpu")
	var cpu_receipts: Array = chapter.call("receipts_for", &"cpu_speed")
	_assert(cpu_receipts.size() == 2, "The CPU investigation must retain exactly one Before and one After receipt.")
	var cpu_before = cpu_receipts[0]
	var cpu_after = cpu_receipts[1]
	var outbox_path := transport.state_path
	transport.free()
	transport = preload("res://src/playtest/remote_feedback.gd").new()
	transport.state_path=outbox_path
	transport.endpoint="http://127.0.0.1:1/v1"
	transport._load_state()
	var completions := transport.queue.filter(func(row: Dictionary) -> bool:
		return row.record.payload.event=="level_complete" and row.record.payload.get("level_id")=="cpu_speed")
	_assert(completions.size()==1,"Restart retains exactly one Basic completion for the ordinary CPU investigation.")
	if completions.size()==1:
		var metrics: Dictionary = completions[0].record.payload
		_assert(metrics.get("chapter_id")=="chapter_1" and metrics.get("sharing_mode")=="basic" and metrics.get("cycles")==cpu_after.metrics.total_cycles and metrics.get("cost")==cpu_after.metrics.hardware_cost and metrics.cycles>0 and metrics.cost>0,"Offline Basic carries the authoritative completion's cycles and hardware cost.")
		_assert(not metrics.has("final_config") and not metrics.has("program_source"),"The personal result excludes the workbench and program.")
	transport.free()
	var comparison_chart: Control = main.get("history_chart")
	_assert(comparison_chart.visible and comparison_chart.samples.size() == 2, "Controlled history exposes two measured cycle bars")
	_assert(comparison_chart.samples[0] == cpu_before.metrics and comparison_chart.samples[1] == cpu_after.metrics, "Cycle bars preserve exact receipt metrics")
	var invalid_metrics: Dictionary = cpu_before.metrics.duplicate(true)
	invalid_metrics["total_cycles"] = 0
	comparison_chart.configure(invalid_metrics,cpu_after.metrics,_t)
	_assert(not comparison_chart.visible and comparison_chart.samples.is_empty(), "Unaccounted/invalid metrics cannot render a misleading cycle bar")
	main.call("_refresh_history")
	var history_text: String = String((main.get("history_label") as RichTextLabel).text)
	var runtime_catalog = main.get("catalog")
	var before_cpu_name: String = String(runtime_catalog.part(cpu_before.part_ids[&"cpu"]).display_name)
	var after_cpu_name: String = String(runtime_catalog.part(cpu_after.part_ids[&"cpu"]).display_name)
	var total_delta: int = int(cpu_after.metrics["total_cycles"]) - int(cpu_before.metrics["total_cycles"])
	var wait_delta: int = int(cpu_after.metrics["cpu_wait_cycles"]) - int(cpu_before.metrics["cpu_wait_cycles"])
	_assert("→" in history_text, "Run History must present a controlled comparison as Before → After.")
	_assert(before_cpu_name in history_text and after_cpu_name in history_text, "Run History must name the friendly CPU endpoints instead of only listing raw part IDs.")
	_assert(str(cpu_before.metrics["total_cycles"]) in history_text and str(cpu_after.metrics["total_cycles"]) in history_text and str(absi(total_delta)) in history_text, "Run History must expose both total-cycle observations and their delta.")
	_assert(_t(&"system.profiler.name.cpu_wait_cycles") in history_text and str(cpu_before.metrics["cpu_wait_cycles"]) in history_text and str(cpu_after.metrics["cpu_wait_cycles"]) in history_text and str(absi(wait_delta)) in history_text, "Run History must expose CPU wait before, after, and delta.")
	await _complete_comparison(main, chapter, &"ram_wait", &"ram")
	await _complete_comparison(main, chapter, &"bus_width", &"bus")

	main.call("_start_level", &"bottleneck")
	await process_frame
	var final_part_selectors: Dictionary = main.get("part_selectors")
	var final_program_editor: CodeEdit = main.get("editor")
	for kind: StringName in [&"cpu", &"ram", &"bus"]:
		var locked_selector: OptionButton = final_part_selectors[kind]
		var authored_part_id: StringName = main.get("catalog").call("default_part_id", &"bottleneck", kind)
		_assert(
			locked_selector.disabled
			and StringName(locked_selector.get_item_metadata(locked_selector.selected)) == authored_part_id,
			"The first final diagnosis must use the authored %s baseline." % kind
		)
	_assert(not final_program_editor.editable, "The final authored workload must stay read-only until the correct diagnosis is submitted.")
	var forced_final_parts: Dictionary = main.get("selected_part_ids")
	forced_final_parts[&"cpu"] = &"cpu_fast"
	main.set("selected_part_ids", forced_final_parts)
	main.call("_run_official")
	await process_frame
	_assert(
		main.get("latest_receipt") == null
		and StringName((main.get("selected_part_ids") as Dictionary).get(&"cpu", &"")) == main.get("catalog").call("default_part_id", &"bottleneck", &"cpu"),
		"The evidence boundary must restore an authored final machine before accepting the first run."
	)
	main.call("_run_official")
	await process_frame
	var final_receipt = main.get("latest_receipt")
	_assert("INPUT[i]" in (main.get("program_explanation_label") as RichTextLabel).get_parsed_text(), "Program explanations must display literal array subscripts instead of interpreting [i] as italics.")
	var final_card: VBoxContainer = (main.get("official_result_box") as VBoxContainer).get_child(2)
	_assert((final_card.get_child(0) as Label).text.length() < 160, "A 64-output case must start with a compact readable summary.")
	(final_card.get_child(1) as Button).button_pressed = true
	_assert((final_card.get_child(2) as Label).visible and "0x41" in (final_card.get_child(2) as Label).text, "Expanding a large case must preserve every expected and actual value, including the final byte.")
	main.call("_open_instrument", &"test_bench")
	var test_window: Control = (main.get("instrument_windows") as Dictionary)[&"test_bench"]
	var desktop: Control = main.get("desktop_host")
	for selected_case: int in range((main.get("case_selector") as OptionButton).item_count):
		(main.get("case_selector") as OptionButton).select(selected_case)
		for _result_frame: int in range(3):
			await process_frame
		_assert(Rect2(Vector2.ZERO, desktop.size).encloses(test_window.get_rect()), "Every workload choice and expanded result must stay inside the desktop after deferred minimum-size updates.")
	_assert("0x32" in (main.get("case_selector") as OptionButton).get_item_tooltip(2), "Compact workload choices must retain their full input in the tooltip.")
	var trace_before_finish = main.get("current_trace")
	var receipt_signature_before_finish: String = final_receipt.canonical_signature()
	(main.get("finish_playback_button") as Button).pressed.emit()
	_assert(main.get("current_trace") == trace_before_finish and final_receipt.canonical_signature() == receipt_signature_before_finish and not bool(main.get("playback_running")), "Ending presentation early must preserve the authoritative Trace and receipt exactly.")
	_assert(final_receipt != null and final_receipt.all_passed, "Final investigation must first prove functional correctness.")
	_assert(final_receipt.total_cases == 3, "The final diagnosis receipt must aggregate the merged 4/16/64 workloads.")
	var final_trace_names := PackedStringArray()
	for final_trace in (main.get("latest_official_traces") as Array):
		final_trace_names.append(String(final_trace.test_name))
	_assert(final_trace_names == PackedStringArray(["final-4", "final-16", "final-64"]), "The final diagnosis must run the fixed 4/16/64 cases in order.")
	_assert(not bool(chapter.call("completed_levels").get(&"bottleneck", false)), "The final level must not auto-complete before a diagnosis.")
	var profiler_labels: Dictionary = main.get("profiler_labels")
	for locked_metric: StringName in [&"cpu_compute_cycles", &"ram_service_cycles", &"bus_control_cycles", &"bus_transfer_cycles"]:
		_assert(not (profiler_labels[locked_metric] as Label).visible, "%s must stay hidden before the first diagnosis." % locked_metric)
	_assert(not (main.get("cpu_time_breakdown") as Control).visible,"The visual time split must not bypass the first-diagnosis gate.")
	var shares_label: Label = profiler_labels[&"shares"]
	_assert(shares_label.visible and "%" not in shares_label.text and _t(&"system.profiler.breakdown_locked") in shares_label.text, "The pre-diagnosis Profiler must explicitly lock the component breakdown without leaking percentages.")
	var selector: OptionButton = main.get("diagnosis_selector")
	var correct_index: int = -1
	var incorrect_index: int = -1
	for index: int in range(selector.item_count):
		if StringName(selector.get_item_metadata(index)) == final_receipt.diagnosed_bottleneck:
			correct_index = index
		elif incorrect_index < 0:
			incorrect_index = index
	_assert(correct_index >= 0 and incorrect_index >= 0, "The diagnosis selector must offer both the supported answer and at least one falsifiable alternative.")
	selector.select(incorrect_index)
	main.call("_confirm_diagnosis")
	await process_frame
	_assert(not bool(chapter.call("completed_levels").get(&"bottleneck", false)), "An unsupported first diagnosis must not complete the chapter.")
	for revealed_metric: StringName in [&"cpu_compute_cycles", &"ram_service_cycles", &"bus_control_cycles", &"bus_transfer_cycles"]:
		_assert((profiler_labels[revealed_metric] as Label).visible, "%s must be revealed after the first diagnosis." % revealed_metric)
	_assert(shares_label.visible and "%" in shares_label.text, "Submitting a diagnosis must reveal the complete percentage breakdown as feedback.")
	_assert((main.get("cpu_time_breakdown") as Control).visible,"The time split becomes visible with the same revealed metrics.")
	var expected_compute_share: float=100.0*float(final_receipt.metrics.cpu_compute_cycles)/float(final_receipt.metrics.total_cycles)
	_assert(is_equal_approx((main.get("cpu_time_bar") as ProgressBar).value,expected_compute_share),"The time bar shows authoritative compute share without double-counting RAM wait.")
	main.call("_refresh_profiler")
	_assert(not (main.get("cpu_time_breakdown") as Control).visible,"Invalidating results hides the old time split.")
	main.call("_refresh_profiler",final_receipt.metrics)
	for still_locked_selector: OptionButton in final_part_selectors.values():
		_assert(still_locked_selector.disabled, "An incorrect diagnosis must not unlock hardware experimentation.")
	_assert(not final_program_editor.editable, "An incorrect diagnosis must not unlock workload editing.")
	selector.select(correct_index)
	main.call("_confirm_diagnosis")
	await process_frame
	_assert(bool(chapter.call("completed_levels").get(&"bottleneck", false)), "Correcting the diagnosis from the same immutable receipt must complete Chapter 1.")
	for correct_first_metric: StringName in [&"cpu_compute_cycles", &"ram_service_cycles", &"bus_control_cycles", &"bus_transfer_cycles"]:
		_assert((profiler_labels[correct_first_metric] as Label).visible, "%s must remain observable after the corrected diagnosis." % correct_first_metric)
	_assert(shares_label.visible and "%" in shares_label.text, "A correct diagnosis must keep the complete breakdown visible before any lesson overlay.")
	for unlocked_selector: OptionButton in final_part_selectors.values():
		_assert(not unlocked_selector.disabled, "A correct diagnosis must unlock the final hardware sandbox.")
	_assert(final_program_editor.editable, "A correct diagnosis must unlock the final workload sandbox.")
	_assert(chapter.call("completed_levels").size() == 5, "The normal completion path must cover exactly all five chapter levels.")
	var final_completion: Control = main.get("level_completion_overlay")
	var final_continue: Button = final_completion.get("continue_button")
	_assert(not final_completion.visible and conclusion_button.visible, "A correct-first diagnosis must leave the revealed Profiler visible until the player reviews the finding.")
	main.call("_finish_playback")
	await process_frame
	var final_history_panel: Control = (main.get("instrument_windows") as Dictionary)[&"history"]
	var final_history_text: String = String((main.get("history_label") as RichTextLabel).text)
	_assert(final_history_panel.visible, "Run History must come forward only after the final Trace finishes.")
	_assert(
		_t(&"system.history.observation", [main.call("_machine_summary", final_receipt)]) in final_history_text,
		"The final single-machine evidence must be labeled as a recorded observation, not as a comparison baseline."
	)
	conclusion_button.pressed.emit()
	await process_frame
	_assert(
		final_completion.visible
		and StringName(final_completion.get("current_level_id")) == &"bottleneck"
		and not String((final_completion.get("summary_label") as Label).text).is_empty(),
		"The final diagnosis must open a chapter-specific evidence summary."
	)
	final_continue.pressed.emit()
	await process_frame
	_assert((main.get("map_host") as Control).visible and not (main.get("lab_host") as Control).visible, "Continue after any Chapter 1 completion must return to the five-node level map.")
	main.call("_start_level", &"assembly")
	await process_frame
	var escape_event := InputEventKey.new()
	escape_event.keycode = KEY_ESCAPE
	escape_event.pressed = true
	var active_graph: GraphEdit = main.get("graph")
	active_graph.set("selection_dragging", true)
	active_graph.grab_focus()
	root.push_input(escape_event)
	await process_frame
	_assert(StringName(main.get("current_level_id")) == &"assembly" and not bool(active_graph.get("selection_dragging")), "A focused editor gesture must consume Esc before chapter navigation runs.")
	main.call("_unhandled_key_input", escape_event)
	await process_frame
	_assert((main.get("map_host") as Control).visible and StringName(main.get("current_level_id")).is_empty(), "Esc from a Chapter 1 level must return to its level-selection map.")
	main.call("_unhandled_key_input", escape_event)
	for _hub_frame: int in range(3):
		await process_frame
	var returned_hub: Control = root.get_node_or_null("PrototypeHub")
	_assert(returned_hub != null, "A second Esc from the Chapter 1 map must return to chapter selection.")
	_assert(returned_hub != null and not (returned_hub.get("options_overlay") as Control).visible, "The Esc used to enter chapter selection must not leak into and open its Options menu.")

	main.call("_stop_playback")
	main.queue_free()
	for _cleanup: int in range(5):
		await process_frame
	game_mode.call("set_mode", &"game")
	_assert(chapter.call("completed_levels").is_empty(), "Test-mode completion must stay isolated from Game-mode progression.")
	if failures.is_empty():
		print("PASS: five-level system chapter map, prediction, controlled comparison, evidence reveal, exact-path animation, and diagnosis tests passed")
		quit(0)
	else:
		for failure: String in failures:
			push_error(failure)
		print("FAIL: %d system-lab UI assertion(s) failed" % failures.size())
		quit(1)


func _check_mission_pager(scene: PackedScene) -> void:
	var localization: Node = root.get_node("Localization")
	var original_locale: String = localization.current_locale()
	var original_size := root.size
	var original_scale := root.content_scale_size
	preload("res://src/lab/lab_features.gd").classic = false
	root.size = Vector2i(1280, 720)
	root.content_scale_size = Vector2i(1280, 720)
	for locale: String in ["zh_CN", "en"]:
		localization.set_locale(locale)
		var host: Control = scene.instantiate()
		root.add_child(host)
		for frame: int in 5: await process_frame
		for level: StringName in [&"cpu_speed", &"ram_wait", &"bus_width"]:
			host._start_level(level)
			for frame: int in 6: await process_frame
			var panel: Control = host.instrument_windows[&"mission"]
			var scroll: ScrollContainer = host.mission_title_label.get_parent().get_parent()
			var next: Button = host.mission_continue_button
			var bounds := panel.get_global_rect().intersection(root.get_visible_rect())
			for control: Control in [host.mission_previous_button, host.mission_page_label, next]:
				_assert(control.is_visible_in_tree() and bounds.encloses(control.get_global_rect()) and not scroll.is_ancestor_of(control), "%s %s: full pager stays outside the scrolling text at 720p." % [locale, level])
			var start := next.get_global_rect()
			scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)
			await process_frame
			_assert(next.get_global_rect() == start, "Reading the end of the page keeps Next in place.")
			next.grab_focus()
			for pressed: bool in [true, false]:
				var event := InputEventKey.new()
				event.keycode = KEY_SPACE
				event.physical_keycode = KEY_SPACE
				event.pressed = pressed
				root.push_input(event, true)
				await process_frame
			_assert(host.mission_page == 1 and scroll.scroll_vertical == 0 and not host.mission_previous_button.disabled, "%s %s: Space opens page two at its start." % [locale, level])
			host.mission_previous_button.grab_focus()
			for pressed: bool in [true, false]:
				var tab := InputEventKey.new()
				tab.keycode = KEY_TAB
				tab.physical_keycode = KEY_TAB
				tab.pressed = pressed
				root.push_input(tab, true)
				await process_frame
			_assert(next.has_focus(), "%s %s: Tab moves from Previous to the next page action." % [locale, level])
		host.queue_free()
		await process_frame
	root.size = original_size
	root.content_scale_size = original_scale
	localization.set_locale(original_locale)
	preload("res://src/lab/lab_features.gd").classic = true


func _complete_comparison(
		main: Control,
		chapter: Node,
		level_id: StringName,
		kind: StringName
	) -> void:
	main.call("_start_level", level_id)
	await process_frame
	var mission_panel: Control = (main.get("instrument_windows") as Dictionary)[&"mission"]
	var prediction_selector: OptionButton = main.get("prediction_selector")
	var prediction_lock_button: Button = main.get("prediction_lock_button")
	var selectors: Dictionary = main.get("part_selectors")
	var selector: OptionButton = selectors[kind]
	var default_part_id: StringName = main.get("catalog").call("default_part_id", level_id, kind)
	_assert(
		prediction_selector.visible
		and mission_panel.get_global_rect().encloses(prediction_selector.get_global_rect())
		and mission_panel.get_global_rect().encloses(prediction_lock_button.get_global_rect()),
		"%s must keep the prediction choice and lock action visibly inside Mission." % level_id
	)
	_assert(selector.item_count == 2, "%s must compare two explicit controlled endpoints." % level_id)
	_assert(
		selector.disabled and StringName(selector.get_item_metadata(selector.selected)) == default_part_id,
		"%s must hold the compared part at its authored baseline before the first receipt." % level_id
	)
	main.call("_run_official")
	await process_frame
	var unlocked_receipts: Array = chapter.call("receipts_for", level_id)
	_assert(main.get("latest_receipt") == null and unlocked_receipts.is_empty(), "%s must reject official evidence until the player locks a prediction." % level_id)
	if level_id == &"cpu_speed":
		var editor: CodeEdit = main.get("editor")
		var authored_source: String = String((main.get("current_level_definition") as Dictionary).get("program_source", ""))
		editor.text = authored_source.replace("store(OUTPUT[0], acc)", "acc += 0\nstore(OUTPUT[0], acc)")
		main.call("_on_program_changed")
		main.call("_apply_program")
		_lock_prediction(main)
		_assert(not selector.disabled, "A custom debug-only workload must leave hardware choices open for free experimentation.")
		selector.select(1)
		main.call("_on_part_selected", 1, kind)
		main.call("_run_official")
		await process_frame
		var custom_observation = main.get("latest_receipt")
		_assert(
			custom_observation != null and custom_observation.all_passed
			and chapter.call("receipts_for", level_id).is_empty(),
			"A correct custom program must run all cases but remain debug-only instead of creating progression evidence."
		)
		_assert(
			String((main.get("test_status_label") as Label).text) == _t(&"system.test_bench.custom_program_debug_only", [
				custom_observation.passed_cases, custom_observation.total_cases,
			]),
			"The Test Bench must explicitly label a custom-program observation as debug-only."
		)
		editor.text = authored_source
		main.call("_on_program_changed")
		main.call("_apply_program")
	_lock_prediction(main)
	_assert(selector.disabled, "%s must keep the changed endpoint locked until the baseline passes." % level_id)
	var forced_parts: Dictionary = main.get("selected_part_ids")
	forced_parts[kind] = StringName(selector.get_item_metadata(1))
	main.set("selected_part_ids", forced_parts)
	main.call("_run_official")
	await process_frame
	_assert(
		chapter.call("receipts_for", level_id).is_empty()
		and StringName((main.get("selected_part_ids") as Dictionary).get(kind, &"")) == default_part_id,
		"%s must reject a nondefault first run at the evidence boundary and restore the baseline." % level_id
	)
	main.call("_run_official")
	await process_frame
	_assert(not bool(chapter.call("completed_levels").get(level_id, false)), "%s must require a second controlled part observation." % level_id)
	_assert(not selector.disabled, "%s must unlock the changed endpoint after a passing baseline receipt." % level_id)
	if kind == &"bus":
		_test_bus_trace_diagram(main, 2)
	selector.select(1)
	main.call("_on_part_selected", 1, kind)
	await process_frame
	_assert((main.get("official_result_box") as VBoxContainer).get_child_count() == 0 and (main.get("test_status_label") as Label).text == _t(&"system.status.hardware_changed") and (main.get("playback_caption") as Label).text == _t(&"system.status.hardware_changed"), "Changing a part must not leave the previous machine's green result visible as current evidence.")
	main.call("_run_official")
	await process_frame
	_assert(bool(chapter.call("completed_levels").get(level_id, false)), "%s must complete after two distinct parts pass under one applied program." % level_id)
	_assert((main.get("status_label") as Label).text != _t(&"system.status.hardware_changed"), "A new official run must clear the obsolete hardware-changed warning.")
	if kind == &"bus":
		_test_bus_trace_diagram(main, 8)
		_assert(main.history_label.text.contains("75%") and main.history_label.text.contains("33%"), "Bus History compares observed transfer and whole-job reductions, not just width arithmetic")
	var history_panel: Control = (main.get("instrument_windows") as Dictionary)[&"history"]
	var conclusion_button: Button = main.get("conclusion_button")
	_assert(
		not history_panel.visible
		and bool(main.get("playback_running"))
		and not (main.get("level_completion_overlay") as Control).visible,
		"%s must keep its Trace unobstructed before presenting History or the conclusion." % level_id
	)
	_assert(
		conclusion_button.visible and mission_panel.get_global_rect().encloses(conclusion_button.get_global_rect()),
		"%s must expose an in-panel finding action without covering the evidence." % level_id
	)
	main.call("_finish_playback")
	await process_frame
	_assert(history_panel.visible and not (main.get("level_completion_overlay") as Control).visible, "%s must bring History forward only after Trace playback finishes." % level_id)
	conclusion_button.pressed.emit()
	await process_frame
	_assert(
		(main.get("level_completion_overlay") as Control).visible
		and StringName((main.get("level_completion_overlay") as Control).get("current_level_id")) == level_id,
		"%s must open its own completion summary only after the player reviews the finding." % level_id
	)
	main.call("_dismiss_level_completion")


func _test_bus_trace_diagram(main: Control, expected_width: int) -> void:
	var surface: Control = (main.get("device_surfaces") as Dictionary)[&"BUS"]
	var trace: SystemTrace = (main.get("latest_official_traces") as Array)[0]
	var signature: String = trace.canonical_signature()
	surface.call("clear_activity")
	var idle: Dictionary = surface.call("bus_presentation")
	_assert(int(idle["width"]) == expected_width and not bool(idle["transferring"]) and int(idle["group"]) == -1, "The idle bus diagram must track the selected part without inventing a live value or active transfer.")
	var observed: Dictionary = {}
	for event: SystemEvent in trace.events:
		if event.kind not in [&"read_request", &"write_request", &"read_data", &"write_data"] or observed.has(event.kind):
			continue
		observed[event.kind] = true
		var paths: Array = main.call("_event_paths", event)
		var overlay: Control = main.get("trace_overlay")
		for segment: int in range(2):
			var device: GraphNode = (main.get("device_nodes") as Dictionary)[event.route_devices[segment]]
			var port: int = 1 if event.kind == &"write_data" else (2 if event.kind == &"read_data" and segment == 1 else 0)
			var expected_start: Vector2 = overlay.get_global_transform().affine_inverse() * (device.get_global_transform() * device.get_output_port_position(port))
			_assert(paths.size() == 2 and (paths[segment] as PackedVector2Array)[0].is_equal_approx(expected_start), "Write payload must use write ports, read payload read-back ports, and both request kinds control ports.")
		if event.kind == &"write_data":
			var graph: GraphEdit = main.get("graph")
			var expected_color: Color = preload("res://src/ui/wire_palette.gd").color(graph.call("get_connection_color_index", &"CPU", 1, &"BUS", 1))
			_assert(main.call("_event_wire_color", event) == expected_color, "Write payload playback must retain the write cable's player color, not the request cable's color.")
		for amount: float in [0.0, 0.49, 1.0]:
			main.call("_show_event", event, amount)
			var shown: Dictionary = surface.call("bus_presentation")
			if event.kind in [&"read_request", &"write_request"]:
				_assert(not bool(shown["transferring"]), "A request must not masquerade as payload bit transfer.")
			else:
				_assert(int(shown["value"]) == int(event.details["value"]) and int(shown["width"]) == int(event.details["bits_per_cycle"]) and int(shown["groups"]) == event.duration, "Read/write diagrams must use the actual authoritative word, bandwidth and transfer duration.")
				_assert(int(shown["group"]) >= 0 and int(shown["group"]) < event.duration, "The end of playback must never highlight a nonexistent extra group.")
	_assert(observed.size() == 4 and trace.canonical_signature() == signature, "Both payload directions and request preview must preserve all Trace events, metrics and results exactly.")
	surface.call("clear_activity")
	_assert(int(surface.call("bus_presentation")["width"]) == expected_width, "Clearing a Trace must restore the selected part's persistent capacity diagram.")


func _lock_prediction(main: Control, option_index: int = 1) -> void:
	var prediction_selector: OptionButton = main.get("prediction_selector")
	var prediction_lock_button: Button = main.get("prediction_lock_button")
	_assert(prediction_selector != null and prediction_lock_button != null, "Comparison levels must expose an explicit prediction and lock action.")
	if prediction_selector == null or prediction_lock_button == null:
		return
	_assert(option_index >= 0 and option_index < prediction_selector.item_count, "The requested prediction option must exist.")
	prediction_selector.select(option_index)
	main.call("_lock_prediction")
	_assert(prediction_lock_button.disabled, "Locking a prediction must preserve the pre-run commitment through the comparison.")


func _paths_equal(left: PackedVector2Array, right: PackedVector2Array) -> bool:
	if left.size() != right.size():
		return false
	for index: int in range(left.size()):
		if not left[index].is_equal_approx(right[index]):
			return false
	return true


func _longest_path_segment(path: PackedVector2Array) -> int:
	var longest_index: int = 0
	var longest_length: float = -1.0
	for index: int in range(path.size() - 1):
		var length: float = path[index].distance_squared_to(path[index + 1])
		if length > longest_length:
			longest_length = length
			longest_index = index
	return longest_index


func _shortcut(main: Control, keycode: Key, shifted: bool = false) -> void:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.pressed = true
	event.ctrl_pressed = true
	event.shift_pressed = shifted
	main.call("_input", event)


func _key(main: Control, keycode: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.pressed = true
	main.call("_input", event)


func _key_down(main: Control, keycode: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.physical_keycode = keycode
	event.pressed = true
	main.call("_input", event)


func _key_up(main: Control, keycode: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.physical_keycode = keycode
	event.pressed = false
	main.call("_input", event)


func _right_drag_erase(graph: GraphEdit, points: Array[Vector2]) -> void:
	if points.is_empty():
		return
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_RIGHT
	press.pressed = true
	press.position = points[0]
	graph.call("_gui_input", press)
	for index: int in range(1, points.size()):
		var motion := InputEventMouseMotion.new()
		motion.button_mask = MOUSE_BUTTON_MASK_RIGHT
		motion.position = points[index]
		graph.call("_gui_input", motion)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_RIGHT
	release.pressed = false
	release.position = points[points.size() - 1]
	graph.call("_gui_input", release)


func _drag_select(graph: GraphEdit, start: Vector2, finish: Vector2, shifted: bool) -> void:
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.button_mask = MOUSE_BUTTON_MASK_LEFT
	press.pressed = true
	press.shift_pressed = shifted
	press.position = start
	graph.call("_gui_input", press)
	var motion := InputEventMouseMotion.new()
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	motion.shift_pressed = shifted
	motion.position = finish
	graph.call("_gui_input", motion)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.shift_pressed = shifted
	release.position = finish
	graph.call("_gui_input", release)


func _t(key: StringName, args: Array = []) -> String:
	return String(root.get_node("Localization").call("text", key, args))


func _assert(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func _test_overlapping_window_input(main: Control) -> void:
	var windows: Dictionary = main.get("instrument_windows")
	var front: Control = windows[&"parts"]
	var back: Control = windows[&"test_bench"]
	var front_rect := Rect2(front.position, front.size)
	var back_rect := Rect2(back.position, back.size)
	var back_visible: bool = back.visible
	main.call("_open_instrument", &"test_bench")
	main.call("_open_instrument", &"parts")
	front.position = Vector2(80, 80)
	back.position = front.position
	front.size = Vector2(600, 500)
	back.size = front.size
	for _frame: int in range(3):
		await process_frame
	var close_button: Button = front.find_child("CloseButton", true, false)
	var point: Vector2 = close_button.get_global_rect().get_center()
	_assert(back.get_global_rect().has_point(point), "The Parts close button must overlap the still-open Test Bench for this input regression.")
	for pressed: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.position = point
		click.global_position = point
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		click.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		root.push_input(click, true)
		await process_frame
	_assert(not front.visible and back.visible, "Clicking the visually foreground Parts close button must close Parts only, without activating the overlapping Test Bench.")
	front.position = front_rect.position
	front.size = front_rect.size
	back.position = back_rect.position
	back.size = back_rect.size
	if not back_visible:
		main.call("_close_instrument", &"test_bench")
	main.call("_open_instrument", &"parts")


func _check_journey_route(key: String, level_id: String) -> void:
	var navigation: Node = root.get_node("TaskNavigation")
	_assert(current_scene != null and current_scene.scene_file_path == navigation.MAP_SCENE, "The Hub journey action opens the actual shared task tree.")
	if current_scene == null or current_scene.scene_file_path != navigation.MAP_SCENE: return
	var completed_before: Dictionary = root.get_node("SystemChapter").call("completed_levels").duplicate(true)
	current_scene.call("_select", key)
	(current_scene.get("enter_button") as Button).pressed.emit()
	for frame: int in range(6): await process_frame
	_assert(current_scene != null and current_scene.scene_file_path == navigation.SCENES[key.get_slice("/", 0)] and String(current_scene.get("current_level_id")) == level_id, "The shared tree enters the exact selected chapter task.")
	_assert(navigation.pending.is_empty() and navigation.selected == key, "Entering consumes pending routing and remembers the actual task.")
	var escape := InputEventKey.new(); escape.keycode = KEY_ESCAPE; escape.pressed = true
	current_scene.call("_unhandled_key_input", escape)
	for frame: int in range(6): await process_frame
	_assert(current_scene != null and current_scene.scene_file_path == navigation.MAP_SCENE and current_scene.get("selected").get("key", "") == key, "Returning to the shared map selects the actual opened task.")
	_assert(root.get_node("SystemChapter").call("completed_levels") == completed_before, "Entering and returning through the shared map cannot award chapter completion.")
	if current_scene != null: current_scene.queue_free(); current_scene = null
	navigation.from_tree = false
	await process_frame
