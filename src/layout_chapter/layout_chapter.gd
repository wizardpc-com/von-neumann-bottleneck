extends Control
const C = preload("res://src/layout_chapter/layout_catalog.gd")
const R = preload("res://src/layout_chapter/layout_recipe.gd")
const S = preload("res://src/layout_chapter/layout_simulator.gd")
const Instrument = preload("res://src/ui/floating_instrument_panel.gd")
const Memory = preload("res://src/layout_chapter/layout_memory_view.gd")
const Chip = preload("res://src/layout_chapter/layout_field_chip.gd")
const Scoreboard = preload("res://src/layout_chapter/layout_scoreboard.gd")
const ScoreWindow = preload("res://src/layout_chapter/layout_scoreboard_window.gd")
const ChallengeCode = preload("res://src/layout_chapter/layout_challenge_code.gd")
var level: String = ""
var design: Dictionary = {}
var workspace: Control
var panels: Dictionary = {}
var tools_box: VBoxContainer
var title: Label
var status: Label
var source_view: Control
var copy_view: Control
var results: VBoxContainer
var runs: Array[LayoutRun] = []
var comparable_runs: Dictionary[String, LayoutRun] = {}
var trace_indices: Array[int] = []
var trace_filter: int = 1
var trace_filter_choice: OptionButton
var trace_list: ItemList
var case_index: int = 0
var undo_stack: Array[Dictionary] = []
var redo_stack: Array[Dictionary] = []
var names: OptionButton
var scheme_name: LineEdit
var hint_tier: int = 0
var hint_layer: Control
var confirmation: ConfirmationDialog
var completion: LevelCompletionOverlay
var journey_context
var stale: bool = true
var building: bool = false
var core_review_button: Button
var score_window: Window
var score_button: Button
var personal_challenge: Dictionary = {}
var challenge_mode: StringName = &""
var challenge_entry: Dictionary = {}
var challenge_state: String = "none"
var challenge_storage_message: String = ""
var inspecting_evidence: bool = false
var return_to_editing: Button
var result_context: Label

func _ready() -> void:
	add_to_group("workspace_owners")
	var skin := Theme.new()
	skin.default_font_size = 18
	preload("res://src/ui/instrument_theme.gd").apply_to(skin)
	theme = skin
	var background := preload("res://src/ui/technical_backdrop.gd").new()
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left","right","top","bottom"]: margin.add_theme_constant_override("margin_"+side,14)
	add_child(margin)
	var root := VBoxContainer.new()
	margin.add_child(root)
	var header := HBoxContainer.new()
	root.add_child(header)
	title = _label(_l("第四章 · 各就其位","Chapter 4 · A Place for Everything"))
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Chapter and task on one line, like every other workbench header.
	var title_box := HBoxContainer.new(); title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.add_theme_constant_override("separation", 12)
	header.add_child(title_box)
	var chapter_label := _label(_l("第四章 · 各就其位","Chapter 4 · A Place for Everything"))
	preload("res://src/ui/workbench_chrome.gd").title(chapter_label)
	title_box.add_child(chapter_label)
	title_box.add_child(title)
	preload("res://src/ui/workbench_chrome.gd").subtitle(title)
	# Same weight as the task name beside the chapter in Chapters 1 and 2.
	title.add_theme_font_size_override("font_size", 16)
	title.add_theme_color_override("font_color", Color("e2ebef"))
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_button(header,_l("旅程地图","Journey map"),_leave)
	_button(header,_l("实验室","Laboratory"),_leave_to_lab)
	core_review_button = _button(header,_l("回看路径成果","Review this path"),_open_core_review)
	core_review_button.name = "LayoutCoreReview"
	core_review_button.hide()
	header.add_child(PlaytestMoments.make_workbench_button())
	header.add_child(WindowMode.settings_button())
	preload("res://src/ui/workbench_chrome.gd").frame(header)
	var dock := HFlowContainer.new()
	root.add_child(dock)
	for entry: Array in [["tools","布局工具","Layout tools"],["mission","任务","Mission"],["memory","内存","Memory"],["trace","运行记录","Trace"],["manual","图解规则","Illustrated rules"]]:
		var tool_button: Button = _button(dock,_l(entry[1],entry[2]),_toggle.bind(entry[0]))
		tool_button.name = "LayoutTool_"+str(entry[0])
	# The one action that measures the layout is the row's primary.
	var run_button: Button = _button(dock,_l("运行全部订单","Run all cases"),_run_all)
	run_button.name = "LayoutRunAll"
	preload("res://src/ui/instrument_theme.gd").primary(run_button)
	_button(dock,_l("撤销","Undo"),_undo.bind(false))
	_button(dock,_l("重做","Redo"),_undo.bind(true))
	_button(dock,_l("提示","Hint"),_hint_request)
	score_button = _button(dock,_l("我的方案榜","My design rankings"),_open_scoreboard)
	score_button.name = "LayoutScoreboard"
	preload("res://src/ui/instrument_theme.gd").tool_row(dock)
	dock.add_to_group(&"workbench_nav")
	status = _label(_l("拖动字段组合布局；运行后查看真实地址与搬运记录。","Group fields, run, and inspect real addresses and transfers."))
	root.add_child(status)
	workspace = Control.new()
	workspace.size_flags_vertical = Control.SIZE_EXPAND_FILL
	workspace.resized.connect(func() -> void: call_deferred("_layout_stage"))
	root.add_child(workspace)
	confirmation = ConfirmationDialog.new()
	confirmation.title=_l("查看下一层提示","Reveal next hint")
	confirmation.ok_button_text=_l("确认查看","Reveal")
	confirmation.cancel_button_text=_l("暂不查看","Not yet")
	confirmation.confirmed.connect(_hint_advance)
	confirmation.canceled.connect(func() -> void: PlaytestData.record_hint_action(&"chapter_4",StringName(level),mini(3,hint_tier+1),&"cancel"))
	add_child(confirmation)
	completion = preload("res://src/ui/level_completion_overlay.gd").new()
	completion.questionnaire_enabled = PlaytestData.questionnaires_enabled()
	completion.continue_requested.connect(_leave)
	completion.feedback_submitted.connect(PlaytestData.submit_level_feedback)
	add_child(completion)
	var requested: StringName = TaskNavigation.consume("chapter_4")
	if requested.is_empty():
		for id: String in C.IDS:
			if C.unlocked(id,LayoutChapter.completed(),LayoutChapter.chapter_unlocked(),GameMode.is_test_mode() or TaskNavigation.offline_tester_enabled()) and not LayoutChapter.completed().has(id): requested = StringName(id); break
	if requested.is_empty() and (LayoutChapter.chapter_unlocked() or TaskNavigation.offline_tester_enabled()): requested = &"fields"
	if requested.is_empty(): _leave(); return
	_open(String(requested))

func _open(id: String) -> void:
	if not C.unlocked(id,LayoutChapter.completed(),LayoutChapter.chapter_unlocked(),GameMode.is_test_mode() or TaskNavigation.offline_tester_enabled()): _leave(); return
	if is_instance_valid(scheme_name): scheme_name.clear()
	level = id
	comparable_runs.clear()
	# Chapter cards bypass TaskNavigation.enter(); remember the task actually opened.
	# A matching tree selection keeps its existing pan/zoom on return.
	if TaskNavigation.selected != "chapter_4/"+id:
		TaskNavigation.selected = "chapter_4/"+id
		TaskNavigation.camera_saved = false
	PlaytestData.level_started(&"chapter_4",StringName(id))
	design = LayoutChapter.drafts().get(id,C.starter_design()).duplicate(true)
	if id == "relocation" and not design.has("orders"): design.orders = {"A":C.starter_design(),"B":C.starter_design()}
	title.text = "4-%d · %s" % [C.IDS.find(id)+1,C.title(id)]
	var journey_label: String = preload("res://src/campaign/journey_naming.gd").label_for("chapter_4/" + id)
	if not journey_label.is_empty(): title.text = journey_label
	tools_box = _box(_panel("tools",Localization.text(&"layout.tools.window_title"),Vector2(10,10),Vector2(375,590)))
	var memory_box: VBoxContainer = _box(_panel("memory",_l("地址视图","Address view"),Vector2(405,10),Vector2(575,600)))
	var memory_tabs := HBoxContainer.new(); memory_box.add_child(memory_tabs)
	_button(memory_tabs,_l("源数据","Source"),func() -> void: source_view.show(); copy_view.hide())
	_button(memory_tabs,_l("临时副本","Scratch copy"),func() -> void:
		if _current().strategy != "direct": _refresh_memory(); source_view.hide(); copy_view.show())
	source_view = Memory.new(); memory_box.add_child(source_view)
	copy_view = Memory.new(); memory_box.add_child(copy_view); copy_view.hide()
	results = _box(_panel("trace",_l("运行与比较","Runs and comparison"),Vector2(1005,10),Vector2(570,610)))
	var result_scroll: ScrollContainer = results.get_parent()
	panels.trace.content_host.remove_child(result_scroll)
	var result_column := VBoxContainer.new()
	panels.trace.content_host.add_child(result_column)
	return_to_editing = _button(result_column,_l("继续调整","Continue adjusting"),_show_editing)
	return_to_editing.name = "LayoutContinueAdjusting"
	return_to_editing.hide()
	result_context = _label(_l("历史运行 · 草稿已改变，请重新运行。","Previous run · draft changed; run again."),true)
	result_context.name = "LayoutPreviousRun"
	result_column.add_child(result_context)
	result_context.hide()
	result_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	result_column.add_child(result_scroll)
	_build_mission()
	_build_manual()
	_rebuild_tools()
	_refresh_memory()
	panels.trace.hide(); panels.manual.hide(); panels.mission.hide()
	panels.memory.show()
	call_deferred("_layout_stage")
	workspace.move_child(panels.mission,-1)
	core_review_button.visible = LayoutChapter.completed().has("mixed")
	_load_personal_challenge()

func _layout_stage() -> void:
	for frame: int in 3: await get_tree().process_frame
	if not is_instance_valid(workspace) or not panels.has("trace"): return
	var area: Vector2 = workspace.size
	var visible_panels: Array[String] = []
	for id: String in ["tools","memory","trace","mission"]:
		if panels[id].visible: visible_panels.append(id)
	if visible_panels.size() == 1:
		panels[visible_panels[0]].position = Vector2(8,8)
		panels[visible_panels[0]].size = area-Vector2(16,16)
		return
	var inspect: bool = inspecting_evidence and panels.trace.visible
	var left: String = "memory" if inspect else "mission" if panels.mission.visible else "tools"
	var right: String = "trace" if panels.trace.visible else "memory"
	var right_min: float = maxf(460.0,panels[right].get_combined_minimum_size().x)
	var left_width: float = area.x-right_min-28.0 if inspect else 310.0
	left_width = maxf(left_width,panels[left].get_combined_minimum_size().x)
	panels[left].position = Vector2(8,8)
	panels[left].size = Vector2(left_width,area.y-16)
	left_width = panels[left].size.x
	panels[right].position = Vector2(left_width+20,8)
	panels[right].size = Vector2(area.x-left_width-28,area.y-16)

func _show_editing(preview: bool = false) -> void:
	inspecting_evidence = false
	panels.mission.hide()
	panels.tools.show_instrument()
	panels.trace.visible = not preview and not runs.is_empty()
	panels.memory.visible = not panels.trace.visible
	panels["trace" if panels.trace.visible else "memory"].show_instrument()
	if panels.memory.visible: _refresh_memory()
	if is_instance_valid(return_to_editing): return_to_editing.hide()
	call_deferred("_layout_stage")

func _show_evidence(restore_selection: bool = true) -> void:
	if runs.is_empty():
		_show_editing(true)
		return
	inspecting_evidence = true
	panels.tools.hide(); panels.mission.hide()
	# Editing/preview may have replaced the address map with the unmeasured draft.
	# Inspection always returns to the selected event's recorded physical addresses.
	if restore_selection and is_instance_valid(trace_list):
		var selected: PackedInt32Array = trace_list.get_selected_items()
		if not selected.is_empty(): _trace_selected(selected[0],false)
		else: _select_trace(case_index)
	panels.memory.show_instrument(); panels.trace.show_instrument()
	if is_instance_valid(return_to_editing): return_to_editing.show()
	call_deferred("_layout_stage")

func _inspect_case(index: int) -> void:
	_select_trace(index)
	_show_evidence()

func _close_workspace_panel(id: String) -> void:
	if id == "tools":
		if not runs.is_empty(): _show_evidence()
		else:
			panels.tools.hide(); panels.memory.show_instrument()
	elif id == "memory":
		_show_editing()
		if runs.is_empty(): panels.memory.hide()
	elif id in ["trace","mission"]:
		_show_editing(id == "trace")
	else: panels[id].hide()
	call_deferred("_layout_stage")

func _current() -> Dictionary:
	return design.orders[["A","B"][case_index]] if level == "relocation" else design

func _rebuild_tools() -> void:
	var pending_name: String = scheme_name.text if is_instance_valid(scheme_name) else ""
	var name_focused: bool = is_instance_valid(scheme_name) and scheme_name.has_focus()
	var name_caret: int = scheme_name.caret_column if name_focused else 0
	var name_selection_start: int = scheme_name.get_selection_from_column() if name_focused and scheme_name.has_selection() else -1
	var name_selection_end: int = scheme_name.get_selection_to_column() if name_selection_start >= 0 else -1
	building = true
	for child: Node in tools_box.get_children():
		tools_box.remove_child(child)
		child.queue_free()
	var current: Dictionary = _current()
	if level == "relocation":
		var order_choice: OptionButton = _option(tools_box,[_l("订单 A · 只查一次","Order A · once"),_l("订单 B · 反复八次","Order B · eight times")],case_index,func(i: int) -> void:
			case_index=i
			_rebuild_tools()
			if not runs.is_empty(): _select_trace(i)
			else: _refresh_memory())
		order_choice.name = "LayoutOrderChoice"
	if C.IDS.find(level)>=3:
		tools_box.add_child(_label(_l("查询前的整理","Preparation before queries")))
		var strategies: Array = ["direct","full"] if level == "relocation" else ["direct","full","batch"]
		var captions: Array = [_l("直接读取原数据","Read source directly"),_l("复制所选字段后查询","Copy selected fields first")]
		if strategies.size()==3: captions.append(_l("分批复制并查询","Copy and query in batches"))
		_option(tools_box,captions,maxi(0,strategies.find(current.strategy)),func(i: int) -> void: _remember(); _current().strategy=strategies[i]; _changed())
		if current.strategy != "direct":
			var copy_grid := GridContainer.new(); copy_grid.columns=2; tools_box.add_child(copy_grid)
			for f: int in range(4):
				var tick := CheckButton.new(); tick.text=_l("复制 ","Copy ")+_field(f); tick.button_pressed=current.copy_fields.has(f)
				copy_grid.add_child(tick)
				tick.toggled.connect(func(on: bool) -> void:
					if not on and _current().copy_fields.size()==1: tick.set_pressed_no_signal(true); return
					_remember()
					if on: _current().copy_fields.append(f)
					else: _current().copy_fields.erase(f)
					_changed())
			if current.strategy == "batch":
				var batch := SpinBox.new(); batch.min_value=1; batch.max_value=64; batch.step=1; batch.value=current.batch
				batch.prefix=_l("每批 ","Batch "); tools_box.add_child(batch)
				batch.value_changed.connect(func(v: float) -> void: _remember(); _current().batch=int(v); _changed(false))
	tools_box.add_child(_label(_l("拖到另一字段前可重排或加入其分组。\n也可用右侧分组选项；不会丢失任何字段。","Drag before a field to reorder or join its group.\nOr choose a group on the right; all fields are retained."),true))
	for g: int in range(current.recipe.groups.size()):
		var heading := HBoxContainer.new(); tools_box.add_child(heading)
		heading.add_child(_label(_l("组 ","Group ")+str(g+1)))
		_option(heading,[_l("记录挨着放","By record"),_l("相同字段挨着放","By field")],0 if current.recipe.groups[g].order == "record" else 1,func(i: int) -> void:
			_remember(); _current().recipe.groups[g].order = "record" if i == 0 else "field"; _changed())
		for field: int in current.recipe.groups[g].fields:
			var row := HBoxContainer.new(); tools_box.add_child(row)
			var chip := Chip.new(); chip.field_id=field; chip.text=_field(field)+" · 4 B"; chip.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			chip.add_theme_color_override("font_color",Memory.COLORS[field]); chip.custom_minimum_size.y=38
			chip.field_dropped.connect(_drop_field); row.add_child(chip)
			chip.drag_started.connect(func() -> void: PlaytestData.record_action(&"chapter_4",StringName(level),&"layout_drag_attempt"))
			chip.drag_released.connect(func(source: int, at: Vector2, payload: Dictionary) -> void: call_deferred("_finish_field_drop",source,at,payload))
			var choices: Array = []
			for n: int in range(current.recipe.groups.size()): choices.append(_l("组 ","Group ")+str(n+1))
			if current.recipe.groups.size()<4: choices.append(_l("新组","New group"))
			_option(row,choices,g,func(i: int) -> void: _move_group(field,i))
	var block_row := HBoxContainer.new(); tools_box.add_child(block_row)
	block_row.visible = C.IDS.find(level)>=2
	block_row.add_child(_label(_l("每块记录数","Records / block")))
	var blocks: Array = [0,1,2,4,8,16]
	_option(block_row,[_l("全部","All"),"1","2","4","8","16"],maxi(0,blocks.find(int(current.recipe.block))),func(i: int) -> void: _remember(); _current().recipe.block=blocks[i]; _changed())
	var names_row := HBoxContainer.new(); tools_box.add_child(names_row)
	scheme_name = LineEdit.new(); scheme_name.placeholder_text=_l("为自己的方案命名","Name your design"); scheme_name.max_length=40; scheme_name.size_flags_horizontal=Control.SIZE_EXPAND_FILL; names_row.add_child(scheme_name)
	scheme_name.text = pending_name
	if name_focused:
		_restore_scheme_name_focus.call_deferred(scheme_name,name_caret,name_selection_start,name_selection_end)
	_button(names_row,_l("保存","Save"),_save_named)
	names = OptionButton.new(); names.add_item(_l("选择已保存方案","Choose a saved design")); tools_box.add_child(names)
	for key: String in LayoutChapter.named().get(level,{}): names.add_item(key)
	names.item_selected.connect(func(i: int) -> void:
		if i<=0: return
		_remember(); design=LayoutChapter.named()[level][names.get_item_text(i)].duplicate(true); _changed())
	var previous: String = {"records":"fields","hot_cold":"records","batches":"relocation","mixed":"hot_cold"}.get(level,"")
	var previous_recipe: Dictionary = {}
	if not previous.is_empty() and LayoutChapter.completed().has(previous):
		var saved: Dictionary = LayoutChapter.completed()[previous]
		# Relocation executes independent A/B orders; its root recipe is only a
		# container and must not be presented as a layout the player ran.
		if previous == "relocation": saved = saved.get("orders",{}).get("B",{})
		previous_recipe = saved.get("recipe",{}).duplicate(true)
	if not previous_recipe.is_empty():
		var copy_previous: Button = _button(tools_box,_l("上一关订单 B 布局","Previous order B layout") if previous == "relocation" else _l("复制我的上一关布局","Copy my previous layout"),func() -> void:
			_remember(); _current().recipe=previous_recipe.duplicate(true); _changed())
		copy_previous.name = "LayoutCopyPrevious"
	building = false

func _restore_scheme_name_focus(editor: LineEdit, caret: int, selection_start: int, selection_end: int) -> void:
	# A later rebuild or another user action may already own focus.
	if not is_instance_valid(editor) or editor != scheme_name or not editor.is_visible_in_tree(): return
	if get_viewport().gui_get_focus_owner() != null: return
	editor.grab_focus()
	editor.caret_column = caret
	if selection_start >= 0: editor.select(selection_start,selection_end)

func _move_group(field: int, target: int) -> void:
	_remember()
	var groups: Array = _current().recipe.groups
	if target == groups.size(): groups.append({"fields":[],"order":"record"})
	for group: Dictionary in groups: group.fields.erase(field)
	groups[target].fields.append(field)
	for i: int in range(groups.size()-1,-1,-1):
		if groups[i].fields.is_empty(): groups.remove_at(i)
	_changed()
func _finish_field_drop(source: int, at: Vector2, payload: Dictionary) -> void:
	if bool(payload.get("committed",false)): return
	for row: Node in tools_box.get_children():
		for chip: Node in row.get_children():
			if chip.get_script() == Chip and chip.is_visible_in_tree() and chip.get_global_rect().has_point(at):
				payload.committed=true
				_drop_field(source,chip.field_id)
				return
func _drop_field(source: int, target: int) -> void:
	if source == target: return
	_remember()
	var groups: Array = _current().recipe.groups
	for group: Dictionary in groups: group.fields.erase(source)
	for group: Dictionary in groups:
		if group.fields.has(target): group.fields.insert(group.fields.find(target),source)
	for i: int in range(groups.size()-1,-1,-1):
		if groups[i].fields.is_empty(): groups.remove_at(i)
	_changed()
func _remember() -> void:
	undo_stack.append(design.duplicate(true)); redo_stack.clear()
	if undo_stack.size()>80: undo_stack.pop_front()
func _undo(redo: bool) -> void:
	var from: Array[Dictionary] = redo_stack if redo else undo_stack
	var to: Array[Dictionary] = undo_stack if redo else redo_stack
	if from.is_empty() or is_instance_valid(hint_layer) and hint_layer.visible: return
	to.append(design.duplicate(true)); design=from.pop_back()
	_changed(true,false)
	PlaytestData.record_action(&"chapter_4",StringName(level),&"redo" if redo else &"undo")
func _changed(rebuild: bool = true, record: bool = true) -> void:
	if is_instance_valid(journey_context): journey_context.draft_changed()
	stale=true
	if is_instance_valid(result_context): result_context.show()
	for child: Node in results.get_children():
		if child is Button and str(child.name).begins_with("LayoutLocateIssue"): child.disabled = true
	LayoutChapter.store_draft(level,design)
	status.text=_l("布局已改变 · 请重新运行；旧结果不会作为当前成绩。","Design changed · run again; previous results are stale.")
	if record: PlaytestData.record_action(&"chapter_4",StringName(level),&"layout_edit",{"recipe_digest":S.design_signature(_current()),"strategy":str(_current().strategy),"batch":int(_current().batch),"group_count":_current().recipe.groups.size(),"block":int(_current().recipe.get("block",0)),"copy_field_count":_current().copy_fields.size()})
	_refresh_memory()
	if rebuild: call_deferred("_rebuild_tools")
func _save_named() -> void:
	var title: String = scheme_name.text.strip_edges()
	var saved: Dictionary = LayoutChapter.named().get(level,{})
	if saved.has(title) and LayoutChapter.normalize(saved[title]) != LayoutChapter.normalize(design):
		status.text = _l("请使用一个新的方案名，已有副本会保留。","Choose a new design name; existing copies are kept.")
		return
	if LayoutChapter.save_named(level,title,design):
		scheme_name.clear()
		status.text=_l("方案已保存；以后修改不会覆盖这个副本。","Design saved; later edits won't overwrite this copy.")
		preload("res://src/ui/ui_cue.gd").play(self, &"save")
		_rebuild_tools()
	else:
		status.text = _l("未能保存：检查名称与方案数量（最多 24 个）。","Could not save: check the name and design limit (24).")
func _refresh_memory() -> void:
	source_view.show()
	var task: Dictionary = C.cases(level)[case_index]
	var recipe: Dictionary = _current().recipe if task.native_layout else R.record_major()
	source_view.configure(R.mapping(recipe,task.records.size()),task.records,_l("源数据 · 所有字段都在这里","Source · every field is retained"))
	copy_view.hide()
	if not task.native_layout and _current().strategy != "direct":
		var count: int = mini(task.records.size(),int(_current().batch)) if _current().strategy == "batch" else task.records.size()
		copy_view.configure(R.mapping(_current().recipe,count,R.align_line(task.records.size()*16+16),_current().copy_fields),task.records,_l("临时区预览 · 运行时才实际复制","Scratch preview · copied only when running"))
		copy_view.show()

func _begin_arranging() -> void:
	_show_editing(true)

func _build_mission() -> void:
	var box: VBoxContainer = _box(_panel("mission",Localization.text(&"layout.mission.window_title"),Vector2(405,10),Vector2(780,590)))
	_button(box,Localization.text(&"layout.mission.begin"),_begin_arranging)
	box.add_child(_label(C.goal(level),true))
	journey_context = preload("res://src/ui/journey_context_card.gd").new()
	box.add_child(journey_context)
	_refresh_journey_context()
	for task: Dictionary in C.cases(level):
		var text: String = _l("订单 ","Case ")+task.name+" · %d " % task.records.size()+_l("条记录","records")
		for q: Dictionary in task.queries:
			text += "\n" + _query_summary(q)
		if task.target_cycles>0: text += "\n"+_l("总周期 ≤ ","Total cycles ≤ ")+str(task.target_cycles)
		if task.target_bytes>0: text += "\n"+_l("RAM 总流量 ≤ ","Total RAM traffic ≤ ")+str(task.target_bytes)+" B"
		if not task.native_layout: text += " · "+_l("临时空间 ≤ ","Scratch ≤ ")+str(task.scratch_limit)+" B"
		box.add_child(_label(text,true))
	if level == "mixed": box.add_child(_label(_l("可选目标（不挡通关）：两单总流量 ≤ 1300 B；或临时峰值 ≤ 16 B。可以用不同命名方案分别追求。","Optional goals: total traffic across both cases ≤ 1300 B; or peak scratch ≤ 16 B. Different named designs can pursue each goal."),true))
	if level == "hot_cold": box.add_child(_label(_l("新工具：每块记录数。分组决定哪些字段在一起；分块决定一次把多少条记录排在一起。可以先分组，再尝试 2 或 4 条一块。","New tool: records per block. Groups choose neighboring fields; blocks choose how many records to arrange at once. Group first, then try blocks of 2 or 4."),true))
	if level == "relocation": box.add_child(_label(_l("新工具：复制整理。源数据的排法固定；工具里的布局现在决定临时副本。订单 A 与 B 各有一份独立方案，用左侧订单选择切换。所有准备时间和写入都计入目标。","New tool: copying. The source is fixed; your layout now describes scratch data. Orders A and B keep separate designs, selected on the left. Preparation and writes count toward the target."),true))
	if level in ["batches","mixed"]: box.add_child(_label(_l("分批顺序：复制一批 → 在这一批上做完所有查询与重复 → 释放 → 下一批。所有逻辑记录和输出顺序都保留；尾批只处理剩余记录。","Batch order: copy → finish all queries and repetitions on this batch → release → next. Preserve all records and output order; process only remaining records in the tail."),true))
	box.add_child(_label(Localization.text(&"layout.mission.read_grid"),true))
	box.add_child(_label(Localization.text(&"layout.mission.cache_rules"),true))
	_button(box,Localization.text(&"layout.mission.begin"),_begin_arranging)

func _query_summary(query: Dictionary) -> String:
	var fields: PackedStringArray = []
	for field: int in query.fields:
		fields.append(_field(field))
	var key: StringName = &"layout.mission.query.sum" if query.kind == "sum" else &"layout.mission.query.records"
	var text: String = Localization.text(key, [_l("、", ", ").join(fields)])
	if int(query.get("repeat", 1)) > 1:
		text += Localization.text(&"layout.mission.query.repeat", [int(query.repeat)])
	var indices: PackedStringArray = []
	for index: int in query.get("indices", []):
		indices.append("#%d" % index)
	return text + (Localization.text(&"layout.mission.query.all") if indices.is_empty() else Localization.text(&"layout.mission.query.selected", [_l("、", ", ").join(indices)]))

var shared_handbook: TerminologyHandbook

func _build_manual() -> void:
	var box: VBoxContainer = _box(_panel("manual",_l("图解规则 · 本关先学这些","Illustrated rules · learn these first"),Vector2(480,35),Vector2(670,580)))
	box.add_child(_label(_l("记录身份 → 字段分组 → 实际地址 → 16 B 搬运 → 查询结果","Record identity → field groups → physical addresses → 16 B transfer → result"),true))
	_button(box,_l("打开术语手册 · 本关推荐","Open handbook · recommended for this task"),func() -> void:
		if not is_instance_valid(shared_handbook):
			shared_handbook=TerminologyHandbook.new(); shared_handbook.standalone_entry=false; add_child(shared_handbook)
		shared_handbook.set_lesson("layout",level); shared_handbook.open_handbook())
	var diagram := Memory.new(); box.add_child(diagram)
	diagram.configure(R.mapping(R.record_major(),2),C.records(2),_l("同一条记录的四个字段，共 16 B","Four fields of one record occupy 16 B"))
	box.add_child(_label(_l("组：让选中的字段待在同一片地址里。组内按记录，先放一条记录的所有字段；按字段，先放这一字段的所有记录。每块限制上述排列一次处理多少条记录。\n缓存自动管理，只有两行。读取先花 1 周期查缓存；未命中再花 16 周期搬回一行。每个查询值另花 1 周期计算，最终每个结果花 1 周期输出。","A group occupies one address region. By record puts a record's fields together; by field puts each field's records together. Blocks limit records per repetition.\nCache manages two lines automatically. A read costs 1 lookup cycle; a miss adds 16 cycles to fill a line. Each query value adds 1 compute cycle; each final result adds 1 output cycle."),true))
	if C.IDS.find(level)>=3:
		box.add_child(_label(_l("复制不是免费换布局：原数据始终保留，临时区先分配再逐值读取、写入。每写 4 B 花 9 周期，直写 RAM，不自动装入缓存。准备、查询和最终输出全部计时；临时区对齐与空隙也占空间。","Copying is not free: retain the source, allocate scratch, read and write each value. A 4 B write costs 9 cycles and writes through to RAM without allocating a cache line. Preparation, queries and final output all count; padding occupies scratch too."),true))
	if C.IDS.find(level)>=4:
		box.add_child(_label(_l("分批：复制这一批 → 对这批完成所有公开查询和重复次数 → 释放 → 下一批。最后一批只处理余数；记录输出仍按题目顺序归位。","Batch: copy → perform all public queries and repetitions for this batch → release → next batch. The tail processes only remaining records; outputs retain public query order."),true))

func _run_all() -> void:
	if level.is_empty() or is_instance_valid(hint_layer) and hint_layer.visible: return
	_begin_arranging()
	preload("res://src/ui/ui_cue.gd").play(self, &"run")
	LayoutChapter.store_draft(level,design)
	var report: Dictionary = C.evaluate(level,design)
	runs = report.runs; stale=false
	for child: Node in results.get_children(): child.free()
	return_to_editing.hide()
	result_context.hide()
	var optional_summary: Label
	if level == "mixed":
		optional_summary = _label("",true)
		optional_summary.name = "LayoutOptionalGoals"
		results.add_child(optional_summary)
	var improved: bool = false
	var case_rows: Array[Dictionary] = []
	var baseline: Dictionary = C.evaluate(level,C.starter_design())
	var best: Dictionary = C.evaluate(level,LayoutChapter.completed()[level]) if LayoutChapter.completed().has(level) else {}
	for i: int in range(runs.size()):
		var run: LayoutRun = runs[i]
		var m: Dictionary = run.metrics
		var traffic: int = int(m.ram_read_bytes)+int(m.ram_write_bytes)
		var task: Dictionary = C.cases(level)[i]
		var caption: String = _l("订单 ","Case ")+run.test_name+" · "+(_l("达标","Target met") if m.target_met else _l("输出正确","Correct output") if run.passed else Localization.text(&"s5.layout.incomplete"))
		caption += " · RAM %d" % traffic + (" / %d B" % int(task.target_bytes) if int(task.target_bytes)>0 else " B")
		var headline: Label = _label(caption,true)
		headline.name = "LayoutCaseHeadline"+str(i)
		headline.add_theme_color_override("font_color",Color("7fd8a4") if m.target_met else Color("f0c674"))
		results.add_child(headline)
		caption = Localization.text(&"s5.layout.cycles_peak",[m.total_cycles,m.peak_extra_bytes])
		var details: String = _l("周期：准备 %d + 查询 %d + 输出 %d = %d","Cycles: prepare %d + query %d + output %d = %d") % [m.prepare_cycles,m.query_cycles,m.output_cycles,m.total_cycles]
		details += "\n"+_l("RAM 读取 %d B · 写入 %d B · 临时峰值 %d B","RAM read %d B · write %d B · scratch peak %d B") % [m.ram_read_bytes,m.ram_write_bytes,m.peak_extra_bytes]
		details += "\n"+_case_contract_feedback(run,task)
		var initial: Dictionary = baseline.runs[i].metrics
		details += "\n"+_l("初始：%d 周期 · RAM %d B","Initial: %d cycles · RAM %d B") % [int(initial.total_cycles),int(initial.ram_read_bytes)+int(initial.ram_write_bytes)]
		if not best.is_empty(): details += " · "+_l("我的已达标最佳 %d","My passing best: %d") % int(best.runs[i].metrics.total_cycles)
		var comparisons: Array[Label] = []
		var prior: LayoutRun = comparable_runs.get(run.test_name)
		if run.passed and _case_evidence_matches(run,C.cases(level)[i]):
			if prior != null and prior.passed and prior.case_signature == run.case_signature and prior.model_version == run.model_version:
				var before: Dictionary = prior.metrics
				details += "\n"+_l("比上次完整运行：周期%+d · RAM%+d B · 临时峰值%+d B","Since last complete run: cycles%+d · RAM%+d B · peak scratch%+d B") % [int(m.total_cycles)-int(before.total_cycles),traffic-int(before.ram_read_bytes)-int(before.ram_write_bytes),int(m.peak_extra_bytes)-int(before.peak_extra_bytes)]
				caption += "\n"+Localization.text(&"s5.layout.previous")
				for entry: Array in [["RAM",int(before.ram_read_bytes)+int(before.ram_write_bytes),traffic," B"],[_l("周期","cycles"),int(before.total_cycles),int(m.total_cycles),""]]:
					var comparison: Label = _label("%s %d → %d%s" % entry,true)
					comparison.add_theme_color_override("font_color",Color("7fd8a4") if entry[2]<entry[1] else Color("f0c674") if entry[2]>entry[1] else Color("dceaf3"))
					if entry[2] < entry[1]: improved = true
					comparisons.append(comparison)
			# An incomplete attempt must not replace the last complete comparison.
			comparable_runs[run.test_name] = run
		var metrics_label: Label = _label(caption.replace(" B", "\u00a0B"),true)
		metrics_label.name = "LayoutCaseMetrics"+str(i)
		results.add_child(metrics_label)
		for comparison: Label in comparisons: results.add_child(comparison)
		var outputs := _label(_l("实际输出：","Actual: ")+str(run.output_values)+"\n"+_l("预期输出：","Expected: ")+str(run.expected_values)+"\n"+details,true)
		outputs.hide(); results.add_child(outputs)
		_button(results,Localization.text(&"s5.layout.details"),func() -> void: outputs.visible=not outputs.visible)
		case_rows.append({"name":run.test_name,"passed":run.passed,"correct":run.passed,"target_met":m.target_met,"result_class":"target_met" if m.target_met else "correct_but_target_unmet" if run.passed else "space_limit" if m.error=="space_limit" else "runtime_error","metrics":m.duplicate(true)})
		var inspect_button: Button = _button(results,_l("查看订单 ","Inspect case ")+run.test_name,_inspect_case.bind(i))
		inspect_button.name = "LayoutInspectCase"+str(i)
		if not m.target_met:
			var locate: Button = _button(results,_l("定位这单的未达标证据","Locate this case's unmet condition"),_locate_case_issue.bind(i))
			locate.name = "LayoutLocateIssue"+str(i)
			locate.disabled = not _case_evidence_matches(run,C.cases(level)[i])
	trace_filter_choice = _option(results,[_l("全部步骤","All steps"),_l("数据搬运","Transfers"),_l("批次边界与尾批","Batch boundaries and tail"),_l("结果输出","Outputs")],trace_filter,func(i: int) -> void: trace_filter=i; _select_trace(case_index))
	trace_list = ItemList.new(); trace_list.custom_minimum_size=Vector2(420,260); results.add_child(trace_list)
	trace_list.item_selected.connect(_trace_selected)
	var all_correct: bool = true
	for run: LayoutRun in runs: all_correct=all_correct and run.passed
	PlaytestData.record_official_run(&"chapter_4",StringName(level),report.passed,{"strategy":str(design.get("strategy","direct")),"case_count":runs.size(),"cases":case_rows,"correct":all_correct,"target_met":report.passed,"result_class":"target_met" if report.passed else "correct_but_target_unmet" if all_correct else "runtime_error","cycles":LayoutChapter.cost(report),"model_version":S.MODEL_VERSION,"case_set_version":("layout-v1:"+level+JSON.stringify(C.cases(level))).sha256_text(),"recipe_digest":_measured_recipe_digest()})
	_select_trace(case_index)
	_show_editing()
	status.text=_l("全部订单达标 · 可以继续探索另一份方案。","All cases passed · try another design.") if report.passed else _l("查看结果：输出、时间与空间分别核对，再修改布局。","Inspect output, time and space separately, then adjust the layout.")
	_show_challenge_result()
	if report.passed:
		if level == "relocation":
			var reflection := Label.new()
			reflection.text=Localization.text(&"theme.position.short")
			reflection.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
			results.add_child(reflection)
		var was_done: bool = LayoutChapter.completed().has(level)
		if was_done: preload("res://src/ui/ui_cue.gd").met(self, true)
		if LayoutChapter.record_pass(level,design) and not was_done:
			PlaytestData.level_completed(&"chapter_4",StringName(level),{"cycles":LayoutChapter.cost(report)})
			if not GameMode.is_test_mode(): completion.present(StringName(level),C.title(level),C.goal(level),_l("第四章","Chapter 4"),&"chapter_4")
			# Completion never changes the design or automatically starts another task.
			_button(results,_l("已完成 · 返回任务树选择下一站","Completed · choose the next task"),_leave)
	if improved: preload("res://src/ui/ui_cue.gd").play(self, &"improve")
	elif report.passed: preload("res://src/ui/ui_cue.gd").play(self, &"met")
	else: preload("res://src/ui/ui_cue.gd").play(self, &"fail")
	core_review_button.visible = LayoutChapter.completed().has("mixed")
	if optional_summary != null:
		var traffic: int = 0
		var peak: int = 0
		var complete_evidence: bool = runs.size() == C.cases(level).size()
		for i: int in runs.size():
			complete_evidence = complete_evidence and runs[i].passed and _case_evidence_matches(runs[i],C.cases(level)[i])
			traffic += int(runs[i].metrics.ram_read_bytes)+int(runs[i].metrics.ram_write_bytes)
			peak = maxi(peak,int(runs[i].metrics.peak_extra_bytes))
		if complete_evidence:
			optional_summary.text = _l("本次两单合计 RAM %d / 1300 B · 临时峰值 %d / 16 B","Current cases: total RAM %d / 1300 B · peak scratch %d / 16 B") % [traffic,peak]
			optional_summary.text += "\n"+_l("可选差额：流量还需减少 %d B · 峰值还需减少 %d B","Optional gaps: reduce traffic by %d B · peak by %d B") % [maxi(0,traffic-1300),maxi(0,peak-16)]
			if not report.passed: optional_summary.text += _l("；先满足主目标。","; meet the main targets first.")
		else:
			optional_summary.text = _l("本次未完成两单，可选目标等待完整运行。","Both cases must finish before comparing optional goals.")
		var bonuses: Dictionary = LayoutChapter.test_bonuses if GameMode.is_test_mode() else LayoutChapter.game_bonuses
		var earned: Array[String] = []
		if bonuses.has("flow"): earned.append(_l("低流量","low traffic"))
		if bonuses.has("space"): earned.append(_l("小临时区","small scratch"))
		if not earned.is_empty(): optional_summary.text += "\n"+_l("已获得可选成果：","Earned optional goals: ")+_l("、",", ").join(earned)
	if level == "mixed" and LayoutChapter.completed().has("mixed"):
		var review: Button = _button(results,_l("回看路径成果与下一段旅程","Review this path and the journey ahead"),_open_core_review)
		review.name = "LayoutResultCoreReview"
	_refresh_journey_context()
	if is_instance_valid(journey_context): journey_context.measurement_recorded()

func _case_evidence_matches(run: LayoutRun, task: Dictionary) -> bool:
	return run.case_signature == JSON.stringify(task).sha256_text() and run.model_version == S.MODEL_VERSION

func _case_contract_feedback(run: LayoutRun, task: Dictionary) -> String:
	if not _case_evidence_matches(run,task): return _l("这份记录与当前订单不匹配；请重新运行。","This record does not match this case; rerun before diagnosing it.")
	var m: Dictionary = run.metrics
	if str(m.error) == "space_limit":
		return _l("临时空间申请 %d B / 容量 %d B，超出 %d B。未分配、未复制；可查看分批与复制字段设置。","Scratch request %d B / capacity %d B, over by %d B. Nothing was allocated or copied; inspect batching and copied fields.") % [int(m.required_extra_bytes),int(task.scratch_limit),int(m.required_extra_bytes)-int(task.scratch_limit)]
	if not run.passed:
		return _l("输出核验未通过；先对照逐项输出与停止事件，再谈性能。","Output was not verified; inspect exact outputs and the stopping event before judging performance.") + (" · "+str(m.error) if not str(m.error).is_empty() else "")
	var unmet: Array[String] = []
	for entry: Array in [["target_cycles",int(m.total_cycles),_l("总周期","Total cycles"),""],["target_bytes",int(m.ram_read_bytes)+int(m.ram_write_bytes),_l("RAM总读写","Total RAM traffic")," B"]]:
		var limit: int = int(task[entry[0]])
		if limit > 0 and int(entry[1]) > limit:
			unmet.append(_l("%s %d / 上限 %d，超出 %d%s。","%s %d / limit %d, over by %d%s.") % [entry[2],int(entry[1]),limit,int(entry[1])-limit,entry[3]])
	if unmet.is_empty(): return _l("输出正确；本单主合同成立。可选目标另计。","Output is correct; this case's main contract is met. Optional goals are separate.")
	return _l("输出正确。","Output is correct. ")+" ".join(unmet)+"\n"+_l("下一步查看准备与查询的实际搬运；需要策略时再请求原Hint。","Next, inspect preparation and query transfers; request the existing Hint for strategy when needed.")

func _locate_case_issue(index: int) -> void:
	if index < 0 or index >= runs.size() or PlaytestData._feedback_visible or get_tree().paused: return
	var run: LayoutRun = runs[index]
	var task: Dictionary = C.cases(level)[index]
	var measured_design: Dictionary = design.get("orders",{}).get(task.name,{}) if level == "relocation" else design
	if stale or not _case_evidence_matches(run,task) or not S.validate_design(measured_design,bool(task.native_layout)).is_empty() or run.recipe_signature != S.design_signature(measured_design):
		status.text = _l("旧记录只供回看；重新运行后再定位当前方案。","This is a previous run; rerun before locating an issue in the current design.")
		return
	if is_instance_valid(hint_layer) and hint_layer.visible: return
	trace_filter = 0
	trace_filter_choice.select(trace_filter)
	_select_trace(index)
	var row: int = -1
	for i: int in trace_indices.size():
		var event: SimulationEvent = run.events[trace_indices[i]]
		if event.kind == &"error" or (run.passed and event.kind == &"fill"):
			row = i
			break
	if row < 0 and not trace_indices.is_empty(): row = 0
	if row >= 0:
		trace_list.select(row); _trace_selected(row); trace_list.ensure_current_is_visible()
	_show_evidence()
	trace_list.grab_focus()
	status.text = _l("订单 %s：已定位原事件；合同差额仍在本单结果中。","Case %s: recorded event selected; contract gaps remain in this case's results.") % run.test_name

func _measured_recipe_digest() -> String:
	if level != "relocation": return S.design_signature(design)
	var measured: Array = []
	for run: LayoutRun in runs: measured.append([run.test_name,run.recipe_signature])
	return JSON.stringify({"model":S.MODEL_VERSION,"orders":measured}).sha256_text()

func _open_core_review() -> void:
	if not LayoutChapter.completed().has("mixed"): return
	if not level.is_empty():
		LayoutChapter.store_draft(level,design)
		PlaytestData.level_exited(&"chapter_4",StringName(level))
	TaskNavigation.from_tree = false
	preload("res://experiments/candidate_session/navigation_intent.gd").pending_review = "core"
	get_tree().call_deferred("change_scene_to_file","res://src/ui/prototype_hub.tscn")
func _select_trace(index: int) -> void:
	if index < 0 or index >= runs.size(): return
	case_index=index
	var active: LayoutRun = runs[index]
	source_view.show()
	source_view.configure(active.source_map,C.cases(level)[index].records,_l("此轮实际源地址","Source addresses in this run")+(_l(" · 历史结果"," · previous run") if stale else ""))
	source_view.show_transfers(active.events)
	copy_view.hide()
	if level == "relocation": call_deferred("_rebuild_tools")
	trace_list.clear(); trace_indices.clear()
	var run: LayoutRun = runs[index]
	for event_index: int in range(run.events.size()):
		var event: SimulationEvent = run.events[event_index]
		if trace_filter == 1 and event.kind not in [&"fill",&"write",&"allocate",&"release",&"error"]: continue
		if trace_filter == 2 and event.kind not in [&"allocate",&"release",&"error"]: continue
		if trace_filter == 3 and event.kind not in [&"output",&"error"]: continue
		trace_indices.append(event_index)
		var phase: String = {"prepare":_l("准备","Prepare"),"query":_l("查询","Query"),"output":_l("输出","Output")}.get(event.details.get("stage",""),"")
		var action: String = {"lookup":_l("查缓存","Lookup"),"fill":_l("搬回一行","Fill line"),"read":_l("读取值","Read value"),"compute":_l("计算","Compute"),"write":_l("写入副本","Write copy"),"allocate":_l("分配空间","Allocate"),"release":_l("释放空间","Release"),"evict":_l("替换缓存行","Evict line"),"output":_l("交付结果","Output"),"error":_l("停止：错误","Stop: error")}.get(String(event.kind),String(event.kind))
		var address: String = "@%d"%event.address if event.address >= 0 else _l("无物理地址", "no physical address")
		trace_list.add_item("%d · %s · %s · %s · %d B" % [event.cycle,phase,action,address,int(event.details.get("bytes",0))])
	if not trace_indices.is_empty():
		trace_list.select(0)
		_trace_selected(0,false)
	PlaytestData.record_trace_action(&"chapter_4",StringName(level),&"case_selected")
func _trace_selected(index: int, inspect: bool = true) -> void:
	if case_index < 0 or case_index >= runs.size() or index < 0 or index >= trace_indices.size(): return
	var run: LayoutRun = runs[case_index]
	var event_index: int = trace_indices[index]
	if event_index < 0 or event_index >= run.events.size(): return
	if inspect: _show_evidence(false)
	var event: SimulationEvent = run.events[event_index]
	var history: String = _l(" · 历史结果", " · previous run") if stale else ""
	source_view.configure(run.source_map,C.cases(level)[case_index].records,_l("此轮实际源地址", "Source addresses in this run")+history)
	source_view.show_transfers(run.events)
	source_view.show(); copy_view.hide()
	# Clear the opposite region too. A logical identity may exist in both regions,
	# but only the event's physical address identifies the storage actually used.
	for view: Control in [source_view,copy_view]:
		view.selected_row = -1; view.selected_address = -1; view.selected_record = -1; view.selected_field = -1
		view.queue_redraw()
	if _address_in_map(event.address,run.source_map):
		source_view.highlight(event)
	elif event.address >= 0:
		var map: Dictionary = _scratch_at_event(run,event_index)
		if _address_in_map(event.address,map):
			var last_record: int = int(map.first_record)
			for cell: Dictionary in map.cells: last_record=maxi(last_record,int(map.first_record)+int(cell.record))
			copy_view.configure(map,C.cases(level)[case_index].records,_l("这一批实际复制到的临时区", "Actual scratch addresses for this batch")+" · #%d–%d"%[map.first_record,last_record]+history)
			copy_view.highlight(event); copy_view.show(); source_view.hide()
	PlaytestData.record_trace_action(&"chapter_4",StringName(level),&"step")

func _address_in_map(address: int, map: Dictionary) -> bool:
	return address >= 0 and not map.is_empty() and address >= int(map.get("base",0)) and address < int(map.get("base",0))+int(map.get("bytes",0))

func _scratch_at_event(run: LayoutRun, event_index: int) -> Dictionary:
	# Batches reuse an address range. Resolve the actual allocation preceding this
	# event, including for evictions which have no logical record/field identity.
	var active: Dictionary = {}
	for at: int in range(event_index+1):
		var event: SimulationEvent = run.events[at]
		if event.kind == &"allocate":
			active = {}
			for map: Dictionary in run.scratch_maps:
				if int(map.get("base",-1)) == event.address and int(map.first_record) == int(event.details.get("record",-1)):
					active = map
					break
		elif event.kind == &"release" and at < event_index: active = {}
	return active

func _hint_request() -> void:
	PlaytestData.record_hint_action(&"chapter_4",StringName(level),mini(3,hint_tier+1),&"request")
	if hint_tier == 0: _hint_advance(); return
	confirmation.dialog_text=_l("下一层会揭示局部分组关系。是否继续？","The next tier reveals part of a grouping. Continue?") if hint_tier==1 else _l("将显示完整参考方案，只读且不会写入你的布局。是否继续？","Show the complete reference on a read-only canvas? Your layout stays intact.")
	confirmation.popup_centered(Vector2i(570,180))
func _hint_advance() -> void:
	hint_tier=mini(3,hint_tier+1)
	PlaytestData.record_hint(&"chapter_4",StringName(level),hint_tier)
	if is_instance_valid(hint_layer): hint_layer.free()
	hint_layer=PanelContainer.new(); hint_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); add_child(hint_layer)
	# A full-screen reading layer: Yi's opening line steps aside instead of covering its controls.
	preload("res://src/ui/guide_stage.gd").mark_blocker(hint_layer)
	var margin := MarginContainer.new(); hint_layer.add_child(margin)
	for side: String in ["left","right","top","bottom"]: margin.add_theme_constant_override("margin_"+side,36)
	var column := VBoxContainer.new(); column.add_theme_constant_override("separation",20); margin.add_child(column)
	column.add_child(_label(_l("提示 %d · ","Hint %d · ") % hint_tier+_l("独立只读画布","Independent read-only canvas")))
	_button(column,_l("回到自己的方案","Return to my design"),func() -> void: hint_layer.hide())
	var clues: Array = [
		_l("追踪一条查询：每次带回的四格里，几格真的用到了？","Follow a query: how many of the four fetched cells are used?"),
		_l("让同一次查询会一起使用的字段靠近。复制题还要先比较重复次数和准备时间。","Keep fields used together near each other. For copying, compare repetition count against preparation time."),
		_l("这只是一个有效方案，分组、顺序和批量仍可能有别的解法。","This is one valid design; other groupings, orders and batch sizes can work.")]
	match level:
		"fields":
			clues[1] = _l("本单只求温度。看相邻记录的温度是否落在同一次 16 B 搬运里；全部字段仍须保留。","Only temperature is summed. Can neighboring temperatures share a 16 B transfer? Keep every field.")
		"records":
			clues[0] = _l("这次只抽查几条记录，却要每条的四个字段。沿一条记录找齐四格，需要搬回几行？","Only a few records are inspected, but all four fields are needed. How many lines bring back one whole record?")
			clues[1] = _l("先看同一条记录的四个字段是否相邻。上一关节省整列读取的布局，可能让一次抽查跑更多趟。","Check whether one record's four fields are neighbors. A layout that saved full-column reads may make a record inspection fetch more lines.")
		"hot_cold":
			clues[0] = _l("分别追踪常用的温度、告警与偶尔抽查的编号、电量。哪类搬运占了大头？","Trace frequent temperature/alarm reads and occasional ID/battery inspections separately. Which accounts for more transfers?")
			clues[1] = _l("先只改分组，把同一次常用查询需要的字段放近；测量后再只改每块记录数，比较两单。","First change only groups to place frequently co-read fields nearby. Measure, then change only records per block and compare both cases.")
		"relocation":
			clues[0] = _l("两单源数据相同，A 只查一次，B 反复八次。各自省下的查询时间，够付准备时间吗？","Both cases share the source layout; A queries once, B eight times. Does each case save enough query time to repay preparation?")
			clues[1] = _l("订单 A、B 可以各选方案。先保持布局不动，对照直接读取与复制的准备、查询周期；不要只看查询变快。","A and B can use separate designs. Hold the layout fixed and compare direct reads with copying, counting preparation and query cycles together.")
		"batches":
			clues[0] = _l("先看一次复制申请多少字节，是否超过 48 B。除了缩小每批条数，还能少复制哪些查询不用的字段？","Compare the copy allocation with 48 B. Besides reducing batch size, which fields do the queries never need copied?")
			clues[1] = _l("保留源数据的全部字段；临时副本只需满足查询。先只改复制字段，再只改批量，并核对第 17 条所在的末批。","Keep all source fields; scratch only needs to serve the queries. Change copied fields first, then batch size, checking the tail containing record 17.")
		"mixed":
			clues[0] = _l("同一方案要兼顾反复统计与稀疏抽查。分别看两单的准备、查询和搬运，哪一单先碰到目标？","One design serves repeated scans and sparse inspections. Compare preparation, queries and traffic in each case. Which reaches its limit first?")
			clues[1] = _l("先只改复制哪些字段，核对两种查询都仍正确；再试批量。主目标达标后，可分别用命名方案追求低流量或小临时区。","Change only the copied fields and verify both queries, then try batch size. After the main targets pass, use named designs to pursue lower traffic or smaller scratch separately.")
	column.add_child(_label(clues[hint_tier-1],true))
	if hint_tier>=1:
		var ref: Dictionary = C.reference_solution(level)
		if level == "relocation": ref=ref.orders[["A","B"][case_index]]
		var sc := ScrollContainer.new(); sc.size_flags_vertical=Control.SIZE_EXPAND_FILL; column.add_child(sc)
		var view := Memory.new(); sc.add_child(view)
		view.configure(R.mapping(ref.recipe if hint_tier==3 else R.record_major(),2 if hint_tier<3 else C.cases(level)[case_index].records.size(),0,C.cases(level)[case_index].queries[0].fields if hint_tier==2 else [0,1,2,3]),C.cases(level)[case_index].records,_l("局部关系（只显示两条）","Partial relation (two records)") if hint_tier==2 else _l("原始记录 · 先看同一次查询需要谁","Original records · what does one query need?") if hint_tier==1 else _l("完整分组与顺序","Complete grouping and order"))
		if hint_tier==3 and C.IDS.find(level)>=3:
			var fields: Array[String] = []
			for f: int in ref.copy_fields: fields.append(_field(f))
			column.add_child(_label((_l("直接读取源数据","Read source directly") if ref.strategy == "direct" else _l("复制：","Copy: ")+" + ".join(fields))+(_l(" · 每批 %d 条"," · %d records / batch") % int(ref.batch) if ref.strategy == "batch" else _l(" · 整批整理"," · full copy") if ref.strategy == "full" else ""),true))
	if hint_tier<3: _button(column,_l("请求下一层","Request next tier"),_hint_request)
func _leave() -> void:
	if not level.is_empty():
		LayoutChapter.store_draft(level,design)
		PlaytestData.level_exited(&"chapter_4",StringName(level))
	get_tree().call_deferred("change_scene_to_file","res://src/campaign/task_tree.tscn")
func _leave_to_lab() -> void:
	if not level.is_empty():
		LayoutChapter.store_draft(level,design)
		PlaytestData.level_exited(&"chapter_4",StringName(level))
	get_tree().call_deferred("change_scene_to_file","res://src/ui/prototype_hub.tscn")
func _input(event: InputEvent) -> void:
	# Native tooltip popups must not consume the Hint/workbench's first Escape.
	if event is InputEventKey and event.keycode == KEY_ESCAPE: _unhandled_key_input(event)
func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo: return
	if is_instance_valid(WindowMode.settings_layer): return
	if is_instance_valid(score_window) and score_window.visible: return
	if event.keycode == KEY_ESCAPE:
		var modal: Window = get_window().get_last_exclusive_window()
		if modal != null and modal != get_window() and modal.visible: return
		if PlaytestData._feedback_visible or completion.visible: return
	if event.keycode == KEY_ESCAPE and is_instance_valid(hint_layer) and hint_layer.visible: hint_layer.hide(); get_viewport().set_input_as_handled(); return
	if event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if level.is_empty(): _leave_to_lab()
		else: _leave()
		return
	var focus: Control = get_viewport().gui_get_focus_owner()
	if focus is LineEdit or focus is TextEdit: return
	if event.is_command_or_control_pressed() and event.keycode == KEY_Z: _undo(event.shift_pressed); get_viewport().set_input_as_handled()
	elif event.ctrl_pressed and event.keycode == KEY_Y: _undo(true); get_viewport().set_input_as_handled()
func _panel(id: String, caption: String, at: Vector2, dimensions: Vector2) -> FloatingInstrumentPanel:
	var panel := Instrument.new(); panel.custom_minimum_size=Vector2(280,190); panel.setup(StringName(id),caption)
	panel.position=at; panel.size=dimensions; workspace.add_child(panel); panels[id]=panel
	panel.close_requested.connect(func(_id: StringName) -> void: _close_workspace_panel(id))
	panel.focus_requested.connect(func(_id: StringName) -> void: workspace.move_child(panel,-1))
	call_deferred("_settle",panel,dimensions)
	return panel
func _settle(panel: FloatingInstrumentPanel, dimensions: Vector2) -> void:
	await get_tree().process_frame; await get_tree().process_frame
	if is_instance_valid(panel): panel.size=dimensions; panel.fit_to_parent()
func _toggle(id: String, force: bool = false) -> void:
	if not panels.has(id): return
	if id == "tools":
		_show_editing()
		return
	if id == "trace":
		_show_editing(panels.trace.should_hide_on_toggle() and not force)
		return
	if id == "memory":
		if panels.memory.should_hide_on_toggle() and not force: _show_editing()
		elif runs.is_empty(): _show_editing(true)
		else:
			_show_evidence()
		return
	if id == "mission" and panels.mission.should_hide_on_toggle() and not force:
		_show_editing()
		return
	panels[id].visible = force or not panels[id].should_hide_on_toggle()
	if id == "mission" and panels[id].visible:
		inspecting_evidence = false
		panels.memory.show(); _refresh_memory()
	if panels[id].visible and id in ["tools","mission","trace"]:
		for other: String in ["tools","mission","trace"]:
			if other != id: panels[other].hide()
	if panels[id].visible: panels[id].show_instrument()
	if panels[id].visible and panels[id].minimized: panels[id].set_minimized(false)
	if panels[id].visible: workspace.move_child(panels[id],-1); panels[id].fit_to_parent(); PlaytestData.record_tool_opened(&"chapter_4",StringName(level),StringName(id))
	call_deferred("_layout_stage")
func _box(panel: FloatingInstrumentPanel) -> VBoxContainer:
	var scroll := ScrollContainer.new(); scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_AUTO if panel.instrument_id in [&"memory", &"manual"] else ScrollContainer.SCROLL_MODE_DISABLED; panel.content_host.add_child(scroll)
	var box := VBoxContainer.new(); box.size_flags_horizontal=Control.SIZE_EXPAND_FILL; box.add_theme_constant_override("separation",12); scroll.add_child(box); return box
func _label(text: String, wrap: bool = false) -> Label:
	var label := Label.new(); label.text=text; label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART if wrap else TextServer.AUTOWRAP_OFF; return label
func _button(parent: Node, text: String, action: Callable) -> Button:
	var button := Button.new(); button.text=text; button.custom_minimum_size.y=36; button.pressed.connect(action); parent.add_child(button); return button
func _option(parent: Node, values: Array, selected: int, action: Callable) -> OptionButton:
	var option := OptionButton.new(); parent.add_child(option)
	for value: String in values: option.add_item(value)
	option.select(selected); option.item_selected.connect(action); return option
func _l(zh: String, en: String) -> String: return zh if Localization.current_locale().begins_with("zh") else en
func _field(index: int) -> String: return _l(Memory.NAMES[index],Memory.EN_NAMES[index])

func flush_workspace() -> void:
	if not level.is_empty(): LayoutChapter.store_draft(level,design)

func _refresh_journey_context() -> void:
	if is_instance_valid(journey_context):
		journey_context.set_task(&"chapter_4", StringName(level), Localization.current_locale() == "en", LayoutChapter.completed().has(level))

func _score_candidates() -> Array[Dictionary]:
	var candidates: Array[Dictionary] = [{"id":"current","title":_l("当前草稿","Current draft"),"design":design.duplicate(true)}]
	if LayoutChapter.completed().has(level):
		candidates.append({"id":"best","title":_l("已达标最快方案","Fastest passing design"),"design":LayoutChapter.completed()[level].duplicate(true)})
	var saved: Dictionary = LayoutChapter.named().get(level,{})
	for key: String in saved:
		candidates.append({"id":"named:"+key,"title":key,"design":saved[key].duplicate(true)})
	if not personal_challenge.is_empty() and personal_challenge.level == level and personal_challenge.mode == _challenge_current_mode():
		candidates.append({"id":"challenge","title":_l("目标：","Target: ")+personal_challenge.title,"design":personal_challenge.row.design.duplicate(true)})
	return candidates

func _open_scoreboard() -> void:
	if level.is_empty() or completion.visible or is_instance_valid(hint_layer) and hint_layer.visible: return
	if not _challenge_context_is_current(): return
	_refresh_challenge_target()
	if not is_instance_valid(score_window):
		score_window = ScoreWindow.new()
		score_window.name = "LayoutScoreWindow"
		score_window.level_id = level
		score_window.restore_requested.connect(_restore_scored_design)
		score_window.challenge_requested.connect(_set_personal_challenge)
		score_window.save_requested.connect(_save_score_design)
		score_window.share_requested.connect(_share_score_design)
		score_window.import_requested.connect(_inspect_challenge_code)
		score_window.import_target_requested.connect(_import_challenge_target)
		score_window.clear_challenge_requested.connect(_clear_personal_challenge)
		score_window.share_target_requested.connect(_share_personal_challenge)
		score_window.dismissed.connect(func() -> void: score_button.grab_focus())
		add_child(score_window)
	_update_challenge_controls()
	score_window.refresh(_score_candidates())
	score_window.popup_centered(Vector2i(mini(1040,int(size.x)-40),mini(560,int(size.y)-60)))
	score_window.close_button.grab_focus()

func _restore_scored_design(value: Dictionary) -> void:
	if not _challenge_context_is_current(): return
	if not LayoutChapter.valid(level,value): return
	_remember()
	design = LayoutChapter.normalize(value)
	_changed()
	_toggle("tools",true)
	score_button.grab_focus()

func _save_score_design(value: String) -> void:
	if not _challenge_context_is_current(): return
	var saved: Dictionary = LayoutChapter.named().get(level,{})
	var existing: bool = saved.has(value)
	if value.is_empty() or existing and LayoutChapter.normalize(saved[value]) != LayoutChapter.normalize(design):
		score_window.note.text = _l("请使用一个新的方案名，已有副本会保留。","Choose a new design name; existing copies are kept.")
		return
	# A failed disk write retains the named recipe in memory. Permit retrying
	# that exact copy without replacing a differently edited design.
	if not existing and not LayoutChapter.save_named(level,value,design):
		score_window.note.text = _l("未能保存：检查名称与方案数量（最多 24 个）。","Could not save: check the name and design limit (24).")
		return
	if not GameMode.is_test_mode() and not GlobalSave.save_game():
		# Release our exclusive window before opening the existing save-recovery
		# dialog. Keep the in-memory design available for retry/rescue export.
		score_window.hide()
		status.text = _l("方案仍在内存中，写入失败；请重试保存或导出恢复副本。","Design remains in memory; writing failed. Retry saving or export recovery.")
		GlobalSave._show_save_failure()
		return
	score_window.name_edit.clear()
	score_window.refresh(_score_candidates())
	score_window.note.text = _l("方案已保留。修改当前草稿不会改变这个副本。","Design kept. Editing the current draft will not change this copy.")
	call_deferred("_rebuild_tools")

func _set_personal_challenge(row: Dictionary, objective: String) -> void:
	if not _challenge_context_is_current() or not row.get("design") is Dictionary: return
	if row.get("id") == "challenge" and not personal_challenge.is_empty():
		# Keeping/retrying the active target preserves its exact original objective,
		# regardless of the table's current sort selection.
		var retained: Dictionary = ChallengeCode.inspect(String(personal_challenge.code),level)
		if retained.get("ok",false): _pin_challenge(retained,String(personal_challenge.title))
		else: status.text = _challenge_error(retained)
		return
	# Recompute from the recipe; copied table metrics are presentation only.
	var encoded: Dictionary = ChallengeCode.encode(level,row.design,objective)
	if not encoded.get("ok",false):
		status.text = _challenge_error(encoded)
		return
	_pin_challenge(encoded,str(row.get("title","")))

func _show_challenge_result() -> void:
	if challenge_mode != _challenge_current_mode(): return
	_refresh_challenge_target()
	if personal_challenge.is_empty() or personal_challenge.level != level: return
	var objective: String = personal_challenge.objective
	var target: Dictionary = personal_challenge.row
	var candidates: Array[Dictionary] = [{"id":"current","title":"","design":design}]
	var scored: Array[Dictionary] = Scoreboard.build_rows(level,candidates,objective)
	if scored.is_empty(): return
	var actual: Dictionary = scored[0]
	var text: String
	if actual.condition_id != target.condition_id:
		text = _l("条件已变，请重新选择挑战成绩。","Conditions changed; select a challenge result again.")
	elif not actual.eligible:
		text = _l("挑战未达成：先让全部订单达标。","Challenge unfinished: meet every case's targets first.")
	else:
		var key: String = "peak" if objective == "space" else objective
		var difference: int = int(actual[key])-int(target[key])
		var metric: String = {"cycles":_l("周期","cycles"),"traffic":_l("RAM 字节","RAM bytes"),"space":_l("临时字节","scratch bytes")}[objective]
		text = (_l("挑战成功","Challenge beaten") if difference < 0 else _l("与目标持平","Target tied") if difference == 0 else _l("继续改进","Keep improving"))
		text += " · %s: %d → %d (%+d)" % [metric,target[key],actual[key],difference]
	var label: Label = _label(text,true)
	label.name = "LayoutChallengeResult"
	results.add_child(label)
	status.text = text

func _challenge_current_mode() -> StringName:
	return &"test" if GameMode.is_test_mode() else &"game"

func _challenge_context_is_current() -> bool:
	if challenge_mode == _challenge_current_mode(): return true
	if is_instance_valid(score_window): score_window.hide()
	status.text = _l("模式已改变；请重新进入本任务后再比较方案。","Mode changed. Reopen this task before comparing designs.")
	score_button.grab_focus()
	return false

func _load_personal_challenge() -> void:
	challenge_mode = _challenge_current_mode()
	var stored: Dictionary = LayoutChapter.challenge_store.read_target(level,challenge_mode)
	challenge_entry = stored.get("entry",{}).duplicate(true)
	challenge_storage_message = _challenge_storage_text(stored,false)
	_refresh_challenge_target()

func _refresh_challenge_target() -> void:
	personal_challenge.clear()
	challenge_state = "none"
	if not challenge_entry.is_empty():
		var inspected: Dictionary = ChallengeCode.inspect(String(challenge_entry.code),level)
		challenge_state = "active" if inspected.get("ok",false) else "stale"
		if inspected.get("ok",false):
			personal_challenge = {
				"row":inspected.row.duplicate(true), "objective":inspected.challenge.objective,
				"level":level, "mode":challenge_mode, "code":inspected.code,
				"title":str(challenge_entry.get("title",_l("个人目标","Personal target"))),
			}
	_update_challenge_controls()

func _update_challenge_controls() -> void:
	score_button.text = _l("我的方案榜 · 挑战中","My rankings · challenge") if challenge_state == "active" else _l("我的方案榜 · 旧目标","My rankings · old target") if challenge_state == "stale" else _l("我的方案榜","My design rankings")
	score_button.tooltip_text = ""
	var target_info: Dictionary = {
		"state":challenge_state, "title":str(challenge_entry.get("title","")),
		"objective":str(personal_challenge.get("objective","")),
		"code":str(challenge_entry.get("code","")), "row":personal_challenge.get("row",{}).duplicate(true),
		"storage_message":challenge_storage_message,
	}
	if not personal_challenge.is_empty():
		var metric: String = "peak" if personal_challenge.objective == "space" else String(personal_challenge.objective)
		score_button.tooltip_text = "%s · %s: %d" % [personal_challenge.title,_challenge_objective_name(personal_challenge.objective),personal_challenge.row[metric]]
	elif challenge_state == "stale":
		score_button.tooltip_text = _l("旧目标的计算条件已失效。可以保留原挑战码或重新选择目标。","The stored target is incompatible. Keep its original code or choose a new target.")
	if is_instance_valid(score_window): score_window.set_target_state(target_info)

func _challenge_objective_name(objective: String) -> String:
	return {
		"cycles":_l("总周期","Total cycles"),
		"traffic":_l("RAM 字节","RAM bytes"),
		"space":_l("临时峰值字节","Peak scratch bytes"),
	}.get(objective,"")

func _share_score_design(row: Dictionary, objective: String) -> void:
	if not _challenge_context_is_current() or not row.get("design") is Dictionary: return
	var encoded: Dictionary = ChallengeCode.encode(level,row.design,objective)
	if not encoded.get("ok",false):
		score_window.note.text = _challenge_error(encoded)
		return
	score_window.show_code(encoded.code,_challenge_preview(encoded))

func _share_personal_challenge() -> void:
	if not _challenge_context_is_current() or challenge_entry.is_empty(): return
	var inspected: Dictionary = ChallengeCode.inspect(String(challenge_entry.code),level)
	var message: String = _challenge_preview(inspected) if inspected.get("ok",false) else _l("原挑战码已保留；当前条件不兼容，不能用旧成绩比较。","Original code retained. Its conditions are incompatible; old results cannot be compared.")
	score_window.show_code(String(challenge_entry.code),message)

func _inspect_challenge_code(code: String) -> void:
	if not _challenge_context_is_current(): return
	var inspected: Dictionary = ChallengeCode.inspect(code,level)
	score_window.show_import_result({
		"ok":inspected.get("ok",false),
		"message":_l("本机复测：%s · 全部订单达标。","Locally remeasured: %s · all cases pass.") % C.title(level) if inspected.get("ok",false) else _challenge_error(inspected),
		"code":inspected.get("code",""), "row":inspected.get("row",{}),
		"objective":inspected.get("challenge",{}).get("objective",""),
	})

func _import_challenge_target(code: String) -> void:
	if not _challenge_context_is_current(): return
	# Confirming checks again, so editing code after preview cannot pin old data.
	var inspected: Dictionary = ChallengeCode.inspect(code,level)
	if not inspected.get("ok",false):
		_inspect_challenge_code(code)
		return
	_pin_challenge(inspected,_l("导入挑战","Imported challenge"))

func _pin_challenge(inspected: Dictionary, target_title: String) -> void:
	var clean_title: String = target_title.strip_edges().left(40)
	if clean_title.is_empty(): clean_title = _l("个人目标","Personal target")
	# Titles from local named designs remain local. Controls cannot enter storage.
	for index: int in clean_title.length():
		var character: int = clean_title.unicode_at(index)
		if character < 32 or character >= 127 and character <= 159:
			clean_title = _l("个人目标","Personal target")
			break
	var stored: Dictionary = LayoutChapter.challenge_store.pin(level,challenge_mode,String(inspected.code),clean_title)
	challenge_entry = {"code":String(inspected.code),"title":clean_title}
	challenge_storage_message = _challenge_storage_text(stored,true)
	_refresh_challenge_target()
	if is_instance_valid(score_window): score_window.hide()
	status.text = _l("挑战目标：%s。修改后运行全部订单。","Challenge target: %s. Edit, then run all cases.") % clean_title
	if not challenge_storage_message.is_empty(): status.text += " " + challenge_storage_message
	score_button.grab_focus()

func _clear_personal_challenge() -> void:
	if not _challenge_context_is_current(): return
	var stored: Dictionary = LayoutChapter.challenge_store.clear(level,challenge_mode)
	if not stored.get("ok",false):
		challenge_storage_message = _l("目标未移除；存储受保护或写入失败，请重试。","Target remains; storage is protected or writing failed. Retry.")
		_update_challenge_controls()
		return
	challenge_entry.clear()
	challenge_storage_message = _challenge_storage_text(stored,false)
	_refresh_challenge_target()
	score_window.refresh(_score_candidates())
	score_window.note.text = _l("挑战目标已移除，方案与成果仍保留。","Target removed. Designs and completed work are kept.")

func _challenge_storage_text(stored: Dictionary, temporary: bool) -> String:
	var storage_status: String = str(stored.get("status","ready"))
	if storage_status == "read_only":
		return _l("目标仅本次停留有效；原挑战文件受保护，未被覆盖。","Target is active for this visit only; the protected challenge file was not overwritten.") if temporary else _l("挑战文件受保护，无法写入；原文件已保留。","Challenge storage is protected and cannot be written; the original file is preserved.")
	if storage_status == "write_failed" or temporary and not stored.get("ok",false):
		if temporary:
			return _l("目标仅本次停留有效；保存失败。在方案榜选择目标行，点「保留目标」重试。","Target is active for this visit only; saving failed. Select its row in rankings and choose Keep target to retry.")
		return _l("上次目标变更未保存；这里显示此前保存的目标。","The last target change was not saved; this is the previously saved target.") if not stored.get("entry",{}).is_empty() else _l("上次目标未能保存；当前没有已保存目标。","The last target could not be saved; no target was saved.")
	if challenge_mode == &"test":
		return _l("测试目标仅在本次启动中保留。","Test targets are kept only until the game closes.")
	return _l("目标已保存。","Target saved.") if temporary else ""

func _challenge_preview(inspected: Dictionary) -> String:
	var row: Dictionary = inspected.row
	return _l("%s · 目标：%s\n本机复测：%d 周期 · RAM %d B · 临时峰值 %d B。全部订单达标。",
		"%s · Objective: %s\nLocally remeasured: %d cycles · RAM %d B · peak scratch %d B. All cases pass.") % [
		C.title(String(inspected.task)),_challenge_objective_name(String(inspected.challenge.objective)),
		row.cycles,row.traffic,row.peak]

func _challenge_error(result: Dictionary) -> String:
	match str(result.get("reason","format")):
		"size": return _l("挑战码太长，最多 4096 字节。","Challenge code is too long; maximum 4096 bytes.")
		"version": return _l("此挑战码版本尚不支持，请使用相同版本的游戏。","This challenge-code version is unsupported. Use the matching game version.")
		"wrong_task": return _l("此挑战属于「%s」；请先进入该任务再导入。","This challenge belongs to “%s”. Open that task before importing.") % C.title(str(result.get("task","")))
		"model", "condition": return _l("计算模型或订单条件已改变，无法比较此挑战。","The model or case conditions changed; this challenge cannot be compared.")
		"ineligible": return _l("本机复测未满足全部订单要求，不能设为挑战目标。","Local remeasurement did not meet every case's requirements; this cannot be a target.")
		"objective": return _l("挑战目标类型不受支持。","The challenge objective is unsupported.")
		"task": return _l("挑战码中的任务不受支持。","The challenge task is unsupported.")
		"recipe": return _l("挑战配方不完整或超出合法范围。","The challenge recipe is incomplete or outside the allowed bounds.")
		_: return _l("挑战码格式无效；请完整复制游戏生成的代码。","Invalid challenge code. Copy the complete code generated by the game.")
