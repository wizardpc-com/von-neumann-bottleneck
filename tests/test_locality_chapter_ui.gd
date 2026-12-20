extends SceneTree

const ProgramTemplatesType = preload("res://src/simulation/program_templates.gd")
const DSLParserType = preload("res://src/simulation/dsl_parser.gd")
const SimulationCoreType = preload("res://src/simulation/simulation_core.gd")
const SimulationEventType = preload("res://src/simulation/simulation_event.gd")
const SimulationTraceType = preload("res://src/simulation/simulation_trace.gd")

var failures: Array[String] = []
var captures: Array[Dictionary] = []
var check_count: int = 0


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var game_mode: Node = root.get_node("GameMode")
	var system_state: Node = root.get_node("SystemChapter")
	var locality_state: Node = root.get_node("LocalityChapter")
	game_mode.call("set_mode", &"game")
	var hub_scene: PackedScene = load("res://src/ui/prototype_hub.tscn")
	var hub: Control = hub_scene.instantiate()
	root.add_child(hub)
	await process_frame
	var navigation: Node = root.get_node("TaskNavigation")
	var journey: Control = load(navigation.MAP_SCENE).instantiate(); root.add_child(journey)
	journey.call("_select", "chapter_2/distant_reads")
	_assert((navigation.call("tasks") as Array).size() == 40 and journey.get("selected").get("key", "") == "chapter_2/distant_reads", "The shared journey retains forty core tasks and the exact Chapter 2 observation.")
	_assert((journey.get("enter_button") as Button).disabled and not navigation.call("enter", "chapter_2/distant_reads"), "The actual Chapter 2 task remains gated until Chapter 1's diagnosis is complete.")
	journey.queue_free(); await process_frame
	for level_id: StringName in [&"assembly", &"cpu_speed", &"ram_wait", &"bus_width", &"bottleneck"]:
		system_state.call("mark_completed", level_id)
	await process_frame
	current_scene = hub
	(hub.find_child("HubBrowseJourney", true, false) as Button).pressed.emit()
	for frame: int in range(6): await process_frame
	_assert(current_scene != null and current_scene.scene_file_path == navigation.MAP_SCENE, "The Hub journey action opens the shared task tree.")
	if current_scene == null or current_scene.scene_file_path != navigation.MAP_SCENE:
		quit(1); return
	current_scene.call("_select", "chapter_2/distant_reads")
	_assert(not (current_scene.get("enter_button") as Button).disabled, "Chapter 1 completion makes the actual Chapter 2 observation enterable.")
	var before_entry: Dictionary = locality_state.call("completed_levels").duplicate(true)
	(current_scene.get("enter_button") as Button).pressed.emit()
	for frame: int in range(6): await process_frame
	_assert(current_scene != null and current_scene.scene_file_path == navigation.SCENES.chapter_2 and String(current_scene.get("current_level_id")) == "distant_reads", "The shared tree routes to the exact first Chapter 2 observation.")
	_assert(navigation.pending.is_empty() and navigation.selected == "chapter_2/distant_reads", "Exact chapter routing consumes pending selection.")
	var route_escape := InputEventKey.new(); route_escape.keycode = KEY_ESCAPE; route_escape.pressed = true
	current_scene.call("_unhandled_key_input", route_escape)
	for frame: int in range(6): await process_frame
	_assert(current_scene != null and current_scene.scene_file_path == navigation.MAP_SCENE and current_scene.get("selected").get("key", "") == "chapter_2/distant_reads", "Returning selects the actual Chapter 2 task.")
	_assert(locality_state.call("completed_levels") == before_entry, "Opening and returning cannot fabricate Chapter 2 completion.")
	if current_scene != null: current_scene.queue_free(); current_scene = null
	navigation.from_tree = false
	await process_frame

	var scene: PackedScene = load("res://src/ui/main.tscn")
	await _check_mission_first_screen(scene)
	var main: Control = scene.instantiate()
	root.add_child(main)
	for _frame: int in range(4):
		await process_frame
	_assert(main.get("terminology_handbook") != null, "Chapter 2 must expose the shared terminology handbook throughout its investigation map and levels.")
	var chapter_map: Control = main.get("chapter_map")
	var map_rects: Array[Rect2] = []
	for button: Button in (chapter_map.get("level_buttons") as Dictionary).values():
		var rect: Rect2 = button.get_global_rect()
		_assert(chapter_map.get_global_rect().encloses(rect), "Every Chapter 2 task must remain within its map.")
		for previous: Rect2 in map_rects:
			_assert(not rect.intersects(previous), "A chapter task must not cover another selectable task.")
		map_rects.append(rect)
		var column: VBoxContainer = button.get_child(0).get_child(0)
		var card_status: Label = column.get_child(2)
		_assert(button.get_global_rect().encloses(card_status.get_global_rect()), "Long chapter-map titles must leave their completion status inside the card border.")

	var catalog = main.get("catalog")
	_assert(locality_state.call("chapter_unlocked"), "Completing Chapter 1 must unlock Chapter 2 in Game mode.")
	_assert(catalog.call("is_unlocked", &"distant_reads", locality_state.call("completed_levels"), true, false), "The first Chapter 2 observation must open after Chapter 1.")
	_assert(not catalog.call("is_unlocked", &"nearby_storage", locality_state.call("completed_levels"), true, false), "Normal progression must keep the paired exploration locked until its observation is complete.")

	main.call("_start_level", &"distant_reads")
	await process_frame
	var graph: GraphEdit = main.get("graph")
	_assert("105" not in ((main.get("device_detail_labels") as Dictionary)[&"TestBench"] as Label).text, "An observation node must not advertise an unrelated 105-cycle completion target.")
	_assert(
		(main.get("mission_previous_button") as Button).disabled
		and not (main.get("mission_continue_button") as Button).disabled,
		"Chapter 2 Mission must open on the first authored narrative page."
	)
	(main.get("mission_continue_button") as Button).pressed.emit()
	_assert(int(main.get("mission_page")) == 1 and not (main.get("mission_previous_button") as Button).disabled, "Chapter 2 Mission must advance and expose Previous on later narrative pages.")
	(main.get("mission_continue_button") as Button).pressed.emit()
	_assert(not (main.get("instrument_windows") as Dictionary)[&"mission"].visible and root.gui_get_focus_owner() == graph, "The final mission action must close the briefing and restore canvas focus.")
	main.call("_open_instrument", &"mission")
	(main.get("mission_previous_button") as Button).pressed.emit()
	_assert(not (graph.get_node("Cache") as GraphNode).visible, "2-1 must show the direct CPU → Bus → RAM path without a Cache node.")
	_assert(graph.get_connection_list().size() == 4, "2-1 must contain only Program, direct-memory, and result routes.")
	_assert("Cache" not in (main.get("mission_objective_label") as RichTextLabel).get_parsed_text() and "Cache" not in (main.get("notebook_label") as RichTextLabel).text, "2-1 player-facing evidence must not reveal the Cache concept early.")
	var evidence_button: Button = main.get("test_evidence_button")
	_assert(not evidence_button.visible, "Before a run the Test Bench must not advertise evidence or completion.")
	main.call("_close_instrument", &"mission")
	evidence_button.pressed.emit()
	_assert(not (main.get("instrument_windows") as Dictionary)[&"mission"].visible, "A stale evidence activation before a run must do nothing.")
	main.call("_run_simulation", "Debug Data")
	_assert(not evidence_button.visible, "Debug output cannot advertise official finding review.")
	_assert_debug_result(main)
	evidence_button.pressed.emit()
	_assert(not (main.get("instrument_windows") as Dictionary)[&"mission"].visible, "Debug output cannot enter the official evidence action.")
	main.call("_run_simulation", "Official Test Set")
	var direct: SimulationTraceType = main.get("current_trace")
	_assert(not (main.get("instrument_windows") as Dictionary)[&"mission"].visible and not ((main.get("instrument_open_buttons") as Dictionary)[&"mission"] as Button).button_pressed, "Running evidence must close Mission instead of leaving a long minimized title bar over the Trace path.")
	_assert(evidence_button.visible and evidence_button.text == main.call("_t", &"chapter2.review.evidence"), "An official result must offer contextual evidence navigation.")
	var before_review_index: int = main.get("playback_index")
	evidence_button.pressed.emit()
	evidence_button.pressed.emit()
	_assert((main.get("instrument_windows") as Dictionary)[&"mission"].visible, "The result action must reopen the existing Mission.")
	_assert(main.get("current_trace") == direct and int(main.get("playback_index")) == before_review_index and bool(main.get("playback_running")), "Repeated evidence navigation must preserve the running authoritative Trace.")
	main.call("_select_judgment", &"cpu_math")
	evidence_button.pressed.emit()
	_assert(not bool(main.get("pending_completion_review")) and not bool(locality_state.call("completed_levels").get(&"distant_reads", false)), "An unsupported judgment cannot turn evidence navigation into completion.")
	_assert(int(direct.metrics["total_cycles"]) == 257 and int(direct.metrics["wait_cycles"]) == 240, "2-1 must expose repeated distant-read waiting with exact deterministic metrics.")
	_assert(main.result_label.text == main.call("_t", &"test_bench.result", [main.call("_t", &"outcome.correct"), direct.result_value, direct.expected_value, 257]) and not main.result_trace_button.visible, "An observation with no cycle budget must not invent a zero-cycle limit or performance failure.")
	_assert(_first_event(direct, &"value_return").route_devices == [&"RAM", &"Bus", &"CPU"], "2-1 Trace must carry each raw value back along RAM → Bus → CPU.")
	_assert(not (main.get("next_evidence_button") as Button).disabled and not (main.get("finish_playback_button") as Button).disabled, "A long Trace must offer key-evidence navigation and an explicit finish action.")
	main.call("_jump_to_next_evidence")
	var selected_evidence: SimulationEventType = direct.events[int(main.get("playback_index"))]
	_assert(selected_evidence.kind in [&"cache_hit", &"cache_miss", &"cache_evict", &"ram_access", &"store_result"], "Next evidence must land on a causal memory or result event without altering the Trace.")
	var adjacent_evidence_index: int = -1
	for event_index: int in range(1, direct.events.size()):
		if direct.events[event_index].kind in [&"cache_hit", &"cache_miss", &"cache_evict", &"ram_access", &"store_result"] and direct.events[event_index - 1].kind not in [&"cache_hit", &"cache_miss", &"cache_evict", &"ram_access", &"store_result"]:
			adjacent_evidence_index = event_index
			break
	_assert(adjacent_evidence_index > 0, "The authored Trace must contain a key event immediately after ordinary flow evidence.")
	main.set("playback_index", adjacent_evidence_index - 1)
	main.set("playback_index_is_next_unshown", false)
	main.call("_step_trace")
	main.call("_jump_to_next_evidence")
	_assert(int(main.get("playback_index")) == adjacent_evidence_index, "Next evidence after Step must include the next unshown event instead of skipping an adjacent key event.")
	_assert(not bool(locality_state.call("completed_levels").get(&"distant_reads", false)), "Running an observation alone must not complete it.")
	main.call("_select_judgment", &"repeated_ram")
	_assert(not bool(locality_state.call("completed_levels").get(&"distant_reads", false)), "A correct explanation must remain pending while its authoritative Trace is still playing.")
	_assert(not (main.get("mission_review_button") as Button).visible and not (main.get("level_completion_overlay") as Control).visible, "2-1 must not cover raw evidence with an immediate completion layer.")
	evidence_button.pressed.emit()
	_assert(not bool(locality_state.call("completed_levels").get(&"distant_reads", false)) and not bool(main.get("playback_completed")), "The result action cannot bypass unfinished playback even with a correct judgment.")
	main.call("_finish_playback")
	_assert((main.get("mission_review_button") as Button).visible, "Finishing playback must expose an explicit Review finding action.")
	main.call("_select_judgment", &"cpu_math")
	evidence_button.pressed.emit()
	_assert(not bool(locality_state.call("completed_levels").get(&"distant_reads", false)) and evidence_button.text == main.call("_t", &"chapter2.review.evidence"), "Even finished playback cannot promote an unsupported judgment into a finding.")
	main.call("_select_judgment", &"repeated_ram")
	_assert(evidence_button.text == main.call("_t", &"chapter2.review.finding"), "Only ready evidence may advertise the finding action.")
	evidence_button.pressed.emit()
	evidence_button.pressed.emit()
	_assert(not evidence_button.visible, "Completed findings must hide the contextual action even after repeated activation.")
	_assert(bool(locality_state.call("completed_levels").get(&"distant_reads", false)), "2-1 must complete only after the player reviews the evidence-supported finding.")
	_assert((main.get("level_completion_overlay") as Control).visible, "Reviewing a completed short investigation must present its concise conclusion.")
	main.call("_start_level", &"distant_reads")
	_assert((main.get("mission_progress_label") as Label).text == String(main.call("_t", &"chapter2.progress.complete", [2, 2])), "Reopening a completed observation must display full progress even before selecting a new judgment.")

	main.call("_start_level", &"nearby_storage")
	_assert("pass 2" not in String(main.call("_history_config_text", (main.get("run_history") as Array)[0])), "A one-pass inherited baseline must not describe a nonexistent second pass.")
	var cache_node: GraphNode = graph.get_node("Cache")
	var device_buttons: Dictionary = main.get("device_instrument_buttons")
	_assert(not _reveals_cache_term(cache_node.title) and not _reveals_cache_term((device_buttons[&"Cache"] as Button).text), "2-2 must describe the unexplained mechanism as nearby storage, including its graph action.")
	_assert(not _reveals_cache_term((main.get("profiler_detail_label") as Label).text), "2-2 Profiler guidance must use concrete far-fetch language before naming Cache or Miss.")
	var concrete_trace: SimulationTraceType = (main.get("simulation_core") as RefCounted).call(
		"run_workload", DSLParserType.parse(ProgramTemplatesType.ROW_FIRST), SimulationCoreType.official_data_copy(), 1, "Terminology Preview"
	)
	for event: SimulationEventType in concrete_trace.events:
		_assert(not _reveals_cache_term(String(main.call("_event_message", event))), "Pre-reveal Trace messages must describe data movement without naming Cache/Hit/Miss.")
		for device: StringName in event.route_devices:
			_assert(not _reveals_cache_term(String(main.call("_component_state_text", event, device))), "Pre-reveal device feedback must describe nearby data blocks without naming Cache/Hit/Miss.")
	var inherited_history: Array = main.get("run_history")
	_assert(inherited_history.size() == 1 and int(inherited_history[0]["cycles"]) == 257 and bool(inherited_history[0]["bypass_cache"]), "2-2 must inherit 2-1's qualifying direct-memory receipt as its read-only Before evidence.")
	var inherited_receipts: Array = main.call("_completion_receipts")
	_assert(main.journey_context.live_action.contains("Direct run recorded" if root.get_node("Localization").current_locale() == "en" else "已有直接取数记录"), "2-2 asks for nearby storage when 2-1 already supplies the direct path.")
	_assert(inherited_receipts.size() == 1 and inherited_receipts[0].level_id == &"distant_reads" and catalog.call("is_qualifying_paired_baseline", &"nearby_storage", inherited_receipts[0]), "Paired evidence must remain owned by 2-1 and pass an explicit strict-configuration check instead of being rewritten as a 2-2 receipt.")
	main.call("_select_cache", 1, true)
	main.call("_run_simulation", "Official Test Set")
	var nearby: SimulationTraceType = main.get("current_trace")
	_assert(not _reveals_cache_term(main.run_summary_label.text) and not main.run_summary_label.text.to_lower().contains("hit"), "2-2 playback does not name hits before reviewing the finding.")
	_assert(int(nearby.metrics["total_cycles"]) == 105 and int(nearby.metrics["cache_misses"]) == 4 and int(nearby.metrics["cache_hits"]) == 12, "2-2 must show a first fetch followed by nearby reuse on every line.")
	_assert(not bool(locality_state.call("completed_levels").get(&"nearby_storage", false)), "2-2 must keep the nearby mechanism unnamed until the player reviews the successful comparison.")
	_assert(not locality_state.call("concept_unlocked", &"cache") and not (main.get("level_completion_overlay") as Control).visible, "The successful run must leave Trace and Profiler evidence visible before terminology is revealed.")
	var comparison_text: String = (main.get("profiler_history_label") as Label).text
	_assert("257" in comparison_text and "105" in comparison_text and ("CPU WAIT" in comparison_text or "CPU 等待" in comparison_text), "2-2 Run History must foreground Before → After total and CPU-wait deltas.")
	main.call("_toggle_pause")
	main.call("_step_trace")
	_assert(bool(main.get("pending_completion_review")) and not (main.get("mission_review_button") as Button).visible, "Pausing and stepping must preserve the pending finding without revealing Review before the end.")
	main.call("_invalidate_current_run", "test invalidation")
	_assert(not evidence_button.visible, "Changed inputs must hide stale Test Bench evidence.")
	main.call("_close_instrument", &"mission")
	evidence_button.pressed.emit()
	_assert(not (main.get("instrument_windows") as Dictionary)[&"mission"].visible, "Stale action activation after input invalidation must do nothing.")
	_assert(not bool(main.get("pending_completion_review")) and main.get("current_trace") == null, "Invalidating inputs must clear a pending review tied to stale evidence.")
	main.call("_run_simulation", "Official Test Set")
	_assert(bool(main.get("pending_completion_review")) and not (main.get("mission_review_button") as Button).visible, "Rerunning the successful comparison must create a fresh pending review bound to the new playback.")
	main.call("_finish_playback_early")
	_assert(bool(main.get("playback_completed")) and (main.get("finish_playback_button") as Button).disabled, "Finishing a Trace early must use the canonical playback completion path.")
	main.call("_review_pending_finding")
	_assert(bool(locality_state.call("completed_levels").get(&"nearby_storage", false)), "2-2 must complete after the inherited direct path and new nearby path are reviewed together.")
	_assert(locality_state.call("concept_unlocked", &"cache") and locality_state.call("concept_unlocked", &"hit") and locality_state.call("concept_unlocked", &"miss"), "Cache, Hit, and Miss terminology must unlock only after the exploration.")
	_assert(_reveals_cache_term(cache_node.title), "Completing 2-2 must visibly name the nearby mechanism as Cache.")

	main.call("_start_level", &"cache_failure")
	main.call("_run_simulation", "Official Test Set")
	var failure_trace: SimulationTraceType = main.get("current_trace")
	_assert(int(failure_trace.metrics["total_cycles"]) == 321 and int(failure_trace.metrics["cache_misses"]) == 16, "2-3 must create the clear cognitive reversal: Cache present, yet every access misses.")
	main.call("_select_judgment", &"replacement")
	_assert(not bool(locality_state.call("completed_levels").get(&"cache_failure", false)), "2-3 must leave its causal Trace inspectable before revealing the finding.")
	main.call("_finish_playback")
	main.call("_review_pending_finding")
	_assert(bool(locality_state.call("completed_levels").get(&"cache_failure", false)), "2-3 must require the replacement-before-reuse explanation.")

	main.call("_start_level", &"access_order")
	_assert(main.get("current_trace") == null, "access_order entry has no current official result.")
	_assert((main.get("mission_progress_label") as Label).text == main.call("_t", &"chapter2.progress.paired_run_required", [0, 1, main.call("_t", catalog.call("title_key", &"cache_failure"))]), "access_order must name the real prior-task baseline and request a current official run.")
	var access_history: Array = main.get("run_history")
	_assert(access_history.size() == 1 and int(access_history[0]["cycles"]) == 321 and String(access_history[0]["pattern"]) == "column-first", "2-4 must carry 2-3's failed access pattern forward as its Before evidence.")
	main.call("_load_strategy", ProgramTemplatesType.ROW_FIRST, "row-first")
	_assert(not (main.get("apply_program_button") as Button).text.contains("✓"), "Apply is an action, not a claim that the new draft is already applied.")
	main.call("_apply_program")
	main.call("_run_simulation", "Official Test Set")
	var local_trace: SimulationTraceType = main.get("current_trace")
	_assert(int(local_trace.metrics["total_cycles"]) == 105 and int(local_trace.metrics["hardware_cost"]) == 4, "2-4 must meet the target by changing access order without upgrading Cache.")
	_assert(not locality_state.call("concept_unlocked", &"locality"), "Locality terminology must remain locked while the successful Trace is being inspected.")
	main.call("_finish_playback")
	main.call("_review_pending_finding")
	_assert(locality_state.call("concept_unlocked", &"locality"), "Locality must unlock after the player implements the access-order repair.")
	main.call("_start_level", &"access_order")
	_assert((main.get("mission_progress_label") as Label).text == main.call("_t", &"chapter2.progress.complete", [1, 1]), "Completed implementation keeps its earned completion on reopening without a current trace.")
	_assert("访问顺序" in (main.get("profiler_history_label") as Label).text or "access order" in (main.get("profiler_history_label") as Label).text, "2-4 comparison must identify access order as the changed item.")

	main.call("_start_level", &"working_set")
	main.call("_run_simulation", "Official Test Set")
	var working_set_trace: SimulationTraceType = main.get("current_trace")
	_assert(int(working_set_trace.metrics["total_cycles"]) == 210 and int(working_set_trace.metrics["cache_misses"]) == 8, "2-5 must reload all four lines despite already-good row-first order.")
	_assert((main.get("profiler_summary_label") as Label).get_theme_color("font_color") == main.GOOD, "A correct observation with no speed target must use success color rather than an unmet-target warning.")
	main.call("_select_judgment", &"bad_order")
	_assert(main.status_label.text == main.call("_t", &"chapter2.status.working_set_recheck"), "Wrong working-set explanation redirects to pass-boundary evidence without disclosing the result")
	_assert(not bool(locality_state.call("completed_levels").get(&"working_set", false)), "An unsupported explanation cannot earn Working Set")
	main.call("_select_judgment", &"does_not_fit")
	main.call("_finish_playback")
	main.call("_review_pending_finding")
	_assert(locality_state.call("concept_unlocked", &"working_set"), "Working Set must unlock only after the player explains the capacity mismatch.")

	main.call("_start_level", &"blocking")
	_assert(main.get("current_trace") == null, "blocking entry has no current official result.")
	_assert((main.get("mission_progress_label") as Label).text == main.call("_t", &"chapter2.progress.paired_run_required", [0, 1, main.call("_t", catalog.call("title_key", &"working_set"))]), "blocking must name the real prior-task baseline and request a current official run.")
	var blocking_history: Array = main.get("run_history")
	_assert(blocking_history.size() == 1 and int(blocking_history[0]["cycles"]) == 210 and int(blocking_history[0]["block_lines"]) == 0, "2-6 must inherit the unblocked Working Set evidence instead of rerunning it.")
	for group_size: int in [2, 4]:
		var group_button: Button = main.get("block_card_buttons")[group_size]
		_assert(group_button.visible and not group_button.disabled, "2-6 must expose larger groups as experiments, not hide every unsuccessful choice.")
		group_button.pressed.emit()
		main.call("_run_simulation", "Official Test Set")
		var oversized: SimulationTraceType = main.get("current_trace")
		_assert(oversized.passed and int(oversized.metrics["total_cycles"]) == 210 and int(oversized.metrics["cache_misses"]) == 8, "An oversized group must produce the correct result but refetch its lines across passes.")
		_assert((main.get("mission_progress_label") as Label).text == main.call("_t", &"chapter2.progress.target_required", [0, 1]), "Current correct over-target official run retains the actual target feedback.")
		_assert(main.result_label.text.ends_with(main.call("_t", &"chapter2.result.over_limit", [210, 145, 65])), "The unsuccessful legal group must state this run's 210 cycles, 145-cycle limit and 65-cycle overrun together.")
		_assert_result_inspection(main)
		main.call("_finish_playback")
		main.call("_review_pending_finding")
		_assert(not bool(locality_state.call("completed_levels").get(&"blocking", false)) and not locality_state.call("concept_unlocked", &"blocking"), "Grouping alone must not earn completion or reveal the successful finding.")
		if group_size == 2:
			main.call("_start_level", &"blocking")
			_assert(main.get("current_trace") == null and (main.get("mission_progress_label") as Label).text == main.call("_t", &"chapter2.progress.saved_run_required", [0, 1]), "Reopening an unfinished task distinguishes saved official evidence from the current unrun configuration.")
	main.call("_select_block_lines", 1, true)
	_assert(main.get("current_trace") == null and (main.get("mission_progress_label") as Label).text == main.call("_t", &"chapter2.progress.saved_run_required", [0, 1]), "Changing configuration retains historical evidence but requires a new current official result.")
	_assert(not main.result_trace_button.visible, "A configuration change must hide the old run's Trace action.")
	main.call("_inspect_result_trace")
	_assert(main.current_trace == null and main.result_label.text == main.call("_t", &"state.not_run"), "Calling a stale result action cannot reconstruct historical Trace or claim a new run.")
	main.call("_run_simulation", "Official Test Set")
	var blocked: SimulationTraceType = main.get("current_trace")
	_assert(int(blocked.metrics["total_cycles"]) == 138, "2-6 must turn work grouping into a measurable decision against the inherited 210-cycle baseline.")
	_assert(int(blocked.metrics["cache_misses"]) == 4 and int(blocked.metrics["hardware_cost"]) == 4, "2-6 must shrink the active working set without hardware replacement.")
	_assert(main.result_label.text.ends_with(main.call("_t", &"chapter2.result.within_limit", [138, 145, 7])) and not main.result_trace_button.visible, "A real 138-cycle result states its remaining seven-cycle margin without an overrun action.")
	var schedule_groups: Array[Dictionary] = []
	_collect_schedule_groups((main.get("profiler_tree") as Tree).get_root(), schedule_groups)
	_assert(schedule_groups.size() == 8, "The Profiler must persist the four work groups × two passes as inspectable schedule evidence.")
	_assert(
		schedule_groups.size() >= 3
		and schedule_groups[0] == {"pass_index": 0, "work_group_index": 0}
		and schedule_groups[1] == {"pass_index": 1, "work_group_index": 0}
		and schedule_groups[2] == {"pass_index": 0, "work_group_index": 1},
		"Blocked schedule evidence must show both passes for one work group before advancing to the next group."
	)
	_assert(not locality_state.call("concept_unlocked", &"blocking"), "Blocking terminology must remain locked during the successful playback.")
	main.call("_finish_playback")
	main.call("_review_pending_finding")
	_assert(locality_state.call("concept_unlocked", &"blocking"), "Blocking/Tiling must unlock after the implementation succeeds.")

	main.call("_start_level", &"capstone")
	main.call("_open_instrument", &"program")
	for frame: int in range(6): await process_frame
	var program_window: Control = main.instrument_windows[&"program"]
	_assert(program_window.get_global_rect().encloses(main.editor.get_global_rect()) and program_window.get_global_rect().encloses(main.apply_program_button.get_global_rect()), "Code and Apply stay visible before optional syntax reference.")
	main.call("_close_instrument", &"program")
	main.call("_open_instrument", &"test_bench")
	for _layout_frame: int in range(3):
		await process_frame
	var test_window: Control = (main.get("instrument_windows") as Dictionary)[&"test_bench"]
	var host: Control = main.get("instrument_host")
	_assert(Rect2(Vector2.ZERO, host.size).encloses(test_window.get_rect()), "The capstone's 16-value debug grid must scroll inside the test window without expanding beyond the desktop.")
	var official_run: Button = main.get("official_run_button")
	_assert(test_window.get_global_rect().encloses(official_run.get_global_rect()), "Opening the capstone must expose the entire official Run button before scrolling past debug values.")
	var run_parent: Control = official_run.get_parent()
	_assert(not run_parent.get_parent() is ScrollContainer and not run_parent.get_parent().get_parent() is ScrollContainer, "Official Run must remain pinned when the evidence and debug body scrolls.")
	_assert("145" in ((main.get("device_detail_labels") as Dictionary)[&"TestBench"] as Label).text, "The final test node must display its actual 145-cycle goal.")
	var capstone_cache_buttons: Dictionary = main.get("cache_card_buttons")
	var capstone_block_buttons: Dictionary = main.get("block_card_buttons")
	_assert(not (main.get("editor") as TextEdit).editable, "2-7 must keep program changes locked until the given baseline has produced evidence.")
	_assert((capstone_cache_buttons[4] as Button).disabled and (capstone_block_buttons[1] as Button).disabled, "2-7 must prevent hardware or work-group changes before the baseline run.")
	main.call("_run_simulation", "Official Test Set")
	var capstone_baseline: SimulationTraceType = main.get("current_trace")
	_assert(not evidence_button.visible, "Capstone keeps its distinct existing experiment and summary flow.")
	_assert(int(capstone_baseline.metrics["total_cycles"]) == 642 and not bool(main.get("current_goal_met")), "2-7 must start from a new unresolved workload without suggesting a solution.")
	_assert((main.get("result_label") as Label).get_theme_color("font_color") == main.WARNING, "A correct official result over the speed target must remain a warning, distinct from completing the goal.")
	_assert(main.result_label.text.ends_with(main.call("_t", &"chapter2.result.over_limit", [642, 145, 497])), "The unresolved capstone must colocate the measured 642 cycles, public 145-cycle limit and 497-cycle overrun.")
	# Inspect opens a second docked window and can split the original test bench.
	for frame: int in 4: await process_frame
	var result: Label = main.get("result_label")
	var evidence_scroll: ScrollContainer = result.get_parent().get_parent()
	_assert(evidence_scroll.get_global_rect().encloses(result.get_global_rect()), "The initial capstone result must show outcome, actual/expected values and time without scrolling through debug inputs.")
	_assert(evidence_scroll.scroll_vertical == 0 and _fully_visible(main.result_trace_button), "The initial capstone inspection action is reachable at the top of the evidence scroll.")
	_assert_result_inspection(main)
	await process_frame
	_assert(not catalog.call("capstone_modified_experiment_seen", locality_state.call("receipts_for", &"capstone")), "The exact authored capstone baseline must not count as the first modified experiment.")
	var capstone_profiler: Tree = main.get("profiler_tree")
	var raw_cycles: TreeItem = capstone_profiler.get_root().get_child(0)
	var raw_memory: TreeItem = capstone_profiler.get_root().get_child(1)
	_assert(raw_cycles.get_child_count() == 1 and raw_memory.get_child_count() == 1, "Before diagnosis, the capstone Profiler must show raw totals while withholding the aggregate cycle and memory breakdown.")
	var raw_history: String = (main.get("profiler_history_label") as Label).text
	var expected_raw_history: String = "\n".join([
		main.call("_t", &"chapter2.capstone.history.raw_title"),
		main.call("_t", &"chapter2.capstone.history.raw_metrics", [642, 608, 32]),
		main.call("_t", &"chapter2.capstone.history.diagnose_first"),
	])
	_assert(not main.capstone_compare_box.visible, "Comparison list must not leak pre-diagnosis breakdown")
	_assert(raw_history == expected_raw_history, "Run History must share the diagnosis gate and expose only total, CPU WAIT, and request count before the first diagnosis.")
	_assert(not (main.get("editor") as TextEdit).editable, "The baseline alone must not unlock program changes before a diagnosis.")
	_assert((capstone_cache_buttons[4] as Button).disabled and (capstone_block_buttons[1] as Button).disabled, "Hardware and work-group decisions must remain locked until the raw evidence is diagnosed.")
	main.call("_select_cache", 4, true)
	_assert(main.device_detail_labels[&"Cache"].tooltip_text == main.device_detail_labels[&"Cache"].text,"Truncated cache labels reveal the current configuration, not a stale tooltip.")
	_assert(int(main.get("current_cache_lines")) == 1 and main.get("current_trace") == capstone_baseline, "A direct change attempt must not bypass the capstone diagnosis gate.")
	main.call("_select_judgment", &"more_cpu_math")
	_assert(not ((main.get("mission_judgment_buttons") as Dictionary)[&"more_cpu_math"] as Button).text.begins_with("✓"), "An unsupported diagnosis must not display a success checkmark.")
	_assert(not (main.get("editor") as TextEdit).editable and (capstone_cache_buttons[4] as Button).disabled, "An unsupported diagnosis must keep every solution control locked.")
	main.call("_select_judgment", &"repeated_far_fetch")
	_assert(((main.get("mission_judgment_buttons") as Dictionary)[&"repeated_far_fetch"] as Button).text.begins_with("✓") and not ((main.get("mission_judgment_buttons") as Dictionary)[&"more_cpu_math"] as Button).text.begins_with("●"), "Correcting a diagnosis must mark only the supported option and clear the previous selection marker.")
	var revealed_cycles: TreeItem = capstone_profiler.get_root().get_child(0)
	var revealed_memory: TreeItem = capstone_profiler.get_root().get_child(1)
	_assert((main.get("editor") as TextEdit).editable, "A correct evidence diagnosis must unlock program investigation.")
	_assert(not (capstone_cache_buttons[4] as Button).disabled and not (capstone_block_buttons[1] as Button).disabled, "A correct diagnosis must unlock the capstone's existing hardware and work-group decisions.")
	_assert(revealed_cycles.get_child_count() >= 2 and revealed_memory.get_child_count() >= 2, "The full Profiler breakdown must appear only after the correct first diagnosis.")
	main.call("_select_cache", 4, true)
	main.call("_select_block_lines", 1, true)
	_assert(int(main.get("current_block_lines")) == 0, "The first capstone experiment must reject a second simultaneous lever so its result remains attributable.")
	main.call("_run_simulation", "Official Test Set")
	var hardware_solution: SimulationTraceType = main.get("current_trace")
	_assert(int(hardware_solution.metrics["total_cycles"]) == 138 and int(hardware_solution.metrics["hardware_cost"]) == 13, "The capstone must accept a larger-Cache hardware solution.")
	_assert(not main.result_trace_button.visible and main.result_label.text.ends_with(main.call("_t", &"chapter2.result.within_limit", [138, 145, 7])), "The larger-Cache solution retains its real cycle margin and existing observation gate.")
	_assert(catalog.call("capstone_modified_experiment_seen", locality_state.call("receipts_for", &"capstone")), "The first one-lever run must create official evidence without treating receipt creation as observation.")
	_assert(bool(main.call("_capstone_first_experiment_pending")) and not bool(locality_state.call("completed_levels").get(&"capstone", false)), "The first experiment must remain controlled and incomplete until its Trace is observed.")
	main.call("_select_block_lines", 1, true)
	_assert(int(main.get("current_block_lines")) == 0, "A second lever must remain blocked while the first experiment Trace is still unobserved.")
	main.call("_start_level", &"capstone")
	_assert(int(main.get("current_cache_lines")) == 4, "Re-entry retains the player configuration, without treating its old Trace as observed.")
	main.call("_select_judgment", &"repeated_far_fetch")
	main.call("_select_cache", 1, true)
	main.call("_run_simulation", "Official Test Set")
	main.call("_select_judgment", &"repeated_far_fetch")
	main.call("_finish_playback")
	_assert(not locality_state.call("capstone_first_experiment_observed") and not bool(locality_state.call("completed_levels").get(&"capstone", false)), "Re-entering the level and finishing a baseline Trace must not consume an earlier unobserved target receipt or complete the chapter.")
	main.call("_select_cache", 4, true)
	main.call("_run_simulation", "Official Test Set")
	main.call("_finish_playback")
	_assert(locality_state.call("capstone_first_experiment_observed") and not bool(main.call("_capstone_first_experiment_pending")), "Finishing the first experiment Trace must unlock later combination experiments.")
	_assert(bool(locality_state.call("completed_levels").get(&"capstone", false)), "A correct capstone run at or below 145 cycles must complete only after its evidence is observed.")
	_assert(not (main.get("level_completion_overlay") as Control).visible and (main.get("mission_finish_button") as Button).visible, "Capstone completion must leave the lab active so the player may keep optimizing.")
	main.call("_select_cache", 1, true)
	main.call("_select_block_lines", 1, true)
	main.call("_run_simulation", "Official Test Set")
	var software_solution: SimulationTraceType = main.get("current_trace")
	_assert(int(software_solution.metrics["total_cycles"]) == 138 and int(software_solution.metrics["hardware_cost"]) == 4, "The capstone must also accept a lower-cost blocking solution.")
	_assert(not main.result_trace_button.visible and main.result_label.text.ends_with(main.call("_t", &"chapter2.result.within_limit", [138, 145, 7])), "The lower-cost legal solution receives the same measured cycle-margin explanation.")
	_assert((main.get("lab_host") as Control).visible and bool(locality_state.call("completed_levels").get(&"capstone", false)), "Further optimization must remain possible after chapter completion.")
	var observed_options: Array = main.call("_capstone_observed_options")
	_assert(main.capstone_compare_box.visible and main.capstone_compare_list.item_count == observed_options.size(), "Actual cost/cycle alternatives appear above the long event tree")
	_assert(not main.profiler_history_label.text.contains(main.call("_t", &"chapter2.history.observed_options")), "Capstone alternative list is shown once, above Trace, not duplicated in detailed history")
	var observed_costs: Array[int] = []
	for observed: Dictionary in observed_options:
		if observed.cycles == 138: observed_costs.append(int(observed.cost))
	_assert(4 in observed_costs and 13 in observed_costs and 7 not in observed_costs, "Capstone shows actually observed equivalent-speed costs, never an unrun two-line winner")
	var capstone_history: String = (main.get("profiler_history_label") as Label).text
	_assert("642" in capstone_history and "138" in capstone_history and ("个人最佳" in capstone_history or "Personal best" in capstone_history), "Run History must keep Baseline → Current visible and identify the best lower-cost solution after several experiments.")
	var notebook_text: String = (main.get("notebook_label") as RichTextLabel).text
	for learned_term: String in ["CPU WAIT", "Cache", "Locality", "Working Set", "Blocking"]:
		_assert(learned_term in notebook_text or (learned_term == "CPU WAIT" and "CPU 等待" in notebook_text), "The completed Systems Notebook must retain %s." % learned_term)
	main.call("_show_capstone_summary")
	var completion_overlay: Control = main.get("level_completion_overlay")
	_assert(completion_overlay.visible, "Finish Chapter must present a final evidence summary before returning to the map.")
	var summary_text: String = (completion_overlay.get("summary_label") as Label).text
	_assert("642" in summary_text and "138" in summary_text and "4" in summary_text, "The final summary must compare the baseline with the best lower-cost solution.")
	completion_overlay.call("_on_continue_pressed")
	await process_frame
	_assert(current_scene != null and current_scene.scene_file_path=="res://src/campaign/task_tree.tscn", "Final summary returns to the full task tree without forced chapter/demo feedback.")
	main.call("_start_level", &"capstone")
	await process_frame
	var escape_event := InputEventKey.new()
	escape_event.keycode = KEY_ESCAPE
	escape_event.pressed = true
	main.call("_unhandled_key_input", escape_event)
	await process_frame
	_assert((main.get("chapter_map_host") as Control).visible and not (main.get("lab_host") as Control).visible, "Esc from a Chapter 2 level must return to its level-selection map.")
	main.call("_unhandled_key_input", escape_event)
	for _hub_frame: int in range(3):
		await process_frame
	var returned_hub: Control = root.get_node_or_null("PrototypeHub")
	_assert(returned_hub != null, "A second Esc from the Chapter 2 map must return to chapter selection.")
	_assert(returned_hub != null and not (returned_hub.get("options_overlay") as Control).visible, "The Esc used to enter chapter selection must not leak into and open its Options menu.")

	main.queue_free()
	await process_frame
	await _additional_result_checks(scene)
	if DisplayServer.get_name() != "headless" and "--locality-outcome-capture" in OS.get_cmdline_user_args():
		await _capture_outcomes(scene)
	else:
		print("NOT_RUN: locality outcome renderer/pointer/Space; use --locality-outcome-capture without --headless")
	if failures.is_empty():
		print("PASS: complete seven-level Chapter 2 progression, concept reveals, comparisons, and multiple capstone solutions passed")
		quit(0)
	else:
		for failure: String in failures:
			push_error(failure)
		print("FAIL: %d Chapter 2 UI assertion(s) failed" % failures.size())
		quit(1)


func _first_event(trace: SimulationTraceType, kind: StringName) -> SimulationEventType:
	for event: SimulationEventType in trace.events:
		if event.kind == kind:
			return event
	return null


func _assert(condition: bool, message: String) -> void:
	check_count += 1
	if not condition:
		failures.append(message)


func _assert_debug_result(main: Control) -> void:
	var trace: SimulationTraceType = main.get("current_trace")
	var outcome: String = main.call("_t", &"outcome.correct" if trace.passed else &"outcome.incorrect")
	_assert(not main.result_trace_button.visible and main.result_label.text == main.call("_t", &"test_bench.result", [outcome, trace.result_value, trace.expected_value, int(trace.metrics["total_cycles"])]), "Debug output cannot claim an official cycle limit or offer official Trace inspection.")


func _inspection_authority(main: Control) -> String:
	var save: Node = root.get_node("GlobalSave")
	var snapshot: Dictionary = save.call("_save_snapshot")
	snapshot.erase("saved_at_utc")
	var files: Dictionary = {}
	for path: String in [save.storage_path, save.storage_path + ".bak", save.workbench_storage_path, "user://personal_task_records_v1.json"]:
		files[path] = FileAccess.get_sha256(path) if FileAccess.file_exists(path) else "absent"
	var navigation: Node = root.get_node("TaskNavigation")
	return JSON.stringify({"game":snapshot,"files":files,"best":root.get_node("PersonalRecords").best,"nav":{"selected":navigation.selected,"pending":navigation.pending,"from_tree":navigation.from_tree,"last":navigation.last_visited_task},"judgment":main.selected_judgment,"completed_playback":main.playback_completed}, "", true)


func _assert_result_inspection(main: Control) -> void:
	var trace: SimulationTraceType = main.get("current_trace")
	var signature: String = trace.canonical_signature()
	var before: String = _inspection_authority(main)
	var index: int = -1
	for event_index: int in range(trace.events.size()):
		if trace.events[event_index].kind in [&"cache_miss", &"ram_access"]:
			index = event_index
			break
	_assert(index >= 0 and main.result_trace_button.visible and not main.playback_completed, "The measured overrun offers a real fetch event before playback is complete.")
	if index < 0: return
	main.result_trace_button.pressed.emit()
	main.result_trace_button.pressed.emit()
	var event: SimulationEventType = trace.events[index]
	_assert(main.current_trace == trace and trace.canonical_signature() == signature and int(main.playback_index) == index and not main.playback_running, "Repeated result inspection pauses at the first actual fetch in the same immutable Trace.")
	_assert(main.highlighted_source_line == event.source_line and main.playback_label.text == main.call("_t", &"trace.playback.event", [index + 1, trace.events.size(), event.cycle, event.duration, event.source_line, main.call("_event_message", event)]), "Inspection displays the selected original event's exact cycle and source line.")
	_assert(_inspection_authority(main) == before, "Result inspection preserves judgment, unfinished playback, all saved game authority and protected save bytes.")


func _check_mission_first_screen(scene: PackedScene) -> void:
	var localization: Node = root.get_node("Localization")
	var original_locale: String = localization.current_locale()
	var original_size := root.size
	var original_scale := root.content_scale_size
	var mode: Node = root.get_node("GameMode")
	mode.set_mode(&"test")
	root.size = Vector2i(1280, 720)
	root.content_scale_size = Vector2i(1280, 720)
	for locale: String in ["zh_CN", "en"]:
		localization.set_locale(locale)
		var host: Control = scene.instantiate()
		root.add_child(host)
		for frame: int in 4: await process_frame
		host._start_level(&"nearby_storage")
		for frame: int in 6: await process_frame
		var card: Control = host.journey_context
		_assert(host.workbench_goal_label.text == host._t(&"chapter2.workbench.nearby_goal") and host.test_goal_label.text == host._t(&"chapter2.test_bench.nearby_goal") and host.mission_judgment_buttons.is_empty(), locale + ": 2-2 compares two paths without asking for a judgment.")
		var early: String = (card.action_label.text + card.verify_label.text + card.context_label.text + host.device_detail_labels[&"TestBench"].text).to_lower()
		_assert(not _reveals_cache_term(early) and not early.contains("hit") and not early.contains("miss "), locale + ": 2-2 keeps nearby storage terminology until review.")
		host._start_level(&"access_order")
		for frame: int in 6: await process_frame
		_assert(_fully_visible(card.verify_label) and card.verify_label.text.contains("105"), locale + ": 2-4 shows the entire official target on the first 720p screen.")
		host.queue_free()
		await process_frame
	root.size = original_size
	root.content_scale_size = original_scale
	localization.set_locale(original_locale)
	mode.set_mode(&"game")


func _additional_result_checks(scene: PackedScene) -> void:
	var main: Control = scene.instantiate()
	root.add_child(main)
	await process_frame
	main.call("_start_level", &"access_order")
	main.call("_load_strategy", ProgramTemplatesType.ROW_FIRST.replace("acc = 0", "acc = 1"), "row-first")
	main.call("_apply_program")
	main.call("_run_simulation", "Official Test Set")
	_assert(not main.current_trace.passed and main.result_label.text.begins_with(main.call("_t", &"outcome.incorrect")) and not main.result_trace_button.visible, "A valid program with incorrect output must explain output failure before any performance navigation.")
	main.call("_open_instrument", &"profiler", true)
	for frame: int in 4: await process_frame
	_assert_evidence_layout(main)
	main.call("_run_simulation", "Debug Data")
	_assert_debug_result(main)
	var edits: Dictionary = {"signals":0}
	main.call("_highlight_source_line", 2)
	_assert(not main.editor.get_line_background_color(1).is_equal_approx(Color.TRANSPARENT), "An observed source line is marked before the insertion.")
	main.editor.text_changed.connect(func() -> void: edits.signals += 1)
	main.editor.set_caret_line(0)
	main.editor.set_caret_column(0)
	main.editor.insert_text_at_caret("# unapplied draft\n")
	await process_frame
	_assert(int(edits.signals) > 0 and main.program_dirty, "The actual CodeEdit insertion emits its editing signal and leaves an unapplied draft.")
	_assert(main.current_trace == null and not main.result_trace_button.visible, "Even an unapplied draft invalidates the current result and its event action.")
	for line: int in main.editor.get_line_count():
		_assert(main.editor.get_line_background_color(line).is_equal_approx(Color.TRANSPARENT), "No shifted source highlight survives draft insertion on line %d." % line)
	var draft_notice: String = main.journey_context.evidence_label.text
	for dataset: String in ["Debug Data", "Official Test Set"]:
		main.call("_run_simulation", dataset)
		_assert(main.current_trace == null and main.journey_context.evidence_label.text == draft_notice, "Blocked %s preserves the draft warning until a measurement exists." % dataset)
	var before: String = _inspection_authority(main)
	main.call("_inspect_result_trace")
	_assert(_inspection_authority(main) == before and main.current_trace == null, "An old signal after draft invalidation is a protected no-op, not a replay from history.")
	main.queue_free()
	await process_frame


func _assert_evidence_layout(main: Control) -> void:
	var entry: Button = main.terminology_handbook.entry_button
	var bar: ProgressBar = main.trace_progress
	_assert(_fully_visible(entry) and _fully_visible(bar) and bar.size.y >= 9.0, "Handbook and playback progress retain their full bounds.")
	_assert(not entry.get_global_rect().intersects(bar.get_global_rect()) and not entry.get_global_rect().intersects(main.playback_label.get_global_rect()), "Handbook leaves the playback caption and progress endpoint clear.")
	var tree: Tree = main.profiler_tree
	var font: Font = tree.get_theme_font("font")
	var font_size: int = tree.get_theme_font_size("font_size")
	var row := tree.get_root()
	while row != null and row.get_metadata(0) == null:
		row = row.get_next_in_tree()
	_assert(row != null and tree.is_visible_in_tree(), "Profiler exposes measured event rows.")
	if row == null: return
	var indent: int = tree.get_theme_constant("item_margin")
	var group_width: float = font.get_string_size(row.get_parent().get_text(0), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	_assert(tree.get_column_width(0) >= 2 * indent + group_width, "Profiler fits the fetch group heading.")
	_assert(tree.get_column_width(1) >= font.get_string_size(row.get_text(1), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x, "Profiler retains the data block or cache line value.")
	while row != null:
		var prefix: String = row.get_text(0).get_slice(" · A[", 0)
		_assert(tree.get_column_width(0) >= 3 * indent + font.get_string_size(prefix, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x, "Profiler fits cycle and source line: " + prefix)
		row = row.get_next()


func _fully_visible(control: Control) -> bool:
	var rect: Rect2 = control.get_global_rect()
	if not control.is_visible_in_tree() or not root.get_visible_rect().encloses(rect): return false
	var ancestor: Node = control.get_parent()
	while ancestor != null:
		if ancestor is Control and ancestor.clip_contents and not ancestor.get_global_rect().encloses(rect): return false
		ancestor = ancestor.get_parent()
	return true


func _capture_frame(name: String) -> void:
	await RenderingServer.frame_post_draw
	var path: String = "user://locality-outcome-captures/" + name + ".png"
	_assert(not FileAccess.file_exists(path), "A locality frame never overwrites existing evidence: " + name)
	if FileAccess.file_exists(path): return
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	_assert(root.get_texture().get_image().save_png(path) == OK, "The actual locality result frame saves: " + name)
	captures.append({"path":ProjectSettings.globalize_path(path),"sha256":FileAccess.get_sha256(path)})


func _capture_outcomes(scene: PackedScene) -> void:
	if is_instance_valid(current_scene):
		current_scene.queue_free()
		current_scene = null
		await process_frame
	var localization: Node = root.get_node("Localization")
	var old_locale: String = localization.call("current_locale")
	var old_size: Vector2i = root.size
	var old_scale: Vector2i = root.content_scale_size
	for locale: String in ["zh_CN", "en"]:
		_assert(localization.call("set_locale", locale), "The result matrix uses the actual requested locale.")
		for dimensions: Vector2i in [Vector2i(1280,720), Vector2i(1440,900), Vector2i(1920,1080)]:
			root.size = dimensions
			root.content_scale_size = dimensions
			var main: Control = scene.instantiate()
			root.add_child(main)
			for frame: int in 4: await process_frame
			main.call("_start_level", &"blocking")
			main.call("_select_block_lines", 2, true)
			main.call("_run_simulation", "Official Test Set")
			main.call("_open_instrument", &"test_bench", true)
			for frame: int in 4: await process_frame
			var name: String = locale + "-" + str(dimensions.x) + "x" + str(dimensions.y)
			_assert(root.get_texture().get_size() == Vector2(dimensions), name + ": the rendered viewport matches the requested capture size.")
			var body: ScrollContainer = main.result_label.get_parent().get_parent()
			_assert(body.scroll_vertical == 0, name + ": the first result is visible without scrolling.")
			_assert(main.result_label.text.ends_with(main.call("_t", &"chapter2.result.over_limit", [210,145,65])), "Both locales render the original legal 210/145/+65 result.")
			_assert(_fully_visible(main.result_label) and _fully_visible(main.result_trace_button) and _fully_visible(main.official_run_button), "Default result, cycle condition, manual evidence action and Run remain fully inside the original window and Scroll.")
			_assert(main.result_label.get_theme_font_size("font_size") == 20, "The result keeps its original 20px native text.")
			await _capture_frame(name + "-result")
			var before: String = _inspection_authority(main)
			var point: Vector2 = main.result_trace_button.get_global_rect().get_center()
			var motion := InputEventMouseMotion.new()
			motion.position = point
			root.push_input(motion, true)
			await process_frame
			_assert(root.gui_get_hovered_control() == main.result_trace_button, "The actual pointer reaches the result action instead of a covering instrument.")
			for down: bool in [true, false]:
				var mouse := InputEventMouseButton.new()
				mouse.position = point; mouse.button_index = MOUSE_BUTTON_LEFT; mouse.pressed = down
				root.push_input(mouse, true)
				await process_frame
			_assert(not main.playback_running and main.selected_profiler_event_index >= 0 and _inspection_authority(main) == before, "Actual pointer inspection selects an original event without completing or writing game authority.")
			for frame: int in 4: await process_frame
			_assert_evidence_layout(main)
			await _capture_frame(name + "-trace")
			main.call("_open_instrument", &"test_bench", true)
			main.result_trace_button.grab_focus()
			for down: bool in [true, false]:
				var key := InputEventKey.new()
				key.keycode = KEY_SPACE; key.physical_keycode = KEY_SPACE; key.pressed = down
				root.push_input(key, true)
				await process_frame
			_assert(main.focused_instrument == &"profiler" and _inspection_authority(main) == before, "Space on the same manual result button opens the original Profiler without granting progress.")
			_assert_result_inspection(main)
			main.queue_free()
			await process_frame
	root.size = old_size
	root.content_scale_size = old_scale
	localization.call("set_locale", old_locale)
	var receipt: String = "user://locality-outcome-captures/receipt.json"
	_assert(not FileAccess.file_exists(receipt), "The result capture receipt is new.")
	if not FileAccess.file_exists(receipt):
		var file := FileAccess.open(receipt, FileAccess.WRITE)
		_assert(file != null, "The result capture receipt opens.")
		if file != null:
			file.store_string(JSON.stringify({"checks":check_count,"failures":failures,"frames":captures,"fixture":"Original Chapter 2 controller progression; Chapter 1 route prerequisite is a test fixture, not a new-player playthrough."}, "", true))
			file.close()


func _reveals_cache_term(text: String) -> bool:
	var normalized := text.to_lower()
	return "cache" in normalized or "缓存" in text or "命中" in text or "未命中" in text


func _collect_schedule_groups(item: TreeItem, output: Array[Dictionary]) -> void:
	if item == null:
		return
	var metadata: Variant = item.get_metadata(1)
	if metadata is Dictionary and metadata.has("pass_index") and metadata.has("work_group_index"):
		output.append((metadata as Dictionary).duplicate())
	for child_index: int in range(item.get_child_count()):
		_collect_schedule_groups(item.get_child(child_index), output)
