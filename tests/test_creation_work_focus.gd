extends SceneTree
const Focus = preload("res://experiments/creation/work_focus.gd")
var failures: Array[String] = []
var checks: int = 0
func _init() -> void: call_deferred("run")
func check(value: bool, message: String) -> void:
	checks += 1
	if not value: failures.append(message); push_error(message)
func settle() -> void:
	for i: int in 6: await process_frame
func click_at(at: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = at; motion.global_position = at; root.push_input(motion,true)
	for down: bool in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = at; event.global_position = at
		event.button_index = MOUSE_BUTTON_LEFT; event.pressed = down
		root.push_input(event,true); await process_frame
	await settle()

func check_keep_actions(scene: Control) -> void:
	scene.writable = true
	scene.change_task(8); await settle()
	var session = scene.session
	var keep := scene.find_child("KeepCurrent",true,false) as Button
	check(keep.is_visible_in_tree() and not keep.disabled and root.get_visible_rect().encloses(keep.get_global_rect()),"Keep is reachable for the current generation")
	scene.name_input.text = "Retry B"
	var before: String = FileAccess.get_file_as_string(session.path)
	var digest: String = session.digest
	session.digest = "stale".sha256_text()
	await click_at(keep.get_global_rect().get_center())
	session.digest = digest
	check(not session.error.is_empty() and session.data.works.size() == 2 and FileAccess.get_file_as_string(session.path) == before,"A stale writer cannot consume a slot or replace the file")
	await click_at(keep.get_global_rect().get_center())
	check(session.error.is_empty() and session.data.works.size() == 3 and session.data.works[-1].name == "Retry B","Retry keeps the same named output once")
	var committed: String = FileAccess.get_file_as_string(session.path)
	var clicks: Array[int] = []
	keep.pressed.connect(func() -> void: clicks.append(1),CONNECT_ONE_SHOT)
	await click_at(keep.get_global_rect().get_center())
	check(clicks.size() == 1 and session.data.works.size() == 3 and FileAccess.get_file_as_string(session.path) == committed,"A second identical Keep consumes no slot and preserves committed bytes")
	var count: int = session.data.works.size()
	scene.name_input.text = "Another B"
	await click_at(keep.get_global_rect().get_center())
	check(session.data.works.size() == count+1 and session.data.works[-1].name == "Another B" and session.data.works[-1].output == session.data.works[-2].output,"A different name still saves the same output separately")
	for i: int in range(session.data.works.size(),11):
		check(session.save_work("Shelf %d"%i).ok,"Fill the shelf with distinct saved names")
	scene.refresh(); await settle()
	scene.name_input.text = "Last B"
	await click_at(keep.get_global_rect().get_center())
	check(session.data.works.size() == 12 and scene.selected_work() == 11 and session.data.works[-1].name == "Last B","Keep selects the twelfth saved work")
	await check_last_row(scene,"After saving")
	scene.change_task(7); await settle()
	scene.change_task(8); await settle()
	await check_last_row(scene,"After returning to Works")

func check_last_row(scene: Control, context: String) -> void:
	var list: ItemList = scene.works
	var hit := Vector2(-1,-1)
	for y: int in range(0,int(list.size.y),4):
		var at := Vector2(16,y)
		if list.get_item_at_position(at,true) == 11:
			hit = list.global_position + at
			break
	check(scene.selected_work() == 11 and root.get_visible_rect().has_point(hit),context+": selected twelfth row is in view")
	if hit.x >= 0:
		list.deselect_all()
		await click_at(hit)
		check(scene.selected_work() == 11,"The visible row accepts a real click on the saved work")

func check_revisit(scene: Control, english: bool) -> void:
	var session = scene.session
	var path: String = "user://creation-revisit/"+Crypto.new().generate_random_bytes(8).hex_encode()+"/session.json"
	scene.english = english
	scene.writable = session.open(path).get("writable",false)
	check(scene.writable,"Isolated revisit profile opens")
	if not scene.writable: return
	scene._clear_replaced_exploration()
	scene.change_task(8); await settle()
	var handles: Array[String] = ["PlayWork","FocusWork","ReplayWork","ForkWork"]
	var tabs: TabContainer = scene.causal_tabs
	check(tabs.get_tab_title(scene.creation_comparison_view.get_index()) == ("A/B comparison" if english else "A/B 对照"),"A/B tab retains its slash in both languages")
	for handle: String in handles:
		var action := scene.find_child(handle,true,false) as Button
		check(action.disabled and action.focus_mode == Control.FOCUS_NONE,"Empty shelf disables "+handle)
		scene.set_status("")
		action.pressed.emit()
		check(scene.status.text == ("Select a work from the collection first." if english else "先在作品列表选中一件作品。"),"Empty selection has localized feedback for "+handle)
	check(session.data.works.is_empty() and not is_instance_valid(scene.work_focus),"Empty actions cannot create or open a work")
	session.data.draft.initial = [0]
	var prepared: bool = session.train().ok and session.transport([0,1,0,2],"predictive").ok and session.set_mode("predict").ok and session.begin_prediction("practice").ok
	check(prepared,"Prepare a real shared model")
	if not prepared: return
	for i: int in session.prediction.total:
		if not session.commit_prediction().ok or not session.reveal_prediction().ok:
			check(false,"Complete the prediction before saving the revisit fixture")
			return
	check(session.set_mode("generate").ok and session.generate().ok and session.save_work("甲 · Dawn").ok,"Save the original")
	check(session.fork_work(0).ok,"Fork the saved recipe")
	session.data.draft.initial = [1]
	session.mark_dirty()
	check(session.generate().ok and session.save_work("甲 · Dawn").ok,"Save a same-title fork with a different initial cell")
	var before: PackedByteArray = FileAccess.get_file_as_bytes(path)
	check(session.open(path).get("writable",false) and session.data.works.size() == 2,"Reopen the saved pair")
	if session.data.works.size() != 2: return
	scene._clear_replaced_exploration()
	scene.build(); await settle()
	var original: Dictionary = session.data.works[0]
	var child: Dictionary = session.data.works[1]
	check(original.recipe.model_id == child.recipe.model_id and original.output != child.output and child.parent == original.id,"The names and model match while the works differ")
	var list: ItemList = scene.works
	check(list.get_item_text(0).contains(original.id.left(12)) and list.get_item_text(1).contains(child.id.left(12)) and list.get_item_text(0) != list.get_item_text(1),"Rows identify same-title works independently of model identity")
	var ancestor: Node = list.get_parent()
	while ancestor != null and not ancestor is ScrollContainer: ancestor = ancestor.get_parent()
	var scroll := ancestor as ScrollContainer
	check(scroll != null and scroll.scroll_vertical == 0 and scroll.get_global_rect().encloses(list.get_global_rect()),"The reopened list is fully visible before scrolling")
	if scroll == null: return
	for handle: String in handles:
		var action := scene.find_child(handle,true,false) as Button
		check(action.is_visible_in_tree() and not action.disabled and root.get_visible_rect().encloses(action.get_global_rect()) and scroll.get_global_rect().encloses(action.get_global_rect()),"720p shows the full revisit button "+handle)
	list.select(0)
	await click_at(scene.find_child("PlayWork",true,false).get_global_rect().get_center())
	check(scene.latest.get("work",{}) == original and scene.provenance.text.contains(original.id.left(12)),"Play identifies the original snapshot")
	if preload("res://experiments/candidate_session/context.gd").full_journey():
		check(scene.journey_closing_work() == child and scene.next_step_label.text.contains(child.id.left(12)),"Previewing the parent keeps the fork identified as the ending work")
	scene.writable = false; scene.refresh(); await settle()
	check(scene.find_child("ForkWork",true,false).disabled and not scene.find_child("FocusWork",true,false).disabled,"Read-only browsing keeps viewing but disables forking")
	await click_at(scene.find_child("FocusWork",true,false).get_global_rect().get_center())
	check(is_instance_valid(scene.work_focus) and scene.work_focus.work == original,"Read-only focus opens the selected work")
	if is_instance_valid(scene.work_focus): scene.work_focus.dismiss(); await settle()
	scene.writable = true; scene.refresh(); await settle()
	await click_at(scene.find_child("ReplayWork",true,false).get_global_rect().get_center())
	check(scene.latest.get("matches",false) and scene.latest.get("work",{}) == original,"Replay verifies the selected recipe")
	list.select(1)
	await click_at(scene.find_child("ForkWork",true,false).get_global_rect().get_center())
	check(session.data.parent_work == child.id and session.dirty and FileAccess.get_file_as_bytes(path) == before,"Forking the child leaves the saved pair unchanged")

func run() -> void:
	var scene = load("res://experiments/creation/workbench.tscn").instantiate()
	root.add_child(scene); await settle()
	root.size = Vector2i(1280,720); root.content_scale_size = Vector2i(1280,720)
	var session = scene.session
	session.train(); session.transport([0,1,0,2],"predictive"); session.set_mode("predict"); session.begin_prediction()
	while not session.prediction.finished: session.commit_prediction(); session.reveal_prediction()
	session.set_mode("generate"); scene.change_task(8); await settle()
	scene.generate_work(); scene.name_input.text = "实际光纹 Actual saved signal"; scene.keep_work(); await settle()
	var saved: Dictionary = session.data.works[0].duplicate(true)
	var data: String = JSON.stringify(session.data)
	var generated: String = JSON.stringify(session.generated)
	var latest: String = JSON.stringify(scene.latest)
	var file: String = FileAccess.get_file_as_string(session.path)
	for english: bool in [false,true]:
		scene.english = english; scene.works.select(0); scene.focus_work(); await settle()
		check(is_instance_valid(scene.work_focus) and scene.work_focus.visible, "Saved work opens a focus window")
		check(scene.work_focus.canvas.output == saved.output and scene.work_focus.work == saved, "Focus uses actual protected snapshot")
		check(scene.work_focus.transient and scene.work_focus.exclusive, "Focus is modal to its workbench")
		check(scene.work_focus.recipe_label.text.contains(saved.recipe.model_id) and scene.work_focus.recipe_label.text.contains("→"), "Saved model provenance and rules remain available")
		var count: int = saved.output.size()
		check(scene.work_focus.canvas.cell_rect(count-1).end.y <= scene.work_focus.canvas.custom_minimum_size.y, "Every saved output cell is inside scrollable canvas")
		scene.work_focus.select_cell(count-1)
		check(scene.work_focus.canvas.selected == count-1 and str(count) in scene.work_focus.position_label.text, "Last cell can be selected and located")
		scene.signal_view.cursor = 7; scene.playing = true; scene._process(0.5)
		check(scene.signal_view.cursor == 7, "Background playback does not move while focusing")
		var same_window: Window = scene.work_focus
		scene.focus_work()
		check(scene.work_focus == same_window, "Repeated open does not create stacked windows")
		scene.work_focus.dismiss(); await settle()
		check(not is_instance_valid(scene.work_focus), "Closing focus returns to original workbench")
		check(JSON.stringify(session.data)==data and JSON.stringify(session.generated)==generated and JSON.stringify(scene.latest)==latest and FileAccess.get_file_as_string(session.path)==file, "Focus/close does not alter draft, generated output, visible result or disk")
		scene.playing = false
	# Return from exhibition, make an actual controlled B, save and exhibit it.
	scene.change_task(7); await settle()
	scene.pin_creation_a()
	session.data.draft.examples.remove_at(1); scene.edit_draft(); scene.train_model(); scene.generate_work()
	check(scene.creation_report.get("controlled_effect",false), "After viewing, ordinary controlled comparison still works")
	var b: Array = scene.compared_creation.output.duplicate()
	scene.name_input.text = "After focus B"; scene.choose_creation_result(true); await settle()
	check(session.data.works.size()==2 and session.data.works[0]==saved and session.data.works[1].output==b, "Return→compare→save adds B while preserving A")
	scene.works.select(1); scene.focus_work(); await settle()
	check(scene.work_focus.canvas.output==b and scene.work_focus.work.recipe==session.data.works[1].recipe, "Second exhibition shows B with B provenance")
	var escape := InputEventKey.new(); escape.pressed=true; escape.keycode=KEY_ESCAPE
	scene.work_focus._unhandled_key_input(escape); await settle()
	check(not is_instance_valid(scene.work_focus), "Escape returns without replacing the workbench")
	scene.writable = false; scene.focus_work(); await settle()
	check(scene.work_focus.visible and scene.work_focus.canvas.output==b, "Read-only works remain available for focused viewing")
	scene.work_focus.dismiss(); await settle()
	check(session.data.works.size()==2, "Read-only exhibition adds no work or write")
	# Full-size outputs use scroll space, not silent clipping/truncation.
	var long_work: Dictionary = saved.duplicate(true)
	long_work.output = []
	for i: int in 4096: long_work.output.append(i%4)
	var view = Focus.new(); view.configure(long_work,false); scene.add_child(view); view.popup_centered_clamped(Vector2i(1080,620),0.92); await settle()
	check(view.canvas.output.size()==4096 and view.canvas.cell_rect(4095).end.y<=view.canvas.custom_minimum_size.y, "All 4096 valid snapshot cells remain reachable")
	view.select_cell(4095); check(view.canvas.selected==4095, "Maximum output retains final symbol")
	view.dismiss(); await settle()
	var future: Dictionary = saved.duplicate(true); future.recipe = {"version":99,"model":"future representation"}
	view = Focus.new(); view.configure(future,true); scene.add_child(view); view.popup_centered(); await settle()
	check(view.canvas.output==saved.output and not view.recipe_label.text.is_empty(), "Unknown recipe metadata does not block viewing validated output")
	view.dismiss(); await settle()
	for version_key: String in ["sampler_version","prng_version"]:
		future = saved.duplicate(true); future.recipe[version_key] = "future-v99"; future.recipe.initial = [9]
		view = Focus.new(); view.configure(future,true); scene.add_child(view); view.popup_centered(); await settle()
		check(view.canvas.output==saved.output and "cannot be interpreted" in view.recipe_label.text and "Initial passage" not in view.recipe_label.text, "Unknown "+version_key+" preserves snapshot without inventing source metadata")
		view.dismiss(); await settle()
	await check_keep_actions(scene)
	for english: bool in [false,true]: await check_revisit(scene,english)
	scene.queue_free(); await settle()
	print("PASS: creation work focus %d checks"%checks if failures.is_empty() else "FAIL: "+str(failures))
	quit(0 if failures.is_empty() else 1)
