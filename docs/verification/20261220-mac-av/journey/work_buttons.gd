extends SceneTree
## Ephemeral probe for visible G3 actions with no work, a saved work and its fork.
const Session = preload("res://experiments/creation/session.gd")
const Files = preload("res://experiments/candidate_session/files.gd")
var failures: int = 0
var host: Control
var phase := ""
var locale := ""

func _init() -> void: call_deferred("run")

func check(ok: bool, detail: String) -> bool:
	if not ok:
		failures += 1
		push_error(detail)
	return ok

func settle() -> void:
	for frame: int in 12: await process_frame

func act(id: String) -> void:
	var button: Button = host.find_child(id,true,false)
	if not check(button != null and button.is_visible_in_tree(),"Invisible action " + id): return
	if button.disabled:
		print("WORK_BUTTON ",locale," ",phase," ",id," disabled")
		return
	var point: Vector2 = button.get_global_rect().get_center()
	if not check(root.get_visible_rect().has_point(point),"Outside " + id): return
	var called: Array[int] = [0]
	button.pressed.connect(func() -> void: called[0] += 1,CONNECT_ONE_SHOT)
	var motion := InputEventMouseMotion.new()
	motion.position = point; motion.global_position = point
	root.push_input(motion,true)
	await process_frame
	print("WORK_HOVER ",locale," ",phase," ",id," point=",point," hover=",root.gui_get_hovered_control()," windows=",root.get_embedded_subwindows())
	var ancestor: Node = button
	while ancestor is Control:
		if ancestor is ScrollContainer:
			var clip: Rect2 = ancestor.get_global_rect()
			print("WORK_CLIP ",locale," ",phase," ",id," rect=",button.get_global_rect()," clip=",clip)
			if not clip.encloses(button.get_global_rect()):
				for down: bool in [true,false]:
					var wheel := InputEventMouseButton.new()
					wheel.position = clip.get_center()
					wheel.global_position = wheel.position
					wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
					wheel.pressed = down
					root.push_input(wheel,true)
					await process_frame
				await settle()
				point = button.get_global_rect().get_center()
				motion = InputEventMouseMotion.new()
				motion.position = point
				motion.global_position = point
				root.push_input(motion,true)
				await process_frame
				print("WORK_SCROLL ",locale," ",id," point=",point," hover=",root.gui_get_hovered_control()," scroll=",ancestor.scroll_vertical)
				check(clip.has_point(point),"Scrolled button still unreachable")
		ancestor = ancestor.get_parent()
	for down: bool in [true,false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		click.position = point; click.global_position = point; click.pressed = down
		root.push_input(click,true)
		await process_frame
	await settle()
	check(called[0] == 1,"Expected one viewport activation for " + id)
	print("WORK_BUTTON ",locale," ",phase," ",id," selected=",host.selected_work()," activated=",called[0]," status=",host.status.text)
	if is_instance_valid(host.work_focus):
		check(phase == "saved" and id == "FocusWork" and host.work_focus.work == host.session.data.works[0],"Unexpected focus viewer")
		host.work_focus.close_button.pressed.emit()
		await settle()
	elif phase == "saved" and id == "FocusWork":
		check(false,"Saved work viewer missing")

func enter(target: String) -> bool:
	if not check(root.get_node("TaskNavigation").enter("creation/"+target),"Entry refused for " + target): return false
	await settle()
	host = current_scene as Control
	return check(host != null and host.writable,"Creation host not writable")

func visit_journal(saved: bool) -> void:
	if not check(change_scene_to_file("res://src/ui/prototype_hub.tscn") == OK,"Hub launch failed"): return
	await settle()
	current_scene.laboratory.works_requested.emit()
	await settle()
	var journal: Control = current_scene.journey_journal
	if not check(is_instance_valid(journal) and journal.visible,"Journal missing"): return
	print("WORK_JOURNAL ",locale," ",phase," selector_disabled=",journal.work_selector.disabled," view_disabled=",journal.work_view_button.disabled)
	check(journal.work_view_button.disabled != saved and journal.work_selector.disabled != saved,"Journal empty guard")
	journal.close()
	await settle()

func visit_empty() -> void:
	phase = "empty"
	await visit_journal(false)
	if not await enter("P3_check"): return
	print("WORK_STATUS_BOUNDS ",locale," rect=",host.status.get_global_rect()," viewport=",root.get_visible_rect())
	for handle: String in ["FamilyPractice","FamilyCheck","Practice","Check","ContinuePrediction","PredictionUntilMismatch"]:
		var entry: Control = host.find_child(handle,true,false)
		print("WORK_STATUS_CONTROL ",locale," ",handle," visible=",entry.is_visible_in_tree()," rect=",entry.get_global_rect())
	if not await enter("G3_keep"): return
	if not check(host.works.item_count == 0 and host.selected_work() == -1,"Expected a fresh profile"): return
	var before: Dictionary = host.session.data.duplicate(true)
	for id: String in ["PlayWork","FocusWork","ReplayWork","ForkWork","KeepCurrent"]: await act(id)
	check(host.session.data == before,"Empty actions changed a profile")

func generate() -> bool:
	phase = "first_save"
	host.train_model()
	host.transport("predictive")
	host.switch_mode("predict")
	host.change_task(3)
	host.begin_prediction("practice")
	host.commit_prediction()
	host.reveal_prediction()
	host.continue_prediction(false)
	host.switch_mode("generate")
	host.change_task(8)
	host.generate_work()
	await settle()
	if not check(host.can_keep_visible_work(),"No real generated output"): return false
	host.name_input.text = ""
	await act("KeepCurrent")
	check(host.session.data.works.is_empty(),"Unnamed output became work")
	host.name_input.text = "QA 亮光"
	await act("KeepCurrent")
	return check(host.session.data.works.size() == 1,"Snapshot missing")

func run() -> void:
	if not check(OS.get_user_data_dir().replace("\\","/").contains("VonNeumannBottleneckChecks/") and Session.launch_path() == Session.default_path() and Files.transaction_paths(Session.default_path()).is_empty(),"Requires unused verifier profile"):
		quit(1)
		return
	root.content_scale_size = Vector2i(1280,720)
	root.size = root.content_scale_size
	ProjectSettings.set_setting("game/reduced_motion",true)
	check(root.get_node("GameMode").set_mode(&"test"),"Cannot enter Test")
	ProjectSettings.set_setting("game/edition","test")
	for language: String in ["zh_CN","en"]:
		locale = language
		root.get_node("Localization").set_locale(locale)
		await visit_empty()
	if failures or not await generate():
		quit(1)
		return
	var kept: Dictionary = host.session.data.works[0].duplicate(true)
	for language: String in ["en","zh_CN"]:
		locale = language
		root.get_node("Localization").set_locale(locale)
		phase = "saved"
		await visit_journal(true)
		if not await enter("G3_keep"): break
		if not check(host.selected_work() == 0 and host.works.item_count == 1,"Saved selection missing"): break
		await act("PlayWork")
		check(host.latest.get("work",{}) == kept,"Wrong snapshot")
		await act("FocusWork")
		await act("ReplayWork")
		check(host.latest.get("matches",false),"Replay does not match protected work")
		await act("ForkWork")
		check(host.session.data.parent_work == kept.id and host.session.data.works == [kept],"Fork damaged the source")
		phase = "forked"
		await act("KeepCurrent")
		check(Files.read_session(Session.default_path(),Session.decode).get("data",{}).get("works",[]) == [kept],"Persisted source changed")
	print(("PASS: " if failures == 0 else "FAIL: "),"empty and saved actions in both languages, failures=",failures)
	quit(0 if failures == 0 else 1)
