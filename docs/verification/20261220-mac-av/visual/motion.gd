extends SceneTree
const Room = preload("res://src/lab/lab_room_3d.gd")

func _init() -> void: call_deferred("run")

func settle(frames: int = 8) -> void:
	for frame: int in frames: await process_frame

func run() -> void:
	if not OS.get_user_data_dir().replace("\\", "/").contains("/VonNeumannBottleneckChecks/"):
		quit(1)
		return
	ProjectSettings.set_setting("game/reduced_motion",true)
	ProjectSettings.set_setting("game/edition","game")
	root.get_node("Localization").set_locale("zh_CN")
	var hub: Control = load("res://src/ui/prototype_hub.tscn").instantiate()
	root.add_child(hub)
	await settle(12)
	var lab: Control = hub.laboratory
	var room: Room = lab.room
	lab.leave_terminal()
	root.mode = Window.MODE_WINDOWED
	await create_timer(0.65).timeout
	root.min_size = Vector2i.ZERO
	root.content_scale_size = Vector2i(1280,720)
	root.size = root.content_scale_size
	await settle()
	room.set_physics_process(false)
	room._set_hover("")
	lab.set_process(false)
	room.set_process(false)
	ProjectSettings.set_setting("game/reduced_motion",false)
	var previous: Image
	var board := Rect2i(1089,235,104,173)
	var terminal := Rect2i(434,324,211,79)
	for step: int in 12:
		room.set_look(Vector2(0.0005 * step, 0))
		room._process(2.0)
		await settle(2)
		await RenderingServer.frame_post_draw
		var pixels := root.get_texture().get_image()
		if pixels.get_size() != Vector2i(1280,720):
			quit(1)
			return
		if previous != null:
			for rect: Rect2i in [board,terminal]:
				var total := 0.0
				var spikes := 0
				for x: int in range(rect.position.x,rect.end.x):
					for y: int in range(rect.position.y,rect.end.y):
						var change := absf(previous.get_pixel(x,y).get_luminance() - pixels.get_pixel(x,y).get_luminance())
						total += change
						if change > 0.1: spikes += 1
				print("MOTION ", "board" if rect == board else "terminal", " ",step," ",total," ", spikes)
		previous = pixels
	print("PASS: room motion review")
	quit()
