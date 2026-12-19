class_name HardwareFoundations
extends Control

const VisualLayout = preload("res://src/hardware_foundations/component_visual_layout.gd")
var pending_visual_snapshot: Dictionary = {}

const ConstructionInvestigationType = preload("res://src/hardware_foundations/construction_investigation.gd")

const LogicComponentType = preload("res://src/circuit/logic_component.gd")
const LogicCircuitType = preload("res://src/circuit/logic_circuit.gd")
const LogicSignalType = preload("res://src/circuit/logic_signal.gd")
const CircuitAnalyzerType = preload("res://src/circuit/circuit_analyzer.gd")
const CircuitSimulatorType = preload("res://src/circuit/circuit_simulator.gd")
const CircuitLiveStateType = preload("res://src/circuit/circuit_live_state.gd")
const CircuitEventType = preload("res://src/circuit/circuit_event.gd")
const CircuitTraceType = preload("res://src/circuit/circuit_trace.gd")
const HalfAdderTestBenchType = preload("res://src/circuit/half_adder_test_bench.gd")
const ReusableHalfAdderType = preload("res://src/circuit/reusable_half_adder.gd")
const DigitalValueType = preload("res://src/circuit/digital_value.gd")
const PrologueEventType = preload("res://src/circuit/prologue_event.gd")
const PrologueSimulationResultType = preload("res://src/circuit/prologue_simulation_result.gd")
const PrologueSimulatorType = preload("res://src/circuit/prologue_simulator.gd")
const ReusableComponentType = preload("res://src/circuit/reusable_component.gd")
const CircuitGraphEditType = preload("res://src/hardware_foundations/circuit_graph_edit.gd")
const CircuitTraceOverlayType = preload("res://src/hardware_foundations/circuit_trace_overlay.gd")
const SignalNotationType = preload("res://src/ui/signal_notation.gd")
const CircuitComponentSymbolType = preload("res://src/hardware_foundations/circuit_component_symbol.gd")
const CircuitModuleRowType = preload("res://src/hardware_foundations/circuit_module_row.gd")
const ComponentPaletteItemType = preload("res://src/hardware_foundations/component_palette_item.gd")
const CircuitWorkbenchStoreType = preload("res://src/hardware_foundations/circuit_workbench_store.gd")
const CampaignMapViewType = preload("res://src/hardware_foundations/campaign_map_view.gd")
const EncapsulationEffectType = preload("res://src/hardware_foundations/encapsulation_effect.gd")
const PrologueLevelCatalogType = preload("res://src/hardware_foundations/prologue_level_catalog.gd")
const PlayerContentStateType = preload("res://src/content/player_content_state.gd")
const FloatingInstrumentPanelType = preload("res://src/ui/floating_instrument_panel.gd")
const FullscreenButtonType = preload("res://src/ui/fullscreen_button.gd")
const GameModeSelectorType = preload("res://src/ui/game_mode_selector.gd")
const LevelCompletionOverlayType = preload("res://src/ui/level_completion_overlay.gd")
const PlaytestFeedbackOverlayType = preload("res://src/playtest/playtest_feedback_overlay.gd")
const WirePaletteType = preload("res://src/ui/wire_palette.gd")
const SignalLevelButtonType = preload("res://src/ui/signal_level_button.gd")
const TerminologyHandbookType = preload("res://src/ui/terminology_handbook.gd")
const LinkedMissionTextType = preload("res://src/ui/linked_mission_text.gd")
const MissionNarrativeCatalogType = preload("res://src/ui/mission_narrative_catalog.gd")
const UiTypographyType = preload("res://src/ui/ui_typography.gd")
const InstrumentThemeType = preload("res://src/ui/instrument_theme.gd")

const BACKGROUND := Color("0e161c")
const PANEL := Color("1a252e")
const PANEL_DARK := Color("101725")
const ACCENT := Color("7fcbd6")
const GOOD := Color("7fd8a4")
const WARNING := Color("f0c674")
const BAD := Color("e8848c")
const PURPLE := Color("aab6e6")
const MUTED := Color("8fa3ad")
const TEXT := Color("e2ebef")
const PORT_TYPE: int = 1
const SIGNAL_HIGH := GOOD
const SIGNAL_LOW := BAD
const SIGNAL_HIGH_Z := Color("8b929d")
const GRAPH_KEYBOARD_PAN_SPEED: float = 720.0
const MIN_CLOCK_PERIOD_SECONDS: float = 0.05
const MAX_CLOCK_PERIOD_SECONDS: float = 2.0
const DEFAULT_CLOCK_PERIOD_SECONDS: float = 0.5
const MIN_PLAYBACK_FREQUENCY_HZ: float = 0.5
const MAX_PLAYBACK_FREQUENCY_HZ: float = 120.0
const COMPLETION_SUMMARY_KEYS := {
	&"selector": &"exploration.selector.summary",
	&"selector4": &"exploration.selector4.summary",
	&"parity": &"exploration.parity.summary",
	&"alarm": &"exploration.alarm.summary",

	&"delay": &"exploration.delay.summary",
	&"tutorial": &"hardware.completion.summary.tutorial",
	&"half_adder": &"hardware.completion.summary.half_adder",
	&"full_adder": &"hardware.completion.summary.full_adder",
	&"alu": &"hardware.completion.summary.alu",
	&"latch": &"hardware.completion.summary.latch",
	&"register": &"hardware.completion.summary.register",
	&"ram": &"hardware.completion.summary.ram",
	&"cpu": &"hardware.completion.summary.cpu",
	&"load_store": &"hardware.completion.summary.load_store",
}
const GRAPH_NODE_CONTENT_ORIGIN := Vector2(7.0, 32.0)

var current_phase: StringName = &"tutorial"
var current_circuit: LogicCircuit
var current_trace: CircuitTrace
var live_state: CircuitLiveStateType
var live_refresh_queued: bool = false
var live_state_key: String = ""
var live_analysis_count: int = 0
var official_report: Dictionary = {}
# Presentation only: live previews are not player-requested test runs.
var board_has_explicit_run: bool = false
var official_passed: bool = false
var passing_topology_signature: String = ""
var sealed_half_adder: ReusableHalfAdder
var level_catalog := PrologueLevelCatalogType.new()
var prologue_simulator := PrologueSimulatorType.new()
var game_player_content = null
var test_player_content := PlayerContentStateType.new()
var player_content = null
var component_library: Dictionary = {}
var completed_levels: Dictionary = {}
var campaign_level_buttons: Dictionary[StringName, Button] = {}
var current_level_id: StringName = &""
var current_level_definition: Dictionary = {}
var prologue_live_result: PrologueSimulationResult
var prologue_report: Dictionary = {}
var prologue_runtime_state: Dictionary = {}
var prologue_prior_outputs: Dictionary = {}
var alu_case_groups: Array[VBoxContainer] = []
var alu_group_buttons: Array[Button] = []
var alu_case_outcomes: Dictionary = {}
var construction_investigation: VBoxContainer
var prologue_input_controls: Dictionary[StringName, Control] = {}
var prologue_case_labels: Array[Label] = []
var storage_state_label: Label
var storage_reset_button: Button
var storage_playback_values: Dictionary[StringName, DigitalValue] = {}
var prologue_level_completed_view: bool = false
var sealing_level_id: StringName = &""
var pending_sealed_circuit: LogicCircuit

var graph_stack: Control
var graph: CircuitGraphEdit
var campaign_map_view: CampaignMapViewType
var trace_overlay: CircuitTraceOverlay
var encapsulation_effect: EncapsulationEffect
var side_box: VBoxContainer
var bench_actions: VBoxContainer
var task_box: VBoxContainer
var component_palette_box: VBoxContainer
var component_inspector_box: VBoxContainer
var workbench_store = null
var workbench_save_pending: bool = false
var workbench_menu_button: MenuButton
var workbench_seed_preview: SavedContentPreview
var workbench_seed_note: Label
var workbench_name_dialog: Control
var workbench_name_edit: LineEdit
var workbench_name_title: Label
var workbench_create_button: Button
var hint_button: Button
var hint_exit_button: Button
var editor_toolbar: Control
var hub_button: Button
var desktop_windows: Dictionary[StringName, FloatingInstrumentPanel] = {}
var desktop_window_buttons: Dictionary[StringName, Button] = {}
var desktop_z_counter: int = 100
var phase_label: Label
var status_label: Label
var trace_caption_label: Label
var diagnostics_label: Label
var tutorial_next_button: Button
var seal_button: Button
var input_a_button: CheckButton
var input_b_button: CheckButton
var debug_result_label: Label
var official_case_labels: Array[Label] = []
var official_button: Button
var pause_button: Button
var trace_step_button: Button
var finish_official_button: Button
var clock_period_control: SpinBox
var component_menu_button: MenuButton
var wire_color_menu_button: MenuButton
var mode_selector: GameModeSelectorType
var fullscreen_button: FullscreenButtonType
var level_completion_overlay: LevelCompletionOverlay
var playtest_feedback_overlay: PlaytestFeedbackOverlay
var terminology_handbook: TerminologyHandbookType

var component_catalog: Dictionary[StringName, LogicComponent] = {}
var component_nodes: Dictionary[StringName, GraphNode] = {}
var component_symbols: Dictionary[StringName, CircuitComponentSymbol] = {}
var component_row_labels: Dictionary[StringName, Array] = {}
var component_state_labels: Dictionary[StringName, Label] = {}
var component_idle_state_text: Dictionary[StringName, String] = {}
var playback_initial_component_state_text: Dictionary[StringName, String] = {}
var playback_initial_storage_values: Dictionary = {}
var layout_positions: Dictionary[StringName, Vector2] = {}
var wire_history: Array[Dictionary] = []
var redo_history: Array[Dictionary] = []
var active_erase_action: Dictionary = {}
var junction_counter: int = 0
var history_replaying: bool = false
var node_move_start_positions: Dictionary = {}
var clipboard_components: Array[Dictionary] = []
var clipboard_wires: Array[Dictionary] = []
var clipboard_paste_count: int = 0
var pasted_component_counter: int = 0
var component_menu_templates: Dictionary = {}
var component_menu_template_keys: Array[String] = []
var palette_search: LineEdit
var palette_scope: OptionButton
var palette_owned: CheckBox
var palette_groups: Array[Control] = []
var palette_cards: Array[Control] = []
var palette_empty: Label
var component_palette_items: Dictionary[String, Control] = {}
var component_palette_needs_initial_layout: bool = true
var level_palette_templates: Array[LogicComponent] = []
var armed_component_template_key: String = ""
var placed_component_counter: int = 0
var builtin_connection_drag_active: bool = false
var editor_toolbar_buttons: Array[Button] = []
var active_wire_color_index: int = WirePaletteType.DEFAULT_INDEX
var graph_pan_keys: Dictionary[Key, bool] = {}
var body_drag_component_id: StringName = &""
var body_drag_pointer_origin: Vector2 = Vector2.ZERO
var body_drag_positions: Dictionary = {}
var body_drag_moved: bool = false

var active_workbench_namespace: StringName = &""
var active_workbench_name: String = ""
var workbench_reference_snapshot: Dictionary = {}
var new_workbench_blank: bool = false
var new_workbench_duplicate: bool = false
var workbench_seed_snapshot: Dictionary = {}
var workbench_answer_wires: Array[Dictionary] = []
var pending_workbench_wires: Array[Dictionary] = []
var workbench_save_queued: bool = false
var hint_mode: bool = false
var hint_level: int = 0
var hint_return_level_id: StringName = &""
var hint_player_view: Dictionary = {}
var pending_hint_player_view: Dictionary = {}
var viewed_hint_levels: Dictionary[String, int] = {}
var pending_hint_level: int = 0
var hint_confirmation: Control
var yi_help_card: PanelContainer
var hint_confirmation_text: Label
var hint_confirm_button: Button
var hint_cancel_button: Button
var mission_summary_button: Button
var journey_context
var mission_briefing_active: bool = false
var mission_briefing_page: int = 0
var mission_briefing_panel: VBoxContainer
var mission_briefing_continue_button: Button
var mission_briefing_previous_button: Button
var mission_compact: bool = false
var mission_expanded_rect: Rect2 = Rect2()
var cpu_stage_index: int = 0
var cpu_stage_label: Label
var cpu_stage_button: Button

var tutorial_created_wire: bool = false
var tutorial_changed_input: bool = false
var tutorial_removed_wire: bool = false
var tutorial_reconnected_wire: bool = false
var tutorial_valid_run: bool = false
var tutorial_check_labels: Dictionary[StringName, Label] = {}

var playback_index: int = 0
var playback_elapsed: float = 0.0
var clock_period_seconds: float = DEFAULT_CLOCK_PERIOD_SECONDS
var playback_running: bool = false
var animate_next_live_refresh: bool = false
var playback_batches: Array[Dictionary] = []
var active_components: Array[StringName] = []
var active_connections: Array[Dictionary] = []
var active_component: StringName = &""
var active_connection: Dictionary = {}
var official_sequence_active: bool = false
var official_finish_requested: bool = false
var official_sequence_generation: int = 0
var official_sequence_kind: StringName = &""
var official_sequence_index: int = 0
var official_sequence_circuit: LogicCircuit
var official_sequence_results: Array[Dictionary] = []
var official_sequence_pending_result: Dictionary = {}
var official_sequence_runtime_state: Dictionary = {}
var official_sequence_prior_outputs: Dictionary = {}
var official_sequence_previous_storage_state: String = ""
var official_sequence_completion_queued: bool = false
var sealing: bool = false
var sealing_elapsed: float = 0.0
var continue_after_seal: bool = false


func _ready() -> void:
	add_to_group("workspace_owners")
	WindowMode.window_mode_changing.connect(_cancel_window_gestures)
	game_player_content = GlobalSave.game_player_content
	_configure_workbench_store()
	_build_theme()
	_build_interface()
	_create_hint_confirmation()
	terminology_handbook = TerminologyHandbookType.new()
	add_child(terminology_handbook)
	_activate_content_state()
	var requested_task: StringName = TaskNavigation.consume("hardware_foundations")
	if not requested_task.is_empty(): call_deferred("_start_campaign_level",requested_task)
	GameMode.mode_changed.connect(_on_game_mode_changed)
	var user_arguments: PackedStringArray = GameMode.capture_arguments()
	var preparing_capture: bool = (
		"--capture-prologue-map" in user_arguments
		or "--capture-prologue-ram-default" in user_arguments
		or "--capture-prologue-cpu-default" in user_arguments
		or "--capture-prologue-storage" in user_arguments
		or "--capture-prologue-cpu" in user_arguments
		or "--capture-schematic-signal" in user_arguments
		or "--capture-component-processing" in user_arguments
		or "--capture-component-placement" in user_arguments
		or "--capture-transformed-placement" in user_arguments
		or "--capture-wiring-guides" in user_arguments
		or "--capture-selection-highlight" in user_arguments
		or "--capture-workbench-hint" in user_arguments
		or "--capture-workbench-create" in user_arguments
		or "--capture-level-completion" in user_arguments
		or "--capture-mission-briefing" in user_arguments
		or "--capture-mission-compact" in user_arguments
		or "--capture-half-adder-briefing" in user_arguments
		or "--capture-official-sequence" in user_arguments
		or "--capture-prologue-full-adder" in user_arguments
		or "--capture-prologue-alu" in user_arguments
		or "--capture-prologue-latch" in user_arguments
		or "--capture-prologue-register" in user_arguments
		or "--capture-component-inspector" in user_arguments
		or "--capture-cpu-success" in user_arguments
		or "--capture-prologue-tutorial" in user_arguments
		or "--capture-prologue-half-adder" in user_arguments
	)
	if preparing_capture:
		# Capture helpers need a deterministic non-empty provenance circuit. Normal
		# play starts on the dependency map instead of silently bypassing it.
		_show_tutorial(false)
	else:
		_open_campaign_map()
	# The phase builders run before containers receive their final viewport size.
	# Reapply the initial window arrangement once against the real desktop bounds.
	call_deferred("_layout_desktop_windows")
	if "--capture-prologue-tutorial" in user_arguments:
		call_deferred("_show_tutorial", false)
	elif "--capture-prologue-half-adder" in user_arguments:
		call_deferred("_prepare_half_adder_level_capture")
	elif "--capture-cpu-success" in user_arguments:
		call_deferred("_prepare_cpu_success_capture")
	elif "--capture-component-inspector" in user_arguments:
		call_deferred("_prepare_component_inspector_capture")
	elif "--capture-prologue-full-adder" in user_arguments:
		call_deferred("_prepare_prologue_level_capture", &"full_adder")
	elif "--capture-prologue-alu" in user_arguments:
		call_deferred("_prepare_prologue_level_capture", &"alu")
	elif "--capture-prologue-latch" in user_arguments:
		call_deferred("_prepare_prologue_level_capture", &"latch")
	elif "--capture-prologue-register" in user_arguments:
		call_deferred("_prepare_prologue_level_capture", &"register")
	elif "--capture-prologue-ram-default" in user_arguments:
		call_deferred("_prepare_prologue_level_capture", &"ram")
	elif "--capture-prologue-cpu-default" in user_arguments:
		call_deferred("_prepare_prologue_level_capture", &"cpu")
	elif "--capture-mission-compact" in user_arguments:
		call_deferred("_prepare_mission_compact_capture")
	elif "--capture-official-sequence" in user_arguments:
		call_deferred("_prepare_official_sequence_capture")
	elif "--capture-half-adder-briefing" in user_arguments:
		call_deferred("_prepare_half_adder_briefing_capture")
	elif "--capture-mission-briefing" in user_arguments:
		call_deferred("_prepare_mission_briefing_capture")
	elif "--capture-workbench-create" in user_arguments:
		call_deferred("_prepare_workbench_create_capture")
	elif "--capture-level-completion" in user_arguments:
		call_deferred("_prepare_level_completion_capture")
	elif "--capture-workbench-hint" in user_arguments:
		call_deferred("_prepare_workbench_hint_capture")
	elif "--capture-wiring-guides" in user_arguments:
		call_deferred("_prepare_wiring_guides_capture")
	elif "--capture-selection-highlight" in user_arguments:
		call_deferred("_prepare_selection_highlight_capture")
	elif "--capture-component-placement" in user_arguments:
		call_deferred("_prepare_component_placement_capture")
	elif "--capture-transformed-placement" in user_arguments:
		call_deferred("_prepare_transformed_placement_capture")
	elif "--capture-prologue-map" in user_arguments:
		call_deferred("_prepare_prologue_map_capture")
	elif "--capture-prologue-storage" in user_arguments:
		call_deferred("_prepare_prologue_storage_capture")
	elif "--capture-prologue-cpu" in user_arguments:
		call_deferred("_prepare_prologue_cpu_capture")
	elif "--capture-component-processing" in user_arguments:
		call_deferred("_prepare_component_processing_capture")
	elif "--capture-schematic-signal" in user_arguments:
		call_deferred("_prepare_schematic_signal_capture")
	set_process(true)


func _prepare_mission_briefing_capture() -> void:
	await get_tree().process_frame
	_begin_mission_briefing()


func _prepare_mission_compact_capture() -> void:
	await get_tree().process_frame
	_begin_mission_briefing()
	_advance_mission_briefing()
	_advance_mission_briefing()
	_advance_mission_briefing()
	_advance_mission_briefing()


func _prepare_half_adder_briefing_capture() -> void:
	await get_tree().process_frame
	_start_challenge(true)
	_advance_mission_briefing()


func _prepare_official_sequence_capture() -> void:
	await get_tree().process_frame
	completed_levels[&"tutorial"] = true
	_start_challenge(false)
	for wire: Dictionary in _half_adder_reference_wires():
		_on_connection_request(
			wire["from_node"], int(wire.get("from_port", 0)),
			wire["to_node"], int(wire.get("to_port", 0))
		)
	_run_official()
	playback_running = false
	if not playback_batches.is_empty():
		_show_playback_batch(playback_batches[0], 0.45)


func _prepare_workbench_hint_capture() -> void:
	await get_tree().process_frame
	_enter_hint_workbench()
	_show_hint_level(2)


func _prepare_level_completion_capture() -> void:
	await get_tree().process_frame
	level_completion_overlay.audio_enabled = "--capture-completion-audio" in OS.get_cmdline_user_args()
	_show_level_completion(&"tutorial")


func _prepare_workbench_create_capture() -> void:
	await get_tree().process_frame
	_show_new_workbench_dialog()


func _input(event: InputEvent) -> void:
	if operation_demo != null and operation_demo.running and (event is InputEventMouseButton or event is InputEventKey) and event.is_pressed():
		operation_demo.stop() # Real input always takes over; never consume it.
	if pending_hint_level > 0:
		if event is InputEventKey and event.is_pressed() and event.keycode == KEY_ESCAPE:
			_cancel_hint_confirmation()
			get_viewport().set_input_as_handled()
		return
	if terminology_handbook != null and terminology_handbook.handle_escape(event):
		get_viewport().set_input_as_handled()
		return
	# A modal owns its keyboard as well as its pointer. Editor shortcuts must
	# not recolor, select or mutate the board beneath Settings, completion or Handbook.
	if (terminology_handbook != null and terminology_handbook.is_open()) \
			or (level_completion_overlay != null and level_completion_overlay.visible) \
			or (workbench_name_dialog != null and workbench_name_dialog.visible) \
			or is_instance_valid(WindowMode.settings_layer):
		graph_pan_keys.clear()
		return
	# Help is read-only, so it also works with text focus and on the hint canvas.
	if event is InputEventKey and event.pressed and not event.echo \
			and event.keycode == KEY_F1 and not event.ctrl_pressed \
			and not event.meta_pressed and not event.alt_pressed:
		_on_hint_button_pressed()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseMotion and not armed_component_template_key.is_empty() and graph != null:
		graph.placement_pointer = graph.get_global_transform_with_canvas().affine_inverse() * event.position
		graph.placement_has_pointer = _component_placement_position_allowed(event.position)
		graph._draw_component_placement_preview()
	if _handle_palette_drop_release(event):
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo \
			and event.keycode == KEY_HOME and not _keyboard_focus_accepts_text() \
			and not _view_navigation_locked() and not _has_active_graph_gesture():
		_focus_circuit(event.shift_pressed)
		get_viewport().set_input_as_handled()
		return
	if _handle_component_placement_global_input(event):
		get_viewport().set_input_as_handled()
		return
	if _handle_component_body_drag_global_input(event):
		get_viewport().set_input_as_handled()
		return
	if _handle_graph_pan_key_event(event):
		get_viewport().set_input_as_handled()
		return
	if not _handle_editor_shortcut(event):
		return
	get_viewport().set_input_as_handled()


func _handle_palette_drop_release(event: InputEvent) -> bool:
	if not event is InputEventMouseButton or event.pressed or event.button_index != MOUSE_BUTTON_LEFT \
			or not get_viewport().gui_is_dragging():
		return false
	var payload: Variant = get_viewport().gui_get_drag_data()
	if not payload is Dictionary or StringName(payload.get("type", &"")) != &"circuit_component_template":
		return false
	# Native captured input can move independently of the physical OS cursor.
	# Use the release event for both hit testing and the snapped drop, just as
	# the canvas preview does. Keep Godot's drag payload and preview lifecycle.
	var allowed: bool = _component_placement_position_allowed(event.position)
	get_viewport().gui_cancel_drag()
	if allowed:
		var local_position: Vector2 = graph.get_global_transform_with_canvas().affine_inverse() * event.position
		_on_component_drop_requested(String(payload.get("template_key", "")), local_position)
	else:
		_cancel_component_placement()
	return true


func _component_placement_position_allowed(viewport_position: Vector2) -> bool:
	if graph == null or not graph.is_visible_in_tree() or _editor_locked() \
			or not graph.get_global_rect().has_point(viewport_position):
		return false
	for window: FloatingInstrumentPanel in desktop_windows.values():
		if window.is_visible_in_tree() and window.get_global_rect().has_point(viewport_position):
			return false
	return true


func _unhandled_key_input(event: InputEvent) -> void:
	_handle_back_navigation(event)


func _handle_back_navigation(event: InputEvent) -> bool:
	if not event is InputEventKey:
		return false
	var key_event := event as InputEventKey
	if not key_event.pressed or key_event.echo or key_event.keycode != KEY_ESCAPE:
		return false
	get_viewport().set_input_as_handled()
	if workbench_name_dialog != null and workbench_name_dialog.visible:
		_hide_new_workbench_dialog()
		return true
	if _has_active_graph_gesture():
		_cancel_connection_drag()
		return true
	if hint_mode:
		_exit_hint_workbench()
	elif current_phase == &"campaign":
		_return_to_prototype_hub()
	else:
		_open_campaign_map()
	return true


func _has_active_graph_gesture() -> bool:
	return graph != null and (
		not armed_component_template_key.is_empty()
		or not body_drag_component_id.is_empty()
		or builtin_connection_drag_active
		or graph.selection_dragging
		or not graph.branch_candidate.is_empty()
		or not graph.endpoint_candidate.is_empty()
	)


func _notification(what: int) -> void:
	if what == MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT: _cancel_window_gestures()

func _cancel_window_gestures() -> void:
	graph_pan_keys.clear()
	_finish_component_body_drag(false)
	_cancel_component_placement()
	if graph != null:
		if builtin_connection_drag_active:
			graph.force_connection_drag_end(); builtin_connection_drag_active=false
		graph.end_builtin_connection_preview()
		graph.cancel_selection_drag(); graph.cancel_branch_drag(); graph.cancel_endpoint_move()
		graph.finish_erase_stroke()
	if is_inside_tree() and get_viewport().gui_is_dragging(): get_viewport().gui_cancel_drag()


func _handle_component_placement_global_input(event: InputEvent) -> bool:
	if armed_component_template_key.is_empty() or not event is InputEventMouseButton:
		return false
	var mouse_event := event as InputEventMouseButton
	if not mouse_event.pressed:
		return false
	if mouse_event.button_index == MOUSE_BUTTON_RIGHT:
		if get_viewport().gui_is_dragging():
			get_viewport().gui_cancel_drag()
		_cancel_component_placement()
		return true
	if mouse_event.button_index != MOUSE_BUTTON_LEFT:
		return false
	var hovered: Control = get_viewport().gui_get_hovered_control()
	var current: Node = hovered
	while current != null:
		if current == graph:
			return false
		current = current.get_parent()
	# Clicking a palette item, toolbar, or floating page is a real action. Cancel
	# the old ghost first, then allow that same click to continue normally.
	_cancel_component_placement(false)
	return false


func _prepare_schematic_signal_capture() -> void:
	_on_connection_request(&"A_IN", 0, &"NOT_1", 0)
	_on_connection_request(&"NOT_1", 0, &"LAMP", 0)
	input_a_button.set_pressed_no_signal(true)
	_update_input_button_text()
	_run_debug()
	_finish_playback()


func _prepare_component_processing_capture() -> void:
	_on_connection_request(&"A_IN", 0, &"NOT_1", 0)
	_on_connection_request(&"NOT_1", 0, &"LAMP", 0)
	input_a_button.set_pressed_no_signal(true)
	_update_input_button_text()
	_run_debug()
	playback_running = false
	for batch: Dictionary in playback_batches:
		for event: Variant in batch.get("events", []):
			if event.kind == &"component_process" and event.component_id == &"NOT_1":
				_show_playback_batch(batch, 0.5)
				return


func _prepare_wiring_guides_capture() -> void:
	await get_tree().process_frame
	_on_connection_drag_started(&"A_IN", 0, true)
	var target: GraphNode = component_nodes.get(&"NOT_1")
	if target == null:
		return
	var motion := InputEventMouseMotion.new()
	motion.position = target.position + target.get_input_port_position(0) + Vector2(-12.0, 0.0)
	graph.call("_gui_input", motion)


func _prepare_selection_highlight_capture() -> void:
	await get_tree().process_frame
	_set_selected_ids([&"NOT_1"] as Array[StringName])


func _prepare_component_placement_capture() -> void:
	if component_menu_button == null or component_menu_template_keys.is_empty():
		return
	var popup: PopupMenu = component_menu_button.get_popup()
	if popup.item_count <= 0:
		return
	_on_component_menu_item_pressed(popup.get_item_id(0))
	await get_tree().process_frame
	var motion := InputEventMouseMotion.new()
	motion.position = Vector2(1000.0, 590.0)
	graph.call("_gui_input", motion)


func _prepare_transformed_placement_capture() -> void:
	await get_tree().process_frame
	graph.zoom = 1.35
	graph.scroll_offset = Vector2(430.0, 170.0)
	if component_menu_button == null or component_menu_template_keys.is_empty():
		return
	var popup: PopupMenu = component_menu_button.get_popup()
	if popup.item_count <= 0:
		return
	_on_component_menu_item_pressed(popup.get_item_id(0))
	await get_tree().process_frame
	var motion := InputEventMouseMotion.new()
	motion.position = Vector2(1000.0, 360.0)
	graph.call("_gui_input", motion)


func _prepare_prologue_map_capture() -> void:
	_bootstrap_capture_library(true)
	_open_campaign_map()


func _prepare_prologue_cpu_capture() -> void:
	_bootstrap_capture_library(false)
	_start_prologue_level(&"cpu")
	_load_reference_wires(current_level_definition)
	_run_prologue_official()
	playback_running = false
	for batch: Dictionary in playback_batches:
		var includes_data_path: bool = false
		for event: Variant in batch.get("events", []):
			if event.kind == &"component_process" and event.component_id in [&"ALU", &"RAM", &"ACC"]:
				includes_data_path = true
				break
		if includes_data_path:
			_show_playback_batch(batch, 0.58)
			break


func _prepare_prologue_level_capture(level_id: StringName) -> void:
	_bootstrap_capture_library(false)
	_start_prologue_level(level_id, false)


func _prepare_half_adder_level_capture() -> void:
	completed_levels[&"tutorial"] = true
	_start_challenge(false)


func _prepare_component_inspector_capture() -> void:
	_bootstrap_capture_library(false)
	_start_prologue_level(&"cpu", false)
	_show_component_inspector(&"CONTROL")


func _prepare_cpu_success_capture() -> void:
	_bootstrap_capture_library(false)
	_start_prologue_level(&"cpu", false)
	_load_reference_wires(current_level_definition)
	_refresh_cpu_stage()
	level_completion_overlay.audio_enabled = false
	_finish_prologue_official_sequence(_circuit_from_graph())


func _prepare_prologue_storage_capture() -> void:
	_bootstrap_capture_library(false)
	_start_prologue_level(&"ram")
	_load_reference_wires(current_level_definition)
	_run_prologue_official()
	playback_running = false
	# GraphEdit applies position_offset/zoom during its next layout pass.  Freeze
	# the diagnostic state wave only after those displayed coordinates exist.
	await get_tree().process_frame
	for batch: Dictionary in playback_batches:
		var state_count: int = 0
		var includes_write: bool = false
		for event: PrologueEvent in batch.get("events", []):
			if event.kind != &"state_transition":
				continue
			state_count += 1
			includes_write = includes_write or event.message_key == &"hardware.trace.state.write"
		if state_count >= 2 and includes_write:
			_show_playback_batch(batch, 0.62)
			break


func _activate_content_state() -> void:
	if not GameMode.is_test_mode():
		game_player_content = GlobalSave.game_player_content
	player_content = test_player_content if GameMode.is_test_mode() else game_player_content
	component_library = player_content.component_library
	completed_levels = player_content.completed_levels
	if GameMode.is_test_mode():
		_install_support_library(component_library, LogicCircuitType.new(), true)
	elif TaskNavigation.offline_tester_enabled():
		_install_offline_reference_library()


func _install_offline_reference_library() -> void:
	component_library = player_content.component_library.duplicate()
	_install_support_library(component_library, LogicCircuitType.new(), true)
	for component_name: StringName in component_library:
		if player_content.component_library.has(component_name):
			continue
		var reference: ReusableComponent = component_library[component_name]
		reference.source_level = &"tester_reference"
		reference.metadata["tester_reference"] = true


func _uses_offline_reference(circuit: LogicCircuit) -> bool:
	if not TaskNavigation.offline_tester_enabled():
		return false
	for component: LogicComponent in circuit.components.values():
		var library_name := StringName(component.properties.get("library_name", &""))
		if library_name.is_empty():
			continue
		var earned: ReusableComponent = player_content.component_library.get(library_name)
		if earned == null or earned.source_signature != String(component.properties.get("source_signature", "")):
			return true
	return false


func _offline_reference_notice() -> String:
	return "Reference components let you open and try tasks; earn your own components to record completion." \
		if Localization.current_locale() == "en" else "参考组件只供直达试玩；要记录通关，需先亲手完成前置组件。"


func _on_game_mode_changed(_mode: StringName) -> void:
	# GameMode checked persistence before committing the new mode.
	hint_mode = false
	hint_level = 0
	hint_return_level_id = &""
	sealing = false
	sealing_elapsed = 0.0
	sealing_level_id = &""
	pending_sealed_circuit = null
	_activate_content_state()
	_open_campaign_map_after_save()


func _is_level_unlocked(level_id: StringName) -> bool:
	if GameMode.is_test_mode():
		return level_id in level_catalog.level_ids()
	if TaskNavigation.offline_tester_enabled():
		return level_id in level_catalog.level_ids()
	return level_catalog.is_unlocked(level_id, completed_levels)


func _bootstrap_capture_library(include_computer: bool) -> void:
	var source: LogicCircuit = current_circuit.duplicate_circuit()
	_install_support_library(component_library, source, include_computer)
	for level_id: StringName in [&"tutorial", &"half_adder", &"full_adder", &"alu", &"latch", &"register", &"ram"]:
		completed_levels[level_id] = true
	if include_computer:
		completed_levels[&"cpu"] = true


func _install_support_library(
		target_library: Dictionary,
		source: LogicCircuit,
		include_computer: bool
	) -> void:
	for entry: Array in [
		[&"HalfAdder", LogicComponentType.KIND_HALF_ADDER, &"half_adder"],
		[&"FullAdder", LogicComponentType.KIND_FULL_ADDER, &"full_adder"],
		[&"ALU1", LogicComponentType.KIND_ALU1, &"alu"],
		[&"SRLatch", LogicComponentType.KIND_SR_LATCH, &"latch"],
		[&"Register1", LogicComponentType.KIND_REGISTER1, &"register"],
		[&"RAM2x4", LogicComponentType.KIND_RAM2X4, &"ram"],
	]:
		if not target_library.has(entry[0]):
			target_library[entry[0]] = ReusableComponentType.new(
				entry[0], entry[1], entry[2], source
			)
	if not target_library.has(&"ALU4"):
		target_library[&"ALU4"] = ReusableComponentType.new(
		&"ALU4", LogicComponentType.KIND_ALU4, &"alu", null,
		[(target_library[&"ALU1"] as ReusableComponent).source_signature],
		{"auto_expanded_bits": 4}
	)
	if not target_library.has(&"Register4"):
		target_library[&"Register4"] = ReusableComponentType.new(
		&"Register4", LogicComponentType.KIND_REGISTER4, &"register", null,
		[(target_library[&"Register1"] as ReusableComponent).source_signature],
		{"auto_expanded_bits": 4}
	)
	if include_computer and not target_library.has(&"TinyComputer"):
		target_library[&"TinyComputer"] = ReusableComponentType.new(
			&"TinyComputer", LogicComponentType.KIND_TINY_COMPUTER, &"cpu", source
		)


func _process(delta: float) -> void:
	if operation_demo != null and operation_demo.running and (tutorial_coach == null or not tutorial_coach.is_visible_in_tree() or tutorial_coach.collapsed or tutorial_coach.reading or tutorial_coach.help_open() or preload("res://src/ui/guide_stage.gd").blocked(get_tree()) or _editor_locked() or mission_briefing_active or is_instance_valid(WindowMode.settings_layer) or (terminology_handbook != null and terminology_handbook.is_open())):
		operation_demo.stop()
	if operation_demo != null and operation_demo.running and current_phase == &"tutorial" and tutorial_coach.last_states.find(false) in [0, 4]:
		operation_demo.path = _tutorial_demo_wire_points()
	_update_graph_keyboard_pan(delta)
	if cancel_cable_button != null:
		cancel_cable_button.visible = builtin_connection_drag_active or not armed_component_template_key.is_empty()
	if status_label != null:
		status_label.tooltip_text = status_label.text
	if sealing:
		sealing_elapsed += delta
		if bool(ProjectSettings.get_setting("game/reduced_motion", false)): sealing_elapsed = 1.55
		encapsulation_effect.set_progress(sealing_elapsed / 1.55)
		if sealing_elapsed >= 1.55:
			_finish_encapsulation()
	if not playback_running or playback_batches.is_empty():
		return
	if playback_index >= playback_batches.size():
		_finish_playback()
		return
	var batch: Dictionary = playback_batches[playback_index]
	playback_elapsed += delta
	var duration: float = _playback_batch_duration(batch)
	var progress: float = minf(playback_elapsed / duration, 1.0)
	_show_playback_batch(batch, progress)
	if progress >= 1.0:
		playback_index += 1
		playback_elapsed = 0.0
		if playback_index >= playback_batches.size():
			_finish_playback()


func _build_theme() -> void:
	var prototype_theme := Theme.new()
	prototype_theme.default_font_size = UiTypographyType.BODY_SIZE
	for control_type: String in ["Label", "Button", "CheckButton", "OptionButton", "GraphNode"]:
		prototype_theme.set_color("font_color", control_type, TEXT)
	prototype_theme.set_color("title_color", "GraphNode", TEXT)
	# Per-signal overlay pulses carry high/low color; a single GraphEdit activity
	# color cannot represent simultaneous green and red branches correctly.
	prototype_theme.set_color("activity", "GraphEdit", Color.TRANSPARENT)
	prototype_theme.set_color("connection_valid_target_tint_color", "GraphEdit", Color(GOOD, 0.72))
	prototype_theme.set_color("connection_hover_tint_color", "GraphEdit", Color(ACCENT, 0.35))
	prototype_theme.set_color("connection_rim_color", "GraphEdit", Color.TRANSPARENT)
	prototype_theme.set_constant("separation", "VBoxContainer", 9)
	prototype_theme.set_constant("separation", "HBoxContainer", 10)
	prototype_theme.set_constant("separation", "GraphNode", 5)
	prototype_theme.set_constant("port_h_offset", "GraphNode", -2)
	prototype_theme.set_stylebox("panel", "PanelContainer", _stylebox(PANEL, 10, 1, Color("293650")))
	prototype_theme.set_stylebox("normal", "Button", _stylebox(Color("26334a"), 7, 1, Color("354866")))
	prototype_theme.set_stylebox("hover", "Button", _stylebox(Color("30435f"), 7, 1, ACCENT))
	prototype_theme.set_stylebox("pressed", "Button", _stylebox(Color("17283e"), 7, 1, ACCENT))
	prototype_theme.set_icon("port", "GraphNode", _make_port_texture(24, 12))
	preload("res://src/ui/instrument_theme.gd").apply_to(prototype_theme)
	theme = prototype_theme


var operation_demo_seen: Dictionary = {}
var operation_demo: Control
var tutorial_coach: Control
var tutorial_focus_applied: bool = false
var automatic_view_zoom: float = 1.0
var automatic_view_scroll := Vector2.ZERO
var cpu_view_adjusted: bool = false
var mismatch_markers: Array[Label] = []
var selected_result_case: int = -1
var recently_sealed_component: StringName = &""
var guided_debug_ran: bool = false
var guided_timer: Timer
## The control the guide currently points at, and what it last said (so the
## ring only reappears when the advice actually changes).
var guide_highlight: Control
var guide_last_key: String = ""
var bench_debug_button: Button
## True from entering a guided level until the player first edits or runs:
## until then a desktop resize may re-frame the circuit; afterwards never.
var guide_view_pristine: bool = false
## Shown only while a cable drag or component placement can be cancelled.
var cancel_cable_button: Button
var pending_cancel_button: Button
## Half-adder cases actually run on the current circuit: index -> {sum, carry}.
## Cleared whenever the circuit changes, so it never describes an older board.
var guided_case_evidence: Dictionary = {}
var guided_last_debug_index: int = -1
# Every wiring level before the staged CPU uses the short build → try → test card;
# CPU and LOAD/STORE keep their own staged briefing.
const GUIDED_LEVELS: Array[StringName] = [&"half_adder", &"full_adder", &"latch", &"register", &"alu", &"ram", &"selector", &"selector4", &"parity", &"delay", &"alarm"]

# First-lesson focus: until the tutorial is earned, the canvas shows only the
# circuit, a step coach and the test bench. All tools return afterwards.
# Early construction levels get the same step coach (build → try → official test)
# instead of an auto-opened briefing. Steps read the real circuit and real runs.
func _guided_level() -> bool:
	return current_level_id in GUIDED_LEVELS and not bool(completed_levels.get(current_level_id, false)) \
		and preload("res://src/lab/lab_features.gd").focused_tutorial() and current_phase in [&"half_adder", &"prologue"]


func _guided_states() -> Array[bool]:
	var wired: bool = graph != null
	var targets: Dictionary = {}
	if graph != null:
		for connection: Dictionary in graph.get_connection_list(): targets[StringName(connection.to_node)] = true
	var outputs: int = 0
	for id: StringName in component_catalog:
		var component: LogicComponent = component_catalog[id]
		if component.kind in [LogicComponentType.KIND_OUTPUT, LogicComponentType.KIND_LAMP]:
			outputs += 1
			if not targets.has(id): wired = false
	wired = wired and outputs > 0
	# An official run is also a try: its rows show actual against expected.
	var tried: bool = guided_debug_ran or official_passed or not official_report.is_empty() or not prologue_report.is_empty()
	return [wired, wired and tried, official_passed]


func _refresh_guided_coach() -> void:
	if tutorial_coach == null or not tutorial_coach.visible or current_phase == &"tutorial": return
	if not _guided_level():
		tutorial_coach.visible = false
		if mission_summary_button != null: mission_summary_button.visible = true
		if guided_timer != null: guided_timer.stop()
		return
	_push_build_guidance()
	# Settings or a result card is speaking: the guide stays current underneath,
	# but silent (no typing, no caret).
	if preload("res://src/ui/guide_stage.gd").blocked(get_tree()): tutorial_coach.quiet()
	else: tutorial_coach.wake()


func _begin_guided_level() -> void:
	if operation_demo != null: operation_demo.stop()
	guided_debug_ran = false
	if not _guided_level():
		if tutorial_coach != null and current_phase != &"tutorial":
			tutorial_coach.visible = false
			if mission_summary_button != null and not tutorial_focus_applied: mission_summary_button.visible = true
		return
	if tutorial_coach == null:
		_ensure_tutorial_coach()
	tutorial_coach.use_steps(true, _guided_goal_text())
	guided_case_evidence.clear()
	guided_last_debug_index = -1
	guide_last_key = ""
	if current_phase == &"half_adder":
		tutorial_coach.set_cases(HalfAdderTestBenchType.OFFICIAL_CASES)
	tutorial_coach.set_operation_lesson(current_level_id)
	if mission_summary_button != null: mission_summary_button.visible = false
	tutorial_coach.visible = true
	(desktop_windows[&"task"] as Control).hide()
	_sync_guide_reading()
	guide_view_pristine = true
	call_deferred("_dock_guided_rails")
	if guided_timer == null:
		guided_timer = Timer.new(); guided_timer.wait_time = 0.35
		guided_timer.timeout.connect(_refresh_guided_coach); add_child(guided_timer)
	guided_timer.start()
	_push_build_guidance()


func _mount_cancel_cable(row: Node) -> void:
	if pending_cancel_button == null or pending_cancel_button.get_parent() != null: return
	row.add_child(pending_cancel_button)
	row.move_child(pending_cancel_button, hint_button.get_index())
	preload("res://src/ui/workbench_chrome.gd").tidy_button(pending_cancel_button)


## While the docked guide holds the goal, the circuit takes the centre: Test
## Bench is a full-height left rail, Components a right rail sized to its cards.
## Players may still move or resize both; this only sets the entry layout.
func _dock_guided_rails(reframe: bool = true) -> void:
	if not _guided_level() or graph_stack == null: return
	var area: Vector2 = graph_stack.size
	if area.x <= 0.0 or area.y <= 0.0: return
	var margin: float = clampf(minf(area.x, area.y) * 0.025, 12.0, 20.0)
	var usable: float = area.y - margin * 2.0
	var bench: FloatingInstrumentPanel = desktop_windows[&"test_bench"]
	var parts: FloatingInstrumentPanel = desktop_windows[&"components"]
	var rail_left: float = clampf(area.x * 0.25, 300.0, 340.0) if current_level_id == &"half_adder" else clampf(area.x * 0.25, 300.0, 360.0)
	var rail_right: float = clampf(area.x * 0.22, 280.0, 320.0)
	bench.position = Vector2(margin, margin)
	bench.size = Vector2(rail_left, minf(usable, 550.0) if current_level_id == &"half_adder" else usable)
	var parts_height: float = usable
	if component_palette_box != null:
		parts_height = clampf(component_palette_box.get_combined_minimum_size().y + 64.0, minf(260.0, usable), usable)
	parts.position = Vector2(area.x - margin - rail_right, margin)
	parts.size = Vector2(rail_right, parts_height)
	component_palette_needs_initial_layout = false
	for window: FloatingInstrumentPanel in [bench, parts]: window.fit_to_parent(margin)
	# Only the entry frames the circuit; a later resize never moves the canvas.
	if reframe and graph != null: _focus_circuit(true)


func _guided_goal_text() -> String:
	var key := StringName("hardware.goal.%s" % String(current_level_id))
	var goal: String = _t(key)
	return _level_display_name(current_level_id) if goal == String(key) else goal


## The build guide reads the actual board and runs: which outputs still lack a
## source, which input case was tried, the first real mismatch and whether the
## official cases passed. It says where to look; it never names gates or wires.
func _push_build_guidance() -> void:
	if tutorial_coach == null or not tutorial_coach.visible or current_phase == &"tutorial": return
	var states: Array[bool] = _guided_states()
	var advice: Dictionary = _build_guidance(states)
	tutorial_coach.show_guidance(states, str(advice.title), str(advice.text))
	if current_phase == &"half_adder":
		tutorial_coach.set_case_evidence(guided_case_evidence, _selected_case_index())
	_point_guide(str(advice.key), advice.get("target"))


func _build_guidance(states: Array[bool]) -> Dictionary:
	var en: bool = Localization.current_locale() == "en"
	var titles: Array = ["Build", "Try it", "Official test"] if en else ["搭电路", "试一试", "正式测试"]
	var half_adder: bool = current_phase == &"half_adder"
	if official_sequence_active:
		return {"title": titles[2], "key": "running", "target": null,
			"text": "Running the official cases one by one. Watch each row on the test bench." if en
				else "正在逐项运行正式用例。看测试台的每一行：哪一组与期望不同。"}
	var next: int = states.find(false)
	if next < 0:
		return {"title": "Ready to seal" if en else "可以封装", "key": "passed",
			"target": seal_button if seal_button != null and seal_button.is_visible_in_tree() else null,
			"text": ("All four input cases pass. You can seal this circuit now; the next task can reuse it." if en
				else "四组输入都通过了。现在可以封装这个元件，下一关就能直接复用。") if half_adder
				else ("Every official case passes. You can seal it and move on." if en else "正式用例全部通过。现在可以封装它，继续下一项。")}
	if next == 0:
		var outputs: Dictionary = _guided_output_sources()
		var missing: Array = outputs.missing
		var wired: Array = outputs.wired
		# The level's centre is its outputs: point at the first one still without a source.
		var target: Variant = component_nodes.get(outputs.missing_ids[0]) if not outputs.missing_ids.is_empty() else null
		var text: String
		if wired.is_empty() and half_adder:
			text = "With A=1, B=1, what should SUM and CARRY be? Read the spec, then wire one output using the existing parts." if en \
				else "A=1、B=1 时，SUM 和 CARRY 是几？看右侧规格，用已有元件接出其中一个输出。"
		elif wired.is_empty():
			text = ("Wire the existing parts to the outputs: %s. Add parts from Components if needed." if en
				else "用已有元件给输出接上来源：%s。需要时再从「元件」添加。") % ("、".join(PackedStringArray(missing)) if not en else ", ".join(PackedStringArray(missing)))
		else:
			text = ("%s has a source; %s does not yet. Wire it, then run one input case." if en
				else "%s 已经有来源，%s 还没有。接好后再选一组输入运行。") % [
				("、" if not en else ", ").join(PackedStringArray(wired)), ("、" if not en else ", ").join(PackedStringArray(missing))]
		return {"title": titles[0], "text": text, "target": target, "key": "wire:%s" % ",".join(PackedStringArray(missing))}
	if next == 1:
		if half_adder and not desktop_windows[&"test_bench"].is_visible_in_tree():
			var dock_button: Button = desktop_window_buttons[&"test_bench"]
			return {"title": titles[1], "target": dock_button, "key": "debug:reopen",
				"text": ("Click %s to reopen the bench and try an input." if en
					else "点击「%s」重新打开测试台，试一组输入。") % dock_button.text}
		return {"title": titles[1], "target": bench_debug_button, "key": "debug",
			"text": ("Both outputs are wired. Pick an input case (click a column, or A and B on the test bench), then run it and compare expected with actual." if en
				else "两个输出都接上了。点规格表的一列（或测试台的 A、B）选一组输入，运行后对照期望与实际。") if half_adder
				else ("Every output has a source. Set an input on the test bench and run it to see the actual outputs." if en
				else "每个输出都有来源了。在测试台设一组输入并运行，看实际输出。")}
	var mismatch: Dictionary = _first_official_mismatch(en)
	if not mismatch.is_empty():
		var rows: Array = official_case_labels if half_adder else prologue_case_labels
		var row: Variant = rows[int(mismatch.index)] if int(mismatch.index) < rows.size() else null
		return {"title": titles[2], "target": row, "key": "official:" + str(mismatch.text),
			"text": str(mismatch.text) + (" Check what feeds that output, then run the official cases again." if en else "检查接到这个输出的线路，改好后再运行正式用例。")}
	if half_adder and guided_case_evidence.has(guided_last_debug_index):
		var expected: Dictionary = HalfAdderTestBenchType.OFFICIAL_CASES[guided_last_debug_index]
		var actual: Dictionary = guided_case_evidence[guided_last_debug_index]
		var differing: Array[String] = []
		for output: String in ["SUM", "CARRY"]:
			if int(actual[output.to_lower()]) != int(expected[output]): differing.append(output)
		var case_text: String = "A=%d, B=%d" % [int(expected.A), int(expected.B)] if en else "A=%d、B=%d" % [int(expected.A), int(expected.B)]
		if not differing.is_empty():
			var output_name: String = differing[0]
			return {"title": titles[1], "target": null, "key": "debug_fail:%d:%s" % [guided_last_debug_index, output_name],
				"text": ("With %s, %s should be %d but is %d. Look at what feeds %s." if en
					else "%s 时 %s 应为 %d，实际是 %d。看看接到 %s 的是什么。") % [
					case_text, output_name, int(expected[output_name]), int(actual[output_name.to_lower()]), output_name]}
		var matched: int = tutorial_coach.case_table.passed_count()
		if matched < HalfAdderTestBenchType.OFFICIAL_CASES.size():
			return {"title": titles[2], "target": official_button, "key": "debug_ok:%d" % matched,
				"text": ("%s matches (%d of 4 cases checked). Try another column, or run the official cases." if en
					else "%s 这组对了（已核对 %d/4 组）。再换一组，或直接「逐项运行正式用例」。") % [case_text, matched]}
		return {"title": titles[2], "target": official_button, "key": "debug_all",
			"text": "All four cases match in debugging. Run the official cases to confirm." if en
				else "四组调试都对了。按「逐项运行正式用例」正式核验。"}
	return {"title": titles[2], "target": official_button, "key": "official",
		"text": "Compare the actual outputs on the test bench. When they look right, run the official cases." if en
			else "对照测试台的实际输出；确认无误后，按「逐项运行正式用例」。"}


## Outputs of the current board with and without a driving wire.
func _guided_output_sources() -> Dictionary:
	var targets: Dictionary = {}
	if graph != null:
		for connection: Dictionary in graph.get_connection_list(): targets[StringName(connection.to_node)] = true
	var wired: Array[String] = []
	var missing: Array[String] = []
	var missing_ids: Array[StringName] = []
	for id: StringName in component_catalog:
		var component: LogicComponent = component_catalog[id]
		if component.kind not in [LogicComponentType.KIND_OUTPUT, LogicComponentType.KIND_LAMP]: continue
		var label: String = String(component.signal_name) if not String(component.signal_name).is_empty() \
			else (component.display_name if not component.display_name.is_empty() else String(id))
		if targets.has(id): wired.append(label)
		else:
			missing.append(label)
			missing_ids.append(id)
	# Top of the board first, so the ring follows the order the guide names them.
	missing_ids.sort_custom(func(a: StringName, b: StringName) -> bool:
		var node_a: GraphNode = component_nodes.get(a); var node_b: GraphNode = component_nodes.get(b)
		return node_a != null and node_b != null and node_a.position_offset.y < node_b.position_offset.y)
	return {"wired": wired, "missing": missing, "missing_ids": missing_ids}


## The first official case whose actual output differed, in words, with its row.
func _first_official_mismatch(en: bool) -> Dictionary:
	if current_phase == &"half_adder":
		var cases: Array = official_report.get("cases", [])
		for index: int in cases.size():
			var result: Dictionary = cases[index]
			if bool(result.get("passed", false)): continue
			var case_text: String = ("Case %d (A=%d, B=%d)" if en else "第 %d 组（A=%d、B=%d）") % [index + 1, int(result.A), int(result.B)]
			if result.get("actual_sum") == null or result.get("actual_carry") == null:
				return {"index": index, "text": case_text + (": the circuit could not produce both outputs." if en else "：电路没有给出两个输出。")}
			for output: String in ["SUM", "CARRY"]:
				var actual: int = int(result.get("actual_" + output.to_lower()))
				var expected: int = int(result.get("expected_" + output.to_lower()))
				if actual != expected:
					return {"index": index, "text": case_text + ((": %s expected %d, actual %d." if en else "：%s 期望 %d，实际 %d。") % [output, expected, actual])}
		return {}
	var steps: Array = prologue_report.get("steps", [])
	for index: int in steps.size():
		var step: Dictionary = steps[index]
		if bool(step.get("passed", false)): continue
		var case_text: String = ("Case %d (%s)" if en else "第 %d 组（%s）") % [index + 1, _official_step_inputs_text(step)]
		for comparison: Dictionary in step.get("comparisons", []):
			if bool(comparison.get("passed", false)): continue
			return {"index": index, "text": case_text + ((": %s expected %s, actual %s." if en else "：%s 期望 %s，实际 %s。") % [
				str(comparison.get("name", "")), _guide_value_text(comparison.get("expected")), _guide_value_text(comparison.get("actual"))])}
		return {"index": index, "text": case_text + (" did not match." if en else "与期望不同。")}
	return {}


func _guide_value_text(value: Variant) -> String:
	if value is Object and (value as Object).has_method("display_text"): return str((value as Object).call("display_text"))
	return str(value)


func _selected_case_index() -> int:
	if input_a_button == null or input_b_button == null: return -1
	for index: int in HalfAdderTestBenchType.OFFICIAL_CASES.size():
		var example: Dictionary = HalfAdderTestBenchType.OFFICIAL_CASES[index]
		if bool(example.A) == input_a_button.button_pressed and bool(example.B) == input_b_button.button_pressed: return index
	return -1


## A real half-adder run on the current board (debug or official).
func _record_guided_case(a: bool, b: bool, sum_value: bool, carry_value: bool, from_debug: bool) -> void:
	for index: int in HalfAdderTestBenchType.OFFICIAL_CASES.size():
		var example: Dictionary = HalfAdderTestBenchType.OFFICIAL_CASES[index]
		if bool(example.A) == a and bool(example.B) == b:
			guided_case_evidence[index] = {"sum": int(sum_value), "carry": int(carry_value)}
			if from_debug: guided_last_debug_index = index
	_push_build_guidance()


## NOT: point at the place the current step happens (first-time actions only).
func _point_tutorial_guide(states: Array[bool], reopen_bench: bool) -> void:
	var next: int = states.find(false)
	var target: Variant = null
	match next:
		0: target = null if _tutorial_needs_reconnection_practice() else component_nodes.get(&"A_IN")
		1: target = input_a_button
		2: target = bench_debug_button
	if reopen_bench:
		target = desktop_window_buttons.get(&"test_bench")
	_point_guide("tutorial:%d:%s:%s" % [next, _tutorial_needs_reconnection_practice(), reopen_bench], target)


func _point_guide(key: String, target: Variant) -> void:
	if key == guide_last_key: return
	guide_last_key = key
	if guide_highlight == null:
		guide_highlight = preload("res://src/ui/guide_highlight.gd").new()
		add_child(guide_highlight)
	if target is Control and is_instance_valid(target):
		guide_highlight.point_at(target, _guide_quiet)
	else:
		guide_highlight.clear()


func _guide_quiet() -> bool:
	return mission_briefing_active or hint_mode or (operation_demo != null and operation_demo.running) or (yi_help_card != null and yi_help_card.visible) \
		or (terminology_handbook != null and terminology_handbook.is_open())


## The full briefing is a reading layer: while it is open the guide keeps only
## its goal line and help steps aside. Closing it returns the guide to the
## current state; nothing is replayed or queued.
func _sync_guide_reading() -> void:
	var task_window: Control = desktop_windows.get(&"task")
	var reading: bool = mission_briefing_active and task_window != null and task_window.visible
	if reading and yi_help_card != null and yi_help_card.visible: yi_help_card.close()
	if tutorial_coach == null: return
	var was_reading: bool = tutorial_coach.reading
	tutorial_coach.set_reading(reading)
	if reading and guide_highlight != null: guide_highlight.clear()
	if was_reading and not reading: guide_last_key = ""


func _tutorial_focus() -> bool:
	return current_phase == &"tutorial" and not bool(completed_levels.get(&"tutorial", false)) and preload("res://src/lab/lab_features.gd").focused_tutorial()


func _ensure_tutorial_coach() -> void:
	if tutorial_coach == null:
		tutorial_coach = preload("res://src/hardware_foundations/tutorial_coach.gd").new()
		tutorial_coach.set_english(Localization.current_locale() == "en")
		# Docked in the goal row above the canvas: the canvas gets the rest of
		# the height instead of being covered.
		var dock: Node = mission_summary_button.get_parent()
		dock.add_child(tutorial_coach)
		dock.move_child(tutorial_coach, mission_summary_button.get_index() + 1)
		operation_demo = preload("res://src/hardware_foundations/operation_demonstration.gd").new()
		operation_demo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		graph_stack.add_child(operation_demo)
		operation_demo.demonstration_active_changed.connect(func(active: bool) -> void: tutorial_coach.demonstration_skip.visible = active)
		WindowMode.window_mode_changing.connect(func() -> void: operation_demo.stop())
		tutorial_coach.demonstration_requested.connect(_show_operation_demonstration)
		tutorial_coach.demonstration_skipped.connect(func() -> void: operation_demo.stop())
		graph_stack.resized.connect(func() -> void: operation_demo.stop())
		tutorial_coach.collapse_changed.connect(func(_collapsed: bool) -> void: operation_demo.stop())
		tutorial_coach.briefing_requested.connect(func() -> void:
			var task_window: FloatingInstrumentPanel = desktop_windows[&"task"]
			task_window.show_instrument(); _begin_mission_briefing())
		tutorial_coach.case_selected.connect(_try_half_adder_input)
	tutorial_coach.visible = _tutorial_focus()
	if tutorial_coach.visible:
		tutorial_coach.use_steps(false, _t(&"hardware.goal.tutorial"))
		tutorial_coach.set_operation_lesson(&"tutorial")
		editor_toolbar.visible = false
		mission_summary_button.visible = false
		tutorial_focus_applied = true
		guide_last_key = ""
		_update_tutorial_goal()
		call_deferred("_offer_first_operation_demo")
	elif tutorial_focus_applied:
		editor_toolbar.visible = true
		mission_summary_button.visible = true
		tutorial_focus_applied = false





func _build_interface() -> void:
	var background := preload("res://src/ui/technical_backdrop.gd").new()
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	add_child(margin)

	var root_box := VBoxContainer.new()
	margin.add_child(root_box)
	root_box.add_child(_build_header())
	editor_toolbar = _build_toolbar()
	root_box.add_child(editor_toolbar)
	InstrumentThemeType.tool_row(editor_toolbar)
	# The status line belongs to the editing tools: hidden whenever they are.
	editor_toolbar.visibility_changed.connect(func() -> void: status_label.visible = editor_toolbar.visible)
	mission_summary_button = Button.new()
	mission_summary_button.name = "MissionSummary"
	mission_summary_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	mission_summary_button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	mission_summary_button.custom_minimum_size.y = 34.0
	mission_summary_button.add_theme_color_override("font_color", ACCENT)
	mission_summary_button.pressed.connect(_reopen_mission)
	root_box.add_child(mission_summary_button)

	var graph_panel := PanelContainer.new()
	graph_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	graph_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# The canvas runs to a single hairline frame; no lighter band around it.
	var canvas_frame := InstrumentTheme.panel(Color("0a131a"), Color("27363f"), 9)
	for side: int in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]: canvas_frame.set_content_margin(side, 1.0)
	graph_panel.add_theme_stylebox_override("panel", canvas_frame)
	root_box.add_child(graph_panel)
	graph_stack = Control.new()
	graph_stack.custom_minimum_size = Vector2(960.0, 360.0)
	graph_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	graph_stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	graph_panel.add_child(graph_stack)
	_create_desktop_windows()
	graph_stack.resized.connect(_on_graph_stack_resized)
	_create_workbench_name_dialog()

	var footer := HBoxContainer.new()
	root_box.add_child(footer)
	trace_caption_label = Label.new()
	trace_caption_label.text = _t(&"hardware.trace.empty")
	trace_caption_label.clip_text = true
	trace_caption_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	trace_caption_label.add_theme_color_override("font_color", MUTED)
	trace_caption_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(trace_caption_label)
	diagnostics_label = Label.new()
	diagnostics_label.text = _t(&"hardware.diagnostics.empty")
	diagnostics_label.custom_minimum_size.x = 240.0
	# Shares the free width with the trace caption so short readings stay whole.
	diagnostics_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	diagnostics_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	diagnostics_label.clip_text = true
	diagnostics_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	diagnostics_label.add_theme_color_override("font_color", MUTED)
	footer.add_child(diagnostics_label)
	footer.add_child(PlaytestMoments.make_workbench_button())
	for data: Array in [
		[&"task", &"hardware.window.mission"],
		[&"test_bench", &"device.test_bench"],
		[&"components", &"hardware.component_menu.button"],
	]:
		var window_button := Button.new()
		window_button.text = _t(StringName(data[1]))
		window_button.tooltip_text = _t(&"hardware.window.show.tooltip")
		window_button.toggle_mode = true
		window_button.custom_minimum_size.y = UiTypographyType.TOOL_BUTTON_HEIGHT
		if StringName(data[0]) == &"task":
			window_button.custom_minimum_size.x = 118.0
		window_button.pressed.connect(_toggle_desktop_window.bind(data[0]))
		desktop_window_buttons[data[0]] = window_button
		footer.add_child(window_button)
	var handbook_space := Control.new()
	handbook_space.custom_minimum_size.x = 128.0
	footer.add_child(handbook_space)
	InstrumentThemeType.tool_row(footer)
	_create_level_completion_overlay()


func _create_level_completion_overlay() -> void:
	level_completion_overlay = LevelCompletionOverlayType.new()
	level_completion_overlay.questionnaire_enabled = PlaytestData.questionnaires_enabled()
	level_completion_overlay.continue_requested.connect(_on_level_completion_continue)
	level_completion_overlay.primary_action_requested.connect(_on_level_completion_primary_action)
	level_completion_overlay.return_requested.connect(_on_level_completion_return)
	level_completion_overlay.feedback_submitted.connect(_on_level_feedback_submitted)
	level_completion_overlay.feedback_skipped.connect(_on_level_feedback_skipped)
	add_child(level_completion_overlay)
	playtest_feedback_overlay = PlaytestFeedbackOverlayType.new()
	playtest_feedback_overlay.questionnaire_enabled = PlaytestData.questionnaires_enabled()
	playtest_feedback_overlay.chapter_feedback_submitted.connect(_on_chapter_feedback_submitted)
	playtest_feedback_overlay.feedback_skipped.connect(_on_playtest_feedback_skipped)
	playtest_feedback_overlay.finished.connect(_on_playtest_feedback_finished)
	add_child(playtest_feedback_overlay)


func _show_level_completion(level_id: StringName) -> void:
	_refresh_journey_context()
	if level_completion_overlay == null or level_id.is_empty():
		return
	# One result at a time: the process help ends with the completion card.
	if yi_help_card != null and yi_help_card.visible: yi_help_card.close()
	if guide_highlight != null: guide_highlight.clear()
	if tutorial_coach != null and tutorial_coach.visible: tutorial_coach.quiet()
	level_completion_overlay.present(
		level_id,
		_level_display_name(level_id),
		_t(StringName(COMPLETION_SUMMARY_KEYS.get(level_id, &"hardware.completion.summary.tutorial"))),
		_t(&"hardware.completion.chapter"),
		&"hardware_foundations"
	)
	var has_next: bool = not _next_campaign_level(level_id).is_empty()
	level_completion_overlay.continue_button.text = _t(
		&"hardware.completion.continue" if has_next else &"hardware.prologue.back_map"
	)
	level_completion_overlay.return_button.text = _t(&"hardware.prologue.back_map")
	level_completion_overlay.return_button.visible = has_next
	if level_id == &"load_store":
		var map_label: String = _t(&"hardware.toolbar.level_map" if TaskNavigation.from_tree else &"hardware.prologue.back_map")
		var offers_feedback: bool = playtest_feedback_overlay != null and playtest_feedback_overlay.questionnaire_enabled
		level_completion_overlay.continue_button.text = _t(&"playtest.chapter_feedback.title") if offers_feedback else map_label
		level_completion_overlay.return_button.text = map_label
		level_completion_overlay.return_button.visible = offers_feedback
	if level_id == &"tutorial":
		level_completion_overlay.return_button.text = "回到实验室" if Localization.current_locale() != "en" else "Back to the lab"
		if not GameMode.is_test_mode():
			level_completion_overlay.return_button.text += " · 看看发光的地球仪" if Localization.current_locale() != "en" else " · see the glowing globe"
		level_completion_overlay.return_button.visible = true
		level_completion_overlay.emphasise(level_completion_overlay.return_button)


func _dismiss_level_completion() -> void:
	if level_completion_overlay != null:
		level_completion_overlay.dismiss()


func _on_level_completion_continue(level_id: StringName) -> void:
	if level_id == &"load_store" and _present_chapter_feedback():
		return
	if level_id == current_level_id and official_passed and seal_button != null and not seal_button.disabled:
		continue_after_seal = true
		if level_id == &"half_adder":
			_seal_half_adder()
		else:
			_seal_prologue_component()
		if not sealing:
			continue_after_seal = false
		return
	_continue_to_next_level(level_id)


func _on_level_completion_return(level_id: StringName) -> void:
	continue_after_seal = false
	if level_id == &"tutorial":
		preload("res://src/lab/lab_home.gd")._departure = "globe"
		_return_to_prototype_hub()
		return
	_open_campaign_map()


func _on_level_completion_primary_action(level_id: StringName) -> void:
	continue_after_seal = false
	if level_id == current_level_id and seal_button != null and not seal_button.disabled:
		if level_id == &"half_adder":
			_seal_half_adder()
		else:
			_seal_prologue_component()


func _next_campaign_level(level_id: StringName) -> StringName:
	var next_level: StringName = &""
	match level_id:
		&"tutorial": next_level = &"half_adder"
		&"half_adder": next_level = &"full_adder"
		&"full_adder": next_level = &"alu"
		&"alu": next_level = &"latch"
		&"latch": next_level = &"register"
		&"register": next_level = &"ram"
		&"ram":
			if not bool(completed_levels.get(&"half_adder", false)):
				next_level = &"half_adder"
			elif not bool(completed_levels.get(&"full_adder", false)):
				next_level = &"full_adder"
			elif not bool(completed_levels.get(&"alu", false)):
				next_level = &"alu"
			else:
				next_level = &"cpu"
		&"cpu": next_level = &"load_store"
	if not next_level.is_empty() and bool(completed_levels.get(next_level,false)):
		# Completion may happen in either branch; Continue should not demand replay.
		for candidate: StringName in [&"tutorial",&"half_adder",&"full_adder",&"alu",&"latch",&"register",&"ram",&"cpu",&"load_store"]:
			if not bool(completed_levels.get(candidate,false)) and _is_level_unlocked(candidate): return candidate
		return &""
	return next_level if not next_level.is_empty() and _is_level_unlocked(next_level) else &""


func _continue_to_next_level(level_id: StringName) -> void:
	var next_level: StringName = _next_campaign_level(level_id)
	if not next_level.is_empty():
		_start_campaign_level(next_level)
	else:
		_open_campaign_map()


func _on_level_feedback_submitted(
		chapter_id: StringName,
		level_id: StringName,
		fun_rating: int,
		clarity_rating: int,
		continue_rating: int,
		note: String
	) -> void:
	PlaytestData.submit_level_feedback(
		chapter_id, level_id, fun_rating, clarity_rating, continue_rating, note
	)


func _on_level_feedback_skipped(chapter_id: StringName, level_id: StringName) -> void:
	PlaytestData.record_feedback_skipped(&"level", StringName("%s/%s" % [chapter_id, level_id]))


func _present_chapter_feedback() -> bool:
	if playtest_feedback_overlay == null:
		return false
	var levels: Array[Dictionary] = []
	for level_id: StringName in level_catalog.level_ids():
		levels.append({"id": level_id, "label": _level_display_name(level_id)})
	return playtest_feedback_overlay.present_chapter(&"hardware_foundations", levels)


func _on_chapter_feedback_submitted(
		chapter_id: StringName,
		best_level_id: StringName,
		worst_level_id: StringName,
		confusing_point: String,
		surprising_point: String,
		pace_rating: int
	) -> void:
	PlaytestData.submit_chapter_feedback(
		chapter_id, best_level_id, worst_level_id,
		confusing_point, surprising_point, pace_rating
	)


func _on_playtest_feedback_skipped(scope: StringName, subject_id: StringName) -> void:
	PlaytestData.record_feedback_skipped(scope, subject_id)


func _on_playtest_feedback_finished(scope: StringName, _subject_id: StringName) -> void:
	if scope == &"chapter":
		_open_campaign_map()


func _create_desktop_windows() -> void:
	var task_content: Control = _make_desktop_window_content(&"task")
	var test_bench_content: Control = _make_desktop_window_content(&"test_bench")
	var component_content: Control = _make_desktop_window_content(&"components")
	var inspector_content: Control = _make_desktop_window_content(&"inspector")
	_add_desktop_window(&"task", _t(&"hardware.window.mission"), task_content)
	_add_desktop_window(&"test_bench", _t(&"device.test_bench"), test_bench_content)
	_add_desktop_window(&"components", _t(&"hardware.component_menu.button"), component_content)
	_add_desktop_window(&"inspector", _t(&"hardware.inspector.title"), inspector_content)
	(desktop_windows[&"inspector"] as FloatingInstrumentPanel).hide()


func _make_desktop_window_content(id: StringName) -> Control:
	var scroll := ScrollContainer.new()
	scroll.name = "%sScroll" % String(id).to_pascal_case()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(box)
	if id == &"task":
		task_box = box
	elif id == &"components":
		component_palette_box = box
	elif id == &"inspector":
		component_inspector_box = box
	else:
		side_box = box
		var bench_content := VBoxContainer.new()
		bench_content.add_child(scroll)
		bench_actions = VBoxContainer.new()
		bench_actions.name = "TestBenchActions"
		bench_actions.hide()
		bench_content.add_child(bench_actions)
		return bench_content
	return scroll


func _clear_test_bench() -> void:
	alu_case_groups.clear()
	alu_group_buttons.clear()
	alu_case_outcomes.clear()
	construction_investigation = null
	_clear_container(side_box)
	_clear_container(bench_actions)
	bench_actions.hide()
	(side_box.get_parent() as ScrollContainer).scroll_vertical = 0


func _add_bench_action(button: Button) -> void:
	bench_actions.add_child(button)
	bench_actions.show()


func _add_desktop_window(id: StringName, title_text: String, content: Control) -> void:
	var window: FloatingInstrumentPanel = FloatingInstrumentPanelType.new()
	window.name = "%sWindow" % String(id).to_pascal_case()
	match id:
		&"task":
			window.custom_minimum_size = Vector2(360.0, 190.0)
		&"components":
			# Keep search, filters and the first compact cards visible after the
			# initial desktop is clamped before its final Retina layout.
			window.custom_minimum_size = Vector2(280.0, 260.0)
		&"inspector":
			window.custom_minimum_size = Vector2(360.0, 280.0)
		_:
			window.custom_minimum_size = Vector2(320.0, 220.0)
	graph_stack.add_child(window)
	window.setup(id, title_text)
	if id == &"task":
		window.set_custom_minimize_action(true)
		window.minimize_requested.connect(_on_task_minimize_requested)
	elif id in [&"test_bench", &"components", &"inspector"]:
		window.set_minimizable(false)
	window.set_content(content)
	window.z_index = 100
	window.close_requested.connect(_close_desktop_window)
	window.focus_requested.connect(_focus_desktop_window)
	window.minimized_changed.connect(_on_desktop_window_minimized)
	desktop_windows[id] = window


func _layout_desktop_windows(reset_windows: bool = true) -> void:
	var task_window: FloatingInstrumentPanel = desktop_windows[&"task"]
	var bench_window: FloatingInstrumentPanel = desktop_windows[&"test_bench"]
	var component_window: FloatingInstrumentPanel = desktop_windows[&"components"]
	var inspector_window: FloatingInstrumentPanel = desktop_windows[&"inspector"]
	var area: Vector2 = graph_stack.size
	if area.x <= 0.0 or area.y <= 0.0:
		area = Vector2(1500.0, 650.0)
	var margin: float = clampf(minf(area.x, area.y) * 0.025, 12.0, 20.0)
	var gap: float = clampf(margin * 0.75, 10.0, 16.0)
	var usable_height: float = maxf(180.0, area.y - margin * 2.0)
	var left_width: float = clampf(area.x * 0.27, 360.0, 440.0)
	var component_width: float = clampf(area.x * 0.25, 360.0, 420.0)
	if reset_windows:
		component_palette_needs_initial_layout = true
		for tool: FloatingInstrumentPanel in [bench_window, component_window]:
			tool.set_minimizable(current_level_id == &"cpu")
		for window: FloatingInstrumentPanel in [task_window, bench_window]:
			window.show_instrument()
			window.set_minimized(false)
		# The toolbox is part of the normal entry, alongside the task.
		component_window.show_instrument()
		component_window.set_minimized(false)
		if current_phase == &"prologue" and bool(current_level_definition.get("locked_topology", false)):
			component_window.hide()
		inspector_window.hide()
	var test_bench_button: Button = desktop_window_buttons.get(&"test_bench")
	if test_bench_button != null:
		test_bench_button.visible = current_phase != &"campaign" and not hint_mode
	if current_phase == &"campaign":
		# CampaignMapView reserves its left lane for Mission. Keep the initial
		# page entirely inside that lane and remove the irrelevant Test Bench.
		if reset_windows:
			var map_task_width: float = clampf(area.x * 0.22, 220.0, 360.0)
			var map_task_height: float = clampf(usable_height * 0.48, 210.0, 340.0)
			task_window.position = Vector2(margin, margin)
			task_window.size = Vector2(map_task_width, map_task_height)
		bench_window.hide()
		component_window.hide()
	elif current_phase == &"hint":
		if reset_windows:
			var hint_width: float = clampf(area.x * 0.28, 360.0, 460.0)
			var hint_height: float = clampf(usable_height * 0.46, 240.0, 340.0)
			task_window.position = Vector2(margin, area.y - margin - hint_height)
			task_window.size = Vector2(hint_width, hint_height)
		bench_window.hide()
		component_window.hide()
	else:
		component_window.position = Vector2(area.x - margin - component_width, margin)
		component_window.size = Vector2(
			component_width,
			minf(usable_height, maxf(420.0, usable_height * 0.95))
		)
		var task_ratio: float = 0.40
		var bench_ratio: float = 0.52
		match current_phase:
			&"tutorial":
				task_ratio = 0.43
				bench_ratio = 0.40
			&"half_adder":
				task_ratio = 0.34
				bench_ratio = 0.60
			&"sealed":
				task_ratio = 0.48
				bench_ratio = 0.40
			&"prologue", &"prologue_complete":
				task_ratio = 0.40
				bench_ratio = 0.54
				if current_level_id == &"cpu":
					task_ratio = 0.70
					bench_ratio = 0.27
		var task_max_height: float = 460.0 if current_phase in [&"prologue", &"prologue_complete"] and current_level_id == &"cpu" else 340.0
		var bench_min_height: float = 160.0 if current_phase in [&"prologue", &"prologue_complete"] and current_level_id == &"cpu" else 200.0
		var task_height: float = clampf(
			usable_height * task_ratio,
			minf(180.0, usable_height),
			minf(task_max_height, usable_height)
		)
		var bench_available: float = maxf(1.0, usable_height - task_height - gap)
		var bench_height: float = clampf(
			usable_height * bench_ratio,
			minf(bench_min_height, bench_available),
			minf(420.0, bench_available)
		)
		bench_window.position = Vector2(margin, margin)
		bench_window.size = Vector2(left_width, bench_height)
		task_window.position = Vector2(margin, margin + bench_height + gap)
		task_window.size = Vector2(left_width, task_height)
		if _guided_level() and reset_windows:
			_dock_guided_rails()
		if inspector_window.visible or reset_windows:
			inspector_window.position = Vector2(
				area.x - margin - component_width - gap - 390.0,
				margin
			)
			inspector_window.size = Vector2(390.0, minf(440.0, usable_height))
	var focus: bool = _tutorial_focus()
	# Only undo what focus mode itself hid; other phases own their toolbar visibility.
	if focus or tutorial_focus_applied:
		if editor_toolbar != null: editor_toolbar.visible = not focus
		if mission_summary_button != null: mission_summary_button.visible = not focus
		tutorial_focus_applied = focus
	if tutorial_coach != null: tutorial_coach.visible = focus
	if focus and reset_windows:
		task_window.hide(); component_window.hide()
		# Tall enough to show the input, the lamp result and Run without scrolling.
		var bench_size := Vector2(clampf(area.x * 0.24, 300.0, 360.0), clampf(usable_height * 0.5, 280.0, 320.0))
		bench_window.position = Vector2(margin, area.y - margin - bench_size.y)
		bench_window.size = bench_size
	for window: FloatingInstrumentPanel in [task_window, bench_window, component_window]:
		window.fit_to_parent(margin)
		var window_button: Button = desktop_window_buttons.get(window.instrument_id)
		if window_button != null:
			window_button.set_pressed_no_signal(window.visible)
	_focus_desktop_window(&"task" if mission_briefing_active or current_phase in [&"campaign", &"hint"] else &"test_bench")
	if mission_briefing_active:
		_layout_mission_briefing()
	elif mission_compact:
		_layout_compact_task_window()


func _on_graph_stack_resized() -> void:
	if graph_stack == null or desktop_windows.is_empty():
		return
	var new_size: Vector2 = graph_stack.size
	if new_size.x <= 0.0 or new_size.y <= 0.0:
		return
	if current_phase in [&"campaign", &"hint"]:
		# These views reserve deliberate non-canvas lanes. Recompute from the
		# actual viewport instead of scaling a fallback layout across that line.
		_layout_desktop_windows(false)
		return
	for window: FloatingInstrumentPanel in desktop_windows.values():
		window.fit_to_parent(10.0)
	# The entry rails follow the real desktop size (window resize, fullscreen).
	if _guided_level() and not mission_briefing_active and not official_sequence_active:
		call_deferred("_dock_guided_rails", guide_view_pristine)
	if mission_briefing_active:
		_layout_mission_briefing()
	elif mission_compact:
		_layout_compact_task_window()


func _begin_mission_briefing(preserve_page: bool = false) -> void:
	if current_level_id.is_empty() or task_box == null:
		return
	var requested_page: int = mission_briefing_page if preserve_page else 0
	_reset_mission_briefing()
	mission_briefing_active = true
	mission_briefing_page = clampi(requested_page, 0, _mission_briefing_pages().size() - 1)
	for child: Node in task_box.get_children():
		if child is CanvasItem:
			(child as CanvasItem).hide()
	mission_briefing_panel = VBoxContainer.new()
	mission_briefing_panel.name = "MissionBriefing"
	mission_briefing_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mission_briefing_panel.add_theme_constant_override("separation", 10)
	task_box.add_child(mission_briefing_panel)
	_show_mission_briefing_page()
	var task_window: FloatingInstrumentPanel = desktop_windows[&"task"]
	task_window.show_instrument()
	task_window.set_minimized(false)
	_layout_mission_briefing()
	_focus_desktop_window(&"task")
	_sync_guide_reading()


func _show_mission_briefing_page() -> void:
	if not mission_briefing_active or mission_briefing_panel == null:
		return
	_clear_container(mission_briefing_panel)
	var pages: Array = _mission_briefing_pages()
	mission_briefing_page = clampi(mission_briefing_page, 0, pages.size() - 1)
	var progress := Label.new()
	progress.text = _t(&"hardware.briefing.progress", [mission_briefing_page + 1, pages.size()])
	progress.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	progress.add_theme_font_size_override("font_size", UiTypographyType.CAPTION_SIZE)
	progress.add_theme_color_override("font_color", ACCENT)
	var heading_row := HBoxContainer.new()
	mission_briefing_panel.add_child(heading_row)
	var heading := Label.new()
	heading.text = _mission_briefing_stage_title(mission_briefing_page)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	heading.add_theme_font_size_override("font_size", UiTypographyType.TITLE_SIZE)
	heading.add_theme_font_override("font", UiTypographyType.HEADING_FONT)
	heading.add_theme_color_override("font_color", ACCENT)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading_row.add_child(heading)
	heading_row.add_child(progress)
	var sections := HFlowContainer.new()
	sections.name = "MissionSections"
	sections.add_theme_constant_override("h_separation", 8)
	for page_index: int in range(pages.size()):
		var section := Button.new()
		section.text = "%d · %s" % [page_index + 1, _mission_briefing_stage_title(page_index)]
		section.toggle_mode = true
		section.button_pressed = page_index == mission_briefing_page
		section.custom_minimum_size.y = 36.0
		section.add_theme_font_size_override("font_size", UiTypographyType.CAPTION_SIZE)
		section.pressed.connect(func() -> void:
			mission_briefing_page = page_index
			_show_mission_briefing_page()
		)
		sections.add_child(section)
	mission_briefing_panel.add_child(sections)
	var body := LinkedMissionTextType.new()
	body.name = "MissionBriefingBody"
	body.add_theme_font_size_override("font_size", UiTypographyType.BODY_SIZE)
	body.add_theme_color_override("font_color", TEXT)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.term_requested.connect(_open_mission_term)
	mission_briefing_panel.add_child(body)
	body.add_theme_font_size_override("normal_font_size", UiTypographyType.BODY_SIZE)
	body.set_linked_text(_mission_briefing_body(mission_briefing_page))
	if mission_briefing_page == 0:
		mission_briefing_panel.add_child(SignalNotationType.guide(_lesson_signal_widths()))
	if current_level_id == &"half_adder" and mission_briefing_page == 1:
		body.size_flags_vertical = Control.SIZE_FILL
		mission_briefing_panel.add_child(_build_half_adder_specification())
	if mission_briefing_page == pages.size() - 1:
		var move_note := Label.new()
		move_note.text = _t(&"hardware.briefing.move_note")
		move_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		move_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		move_note.add_theme_font_size_override("font_size", UiTypographyType.CAPTION_SIZE)
		move_note.add_theme_color_override("font_color", MUTED)
		mission_briefing_panel.add_child(move_note)
		if current_level_id in [&"cpu",&"load_store"]:
			var operation := Label.new()
			operation.name = "MissionOperationTip"
			operation.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			operation.add_theme_font_size_override("font_size",UiTypographyType.CAPTION_SIZE)
			operation.text = preload("res://src/hardware_foundations/operation_curriculum.gd").lesson(current_level_id,Localization.current_locale()=="en").get("text","")
			mission_briefing_panel.add_child(operation)
	mission_briefing_previous_button = Button.new()
	mission_briefing_previous_button.name = "MissionBriefingPrevious"
	mission_briefing_previous_button.text = _t(&"hardware.briefing.previous")
	mission_briefing_previous_button.disabled = mission_briefing_page == 0
	mission_briefing_previous_button.custom_minimum_size = Vector2(104.0, UiTypographyType.CONTROL_HEIGHT)
	mission_briefing_previous_button.add_theme_font_size_override("font_size", UiTypographyType.BUTTON_SIZE)
	mission_briefing_previous_button.pressed.connect(_previous_mission_briefing)
	mission_briefing_continue_button = Button.new()
	mission_briefing_continue_button.name = "MissionBriefingContinue"
	mission_briefing_continue_button.text = _t(
		(&"hardware.briefing.observe" if current_level_id == &"load_store" else &"hardware.briefing.start") if mission_briefing_page == pages.size() - 1
		else &"hardware.briefing.continue"
	)
	mission_briefing_continue_button.custom_minimum_size = Vector2(
		UiTypographyType.CONTINUE_WIDTH,
		UiTypographyType.CONTROL_HEIGHT
	)
	mission_briefing_continue_button.add_theme_font_size_override("font_size", UiTypographyType.BUTTON_SIZE)
	mission_briefing_continue_button.pressed.connect(_advance_mission_briefing)
	InstrumentThemeType.primary(mission_briefing_continue_button)
	var navigation_center := CenterContainer.new()
	var navigation_row := HBoxContainer.new()
	navigation_row.add_theme_constant_override("separation", 12)
	navigation_row.add_child(mission_briefing_previous_button)
	navigation_row.add_child(mission_briefing_continue_button)
	var navigation_balance := Control.new()
	navigation_balance.custom_minimum_size.x = 104.0
	if mission_briefing_page < pages.size() - 1:
		var start := Button.new()
		start.name = "MissionStartBuilding"
		start.text = _t(&"hardware.briefing.observe" if current_level_id == &"load_store" else &"hardware.briefing.build_now")
		start.tooltip_text = _t(&"hardware.briefing.build_now.tooltip")
		start.custom_minimum_size = Vector2(104.0, UiTypographyType.CONTROL_HEIGHT)
		start.add_theme_font_size_override("font_size", UiTypographyType.CAPTION_SIZE)
		start.pressed.connect(_start_building_from_briefing)
		navigation_balance.free()
		navigation_balance = start
	navigation_row.add_child(navigation_balance)
	navigation_center.add_child(navigation_row)
	mission_briefing_panel.add_child(navigation_center)
	# Keep actions above variable-length bilingual prose and diagrams.
	mission_briefing_panel.move_child(navigation_center, 2)


func _build_half_adder_specification() -> Control:
	var table := GridContainer.new()
	table.name = "HalfAdderSpecification"
	table.columns = 4
	table.size_flags_vertical = Control.SIZE_EXPAND_FILL
	table.add_theme_constant_override("h_separation", 2)
	table.add_theme_constant_override("v_separation", 2)
	var columns: Array[String] = ["A", "B", "SUM", "CARRY"]
	for row_index: int in range(5):
		for column: String in columns:
			var cell := PanelContainer.new()
			cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var fill := Color("1c3544") if row_index == 0 else Color("132532") if row_index % 2 else Color("0e1d28")
			var style: StyleBoxFlat = InstrumentThemeType.panel(fill, Color.TRANSPARENT, 2)
			style.content_margin_top = 3.0
			style.content_margin_bottom = 3.0
			cell.add_theme_stylebox_override("panel", style)
			var value := Label.new()
			value.text = column if row_index == 0 else str(int(HalfAdderTestBenchType.OFFICIAL_CASES[row_index - 1][column]))
			value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			value.add_theme_font_size_override("font_size", UiTypographyType.BODY_SIZE)
			value.add_theme_color_override("font_color", ACCENT if column in ["SUM", "CARRY"] else TEXT)
			cell.add_child(value)
			table.add_child(cell)
	return table


func _start_building_from_briefing() -> void:
	_finish_mission_briefing()
	if tutorial_coach != null and tutorial_coach.visible:
		# The docked guide already holds the goal; no second compact copy.
		_close_desktop_window(&"task")
	else:
		_set_mission_compact(true)
	_focus_graph_for_keyboard()


func _previous_mission_briefing() -> void:
	if not mission_briefing_active or mission_briefing_page <= 0:
		return
	mission_briefing_page -= 1
	_show_mission_briefing_page()


func _advance_mission_briefing() -> void:
	if not mission_briefing_active:
		return
	if mission_briefing_page < _mission_briefing_pages().size() - 1:
		mission_briefing_page += 1
		_show_mission_briefing_page()
		return
	_finish_mission_briefing()
	_set_mission_compact(true)


func _finish_mission_briefing() -> void:
	if not mission_briefing_active:
		return
	mission_briefing_active = false
	if mission_briefing_panel != null and is_instance_valid(mission_briefing_panel):
		task_box.remove_child(mission_briefing_panel)
		mission_briefing_panel.queue_free()
	mission_briefing_panel = null
	mission_briefing_continue_button = null
	mission_briefing_previous_button = null
	for child: Node in task_box.get_children():
		if child is CanvasItem:
			(child as CanvasItem).show()
	_focus_desktop_window(&"task")
	_sync_guide_reading()
	call_deferred("_focus_after_briefing")


func _focus_after_briefing() -> void:
	var entered_level: StringName = current_level_id
	# Card containers and the compact Mission must finish laying out first.
	await get_tree().process_frame
	await get_tree().process_frame
	if current_level_id == entered_level and not mission_briefing_active:
		_focus_circuit(true)


func _reset_mission_briefing() -> void:
	mission_briefing_active = false
	mission_briefing_page = 0
	mission_briefing_continue_button = null
	mission_briefing_previous_button = null
	mission_compact = false
	mission_expanded_rect = Rect2()
	if desktop_windows.has(&"task"):
		(desktop_windows[&"task"] as FloatingInstrumentPanel).set_custom_minimized_state(false)
	if mission_briefing_panel != null and is_instance_valid(mission_briefing_panel):
		var parent: Node = mission_briefing_panel.get_parent()
		if parent != null:
			parent.remove_child(mission_briefing_panel)
		mission_briefing_panel.queue_free()
	mission_briefing_panel = null
	if task_box != null:
		for child: Node in task_box.get_children():
			if child is CanvasItem:
				(child as CanvasItem).show()
	_sync_guide_reading()


func _layout_mission_briefing() -> void:
	if not mission_briefing_active or graph_stack == null:
		return
	var area: Vector2 = graph_stack.size
	if area.x <= 0.0 or area.y <= 0.0:
		area = Vector2(1500.0, 650.0)
	var margin: float = clampf(minf(area.x, area.y) * 0.025, 12.0, 20.0)
	var task_window: FloatingInstrumentPanel = desktop_windows[&"task"]
	var bench_window: FloatingInstrumentPanel = desktop_windows[&"test_bench"]
	var bench_size := Vector2(
		clampf(area.x * 0.25, 360.0, 430.0),
		clampf(area.y * 0.90, 360.0, 560.0) if current_phase == &"prologue" else clampf(area.y * 0.56, 320.0, 420.0)
	)
	bench_window.position = Vector2(margin, margin)
	bench_window.size = bench_size
	bench_window.fit_to_parent(margin)
	if mission_compact:
		_layout_compact_task_window(margin)
		return
	var briefing_size := Vector2(
		clampf(area.x * 0.64, 640.0, 980.0),
		minf(area.y * 0.78, 620.0)
	)
	task_window.size = briefing_size
	task_window.position = (area - briefing_size) * 0.5
	task_window.fit_to_parent(margin)


func _on_task_minimize_requested(id: StringName) -> void:
	if id != &"task":
		return
	_set_mission_compact(not mission_compact)
	_focus_desktop_window(&"task")


func _reopen_mission() -> void:
	_show_desktop_window(&"task")
	_set_mission_compact(false)


func _set_mission_compact(value: bool) -> void:
	var task_window: FloatingInstrumentPanel = desktop_windows.get(&"task")
	if task_window == null:
		return
	if mission_compact == value:
		if mission_compact:
			_layout_compact_task_window()
		return
	if value:
		mission_expanded_rect = Rect2(task_window.position, task_window.size)
		mission_compact = true
		task_window.set_custom_minimized_state(true)
		_layout_compact_task_window()
		return
	mission_compact = false
	task_window.custom_minimum_size.y = 190.0
	task_window.set_custom_minimized_state(false)
	if not hint_mode and not mission_briefing_active and not current_level_id.is_empty():
		_begin_mission_briefing(true)
		return
	if mission_briefing_active:
		_layout_mission_briefing()
	elif mission_expanded_rect.size != Vector2.ZERO:
		task_window.position = mission_expanded_rect.position
		task_window.size = mission_expanded_rect.size
		task_window.fit_to_parent(10.0)


func _layout_compact_task_window(margin_override: float = -1.0) -> void:
	if graph_stack == null or not desktop_windows.has(&"task"):
		return
	var area: Vector2 = graph_stack.size
	if area.x <= 0.0 or area.y <= 0.0:
		area = Vector2(1500.0, 650.0)
	var margin: float = (
		margin_override if margin_override >= 0.0
		else clampf(minf(area.x, area.y) * 0.025, 12.0, 20.0)
	)
	var task_window: FloatingInstrumentPanel = desktop_windows[&"task"]
	var bench_window: FloatingInstrumentPanel = desktop_windows[&"test_bench"]
	var available_height: float = maxf(1.0, area.y - margin * 2.0)
	var compact_height := clampf(
		area.y * 0.24,
		minf(160.0, available_height),
		minf(200.0, available_height)
	)
	task_window.custom_minimum_size.y = 160.0
	var compact_width: float = maxf(
		bench_window.size.x,
		maxf(task_window.get_combined_minimum_size().x + 12.0, bench_window.get_combined_minimum_size().x)
	)
	if compact_width <= 0.0:
		compact_width = clampf(area.x * 0.25, 360.0, 430.0)
	task_window.size = Vector2(compact_width, compact_height)
	task_window.fit_to_parent(margin)
	compact_width = maxf(task_window.size.x, compact_width)
	bench_window.size.x = compact_width
	bench_window.fit_to_parent(margin)
	compact_width = maxf(task_window.size.x, bench_window.size.x)
	task_window.size.x = compact_width
	bench_window.size.x = compact_width
	task_window.position = Vector2(margin, area.y - margin - task_window.size.y)
	task_window.fit_to_parent(margin)
	# A compact Mission and its bench share one lane; neither may cover the
	# other's fixed actions. Content scrolls within the remaining bench space.
	var bench_space: float = task_window.position.y - bench_window.position.y - 10.0
	bench_window.size.y = minf(bench_window.size.y, maxf(bench_window.get_combined_minimum_size().y, bench_space))
	bench_window.fit_to_parent(margin)


func _mission_briefing_stage_title(page: int) -> String:
	var pages: Array = _mission_briefing_pages()
	return _t(StringName((pages[page] as Dictionary).get(&"title", &"hardware.briefing.stage.goal")))


func _mission_briefing_body(page: int) -> String:
	var pages: Array = _mission_briefing_pages()
	return _t(StringName((pages[page] as Dictionary).get(&"body", &"hardware.hint.generic")))


func _mission_briefing_pages() -> Array:
	var pages: Array = MissionNarrativeCatalogType.HARDWARE_PAGES.get(current_level_id, [])
	if pages.is_empty():
		return [{
			&"title": &"hardware.briefing.stage.goal",
			&"body": StringName(current_level_definition.get("description_key", &"hardware.hint.generic")),
		}]
	return pages


func _open_mission_term(term_id: StringName) -> void:
	if terminology_handbook != null:
		terminology_handbook.open_handbook(term_id)


func _toggle_desktop_window(id: StringName) -> void:
	var window: FloatingInstrumentPanel = desktop_windows.get(id)
	if window == null:
		return
	if window.should_hide_on_toggle():
		_close_desktop_window(id)
	else:
		_show_desktop_window(id)
		if not current_level_id.is_empty():
			PlaytestData.record_tool_opened(&"hardware_foundations", current_level_id, id)


func _show_desktop_window(id: StringName) -> void:
	if hint_mode and id != &"task":
		return
	if current_phase == &"campaign" and id == &"test_bench":
		return
	var window: FloatingInstrumentPanel = desktop_windows.get(id)
	if window == null:
		return
	if id == &"components" and component_palette_needs_initial_layout:
		# The initial hidden panel can be clamped before the desktop has its
		# final Retina size. Size it once when first opened; keep later user edits.
		var area: Vector2 = graph_stack.size
		window.size = Vector2(clampf(area.x * 0.25, 360.0, 420.0), minf(area.y - 20.0, 650.0))
		window.position = Vector2(area.x - window.size.x - 16.0, 16.0)
		component_palette_needs_initial_layout = false
	window.show_instrument()
	window.set_minimized(false)
	if id == &"task" and current_level_id == &"cpu" and not hint_mode and not mission_briefing_active:
		_begin_mission_briefing(true)
	window.fit_to_parent(10.0)
	_focus_desktop_window(id)
	var button: Button = desktop_window_buttons.get(id)
	if button != null:
		button.set_pressed_no_signal(true)
	if id == &"test_bench":
		_update_bench_guidance()


func _close_desktop_window(id: StringName) -> void:
	var window: FloatingInstrumentPanel = desktop_windows.get(id)
	if window != null:
		window.hide()
	if id == &"task":
		_sync_guide_reading()
	var button: Button = desktop_window_buttons.get(id)
	if button != null:
		button.text = _desktop_window_name(id)
		button.set_pressed_no_signal(false)
	if id == &"test_bench":
		_update_bench_guidance()
	_focus_graph_for_keyboard()


func _update_bench_guidance() -> void:
	if current_phase == &"half_adder":
		_push_build_guidance()
	else:
		_update_tutorial_goal()


func _focus_desktop_window(id: StringName) -> void:
	var window: FloatingInstrumentPanel = desktop_windows.get(id)
	if window == null:
		return
	# Control input follows sibling order independently of draw order.
	window.get_parent().move_child(window, -1)
	window.mark_active()
	# Keep instrument stacking below help and dialog overlays, even after long play.
	desktop_z_counter = 100
	for child: Node in graph_stack.get_children():
		if child is FloatingInstrumentPanel:
			desktop_z_counter += 1
			child.z_index = desktop_z_counter
	if yi_help_card != null and yi_help_card.visible and yi_help_card.get_parent() == graph_stack:
		graph_stack.move_child(yi_help_card, -1)
	var button: Button = desktop_window_buttons.get(id)
	if button != null:
		button.text = _desktop_window_name(id)
		button.set_pressed_no_signal(true)


func _on_desktop_window_minimized(id: StringName, _minimized: bool) -> void:
	if current_level_id == &"cpu" and not hint_mode:
		cpu_view_adjusted = cpu_view_adjusted or not is_equal_approx(graph.zoom, automatic_view_zoom) or not graph.scroll_offset.is_equal_approx(automatic_view_scroll)
		if not cpu_view_adjusted:
			call_deferred("_focus_circuit", true)
	var button: Button = desktop_window_buttons.get(id)
	if button != null:
		button.text = _desktop_window_name(id)
		button.set_pressed_no_signal(true)


func _build_header() -> Control:
	var header := PanelContainer.new()
	header.name = "TaskHeader"
	header.add_theme_stylebox_override("panel", preload("res://src/ui/workbench_chrome.gd").bar_style())
	header.add_to_group(preload("res://src/ui/workbench_chrome.gd").NAV_GROUP)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	header.add_child(row)
	phase_label = Label.new()
	phase_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	phase_label.size_flags_stretch_ratio = 1.3
	phase_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	phase_label.tooltip_text = _t(&"hardware.title") + "\n" + _t(&"hardware.subtitle")
	preload("res://src/ui/workbench_chrome.gd").title(phase_label)
	row.add_child(phase_label)
	# The workbench's running status sits on the navigation line (muted,
	# right-aligned) so the tool row below stays a single row.
	status_label = Label.new()
	status_label.name = "WorkbenchStatus"
	status_label.custom_minimum_size.x = 120.0
	status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	status_label.clip_text = true
	status_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	status_label.mouse_filter = Control.MOUSE_FILTER_PASS
	status_label.add_theme_font_size_override("font_size", 14)
	status_label.add_theme_color_override("font_color", MUTED)
	row.add_child(status_label)
	hint_button = Button.new()
	hint_button.name = "HintButton"
	call_deferred("_mount_cancel_cable", row)
	hint_button.text = _t(&"hardware.hint.button")
	hint_button.tooltip_text = _t(&"hardware.hint.button.tooltip")
	hint_button.visible = false
	hint_button.pressed.connect(_on_hint_button_pressed)
	row.add_child(hint_button)
	hint_exit_button = Button.new()
	hint_exit_button.name = "HintExitButton"
	hint_exit_button.text = _t(&"hardware.hint.return")
	hint_exit_button.tooltip_text = _t(&"hardware.hint.return.tooltip")
	hint_exit_button.visible = false
	hint_exit_button.pressed.connect(_exit_hint_workbench)
	row.add_child(hint_exit_button)
	mode_selector = GameModeSelectorType.new()
	mode_selector.name = "GameModeSelector"
	mode_selector.show_label = false
	row.add_child(mode_selector)
	fullscreen_button = FullscreenButtonType.new()
	row.add_child(fullscreen_button)
	hub_button = Button.new()
	hub_button.name = "ChapterSelectButton"
	hub_button.text = _t(&"common.chapter_select")
	hub_button.tooltip_text = _t(&"hardware.hub.tooltip")
	hub_button.pressed.connect(_return_to_prototype_hub)
	row.add_child(hub_button)
	for child: Node in row.get_children():
		if child is Button and not child is OptionButton: preload("res://src/ui/workbench_chrome.gd").tidy_button(child)
	return header


func _build_toolbar() -> Control:
	var toolbar := PanelContainer.new()
	var chrome := InstrumentTheme.panel(Color("15212a"), Color("27363f"), 9)
	chrome.content_margin_top = 3
	chrome.content_margin_bottom = 3
	toolbar.add_theme_stylebox_override("panel", chrome)
	# One row: editing on the left, trace playback on the right (wraps only
	# when the window or the text size needs it).
	var rows := HBoxContainer.new()
	rows.add_theme_constant_override("separation", 12)
	toolbar.add_child(rows)
	var row := HFlowContainer.new()
	row.name = "EditingTools"
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("h_separation", 6)
	row.add_theme_constant_override("v_separation", 4)
	rows.add_child(row)
	var playback_row := HBoxContainer.new()
	playback_row.name = "PlaybackTools"
	playback_row.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	rows.add_child(playback_row)
	workbench_menu_button = MenuButton.new()
	workbench_menu_button.name = "WorkbenchMenuButton"
	workbench_menu_button.text = _t(&"hardware.workbench.button", [CircuitWorkbenchStoreType.DEFAULT_NAME])
	workbench_menu_button.tooltip_text = _t(&"hardware.workbench.button.tooltip")
	workbench_menu_button.visible = false
	workbench_menu_button.get_popup().id_pressed.connect(_on_workbench_menu_item_pressed)
	row.add_child(workbench_menu_button)
	component_menu_button = MenuButton.new()
	component_menu_button.text = _t(&"hardware.component_menu.button")
	component_menu_button.tooltip_text = _t(&"hardware.component_menu.tooltip")
	component_menu_button.get_popup().id_pressed.connect(_on_component_menu_item_pressed)
	row.add_child(component_menu_button)
	wire_color_menu_button = MenuButton.new()
	wire_color_menu_button.name = "WireColorMenuButton"
	wire_color_menu_button.tooltip_text = _t(&"hardware.wire_color.tooltip")
	wire_color_menu_button.get_popup().id_pressed.connect(_on_wire_color_selected)
	for color_index: int in range(WirePaletteType.COLORS.size()):
		wire_color_menu_button.get_popup().add_icon_item(
			_make_color_swatch(WirePaletteType.color(color_index)),
			_t(&"hardware.wire_color.item", [color_index + 1]), color_index
		)
	row.add_child(wire_color_menu_button)
	_refresh_wire_color_button()
	for data: Array in [
		[&"hardware.toolbar.level_map", &"hardware.toolbar.level_map.tooltip", Callable(self, "_open_campaign_map")],
		[&"common.auto_layout", &"hardware.toolbar.auto_layout.tooltip", Callable(self, "_auto_layout")],
		[&"hardware.view.focus", &"hardware.view.focus.tooltip", Callable(self, "_focus_circuit")],
		[&"hardware.toolbar.undo_wire", &"hardware.toolbar.undo_wire.tooltip", Callable(self, "_undo_wire")],
		[&"hardware.toolbar.redo", &"hardware.toolbar.redo.tooltip", Callable(self, "_redo_edit")],
		[&"hardware.toolbar.clear_wires", &"hardware.toolbar.clear_wires.tooltip", Callable(self, "_clear_wires")],
		[&"hardware.toolbar.cancel_cable", &"hardware.toolbar.cancel_cable.tooltip", Callable(self, "_cancel_connection_drag")],
	]:
		var button := Button.new()
		button.text = _t(StringName(data[0]))
		button.tooltip_text = _t(StringName(data[1]))
		button.pressed.connect(data[2])
		row.add_child(button)
		if StringName(data[0]) == &"hardware.toolbar.cancel_cable":
			# It appears only during a drag, so it lives on the navigation line,
			# whose height never changes: showing it must not move the canvas.
			cancel_cable_button = button
			button.visible = false
			row.remove_child(button)
			pending_cancel_button = button
		if StringName(data[0]) not in [&"hardware.toolbar.level_map", &"hardware.view.focus"]:
			editor_toolbar_buttons.append(button)
	pause_button = Button.new()
	pause_button.text = _t(&"hardware.trace.pause")
	pause_button.pressed.connect(_toggle_playback)
	playback_row.add_child(pause_button)
	trace_step_button = Button.new()
	trace_step_button.text = _t(&"common.step") + " · F5"
	trace_step_button.pressed.connect(_step_playback)
	playback_row.add_child(trace_step_button)
	finish_official_button = Button.new()
	finish_official_button.name = "FinishOfficialPlaybackButton"
	finish_official_button.text = _t(&"hardware.trace.finish_official")
	finish_official_button.disabled = true
	finish_official_button.hide()
	finish_official_button.pressed.connect(_finish_official_playback)
	playback_row.add_child(finish_official_button)
	var playback_frequency := HBoxContainer.new()
	playback_row.add_child(playback_frequency)
	var clock_period_label := Label.new()
	clock_period_label.text = _t(&"common.clock_period.label")
	clock_period_label.tooltip_text = _t(&"common.clock_period.tooltip")
	playback_frequency.add_child(clock_period_label)
	clock_period_control = SpinBox.new()
	clock_period_control.name = "PlaybackFrequencyControl"
	clock_period_control.min_value = MIN_PLAYBACK_FREQUENCY_HZ
	clock_period_control.max_value = MAX_PLAYBACK_FREQUENCY_HZ
	clock_period_control.step = 0.5
	clock_period_control.value = 1.0 / clock_period_seconds
	clock_period_control.suffix = "Hz"
	clock_period_control.custom_minimum_size.x = 92.0
	clock_period_control.tooltip_text = _t(&"common.clock_period.tooltip")
	clock_period_control.value_changed.connect(_on_clock_period_changed)
	playback_frequency.add_child(clock_period_control)
	return toolbar


func _make_color_swatch(color: Color) -> Texture2D:
	var image := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	image.fill(Color.TRANSPARENT)
	for y: int in range(3, 13):
		for x: int in range(3, 13):
			image.set_pixel(x, y, color)
	return ImageTexture.create_from_image(image)


func _on_wire_color_selected(color_index: int) -> void:
	_set_active_wire_color(color_index)


func _set_active_wire_color(color_index: int) -> void:
	active_wire_color_index = WirePaletteType.normalized_index(color_index)
	if graph != null:
		graph.set_draft_color_index(active_wire_color_index)
	_refresh_wire_color_button()
	status_label.text = _t(&"hardware.wire_color.selected", [active_wire_color_index + 1])
	status_label.add_theme_color_override("font_color", WirePaletteType.color(active_wire_color_index))


func _refresh_wire_color_button() -> void:
	if wire_color_menu_button == null:
		return
	wire_color_menu_button.text = _t(&"hardware.wire_color.button", [active_wire_color_index + 1])
	wire_color_menu_button.icon = _make_color_swatch(WirePaletteType.color(active_wire_color_index))


func _configure_workbench_store() -> void:
	var save_path: String = "" if _is_automated_workbench_session() \
		else "user://hardware_workbenches_v1.json"
	workbench_store = CircuitWorkbenchStoreType.new(save_path)


func _is_automated_workbench_session() -> bool:
	if "--script" in OS.get_cmdline_args():
		return true
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--capture"):
			return true
	return false


func _return_to_prototype_hub() -> void:
	if not can_leave_workbench(): return
	if not current_level_id.is_empty():
		PlaytestData.level_exited(&"hardware_foundations", current_level_id, &"chapter_selection")
	get_tree().change_scene_to_file("res://src/ui/prototype_hub.tscn")


func _create_workbench_name_dialog() -> void:
	workbench_name_dialog = Control.new()
	preload("res://src/ui/guide_stage.gd").mark_blocker(workbench_name_dialog)
	workbench_name_dialog.name = "WorkbenchNameDialog"
	workbench_name_dialog.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	workbench_name_dialog.mouse_filter = Control.MOUSE_FILTER_STOP
	workbench_name_dialog.z_index = 600
	graph_stack.add_child(workbench_name_dialog)
	var blocker := ColorRect.new()
	blocker.color = Color(0.01, 0.02, 0.04, 0.68)
	blocker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	blocker.mouse_filter = Control.MOUSE_FILTER_STOP
	workbench_name_dialog.add_child(blocker)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	workbench_name_dialog.add_child(center)
	var panel := PanelContainer.new()
	panel.name = "WorkbenchNamePanel"
	panel.custom_minimum_size = Vector2(500.0, 230.0)
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	panel.add_theme_stylebox_override("panel", _stylebox(Color("131d25"), 12, 2, ACCENT))
	center.add_child(panel)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	panel.add_child(margin)
	var content := VBoxContainer.new()
	margin.add_child(content)
	var title := Label.new()
	workbench_name_title = title
	title.text = _t(&"hardware.workbench.create.title")
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", ACCENT)
	content.add_child(title)
	var preview_row := HBoxContainer.new()
	preview_row.add_theme_constant_override("separation",12)
	content.add_child(preview_row)
	workbench_seed_preview=preload("res://src/ui/saved_content_preview.gd").new()
	workbench_seed_preview.name="WorkbenchSeedPreview"
	preview_row.add_child(workbench_seed_preview)
	workbench_seed_note=Label.new()
	workbench_seed_note.name="WorkbenchSeedNote"
	workbench_seed_note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	workbench_seed_note.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	workbench_seed_note.add_theme_font_size_override("font_size",14)
	workbench_seed_note.add_theme_color_override("font_color",MUTED)
	preview_row.add_child(workbench_seed_note)
	workbench_name_edit = LineEdit.new()
	workbench_name_edit.name = "WorkbenchNameEdit"
	workbench_name_edit.placeholder_text = _t(&"hardware.workbench.create.placeholder")
	workbench_name_edit.max_length = CircuitWorkbenchStoreType.MAX_NAME_LENGTH
	workbench_name_edit.custom_minimum_size = Vector2(382.0, 40.0)
	workbench_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	workbench_name_edit.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	workbench_name_edit.add_theme_color_override("font_color", TEXT)
	workbench_name_edit.add_theme_color_override("font_placeholder_color", MUTED)
	workbench_name_edit.add_theme_stylebox_override(
		"normal", _stylebox(PANEL_DARK, 6, 1, Color("52627d"))
	)
	workbench_name_edit.add_theme_stylebox_override(
		"focus", _stylebox(PANEL_DARK, 6, 2, ACCENT)
	)
	content.add_child(workbench_name_edit)
	var actions := HBoxContainer.new()
	content.add_child(actions)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(spacer)
	var create_button := Button.new()
	workbench_create_button = create_button
	create_button.text = _t(&"common.create")
	create_button.pressed.connect(_confirm_new_workbench)
	actions.add_child(create_button)
	var cancel_button := Button.new()
	cancel_button.text = _t(&"common.cancel")
	cancel_button.pressed.connect(_hide_new_workbench_dialog)
	actions.add_child(cancel_button)
	workbench_name_edit.text_submitted.connect(func(_text: String) -> void: _confirm_new_workbench())
	workbench_name_dialog.hide()


func _refresh_workbench_menu() -> void:
	if workbench_menu_button == null:
		return
	var available: bool = (
		not hint_mode
		and current_phase in [&"tutorial", &"half_adder", &"prologue"]
		and not current_level_id.is_empty()
		and not active_workbench_name.is_empty()
	)
	workbench_menu_button.visible = available
	workbench_menu_button.disabled = not available
	if not available:
		return
	workbench_menu_button.text = _t(&"hardware.workbench.button", [active_workbench_name])
	var popup: PopupMenu = workbench_menu_button.get_popup()
	popup.clear()
	var names: Array[String] = workbench_store.workbench_names(
		active_workbench_namespace, current_level_id
	)
	for name: String in names:
		var item_id: int = popup.item_count
		popup.add_item(name, item_id)
		popup.set_item_metadata(popup.item_count - 1, {"action": &"switch", "name": name})
		popup.set_item_as_radio_checkable(popup.item_count - 1, true)
		popup.set_item_checked(popup.item_count - 1, name == active_workbench_name)
	popup.add_separator()
	var duplicate_id: int = popup.item_count
	popup.add_item(_t(&"hardware.workbench.duplicate"), duplicate_id)
	popup.set_item_metadata(popup.item_count - 1, {"action": &"duplicate"})
	var create_id: int = popup.item_count
	popup.add_item(_t(&"hardware.workbench.create"), create_id)
	popup.set_item_metadata(popup.item_count - 1, {"action": &"create"})
	if current_level_id != &"tutorial" and not bool(current_level_definition.get("locked_topology", false)):
		popup.add_item(_t(&"hardware.workbench.create_blank"), popup.item_count)
		popup.set_item_metadata(popup.item_count - 1, {"action": &"blank"})


func _on_workbench_menu_item_pressed(item_id: int) -> void:
	if workbench_menu_button == null or hint_mode:
		return
	var popup: PopupMenu = workbench_menu_button.get_popup()
	var item_index: int = popup.get_item_index(item_id)
	if item_index < 0:
		return
	var metadata: Variant = popup.get_item_metadata(item_index)
	if not metadata is Dictionary:
		return
	var action := StringName((metadata as Dictionary).get("action", &""))
	if action in [&"create", &"blank", &"duplicate"]:
		_show_new_workbench_dialog(action == &"blank", action == &"duplicate")
	elif action == &"switch":
		_switch_workbench(String((metadata as Dictionary).get("name", "")))


func _show_new_workbench_dialog(blank: bool = false, duplicate_current: bool = false) -> void:
	if _seal_navigation_busy(): return
	if duplicate_current and _editor_locked(): return
	new_workbench_blank = blank
	new_workbench_duplicate = duplicate_current
	if workbench_name_dialog == null or active_workbench_name.is_empty():
		return
	workbench_name_edit.clear()
	workbench_name_title.text = _t(&"hardware.workbench.duplicate.title" if duplicate_current else &"hardware.workbench.create.title")
	workbench_create_button.text = _t(&"hardware.workbench.duplicate.confirm" if duplicate_current else &"common.create")
	var english: bool=Localization.current_locale()=="en"
	workbench_seed_preview.english=english
	var seed: Dictionary = _capture_workbench_snapshot() if duplicate_current else (_fixed_terminal_snapshot(workbench_seed_snapshot) if blank else workbench_seed_snapshot)
	workbench_seed_preview.visible=workbench_seed_preview.configure_plan(seed,"")
	if duplicate_current:
		workbench_seed_note.text = _t(&"hardware.workbench.duplicate.note", [active_workbench_name])
	else:
		workbench_seed_note.text = ("命名新方案，仅保留固定接口；原方案仍保留。" if blank else "命名新方案，从初始元件开始，不复制当前接线；原方案仍保留。") if not english else ("Name a new plan with fixed interfaces only. Your current plan is kept." if blank else "Name a new plan with initial parts, not copied wiring. Your current plan is kept.")
	workbench_name_dialog.show()
	workbench_name_edit.grab_focus()


func _hide_new_workbench_dialog() -> void:
	if workbench_name_dialog != null:
		workbench_name_dialog.hide()


func _confirm_new_workbench() -> void:
	if _create_named_workbench(workbench_name_edit.text, new_workbench_blank, new_workbench_duplicate):
		_hide_new_workbench_dialog()


func _create_named_workbench(raw_name: String, blank: bool = false, duplicate_current: bool = false) -> bool:
	if _seal_navigation_busy(): return false
	if duplicate_current and _editor_locked(): return false
	if hint_mode or current_level_id.is_empty() or workbench_seed_snapshot.is_empty():
		return false
	var saved: bool = _save_active_workbench()
	if duplicate_current and not saved:
		status_label.text = _t(&"save.failure.title")
		status_label.add_theme_color_override("font_color", BAD)
		return false
	var seed: Dictionary = _capture_workbench_snapshot() if duplicate_current else (_fixed_terminal_snapshot(workbench_seed_snapshot) if blank else workbench_seed_snapshot)
	var normalized_name: String = CircuitWorkbenchStoreType.normalized_name(raw_name)
	var error: StringName = workbench_store.create_workbench(
		active_workbench_namespace,
		current_level_id,
		normalized_name,
		seed
	)
	if not error.is_empty():
		status_label.text = _workbench_name_error_text(error)
		status_label.add_theme_color_override("font_color", BAD)
		if workbench_name_dialog != null:
			workbench_name_dialog.show()
			workbench_name_edit.grab_focus()
		return false
	active_workbench_name = normalized_name
	_reload_current_campaign_level()
	return true


func _switch_workbench(workbench_name: String) -> bool:
	if _seal_navigation_busy(): return false
	if hint_mode or workbench_name.is_empty() or workbench_name == active_workbench_name:
		return false
	_save_active_workbench()
	if not workbench_store.switch_workbench(
		active_workbench_namespace, current_level_id, workbench_name
	):
		status_label.text = _t(&"hardware.workbench.switch_failed")
		status_label.add_theme_color_override("font_color", BAD)
		return false
	active_workbench_name = workbench_name
	_reload_current_campaign_level()
	return true


func _reload_current_campaign_level() -> void:
	var level_id: StringName = current_level_id
	if level_id.is_empty():
		return
	_start_campaign_level(level_id, false)
	status_label.text = _t(&"hardware.workbench.loaded", [active_workbench_name])
	status_label.add_theme_color_override("font_color", GOOD)


func _workbench_name_error_text(error: StringName) -> String:
	match error:
		&"empty": return _t(&"hardware.workbench.error.empty")
		&"too_long": return _t(&"hardware.workbench.error.too_long", [CircuitWorkbenchStoreType.MAX_NAME_LENGTH])
		&"invalid_character": return _t(&"hardware.workbench.error.invalid_character")
		&"duplicate": return _t(&"hardware.workbench.error.duplicate")
	return _t(&"hardware.workbench.error.generic")


func _current_workbench_namespace() -> StringName:
	return &"test" if GameMode.is_test_mode() else &"game"


func _prepare_level_workbench(answer_wires: Array, seed_with_answer: bool = false) -> void:
	workbench_answer_wires = _normalized_wire_list(answer_wires)
	workbench_seed_snapshot = _snapshot_from_inventory(
		workbench_answer_wires if seed_with_answer else []
	)
	workbench_reference_snapshot = workbench_seed_snapshot.duplicate(true)
	if bool(current_level_definition.get("blank_start", false)):
		workbench_seed_snapshot = _fixed_terminal_snapshot(workbench_seed_snapshot)
	active_workbench_namespace = _current_workbench_namespace()
	workbench_store.ensure_default(
		active_workbench_namespace, current_level_id, workbench_seed_snapshot
	)
	active_workbench_name = workbench_store.active_name(
		active_workbench_namespace, current_level_id
	)
	var snapshot: Dictionary = workbench_store.active_snapshot(
		active_workbench_namespace, current_level_id
	)
	_apply_workbench_snapshot(snapshot if not snapshot.is_empty() else workbench_seed_snapshot)


func _snapshot_from_inventory(wires: Array = []) -> Dictionary:
	var components: Array[Dictionary] = []
	var layout: Dictionary = {}
	var ids: Array[StringName] = []
	for component_id: StringName in component_catalog:
		ids.append(component_id)
	ids.sort_custom(func(left: StringName, right: StringName) -> bool: return String(left) < String(right))
	for component_id: StringName in ids:
		components.append((component_catalog[component_id] as LogicComponent).to_dictionary())
		var position: Vector2 = layout_positions.get(component_id, Vector2.ZERO)
		layout[String(component_id)] = {"x": position.x, "y": position.y}
	return {
		"schema_version": 1,
		"components": components,
		"layout": layout,
		"wires": _normalized_wire_list(wires),
	}


func _capture_workbench_snapshot() -> Dictionary:
	var snapshot: Dictionary = _snapshot_from_inventory([])
	var layout: Dictionary = snapshot["layout"]
	for component_id: StringName in component_nodes:
		var node: GraphNode = component_nodes.get(component_id)
		if node != null:
			layout[String(component_id)] = {
				"x": node.position_offset.x,
				"y": node.position_offset.y,
			}
	var visible_wires: Array = graph.get_connection_list() if graph != null else []
	snapshot["wires"] = _normalized_wire_list(visible_wires)
	return snapshot


func _apply_workbench_snapshot(snapshot: Dictionary) -> void:
	var seed_components: Dictionary[StringName, LogicComponent] = {}
	var seed_layout: Dictionary = workbench_seed_snapshot.get("layout", {})
	for data_variant: Variant in workbench_seed_snapshot.get("components", []):
		if not data_variant is Dictionary:
			continue
		var seed_component: LogicComponent = LogicComponentType.from_dictionary(data_variant)
		if seed_component != null:
			seed_components[seed_component.id] = seed_component
	var saved_layout: Dictionary = snapshot.get("layout", {})
	current_circuit = LogicCircuitType.new()
	component_catalog.clear()
	layout_positions.clear()
	var restored_ids: Dictionary[StringName, bool] = {}
	for data_variant: Variant in snapshot.get("components", []):
		if not data_variant is Dictionary:
			continue
		var component: LogicComponent = LogicComponentType.from_dictionary(data_variant)
		if component == null or restored_ids.has(component.id):
			continue
		if component.fixed_terminal:
			var fixed_seed: LogicComponent = seed_components.get(component.id)
			if fixed_seed == null or not fixed_seed.fixed_terminal:
				continue
			component = fixed_seed.duplicate_component()
		elif seed_components.has(component.id) and (seed_components[component.id] as LogicComponent).fixed_terminal:
			continue
		_add_catalog_component(component)
		restored_ids[component.id] = true
		layout_positions[component.id] = _snapshot_position(
			saved_layout.get(String(component.id), seed_layout.get(String(component.id), {}))
		)
	var seed_ids: Array[StringName] = []
	if not hint_mode:
		for component_id: StringName in seed_components:
			if (seed_components[component_id] as LogicComponent).fixed_terminal and not restored_ids.has(component_id):
				seed_ids.append(component_id)
	seed_ids.sort()
	for component_id: StringName in seed_ids:
		var component: LogicComponent = seed_components[component_id].duplicate_component()
		_add_catalog_component(component)
		layout_positions[component_id] = _snapshot_position(seed_layout.get(String(component_id), {}))
	pending_workbench_wires = _normalized_wire_list(snapshot.get("wires", []))


func _snapshot_position(value: Variant) -> Vector2:
	if value is Dictionary:
		var data := value as Dictionary
		return Vector2(float(data.get("x", 0.0)), float(data.get("y", 0.0)))
	if value is Vector2:
		return value
	return Vector2.ZERO


func _normalized_wire_list(source: Array) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for wire_variant: Variant in source:
		if not wire_variant is Dictionary:
			continue
		var wire := wire_variant as Dictionary
		var from_id := StringName(wire.get(
			"from", wire.get("from_node", wire.get("from_component", &""))
		))
		var to_id := StringName(wire.get(
			"to", wire.get("to_node", wire.get("to_component", &""))
		))
		if from_id.is_empty() or to_id.is_empty():
			continue
		var from_port: int = int(wire.get("from_port", 0))
		var to_port: int = int(wire.get("to_port", 0))
		var color_index: int = WirePaletteType.normalized_index(wire.get(
			"color_index",
			graph.get_connection_color_index(from_id, from_port, to_id, to_port)
				if graph != null and graph.is_node_connected(from_id, from_port, to_id, to_port)
				else WirePaletteType.DEFAULT_INDEX
		))
		result.append({
			"from": String(from_id),
			"from_port": from_port,
			"to": String(to_id),
			"to_port": to_port,
			"color_index": color_index,
		})
	result.sort_custom(func(left: Dictionary, right: Dictionary) -> bool:
		return _workbench_wire_id(left) < _workbench_wire_id(right)
	)
	return result


func _workbench_wire_id(wire: Dictionary) -> String:
	return "%s:%d>%s:%d" % [
		wire.get("from", wire.get("from_node", "")), int(wire.get("from_port", 0)),
		wire.get("to", wire.get("to_node", "")), int(wire.get("to_port", 0)),
	]


func _load_pending_workbench_wires() -> int:
	var rejected: int = 0
	for wire: Dictionary in pending_workbench_wires:
		if not _add_visible_wire(_wire_data(
			StringName(wire.get("from", "")), int(wire.get("from_port", 0)),
			StringName(wire.get("to", "")), int(wire.get("to_port", 0)),
			int(wire.get("color_index", WirePaletteType.DEFAULT_INDEX))
		)):
			rejected += 1
	pending_workbench_wires.clear()
	wire_history.clear()
	redo_history.clear()
	return rejected


func _queue_workbench_save() -> void:
	if workbench_save_queued or hint_mode:
		return
	workbench_save_queued = true
	call_deferred("_flush_queued_workbench_save")


func _flush_queued_workbench_save() -> void:
	workbench_save_queued = false
	_save_active_workbench()


func _save_active_workbench() -> bool:
	if (
		workbench_store == null
		or hint_mode
		or active_workbench_name.is_empty()
		or current_level_id.is_empty()
		or current_phase not in [&"tutorial", &"half_adder", &"prologue"]
		or graph == null
	):
		return false
	var success: bool = workbench_store.save_workbench(
		active_workbench_namespace,
		current_level_id,
		active_workbench_name,
		_capture_workbench_snapshot()
	)
	workbench_save_pending = not success
	if not GameMode.is_test_mode():
		GlobalSave.workbench_write_error = "" if success else workbench_store.last_error
		if not success: GlobalSave.save_game()
	return success


func can_leave_workbench() -> bool:
	if _seal_navigation_busy(): return false
	if workbench_store == null: return true
	if not hint_mode and not active_workbench_name.is_empty() and not current_level_id.is_empty() \
		and current_phase in [&"tutorial", &"half_adder", &"prologue"] and graph != null:
		_save_active_workbench()
	elif workbench_save_pending:
		# Hint and encapsulation display a different graph. Retry only the
		# original player snapshots already retained in the same Store.
		workbench_save_pending = not workbench_store.flush()
		if not GameMode.is_test_mode():
			GlobalSave.workbench_write_error = workbench_store.last_error if workbench_save_pending else ""
	if not workbench_save_pending: return true
	status_label.text = _t(&"save.failure.title")
	status_label.add_theme_color_override("font_color", BAD)
	GlobalSave.report_workbench_departure_failure(workbench_store.last_error)
	return false


func _tutorial_reference_wires() -> Array[Dictionary]:
	return [
		_wire_data(&"A_IN", 0, &"NOT_1", 0),
		_wire_data(&"NOT_1", 0, &"LAMP", 0),
	]


func _half_adder_reference_wires() -> Array[Dictionary]:
	return [
		_wire_data(&"AND_1", 0, &"OR_1", 0),
		_wire_data(&"AND_1_COPY_002", 0, &"CARRY_OUT", 0),
		_wire_data(&"AND_2", 0, &"OR_1", 1),
		_wire_data(&"A_IN", 0, &"AND_1", 0),
		_wire_data(&"A_IN", 0, &"AND_1_COPY_002", 0),
		_wire_data(&"A_IN", 0, &"NOT_1_COPY_001", 0),
		_wire_data(&"B_IN", 0, &"AND_1_COPY_002", 1),
		_wire_data(&"B_IN", 0, &"AND_2", 1),
		_wire_data(&"B_IN", 0, &"NOT_1", 0),
		_wire_data(&"NOT_1", 0, &"AND_1", 1),
		_wire_data(&"NOT_1_COPY_001", 0, &"AND_2", 0),
		_wire_data(&"OR_1", 0, &"SUM_OUT", 0),
	]


func _hint_partial_wires() -> Array[Dictionary]:
	match current_level_id:
		&"tutorial":
			return _normalized_wire_list([_tutorial_reference_wires()[0]])
		&"half_adder":
			return _normalized_wire_list([
				_wire_data(&"A_IN", 0, &"AND_1_COPY_002", 0),
				_wire_data(&"B_IN", 0, &"AND_1_COPY_002", 1),
				_wire_data(&"AND_1_COPY_002", 0, &"CARRY_OUT", 0),
			])
	var authored: Array[Dictionary] = _normalized_wire_list(
		current_level_definition.get("hint_partial_wires", [])
	)
	return authored


func _hint_stage_two_context_ids() -> Array[StringName]:
	if current_level_id == &"tutorial":
		return [&"LAMP"]
	var result: Array[StringName] = []
	for component_id: Variant in current_level_definition.get("hint_context_components", []):
		result.append(StringName(component_id))
	return result


func _refresh_hint_controls() -> void:
	if hint_button == null or hint_exit_button == null:
		return
	var in_player_level: bool = (
		not hint_mode
		and current_phase in [&"tutorial", &"half_adder", &"prologue"]
		and not current_level_id.is_empty()
	)
	hint_button.visible = in_player_level or hint_mode
	if not in_player_level and yi_help_card != null and yi_help_card.visible:
		yi_help_card.close()
	mission_summary_button.visible = in_player_level
	var summary_key := StringName("hardware.goal.%s" % String(current_level_id))
	var summary: String = _t(summary_key)
	if summary == String(summary_key):
		summary = _level_display_name(current_level_id)
	mission_summary_button.text = _t(&"hardware.goal.open", [summary])
	mission_summary_button.tooltip_text = mission_summary_button.text
	_update_tutorial_goal()
	hint_exit_button.visible = hint_mode
	phase_label.visible = not hint_mode
	var on_campaign_map: bool = current_phase == &"campaign"
	if editor_toolbar != null:
		editor_toolbar.visible = not on_campaign_map
	if trace_caption_label != null:
		trace_caption_label.visible = not on_campaign_map
	if diagnostics_label != null:
		diagnostics_label.visible = not on_campaign_map
	for button: Button in editor_toolbar_buttons:
		button.disabled = hint_mode
	if pause_button != null:
		pause_button.disabled = hint_mode
	if trace_step_button != null:
		trace_step_button.disabled = hint_mode
	if finish_official_button != null:
		finish_official_button.disabled = hint_mode or not official_sequence_active or official_finish_requested
		finish_official_button.visible = official_sequence_active and not hint_mode
	if clock_period_control != null:
		clock_period_control.editable = not hint_mode
	for window_id: StringName in desktop_window_buttons:
		var window_button: Button = desktop_window_buttons[window_id]
		window_button.visible = (
			window_id == &"task" if on_campaign_map
			else not hint_mode or window_id == &"task"
		)
	if hint_mode:
		hint_button.text = _t(&"hardware.hint.next", [hint_level, 3])
		hint_button.tooltip_text = _t(&"hardware.hint.next.tooltip")
		hint_button.disabled = hint_level >= 3
	else:
		hint_button.text = _t(&"hardware.hint.button")
		hint_button.tooltip_text = _t(&"hardware.hint.button.tooltip")
		hint_button.disabled = not in_player_level


func _on_hint_button_pressed() -> void:
	if hint_button == null or not hint_button.is_visible_in_tree() or hint_button.disabled:
		return
	if is_instance_valid(get_node("/root/WindowMode").settings_layer) \
			or (workbench_name_dialog != null and workbench_name_dialog.visible) \
			or (terminology_handbook != null and terminology_handbook.is_open()) \
			or (level_completion_overlay != null and level_completion_overlay.visible) \
			or _seal_navigation_busy():
		return
	if hint_mode:
		if hint_level < 3:
			_request_next_hint()
		return
	_open_yi_help()


## Asking for help first opens Yi's small, non-modal card with the level's
## first-tier direction. "More" enters the existing read-only hint canvas,
## which keeps its own tiers and confirmations; the player's board is untouched.
func _open_yi_help() -> void:
	if hint_button == null or not hint_button.visible or hint_button.disabled: return
	if yi_help_card == null:
		yi_help_card = preload("res://src/ui/yi_help_card.gd").new()
		yi_help_card.english = Localization.current_locale() == "en"
		yi_help_card.option_selected.connect(_on_yi_help_option)
	# Help replaces the current explanation: a reading layer closes first.
	if mission_briefing_active:
		_finish_mission_briefing()
		if tutorial_coach != null and tutorial_coach.visible: _close_desktop_window(&"task")
		else: _set_mission_compact(true)
	_mount_yi_help()
	if guide_highlight != null: guide_highlight.clear()
	yi_help_card.present(_t(_hint_text_key(current_level_id, 1)), [
		{"id": "more", "zh": "打开分层提示", "en": "Open layered hints"},
		{"id": "self", "zh": "我自己试试", "en": "I'll try myself"},
	])


## With the level guide showing, help takes its instruction's place in the
## strip; otherwise the card sits at the canvas' top-right edge.
func _mount_yi_help() -> void:
	if tutorial_coach != null and tutorial_coach.visible:
		tutorial_coach.host_help(yi_help_card)
		return
	if yi_help_card.get_parent() != graph_stack:
		if yi_help_card.get_parent() != null: yi_help_card.get_parent().remove_child(yi_help_card)
		graph_stack.add_child(yi_help_card)
	yi_help_card.set_embedded(false)
	yi_help_card.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	yi_help_card.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	yi_help_card.offset_right = -16.0; yi_help_card.offset_top = 14.0
	graph_stack.move_child(yi_help_card, -1)


func _on_yi_help_option(id: StringName) -> void:
	if id == &"more":
		yi_help_card.close()
		_enter_hint_workbench()
	elif id == &"self":
		yi_help_card.say_and_close(_t(&"hardware.yi_help.self"))


func _enter_hint_workbench() -> void:
	if _seal_navigation_busy(): return
	if official_sequence_active \
		or current_level_id.is_empty() \
		or current_phase not in [&"tutorial", &"half_adder", &"prologue"]:
		return
	_finish_mission_briefing()
	_save_active_workbench()
	hint_player_view = _capture_player_view()
	hint_return_level_id = current_level_id
	hint_mode = true
	PlaytestData.record_hint_action(&"hardware_foundations",current_level_id,1,&"request")
	_show_hint_level(viewed_hint_levels.get(_hint_view_key(), 1))


func _hint_view_key() -> String:
	return "%s/%s" % [_current_workbench_namespace(), hint_return_level_id]


func _create_hint_confirmation() -> void:
	hint_confirmation = Control.new()
	hint_confirmation.name = "HintConfirmation"
	hint_confirmation.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hint_confirmation.mouse_filter = Control.MOUSE_FILTER_STOP
	hint_confirmation.z_index = 1500
	add_child(hint_confirmation)
	var backdrop := ColorRect.new()
	backdrop.color = Color("050a12", 0.88)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	hint_confirmation.add_child(backdrop)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_confirmation.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(650, 280)
	panel.add_theme_stylebox_override("panel", _stylebox(Color("1a252e"), 14, 2, WARNING))
	center.add_child(panel)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 24)
	panel.add_child(content)
	hint_confirmation_text = Label.new()
	hint_confirmation_text.name = "HintSpoilerWarning"
	hint_confirmation_text.custom_minimum_size = Vector2(580, 150)
	hint_confirmation_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint_confirmation_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint_confirmation_text.add_theme_font_size_override("font_size", UiTypographyType.BODY_SIZE)
	content.add_child(hint_confirmation_text)
	var actions := HBoxContainer.new()
	content.add_child(actions)
	hint_cancel_button = Button.new()
	hint_cancel_button.name = "HintCancel"
	hint_cancel_button.text = _t(&"hardware.hint.cancel")
	hint_cancel_button.custom_minimum_size = Vector2(260, UiTypographyType.CONTROL_HEIGHT)
	hint_cancel_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint_cancel_button.pressed.connect(_cancel_hint_confirmation)
	actions.add_child(hint_cancel_button)
	hint_confirm_button = Button.new()
	hint_confirm_button.name = "HintConfirm"
	hint_confirm_button.custom_minimum_size = Vector2(260, UiTypographyType.CONTROL_HEIGHT)
	hint_confirm_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint_confirm_button.pressed.connect(_confirm_next_hint)
	actions.add_child(hint_confirm_button)
	hint_confirmation.hide()
	preload("res://src/ui/guide_stage.gd").mark_blocker(hint_confirmation)


func _request_next_hint() -> void:
	if not hint_mode or hint_level >= 3 or pending_hint_level > 0:
		return
	pending_hint_level = hint_level + 1
	PlaytestData.record_hint_action(&"hardware_foundations",hint_return_level_id,pending_hint_level,&"request")
	hint_confirmation_text.text = _t(StringName("hardware.hint.confirm.%d" % pending_hint_level))
	hint_confirm_button.text = _t(StringName("hardware.hint.confirm_button.%d" % pending_hint_level))
	hint_confirmation.show()
	hint_cancel_button.grab_focus()


func _cancel_hint_confirmation(record_cancel: bool = true) -> void:
	if record_cancel and pending_hint_level > 0: PlaytestData.record_hint_action(&"hardware_foundations",hint_return_level_id,pending_hint_level,&"cancel")
	pending_hint_level = 0
	hint_confirmation.hide()
	if hint_mode:
		hint_button.grab_focus()


func _confirm_next_hint() -> void:
	if not hint_mode or pending_hint_level != hint_level + 1:
		return
	var revealed_level: int = pending_hint_level
	PlaytestData.record_hint_action(&"hardware_foundations",hint_return_level_id,revealed_level,&"confirm")
	_cancel_hint_confirmation(false)
	_show_hint_level(revealed_level)


func _show_hint_level(level: int) -> void:
	if not hint_mode or hint_return_level_id.is_empty():
		return
	_stop_playback()
	hint_level = clampi(level, 1, 3)
	viewed_hint_levels[_hint_view_key()] = hint_level
	PlaytestData.record_hint(&"hardware_foundations", current_level_id, hint_level)
	current_phase = &"hint"
	current_level_id = hint_return_level_id
	phase_label.text = _t(&"hardware.hint.phase", [hint_level, 3])
	var hint_snapshot: Dictionary = _build_hint_snapshot(hint_level)
	_apply_workbench_snapshot(hint_snapshot)
	_create_graph()
	_build_component_nodes()
	_load_pending_workbench_wires()
	graph.branch_edit_enabled = false
	graph.zoom = _hint_graph_zoom()
	_rebuild_component_menu()
	_build_hint_side()
	status_label.text = _t(&"hardware.hint.status", [hint_level, 3])
	status_label.add_theme_color_override("font_color", PURPLE)
	trace_caption_label.text = _t(&"hardware.hint.read_only")
	diagnostics_label.text = _t(&"hardware.hint.no_progress")
	_refresh_workbench_menu()
	_refresh_hint_controls()
	_layout_desktop_windows()
	# Entering a hint is an explicit request to read it. Do not inherit the compact
	# player Mission, whose short viewport can hide the entire explanation.
	mission_compact = false
	var hint_window: FloatingInstrumentPanel = desktop_windows[&"task"]
	hint_window.set_custom_minimized_state(false)
	hint_window.custom_minimum_size.y = 190.0
	hint_window.size = Vector2(clampf(graph_stack.size.x*0.30,390.0,500.0),clampf(graph_stack.size.y*0.68,320.0,480.0))
	hint_window.position = Vector2(16,16)
	hint_window.fit_to_parent(10.0)
	_schedule_live_refresh()
	call_deferred("_restore_graph_view_after_layout")


func _build_hint_snapshot(level: int) -> Dictionary:
	var selected_wires: Array[Dictionary] = []
	if level == 2:
		selected_wires = _hint_partial_wires()
	elif level >= 3:
		selected_wires = workbench_answer_wires.duplicate(true)
	var included_ids: Dictionary[String, bool] = {}
	for wire: Dictionary in selected_wires:
		included_ids[String(wire.get("from", ""))] = true
		included_ids[String(wire.get("to", ""))] = true
	if level == 2:
		for component_id: StringName in _hint_stage_two_context_ids():
			included_ids[String(component_id)] = true
	var components: Array[Dictionary] = []
	var layout: Dictionary = {}
	var seed_layout: Dictionary = workbench_reference_snapshot.get("layout", {})
	for data_variant: Variant in workbench_reference_snapshot.get("components", []):
		if not data_variant is Dictionary:
			continue
		var data := data_variant as Dictionary
		var component_id: String = String(data.get("id", ""))
		var include_component: bool = level >= 3
		if level == 1:
			include_component = bool(data.get("fixed_terminal", false))
		elif level == 2:
			include_component = included_ids.has(component_id)
		if not include_component:
			continue
		components.append(data.duplicate(true))
		if seed_layout.has(component_id):
			layout[component_id] = (seed_layout[component_id] as Dictionary).duplicate(true)
	return {
		"schema_version": 1,
		"components": components,
		"layout": layout,
		"wires": selected_wires,
	}


func _build_hint_side() -> void:
	_clear_container(task_box)
	_clear_test_bench()
	task_box.add_child(_side_heading(
		_t(&"hardware.hint.title", [hint_level, 3]),
		_level_display_name(current_level_id)
	))
	var explanation := Label.new()
	explanation.name = "HintExplanation"
	explanation.text = _t(_hint_text_key(current_level_id, hint_level))
	explanation.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	explanation.add_theme_font_size_override("font_size", 17)
	explanation.add_theme_color_override("font_color", TEXT)
	task_box.add_child(explanation)
	var scope := Label.new()
	scope.text = _t(StringName("hardware.hint.scope.%d" % hint_level))
	scope.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	scope.add_theme_color_override("font_color", ACCENT if hint_level < 3 else GOOD)
	task_box.add_child(scope)
	if hint_level < 3:
		var next_button := Button.new()
		next_button.name = "HintRequestNext"
		next_button.text = _t(&"hardware.hint.reveal_next", [hint_level + 1])
		next_button.pressed.connect(_request_next_hint)
		task_box.add_child(next_button)
	var return_button := Button.new()
	return_button.text = _t(&"hardware.hint.return")
	return_button.pressed.connect(_exit_hint_workbench)
	task_box.add_child(return_button)


func _hint_text_key(level_id: StringName, level: int) -> StringName:
	match level_id:
		&"tutorial":
			return [&"hardware.hint.tutorial.1", &"hardware.hint.tutorial.2", &"hardware.hint.tutorial.3"][level - 1]
		&"half_adder":
			return [&"hardware.hint.half_adder.1", &"hardware.hint.half_adder.2", &"hardware.hint.half_adder.3"][level - 1]
		&"full_adder":
			return [&"hardware.hint.full_adder.1", &"hardware.hint.full_adder.2", &"hardware.hint.full_adder.3"][level - 1]
		&"alu":
			return [&"hardware.hint.alu.1", &"hardware.hint.alu.2", &"hardware.hint.alu.3"][level - 1]
		&"latch":
			return [&"hardware.hint.latch.1", &"hardware.hint.latch.2", &"hardware.hint.latch.3"][level - 1]
		&"register":
			return [&"hardware.hint.register.1", &"hardware.hint.register.2", &"hardware.hint.register.3"][level - 1]
		&"ram":
			return [&"hardware.hint.ram.1", &"hardware.hint.ram.2", &"hardware.hint.ram.3"][level - 1]
		&"cpu":
			return [&"hardware.hint.cpu.1", &"hardware.hint.cpu.2", &"hardware.hint.cpu.3"][level - 1]
		&"load_store":
			return [&"hardware.hint.load_store.1", &"hardware.hint.load_store.2", &"hardware.hint.load_store.3"][level - 1]
	if level_id in [&"selector", &"delay", &"selector4", &"parity", &"alarm"]:
		return StringName("exploration.%s.hint.%d" % [level_id, level])
	return &"hardware.hint.generic"


func _hint_graph_zoom() -> float:
	if current_level_id == &"half_adder":
		return 0.88
	if current_level_id == &"tutorial":
		return 1.0
	return float(current_level_definition.get("initial_zoom", 1.0))


func _exit_hint_workbench() -> void:
	if not hint_mode or hint_return_level_id.is_empty():
		return
	var return_level: StringName = hint_return_level_id
	var return_had_run: bool = bool(hint_player_view.get("explicit_run", false))
	_cancel_hint_confirmation()
	hint_mode = false
	hint_level = 0
	hint_return_level_id = &""
	pending_hint_player_view = hint_player_view
	hint_player_view = {}
	_start_campaign_level(return_level, false)
	board_has_explicit_run = return_had_run
	status_label.text = _t(&"hardware.hint.returned", [active_workbench_name])
	status_label.add_theme_color_override("font_color", GOOD)


func _capture_player_view() -> Dictionary:
	var windows: Array[Dictionary] = []
	for id: StringName in desktop_windows:
		var window: FloatingInstrumentPanel = desktop_windows[id]
		windows.append({"id":id,"order":window.get_index(),"state":window.capture_view_state()})
	windows.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return a.order<b.order)
	return {"level":current_level_id,"windows":windows,"compact":mission_compact,
		"expanded":mission_expanded_rect,"zoom":graph.zoom,"scroll":graph.scroll_offset,
		"explicit_run":board_has_explicit_run}


func _restore_player_view(view: Dictionary) -> void:
	_set_mission_compact(bool(view.compact))
	mission_expanded_rect = view.expanded
	for row: Dictionary in view.windows:
		var window: FloatingInstrumentPanel = desktop_windows[row.id]
		window.restore_view_state(row.state)
		if window.visible: _focus_desktop_window(row.id)
		var button: Button = desktop_window_buttons.get(row.id)
		if button != null: button.set_pressed_no_signal(window.visible)
	graph.zoom = float(view.zoom)
	graph.scroll_offset = view.scroll
	_focus_graph_for_keyboard()


func _show_tutorial(show_briefing: bool = true) -> void:
	_reset_mission_briefing()
	_dismiss_level_completion()
	_cancel_official_sequence()
	_stop_playback()
	current_phase = &"tutorial"
	current_level_id = &"tutorial"
	terminology_handbook.set_lesson("hardware",String(current_level_id))
	PlaytestData.level_started(&"hardware_foundations", current_level_id)
	current_level_definition.clear()
	phase_label.text = _journey_header(&"tutorial", _t(&"hardware.phase.tutorial"))
	official_passed = false
	passing_topology_signature = ""
	_build_tutorial_circuit()
	_prepare_level_workbench(_tutorial_reference_wires())
	_create_graph()
	_build_component_nodes()
	_load_pending_workbench_wires()
	_build_tutorial_side()
	status_label.text = _t(&"hardware.tutorial.status")
	trace_caption_label.text = _t(&"hardware.tutorial.trace_hint")
	diagnostics_label.text = _t(&"hardware.tutorial.zero_delay")
	_update_tutorial_checklist()
	_refresh_workbench_menu()
	_refresh_hint_controls()
	_schedule_live_refresh()
	call_deferred("_restore_graph_view_after_layout")
	_ensure_tutorial_coach()
	if show_briefing and not _tutorial_focus():
		_begin_mission_briefing()


func _start_challenge(show_briefing: bool = true) -> void:
	if not _is_level_unlocked(&"half_adder"):
		status_label.text = _t(&"hardware.prologue.map.locked")
		status_label.add_theme_color_override("font_color", BAD)
		return
	_reset_mission_briefing()
	_dismiss_level_completion()
	_cancel_official_sequence()
	_stop_playback()
	current_phase = &"half_adder"
	current_level_id = &"half_adder"
	terminology_handbook.set_lesson("hardware",String(current_level_id))
	PlaytestData.level_started(&"hardware_foundations", current_level_id)
	current_level_definition.clear()
	phase_label.text = _journey_header(&"half_adder", _t(&"hardware.phase.half_adder"))
	official_passed = false
	passing_topology_signature = ""
	official_report = {}
	_build_half_adder_circuit()
	_prepare_level_workbench(_half_adder_reference_wires())
	_create_graph()
	_build_component_nodes()
	_load_pending_workbench_wires()
	graph.zoom = 0.88
	_build_half_adder_side()
	status_label.text = _t(&"hardware.challenge.status")
	trace_caption_label.text = _t(&"hardware.challenge.trace_note")
	diagnostics_label.text = _t(&"hardware.challenge.diagnostics")
	_refresh_workbench_menu()
	_refresh_hint_controls()
	_schedule_live_refresh()
	call_deferred("_restore_graph_view_after_layout")
	if show_briefing:
		_begin_mission_briefing()


func _build_tutorial_circuit() -> void:
	current_circuit = LogicCircuitType.new()
	component_catalog.clear()
	level_palette_templates = [
		LogicComponentType.new(&"PALETTE_AND", LogicComponentType.KIND_AND, "AND"),
		LogicComponentType.new(&"PALETTE_OR", LogicComponentType.KIND_OR, "OR"),
		LogicComponentType.new(&"PALETTE_NOT", LogicComponentType.KIND_NOT, "NOT"),
	]
	junction_counter = 0
	layout_positions = {
		&"A_IN": Vector2(510, 170),
		&"NOT_1": Vector2(760, 170), &"LAMP": Vector2(1110, 170),
	}
	for component: LogicComponent in [
		LogicComponentType.new(&"A_IN", &"input", "TEST INPUT A", &"A", true),
		LogicComponentType.new(&"NOT_1", &"not", "NOT"),
		LogicComponentType.new(&"LAMP", &"lamp", "OUTPUT LAMP", &"LAMP", true),
	]:
		_add_catalog_component(component)


func _build_half_adder_circuit() -> void:
	current_circuit = LogicCircuitType.new()
	component_catalog.clear()
	level_palette_templates = [
		LogicComponentType.new(&"PALETTE_AND", LogicComponentType.KIND_AND, "AND"),
		LogicComponentType.new(&"PALETTE_OR", LogicComponentType.KIND_OR, "OR"),
		LogicComponentType.new(&"PALETTE_NOT", LogicComponentType.KIND_NOT, "NOT"),
	]
	junction_counter = 0
	layout_positions = {
		&"A_IN": Vector2(535, 110), &"B_IN": Vector2(535, 425),
		&"AND_1": Vector2(920, 60), &"NOT_1": Vector2(780, 140),
		&"NOT_1_COPY_001": Vector2(780, 320), &"AND_2": Vector2(920, 340),
		&"AND_1_COPY_002": Vector2(960, 480), &"OR_1": Vector2(1120, 220),
		&"SUM_OUT": Vector2(1310, 230), &"CARRY_OUT": Vector2(1320, 480),
	}
	for component: LogicComponent in [
		LogicComponentType.new(&"A_IN", &"input", "TEST BENCH A", &"A", true),
		LogicComponentType.new(&"B_IN", &"input", "TEST BENCH B", &"B", true),
		LogicComponentType.new(&"AND_1", &"and", "AND · 1"),
		LogicComponentType.new(&"AND_2", &"and", "AND · 2"),
		LogicComponentType.new(&"AND_1_COPY_002", &"and", "AND · CARRY"),
		LogicComponentType.new(&"OR_1", &"or", "OR · 1"),
		LogicComponentType.new(&"NOT_1", &"not", "NOT · 1"),
		LogicComponentType.new(&"NOT_1_COPY_001", &"not", "NOT · 2"),
		LogicComponentType.new(&"SUM_OUT", &"output", "PROBE SUM", &"SUM", true),
		LogicComponentType.new(&"CARRY_OUT", &"output", "PROBE CARRY", &"CARRY", true),
	]:
		_add_catalog_component(component)


func _add_catalog_component(component: LogicComponent) -> void:
	component_catalog[component.id] = component
	current_circuit.add_component(component.duplicate_component())


func _create_graph() -> void:
	board_has_explicit_run = false
	_stop_playback()
	_cancel_component_placement(false)
	_capture_component_menu_templates()
	active_erase_action.clear()
	live_refresh_queued = false
	live_state = null
	live_state_key = ""
	if campaign_map_view != null and is_instance_valid(campaign_map_view):
		campaign_map_view.hide()
		graph_stack.remove_child(campaign_map_view)
		campaign_map_view.queue_free()
		campaign_map_view = null
	if graph != null:
		graph_stack.remove_child(graph)
		graph.free()
	if trace_overlay != null:
		graph_stack.remove_child(trace_overlay)
		trace_overlay.free()
	graph = CircuitGraphEditType.new()
	graph.name = "CircuitGraph"
	graph.focus_mode = Control.FOCUS_ALL
	graph.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	graph.grid_pattern = GraphEdit.GRID_PATTERN_DOTS
	graph.snapping_enabled = true
	graph.snapping_distance = 20
	graph.minimap_enabled = false
	graph.show_arrange_button = false
	graph.show_grid_buttons = false
	graph.show_minimap_button = false
	graph.show_zoom_buttons = true
	graph.show_zoom_label = false
	graph.show_menu = false
	graph.right_disconnects = false
	graph.connection_lines_antialiased = true
	# CircuitGraphEdit draws one player-colored cable on the exact native curve.
	# Keep native GraphEdit topology/dragging while hiding its value-gradient line.
	graph.connection_lines_thickness = 0.0
	graph.connection_lines_curvature = 0.48
	graph.set_draft_color_index(active_wire_color_index)
	graph.add_valid_connection_type(PORT_TYPE, PORT_TYPE)
	graph.connection_validator = Callable(self, "_is_connection_compatible")
	graph.connection_hover_validator = Callable(self, "_is_hover_connection_valid")
	graph.connection_width_provider = Callable(self, "_component_port_width")
	graph.connection_net_provider = Callable(self, "_connected_wire_net")
	graph.connection_description = Callable(self, "_wire_description")
	graph.connection_attempt_rejected.connect(func() -> void: PlaytestData.record_action(&"hardware_foundations",current_level_id,&"connection_rejected"))
	graph.connection_rejection_diagnostic_requested.connect(_show_rejected_connection_diagnostic)
	graph.connection_request.connect(_on_connection_request)
	graph.disconnection_request.connect(_on_disconnection_request)
	graph.connection_to_empty.connect(_on_connection_to_empty)
	graph.connection_from_empty.connect(_on_connection_from_empty)
	graph.connection_drag_started.connect(_on_connection_drag_started)
	graph.connection_drag_ended.connect(_on_connection_drag_ended)
	graph.branch_connection_requested.connect(_on_branch_connection_requested)
	graph.branch_waypoint_requested.connect(_on_branch_waypoint_requested)
	graph.branch_drag_state_changed.connect(_on_branch_drag_state_changed)
	graph.erase_stroke_started.connect(_on_erase_stroke_started)
	graph.erase_component_requested.connect(_on_erase_component_requested)
	graph.erase_wire_requested.connect(_on_erase_wire_requested)
	graph.erase_stroke_finished.connect(_on_erase_stroke_finished)
	graph.connection_endpoint_move_requested.connect(_on_connection_endpoint_move_requested)
	graph.connection_endpoint_move_to_empty_requested.connect(_on_connection_endpoint_move_to_empty_requested)
	graph.connection_endpoint_move_to_wire_requested.connect(_on_connection_endpoint_move_to_wire_requested)
	graph.connection_endpoint_move_state_changed.connect(_on_connection_endpoint_move_state_changed)
	graph.selection_rectangle_applied.connect(_on_selection_rectangle_applied)
	graph.empty_canvas_pressed.connect(_on_empty_canvas_pressed)
	graph.component_drop_requested.connect(_on_component_drop_requested)
	graph.component_placement_cancel_requested.connect(_on_component_placement_cancel_requested)
	graph.delete_nodes_request.connect(_on_delete_nodes_request)
	graph.node_selected.connect(_on_graph_node_selection_changed)
	graph.node_deselected.connect(_on_graph_node_selection_changed)
	graph.begin_node_move.connect(_on_begin_node_move)
	graph.end_node_move.connect(_on_end_node_move)
	graph.gui_input.connect(_on_graph_gui_input)
	graph_stack.add_child(graph)
	graph_stack.move_child(graph, 0)

	trace_overlay = CircuitTraceOverlayType.new()
	trace_overlay.path_provider = Callable(self, "_connection_curve")
	graph.displayed_geometry_changed.connect(trace_overlay.queue_redraw)
	trace_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	trace_overlay.z_index = 40
	graph_stack.add_child(trace_overlay)
	if encapsulation_effect == null:
		encapsulation_effect = EncapsulationEffectType.new()
		encapsulation_effect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		encapsulation_effect.z_index = 300
		graph_stack.add_child(encapsulation_effect)
	component_nodes.clear()
	component_symbols.clear()
	component_row_labels.clear()
	component_state_labels.clear()
	component_idle_state_text.clear()
	wire_history.clear()
	redo_history.clear()
	node_move_start_positions.clear()
	clipboard_components.clear()
	clipboard_wires.clear()
	clipboard_paste_count = 0
	pasted_component_counter = 0
	placed_component_counter = 0
	armed_component_template_key = ""
	_rebuild_component_menu()


func _build_component_nodes() -> void:
	var ids: Array[StringName] = []
	for component_id: StringName in component_catalog:
		ids.append(component_id)
	ids.sort()
	for component_id: StringName in ids:
		_add_component_node(component_catalog[component_id], layout_positions[component_id])
	graph.scroll_offset = Vector2.ZERO
	graph.call_deferred("set_scroll_offset", Vector2.ZERO)


func _capture_component_menu_templates() -> void:
	component_menu_templates.clear()
	component_menu_template_keys.clear()
	var sources: Array[LogicComponent] = []
	if not level_palette_templates.is_empty():
		for component: LogicComponent in level_palette_templates:
			sources.append(component)
	else:
		var component_ids: Array[StringName] = []
		for component_id: StringName in component_catalog:
			component_ids.append(component_id)
		component_ids.sort()
		for component_id: StringName in component_ids:
			sources.append(component_catalog[component_id])
	for component: LogicComponent in sources:
		if component.fixed_terminal or component.is_routing_node():
			continue
		var key: String = _component_template_signature(component)
		if component_menu_templates.has(key):
			continue
		var template: LogicComponent = component.duplicate_component()
		template.fixed_terminal = false
		template.signal_name = &""
		if template.is_basic_gate():
			template.display_name = String(template.kind).to_upper()
		component_menu_templates[key] = template
		component_menu_template_keys.append(key)
	# Keep the authoritative menu order independent from the active translation.
	# The signature contains only the electrical specification, never localized text.
	component_menu_template_keys.sort()


func _component_template_signature(component: LogicComponent) -> String:
	var specification: Dictionary = component.to_dictionary()
	for identity_field: String in ["id", "display_name", "signal_name", "fixed_terminal"]:
		specification.erase(identity_field)
	return JSON.stringify(specification)


func _rebuild_component_menu() -> void:
	if component_menu_button == null:
		return
	var popup: PopupMenu = component_menu_button.get_popup()
	popup.clear()
	component_menu_button.text = _t(&"hardware.component_menu.button")
	var placement_allowed: bool = (
		graph != null
		and not _editor_locked()
		and graph.branch_edit_enabled
		and not bool(current_level_definition.get("locked_topology", false))
		and not component_menu_template_keys.is_empty()
	)
	component_menu_button.disabled = not placement_allowed
	graph.component_drop_enabled = placement_allowed
	if not placement_allowed:
		popup.add_item(_t(&"hardware.component_menu.unavailable"), 0)
		popup.set_item_disabled(0, true)
		_rebuild_component_palette(false)
		return
	for item_index: int in range(component_menu_template_keys.size()):
		var key: String = component_menu_template_keys[item_index]
		var template: LogicComponent = component_menu_templates[key]
		popup.add_item(_component_menu_label(template), item_index)
		popup.set_item_metadata(item_index, key)
		popup.set_item_as_radio_checkable(item_index, true)
	_rebuild_component_palette(true)
	_refresh_component_menu_checks()


func _rebuild_component_palette(placement_allowed: bool) -> void:
	component_palette_items.clear()
	palette_groups.clear()
	palette_cards.clear()
	if component_palette_box == null:
		return
	_clear_container(component_palette_box)
	palette_search = LineEdit.new()
	palette_search.name = "ComponentSearch"
	palette_search.placeholder_text = _t(&"hardware.palette.search")
	palette_search.text_changed.connect(func(_query: String) -> void: _filter_component_palette())
	component_palette_box.add_child(palette_search)
	var filters := HBoxContainer.new()
	component_palette_box.add_child(filters)
	palette_scope = OptionButton.new()
	palette_scope.add_item(_t(&"hardware.palette.available"))
	palette_scope.add_item(_t(&"hardware.palette.unlocked"))
	palette_scope.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	palette_scope.item_selected.connect(func(_index: int) -> void: _filter_component_palette())
	filters.add_child(palette_scope)
	palette_owned = CheckBox.new()
	palette_owned.text = _t(&"hardware.palette.owned")
	palette_owned.toggled.connect(func(_value: bool) -> void: _filter_component_palette())
	filters.add_child(palette_owned)
	# How to place lives with the search field, not as a standing paragraph.
	palette_search.tooltip_text = _t(&"hardware.component_palette.hint")
	var templates: Dictionary = component_menu_templates.duplicate()
	for library_name: StringName in component_library:
		var definition: ReusableComponent = component_library[library_name]
		var template: LogicComponent = definition.instantiate(&"PALETTE_OWNED", String(library_name))
		var key: String = _component_template_signature(template)
		if not templates.has(key):
			templates[key] = template
	var palette_catalog = preload("res://src/hardware_foundations/component_palette_catalog.gd")
	var keys: Array = templates.keys()
	keys.sort()
	if current_level_id == &"tutorial":
		keys.sort_custom(func(a: String,b: String) -> bool:
			var a_not: bool = templates[a].kind == &"not"
			var b_not: bool = templates[b].kind == &"not"
			return a_not if a_not != b_not else a < b)
	for group_id: StringName in palette_catalog.GROUPS:
		var group := VBoxContainer.new()
		group.name = "Palette_%s" % group_id
		component_palette_box.add_child(group)
		palette_groups.append(group)
		group.add_theme_constant_override("separation", 2)
		var heading := Label.new()
		heading.text = _t(StringName("hardware.palette.group.%s" % group_id))
		heading.add_theme_font_size_override("font_size", 13)
		heading.add_theme_color_override("font_color", MUTED)
		group.add_child(heading)
		for key: String in keys:
			var template: LogicComponent = templates[key]
			if palette_catalog.category(template) != group_id:
				continue
			var allowed: bool = placement_allowed and component_menu_templates.has(key)
			var owned: bool = template.properties.has("library_name")
			var purpose: String = _t(StringName("hardware.palette.purpose.%s" % template.kind))
			var item: Control = ComponentPaletteItemType.new()
			item.call("configure", key, template.kind, _component_menu_label(template), _widest_component_port(template),
				purpose if allowed else _t(&"hardware.palette.not_allowed"),
				_t(&"hardware.palette.ports", [template.input_count(), template.output_count(), _widest_component_port(template)]))
			item.call("set_port_widths", template.input_port_widths + template.output_port_widths)
			item.set("placement_enabled", allowed)
			item.modulate.a = 1.0 if allowed else 0.55
			item.tooltip_text = _component_tooltip(template)
			if owned:
				item.tooltip_text = _t(&"hardware.palette.owned") + "\n" + item.tooltip_text
			item.set_meta("palette_allowed", allowed)
			item.set_meta("palette_owned", owned)
			item.set_meta("palette_search", (palette_catalog.search_words(template) + " " + _component_menu_label(template) + " " + purpose).to_lower())
			var preview: Control = _create_component_palette_preview(template)
			item.call("set_component_preview", preview)
			if allowed:
				item.connect("placement_requested", Callable(self, "_arm_component_template"))
				component_palette_items[key] = item
			palette_cards.append(item)
			group.add_child(item)
			if allowed and current_level_id == &"full_adder" and owned and StringName(template.properties.get("library_name", &"")) == recently_sealed_component and not recently_sealed_component.is_empty():
				recently_sealed_component = &""
				call_deferred("_celebrate_component_arrival", item)
	palette_empty = Label.new()
	palette_empty.text = _t(&"hardware.palette.no_results")
	palette_empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	component_palette_box.add_child(palette_empty)
	_filter_component_palette()


func _celebrate_component_arrival(item: Control) -> void:
	if not is_instance_valid(item) or bool(ProjectSettings.get_setting("game/reduced_motion", false)):
		return
	item.modulate = Color(1.35, 1.55, 1.45)
	item.create_tween().tween_property(item, "modulate", Color.WHITE, 1.4).set_trans(Tween.TRANS_SINE)


func _filter_component_palette() -> void:
	var query: String = palette_search.text.strip_edges().to_lower()
	var any_visible: bool = false
	for item: Control in palette_cards:
		item.visible = (palette_scope.selected == 1 or bool(item.get_meta("palette_allowed"))) \
			and (not palette_owned.button_pressed or bool(item.get_meta("palette_owned"))) \
			and (query.is_empty() or query in String(item.get_meta("palette_search")))
		any_visible = any_visible or item.visible
	for group: Control in palette_groups:
		var contains_match: bool = false
		for child: Node in group.get_children():
			if child.has_meta("palette_allowed") and child.visible:
				contains_match = true
		group.visible = contains_match
	palette_empty.visible = not any_visible


func _widest_component_port(component: LogicComponent) -> int:
	var widest: int = 1
	for width: int in component.input_port_widths:
		widest = maxi(widest, width)
	for width: int in component.output_port_widths:
		widest = maxi(widest, width)
	return widest


func _component_menu_label(component: LogicComponent) -> String:
	var key := StringName("hardware.palette.name.%s" % component.kind)
	var label: String = _t(key)
	if component.kind == LogicComponentType.KIND_CONSTANT:
		label += " · %s" % str(component.properties.get("value", 0))
	return _component_display_name(component) if label == String(key) else label


func _on_component_menu_item_pressed(item_id: int) -> void:
	if component_menu_button == null or _editor_locked():
		return
	var popup: PopupMenu = component_menu_button.get_popup()
	var item_index: int = popup.get_item_index(item_id)
	if item_index < 0:
		return
	var metadata: Variant = popup.get_item_metadata(item_index)
	var key: String = String(metadata) if metadata != null else ""
	if key.is_empty() or not component_menu_templates.has(key):
		return
	_arm_component_template(key)


func _arm_component_template(key: String) -> void:
	if key.is_empty() or not component_menu_templates.has(key) or _editor_locked():
		return
	if armed_component_template_key == key:
		return
	armed_component_template_key = key
	var template: LogicComponent = component_menu_templates[key]
	component_menu_button.text = _t(&"hardware.component_menu.button")
	graph.set_component_placement_preview(
		true,
		_create_component_placement_ghost(template),
		_component_node_size(template)
	)
	_refresh_component_menu_checks()
	status_label.text = _t(&"hardware.status.component_placement_armed", [_component_menu_label(template)])
	status_label.add_theme_color_override("font_color", ACCENT)


func _create_component_palette_preview(template: LogicComponent) -> Control:
	var preview: Control = _create_component_placement_ghost(template)
	preview.set_meta("component_kind", template.kind)
	return preview


func _create_component_placement_ghost(template: LogicComponent) -> Control:
	var footprint: Vector2 = _component_node_size(template)
	var ghost := Control.new()
	ghost.name = "ComponentPlacementGhost"
	ghost.custom_minimum_size = footprint
	ghost.size = footprint
	ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var preview_node := GraphNode.new()
	ghost.add_child(preview_node)
	_configure_component_node_view(preview_node, template, false, false)
	preview_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview_node.position = Vector2.ZERO
	_layout_detached_component_node(preview_node, template)
	return ghost


func _layout_detached_component_node(node: GraphNode, component: LogicComponent) -> void:
	var child_position := Vector2(4.0, 30.0) if component.is_routing_node() else GRAPH_NODE_CONTENT_ORIGIN
	var child_width: float = _component_node_size(component).x - child_position.x * 2.0
	for child: Node in node.get_children():
		if not child is Control:
			continue
		var control := child as Control
		var child_height: float = control.custom_minimum_size.y
		control.position = child_position
		control.size = Vector2(child_width, child_height)
		child_position.y += child_height


func _refresh_component_menu_checks() -> void:
	if component_menu_button == null:
		return
	var popup: PopupMenu = component_menu_button.get_popup()
	for item_index: int in range(popup.item_count):
		var metadata: Variant = popup.get_item_metadata(item_index)
		popup.set_item_checked(
			item_index,
			metadata != null and String(metadata) == armed_component_template_key
		)
	for key: String in component_palette_items:
		var item: Control = component_palette_items[key]
		if item != null and is_instance_valid(item):
			item.call("set_armed", key == armed_component_template_key)


func _cancel_component_placement(update_status: bool = true) -> void:
	# Clear both halves of the gesture. Otherwise Escape can remove the canvas
	# ghost while Godot retains a payload that places an item on the later release.
	if is_inside_tree() and get_viewport().gui_is_dragging():
		var payload: Variant = get_viewport().gui_get_drag_data()
		if payload is Dictionary and StringName(payload.get("type", &"")) == &"circuit_component_template":
			get_viewport().gui_cancel_drag()
	var was_armed: bool = not armed_component_template_key.is_empty()
	armed_component_template_key = ""
	if graph != null and is_instance_valid(graph):
		graph.set_component_placement_preview(false)
	if component_menu_button != null:
		component_menu_button.text = _t(&"hardware.component_menu.button")
		_refresh_component_menu_checks()
	if was_armed and update_status and status_label != null:
		status_label.text = _t(&"hardware.status.component_placement_cancelled")
		status_label.add_theme_color_override("font_color", MUTED)


func _on_empty_canvas_pressed(local_position: Vector2) -> void:
	if armed_component_template_key.is_empty() or _editor_locked():
		return
	_place_component_template(armed_component_template_key, local_position)


func _on_component_drop_requested(template_key: String, local_position: Vector2) -> void:
	_place_component_template(template_key, local_position)
	# A drag places one item. Repeated placement belongs to clicking the card.
	_cancel_component_placement(false)


func _on_component_placement_cancel_requested(reason: StringName) -> void:
	PlaytestData.record_action(&"hardware_foundations",current_level_id,&"placement_cancel",{"reason":String(reason)})
	_cancel_component_placement()


func _place_component_template(template_key: String, local_position: Vector2) -> void:
	if _editor_locked() or not component_menu_templates.has(template_key):
		return
	var template: LogicComponent = component_menu_templates.get(template_key)
	if template == null:
		_cancel_component_placement()
		return
	var placed: LogicComponent = template.duplicate_component()
	placed.id = _next_placed_component_id(template)
	placed.fixed_terminal = false
	placed.signal_name = &""
	var placement_position: Vector2 = _graph_position_from_local(
		local_position, _component_node_size(placed) * 0.5
	)
	if graph.snapping_enabled:
		var snap_distance: float = float(graph.snapping_distance)
		placement_position = Vector2(
			snappedf(placement_position.x, snap_distance),
			snappedf(placement_position.y, snap_distance)
		)
	var previous_selection: Array[StringName] = _selected_node_ids(false)
	if not current_circuit.add_component(placed.duplicate_component()):
		status_label.text = _t(&"hardware.status.component_placement_failed")
		status_label.add_theme_color_override("font_color", BAD)
		return
	component_catalog[placed.id] = placed
	layout_positions[placed.id] = placement_position
	_add_component_node(placed, placement_position)
	var placed_ids: Array[StringName] = [placed.id]
	_set_selected_ids(placed_ids)
	_push_history_action({
		"kind": &"place_component",
		"added": [],
		"removed": [],
		"added_components": [{"component": placed, "position": placement_position}],
		"selection_before": previous_selection,
		"selection_after": placed_ids,
	})
	_topology_changed(
		_t(&"hardware.status.component_placed", [_component_menu_label(placed)]),
		false,
		false
	)
	status_label.add_theme_color_override("font_color", GOOD)


func _next_placed_component_id(template: LogicComponent) -> StringName:
	var base_name: String = String(template.kind).to_upper()
	if base_name.is_empty():
		base_name = "COMPONENT"
	while true:
		placed_component_counter += 1
		var candidate := StringName("%s_NEW_%03d" % [base_name, placed_component_counter])
		if not component_catalog.has(candidate):
			return candidate
	return &""


func _add_component_node(component: LogicComponent, position: Vector2) -> void:
	var node := GraphNode.new()
	graph.add_child(node)
	_configure_component_node_view(node, component, not hint_mode, true)
	node.position_offset = position
	if node.has_signal("position_offset_changed"):
		node.position_offset_changed.connect(graph.queue_signal_wire_redraw)
	node.gui_input.connect(_on_component_gui_input.bind(component.id))
	if component.is_routing_node():
		component_nodes[component.id] = node
		_set_node_style(component.id, ACCENT, false)
		return
	component_nodes[component.id] = node
	_set_node_style(component.id, PURPLE if component.fixed_terminal else MUTED, false)


func _configure_component_node_view(
		node: GraphNode,
		component: LogicComponent,
		draggable: bool,
		register_visuals: bool
	) -> void:
	node.name = component.id
	node.title = ""
	# The title bar is intentionally hidden for the schematic presentation. Body
	# dragging below supplies the equivalent interaction across the whole symbol.
	node.draggable = draggable
	node.resizable = false
	node.z_index = 2
	node.custom_minimum_size = _component_node_size(component)
	node.size = node.custom_minimum_size
	node.tooltip_text = _component_tooltip(component)
	node.mouse_filter = Control.MOUSE_FILTER_STOP
	node.add_theme_font_size_override("title_font_size", 1)
	node.add_theme_constant_override("separation", 0)
	node.get_titlebar_hbox().hide()
	_add_schematic_slots(node, component, register_visuals)
	for port: int in range(node.get_input_port_count()):
		if component.input_width(port) > 1:
			node.set_slot_custom_icon_left(node.get_input_port_slot(port), SignalNotationType.bus_port_icon())
	for port: int in range(node.get_output_port_count()):
		if component.output_width(port) > 1:
			node.set_slot_custom_icon_right(node.get_output_port_slot(port), SignalNotationType.bus_port_icon())
	_apply_component_node_style(node, component)


func _component_node_size(component: LogicComponent) -> Vector2:
	match component.kind:
		LogicComponentType.KIND_JUNCTION:
			return Vector2(62.0, 60.0)
		LogicComponentType.KIND_AND, LogicComponentType.KIND_OR, LogicComponentType.KIND_XOR, LogicComponentType.KIND_NOR:
			return Vector2(124.0, 102.0)
		LogicComponentType.KIND_NOT:
			return Vector2(112.0, 78.0)
		LogicComponentType.KIND_INPUT, LogicComponentType.KIND_OUTPUT, LogicComponentType.KIND_LAMP:
			return Vector2(138.0, 94.0)
		LogicComponentType.KIND_CONSTANT:
			return Vector2(92.0, 86.0)
		_:
			var row_count: int = maxi(1, maxi(component.input_count(), component.output_count()))
			var state_height: float = 24.0 if component.is_stateful() else 0.0
			return Vector2(264.0, float(row_count) * 34.0 + 66.0 + state_height)


func _add_schematic_slots(
		node: GraphNode,
		component: LogicComponent,
		register_visuals: bool = true
	) -> void:
	var metrics: Dictionary = _schematic_symbol_metrics(component.kind)
	var height: float = float(metrics["display_height"])
	var row_height: float = float(metrics["row_height"])
	var symbol := CircuitComponentSymbolType.new()
	symbol.custom_minimum_size = Vector2(_component_node_size(component).x - 14.0, row_height)
	symbol.configure(component.kind, String(component.signal_name), height, component.output_width(0) if component.kind in [LogicComponentType.KIND_INPUT, LogicComponentType.KIND_CONSTANT] else component.input_width(0))
	if component.kind == LogicComponentType.KIND_CONSTANT:
		var value := DigitalValueType.known(component.output_width(0), int(component.properties.get("value", 0)))
		symbol.set_signal_state(true, value.value != 0, [], [], value.display_text(), value.value)
	node.add_child(symbol)
	if register_visuals:
		component_symbols[component.id] = symbol
	var neutral: Color = SIGNAL_LOW
	match component.kind:
		LogicComponentType.KIND_AND, LogicComponentType.KIND_OR, LogicComponentType.KIND_XOR, LogicComponentType.KIND_NOR:
			node.set_slot(0, true, PORT_TYPE, neutral, false, PORT_TYPE, neutral, null, null, false)
			_add_empty_schematic_row(node, component, row_height)
			node.set_slot(1, false, PORT_TYPE, neutral, true, PORT_TYPE, neutral, null, null, false)
			_add_empty_schematic_row(node, component, row_height)
			node.set_slot(2, true, PORT_TYPE, neutral, false, PORT_TYPE, neutral, null, null, false)
		LogicComponentType.KIND_INPUT:
			node.set_slot(0, false, PORT_TYPE, neutral, true, PORT_TYPE, neutral, null, null, false)
		LogicComponentType.KIND_OUTPUT, LogicComponentType.KIND_LAMP:
			node.set_slot(0, true, PORT_TYPE, neutral, false, PORT_TYPE, neutral, null, null, false)
		LogicComponentType.KIND_NOT, LogicComponentType.KIND_JUNCTION:
			node.set_slot(0, true, PORT_TYPE, neutral, true, PORT_TYPE, neutral, null, null, false)
		LogicComponentType.KIND_CONSTANT:
			node.set_slot(0, false, PORT_TYPE, neutral, true, PORT_TYPE, neutral, null, null, false)
		_:
			node.remove_child(symbol)
			symbol.free()
			if register_visuals:
				component_symbols.erase(component.id)
			_add_generic_component_slots(node, component, register_visuals)


func _schematic_symbol_metrics(kind: StringName) -> Dictionary:
	if kind in [
		LogicComponentType.KIND_AND, LogicComponentType.KIND_OR,
		LogicComponentType.KIND_XOR, LogicComponentType.KIND_NOR,
	]:
		return {"display_height": 66.0, "row_height": 22.0}
	if kind == LogicComponentType.KIND_NOT:
		return {"display_height": 42.0, "row_height": 42.0}
	if kind == LogicComponentType.KIND_JUNCTION:
		return {"display_height": 28.0, "row_height": 28.0}
	if kind in [LogicComponentType.KIND_INPUT, LogicComponentType.KIND_OUTPUT, LogicComponentType.KIND_LAMP]:
		return {"display_height": 58.0, "row_height": 58.0}
	return {"display_height": 50.0, "row_height": 50.0}


func _add_generic_component_slots(
		node: GraphNode,
		component: LogicComponent,
		register_visuals: bool = true
	) -> void:
	var row_count: int = maxi(1, maxi(component.input_count(), component.output_count()))
	var row_labels: Array = []
	var heading := CircuitModuleRowType.new()
	heading.name = "ModuleHeading"
	heading.custom_minimum_size.y = 30.0
	heading.configure(component.kind, component.display_name, "", "", -1, row_count, false, false, 1, 1)
	_apply_component_visual(heading,component)
	node.add_child(heading)
	for row_index: int in range(row_count):
		var has_input: bool = row_index < component.input_count()
		var has_output: bool = row_index < component.output_count()
		var left_text: String = ""
		var right_text: String = ""
		if has_input:
			left_text = String(component.input_port_name(row_index))
		if has_output:
			right_text = String(component.output_port_name(row_index))
		var row := CircuitModuleRowType.new()
		row.custom_minimum_size.y = 34.0
		row.configure(
			component.kind, component.display_name, left_text, right_text,
			row_index, row_count, has_input, has_output,
			component.input_width(row_index) if has_input else 1,
			component.output_width(row_index) if has_output else 1
		)
		_apply_component_visual(row,component)
		node.add_child(row)
		node.set_slot(
			row_index + 1, has_input, PORT_TYPE, SIGNAL_LOW,
			has_output, PORT_TYPE, SIGNAL_HIGH_Z
		)
		row_labels.append(row)
	if register_visuals:
		component_row_labels[component.id] = row_labels
	if component.is_stateful():
		var state_label := _create_component_state_label(component)
		node.add_child(state_label)
		if register_visuals:
			component_state_labels[component.id] = state_label
			component_idle_state_text[component.id] = state_label.text


func _create_component_state_label(component: LogicComponent) -> Label:
	var state_label := Label.new()
	state_label.text = _component_default_state_text(component)
	state_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	state_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	state_label.custom_minimum_size.y = 24.0
	state_label.add_theme_font_size_override("font_size", 12)
	state_label.add_theme_color_override("font_color", PURPLE)
	state_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return state_label


func _component_default_state_text(component: LogicComponent) -> String:
	match component.kind:
		LogicComponentType.KIND_SR_LATCH:
			return _t(&"hardware.storage.component.latch", ["0", "1"])
		LogicComponentType.KIND_REGISTER1, LogicComponentType.KIND_REGISTER4:
			return _t(&"hardware.storage.component.register", [
				DigitalValueType.known(component.output_width(0), 0).display_text()
			])
		LogicComponentType.KIND_RAM2X4:
			return _t(&"hardware.storage.component.ram", ["0x0", "0x0"])
		LogicComponentType.KIND_TINY_COMPUTER:
			return _t(&"hardware.storage.component.computer", ["0x0", "0x0"])
	return _t(&"hardware.storage.component.uninitialized")


func _add_empty_schematic_row(
		node: GraphNode,
		component: LogicComponent,
		row_height: float
	) -> void:
	var row := Control.new()
	row.custom_minimum_size = Vector2(_component_node_size(component).x - 14.0, row_height)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.add_child(row)


func _add_port_row(
		node: GraphNode,
		slot_index: int,
		text: String,
		has_input: bool,
		has_output: bool,
		input_color: Color,
		output_color: Color,
		row_height: float = 24.0
	) -> void:
	var row := Label.new()
	row.text = text
	row.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.custom_minimum_size.y = row_height
	row.add_theme_font_size_override("font_size", 13)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.add_child(row)
	node.set_slot(slot_index, has_input, PORT_TYPE, input_color, has_output, PORT_TYPE, output_color)


func _build_tutorial_side() -> void:
	_clear_test_bench()
	_clear_container(task_box)
	task_box.add_child(_side_heading(_t(&"hardware.tutorial.heading"), _t(&"hardware.tutorial.heading_subtitle")))
	var prompt := LinkedMissionTextType.new()
	prompt.add_theme_color_override("font_color", TEXT)
	prompt.add_theme_font_size_override("font_size", UiTypographyType.BODY_SIZE)
	prompt.term_requested.connect(_open_mission_term)
	task_box.add_child(prompt)
	prompt.set_linked_text(_t(&"hardware.tutorial.prompt"))
	var checklist_title := Label.new()
	checklist_title.text = _t(&"hardware.tutorial.checklist_title")
	checklist_title.add_theme_color_override("font_color", ACCENT)
	task_box.add_child(checklist_title)
	tutorial_check_labels.clear()
	for data: Array in [
		[&"wire", &"hardware.tutorial.check.wire"], [&"input", &"hardware.tutorial.check.input"],
		[&"run", &"hardware.tutorial.check.run"], [&"remove", &"hardware.tutorial.check.remove"],
		[&"reconnect", &"hardware.tutorial.check.reconnect"],
	]:
		var label := Label.new()
		label.text = "○  " + _t(StringName(data[1]))
		label.add_theme_color_override("font_color", MUTED)
		tutorial_check_labels[data[0]] = label
		task_box.add_child(label)
	tutorial_next_button = Button.new()
	tutorial_next_button.text = _t(&"hardware.tutorial.begin_challenge")
	tutorial_next_button.disabled = true
	tutorial_next_button.pressed.connect(_start_challenge)
	task_box.add_child(tutorial_next_button)
	_add_journey_context()

	side_box.add_child(_bench_heading(_t(&"hardware.practice.heading"), _t(&"hardware.practice.heading_subtitle")))
	_build_input_controls(false)
	var run_button := Button.new()
	run_button.text = _t(&"hardware.practice.run")
	run_button.pressed.connect(_run_debug)
	bench_debug_button = run_button
	InstrumentThemeType.primary(run_button)
	_add_bench_action(run_button)
	debug_result_label = Label.new()
	debug_result_label.text = _t(&"hardware.practice.lamp_empty")
	debug_result_label.add_theme_font_size_override("font_size", 20)
	debug_result_label.add_theme_color_override("font_color", MUTED)
	side_box.add_child(debug_result_label)
	_add_signal_guide_toggle()
	_layout_desktop_windows()


func _build_half_adder_side() -> void:
	_clear_test_bench()
	_clear_container(task_box)
	task_box.add_child(_side_heading(_t(&"hardware.challenge.heading"), _t(&"hardware.challenge.heading_subtitle")))
	var challenge := LinkedMissionTextType.new()
	challenge.add_theme_color_override("font_color", TEXT)
	challenge.add_theme_font_size_override("font_size", UiTypographyType.BODY_SIZE)
	challenge.term_requested.connect(_open_mission_term)
	task_box.add_child(challenge)
	challenge.set_linked_text(_t(&"hardware.challenge.description"))
	seal_button = Button.new()
	InstrumentThemeType.primary(seal_button, GOOD)
	seal_button.text = _t(&"hardware.seal.button")
	seal_button.disabled = true
	seal_button.tooltip_text = _t(&"hardware.seal.tooltip")
	seal_button.pressed.connect(_seal_half_adder)
	task_box.add_child(seal_button)
	_add_journey_context()

	side_box.add_child(_bench_heading(_t(&"hardware.cases.heading"), _t(&"hardware.cases.heading_subtitle")))
	_build_input_controls()
	var debug_button := Button.new()
	debug_button.text = _t(&"hardware.cases.run_debug")
	debug_button.pressed.connect(_run_debug)
	bench_debug_button = debug_button
	_add_bench_action(debug_button)
	debug_result_label = Label.new()
	debug_result_label.text = _t(&"hardware.cases.actual_empty")
	debug_result_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	debug_result_label.add_theme_color_override("font_color", MUTED)
	side_box.add_child(debug_result_label)
	_add_signal_guide_toggle()
	official_button = Button.new()
	InstrumentThemeType.primary(official_button)
	official_button.text = _t(&"hardware.cases.run_official")
	official_button.pressed.connect(_run_official)
	_add_bench_action(official_button)
	# Inputs, actual result and the four cases come first; the definition follows.
	_build_official_case_rows()
	var truth_table_note := LinkedMissionTextType.new()
	truth_table_note.name = "TruthTableDefinition"
	truth_table_note.add_theme_font_size_override("font_size", 12)
	truth_table_note.add_theme_color_override("font_color", MUTED)
	truth_table_note.term_requested.connect(_open_mission_term)
	side_box.add_child(truth_table_note)
	truth_table_note.set_linked_text(_t(&"hardware.cases.truth_table_definition"))
	_layout_desktop_windows()


func _build_sealed_side() -> void:
	_clear_test_bench()
	_clear_container(task_box)
	task_box.add_child(_side_heading(_t(&"hardware.sealed.library_heading"), _t(&"hardware.sealed.library_subtitle")))
	var created := Label.new()
	created.text = _t(&"hardware.sealed.created")
	created.add_theme_font_size_override("font_size", 28)
	created.add_theme_color_override("font_color", GOOD)
	task_box.add_child(created)
	var interface := Label.new()
	interface.text = _t(&"hardware.sealed.interface")
	interface.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	interface.add_theme_color_override("font_color", TEXT)
	task_box.add_child(interface)
	var continue_button := Button.new()
	continue_button.text = _t(&"hardware.prologue.open_map")
	continue_button.tooltip_text = _t(&"hardware.prologue.open_map.tooltip")
	continue_button.pressed.connect(_open_campaign_map)
	task_box.add_child(continue_button)

	side_box.add_child(_bench_heading(_t(&"hardware.sealed.bench_heading"), _t(&"hardware.sealed.bench_subtitle")))
	_build_input_controls()
	var debug_button := Button.new()
	debug_button.text = _t(&"hardware.sealed.run_debug")
	debug_button.pressed.connect(_run_debug)
	bench_debug_button = debug_button
	side_box.add_child(debug_button)
	debug_result_label = Label.new()
	debug_result_label.text = _t(&"hardware.sealed.result_empty")
	debug_result_label.add_theme_color_override("font_color", MUTED)
	side_box.add_child(debug_result_label)
	_add_signal_guide_toggle()
	var replay_button := Button.new()
	replay_button.text = _t(&"hardware.sealed.run_official")
	replay_button.pressed.connect(_run_sealed_official)
	side_box.add_child(replay_button)
	_layout_desktop_windows()


func _build_input_controls(include_b: bool = true) -> void:
	var input_row := HBoxContainer.new()
	input_row.tooltip_text = _t(&"hardware.test_bench.signal.placeholder")
	side_box.add_child(input_row)
	input_a_button = SignalLevelButtonType.new()
	input_a_button.button_pressed = false
	input_a_button.toggled.connect(_on_test_input_toggled.bind(&"A"))
	var a_label := Label.new()
	a_label.text = "A · " + SignalNotationType.width_text(1)
	a_label.add_theme_color_override("font_color", SignalNotationType.width_color(1))
	input_row.add_child(a_label)
	input_row.add_child(input_a_button)
	input_b_button = SignalLevelButtonType.new()
	input_b_button.button_pressed = false
	input_b_button.toggled.connect(_on_test_input_toggled.bind(&"B"))
	input_b_button.visible = include_b
	var b_label := Label.new()
	b_label.text = "B · " + SignalNotationType.width_text(1)
	b_label.add_theme_color_override("font_color", SignalNotationType.width_color(1))
	b_label.visible = include_b
	input_row.add_child(b_label)
	input_row.add_child(input_b_button)
	_update_input_button_text()


func _build_official_case_rows() -> void:
	official_case_labels.clear()
	for index: int in range(HalfAdderTestBenchType.OFFICIAL_CASES.size()):
		var official_case: Dictionary = HalfAdderTestBenchType.OFFICIAL_CASES[index]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var try_input := Button.new()
		try_input.name = "TryCase%d" % index
		try_input.text = "%d %d" % [int(official_case["A"]), int(official_case["B"])]
		try_input.custom_minimum_size = Vector2(62.0, 36.0)
		try_input.tooltip_text = _t(&"hardware.cases.try.tooltip", [int(official_case["SUM"]), int(official_case["CARRY"])])
		try_input.pressed.connect(_try_half_adder_input.bind(index))
		row.add_child(try_input)
		var label := Label.new()
		label.text = _t(&"hardware.cases.row_not_run")
		label.add_theme_font_size_override("font_size", UiTypographyType.CAPTION_SIZE)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_connect_case_row(label, index)
		label.add_theme_color_override("font_color", MUTED)
		official_case_labels.append(label)
		row.add_child(label)
		side_box.add_child(row)


func _try_half_adder_input(index: int) -> void:
	if _editor_locked() or official_sequence_active or current_phase != &"half_adder":
		return
	if not official_report.is_empty():
		_show_recorded_case(index)
		return
	var example: Dictionary = HalfAdderTestBenchType.OFFICIAL_CASES[index]
	input_a_button.button_pressed = bool(example["A"])
	input_b_button.button_pressed = bool(example["B"])
	status_label.text = _t(&"hardware.cases.try.selected", [int(example["A"]), int(example["B"]), int(example["SUM"]), int(example["CARRY"])])
	status_label.add_theme_color_override("font_color", ACCENT)


# Keep the first playable controls above the fold in the compact bench.
func _bench_heading(title: String, explanation: String) -> Label:
	var label := Label.new()
	label.text = title
	label.tooltip_text = explanation
	# Section heading inside a window: heading face, terminal text colour.
	label.add_theme_font_override("font", UiTypographyType.HEADING_FONT)
	label.add_theme_font_size_override("font_size", 17)
	label.add_theme_color_override("font_color", Color("e6f0f3"))
	return label


func _side_heading(title: String, subtitle: String) -> Control:
	var box := VBoxContainer.new()
	var title_label := Label.new()
	title_label.text = title
	title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_label.add_theme_font_override("font", UiTypographyType.HEADING_FONT)
	title_label.add_theme_font_size_override("font_size", 18)
	title_label.add_theme_color_override("font_color", Color("e6f0f3"))
	box.add_child(title_label)
	var subtitle_label := Label.new()
	subtitle_label.text = subtitle
	subtitle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle_label.add_theme_color_override("font_color", MUTED)
	box.add_child(subtitle_label)
	return box


func _on_connection_request(from_node: StringName, from_port: int, to_node: StringName, to_port: int) -> void:
	if _editor_locked():
		return
	var diagnostic: Dictionary = current_circuit.connect_ports_detailed(from_node, from_port, to_node, to_port)
	if not diagnostic.is_empty():
		preload("res://src/ui/ui_cue.gd").play(self, &"reject")
		graph.report_connection_rejection()
		status_label.text = _t(&"hardware.status.invalid_connection", [Localization.text_from_spec(diagnostic)])
		status_label.add_theme_color_override("font_color", BAD)
		return
	_clear_investigation_observations()
	preload("res://src/ui/ui_cue.gd").play(self, &"connect")
	graph.connect_node(from_node, from_port, to_node, to_port)
	graph.set_connection_color_index(from_node, from_port, to_node, to_port, active_wire_color_index)
	_stop_playback()
	current_trace = null
	_mark_trace_stale()
	var wire: Dictionary = _wire_data(from_node, from_port, to_node, to_port)
	_push_history_action({"kind": &"connect", "added": [wire], "removed": [], "junction_id": &""})
	status_label.text = _t(&"hardware.status.connected", [from_node, to_node])
	status_label.add_theme_color_override("font_color", GOOD)
	if current_phase == &"tutorial":
		tutorial_created_wire = true
		if tutorial_removed_wire:
			tutorial_reconnected_wire = true
		_update_tutorial_checklist()
	else:
		_invalidate_official_evidence(_t(&"hardware.status.topology_changed"), not board_has_explicit_run)
		if current_level_id == &"cpu":
			_refresh_cpu_stage()


func _on_disconnection_request(from_node: StringName, from_port: int, to_node: StringName, to_port: int) -> void:
	if _editor_locked():
		return
	if current_circuit.disconnect_ports(from_node, from_port, to_node, to_port):
		_clear_investigation_observations()
		graph.disconnect_node(from_node, from_port, to_node, to_port)
		var removed_wire: Dictionary = _wire_data(from_node, from_port, to_node, to_port)
		_push_history_action({"kind": &"disconnect", "added": [], "removed": [removed_wire]})
		_stop_playback()
		current_trace = null
		_mark_trace_stale()
		status_label.text = _t(&"hardware.status.wire_removed")
		status_label.add_theme_color_override("font_color", WARNING)
		if current_phase == &"tutorial":
			tutorial_removed_wire = true
			_update_tutorial_checklist()
		else:
			_invalidate_official_evidence(_t(&"hardware.status.topology_changed"), not board_has_explicit_run)
			if current_level_id == &"cpu":
				_refresh_cpu_stage()


func _on_connection_to_empty(from_node: StringName, from_port: int, release_position: Vector2) -> void:
	if _editor_locked():
		return
	# Native GraphEdit can report "empty" when a nearby node overlaps its hit zone.
	# Resolve the visible port before creating an endpoint, using the same rules.
	var target: Dictionary = graph._input_port_at(release_position, 16.0, from_node, from_port)
	if not target.is_empty():
		_on_connection_request(from_node, from_port, target.node, target.port)
		return
	if not graph._port_at(release_position, 16.0).is_empty():
		status_label.text = _t(&"hardware.status.same_side_port")
		status_label.add_theme_color_override("font_color", BAD)
		return
	if not graph.get_closest_connection_at_point(release_position, 16.0).is_empty():
		status_label.text = _t(&"hardware.status.invalid_merge")
		status_label.add_theme_color_override("font_color", BAD)
		return
	_create_waypoint_from_output(from_node, from_port, release_position)


func _on_connection_from_empty(to_node: StringName, to_port: int, release_position: Vector2) -> void:
	if _editor_locked():
		return
	# A rejected output port is not empty space. Resolve both directions before
	# treating the release as a branch or a new movable endpoint.
	var source: Dictionary = graph._port_at(release_position, 16.0)
	if not source.is_empty():
		if bool(source.get("is_output", false)):
			_on_connection_request(source.node, source.port, to_node, to_port)
		else:
			status_label.text = _t(&"hardware.status.same_side_port")
			status_label.add_theme_color_override("font_color", BAD)
		return
	var connection: Dictionary = graph.get_closest_connection_at_point(release_position, 18.0)
	if connection.is_empty():
		_create_waypoint_to_input(to_node, to_port, release_position)
		return
	_create_branch_transaction(connection, release_position, to_node, to_port)


func _on_branch_connection_requested(
		connection: Dictionary,
		split_position: Vector2,
		to_node: StringName,
		to_port: int
	) -> void:
	_create_branch_transaction(connection, split_position, to_node, to_port)


func _on_branch_waypoint_requested(
		connection: Dictionary,
		split_position: Vector2,
		release_position: Vector2
	) -> void:
	_create_branch_waypoint_transaction(connection, split_position, release_position)


func _on_erase_stroke_started() -> void:
	if _editor_locked():
		return
	active_erase_action = {
		"kind": &"erase_stroke",
		"added": [],
		"removed": [],
		"removed_components": [],
		"prepared": false,
	}
	status_label.text = _t(&"hardware.status.erase_active")
	status_label.add_theme_color_override("font_color", WARNING)


func _on_erase_wire_requested(connection: Dictionary) -> void:
	if _editor_locked():
		return
	_ensure_erase_action()
	var wire: Dictionary = _wire_data(
		StringName(connection.get("from_node", &"")), int(connection.get("from_port", -1)),
		StringName(connection.get("to_node", &"")), int(connection.get("to_port", -1))
	)
	if not current_circuit.has_connection(wire["from_node"], wire["from_port"], wire["to_node"], wire["to_port"]):
		return
	_prepare_erase_mutation()
	if _remove_visible_wire(wire):
		_append_removed_wire(active_erase_action, wire)


func _on_erase_component_requested(component_id: StringName) -> void:
	if _editor_locked() or not component_catalog.has(component_id):
		return
	_ensure_erase_action()
	_prepare_erase_mutation()
	_delete_component_into_action(component_id, active_erase_action, true)


func _on_erase_stroke_finished() -> void:
	if active_erase_action.is_empty():
		return
	var removed_components: Array = active_erase_action.get("removed_components", [])
	var removed_wires: Array = active_erase_action.get("removed", [])
	if removed_components.is_empty() and removed_wires.is_empty():
		active_erase_action.clear()
		status_label.text = _t(&"hardware.status.erase_finished_empty")
		status_label.add_theme_color_override("font_color", MUTED)
		return
	active_erase_action.erase("prepared")
	_push_history_action(active_erase_action)
	active_erase_action = {}
	_topology_changed(
		_t(&"hardware.status.erase_finished", [removed_components.size(), removed_wires.size()]),
		false,
		true
	)


func _ensure_erase_action() -> void:
	if active_erase_action.is_empty():
		_on_erase_stroke_started()


func _prepare_erase_mutation() -> void:
	if bool(active_erase_action.get("prepared", false)):
		return
	active_erase_action["prepared"] = true
	_stop_playback()
	current_trace = null
	_mark_trace_stale()


func _on_connection_endpoint_move_requested(
		connection: Dictionary,
		to_node: StringName,
		to_port: int
	) -> void:
	_move_connection_endpoint(connection, to_node, to_port)


func _on_connection_endpoint_move_to_empty_requested(
		connection: Dictionary,
		release_position: Vector2
	) -> void:
	_move_connection_endpoint_to_empty(connection, release_position)


func _on_connection_endpoint_move_to_wire_requested(
		connection: Dictionary,
		target_connection: Dictionary,
		split_position: Vector2
	) -> void:
	_move_connection_endpoint_to_wire(connection, target_connection, split_position)


func _on_connection_endpoint_move_state_changed(active: bool) -> void:
	if not active:
		_reset_component_feedback()
		return
	status_label.text = _t(&"hardware.status.endpoint_move_active")
	status_label.add_theme_color_override("font_color", ACCENT)


func _on_branch_drag_state_changed(active: bool) -> void:
	if not active:
		_reset_component_feedback()
		return
	status_label.text = _t(&"hardware.status.branch_cable")
	status_label.add_theme_color_override("font_color", ACCENT)
	for component_id: StringName in component_nodes:
		var component: LogicComponent = component_catalog.get(component_id)
		if component != null:
			_set_node_style(component_id, GOOD if component.input_count() > 0 else Color(MUTED, 0.45), false)


func _create_waypoint_from_output(
		from_node: StringName,
		from_port: int,
		release_position: Vector2
	) -> bool:
	var junction_id: StringName = _next_junction_id()
	var junction: LogicComponent = _new_junction(junction_id, _component_output_width(from_node, from_port))
	var trial: LogicCircuit = current_circuit.duplicate_circuit()
	if not trial.add_component(junction.duplicate_component()):
		return false
	var diagnostic: Dictionary = trial.connect_ports_detailed(from_node, from_port, junction_id, 0)
	if not diagnostic.is_empty():
		status_label.text = _t(&"hardware.status.invalid_wire_node", [Localization.text_from_spec(diagnostic)])
		status_label.add_theme_color_override("font_color", BAD)
		return false
	_add_catalog_component(junction)
	var graph_position: Vector2 = _graph_position_from_local(release_position, Vector2(34.0, 24.0))
	layout_positions[junction_id] = graph_position
	_add_component_node(junction, graph_position)
	var added: Dictionary = _wire_data(from_node, from_port, junction_id, 0)
	_add_visible_wire(added)
	_push_history_action({"kind": &"waypoint", "added": [added], "removed": [], "junction_id": junction_id})
	_topology_changed(_t(&"hardware.status.wire_node_created"))
	return true


func _create_waypoint_to_input(
		to_node: StringName,
		to_port: int,
		release_position: Vector2
	) -> bool:
	var junction_id: StringName = _next_junction_id()
	var target_component: LogicComponent = component_catalog.get(to_node)
	var junction: LogicComponent = _new_junction(
		junction_id, target_component.input_width(to_port) if target_component != null else 1
	)
	var trial: LogicCircuit = current_circuit.duplicate_circuit()
	trial.add_component(junction.duplicate_component())
	var diagnostic: Dictionary = trial.connect_ports_detailed(junction_id, 0, to_node, to_port)
	if not diagnostic.is_empty():
		status_label.text = _t(&"hardware.status.invalid_wire_node", [Localization.text_from_spec(diagnostic)])
		status_label.add_theme_color_override("font_color", BAD)
		return false
	_add_catalog_component(junction)
	var graph_position: Vector2 = _graph_position_from_local(release_position, Vector2(31.0, 17.0))
	layout_positions[junction_id] = graph_position
	_add_component_node(junction, graph_position)
	var added: Dictionary = _wire_data(junction_id, 0, to_node, to_port)
	_add_visible_wire(added)
	_push_history_action({
		"kind": &"waypoint_to_input", "added": [added], "removed": [],
		"junction_ids": [junction_id],
	})
	_topology_changed(_t(&"hardware.status.backward_wire_node_created"))
	return true


func _create_branch_transaction(
		connection: Dictionary,
		split_position: Vector2,
		to_node: StringName,
		to_port: int
	) -> bool:
	if _editor_locked():
		return false
	var original: Dictionary = _wire_data(
		connection.get("from_node", &""), int(connection.get("from_port", -1)),
		connection.get("to_node", &""), int(connection.get("to_port", -1))
	)
	if not current_circuit.has_connection(original["from_node"], original["from_port"], original["to_node"], original["to_port"]):
		status_label.text = _t(&"hardware.status.branch_cancelled_changed")
		status_label.add_theme_color_override("font_color", WARNING)
		return false
	var junction_id: StringName = _next_junction_id()
	var junction: LogicComponent = _new_junction(
		junction_id, _component_output_width(original["from_node"], original["from_port"])
	)
	var trial: LogicCircuit = current_circuit.duplicate_circuit()
	trial.disconnect_ports(original["from_node"], original["from_port"], original["to_node"], original["to_port"])
	trial.add_component(junction.duplicate_component())
	var added: Array[Dictionary] = [
		_wire_data(original["from_node"], original["from_port"], junction_id, 0, original["color_index"]),
		_wire_data(junction_id, 0, original["to_node"], original["to_port"], original["color_index"]),
		_wire_data(junction_id, 0, to_node, to_port, original["color_index"]),
	]
	for wire: Dictionary in added:
		var diagnostic: Dictionary = trial.connect_ports_detailed(wire["from_node"], wire["from_port"], wire["to_node"], wire["to_port"])
		if not diagnostic.is_empty():
			status_label.text = _t(&"hardware.status.invalid_branch", [Localization.text_from_spec(diagnostic)])
			status_label.add_theme_color_override("font_color", BAD)
			return false

	_remove_visible_wire(original)
	_add_catalog_component(junction)
	var graph_position: Vector2 = _graph_position_from_local(split_position, Vector2(34.0, 24.0))
	layout_positions[junction_id] = graph_position
	_add_component_node(junction, graph_position)
	for wire: Dictionary in added:
		_add_visible_wire(wire)
	_push_history_action({"kind": &"branch", "added": added, "removed": [original], "junction_id": junction_id})
	_topology_changed(_t(&"hardware.status.branch_created"))
	return true


func _create_branch_waypoint_transaction(
		connection: Dictionary,
		split_position: Vector2,
		release_position: Vector2
	) -> bool:
	if _editor_locked():
		return false
	var original: Dictionary = _wire_data(
		connection.get("from_node", &""), int(connection.get("from_port", -1)),
		connection.get("to_node", &""), int(connection.get("to_port", -1))
	)
	if not current_circuit.has_connection(original["from_node"], original["from_port"], original["to_node"], original["to_port"]):
		return false
	var split_id: StringName = _next_junction_id()
	var endpoint_id: StringName = _next_junction_id()
	var branch_width: int = _component_output_width(original["from_node"], original["from_port"])
	var split_junction: LogicComponent = _new_junction(split_id, branch_width)
	var endpoint_junction: LogicComponent = _new_junction(endpoint_id, branch_width)
	var trial: LogicCircuit = current_circuit.duplicate_circuit()
	trial.disconnect_ports(original["from_node"], original["from_port"], original["to_node"], original["to_port"])
	trial.add_component(split_junction.duplicate_component())
	trial.add_component(endpoint_junction.duplicate_component())
	var added: Array[Dictionary] = [
		_wire_data(original["from_node"], original["from_port"], split_id, 0, original["color_index"]),
		_wire_data(split_id, 0, original["to_node"], original["to_port"], original["color_index"]),
		_wire_data(split_id, 0, endpoint_id, 0, original["color_index"]),
	]
	for wire: Dictionary in added:
		var diagnostic: Dictionary = trial.connect_ports_detailed(wire["from_node"], wire["from_port"], wire["to_node"], wire["to_port"])
		if not diagnostic.is_empty():
			status_label.text = _t(&"hardware.status.invalid_branch", [Localization.text_from_spec(diagnostic)])
			status_label.add_theme_color_override("font_color", BAD)
			return false
	_remove_visible_wire(original)
	_add_catalog_component(split_junction)
	_add_catalog_component(endpoint_junction)
	var split_graph_position: Vector2 = _graph_position_from_local(split_position, Vector2(31.0, 17.0))
	var endpoint_graph_position: Vector2 = _graph_position_from_local(release_position, Vector2(31.0, 17.0))
	layout_positions[split_id] = split_graph_position
	layout_positions[endpoint_id] = endpoint_graph_position
	_add_component_node(split_junction, split_graph_position)
	_add_component_node(endpoint_junction, endpoint_graph_position)
	for wire: Dictionary in added:
		_add_visible_wire(wire)
	_push_history_action({
		"kind": &"branch_waypoint", "added": added, "removed": [original],
		"junction_ids": [split_id, endpoint_id],
	})
	_topology_changed(_t(&"hardware.status.branch_waypoint_created"))
	return true


func _move_connection_endpoint(connection: Dictionary, to_node: StringName, to_port: int) -> bool:
	var original: Dictionary = _wire_data(
		connection.get("from_node", &""), int(connection.get("from_port", -1)),
		connection.get("to_node", &""), int(connection.get("to_port", -1))
	)
	if not current_circuit.has_connection(original["from_node"], original["from_port"], original["to_node"], original["to_port"]):
		return false
	var replacement: Dictionary = _wire_data(
		original["from_node"], original["from_port"], to_node, to_port, original["color_index"]
	)
	var trial: LogicCircuit = current_circuit.duplicate_circuit()
	trial.disconnect_ports(original["from_node"], original["from_port"], original["to_node"], original["to_port"])
	var diagnostic: Dictionary = trial.connect_ports_detailed(replacement["from_node"], replacement["from_port"], replacement["to_node"], replacement["to_port"])
	if not diagnostic.is_empty():
		status_label.text = _t(&"hardware.status.invalid_connection", [Localization.text_from_spec(diagnostic)])
		status_label.add_theme_color_override("font_color", BAD)
		return false
	_remove_visible_wire(original)
	_add_visible_wire(replacement)
	_push_history_action({"kind": &"move_endpoint", "added": [replacement], "removed": [original]})
	_topology_changed(_t(&"hardware.status.endpoint_moved"), false, true)
	return true


func _move_connection_endpoint_to_empty(connection: Dictionary, release_position: Vector2) -> bool:
	var original: Dictionary = _wire_data(
		connection.get("from_node", &""), int(connection.get("from_port", -1)),
		connection.get("to_node", &""), int(connection.get("to_port", -1))
	)
	if not current_circuit.has_connection(original["from_node"], original["from_port"], original["to_node"], original["to_port"]):
		return false
	var junction_id: StringName = _next_junction_id()
	var junction: LogicComponent = _new_junction(
		junction_id, _component_output_width(original["from_node"], original["from_port"])
	)
	var replacement: Dictionary = _wire_data(
		original["from_node"], original["from_port"], junction_id, 0, original["color_index"]
	)
	var trial: LogicCircuit = current_circuit.duplicate_circuit()
	trial.disconnect_ports(original["from_node"], original["from_port"], original["to_node"], original["to_port"])
	trial.add_component(junction.duplicate_component())
	var diagnostic: Dictionary = trial.connect_ports_detailed(replacement["from_node"], replacement["from_port"], replacement["to_node"], replacement["to_port"])
	if not diagnostic.is_empty():
		return false
	_remove_visible_wire(original)
	_add_catalog_component(junction)
	var graph_position: Vector2 = _graph_position_from_local(release_position, Vector2(31.0, 17.0))
	layout_positions[junction_id] = graph_position
	_add_component_node(junction, graph_position)
	_add_visible_wire(replacement)
	_push_history_action({
		"kind": &"move_endpoint_to_empty", "added": [replacement], "removed": [original],
		"junction_ids": [junction_id],
	})
	_topology_changed(_t(&"hardware.status.endpoint_moved_to_waypoint"), false, true)
	return true


func _move_connection_endpoint_to_wire(
		connection: Dictionary,
		target_connection: Dictionary,
		split_position: Vector2
	) -> bool:
	var original: Dictionary = _wire_data(
		connection.get("from_node", &""), int(connection.get("from_port", -1)),
		connection.get("to_node", &""), int(connection.get("to_port", -1))
	)
	var target: Dictionary = _wire_data(
		target_connection.get("from_node", &""), int(target_connection.get("from_port", -1)),
		target_connection.get("to_node", &""), int(target_connection.get("to_port", -1))
	)
	if not current_circuit.has_connection(original["from_node"], original["from_port"], original["to_node"], original["to_port"]):
		return false
	if not current_circuit.has_connection(target["from_node"], target["from_port"], target["to_node"], target["to_port"]):
		return false
	var junction_id: StringName = _next_junction_id()
	var junction: LogicComponent = _new_junction(
		junction_id, _component_output_width(target["from_node"], target["from_port"])
	)
	var added: Array[Dictionary] = [
		_wire_data(target["from_node"], target["from_port"], junction_id, 0, target["color_index"]),
		_wire_data(junction_id, 0, target["to_node"], target["to_port"], target["color_index"]),
		_wire_data(junction_id, 0, original["to_node"], original["to_port"], original["color_index"]),
	]
	var trial: LogicCircuit = current_circuit.duplicate_circuit()
	trial.disconnect_ports(original["from_node"], original["from_port"], original["to_node"], original["to_port"])
	trial.disconnect_ports(target["from_node"], target["from_port"], target["to_node"], target["to_port"])
	trial.add_component(junction.duplicate_component())
	for wire: Dictionary in added:
		var diagnostic: Dictionary = trial.connect_ports_detailed(wire["from_node"], wire["from_port"], wire["to_node"], wire["to_port"])
		if not diagnostic.is_empty():
			status_label.text = _t(&"hardware.status.invalid_branch", [Localization.text_from_spec(diagnostic)])
			status_label.add_theme_color_override("font_color", BAD)
			return false
	_remove_visible_wire(original)
	_remove_visible_wire(target)
	_add_catalog_component(junction)
	var graph_position: Vector2 = _graph_position_from_local(split_position, Vector2(31.0, 17.0))
	layout_positions[junction_id] = graph_position
	_add_component_node(junction, graph_position)
	for wire: Dictionary in added:
		_add_visible_wire(wire)
	_push_history_action({
		"kind": &"move_endpoint_to_wire", "added": added, "removed": [original, target],
		"junction_ids": [junction_id],
	})
	_topology_changed(_t(&"hardware.status.endpoint_moved_to_wire"), false, true)
	return true


func _is_connection_compatible(from_node: StringName, from_port: int, to_node: StringName, to_port: int) -> bool:
	# Enumerating compatible ports is read-only; unrelated ports must not report errors.
	return not _editor_locked() and current_circuit.connection_diagnostic(from_node, from_port, to_node, to_port).is_empty()


func _is_hover_connection_valid(from_node: StringName, from_port: int, to_node: StringName, to_port: int) -> bool:
	# Native hover and custom preview drawing may query this repeatedly. The
	# endpoint shape is transient feedback; only a rejected release owns status.
	return _is_connection_compatible(from_node, from_port, to_node, to_port)


func _show_rejected_connection_diagnostic(from_node: StringName, from_port: int, to_node: StringName, to_port: int) -> void:
	if _editor_locked():
		return
	var diagnostic: Dictionary = current_circuit.connection_diagnostic(
		from_node, from_port, to_node, to_port
	)
	if not diagnostic.is_empty() and status_label != null:
		status_label.text = Localization.text_from_spec(diagnostic)
		status_label.add_theme_color_override("font_color", BAD)


func _on_connection_drag_started(from_node: StringName, from_port: int, is_output: bool) -> void:
	_cancel_component_placement(false)
	builtin_connection_drag_active = true
	graph.begin_builtin_connection_preview(from_node, from_port, is_output)
	status_label.text = _t(&"hardware.status.cable_active", [_t(&"hardware.port.input") if is_output else _t(&"hardware.port.output")])
	status_label.add_theme_color_override("font_color", ACCENT)


func _on_connection_drag_ended() -> void:
	builtin_connection_drag_active = false
	graph.end_builtin_connection_preview()
	_reset_component_feedback()
	if status_label.text in [
		_t(&"hardware.status.cable_active", [_t(&"hardware.port.input")]),
		_t(&"hardware.status.cable_active", [_t(&"hardware.port.output")]),
	]:
		status_label.text = _t(&"hardware.status.cable_released")
		status_label.add_theme_color_override("font_color", MUTED)


func _on_graph_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		_focus_graph_for_keyboard()
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE and _has_active_graph_gesture():
		_cancel_connection_drag()
		get_viewport().set_input_as_handled()


func _handle_graph_pan_key_event(event: InputEvent) -> bool:
	if not event is InputEventKey:
		return false
	var key_event := event as InputEventKey
	if key_event.keycode in [KEY_CTRL, KEY_META, KEY_ALT]:
		if key_event.pressed:
			graph_pan_keys.clear()
		return false
	var pan_key: Key = key_event.physical_keycode
	if pan_key not in [KEY_W, KEY_A, KEY_S, KEY_D]:
		pan_key = key_event.keycode
	if pan_key not in [KEY_W, KEY_A, KEY_S, KEY_D]:
		return false
	if not key_event.pressed:
		var was_active: bool = graph_pan_keys.has(pan_key)
		graph_pan_keys.erase(pan_key)
		return was_active
	if key_event.ctrl_pressed or key_event.meta_pressed or key_event.alt_pressed \
			or graph == null or not graph.is_visible_in_tree() or _view_navigation_locked() \
			or _keyboard_focus_accepts_text():
		graph_pan_keys.clear()
		return false
	graph_pan_keys[pan_key] = true
	if not key_event.echo:
		_cancel_component_placement(false)
		_focus_graph_for_keyboard()
		status_label.text = _t(&"hardware.status.view_moved")
		status_label.add_theme_color_override("font_color", MUTED)
	return true


func _focus_graph_for_keyboard() -> void:
	if graph == null or not graph.is_visible_in_tree():
		return
	graph.grab_focus()
	for key: Key in [KEY_W, KEY_A, KEY_S, KEY_D]:
		if Input.is_physical_key_pressed(key):
			graph_pan_keys[key] = true


func _handle_editor_shortcut(event: InputEvent) -> bool:
	if (
		not event is InputEventKey
		or not (event as InputEventKey).pressed
	):
		return false
	var key_event := event as InputEventKey
	if _keyboard_focus_accepts_text():
		return false
	# Official tests lock editing, but their advertised playback Step remains
	# available. The host's modal guard and text focus still own their input.
	if official_sequence_active and not hint_mode and not official_finish_requested \
			and key_event.keycode == KEY_F5 and not key_event.echo \
			and not key_event.ctrl_pressed and not key_event.meta_pressed and not key_event.alt_pressed and not key_event.shift_pressed:
		_step_playback()
		return true
	if _editor_locked():
		return false
	# Mac's physical Delete key is Backspace. Text fields retain normal editing.
	if key_event.keycode == KEY_BACKSPACE and not key_event.echo and not key_event.ctrl_pressed and not key_event.meta_pressed and not key_event.alt_pressed:
		_cancel_component_placement(false)
		_on_delete_nodes_request(_selected_node_ids(false))
		return true
	var editor_action: bool = (
		(key_event.ctrl_pressed or key_event.meta_pressed)
		and key_event.keycode in [KEY_Z, KEY_Y, KEY_A, KEY_X, KEY_C, KEY_V, KEY_F, KEY_E, KEY_R]
	) or key_event.keycode in [KEY_F4, KEY_F5, KEY_F6] \
		or (key_event.keycode >= KEY_1 and key_event.keycode <= KEY_9)
	if editor_action:
		_cancel_component_placement(false)
	if key_event.ctrl_pressed or key_event.meta_pressed:
		if key_event.echo:
			return false
		match key_event.keycode:
			KEY_Z:
				if key_event.shift_pressed:
					_redo_edit()
				else:
					_undo_wire()
				return true
			KEY_Y:
				_redo_edit()
				return true
			KEY_A:
				_select_all_nodes()
				return true
			KEY_X:
				_cut_selection()
				return true
			KEY_C:
				_copy_selection()
				return true
			KEY_V:
				_paste_selection()
				return true
			KEY_F:
				_color_hovered_wire(false)
				return true
			KEY_E:
				_color_hovered_wire(true)
				return true
			KEY_R:
				_sample_hovered_wire_color()
				return true
		return false
	if key_event.keycode >= KEY_1 and key_event.keycode <= KEY_9:
		_set_active_wire_color(int(key_event.keycode - KEY_1))
		return true
	match key_event.keycode:
		KEY_F4:
			_reset_current_simulation()
			return true
		KEY_F5:
			_step_playback()
			return true
		KEY_F6:
			_run_current_debug()
			return true
	return false


func _keyboard_focus_accepts_text() -> bool:
	if component_menu_button != null and component_menu_button.get_popup().visible:
		return true
	var focused: Control = get_viewport().gui_get_focus_owner()
	return focused != null and focused.is_visible_in_tree() \
		and (focused is LineEdit or focused is TextEdit)


func _focus_circuit(all_components: bool = false) -> void:
	if graph == null or not graph.is_visible_in_tree() or _view_navigation_locked():
		return
	var ids: Array[StringName] = []
	if not all_components:
		ids = _selected_node_ids(false)
	var selected: bool = not ids.is_empty()
	if ids.is_empty():
		ids.assign(component_nodes.keys())
	var bounds := Rect2()
	var has_bounds: bool = false
	for id: StringName in ids:
		var node: GraphNode = component_nodes.get(id)
		if node == null or not node.visible:
			continue
		var rect := Rect2(node.position_offset, node.size)
		bounds = bounds.merge(rect) if has_bounds else rect
		has_bounds = true
	if not has_bounds:
		return
	var view := Rect2(Vector2(42.0, 36.0), graph.size - Vector2(84.0, 72.0))
	# Reserve the occupied edge, without moving or closing the player's windows.
	for window: FloatingInstrumentPanel in desktop_windows.values():
		if window.minimized:
			continue
		if window.visible and window.position.x < graph.size.x * 0.25:
			var left: float = window.position.x + window.size.x + 24.0
			if graph.size.x - left > 400.0:
				view.position.x = maxf(view.position.x, left)
				view.size.x = graph.size.x - view.position.x - 42.0
	for window: FloatingInstrumentPanel in desktop_windows.values():
		if window.visible and not window.minimized and window.position.x > graph.size.x * 0.55:
			var right: float = window.position.x - 24.0
			if right - view.position.x > 240.0:
				view.size.x = minf(view.size.x,right-view.position.x)
	# A minimized title can be dragged to any edge. Keep framing inside the
	# existing viewport, using the largest clear side instead of always framing
	# below it (which puts the circuit offscreen for a bottom-edge title).
	for window: FloatingInstrumentPanel in desktop_windows.values():
		if not window.visible or not window.minimized:
			continue
		var obstruction: Rect2 = window.get_rect().grow(24.0)
		if not view.intersects(obstruction):
			continue
		var clear_sides: Array[Rect2] = [
			Rect2(view.position, Vector2(view.size.x, obstruction.position.y - view.position.y)),
			Rect2(Vector2(view.position.x, obstruction.end.y), Vector2(view.size.x, view.end.y - obstruction.end.y)),
			Rect2(view.position, Vector2(obstruction.position.x - view.position.x, view.size.y)),
			Rect2(Vector2(obstruction.end.x, view.position.y), Vector2(view.end.x - obstruction.end.x, view.size.y)),
		]
		var best_area: float = 0.0
		var clear_view: Rect2 = view
		for candidate: Rect2 in clear_sides:
			if candidate.size.x < 120.0 or candidate.size.y < 120.0:
				continue
			if candidate.get_area() > best_area:
				best_area = candidate.get_area()
				clear_view = candidate
		view = clear_view
	var zoom_cap: float = 1.5 if selected else 1.0
	if tutorial_coach != null and tutorial_coach.visible:
		# The guide is docked above the canvas; keep the first circuit large.
		zoom_cap = 1.45
	graph.zoom = clampf(minf(view.size.x / maxf(bounds.size.x, 1.0), view.size.y / maxf(bounds.size.y, 1.0)),
		graph.zoom_min, minf(graph.zoom_max, zoom_cap))
	graph.scroll_offset = bounds.get_center() * graph.zoom - view.get_center()
	automatic_view_zoom = graph.zoom
	automatic_view_scroll = graph.scroll_offset
	cpu_view_adjusted = false
	call_deferred("_record_automatic_view")
	graph.queue_signal_wire_redraw()
	_focus_graph_for_keyboard()
	status_label.text = _t(&"hardware.view.focused", [roundi(graph.zoom * 100.0)])
	status_label.add_theme_color_override("font_color", ACCENT)


func _record_automatic_view() -> void:
	# GraphEdit clamps its scroll after native layout has settled.
	await get_tree().process_frame
	await get_tree().process_frame
	automatic_view_zoom = graph.zoom
	automatic_view_scroll = graph.scroll_offset


func _wire_description(connection: Dictionary) -> String:
	if (level_completion_overlay != null and level_completion_overlay.visible) \
		or (terminology_handbook != null and terminology_handbook.is_open()):
		return ""
	var source: LogicComponent = component_catalog.get(StringName(connection.get("from_node", &"")))
	var target: LogicComponent = component_catalog.get(StringName(connection.get("to_node", &"")))
	if source == null or target == null:
		return ""
	var output: int = int(connection.get("from_port", 0))
	var input: int = int(connection.get("to_port", 0))
	return _t(&"hardware.wire.inspect", [
		source.output_width(output), source.display_name, String(source.output_port_name(output)),
		target.display_name, String(target.input_port_name(input))])


func _color_hovered_wire(whole_net: bool) -> void:
	if graph == null:
		return
	var hovered: Dictionary = graph.hovered_connection_snapshot()
	if hovered.is_empty():
		status_label.text = _t(&"hardware.wire_color.hover_required")
		status_label.add_theme_color_override("font_color", WARNING)
		return
	var members: Array[Dictionary] = []
	if whole_net:
		members = _connected_wire_net(hovered)
	else:
		members.append(_wire_data(
			StringName(hovered.get("from_node", &"")), int(hovered.get("from_port", 0)),
			StringName(hovered.get("to_node", &"")), int(hovered.get("to_port", 0))
		))
	var before: Array[Dictionary] = []
	var after: Array[Dictionary] = []
	for wire: Dictionary in members:
		var previous: int = int(wire.get("color_index", WirePaletteType.DEFAULT_INDEX))
		if previous == active_wire_color_index:
			continue
		before.append(wire.duplicate())
		var recolored: Dictionary = wire.duplicate()
		recolored["color_index"] = active_wire_color_index
		after.append(recolored)
		graph.set_connection_color_index(
			StringName(wire["from_node"]), int(wire["from_port"]),
			StringName(wire["to_node"]), int(wire["to_port"]), active_wire_color_index
		)
	if after.is_empty():
		status_label.text = _t(&"hardware.wire_color.unchanged")
		status_label.add_theme_color_override("font_color", MUTED)
		return
	_push_history_action({
		"kind": &"wire_color_net" if whole_net else &"wire_color_segment",
		"colors_before": before,
		"colors_after": after,
	})
	status_label.text = _t(
		&"hardware.wire_color.net_done" if whole_net else &"hardware.wire_color.segment_done",
		[after.size()]
	)
	status_label.add_theme_color_override("font_color", WirePaletteType.color(active_wire_color_index))


func _sample_hovered_wire_color() -> void:
	if graph == null:
		return
	var hovered: Dictionary = graph.hovered_connection_snapshot()
	if hovered.is_empty():
		status_label.text = _t(&"hardware.wire_color.hover_required")
		status_label.add_theme_color_override("font_color", WARNING)
		return
	_set_active_wire_color(graph.get_connection_color_index(
		StringName(hovered.get("from_node", &"")), int(hovered.get("from_port", 0)),
		StringName(hovered.get("to_node", &"")), int(hovered.get("to_port", 0))
	))


func _connected_wire_net(seed: Dictionary) -> Array[Dictionary]:
	var endpoints: Dictionary[String, bool] = {}
	_add_wire_endpoint(endpoints, StringName(seed.get("from_node", &"")), int(seed.get("from_port", 0)), true)
	_add_wire_endpoint(endpoints, StringName(seed.get("to_node", &"")), int(seed.get("to_port", 0)), false)
	var included: Dictionary[String, Dictionary] = {}
	var changed: bool = true
	while changed:
		changed = false
		for connection: Dictionary in graph.get_connection_list():
			var from_node := StringName(connection.get("from_node", &""))
			var from_port: int = int(connection.get("from_port", 0))
			var to_node := StringName(connection.get("to_node", &""))
			var to_port: int = int(connection.get("to_port", 0))
			var from_key: String = _wire_endpoint_key(from_node, from_port, true)
			var to_key: String = _wire_endpoint_key(to_node, to_port, false)
			if not endpoints.has(from_key) and not endpoints.has(to_key):
				continue
			var wire: Dictionary = _wire_data(from_node, from_port, to_node, to_port)
			var wire_key: String = _workbench_wire_id(wire)
			if not included.has(wire_key):
				included[wire_key] = wire
				changed = true
			var endpoint_count: int = endpoints.size()
			_add_wire_endpoint(endpoints, from_node, from_port, true)
			_add_wire_endpoint(endpoints, to_node, to_port, false)
			changed = changed or endpoints.size() != endpoint_count
	var result: Array[Dictionary] = []
	var keys: Array[String] = []
	for key: String in included:
		keys.append(key)
	keys.sort()
	for key: String in keys:
		result.append(included[key])
	return result


func _add_wire_endpoint(
		endpoints: Dictionary[String, bool],
		component_id: StringName,
		port: int,
		is_output: bool
	) -> void:
	endpoints[_wire_endpoint_key(component_id, port, is_output)] = true
	var component: LogicComponent = component_catalog.get(component_id)
	if component != null and component.is_routing_node():
		endpoints[_wire_endpoint_key(component_id, 0, false)] = true
		endpoints[_wire_endpoint_key(component_id, 0, true)] = true


func _wire_endpoint_key(component_id: StringName, port: int, is_output: bool) -> String:
	return "%s:%s:%d" % ["O" if is_output else "I", component_id, port]


func _update_graph_keyboard_pan(delta: float) -> void:
	if graph == null or not graph.is_visible_in_tree() or _view_navigation_locked() \
			or _keyboard_focus_accepts_text():
		graph_pan_keys.clear()
		return
	var direction := Vector2(
		float(graph_pan_keys.has(KEY_D)) - float(graph_pan_keys.has(KEY_A)),
		float(graph_pan_keys.has(KEY_S)) - float(graph_pan_keys.has(KEY_W))
	)
	_advance_graph_pan(delta, direction)


func _advance_graph_pan(delta: float, direction: Vector2) -> void:
	if graph == null or direction.is_zero_approx() or delta <= 0.0:
		return
	graph.scroll_offset += direction.normalized() * GRAPH_KEYBOARD_PAN_SPEED * delta


func _run_current_debug() -> void:
	match current_phase:
		&"tutorial", &"half_adder", &"prologue":
			_run_debug()
		&"sealed":
			_run_sealed_official()


func _reset_current_simulation() -> void:
	if official_sequence_active or hint_mode:
		return
	_clear_investigation_observations()
	_stop_playback()
	current_trace = null
	if current_phase == &"prologue":
		prologue_runtime_state.clear()
		prologue_prior_outputs.clear()
		prologue_live_result = null
		_prepare_component_playback_state({}, {})
		playback_initial_component_state_text.clear()
	live_state_key = ""
	_clear_signal_states()
	_schedule_live_refresh()
	animate_next_live_refresh = false
	_clear_debug_result()
	trace_caption_label.text = _t(&"hardware.trace.empty")
	pause_button.text = _t(&"hardware.trace.resume")
	_update_storage_monitor()
	status_label.text = _t(&"hardware.status.simulation_reset")
	status_label.add_theme_color_override("font_color", MUTED)


func _on_graph_node_selection_changed(_node: Node) -> void:
	_sync_selection_feedback()


func _on_selection_rectangle_applied(_changed_count: int, _selected_count: int) -> void:
	_sync_selection_feedback()
	_on_selection_count_changed()


func _sync_selection_feedback() -> void:
	for component_id: StringName in component_symbols:
		var symbol: CircuitComponentSymbol = component_symbols[component_id]
		var node: GraphNode = component_nodes.get(component_id)
		symbol.set_selection_active(node != null and node.selected)
	for component_id: StringName in component_row_labels:
		var node: GraphNode = component_nodes.get(component_id)
		var selected: bool = node != null and node.selected
		if node != null and node.has_node("ModuleHeading"):
			node.get_node("ModuleHeading").set_selection_active(selected)
		for row_variant: Variant in component_row_labels[component_id]:
			var row: Variant = row_variant
			if row != null:
				row.set_selection_active(selected)


func _on_selection_count_changed() -> void:
	var selected_count: int = _selected_node_ids(false).size()
	status_label.text = _t(&"hardware.status.selection_count", [selected_count])
	status_label.add_theme_color_override("font_color", ACCENT if selected_count > 0 else MUTED)


func _select_all_nodes() -> void:
	if graph == null or _editor_locked():
		return
	var all_ids: Array[StringName] = []
	for component_id: StringName in component_nodes:
		all_ids.append(component_id)
	all_ids.sort()
	_set_selected_ids(all_ids)
	status_label.text = _t(&"hardware.status.all_selected", [all_ids.size()])
	status_label.add_theme_color_override("font_color", ACCENT)


func _cut_selection() -> bool:
	if graph == null or _editor_locked():
		return false
	var selected_ids: Array[StringName] = _selected_node_ids(false)
	if not _copy_selection():
		return false
	var component_count_before: int = component_catalog.size()
	_on_delete_nodes_request(selected_ids)
	var removed_count: int = component_count_before - component_catalog.size()
	if removed_count <= 0:
		return false
	status_label.text = _t(&"hardware.status.selection_cut", [removed_count])
	status_label.add_theme_color_override("font_color", WARNING)
	return true


func _on_begin_node_move() -> void:
	if history_replaying or _editor_locked():
		return
	node_move_start_positions = _capture_node_positions()


func _on_end_node_move() -> void:
	if history_replaying or node_move_start_positions.is_empty():
		return
	var action: Dictionary = _position_action_from_snapshots(
		&"move_nodes", node_move_start_positions, _capture_node_positions()
	)
	node_move_start_positions.clear()
	if action.is_empty():
		return
	_push_history_action(action)
	status_label.text = _t(&"hardware.status.nodes_moved", [(action["positions_after"] as Dictionary).size()])
	status_label.add_theme_color_override("font_color", ACCENT)


func _copy_selection() -> bool:
	if graph == null or _editor_locked():
		return false
	var selected_ids: Array[StringName] = _selected_node_ids(true)
	if selected_ids.is_empty():
		status_label.text = _t(&"hardware.status.nothing_to_copy")
		status_label.add_theme_color_override("font_color", MUTED)
		return false
	clipboard_components.clear()
	clipboard_wires.clear()
	clipboard_paste_count = 0
	var selected_set: Dictionary[StringName, bool] = {}
	for component_id: StringName in selected_ids:
		selected_set[component_id] = true
		var component: LogicComponent = component_catalog[component_id]
		var node: GraphNode = component_nodes[component_id]
		clipboard_components.append({
			"component": component.duplicate_component(),
			"position": node.position_offset,
		})
	for connection: Dictionary in graph.get_connection_list():
		var from_node: StringName = connection.get("from_node", &"")
		var to_node: StringName = connection.get("to_node", &"")
		if selected_set.has(from_node) and selected_set.has(to_node):
			clipboard_wires.append(_wire_data(
				from_node, int(connection.get("from_port", -1)),
				to_node, int(connection.get("to_port", -1))
			))
	status_label.text = _t(&"hardware.status.selection_copied", [clipboard_components.size(), clipboard_wires.size()])
	status_label.add_theme_color_override("font_color", GOOD)
	return true


func _paste_selection() -> bool:
	if graph == null or _editor_locked():
		return false
	if clipboard_components.is_empty():
		status_label.text = _t(&"hardware.status.clipboard_empty")
		status_label.add_theme_color_override("font_color", MUTED)
		return false
	var previous_selection: Array[StringName] = _selected_node_ids(false)
	var id_map: Dictionary[StringName, StringName] = {}
	var added_entries: Array[Dictionary] = []
	var trial: LogicCircuit = current_circuit.duplicate_circuit()
	var offset: Vector2 = Vector2(42.0, 42.0) * float(clipboard_paste_count + 1)
	for entry: Dictionary in clipboard_components:
		var source: LogicComponent = entry.get("component")
		if source == null or source.fixed_terminal:
			continue
		var pasted: LogicComponent = source.duplicate_component()
		pasted.id = _next_pasted_component_id(source.id)
		pasted.signal_name = &""
		pasted.fixed_terminal = false
		if not trial.add_component(pasted.duplicate_component()):
			return false
		id_map[source.id] = pasted.id
		var source_position: Vector2 = entry.get("position", Vector2.ZERO)
		added_entries.append({
			"component": pasted,
			"position": source_position + offset,
		})
	var added_wires: Array[Dictionary] = []
	for wire: Dictionary in clipboard_wires:
		var old_from: StringName = wire.get("from_node", &"")
		var old_to: StringName = wire.get("to_node", &"")
		if not id_map.has(old_from) or not id_map.has(old_to):
			continue
		var mapped: Dictionary = _wire_data(
			id_map[old_from], int(wire.get("from_port", -1)),
			id_map[old_to], int(wire.get("to_port", -1)),
			int(wire.get("color_index", WirePaletteType.DEFAULT_INDEX))
		)
		var diagnostic: Dictionary = trial.connect_ports_detailed(
			mapped["from_node"], mapped["from_port"], mapped["to_node"], mapped["to_port"]
		)
		if not diagnostic.is_empty():
			status_label.text = _t(&"hardware.status.paste_failed", [Localization.text_from_spec(diagnostic)])
			status_label.add_theme_color_override("font_color", BAD)
			return false
		added_wires.append(mapped)
	if added_entries.is_empty():
		return false
	for entry: Dictionary in added_entries:
		var component: LogicComponent = entry["component"]
		var position: Vector2 = entry["position"]
		_add_catalog_component(component)
		layout_positions[component.id] = position
		_add_component_node(component, position)
	for wire: Dictionary in added_wires:
		_add_visible_wire(wire)
	clipboard_paste_count += 1
	var pasted_ids: Array[StringName] = []
	for entry: Dictionary in added_entries:
		pasted_ids.append((entry["component"] as LogicComponent).id)
	_set_selected_ids(pasted_ids)
	_push_history_action({
		"kind": &"paste", "added": added_wires, "removed": [],
		"added_components": added_entries,
		"selection_before": previous_selection,
		"selection_after": pasted_ids,
	})
	_topology_changed(_t(&"hardware.status.selection_pasted", [added_entries.size(), added_wires.size()]))
	return true


func _next_pasted_component_id(source_id: StringName) -> StringName:
	while true:
		pasted_component_counter += 1
		var candidate := StringName("%s_COPY_%03d" % [source_id, pasted_component_counter])
		if not component_catalog.has(candidate):
			return candidate
	return &""


func _selected_node_ids(copyable_only: bool) -> Array[StringName]:
	var ids: Array[StringName] = []
	for component_id: StringName in component_nodes:
		var node: GraphNode = component_nodes[component_id]
		var component: LogicComponent = component_catalog.get(component_id)
		if not node.selected or component == null:
			continue
		if copyable_only and component.fixed_terminal:
			continue
		ids.append(component_id)
	ids.sort()
	return ids


func _set_selected_ids(ids: Array[StringName]) -> void:
	var selected: Dictionary[StringName, bool] = {}
	for component_id: StringName in ids:
		selected[component_id] = true
	for component_id: StringName in component_nodes:
		(component_nodes[component_id] as GraphNode).selected = selected.has(component_id)
	_sync_selection_feedback()


func _select_component_with_connected_route_nodes(component_id: StringName, additive: bool = false) -> void:
	if graph == null or not component_catalog.has(component_id):
		return
	var selected: Dictionary[StringName, bool] = {}
	if additive:
		for selected_id: StringName in _selected_node_ids(false):
			selected[selected_id] = true
	selected[component_id] = true
	var visited: Dictionary[StringName, bool] = {component_id: true}
	var frontier: Array[StringName] = [component_id]
	while not frontier.is_empty():
		var current_id: StringName = frontier.pop_front()
		for connection: Dictionary in graph.get_connection_list():
			var neighbor: StringName = &""
			if StringName(connection.get("from_node", &"")) == current_id:
				neighbor = StringName(connection.get("to_node", &""))
			elif StringName(connection.get("to_node", &"")) == current_id:
				neighbor = StringName(connection.get("from_node", &""))
			if neighbor.is_empty() or visited.has(neighbor):
				continue
			var neighbor_component: LogicComponent = component_catalog.get(neighbor)
			if neighbor_component == null or not neighbor_component.is_routing_node():
				continue
			visited[neighbor] = true
			selected[neighbor] = true
			frontier.append(neighbor)
	var selected_ids: Array[StringName] = []
	for selected_id: StringName in selected:
		selected_ids.append(selected_id)
	selected_ids.sort()
	_set_selected_ids(selected_ids)
	status_label.text = _t(&"hardware.status.component_route_selected", [selected_ids.size()])
	status_label.add_theme_color_override("font_color", ACCENT)


func _local_point_hits_port(node: GraphNode, point: Vector2, radius: float) -> bool:
	# A nearby component's padding must not start a body drag over a visible port.
	return not graph._port_at(node.get_transform() * point, radius * graph.zoom).is_empty()


func _push_history_action(action: Dictionary) -> void:
	if history_replaying or action.is_empty():
		return
	var stored: Dictionary = action.duplicate(true)
	stored["added"] = _duplicate_wire_entries(action.get("added", []))
	stored["removed"] = _duplicate_wire_entries(action.get("removed", []))
	var added_components: Array[Dictionary] = _duplicate_component_entries(action.get("added_components", []))
	if added_components.is_empty():
		var added_ids: Dictionary[StringName, bool] = {}
		var legacy_id: StringName = action.get("junction_id", &"")
		if not legacy_id.is_empty():
			added_ids[legacy_id] = true
		for junction_variant: Variant in action.get("junction_ids", []):
			added_ids[StringName(junction_variant)] = true
		var sorted_ids: Array[StringName] = []
		for component_id: StringName in added_ids:
			sorted_ids.append(component_id)
		sorted_ids.sort()
		for component_id: StringName in sorted_ids:
			var component: LogicComponent = component_catalog.get(component_id)
			var node: GraphNode = component_nodes.get(component_id)
			if component == null:
				continue
			added_components.append({
				"component": component.duplicate_component(),
				"position": node.position_offset if node != null else layout_positions.get(component_id, Vector2.ZERO),
			})
	stored["added_components"] = added_components
	var removed_components: Array[Dictionary] = _duplicate_component_entries(action.get("removed_components", []))
	var legacy_removed: LogicComponent = action.get("removed_component")
	if removed_components.is_empty() and legacy_removed != null:
		removed_components.append({
			"component": legacy_removed.duplicate_component(),
			"position": action.get("removed_position", Vector2.ZERO),
		})
	stored["removed_components"] = removed_components
	stored["positions_before"] = (action.get("positions_before", {}) as Dictionary).duplicate()
	stored["positions_after"] = (action.get("positions_after", {}) as Dictionary).duplicate()
	stored["colors_before"] = _duplicate_wire_entries(action.get("colors_before", []))
	stored["colors_after"] = _duplicate_wire_entries(action.get("colors_after", []))
	if action.has("selection_before"):
		stored["selection_before"] = (action.get("selection_before", []) as Array).duplicate()
	else:
		stored.erase("selection_before")
	if action.has("selection_after"):
		stored["selection_after"] = (action.get("selection_after", []) as Array).duplicate()
	else:
		stored.erase("selection_after")
	wire_history.append(stored)
	redo_history.clear()
	if not current_level_id.is_empty():
		var counts: Dictionary = {"operation":String(stored.get("kind",&"edit")),"added_wires":stored.added.size(),"removed_wires":stored.removed.size(),"added_components":0,"removed_components":0,"explicit_wire_deletes":0,"incident_wire_removals":0}
		for entry: Dictionary in added_components:
			if entry.component.kind != LogicComponent.KIND_JUNCTION: counts.added_components+=1
		for entry: Dictionary in removed_components:
			if entry.component.kind != LogicComponent.KIND_JUNCTION: counts.removed_components+=1
		if counts.operation in ["delete_component","delete_selection"]:
			counts.incident_wire_removals=stored.removed.size()
		elif counts.operation in ["disconnect","erase_stroke","clear_wires"]:
			counts.explicit_wire_deletes=stored.removed.size()
		# Branches and endpoint moves replace edges but are not explicit erasures.
		# Undo/redo bypass this authority point and remain separate actions.
		PlaytestData.record_modification(&"hardware_foundations",current_level_id,&"hardware",counts)
	_queue_workbench_save()


func _duplicate_wire_entries(source: Array) -> Array[Dictionary]:
	var copies: Array[Dictionary] = []
	for wire_variant: Variant in source:
		if wire_variant is Dictionary:
			copies.append((wire_variant as Dictionary).duplicate())
	return copies


func _duplicate_component_entries(source: Array) -> Array[Dictionary]:
	var copies: Array[Dictionary] = []
	for entry_variant: Variant in source:
		if not entry_variant is Dictionary:
			continue
		var entry := entry_variant as Dictionary
		var component: LogicComponent = entry.get("component")
		if component == null:
			continue
		copies.append({
			"component": component.duplicate_component(),
			"position": entry.get("position", Vector2.ZERO),
		})
	return copies


func _apply_history_action(action: Dictionary, forward: bool) -> bool:
	if graph == null:
		return false
	history_replaying = true
	var changed: bool = false
	var wires_to_remove: Array = action.get("removed", []) if forward else action.get("added", [])
	for wire: Dictionary in wires_to_remove:
		if current_circuit.has_connection(wire["from_node"], wire["from_port"], wire["to_node"], wire["to_port"]):
			changed = _remove_visible_wire(wire) or changed
	var components_to_remove: Array = action.get("removed_components", []) if forward else action.get("added_components", [])
	for entry: Dictionary in components_to_remove:
		var component: LogicComponent = entry.get("component")
		if component != null and component_catalog.has(component.id):
			changed = _remove_component_internal(component.id) or changed
	var components_to_restore: Array = action.get("added_components", []) if forward else action.get("removed_components", [])
	var sorted_restore: Array[Dictionary] = _duplicate_component_entries(components_to_restore)
	sorted_restore.sort_custom(func(left: Dictionary, right: Dictionary) -> bool:
		return String((left["component"] as LogicComponent).id) < String((right["component"] as LogicComponent).id)
	)
	for entry: Dictionary in sorted_restore:
		var component: LogicComponent = entry["component"]
		if component_catalog.has(component.id):
			continue
		var position: Vector2 = entry.get("position", Vector2.ZERO)
		_add_catalog_component(component)
		layout_positions[component.id] = position
		_add_component_node(component, position)
		changed = true
	var wires_to_add: Array = action.get("added", []) if forward else action.get("removed", [])
	for wire: Dictionary in wires_to_add:
		if not current_circuit.has_connection(wire["from_node"], wire["from_port"], wire["to_node"], wire["to_port"]):
			changed = _add_visible_wire(wire) or changed
	var positions: Dictionary = action.get("positions_after", {}) if forward else action.get("positions_before", {})
	for component_variant: Variant in positions:
		var component_id := StringName(component_variant)
		var node: GraphNode = component_nodes.get(component_id)
		if node == null:
			continue
		var position: Vector2 = positions[component_variant]
		if node.position_offset.is_equal_approx(position):
			continue
		node.position_offset = position
		changed = true
	var colors: Array = action.get("colors_after", []) if forward else action.get("colors_before", [])
	for wire: Dictionary in colors:
		if not current_circuit.has_connection(
			StringName(wire.get("from_node", &"")), int(wire.get("from_port", 0)),
			StringName(wire.get("to_node", &"")), int(wire.get("to_port", 0))
		):
			continue
		graph.set_connection_color_index(
			StringName(wire.get("from_node", &"")), int(wire.get("from_port", 0)),
			StringName(wire.get("to_node", &"")), int(wire.get("to_port", 0)),
			int(wire.get("color_index", WirePaletteType.DEFAULT_INDEX))
		)
		changed = true
	var selection_key: String = "selection_after" if forward else "selection_before"
	if action.has(selection_key):
		var selected_ids: Array[StringName] = []
		for id_variant: Variant in action.get(selection_key, []):
			selected_ids.append(StringName(id_variant))
		_set_selected_ids(selected_ids)
	history_replaying = false
	graph.queue_signal_wire_redraw()
	return changed


func _history_action_changes_topology(action: Dictionary) -> bool:
	return (
		not (action.get("added", []) as Array).is_empty()
		or not (action.get("removed", []) as Array).is_empty()
		or not (action.get("added_components", []) as Array).is_empty()
		or not (action.get("removed_components", []) as Array).is_empty()
	)


func _after_history_replay(action: Dictionary, message: String) -> void:
	if _history_action_changes_topology(action):
		_clear_investigation_observations()
		_stop_playback()
		current_trace = null
		_mark_trace_stale()
		if current_phase in [&"half_adder", &"prologue"]:
			_invalidate_official_evidence(message)
			if current_level_id == &"cpu":
				_refresh_cpu_stage()
		else:
			if current_phase == &"tutorial":
				_update_tutorial_goal()
			status_label.text = message
			status_label.add_theme_color_override("font_color", ACCENT)
	else:
		status_label.text = message
		status_label.add_theme_color_override("font_color", ACCENT)
	_sync_selection_feedback()
	_queue_workbench_save()


func _capture_node_positions() -> Dictionary:
	var positions: Dictionary = {}
	var ids: Array[StringName] = []
	for component_id: StringName in component_nodes:
		ids.append(component_id)
	ids.sort()
	for component_id: StringName in ids:
		positions[component_id] = (component_nodes[component_id] as GraphNode).position_offset
	return positions


func _position_action_from_snapshots(kind: StringName, before: Dictionary, after: Dictionary) -> Dictionary:
	var changed_before: Dictionary = {}
	var changed_after: Dictionary = {}
	var ids: Array[StringName] = []
	for component_variant: Variant in before:
		var component_id := StringName(component_variant)
		if after.has(component_id):
			ids.append(component_id)
	ids.sort()
	for component_id: StringName in ids:
		var old_position: Vector2 = before[component_id]
		var new_position: Vector2 = after[component_id]
		if old_position.is_equal_approx(new_position):
			continue
		changed_before[component_id] = old_position
		changed_after[component_id] = new_position
	if changed_before.is_empty():
		return {}
	return {
		"kind": kind, "added": [], "removed": [],
		"positions_before": changed_before,
		"positions_after": changed_after,
	}


func _undo_wire() -> void:
	if _editor_locked():
		return
	while not wire_history.is_empty():
		var action: Dictionary = wire_history.pop_back()
		if not _apply_history_action(action, false):
			continue
		redo_history.append(action)
		PlaytestData.record_action(&"hardware_foundations",current_level_id,&"undo",{"operation":action.get("kind","")})
		_after_history_replay(action, _t(&"hardware.status.action_undone"))
		return
	status_label.text = _t(&"hardware.status.nothing_to_undo")
	status_label.add_theme_color_override("font_color", MUTED)


func _redo_edit() -> void:
	if _editor_locked():
		return
	while not redo_history.is_empty():
		var action: Dictionary = redo_history.pop_back()
		if not _apply_history_action(action, true):
			continue
		wire_history.append(action)
		PlaytestData.record_action(&"hardware_foundations",current_level_id,&"redo",{"operation":action.get("kind","")})
		_after_history_replay(action, _t(&"hardware.status.action_redone"))
		return
	status_label.text = _t(&"hardware.status.nothing_to_redo")
	status_label.add_theme_color_override("font_color", MUTED)


func _clear_wires() -> void:
	if graph == null or _editor_locked():
		return
	var connections: Array[Dictionary] = graph.get_connection_list()
	if connections.is_empty():
		status_label.text = _t(&"hardware.status.already_no_wires")
		return
	_clear_investigation_observations()
	var action: Dictionary = {
		"kind": &"clear_wires",
		"added": [],
		"removed": [],
		"removed_components": [],
	}
	for connection: Dictionary in connections:
		_append_removed_wire(action, _wire_data(
			connection["from_node"], int(connection["from_port"]),
			connection["to_node"], int(connection["to_port"])
		))
	var junction_ids: Array[StringName] = []
	for component_id: StringName in component_catalog:
		var component: LogicComponent = component_catalog[component_id]
		if component.is_routing_node():
			junction_ids.append(component_id)
	junction_ids.sort()
	for junction_id: StringName in junction_ids:
		var junction: LogicComponent = component_catalog[junction_id]
		var node: GraphNode = component_nodes.get(junction_id)
		(action["removed_components"] as Array).append({
			"component": junction.duplicate_component(),
			"position": node.position_offset if node != null else layout_positions.get(junction_id, Vector2.ZERO),
		})
	for connection: Dictionary in connections:
		_remove_visible_wire(_wire_data(
			connection["from_node"], int(connection["from_port"]),
			connection["to_node"], int(connection["to_port"])
		))
	for junction_id: StringName in junction_ids:
		_remove_junction_component(junction_id)
	_push_history_action(action)
	_stop_playback()
	current_trace = null
	_mark_trace_stale()
	status_label.text = _t(&"hardware.status.all_wires_removed")
	status_label.add_theme_color_override("font_color", WARNING)
	if current_phase == &"tutorial":
		tutorial_removed_wire = true
		_update_tutorial_checklist()
	else:
		_invalidate_official_evidence(_t(&"hardware.status.topology_cleared"))
		if current_level_id == &"cpu":
			_refresh_cpu_stage()


func _cancel_connection_drag() -> void:
	_finish_component_body_drag(false)
	var placement_was_armed: bool = not armed_component_template_key.is_empty()
	if graph != null:
		if builtin_connection_drag_active:
			graph.force_connection_drag_end()
			builtin_connection_drag_active = false
		graph.end_builtin_connection_preview()
		graph.cancel_branch_drag()
		graph.cancel_endpoint_move()
		graph.cancel_selection_drag()
	_cancel_component_placement(false)
	status_label.text = _t(
		&"hardware.status.component_placement_cancelled"
		if placement_was_armed
		else &"hardware.status.drag_cancelled"
	)
	status_label.add_theme_color_override("font_color", MUTED)
	_reset_component_feedback()


func _on_delete_nodes_request(nodes: Array[StringName]) -> void:
	if _editor_locked():
		return
	var removed_count: int = 0
	var protected_any: bool = false
	var action: Dictionary = {
		"kind": &"delete_selection", "added": [], "removed": [],
		"removed_components": [],
		"selection_before": _selected_node_ids(false),
		"selection_after": [],
	}
	var sorted_nodes: Array[StringName] = nodes.duplicate()
	sorted_nodes.sort()
	for component_id: StringName in sorted_nodes:
		var component: LogicComponent = component_catalog.get(component_id)
		if component == null:
			continue
		if component.fixed_terminal:
			protected_any = true
			continue
		if _delete_component_into_action(component_id, action, false):
			removed_count += 1
	if removed_count == 0:
		status_label.text = _t(&"hardware.status.test_bench_terminal_protected") if protected_any else _t(&"hardware.status.nothing_selected_delete")
		status_label.add_theme_color_override("font_color", MUTED)
		return
	_push_history_action(action)
	_topology_changed(_t(&"hardware.status.components_removed", [removed_count]), false, true)


func _on_component_gui_input(event: InputEvent, component_id: StringName) -> void:
	if not event is InputEventMouseButton:
		return
	var mouse_event := event as InputEventMouseButton
	if _editor_locked():
		if mouse_event.pressed and mouse_event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var zoom_factor := 1.1 if mouse_event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.1
			graph.zoom = clampf(graph.zoom * zoom_factor, graph.zoom_min, graph.zoom_max)
			get_viewport().set_input_as_handled()
			return
		if mouse_event.button_index == MOUSE_BUTTON_LEFT and mouse_event.pressed:
			var locked_node: GraphNode = component_nodes.get(component_id)
			if locked_node != null and not _local_point_hits_port(locked_node, mouse_event.position, 28.0):
				_show_component_inspector(component_id)
				get_viewport().set_input_as_handled()
		return
	if mouse_event.pressed:
		_focus_graph_for_keyboard()
	if not armed_component_template_key.is_empty() and mouse_event.pressed:
		_cancel_component_placement(false)
		if mouse_event.button_index == MOUSE_BUTTON_RIGHT:
			get_viewport().set_input_as_handled()
			return
	if (
		mouse_event.button_index == MOUSE_BUTTON_LEFT
		and mouse_event.pressed
		and mouse_event.double_click
	):
		var double_clicked_node: GraphNode = component_nodes.get(component_id)
		if double_clicked_node == null or _local_point_hits_port(double_clicked_node, mouse_event.position, 28.0):
			return
		_select_component_with_connected_route_nodes(component_id, mouse_event.shift_pressed)
		get_viewport().set_input_as_handled()
		return
	if mouse_event.button_index == MOUSE_BUTTON_LEFT and mouse_event.pressed:
		var pressed_node: GraphNode = component_nodes.get(component_id)
		if pressed_node == null or _local_point_hits_port(pressed_node, mouse_event.position, 28.0):
			return
		if mouse_event.shift_pressed:
			pressed_node.selected = not pressed_node.selected
			_sync_selection_feedback()
			_on_selection_count_changed()
			get_viewport().set_input_as_handled()
			return
		if not pressed_node.selected:
			_set_selected_ids([component_id])
		body_drag_component_id = component_id
		body_drag_pointer_origin = pressed_node.get_global_transform() * mouse_event.position
		body_drag_positions = _capture_node_positions()
		body_drag_moved = false
		_on_begin_node_move()
		get_viewport().set_input_as_handled()
		return
	# Right-button erasing is handled once by CircuitGraphEdit's precise visual
	# hit test. A second rectangular node handler made transparent padding erase.


func _handle_component_body_drag_global_input(event: InputEvent) -> bool:
	if body_drag_component_id.is_empty():
		return false
	if event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		# Native Mac motion may omit the mask while Godot still tracks the press.
		if (motion.button_mask & MOUSE_BUTTON_MASK_LEFT) == 0 and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			_finish_component_body_drag()
			return false
		var graph_delta: Vector2 = (motion.position - body_drag_pointer_origin) / graph.zoom
		body_drag_moved = body_drag_moved or graph_delta.length() >= 3.0
		for component_variant: Variant in body_drag_positions:
			var component_id := StringName(component_variant)
			var node: GraphNode = component_nodes.get(component_id)
			if node == null or not node.selected:
				continue
			var position: Vector2 = body_drag_positions[component_variant] + graph_delta
			if graph.snapping_enabled:
				var snap_distance: float = float(graph.snapping_distance)
				position = Vector2(
					snappedf(position.x, snap_distance),
					snappedf(position.y, snap_distance)
				)
			node.position_offset = position
		graph.queue_signal_wire_redraw()
		return true
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.button_index == MOUSE_BUTTON_LEFT and not mouse_event.pressed:
			_finish_component_body_drag()
			# Native GUI input must clear the GraphNode's captured mouse press.
			return false
	return false


func _finish_component_body_drag(inspect_click: bool = true) -> void:
	if body_drag_component_id.is_empty():
		return
	var clicked_component_id: StringName = body_drag_component_id
	var inspect_after_release: bool = inspect_click and not body_drag_moved
	body_drag_component_id = &""
	body_drag_positions.clear()
	body_drag_moved = false
	_on_end_node_move()
	for component_id: StringName in component_nodes:
		layout_positions[component_id] = (component_nodes[component_id] as GraphNode).position_offset
	graph.queue_signal_wire_redraw()
	if inspect_after_release:
		_show_component_inspector(clicked_component_id)


func _delete_component_with_history(component_id: StringName, allow_fixed_terminal: bool = false) -> bool:
	var component: LogicComponent = component_catalog.get(component_id)
	if component == null or (component.fixed_terminal and not allow_fixed_terminal):
		return false
	var display_name: String = _component_display_name(component)
	var action: Dictionary = {
		"kind": &"delete_component",
		"added": [],
		"removed": [],
		"removed_components": [],
	}
	if not _delete_component_into_action(component_id, action, allow_fixed_terminal):
		return false
	_push_history_action(action)
	_topology_changed(_t(&"hardware.status.component_removed", [display_name]), false, true)
	return true


func _delete_component_into_action(
		component_id: StringName,
		action: Dictionary,
		allow_fixed_terminal: bool
	) -> bool:
	var component: LogicComponent = component_catalog.get(component_id)
	if component == null or (component.fixed_terminal and not allow_fixed_terminal):
		return false
	var node: GraphNode = component_nodes.get(component_id)
	var snapshot: LogicComponent = component.duplicate_component()
	var position: Vector2 = node.position_offset if node != null else layout_positions.get(component_id, Vector2.ZERO)
	for connection: Dictionary in graph.get_connection_list():
		if connection["from_node"] == component_id or connection["to_node"] == component_id:
			_append_removed_wire(action, _wire_data(
				connection["from_node"], int(connection["from_port"]),
				connection["to_node"], int(connection["to_port"])
			))
	var removed_components: Array = action.get("removed_components", [])
	removed_components.append({"component": snapshot, "position": position})
	action["removed_components"] = removed_components
	return _remove_component_internal(component_id)


func _append_removed_wire(action: Dictionary, wire: Dictionary) -> void:
	var removed_wires: Array = action.get("removed", [])
	for existing: Dictionary in removed_wires:
		if (
			existing.get("from_node", &"") == wire.get("from_node", &"")
			and int(existing.get("from_port", -1)) == int(wire.get("from_port", -1))
			and existing.get("to_node", &"") == wire.get("to_node", &"")
			and int(existing.get("to_port", -1)) == int(wire.get("to_port", -1))
		):
			return
	removed_wires.append(wire.duplicate())
	action["removed"] = removed_wires


func _wire_data(
		from_node: StringName,
		from_port: int,
		to_node: StringName,
		to_port: int,
		color_index: int = -1
	) -> Dictionary:
	var resolved_color: int = color_index
	if resolved_color < 0:
		resolved_color = graph.get_connection_color_index(from_node, from_port, to_node, to_port) \
			if graph != null and graph.is_node_connected(from_node, from_port, to_node, to_port) \
			else active_wire_color_index
	return {
		"from_node": from_node,
		"from_port": from_port,
		"to_node": to_node,
		"to_port": to_port,
		"color_index": WirePaletteType.normalized_index(resolved_color),
	}


func _add_visible_wire(wire: Dictionary) -> bool:
	var error: String = current_circuit.connect_ports(
		wire["from_node"], int(wire["from_port"]), wire["to_node"], int(wire["to_port"])
	)
	if not error.is_empty():
		push_error("Visible wire commit rejected: %s" % error)
		return false
	graph.connect_node(wire["from_node"], int(wire["from_port"]), wire["to_node"], int(wire["to_port"]))
	graph.set_connection_color_index(
		wire["from_node"], int(wire["from_port"]), wire["to_node"], int(wire["to_port"]),
		int(wire.get("color_index", active_wire_color_index))
	)
	return true


func _remove_visible_wire(wire: Dictionary) -> bool:
	if not current_circuit.disconnect_ports(
		wire["from_node"], int(wire["from_port"]), wire["to_node"], int(wire["to_port"])
	):
		return false
	graph.disconnect_node(wire["from_node"], int(wire["from_port"]), wire["to_node"], int(wire["to_port"]))
	graph.remove_connection_presentation(
		wire["from_node"], int(wire["from_port"]), wire["to_node"], int(wire["to_port"])
	)
	return true


func _remove_junction_component(junction_id: StringName) -> bool:
	var component: LogicComponent = component_catalog.get(junction_id)
	if component == null or not component.is_routing_node():
		return false
	return _remove_component_internal(junction_id)


func _remove_component_internal(component_id: StringName) -> bool:
	if not component_catalog.has(component_id):
		return false
	for connection: Dictionary in graph.get_connection_list():
		if connection["from_node"] == component_id or connection["to_node"] == component_id:
			_remove_visible_wire(_wire_data(
				connection["from_node"], int(connection["from_port"]),
				connection["to_node"], int(connection["to_port"])
			))
	current_circuit.remove_component(component_id)
	component_catalog.erase(component_id)
	layout_positions.erase(component_id)
	component_state_labels.erase(component_id)
	component_idle_state_text.erase(component_id)
	component_symbols.erase(component_id)
	var node: GraphNode = component_nodes.get(component_id)
	component_nodes.erase(component_id)
	if node != null:
		graph.remove_child(node)
		node.queue_free()
	return true


func _next_junction_id() -> StringName:
	while true:
		junction_counter += 1
		var candidate := StringName("JUNCTION_%03d" % junction_counter)
		if not component_catalog.has(candidate):
			return candidate
	return &""


func _new_junction(component_id: StringName, width: int) -> LogicComponent:
	return LogicComponentType.new(
		component_id, LogicComponentType.KIND_JUNCTION, "WIRE NODE", &"", false,
		[], [], [], [], {"width": clampi(width, 1, 32)}
	)


func _editor_locked() -> bool:
	return official_sequence_active or hint_mode or sealing \
		or current_phase in [&"sealed", &"campaign", &"prologue_complete"]


func _seal_navigation_busy() -> bool:
	if not sealing: return false
	status_label.text = _t(&"hardware.status.sealing")
	status_label.add_theme_color_override("font_color", PURPLE)
	return true


func _view_navigation_locked() -> bool:
	return sealing or current_phase in [&"campaign", &"prologue_complete"]


func _component_output_width(component_id: StringName, port: int) -> int:
	var component: LogicComponent = component_catalog.get(component_id)
	return component.output_width(port) if component != null else 1


func _component_port_width(component_id: StringName, port: int, is_output: bool) -> int:
	var component: LogicComponent = component_catalog.get(component_id)
	if component == null:
		return 1
	return component.output_width(port) if is_output else component.input_width(port)


func _graph_position_from_local(local_position: Vector2, half_size: Vector2) -> Vector2:
	return graph.graph_position_for_local_pointer(local_position, half_size * 2.0)


func _schedule_live_refresh() -> void:
	if graph == null or _editor_locked() or live_refresh_queued:
		return
	live_refresh_queued = true
	call_deferred("_refresh_live_signals")


func _refresh_live_signals() -> void:
	live_refresh_queued = false
	if graph == null or _editor_locked():
		return
	if current_phase in [&"campaign", &"prologue_complete"]:
		return
	if current_phase == &"prologue":
		_refresh_prologue_live_signals()
		return
	var circuit: LogicCircuit = _circuit_from_graph()
	var external_inputs: Dictionary[StringName, bool] = _current_live_inputs()
	var next_key: String = circuit.canonical_signature() + "|" + _input_value_signature(external_inputs)
	if live_state != null and next_key == live_state_key:
		return
	current_circuit = circuit
	live_state = CircuitAnalyzerType.new().analyze(circuit, external_inputs)
	live_state_key = next_key
	live_analysis_count += 1
	_update_live_diagnostics(live_state)
	var should_animate: bool = animate_next_live_refresh
	animate_next_live_refresh = false
	if should_animate and live_state.is_valid():
		var trace: CircuitTrace = CircuitSimulatorType.new().evaluate(circuit, external_inputs)
		if trace.is_valid() and not trace.events.is_empty():
			_play_trace(trace)
			return
	_apply_live_state(live_state)


func _refresh_prologue_live_signals() -> void:
	var circuit: LogicCircuit = _circuit_from_graph()
	var external_inputs: Dictionary = _current_prologue_inputs()
	var next_key: String = circuit.canonical_signature() + "|" + _variant_input_signature(external_inputs)
	if prologue_live_result != null and next_key == live_state_key:
		return
	current_circuit = circuit
	prologue_live_result = prologue_simulator.evaluate(
		circuit, external_inputs, prologue_prior_outputs, prologue_runtime_state,
		bool(current_level_definition.get("allow_feedback", false))
	)
	live_state_key = next_key
	live_analysis_count += 1
	_update_prologue_live_diagnostics(prologue_live_result)
	var should_animate: bool = animate_next_live_refresh
	animate_next_live_refresh = false
	if should_animate and prologue_live_result.is_valid() and not prologue_live_result.events.is_empty():
		_play_prologue_events(prologue_live_result.events, prologue_live_result)
		return
	_apply_prologue_live_result(prologue_live_result, false)


func _variant_input_signature(values: Dictionary) -> String:
	var keys: Array[String] = []
	for key: Variant in values:
		keys.append(String(key))
	keys.sort()
	var parts := PackedStringArray()
	for key: String in keys:
		parts.append("%s=%s" % [key, values.get(StringName(key), values.get(key, 0))])
	return ";".join(parts)


func _apply_prologue_live_result(
		result: PrologueSimulationResult,
		update_persistent_state: bool = true
	) -> void:
	if result == null or graph == null:
		return
	for connection: Dictionary in graph.get_connection_list():
		var from_node := StringName(connection.get("from_node", &""))
		var from_port: int = int(connection.get("from_port", -1))
		var component: LogicComponent = component_catalog.get(from_node)
		var value: DigitalValue = result.output_value(
			from_node, from_port, component.output_width(from_port) if component != null else 1
		)
		graph.set_connection_signal_state(
			from_node, from_port, StringName(connection.get("to_node", &"")),
			int(connection.get("to_port", -1)), _digital_logic_state(value)
		)
	for component_id: StringName in component_catalog:
		var component: LogicComponent = component_catalog[component_id]
		var inputs: Array[DigitalValue] = []
		var outputs: Array[DigitalValue] = []
		for port: int in range(component.input_count()):
			inputs.append(result.input_value(component_id, port, component.input_width(port)))
		for port: int in range(component.output_count()):
			outputs.append(result.output_value(component_id, port, component.output_width(port)))
		_set_component_digital_port_states(component_id, outputs, inputs)
	if update_persistent_state:
		_update_component_state_readouts(result)
	graph.queue_redraw()


func _update_component_state_readouts(result: PrologueSimulationResult) -> void:
	if result == null:
		return
	for component_id: StringName in component_state_labels:
		var component: LogicComponent = component_catalog.get(component_id)
		var label: Label = component_state_labels.get(component_id)
		if component == null or label == null:
			continue
		var text: String = _t(&"hardware.storage.component.uninitialized")
		match component.kind:
			LogicComponentType.KIND_SR_LATCH:
				text = _t(&"hardware.storage.component.latch", [
					result.output_value(component_id, 0, 1).display_text(),
					result.output_value(component_id, 1, 1).display_text(),
				])
			LogicComponentType.KIND_REGISTER1, LogicComponentType.KIND_REGISTER4:
				text = _t(&"hardware.storage.component.register", [
					result.output_value(component_id, 0, component.output_width(0)).display_text()
				])
			LogicComponentType.KIND_RAM2X4:
				var memories: Dictionary = result.runtime_state.get("ram", {})
				var raw: Array = memories.get(component_id, [0, 0])
				var m0: int = int(raw[0]) if raw.size() > 0 else 0
				var m1: int = int(raw[1]) if raw.size() > 1 else 0
				text = _t(&"hardware.storage.component.ram", [
					DigitalValueType.known(4, m0).display_text(),
					DigitalValueType.known(4, m1).display_text(),
				])
			LogicComponentType.KIND_TINY_COMPUTER:
				text = _t(&"hardware.storage.component.computer", [
					result.output_value(component_id, 0, 4).display_text(),
					result.output_value(component_id, 1, 4).display_text(),
				])
		component_idle_state_text[component_id] = text
		label.text = text
		label.add_theme_color_override("font_color", PURPLE)


func _set_component_digital_port_states(
		component_id: StringName,
		outputs: Array[DigitalValue],
		inputs: Array[DigitalValue]
	) -> void:
	var symbol: CircuitComponentSymbol = component_symbols.get(component_id)
	var node: GraphNode = component_nodes.get(component_id)
	if node == null:
		return
	if symbol != null:
		var input_bits: Array[bool] = []
		var input_known: Array[bool] = []
		for value: DigitalValue in inputs:
			input_bits.append(value.is_known() and value.value != 0)
			input_known.append(value.is_known())
		var first_output: DigitalValue = outputs[0] if not outputs.is_empty() else DigitalValueType.high_z()
		var terminal_value: DigitalValue = first_output if symbol.component_kind in [&"input", &"constant"] else inputs[0] if not inputs.is_empty() else null
		symbol.set_signal_state(
			first_output.is_known(), first_output.is_known() and first_output.value != 0,
			input_bits, input_known,
			terminal_value.display_text() if terminal_value != null and terminal_value.width > 1 else "",
			terminal_value.value if terminal_value != null and terminal_value.is_known() else 0
		)
	for port: int in range(node.get_input_port_count()):
		var value: DigitalValue = inputs[port] if port < inputs.size() else DigitalValueType.low()
		node.set_slot_color_left(node.get_input_port_slot(port), _signal_color(_digital_logic_state(value)))
	for port: int in range(node.get_output_port_count()):
		var value: DigitalValue = outputs[port] if port < outputs.size() else DigitalValueType.high_z()
		node.set_slot_color_right(node.get_output_port_slot(port), _signal_color(_digital_logic_state(value)))


func _digital_logic_state(value: DigitalValue) -> int:
	if value == null or not value.is_known():
		return LogicSignalType.HIGH_Z
	return LogicSignalType.HIGH if value.value != 0 else LogicSignalType.LOW


func _update_prologue_live_diagnostics(result: PrologueSimulationResult) -> void:
	if result == null:
		return
	if not result.errors.is_empty():
		var messages := PackedStringArray()
		for index: int in range(result.errors.size()):
			messages.append(
				Localization.text_from_spec(result.error_specs[index])
				if index < result.error_specs.size() else result.errors[index]
			)
		diagnostics_label.text = _t(&"hardware.live.invalid", [" ".join(messages)])
		diagnostics_label.add_theme_color_override("font_color", BAD)
		return
	diagnostics_label.text = _t(&"hardware.prologue.live.summary", [
		result.settle_ticks, current_circuit.wires.size()
	])
	diagnostics_label.add_theme_color_override("font_color", MUTED)


func _current_live_inputs() -> Dictionary[StringName, bool]:
	var values: Dictionary[StringName, bool] = {}
	var ids: Array[StringName] = []
	for component_id: StringName in component_catalog:
		ids.append(component_id)
	ids.sort()
	for component_id: StringName in ids:
		var component: LogicComponent = component_catalog[component_id]
		if component.kind != LogicComponentType.KIND_INPUT or component.signal_name.is_empty():
			continue
		if component.signal_name == &"A" and input_a_button != null and is_instance_valid(input_a_button):
			values[component.signal_name] = input_a_button.button_pressed
		elif component.signal_name == &"B" and input_b_button != null and is_instance_valid(input_b_button):
			values[component.signal_name] = input_b_button.button_pressed
		else:
			values[component.signal_name] = false
	return values


func _input_value_signature(values: Dictionary[StringName, bool]) -> String:
	var names: Array[StringName] = []
	for input_name: StringName in values:
		names.append(input_name)
	names.sort()
	var parts: PackedStringArray = []
	for input_name: StringName in names:
		parts.append("%s=%d" % [input_name, int(values[input_name])])
	return ";".join(parts)


func _apply_live_state(state: CircuitLiveStateType) -> void:
	if state == null or graph == null:
		return
	for connection: Dictionary in graph.get_connection_list():
		var from_node: StringName = connection.get("from_node", &"")
		var from_port: int = int(connection.get("from_port", -1))
		graph.set_connection_signal_state(
			from_node, from_port,
			StringName(connection.get("to_node", &"")), int(connection.get("to_port", -1)),
			state.output_state(from_node, from_port)
		)
	for component_id: StringName in component_catalog:
		var component: LogicComponent = component_catalog[component_id]
		var input_states: Array[int] = []
		for input_port: int in range(component.input_count()):
			input_states.append(state.input_state(component_id, input_port))
		var output_state: int = state.output_state(component_id) if component.output_count() > 0 else LogicSignalType.HIGH_Z
		_set_component_port_states(component_id, output_state, input_states)
	graph.queue_redraw()


func _update_live_diagnostics(state: CircuitLiveStateType) -> void:
	if diagnostics_label == null or state == null:
		return
	if not state.errors.is_empty():
		var errors: PackedStringArray = []
		for index: int in range(state.errors.size()):
			errors.append(Localization.text_from_spec(state.error_specs[index]))
		diagnostics_label.text = _t(&"hardware.live.invalid", [" ".join(errors)])
		diagnostics_label.add_theme_color_override("font_color", BAD)
		return
	if current_phase == &"half_adder" and graph.get_connection_list().is_empty():
		diagnostics_label.text = _t(&"hardware.challenge.ready_unwired")
		diagnostics_label.add_theme_color_override("font_color", MUTED)
		return
	var high_count: int = 0
	var low_count: int = 0
	var high_z_count: int = 0
	for component_id: StringName in component_catalog:
		var component: LogicComponent = component_catalog[component_id]
		for input_port: int in range(component.input_count()):
			var input_state: int = state.input_state(component_id, input_port)
			if input_state == LogicSignalType.HIGH:
				high_count += 1
			elif input_state == LogicSignalType.LOW:
				low_count += 1
			else:
				high_z_count += 1
		for output_port: int in range(component.output_count()):
			var output_state: int = state.output_state(component_id, output_port)
			if output_state == LogicSignalType.HIGH:
				high_count += 1
			elif output_state == LogicSignalType.LOW:
				low_count += 1
			else:
				high_z_count += 1
	diagnostics_label.text = _t(&"hardware.live.summary", [high_count, low_count, high_z_count])
	diagnostics_label.add_theme_color_override("font_color", MUTED)


func _topology_changed(message: String, created: bool = true, removed: bool = false) -> void:
	guide_view_pristine = false
	if is_instance_valid(journey_context): journey_context.draft_changed()
	_clear_investigation_observations()
	_stop_playback()
	current_trace = null
	_mark_trace_stale()
	if current_phase == &"tutorial":
		tutorial_created_wire = tutorial_created_wire or created
		tutorial_removed_wire = tutorial_removed_wire or removed
		if created and tutorial_removed_wire:
			tutorial_reconnected_wire = true
		_update_tutorial_checklist()
		status_label.text = message
		status_label.add_theme_color_override("font_color", GOOD if created else WARNING)
	else:
		_invalidate_official_evidence(message)
		if current_level_id == &"cpu":
			_refresh_cpu_stage()


func _mark_trace_stale() -> void:
	if board_has_explicit_run:
		_clear_debug_result()
	trace_caption_label.text = _t(&"hardware.trace.topology_changed" if board_has_explicit_run else &"hardware.trace.empty")
	diagnostics_label.text = _t(&"hardware.diagnostics.awaiting_run" if board_has_explicit_run else &"hardware.diagnostics.empty")
	_schedule_live_refresh()


func _auto_layout() -> void:
	if _editor_locked():
		return
	var before: Dictionary = _capture_node_positions()
	history_replaying = true
	for component_id: StringName in component_nodes:
		if layout_positions.has(component_id):
			(component_nodes[component_id] as GraphNode).position_offset = layout_positions[component_id]
	history_replaying = false
	var action: Dictionary = _position_action_from_snapshots(&"auto_layout", before, _capture_node_positions())
	if not action.is_empty():
		_push_history_action(action)
	status_label.text = _t(&"hardware.status.auto_layout")
	status_label.add_theme_color_override("font_color", ACCENT)
	graph.scroll_offset = Vector2.ZERO


func _restore_graph_view_after_layout() -> void:
	var target_graph: GraphEdit = graph
	await get_tree().process_frame
	if graph == null or graph != target_graph or current_phase == &"sealed":
		return
	for component_id: StringName in component_nodes:
		if layout_positions.has(component_id):
			(component_nodes[component_id] as GraphNode).position_offset = layout_positions[component_id]
	if not hint_mode and not pending_hint_player_view.is_empty():
		var view: Dictionary = pending_hint_player_view
		pending_hint_player_view = {}
		# Rebuilt labels/toolbars must settle before restoring the user's windows.
		await get_tree().process_frame
		await get_tree().process_frame
		if graph == target_graph and current_level_id == view.level and not hint_mode:
			_restore_player_view(view)
		return
	graph.scroll_offset = Vector2.ZERO
	# Keep every starting terminal away from the wire-drag edge-pan zone.
	# Fit the view only; preserve saved positions and existing port geometry.
	if current_phase == &"prologue" and not hint_mode:
		var extent := Vector2.ONE
		for node: GraphNode in component_nodes.values():
			extent = extent.max(node.position_offset + node.size)
		var available: Vector2 = (graph.size - Vector2(70.0, 70.0)).max(Vector2.ONE)
		graph.zoom = minf(graph.zoom, clampf(minf(available.x / extent.x, available.y / extent.y), graph.zoom_min, graph.zoom_max))
	# Hint return skips the briefing, but still restores the open tool windows.
	# Fit after their containers settle so output sockets cannot sit underneath them.
	if not hint_mode and not mission_briefing_active and current_phase in [&"tutorial", &"half_adder", &"prologue"]:
		call_deferred("_focus_after_briefing")


func _on_test_input_toggled(_pressed: bool, _input_name: StringName) -> void:
	if is_instance_valid(journey_context): journey_context.draft_changed()
	if official_sequence_active:
		return
	_stop_playback()
	current_trace = null
	if current_phase in [&"tutorial", &"half_adder"]:
		_clear_debug_result()
		trace_caption_label.text = _t(&"hardware.trace.empty")
	if current_phase == &"half_adder":
		_clear_mismatch_markers()
	_update_input_button_text()
	live_state_key = ""
	animate_next_live_refresh = true
	_schedule_live_refresh()
	if current_phase == &"tutorial":
		tutorial_changed_input = true
		_update_tutorial_checklist()
	PlaytestData.record_action(&"hardware_foundations", current_level_id, &"test_input_changed")
	status_label.text = _t(&"hardware.status.input_changed")
	status_label.add_theme_color_override("font_color", ACCENT)


func _update_input_button_text() -> void:
	if input_a_button != null:
		_update_signal_control(input_a_button, "A")
	if input_b_button != null:
		_update_signal_control(input_b_button, "B")


func _update_signal_control(toggle: CheckButton, signal_name: String) -> void:
	toggle.text = str(int(toggle.button_pressed))
	toggle.tooltip_text = _t(&"hardware.test_bench.signal.tooltip", [signal_name, int(toggle.button_pressed)])
	toggle.queue_redraw()


func _run_debug() -> void:
	if official_sequence_active:
		return
	guide_view_pristine = false
	guided_debug_ran = true
	if is_instance_valid(journey_context): journey_context.measurement_recorded()
	if current_phase in [&"prologue", &"prologue_complete"]:
		_run_prologue_debug()
		return
	board_has_explicit_run = true
	PlaytestData.record_action(&"hardware_foundations",current_level_id,&"debug_run")
	var a: bool = input_a_button.button_pressed
	var b: bool = input_b_button.button_pressed
	if current_phase == &"sealed":
		var sealed_trace: CircuitTrace = sealed_half_adder.evaluate(a, b)
		_show_debug_result(sealed_trace, "HalfAdder")
		_play_trace(sealed_trace)
		return
	var circuit: LogicCircuit = _circuit_from_graph()
	current_circuit = circuit
	var trace: CircuitTrace = HalfAdderTestBenchType.new().run_debug(circuit, a, b)
	_show_debug_result(trace, _t(&"hardware.result.lamp") if current_phase == &"tutorial" else _t(&"hardware.result.actual"))
	_play_trace(trace)
	if current_phase == &"half_adder":
		call_deferred("_ensure_bench_control_visible", debug_result_label)
	if current_phase == &"tutorial" and trace.is_valid() and trace.outputs.has(&"LAMP"):
		tutorial_valid_run = true
		_update_tutorial_checklist()


func _show_debug_result(trace: CircuitTrace, prefix: String) -> void:
	if not trace.is_valid():
		var error_text: String = _trace_error_text(trace, 0)
		debug_result_label.text = _t(&"hardware.result.cannot_run", [error_text])
		debug_result_label.add_theme_color_override("font_color", BAD)
		status_label.text = _t(&"hardware.status.circuit_incomplete", [_trace_errors_text(trace)])
		status_label.add_theme_color_override("font_color", BAD)
		return
	var status_color: Color = GOOD
	if current_phase == &"tutorial":
		var lamp_value: bool = trace.outputs.get(&"LAMP", false)
		debug_result_label.text = _t(&"hardware.result.single", [prefix, int(lamp_value)])
		debug_result_label.add_theme_color_override("font_color", SIGNAL_HIGH if lamp_value else SIGNAL_LOW)
	elif current_phase == &"half_adder":
		status_color = GOOD if _show_half_adder_case_result(trace, _selected_case_index()) else BAD
		if trace.outputs.has(&"SUM") and trace.outputs.has(&"CARRY"):
			_record_guided_case(input_a_button.button_pressed, input_b_button.button_pressed,
				trace.outputs[&"SUM"], trace.outputs[&"CARRY"], true)
	else:
		var sum_value: bool = trace.outputs.get(&"SUM", false)
		var carry_value: bool = trace.outputs.get(&"CARRY", false)
		debug_result_label.text = _t(&"hardware.result.half_adder", [prefix, int(sum_value), int(carry_value)])
		debug_result_label.add_theme_color_override("font_color", GOOD)
	status_label.text = _t(&"hardware.status.debug_complete")
	status_label.add_theme_color_override("font_color", status_color)


func _clear_debug_result() -> void:
	if not is_instance_valid(debug_result_label):
		return
	var label_key: StringName = &"hardware.prologue.outputs_empty"
	match current_phase:
		&"tutorial": label_key = &"hardware.practice.lamp_empty"
		&"half_adder": label_key = &"hardware.cases.actual_empty"
		&"sealed": label_key = &"hardware.sealed.result_empty"
	debug_result_label.text = _t(label_key)
	debug_result_label.add_theme_color_override("font_color", MUTED)


func _show_half_adder_case_result(trace: CircuitTrace, index: int) -> bool:
	if not trace.is_valid() or not trace.outputs.has(&"SUM") or not trace.outputs.has(&"CARRY"):
		_clear_debug_result()
		return false
	var expected: Dictionary = HalfAdderTestBenchType.OFFICIAL_CASES[index]
	var actual_sum: bool = trace.outputs[&"SUM"]
	var actual_carry: bool = trace.outputs[&"CARRY"]
	var passed: bool = actual_sum == bool(expected.SUM) and actual_carry == bool(expected.CARRY)
	var actual_text: String = _t(&"hardware.result.half_adder", [
		_t(&"hardware.result.actual"), int(actual_sum), int(actual_carry),
	])
	debug_result_label.text = "%s · %s" % [actual_text, _t(&"outcome.pass" if passed else &"outcome.fail")]
	if not passed:
		debug_result_label.text += "\n" + _t(&"hardware.cases.expected_outputs", [int(expected.SUM), int(expected.CARRY)])
	debug_result_label.add_theme_color_override("font_color", GOOD if passed else BAD)
	return passed


func _run_official() -> void:
	if is_instance_valid(journey_context): journey_context.measurement_recorded()
	if official_sequence_active:
		return
	if current_phase == &"prologue":
		_run_prologue_official()
		return
	if current_phase != &"half_adder":
		return
	var circuit: LogicCircuit = _circuit_from_graph()
	current_circuit = circuit
	_begin_official_sequence(&"half_adder", circuit)


func _begin_official_sequence(kind: StringName, circuit: LogicCircuit) -> void:
	preload("res://src/ui/ui_cue.gd").play(self, &"run")
	guide_view_pristine = false
	board_has_explicit_run = true
	_clear_investigation_observations()
	_cancel_official_sequence()
	official_passed = false
	passing_topology_signature = ""
	official_report.clear()
	prologue_report.clear()
	official_sequence_active = true
	finish_official_button.disabled = false
	finish_official_button.show()
	official_sequence_kind = kind
	official_sequence_index = 0
	official_sequence_circuit = circuit.duplicate_circuit()
	official_sequence_results.clear()
	official_sequence_pending_result.clear()
	official_sequence_runtime_state.clear()
	official_sequence_prior_outputs.clear()
	official_sequence_previous_storage_state = _storage_initial_state_text() \
		if kind == &"prologue" and _is_storage_level() else ""
	if seal_button != null:
		seal_button.disabled = true
	if kind == &"half_adder":
		input_a_button.disabled = true
		input_b_button.disabled = true
		_clear_debug_result()
	_reset_official_case_rows()
	_start_next_official_case()


func _start_next_official_case() -> void:
	if not official_sequence_active:
		return
	var total: int = HalfAdderTestBenchType.OFFICIAL_CASES.size() \
		if official_sequence_kind == &"half_adder" \
		else (current_level_definition.get("official_steps", []) as Array).size()
	if official_sequence_index >= total:
		_finish_official_sequence()
		return
	if official_button != null and is_instance_valid(official_button):
		official_button.disabled = true
		official_button.text = _t(&"hardware.cases.official_running", [
			official_sequence_index + 1, total,
		])
	status_label.text = _t(&"hardware.status.official_case_running", [
		official_sequence_index + 1, total,
	])
	status_label.add_theme_color_override("font_color", ACCENT)
	if official_sequence_kind == &"half_adder":
		_start_half_adder_official_case()
	else:
		_start_prologue_official_case()
	# Keep the original simulation and deferred case-completion path; only the
	# presentation wait is omitted after an explicit request for all results.
	if official_sequence_active and official_finish_requested:
		_finish_playback()


func _finish_official_playback() -> void:
	if not official_sequence_active or official_finish_requested or hint_mode:
		return
	official_finish_requested = true
	finish_official_button.disabled = true
	_finish_playback()


func _start_half_adder_official_case() -> void:
	var official_case: Dictionary = HalfAdderTestBenchType.OFFICIAL_CASES[official_sequence_index]
	_display_half_adder_inputs(official_case)
	var label: Label = official_case_labels[official_sequence_index]
	label.text = _t(&"hardware.cases.row_running")
	label.add_theme_color_override("font_color", ACCENT)
	call_deferred("_ensure_bench_control_visible", label)
	var trace: CircuitTrace = HalfAdderTestBenchType.new().run_debug(
		official_sequence_circuit,
		bool(official_case["A"]), bool(official_case["B"])
	)
	var actual_sum: Variant = trace.outputs.get(&"SUM", null)
	var actual_carry: Variant = trace.outputs.get(&"CARRY", null)
	var case_passed: bool = trace.is_valid() and actual_sum != null and actual_carry != null \
		and bool(actual_sum) == bool(official_case["SUM"]) \
		and bool(actual_carry) == bool(official_case["CARRY"])
	official_sequence_pending_result = {
		"A": bool(official_case["A"]),
		"B": bool(official_case["B"]),
		"expected_sum": bool(official_case["SUM"]),
		"expected_carry": bool(official_case["CARRY"]),
		"actual_sum": actual_sum,
		"actual_carry": actual_carry,
		"passed": case_passed,
		"trace": trace,
	}
	_play_trace(trace)
	if not playback_running:
		_queue_official_case_completion()


func _start_prologue_official_case() -> void:
	var steps: Array = current_level_definition.get("official_steps", [])
	var authored_step: Dictionary = steps[official_sequence_index]
	var case_inputs: String = _official_step_inputs_text(authored_step)
	var label: Label = prologue_case_labels[official_sequence_index]
	label.text = _t(&"hardware.prologue.case.running", [
		official_sequence_index + 1, case_inputs,
	])
	if _is_storage_level():
		label.text += "\n" + _t(&"hardware.storage.case.plan", [
			_storage_action_text(authored_step.get("inputs", {}))
		])
	label.add_theme_color_override("font_color", ACCENT)
	call_deferred("_ensure_bench_control_visible", label)
	var case_report: Dictionary = prologue_simulator.run_sequence(
		official_sequence_circuit,
		[authored_step],
		bool(current_level_definition.get("allow_feedback", false)),
		official_sequence_runtime_state,
		official_sequence_prior_outputs
	)
	official_sequence_runtime_state = case_report.get("runtime_state", {}).duplicate(true)
	official_sequence_prior_outputs = case_report.get("prior_outputs", {}).duplicate(true)
	prologue_runtime_state = official_sequence_runtime_state.duplicate(true)
	prologue_prior_outputs = official_sequence_prior_outputs.duplicate(true)
	var step_result: Dictionary = {}
	var reported_steps: Array = case_report.get("steps", [])
	if not reported_steps.is_empty():
		step_result = reported_steps[0]
	official_sequence_pending_result = {
		"step": step_result,
		"report": case_report,
	}
	var result: PrologueSimulationResult = case_report.get("final_result")
	prologue_live_result = result
	if result != null:
		_play_prologue_events(
			case_report.get("events", []), result,
			case_report.get("initial_runtime_state", {}),
			case_report.get("initial_prior_outputs", {})
		)
	if result == null or not playback_running:
		_queue_official_case_completion()


func _queue_official_case_completion() -> void:
	if not official_sequence_active or official_sequence_completion_queued:
		return
	official_sequence_completion_queued = true
	call_deferred("_complete_official_case", official_sequence_generation)


func _complete_official_case(generation: int) -> void:
	if generation != official_sequence_generation:
		return
	official_sequence_completion_queued = false
	if not official_sequence_active or official_sequence_pending_result.is_empty():
		return
	if official_sequence_kind == &"half_adder":
		_reveal_half_adder_official_case()
	else:
		_reveal_prologue_official_case()
	official_sequence_results.append(official_sequence_pending_result)
	official_sequence_pending_result = {}
	official_sequence_index += 1
	_start_next_official_case()


func _reveal_half_adder_official_case() -> void:
	var result: Dictionary = official_sequence_pending_result
	var actual_sum: Variant = result.get("actual_sum")
	var actual_carry: Variant = result.get("actual_carry")
	var actual_text: String = "S— C—" if actual_sum == null or actual_carry == null \
		else "S%d C%d" % [int(actual_sum), int(actual_carry)]
	var label: Label = official_case_labels[official_sequence_index]
	label.text = _t(&"hardware.cases.row_result", [
		actual_text, _t(&"outcome.pass") if bool(result["passed"]) else _t(&"outcome.fail"),
	])
	if not bool(result["passed"]):
		label.text += "\n" + _t(&"hardware.cases.expected_outputs", [
			int(result["expected_sum"]), int(result["expected_carry"]),
		])
		call_deferred("_ensure_bench_control_visible", label)
	label.add_theme_color_override("font_color", GOOD if bool(result["passed"]) else BAD)
	if actual_sum != null and actual_carry != null:
		_record_guided_case(bool(result["A"]), bool(result["B"]), bool(actual_sum), bool(actual_carry), false)


func _reveal_prologue_official_case() -> void:
	var step: Dictionary = official_sequence_pending_result.get("step", {})
	var actual: Dictionary = {}
	for comparison: Dictionary in step.get("comparisons", []):
		actual[comparison["name"]] = comparison["actual"]
	var label: Label = prologue_case_labels[official_sequence_index]
	label.text = _t(&"hardware.prologue.case.result", [
		official_sequence_index + 1,
		_official_step_inputs_text(step),
		_format_digital_values(actual),
		_t(&"outcome.pass") if bool(step.get("passed", false)) else _t(&"outcome.fail"),
	])
	if _is_storage_level():
		var step_result: PrologueSimulationResult = step.get("result")
		var next_storage_state: String = _storage_state_text(
			step_result, step_result.runtime_state if step_result != null else {}
		)
		label.text += "\n" + _t(&"hardware.storage.case.transition", [
			_storage_action_text(step.get("inputs", {})),
			official_sequence_previous_storage_state,
			next_storage_state,
		])
		official_sequence_previous_storage_state = next_storage_state
	label.add_theme_color_override(
		"font_color", GOOD if bool(step.get("passed", false)) else BAD
	)

	if current_level_id == &"alu":
		alu_case_outcomes[official_sequence_index] = bool(step.get("passed", false))
		_refresh_alu_groups(official_sequence_index / 8)


func _finish_official_sequence() -> void:
	var kind: StringName = official_sequence_kind
	var circuit: LogicCircuit = official_sequence_circuit
	var results: Array[Dictionary] = official_sequence_results.duplicate()
	_cancel_official_sequence()
	if kind == &"prologue":
		_finish_prologue_official_sequence(circuit)
		return
	var all_passed: bool = results.size() == HalfAdderTestBenchType.OFFICIAL_CASES.size()
	var first_failed_trace: CircuitTrace
	for result: Dictionary in results:
		all_passed = all_passed and bool(result.get("passed", false))
		if first_failed_trace == null and not bool(result.get("passed", false)):
			first_failed_trace = result.get("trace")
	official_report = {"passed": all_passed, "cases": results}
	official_passed = all_passed
	PlaytestData.record_official_run(
		&"hardware_foundations", current_level_id, all_passed,
		PlaytestData.circuit_run_details(results,circuit.canonical_signature(),JSON.stringify(HalfAdderTestBenchType.OFFICIAL_CASES).sha256_text())
	)
	preload("res://src/ui/ui_cue.gd").play(self, &"met" if official_passed else &"fail")
	passing_topology_signature = circuit.canonical_signature() if official_passed else ""
	if official_passed:
		seal_button.disabled = false
		seal_button.text = _t(&"hardware.seal.verified_button")
		status_label.text = _t(&"hardware.status.official_pass")
		status_label.add_theme_color_override("font_color", GOOD)
		level_completion_overlay.present_seal_ready(
			current_level_id,
			_level_display_name(current_level_id),
			_t(&"hardware.completion.ready_to_seal", ["HalfAdder"]),
			_t(&"hardware.completion.chapter"),
			&"hardware_foundations",
			_t(&"hardware.seal.verified_button"),
			_t(&"hardware.prologue.continue_next"),
			_t(&"hardware.prologue.back_map")
		)
	else:
		seal_button.disabled = true
		var first_error: String = ""
		if first_failed_trace != null and not first_failed_trace.errors.is_empty():
			first_error = "  ·  " + _trace_error_text(first_failed_trace, 0)
		status_label.text = _t(&"hardware.status.official_fail") + first_error
		status_label.add_theme_color_override("font_color", BAD)
		_select_first_failed_case(results)


func _clear_mismatch_markers() -> void:
	for marker: Label in mismatch_markers:
		if is_instance_valid(marker): marker.queue_free()
	mismatch_markers.clear()
	selected_result_case = -1
	for label: Label in official_case_labels + prologue_case_labels:
		if is_instance_valid(label): label.remove_theme_stylebox_override("normal")


func _connect_case_row(label: Label, index: int) -> void:
	label.mouse_filter = Control.MOUSE_FILTER_STOP
	label.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	label.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_show_recorded_case(index)
	)


func _select_first_failed_case(results: Array) -> void:
	for index: int in range(results.size()):
		if not bool(results[index].get("passed", false)):
			_show_recorded_case(index)
			return


func _show_recorded_case(index: int) -> void:
	if official_sequence_active or _editor_locked(): return
	var half: bool = current_phase == &"half_adder"
	var cases: Array = official_report.get("cases", []) if half else prologue_report.get("steps", [])
	if index < 0 or index >= cases.size(): return
	_stop_playback()
	_clear_mismatch_markers()
	selected_result_case = index
	var result: Dictionary = cases[index]
	if half:
		_display_half_adder_inputs(result)
		current_trace = result.trace
		_show_half_adder_case_result(current_trace, index)
		_apply_trace_signal_states(current_trace)
		_mark_output_mismatch(&"SUM_OUT", result.actual_sum, result.expected_sum)
		_mark_output_mismatch(&"CARRY_OUT", result.actual_carry, result.expected_carry)
	else:
		var recorded: PrologueSimulationResult = result.get("result")
		if recorded != null:
			prologue_live_result = recorded
			_apply_prologue_live_result(recorded)
			debug_result_label.text = _t(&"hardware.prologue.debug.result", [_format_digital_values(recorded.observed_values)])
		for comparison: Dictionary in result.get("comparisons", []):
			for id: StringName in component_catalog:
				var component: LogicComponent = component_catalog[id]
				if component.is_observer() and component.signal_name == StringName(comparison.name):
					_mark_output_mismatch(id, comparison.actual, comparison.expected)
	var labels: Array = official_case_labels if half else prologue_case_labels
	for row: int in range(labels.size()):
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.5, 0.8, 0.9, 0.16) if row == index else Color.TRANSPARENT
		labels[row].add_theme_stylebox_override("normal", style)
	call_deferred("_ensure_bench_control_visible", labels[index])


func _display_half_adder_inputs(input_case: Dictionary) -> void:
	input_a_button.set_pressed_no_signal(bool(input_case.A))
	input_b_button.set_pressed_no_signal(bool(input_case.B))
	_update_input_button_text()


func _mark_output_mismatch(id: StringName, actual: Variant, expected: Variant) -> void:
	var actual_text: String = actual.display_text() if actual is DigitalValue else (str(int(actual)) if actual != null else "?")
	var expected_text: String = expected.display_text() if expected is DigitalValue else str(int(expected))
	if actual_text == expected_text: return
	var node: GraphNode = component_nodes.get(id)
	if node == null: return
	var marker := Label.new()
	marker.text = _t(&"hardware.case.canvas_mismatch", [actual_text, expected_text])
	marker.add_theme_font_size_override("font_size", UiTypographyType.CAPTION_SIZE)
	marker.add_theme_color_override("font_color", BAD)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("101725")
	style.border_color = BAD
	style.set_border_width_all(2)
	style.content_margin_left = 6.0
	style.content_margin_right = 6.0
	marker.add_theme_stylebox_override("normal", style)
	node.add_child(marker)
	marker.position = Vector2(0.0, node.size.y + 4.0)
	mismatch_markers.append(marker)
	_set_node_style(id, BAD, true)


func _cancel_official_sequence() -> void:
	if official_sequence_kind == &"half_adder":
		input_a_button.disabled = false
		input_b_button.disabled = false
	official_sequence_generation += 1
	official_sequence_active = false
	official_finish_requested = false
	if is_instance_valid(finish_official_button):
		finish_official_button.disabled = true
		finish_official_button.hide()
	official_sequence_kind = &""
	official_sequence_index = 0
	official_sequence_circuit = null
	official_sequence_results.clear()
	official_sequence_pending_result.clear()
	official_sequence_runtime_state.clear()
	official_sequence_prior_outputs.clear()
	official_sequence_previous_storage_state = ""
	official_sequence_completion_queued = false
	if official_button != null and is_instance_valid(official_button):
		official_button.disabled = false
		official_button.text = _t(&"hardware.cases.run_official")


func _reset_official_case_rows() -> void:
	_clear_mismatch_markers()
	alu_case_outcomes.clear()
	_refresh_alu_groups()
	for index: int in range(official_case_labels.size()):
		var label: Label = official_case_labels[index]
		if label == null or not is_instance_valid(label):
			continue
		label.text = _t(&"hardware.cases.row_not_run")
		label.add_theme_color_override("font_color", MUTED)
	var steps: Array = current_level_definition.get("official_steps", [])
	for index: int in range(prologue_case_labels.size()):
		if index >= steps.size():
			continue
		var step: Dictionary = steps[index]
		var label: Label = prologue_case_labels[index]
		if label == null or not is_instance_valid(label):
			continue
		label.text = _t(&"hardware.prologue.case.not_run", [
			index + 1, _official_step_inputs_text(step),
		])
		if _is_storage_level():
			label.text += "\n" + _t(&"hardware.storage.case.plan", [
				_storage_action_text(step.get("inputs", {}))
			])
		label.add_theme_color_override("font_color", MUTED)


func _official_step_inputs_text(step: Dictionary) -> String:
	var case_inputs: String = _format_value_dictionary(step.get("inputs", {}))
	var label_key := StringName(step.get("label_key", &""))
	if not label_key.is_empty():
		case_inputs = "%s · %s" % [_t(label_key), case_inputs]
	return case_inputs


func _ensure_bench_control_visible(label: Label) -> void:
	# Result text can add a line; scroll using the container's updated height.
	await get_tree().process_frame
	if not is_instance_valid(label) or not is_instance_valid(side_box) or not side_box.is_ancestor_of(label):
		return
	if current_level_id == &"alu":
		_refresh_alu_groups(prologue_case_labels.find(label) / 8)
	var scroll := side_box.get_parent() as ScrollContainer
	if scroll != null:
		scroll.ensure_control_visible(label)


func _run_prologue_debug() -> void:
	if current_level_definition.is_empty():
		return
	board_has_explicit_run = true
	PlaytestData.record_action(&"hardware_foundations",current_level_id,&"debug_run")
	var circuit: LogicCircuit = _circuit_from_graph()
	current_circuit = circuit
	var report: Dictionary = prologue_simulator.run_sequence(
		circuit,
		[{"inputs": _current_prologue_inputs(), "expected": {}}],
		bool(current_level_definition.get("allow_feedback", false)),
		prologue_runtime_state,
		prologue_prior_outputs
	)
	prologue_runtime_state = report.get("runtime_state", {}).duplicate(true)
	prologue_prior_outputs = report.get("prior_outputs", {}).duplicate(true)
	var result: PrologueSimulationResult = report.get("final_result")
	prologue_live_result = result
	if result == null or not result.is_valid():
		var message: String = _prologue_result_errors(result)
		debug_result_label.text = _t(&"hardware.result.cannot_run", [message])
		debug_result_label.add_theme_color_override("font_color", BAD)
		status_label.text = _t(&"hardware.status.circuit_incomplete", [message])
		status_label.add_theme_color_override("font_color", BAD)
		if result != null:
			_play_prologue_events(
				report.get("events", []), result,
				report.get("initial_runtime_state", {}), report.get("initial_prior_outputs", {})
			)
		return
	_update_storage_monitor(result, prologue_runtime_state)
	if is_instance_valid(construction_investigation):
		construction_investigation.observe(_current_prologue_inputs(), _format_digital_values(result.observed_values))
	debug_result_label.text = _t(&"hardware.prologue.debug.result", [
		_format_digital_values(result.observed_values)
	])
	debug_result_label.add_theme_color_override("font_color", GOOD)
	var debug_inputs: Dictionary = _current_prologue_inputs()
	if current_level_id == &"latch" and int(debug_inputs.get(&"S", 0)) != 0 and int(debug_inputs.get(&"R", 0)) != 0:
		debug_result_label.text += "\n" + _t(&"hardware.storage.latch.conflict")
		debug_result_label.add_theme_color_override("font_color", WARNING)
	status_label.text = _t(&"hardware.status.debug_complete")
	status_label.add_theme_color_override("font_color", GOOD)
	_play_prologue_events(
		report.get("events", []), result,
		report.get("initial_runtime_state", {}), report.get("initial_prior_outputs", {})
	)


func _run_prologue_official() -> void:
	var circuit: LogicCircuit = _circuit_from_graph()
	current_circuit = circuit
	_begin_official_sequence(&"prologue", circuit)


func _finish_prologue_official_sequence(circuit: LogicCircuit) -> void:
	_refresh_alu_groups()
	prologue_report = prologue_simulator.run_sequence(
		circuit,
		current_level_definition.get("official_steps", []),
		bool(current_level_definition.get("allow_feedback", false))
	)
	var reference_used: bool = _uses_offline_reference(circuit)
	official_passed = bool(prologue_report.get("passed", false)) and not reference_used
	PlaytestData.record_official_run(
		&"hardware_foundations", current_level_id, official_passed,
		PlaytestData.circuit_run_details(prologue_report.get("steps",[]),circuit.canonical_signature(),JSON.stringify(current_level_definition.get("official_steps",[])).sha256_text())
	)
	preload("res://src/ui/ui_cue.gd").play(self, &"met" if official_passed else &"fail")
	passing_topology_signature = circuit.canonical_signature() if official_passed else ""
	var final_result: PrologueSimulationResult = prologue_report.get("final_result")
	if final_result != null and final_result.is_valid() and _is_storage_level():
		prologue_runtime_state = prologue_report.get("runtime_state", {}).duplicate(true)
		prologue_prior_outputs = prologue_report.get("prior_outputs", {}).duplicate(true)
		_update_storage_monitor(final_result, prologue_runtime_state)
	if official_passed:
		status_label.text = _t(&"hardware.status.official_pass")
		status_label.add_theme_color_override("font_color", GOOD)
		if StringName(current_level_definition.get("seal_name", &"")).is_empty():
			var newly_completed: bool = not bool(completed_levels.get(current_level_id, false))
			_save_active_workbench()
			player_content.mark_completed(current_level_id)
			PlaytestData.level_completed(&"hardware_foundations", current_level_id)
			if current_level_id in [&"selector", &"delay", &"selector4", &"parity", &"alarm"]:
				status_label.text = _t(&"exploration.status.passed")
			else:
				current_phase = &"prologue_complete"
				prologue_level_completed_view = true
				graph.branch_edit_enabled = false
				_build_prologue_complete_side()
			_refresh_workbench_menu()
			_refresh_hint_controls()
			if newly_completed:
				call_deferred("_show_prologue_completion", current_level_id)
		else:
			seal_button.disabled = false
			seal_button.text = _t(&"hardware.prologue.seal_verified", [
				StringName(current_level_definition.get("seal_name", &""))
			])
			level_completion_overlay.present_seal_ready(
				current_level_id,
				_level_display_name(current_level_id),
				_t(&"hardware.completion.ready_to_seal", [current_level_definition.get("seal_name", &"")]),
				_t(&"hardware.completion.chapter"),
				&"hardware_foundations",
				seal_button.text,
				_t(&"hardware.prologue.continue_next"),
				_t(&"hardware.prologue.back_map")
			)
	else:
		var error_suffix: String = ""
		if final_result != null and not final_result.errors.is_empty():
			error_suffix = "  ·  " + _prologue_result_errors(final_result)
		status_label.text = _offline_reference_notice() if reference_used else _t(&"hardware.status.official_fail") + error_suffix
		status_label.add_theme_color_override("font_color", BAD)
		if seal_button != null:
			seal_button.disabled = true
	if final_result != null:
		prologue_live_result = final_result
	if not official_passed:
		_select_first_failed_case(prologue_report.get("steps", []))


func _format_digital_values(values: Dictionary) -> String:
	var keys: Array[String] = []
	for key: Variant in values:
		keys.append(String(key))
	keys.sort()
	var parts := PackedStringArray()
	for key: String in keys:
		var value: DigitalValue = values.get(StringName(key), values.get(key))
		parts.append("%s=%s" % [key, value.display_text() if value != null else "—"])
	return "  ".join(parts)


func _prologue_result_errors(result: PrologueSimulationResult) -> String:
	if result == null:
		return _t(&"hardware.prologue.no_result")
	var messages := PackedStringArray()
	for index: int in range(result.errors.size()):
		messages.append(
			Localization.text_from_spec(result.error_specs[index])
			if index < result.error_specs.size() else result.errors[index]
		)
	return " ".join(messages)


func _run_sealed_official() -> void:
	if current_phase != &"sealed" or sealed_half_adder == null:
		return
	var all_passed: bool = true
	var last_trace: CircuitTrace
	for official_case: Dictionary in HalfAdderTestBenchType.OFFICIAL_CASES:
		var trace: CircuitTrace = sealed_half_adder.evaluate(bool(official_case["A"]), bool(official_case["B"]))
		last_trace = trace
		all_passed = all_passed and trace.outputs.get(&"SUM") == official_case["SUM"] and trace.outputs.get(&"CARRY") == official_case["CARRY"]
	status_label.text = _t(&"hardware.status.sealed_verified") if all_passed else _t(&"hardware.status.sealed_failed")
	status_label.add_theme_color_override("font_color", GOOD if all_passed else BAD)
	if last_trace != null:
		_play_trace(last_trace, false)


func _circuit_from_graph() -> LogicCircuit:
	var exported := LogicCircuitType.new()
	var ids: Array[StringName] = []
	for component_id: StringName in component_catalog:
		ids.append(component_id)
	ids.sort()
	for component_id: StringName in ids:
		exported.add_component((component_catalog[component_id] as LogicComponent).duplicate_component())
	for connection: Dictionary in graph.get_connection_list():
		var error: String = exported.connect_ports(
			connection["from_node"], int(connection["from_port"]),
			connection["to_node"], int(connection["to_port"])
		)
		if not error.is_empty():
			push_error("Visible graph export rejected connection: %s" % error)
	return exported


func _invalidate_official_evidence(message: String, first_build_edit: bool = false) -> void:
	_cancel_official_sequence()
	if current_phase == &"half_adder":
		guided_debug_ran = false
	guided_case_evidence.clear()
	guided_last_debug_index = -1
	if tutorial_coach != null and tutorial_coach.visible: call_deferred("_push_build_guidance")
	official_passed = false
	passing_topology_signature = ""
	official_report = {}
	prologue_report = {}
	if seal_button != null:
		seal_button.disabled = true
		seal_button.text = _t(&"hardware.seal.button" if current_phase == &"half_adder" else &"hardware.prologue.seal")
	_clear_mismatch_markers()
	_reset_official_case_rows()
	status_label.text = _t(&"hardware.status.building") if first_build_edit else message
	status_label.add_theme_color_override("font_color", ACCENT if first_build_edit else WARNING)


func _seal_half_adder() -> void:
	if current_phase != &"half_adder" or not official_passed or sealing:
		return
	var live_circuit: LogicCircuit = _circuit_from_graph()
	if live_circuit.canonical_signature() != passing_topology_signature:
		_invalidate_official_evidence(_t(&"hardware.status.seal_stale"))
		return
	sealed_half_adder = ReusableHalfAdderType.new(live_circuit)
	pending_visual_snapshot = _freeze_visual_layout(live_circuit)
	sealing = true
	sealing_elapsed = 0.0
	_stop_playback()
	var circuit_bounds := Rect2()
	for node: GraphNode in component_nodes.values():
		circuit_bounds = node.get_global_rect() if not circuit_bounds.has_area() else circuit_bounds.merge(node.get_global_rect())
	encapsulation_effect.begin(&"HalfAdder", circuit_bounds.grow(12.0))
	status_label.text = _t(&"hardware.status.sealing")
	status_label.add_theme_color_override("font_color", PURPLE)
	seal_button.disabled = true


func _finish_encapsulation() -> void:
	if not sealing:
		return
	if not sealing_level_id.is_empty():
		_finish_prologue_encapsulation()
		return
	var was_completed: bool = bool(completed_levels.get(&"half_adder", false))
	_save_active_workbench()
	sealing = false
	encapsulation_effect.finish()
	current_phase = &"sealed"
	phase_label.text = _t(&"hardware.phase.complete")
	_build_sealed_graph()
	_build_sealed_side()
	status_label.text = _t(&"hardware.status.half_adder_created")
	status_label.add_theme_color_override("font_color", GOOD)
	trace_caption_label.text = "A  B  →  HalfAdder  →  SUM  CARRY"
	var reusable := ReusableComponentType.new(
		&"HalfAdder", LogicComponentType.KIND_HALF_ADDER, &"half_adder",
		sealed_half_adder.circuit_snapshot
	)
	reusable.visual_snapshot = pending_visual_snapshot.duplicate(true)
	pending_visual_snapshot.clear()
	var invalidated_levels: Array[StringName] = player_content.install_reusable(
		&"half_adder", reusable, level_catalog
	)
	recently_sealed_component = &"HalfAdder"
	if TaskNavigation.offline_tester_enabled():
		_install_offline_reference_library()
	if not invalidated_levels.is_empty():
		SystemChapter.invalidate_prologue()
	PlaytestData.level_completed(&"hardware_foundations", &"half_adder")
	_refresh_workbench_menu()
	_refresh_hint_controls()
	if continue_after_seal:
		continue_after_seal = false
		_continue_to_next_level(&"half_adder")
		return
	if not was_completed: _show_level_completion(&"half_adder")
	else: preload("res://src/ui/ui_cue.gd").met(self, true)


func _build_sealed_graph() -> void:
	component_catalog.clear()
	level_palette_templates.clear()
	layout_positions.clear()
	_create_graph()
	graph.branch_edit_enabled = false
	var node := GraphNode.new()
	graph.add_child(node)
	var component := LogicComponentType.new(&"HalfAdder", &"half_adder", "HalfAdder")
	_configure_component_node_view(node, component, true, true)
	for child: Node in node.get_children():
		if child is CircuitModuleRow:
			child.set_visual_snapshot(pending_visual_snapshot, sealed_half_adder.source_signature)
	node.position_offset = Vector2(690.0, 190.0)
	component_nodes[&"HalfAdder"] = node
	graph.connection_validator = func(_a: StringName, _b: int, _c: StringName, _d: int) -> bool: return false
	graph.right_disconnects = false
	graph.scroll_offset = Vector2.ZERO
	graph.call_deferred("set_scroll_offset", Vector2.ZERO)
	diagnostics_label.text = _t(&"hardware.sealed.diagnostics")


func _open_campaign_map() -> void:
	if not can_leave_workbench(): return
	_open_campaign_map_after_save()


func _open_campaign_map_after_save() -> void:
	_dismiss_level_completion()
	if not current_level_id.is_empty():
		PlaytestData.level_exited(&"hardware_foundations", current_level_id, &"map")
	_cancel_official_sequence()
	_stop_playback()
	hint_mode = false
	hint_level = 0
	hint_return_level_id = &""
	_reset_mission_briefing()
	if TaskNavigation.return_to_tree(): return
	current_phase = &"campaign"
	current_level_id = &""
	current_level_definition.clear()
	prologue_live_result = null
	prologue_report.clear()
	prologue_level_completed_view = false
	phase_label.text = _t(&"hardware.prologue.map.phase")
	current_circuit = LogicCircuitType.new()
	component_catalog.clear()
	level_palette_templates.clear()
	layout_positions.clear()
	active_workbench_namespace = &""
	active_workbench_name = ""
	workbench_seed_snapshot.clear()
	workbench_answer_wires.clear()
	pending_workbench_wires.clear()
	_create_graph()
	graph.branch_edit_enabled = false
	graph.hide()
	_build_campaign_map_view()
	_build_campaign_side()
	status_label.text = _t(&"hardware.prologue.map.status")
	status_label.add_theme_color_override("font_color", ACCENT)
	trace_caption_label.text = _t(&"hardware.prologue.map.trace")
	diagnostics_label.text = _t(&"hardware.prologue.session_only")
	_refresh_workbench_menu()
	_refresh_hint_controls()
	_layout_desktop_windows()


func _build_campaign_side() -> void:
	_clear_container(task_box)
	_clear_test_bench()
	task_box.add_child(_side_heading(
		_t(&"hardware.prologue.map.title"), _t(&"hardware.prologue.map.subtitle")
	))
	var intro := Label.new()
	intro.text = _t(&"hardware.prologue.map.description")
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.add_theme_color_override("font_color", TEXT)
	task_box.add_child(intro)
	var map_hint := Label.new()
	map_hint.text = _t(&"hardware.prologue.map.canvas_hint")
	map_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	map_hint.add_theme_color_override("font_color", ACCENT)
	task_box.add_child(map_hint)
	if GameMode.is_test_mode():
		var test_notice := Label.new()
		test_notice.text = _t(&"hardware.mode.test_notice")
		test_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		test_notice.add_theme_color_override("font_color", WARNING)
		task_box.add_child(test_notice)
	elif TaskNavigation.offline_tester_enabled():
		var reference_notice := Label.new()
		reference_notice.text = _offline_reference_notice()
		reference_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		reference_notice.add_theme_color_override("font_color", WARNING)
		task_box.add_child(reference_notice)
	var completed_count: int = 0
	for level_id: StringName in level_catalog.level_ids():
		if bool(completed_levels.get(level_id, false)):
			completed_count += 1
	var progress := Label.new()
	progress.text = _t(&"hardware.prologue.map.progress", [
		completed_count, level_catalog.level_ids().size()
	])
	progress.add_theme_color_override("font_color", GOOD if completed_count > 0 else MUTED)
	task_box.add_child(progress)
	var legend := Label.new()
	legend.text = _t(&"hardware.prologue.map.legend")
	legend.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	legend.add_theme_color_override("font_color", MUTED)
	task_box.add_child(legend)

	side_box.add_child(_side_heading(
		_t(&"hardware.prologue.library.title"), _t(&"hardware.prologue.library.subtitle")
	))
	var names: Array[StringName] = []
	for component_name: StringName in component_library:
		names.append(component_name)
	names.sort()
	if names.is_empty():
		var empty := Label.new()
		empty.text = _t(&"hardware.prologue.library.empty")
		empty.add_theme_color_override("font_color", MUTED)
		side_box.add_child(empty)
	else:
		for component_name: StringName in names:
			var definition: ReusableComponent = component_library[component_name]
			var tester_reference: bool = bool(definition.metadata.get("tester_reference", false))
			var identity_text: String = definition.source_signature.sha256_text().substr(0, 8).to_upper()
			if definition.is_generated_wrapper():
				identity_text = _t(&"hardware.prologue.library.generated")
			if tester_reference:
				identity_text = "Tester reference" if Localization.current_locale() == "en" else "测试参考"
			var item := Label.new()
			item.text = "◆ %s  ·  %s" % [component_name, identity_text]
			item.tooltip_text = _offline_reference_notice() if tester_reference else _t(&"hardware.prologue.library.provenance", [
				component_name, definition.source_signature.sha256_text().substr(0, 16).to_upper()
			])
			item.add_theme_color_override("font_color", GOOD)
			side_box.add_child(item)


func _build_campaign_map_view() -> void:
	campaign_map_view = CampaignMapViewType.new()
	campaign_map_view.name = "CampaignMapView"
	campaign_map_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	campaign_map_view.z_index = 10
	graph_stack.add_child(campaign_map_view)
	# GUI picking follows sibling order. Keep the full-rect map below desktop
	# windows so their header, scroll area, and controls receive real input.
	graph_stack.move_child(campaign_map_view, mini(1, graph_stack.get_child_count() - 1))
	var branch_descriptors: Array[Dictionary] = []
	for branch_id: StringName in level_catalog.branch_ids():
		branch_descriptors.append({
			"id": branch_id,
			"title": _t(level_catalog.branch_title_key(branch_id)),
			"order": level_catalog.branch_order(branch_id),
			"lane": -2.2 if branch_id == &"control_exploration" else (2.2 if branch_id == &"state_exploration" else NAN),
		})
	var level_descriptors: Array[Dictionary] = []
	for level_id: StringName in level_catalog.level_ids():
		var unlocked: bool = _is_level_unlocked(level_id)
		var completed: bool = bool(completed_levels.get(level_id, false))
		var prerequisite_names := PackedStringArray()
		for dependency: StringName in level_catalog.dependencies(level_id):
			prerequisite_names.append(_level_display_name(dependency))
		var requirement: String = _t(&"hardware.prologue.map.requirement", [
			_t(&"hardware.prologue.none") if prerequisite_names.is_empty()
			else ", ".join(prerequisite_names)
		])
		var description: String = _campaign_level_description(level_id)
		var status_key: StringName = (
			&"hardware.prologue.map.node.completed" if completed
			else (&"hardware.prologue.map.node.unlocked" if unlocked
			else &"hardware.prologue.map.node.locked")
		)
		level_descriptors.append({
			"id": level_id,
			"branch_id": level_catalog.level_branch_id(level_id),
			"order": level_catalog.level_order(level_id),
			"title": _level_display_name(level_id),
			"short_title": _t(StringName("hardware.prologue.map.short.%s" % level_id)) if level_id in [&"tutorial", &"half_adder"] else _level_display_name(level_id),
			"description": description,
			"dependencies": level_catalog.dependencies(level_id),
			"completed": completed,
			"unlocked": unlocked,
			"status": _t(status_key),
			"requirement": requirement,
			"tooltip": "%s\n%s" % [requirement, description],
		})
	campaign_map_view.level_requested.connect(_start_campaign_level)
	campaign_map_view.configure(
		branch_descriptors,
		level_descriptors,
		_t(&"hardware.prologue.map.canvas_legend")
	)
	campaign_level_buttons = campaign_map_view.level_buttons


func _campaign_level_description(level_id: StringName) -> String:
	var description_key: StringName = level_catalog.description_key(level_id)
	if not description_key.is_empty():
		return _t(description_key)
	match level_id:
		&"tutorial":
			return _t(&"hardware.prologue.map.tutorial_description")
		&"half_adder":
			return _t(&"hardware.prologue.map.half_adder_description")
	return _t(&"hardware.prologue.map.generic_description")


## Header title in the journey-wide scheme (序章·…), falling back to the catalog title.
func _journey_header(level_id: StringName, fallback: String) -> String:
	var label: String = preload("res://src/campaign/journey_naming.gd").label_for("hardware_foundations/" + String(level_id))
	return fallback if label.is_empty() else label


func _level_display_name(level_id: StringName) -> String:
	return _t(level_catalog.title_key(level_id))


func _start_campaign_level(level_id: StringName, show_briefing: bool = true) -> void:
	if _seal_navigation_busy(): return
	if not _is_level_unlocked(level_id):
		status_label.text = _t(&"hardware.prologue.map.locked")
		status_label.add_theme_color_override("font_color", BAD)
		return
	var replaying: bool = bool(completed_levels.get(level_id,false))
	var open_briefing: bool = show_briefing and not replaying
	if tutorial_focus_applied and level_catalog.entry_kind(level_id) != &"tutorial":
		current_phase = &""
		_ensure_tutorial_coach()
	if level_id in GUIDED_LEVELS and not replaying and preload("res://src/lab/lab_features.gd").focused_tutorial():
		open_briefing = false
		call_deferred("_begin_guided_level")
	match level_catalog.entry_kind(level_id):
		&"tutorial":
			_show_tutorial(open_briefing)
		&"half_adder":
			_start_challenge(open_briefing)
		&"circuit":
			_start_prologue_level(level_id, open_briefing)
		_:
			status_label.text = _t(&"hardware.prologue.map.missing", [level_id])
			status_label.add_theme_color_override("font_color", BAD)

	if replaying and show_briefing and current_level_id == level_id:
		_set_mission_compact(true)
		call_deferred("_finish_replay_entry",level_id)


func _finish_replay_entry(level_id: StringName) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if current_level_id != level_id or mission_briefing_active: return
	var bench: FloatingInstrumentPanel = desktop_windows[&"test_bench"]
	bench.size.y = clampf(graph_stack.size.y*0.90,360.0,560.0) if current_phase == &"prologue" else clampf(graph_stack.size.y*0.56,320.0,420.0)
	_layout_compact_task_window()
	(side_box.get_parent() as ScrollContainer).scroll_vertical = 0
	_focus_circuit(true)


func _start_prologue_level(level_id: StringName, show_briefing: bool = true) -> void:
	if _seal_navigation_busy(): return
	if not _is_level_unlocked(level_id):
		status_label.text = _t(&"hardware.prologue.map.locked")
		status_label.add_theme_color_override("font_color", BAD)
		return
	_reset_mission_briefing()
	_dismiss_level_completion()
	var level: Dictionary = level_catalog.definition(level_id, component_library)
	if level.is_empty() or not bool(level.get("available", false)):
		status_label.text = _t(&"hardware.prologue.map.missing", [
			String(level.get("missing_component", &"?"))
		])
		status_label.add_theme_color_override("font_color", BAD)
		return
	_cancel_official_sequence()
	_stop_playback()
	current_phase = &"prologue"
	current_level_id = level_id
	terminology_handbook.set_lesson("hardware",String(current_level_id))
	PlaytestData.level_started(&"hardware_foundations", current_level_id)
	current_level_definition = level
	prologue_level_completed_view = false
	prologue_live_result = null
	prologue_report.clear()
	prologue_runtime_state.clear()
	prologue_prior_outputs.clear()
	official_report.clear()
	official_passed = false
	passing_topology_signature = ""
	cpu_stage_index = 0
	cpu_stage_label = null
	cpu_stage_button = null
	sealing_level_id = &""
	pending_sealed_circuit = null
	phase_label.text = _journey_header(level_id, _t(StringName(level["title_key"])))
	_load_prologue_inventory(level)
	var locked_topology: bool = bool(level.get("locked_topology", false))
	_prepare_level_workbench(level.get("reference_wires", []), locked_topology)
	_create_graph()
	_build_component_nodes()
	_load_pending_workbench_wires()
	graph.zoom = float(level.get("initial_zoom", 1.0))
	if locked_topology:
		graph.branch_edit_enabled = false
	_build_prologue_side()
	status_label.text = _t(&"hardware.prologue.observe.status" if locked_topology else &"hardware.prologue.level.status")
	status_label.add_theme_color_override("font_color", MUTED)
	trace_caption_label.text = _t(&"hardware.prologue.level.trace")
	diagnostics_label.text = _t(&"hardware.prologue.level.zero_wire_delay")
	_refresh_workbench_menu()
	_refresh_hint_controls()
	_schedule_live_refresh()
	call_deferred("_restore_graph_view_after_layout")
	if show_briefing and level_id == &"cpu":
		call_deferred("_open_cpu_workspace")
	elif show_briefing:
		_begin_mission_briefing()


func _open_cpu_workspace() -> void:
	cpu_view_adjusted = false
	await get_tree().process_frame
	await get_tree().process_frame
	if current_level_id != &"cpu" or hint_mode:
		return
	_close_desktop_window(&"task")
	for id: StringName in [&"test_bench", &"components"]:
		var tool: FloatingInstrumentPanel = desktop_windows[id]
		tool.set_minimizable(true)
		tool.set_minimized(true)
	_focus_circuit(true)


func _load_prologue_inventory(level: Dictionary) -> void:
	current_circuit = LogicCircuitType.new()
	component_catalog.clear()
	level_palette_templates.clear()
	junction_counter = 0
	layout_positions.clear()
	for component_id: Variant in (level.get("layout", {}) as Dictionary):
		layout_positions[StringName(component_id)] = level["layout"][component_id]
	for component: LogicComponent in level.get("components", []):
		_add_catalog_component(component.duplicate_component())
	for template: LogicComponent in level.get("palette_components", []):
		level_palette_templates.append(template.duplicate_component())


func _load_reference_wires(level: Dictionary) -> void:
	for source_wire: Dictionary in level.get("reference_wires", []):
		_add_visible_wire(_wire_data(
			source_wire["from"], int(source_wire.get("from_port", 0)),
			source_wire["to"], int(source_wire.get("to_port", 0))
		))
	wire_history.clear()
	redo_history.clear()


func _build_prologue_side() -> void:
	_clear_container(task_box)
	_clear_test_bench()
	storage_state_label = null
	storage_reset_button = null
	if current_level_id == &"alu":
		_build_alu_operation_trials()
	if current_level_id == &"cpu":
		_build_cpu_stage_panel()
	task_box.add_child(_side_heading(
		_t(StringName(current_level_definition["title_key"])),
		_t(&"hardware.prologue.observe.subtitle" if current_level_id == &"load_store" else &"hardware.prologue.level.subtitle")
	))
	if current_level_id == &"cpu":
		var opcode_panel := PanelContainer.new()
		opcode_panel.add_theme_stylebox_override("panel", _stylebox(Color("181d2c"), 8, 1, WARNING))
		var opcode_table := Label.new()
		opcode_table.name = "CpuOpcodeTable"
		opcode_table.text = _t(&"hardware.cpu.opcode_table")
		opcode_table.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		opcode_table.add_theme_font_size_override("font_size", UiTypographyType.BODY_SIZE)
		opcode_table.add_theme_color_override("font_color", WARNING)
		opcode_panel.add_child(opcode_table)
		task_box.add_child(opcode_panel)
	var description := LinkedMissionTextType.new()
	description.add_theme_color_override("font_color", TEXT)
	description.add_theme_font_size_override("font_size", UiTypographyType.BODY_SIZE)
	description.term_requested.connect(_open_mission_term)
	task_box.add_child(description)
	var pages: Array = _mission_briefing_pages()
	description.set_linked_text(_t(StringName((pages[pages.size() - 1] as Dictionary)[&"body"])))
	var ownership_note := Label.new()
	ownership_note.text = _t(&"hardware.prologue.observe.status" if current_level_id == &"load_store" else &"hardware.prologue.level.ownership_note")
	ownership_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ownership_note.add_theme_font_size_override("font_size", 13)
	ownership_note.add_theme_color_override("font_color", MUTED)
	task_box.add_child(ownership_note)
	var map_button := Button.new()
	map_button.text = _t(&"hardware.prologue.back_map")
	map_button.pressed.connect(_open_campaign_map)
	task_box.add_child(map_button)
	if not StringName(current_level_definition.get("seal_name", &"")).is_empty():
		seal_button = Button.new()
		InstrumentThemeType.primary(seal_button, GOOD)
		seal_button.text = _t(&"hardware.prologue.seal")
		seal_button.disabled = true
		seal_button.pressed.connect(_seal_prologue_component)
		task_box.add_child(seal_button)
	else:
		seal_button = null
	_add_journey_context()

	_build_prologue_input_controls()
	_build_construction_investigation()
	var debug_button := Button.new()
	debug_button.text = _t(&"hardware.cases.run_debug")
	debug_button.pressed.connect(_run_debug)
	bench_debug_button = debug_button
	_add_bench_action(debug_button)
	debug_result_label = Label.new()
	debug_result_label.text = _t(&"hardware.prologue.outputs_empty")
	debug_result_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	debug_result_label.add_theme_color_override("font_color", MUTED)
	side_box.add_child(debug_result_label)
	_add_signal_guide_toggle()
	if _is_storage_level():
		_build_storage_monitor()
	official_button = Button.new()
	InstrumentThemeType.primary(official_button)
	official_button.text = _t(&"hardware.cases.run_official")
	official_button.pressed.connect(_run_official)
	_add_bench_action(official_button)
	if current_level_id == &"cpu":
		_refresh_cpu_stage()
	_build_prologue_case_rows()
	_layout_desktop_windows()


func _add_journey_context() -> void:
	journey_context = preload("res://src/ui/journey_context_card.gd").new()
	task_box.add_child(journey_context)
	task_box.move_child(journey_context, 0)
	_refresh_journey_context()


func _refresh_journey_context() -> void:
	if is_instance_valid(journey_context):
		journey_context.set_task(&"hardware_foundations", current_level_id, Localization.current_locale() == "en", bool(completed_levels.get(current_level_id, false)))


func _build_cpu_stage_panel() -> void:
	var separator := HSeparator.new()
	task_box.add_child(separator)
	cpu_stage_label = Label.new()
	cpu_stage_label.name = "CpuStageStatus"
	cpu_stage_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cpu_stage_label.add_theme_font_size_override("font_size", 13)
	cpu_stage_label.add_theme_color_override("font_color", ACCENT)
	task_box.add_child(cpu_stage_label)
	cpu_stage_button = Button.new()
	cpu_stage_button.name = "CpuStageContinue"
	cpu_stage_button.pressed.connect(_validate_cpu_stage)
	task_box.add_child(cpu_stage_button)


func _cpu_stage_inputs(stage: int) -> Array:
	match stage:
		0: return [[&"CONTROL", 0], [&"SOURCE_MUX", 0], [&"SOURCE_MUX", 2], [&"ALU", 1]]
		1: return [[&"ALU", 0], [&"ALU", 2], [&"ALU", 3], [&"ALU", 4], [&"RESULT_MUX", 1], [&"RESULT_MUX", 2], [&"ACC", 0], [&"ACC", 1], [&"ACC_OUT", 0]]
		2: return [[&"SOURCE_MUX", 1], [&"RESULT_MUX", 0], [&"RAM", 0], [&"MEM_OUT", 0]]
		3: return [[&"RAM", 1], [&"RAM", 2]]
	return []


func _cpu_stage_complete(stage: int, circuit: LogicCircuit) -> bool:
	# An interface checklist is guidance, never an answer or behavioral gate.
	var uses_authored_ids: bool = true
	for id: StringName in [&"CONTROL", &"SOURCE_MUX", &"RESULT_MUX", &"ALU", &"ACC", &"RAM"]:
		uses_authored_ids = uses_authored_ids and circuit.components.has(id)
	if not uses_authored_ids:
		# Free designs use observable instruction behavior for staged guidance.
		var steps: Array[Dictionary] = current_level_definition.get("official_steps", [])
		var prefix_count: int = mini(steps.size(), [1, 3, 5, 7][clampi(stage, 0, 3)])
		return bool(PrologueSimulatorType.new().run_sequence(circuit, steps.slice(0, prefix_count)).get("passed", false))
	for input: Array in _cpu_stage_inputs(stage):
		var connected: bool = false
		for wire: LogicWire in circuit.wires:
			if wire.to_component == input[0] and wire.to_port == input[1]:
				connected = true
				break
		if not connected:
			return false
	return true


func _refresh_cpu_stage(update_status: bool = false) -> void:
	if current_level_id != &"cpu" or graph == null:
		return
	var circuit: LogicCircuit = _circuit_from_graph()
	var derived_stage: int = 0
	while derived_stage < 4 and _cpu_stage_complete(derived_stage, circuit):
		derived_stage += 1
	var advanced: bool = derived_stage > cpu_stage_index
	cpu_stage_index = derived_stage
	if cpu_stage_label != null:
		cpu_stage_label.text = _t(StringName("hardware.cpu.stage.%d" % mini(cpu_stage_index + 1, 5)))
	if cpu_stage_button != null:
		cpu_stage_button.disabled = cpu_stage_index >= 4
		cpu_stage_button.text = _t(
			&"hardware.cpu.stage.ready" if cpu_stage_index >= 4 else &"hardware.cpu.stage.check"
		)
	if official_button != null:
		official_button.disabled = official_sequence_active
	if update_status or advanced:
		status_label.text = _t(&"hardware.cpu.stage.all_ready") if cpu_stage_index >= 4 \
			else _t(&"hardware.cpu.stage.advanced", [cpu_stage_index + 1])
		status_label.add_theme_color_override("font_color", GOOD if advanced else WARNING)


func _validate_cpu_stage() -> void:
	_refresh_cpu_stage(true)


func _is_storage_level() -> bool:
	return &"storage" in (current_level_definition.get("feature_tags", []) as Array)


func _build_storage_monitor() -> void:
	var heading := Label.new()
	heading.text = _t(&"hardware.storage.monitor.title")
	heading.add_theme_font_size_override("font_size", 15)
	heading.add_theme_color_override("font_color", ACCENT)
	side_box.add_child(heading)
	var explanation := Label.new()
	explanation.text = _t(&"hardware.storage.monitor.explanation")
	explanation.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	explanation.add_theme_font_size_override("font_size", 12)
	explanation.add_theme_color_override("font_color", MUTED)
	side_box.add_child(explanation)
	storage_state_label = Label.new()
	storage_state_label.text = _t(&"hardware.storage.state.cleared")
	storage_state_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	storage_state_label.add_theme_font_size_override("font_size", 15)
	storage_state_label.add_theme_color_override("font_color", PURPLE)
	side_box.add_child(storage_state_label)
	storage_reset_button = Button.new()
	storage_reset_button.text = _t(&"hardware.storage.reset")
	storage_reset_button.tooltip_text = _t(&"hardware.storage.reset.tooltip")
	storage_reset_button.pressed.connect(_reset_storage_debug_state)
	side_box.add_child(storage_reset_button)


func _reset_storage_debug_state() -> void:
	if (not _is_storage_level() and current_level_id != &"load_store") or official_sequence_active:
		return
	_reset_current_simulation()


func _update_storage_monitor(
		result: PrologueSimulationResult = null,
		runtime_state: Dictionary = {}
	) -> void:
	if not _is_storage_level() or storage_state_label == null \
			or not is_instance_valid(storage_state_label):
		return
	if result == null:
		storage_state_label.text = _t(&"hardware.storage.state.cleared")
	else:
		storage_state_label.text = _t(&"exploration.alarm.observed" if current_level_id == &"alarm" else &"hardware.storage.state.committed", [
			_storage_state_text(result, runtime_state)
		])
	storage_state_label.add_theme_color_override("font_color", PURPLE)


func _storage_state_text(
		result: PrologueSimulationResult,
		runtime_state: Dictionary = {}
	) -> String:
	if result == null:
		return _t(&"hardware.storage.state.unknown")
	match current_level_id:
		&"latch":
			return _t(&"hardware.storage.state.latch", [
				_observed_value_text(result, &"Q"), _observed_value_text(result, &"NQ")
			])
		&"register":
			return _t(&"hardware.storage.state.register", [
				_observed_value_text(result, &"Q")
			])
		&"alarm":
			return _t(&"exploration.alarm.monitor", [_observed_value_text(result, &"ALARM")])
		&"delay":
			return _t(&"exploration.delay.monitor", [_observed_value_text(result, &"OUT")])
		&"ram":
			var registers: Dictionary = runtime_state.get(
				"registers", result.runtime_state.get("registers", {})
			)
			return _t(&"hardware.storage.state.ram", [
				DigitalValueType.known(4, int(registers.get(&"REG_0", 0))).display_text(),
				DigitalValueType.known(4, int(registers.get(&"REG_1", 0))).display_text(),
			])
	return _t(&"hardware.storage.state.unknown")


func _observed_value_text(result: PrologueSimulationResult, signal_name: StringName) -> String:
	var value: DigitalValue = result.observed_values.get(signal_name)
	return value.display_text() if value != null else "—"


func _lesson_signal_widths() -> Array[int]:
	var widths: Array[int] = [1]
	for component: LogicComponent in component_catalog.values():
		for width: int in component.input_port_widths + component.output_port_widths:
			if not widths.has(width):
				widths.append(width)
	widths.sort()
	return widths


func _add_signal_guide_toggle() -> void:
	var button := Button.new()
	button.text = _t(&"signal.guide.open")
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.flat = true
	button.add_theme_color_override("font_color", ACCENT)
	side_box.add_child(button)
	var guide: VBoxContainer = SignalNotationType.guide(_lesson_signal_widths())
	guide.visible = false
	side_box.add_child(guide)
	button.pressed.connect(func() -> void: guide.visible = not guide.visible)


func _build_construction_investigation() -> void:
	if ConstructionInvestigationType.presets(current_level_id).is_empty():
		return
	construction_investigation = ConstructionInvestigationType.new()
	construction_investigation.configure(current_level_id, _t)
	construction_investigation.inputs_requested.connect(_apply_investigation_inputs)
	construction_investigation.reset_requested.connect(_reset_current_simulation)
	side_box.add_child(construction_investigation)


func _clear_investigation_observations() -> void:
	if is_instance_valid(construction_investigation):
		construction_investigation.clear_observations()


func _apply_investigation_inputs(values: Dictionary) -> void:
	if official_sequence_active or hint_mode:
		return
	for key: StringName in values:
		var control: Control = prologue_input_controls.get(key)
		if control is CheckButton:
			(control as CheckButton).button_pressed = bool(values[key])
		elif control is SpinBox:
			(control as SpinBox).value = int(values[key])
	_on_prologue_input_changed()


func _build_prologue_input_controls() -> void:
	prologue_input_controls.clear()
	var defaults: Dictionary = current_level_definition.get("debug_inputs", {})
	var inputs: Array[LogicComponent] = []
	for component: LogicComponent in current_level_definition.get("components", []):
		if component.kind == LogicComponentType.KIND_INPUT:
			inputs.append(component)
	for component: LogicComponent in inputs:
		var width: int = component.output_width(0)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		row.tooltip_text = _t(&"hardware.test_bench.signal.placeholder_general")
		var identity := HBoxContainer.new()
		identity.alignment = BoxContainer.ALIGNMENT_BEGIN
		identity.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		identity.custom_minimum_size.x = 136.0
		var name_label := Label.new()
		name_label.text = String(component.signal_name)
		identity.add_child(name_label)
		identity.add_child(SignalNotationType.badge(width))
		row.add_child(identity)
		if width == 1:
			var toggle := SignalLevelButtonType.new()
			toggle.button_pressed = bool(defaults.get(component.signal_name, 0))
			_update_signal_control(toggle, String(component.signal_name))
			toggle.toggled.connect(_on_prologue_toggle_changed.bind(component.signal_name, toggle))
			row.add_child(toggle)
			prologue_input_controls[component.signal_name] = toggle
		else:
			var values := VBoxContainer.new()
			row.add_child(values)
			var value_input := SpinBox.new()
			value_input.min_value = 0
			value_input.max_value = DigitalValueType.mask_for_width(width)
			value_input.step = 1
			value_input.value = int(defaults.get(component.signal_name, 0))
			value_input.custom_minimum_size.x = 120.0
			value_input.tooltip_text = _t(&"signal.input.decimal", [int(value_input.max_value)])
			value_input.value_changed.connect(_on_prologue_word_changed.bind(component.signal_name))
			values.add_child(value_input)
			var bit_row: HBoxContainer = SignalNotationType.value_row(width, int(value_input.value))
			values.add_child(bit_row)
			value_input.value_changed.connect(func(value: float) -> void: SignalNotationType.refresh_value_row(bit_row, width, int(value)))
			prologue_input_controls[component.signal_name] = value_input
		side_box.add_child(row)


func _build_prologue_case_rows() -> void:
	prologue_case_labels.clear()
	var group_rows: VBoxContainer = side_box
	for index: int in range((current_level_definition.get("official_steps", []) as Array).size()):
		var step: Dictionary = current_level_definition["official_steps"][index]
		if current_level_id == &"alu" and index % 8 == 0:
			var group := Button.new()
			group.toggle_mode = true
			group.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			group.alignment = HORIZONTAL_ALIGNMENT_LEFT
			side_box.add_child(group)
			group_rows = VBoxContainer.new()
			group_rows.visible = false
			side_box.add_child(group_rows)
			alu_group_buttons.append(group)
			alu_case_groups.append(group_rows)
			group.toggled.connect(func(open: bool) -> void: group_rows.visible = open)
		var label := Label.new()
		var case_inputs: String = _format_value_dictionary(step.get("inputs", {}))
		var label_key := StringName(step.get("label_key", &""))
		if not label_key.is_empty():
			case_inputs = "%s · %s" % [_t(label_key), case_inputs]
		label.text = _t(&"hardware.prologue.case.not_run", [
			index + 1, case_inputs,
		])
		if _is_storage_level():
			label.text += "\n" + _t(&"hardware.storage.case.plan", [
				_storage_action_text(step.get("inputs", {}))
			])
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.add_theme_font_size_override("font_size", 12)
		label.add_theme_color_override("font_color", MUTED)
		_connect_case_row(label, index)
		prologue_case_labels.append(label)
		group_rows.add_child(label)

	_refresh_alu_groups()


func _build_alu_operation_trials() -> void:
	var row := HBoxContainer.new()
	side_box.add_child(row)
	var english: bool = Localization.current_locale() == "en"
	for operation: int in range(4):
		var sample: Dictionary = {&"A": 1, &"B": 1 if operation == 2 else 0, &"CIN": 0, &"OP0": operation & 1, &"OP1": (operation >> 1) & 1}
		var button := Button.new()
		button.name = "AluTryOperation%d" % operation
		button.text = ("Try " if english else "试 ") + ["AND", "OR", "ADD", "NOT"][operation]
		var inputs: String = "A=1 B=%d CIN=0 · OP1 OP0=%d%d" % [int(sample[&"B"]), operation >> 1, operation & 1]
		button.tooltip_text = inputs + ("\nDebug your own circuit; not part of the 32 official cases." if english else "\n用自己的线路调试；不计入32项正式验收。")
		button.pressed.connect(_try_alu_operation.bind(sample))
		row.add_child(button)


func _try_alu_operation(inputs: Dictionary) -> void:
	if official_sequence_active or hint_mode:
		return
	_apply_investigation_inputs(inputs)
	_run_debug()


func _refresh_alu_groups(active: int = -1) -> void:
	for group: int in alu_case_groups.size():
		var tested: int = 0
		var passed: int = 0
		for index: int in range(group * 8, group * 8 + 8):
			if alu_case_outcomes.has(index):
				tested += 1
				if alu_case_outcomes[index]: passed += 1
		alu_group_buttons[group].text = _t(&"investigation.alu.group", [group / 2, group % 2]) + " · " + _t(&"investigation.alu.progress", [tested, passed])
		var open: bool = group == active or passed < tested
		alu_group_buttons[group].set_pressed_no_signal(open)
		alu_case_groups[group].visible = open


func _storage_action_text(inputs: Dictionary) -> String:
	if current_level_id == &"alarm":
		if int(inputs.get(&"CLEAR", 0)) != 0:
			return _t(&"hardware.storage.action.reset")
		if int(inputs.get(&"FAULT", 0)) != 0:
			return _t(&"hardware.storage.action.set")
		return _t(&"hardware.storage.action.hold")
	if current_level_id == &"delay":
		return _t(&"exploration.delay.accept", [int(inputs.get(&"DATA", 0))]) if int(inputs.get(&"ACCEPT", 0)) != 0 else _t(&"hardware.storage.action.hold")
	match current_level_id:
		&"latch":
			if int(inputs.get(&"S", 0)) != 0 and int(inputs.get(&"R", 0)) != 0:
				return _t(&"hardware.storage.action.conflict")
			if int(inputs.get(&"S", 0)) != 0:
				return _t(&"hardware.storage.action.set")
			if int(inputs.get(&"R", 0)) != 0:
				return _t(&"hardware.storage.action.reset")
			return _t(&"hardware.storage.action.hold")
		&"register":
			if int(inputs.get(&"LOAD", 0)) != 0:
				return _t(&"hardware.storage.action.write", [int(inputs.get(&"D", 0))])
			return _t(&"hardware.storage.action.hold")
		&"ram":
			var address: int = int(inputs.get(&"ADDR", 0)) & 1
			if int(inputs.get(&"WRITE", 0)) != 0:
				return _t(&"hardware.storage.action.ram_write", [
					address,
					DigitalValueType.known(4, int(inputs.get(&"DATA", 0))).display_text(),
				])
			return _t(&"hardware.storage.action.ram_read", [address])
	return _t(&"hardware.storage.action.hold")


func _storage_initial_state_text() -> String:
	match current_level_id:
		&"alarm":
			return _t(&"exploration.alarm.monitor", ["—"])
		&"latch":
			return _t(&"hardware.storage.state.initial_latch")
		&"register":
			return _t(&"hardware.storage.state.register", ["0"])
		&"ram":
			return _t(&"hardware.storage.state.ram", ["0x0", "0x0"])
	return _t(&"hardware.storage.state.unknown")


func _on_prologue_toggle_changed(_pressed: bool, signal_name: StringName, control: CheckButton) -> void:
	_update_signal_control(control, String(signal_name))
	_on_prologue_input_changed()


func _on_prologue_word_changed(_value: float, _name: StringName) -> void:
	_on_prologue_input_changed()


func _on_prologue_input_changed() -> void:
	if is_instance_valid(journey_context): journey_context.draft_changed()
	if official_sequence_active:
		return
	_stop_playback()
	live_state_key = ""
	animate_next_live_refresh = true
	_schedule_live_refresh()
	status_label.text = _t(&"hardware.status.input_changed")
	status_label.add_theme_color_override("font_color", ACCENT)
	PlaytestData.record_action(&"hardware_foundations", current_level_id, &"test_input_changed")


func _current_prologue_inputs() -> Dictionary:
	var values: Dictionary = {}
	for signal_name: StringName in prologue_input_controls:
		var control: Control = prologue_input_controls[signal_name]
		if control is CheckButton:
			values[signal_name] = int((control as CheckButton).button_pressed)
		elif control is SpinBox:
			values[signal_name] = int((control as SpinBox).value)
	return values


func _format_value_dictionary(values: Dictionary) -> String:
	var keys: Array[String] = []
	for key: Variant in values:
		keys.append(String(key))
	keys.sort()
	var parts := PackedStringArray()
	for key: String in keys:
		var value: Variant = values.get(StringName(key), values.get(key, 0))
		if value is DigitalValue:
			parts.append("%s=%s" % [key, (value as DigitalValue).display_text()])
		else:
			parts.append("%s=%s" % [key, value])
	return "  ".join(parts)


func _seal_prologue_component() -> void:
	if current_phase != &"prologue" or not official_passed or sealing:
		return
	var live_circuit: LogicCircuit = _circuit_from_graph()
	if live_circuit.canonical_signature() != passing_topology_signature:
		_invalidate_official_evidence(_t(&"hardware.status.seal_stale"))
		return
	pending_sealed_circuit = live_circuit.duplicate_circuit()
	pending_visual_snapshot = _freeze_visual_layout(live_circuit)
	sealing_level_id = current_level_id
	sealing = true
	sealing_elapsed = 0.0
	_stop_playback()
	encapsulation_effect.begin(StringName(current_level_definition.get("seal_name", &"")))
	seal_button.disabled = true
	status_label.text = _t(&"hardware.status.sealing")
	status_label.add_theme_color_override("font_color", PURPLE)


func _finish_prologue_encapsulation() -> void:
	_save_active_workbench()
	var finished_level: StringName = sealing_level_id
	var was_completed: bool = bool(completed_levels.get(finished_level, false))
	var component_name := StringName(current_level_definition.get("seal_name", &""))
	var behavior_kind := StringName(current_level_definition.get("seal_kind", &""))
	var reusable := ReusableComponentType.new(
		component_name, behavior_kind, finished_level, pending_sealed_circuit
	)
	reusable.visual_snapshot = pending_visual_snapshot.duplicate(true)
	pending_visual_snapshot.clear()
	var invalidated_levels: Array[StringName] = player_content.install_reusable(
		finished_level, reusable, level_catalog
	)
	if TaskNavigation.offline_tester_enabled():
		_install_offline_reference_library()
	if not invalidated_levels.is_empty():
		SystemChapter.invalidate_prologue()
	sealing = false
	sealing_level_id = &""
	pending_sealed_circuit = null
	encapsulation_effect.finish()
	current_phase = &"prologue_complete"
	PlaytestData.level_completed(&"hardware_foundations", finished_level)
	prologue_level_completed_view = true
	graph.branch_edit_enabled = false
	graph.connection_validator = func(_a: StringName, _b: int, _c: StringName, _d: int) -> bool: return false
	_build_prologue_complete_side(component_name)
	status_label.text = _t(&"hardware.prologue.created", [component_name])
	status_label.add_theme_color_override("font_color", GOOD)
	trace_caption_label.text = _t(&"hardware.prologue.sealed_trace", [component_name])
	_refresh_workbench_menu()
	_refresh_hint_controls()
	if continue_after_seal:
		continue_after_seal = false
		_continue_to_next_level(finished_level)
		return
	if not was_completed: _show_level_completion(finished_level)
	else: preload("res://src/ui/ui_cue.gd").met(self, true)


func _invalidate_downstream_progress(changed_level: StringName) -> void:
	player_content.invalidate_dependents(changed_level, level_catalog)
	SystemChapter.invalidate_prologue()


func _library_names_for_level(level_id: StringName) -> Array[StringName]:
	return level_catalog.reward_names(level_id)


func _show_prologue_completion(level_id: StringName) -> void:
	if current_level_id != level_id:
		return
	if level_id == &"load_store":
		var movie: CinematicPlayer = preload("res://src/ui/cinematic_player.gd").present_once(self, &"prologue_complete")
		if movie != null:
			await movie.finished
			movie.queue_free()
			await preload("res://src/lab/cinematic_artifact.gd").present_prologue(self, player_content.component_library)
	_show_level_completion(level_id)


func _build_prologue_complete_side(component_name: StringName = &"") -> void:
	if current_level_id == &"load_store":
		SystemChapter.capture_prologue(player_content.component_library)
	_clear_container(task_box)
	task_box.add_child(_side_heading(
		_t(&"hardware.prologue.complete.title"), _t(&"hardware.prologue.complete.subtitle")
	))
	var created := Label.new()
	created.text = _t(&"hardware.prologue.complete.bridge") if component_name.is_empty() \
		else _t(&"hardware.prologue.complete.created", [component_name])
	created.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	created.add_theme_font_size_override("font_size", 22)
	created.add_theme_color_override("font_color", GOOD)
	task_box.add_child(created)
	for recipe: Dictionary in level_catalog.generated_rewards(current_level_id):
		var expanded := Label.new()
		expanded.text = _t(&"hardware.prologue.complete.auto_expand", [
			StringName(recipe.get("name", &""))
		])
		expanded.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		expanded.add_theme_color_override("font_color", ACCENT)
		task_box.add_child(expanded)
	var map_button := Button.new()
	map_button.text = _t(&"hardware.prologue.back_map")
	map_button.pressed.connect(_open_campaign_map)
	task_box.add_child(map_button)
	var completion_scene := String(current_level_definition.get("completion_scene", ""))
	if not completion_scene.is_empty():
		var locality_button := Button.new()
		locality_button.text = _t(StringName(current_level_definition.get(
			"completion_action_key", &"hardware.prologue.open_locality"
		)))
		locality_button.pressed.connect(func() -> void:
			if not can_leave_workbench(): return
			if completion_scene == "res://src/system_lab/system_lab.tscn":
				SystemChapter.capture_prologue(player_content.component_library)
				if TaskNavigation.from_tree:
					# The shared journey map replaces chapter maps. Focus the
					# promised next chapter, not the completed prologue task.
					TaskNavigation.selected = "chapter_1/assembly"
					TaskNavigation.camera_saved = false
			get_tree().change_scene_to_file(completion_scene)
		)
		task_box.add_child(locality_button)


func _play_trace(trace: CircuitTrace, allow_graph_animation: bool = true) -> void:
	_clear_mismatch_markers()
	current_trace = trace
	playback_index = 0
	playback_elapsed = 0.0
	_build_playback_batches(trace)
	playback_running = allow_graph_animation and trace != null and not playback_batches.is_empty()
	pause_button.text = _t(&"hardware.trace.pause")
	if trace == null:
		return
	diagnostics_label.text = _t(&"hardware.diagnostics.trace", [
		int(trace.metrics.get("gate_count", 0)), int(trace.metrics.get("propagation_ticks", 0))
	])
	if not trace.errors.is_empty():
		trace_caption_label.text = _t(&"hardware.trace.blocked", [_trace_error_text(trace, 0)])
		_stop_playback()
	elif playback_running:
		graph.clear_connection_flows()
		trace_caption_label.text = _t(&"hardware.trace.first_wave", [playback_batches.size(), _playback_batch_summary(playback_batches[0])])
	else:
		_apply_trace_signal_states(trace)
	if playback_running and bool(ProjectSettings.get_setting("game/reduced_motion", false)):
		_finish_playback()


func _play_prologue_events(
		events: Array,
		result: PrologueSimulationResult,
		initial_runtime_state: Dictionary = {},
		initial_prior_outputs: Dictionary = {}
	) -> void:
	_clear_mismatch_markers()
	current_trace = null
	prologue_live_result = result
	playback_initial_component_state_text.clear()
	playback_initial_storage_values.clear()
	# A rejected run may have no commit event. Its starting storage still
	# replaces captions left midway through a previous run's playback.
	if _events_have_state_transition(events) or (result != null and not result.is_valid()):
		_prepare_component_playback_state(initial_runtime_state, initial_prior_outputs)
	if _is_storage_level() and (current_level_id == &"alarm" or _events_have_state_transition(events)):
		_prepare_storage_playback_state(initial_runtime_state, initial_prior_outputs)
		playback_initial_storage_values = storage_playback_values.duplicate(true)
	playback_index = 0
	playback_elapsed = 0.0
	_build_prologue_playback_batches(events)
	playback_running = not playback_batches.is_empty() and current_phase != &"prologue_complete"
	pause_button.text = _t(&"hardware.trace.pause")
	if result == null:
		return
	diagnostics_label.text = _t(&"hardware.prologue.trace.metrics", [
		result.settle_ticks, current_circuit.wires.size(), events.size()
	])
	if not result.errors.is_empty():
		trace_caption_label.text = _t(&"hardware.trace.blocked", [_prologue_result_errors(result)])
		playback_running = false
	elif playback_running:
		graph.clear_connection_flows()
		trace_caption_label.text = _t(&"hardware.trace.first_wave", [
			playback_batches.size(), _playback_batch_summary(playback_batches[0])
		])
	else:
		_apply_prologue_live_result(result, not _events_have_state_transition(events))
	if current_level_id == &"alarm" and not playback_running:
		_update_storage_monitor(result, result.runtime_state)

	if playback_running and bool(ProjectSettings.get_setting("game/reduced_motion", false)):
		_finish_playback()


func _events_have_state_transition(events: Array) -> bool:
	for event: Variant in events:
		if event != null and event.kind == &"state_transition":
			return true
	return false


func _prepare_component_playback_state(
		initial_runtime_state: Dictionary,
		initial_prior_outputs: Dictionary
	) -> void:
	# These are presentation snapshots of the sequence's real starting state.
	# A new official sequence must not retain captions from the previous debug run.
	for component_id: StringName in component_state_labels:
		var component: LogicComponent = component_catalog.get(component_id)
		if component == null:
			continue
		var text: String
		match component.kind:
			LogicComponentType.KIND_SR_LATCH:
				var q: DigitalValue = initial_prior_outputs.get(PrologueSimulationResultType.output_key(component_id, 0))
				var nq: DigitalValue = initial_prior_outputs.get(PrologueSimulationResultType.output_key(component_id, 1))
				text = _t(&"hardware.storage.component.latch", [
					q.display_text() if q != null else "—",
					nq.display_text() if nq != null else "—",
				])
			LogicComponentType.KIND_REGISTER1, LogicComponentType.KIND_REGISTER4:
				var registers: Dictionary = initial_runtime_state.get("registers", {})
				text = _t(&"hardware.storage.component.register", [
					DigitalValueType.known(component.output_width(0), int(registers.get(component_id, 0))).display_text()
				])
			LogicComponentType.KIND_RAM2X4:
				var memories: Dictionary = initial_runtime_state.get("ram", {})
				var raw: Array = memories.get(component_id, [0, 0])
				text = _t(&"hardware.storage.component.ram", [
					DigitalValueType.known(4, int(raw[0]) if raw.size() > 0 else 0).display_text(),
					DigitalValueType.known(4, int(raw[1]) if raw.size() > 1 else 0).display_text(),
				])
			_:
				continue
		playback_initial_component_state_text[component_id] = text
	_restore_component_playback_state()


func _restore_component_playback_state() -> void:
	for component_id: StringName in playback_initial_component_state_text:
		if not component_state_labels.has(component_id):
			continue
		var text: String = playback_initial_component_state_text[component_id]
		component_idle_state_text[component_id] = text
		var label: Label = component_state_labels[component_id]
		label.text = text
		label.add_theme_color_override("font_color", PURPLE)


func _prepare_storage_playback_state(
		initial_runtime_state: Dictionary,
		initial_prior_outputs: Dictionary
	) -> void:
	storage_playback_values.clear()
	match current_level_id:
		&"alarm":
			# Keep the last committed observation until playback finishes.
			# The observer has no outputs; use its actual incoming port evidence.
			var incoming: Array[LogicWire] = []
			for wire: LogicWire in _circuit_from_graph().wires:
				if wire.to_component == &"ALARM" and wire.to_port == 0:
					incoming.append(wire)
			if incoming.size() == 1:
				var key: String = PrologueSimulationResultType.output_key(incoming[0].from_component, incoming[0].from_port)
				var prior: DigitalValue = initial_prior_outputs.get(key)
				if prior != null:
					storage_playback_values[&"ALARM"] = prior.duplicate_value()
		&"latch":
			# Q/NQ belong to the player's output interface, not authored gate IDs.
			var circuit: LogicCircuit = _circuit_from_graph()
			for observer: LogicComponent in circuit.components.values():
				if not observer.is_observer() or observer.signal_name not in [&"Q", &"NQ"]:
					continue
				var drivers: Array[DigitalValue] = []
				var missing: bool = false
				for wire: LogicWire in circuit.wires:
					if wire.to_component != observer.id or wire.to_port != 0:
						continue
					var key: String = PrologueSimulationResultType.output_key(wire.from_component, wire.from_port)
					var prior: DigitalValue = initial_prior_outputs.get(key)
					if prior == null:
						missing = true
					else:
						drivers.append(prior)
				if not missing and not drivers.is_empty():
					storage_playback_values[observer.signal_name] = DigitalValueType.resolve(drivers, observer.input_width(0))
		&"register":
			_store_initial_playback_output(initial_prior_outputs, &"LATCH", 1)
			if not storage_playback_values.has(&"LATCH"):
				storage_playback_values[&"LATCH"] = DigitalValueType.low()
		&"delay":
			for id: StringName in component_catalog:
				if component_catalog[id].kind == LogicComponentType.KIND_REGISTER4:
					storage_playback_values[id] = DigitalValueType.known(4, int(initial_runtime_state.get("registers", {}).get(id, 0)))
		&"ram":
			var registers: Dictionary = initial_runtime_state.get("registers", {})
			storage_playback_values[&"REG_0"] = DigitalValueType.known(
				4, int(registers.get(&"REG_0", 0))
			)
			storage_playback_values[&"REG_1"] = DigitalValueType.known(
				4, int(registers.get(&"REG_1", 0))
			)
	_update_storage_playback_monitor()


func _store_initial_playback_output(
		initial_prior_outputs: Dictionary,
		component_id: StringName,
		width: int
	) -> void:
	var key: String = PrologueSimulationResultType.output_key(component_id, 0)
	var value: DigitalValue = initial_prior_outputs.get(key)
	if value != null:
		storage_playback_values[component_id] = value.duplicate_value()


func _update_storage_playback_monitor() -> void:
	if storage_state_label == null or not is_instance_valid(storage_state_label):
		return
	var state_text: String = _t(&"hardware.storage.state.unknown")
	match current_level_id:
		&"alarm":
			var value: DigitalValue = storage_playback_values.get(&"ALARM")
			state_text = _t(&"exploration.alarm.monitor", [value.display_text() if value != null else "—"])
		&"latch":
			if not storage_playback_values.has(&"Q") \
					or not storage_playback_values.has(&"NQ"):
				storage_state_label.text = _t(&"hardware.storage.state.initial_latch")
				return
			state_text = _t(&"hardware.storage.state.latch", [
				(storage_playback_values[&"Q"] as DigitalValue).display_text(),
				(storage_playback_values[&"NQ"] as DigitalValue).display_text(),
			])
		&"register":
			state_text = _t(&"hardware.storage.state.register", [
				(storage_playback_values.get(&"LATCH", DigitalValueType.low()) as DigitalValue).display_text()
			])
		&"delay":
			state_text = _t(&"exploration.delay.monitor", [(storage_playback_values.get(_delay_output_source(), DigitalValueType.known(4, 0)) as DigitalValue).display_text()])
		&"ram":
			state_text = _t(&"hardware.storage.state.ram", [
				(storage_playback_values.get(&"REG_0", DigitalValueType.known(4, 0)) as DigitalValue).display_text(),
				(storage_playback_values.get(&"REG_1", DigitalValueType.known(4, 0)) as DigitalValue).display_text(),
			])
	storage_state_label.text = _t(&"exploration.alarm.prior" if current_level_id == &"alarm" else &"hardware.storage.state.committed", [state_text])
	storage_state_label.add_theme_color_override("font_color", PURPLE)


func _build_prologue_playback_batches(events: Array) -> void:
	playback_batches.clear()
	var events_by_step: Dictionary = {}
	for event_variant: Variant in events:
		var event: PrologueEvent = event_variant
		if event == null:
			continue
		if not events_by_step.has(event.visual_step):
			events_by_step[event.visual_step] = []
		(events_by_step[event.visual_step] as Array).append(event)
	var steps: Array[int] = []
	for step_variant: Variant in events_by_step:
		steps.append(int(step_variant))
	steps.sort()
	for step: int in steps:
		var batch_events: Array = events_by_step[step]
		var tick: int = (batch_events[0] as PrologueEvent).tick if not batch_events.is_empty() else 0
		playback_batches.append({"visual_step": step, "tick": tick, "events": batch_events})


func _build_playback_batches(trace: CircuitTrace) -> void:
	playback_batches.clear()
	if trace == null:
		return
	var events_by_step: Dictionary = {}
	for event: CircuitEvent in trace.events:
		if not events_by_step.has(event.visual_step):
			events_by_step[event.visual_step] = []
		(events_by_step[event.visual_step] as Array).append(event)
	var steps: Array[int] = []
	for step: int in events_by_step:
		steps.append(step)
	steps.sort()
	for step: int in steps:
		var events: Array = events_by_step[step]
		var tick: int = (events[0] as CircuitEvent).tick if not events.is_empty() else 0
		playback_batches.append({"visual_step": step, "tick": tick, "events": events})


func _playback_batch_duration(_batch: Dictionary) -> float:
	return clock_period_seconds


func _playback_batch_summary(batch: Dictionary) -> String:
	var wire_count: int = 0
	var component_count: int = 0
	var state_count: int = 0
	for event: Variant in batch.get("events", []):
		if event.kind == &"wire_signal":
			wire_count += 1
		elif event.kind == &"state_transition":
			state_count += 1
		else:
			component_count += 1
	var parts: PackedStringArray = []
	if component_count > 0:
		parts.append(_t(&"hardware.trace.component_count", [component_count]))
	if state_count > 0:
		parts.append(_t(&"hardware.trace.state_count", [state_count]))
	if wire_count > 0:
		parts.append(_t(&"hardware.trace.wire_count", [wire_count]))
	return _t(&"hardware.trace.parallel_summary", [" + ".join(parts)])


func _show_playback_batch(batch: Dictionary, progress: float) -> void:
	_reset_component_feedback()
	_reset_connection_activity()
	trace_caption_label.text = _t(&"hardware.trace.wave", [
		playback_index + 1, playback_batches.size(), int(batch.get("tick", 0)), _playback_batch_summary(batch)
	])
	var wire_pulses: Array[Dictionary] = []
	trace_overlay.component_pulses.clear()
	var has_wire: bool = false
	for event: Variant in batch.get("events", []):
		if event.kind == &"wire_signal":
			has_wire = true
			break
	for event: Variant in batch.get("events", []):
		if event.kind == &"wire_signal":
			var path: PackedVector2Array = _connection_curve(event.from_component, event.from_port, event.to_component, event.to_port)
			var wire_high: bool = _event_is_high(event)
			wire_pulses.append({
				"path": path, "progress": progress, "value": wire_high,
				"from_node": event.from_component, "from_port": event.from_port,
				"to_node": event.to_component, "to_port": event.to_port,
				"display": _event_value_text(event),
				"color": WirePaletteType.color(graph.get_connection_color_index(
					event.from_component, event.from_port, event.to_component, event.to_port
				)),
			})
			graph.set_connection_flow(
				event.from_component, event.from_port, event.to_component, event.to_port,
				_event_logic_state(event), progress
			)
			active_connections.append(event.to_dictionary())
			_activate_routing_endpoint(event.from_component, wire_high)
			_activate_routing_endpoint(event.to_component, wire_high)
			continue
		var node: GraphNode = component_nodes.get(event.component_id)
		var component: LogicComponent = component_catalog.get(event.component_id)
		if node == null or component == null:
			continue
		var component_progress: float = progress
		if component.is_observer() and has_wire:
			component_progress = clampf((progress - 0.58) / 0.42, 0.0, 1.0)
			if component_progress <= 0.0:
				continue
		if not active_components.has(event.component_id):
			active_components.append(event.component_id)
		var event_high: bool = _event_is_high(event)
		var color: Color = SIGNAL_HIGH if event_high else SIGNAL_LOW
		_set_node_style(event.component_id, color, true)
		trace_overlay.component_pulses.append({"node": node, "progress": component_progress, "color": color})
		var event_caption: String = _event_caption(event, component)
		var state: Label = component_state_labels.get(event.component_id)
		if state != null:
			state.text = event_caption
			state.add_theme_color_override("font_color", color)
		_set_component_activity(event.component_id, component_progress, event)
	active_component = active_components[0] if not active_components.is_empty() else &""
	active_connection = active_connections[0] if not active_connections.is_empty() else {}
	trace_overlay.show_parallel(wire_pulses)
	if progress >= 1.0:
		for event: Variant in batch.get("events", []):
			_commit_event_presentation(event)
			if event is PrologueEvent and event.kind == &"state_transition":
				_commit_state_event_readout(event as PrologueEvent)


func _commit_state_event_readout(event: PrologueEvent) -> void:
	_commit_storage_playback_value(event)
	var component: LogicComponent = component_catalog.get(event.component_id)
	if component == null or not component_state_labels.has(event.component_id):
		return
	var text: String = _event_value_text(event)
	match component.kind:
		LogicComponentType.KIND_SR_LATCH:
			var nq: String = "—"
			if event.value != null and event.value.is_known():
				nq = str(0 if event.value.bit() else 1)
			text = _t(&"hardware.storage.component.latch", [_event_value_text(event), nq])
		LogicComponentType.KIND_REGISTER1, LogicComponentType.KIND_REGISTER4:
			text = _t(&"hardware.storage.component.register", [_event_value_text(event)])
		LogicComponentType.KIND_RAM2X4:
			if event.message_args.size() >= 4:
				text = _t(&"hardware.storage.component.ram", [
					String(event.message_args[2]), String(event.message_args[3])
				])
	component_idle_state_text[event.component_id] = text


func _commit_storage_playback_value(event: PrologueEvent) -> void:
	if not _is_storage_level() or event.value == null:
		return
	if current_level_id == &"latch":
		# The complete case result binds both observations to the real topology.
		# Publish them together at the state boundary; retain the prior snapshot
		# for replay, including renamed gates, routed outputs and nonzero ports.
		if event.kind == &"state_transition" and prologue_live_result != null and prologue_live_result.is_valid():
			_update_storage_monitor(prologue_live_result)
		return
	var relevant: bool = event.component_id in (
		current_level_definition.get("state_feedback_components", []) as Array
	)
	if not relevant:
		return
	storage_playback_values[event.component_id] = event.value.duplicate_value()
	_update_storage_playback_monitor()


func _event_is_high(event: Variant) -> bool:
	if event is PrologueEvent:
		var digital: DigitalValue = (event as PrologueEvent).value
		return digital != null and digital.is_known() and digital.value != 0
	return bool(event.value)


func _event_logic_state(event: Variant) -> int:
	if event is PrologueEvent:
		return _digital_logic_state((event as PrologueEvent).value)
	return LogicSignalType.HIGH if bool(event.value) else LogicSignalType.LOW


func _commit_event_presentation(event: Variant) -> void:
	if event == null:
		return
	if event.kind == &"wire_signal":
		graph.set_connection_signal_state(
			event.from_component, event.from_port, event.to_component, event.to_port,
			_event_logic_state(event)
		)
		var target: GraphNode = component_nodes.get(event.to_component)
		if target != null and event.to_port >= 0 and event.to_port < target.get_input_port_count():
			target.set_slot_color_left(
				target.get_input_port_slot(event.to_port), _signal_color(_event_logic_state(event))
			)
		return
	var component_id: StringName = event.component_id
	var component: LogicComponent = component_catalog.get(component_id)
	if component == null:
		return
	if event is CircuitEvent:
		var input_states: Array[int] = []
		for value: bool in (event as CircuitEvent).input_values:
			input_states.append(LogicSignalType.HIGH if value else LogicSignalType.LOW)
		_set_component_port_states(component_id, _event_logic_state(event), input_states)
		return
	if event is PrologueEvent:
		var prologue_event := event as PrologueEvent
		var outputs: Array[DigitalValue] = []
		for port: int in range(component.output_count()):
			outputs.append(DigitalValueType.high_z(component.output_width(port)))
		var output_port: int = _event_output_port(event)
		if output_port >= 0 and output_port < outputs.size():
			outputs[output_port] = prologue_event.value.duplicate_value()
		_set_component_digital_port_states(
			component_id, outputs, prologue_event.input_values
		)


func _event_value_text(event: Variant) -> String:
	if event is PrologueEvent:
		var digital: DigitalValue = (event as PrologueEvent).value
		return digital.display_text() if digital != null else "Z"
	return str(int(bool(event.value)))


func _event_caption(event: Variant, component: LogicComponent) -> String:
	if event is PrologueEvent:
		var prologue_event := event as PrologueEvent
		if not prologue_event.message_key.is_empty() \
				and (prologue_event.kind == &"state_transition" or not prologue_event.message_args.is_empty()):
			return _t(prologue_event.message_key, prologue_event.message_args)
	return _t(&"hardware.trace.process", [
		_component_kind_text(component.kind), _event_value_text(event)
	])


func _activate_routing_endpoint(component_id: StringName, value: bool) -> void:
	var component: LogicComponent = component_catalog.get(component_id)
	if component == null or not component.is_routing_node():
		return
	if not active_components.has(component_id):
		active_components.append(component_id)
	_set_node_style(component_id, SIGNAL_HIGH if value else SIGNAL_LOW, true)


func _show_circuit_event(event: CircuitEvent, progress: float) -> void:
	_show_playback_batch({"visual_step": event.visual_step, "tick": event.tick, "events": [event]}, progress)


func _connection_curve(from_node: StringName, from_port: int, to_node: StringName, to_port: int) -> PackedVector2Array:
	var source: GraphNode = component_nodes.get(from_node)
	var target: GraphNode = component_nodes.get(to_node)
	if source == null or target == null or from_port >= source.get_output_port_count() or to_port >= target.get_input_port_count():
		return PackedVector2Array()
	var graph_curve: PackedVector2Array = graph.connection_curve({
		"from_node": from_node,
		"from_port": from_port,
		"to_node": to_node,
		"to_port": to_port,
	})
	var overlay_curve := PackedVector2Array()
	var overlay_inverse: Transform2D = trace_overlay.get_global_transform().affine_inverse()
	for point: Vector2 in graph_curve:
		overlay_curve.append(overlay_inverse * (graph.get_global_transform() * point))
	return overlay_curve


func _finish_playback() -> void:
	playback_running = false
	playback_index = playback_batches.size()
	playback_elapsed = 0.0
	pause_button.text = _t(&"hardware.trace.replay")
	_reset_component_feedback()
	_reset_connection_activity()
	trace_overlay.clear_event()
	if current_trace != null and current_trace.is_valid():
		_apply_trace_signal_states(current_trace)
		trace_caption_label.text = _t(&"hardware.trace.complete")
	elif prologue_live_result != null and prologue_live_result.is_valid():
		_apply_prologue_live_result(prologue_live_result)
		_update_storage_monitor(prologue_live_result, prologue_runtime_state)
		trace_caption_label.text = _t(&"hardware.trace.complete")
	if current_level_id == &"alarm" and prologue_live_result != null:
		_update_storage_monitor(prologue_live_result, prologue_runtime_state)
	_queue_official_case_completion()


func _stop_playback() -> void:
	playback_initial_component_state_text.clear()
	playback_initial_storage_values.clear()
	playback_running = false
	playback_index = 0
	playback_elapsed = 0.0
	playback_batches.clear()
	active_components.clear()
	active_connections.clear()
	active_component = &""
	active_connection = {}
	if trace_overlay != null:
		trace_overlay.clear_event()
	if graph != null:
		_reset_connection_activity()
	_reset_component_feedback()
	if prologue_live_result != null and (current_level_id == &"alarm" or prologue_live_result.is_valid()):
		_update_storage_monitor(prologue_live_result, prologue_runtime_state)


func _restore_storage_playback_monitor() -> void:
	_restore_component_playback_state()
	if current_level_id == &"alarm":
		_update_storage_playback_monitor()
	else:
		# Live previews have no commit boundary and must not resurrect an older
		# run's prior snapshot when their animation is replayed.
		for batch: Dictionary in playback_batches:
			if _events_have_state_transition(batch.get("events", [])):
				storage_playback_values = playback_initial_storage_values.duplicate(true)
				_update_storage_playback_monitor()
				return


func _toggle_playback() -> void:
	if playback_batches.is_empty() and (current_trace == null or current_trace.events.is_empty()):
		status_label.text = _t(&"hardware.status.trace_control_requires_run")
		return
	if playback_batches.is_empty() and current_trace != null:
		_build_playback_batches(current_trace)
	if playback_index >= playback_batches.size():
		_restore_storage_playback_monitor()
		playback_index = 0
		playback_elapsed = 0.0
	playback_running = not playback_running
	pause_button.text = _t(&"hardware.trace.pause") if playback_running else _t(&"hardware.trace.resume")


func _step_playback() -> void:
	if playback_batches.is_empty() and (current_trace == null or current_trace.events.is_empty()):
		status_label.text = _t(&"hardware.status.trace_step_requires_run")
		return
	playback_running = false
	if playback_batches.is_empty() and current_trace != null:
		_build_playback_batches(current_trace)
	if playback_index >= playback_batches.size():
		_restore_storage_playback_monitor()
		playback_index = 0
	_show_playback_batch(playback_batches[playback_index], 1.0)
	playback_index += 1
	playback_elapsed = 0.0
	if playback_index >= playback_batches.size():
		_finish_playback()
	else:
		pause_button.text = _t(&"hardware.trace.resume")


func _on_clock_period_changed(frequency_hz: float) -> void:
	clock_period_seconds = 1.0 / clampf(
		frequency_hz, MIN_PLAYBACK_FREQUENCY_HZ, MAX_PLAYBACK_FREQUENCY_HZ
	)


func _reset_connection_activity() -> void:
	if graph == null:
		return
	graph.clear_connection_flows()
	for connection: Dictionary in graph.get_connection_list():
		graph.set_connection_activity(connection["from_node"], connection["from_port"], connection["to_node"], connection["to_port"], 0.0)
	active_connections.clear()
	active_connection = {}


func _set_component_activity(
		component_id: StringName,
		progress: float,
		event: Variant = null
	) -> void:
	var visual_progress: float = 1.0 if bool(ProjectSettings.get_setting("game/reduced_motion", false)) else progress
	var input_visuals: Array[Dictionary] = _event_input_visuals(event)
	var output_visual: Dictionary = _event_output_visual(event)
	var output_port: int = _event_output_port(event)
	var symbol: CircuitComponentSymbol = component_symbols.get(component_id)
	if symbol != null:
		symbol.set_processing_state(visual_progress, input_visuals, output_visual)
	var component: LogicComponent = component_catalog.get(component_id)
	var rows: Array = component_row_labels.get(component_id, [])
	if component == null or rows.is_empty():
		return
	var heading := component_nodes[component_id].get_node_or_null("ModuleHeading") as CircuitModuleRow
	if heading != null:
		heading.set_processing_state(visual_progress, input_visuals, output_visual, output_port)
	for row_index: int in range(rows.size()):
		var row: Variant = rows[row_index]
		if row == null:
			continue
		row.set_processing_state(visual_progress, input_visuals, output_visual, output_port)


func _event_input_visuals(event: Variant) -> Array[Dictionary]:
	var visuals: Array[Dictionary] = []
	if event is PrologueEvent:
		for value: DigitalValue in (event as PrologueEvent).input_values:
			visuals.append(_digital_value_visual(value))
	elif event is CircuitEvent:
		for value: bool in (event as CircuitEvent).input_values:
			visuals.append(_bool_value_visual(value))
	return visuals


func _event_output_visual(event: Variant) -> Dictionary:
	if event is PrologueEvent:
		return _digital_value_visual((event as PrologueEvent).value)
	if event is CircuitEvent:
		return _bool_value_visual(bool((event as CircuitEvent).value))
	return {"known": false, "numeric": 0, "text": "Z", "color": SIGNAL_HIGH_Z}


func _event_output_port(event: Variant) -> int:
	if event is PrologueEvent:
		var prologue_port: int = (event as PrologueEvent).from_port
		return prologue_port if prologue_port >= 0 else 0
	if event is CircuitEvent:
		var circuit_port: int = (event as CircuitEvent).from_port
		return circuit_port if circuit_port >= 0 else 0
	return -1


func _bool_value_visual(value: bool) -> Dictionary:
	return {
		"known": true,
		"numeric": 1 if value else 0,
		"text": str(int(value)),
		"color": SIGNAL_HIGH if value else SIGNAL_LOW,
	}


func _digital_value_visual(value: DigitalValue) -> Dictionary:
	if value == null or not value.is_known():
		return {
			"known": false,
			"numeric": 0,
			"text": value.display_text() if value != null else "Z",
			"color": SIGNAL_HIGH_Z,
		}
	return {
		"known": true,
		"numeric": value.value,
		"text": value.display_text(),
		"color": SIGNAL_HIGH if value.value != 0 else SIGNAL_LOW,
	}


func _reset_component_feedback() -> void:
	active_components.clear()
	active_component = &""
	for component_id: StringName in component_nodes:
		var component: LogicComponent = component_catalog.get(component_id)
		if component == null:
			continue
		var symbol: CircuitComponentSymbol = component_symbols.get(component_id)
		if symbol != null:
			symbol.clear_processing_state()
		var heading := component_nodes[component_id].get_node_or_null("ModuleHeading") as CircuitModuleRow
		if heading != null:
			heading.clear_processing_state()
		var rows: Array = component_row_labels.get(component_id, [])
		for row_index: int in range(rows.size()):
			var row: Variant = rows[row_index]
			if row == null:
				continue
			row.clear_processing_state()
		_set_node_style(component_id, PURPLE if component.fixed_terminal else MUTED, false)
		var state: Label = component_state_labels.get(component_id)
		if state != null:
			state.text = component_idle_state_text.get(
				component_id,
				_t(&"state.test_bench") if component.fixed_terminal else _t(&"state.ready")
			)
			state.add_theme_color_override(
				"font_color", PURPLE if component.fixed_terminal or component.is_stateful() else MUTED
			)


func _clear_signal_states() -> void:
	if graph != null:
		graph.clear_connection_signal_values()
	for component_id: StringName in component_symbols:
		(component_symbols[component_id] as CircuitComponentSymbol).clear_signal_state()
		var node: GraphNode = component_nodes.get(component_id)
		if node == null:
			continue
		for input_port: int in range(node.get_input_port_count()):
			node.set_slot_color_left(node.get_input_port_slot(input_port), SIGNAL_LOW)
		for output_port: int in range(node.get_output_port_count()):
			node.set_slot_color_right(node.get_output_port_slot(output_port), SIGNAL_HIGH_Z)
	if graph != null:
		graph.queue_redraw()


func _apply_trace_signal_states(trace: CircuitTrace) -> void:
	if trace == null or graph == null or current_phase == &"sealed":
		return
	var circuit: LogicCircuit = _circuit_from_graph()
	current_circuit = circuit
	live_state = CircuitAnalyzerType.new().analyze(circuit, trace.input_values)
	live_state_key = circuit.canonical_signature() + "|" + _input_value_signature(trace.input_values)
	live_analysis_count += 1
	_apply_live_state(live_state)


func _set_component_port_states(
		component_id: StringName,
		output_state: int,
		input_states: Array[int]
	) -> void:
	var symbol: CircuitComponentSymbol = component_symbols.get(component_id)
	var node: GraphNode = component_nodes.get(component_id)
	if symbol == null or node == null:
		return
	var input_values: Array[bool] = []
	var input_known: Array[bool] = []
	for input_state: int in input_states:
		input_values.append(input_state == LogicSignalType.HIGH)
		input_known.append(LogicSignalType.is_binary(input_state))
	var output_known: bool = LogicSignalType.is_binary(output_state)
	symbol.set_signal_state(output_known, output_state == LogicSignalType.HIGH, input_values, input_known)
	for input_port: int in range(node.get_input_port_count()):
		var input_state: int = input_states[input_port] if input_port < input_states.size() else LogicSignalType.HIGH_Z
		node.set_slot_color_left(node.get_input_port_slot(input_port), _signal_color(input_state))
	for output_port: int in range(node.get_output_port_count()):
		node.set_slot_color_right(node.get_output_port_slot(output_port), _signal_color(output_state))
	if graph != null:
		graph.queue_redraw()


func _signal_color(state: int) -> Color:
	if state == LogicSignalType.HIGH:
		return SIGNAL_HIGH
	if state == LogicSignalType.LOW:
		return SIGNAL_LOW
	return SIGNAL_HIGH_Z


func _set_node_style(component_id: StringName, _color: Color, _active: bool) -> void:
	var node: GraphNode = component_nodes.get(component_id)
	if node == null:
		return
	var component: LogicComponent = component_catalog.get(component_id)
	_apply_component_node_style(node, component)


func _apply_component_node_style(node: GraphNode, component: LogicComponent) -> void:
	var panel_style: StyleBoxFlat
	if component != null and component.is_routing_node():
		panel_style = _compact_stylebox(Color.TRANSPARENT, 0, 0, Color.TRANSPARENT)
	else:
		panel_style = _node_stylebox(Color.TRANSPARENT, 0, 0, Color.TRANSPARENT)
	var title_style: StyleBoxFlat = _compact_stylebox(Color.TRANSPARENT, 0, 0, Color.TRANSPARENT)
	node.add_theme_stylebox_override("panel", panel_style)
	node.add_theme_stylebox_override("panel_selected", panel_style)
	node.add_theme_stylebox_override("titlebar", title_style)
	node.add_theme_stylebox_override("titlebar_selected", title_style)


func _update_tutorial_checklist() -> void:
	# The checklist describes earned requirements, not a new practice run.
	# Re-entering creates fresh interaction flags but must retain saved completion.
	var earned: bool = bool(completed_levels.get(&"tutorial", false))
	var states: Dictionary[StringName, bool] = {
		&"wire": earned or tutorial_created_wire,
		&"input": earned or tutorial_changed_input,
		&"run": earned or tutorial_valid_run,
		&"remove": earned or tutorial_removed_wire,
		&"reconnect": earned or tutorial_reconnected_wire,
	}
	for key: StringName in states:
		var label: Label = tutorial_check_labels.get(key)
		if label == null:
			continue
		var base_text: String = label.text.trim_prefix("○  ").trim_prefix("✓  ")
		label.text = ("✓  " if states[key] else "○  ") + base_text
		label.add_theme_color_override("font_color", GOOD if states[key] else MUTED)
	var complete: bool = earned or (tutorial_created_wire and tutorial_changed_input and tutorial_valid_run and tutorial_removed_wire and tutorial_reconnected_wire)
	var newly_completed: bool = complete and not earned
	if newly_completed:
		player_content.mark_completed(&"tutorial")
		PlaytestData.level_completed(&"hardware_foundations", &"tutorial")
		call_deferred("_show_level_completion", &"tutorial")
	if tutorial_next_button != null:
		tutorial_next_button.disabled = not complete
		tutorial_next_button.text = _t(&"hardware.tutorial.begin_challenge") if complete else _t(&"hardware.tutorial.complete_five")
	_update_tutorial_goal()


func _update_tutorial_goal() -> void:
	if current_level_id != &"tutorial" or hint_mode or mission_summary_button == null:
		return
	# Keep the wiring instruction until both lesson connections exist; earned
	# action flags still own completion and survive the later removal exercise.
	var wired: bool = graph.is_node_connected(&"A_IN", 0, &"NOT_1", 0) and graph.is_node_connected(&"NOT_1", 0, &"LAMP", 0)
	var states: Array[bool] = [tutorial_created_wire and (wired or tutorial_valid_run), tutorial_changed_input, tutorial_valid_run,
		tutorial_removed_wire, tutorial_reconnected_wire]
	if bool(completed_levels.get(&"tutorial", false)):
		states.fill(true)
	if tutorial_coach != null and tutorial_coach.visible:
		var bench: Control = desktop_windows.get(&"test_bench")
		var reopen_bench: bool = states.find(false) in [1, 2] and bench != null and not bench.is_visible_in_tree()
		if _tutorial_needs_reconnection_practice():
			var english: bool = Localization.current_locale() == "en"
			tutorial_coach.show_guidance(states, "Resume" if english else "继续接线练习",
				"Your circuit is already wired. Hold the right mouse button across a wire to remove it, then reconnect it to continue practicing." if english else "电路已经接好了。按住右键划过一条线，把它拆掉，再接回去，继续练习。")
		elif reopen_bench:
			var english: bool = Localization.current_locale() == "en"
			var instruction: String = ("Click %s at the bottom to reopen it." if english else "点击底部的「%s」重新打开面板。") % _desktop_window_name(&"test_bench")
			tutorial_coach.update_states(states, instruction)
		else:
			tutorial_coach.update_states(states)
		_point_tutorial_guide(states, reopen_bench)
	var steps: Array[StringName] = [&"wire", &"input", &"run", &"remove", &"reconnect"]
	var completed: int = 0
	var next: StringName = &""
	for index: int in range(states.size()):
		if states[index]:
			completed += 1
		elif next.is_empty():
			next = steps[index]
	if not next.is_empty():
		mission_summary_button.text = _t(&"hardware.goal.tutorial_step", [completed,
			_t(StringName("hardware.tutorial.check.%s" % next))])
	else:
		mission_summary_button.text = _t(&"hardware.goal.tutorial_complete")
	mission_summary_button.tooltip_text = mission_summary_button.text


func _component_tooltip(component: LogicComponent) -> String:
	var description: String = ""
	match component.kind:
		LogicComponentType.KIND_INPUT:
			description = _t(&"hardware.tooltip.input")
		LogicComponentType.KIND_OUTPUT:
			description = _t(&"hardware.tooltip.output")
		LogicComponentType.KIND_LAMP:
			description = _t(&"hardware.tooltip.lamp")
		LogicComponentType.KIND_AND:
			description = _t(&"hardware.tooltip.and")
		LogicComponentType.KIND_OR:
			description = _t(&"hardware.tooltip.or")
		LogicComponentType.KIND_XOR:
			description = _t(&"hardware.tooltip.xor")
		LogicComponentType.KIND_NOT:
			description = _t(&"hardware.tooltip.not")
		LogicComponentType.KIND_NOR:
			description = _t(&"hardware.tooltip.nor")
		LogicComponentType.KIND_JUNCTION:
			description = _t(&"hardware.tooltip.junction")
		_:
			description = _t(StringName("hardware.tooltip.%s" % String(component.kind)))
			if description == "hardware.tooltip.%s" % String(component.kind):
				description = "%s — %s" % [component.display_name, _t(&"hardware.tooltip.logic_component")]
	if component.kind in [LogicComponentType.KIND_INPUT, LogicComponentType.KIND_OUTPUT, LogicComponentType.KIND_LAMP]:
		var width: int = component.output_width(0) if component.kind == LogicComponentType.KIND_INPUT else component.input_width(0)
		description = String(component.signal_name) + " · " + SignalNotationType.width_text(width) + "\n" + description + "\n" + _t(&"signal.width.range", [width, (1 << width) - 1])
	return description


func _show_component_inspector(component_id: StringName) -> void:
	var component: LogicComponent = component_catalog.get(component_id)
	if component == null or component_inspector_box == null:
		return
	_clear_container(component_inspector_box)
	var title := Label.new()
	title.text = _component_inspector_title(component)
	title.add_theme_font_size_override("font_size", UiTypographyType.SUBTITLE_SIZE)
	title.add_theme_font_override("font", UiTypographyType.HEADING_FONT)
	title.add_theme_color_override("font_color", ACCENT)
	component_inspector_box.add_child(title)
	var kind := Label.new()
	kind.text = _t(&"hardware.inspector.stateful") if component.is_stateful() else _t(&"hardware.inspector.combinational")
	kind.add_theme_color_override("font_color", MUTED)
	component_inspector_box.add_child(kind)
	if component.is_reusable_abstraction():
		var ownership := Label.new()
		ownership.text = _t(&"hardware.inspector.built_by_you")
		ownership.add_theme_color_override("font_color", GOOD)
		component_inspector_box.add_child(ownership)
	_add_inspector_section(_t(&"hardware.inspector.function"), _component_tooltip(component))
	var port_lines := PackedStringArray()
	for port: int in range(component.input_count()):
		port_lines.append("%s  %s [%d]" % [
			_t(&"hardware.inspector.input_port"),
			component.input_port_name(port), component.input_width(port),
		])
	for port: int in range(component.output_count()):
		port_lines.append("%s  %s [%d]" % [
			_t(&"hardware.inspector.output_port"),
			component.output_port_name(port), component.output_width(port),
		])
	_add_inspector_section(
		_t(&"hardware.inspector.ports"),
		_t(&"hardware.inspector.no_ports") if port_lines.is_empty() else "\n".join(port_lines)
	)
	var behavior_key := StringName("hardware.inspector.behavior.%s" % String(component.kind))
	var behavior_text: String = _t(behavior_key)
	if behavior_text == String(behavior_key):
		behavior_text = _component_tooltip(component)
	_add_inspector_section(_t(&"hardware.inspector.behavior"), behavior_text)
	var provenance_key: StringName = &"hardware.inspector.provenance.builtin"
	if component.fixed_terminal:
		provenance_key = &"hardware.inspector.provenance.test_bench"
	elif component.is_reusable_abstraction():
		provenance_key = &"hardware.inspector.provenance.player"
	_add_inspector_section(_t(&"hardware.inspector.provenance"), _t(provenance_key))
	var term_id: StringName = _component_handbook_term(component.kind)
	if not term_id.is_empty():
		var handbook_button := Button.new()
		handbook_button.text = _t(&"hardware.inspector.open_handbook")
		handbook_button.pressed.connect(_open_mission_term.bind(term_id))
		component_inspector_box.add_child(handbook_button)
	var inspector_window: FloatingInstrumentPanel = desktop_windows.get(&"inspector")
	if inspector_window != null:
		inspector_window.show_instrument()
		inspector_window.set_minimized(false)
		# Inspecting a part must not rearrange the player's other instruments.
		inspector_window.fit_to_parent(10.0)
		_focus_desktop_window(&"inspector")
	if not current_level_id.is_empty():
		PlaytestData.record_tool_opened(&"hardware_foundations", current_level_id, &"component_inspector")


func _add_inspector_section(section_title: String, body: String) -> void:
	var heading := Label.new()
	heading.text = section_title
	heading.add_theme_color_override("font_color", WARNING)
	component_inspector_box.add_child(heading)
	var detail := Label.new()
	detail.text = body
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	component_inspector_box.add_child(detail)


func _component_handbook_term(kind: StringName) -> StringName:
	var terms := {
		LogicComponentType.KIND_AND: &"and_gate",
		LogicComponentType.KIND_OR: &"or_gate",
		LogicComponentType.KIND_XOR: &"xor_gate",
		LogicComponentType.KIND_NOT: &"not_gate",
		LogicComponentType.KIND_NOR: &"nor_gate",
		LogicComponentType.KIND_HALF_ADDER: &"half_adder",
		LogicComponentType.KIND_FULL_ADDER: &"full_adder",
		LogicComponentType.KIND_MUX4: &"multiplexer",
		LogicComponentType.KIND_MUX2_WORD: &"multiplexer",
		LogicComponentType.KIND_ALU1: &"alu",
		LogicComponentType.KIND_ALU4: &"alu",
		LogicComponentType.KIND_SR_LATCH: &"sr_latch",
		LogicComponentType.KIND_REGISTER1: &"register",
		LogicComponentType.KIND_REGISTER4: &"register",
		LogicComponentType.KIND_DECODER1_TO_2: &"decoder",
		LogicComponentType.KIND_RAM2X4: &"ram",
		LogicComponentType.KIND_CONTROL: &"controller",
		LogicComponentType.KIND_TINY_COMPUTER: &"cpu",
	}
	return StringName(terms.get(kind, &""))


func _component_inspector_title(component: LogicComponent) -> String:
	if component.kind in [LogicComponentType.KIND_INPUT, LogicComponentType.KIND_OUTPUT, LogicComponentType.KIND_LAMP]:
		return _component_display_name(component)
	return _component_kind_text(component.kind)


func _component_display_name(component: LogicComponent) -> String:
	match component.kind:
		LogicComponentType.KIND_INPUT:
			return _t(&"hardware.component.test_input", [component.signal_name])
		LogicComponentType.KIND_OUTPUT:
			return _t(&"hardware.component.probe", [component.signal_name])
		LogicComponentType.KIND_LAMP:
			return _t(&"hardware.component.output_lamp")
	return component.display_name


func _component_kind_text(kind: StringName) -> String:
	match kind:
		LogicComponentType.KIND_INPUT: return _t(&"hardware.kind.input")
		LogicComponentType.KIND_OUTPUT: return _t(&"hardware.kind.output")
		LogicComponentType.KIND_LAMP: return _t(&"hardware.kind.lamp")
		LogicComponentType.KIND_JUNCTION: return _t(&"hardware.kind.junction")
	var translated: String = _t(StringName("hardware.kind.%s" % String(kind)))
	return String(kind).to_upper() if translated == "hardware.kind.%s" % String(kind) else translated


func _desktop_window_name(id: StringName) -> String:
	match id:
		&"task": return _t(&"hardware.window.mission")
		&"components": return _t(&"hardware.component_menu.button")
		&"inspector": return _t(&"hardware.inspector.title")
	return _t(&"device.test_bench")


func _trace_error_text(trace: CircuitTrace, index: int) -> String:
	if trace == null or index < 0 or index >= trace.errors.size():
		return ""
	if index < trace.error_specs.size():
		return Localization.text_from_spec(trace.error_specs[index])
	return trace.errors[index]


func _trace_errors_text(trace: CircuitTrace) -> String:
	var parts := PackedStringArray()
	for index: int in range(trace.errors.size()):
		parts.append(_trace_error_text(trace, index))
	return " ".join(parts)


func _t(key: StringName, arguments: Array = []) -> String:
	return Localization.text(key, arguments)


func _stylebox(color: Color, radius: int, border_width: int = 0, border_color: Color = Color.TRANSPARENT) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.corner_radius_top_left = radius
	box.corner_radius_top_right = radius
	box.corner_radius_bottom_left = radius
	box.corner_radius_bottom_right = radius
	box.border_width_left = border_width
	box.border_width_top = border_width
	box.border_width_right = border_width
	box.border_width_bottom = border_width
	box.border_color = border_color
	box.content_margin_left = 12.0
	box.content_margin_right = 12.0
	box.content_margin_top = 8.0
	box.content_margin_bottom = 8.0
	return box


func _compact_stylebox(color: Color, radius: int, border_width: int = 0, border_color: Color = Color.TRANSPARENT) -> StyleBoxFlat:
	var box: StyleBoxFlat = _stylebox(color, radius, border_width, border_color)
	box.content_margin_left = 4.0
	box.content_margin_right = 4.0
	box.content_margin_top = 2.0
	box.content_margin_bottom = 2.0
	return box


func _node_stylebox(color: Color, radius: int, border_width: int = 0, border_color: Color = Color.TRANSPARENT) -> StyleBoxFlat:
	var box: StyleBoxFlat = _stylebox(color, radius, border_width, border_color)
	box.content_margin_left = 7.0
	box.content_margin_right = 7.0
	box.content_margin_top = 4.0
	box.content_margin_bottom = 4.0
	return box


func _make_port_texture(canvas_size: int, visible_diameter: int = 12) -> Texture2D:
	var image := Image.create(canvas_size, canvas_size, false, Image.FORMAT_RGBA8)
	var center := Vector2(float(canvas_size - 1), float(canvas_size - 1)) * 0.5
	var radius: float = float(clampi(visible_diameter, 4, canvas_size)) * 0.5
	for y: int in range(canvas_size):
		for x: int in range(canvas_size):
			var distance: float = Vector2(x, y).distance_to(center)
			if distance <= radius:
				var alpha: float = 1.0 if distance <= radius - 1.5 else 0.76
				image.set_pixel(x, y, Color(1.0, 1.0, 1.0, alpha))
	return ImageTexture.create_from_image(image)


func _clear_container(container: Container) -> void:
	for child: Node in container.get_children():
		container.remove_child(child)
		# A phase-changing Button can be one of these children while its `pressed`
		# signal is still being emitted. Immediate `free()` is illegal for that
		# locked emitter; queueing deletion preserves the same visible transition
		# and releases the detached control safely at the end of the frame.
		child.queue_free()


func _fixed_terminal_snapshot(source: Dictionary) -> Dictionary:
	var result: Dictionary = source.duplicate(true)
	var terminals: Array[Dictionary] = []
	var layout: Dictionary = {}
	for data: Dictionary in source.get("components", []):
		if bool(data.get("fixed_terminal", false)):
			terminals.append(data.duplicate(true))
			var id: String = String(data["id"])
			layout[id] = source.get("layout", {}).get(id, {}).duplicate(true)
	result["components"] = terminals
	result["layout"] = layout
	result["wires"] = []
	return result


func _delay_output_source() -> StringName:
	var cursor: StringName = &"OUT"
	var seen: Dictionary = {}
	var circuit: LogicCircuit = _circuit_from_graph()
	while not seen.has(cursor):
		seen[cursor] = true
		var source: StringName = &""
		for wire: LogicWire in circuit.wires:
			if wire.to_component == cursor:
				source = wire.from_component
				break
		if source.is_empty() or not circuit.components.has(source):
			return &""
		if not circuit.components[source].is_routing_node():
			return source
		cursor = source
	return &""

func flush_workspace() -> void:
	_flush_queued_workbench_save()

func workbench_recovery_data() -> Dictionary:
	return workbench_store.manifest_snapshot() if workbench_store != null else {}


func _freeze_visual_layout(circuit: LogicCircuit) -> Dictionary:
	# Called only after the existing official-pass/source-signature gate succeeds.
	# The animation cannot subsequently change this frozen presentation record.
	var placements: Dictionary = {}
	for id: StringName in circuit.components:
		var part: LogicComponent = circuit.components[id]
		# External test terminals define the interface, not the packaged body.
		if part.fixed_terminal:
			continue
		var node: GraphNode = component_nodes.get(id)
		if node == null:
			return {}
		var footprint: Vector2 = _component_node_size(part)
		placements[String(id)] = {"x":node.position_offset.x,"y":node.position_offset.y,
			"w":footprint.x,"h":footprint.y}
	return VisualLayout.freeze(circuit.canonical_signature(),placements)


func _tutorial_needs_reconnection_practice() -> bool:
	return not tutorial_created_wire and not bool(completed_levels.get(&"tutorial", false)) \
		and graph != null and graph.is_node_connected(&"A_IN", 0, &"NOT_1", 0) \
		and graph.is_node_connected(&"NOT_1", 0, &"LAMP", 0)


func _tutorial_demo_cut_points() -> PackedVector2Array:
	var connections: Array = graph.get_connection_list()
	if connections.is_empty(): return PackedVector2Array()
	var gesture: PackedVector2Array = preload("res://src/hardware_foundations/operation_demonstration.gd").wire_cut_path(graph.connection_curve(connections[0]))
	if gesture.size() != 2: return PackedVector2Array()
	var transform: Transform2D = operation_demo.get_global_transform_with_canvas().affine_inverse() * graph.get_global_transform_with_canvas()
	return PackedVector2Array([transform * gesture[0], transform * gesture[1]])


func _tutorial_demo_wire_points() -> PackedVector2Array:
	if _tutorial_needs_reconnection_practice(): return _tutorial_demo_cut_points()
	var from_id: StringName = &"A_IN"
	var to_id: StringName = &"NOT_1"
	if graph.is_node_connected(from_id, 0, to_id, 0):
		from_id = &"NOT_1"
		to_id = &"LAMP"
	var source: GraphNode = component_nodes.get(from_id)
	var target: GraphNode = component_nodes.get(to_id)
	if source == null or target == null: return PackedVector2Array()
	var transform: Transform2D = operation_demo.get_global_transform_with_canvas().affine_inverse() * graph.get_global_transform_with_canvas()
	return PackedVector2Array([transform * graph.displayed_port_position(source, 0, true), transform * graph.displayed_port_position(target, 0, false)])


func _show_operation_demonstration() -> void:
	if operation_demo == null or graph == null or tutorial_coach.collapsed or tutorial_coach.reading or tutorial_coach.help_open() or preload("res://src/ui/guide_stage.gd").blocked(get_tree()) or _editor_locked() or mission_briefing_active or is_instance_valid(WindowMode.settings_layer):
		return
	operation_demo.stop()
	var points := PackedVector2Array()
	var message: String = ""
	var english: bool = Localization.current_locale() == "en"
	var step: int = tutorial_coach.last_states.find(false)
	if step < 0: step = 0
	# Closed/minimized instruments are deliberate player choices. Point to their
	# existing dock button instead of doing nothing or reopening a panel silently.
	var required_tool: StringName = &""
	if current_phase == &"tutorial" and step in [1,2]: required_tool = &"test_bench"
	elif current_phase != &"tutorial": required_tool = &"components" if step == 0 else &"test_bench"
	if not required_tool.is_empty():
		var required_panel: FloatingInstrumentPanel = desktop_windows.get(required_tool)
		if required_panel != null and (not required_panel.is_visible_in_tree() or required_panel.minimized):
			_demonstrate_tool_recovery(required_tool, english)
			return
	if current_phase == &"tutorial" and step in [0,4]:
		# Demonstrate the first missing connection of the authored NOT lesson only.
		# Never reveal a construction puzzle solution or execute the gesture.
		points = _tutorial_demo_wire_points()
		if _tutorial_needs_reconnection_practice():
			message = "Hold right button and sweep across" if english else "按住右键，划过这条线"
		else:
			message = "Hold left button, drag, release" if english else "按住左键，拖动，再松开"
	elif current_phase == &"tutorial" and step == 1 and input_a_button != null:
		points.append(operation_demo.get_global_transform_with_canvas().affine_inverse() * input_a_button.get_global_rect().get_center())
		message = "Click to change the input" if english else "点击切换输入"
	elif current_phase == &"tutorial" and step == 3:
		points = _tutorial_demo_cut_points()
		message = "Hold right button and sweep across" if english else "按住右键，划过这条线"
	elif step > 0:
		var target_text: String = _t(&"hardware.practice.run") if current_phase == &"tutorial" else _t(&"hardware.cases.run_official") if step == 2 else _t(&"hardware.cases.run_debug")
		var bench: Control = desktop_windows.get(&"test_bench")
		if bench == null or not bench.is_visible_in_tree(): return
		var button: Button = null
		for candidate: Node in bench.find_children("*","Button",true,false):
			if candidate is Button and candidate.text == target_text and candidate.is_visible_in_tree() and not candidate.disabled:
				button = candidate; break
		if button == null: return
		points.append(operation_demo.get_global_transform_with_canvas().affine_inverse() * button.get_global_rect().get_center())
		message = "Click to test your own circuit" if english else "点击测试你自己的电路"
	else:
		var instrument: Control = desktop_windows.get(&"components")
		if instrument == null or not instrument.is_visible_in_tree(): return
		var visible_item: Control = null
		var visible_rect := Rect2()
		for item: Control in component_palette_items.values():
			if not item.is_visible_in_tree(): continue
			var clipped: Rect2 = item.get_global_rect().intersection(instrument.get_global_rect())
			if clipped.size.y >= 40.0 and clipped.size.x >= 80.0:
				visible_item=item;visible_rect=clipped;break
		if visible_item == null:
			status_label.text = "No part is visible. Clear the component search or scroll to a part, then replay." if english else "当前没有可见元件。清空元件搜索，或滚动到一个元件后再看演示。"
			return
		var destination := Vector2.ZERO
		var found: bool=false
		for y: float in [0.72,0.55,0.85]:
			for x: float in [0.55,0.42,0.68]:
				var candidate: Vector2=graph.get_global_rect().position+graph.get_global_rect().size*Vector2(x,y)
				if not _component_placement_position_allowed(candidate): continue
				var occupied: bool=false
				for node: GraphNode in component_nodes.values():
					if node.get_global_rect().grow(20).has_point(candidate): occupied=true;break
				if not occupied: destination=candidate;found=true;break
			if found: break
		if not found:
			status_label.text = "No clear canvas space for a drag demo. Move a panel or pan the view, then replay." if english else "演示需要一块空白画布。移动面板或平移视野后，再看演示。"
			return
		var transform: Transform2D=operation_demo.get_global_transform_with_canvas().affine_inverse()
		points.append(transform*visible_rect.get_center())
		points.append(transform*destination)
		message="Drag gesture only, not a solution" if english else "只演示拖放，不代表解法"
	var visible_area:=Rect2(Vector2.ZERO,operation_demo.size)
	for point: Vector2 in points:
		if not visible_area.has_point(point):
			status_label.text="Target is outside the view. Shift+Home fits the circuit; then replay the gesture." if english else "目标不在当前视野内。按 Shift+Home 显示全部电路，再重看演示。"
			return
	operation_demo.english = english
	operation_demo.demonstrate(points,message,bool(ProjectSettings.get_setting("game/reduced_motion",false)))


func _demonstrate_tool_recovery(tool_id: StringName, english: bool) -> void:
	var dock_button: Button = desktop_window_buttons.get(tool_id)
	var tool_name: String = _desktop_window_name(tool_id)
	status_label.text = ("Open %s using its bottom button, then replay the gesture." if english else "点击底部「%s」打开面板，再看操作演示。") % tool_name
	if dock_button == null or not dock_button.is_visible_in_tree(): return
	var point: Vector2 = operation_demo.get_global_transform_with_canvas().affine_inverse() * dock_button.get_global_rect().get_center()
	# The dock can sit below graph_stack. Keep recovery in text in that case;
	# never draw a pointer outside the demonstration's actual canvas.
	if not Rect2(Vector2.ZERO, operation_demo.size).has_point(point): return
	operation_demo.english = english
	operation_demo.demonstrate(PackedVector2Array([point]),("Open %s" if english else "打开「%s」") % tool_name,bool(ProjectSettings.get_setting("game/reduced_motion",false)))


func _offer_first_operation_demo() -> void:
	# Let nested containers and displayed-port transforms settle before pointing.
	for frame: int in 3: await get_tree().process_frame
	if current_phase != &"tutorial" or not _tutorial_focus() or operation_demo_seen.has(&"tutorial"):
		return
	if tutorial_coach == null or not tutorial_coach.is_visible_in_tree() or mission_briefing_active:
		return
	if tutorial_created_wire or tutorial_changed_input or tutorial_valid_run or _has_active_graph_gesture():
		operation_demo_seen[&"tutorial"] = true
		return # A player already acting does not need an unsolicited illustration.
	_show_operation_demonstration()
	if operation_demo != null and operation_demo.running:
		operation_demo_seen[&"tutorial"] = true


func _apply_component_visual(control: Control, component: LogicComponent) -> void:
	var name: StringName = StringName(component.properties.get("library_name",""))
	var definition: ReusableComponent = component_library.get(name)
	if definition == null or definition.source_signature != String(component.properties.get("source_signature","")):
		return
	control.set_visual_snapshot(definition.visual_snapshot,definition.source_signature)
