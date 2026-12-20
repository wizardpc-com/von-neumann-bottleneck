extends SceneTree
## Isolated real Hub. Earn tutorial progress through the controller and keep a
## generated work through the session API. Neither case grants a chapter skip.
const Room = preload("res://src/lab/lab_room_3d.gd")
const Session = preload("res://experiments/creation/session.gd")
const Files = preload("res://experiments/candidate_session/files.gd")
const CAPTURES := "res://.godot/room-av"
var checks: int = 0
var failures: int = 0
var output: Array = []

func _init() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func settle(frames: int = 8) -> void:
	for frame: int in frames:
		await process_frame

func earn_tutorial() -> void:
	check(root.get_node("TaskNavigation").enter("hardware_foundations/tutorial"), "Open the first lesson")
	await settle()
	var host: Control = current_scene as Control
	check(host != null and host.current_level_id == &"tutorial", "Tutorial controller ready")
	if failures: return
	if host.mission_briefing_active: host._start_building_from_briefing()
	host._on_connection_request(&"A_IN", 0, &"NOT_1", 0)
	host._on_connection_request(&"NOT_1", 0, &"LAMP", 0)
	host.input_a_button.button_pressed = true
	host._run_debug()
	host._on_disconnection_request(&"NOT_1", 0, &"LAMP", 0)
	host._on_connection_request(&"NOT_1", 0, &"LAMP", 0)
	await settle()
	check(host.completed_levels.get(&"tutorial", false), "Reconnection earned first light")
	host._dismiss_level_completion()
	host._save_active_workbench()
	check(root.get_node("GlobalSave").save_game(true), "Save isolated tutorial")
	unload_current_scene()
	await settle()

func keep_fixture() -> void:
	var writer := Session.new()
	check(writer.open().get("writable", false), "Open isolated Creation session")
	writer.data.draft.length = 32
	check(writer.train().ok and writer.transport([0, 1, 0, 2], "predictive").ok, "Train and restore packet")
	check(writer.set_mode("predict").ok and writer.begin_prediction("practice").ok, "Start practice")
	for step: int in 32:
		if failures or writer.prediction.finished: break
		check(writer.commit_prediction().ok and writer.reveal_prediction().ok, "Commit before reveal")
	if not failures and writer.prediction.finished and writer.set_mode("generate").ok and writer.generate().ok:
		var kept: Dictionary = writer.save_work("QA · Dawn")
		if kept.ok: output = kept.work.output.duplicate()
	writer.close()
	check(output.size() == 32, "Save one complete 32-cell QA work")

func observe(room: Room, dimensions: Vector2i, tag: String) -> void:
	await physics_frame
	var hits: Dictionary = {}
	for id: String in room._plates:
		var plate: Label3D = room._plates[id]
		var point := room.camera.unproject_position(plate.global_position) * room.size / Vector2(room.viewport.size)
		hits[id] = room._pick(point)
		check(hits[id] == id, "Nameplate triangle opens " + id + " " + tag)
	print("ROOM_PLATES ", tag, " ", hits)
	if DisplayServer.get_name() == "headless": return
	var intervals: Array[float] = []
	var start := Time.get_ticks_usec()
	for frame: int in 30:
		await process_frame
		var now := Time.get_ticks_usec()
		intervals.append((now - start) / 1000.0)
		start = now
	intervals.sort()
	print("ROOM_FRAME ", tag, " median_ms=", intervals[15], " p95_ms=", intervals[28],
		" draws=", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		" colliders=", room._colliders.size())
	# Keep the host pointer from selecting an object in just one of the two images.
	room.set_physics_process(false)
	room._set_hover("")
	await settle(3)
	await RenderingServer.frame_post_draw
	var pixels := root.get_texture().get_image()
	check(pixels.get_size() == dimensions, "Raw screenshot size " + tag + " actual " + str(pixels.get_size()))
	if pixels.get_size() == dimensions:
		check(pixels.save_png(CAPTURES.path_join(tag + ".png")) == OK, "Save " + tag)
	room.set_physics_process(true)

func check_rim(mesh: Mesh) -> void:
	var arrays := mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var starts := {}
	var ends := {}
	var segments := 0
	var span := 0.0
	var minimum := INF
	var maximum := -INF
	for i: int in range(0, indices.size(), 3):
		# Only the horizontal edge of a side triangle. Upper edges run
		# backwards in the triangle winding relative to the lower ones.
		for j: int in 3:
			var a := indices[i + j]
			var b := indices[i + (j + 1) % 3]
			var c := indices[i + (j + 2) % 3]
			var y := vertices[a].y
			if y != vertices[b].y or y == vertices[c].y: continue
			var first := b if y > 0 else a
			var last := a if y > 0 else b
			var delta := uv[last].x - uv[first].x
			var density := delta / vertices[a].distance_to(vertices[b])
			minimum = minf(minimum, density)
			maximum = maxf(maximum, density)
			if is_zero_approx(uv[first].x): starts[y] = vertices[first]
			if is_equal_approx(uv[last].x, 1.0): ends[y] = vertices[last]
			span += delta
			segments += 1
	print("ROOM_RIM segments=", segments, " total_u=", span, " density=", minimum, " to ", maximum)
	check(segments == 56 and is_equal_approx(span, 2.0), "One complete repeat around each rim")
	check(starts.size() == 2 and starts == ends, "Both U seams meet at identical positions")
	check(minimum > 0.0 and maximum <= minimum * 1.001, "Uniform, forward U across arcs and straight edges")

func check_furnishings(room: Room) -> void:
	var dust := room._dust
	check(dust is CPUParticles3D and dust.amount == 4 and dust.is_visible_in_tree(),
		"Four CPU dust motes remain visible in the lab")
	check(is_equal_approx(dust.lifetime, 8.0) and is_equal_approx(dust.preprocess, 8.0)
		and dust.position.is_equal_approx(Vector3(-1.8, 2.1, 2.8)), "Dust lifetime, warm-up and position")
	check(dust.emission_shape == CPUParticles3D.EMISSION_SHAPE_BOX
		and dust.emission_box_extents.is_equal_approx(Vector3(0.9, 0.5, 0.4))
		and dust.gravity.is_equal_approx(Vector3(0, 0.012, 0))
		and is_equal_approx(dust.initial_velocity_min, 0.015) and is_equal_approx(dust.initial_velocity_max, 0.03),
		"Dust stays in the original light pool with the same upward drift")
	var mote := dust.mesh as SphereMesh
	check(mote != null and is_equal_approx(mote.radius, 0.008) and is_equal_approx(mote.height, 0.016)
		and mote.material is StandardMaterial3D and (mote.material as StandardMaterial3D).albedo_color.a > 0.0,
		"Each mote has a nontransparent sphere to draw")
	# A cover must not consist of coplanar pieces fighting for depth. Its
	# upper and lower faces and rim share one collider and one drawn surface.
	var covers := room.model.find_children("Handbook | cloth cover*", "MeshInstance3D", true, false)
	check(covers.size() == 2, "Two single-piece cloth covers")
	var normal_count := 0
	var bottom := AABB()
	for cover: MeshInstance3D in covers:
		var bounds := cover.global_transform * cover.get_aabb()
		if not bottom.has_volume() or bounds.position.y < bottom.position.y: bottom = bounds
		check(cover.mesh.get_surface_count() == 1, "Continuous cover surface")
		check(cover.get_aabb().size.is_equal_approx(Vector3(1.19, 0.045, 0.84)), "Cover silhouette retained")
		check_rim(cover.mesh)
		var faces := cover.mesh.get_faces()
		var area := 0.0
		for i: int in range(0, faces.size(), 3):
			var cross := (faces[i + 1] - faces[i]).cross(faces[i + 2] - faces[i])
			if cross.y < 0.0 and faces[i].y > 0.0:
				area += -cross.y * 0.5
		if area > 0.98 and area < 1.0: normal_count += 1
	check(normal_count == 2, "Both upper surfaces face up without overlapping caps")
	var stand := room.model.find_child("Reader integral wedge", true, false) as MeshInstance3D
	var desk := room.model.find_child("Workstation | floating ceramic top", true, false) as MeshInstance3D
	var pad := stand.global_transform * stand.get_aabb()
	var surface := desk.global_transform * desk.get_aabb()
	print("ROOM_BOOK desk=", surface.end.y, " pad=", pad, " cover=", bottom.position.y)
	check(is_equal_approx(pad.position.y, surface.end.y) and is_equal_approx(pad.end.y, bottom.position.y),
		"Handbook pad touches the desktop and underside of the book")
	# Inset past the corner radius so even the square pad corners stay hidden.
	check(pad.position.x >= bottom.position.x + 0.055 and pad.end.x <= bottom.end.x - 0.055
		and pad.position.z >= bottom.position.z + 0.055 and pad.end.z <= bottom.end.z - 0.055,
		"Stand stays inside the lower cloth cover")
	var blocker := stand.find_children("*", "StaticBody3D", true, false).front() as StaticBody3D
	check(blocker.collision_layer == Room.BLOCKER_LAYER and stand not in room._region_meshes.handbook,
		"Pad remains passive and cannot enlarge the handbook focus")
	var collision := blocker.get_child(0) as CollisionShape3D
	var contained := true
	for vertex: Vector3 in (collision.shape as ConcavePolygonShape3D).get_faces():
		if not pad.grow(0.0001).has_point(collision.global_transform * vertex): contained = false
	check(contained, "The old angled blocker cannot pierce the pages")
	var lamp := room.model.find_child("Lamp | shade", true, false) as MeshInstance3D
	var shade := lamp.mesh as CylinderMesh
	var triangle := lamp.find_children("*", "CollisionShape3D", true, false).front() as CollisionShape3D
	var points := (triangle.shape as ConcavePolygonShape3D).get_faces()
	var radius := 0.0
	for point: Vector3 in points:
		if is_equal_approx(point.y, shade.height * 0.5):
			radius = maxf(radius, Vector2(point.x, point.z).length())
	print("ROOM_SHADE top=", shade.top_radius, " collider=", radius)
	# Trimesh vertices round slightly (0.160031 for 0.16 on the M2). Allow
	# 0.0001 room units, far below a pixel or the old 0.16 overhang.
	check(absf(radius - shade.top_radius) <= 0.0001, "Tapered lamp blocker follows its visible shade")

func review(stage: String, locale: String) -> void:
	root.get_node("Localization").set_locale(locale)
	var hub: Control = load("res://src/ui/prototype_hub.tscn").instantiate()
	root.add_child(hub)
	await settle(12)
	var lab: Control = hub.laboratory
	var room: Room = lab.room
	lab.leave_terminal()
	await settle(12)
	check(room.is_visible_in_tree() and not lab.room_focus and room._interaction_enabled, "Neutral room " + stage)
	if stage == "empty" and locale == "zh_CN": check_furnishings(room)
	check(room.display_state.first_light == (stage != "empty"), "First light " + stage)
	check(room.display_state.latest_output == output, "Actual stored work " + stage)
	var board := room.model.find_child("Works | blue graphite recess", true, false) as MeshInstance3D
	var shelf := room.model.find_child("Works | deep shelf", true, false) as MeshInstance3D
	var shelf_top: float = (shelf.global_transform * shelf.get_aabb()).end.y
	for frame: Array in room._gallery:
		var last_cell: Label3D = frame.back()
		check(last_cell.global_position.y > shelf_top and board.get_aabb().position.y < last_cell.position.y, "Saved cells clear the shelf")
	var panel := room.model.find_child("Achievements | ceramic inset", true, false) as MeshInstance3D
	var backing := panel.global_transform * panel.get_aabb()
	for rim: MeshInstance3D in room.model.find_children("Achievements | medal rim*", "MeshInstance3D", true, false):
		var bounds := rim.global_transform * rim.get_aabb()
		check(bounds.position.y >= backing.position.y and bounds.end.y <= backing.end.y, "Seals stay on the panel")
	for i: int in room._work_pixels.size():
		check(room._work_pixels[i].visible == (i < output.size()), "Only saved pixels " + stage)
	if root.mode != Window.MODE_WINDOWED:
		root.mode = Window.MODE_WINDOWED
		await create_timer(0.65).timeout
	root.min_size = Vector2i.ZERO
	for dimensions: Vector2i in [Vector2i(1280, 720), Vector2i(1600, 900)]:
		root.content_scale_size = dimensions
		root.size = dimensions
		await settle(12)
		if root.size != dimensions:
			root.size = dimensions
			await settle(12)
		check(room.size == Vector2(dimensions), "Exact room size " + stage)
		await observe(room, dimensions, "%s-%s-%dx%d" % [stage, locale, dimensions.x, dimensions.y])
	hub.queue_free()
	await settle()

func run() -> void:
	check(OS.get_user_data_dir().replace("\\", "/").contains("/VonNeumannBottleneckChecks/"), "Isolated QA only")
	check(Files.transaction_paths(Session.default_path()).is_empty(), "Fresh Creation profile only")
	if failures:
		quit(1)
		return
	ProjectSettings.set_setting("game/reduced_motion", true)
	ProjectSettings.set_setting("game/yi_text_speed", "instant")
	ProjectSettings.set_setting("game/edition", "game")
	ProjectSettings.set_setting("candidate/creation_enabled", true)
	root.get_node("GlobalSave").configure_for_test("user://av-game.json", "user://av-workbench.json")
	DirAccess.make_dir_recursive_absolute(CAPTURES)
	for stage: String in ["empty", "tutorial", "work"]:
		if stage == "tutorial": await earn_tutorial()
		if stage == "work": keep_fixture()
		if failures: break
		for locale: String in ["zh_CN", "en"]:
			await review(stage, locale)
	print(("PASS: " if failures == 0 else "FAIL: ") + "room AV visual %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
