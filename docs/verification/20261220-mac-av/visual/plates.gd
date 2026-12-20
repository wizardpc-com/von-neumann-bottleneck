extends SceneTree
## Install as tests/test_room_av_visual_plates.gd in an isolated QA copy.
const Room = preload("res://src/lab/lab_room_3d.gd")
const SIZE := Vector2i(1280, 720)

func _init() -> void: call_deferred("run")

func run() -> void:
	if DisplayServer.get_name() == "headless" or not OS.get_user_data_dir().replace("\\", "/").contains("/VonNeumannBottleneckChecks/"):
		quit(1)
		return
	ProjectSettings.set_setting("game/reduced_motion", true)
	root.mode = Window.MODE_WINDOWED
	await create_timer(0.65).timeout
	root.min_size = Vector2i.ZERO
	root.content_scale_size = SIZE
	root.size = SIZE
	var room := Room.new()
	root.add_child(room)
	room.set_process(false)
	room.set_physics_process(false)
	var failures := 0
	for locale: String in ["zh_CN", "en"]:
		root.get_node("Localization").set_locale(locale)
		room.update_progress([], 0, 0, 0, [], [], locale == "en")
		for id: String in room._plates:
			var plate: Label3D = room._plates[id]
			room.focus_on(id)
			room.set_zoom(1.0)
			room._process(0.0)
			for frame: int in 5: await process_frame
			await physics_frame
			var point := room.camera.unproject_position(plate.global_position) * room.size / Vector2(room.viewport.size)
			var hit := room._pick(point)
			print("PLATE ", locale, " ", id, " bounds=", room.region_bounds(id), " pixel=", point, " hit=", hit)
			await RenderingServer.frame_post_draw
			var pixels := room.viewport.get_texture().get_image()
			var file := "res://.godot/plate-" + locale + "-" + id + ".png"
			if pixels.get_size() != SIZE or pixels.save_png(file) != OK or hit != id:
				failures += 1
	print(("PASS: " if failures == 0 else "FAIL: "), "focused plates, failures=", failures)
	quit(0 if failures == 0 else 1)
