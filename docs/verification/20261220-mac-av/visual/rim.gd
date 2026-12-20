extends SceneTree
## Install as tests/test_room_av_visual_rim.gd in a fresh isolated QA copy.
const Room = preload("res://src/lab/lab_room_3d.gd")
const SIZE := Vector2i(1280, 720)

func _init() -> void: call_deferred("run")

func capture(room: Room, tag: String) -> bool:
	for i: int in 5: await process_frame
	await RenderingServer.frame_post_draw
	var pixels := room.viewport.get_texture().get_image()
	print("ROOM_RIM ", tag, " ", pixels.get_size())
	return pixels.get_size() == SIZE and pixels.save_png("res://.godot/rim-" + tag + ".png") == OK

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
	room.camera.position = Vector3(-0.26, 1.91, 3.05)
	room.camera.look_at(Vector3(-1.115, 1.57, 3.05), Vector3.UP)
	room.camera.fov = 33.0
	var covers := room.model.find_children("Handbook | cloth cover*", "MeshInstance3D", true, false)
	if covers.size() != 2:
		push_error("Expected two handbook covers")
		quit(1)
		return
	var cloth := (covers[0] as MeshInstance3D).material_override as StandardMaterial3D
	var texture := cloth.normal_texture as NoiseTexture2D
	var deadline := Time.get_ticks_msec() + 5000
	while texture.get_image() == null and Time.get_ticks_msec() < deadline:
		await process_frame
	if texture.get_image() == null or not await capture(room, "cloth"):
		quit(1)
		return
	# Compare the real handbook arrival as well as the side inspection.
	var side_view := room.camera.global_transform
	var side_fov := room.camera.fov
	room.focus_on("handbook")
	room.set_zoom(1.0)
	room._process(0.0)
	await physics_frame
	var plate: Label3D = room._plates.handbook
	var point := room.camera.unproject_position(plate.global_position) * room.size / Vector2(room.viewport.size)
	var hit := room._pick(point)
	print("ROOM_RIM focus=", room.region_bounds("handbook"), " plate=", point, " hit=", hit)
	if hit != "handbook" or not await capture(room, "focus"):
		quit(1)
		return
	room.camera.global_transform = side_view
	room.camera.fov = side_fov
	# A second, diagnostic render maps 64 light/dark pairs around the rim.
	# Both covers keep their actual mesh, camera and silhouette.
	var ruler := ShaderMaterial.new()
	ruler.shader = Shader.new()
	ruler.shader.code = """
shader_type spatial;
render_mode unshaded;
varying float side;
void vertex() { side = 1.0 - abs(NORMAL.y); }
void fragment() {
	float band = step(0.5, fract(UV.x * 64.0));
	ALBEDO = mix(vec3(0.018, 0.072, 0.094), vec3(0.64, 0.75, 0.72), band * side);
}
"""
	for cover: MeshInstance3D in covers:
		cover.material_override = ruler
	if not await capture(room, "ruler"):
		quit(1)
		return
	print("PASS: handbook cloth and U ruler at ", SIZE)
	quit()
