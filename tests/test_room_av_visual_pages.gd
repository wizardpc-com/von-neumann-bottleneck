extends SceneTree
## Click visible plate triangles in an isolated Hub. Only open and dismiss.
const Room = preload("res://src/lab/lab_room_3d.gd")
const PageSkin = preload("res://src/lab/room_page_skin.gd")
const OUT := "res://.godot/room-av-pages"
var checks: int = 0
var failures: int = 0

func _init() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func settle() -> void:
	for frame: int in 12: await process_frame

func check_feedback() -> void:
	var moments: Node = root.get_node("PlaytestMoments")
	var panel: PanelContainer = moments.panel
	var surface := panel.get_theme_stylebox("panel") as StyleBoxFlat
	var status: Label = moments.status
	var ink := status.get_theme_color("font_color")
	print("ROOM_FEEDBACK background=", surface.bg_color, " status=", ink, " top=", surface.content_margin_top)
	check(surface.bg_color.is_equal_approx(PageSkin.ground("feedback")), "Feedback retains its light ground after deferred layout")
	check((0.05 + surface.bg_color.srgb_to_linear().get_luminance()) >= 4.5 * (0.05 + ink.srgb_to_linear().get_luminance()), "Dark feedback status remains legible")

func run() -> void:
	check(OS.get_user_data_dir().replace("\\", "/").contains("/VonNeumannBottleneckChecks/"), "Only isolated QA profiles")
	if failures:
		quit(1)
		return
	ProjectSettings.set_setting("game/reduced_motion", true)
	ProjectSettings.set_setting("game/yi_text_speed", "instant")
	ProjectSettings.set_setting("game/edition", "game")
	DirAccess.make_dir_recursive_absolute(OUT)
	for locale: String in ["zh_CN", "en"]:
		root.get_node("Localization").set_locale(locale)
		var hub: Control = load("res://src/ui/prototype_hub.tscn").instantiate()
		root.add_child(hub)
		await settle()
		var lab: Control = hub.laboratory
		var room: Room = lab.room
		lab.leave_terminal()
		root.mode = Window.MODE_WINDOWED
		await create_timer(0.65).timeout
		root.min_size = Vector2i.ZERO
		root.content_scale_size = Vector2i(1280,720)
		root.size = root.content_scale_size
		await settle()
		for id: String in ["archive", "works", "achievements", "handbook", "settings", "feedback"]:
			await physics_frame
			var plate: Label3D = room._plates[id]
			var point := room.camera.unproject_position(plate.global_position) * room.size / Vector2(room.viewport.size)
			check(room.activate_at(point) == id, "Plate activation " + id)
			await settle()
			check(lab.terminal_pages.active() and not room._interaction_enabled, "Page covers room " + id)
			var pages: Array[Control] = lab._open_pages()
			var marked: bool = false
			for page: Control in pages:
				if page.get_node_or_null(PageSkin.RULE_NAME) != null: marked = true
			check(marked == PageSkin.has(id), "Expected page palette " + id)
			if id == "feedback": check_feedback()
			if DisplayServer.get_name() != "headless":
				await RenderingServer.frame_post_draw
				var pixels := root.get_texture().get_image()
				check(pixels.get_size() == Vector2i(1280,720), "Capture size")
				check(pixels.save_png(OUT.path_join(locale + "-" + id + ".png")) == OK, "Save " + id)
			match id:
				"archive": lab.archive.close()
				"works": hub.journey_journal.close()
				"achievements": hub._close_hub_navigation()
				"handbook": hub.terminology_handbook.close_handbook()
				"settings": hub._close_options_menu()
				"feedback": root.get_node("PlaytestMoments").close()
			await settle()
			check(room.is_visible_in_tree() and room._interaction_enabled and not lab.room_focus, "Return " + id)
			for page: Control in pages:
				if is_instance_valid(page): check(not page.has_meta(PageSkin.META), "Reset palette " + id)
		lab.open_terminal()
		await settle()
		var moments: Node = root.get_node("PlaytestMoments")
		moments.toggle()
		await settle()
		var restored := moments.panel.get_theme_stylebox("panel") as StyleBoxFlat
		check(restored.bg_color.get_luminance() < 0.25, "Terminal feedback retains its original dark background")
		moments.close()
		await settle()
		hub.queue_free()
		await settle()
	print(("PASS: " if failures == 0 else "FAIL: ") + "room AV pages %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
