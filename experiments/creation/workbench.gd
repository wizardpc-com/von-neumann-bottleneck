extends Control
## One persistent draft; UI presents frozen model results and revealed prefixes.
const Conditions = preload("res://experiments/creation/condition_examples.gd")
const WorkFocus = preload("res://experiments/creation/work_focus.gd")
const Session = preload("res://experiments/creation/session.gd")
const Catalog = preload("res://experiments/creation/catalog.gd")
const Model = preload("res://experiments/creation/model.gd")
const CostLedger = preload("res://experiments/creation/cost_ledger.gd")
const CostLedgerView = preload("res://experiments/creation/cost_ledger_view.gd")
const CausalPanel = preload("res://experiments/creation/causal_panel.gd")
const CreationComparison = preload("res://experiments/creation/comparison.gd")
const CreationComparisonView = preload("res://experiments/creation/comparison_view.gd")
const Explanation = preload("res://experiments/creation/explanation.gd")
const SignalView = preload("res://experiments/creation/signal_view.gd")
const ConnectionFragment = preload("res://experiments/creation/cpg_connection_fragment.gd")
const Typography = preload("res://src/ui/ui_typography.gd")
const OPENING_GUIDANCE := [
	["先选一段样例，再点「学习」。", "Select an example, then press Learn."],
	["已选 %d 段样例。点「学习」，让规则盒从中找出规律。", "%d examples selected. Press Learn so the rule box can find the pattern."],
	["已打开上次保存的作品。可以回看，也可以从配方另开草稿。", "Your last saved work is open. View it or fork its recipe into a new draft."],
	["草稿和已学规则已打开。按上方提示继续运行。", "Draft and learned rules loaded. Follow the next action above."],
]
var work_focus: Window
var work_focus_return: Control
var session = Session.new()
var cue_completed: Dictionary = {}
var terminology_handbook: Control
var english: bool = false
var task: int = 0
var commission: int = -1
var commission_model: String = ""
var commission_receipts: Array[Dictionary] = []
var source_kind: int = 0
var codec: String = "predictive"
var latest: Dictionary = {}
# A restored draft has no current run; rebuilds must not resurrect a saved work.
var suppress_snapshot_fallback: bool = false
var records: Array[Dictionary] = []
var comparison: Array[Dictionary] = []
var pinned_creation: Dictionary = {}
var compared_creation: Dictionary = {}
var creation_report: Dictionary = {}
var saved_design_caption: Label
var creation_caption: Label
var playing: bool = false
var playback_elapsed: float = 0
var previous_auto_quit: bool = true
var leaving_to_hub: bool = false
var status_text: String = ""
var evidence_expanded: bool = false
var more_tools: bool = false
var evidence_toggle: Button
var signal_area: VBoxContainer
var signal_view: Control
var status: Label
var next_step_label: Label
var next_step_button: Button
var provenance: Label
var machine_strip: Label
var measured_summary: Label
var saved_work_closure: HFlowContainer
var journey_context
var connection_fragment
var connection_records: Dictionary = {}
var saved_work_caption: Label
var kept_work: Dictionary = {}
var causal_panel: VBoxContainer
var creation_comparison_view: VBoxContainer
var causal_tabs: TabContainer
var focused_cell: int = -1
var focused_lane: int = 2
var focused_source: String = ""
var observation_anchor: Dictionary = {}
var inspected_context: Array = []
var inspected_counts: Array = []
var restoring_observation: bool = false
var inspector: Label
var costs: Label
var events: Tree
var rules: Tree
var works: ItemList
var name_input: LineEdit
var task_choice: OptionButton
var arc_steps: Array[Button] = []
var commit_button: Button
var reveal_button: Button
var continue_prediction_button: Button
var mismatch_prediction_button: Button
var run_button: Button
var feedback_button: Button
var play_button: Button
var train_button: Button
var selected_examples: Label
var examples_list: VBoxContainer
var sample_edit_index: int = -1
var sample_edit_source: Array = []
var sample_edit_selection: Array = []
var sample_edit_text: String = ""
var creation_intent: String = ""
var event_page: int = 0
var event_caption: Label
var prediction_recipe: Dictionary = {}
var writable: bool = true
var recovery_choices: Array = []
var recovery_fingerprint: String = ""
var transport_comparisons: Array[Dictionary] = []
var selected_cost_comparison: int = -1
var cost_comparison_page: VBoxContainer
var cost_comparison_choice: OptionButton
var cost_comparison_status: Label
var cost_comparison_view: Control
var cost_comparison_details: Label
var recovery_dialog: ConfirmationDialog
var writer_dialog: ConfirmationDialog
var leave_dialog: ConfirmationDialog
var sample_leave_dialog: ConfirmationDialog
var custom_example_leave_dialog: ConfirmationDialog
var initial_leave_dialog: ConfirmationDialog

func text2(zh: String, en: String) -> String:
	return en if english else zh

func _ready() -> void:
	var localization := get_node_or_null("/root/Localization")
	if localization != null: english = localization.current_locale() == "en"
	for argument: String in OS.get_cmdline_user_args():
		if argument == "--locale=en": english = true
	var opened: Dictionary = session.open(Session.launch_path())
	cue_completed = session.data.supports.duplicate(true)
	writable = bool(opened.get("writable",false))
	recovery_choices = opened.get("choices",[]).duplicate(true)
	recovery_fingerprint = str(opened.get("fingerprint",""))
	status_text = opening_guidance(1 if not session.data.draft.examples.is_empty() else 0) if opened.get("ok",false) else str(opened.get("error",session.error))
	if not writable: status_text = text2("当前候选档只读：可回看受保护快照；保存被禁用，原文件不会被覆盖。","Candidate profile is read-only: protected snapshots remain playable; saving is disabled and the original file stays intact.")+" "+str(opened.get("error",session.error))
	if opened.get("error", "") == "raw_restore_readonly":
		status_text = text2("旧候选档把 RAW 误记为模型复原，现以只读方式打开。已验证作品可回看，原文件不会改写；请保留备份，在新的候选档重新学习并发送预测包来取得复原证据。", "This older profile counted RAW as model restoration. It is now read-only: validated works remain viewable and the original file is untouched. Keep a backup; learn and send a predictive packet in a fresh candidate profile to earn restoration evidence.")

	task = clampi(int(session.data.get("task",0)),0,8)
	var navigation := get_node_or_null("/root/TaskNavigation")
	if navigation != null:
		var requested: int = navigation.take_pending("creation")
		if requested >= 0: task = clampi(requested,0,8)
		navigation.remember_candidate_visit("creation",task)
	if writable and task == 8 and not session.data.works.is_empty() and not _active_creation_draft():
		status_text = opening_guidance(2)
	elif writable and not session.data.model.is_empty():
		status_text = opening_guidance(3)
	_playtest_start()
	previous_auto_quit = get_tree().auto_accept_quit
	get_tree().auto_accept_quit = false
	add_to_group("candidate_quit_owners")
	var skin := Theme.new()
	InstrumentTheme.apply_to(skin)
	skin.default_font_size = 14
	for control: String in ["Label","Button","OptionButton","Tree","ItemList","LineEdit"]:
		skin.set_color("font_color",control,Color("e2ebef"))
	for control: String in ["VBoxContainer","HBoxContainer"]: skin.set_constant("separation",control,8)
	skin.set_stylebox("panel","Tree",InstrumentTheme.panel(Color("0b1722")))
	theme = skin
	build()

func _exit_tree() -> void:
	_playtest_exit()
	session.close()
	get_tree().auto_accept_quit = previous_auto_quit

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST: request_leave(false)

func _unhandled_key_input(event: InputEvent) -> void:
	if is_instance_valid(terminology_handbook) and terminology_handbook.is_open():
		if terminology_handbook.handle_escape(event): get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		request_leave(true)

func label(value: String, parent: Node, font_size: int = 14) -> Label:
	var node := Label.new()
	node.text = value
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	node.add_theme_font_size_override("font_size",font_size)
	parent.add_child(node)
	return node

func button(value: String, handle: String, parent: Node, action: Callable) -> Button:
	var node := Button.new()
	node.name = handle
	node.text = value
	node.custom_minimum_size.y = 36
	node.pressed.connect(action)
	parent.add_child(node)
	return node

func panel(parent: Node, handle: String) -> VBoxContainer:
	var surface := PanelContainer.new()
	surface.name = handle
	surface.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	surface.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(surface)
	var column := VBoxContainer.new()
	surface.add_child(column)
	return column

func tab(tabs: TabContainer, title: String) -> VBoxContainer:
	var node := VBoxContainer.new()
	node.name = "Page"+str(tabs.get_tab_count())
	tabs.add_child(node)
	tabs.set_tab_title(tabs.get_tab_count()-1,title)
	return node

func scroll_column(parent: Node) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.focus_mode = Control.FOCUS_ALL
	parent.add_child(scroll)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(column)
	return column

func build() -> void:
	playing = false
	if task == 8 and not _active_creation_draft() and latest.is_empty() and not session.data.works.is_empty():
		var saved: Dictionary = session.data.works[-1]
		latest = {"kind":"snapshot","output":saved.output.duplicate(),"work":saved.duplicate(true)}
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	add_child(preload("res://src/ui/technical_backdrop.gd").new())
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Preserve the signal and evidence minima at 720px while keeping horizontal gutters.
	for edge: String in ["left","right"]: margin.add_theme_constant_override("margin_"+edge,12)
	for edge: String in ["top","bottom"]: margin.add_theme_constant_override("margin_"+edge,6)
	add_child(margin)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation",2)
	margin.add_child(page)
	var header := HBoxContainer.new()
	page.add_child(header)
	_build_arc_stepper(header)
	header.add_child(get_node("/root/PlaytestMoments").make_workbench_button())
	button(text2("保存草稿","Save draft"),"SaveDraft",header,save_draft).disabled = not writable
	button(text2("旅程地图","Journey map"),"Journey",header,func() -> void: request_leave(true))
	header.add_child(get_node("/root/WindowMode").settings_button())
	button(text2("退出游戏","Quit"),"Quit",header,func() -> void: request_leave(false))
	preload("res://src/ui/workbench_chrome.gd").frame(header)
	if not writable: _build_writer_controls(page)
	var navigation := HBoxContainer.new()
	navigation.add_to_group(preload("res://src/ui/workbench_chrome.gd").NAV_GROUP)
	terminology_handbook = preload("res://src/ui/workbench_chrome.gd").add_handbook(self, header, "creation", Catalog.IDS[task])
	header.move_child(terminology_handbook.entry_button,0)
	page.add_child(navigation)
	# The unit selector can share its flexible width with the full chapter title.
	# The header needs its width for the nine steps and optional feedback button.
	var chapter_names: Array = [text2("压缩","Compression"),text2("内容预测","Content prediction"),text2("创造","Creation")]
	var title: Label = label(preload("res://src/campaign/journey_naming.gd").chapter_ordinal(8 + task / 3) + " · " + str(chapter_names[clampi(task / 3,0,2)]),navigation,22)
	title.name = "ChapterTitle"
	preload("res://src/ui/workbench_chrome.gd").title(title)
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	task_choice = OptionButton.new()
	task_choice.name = "Unit"
	task_choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for i: int in Catalog.IDS.size():
		var completed: bool = session.data.get("supports",{}).has(Catalog.IDS[i])
		task_choice.add_item(("✓ " if completed else "")+Catalog.title(i,english))
	task_choice.select(task)
	task_choice.item_selected.connect(change_task)
	navigation.add_child(task_choice)
	button("中文 / EN","Language",navigation,toggle_language)
	button(text2("撤销","Undo"),"UndoDraft",navigation,func() -> void: restore_draft_history(false))
	button(text2("重做","Redo"),"RedoDraft",navigation,func() -> void: restore_draft_history(true))
	button(text2("上一单元","Previous"),"Previous",navigation,func() -> void: change_task(maxi(0,task-1)))
	button(text2("下一单元","Next"),"Next",navigation,func() -> void: change_task(mini(8,task+1)))
	var guide := HBoxContainer.new()
	guide.name = "NextStep"
	page.add_child(guide)
	var guide_copy := VBoxContainer.new()
	guide_copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	guide_copy.add_theme_constant_override("separation",1)
	guide.add_child(guide_copy)
	var mission: Label = label(Catalog.workbench_goal(task,english),guide_copy,12)
	mission.name = "Mission"
	mission.add_theme_color_override("font_color",Color("a9bbc9"))
	next_step_label = label("",guide_copy,14)
	next_step_label.name = "NextStepText"
	next_step_button = button("","NextStepAction",guide,advance_step)
	next_step_button.custom_minimum_size.x = 164
	InstrumentTheme.primary(next_step_button)
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(body)
	var left: VBoxContainer = panel(body,"SharedMachine")
	(left.get_parent() as Control).custom_minimum_size.x = 358
	(left.get_parent() as Control).size_flags_horizontal = Control.SIZE_FILL
	label(text2("同一台机器 · 同一个规则盒","One machine · one rule box"),left,17)
	var edit_tabs := TabContainer.new()
	edit_tabs.name = "DraftTabs"
	edit_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	edit_tabs.use_hidden_tabs_for_min_size = false
	left.add_child(edit_tabs)
	_build_examples(scroll_column(tab(edit_tabs,text2("样例与记忆","Examples / history"))))
	_build_machine(scroll_column(tab(edit_tabs,text2("机器与材料","Machine / material"))))
	_build_generation(scroll_column(tab(edit_tabs,text2("创作配方","Creation recipe"))))
	if task >= 6: edit_tabs.current_tab = 2
	if task == 2: edit_tabs.current_tab = 1
	train_button = button(text2("从当前样例学习","Learn selected examples"),"Train",left,train_model)
	var learn_note: Label = label(text2("改了样例，记得再点一次「学习」。","After changing examples, press Learn again."),left,12)
	learn_note.add_theme_color_override("font_color",Color("8fa3ad"))
	var right: VBoxContainer = panel(body,"SignalEvidence")
	right.add_theme_constant_override("separation",4)
	var evidence_header := HBoxContainer.new()
	right.add_child(evidence_header)
	provenance = label("",evidence_header,12)
	provenance.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	evidence_toggle = button(text2("展开证据","Expand evidence"),"ReturnToSignal",evidence_header,func() -> void: set_evidence_expanded(false))
	evidence_toggle.visible = evidence_expanded
	provenance.name = "Provenance"
	machine_strip = label("",right,11)
	machine_strip.name = "MachineResources"
	# One quiet line; the full specification lives in its tooltip.
	machine_strip.autowrap_mode = TextServer.AUTOWRAP_OFF
	machine_strip.clip_text = true
	machine_strip.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	machine_strip.mouse_filter = Control.MOUSE_FILTER_PASS
	machine_strip.add_theme_color_override("font_color",Color("a9bbc9"))
	measured_summary = label("",right,12)
	measured_summary.name = "LiveMeasurementSummary"
	saved_work_closure = HFlowContainer.new()
	saved_work_closure.name = "SavedWorkClosure"
	right.add_child(saved_work_closure)
	saved_work_caption = label("",saved_work_closure,13)
	saved_work_caption.custom_minimum_size = Vector2(180,36)
	saved_work_caption.autowrap_mode = TextServer.AUTOWRAP_OFF
	saved_work_caption.clip_text = true
	saved_work_caption.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button(text2("观看完整作品","View full saved work"),"ViewKeptWork",saved_work_closure,view_kept_work)
	button(text2("修改此作品","Edit this work"),"ContinueCreation",saved_work_closure,continue_creation)
	signal_area = VBoxContainer.new()
	signal_area.name = "SignalPresentation"
	signal_area.add_theme_constant_override("separation",4)
	right.add_child(signal_area)
	signal_view = SignalView.new()
	signal_view.name = "SignalView"
	signal_view.english = english
	signal_view.cell_selected.connect(inspect_cell)
	signal_area.add_child(signal_view)
	var playback := HBoxContainer.new()
	signal_area.add_child(playback)
	play_button = button(text2("播放","Play"),"Play",playback,toggle_playback)
	button(text2("单步","Step"),"PlaybackStep",playback,step_playback)
	button("◀","PageBack",playback,func() -> void: browse_page(-1))
	button("▶","PageForward",playback,func() -> void: browse_page(1))
	var playback_note: Label = label(text2("只回放已发生输出，暂停不改变模拟。","Playback only; pause never changes simulation."),playback,12)
	playback_note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	playback_note.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button(text2("展开证据","Expand evidence"),"ExpandEvidence",playback,func() -> void: set_evidence_expanded(true))
	var inspection_scroll := ScrollContainer.new()
	inspection_scroll.name = "InspectionScroll"
	inspection_scroll.custom_minimum_size.y = 32
	inspection_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	inspection_scroll.focus_mode = Control.FOCUS_ALL
	signal_area.add_child(inspection_scroll)
	inspector = label(text2("点选一格查看真实来源。A ● / B ■ / C ▲ / D ◇","Select a cell to trace its source. A ● / B ■ / C ▲ / D ◇"),inspection_scroll,12)
	inspector.name = "CellInspector"
	inspector.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var evidence_tabs := TabContainer.new()
	causal_tabs = evidence_tabs
	evidence_tabs.name = "EvidenceTabs"
	# Keep the candidate row visible beneath the tab bar at the base viewport.
	evidence_tabs.custom_minimum_size.y = 88
	evidence_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	evidence_tabs.use_hidden_tabs_for_min_size = false
	right.add_child(evidence_tabs)
	var measurement_content := scroll_column(tab(evidence_tabs,text2("实测与对照","Measurements")))
	journey_context = preload("res://src/ui/journey_context_card.gd").new(); measurement_content.add_child(journey_context)
	_refresh_journey_context()
	connection_fragment = ConnectionFragment.new()
	measurement_content.add_child(connection_fragment)
	connection_fragment.toggle_button.reparent(playback)
	connection_fragment.expansion_requested.connect(func() -> void:
		causal_tabs.current_tab = 0
		set_evidence_expanded(true))
	var review: Control = connection_fragment
	evidence_tabs.tab_changed.connect(func(index: int) -> void:
		if index!=0 and is_instance_valid(review): review.collapse())
	connection_fragment.evidence_requested.connect(_locate_connection_evidence)
	connection_fragment.work_requested.connect(_locate_connection_work)
	costs = label("",measurement_content,13)
	costs.name = "Costs"
	var event_tab: VBoxContainer = tab(evidence_tabs,text2("事件","Events"))
	var event_nav := HBoxContainer.new()
	event_tab.add_child(event_nav)
	button("◀","EventPrevious",event_nav,func() -> void: event_page = maxi(0,event_page-1); refresh())
	button("▶","EventNext",event_nav,func() -> void: event_page += 1; refresh())
	event_caption = label("",event_nav,12)
	event_caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	events = _tree(event_tab,[text2("阶段 · 操作","Phase · operation"),text2("运算","Ops"),"B",text2("周期","Cycles")])
	events.name = "Events"
	events.item_selected.connect(inspect_event)
	rules = _tree(tab(evidence_tabs,text2("学得规则","Learned rules")),[text2("上下文","Context"),"A","B","C","D"])
	rules.name = "Rules"
	rules.item_selected.connect(inspect_rule)
	_build_works(scroll_column(tab(evidence_tabs,text2("作品与配方","Works / recipes"))))
	_build_cost_comparison(evidence_tabs)
	causal_panel = CausalPanel.new()
	causal_panel.english = english
	causal_panel.name = text2("因果详情","Cause details")
	evidence_tabs.add_child(causal_panel)
	creation_comparison_view = CreationComparisonView.new()
	creation_comparison_view.name = "CreationComparison"
	creation_comparison_view.english = english
	creation_comparison_view.side_selected.connect(func(lane: int, index: int) -> void:
		if index < 0: return
		set_evidence_expanded(false)
		var shown: Dictionary = compared_creation if lane == 2 else pinned_creation
		if shown.is_empty() or index >= shown.get("output",[]).size(): return
		latest = compared_creation.duplicate(true)
		latest.kind = "generation"
		if task < 6: change_task(7)
		refresh_tracks()
		signal_view.cursor = index
		signal_view.follow_cursor()
		inspect_cell(index,lane))
	evidence_tabs.add_child(creation_comparison_view)
	evidence_tabs.set_tab_title(creation_comparison_view.get_index(),text2("A/B 对照", "A/B comparison"))
	if task == 8: evidence_tabs.current_tab = 3
	elif task in [1,2]: evidence_tabs.current_tab = cost_comparison_page.get_index()
	var actions := HFlowContainer.new()
	actions.name = "ModeActions"
	right.add_child(actions)
	_build_actions(actions)
	var more := button(text2("更多工具", "More tools"),"MoreTools",navigation,func() -> void:
		more_tools = not more_tools
		refresh_tools())
	more.toggle_mode = true
	more.button_pressed = more_tools
	refresh_tools()
	status = label(status_text,page,13)
	status.name = "Status"
	# One line: the unified header is taller, so keep the page inside 720px.
	status.custom_minimum_size.y = 24
	status.autowrap_mode = TextServer.AUTOWRAP_OFF
	status.clip_text = true
	status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	status.mouse_filter = Control.MOUSE_FILTER_PASS
	_build_leave_dialog()
	_build_recovery_dialog()
	refresh()
	refresh_tracks()
	set_evidence_expanded(evidence_expanded)

func _tree(parent: Node, titles: Array) -> Tree:
	var node := Tree.new()
	node.hide_root = true
	node.columns = titles.size()
	node.column_titles_visible = true
	node.size_flags_vertical = Control.SIZE_EXPAND_FILL
	node.custom_minimum_size.y = 82
	for i: int in titles.size():
		node.set_column_title(i,str(titles[i]))
		if i > 0:
			node.set_column_expand(i,false)
			node.set_column_custom_minimum_width(i,58)
	parent.add_child(node)
	return node

func _choice(parent: Node, caption: String, handle: String, titles: Array, index: int, action: Callable) -> OptionButton:
	label(caption,parent,13)
	var node := OptionButton.new()
	node.name = handle
	node.custom_minimum_size.y = 34
	for title: Variant in titles: node.add_item(str(title))
	node.select(index)
	node.item_selected.connect(action)
	parent.add_child(node)
	return node

func _build_examples(parent: Node) -> void:
	if task == 5:
		label(text2("同族委托：选择稳定规律与例外样例并学习，再练习／检查；材料不会自动换入。", "Family commission: select the stable/exception example and learn, then practise/check. Material is never swapped automatically."),parent,12)
		var family_actions := HFlowContainer.new()
		family_actions.name = "FamilyActions"
		parent.add_child(family_actions)
		button(text2("同族独立练习", "Family practice"),"FamilyPractice",family_actions,func() -> void: begin_prediction("practice-v2"))
		button(text2("同族冻结检查", "Family check"),"FamilyCheck",family_actions,func() -> void: begin_prediction("check-v2"))
	_choice(parent,text2("记住最近几项","History length"),"Order",[text2("0 · 不看上下文","0 · no context"),"1","2"],int(session.data.draft.order),func(index: int) -> void:
		session.data.draft.order = index
		edit_draft())
	label(text2("选择公开样例，或加入你自己的一段。已揭晓检查不会自动回灌。","Select public examples or add your own passage. Revealed checks never enter training automatically."),parent,12)
	selected_examples = label("",parent,12)
	selected_examples.name = "SelectedExamples"
	examples_list = VBoxContainer.new()
	parent.add_child(examples_list)
	_build_sample_editor(parent)
	for i: int in Catalog.SAMPLE_NAMES_ZH.size():
		var sample: Array = Catalog.sample(i)
		var choice := CheckBox.new()
		choice.name = "Example"+str(i)
		choice.text = (Catalog.SAMPLE_NAMES_EN if english else Catalog.SAMPLE_NAMES_ZH)[i]
		choice.button_pressed = sample in session.data.draft.examples
		choice.toggled.connect(func(enabled: bool) -> void:
			var examples: Array = session.data.draft.examples
			if enabled and not sample in examples and examples.size() >= 16:
				choice.set_pressed_no_signal(false)
				set_status(text2("最多选择16段样例；请先移除一段。","Select at most 16 examples; remove one first."))
				return
			if enabled and not sample in examples: examples.append(sample.duplicate())
			if not enabled: examples.erase(sample)
			edit_draft())
		parent.add_child(choice)
		label(Catalog.symbols(sample),parent,11)
	label(text2("自己的样例（A B C D，最多96项）","Your example (A B C D; max 96)"),parent,12)
	var entry := LineEdit.new()
	entry.name = "CustomExample"
	entry.placeholder_text = "A B A C A B A D"
	parent.add_child(entry)
	button(text2("加入样例","Add example"),"AddExample",parent,func() -> void:
		var parsed: Dictionary = Catalog.parse_symbols(entry.text)
		if not parsed.ok or parsed.symbols.is_empty():
			set_status(text2("样例需包含合法符号：","Example needs legal symbols: ")+str(parsed.get("error","empty")))
			return
		if session.data.draft.examples.size() >= 16:
			set_status(text2("最多选择16段样例；请先移除一段。","Select at most 16 examples; remove one first."))
			return
		session.data.draft.examples.append(parsed.symbols)
		edit_draft()
		entry.clear())
	button(text2("清空所选样例","Clear selection"),"ClearExamples",parent,func() -> void:
		session.data.draft.examples = []
		edit_draft()
		rebuild_editor_preserving_inputs())
	label(text2("准备费用来自实际读取、计数更新与模型写入，可在事件页查看。","Preparation pays for actual sample reads, count updates and model writes; inspect Events."),parent,12)

func _build_sample_editor(parent: Node) -> void:
	var editor := VBoxContainer.new()
	editor.name = "SampleEditor"
	parent.add_child(editor)
	editor.visible = sample_edit_index >= 0
	label(text2("编辑第 %d 段 · 用空格分隔 A B C D，1–96项", "Edit passage %d · space-separated A B C D, 1–96 cells")%[sample_edit_index+1],editor,12)
	var entry := LineEdit.new()
	entry.name = "SampleEditText"
	entry.text = sample_edit_text
	entry.editable = writable
	entry.text_changed.connect(func(value: String) -> void: sample_edit_text = value)
	editor.add_child(entry)
	var actions := HFlowContainer.new()
	editor.add_child(actions)
	button(text2("替换这一段", "Replace this passage"),"ApplySampleEdit",actions,apply_sample_edit).disabled = not writable
	button(text2("取消修改", "Cancel edit"),"CancelSampleEdit",actions,cancel_sample_edit)
	label(text2("只替换当前这一段，不新增样例。主动学习后才更新规则；A与旧作品保留。", "Replace this passage without adding an example. Learn explicitly to update rules; A and saved works stay intact."),editor,12)

func begin_sample_edit(index: int) -> void:
	if not writable or index < 0 or index >= session.data.draft.examples.size(): return
	var pending: bool = has_pending_sample_text()
	var bound: bool = session.data.draft.examples == sample_edit_selection and session.data.draft.examples[index] == sample_edit_source
	if sample_edit_index == index and (pending or bound):
		# Explicitly reselecting the unchanged source may renew its collection
		# binding, but never replaces the pending text or authorizes another source.
		if session.data.draft.examples[index] == sample_edit_source:
			sample_edit_selection = session.data.draft.examples.duplicate(true)
		call_deferred("focus_sample_editor")
		return
	if pending:
		set_status(text2("当前段还有未提交的修改。请先替换这一段，或取消修改，再编辑其他段。", "This passage has unsubmitted edits. Replace it or cancel the edit before choosing another passage."))
		call_deferred("focus_sample_editor")
		return
	var editor_state: Dictionary = _capture_editor_state()
	sample_edit_index = index
	sample_edit_source = session.data.draft.examples[index].duplicate()
	sample_edit_selection = session.data.draft.examples.duplicate(true)
	sample_edit_text = Catalog.symbols(sample_edit_source)
	editor_state.inputs["SampleEditText"] = sample_edit_text
	editor_state.erase("focus")
	build()
	_restore_editor_state(editor_state)
	call_deferred("focus_sample_editor",true)
	set_status(text2("正在修改第 %d 段；确认替换后，再学习并检查真实计数与输出。", "Editing passage %d; replace, then learn and inspect actual counts and output.")%[index+1])

func focus_sample_editor(select_text: bool = false) -> void:
	await get_tree().process_frame
	if sample_edit_index < 0: return
	var tabs := find_child("DraftTabs",true,false) as TabContainer
	if tabs != null: tabs.current_tab = 0
	await get_tree().process_frame
	var entry := find_child("SampleEditText",true,false) as LineEdit
	if entry == null or not entry.is_visible_in_tree(): return
	var ancestor: Node = entry.get_parent()
	while ancestor != null:
		if ancestor is ScrollContainer: ancestor.ensure_control_visible(entry)
		ancestor = ancestor.get_parent()
	entry.grab_focus()
	if select_text: entry.select_all()

func apply_sample_edit() -> void:
	if not writable:
		set_status(text2("当前档案只读；未提交文本保留。", "This profile is read-only; unsubmitted text stays available."))
		return
	var entry := find_child("SampleEditText",true,false) as LineEdit
	if entry == null or sample_edit_index < 0: return
	sample_edit_text = entry.text
	var examples: Array = session.data.draft.examples
	if examples != sample_edit_selection or sample_edit_index >= examples.size() or examples[sample_edit_index] != sample_edit_source:
		set_status(text2("原段已改变或移除。文本保留，请重新选择要编辑的段，避免替换另一段。", "The original passage changed or was removed. Text is retained; select the intended passage again before replacing it."))
		return
	var parsed: Dictionary = Catalog.parse_symbols(sample_edit_text)
	if not parsed.ok or parsed.symbols.is_empty():
		set_status(text2("修改需包含1–96项合法符号（用空格分隔 A B C D）；文本保留。", "Edit needs 1–96 legal cells (space-separated A B C D); text is retained."))
		return
	var changed: bool = parsed.symbols != sample_edit_source
	if changed:
		examples[sample_edit_index] = parsed.symbols.duplicate()
		edit_draft()
	sample_edit_index = -1
	sample_edit_source.clear()
	sample_edit_selection.clear()
	rebuild_editor_preserving_inputs()
	set_status(text2("这一段已替换；其他样例与已学模型保留。点「学习」更新规则，再运行B。", "Passage replaced; other examples and learned rules stay intact. Learn to update rules, then run B.") if changed else text2("这一段没有变化；已学模型和输出保留。", "This passage is unchanged; learned rules and output stay intact."))

func cancel_sample_edit() -> void:
	sample_edit_index = -1
	sample_edit_source.clear()
	sample_edit_selection.clear()
	rebuild_editor_preserving_inputs()
	set_status(text2("未替换样例；当前草稿、模型与作品保留。", "No passage replaced; the draft, model and works stay intact."))

func _build_machine(parent: Node) -> void:
	if task == 2:
		var conditions = preload("res://experiments/creation/condition_examples.gd")
		label(conditions.hint(english),parent,12)
		label(text2("两份配送委托：同一段1536项光纹、同一个已学规则盒。选择路径，在公开期限内无损送达；学习为已备成本，单列。", "Two delivery commissions: one 1536-cell signal and one prepared rule box. Choose a path for exact delivery within its public deadline. Learning is a separate prepared cost."),parent,12)
		for index: int in 2:
			button(text2("接受订单 ", "Accept order ")+str(index+1)+" · "+str(Conditions.deadline(index))+text2(" 周期", " cycles"),"Commission"+str(index),parent,func() -> void: begin_commission(index))
		button(text2("结束订单组", "End order pair"),"EndCommission",parent,func() -> void:
			commission = -1
			commission_model = ""
			set_status(text2("订单组结束；保留本次配送记录。", "Order pair ended; delivery records remain.")))
		for index: int in 2:
			button(conditions.title(index,english),"MachineCondition"+str(index),parent,func() -> void: apply_machine_condition(index))
	for spec: Array in [["cpu_ops_per_cycle",text2("计算吞吐 · 运算/周期","Compute · ops/cycle"),[1,4,16,64]],["bytes_per_cycle",text2("通道带宽 · 字节/周期","Bus · bytes/cycle"),[1,4,16,64]],["request_cycles",text2("每次请求开销 · 周期","Request overhead · cycles"),[0,2,16,64]],["cache_rows",text2("自动LRU规则行缓存","Automatic LRU rule rows"),[0,2,4,8,21]],["memory_bytes",text2("有限内存 · 字节","Memory · bytes"),[256,1024,8192,65536]]]:
		var key: String = spec[0]
		var values: Array = spec[2]
		var selected: int = values.find(int(session.data.draft.machine[key]))
		if selected < 0:
			values = values.duplicate()
			values.append(int(session.data.draft.machine[key]))
			selected = values.size()-1
		_choice(parent,spec[1],key,values,selected,func(index: int) -> void:
			session.data.draft.machine[key] = values[index]
			edit_draft())
	label(text2("顺序执行：学习 / 编码 / 搬运 / 解码或预测 / 输出。固定请求费用和缓存命中来自同一公开模型。","Sequential execution: learn / encode / move / decode or predict / output. Request overhead and cache hits use the same public model."),parent,12)
	_choice(parent,text2("压缩端公开原文","Public compression source"),"Source",[text2("规律与四处例外 · 1536项","Pattern + four exceptions · 1536"),text2("近随机 · 1536项","Near-random · 1536"),text2("短片段 · 12项","Short passage · 12")],source_kind,func(index: int) -> void:
		source_kind = index
		if latest.get("kind","") == "transport" or (task < 3 and latest.get("kind","") in ["","training"]):
			latest = {}
			refresh()
			refresh_tracks()
		else:
			refresh_cost_comparison()
		set_status(text2("原文已改变；旧实测仍按原条件保留。","Source changed; prior measurements retain their original conditions.")))
	label(text2("这是新三章的有界执行层。旧电路与旧成绩保留，新层周期不与旧模拟排名。","This is the bounded execution layer for these chapters. Original circuits and records remain; cycles are not ranked across different simulators."),parent,12)

func begin_commission(index: int) -> void:
	if session.data.model.is_empty():
		set_status(text2("先选择样例并学习；订单沿用你的规则盒。", "Choose examples and learn first; the order uses your rule box."))
		return
	if commission < 0: commission_model = Model.identity(session.data.model)
	commission = index
	source_kind = 0
	apply_machine_condition(index)
	set_status(text2("订单已接受：期限 %d 周期。选 RAW 或预测包发送；实际总周期决定是否送达。", "Order accepted: deadline %d cycles. Send RAW or predictive; actual total cycles decide delivery.")%Conditions.deadline(index))

func commission_result(result: Dictionary, chosen_codec: String) -> void:
	if commission < 0: return
	if source_kind != 0 or session.data.draft.machine != Conditions.machine(commission) or Model.identity(session.data.model) != commission_model:
		set_status(status_text+"\n"+text2("当前条件偏离订单：两单须沿用同一规则盒。模型已改变时，先结束订单组再重新接受；配送记录保留。", "Current conditions differ from the order; both orders use the same rule box. If the model changed, end the order pair before accepting again. Delivery records remain."))
		return
	var delivered: Dictionary = Conditions.delivery(result,commission)
	commission_receipts.append({"order":commission,"codec":chosen_codec,"model_id":commission_model,"source_id":CostLedger.identity(Catalog.source(0)),"machine":session.data.draft.machine.duplicate(true),"result":delivered})
	if commission_receipts.size() > 6: commission_receipts.pop_front()
	set_status(status_text+"\n"+text2("订单 %d：实测 %d / 期限 %d 周期 · ", "Order %d: measured %d / deadline %d cycles · ")%[commission+1,delivered.cycles,delivered.budget]+(text2("按期无损送达", "exact delivery on time") if delivered.ok else text2("超过期限；比较分项后选择另一条路径", "deadline missed; compare phases and choose another path")))

func apply_machine_condition(index: int) -> void:
	session.data.draft.machine = preload("res://experiments/creation/condition_examples.gd").machine(index)
	edit_draft()
	rebuild_editor_preserving_inputs()
	set_status(text2("机器条件已应用。原文、规则盒与旧实测保持；请运行对照。","Machine condition applied. Source, rules and prior measurements remain; run a comparison."))

func valid_initial_input() -> bool:
	var input := find_child("Initial",true,false) as LineEdit
	return input == null or bool(Catalog.parse_symbols(input.text).ok)

func _build_generation(parent: Node) -> void:
	label(text2("起始上下文（A B C D，空段也允许）","Initial context (A B C D; empty is allowed)"),parent,13)
	var initial := LineEdit.new()
	initial.name = "Initial"
	initial.text = Catalog.symbols(session.data.draft.initial)
	parent.add_child(initial)
	initial.text_changed.connect(func(value: String) -> void:
		var parsed: Dictionary = Catalog.parse_symbols(value)
		if parsed.ok:
			session.data.draft.initial = parsed.symbols
			edit_draft()
		else:
			session.generated = {}
			latest = {}
			refresh_tracks()
			refresh()
			set_status(text2("起始片段格式不合法：","Invalid initial context: ")+str(parsed.error)))
	_choice(parent,text2("采样规则","Sampling"),"Sampler",[text2("按学得计数比例选择","Weighted learned counts"),text2("最大后继 · 稳定平局","Maximum · stable ties")],0 if session.data.draft.sampler == "weighted" else 1,func(index: int) -> void:
		session.data.draft.sampler = "weighted" if index == 0 else "max"
		edit_draft())
	for spec: Array in [["seed",text2("独立随机种子","Independent random seed"),1,2147483646],["length",text2("总长度 · 包含起始片段","Total length · includes initial context"),8,256]]:
		label(spec[1],parent,13)
		var spin := SpinBox.new()
		var key: String = spec[0]
		spin.name = key.capitalize()
		spin.min_value = spec[2]
		spin.max_value = spec[3]
		spin.step = 1
		spin.value = int(session.data.draft[key])
		spin.value_changed.connect(func(value: float) -> void:
			session.data.draft[key] = int(value)
			edit_draft())
		parent.add_child(spin)
	_build_creation_comparison(parent)
	label(text2("输出只回灌上下文，不自动训练。选择意图和作品，不用隐藏审美分数。语言、播放和窗口状态不改变输出。","Output updates context only; it never trains itself. You choose intent and works, without a hidden beauty score. Locale, playback and window state cannot change output."),parent,12)

func _build_works(parent: Node) -> void:
	var actions := HBoxContainer.new()
	# On 10-3 the saved-work banner leaves room for one row at 720p.
	if task == 8: parent.add_child(actions)
	works = ItemList.new()
	works.name = "Works"
	works.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	works.custom_minimum_size.y = 46 if task == 8 else 70
	if task == 8:
		actions.add_child(works)
	else:
		parent.add_child(works)
		parent.add_child(actions)
	works.item_selected.connect(func(_index: int) -> void: _refresh_work_actions())
	button(text2("播放快照","Play snapshot"),"PlayWork",actions,play_work)
	button(text2("专注看作品","Focus on work"),"FocusWork",actions,focus_work)
	button(text2("配方再生核对","Replay recipe"),"ReplayWork",actions,replay_work)
	button(text2("从此分叉","Fork"),"ForkWork",actions,fork_work)
	name_input = LineEdit.new()
	name_input.name = "WorkName"
	name_input.placeholder_text = text2("为这份实际输出命名","Name this actual output")
	parent.add_child(name_input)
	button(text2("确认并保存当前作品","Confirm and save this work"),"KeepWork",parent,keep_work).disabled = not writable
	saved_design_caption = label(saved_design_text(),parent,12)
	saved_design_caption.name = "SavedDesignProvenance"
	label(text2("快照原样保护。再生核对不覆盖它；分叉创建新草稿，不改旧作品。","Snapshots stay intact. Recipe checks never overwrite them; forking makes a new draft."),parent,12)

func _build_actions(parent: Node) -> void:
	commit_button = null
	reveal_button = null
	continue_prediction_button = null
	mismatch_prediction_button = null
	feedback_button = null
	if task < 3:
		run_button = button(text2("发送预测包并复原","Send predictive packet"),"Transport",parent,func() -> void: transport("predictive"))
		button(text2("同原文 RAW 对照","RAW comparison"),"Raw",parent,func() -> void: transport("raw"))
		button(text2("锁定条件 · 两种传输对照","Locked codec comparison"),"CompareTransport",parent,compare_transport)
		if session.data.get("mode","compress") != "compress": button(text2("接回有原文的传输","Reconnect original"),"ToCompress",parent,func() -> void: switch_mode("compress"))
		button(text2("接到未见输入 →","Connect sealed input →"),"ToPredict",parent,func() -> void: switch_mode("predict"))
	elif task < 6:
		button(text2("接到未见输入","Connect sealed input"),"ToPredict",parent,func() -> void: switch_mode("predict"))
		(find_child("ToPredict",true,false) as Button).disabled = session.data.get("mode","") == "predict"
		button(text2("同族独立练习","Family practice") if task == 5 else text2("练习","Practice"),"Practice",parent,func() -> void: begin_prediction("practice-v2" if task == 5 else "practice"))
		if task == 5: button(text2("训练片段对照","Training passage"),"TrainingPassage",parent,func() -> void: begin_prediction("training"))
		if task == 5: button(text2("固定位置背诵基线","Position-memory baseline"),"Memorize",parent,func() -> void: begin_prediction("memorize"))
		button(text2("同族冻结检查","Family check") if task == 5 else text2("冻结检查","Frozen check"),"Check",parent,func() -> void: begin_prediction("check-v2" if task == 5 else "check"))
		commit_button = button(text2("先提交预测","Commit guess"),"Commit",parent,commit_prediction)
		reveal_button = button(text2("再揭晓真值","Reveal truth"),"Reveal",parent,reveal_prediction)
		var continuation := HBoxContainer.new()
		parent.add_child(continuation)
		continue_prediction_button = button(text2("执行余段","Run remainder"),"ContinuePrediction",continuation,func() -> void: continue_prediction(false))
		mismatch_prediction_button = button(text2("到下一失配","Until mismatch"),"PredictionUntilMismatch",continuation,func() -> void: continue_prediction(true))
		var continuation_hint: String = text2("先亲手提交并揭晓一格；余段仍逐格先提交再揭晓，失配可停下追因。","Commit and reveal one cell yourself first. Continuation commits before every reveal; stop at a mismatch to trace its cause.")
		continue_prediction_button.tooltip_text = continuation_hint
		mismatch_prediction_button.tooltip_text = continuation_hint
	else:
		if task == 8:
			name_input.get_parent().remove_child(name_input)
			name_input.custom_minimum_size = Vector2(200,36)
			name_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			parent.add_child(name_input)
		feedback_button = button(text2("断开真值 · 接上回灌","Disconnect truth · feedback"),"ToGenerate",parent,func() -> void: switch_mode("generate"))
		run_button = button(text2("按我的配方生成","Generate my recipe"),"Generate",parent,generate_work)
		if task == 7: button(text2("钉住 A", "Pin A"),"PinCreationAQuick",parent,pin_creation_a)
		var keep: Button = button(text2("保存这份作品","Keep this work"),"KeepCurrent",parent,keep_work)
		keep.disabled = not writable

func toggle_language() -> void:
	english = not english
	var localization := get_node_or_null("/root/Localization")
	if localization != null: localization.set_locale("en" if english else "zh_CN")
	reload_localized_scene()

func reload_localized_scene() -> Error:
	# Retain unsubmitted/invalid input without saving or replacing the live session.
	var editor_state: Dictionary = _capture_editor_state()
	var previous_focus: int = focused_cell
	var previous_page: int = signal_view.page
	var localization := get_node_or_null("/root/Localization")
	if localization != null: english = localization.current_locale() == "en"
	# Translate only known opening guidance; keep diagnostic text intact.
	for index: int in OPENING_GUIDANCE.size():
		var messages: Array = OPENING_GUIDANCE[index]
		if index == 1:
			messages = [messages[0] % session.data.draft.examples.size(), messages[1] % session.data.draft.examples.size()]
		if status_text in messages:
			status_text = opening_guidance(index)
			break
	build()
	_restore_editor_state(editor_state)
	if previous_focus >= 0 and previous_focus < signal_view.output_length():
		signal_view.page = previous_page
		inspect_cell(previous_focus,focused_lane)
	return OK

func opening_guidance(index: int) -> String:
	var message: String = OPENING_GUIDANCE[index][1 if english else 0]
	return message % session.data.draft.examples.size() if index == 1 else message

func change_task(index: int, preserve_initial_text: bool = false) -> void:
	var editor_state: Dictionary = _capture_editor_state()
	# Valid recipe values rebuild from the authoritative draft. Only unsubmitted
	# text survives navigation; each task still chooses its intended initial tab.
	if not preserve_initial_text and valid_initial_input(): editor_state.inputs.erase("Initial")
	editor_state.tabs.clear()
	if editor_state.get("focus","") not in ["Unit","Previous","Next"]: editor_state.erase("focus")
	evidence_expanded = false
	task = clampi(index,0,8)
	session.data.task = task
	session.dirty = true
	var navigation := get_node_or_null("/root/TaskNavigation")
	if navigation != null: navigation.remember_candidate_visit("creation",task)
	_playtest_start()
	build()
	_restore_editor_state(editor_state)

func _step(zh: String, en: String, button_zh: String, button_en: String, action: String) -> Dictionary:
	return {"text":text2(zh,en),"button":text2(button_zh,button_en),"action":action}

func next_step() -> Dictionary:
	if not writable:
		if not session.data.works.is_empty(): return _step("此档只读；已保存作品仍可回看，原文件不会改写。", "This profile is read-only; saved works remain viewable and the file is untouched.", "查看作品", "View works", "works")
		return _step("此档只读；可查看已有证据，不能从这里改动草稿。", "This profile is read-only; inspect existing evidence without changing the draft.", "查看证据", "View evidence", "evidence")
	var model: Dictionary = session.data.model
	var pending_learning: bool = not model.is_empty() and (model.get("examples",[]) != session.data.draft.examples or int(model.get("order",-1)) != int(session.data.draft.order))
	if task < 6 and pending_learning:
		if latest.get("kind","") == "generation" and not session.generated.is_empty() and latest.get("output",[]) == session.generated.get("output",[]) and latest.get("recipe",{}) == session.generated.get("recipe",{}) and not visible_generation_saved():
			return _step("当前输出尚未保存；先返回创作单元命名保留，再学习新样例或记忆。", "This output is unsaved; return to creation to name and keep it before learning changed examples or history.", "返回创作保留输出", "Return to creation", "g2")
		if session.data.draft.examples.is_empty(): return _step("当前没有样例；先选择至少一段公开或自己的样例。", "No example is selected; choose at least one public or custom passage.", "查看样例", "See examples", "examples")
		return _step("样例或记忆已改，尚未学习；已学规则与旧实测保留。", "Examples or history changed; learn to apply them. Earlier rules and measurements remain.", "学习样例", "Learn examples", "train")
	if task == 8 and not _active_creation_draft() and (not can_keep_visible_work() or visible_generation_saved()) and not journey_closing_work().is_empty():
		return _step("你选的光纹已保存。可以直接回看，也可以从它开始新的创作。", "The signal you chose is saved. View it now or use it to start a new work.", "查看已保存的作品", "View saved work", "finish_journey")
	if model.is_empty():
		if session.data.draft.examples.is_empty(): return _step("当前没有样例；先选择至少一段公开或自己的样例。", "No example is selected; choose at least one public or custom passage.", "查看样例", "See examples", "examples")
		return _step("当前：已选样例；下一步先学习规则。", "Now: examples are selected; learn their rules first.", "学习样例", "Learn examples", "train")
	var model_id: String = Model.identity(model)
	var restored: bool = str(session.get("_transport_model")) == model_id
	var predicted: bool = str(session.get("_prediction_model")) == model_id
	if task == 0:
		if not restored: return _step("当前：已有规则；下一步发送预测包，确认接收端无损复原。", "Now: rules are learned; send a predictive packet for exact restoration.", "发送并复原", "Send and restore", "transport")
		return _step("这套规则已通过无损复原验证。接下来，用同一份原文比较 RAW 和预测包的字节数。", "These rules passed the lossless check. Next, compare RAW and predictive packet sizes for the same source.", "继续：规则也占位置", "Next: rules take space", "next")
	if task == 1:
		if not session.data.supports.has("C2_cost"): return _step("下一步锁定当前原文、规则和机器，运行 RAW／预测包字节对照。", "Next, hold source, rules and machine fixed and compare RAW / predictive bytes.", "运行传输对照", "Compare codecs", "compare")
		return _step("字节数对照已完成。接下来，看看换台机器会怎样影响成本。", "The packet size comparison is complete. Next, see how changing the machine affects cost.", "下一单元", "Next unit", "next")
	if task == 2:
		if session.data.supports.has("C3_conditions"): return _step("两台机器的成本对照已完成。你也可以继续挑战配送订单。", "The cost comparison across machines is complete. You can still try the delivery orders.", "下一单元", "Next unit", "next")
		return _step("本单元证据：同原文、规则和路径在两种机器下各发送一次。订单另计。", "Unit evidence: send the same source, rules and codec under two machines. Orders are separate.", "查看机器条件", "Machine conditions", "machine")
	if not restored:
		return _step("规则改变后，要重新确认无损复原。在这里发送一次，保留当前单元与比较记录。", "Changed rules need a fresh exact restoration. Send here while retaining this unit and its comparisons.", "验证当前规则的复原", "Verify restoration", "transport")
	if task < 6:
		if session.data.mode != "predict": return _step("复原已完成；下一步接到未见输入。", "Restoration is complete; connect sealed input next.", "接未见输入", "Connect sealed input", "predict")
		if task == 4 and session.data.supports.has("P2_memory"): return _step("记忆长度对照已完成。接下来，用冻结的规则检查同族片段。", "The history length comparison is complete. Next, check a related passage with the rules frozen.", "下一单元", "Next unit", "next")
		if task == 4 and session.prediction.get("finished",false): return _step("已有一轮结果；下一步改记忆长度并重新学习，再跑同类片段。", "One round is complete; change history length, relearn, then run the same passage kind.", "查看记忆设置", "History setting", "examples")
		if task == 5 and session.data.supports.has("P3_check"):
			if predicted: return _step("冻结检查已有证据；当前规则也完成整轮预测，可进入回灌创造。", "The frozen check is recorded and these rules have a full prediction round; continue to feedback.", "下一单元", "Next unit", "next")
			return _step("旧冻结检查证据仍在；当前新规则还需整轮预测才能回灌。", "Earlier frozen-check evidence remains; these new rules need a full prediction round before feedback.", "返回 P1", "Go to P1", "p1")
		if task == 5 and not Catalog.sample(5) in model.examples: return _step("先选择「稳定规律与稀少例外」样例并重新学习，再进行同族练习。", "Select the stable/rare-exception example and relearn before family practice.", "查看样例", "See examples", "examples")
		if task == 5 and session.prediction.get("finished",false) and session.prediction.get("kind","") == "practice-v2": return _step("同族练习完成；下一步开始独立冻结检查。", "Family practice is complete; start the independent frozen check.", "开始冻结检查", "Start frozen check", "family_check")
		if task == 3 and predicted and session.prediction.is_empty(): return _step("整轮预测已有证据；接下来保留材料和机器，只改变记忆长度。", "A full prediction round is recorded. Keep material and machine fixed and vary history length next.", "继续：需要记住多少", "Next: how much history?", "next")
		if session.prediction.is_empty() or (task == 5 and session.prediction.get("kind","") not in ["practice-v2","check-v2"]):
			return _step("未开始预测流；先开始练习，下一格仍未揭晓。", "No prediction round is active; start practice while the next cell stays sealed.", "开始练习", "Start practice", "family_practice" if task == 5 else "practice")
		if not session.prediction.get("pending",{}).is_empty(): return _step("这一格的预测已提交；现在揭晓真值和修正。", "This guess is committed; reveal its truth and correction now.", "揭晓真值", "Reveal truth", "reveal")
		if session.prediction.get("finished",false):
			if task == 5: return _step("本轮已完成；可检查证据或进入回灌创造。", "This round is complete; inspect evidence or continue to feedback.", "下一单元", "Next unit", "next")
			if predicted: return _step("整轮预测已完成；接下来保留材料和机器，只改变记忆长度。", "The full prediction round is complete. Keep material and machine fixed and vary history length next.", "继续：需要记住多少", "Next: how much history?", "next")
			return _step("这一轮不能接入回灌；请开始当前规则的练习。", "This round cannot connect feedback; start practice with the current rules.", "开始练习", "Start practice", "practice")
		if session.prediction.get("rows",[]).is_empty(): return _step("练习已开始；先亲手提交一格预测。", "Practice has started; commit one guess yourself first.", "提交预测", "Commit guess", "commit")
		return _step("首格已揭晓；执行余段，观察同一规则在整段上的表现。", "The first cell is revealed; finish the round to observe these rules across the whole passage.", "执行余段", "Run remainder", "remainder")
	if not predicted: return _step("当前规则尚未完成整轮预测；返回 P1，提交并揭晓后执行余段。", "These rules need a full prediction round; return to P1, reveal a cell, then run the remainder.", "返回 P1", "Go to P1", "p1")
	if session.data.mode != "generate": return _step("整轮预测已完成；下一步主动接上输出回灌。", "The full round is complete; connect output feedback next.", "接上回灌", "Connect feedback", "generate_mode")
	if task >= 7 and visible_generation_saved():
		if task == 7: return _step("这份输出与配方已保存；前往作品单元回看或分叉。", "This output and recipe are saved; continue to view or fork the work.", "下一单元", "Next unit", "next")
		return _step("这份输出与配方已保存；可回看、再生或分叉。", "This output and recipe are saved; view, replay or fork them.", "查看作品", "View works", "works")
	var learning_note: String = text2(" 样例或记忆修改只在下次学习后影响新生成。", " Pending example/history edits affect later generation only after Learn.") if pending_learning else ""
	if task == 8 and can_keep_visible_work(): return _step("当前新输出还未保存；命名后确认留下。旧作品保持不变。"+learning_note, "This new output is not saved yet; name and keep it. Earlier works remain intact."+learning_note, "确认保存作品", "Keep this work", "keep")
	if task == 8 and not _active_creation_draft() and session.data.supports.has("G3_keep"): return _step("已保存的是历史作品；当前视图不会自动成为新作品。可查看或分叉旧作品。", "Earlier works are saved; the current view is not automatically a new saved work. View or fork an earlier work.", "查看作品", "View works", "works")
	if not can_keep_visible_work(): return _step("回灌已连接；下一步用当前配方生成可保存的实际输出。", "Feedback is connected; generate a real output from the current recipe.", "生成光纹", "Generate signal", "generate")
	if task == 6: return _step("G1 已生成实际输出；继续选择是否修改并留下作品。", "G1 generated real output; continue to choose, revise and keep a work.", "下一单元", "Next unit", "next")
	return _step("已有可保存的实际输出；命名后确认留下，或继续设计对照。"+learning_note, "A real output is ready; name and keep it, or continue your design comparison."+learning_note, "确认保存作品", "Keep this work", "keep")

func _active_creation_draft() -> bool:
	if session.data.mode != "generate" or latest.get("kind","") in ["snapshot","replay"] or visible_generation_saved(): return false
	if suppress_snapshot_fallback: return true
	if session.data.draft.examples != session.data.model.get("examples",[]) or session.data.draft.order != session.data.model.get("order",-1):
		return true
	# Reopening can identify a changed recipe or a newly forked parent from the
	# existing save fields. An identical already-kept recipe needs no new flag.
	for work: Dictionary in session.data.works:
		if str(work.get("parent","")) != str(session.data.parent_work): continue
		var recipe: Dictionary = work.get("recipe",{})
		if recipe.get("model",{}) != session.data.model: continue
		var matches: bool = true
		for field: String in ["machine","initial","length","seed","sampler"]:
			if recipe.get(field) != session.data.draft.get(field):
				matches = false
				break
		if matches: return false
	return true

func visible_generation_saved() -> bool:
	if latest.get("kind","") != "generation" or not latest.has("parent_work") or not latest.has("training"): return false
	for work: Dictionary in session.data.works:
		if work.parent == latest.parent_work and work.training == latest.training and work.output == latest.output and work.recipe == latest.recipe:
			return true
	return false

func advance_step() -> void:
	var action: String = str(next_step().action)
	if not writable and action not in ["works","evidence"]: return
	match action:
		"train": train_model()
		"transport": transport("predictive")
		"compare": compare_transport()
		"predict": switch_mode("predict")
		"practice": begin_prediction("practice")
		"family_practice": begin_prediction("practice-v2")
		"family_check": begin_prediction("check-v2")
		"commit": commit_prediction()
		"reveal": reveal_prediction()
		"remainder": continue_prediction()
		"generate_mode": switch_mode("generate")
		"generate": generate_work()
		"keep": keep_work()
		"finish_journey": finish_saved_journey()
		"c1": change_task(0)
		"p1": change_task(3)
		"g2": change_task(7)
		"next": change_task(mini(8,task+1))
		"examples","machine":
			var tabs := find_child("DraftTabs",true,false) as TabContainer
			if tabs != null: tabs.current_tab = 1 if next_step().action == "machine" else 0
		"works":
			var tabs := find_child("EvidenceTabs",true,false) as TabContainer
			if tabs != null: tabs.current_tab = 3
		"evidence":
			var tabs := find_child("EvidenceTabs",true,false) as TabContainer
			if tabs != null: tabs.current_tab = 0
			set_evidence_expanded(true)

func set_status(value: String) -> void:
	status_text = value
	if is_instance_valid(status):
		status.text = value
		status.tooltip_text = value

func failure_text(result: Dictionary) -> String:
	var code: String = str(result.get("error","unknown"))
	if code == "work_limit": return text2("作品库已满（12件）。未新增作品；当前输出仍可查看。", "The collection is full (12 works). No new work was saved; this output is still visible.")
	if code == "name": return text2("作品名称须包含1–80个字符。", "A work name must contain 1–80 characters.")
	var messages: Dictionary = {"restore_first":text2("请先用当前模型发送预测包，完成无损复原。","Send a predictive packet with the current model and restore it exactly first."),"predict_first":text2("请先用当前模型开始练习，手动提交／揭晓一格，再执行余段直至整轮完成。","With the current model, start practice, commit/reveal one cell, then finish the round before connecting feedback."),"mode":text2("请先主动连接本章的输入模式。","Connect this chapter's input mode explicitly."),"memory_limit":text2("这台机器内存不足；提高公开内存预算或减少样例/输出。","This machine lacks memory; increase its public budget or reduce examples/output."),"work_index":text2("先在作品列表选中一件作品。","Select a work from the collection first."),"generate_first":text2("配方已改变。请运行新的生成，再确认保存。","The recipe changed. Generate again before confirming a saved work."),"training_bounds":text2("选择1–16段合法样例，再学习。","Select 1–16 valid examples before learning.")}
	return str(messages.get(code,code))+(" ("+str(result.required_bytes)+" B)" if result.has("required_bytes") else "")

func edit_draft() -> void:
	session.mark_dirty()
	set_status(text2("草稿已改；已学模型和已保存作品保留。样例或记忆改变后需主动重新学习。","Draft changed; learned rules and saved works remain. Learn again explicitly after changing examples or history."))
	refresh()
	if is_instance_valid(journey_context): journey_context.draft_changed()

func train_model() -> void:
	var previous_model: Dictionary = session.data.model.duplicate(true)
	var result: Dictionary = session.train()
	if not result.get("ok",false):
		set_status(text2("学习未完成：","Learning failed: ")+failure_text(result))
		return
	connection_records.clear()
	latest = result.duplicate(true)
	latest.kind = "training"
	latest.rule_changes = Explanation.rule_changes(previous_model,result.model)
	event_page = 0
	records.append({"kind":"training","model_id":Model.identity(result.model),"order":int(result.model.order),"source_id":str(result.model.source_digest),"cost":result.cost.duplicate(true)})
	set_status(text2("新模型来自所选样例。准备费用与计数更新均已记录。","New rules were learned from selected examples. Preparation cost and count updates are recorded."))
	refresh()
	refresh_tracks()
	var training_summary: String = Explanation.training(latest.rule_changes,english)
	if not observation_anchor.is_empty():
		var context: Array = observation_anchor.get("context",[])
		var before_counts: Array = observation_anchor.get("counts",[]).duplicate()
		var after_counts: Array = []
		for row: Dictionary in result.model.get("rows",[]):
			if row.context == context: after_counts = row.counts.duplicate()
		training_summary = text2("保留第 %d 格观察：上次上下文 [%s]，规则计数 %s → %s。空数组表示没有可核对计数；新运行会展示实际采用的上下文。", "Retained cell %d: previous context [%s], rule counts %s → %s. An empty array means no recorded counts. The next run shows the context actually used.")%[int(observation_anchor.cell)+1,Catalog.symbols(context),str(before_counts),str(after_counts)]+"\n"+training_summary
	causal_panel.show_evidence(training_summary,{"rule_changes":latest.rule_changes})
	causal_tabs.current_tab = causal_panel.get_index()

func transport(chosen_codec: String) -> void:
	var result: Dictionary = session.transport(Catalog.source(source_kind),chosen_codec)
	_playtest_run(result)
	if not result.get("ok",false):
		latest = {}
		set_status(text2("发送未完成：","Transport failed: ")+failure_text(result))
		refresh()
		refresh_tracks()
		return
	codec = chosen_codec
	latest = result.duplicate(true)
	latest.kind = "transport"
	latest.source = Catalog.source(source_kind)
	latest.codec = chosen_codec
	_remember_connection("transport")
	event_page = 0
	records.append({"kind":"transport","codec":chosen_codec,"source_kind":source_kind,"source_id":JSON.stringify(latest.source).sha256_text(),"source_length":latest.source.size(),"model_id":str(result.get("model_id","")),"machine":session.data.draft.machine.duplicate(true),"cost":result.cost.duplicate(true),"metrics":result.metrics.duplicate(true)})
	if bool(result.get("lossless",false)):
		session.complete(Catalog.IDS[task] if task < 3 else "C1_restore",{"model_id":result.get("model_id",""),"codec":chosen_codec,"lossless":true,"cost":result.cost.duplicate(true),"metrics":result.metrics.duplicate(true)})
	set_status(text2("包已抵达，接收端独立复原。原文逐项一致：","Packet arrived; receiver restored independently. Exact equality: ")+str(result.get("lossless",false)))
	if task in [1,2] and not session.data.supports.has(Catalog.IDS[task]):
		set_status(status_text+" · "+(text2("同条件再运行另一codec，才形成字节对照。","Run the other codec under the same conditions for a byte comparison.") if task == 1 else text2("保持原文/模型/codec，改机器再运行，才形成成本对照。","Keep source/model/codec; change the machine and rerun for a cost comparison.")))
	_playtest_completion()
	commission_result(result,chosen_codec)
	refresh()
	refresh_tracks()

func switch_mode(mode: String) -> void:
	var result: Dictionary = session.set_mode(mode)
	if not result.get("ok",false):
		set_status(text2("连接尚未建立：","Connection not ready: ")+failure_text(result))
		return
	latest = {}
	set_status(text2("同一规则盒接到未揭晓输入；下一格必须先提交。","The same rule box is connected to sealed input; commit before revealing.") if mode == "predict" else text2("标准下一段已断开；自己的输出成为下一次输入。","The standard continuation is disconnected; your output becomes the next input."))
	var first_unit: int = 3 if mode == "predict" else 6 if mode == "generate" else 0
	change_task(task if task >= first_unit and task < first_unit + 3 else first_unit)

func begin_prediction(kind: String) -> void:
	var result: Dictionary = session.begin_prediction(kind)
	if not result.get("ok",false):
		set_status(text2("预测未开始：","Prediction did not start: ")+failure_text(result))
		return
	# A different prediction method/passage has a different evidence domain.
	# Same-source reruns retain their inspected cell; cross-domain runs do not.
	if observation_anchor.get("identity",{}).get("kind","") == "prediction" and str(observation_anchor.get("identity",{}).get("passage","")) != kind:
		observation_anchor.clear()
		focused_cell = -1
	latest = session.prediction_evidence()
	latest.kind = "prediction"
	prediction_recipe = {"model_id":session.prediction.model_id,"order":int(session.data.model.order),"kind":kind,"machine":session.data.draft.machine.duplicate(true)}
	connection_records.erase("prediction")
	_remember_connection("prediction")
	var messages: Dictionary = {"check-v2":text2("同族独立检查已开始；真值只在提交后揭晓，重复检查标为已见。","Independent family check started; truth follows commitment, repeated checks are labelled seen."),"practice-v2":text2("同族练习开始；稀少例外无法从短前缀唯一确定。","Family practice started; rare exceptions cannot be uniquely determined from short prefixes."),"check":text2("冻结检查已开始；此模型保持不变。","Frozen check started; this model remains fixed."),"practice":text2("练习开始。先提交预测，再揭晓。","Practice started. Commit a guess, then reveal."),"training":text2("这是已见训练片段回看，不能当未见表现。","This replays seen training data; it is not unseen performance."),"memorize":text2("背诵基线：只取首个训练样例的同位置，越界用A；同族检查从不同相位开始。","Position baseline reads the first training example at the same index (A beyond it); the check starts at a different phase.")}
	if kind in ["check","check-v2"] and session.prediction.seen:
		set_status(text2("复测：这段光纹已有答案揭晓。本轮可比较规则，成绩不代表首次预测的表现。", "Retest: you've seen answers from this passage. Use this run to compare rules. It no longer measures first-time performance."))
	else:
		set_status(str(messages.get(kind,kind)))
	refresh()
	refresh_tracks()

func commit_prediction() -> void:
	var result: Dictionary = session.commit_prediction()
	if not result.get("ok",false):
		set_status(str(result.get("error","unknown")))
		return
	latest = session.prediction_evidence()
	latest.kind = "prediction"
	set_status(text2("预测已提交，真值尚未进入界面。现在可揭晓。","Prediction committed; truth has not entered the UI. Reveal when ready."))
	_remember_connection("prediction")
	refresh()
	refresh_tracks(true)

func reveal_prediction() -> void:
	var result: Dictionary = session.reveal_prediction()
	if not result.get("ok",false):
		set_status(str(result.get("error","unknown")))
		return
	latest = session.prediction_evidence()
	latest.kind = "prediction"
	_remember_connection("prediction")
	if session.prediction.get("finished",false):
		session.complete(Catalog.IDS[task],{"model_id":session.prediction.model_id,"kind":session.prediction.kind,"hits":session.prediction.hits,"total":session.prediction.total,"seen":session.prediction.seen})
		var measured: Dictionary = prediction_recipe.duplicate(true)
		measured.kind = "prediction"
		measured.check_kind = session.prediction.kind
		measured.hits = int(session.prediction.hits)
		measured.total = session.prediction.rows.size()
		measured.seen = bool(session.prediction.seen)
		measured.cost = result.cost.duplicate(true)
		records.append(measured)
		_playtest_run(result)
		_playtest_completion()
	set_status(text2("真值已抵达；修正只在揭晓后标记。","Truth arrived; corrections appear only after reveal."))
	if task == 4 and session.prediction.get("finished",false) and not session.data.supports.has("P2_memory"):
		set_status(text2("这轮已完成。保持样例、机器和片段类型，改记忆后重新学习并预测，才构成记忆对照。","Run completed. Keep examples, machine and passage kind; learn another history length and predict again for a memory comparison."))
	refresh()
	refresh_tracks(true)

func can_continue_prediction() -> bool:
	return not session.prediction.is_empty() and not bool(session.prediction.get("finished",false)) and not session.prediction.get("rows",[]).is_empty() and session.prediction.get("pending",{}).is_empty()

func continue_prediction(stop_on_mismatch: bool = false) -> void:
	# This convenience action uses the same authoritative commit/reveal path.
	# No future input is read by the UI; a pending manual guess must be revealed first.
	if not can_continue_prediction(): return
	playing = false
	play_button.text = text2("播放","Play")
	var starting_rows: int = session.prediction.rows.size()
	while not session.prediction.get("finished",false):
		commit_prediction()
		if session.prediction.get("pending",{}).is_empty(): return
		reveal_prediction()
		if not session.prediction.get("pending",{}).is_empty(): return
		var row: Dictionary = session.prediction.rows[-1]
		if stop_on_mismatch and not bool(row.correct):
			inspect_cell(int(row.index),2)
			signal_view.cursor = int(row.index)
			signal_view.follow_cursor()
			set_status(text2("停在第 %d 格失配：预测与真值都已揭晓。点选因果，或继续余段。","Stopped at mismatch in cell %d: guess and truth are revealed. Trace its cause or continue.")%[int(row.index)+1])
			return
	if task != 4 or session.data.supports.has("P2_memory"):
		set_status(text2("余段完成：逐格提交／揭晓 %d 格。规则盒未训练；本轮记录已保留。","Remainder completed: %d cells committed/revealed. Rules were not retrained; this round is recorded.")%[session.prediction.rows.size()-starting_rows])

func generate_work() -> void:
	if not valid_initial_input():
		set_status(text2("请先修正起始片段（用空格分隔 A B C D）。","Correct the initial passage first (space-separated A B C D)."))
		return
	var result: Dictionary = session.generate()
	_playtest_run(result)
	if not result.get("ok",false):
		set_status(text2("生成未完成：","Generation failed: ")+failure_text(result))
		return
	latest = session.generated.duplicate(true)
	latest.kind = "generation"
	_remember_connection("generation")
	set_evidence_expanded(false)
	if not pinned_creation.is_empty():
		compared_creation = session.generated.duplicate(true)
		creation_report = CreationComparison.compare(pinned_creation,compared_creation)
	event_page = 0
	comparison.append(session.generated.duplicate(true))
	if comparison.size() > 2: comparison.pop_front()
	session.complete("G1_feedback",{"model_id":result.get("model_id",""),"length":result.output.size(),"feedback":"generated","cost":result.cost.duplicate(true)})
	_playtest_completion()
	set_status(text2("这份输出来自你的学得模型和回灌。可以比较、命名，再选择留下。","This output came from your learned model and feedback. Compare, name, and choose what to keep."))
	if not pinned_creation.is_empty():
		set_status(text2("B 已生成，A 保持原样。实测页列出配方变化；创作配方页可定位首次分歧、保留 A/B 或继续改。", "B generated; A stays fixed. Measurements lists recipe changes; Creation recipe lets you locate the first difference, keep A/B or edit again."))
	elif _can_choose_recent_generation():
		set_status(text2("最近两份输出都可以保留。在「创作配方」中选择较早或较晚的一份。", "You can keep either of the last two outputs. Choose the earlier or later run in Creation recipe."))
	refresh()
	refresh_tracks()

func selected_work() -> int:
	var indices: PackedInt32Array = works.get_selected_items()
	return int(indices[0]) if not indices.is_empty() else -1

func _refresh_work_actions() -> void:
	var selected: bool = selected_work() >= 0
	for handle: String in ["PlayWork","FocusWork","ReplayWork","ForkWork"]:
		var action := find_child(handle,true,false) as Button
		action.disabled = not selected or (handle == "ForkWork" and not writable)
		action.focus_mode = Control.FOCUS_NONE if action.disabled else Control.FOCUS_ALL

func _has_work_selection() -> bool:
	if selected_work() >= 0: return true
	set_status(failure_text({"error":"work_index"}))
	return false

func _work_label(work: Dictionary) -> String:
	var title: String = str(work.get("name",""))
	for other: Dictionary in session.data.works:
		if other.name == title and other.id != work.get("id",""):
			return str(work.id).left(12)+" · "+title
	return title

func can_keep_visible_work() -> bool:
	if not valid_initial_input(): return false
	if task >= 3 and task < 6 and not session.prediction.is_empty(): return false
	if not writable or latest.get("kind","") != "generation" or session.generated.is_empty(): return false
	return latest.recipe == session.generated.recipe and latest.output == session.generated.output \
		and latest.parent_work == session.generated.parent_work and latest.training == session.generated.training

func refresh_keep_actions() -> void:
	for id: String in ["KeepWork", "KeepCurrent"]:
		var action := find_child(id,true,false) as Button
		if action != null:
			action.disabled = not can_keep_visible_work()
			action.tooltip_text = text2("仅保存当前可见的新生成结果；回看快照后请重新生成。", "Save the visible new generation only; generate again after viewing a snapshot.")

func keep_work() -> void:
	if not can_keep_visible_work():
		set_status(text2("当前显示的不是可保存的新生成结果。请先生成，再命名保存。", "The visible output is not a new generation to save. Generate first, then name and keep it."))
		return
	if name_input.text.strip_edges().is_empty():
		if task != 8:
			var tabs := find_child("EvidenceTabs",true,false) as TabContainer
			if tabs != null: tabs.current_tab = 3
		set_status(text2("为这段输出填一个名称，再点保存。","Give this output a name, then save it."))
		if task == 8: name_input.grab_focus()
		else: call_deferred("focus_work_name")
		return
	var receipt: Dictionary = {}
	if not pinned_creation.is_empty() and not compared_creation.is_empty():
		var measured: Dictionary = Session.design_receipt(pinned_creation,compared_creation)
		if measured.get("ok",false):
			for candidate: Dictionary in [pinned_creation,compared_creation]:
				if session.generated.get("recipe",{}) == candidate.get("recipe",{}) and session.generated.get("output",[]) == candidate.get("output",[]): receipt = measured.receipt
	# Only an unchanged, already committed Keep can reuse the previous result.
	if not session.dirty and session.error.is_empty() and not kept_work.is_empty() and not session.data.works.is_empty() \
			and kept_work == session.data.works[-1] and kept_work.parent == "" and session.generated.parent_work == "" \
			and kept_work.name == name_input.text and kept_work.recipe == session.generated.recipe \
			and kept_work.output == session.generated.output and kept_work.training == session.generated.training \
			and (receipt.is_empty() or receipt == session.data.supports.get("G2_intent",{}).get("comparison",{})):
		works.select(works.item_count-1)
		_refresh_work_actions()
		works.ensure_current_is_visible()
		set_status(saved_work_caption.text)
		return
	var result: Dictionary = session.save_work(name_input.text,receipt)
	if not result.get("ok",false):
		set_status(text2("作品未保存：","Work was not saved: ")+failure_text(result))
		return
	set_status(text2("作品与配方已保存到本地。可以回看，或从配方分叉继续做。","Work and recipe saved locally. View it again, or fork the recipe to continue."))
	_playtest_completion()
	kept_work = result.work.duplicate(true)
	connection_records["work"] = kept_work.duplicate(true)
	refresh()
	works.select(session.data.works.size()-1)
	_refresh_work_actions()
	if task == 8 and preload("res://experiments/candidate_session/context.gd").full_journey():
		call_deferred("_present_ending_cinematic")

func focus_work_name() -> void:
	await get_tree().process_frame
	if not is_instance_valid(name_input) or not name_input.is_visible_in_tree(): return
	var ancestor: Node = name_input.get_parent()
	while ancestor != null:
		if ancestor is ScrollContainer: ancestor.ensure_control_visible(name_input)
		ancestor = ancestor.get_parent()
	name_input.grab_focus()

func journey_closing_work() -> Dictionary:
	if not preload("res://experiments/candidate_session/context.gd").full_journey(): return {}
	var support: Dictionary = session.data.supports.get("G3_keep",{})
	if support.get("kind","") != "generation": return {}
	for i: int in range(session.data.works.size()-1,-1,-1):
		var work: Dictionary = session.data.works[i]
		if work.get("recipe",{}) == support.get("recipe",{}) and work.get("output",[]) == support.get("output",[]): return work
	return {}

func finish_saved_journey() -> void:
	if not writable or task != 8: return
	var work: Dictionary = journey_closing_work().duplicate(true)
	if work.is_empty(): return
	kept_work = work.duplicate(true)
	latest = {"kind":"snapshot","output":work.output.duplicate(),"work":work.duplicate(true)}
	playing = false
	set_evidence_expanded(false)
	refresh()
	for i: int in session.data.works.size():
		if session.data.works[i].id == work.id:
			works.select(i)
			break
	refresh_tracks()
	set_status(text2("已保存的作品与完整配方保留。观看后仍可继续分叉创作。", "Your saved work and complete recipe remain available. Continue by forking after viewing."))
	await _present_ending_cinematic()
	if is_inside_tree() and not is_queued_for_deletion(): show_saved_work(work)

func _present_ending_cinematic() -> void:
	var movie: CinematicPlayer = preload("res://src/ui/cinematic_player.gd").present_once(self, &"journey_complete")
	if movie != null:
		await movie.finished
		movie.queue_free()

func play_work() -> void:
	if not _has_work_selection(): return
	var result: Dictionary = session.play_work(selected_work())
	if not result.get("ok",false):
		set_status(str(result.get("error","select_work")))
		return
	latest = {"kind":"snapshot","output":result.output.duplicate(),"work":result.work.duplicate(true)}
	set_evidence_expanded(false)
	set_status(text2("直接播放保护快照，不调用当前模型。","Playing the protected snapshot directly; current rules are not executed."))
	event_page = 0
	refresh()
	refresh_tracks()

func replay_work() -> void:
	if not _has_work_selection(): return
	var result: Dictionary = session.replay_work(selected_work())
	set_status(text2("完整配方再生核对：","Full recipe replay: ")+(text2("与保护快照相同。","matches the protected snapshot.") if result.get("matches",false) else text2("未能核对；原快照保留。","could not verify; original snapshot stays intact.")+" "+str(result.get("error",""))))
	if result.get("ok",false):
		latest = result.duplicate(true)
		latest.kind = "replay"
		latest.work = session.data.works[selected_work()].duplicate(true)
		set_evidence_expanded(false)
		event_page = 0
		refresh()
		refresh_tracks()

func fork_work() -> void:
	if not _has_work_selection() or not writable: return
	var editor_state: Dictionary = _capture_editor_state()
	var invalid_initial: bool = not valid_initial_input()
	var result: Dictionary = session.fork_work(selected_work())
	if not result.get("ok",false):
		set_status(str(result.get("error","select_work")))
		return
	_clear_active_draft_presentation()
	set_status(text2("从已保存配方建立新草稿。旧作品继续保留。","A new draft starts from the saved recipe. The old work remains protected."))
	build()
	if not invalid_initial: editor_state.inputs.erase("Initial")
	_restore_editor_state(editor_state)

func save_draft() -> void:
	var saved: Error = session.save()
	if saved == OK:
		preload("res://src/ui/ui_cue.gd").play(self, &"save")
		set_status(text2("草稿已保存；想留下当前输出，请命名后保存为作品。", "Draft saved. To keep this output as a work, name and save it.") if can_keep_visible_work() and not visible_generation_saved() else text2("草稿已保存。", "Draft saved."))
	else:
		set_status(text2("保存失败：","Save failed: ")+str(session.error))
	refresh()

func refresh() -> void:
	refresh_tools()
	if is_instance_valid(signal_view):
		signal_view.stage_done = [not session.data.draft.examples.is_empty(), not session.data.model.is_empty(), not session.generated.is_empty(), not session.data.works.is_empty()]
		signal_view.queue_redraw()
	_refresh_journey_context()
	_refresh_connection_fragment()
	if is_instance_valid(next_step_label) and is_instance_valid(next_step_button):
		var step: Dictionary = next_step()
		next_step_label.text = step.text
		if step.action == "finish_journey": next_step_label.text = _work_label(journey_closing_work())+" · "+str(step.text)
		next_step_button.text = step.button
		next_step_button.disabled = not writable and step.action not in ["works","evidence"]
	if is_instance_valid(saved_design_caption): saved_design_caption.text = saved_design_text()
	refresh_keep_actions()
	_refresh_creation_comparison()
	if is_instance_valid(creation_comparison_view): creation_comparison_view.configure(pinned_creation,compared_creation,creation_report,english)
	for handle: String in ["UndoDraft","RedoDraft"]:
		var action := find_child(handle,true,false) as Button
		if action != null: action.disabled = not writable or (not session.can_undo() if handle == "UndoDraft" else not session.can_redo())
	if not is_instance_valid(provenance): return
	var model: Dictionary = session.data.get("model",{})
	var model_id: String = "—" if model.is_empty() else Model.identity(model).substr(0,12)
	var mode: String = str(session.data.get("mode","compress"))
	var machine: Dictionary = session.data.draft.machine
	machine_strip.text = "%s · CPU %s %s · RAM %s B · %s %s %s · %s %s B/%s + %s %s"%[text2("当前机器","Current machine"),str(machine.cpu_ops_per_cycle),text2("运算/周期","ops/cycle"),str(machine.memory_bytes),text2("自动缓存","auto cache"),str(machine.cache_rows),text2("规则行","rule rows"),text2("通道","bus"),str(machine.bytes_per_cycle),text2("周期","cycle"),str(machine.request_cycles),text2("周期/请求","cycles/request")]
	machine_strip.tooltip_text = machine_strip.text
	measured_summary.text = live_measurement_text() if latest.is_empty() or _latest_matches_mode() else text2("本阶段尚未运行 · 上一阶段证据仍可在下方查看。", "No run in this stage yet · earlier evidence remains available below.")
	saved_work_closure.visible = not kept_work.is_empty()
	(find_child("ContinueCreation",true,false) as Button).disabled = not writable
	saved_work_caption.text = text2("已留下：","Kept: ")+_work_label(kept_work)
	var names: Dictionary = {"compress":text2("原文→包→恢复","source→packet→restore"),"predict":text2("已见→提交→真值","seen→commit→truth"),"generate":text2("输出→上下文","output→context")}
	provenance.text = "%s · %s"%[names.get(mode,mode),text2("未保存草稿","unsaved draft") if session.dirty else text2("草稿已保存","draft saved")]
	provenance.tooltip_text = "%s %s %s\n%s"%[text2("当前草稿模型","Current draft model"),model_id,text2("（冻结）","(frozen)"),machine_strip.text]
	provenance.mouse_filter = Control.MOUSE_FILTER_PASS
	if not writable: provenance.text += " · "+text2("只读档","read-only profile")
	if latest.get("kind","") in ["snapshot","replay"]:
		var saved_id: String = str(latest.get("work",{}).get("recipe",{}).get("model_id","")).substr(0,12)
		provenance.text += " · "+text2("保护快照 ","protected snapshot ")+_work_label(latest.get("work",{}))+(" ["+saved_id+"]" if saved_id != model_id else "")
	for i: int in Catalog.IDS.size():
		var done: bool = session.data.supports.has(Catalog.IDS[i])
		task_choice.set_item_text(i,("✓ " if done else "")+Catalog.title(i,english))
		var chip: Button = arc_steps[i]
		var caption: String = ("✓" if done else "") + Catalog.number(i)
		if chip.text != caption:
			chip.text = caption
			if i == task: chip.add_theme_color_override("font_color",Color("111a21"))
			elif done: chip.add_theme_color_override("font_color",Color("ffd27a"))
			else: chip.remove_theme_color_override("font_color")
	if commit_button != null:
		commit_button.disabled = session.prediction.is_empty() or bool(session.prediction.get("finished",false)) or not session.prediction.get("pending",{}).is_empty()
		reveal_button.disabled = session.prediction.get("pending",{}).is_empty()
		continue_prediction_button.disabled = not can_continue_prediction()
		mismatch_prediction_button.disabled = not can_continue_prediction()
	if feedback_button != null: feedback_button.disabled = mode == "generate"
	if task >= 6: run_button.disabled = mode != "generate" or not valid_initial_input()
	var example_lines := PackedStringArray()
	var examples: Array = session.data.draft.examples
	example_lines.append(text2("实际所选 ","Actual selection: ")+str(examples.size())+text2(" 段（展开样例不会改变它们）"," passages"))
	selected_examples.text = "\n".join(example_lines)
	for child: Node in examples_list.get_children():
		examples_list.remove_child(child)
		child.queue_free()
	for i: int in examples.size():
		var row := HBoxContainer.new()
		examples_list.add_child(row)
		var passage: Label = label(str(i+1)+": "+Catalog.symbols(examples[i]),row,11)
		passage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button(text2("编辑", "Edit"),"EditExample"+str(i),row,func() -> void: begin_sample_edit(i)).disabled = not writable
		button("×","RemoveExample"+str(i),row,func() -> void:
			session.data.draft.examples.remove_at(i)
			session.mark_dirty()
			rebuild_editor_preserving_inputs())
	rules.clear()
	var root: TreeItem = rules.create_item()
	var displayed_rules: Dictionary = {} if _unsupported_saved_recipe() else latest.get("recipe",latest.get("work",{}).get("recipe",{})).get("model",model)
	for row: Dictionary in displayed_rules.get("rows",[]):
		var item: TreeItem = rules.create_item(root)
		item.set_text(0,Catalog.symbols(row.context) if not row.context.is_empty() else text2("全局回退","global fallback"))
		for i: int in 4: item.set_text(i+1,str(row.counts[i]))
		item.set_metadata(0,row.duplicate(true))
	events.clear()
	root = events.create_item()
	var recorded: Array = [] if latest.get("kind","") == "snapshot" else latest.get("events",session.data.get("training",{}).get("events",[]))
	event_page = clampi(event_page,0,maxi(0,ceili(float(recorded.size())/200)-1))
	var first: int = event_page*200
	event_caption.text = "%s %d–%d / %d"%[text2("实际事件","actual events"),mini(first+1,recorded.size()),mini(first+200,recorded.size()),recorded.size()]
	for event: Dictionary in recorded.slice(first,mini(first+200,recorded.size())):
		var item: TreeItem = events.create_item(root)
		item.set_text(0,str(event.get("phase",""))+" · "+str(event.get("kind","")))
		item.set_text(1,str(event.get("ops",0)))
		item.set_text(2,str(event.get("bytes",0)))
		item.set_text(3,str(event.get("cycles",0)))
		item.set_metadata(0,event.duplicate(true))
	var selection: int = selected_work()
	works.clear()
	for work: Dictionary in session.data.get("works",[]):
		works.add_item(_work_label(work)+" · "+str(work.get("recipe",{}).get("model_id","")).substr(0,10))
	if selection >= 0 and selection < works.item_count: works.select(selection)
	elif task == 8 and works.item_count > 0: works.select(works.item_count-1)
	_refresh_work_actions()
	# Keep and journey completion may select a different row immediately after refresh.
	if works.item_count > 0: works.call_deferred("ensure_current_is_visible")
	costs.text = measurement_text()
	refresh_cost_comparison()
	_sync_button_focus()
	if is_instance_valid(status): status.text = status_text

func _sync_button_focus() -> void:
	for control: Node in find_children("*","BaseButton",true,false):
		var action := control as BaseButton
		action.focus_mode = Control.FOCUS_NONE if action.disabled else Control.FOCUS_ALL

func _unsupported_saved_recipe() -> bool:
	var work: Dictionary = latest.get("work",{})
	if work.is_empty(): return false
	var recipe: Dictionary = work.get("recipe",{})
	var model: Variant = recipe.get("model",{})
	return recipe.get("version",0) != 1 or not model is Dictionary or model.get("version",0) != Model.VERSION or recipe.get("sampler_version","") != "integer-counts-v1" or recipe.get("prng_version","") != Model.PRNG_VERSION

func saved_design_text() -> String:
	var provenance_record: Dictionary = session.design_provenance()
	var source: String = str(provenance_record.source)
	if source == "none": return text2("尚无已保存的 10-2 选择或设计对照。", "No saved G2 choice or design comparison yet.")
	if not provenance_record.observation:
		return text2("10-2 来路：已确认作品选择；没有受控设计对照，不据此声称结构修改。", "G2 provenance: confirmed work choice; no controlled design comparison certifies structural change.") if source == "confirmed-choice-no-comparison" else text2("10-2 来路：旧生成记录；保留旧完成来源，没有新版设计对照。", "G2 provenance: legacy generation; its original completion source is retained without a new design comparison.")
	var receipt: Dictionary = session.data.supports.G2_intent.comparison
	var lines := PackedStringArray([text2("已保存设计观察 · controlled-design-v1（属于此档案的历史对照，并非当前视图的评价）", "Saved design observation · controlled-design-v1 (a historical profile comparison, not a judgment of the current view)"),CreationComparison.caption(provenance_record.report,english)])
	lines.append(text2("实测输出出现变化；这不代表优劣。", "Measured output changed; this is not a quality judgment.") if provenance_record.observed_change else text2("设计有效改变，但此次输出相同；保留此观察，不要求重抽。", "Design changed effectively, but this output is identical; the observation is retained without rerolling."))
	for side: String in ["a","b"]:
		var run: Dictionary = receipt[side]
		lines.append(side.to_upper()+" · model "+str(run.recipe.model_id).substr(0,12)+" · seed "+str(run.recipe.seed)+" · "+Catalog.symbols(run.output))
	return "\n".join(lines)

func measurement_text() -> String:
	if latest.is_empty(): return text2("本阶段尚无运行结果。按上方下一步操作；需要时展开证据。", "No run in this stage yet. Follow the next action above; expand evidence when needed.")
	if not _latest_matches_mode(): return text2("当前展示上一阶段结果；本阶段尚无实测。先按上方下一步操作。上一阶段事件和成本账本仍可查看。", "This is an earlier stage's result; this stage has no measurement yet. Follow the next action above. Earlier events and cost ledger remain available.")
	var lines := PackedStringArray()
	var saved_work: Dictionary = latest.get("work",{})
	if _unsupported_saved_recipe():
		return text2("已保存作品：","Saved work: ")+str(saved_work.get("name",""))+"\n"+text2("作品 ID：","Work ID: ")+str(saved_work.get("id",""))+"\n"+text2("此配方版本暂不能解释；只展示已保存输出，不解析规则、起始片段或成本。","This recipe version cannot be interpreted here. Only saved output is shown; rules, initial passage and costs are not interpreted.")
	var measured_recipe: Dictionary = latest.get("recipe",saved_work.get("recipe",{}))
	if measured_recipe.has("model_id"):
		lines.append(text2("这份结果的模型：","Result model: ")+str(measured_recipe.model_id))
	var training: Dictionary = {}
	if not saved_work.is_empty():
		training = saved_work.get("training",{}).get("cost",{})
	elif latest.get("kind","") == "generation":
		training = latest.get("training",{}).get("cost",{})
	elif latest.get("kind","") == "transport":
		training = latest.get("preparation",{})
	else:
		# Prediction carries a frozen model identity, but no preparation snapshot.
		# Only show the current record when it is known to belong to that model.
		var measured_model: Dictionary = latest.get("recipe",{}).get("model",latest.get("model",session.data.get("model",{})))
		var preparation: Dictionary = session.data.get("training",{})
		if not measured_model.is_empty() and preparation.get("model_id","") == Model.identity(measured_model):
			training = preparation.get("cost",{})
	if not training.is_empty(): lines.append(text2("已记录准备（不每次重收）：","Recorded preparation (not charged again): ")+cost_text(training))
	var model: Dictionary = latest.get("recipe",saved_work.get("recipe",{})).get("model",session.data.get("model",{}))
	if latest.get("kind","") == "snapshot":
		lines.append(text2("已保存快照没有逐步事件或本次运行成本；可用「配方再生核对」重新测量。", "Saved snapshots have no step trace or current run cost; use Replay recipe to measure them."))
	if not model.is_empty(): lines.append(text2("规则盒规范字节：","Canonical rule bytes: ")+str(Model.canonical_bytes(model).size())+" B")
	if latest.get("kind","") == "prediction":
		var observed: Dictionary = session.prediction
		lines.append("%s · %s · %d / %d"%[str(observed.get("kind","")),text2("已揭晓命中/总数","revealed hits/total"),int(observed.get("hits",0)),observed.get("rows",[]).size()])
		if not observed.get("rows",[]).is_empty(): lines.append(cost_text(observed.rows[-1].cost))
		lines.append(text2("本轮开始前，检查答案已见：","Check answers seen before this run: ")+str(observed.get("seen",false)))
		if not observed.get("finished",false):
			lines.append(text2("这只统计已揭晓部分，下一格还未知。","Only revealed observations are counted; the next cell is unknown."))
	elif latest.has("cost"):
		lines.append(text2("当前运行：","Current run: ")+cost_text(latest.cost))
		var metrics: Dictionary = latest.get("metrics",{})
		if not metrics.is_empty():
			lines.append("%s %s B = %s %s + %s %s + %s %s + %s %s"%[text2("真实包","Packet"),str(metrics.packet_bytes),text2("头部","header"),str(metrics.header_bytes),text2("模型","model"),str(metrics.model_bytes),text2("负载","payload"),str(metrics.payload_bytes),text2("校验","checksum"),str(metrics.checksum_bytes)])
			lines.append("%s %s · %s %s bit · %s %s bit"%[text2("真正修正","Corrections"),str(metrics.mismatches),text2("负载","payload"),str(metrics.payload_bits),text2("填充","padding"),str(metrics.padding_bits)])
		var phases: Dictionary = {}
		for event: Dictionary in latest.get("events",[]):
			var phase: String = str(event.get("phase",""))
			phases[phase] = int(phases.get(phase,0))+int(event.get("cycles",0))
		var phase_names: Dictionary = {"prepare":text2("准备","prepare"),"encode":text2("编码","encode"),"transfer":text2("搬运","transfer"),"decode":text2("解码","decode"),"generate":text2("生成","generate"),"output":text2("输出","output")}
		var phase_parts := PackedStringArray()
		for phase: String in phases: phase_parts.append(str(phase_names.get(phase,phase))+": "+str(phases[phase]))
		lines.append(text2("顺序阶段周期：","Sequential phase cycles: ")+" / ".join(phase_parts))
	if not records.is_empty():
		lines.append(text2("独立实测对照（条件冻结）：","Measured comparisons (frozen conditions):"))
		for record: Dictionary in records.slice(maxi(0,records.size()-4)):
			if record.kind == "transport":
				lines.append("%s · N=%d · %s · CPU %s / bus %s / cache %s / req %s · %s"%[record.codec,record.source_length,str(record.source_id).substr(0,8),str(record.machine.cpu_ops_per_cycle),str(record.machine.bytes_per_cycle),str(record.machine.cache_rows),str(record.machine.request_cycles),cost_text(record.cost)])
			elif record.kind == "prediction":
				lines.append("%s · %s %s · %s · %d / %d · %s %s · %s"%[record.check_kind,text2("记忆","history"),str(record.order),str(record.model_id).substr(0,8),record.hits,record.total,text2("已见检查","seen check"),str(record.seen),cost_text(record.cost)])
			else:
				lines.append(text2("学习","learning")+" · "+str(record.model_id).substr(0,8)+" · "+text2("记忆 ","history ")+str(record.order)+" · "+cost_text(record.cost))
	if not pinned_creation.is_empty():
		lines.append(text2("钉住 A / 最近生成的 B 对照：","Pinned A / latest generated B comparison:")+"\n"+CreationComparison.caption(creation_report,english))
	if comparison.size() == 2:
		lines.append(text2("两份生成实测：","Two measured drafts: ")+(text2("输出不同","outputs differ") if comparison[0].output != comparison[1].output else text2("输出相同；变化不保证新结果。","outputs match; a change does not guarantee new output.")))
		for i: int in 2:
			var recipe: Dictionary = comparison[i].recipe
			lines.append("%d · %s · %s %s · %s %s · %s"%[i+1,str(recipe.model_id).substr(0,12),text2("记忆","history"),str(recipe.model.order),text2("种子","seed"),str(recipe.seed),str(recipe.sampler)])
	if task >= 7 or session.data.supports.has("G2_intent"): lines.append(saved_design_text())
	lines.append(text2("周期来自顺序事件；包字节与含规则行读写的总搬运字节分列。重复与高熵均不判作品美感。","Cycles come from sequential events; packet size is distinct from total traffic including rule accesses. Neither repetition nor high entropy judges beauty."))
	return "\n".join(lines)

func _latest_matches_mode() -> bool:
	var kind: String = str(latest.get("kind",""))
	if kind in ["snapshot","replay"]: return true
	match str(session.data.get("mode","compress")):
		"compress": return kind in ["training","transport"]
		"predict": return kind == "prediction"
		"generate": return kind == "generation"
	return false

func live_measurement_text() -> String:
	# The same detached result owns the operation/traffic totals shown in detail.
	# Draft controls and presentation time never reconstruct measurement values.
	var kind: String = str(latest.get("kind",""))
	if kind == "snapshot":
		return text2("保护快照 · %d 格 · 无本次运算／搬运实测", "Saved snapshot · %d cells · no current ops / traffic measurement")%latest.get("output",[]).size()
	var cost: Dictionary = latest.get("cost",{})
	if cost.is_empty(): return text2("尚无本次实测 · 运行后查看搬运、运算与结果。", "No current measurement · run to see traffic, operations and result.")
	var result: String = ""
	var origin: String = text2("实测", "Measured")
	if kind == "transport":
		result = text2("无损一致", "exact restoration") if latest.get("lossless",false) else text2("恢复不一致", "restoration differs")
	elif kind == "prediction":
		var observed: Dictionary = session.prediction
		result = text2("已揭晓 %d · 命中 %d", "revealed %d · hits %d")%[observed.get("rows",[]).size(),int(observed.get("hits",0))]
		if not observed.get("pending",{}).is_empty(): result += text2(" · 下一格已提交，未揭晓", " · next committed, sealed")
	elif kind == "training":
		origin = text2("学习实测", "Learning measurement")
		result = text2("%d 行规则", "%d rule rows")%latest.get("model",{}).get("rows",[]).size()
	elif kind == "replay":
		origin = text2("本次配方再生实测", "Current recipe replay")
		result = text2("与快照一致", "matches snapshot") if latest.get("matches",false) else text2("与快照不同", "differs from snapshot")
	elif kind == "generation": result = text2("生成 %d 格 · 无标准答案", "generated %d cells · no target")%latest.get("output",[]).size()
	return "%s · %s ops · %s B · %s %s · %s"%[origin,str(cost.get("cpu_ops",0)),str(cost.get("transfer_bytes",0)),str(cost.get("total_cycles",0)),text2("周期", "cycles"),result]

func cost_text(cost: Dictionary) -> String:
	return "%s %s · %s ops · %s B · %s %s B"%[str(cost.get("total_cycles",0)),text2("周期","cycles"),str(cost.get("cpu_ops",0)),str(cost.get("transfer_bytes",0)),text2("峰值","peak"),str(cost.get("peak_bytes",0))]

func refresh_tracks(preserve_focus: bool = false) -> void:
	if not is_instance_valid(signal_view): return
	var previous_page: int = signal_view.page
	refresh_keep_actions()
	_refresh_creation_comparison()
	_sync_button_focus()
	var kind: String = str(latest.get("kind",""))
	if kind in ["snapshot","replay"]:
		playing = false
		playback_elapsed = 0
		play_button.text = text2("播放","Play")
	# Learning has no new output cells. Keep the detached observation anchor until
	# a new visible run can revisit it; never predict a future cell to fill it in.
	if kind == "training" and not observation_anchor.is_empty():
		focused_cell = -1
		signal_view.set_tracks([[],[],[]],[text2("重新学习 · 尚未产生新输出", "Relearned · no new output yet"),"",""])
		inspector.text = text2("观察位置 %d 已保留，运行同一输入后继续追因。", "Observation at cell %d is retained. Run the same input to revisit its cause.")%[int(observation_anchor.cell)+1]
		return
	var tracks: Array = [[],[],[]]
	var captions: Array = ["","",""]
	var marks: Array = []
	# An explicit saved-work or run view owns its tracks. Task navigation may
	# fall back to the retained round only when no result has been selected.
	if kind == "prediction" or (kind.is_empty() and task >= 3 and task < 6 and not session.prediction.is_empty()):
		var prefix: Array = session.prediction.get("prefix",[]).duplicate()
		var guesses: Array = []
		for row: Dictionary in session.prediction.get("rows",[]):
			while guesses.size() < int(row.index): guesses.append(-1)
			guesses.append(int(row.predicted))
			if not row.correct: marks.append(int(row.index))
		var pending: Dictionary = session.prediction.get("pending",{})
		if not pending.is_empty():
			while guesses.size() < prefix.size(): guesses.append(-1)
			guesses.append(int(pending.symbol))
		tracks = [prefix,guesses,prefix]
		captions = [text2("已揭晓真值 · 下一格仍封住","Revealed truth · next cell remains sealed"),text2("已提交预测 · ? 是起始上下文","Committed predictions · ? marks initial context"),text2("揭晓后修正 · 下划线是失配","Corrections after reveal · underline = mismatch")]
		if session.prediction.get("finished",false):
			captions[0] = text2("真值已全部揭晓","All truth cells revealed")
	elif kind in ["generation","snapshot","replay"]:
		var output: Array = latest.get("output",[])
		var initial: Array = [] if _unsupported_saved_recipe() else latest.get("recipe",latest.get("work",{}).get("recipe",{})).get("initial",[])
		var reference: Array = displayed_generation(0).get("output",[]) if comparison.size() == 2 and kind == "generation" else []
		tracks = [reference,initial.duplicate(),output]
		captions = [text2("前一份实测草稿（若有）","Previous measured draft (if any)"),text2("起始片段 · 不存在标准下一段","Initial passage · no standard continuation"),text2("你的实际光纹 · 可以留下","Your actual signal · yours to keep")]
		if kind == "generation" and _reference_is_later():
			captions[0] = text2("较晚生成的实测草稿", "Later measured draft")
		if _unsupported_saved_recipe(): captions[1] = text2("配方暂不可解释 · 起始片段未展示","Recipe cannot be interpreted · initial passage not shown")
		if kind == "generation" and not pinned_creation.is_empty():
			tracks = [pinned_creation.output,initial.duplicate(),output]
			captions = [text2("A · 已钉住的实际输出","A · pinned actual output"),text2("起始片段 · 无标准答案","Initial passage · no target answer"),text2("当前输出 · 下划线仅标记与 A 不同","Current output · underline = differs from A")]
			marks = CreationComparison.compare(pinned_creation,latest).get("mismatches",[])
	elif kind == "transport":
		var predicted: Array = []
		for event: Dictionary in latest.get("events",[]):
			if event.get("phase","") == "encode" and event.has("predicted"):
				var index: int = int(event.get("index",predicted.size()))
				while predicted.size() < index: predicted.append(-1)
				predicted.append(int(event.predicted))
				if event.has("correction") or event.get("match",true) == false: marks.append(index)
		tracks = [latest.source,predicted,latest.output]
		captions = [text2("发送端原文 · 可见材料","Sender original · public material"),text2("编码时的规则猜测","Rule guesses during encoding"),text2("接收端只凭包恢复","Receiver restored from packet only")]
	elif task < 3:
		tracks[0] = Catalog.source(source_kind)
		captions = [text2("发送端原文 · 尚未发送","Sender original · not sent yet"),text2("规则猜测 · 等待运行","Rule guesses · awaiting run"),text2("接收端 · 等待合法包","Receiver · awaiting a valid packet")]
	elif str(session.data.mode) == "generate":
		captions = [text2("当前配方尚无新输出","No new output from this recipe"),text2("起始片段 · 等待生成","Initial passage · awaiting generation"),text2("点击「按我的配方生成」重新运行","Run again with Generate my recipe")]
	elif str(session.data.mode) == "predict":
		captions = [text2("当前没有进行中的预测","No prediction round is active"),text2("同一规则盒已接到未见输入","Same rules connected to unseen input"),text2("选择练习或冻结检查，然后先提交再揭晓","Choose practice or a frozen check, then commit before reveal")]
	else:
		captions = [text2("还没有已发生输出","No output has occurred"),text2("同一模型等待连接","Same model awaits connection"),text2("按模式按钮建立实际路径","Connect the actual path with the mode button")]
	signal_view.set_tracks(tracks,captions,marks)
	if restore_observation():
		return
	if preserve_focus and focused_cell >= 0 and focused_cell < signal_view.output_length():
		signal_view.page = previous_page
		inspect_cell(focused_cell,focused_lane)
	else:
		focused_cell = -1
		inspector.text = text2("点选一格查看真实来源。A ● / B ■ / C ▲ / D ◇","Select a cell to trace its source. A ● / B ■ / C ▲ / D ◇")
		if is_instance_valid(causal_panel): causal_panel.clear_evidence()

func displayed_generation(lane: int) -> Dictionary:
	if latest.get("kind","") == "generation" and lane == 0:
		if not pinned_creation.is_empty(): return pinned_creation
		if comparison.size() == 2: return comparison[1 if _reference_is_later() else 0]
	return latest

func _reference_is_later() -> bool:
	return comparison.size() == 2 and comparison[0].recipe != comparison[1].recipe \
		and latest.get("recipe",{}) == comparison[0].recipe

func observation_identity(lane: int = 2) -> Dictionary:
	var kind: String = str(latest.get("kind",""))
	if kind == "transport": return {"kind":kind,"source":latest.get("source",[]).duplicate()}
	if kind == "prediction":
		var passage: String = str(session.prediction.get("kind",""))
		var identity: Dictionary = {"kind":kind,"passage":passage}
		# Training replay is public source material and can change with the examples.
		# Practice/check identities use only their public kind, never sealed symbols.
		if passage == "training": identity.source = latest.get("recipe",{}).get("model",{}).get("examples",[]).slice(0,1).duplicate(true)
		return identity
	if kind == "generation":
		var visible: Dictionary = displayed_generation(lane)
		var identity: Dictionary = {"kind":kind,"initial":visible.get("recipe",{}).get("initial",[]).duplicate()}
		if lane == 0: identity.reference = JSON.stringify([visible.get("recipe",{}),visible.get("output",[])]).sha256_text()
		return identity
	return {}

func restore_observation() -> bool:
	if observation_anchor.is_empty(): return false
	var identity: Dictionary = observation_identity(int(observation_anchor.lane))
	if identity.is_empty() or identity.get("kind","") != observation_anchor.identity.get("kind",""): return false
	var lane: int = clampi(int(observation_anchor.lane),0,2)
	var visible: int = signal_view.lanes[lane].size()
	if visible == 0: return false
	var equivalent: bool = identity == observation_anchor.identity
	var wanted: int = int(observation_anchor.cell)
	var index: int = mini(wanted,visible-1)
	playing = false
	if is_instance_valid(play_button): play_button.text = text2("播放", "Play")
	restoring_observation = true
	inspect_cell(index,lane)
	restoring_observation = false
	# Clamp the page to the currently revealed cells, even while a later focus is
	# waiting for a new prediction stream to reveal the same position.
	signal_view.page = int(observation_anchor.page)
	signal_view.turn_page(0)
	if not equivalent:
		var notice: String = text2("输入已改变：此格是最近可见位置，不是同输入因果对照。", "Input changed: this is the nearest visible cell, not a same-input causal comparison.")
		inspector.text += " · "+notice
		causal_panel.summary_label.text += "\n"+notice
		observation_anchor = {"cell":index,"lane":lane,"page":signal_view.page,"identity":identity.duplicate(true),"context":inspected_context.duplicate(),"counts":inspected_counts.duplicate()}
	elif index != wanted:
		inspector.text += text2(" · 第 %d 格尚未揭晓；揭晓后恢复原焦点。", " · Cell %d is still sealed; focus returns after reveal.")%[wanted+1]
	return true

func show_cause(index: int, summary: String, record: Dictionary, counts: Array = [], context: Array = []) -> void:
	focused_cell = index
	inspected_context = context.duplicate(); inspected_counts = counts.duplicate()
	if not observation_anchor.is_empty() and (not restoring_observation or index == int(observation_anchor.cell)):
		observation_anchor.context = context.duplicate(); observation_anchor.counts = counts.duplicate()
	signal_view.selected = index
	signal_view.selected_lane = focused_lane
	signal_view.context_count = context.size()
	signal_view.context_lane = 0 if latest.get("kind","") == "prediction" else focused_lane
	if latest.get("kind","") == "transport": signal_view.context_lane = 2 if focused_lane == 2 else 0
	signal_view.queue_redraw()
	inspector.text = focused_source+" · "+Explanation.selection(index,record,context,english)
	causal_panel.show_evidence(text2("第 %d 格 · ","Cell %d · ")%[index+1]+focused_source+"\n"+summary,record,counts)
	causal_tabs.current_tab = causal_panel.get_index()

func inspect_cell(index: int, lane: int = 2) -> void:
	if not restoring_observation:
		var identity: Dictionary = observation_identity(lane)
		if not identity.is_empty(): observation_anchor = {"cell":index,"lane":lane,"page":signal_view.page,"identity":identity.duplicate(true)}
	focused_lane = lane
	focused_source = text2("当前输出", "Current output")
	var visible: Dictionary = displayed_generation(lane)
	if latest.get("kind","") == "generation" and lane == 0:
		if not pinned_creation.is_empty():
			focused_source = "A"
		elif comparison.size() == 2:
			focused_source = text2("较晚生成的草稿", "Later draft") if _reference_is_later() else text2("前一份草稿", "Previous draft")
	elif latest.get("kind","") == "transport":
		focused_source = text2("接收端解码", "Receiver decode") if lane == 2 else text2("发送端编码", "Sender encode")
	if latest.get("kind","") == "prediction":
		var memorize: bool = session.prediction.get("kind","") == "memorize"
		for row: Dictionary in session.prediction.get("rows",[]):
			if int(row.index) == index:
				show_cause(index,Explanation.prediction(row,session.prediction.prefix.slice(0,index),memorize,english),row,[] if memorize else row.counts,row.context)
				return
		var pending: Dictionary = session.prediction.get("pending",{})
		if index == session.prediction.get("prefix",[]).size() and not pending.is_empty():
			show_cause(index,Explanation.prediction(pending,session.prediction.prefix,memorize,english),pending,[] if memorize else pending.counts,pending.context)
			return
	var selected_decision: Dictionary = {}
	for event: Dictionary in visible.get("events",[]):
		if latest.get("kind","") == "transport" and event.get("phase","") != ("decode" if lane == 2 else "encode"): continue
		if event.get("kind","") == "successor_select" and event.get("index",-1) == index: selected_decision = event
		if int(event.get("index",-1)) == index and event.get("kind","") in ["residual_write","residual_read","feedback_write","seed_write","literal_write","literal_read"]:
			var counts: Array = event.get("counts",selected_decision.get("counts",[]))
			var prefix: Array = visible.get("output",[]).slice(0,index)
			show_cause(index,Explanation.cell(event,[selected_decision],prefix,english),event,counts,event.get("before_context",event.get("context",[])))
			return
	show_cause(index,text2("此格来自当前可见快照；没有可核对的逐步规则记录。","This cell is from the visible snapshot; no step-by-step rule record is available."),{})

func inspect_rule() -> void:
	var row: TreeItem = rules.get_selected()
	if row == null: return
	observation_anchor.clear()
	var record: Dictionary = row.get_metadata(0)
	focused_cell = -1
	signal_view.selected = -1
	signal_view.context_count = 0
	signal_view.queue_redraw()
	inspector.text = text2("已选冻结规则 · 不会因草稿编辑而改变","Selected frozen rule · draft edits do not change it")
	causal_panel.show_evidence(Explanation.rule_text(record,english)+"\n"+text2("这些计数来自所显示结果的冻结模型（尚无结果时为当前已学模型）。更改草稿不会重写这些记录。","These counts belong to the displayed result’s frozen model, or the learned draft when no result is shown. Draft edits never rewrite this evidence."),record,record.counts)
	causal_tabs.current_tab = causal_panel.get_index()

func inspect_event() -> void:
	var row: TreeItem = events.get_selected()
	if row == null: return
	observation_anchor.clear()
	var record: Dictionary = row.get_metadata(0)
	focused_cell = -1
	signal_view.selected = -1
	signal_view.context_count = 0
	signal_view.queue_redraw()
	inspector.text = text2("已选事件 · 依据见因果详情","Selected event · see Cause details")
	causal_panel.show_evidence(str(record.get("phase",""))+" · "+str(record.get("kind",""))+" · "+str(record.get("ops",0))+" ops / "+str(record.get("bytes",0))+" B / "+str(record.get("cycles",0))+text2(" 周期"," cycles"),record,record.get("counts",[]))
	causal_tabs.current_tab = causal_panel.get_index()

func browse_page(direction: int) -> void:
	# Browsing pauses the presentation so automatic following cannot fight the user.
	playing = false
	play_button.text = text2("播放","Play")
	signal_view.turn_page(direction)

func toggle_playback() -> void:
	playing = not playing
	if playing:
		if signal_view.cursor < 0: signal_view.cursor = 0
		signal_view.follow_cursor()
	play_button.text = text2("暂停","Pause") if playing else text2("播放","Play")

func step_playback() -> void:
	playing = false
	play_button.text = text2("播放","Play")
	signal_view.cursor = mini(signal_view.output_length()-1,signal_view.cursor+1)
	signal_view.follow_cursor()

func _process(delta: float) -> void:
	if is_instance_valid(work_focus) and work_focus.visible: return
	if not playing or not is_instance_valid(signal_view): return
	playback_elapsed += delta
	if playback_elapsed >= 0.22:
		playback_elapsed = 0
		signal_view.cursor += 1
		if signal_view.cursor >= signal_view.output_length():
			signal_view.cursor = -1
			playing = false
			play_button.text = text2("播放","Play")
		signal_view.follow_cursor()

func _build_leave_dialog() -> void:
	sample_leave_dialog = ConfirmationDialog.new()
	sample_leave_dialog.name = "PendingSampleProtection"
	sample_leave_dialog.title = text2("样例文字尚未提交", "Unsubmitted example text")
	sample_leave_dialog.dialog_text = text2("这段修改尚未替换到草稿，保存草稿也不会保存它。返回编辑，或明确放弃文字后继续离开。已学模型与作品不变。", "This text has not replaced a draft passage; Save draft does not save it. Return to editing, or explicitly discard the text before continuing to leave. Learned rules and works stay intact.")
	sample_leave_dialog.ok_button_text = text2("放弃文字再离开", "Discard text and continue leaving")
	sample_leave_dialog.cancel_button_text = text2("返回编辑", "Return to editing")
	sample_leave_dialog.canceled.connect(func() -> void: call_deferred("focus_sample_editor"))
	sample_leave_dialog.confirmed.connect(func() -> void:
		sample_edit_index = -1; sample_edit_source.clear(); sample_edit_selection.clear(); sample_edit_text = ""
		var entry := find_child("SampleEditText",true,false) as LineEdit
		if entry != null: entry.clear()
		var editor := find_child("SampleEditor",true,false) as Control
		if editor != null: editor.hide()
		request_saved_draft_leave())
	add_child(sample_leave_dialog)
	custom_example_leave_dialog = ConfirmationDialog.new()
	custom_example_leave_dialog.name = "PendingCustomExampleProtection"
	custom_example_leave_dialog.title = text2("新样例尚未加入", "Example not yet added")
	custom_example_leave_dialog.dialog_autowrap = true
	custom_example_leave_dialog.dialog_text = text2("自己的样例栏中还有文字，尚未加入草稿；保存草稿不会保存它。返回编辑，或明确放弃文字后继续离开。", "Your example contains text that has not been added to the draft. Save draft does not save it. Return to editing, or explicitly discard the text before continuing to leave.")
	custom_example_leave_dialog.ok_button_text = text2("放弃文字再离开", "Discard text and continue leaving")
	custom_example_leave_dialog.cancel_button_text = text2("返回编辑", "Return to editing")
	custom_example_leave_dialog.canceled.connect(func() -> void: call_deferred("focus_custom_example_editor"))
	custom_example_leave_dialog.confirmed.connect(func() -> void:
		var entry := find_child("CustomExample",true,false) as LineEdit
		if entry != null: entry.clear()
		request_saved_draft_leave())
	add_child(custom_example_leave_dialog)
	initial_leave_dialog = ConfirmationDialog.new()
	initial_leave_dialog.name = "PendingInitialProtection"
	initial_leave_dialog.title = text2("起始文字尚未提交", "Unsubmitted initial context")
	initial_leave_dialog.dialog_autowrap = true
	initial_leave_dialog.dialog_text = text2("起始栏中有无法识别的符号，这段文字尚未保存。返回修改，或放弃这段文字并继续离开。", "Some symbols in Initial are not recognized, so this text has not been saved. Return to edit it, or discard it and continue leaving.")
	initial_leave_dialog.ok_button_text = text2("放弃文字再离开", "Discard text and continue leaving")
	initial_leave_dialog.cancel_button_text = text2("返回编辑", "Return to editing")
	initial_leave_dialog.canceled.connect(func() -> void: call_deferred("focus_initial_editor"))
	initial_leave_dialog.confirmed.connect(func() -> void:
		var input := find_child("Initial",true,false) as LineEdit
		if input != null: input.text = Catalog.symbols(session.data.draft.initial)
		refresh()
		request_saved_draft_leave())
	add_child(initial_leave_dialog)
	leave_dialog = ConfirmationDialog.new()
	leave_dialog.name = "LeaveProtection"
	leave_dialog.title = text2("草稿尚未保存","Unsaved draft")
	leave_dialog.ok_button_text = text2("保存草稿后离开","Save draft and leave")
	leave_dialog.cancel_button_text = text2("继续编辑","Keep editing")
	leave_dialog.add_button(text2("放弃草稿修改后离开","Discard edits and leave"),true,"discard")
	leave_dialog.confirmed.connect(func() -> void:
		if session.save() == OK: finish_leave()
		else: set_status(text2("保存失败，继续保留当前草稿：","Save failed; draft remains open: ")+session.error))
	leave_dialog.custom_action.connect(func(action: StringName) -> void:
		if action == &"discard": finish_leave())
	add_child(leave_dialog)

func request_leave(to_hub: bool) -> void:
	leaving_to_hub = to_hub
	if has_pending_sample_text(): sample_leave_dialog.popup_centered(Vector2i(560,250))
	else: request_saved_draft_leave()

func has_pending_sample_text() -> bool:
	if sample_edit_index < 0: return false
	var entry := find_child("SampleEditText",true,false) as LineEdit
	if entry == null: return false
	var parsed: Dictionary = Catalog.parse_symbols(entry.text)
	return not parsed.ok or parsed.symbols != sample_edit_source

func has_pending_custom_example_text() -> bool:
	var entry := find_child("CustomExample",true,false) as LineEdit
	return entry != null and not entry.text.strip_edges().is_empty()

func focus_custom_example_editor() -> void:
	var tabs := find_child("DraftTabs",true,false) as TabContainer
	if tabs != null: tabs.current_tab = 0
	await get_tree().process_frame
	var entry := find_child("CustomExample",true,false) as LineEdit
	if entry == null or not entry.is_visible_in_tree(): return
	var ancestor: Node = entry.get_parent()
	while ancestor != null:
		if ancestor is ScrollContainer: ancestor.ensure_control_visible(entry)
		ancestor = ancestor.get_parent()
	entry.grab_focus()

func request_saved_draft_leave() -> void:
	if has_pending_custom_example_text():
		custom_example_leave_dialog.popup_centered(Vector2i(560,250))
		return
	if not valid_initial_input():
		initial_leave_dialog.popup_centered(Vector2i(560,250))
		return
	if session.dirty:
		leave_dialog.dialog_text = text2("保存草稿后离开，或放弃未保存的草稿修改。已有作品不受影响。", "Save the draft before leaving, or discard unsaved draft edits. Earlier works are kept.")
		if can_keep_visible_work() and not visible_generation_saved():
			leave_dialog.dialog_text += "\n\n" + text2("当前输出尚未保存为作品。想留下它，请返回编辑，命名后保存。", "This output is not yet a saved work. To keep it, return to editing, name it and save it.")
		leave_dialog.popup_centered(Vector2i(560,230))
	else: finish_leave()

func focus_initial_editor() -> void:
	var tabs := find_child("DraftTabs",true,false) as TabContainer
	if tabs != null: tabs.current_tab = 2
	await get_tree().process_frame
	var input := find_child("Initial",true,false) as LineEdit
	if input == null or not input.is_visible_in_tree(): return
	var ancestor: Node = input.get_parent()
	while ancestor != null:
		if ancestor is ScrollContainer: ancestor.ensure_control_visible(input)
		ancestor = ancestor.get_parent()
	input.grab_focus()

func finish_leave() -> void:
	if leaving_to_hub:
		var navigation := get_node_or_null("/root/TaskNavigation")
		if navigation != null and navigation.return_to_tree(): return
		get_tree().change_scene_to_file("res://src/ui/prototype_hub.tscn")
	else: get_tree().quit()

func _build_writer_controls(parent: Node) -> void:
	var row := HBoxContainer.new()
	row.name = "WriterControls"
	parent.add_child(row)
	button(text2("重试保存权限","Retry writer"),"RetryWriter",row,func() -> void: retry_writer())
	button(text2("重载已存档","Reload saved"),"ReloadSaved",row,func() -> void: confirm_writer(true))
	var stopped: String = Session.Lease.stopped_owner(session.path)
	if not stopped.is_empty():
		button(text2("恢复已停止窗口的权限","Recover stopped writer"),"RecoverWriter",row,func() -> void: confirm_writer(false,stopped))
	if not recovery_choices.is_empty():
		button(text2("选择恢复副本","Choose recovery copy"),"RecoverProfile",row,func() -> void: recovery_dialog.popup_centered(Vector2i(620,280)))
	label(text2("只读探索可保留；重载需确认。","Read-only exploration is retained; reload requires confirmation."),row,12).size_flags_horizontal = Control.SIZE_EXPAND_FILL

func confirm_writer(reload_saved: bool, stopped: String = "") -> void:
	writer_dialog = ConfirmationDialog.new()
	writer_dialog.name = "WriterProtection"
	writer_dialog.title = text2("确认重载存档" if reload_saved else "确认恢复写入权限", "Confirm saved reload" if reload_saved else "Confirm writer recovery")
	writer_dialog.dialog_text = text2("重载会替换本窗口未保存的草稿、结果和对照；受保护作品从存档重新读取。", "Reload replaces this window's unsaved draft, results and comparisons. Protected works are reread from the saved profile.") if reload_saved else text2("仅恢复已经确认停止的窗口权限，保留当前探索；已变动的存档仍需另行确认重载。", "Recover only the exact owner confirmed stopped, retaining this exploration. A changed saved profile still needs a separate confirmed reload.")
	writer_dialog.ok_button_text = text2("确认重载" if reload_saved else "恢复权限", "Reload saved" if reload_saved else "Recover writer")
	writer_dialog.cancel_button_text = text2("保留当前探索", "Keep current exploration")
	writer_dialog.confirmed.connect(func() -> void: retry_writer(reload_saved,stopped))
	writer_dialog.canceled.connect(writer_dialog.queue_free)
	add_child(writer_dialog)
	writer_dialog.popup_centered(Vector2i(620,240))

func retry_writer(reload_saved: bool = false, stopped: String = "") -> void:
	var editor_state: Dictionary = _capture_editor_state()
	# Re-query the owner when explicit reload is confirmed: normal retry itself
	# never reclaims another window and never replaces this live draft.
	if reload_saved and stopped.is_empty(): stopped = Session.Lease.stopped_owner(session.path)
	var result: Dictionary = session.retry_writer(reload_saved) if stopped.is_empty() else session.recover_writer(stopped,reload_saved)
	writable = bool(result.get("writable",false))
	var reason: String = str(result.get("reason",""))
	if reason == "recovery":
		recovery_choices = result.get("choices",[]).duplicate(true)
		recovery_fingerprint = str(result.get("fingerprint",""))
		status_text = text2("写入权限已取得；事务未完成，请明确选择校验副本后再保存。", "Writer acquired; installation is interrupted. Choose a validated recovery copy before saving.")
	elif writable:
		recovery_choices.clear(); recovery_fingerprint = ""
		if reload_saved: _clear_replaced_exploration()
		status_text = text2("已重载存档；原探索已按确认替换。", "Saved profile reloaded; the previous exploration was replaced as confirmed.") if reload_saved else text2("已取得写入权限，当前草稿与探索结果保留。", "Writer acquired; this draft and exploration results are retained.")
	else:
		var messages: Dictionary = {
			"busy":text2("另一窗口仍持有权限，或无法确认已停止。请关闭该窗口后重试；当前探索保留。", "Another window owns this profile, or its stopped state cannot be confirmed. Close that window and retry; this exploration is retained."),
			"changed":text2("存档已改变；当前探索保留。若要采用新存档，请点「重载已存档」并确认。", "The saved profile changed; this exploration is retained. Choose Reload saved and confirm to adopt it."),
			"unreadable":text2("存档版本或内容无法安全写入；原字节保留。若有校验副本，请选择恢复副本。", "The saved version or contents cannot be safely written; original bytes remain. Choose a validated recovery copy if available.")}
		status_text = str(messages.get(reason,reason))
	build()
	if not reload_saved or not writable: _restore_editor_state(editor_state)

func _capture_editor_state() -> Dictionary:
	var saved: Dictionary = {"inputs":{},"tabs":{},"work":works.get_selected_items(),"page":signal_view.page}
	for handle: String in ["WorkName","CustomExample","Initial","SampleEditText","CreationIntent"]:
		var input := find_child(handle,true,false) as LineEdit
		if input != null: saved.inputs[handle] = input.text
	if saved.inputs.has("SampleEditText"): sample_edit_text = str(saved.inputs.SampleEditText)
	if saved.inputs.has("CreationIntent"): creation_intent = str(saved.inputs.CreationIntent)
	for handle: String in ["DraftTabs","EvidenceTabs"]:
		var tabs := find_child(handle,true,false) as TabContainer
		if tabs != null: saved.tabs[handle] = tabs.current_tab
	var focus: Control = get_viewport().gui_get_focus_owner()
	if focus != null: saved.focus = str(focus.name)
	return saved

func rebuild_editor_preserving_inputs() -> void:
	var editor_state: Dictionary = _capture_editor_state()
	build()
	_restore_editor_state(editor_state)

func restore_draft_history(redo: bool) -> void:
	if not writable: return
	var editor_state: Dictionary = _capture_editor_state()
	var invalid_initial: bool = not valid_initial_input()
	var result: Dictionary = session.redo_draft() if redo else session.undo_draft()
	if not result.get("ok",false):
		set_status(text2("无法恢复草稿：","Draft cannot be restored: ")+str(result.get("error","")))
		refresh()
		return
	if not invalid_initial: editor_state.inputs.erase("Initial")
	_clear_active_draft_presentation()
	build()
	_restore_editor_state(editor_state)
	set_status(text2("已重做草稿；旧作品和实测保留，请重新运行。" if redo else "已撤销草稿；旧作品和实测保留，请重新运行。", "Draft redone; saved works and measurements remain. Run again." if redo else "Draft undone; saved works and measurements remain. Run again.")+(text2(" 起始栏仍有未提交文本。", " Initial still contains unsubmitted text.") if invalid_initial else ""))

func _clear_active_draft_presentation() -> void:
	connection_records.clear()
	suppress_snapshot_fallback = true
	latest.clear(); kept_work.clear(); comparison.clear()
	pinned_creation.clear(); compared_creation.clear(); creation_report.clear()
	prediction_recipe.clear(); observation_anchor.clear()
	inspected_context.clear(); inspected_counts.clear()
	focused_cell = -1; focused_source = ""; focused_lane = 2; event_page = 0

func _restore_editor_state(saved: Dictionary) -> void:
	for handle: String in saved.get("inputs",{}):
		var input := find_child(handle,true,false) as LineEdit
		if input != null: input.text = str(saved.inputs[handle])
	for handle: String in saved.get("tabs",{}):
		var tabs := find_child(handle,true,false) as TabContainer
		if tabs != null: tabs.current_tab = clampi(int(saved.tabs[handle]),0,tabs.get_tab_count()-1)
	for index: int in saved.get("work",[]):
		if index < works.item_count: works.select(index)
	signal_view.page = int(saved.get("page",0)); signal_view.turn_page(0)
	refresh()
	var handle: String = str(saved.get("focus",""))
	if not handle.is_empty():
		var focus := find_child(handle,true,false) as Control
		if handle in ["UndoDraft","RedoDraft"] and focus is BaseButton and focus.is_visible_in_tree() and focus.disabled:
			focus = find_child("RedoDraft" if handle == "UndoDraft" else "UndoDraft",true,false) as Control
		if focus != null and focus.is_visible_in_tree() and focus.focus_mode != Control.FOCUS_NONE and not (focus is BaseButton and focus.disabled): focus.grab_focus()

func _clear_replaced_exploration() -> void:
	connection_records.clear()
	sample_edit_index = -1; sample_edit_source.clear(); sample_edit_selection.clear(); sample_edit_text = ""; creation_intent = ""
	commission = -1; commission_model = ""; commission_receipts.clear()
	suppress_snapshot_fallback = false
	latest.clear(); records.clear(); comparison.clear()
	kept_work.clear()
	pinned_creation.clear(); compared_creation.clear(); creation_report.clear()
	transport_comparisons.clear(); selected_cost_comparison = -1
	prediction_recipe.clear(); observation_anchor.clear()
	focused_cell = -1; focused_source = ""; focused_lane = 2
	event_page = 0; task = clampi(int(session.data.task),0,8)
	var navigation := get_node_or_null("/root/TaskNavigation")
	if navigation != null: navigation.remember_candidate_visit("creation",task)
	_playtest_start()

func _build_recovery_dialog() -> void:
	if recovery_choices.is_empty(): return
	recovery_dialog = ConfirmationDialog.new()
	recovery_dialog.name = "RecoveryProtection"
	recovery_dialog.title = text2("确认恢复候选档","Confirm candidate recovery")
	recovery_dialog.ok_button_text = text2("恢复所选副本","Restore selected copy")
	recovery_dialog.cancel_button_text = text2("继续只读","Remain read-only")
	var column := VBoxContainer.new()
	recovery_dialog.add_child(column)
	label(text2("仅恢复下列已经校验的副本。原文件字节继续保全；当前临时草稿将被所选副本替换，不会自动回退未知版本。","Restore only a validated copy below. Original bytes stay preserved; the selected copy replaces this temporary draft. Unknown versions never fall back automatically."),column,14)
	var choice := OptionButton.new()
	choice.name = "RecoveryChoice"
	for candidate: Dictionary in recovery_choices:
		choice.add_item(str(candidate.path).get_file()+" · "+Catalog.title(int(candidate.get("task",0)),english)+" · "+str(candidate.digest).substr(0,12))
		choice.set_item_metadata(choice.item_count-1,str(candidate.path))
	column.add_child(choice)
	recovery_dialog.confirmed.connect(func() -> void:
		var result: Error = session.recover(str(choice.get_item_metadata(choice.selected)),recovery_fingerprint)
		if result != OK:
			set_status(text2("恢复未完成，原始字节继续保留：","Recovery failed; original bytes remain preserved: ")+str(result))
			return
		writable = session.lease != null and session.lease.owns(session.path)
		recovery_choices = []
		recovery_fingerprint = ""
		_clear_replaced_exploration()
		set_status(text2("已明确恢复所选副本；原文件已保全。","The selected copy was explicitly restored; original bytes remain preserved."))
		build())
	add_child(recovery_dialog)

func _build_cost_comparison(tabs: TabContainer) -> void:
	cost_comparison_page = tab(tabs,text2("成本账本","Cost ledger"))
	cost_comparison_page.name = "CostLedgerPage"
	var content: VBoxContainer = scroll_column(cost_comparison_page)
	var controls := HBoxContainer.new()
	content.add_child(controls)
	cost_comparison_choice = OptionButton.new()
	cost_comparison_choice.name = "CostComparisonHistory"
	cost_comparison_choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	controls.add_child(cost_comparison_choice)
	cost_comparison_choice.item_selected.connect(func(index: int) -> void:
		selected_cost_comparison = index
		refresh_cost_comparison())
	button(text2("运行对照","Run comparison"),"RunCostComparison",controls,compare_transport)
	cost_comparison_status = label("",content,12)
	cost_comparison_status.name = "CostComparisonStatus"
	cost_comparison_view = CostLedgerView.new()
	cost_comparison_view.name = "CostComparisonBars"
	content.add_child(cost_comparison_view)
	cost_comparison_details = label("",content,12)
	cost_comparison_details.name = "CostComparisonDetails"

func compare_transport() -> void:
	# This synchronous action runs both codecs before any editor input can change
	# source, frozen model or machine; results carry copies of those conditions.
	var source: Array = Catalog.source(source_kind)
	var model: Dictionary = session.data.model.duplicate(true)
	var machine: Dictionary = session.data.draft.machine.duplicate(true)
	var preparation: Dictionary = session.data.training.get("cost",{}).duplicate(true)
	var raw: Dictionary = session.transport(source,"raw")
	var predictive: Dictionary = session.transport(source,"predictive")
	var measured: Dictionary = CostLedger.capture(source,model,machine,preparation,raw,predictive,session.data.training.get("machine",{}))
	transport_comparisons.append(measured)
	if transport_comparisons.size()>6: transport_comparisons.pop_front()
	selected_cost_comparison = transport_comparisons.size()-1
	if predictive.get("ok",false):
		latest = predictive.duplicate(true)
		latest.kind = "transport"
		latest.source = source.duplicate()
		latest.codec = "predictive"
		session.complete(Catalog.IDS[task] if task < 3 else "C2_cost")
	elif raw.get("ok",false):
		latest = raw.duplicate(true)
		latest.kind = "transport"
		latest.source = source.duplicate()
		latest.codec = "raw"
	else: latest = {}
	event_page = 0
	set_status(text2("同原文、同模型、同机器的两次真实传输已记录；失败项不会画成零成本。", "Two real transports under the same source, model and machine are recorded; failed runs are not shown as free."))
	refresh()
	refresh_tracks()
	var tabs := find_child("EvidenceTabs",true,false) as TabContainer
	if tabs != null: tabs.current_tab = cost_comparison_page.get_index()
	set_evidence_expanded(true)

func refresh_cost_comparison() -> void:
	if not is_instance_valid(cost_comparison_choice): return
	cost_comparison_choice.clear()
	if transport_comparisons.is_empty():
		cost_comparison_choice.text = text2("尚无对照记录", "No comparisons yet")
	for index: int in transport_comparisons.size():
		var measured: Dictionary = transport_comparisons[index]
		cost_comparison_choice.add_item("#%d · N=%d · CPU %d / bus %d / req %d"%[index+1,measured.source_length,measured.machine.cpu_ops_per_cycle,measured.machine.bytes_per_cycle,measured.machine.request_cycles])
	selected_cost_comparison = clampi(selected_cost_comparison,-1,transport_comparisons.size()-1)
	var snapshot: Dictionary = {}
	if selected_cost_comparison >= 0:
		cost_comparison_choice.select(selected_cost_comparison)
		snapshot = transport_comparisons[selected_cost_comparison]
	cost_comparison_choice.disabled = snapshot.is_empty()
	cost_comparison_status.text = text2("两种codec锁定同原文、同模型和同机器。最多保留本次会话最近6组；学习费用单列。", "Both codecs use one source, model and machine. The latest 6 pairs stay in this session; learning is separate.")
	if not snapshot.is_empty():
		cost_comparison_status.text += "\n"+ (text2("与当前条件一致。", "Matches current conditions.") if CostLedger.matches(snapshot,Catalog.source(source_kind),session.data.model,session.data.draft.machine) else text2("条件已改变：这里保留上次实测，运行对照才会增加新结果。", "Conditions changed: this remains the recorded result. Run comparison to add new evidence."))
	cost_comparison_view.show_snapshot(snapshot,english)
	cost_comparison_details.text = CostLedger.describe(snapshot,english)
	for receipt: Dictionary in commission_receipts:
		cost_comparison_details.text += "\n"+text2("配送订单 %d · %s · 模型 %s · %d / %d 周期 · 按期 %s", "Delivery order %d · %s · model %s · %d / %d cycles · on time %s")%[receipt.order+1,receipt.codec,str(receipt.model_id).substr(0,8),receipt.result.cycles,receipt.result.budget,str(receipt.result.ok)]

func set_evidence_expanded(expanded: bool) -> void:
	evidence_expanded = expanded
	refresh_tools()
	if not is_instance_valid(signal_area) or not is_instance_valid(evidence_toggle): return
	if expanded:
		playing = false
		play_button.text = text2("播放","Play")
	if is_instance_valid(connection_fragment):
		var toggle: Button = connection_fragment.toggle_button
		var return_from_review: bool = not expanded and connection_fragment.body.visible and evidence_toggle.has_focus()
		if not expanded: connection_fragment.collapse()
		var target: Node = provenance.get_parent() if expanded else play_button.get_parent()
		if toggle.get_parent()!=target:
			var restore_focus: bool = toggle.has_focus() or return_from_review
			if not expanded: signal_area.show()
			toggle.reparent(target)
			if restore_focus: toggle.grab_focus()
	signal_area.visible = not expanded
	evidence_toggle.visible = expanded
	evidence_toggle.text = text2("回到光纹","Back to signal") if expanded else text2("展开证据","Expand evidence")
	evidence_toggle.tooltip_text = text2("只改变阅读区域；保留已选格、页码、草稿和实测。", "Reading space only; selected cell, page, draft and measurements stay intact.")

func _build_creation_comparison(parent: Node) -> void:
	label(text2("你想让这段怎样继续？（可选，仅本次会话）", "How do you want it to continue? (optional, this session only)"),parent,12)
	var intent := LineEdit.new()
	intent.name = "CreationIntent"
	intent.placeholder_text = text2("例如：让 A 之后更常出现 C", "For example: more C after A")
	intent.text = creation_intent
	intent.max_length = 160
	intent.text_changed.connect(func(value: String) -> void:
		creation_intent = value
		_refresh_creation_comparison())
	parent.add_child(intent)
	label(text2("目标不控制模型或通关；用真实计数与输出核对。", "Goals do not control the model or completion; check actual counts and output."),parent,12)
	label(text2("受控对照 · 先生成，再钉住 A", "Controlled comparison · generate, then pin A"),parent,14)
	var pin_note: Label = label(text2("钉住 A，固定机器、种子、起始与长度；只改一项后生成 B。", "Pin A; fix machine, seed, initial and length. Change one factor for B."),parent,12)
	pin_note.tooltip_text = text2("钉住后锁定种子、起始片段和长度，并保持机器。只改一项：增删／替换一段样例、记忆或采样；样例／记忆改后重新学习，再生成 B。A 保持不变；确认保留 A/B 时保存有效设计观察。", "Pinning locks seed, initial passage and length; keep the machine fixed. Change one factor: one added/removed/replaced example, history or sampling. Learn again after examples/history edits, then generate B. A stays fixed; keeping A/B saves its valid design observation.")
	label(text2("可选配方：ABAD · 记忆2 · 起始AB · 种子17 · 长度64；仅换ACAD后学习并生成B。", "Optional recipe: ABAD, history2, initial AB, seed17, length64. Replace only with ACAD, learn and generate B."),parent,12)
	var actions := HFlowContainer.new()
	parent.add_child(actions)
	button(text2("钉住当前输出为 A", "Pin current output as A"),"PinCreationA",actions,pin_creation_a)
	button(text2("结束对照", "End comparison"),"ClearCreationComparison",actions,clear_creation_comparison)
	creation_caption = label("",parent,12)
	creation_caption.name = "CreationComparisonCaption"
	var decisions := HFlowContainer.new()
	parent.add_child(decisions)
	button(text2("定位首次分歧", "First difference"),"CreationFirstDifference",decisions,show_creation_difference)
	button(text2("查看 A/B 规则", "Inspect A/B rules"),"ShowCreationComparison",decisions,show_creation_comparison)
	button(text2("保留 A…", "Keep A…"),"KeepCreationA",decisions,func() -> void: choose_creation_result(false))
	button(text2("保留 B…", "Keep B…"),"KeepCreationB",decisions,func() -> void: choose_creation_result(true))
	button(text2("继续改", "Keep editing"),"EditCreationB",decisions,func() -> void:
		var tabs := find_child("DraftTabs",true,false) as TabContainer
		if tabs != null: tabs.current_tab = 0
		set_status(text2("A 仍保持原样。修改一段样例后重新学习，再生成 B。", "A stays fixed. Change one example, learn again, then generate B.")))

func _refresh_creation_comparison() -> void:
	var pinned: bool = not pinned_creation.is_empty()
	var recent: bool = _can_choose_recent_generation()
	if is_instance_valid(creation_caption):
		creation_caption.text = CreationComparison.caption(creation_report,english) if pinned else text2("还没有钉住 A。", "No A pinned yet.")
		if recent: creation_caption.text = text2("选择保留最近两次生成中的任一份。", "Choose either of the last two generated works.")
		if not creation_intent.strip_edges().is_empty(): creation_caption.text += "\n"+text2("你的目标（未判定）：", "Your goal (not judged): ")+creation_intent
		if pinned and not compared_creation.is_empty():
			var visible: String = "A" if latest.get("recipe",{}) == pinned_creation.recipe and latest.get("output",[]) == pinned_creation.output else "B" if latest.get("recipe",{}) == compared_creation.recipe and latest.get("output",[]) == compared_creation.output else text2("其他视图","another view")
			creation_caption.text += "\n"+text2("当前显示：", "Currently showing: ")+visible
	for id: String in ["Initial","Seed","Length"]:
		var control := find_child(id,true,false)
		if control is LineEdit: control.editable = not pinned
		elif control is SpinBox: control.editable = not pinned
	var available: Dictionary = {"PinCreationA":can_keep_visible_work() and not pinned,"PinCreationAQuick":can_keep_visible_work() and not pinned,"ClearCreationComparison":pinned,"KeepCreationA":recent or (pinned and writable),"KeepCreationB":recent or (not compared_creation.is_empty() and writable),"CreationFirstDifference":int(creation_report.get("first_difference",-1)) >= 0,"ShowCreationComparison":not compared_creation.is_empty(),"EditCreationB":pinned}
	for id: String in available:
		var action := find_child(id,true,false) as Button
		if action != null: action.disabled = not available[id]
	var keep_a := find_child("KeepCreationA",true,false) as Button
	var keep_b := find_child("KeepCreationB",true,false) as Button
	if keep_a != null:
		keep_a.text = text2("保留较早一份…", "Keep earlier…") if recent else text2("保留 A…", "Keep A…")
	if keep_b != null:
		keep_b.text = text2("保留较晚一份…", "Keep later…") if recent else text2("保留 B…", "Keep B…")

func _can_choose_recent_generation() -> bool:
	if task < 6 or not pinned_creation.is_empty() or comparison.size() != 2 or not can_keep_visible_work():
		return false
	var earlier: Dictionary = comparison[0]
	var later: Dictionary = comparison[1]
	return earlier.recipe != later.recipe and earlier.recipe.model == later.recipe.model \
		and later.recipe.model == session.data.model and earlier.parent_work == later.parent_work \
		and later.parent_work == session.data.parent_work and session.generated in comparison

func pin_creation_a() -> void:
	if not pinned_creation.is_empty():
		set_status(text2("A 已钉住。若要换一个 A，请先结束本次对照。", "A is already pinned. End this comparison before choosing a new A."))
		return
	if not can_keep_visible_work():
		set_status(text2("先生成当前配方，再钉住实际输出。", "Generate the current recipe before pinning its actual output."))
		return
	pinned_creation = session.generated.duplicate(true)
	compared_creation.clear()
	creation_report.clear()
	set_status(text2("A 已钉住。种子、起始片段和长度已锁定；只改一段样例，再学习并生成 B。", "A is pinned. Seed, initial passage and length are locked; change one example, learn and generate B."))
	refresh()
	refresh_tracks()

func clear_creation_comparison() -> void:
	pinned_creation.clear()
	compared_creation.clear()
	creation_report.clear()
	set_status(text2("临时对照已结束；当前草稿和已保存作品保留。", "Temporary comparison ended; the current draft and saved works remain."))
	refresh()
	refresh_tracks()

func show_creation_difference() -> void:
	var index: int = int(creation_report.get("first_difference",-1))
	if index < 0 or compared_creation.is_empty(): return
	set_evidence_expanded(false)
	latest = compared_creation.duplicate(true)
	latest.kind = "generation"
	playing = false
	if task < 6: change_task(7)
	refresh()
	refresh_tracks()
	signal_view.cursor = index
	signal_view.selected = index
	signal_view.follow_cursor()
	inspect_cell(index)
	creation_comparison_view.show_first_difference = true
	creation_comparison_view.refresh_view()
	causal_tabs.current_tab = creation_comparison_view.get_index()
	set_evidence_expanded(true)
	play_button.text = text2("播放","Play")
	set_status(text2("已定位 A 与 B 首次分歧：第 ", "Located first A/B difference: cell ")+str(index+1)+text2(" 格。差异不是正确或优劣判断。", ". Difference is not a correctness or quality judgment."))

func show_creation_comparison() -> void:
	if compared_creation.is_empty(): return
	causal_tabs.current_tab = creation_comparison_view.get_index()
	set_evidence_expanded(true)

func choose_creation_result(use_b: bool) -> void:
	var chosen: Dictionary = compared_creation if use_b else pinned_creation
	var recent: bool = _can_choose_recent_generation()
	if recent:
		chosen = comparison[1 if use_b else 0]
	if chosen.is_empty() or not writable: return
	if not recent:
		# Controlled A/B comparisons resume the chosen model and its preparation.
		var recipe: Dictionary = chosen.recipe
		session.data.model = recipe.model.duplicate(true)
		session.data.draft = {"machine":recipe.machine.duplicate(true),"examples":recipe.model.examples.duplicate(true),"order":int(recipe.model.order),"initial":recipe.initial.duplicate(),"length":int(recipe.length),"seed":int(recipe.seed),"sampler":recipe.sampler}
		session.data.training = chosen.training.duplicate(true)
		session.data.parent_work = chosen.parent_work
		session.data.mode = "generate"
		session.mark_dirty()
	# For a recent run only the transient save_work input changes. Save Draft
	# retains the editable controls and any examples waiting to be learned.
	session.generated = chosen.duplicate(true)
	latest = chosen.duplicate(true)
	latest.kind = "generation"
	if not recent: _remember_connection("generation")
	change_task(8,recent)
	if recent:
		set_status(text2("已选中这次生成。确认名称后，点击「保存这份作品」。", "Run selected. Confirm its name, then click Keep this work."))
		name_input.grab_focus()
		return
	keep_work()

func focus_work() -> void:
	if is_instance_valid(work_focus): return
	if not _has_work_selection(): return
	var result: Dictionary = session.play_work(selected_work())
	if not result.get("ok",false):
		set_status(text2("先在作品列表选中一件已保存作品。", "Select a saved work first."))
		return
	show_saved_work(result.work)

func view_kept_work() -> void:
	if kept_work.is_empty(): return
	show_saved_work(kept_work)

func continue_creation() -> void:
	if not writable or kept_work.is_empty(): return
	var index: int = -1
	for i: int in session.data.works.size():
		if session.data.works[i].id == kept_work.get("id",""): index = i; break
	var editor_state: Dictionary = _capture_editor_state()
	var invalid_initial: bool = not valid_initial_input()
	var result: Dictionary = session.fork_work(index)
	if not result.get("ok",false):
		set_status(text2("无法继续修改作品：", "Cannot continue this work: ")+failure_text(result))
		return
	_clear_active_draft_presentation()
	build()
	if not invalid_initial: editor_state.inputs.erase("Initial")
	_restore_editor_state(editor_state)
	set_status(text2("从已保存作品建立可撤销的新草稿；旧作品原样保留。", "An undoable draft starts from the saved work; the protected work stays intact."))

func show_saved_work(work: Dictionary) -> void:
	if is_instance_valid(work_focus): return
	work_focus_return = get_viewport().gui_get_focus_owner()
	work_focus = WorkFocus.new()
	work_focus.name = "SavedWorkFocus"
	work_focus.theme = theme
	var evidence: Dictionary = {}
	var protected_index: int = -1
	for i: int in session.data.works.size():
		if session.data.works[i].id == work.id: protected_index = i; break
	if protected_index >= 0:
		var replay: Dictionary = session.replay_work(protected_index)
		if replay.get("ok",false) and replay.get("matches",false):
			evidence = replay.duplicate(true)
			evidence.recipe = work.recipe.duplicate(true)
	work_focus.reduced_motion = bool(ProjectSettings.get_setting("game/reduced_motion",false))
	work_focus.configure(work,english,evidence)
	work_focus.request_feedback.connect(func() -> void:
		var exhibit: WeakRef = weakref(work_focus)
		work_focus.playing = false; work_focus.sync_presentation(); work_focus.hide()
		get_node("/root/PlaytestMoments").open_for_task("creation",String(_playtest_id()))
		get_node("/root/PlaytestMoments").closed.connect(func() -> void:
			var retained: Window = exhibit.get_ref()
			if retained != null and retained.is_inside_tree():
				retained.popup(); (retained.get("close_button") as Button).grab_focus(),CONNECT_ONE_SHOT))
	work_focus.request_fork.connect(func() -> void:
		work_focus.dismiss()
		kept_work = work.duplicate(true)
		continue_creation())
	work_focus.request_evidence.connect(func(index: int) -> void:
		if evidence.is_empty(): return
		work_focus.dismiss()
		latest = evidence.duplicate(true)
		latest.kind = "replay"
		latest.work = work.duplicate(true)
		playing = false
		event_page = 0
		play_button.text = text2("播放", "Play")
		set_evidence_expanded(false)
		refresh()
		refresh_tracks()
		signal_view.cursor = index
		signal_view.selected = index
		signal_view.follow_cursor()
		inspect_cell(index))
	work_focus.dismissed.connect(func() -> void:
		if is_instance_valid(work_focus_return): work_focus_return.grab_focus())
	add_child(work_focus)
	work_focus.fork_button.disabled = not writable or evidence.is_empty()
	work_focus.popup_centered_clamped(Vector2i(1080,620),0.92)


# Observes the existing task/result authority; never grants domain progress.
func _playtest_id() -> StringName:
	return StringName(get_node("/root/TaskNavigation").candidate_key("creation",task).get_slice("/",1))

func _playtest_start() -> void:
	get_node("/root/PlaytestData").level_started(&"creation",_playtest_id())

func _playtest_exit() -> void:
	if get_node("/root/PlaytestData").current_task_context.get("chapter_id","") == "creation":
		get_node("/root/PlaytestData").level_exited(&"creation",_playtest_id(),&"departure")

func _playtest_run(result: Dictionary) -> void:
	preload("res://src/ui/ui_cue.gd").play(self, &"connect" if result.get("ok",false) else &"fail")
	_refresh_journey_context()
	if is_instance_valid(journey_context): journey_context.measurement_recorded()
	var details: Dictionary = {"result_class":"executed" if result.get("ok",false) else "failed_unspecified"}
	if result.get("cost") is Dictionary and result.cost.has("total_cycles"):
		details["total_cycles"] = result.cost.total_cycles
	get_node("/root/PlaytestData").record_official_run(&"creation",_playtest_id(),bool(result.get("ok",false)),details)

func _playtest_completion() -> void:
	if session.data.supports.has(String(_playtest_id())):
		preload("res://src/ui/ui_cue.gd").met(self, cue_completed.has(String(_playtest_id())))
		cue_completed = session.data.supports.duplicate(true)
		get_node("/root/PlaytestData").level_completed(&"creation",_playtest_id())
	_refresh_journey_context()

func _refresh_journey_context() -> void:
	if not is_instance_valid(journey_context) or session == null: return
	journey_context.set_task(&"creation", StringName(Catalog.IDS[task]), english, session.data.supports.has(Catalog.IDS[task]))
	journey_context.action_label.hide()
	journey_context.visible = commission < 0

func _connection_prediction() -> Dictionary:
	var observed: Dictionary = session.prediction
	if observed.is_empty(): return {}
	var pending: Dictionary = {}
	if observed.get("pending",{}).has("symbol"):
		pending["symbol"] = int(observed.pending.symbol)
	return {"prefix":observed.get("prefix",[]).duplicate(true),"rows":observed.get("rows",[]).duplicate(true),
		"pending":pending,"kind":str(observed.get("kind","")),"seen":bool(observed.get("seen",false)),
		"finished":bool(observed.get("finished",false)),"model_id":str(observed.get("model_id","")),
		"evidence":session.prediction_evidence().duplicate(true)}

func _remember_connection(kind: String) -> void:
	var record: Dictionary = {}
	if kind == "prediction":
		record = _connection_prediction()
		if record.is_empty(): return
		record["machine"] = record.evidence.get("recipe",{}).get("machine",{}).duplicate(true)
	elif kind == "transport":
		record = {"model_id":str(latest.get("model_id","")),"machine":session.last_transport.get("machine",{}).duplicate(true),
			"input":latest.get("source",[]).duplicate(true),"output":latest.get("output",[]).duplicate(true),
			"lossless":bool(latest.get("lossless",false)),"codec":str(latest.get("codec","")),"cost":latest.get("cost",{}).duplicate(true)}
	elif kind == "generation":
		record = {"model_id":str(latest.get("recipe",{}).get("model_id","")),"recipe":latest.get("recipe",{}).duplicate(true),
			"machine":latest.get("recipe",{}).get("machine",{}).duplicate(true),"output":latest.get("output",[]).duplicate(true),
			"cost":latest.get("cost",{}).duplicate(true)}
	else: return
	# A later reveal still belongs to the original frozen round, not edited controls.
	record["draft"] = connection_records.prediction.draft.duplicate(true) if kind=="prediction" and connection_records.has("prediction") else session.data.draft.duplicate(true)
	record["trace_signature"] = JSON.stringify(latest,"",true).sha256_text()
	connection_records[kind] = record.duplicate(true)

func _refresh_connection_fragment() -> void:
	if not is_instance_valid(connection_fragment): return
	var records_for_view: Dictionary = connection_records.duplicate(true)
	# Old snapshots prove only their own output and recipe, never a C/P run.
	if latest.get("kind","") in ["snapshot","replay"] and latest.get("work") is Dictionary:
		records_for_view["work"] = latest.work.duplicate(true)
	var locatable: Dictionary = {}
	for kind: String in ["transport","prediction","generation"]:
		var record: Dictionary = records_for_view.get(kind,{})
		locatable[kind] = not record.is_empty() and latest.get("kind","") == kind and record.get("trace_signature","") == JSON.stringify(latest,"",true).sha256_text()
		if kind == "prediction" and locatable[kind]:
			var observed: Dictionary = _connection_prediction()
			for key: String in ["prefix","rows","pending","kind","seen","finished","model_id","evidence"]:
				if record.get(key) != observed.get(key): locatable[kind] = false
	connection_fragment.reduced_motion = bool(ProjectSettings.get_setting("game/reduced_motion",false))
	connection_fragment.configure(records_for_view,session.data.draft,locatable,english)

func _locate_connection_evidence(kind: String) -> void:
	_refresh_connection_fragment()
	if connection_fragment.feedback_active() or not connection_fragment.locatable.get(kind,false): return
	set_evidence_expanded(true)
	causal_tabs.current_tab = 0
	var ancestor: Node = costs.get_parent()
	while ancestor != null:
		if ancestor is ScrollContainer:
			ancestor.ensure_control_visible(costs)
			break
		ancestor = ancestor.get_parent()
	causal_tabs.get_tab_bar().grab_focus()

func _locate_connection_work(id: String) -> void:
	if connection_fragment.feedback_active(): return
	for index: int in session.data.works.size():
		if session.data.works[index].id != id: continue
		set_evidence_expanded(true)
		causal_tabs.current_tab = 3
		works.select(index)
		_refresh_work_actions()
		works.ensure_current_is_visible()
		works.grab_focus()
		return


# Where this unit sits in the late arc: compression → content prediction → creation.
func _build_arc_stepper(parent: Node) -> void:
	arc_steps.clear()
	var stepper := HBoxContainer.new(); stepper.name = "ArcStepper"
	stepper.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stepper.alignment = BoxContainer.ALIGNMENT_CENTER
	stepper.add_theme_constant_override("separation",2)
	stepper.clip_contents = true
	parent.add_child(stepper)
	var groups: Array = [[text2("压缩","Compress"),0],[text2("内容预测","Predict"),3],[text2("创造","Create"),6]]
	for group: Array in groups:
		# The header title already names the chapter; chip tooltips name each unit.
		for offset: int in 3:
			var index: int = int(group[1]) + offset
			var chip := Button.new(); chip.name = "ArcStep"+str(index)
			arc_steps.append(chip)
			chip.tooltip_text = Catalog.title(index,english)
			chip.custom_minimum_size = Vector2(40,28)
			chip.add_theme_font_size_override("font_size",12)
			chip.tooltip_text = str(group[0]) + " · " + Catalog.title(index,english)
			chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			chip.toggle_mode = true
			chip.set_pressed_no_signal(index == task)
			chip.focus_mode = Control.FOCUS_NONE
			var target: int = index
			chip.pressed.connect(func() -> void: change_task(target))
			stepper.add_child(chip)
		if int(group[1]) < 6:
			var arrow := Label.new(); arrow.text = "→"
			arrow.add_theme_color_override("font_color",Color("4fa7b5"))
			stepper.add_child(arrow)

func refresh_tools() -> void:
	var tabs := find_child("EvidenceTabs",true,false) as TabContainer
	if tabs != null: tabs.tabs_visible = more_tools or evidence_expanded or not latest.is_empty()
	for handle: String in ["CompareTransport","TrainingPassage","Memorize"]:
		var action := find_child(handle,true,false) as Control
		if action != null: action.visible = more_tools
