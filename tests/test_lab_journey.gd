extends SceneTree
## Laboratory home, terminal entry, archive data and the focused first lesson.
## Uses actual scenes and the real journey catalog; no saved solutions.
const LabHome = preload("res://src/lab/lab_home.gd")
const Fragments = preload("res://src/lab/archive_fragments.gd")
const LabState = preload("res://src/lab/lab_state.gd")
var checks: int = 0
var failures: int = 0

func _init() -> void: call_deferred("run")
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; push_error(message)
func settle(frames: int = 8) -> void:
	for frame: int in frames: await process_frame

func run() -> void:
	root.size = Vector2i(1280, 720)
	var navigation: Node = root.get_node("TaskNavigation")
	var rows: Array[Dictionary] = navigation.journey_tasks()
	check(rows.size() == 60, "Source project opens the full 60-task journey by default (got %d)" % rows.size())
	var keys: Array[String] = []
	for row: Dictionary in rows: keys.append(str(row.key))
	for fragment: Dictionary in Fragments.FRAGMENTS:
		check(str(fragment.requires) in keys, "Archive fragment %s opens from a real task" % fragment.id)
	check(Fragments.unlocked([]).is_empty(), "No archive page is open before any completion")
	check(Fragments.unlocked(["hardware_foundations/tutorial"]).size() == 1, "The first lesson opens exactly the first page")
	check(LabState.station_progress(rows).size() == 11, "Journey board has one station per region")
	var counts: Dictionary = LabState.progress_counts(rows)
	check(counts.total == 57 and counts.temporary == 3, "The full journey separates 57 retained tasks from three temporary investigations")
	var all_completed: Array[Dictionary] = rows.duplicate(true)
	for row: Dictionary in all_completed: row.completed = true
	check(LabState.progress_counts(all_completed).done == 57, "Temporary task flags never inflate retained completion")
	check(LabState.station_progress(all_completed)[7] == {"done":0,"total":0,"temporary":3,"zh":"地址预测","en":"Address"}, "Address prediction has a temporary task count instead of an impossible completion fraction")

	# Home is the laboratory; the classic surface stays built but hidden.
	var hub: Control = load("res://src/ui/prototype_hub.tscn").instantiate()
	root.add_child(hub); await settle(12)
	var lab: Control = hub.get_node_or_null("Laboratory")
	check(lab != null and lab.visible, "Home shows the laboratory")
	var surface: Control = hub.get_node_or_null("HubSurface")
	check(surface != null and not surface.visible, "Classic surface is hidden behind the laboratory")
	var terminal: Control = lab.get_node("LabWorld/LayerDesk/LabTerminal") if lab != null else null
	check(terminal != null and terminal.asleep(), "Terminal starts on standby")
	if terminal != null:
		terminal.wake(true); await settle()
		check(terminal.progress_label.text.ends_with("/ 57"), "Terminal completion denominator excludes temporary investigations")
		check(not terminal.asleep() and terminal.primary.is_visible_in_tree(), "Waking shows the primary action")
		check("壹" in terminal.message.text or "Yi" in terminal.message.text, "Yi greets a new player on the terminal")
		check(not terminal.primary.text.is_empty(), "Primary action names the next step")
		var shelf: Button = lab.get_node("LabWorld/LayerMid/ArchiveShelf")
		shelf.pressed.emit(); await settle()
		var archive: Control = lab.archive
		check(archive.visible, "Archive shelf opens the reader")
		check(archive.get_node_or_null("ArchivePaper") != null, "Reader uses the terminal archive page")
		archive.close(); await settle()
		check(not archive.visible, "Reader closes back to the lab")
	hub.queue_free(); await settle()

	# Standalone lab emits navigation requests instead of changing scenes itself.
	var standalone: Control = LabHome.new()
	root.add_child(standalone); await settle(12)
	var requested: Array[String] = []
	standalone.start_requested.connect(func(key: String) -> void: requested.append("start:" + key))
	standalone.journey_requested.connect(func() -> void: requested.append("journey"))
	# A second visit pulls back out of the screen first; input waits for that move.
	await create_timer(1.2).timeout
	standalone.terminal.wake(true); await settle()
	standalone.terminal.primary.pressed.emit()
	await create_timer(1.2).timeout
	check(requested.size() == 1 and requested[0].begins_with("start:"), "Primary terminal action requests the next task after the zoom " + str(requested))
	var after_tutorial: Array[Dictionary] = []
	for row: Dictionary in rows:
		var copy: Dictionary = row.duplicate()
		if copy.key == "hardware_foundations/tutorial": copy.completed = true
		if copy.key == "hardware_foundations/half_adder": copy.unlocked = true
		after_tutorial.append(copy)
	var next_key: String = standalone._next_task(after_tutorial, ["hardware_foundations/tutorial"])
	check(next_key != "hardware_foundations/tutorial", "After the first lesson the lab never suggests replaying it (got %s)" % next_key)
	for key: String in standalone.CHAPTER_RESPONSES:
		check(key in keys, "Chapter response %s belongs to a real task" % key)
	standalone.queue_free(); await settle()

	# Focused first lesson: circuit, step coach and test bench only.
	var bench: Control = load("res://src/hardware_foundations/hardware_foundations.tscn").instantiate()
	root.add_child(bench); await settle(12)
	bench.call("_show_tutorial", true); await settle(12)
	check(bench.call("_tutorial_focus"), "Unearned first lesson uses focus mode")
	check(bench.tutorial_coach != null and bench.tutorial_coach.visible, "Step coach is visible")
	check(not bench.editor_toolbar.visible, "Editing toolbar waits until the lesson is earned")
	check(not (bench.desktop_windows[&"components"] as Control).visible, "Component window is hidden for the prebuilt first circuit")
	check(not (bench.desktop_windows[&"task"] as Control).visible, "Six-page briefing does not cover the canvas")
	check((bench.desktop_windows[&"test_bench"] as Control).visible, "Test bench stays available")
	check(bench.tutorial_coach.step_label.text.contains("1 / 5") or bench.tutorial_coach.step_label.text.contains("1 / 5"), "Coach starts at step 1 / 5")
	bench.graph.connect_node(&"A_IN", 0, &"NOT_1", 0)
	bench.graph.connect_node(&"NOT_1", 0, &"LAMP", 0)
	bench.set("tutorial_created_wire", true)
	bench.call("_update_tutorial_goal"); await settle()
	check(bench.tutorial_coach.step_label.text.contains("2 / 5"), "Coach follows the real interaction flags")
	bench.tutorial_coach.briefing_requested.emit(); await settle()
	check((bench.desktop_windows[&"task"] as Control).visible, "Full briefing remains one click away")
	bench.queue_free(); await settle()

	# Docked workbench: task left, first tool right, machine framed between them.
	var Dock = preload("res://src/ui/instrument_dock.gd")
	var area := Vector2(1250, 480)
	var task := Control.new(); var tool := Control.new(); var second := Control.new()
	for node: Control in [task, tool, second]: root.add_child(node)
	var windows: Dictionary = {&"mission": task, &"profiler": tool, &"parts": second}
	Dock.place(task, &"mission", area, [&"mission"], [&"profiler"], windows)
	Dock.place(tool, &"profiler", area, [&"mission"], [&"profiler"], windows)
	check(task.position.x < 20.0 and is_equal_approx(task.size.y, area.y - 24.0), "Task docks as a full-height left column")
	check(tool.position.x + tool.size.x <= area.x and tool.position.x > area.x * 0.5, "First tool docks in the right column")
	var band: Vector2 = Dock.free_band(area, windows)
	check(band.y - band.x > 300.0, "Machine keeps a free middle band " + str(band))
	Dock.place(second, &"parts", area, [&"mission"], [&"profiler"], windows)
	check(second.position.y > tool.position.y + tool.size.y - 1.0, "Second tool splits the right column instead of covering the first")
	var moved: Vector2 = tool.position + Vector2(-40, 30)
	tool.position = moved
	Dock.place(tool, &"profiler", area, [&"mission"], [&"profiler"], windows)
	check(tool.position == moved, "A docked panel keeps the player's position when reopened")
	for node: Control in [task, tool, second]: node.queue_free()
	await check_archive_reread()
	print(("PASS: " if failures == 0 else "FAIL: ") + "lab journey %d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)

func check_archive_reread() -> void:
	const Skin = preload("res://src/lab/room_page_skin.gd")
	var save: Node = root.get_node("GlobalSave")
	save.configure_for_test("user://archive-save.json", "user://archive-workbench.json")
	save.game_player_content.completed_levels[&"tutorial"] = true
	var reader := preload("res://src/lab/lab_archive.gd").new()
	reader.terminal_page = true
	root.add_child(reader)
	for wall: bool in [true, false]:
		reader.present(false)
		if wall: Skin.apply(reader, "archive")
		await settle()
		var entry := reader.list.get_child(0) as Button
		check(not entry.disabled, "The completed tutorial opens the first archive record")
		var ink := entry.get_theme_color("font_color")
		check((ink.get_luminance() < 0.5) == wall, "Archive ink matches its background")
		entry.pressed.emit()
		reader.close_button.grab_focus()
		await settle()
		check(entry.get_theme_color("font_color") == ink, "Rereading preserves archive ink after focus moves")
		if wall: Skin.revert(reader)
		reader.close()
	reader.queue_free()
	await settle()
