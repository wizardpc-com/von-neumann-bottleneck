extends SceneTree
## Compare the actual work chosen by the wall, Journal and G3 after a fork.
## Optional --journey-read reopens the same isolated profile in another process.

const Session = preload("res://experiments/creation/session.gd")
const Files = preload("res://experiments/candidate_session/files.gd")
const Cinematic = preload("res://src/ui/cinematic_player.gd")
var failures: int = 0

func _init() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> bool:
	if not ok:
		failures += 1
		push_error(message)
	return ok

func settle() -> void:
	for frame: int in 12: await process_frame

func create_pair(writer: RefCounted) -> bool:
	var opened: Dictionary = writer.open(Session.default_path())
	if not opened.get("writable",false) or not opened.get("empty",false): return false
	writer.data.draft.examples = [[0,1,0,1,0,1,0,1,0,1,0,1]]
	writer.data.draft.initial = [0]
	writer.data.draft.length = 24
	writer.data.draft.sampler = "max"
	if not writer.train().ok or not writer.transport([0,1,0,1,0,1],"predictive").lossless: return false
	if not writer.set_mode("predict").ok or not writer.begin_prediction("check").ok: return false
	for step: int in 64:
		if writer.prediction.finished: break
		if not writer.commit_prediction().ok or not writer.reveal_prediction().ok: return false
	if not writer.prediction.finished or not writer.set_mode("generate").ok: return false
	if not writer.generate().ok or not writer.save_work("甲 · Dawn").ok: return false
	if not writer.fork_work(0).ok: return false
	writer.data.draft.initial = [1]
	writer.mark_dirty()
	# A player may reuse a title. Identify the two works by output and full ID.
	var title := "乙 · Return" if "--journey-distinct-names" in OS.get_cmdline_user_args() else "甲 · Dawn"
	return writer.generate().ok and writer.save_work(title).ok

func run() -> void:
	await audit()
	print(("PASS: " if failures == 0 else "FAIL: ") + "journey wall, Journal and G3 saved-work identity")
	quit(0 if failures == 0 else 1)

func audit() -> void:
	var path := Session.default_path()
	if not check(OS.get_user_data_dir().replace("\\","/").contains("VonNeumannBottleneckChecks/") and Session.launch_path() == path, "Requires isolated verifier profile"): return
	var save: Node = root.get_node("GlobalSave")
	var fresh: bool = Cinematic.new_player(save.storage_path,save.workbench_storage_path)
	var reading: bool = "--journey-read" in OS.get_cmdline_user_args()
	if not reading:
		if not check(Files.transaction_paths(path).is_empty(), "Refusing to replace an existing transaction"): return
		var writer := Session.new()
		var saved: bool = create_pair(writer)
		writer.close()
		if not check(saved, "Failed to generate and save an original plus fork"): return
	var snapshot: String = FileAccess.get_file_as_string(path)
	var works: Array = Files.read_session(path,Session.decode).get("data",{}).get("works",[])
	if not check(works.size() == 2, "Missing saved pair"): return
	var child: Dictionary = works[1]
	if not check(child.parent == works[0].id and child.id != works[0].id and child.output != works[0].output, "Invalid fork"): return
	print("REVISIT read=",reading," new_player_before=",fresh," new_player_now=",Cinematic.new_player(save.storage_path,save.workbench_storage_path))
	ProjectSettings.set_setting("game/reduced_motion",true)
	if not check(change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene")) == OK, "Startup failed"): return
	await settle()
	if not check(is_instance_valid(current_scene) and is_instance_valid(current_scene.get("laboratory")), "Missing lab after startup"): return
	var lab: Control = current_scene.laboratory
	if not check(lab.works == works and lab.room.display_state.latest_output == child.output, "Wall does not show the latest saved output"): return
	lab.works_requested.emit()
	await settle()
	var journal: Control = current_scene.journey_journal
	if not check(is_instance_valid(journal) and journal.visible and journal.work_selector.item_count == 2, "Expected both works in the Journal"): return
	var selector: OptionButton = journal.work_selector
	print("REVISIT wall=1 journal=",selector.selected," same_title=",child.name == works[0].name,
		" same_journal_label=",selector.get_item_text(0) == selector.get_item_text(1))
	for index: int in 2:
		journal.work_selector.select(index)
		journal.work_selector.item_selected.emit(index)
		journal.work_view_button.pressed.emit()
		await settle()
		var exhibit: Window = journal.work_focus
		if not check(is_instance_valid(exhibit) and exhibit.visible, "Missing Journal viewer"): return
		check(exhibit.work == works[index] and exhibit.fork_button.disabled, "Journal must show exactly the selected read-only work")
		exhibit.close_button.pressed.emit()
		await settle()
	journal.close()
	check(FileAccess.get_file_as_string(path) == snapshot,"Journal mutated the saved profile")
	if not check(root.get_node("TaskNavigation").enter("creation/G3_keep"), "G3 revisit failed"): return
	await settle()
	var host: Control = current_scene as Control
	if not check(host != null and host.get("latest") is Dictionary, "Missing creation workbench"): return
	check(host.latest.get("work",{}) == child and host.journey_closing_work() == child, "G3 lost saved fork identity")
	var list: ItemList = host.works
	if not check(list.item_count == 2, "Missing saved pair in G3"): return
	print("REVISIT same_workbench_label=",list.get_item_text(0) == list.get_item_text(1))
	list.select(0)
	host.play_work()
	await settle()
	check(host.latest.get("work",{}) == works[0], "Explicit playback changed work")
	if not check(host.next_step().action == "finish_journey" and not host.next_step_button.disabled, "No explicit ending action"): return
	host.next_step_button.pressed.emit()
	await settle()
	if not check(is_instance_valid(host.work_focus) and host.work_focus.visible, "Missing ending viewer"): return
	check(host.work_focus.work == child, "Ending viewer changed work")
	host.work_focus.close_button.pressed.emit()
	await settle()
	check(Files.read_session(path,Session.decode).get("data",{}).get("works",[]) == works, "Ending changed a saved work")
