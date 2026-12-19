extends SceneTree
const M = preload("res://experiments/service_plan/model.gd")
const EP = preload("res://experiments/service_plan/event_presenter.gd")
var checks: int = 0
var failures: Array[String] = []
func _init() -> void: call_deferred("run")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures.append(message); push_error(message)

func grouped(slots: int = 1, count: int = 1) -> Dictionary:
	var plan: Dictionary = M.initial_plan(); plan.slots = slots; plan.groups = []
	for stream: int in 4:
		for start: int in range(0, 6, count):
			var group: Array = []
			for step: int in range(start, mini(6, start + count)): group.append(stream * 6 + step)
			plan.groups.append(group)
	return plan

func independent(representations: Array) -> Dictionary:
	var states: Array = []; var outputs: Array = []
	for stream: int in 4:
		var q: bool = str(representations[stream]).ends_with("8"); var state: Array[float] = []
		for j: int in 8:
			var k: int = 0 if stream < 2 else j
			var value: float = float((stream * 5 + k * 3) % 13 - 6) / 12.0
			state.append(roundf(value * 127.0) / 127.0 if q else value)
		for step: int in 6:
			var score: float = 0.0
			for j: int in 8:
				var k: int = 0 if stream < 2 else j
				var x: float = float(((stream + 2) * (k * 7 + 5) + step * (k + 3) * 11) % 31 - 15) / 15.0
				var value: float = 0.65 * state[j] + 0.35 * x
				state[j] = roundf(value * 127.0) / 127.0 if q else value
				score += [0.83, -0.41, 0.17, 0.06, -0.29, 0.71, -0.13, 0.37][j] * state[j]
			outputs.append(score)
		states.append(state.duplicate())
	return {"states": states, "outputs": outputs}

func audit(trace: RefCounted) -> void:
	var time: int = 0; var traffic: int = 0; var measured_peak: int = 0; var store: Array = []; var live: Dictionary = {}; var lru: Array = []; var flush: int = 0
	for event: RefCounted in trace.events:
		check(event.cycle == time and event.duration >= 0, "Contiguous deterministic event times"); time += event.duration
		var d: Dictionary = event.details
		if event.kind == &"initial_store": store = d.records.duplicate(true)
		if event.kind in [&"weight_read", &"group_read", &"state_read", &"state_write", &"output"]:
			traffic += d.bytes; check(event.duration == ceili(float(d.bytes) / 4.0), "Actual transferred byte cost")
		if event.kind == &"state_read": check(d.encoded == M.record(store[d.stream]), "Reads latest physical persisted bytes")
		if event.kind == &"decode":
			live[d.stream] = d.state.duplicate()
			measured_peak = maxi(measured_peak, trace.metrics.workspace_bytes + live.size() * 64 + store[d.stream].size() + 2)
		if event.kind == &"encode":
			measured_peak = maxi(measured_peak, trace.metrics.workspace_bytes + live.size() * 64 + d.encoded.size())
		if event.kind == &"state_write":
			check(d.state == live[d.stream], "Dirtywrite contains current numerical state")
			check(d.encoded[0] + 256 * d.encoded[1] == d.encoded.size() - 2, "Actual two-byte length directory")
			store[d.stream] = PackedByteArray(d.encoded.slice(2))
			check(M.unpack(store[d.stream], d.representation) == live[d.stream], "Every persisted codec write roundtrips")
			if d.reason == "flush": flush += 1
		if event.kind == &"eviction":
			check(lru[0] == d.stream and M.unpack(store[d.stream], trace.metrics.plan.representations[d.stream]) == live[d.stream], "LRU writes before eviction")
			lru.pop_front(); live.erase(d.stream)
		if event.kind == &"compute":
			check(d.before == live[d.stream], "Next recurrence consumes real resident state")
			live[d.stream] = d.after.duplicate(); lru.erase(d.stream); lru.append(d.stream)
			check(lru == d.lru and live.size() <= trace.metrics.plan.slots, "Actual finite LRU residency")
	check(flush == live.size() and flush == trace.metrics.flush_writes, "Finalflush covers all remaining dirty states")
	check(time == trace.metrics.total_cycles and traffic == trace.metrics.traffic_bytes, "Event resource sums")
	check(time == trace.metrics.request_cycles + trace.metrics.transfer_cycles + trace.metrics.compute_cycles + trace.metrics.commit_cycles + trace.metrics.codec_cycles, "No unexplained compute speed multiplier")
	check(measured_peak == trace.metrics.peak_bytes, "Peak independently rebuilt from actual resident and encoding buffers")
	check(trace.metrics.compute_cycles == 576 and trace.metrics.peak_bytes <= 512, "Same compute throughput and hard finite scratch")
	for stream: int in 4: check(M.unpack(store[stream], trace.metrics.plan.representations[stream]) == trace.metrics.final_states[stream], "Finalstates read from persisted bytes")

func check_group_shortcut(lab: Control, english: bool) -> void:
	var mac := OS.get_name() == "macOS"
	var modifier := "⌘" if mac else "Ctrl"
	var hint := ("%s-click groups" if english else "按住%s逐组选中") % modifier
	var groups: ItemList = lab.group_list
	check(lab.group_selection.text.contains(hint),"Initial group hint names the platform modifier: "+hint)
	for index: int in [0,1]:
		var at := groups.get_global_transform_with_canvas() * groups.get_item_rect(index).get_center()
		for down: bool in [true,false]:
			var event := InputEventMouseButton.new()
			event.position = at; event.global_position = at
			event.button_index = MOUSE_BUTTON_LEFT; event.pressed = down
			event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
			event.meta_pressed = index == 1 and mac
			event.ctrl_pressed = index == 1 and not mac
			root.push_input(event,true)
			await process_frame
		if index == 0:
			check(groups.get_selected_items() == PackedInt32Array([0]),"Plain click selects the first group alone")
	check(groups.get_selected_items() == PackedInt32Array([0,1]) and not lab.merge_button.disabled,"Platform modifier-click retains two adjacent groups for joining")
	check(lab.group_selection.text.begins_with(("2 selected · " if english else "已选2组 · ") + hint),"Two-group hint retains the platform modifier: "+hint)

func run() -> void:
	check(M.reference_result() == independent(["raw64", "raw64", "raw64", "raw64"]), "Independent exact recurrence reference")
	for representation: String in M.REPRESENTATIONS:
		for stream: int in 4:
			var values: Array = M.initial(stream)
			for j: int in 8: values[j] = M.rounded(values[j], representation)
			check(M.unpack(M.pack(values, representation), representation) == values, "Actual bytes roundtrip " + representation)
	var baseline: Dictionary = M.initial_plan(); var resident: Dictionary = baseline.duplicate(true); resident.slots = 4
	var mixed: Dictionary = resident.duplicate(true); mixed.representations = ["rle8", "rle8", "raw64", "raw64"]
	var all8: Dictionary = resident.duplicate(true); all8.representations = ["raw8", "raw8", "raw8", "raw8"]
	var buffer_plan: Dictionary = grouped(2,4)
	buffer_plan.representations = all8.representations.duplicate()
	check(M.run(buffer_plan).metrics.peak_bytes == 490,"Two slots and four requests use 480 B plus a 10 B RAW8 record")
	buffer_plan.representations[0] = "rle64"
	var rejected_capacity: RefCounted = M.run(buffer_plan)
	check(rejected_capacity.metrics.error == "scratch_limit" and rejected_capacity.events.is_empty(),"Preflight reserves 76 B for RLE64 even when stream A compresses to one run")
	buffer_plan.groups = grouped(2,3).groups
	var measured_capacity: RefCounted = M.run(buffer_plan)
	check(measured_capacity.passed and measured_capacity.metrics.peak_bytes == 421,"Three requests fit: measured peak uses 408 B plus A's actual 13 B record, not the 76 B reserve")
	var lossless: Dictionary = resident.duplicate(true); lossless.representations = ["rle64", "rle64", "raw64", "raw64"]
	var rle64: Dictionary = resident.duplicate(true); rle64.representations = ["rle64", "rle64", "rle64", "rle64"]
	var rle8: Dictionary = all8.duplicate(true); rle8.representations = ["rle8", "rle8", "rle8", "rle8"]
	var cases: Dictionary = {"baseline": baseline, "grouped": grouped(), "grouped2": grouped(1, 2), "resident": resident, "lossless": lossless, "rle64": rle64, "mixed": mixed, "all8": all8, "rle8": rle8}
	for name: String in cases:
		var plan: Dictionary = cases[name]; var trace: RefCounted = M.run(plan)
		check(trace.passed, "Valid constructed plan executes " + name)
		check(trace.metrics.outputs == independent(plan.representations).outputs and trace.metrics.final_states == independent(plan.representations).states, "Independent represented recurrence " + name)
		var full: Dictionary = independent(["raw64", "raw64", "raw64", "raw64"])
		var max_score: float = 0.0; var max_state: float = 0.0
		for id: int in 24: max_score = maxf(max_score, absf(trace.metrics.outputs[id] - full.outputs[id]))
		for stream: int in 4:
			for j: int in 8: max_state = maxf(max_state, absf(trace.metrics.final_states[stream][j] - full.states[stream][j]))
		check(max_score == trace.metrics.max_error and max_state == trace.metrics.max_state_error, "Quality metrics independently recomputed")
		audit(trace); check(trace.canonical_signature() == M.run(plan).canonical_signature(), "Repeat run trace determinism")
		print("SERVICE ", name, " ", {"cycles": trace.metrics.total_cycles, "traffic": trace.metrics.traffic_bytes, "state_bytes": trace.metrics.state_read_bytes + trace.metrics.state_write_bytes, "firsts": trace.metrics.first_stream_cycles, "peak": trace.metrics.peak_bytes, "error": trace.metrics.max_error, "state_error": trace.metrics.max_state_error})
	for pattern: int in 256:
		var digits: int = pattern; var representations: Array = []
		for stream: int in 4:
			representations.append(M.REPRESENTATIONS[digits % 4]); digits = digits / 4
		var expected: Dictionary = independent(representations)
		for capacity: int in [1, 2, 4]:
			var variant: Dictionary = baseline.duplicate(true); variant.slots = capacity; variant.representations = representations.duplicate()
			var execution: RefCounted = M.run(variant)
			check(execution.passed and execution.metrics.outputs == expected.outputs and execution.metrics.final_states == expected.states, "All256 format combinations preserve represented recurrence across residency")
	var bad: Array[Dictionary] = []
	var plan: Dictionary = M.move(baseline, 4, -4); bad.append(plan)
	plan = baseline.duplicate(true); plan.groups[0][0] = 1; bad.append(plan)
	plan = baseline.duplicate(true); plan.groups.pop_back(); bad.append(plan)
	plan = M.merge(M.merge(M.merge(resident, 0), 0), 0); bad.append(plan)
	plan = baseline.duplicate(true); plan.slots = 1.5; bad.append(plan)
	for invalid: Dictionary in bad:
		var rejected: RefCounted = M.run(invalid); check(not rejected.passed and rejected.events.is_empty(), "Invalid dependency/schema/scratch rejected before events")
	check(M.split(M.merge(baseline, 0), 0, 1) == baseline, "Player merge/split reversible")
	var exact_group: RefCounted = M.run(grouped()); var exact_resident: RefCounted = M.run(resident)
	check(M.accepted(exact_group.metrics, 0) and M.accepted(M.run(grouped(1, 2)).metrics, 0) and not M.accepted(exact_resident.metrics, 0), "Different constructed throughput plans accepted")
	check(not M.accepted(exact_group.metrics, 1) and M.accepted(exact_resident.metrics, 1), "Grouping traffic winner is prompt response counterexample")
	check(M.accepted(M.run(mixed).metrics, 2) and M.accepted(M.run(all8).metrics, 2), "Mixed and uniform precision alternatives accepted")
	check(M.run(rle8).metrics.traffic_bytes > M.run(all8).metrics.traffic_bytes and M.run(rle8).metrics.total_cycles > M.run(all8).metrics.total_cycles, "Genuine RLE expansion and conversion overhead")
	var repeated: Array = []; repeated.resize(8); repeated.fill(0.25)
	check(M.pack(repeated, "rle8").size() < M.pack(repeated, "raw8").size(), "Actual repeated signedbyte compression benefit")
	check(M.accepted(M.run(lossless).metrics, 2), "Lossless mixed constructed alternative meets final task")
	check(not M.accepted(M.run(lossless).metrics, -1) and not M.accepted(M.run(lossless).metrics, 3), "Unknown task rejected")
	var zeroes: Array = [0.0, -0.0, 0.0, -0.0, 0.0, -0.0, 0.0, -0.0]
	check(M.pack(M.unpack(M.pack(zeroes, "rle64"), "rle64"), "raw64") == M.pack(zeroes, "raw64"), "WordRLE preserves signedzero actual IEEE bytes")
	check(not M.accepted(M.run(all8).metrics, 1), "Real Q8 errors reject exact quality contract")
	check(M.run(all8).metrics.max_error > 0.0 and M.run(all8).metrics.max_state_error > 0.0, "Actual persistent precision errors are nonzero")
	for english: bool in [false,true]:
		for source: Dictionary in [baseline,resident]:
			var trace: RefCounted = M.run(source)
			for event: RefCounted in trace.events:
				var data: Dictionary = event.to_dictionary(); var before: String = JSON.stringify(data)
				var text: String = EP.summary(data,english)
				check(text.contains(str(event.cycle)) and text.contains(str(event.duration)),"Summary preserves actual cycle and duration")
				if event.details.has("stream"): check(EP.title(data,english).begins_with(char(65+event.details.stream)),"Event row identifies recorded stream")
				if event.details.has("request_id"): check(EP.title(data,english).contains(char(65+event.details.request_id/6)+str(event.details.request_id%6)),"Request token comes from recorded request")
				if event.details.has("bytes"): check(text.contains(str(event.details.bytes)+" B"),"Summary preserves actual transferred bytes")
				if event.kind == &"state_write": check(text.contains(EP.reason(event.details,english)),"Eviction and final-flush writeback reasons remain distinct")
				if event.kind == &"state_hit": check(text.contains("Later computation" if english else "后续运算"),"Reuse does not claim whole-service zero cost")
				check(JSON.stringify(data) == before,"Formatting cannot mutate recorded evidence")
		check(EP.title({"kind":"future"},english) == ("Unknown event" if english else "未知事件"),"Unknown event has localized fallback")
		var missing: String = EP.summary({"kind":"state_write","details":{}},english)
		check(missing.contains("missing" if english else "未记录") and not missing.contains("0 B") and not missing.contains("RAW64"),"Missing evidence never gets invented values")
		check(EP.identity({"stream":-1}).is_empty() and EP.identity({"request_id":24}).is_empty() and EP.identity({"stream":0.5}).is_empty(),"Invalid identities never wrap to a valid stream")
	var campaign_before: String = JSON.stringify(root.get_node("LocalityChapter").completed_levels())
	root.content_scale_size = Vector2i(1280, 720); root.size = Vector2i(1280, 720)
	var lab: Control = load("res://experiments/service_plan/lab.tscn").instantiate(); root.add_child(lab)
	await process_frame; await process_frame
	check(lab.public_observation().measured.is_empty(), "Public observation never runs hidden candidate simulations")
	lab.run_current(); var record_before: String = JSON.stringify(lab.history[0])
	check(lab.response_chart.first_responses == [89,180,271,362],"Response chart uses measured per-stream cycles")
	check(not lab.response_chart.exceeds(3),"Task1 does not invent a response deadline")
	lab.response_chart.configure([89,415,741,1067],320,false)
	check(lab.response_chart.exceeds(1) and lab.response_chart.exceeds(3) and not lab.response_chart.exceeds(0),"Only measured late streams are marked")
	check(lab.response_chart.scale_cycles() == 1067,"Scale includes the latest actual response")
	lab.response_chart.configure([0,0,0,0],320,false)
	check(lab.response_chart.first_responses.is_empty(),"Missing execution cannot look like zero-latency success")
	lab.select_run(0)
	var write_row: TreeItem = lab.tree.get_root().get_first_child()
	while write_row != null and write_row.get_metadata(0).kind != "state_write": write_row = write_row.get_next()
	write_row.select(0); lab.tree.item_selected.emit()
	check(lab.detail.text.contains("A") and lab.detail.text.contains("66 B") and lab.detail.text.contains("淘汰"),"Selected first writeback exposes identity bytes and reason")
	lab.event_raw = true; lab.refresh_event_detail()
	check(lab.detail.text.contains('"encoded"') and lab.detail.text.contains('"state_write"'),"Raw view retains complete original event")
	var event_index: int = lab.selected_event_index
	lab.english = true; lab.build(); await process_frame; await process_frame
	check(lab.selected_event_index == event_index and lab.detail.text.contains('"encoded"'),"Language rebuild retains selected event and raw mode")
	lab.event_raw = false; lab.refresh_event_detail()
	check(lab.detail.text.contains("eviction") and lab.event_source.text == lab.measured_source.text,"Localized explanation and source follow same record")
	lab.english = false; lab.build(); await process_frame; await process_frame
	lab.task = 1; lab.select_run(0); await process_frame
	check(lab.response_chart.deadline == 320 and lab.response_chart.exceeds(3),"Current contract deadline is rendered against the recorded baseline")
	lab.task = 0; lab.select_run(0)
	var measured_firsts: Array = lab.history[0].metrics.first_stream_cycles.duplicate()
	lab.response_chart.toggle_play(); lab.response_chart._process(1.0)
	check(lab.response_chart.playing and lab.response_chart.playback_cycle > 0 and lab.response_chart.playback_cycle < 89,"Replay progresses through recorded time without inventing a response")
	lab.response_chart.step_response()
	check(not lab.response_chart.playing and lab.response_chart.playback_cycle == 89,"Step pauses at the next actual first response")
	ProjectSettings.set_setting("game/reduced_motion",true)
	lab.response_chart.toggle_play(); check(not lab.response_chart.playing,"Reduced motion does not start continuous animation")
	lab.response_chart.step_response(); check(lab.response_chart.playback_cycle == 180,"Reduced-motion stepping remains available")
	ProjectSettings.set_setting("game/reduced_motion",false)
	lab.response_chart.toggle_play(); lab.evidence_tabs.current_tab = 1; await process_frame
	check(not lab.response_chart.playing,"Hidden response tab pauses its animation")
	lab.evidence_tabs.current_tab = 0
	check(lab.history[0].metrics.first_stream_cycles == measured_firsts,"Playback never changes recorded metrics")
	lab.select_run(0)
	check(lab.status.text.contains("784") and lab.status.text.contains("2568"),"Baseline failure reports exact cycle and state-traffic excess")
	check(lab.measured_feedback(M.run(resident).metrics,0).contains("108"),"Cache residency reports its actual peak budget excess")
	check(lab.measured_feedback(M.run(all8).metrics,1).contains("误差"),"Exact-quality failure remains visible for quantized storage")
	check(lab.measured_feedback(M.run(lossless).metrics,2).contains("约束成立"),"Final-contract feedback makes no nonexistent next-task promise")
	check(lab.group_list.stream_mask([0,1,6,23]) == 11,"Group visual marks represent present streams, not only the first request")
	check(lab.group_list.stream_mask([12,13]) == 4 and lab.group_list.get_item_icon(0) != null,"Stream marks retain text labels and actual group membership")
	var payload: Dictionary = lab.group_list.drag_payload(4)
	var target_position: Vector2 = lab.group_list.get_item_rect(1).get_center()
	check(lab.group_list._can_drop_data(target_position,payload),"Own group can be dragged to another visible row")
	lab.group_list._drop_data(target_position,payload)
	check(lab.measured_source.text.contains("草稿与此记录不同") and lab.measured_source.text.contains("24组"),"Measured source identifies original groups after draft edit")
	check(lab.plan.groups[1] == [1] and lab.selected_group == 1,"Dragging moves the chosen whole group to the target index")
	check(JSON.stringify(lab.history[0]) == record_before,"Group dragging preserves recorded evidence")
	check(not lab.group_list._can_drop_data(target_position,payload),"Stale source label is refused after reorder")
	check(not lab.group_list._can_drop_data(target_position,{"service_group_source":0}),"Foreign drag payload is refused")
	lab.undo(); check(lab.plan == baseline,"Dragged edit can be undone")
	check(not lab.measured_source.text.contains("草稿与此记录不同"),"Undo clears only the draft-difference marker")
	lab.edit(M.merge(lab.plan, 0), 0); check(JSON.stringify(lab.history[0]) == record_before, "Editing group leaves measured history immutable")
	lab.undo(); check(lab.plan == baseline, "UI undo restores constructed plan")
	lab.redo(); check(lab.plan.groups[0].size() == 2, "UI redo restores merge")
	lab.run_current(); lab.active_trace.metrics.outputs[0] = 9876
	check(JSON.stringify(lab.history[0]) == record_before and lab.history[1].metrics.outputs[0] != 9876, "History deep copies mutable Trace")
	lab.selected_history = 0; lab.restore_history(); check(lab.plan == baseline, "Restore measured plan as new editable draft")
	lab.select_run(0); lab.pin_comparison()
	var pinned_before: String = JSON.stringify(lab.comparison_baseline)
	lab.plan = resident.duplicate(true); lab.run_current()
	check(lab.comparison_chart.rows[0].current-lab.comparison_chart.rows[0].baseline == -880 and lab.comparison_chart.rows[2].current-lab.comparison_chart.rows[2].baseline == 192,"Comparison exposes cycle savings and peak-space tradeoff")
	check(lab.comparison_chart.rows[0].baseline == 2204 and lab.comparison_chart.rows[0].current == 1324 and lab.comparison_chart.rows[2].current == 458,"Comparison cards use actual recorded metrics with separate units")
	check(JSON.stringify(lab.comparison_baseline) == pinned_before and JSON.stringify(lab.history[0]) == record_before,"Comparison copies evidence without changing history")
	lab.english = true; lab.refresh_comparison()
	check(lab.comparison_detail.text.contains("Error pinned→current"),"Comparison retains both quality errors rather than declaring a universal winner")
	for locale: bool in [false, true]:
		lab.english = locale; lab.build(); await process_frame; await process_frame
		await check_group_shortcut(lab,locale)
		lab.hint_open = true; lab.refresh_mission(); await process_frame; await process_frame
		var rules: String = lab.mission_text()
		check(rules.contains("largest buffer" if locale else "最大缓冲") and rules.contains("measured peak" if locale else "实测峰值"),"Mission distinguishes the preflight buffer allowance from measured peak usage")
		for node: Control in [lab.group_list,lab.run_button,lab.format_buttons[3]]:
			check(node.get_global_rect().position.x >= 0 and node.get_global_rect().end.x <= 1280 and node.get_global_rect().end.y <= 720,"Bilingual1280x720 editor stays inside viewport")
		for tab: int in 4:
			lab.evidence_tabs.current_tab = tab; await process_frame; await process_frame
			var nodes: Array = [lab.measured_source,lab.summary,lab.response_chart,lab.response_play,lab.response_step] if tab == 0 else ([lab.event_source,lab.event_raw_button,lab.tree,lab.detail] if tab == 1 else ([lab.public_detail] if tab == 2 else [lab.pin_button,lab.comparison_detail,lab.comparison_chart]))
			for node: Control in nodes:
				check(node.is_visible_in_tree() and node.get_global_rect().end.x <= 1280 and node.get_global_rect().end.y <= 720,"Each active evidence tab fits minimum viewport with hints")
	lab.evidence_tabs.current_tab = 0; lab.show_public_data()
	check(lab.evidence_tabs.current_tab == 2 and lab.public_detail.text.contains("Stream A"),"Public-data action opens visible actual data instead of hidden event detail")
	check(lab.public_detail.text.contains("×8"),"Repeated public values are compact without hiding full arrays")
	lab.public_raw = true; lab.refresh_public_data()
	check(lab.public_detail.text.contains('"streams"') and lab.public_detail.text.contains('"weights"'),"Full original public data remains available")
	lab.public_raw = false; lab.refresh_public_data()
	var negative_zero_word := PackedByteArray(); negative_zero_word.resize(8); negative_zero_word[7] = 128
	var negative_zero: float = negative_zero_word.decode_double(0)
	var signed_zeros: Array = [0.0,negative_zero,0.0,negative_zero,0.0,negative_zero,0.0,negative_zero]
	check(not lab.public_vector(signed_zeros).contains("×8"),"Readable grouping preserves signed-zero byte differences")
	var previous_comparison: Dictionary = lab.comparison_baseline.duplicate(true)
	lab.plan = M.move(baseline,4,-4); lab.run_current()
	check(lab.history_list.get_item_text(lab.selected_history).contains("Not run") and not lab.history_list.get_item_text(lab.selected_history).contains("0cyc"),"Rejected history entry does not advertise zero-cycle performance")
	check(lab.summary.text.contains("No performance or quality result") and lab.status.text.contains("A1") and lab.status.text.contains("A0"),"Rejected dependency shows the offending request and no misleading zero metrics")
	check(lab.pin_button.disabled and lab.comparison_detail.text.contains("no valid measurement"),"Rejected plans are not compared as successful zero-cost runs")
	check(lab.comparison_chart.rows.is_empty() and not lab.comparison_chart.visible,"Invalid measurements cannot create empty-success visual bars")
	lab.pin_comparison(); check(lab.comparison_baseline == previous_comparison,"Invalid record cannot replace the pinned baseline")
	lab.clear_pin_button.pressed.emit(); check(lab.comparison_baseline.is_empty() and lab.clear_pin_button.disabled,"Pinned comparison can be cleared without changing measurements")
	lab.plan = grouped(); lab.task = 0; lab.run_current(); check(lab.unlocked == 1, "Actual accepted Trace unlocks next experimental contract")
	check(campaign_before == JSON.stringify(root.get_node("LocalityChapter").completed_levels()), "No formal campaign authority")
	for repeat: int in 8: lab.run_current()
	await process_frame; await process_frame
	check(lab.history_list.get_v_scroll_bar().value > 0, "Latest measured history scrolls into view")
	lab.build(); await process_frame; await process_frame
	check(lab.history_list.get_v_scroll_bar().value > 0,"Rebuilt or restored history keeps the selected result visible")
	lab.queue_free(); await process_frame
	print("PASS: service plan (", checks, ")" if failures.is_empty() else "FAIL: service plan")
	quit(0 if failures.is_empty() else 1)
