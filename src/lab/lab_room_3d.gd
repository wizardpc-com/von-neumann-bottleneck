extends SubViewportContainer
## Presentation-only room. No simulation, progression, or save authority.
signal activated(id: String)
signal hover_changed(id: String)

const BrandIdentity = preload("res://src/ui/brand_identity.gd")
const Palette = preload("res://src/lab/lab_palette.gd")
const LabState = preload("res://src/lab/lab_state.gd")
const DISPLAY_FONT = preload("res://assets/fonts/interface_regular.tres")
const WORK_COLORS := [Color("7fcbd6"), Color("f0c674"), Color("aab6e6"), Color("7fd8a4")]
const MODEL_PATH := "res://assets/lab/laboratory.glb"
const HOTSPOT_LAYER := 1 << 8
const BLOCKER_LAYER := 1 << 9
const OBSERVATION := Vector3(0.0, 4.35, 10.75)
const TARGET := Vector3(0.0, 2.55, -0.25)
const PREFIXES := {
	"Terminal |": "terminal", "Archive |": "archive", "Journey |": "journey",
	"Works |": "works", "Achievements |": "achievements", "Handbook |": "handbook",
	"Settings |": "settings", "Letter |": "feedback", "Status globe |": "globe",
}

var viewport: SubViewport
var camera: Camera3D
var model: Node3D
var _neutral_basis: Basis
var _look_target := Vector2.ZERO
var _look_current := Vector2.ZERO
var _zoom: float = 0.0
var _interaction_enabled: bool = true
var _pending_clicks: Array[Vector2] = []
var _hovered: String = ""
var _screen: MeshInstance3D
var standby_viewport: SubViewport
var _globe_player: AnimationPlayer
var _globe_material: BaseMaterial3D
var _globe_light: OmniLight3D
## Snapshot only: callers cannot mutate the renderer's authoritative input copy.
var display_state: Dictionary:
	get:
		return _display_state.duplicate(true)
var _display_state: Dictionary = {}
var _plates: Dictionary = {}
var _chapter_lights: Array[StandardMaterial3D] = []
var _gallery: Array = []
var _idle_time: float = 0.0
var _dust: GPUParticles3D
var _station_labels: Array[Label3D] = []
var _board_viewport: SubViewport
var _board_title: Label
var _board_total: Label
var _board_rows: Array[Dictionary] = []
var _works_title: Label3D
var _works_name: Label3D
var _work_pixels: Array[Label3D] = []
var _achievement_label: Label3D
var _colliders: Array[CollisionObject3D] = []
var _collider_meshes: Array[MeshInstance3D] = []
## Visible meshes per semantic object: camera travel aims at them, hover lights them.
var _region_meshes: Dictionary = {}
var _focus_point: Vector3 = TARGET
var _focus_fov: float = 12.0
# How far along the line to the object the camera travels at full zoom.
var _focus_dolly: float = 0.0
var _hover_material: StandardMaterial3D
var _hover_glow: float = 0.0
var _confirmation: Control
var _confirmation_parent: Node
var _screen_events: Array[InputEventMouse] = []
var _standby_text: Control
## Standby glass: what the terminal is about to offer, readable from the room.
var _standby_header: Label
var _standby_count: Label
var _standby_kicker: Label
var _standby_title: Label
var _standby_note: Label
var _standby_bar: ProgressBar
var _standby_prompt: Label
var _standby_info: Dictionary = {}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_PASS
	viewport = SubViewport.new()
	viewport.own_world_3d = true
	viewport.gui_disable_input = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.msaa_3d = Viewport.MSAA_2X
	viewport.positional_shadow_atlas_size = 4096
	add_child(viewport)
	mouse_exited.connect(func() -> void: _set_hover(""))
	var packed := load(MODEL_PATH) as PackedScene
	if packed == null:
		push_error("Laboratory model could not be loaded: " + MODEL_PATH)
		return
	model = packed.instantiate() as Node3D
	viewport.add_child(model)
	for node in model.find_children("*", "Camera3D", true, false):
		(node as Camera3D).current = false
	for node in model.find_children("*", "Light3D", true, false):
		(node as Light3D).visible = false
	camera = Camera3D.new()
	camera.name = "FixedObservationCamera"
	viewport.add_child(camera)
	camera.position = OBSERVATION
	camera.fov = _room_fov()
	camera.look_at(TARGET, Vector3.UP)
	_neutral_basis = camera.basis
	camera.current = true
	_screen = model.find_child("Terminal | single blank glass", true, false) as MeshInstance3D
	_setup_screen()
	_setup_environment()
	_setup_globe()
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		var mesh_name := str(mesh.name)
		# The imported artwork is a concept, never an earned player record.
		if mesh_name.begins_with("Journey |") and mesh_name != "Journey | blank panel":
			mesh.hide()
		if mesh_name.begins_with("Works |") and mesh_name not in ["Works | recessed surround", "Works | blue graphite recess", "Works | deep shelf", "Works | concealed upper diffuser"]:
			mesh.hide()
		if mesh_name.begins_with("Achievements |") and mesh_name not in ["Achievements | sculpted wall inset", "Achievements | ceramic inset", "Achievements | unprinted plaque"]:
			mesh.hide()
		if mesh_name == "Reader integral wedge":
			# The original sloped stand cut through the flat handbook. Keep
			# its material and passive blocker, with a flush pad under the cover.
			var pad := BoxMesh.new()
			var desktop := 1.425
			var book_bottom := 1.46 - 0.045 * 0.5
			pad.size = Vector3(1.06, book_bottom - desktop, 0.68)
			pad.material = mesh.get_active_material(0)
			mesh.mesh = pad
			mesh.global_transform = Transform3D(Basis.IDENTITY, Vector3(-1.71, (desktop + book_bottom) * 0.5, 3.05))
		_add_mesh_collision(mesh)
	_setup_furnishings()
	_setup_status_displays()
	_hover_material = StandardMaterial3D.new()
	_hover_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_hover_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_hover_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_hover_material.albedo_color = Color(0.0, 0.0, 0.0, 0.0)
	update_progress([], 0, 0, 0)

func set_look(normalized: Vector2) -> void:
	# Camera forward is -Z; screen Y grows downwards. Turn toward the pointer.
	_look_target = -normalized.clamp(Vector2(-1.0, -1.0), Vector2.ONE) * Vector2(12.0, 6.0)

func _room_fov() -> float:
	# Preserve the side-wall composition when the window is narrower than 16:9.
	var aspect: float = size.x / maxf(size.y, 1.0)
	return rad_to_deg(2.0 * atan((20.25 / 48.0) * maxf(1.0, (16.0 / 9.0) / maxf(aspect, 0.01))))

func set_zoom(amount: float) -> void:
	_zoom = clampf(amount, 0.0, 1.0)

## Aim later set_zoom() travel at one object. The terminal keeps the original
## straight push into the glass; other objects turn the camera toward themselves.
## The camera walks part of the way (a dolly, not a telephoto squeeze) and
## narrows its view until the object fills the frame.
func focus_on(id: String) -> void:
	_focus_point = TARGET
	_focus_dolly = 0.0
	_focus_fov = 12.0
	var bounds := region_bounds(id)
	var half_extent: float = tan(deg_to_rad(6.0)) * OBSERVATION.distance_to(TARGET)
	if id != "terminal":
		if not bounds.has_volume():
			return
		_focus_point = bounds.get_center()
		half_extent = maxf(bounds.size.x, bounds.size.y) * 0.5 * 1.25
	_focus_dolly = 0.42 if id == "terminal" else 0.5
	var distance: float = OBSERVATION.distance_to(_focus_point) * (1.0 - _focus_dolly)
	_focus_fov = clampf(rad_to_deg(2.0 * atan(half_extent / distance)), 8.0, 46.0)

## Projected bounds of one object, in this container's pixels, for the
## current camera. Empty when the object is unknown or behind the camera.
func region_screen_rect(id: String) -> Rect2:
	var bounds := region_bounds(id)
	if id == "terminal": return screen_rect()
	if camera == null or not bounds.has_volume(): return Rect2()
	var result := Rect2()
	for index in range(8):
		var point: Vector3 = bounds.get_endpoint(index)
		if camera.is_position_behind(point): return Rect2()
		var pixel := camera.unproject_position(point) * size / Vector2(viewport.size)
		result = Rect2(pixel, Vector2.ZERO) if index == 0 else result.expand(pixel)
	return result

func region_bounds(id: String) -> AABB:
	var result := AABB()
	var first: bool = true
	for mesh: MeshInstance3D in _region_meshes.get(id, []):
		if not mesh.is_visible_in_tree() or mesh.mesh == null:
			continue
		var box: AABB = mesh.global_transform * mesh.get_aabb()
		result = box if first else result.merge(box)
		first = false
	return result

func set_interaction_enabled(enabled: bool) -> void:
	_interaction_enabled = enabled
	if not enabled:
		_pending_clicks.clear()
		_set_hover("")

func _process(delta: float) -> void:
	if camera == null:
		return
	var reduced := bool(ProjectSettings.get_setting("game/reduced_motion", false))
	if _globe_player != null:
		_globe_player.speed_scale = 0.0 if reduced else 1.0
	if reduced:
		_look_current = Vector2.ZERO
	else:
		_look_current = _look_current.lerp(_look_target, 1.0 - exp(-10.0 * delta))
	_idle_time = 0.0 if reduced else _idle_time + delta
	for index in range(_chapter_lights.size()):
		if _chapter_lights[index].emission_enabled:
			_chapter_lights[index].emission_energy_multiplier = 0.5 if reduced else 0.5 + 0.12 * sin(_idle_time * 0.6 + index * 0.7)
	if _dust != null:
		_dust.emitting = not reduced
		_dust.speed_scale = 0.0 if reduced else 1.0
	for id: String in _plates:
		(_plates[id] as Label3D).modulate = Palette.ACCENT_DEEP.darkened(0.35) if id == _hovered else Palette.LAB_INK
	var looking: Basis = _neutral_basis * Basis(Vector3.UP, deg_to_rad(_look_current.x)) * Basis(Vector3.RIGHT, deg_to_rad(_look_current.y))
	var aim: Basis = Transform3D(Basis(), OBSERVATION).looking_at(_focus_point, Vector3.UP).basis
	# Turn toward the object early, walk toward it, and narrow the view last,
	# so the move reads as one step forward rather than a zoom lens.
	camera.basis = looking.slerp(aim, smoothstep(0.0, 0.55, _zoom))
	camera.position = OBSERVATION.lerp(_focus_point, _focus_dolly * smoothstep(0.0, 1.0, _zoom))
	var base_fov: float = _room_fov()
	camera.fov = base_fov * pow(_focus_fov / base_fov, smoothstep(0.15, 1.0, _zoom))
	var glow_target: float = 0.0 if _hovered.is_empty() or not _interaction_enabled else 1.0
	_hover_glow = glow_target if reduced else move_toward(_hover_glow, glow_target, delta * 6.0)
	# A quiet cool lift links the physical object to the terminal accent.
	var breathe: float = 1.0 if reduced else 0.82 + 0.18 * sin(Time.get_ticks_msec() * 0.0035)
	_hover_material.albedo_color = Color(0.09, 0.14, 0.15, _hover_glow * breathe)

## Return projected glass bounds in this container's local pixel coordinates.
func screen_rect() -> Rect2:
	if _screen == null or camera == null:
		return Rect2()
	var bounds := _screen.get_aabb()
	var result := Rect2()
	for index in range(8):
		var point: Vector3 = _screen.global_transform * bounds.get_endpoint(index)
		if camera.is_position_behind(point):
			return Rect2()
		var pixel := camera.unproject_position(point) * size / Vector2(viewport.size)
		if index == 0:
			result = Rect2(pixel, Vector2.ZERO)
		else:
			result = result.expand(pixel)
	return result

## Draw on the glass itself, so perspective, rounded corners and occlusion agree.
func _setup_screen() -> void:
	if _screen == null: return
	standby_viewport = SubViewport.new()
	standby_viewport.size = Vector2i(1024, 470)
	standby_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	viewport.add_child(standby_viewport)
	standby_viewport.disable_3d = true
	standby_viewport.handle_input_locally = false
	var background := ColorRect.new()
	background.color = Color("101f29")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	standby_viewport.add_child(background)
	var localization: Node = get_node_or_null("/root/Localization")
	var english: bool = localization != null and localization.current_locale() == "en"
	var margin := MarginContainer.new(); margin.name = "StandbyGlass"
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right"]: margin.add_theme_constant_override("margin_" + side, 64)
	margin.add_theme_constant_override("margin_top", 40); margin.add_theme_constant_override("margin_bottom", 38)
	standby_viewport.add_child(margin)
	_standby_text = margin
	var column := VBoxContainer.new(); column.add_theme_constant_override("separation", 10)
	margin.add_child(column)
	var top := HBoxContainer.new(); top.add_theme_constant_override("separation", 14); column.add_child(top)
	var brand_symbol: Texture2D = BrandIdentity.symbol_texture()
	if brand_symbol != null:
		var mark := TextureRect.new(); mark.name = "StandbyBrandSymbol"
		mark.texture = brand_symbol
		mark.custom_minimum_size = Vector2(32, 32)
		mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mark.focus_mode = Control.FOCUS_NONE
		top.add_child(mark)
	_standby_header = _glass_label(top, "Yi · learning program" if english else "壹 · 学习程序", 26, Color("7f98a6"))
	_standby_header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_standby_count = _glass_label(top, "", 26, Color("7f98a6"))
	var rule := ColorRect.new(); rule.color = Color("2a4254"); rule.custom_minimum_size.y = 2; column.add_child(rule)
	var space := Control.new(); space.size_flags_vertical = Control.SIZE_EXPAND_FILL; column.add_child(space)
	_standby_kicker = _glass_label(column, "", 28, Color("7fcbd6"))
	_standby_title = _glass_label(column, "", 54, Color("e2ebef"))
	_standby_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_standby_title.clip_text = true
	_standby_note = _glass_label(column, "", 26, Color("a9bccb"))
	_standby_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var space2 := Control.new(); space2.size_flags_vertical = Control.SIZE_EXPAND_FILL; column.add_child(space2)
	_standby_bar = ProgressBar.new(); _standby_bar.show_percentage = false
	_standby_bar.custom_minimum_size.y = 8
	var track := StyleBoxFlat.new(); track.bg_color = Color("1b2e3c"); track.set_corner_radius_all(4)
	var fill := StyleBoxFlat.new(); fill.bg_color = Color("7fcbd6"); fill.set_corner_radius_all(4)
	_standby_bar.add_theme_stylebox_override("background", track); _standby_bar.add_theme_stylebox_override("fill", fill)
	column.add_child(_standby_bar)
	_standby_prompt = _glass_label(column, "", 28, Color("b9dcd9"))
	_standby_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	set_standby(_standby_info if not _standby_info.is_empty() else {"english": english, "new_player": true})
	var bounds: AABB = _screen.get_aabb()
	var material := ShaderMaterial.new()
	material.shader = preload("res://src/lab/lab_screen.gdshader")
	material.set_shader_parameter("display_texture", standby_viewport.get_texture())
	material.set_shader_parameter("screen_bounds", Vector4(bounds.position.x, bounds.position.y, bounds.size.x, bounds.size.y))
	_screen.material_override = material

func _glass_label(parent: Node, value: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_override("font", DISPLAY_FONT)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label

## Presentation only: the same next task and counts the terminal itself offers.
## info: english, new_player, next_label, next_chapter, completed, total, just_done
func set_standby(info: Dictionary) -> void:
	_standby_info = info.duplicate()
	if _standby_title == null: return
	var english: bool = bool(info.get("english", false))
	var completed: int = int(info.get("completed", 0))
	var total: int = int(info.get("total", 0))
	_standby_header.text = "Yi · learning program" if english else "壹 · 学习程序"
	_standby_count.text = ("%d / %d" % [completed, total]) if total > 0 else ""
	_standby_bar.max_value = maxi(1, total)
	_standby_bar.value = completed
	_standby_bar.visible = total > 0
	var just_done: String = str(info.get("just_done", ""))
	if bool(info.get("new_player", false)):
		_standby_kicker.text = "First step" if english else "第一步"
		_standby_title.text = "Connect one wire" if english else "从一根线开始"
		_standby_note.text = "Connect it, run it, see why the lamp is on or off." if english else "接好、运行，再看看灯为什么亮或灭。"
	else:
		var chapter: String = str(info.get("next_chapter", ""))
		_standby_kicker.text = ("Next" if english else "下一项") + ((" · " + chapter) if not chapter.is_empty() else "")
		var title: String = str(info.get("next_label", ""))
		# The kicker already names the chapter (序章·半加器 → 半加器).
		for separator: String in [" · ", "·"]:
			if not chapter.is_empty() and title.begins_with(chapter + separator): title = title.trim_prefix(chapter + separator)
		_standby_title.text = title
		_standby_note.text = (("Just finished: " if english else "刚完成：") + just_done) if not just_done.is_empty() else ""
	_standby_note.visible = not _standby_note.text.is_empty()
	_standby_prompt.text = "Enter · open terminal" if english else "Enter · 打开终端"
	if standby_viewport != null and not confirmation_active():
		standby_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE

## Reuse the terminal's controls on its actual glass, including perspective and occlusion.
func show_confirmation(view: Control) -> void:
	_confirmation_parent = view.get_parent()
	_confirmation = view
	_standby_text.hide()
	standby_viewport.size_2d_override = Vector2i(512, 235)
	standby_viewport.size_2d_override_stretch = true
	view.reparent(standby_viewport)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	standby_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_screen_events.clear()

func dismiss_confirmation() -> void:
	if not is_instance_valid(_confirmation): return
	_confirmation.reparent(_confirmation_parent)
	_confirmation.scale = Vector2.ONE
	_confirmation.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_confirmation = null
	_confirmation_parent = null
	standby_viewport.size_2d_override = Vector2i.ZERO
	_standby_text.show()
	_screen_events.clear()
	standby_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE

func confirmation_active() -> bool:
	return is_instance_valid(_confirmation)

## The nearest visible surface must be the glass; the bezel and other objects block clicks.
func screen_position(pixel: Vector2) -> Vector2:
	if camera == null or _screen == null or not Rect2(Vector2.ZERO, size).has_point(pixel): return Vector2(-1, -1)
	var viewport_pixel := pixel * Vector2(viewport.size) / size.max(Vector2.ONE)
	var origin := camera.project_ray_origin(viewport_pixel)
	var query := PhysicsRayQueryParameters3D.create(origin, origin + camera.project_ray_normal(viewport_pixel) * 60.0, HOTSPOT_LAYER | BLOCKER_LAYER)
	query.collide_with_areas = true
	query.hit_back_faces = true
	var hit := model.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty() or hit.collider.get_parent() != _screen: return Vector2(-1, -1)
	var point: Vector3 = _screen.to_local(hit.position)
	var bounds := _screen.get_aabb()
	var uv := (Vector2(point.x, point.y) - Vector2(bounds.position.x, bounds.position.y)) / Vector2(bounds.size.x, bounds.size.y)
	var resolution: Vector2i = standby_viewport.size_2d_override if confirmation_active() else standby_viewport.size
	return Vector2(uv.x, 1.0 - uv.y) * Vector2(resolution)

## Immediate test/API pick; call after the physics world has settled.
## Normal GUI input is queued instead, so physics space is never queried locked.
func activate_at(pixel: Vector2) -> String:
	var id := _pick(pixel)
	if not id.is_empty():
		activated.emit(id)
	return id

func _gui_input(event: InputEvent) -> void:
	if confirmation_active():
		if event is InputEventMouse:
			_screen_events.append(event.duplicate() as InputEventMouse)
			accept_event()
		return
	if not _interaction_enabled:
		return
	if event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.button_index == MOUSE_BUTTON_LEFT and button.pressed:
			_pending_clicks.append(button.position)
			accept_event()

func _physics_process(_delta: float) -> void:
	if camera == null:
		return
	# Hidden meshes, including hidden overhead geometry, must not occlude input.
	for index in range(_colliders.size()):
		var collider := _colliders[index]
		var mesh := _collider_meshes[index]
		var layer: int = HOTSPOT_LAYER if collider.has_meta("region") else BLOCKER_LAYER
		collider.collision_layer = layer if mesh.is_visible_in_tree() else 0
	if confirmation_active():
		var events: Array[InputEventMouse] = _screen_events.duplicate()
		_screen_events.clear()
		for event: InputEventMouse in events:
			var point := screen_position(event.position)
			# Forward outside releases too, so dragging off a button cannot leave it held.
			event.position = point
			event.global_position = point
			standby_viewport.push_input(event, true)
		return
	if not _interaction_enabled or not is_visible_in_tree():
		_pending_clicks.clear()
		_set_hover("")
		return
	var clicks: Array[Vector2] = _pending_clicks.duplicate()
	_pending_clicks.clear()
	for pixel in clicks:
		activate_at(pixel)
	_set_hover(_pick(get_local_mouse_position()))

func _pick(pixel: Vector2) -> String:
	if not _interaction_enabled or camera == null or not Rect2(Vector2.ZERO, size).has_point(pixel):
		return ""
	var viewport_pixel := pixel * Vector2(viewport.size) / size.max(Vector2.ONE)
	var origin := camera.project_ray_origin(viewport_pixel)
	var query := PhysicsRayQueryParameters3D.create(origin, origin + camera.project_ray_normal(viewport_pixel) * 60.0, HOTSPOT_LAYER | BLOCKER_LAYER)
	query.collide_with_areas = true
	query.collide_with_bodies = true
	query.hit_back_faces = true
	var hit: Dictionary = model.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return ""
	var collider := hit.get("collider") as CollisionObject3D
	return str(collider.get_meta("region", "")) if collider != null else ""

func _set_hover(id: String) -> void:
	if id != _hovered:
		for mesh: MeshInstance3D in _region_meshes.get(_hovered, []):
			mesh.material_overlay = null
		_hovered = id
		# The pointed-at object itself brightens; no floating label is needed.
		for mesh: MeshInstance3D in _region_meshes.get(_hovered, []):
			if id != "terminal": mesh.material_overlay = _hover_material
		hover_changed.emit(id)

func _add_mesh_collision(mesh: MeshInstance3D, plate_region: String = "") -> void:
	if mesh.mesh == null:
		return
	var id: String = ""
	for prefix: String in PREFIXES:
		if str(mesh.name).begins_with(prefix):
			id = str(PREFIXES[prefix])
			break
	if not id.is_empty():
		var meshes: Array = _region_meshes.get(id, [])
		meshes.append(mesh)
		_region_meshes[id] = meshes
	else:
		# Wall plaques share the object's action, but stay outside its camera
		# bounds. Their own triangles still respect all intervening blockers.
		id = plate_region
	if id.is_empty() and not _has_opaque_surface(mesh):
		return
	var shape := mesh.mesh.create_trimesh_shape()
	if shape == null:
		return
	shape.backface_collision = true
	var collider: CollisionObject3D
	if id.is_empty():
		collider = StaticBody3D.new()
	else:
		var area := Area3D.new()
		area.monitoring = false
		area.monitorable = false
		collider = area
		collider.set_meta("region", id)
	collider.collision_layer = (BLOCKER_LAYER if id.is_empty() else HOTSPOT_LAYER) if mesh.is_visible_in_tree() else 0
	collider.collision_mask = 0
	mesh.add_child(collider)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collider.add_child(collision)
	_colliders.append(collider)
	_collider_meshes.append(mesh)

func _has_opaque_surface(mesh: MeshInstance3D) -> bool:
	for index in range(mesh.mesh.get_surface_count()):
		var material := mesh.get_active_material(index) as BaseMaterial3D
		if material == null or material.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
			return true
	return false

## All values are read-only presentation inputs. No unlocks or awards are created.
func update_progress(stations: Array[Dictionary], completed: int, total: int, works_count: int, tasks: Array[Dictionary] = [], works: Array = [], english: bool = false) -> void:
	var first_light: bool = false
	for task: Dictionary in tasks:
		if str(task.get("key", "")) == "hardware_foundations/tutorial":
			first_light = bool(task.get("completed", false))
	if _globe_material != null: _globe_material.emission_enabled = first_light
	if _globe_light != null: _globe_light.visible = first_light
	var current_key: String = ""
	var navigation := get_node_or_null("/root/TaskNavigation") if is_inside_tree() else null
	if navigation != null and navigation.has_method("next_task_key"):
		current_key = str(navigation.call("next_task_key"))
	var station_states: Array[Dictionary] = []
	for index in range(LabState.STATIONS.size()):
		var definition: Dictionary = LabState.STATIONS[index]
		var progress: Dictionary = stations[index] if index < stations.size() else {}
		var station_total := maxi(0, int(progress.get("total", 0)))
		var done := clampi(int(progress.get("done", 0)), 0, station_total)
		var available: bool = false
		var current: bool = false
		var has_tasks: bool = false
		for task: Dictionary in tasks:
			if int(task.get("region", -1)) not in definition.regions:
				continue
			has_tasks = true
			var unlocked := bool(task.get("unlocked", false))
			available = available or unlocked
			if unlocked and not current_key.is_empty() and str(task.get("key", "")) == current_key:
				current = true
		var finished: bool = station_total > 0 and done == station_total
		var status: String = "completed" if finished else ("current" if current else ("available" if available else ("locked" if has_tasks else "unknown")))
		var title := str(progress.get("en" if english else "zh", definition.get("en" if english else "zh", "")))
		station_states.append({"index": index, "name": title, "done": done, "total": station_total,
			"temporary": int(progress.get("temporary", 0)),
			"available": available, "current": current, "locked": has_tasks and not available and not finished, "status": status})
	_refresh_board(station_states, maxi(0, completed), maxi(0, total), english)
	for index in range(_chapter_lights.size()):
		var earned: bool = index < station_states.size() and station_states[index].status == "completed"
		_chapter_lights[index].albedo_color = Color("8ed8c5") if earned else Color("344a50")
		_chapter_lights[index].emission_enabled = earned
	for id: String in _plates:
		var plate := _plates[id] as Label3D
		plate.text = _plate_name(id, english)
		# Fit the translated inscription to its physical plate, not a global font floor.
		var small: bool = id in ["handbook", "settings", "feedback"]
		var width: float = 0.59 if small else 1.80
		var text_width: float = DISPLAY_FONT.get_string_size(plate.text, HORIZONTAL_ALIGNMENT_LEFT, -1, plate.font_size).x
		# The book cover conceals the foot of its sign. Fit the glyphs to
		# the exposed enamel without moving the plate or its pick surface.
		var max_size := 0.00195 if small else 0.0045
		plate.offset.y = 4.0
		if id == "handbook":
			max_size = 0.00165
			plate.offset.y = 9.0
		elif english and id == "settings":
			# Leave room below the baseline for the descender of the g.
			max_size = 0.0018
			plate.offset.y = 8.0
		plate.pixel_size = minf(max_size, width / maxf(text_width, 1.0))
	var count := maxi(0, works_count)
	var latest: Dictionary = works[-1] if count > 0 and not works.is_empty() and works[-1] is Dictionary else {}
	var latest_name := str(latest.get("name", ""))
	var output: Array = latest.get("output", []) if latest.get("output", []) is Array else []
	_display_state = {"stations": station_states, "works_count": count, "latest_name": latest_name,
		"latest_output": output.duplicate(), "completed": maxi(0, completed), "total": maxi(0, total), "current_key": current_key, "first_light": first_light}
	if _works_title != null:
		_works_title.text = ("Works  %d" if english else "作品  %d") % count
		if count == 0 or latest.is_empty():
			_works_name.text = ""
		else:
			_works_name.text = _fit_work_name(latest_name if not latest_name.is_empty() else ("Untitled" if english else "未命名"))
	for index in range(_work_pixels.size()):
		# Unlit cells read as an empty light-print matrix waiting for a saved work.
		var pixel := _work_pixels[index]
		pixel.visible = index < output.size()
		pixel.modulate = WORK_COLORS[clampi(int(output[index]), 0, WORK_COLORS.size() - 1)] if index < output.size() else Color(0.55, 0.68, 0.76, 0.16)
	for slot in range(_gallery.size()):
		var work_index: int = works.size() - 1 - slot
		var values: Array = []
		if count > 0 and work_index >= 0 and works[work_index] is Dictionary:
			var raw: Variant = works[work_index].get("output", [])
			if raw is Array: values = raw
		for cell in range(_gallery[slot].size()):
			(_gallery[slot][cell] as Label3D).visible = cell < values.size()
			(_gallery[slot][cell] as Label3D).modulate = WORK_COLORS[clampi(int(values[cell]), 0, 3)] if cell < values.size() else Color(0.55, 0.68, 0.76, 0.16)
	if _achievement_label != null:
		_achievement_label.text = ("Completed\n%d / %d" if english else "已完成\n%d / %d") % [maxi(0, completed), maxi(0, total)]

func _fit_work_name(value: String) -> String:
	var title_width: float = DISPLAY_FONT.get_string_size(_works_title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, _works_title.font_size).x * _works_title.pixel_size
	var available: float = maxf(0.0, (_works_name.position.x - _works_title.position.x - title_width - 0.14) / _works_name.pixel_size)
	if DISPLAY_FONT.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, _works_name.font_size).x <= available:
		return value
	var clipped := value
	while not clipped.is_empty():
		clipped = clipped.left(clipped.length() - 1)
		if DISPLAY_FONT.get_string_size(clipped + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, _works_name.font_size).x <= available:
			return clipped + "…"
	return ""

func _setup_status_displays() -> void:
	var board := model.find_child("Journey | blank panel", true, false) as MeshInstance3D
	if board != null:
		_setup_board(board)
	var works_board := model.find_child("Works | blue graphite recess", true, false) as MeshInstance3D
	if works_board != null:
		var bounds := works_board.get_aabb()
		var front: float = bounds.end.z + 0.02
		# Title and name share one baseline across the top; the light-print
		# matrix fills the rest, centred.
		_works_title = _surface_label(works_board, Vector3(bounds.position.x + 0.16, bounds.end.y - 0.17, front), 0.0055, 30)
		_works_name = _surface_label(works_board, Vector3(bounds.end.x - 0.16, bounds.end.y - 0.17, front), 0.0055, 26)
		_works_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		for slot in range(4):
			var left: float = bounds.position.x + 0.22 + (slot % 2) * (bounds.size.x - 0.35) / 2.0
			var width: float = (bounds.size.x - 0.65) / 2.0
			# Leave the lower row above the physical shelf, including its front lip.
			var top: float = bounds.end.y - 0.30 - floorf(slot / 2.0) * 0.32
			var cells: Array[Label3D] = []
			for index in range(32):
				var point := Vector3(left + 0.12 + float(index % 8) * (width - 0.24) / 7.0, top - 0.055 - floorf(float(index) / 8.0) * 0.055, front)
				var pixel := _surface_label(works_board, point, 0.0035, 28)
				pixel.text = "■"
				pixel.scale = Vector3(1.2,0.48,1.0)
				pixel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				cells.append(pixel)
			_gallery.append(cells)
			if slot == 0: _work_pixels = cells
			for offset in [-1.0, 1.0]:
				var rail := _box("Works | gallery rail", works_board.to_global(Vector3(left + width * 0.5, top - 0.14 + offset * 0.14, front)), Vector3(width, 0.02, 0.04), Palette.LAB_TRIM)
				rail.scale = works_board.global_basis.get_scale()
				var stile := _box("Works | gallery stile", works_board.to_global(Vector3(left + width * 0.5 + offset * width * 0.5, top - 0.14, front)), Vector3(0.025, 0.28, 0.04), Palette.LAB_TRIM)
				stile.scale = works_board.global_basis.get_scale()
	var achievements := model.find_child("Achievements | ceramic inset", true, false) as MeshInstance3D
	if achievements != null:
		var bounds := achievements.get_aabb()
		_achievement_label = _surface_label(achievements, Vector3(bounds.position.x + 0.15, bounds.end.y - 0.30, bounds.end.z + 0.025), 0.006, 32)
		_achievement_label.modulate = Color("253949")

## The journey board is drawn like the terminal glass: a 2D sheet on the
## panel, so the current chapter can lead and the rest stay quiet.
func _setup_board(board: MeshInstance3D) -> void:
	var bounds := board.get_aabb()
	var aspect: float = bounds.size.x / maxf(bounds.size.y, 0.01)
	_board_viewport = SubViewport.new(); _board_viewport.name = "JourneyBoardSheet"
	# Kept within 1280×720 like the terminal glass.
	_board_viewport.size = Vector2i(roundi(680.0 * aspect), 680)
	_board_viewport.disable_3d = true
	_board_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	viewport.add_child(_board_viewport)
	var ground := ColorRect.new(); ground.color = Color("141c22")
	ground.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _board_viewport.add_child(ground)
	var margin := MarginContainer.new(); margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right"]: margin.add_theme_constant_override("margin_" + side, 20)
	margin.add_theme_constant_override("margin_top", 22); margin.add_theme_constant_override("margin_bottom", 18)
	_board_viewport.add_child(margin)
	var column := VBoxContainer.new(); column.add_theme_constant_override("separation", 4); margin.add_child(column)
	var top := HBoxContainer.new(); column.add_child(top)
	_board_title = _glass_label(top, "", 38, Color("e2ebef")); _board_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_board_total = _glass_label(top, "", 30, Color("8fa3ad"))
	_board_total.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	var rule := ColorRect.new(); rule.color = Color("2c3c47"); rule.custom_minimum_size.y = 3; column.add_child(rule)
	for index in range(LabState.STATIONS.size()):
		var strip := PanelContainer.new(); strip.size_flags_vertical = Control.SIZE_EXPAND_FILL
		column.add_child(strip)
		var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 10)
		strip.add_child(row)
		var mark := _glass_label(row, "", 26, Color("5f707c")); mark.custom_minimum_size.x = 26
		mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; mark.size_flags_vertical = Control.SIZE_FILL
		var name_label := _glass_label(row, "", 30, Color("b8d0dc")); name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; name_label.size_flags_vertical = Control.SIZE_FILL
		name_label.clip_text = true; name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		var count := _glass_label(row, "", 27, Color("8fa3ad"))
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		count.size_flags_vertical = Control.SIZE_FILL
		_board_rows.append({"strip": strip, "mark": mark, "name": name_label, "count": count})
	var material := ShaderMaterial.new()
	material.shader = preload("res://src/lab/lab_screen.gdshader")
	material.set_shader_parameter("display_texture", _board_viewport.get_texture())
	material.set_shader_parameter("screen_bounds", Vector4(bounds.position.x, bounds.position.y, bounds.size.x, bounds.size.y))
	board.material_override = material

func _refresh_board(stations: Array[Dictionary], completed: int, total: int, english: bool) -> void:
	if _board_viewport == null: return
	_board_title.text = "Journey" if english else "旅程"
	_board_total.text = "%d / %d" % [completed, total]
	# Colour carries the state: green done, amber current, pale open, dim locked.
	for index in range(mini(stations.size(), _board_rows.size())):
		var state: Dictionary = stations[index]
		var row: Dictionary = _board_rows[index]
		var status: String = str(state.status)
		var color: Color = {"completed": Color("8ed8c5"), "current": Color("f0c674"), "available": Color("c4d6e0")}.get(status, Color("5f707c"))
		var strip_box := StyleBoxFlat.new()
		strip_box.bg_color = Color(color, 0.14) if status == "current" else Color.TRANSPARENT
		strip_box.set_corner_radius_all(8); strip_box.content_margin_left = 8; strip_box.content_margin_right = 10
		(row.strip as PanelContainer).add_theme_stylebox_override("panel", strip_box)
		(row.mark as Label).text = {"completed": "✓", "current": "▸"}.get(status, "")
		(row.mark as Label).add_theme_color_override("font_color", color)
		(row.name as Label).text = str(state.name)
		(row.name as Label).add_theme_color_override("font_color", color)
		(row.count as Label).text = "%d/%d" % [int(state.done), int(state.total)]
		if int(state.get("temporary", 0)) > 0 and int(state.total) == 0:
			(row.count as Label).text = ("临时探索 %d 项" if not english else "%d temporary") % int(state.temporary)
		(row.count as Label).add_theme_color_override("font_color", color.darkened(0.15) if status != "locked" else Color("4f5e69"))
	_board_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE

## Labels share the panel's physical transform, face its +Z front and depth-test
## normally. No billboarding/no-depth overlays, so walls still occlude them.
func _surface_label(surface: MeshInstance3D, position_3d: Vector3, pixel_scale: float, text_size: int) -> Label3D:
	var label := Label3D.new()
	label.font = DISPLAY_FONT
	label.font_size = text_size
	label.pixel_size = pixel_scale
	label.outline_size = 0
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	label.no_depth_test = false
	label.shaded = false
	label.modulate = Color("c4dae4")
	label.position = position_3d
	surface.add_child(label)
	return label

func _setup_globe() -> void:
	var globe := model.find_child("Status globe | opal sphere", true, false) as MeshInstance3D
	_globe_player = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if globe == null: return
	var original := globe.get_active_material(0) as BaseMaterial3D
	if original != null:
		_globe_material = original.duplicate() as BaseMaterial3D
		_globe_material.emission_enabled = false
		_globe_material.emission = Color("bceee4")
		_globe_material.emission_texture = _globe_material.albedo_texture
		_globe_material.emission_energy_multiplier = 0.32
		globe.material_override = _globe_material
	_globe_light = OmniLight3D.new(); _globe_light.name = "FirstLight"
	_globe_light.light_color = Color("bceee4")
	_globe_light.light_energy = 0.42
	_globe_light.omni_range = 1.25
	_globe_light.visible = false
	model.add_child(_globe_light)
	_globe_light.global_position = globe.global_position
	# A small additive halo stays visible in the release renderer without whitening the map.
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color(0.3, 1.0, 0.86, 0.32), Color(0.3, 1.0, 0.86, 0.0)])
	var glow_texture := GradientTexture2D.new()
	glow_texture.gradient = gradient
	glow_texture.width = 128; glow_texture.height = 128
	glow_texture.fill = GradientTexture2D.FILL_RADIAL
	glow_texture.fill_from = Vector2(0.5, 0.5); glow_texture.fill_to = Vector2(1.0, 0.5)
	var glow_material := StandardMaterial3D.new()
	glow_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glow_material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	glow_material.albedo_texture = glow_texture
	var halo := MeshInstance3D.new(); halo.name = "FirstLightHalo"
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * globe.get_aabb().size.x * absf(globe.scale.x) * 2.0
	halo.mesh = quad; halo.material_override = glow_material
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_globe_light.add_child(halo)
	if _globe_player == null: return
	var initial_rotation := globe.quaternion
	_globe_player.stop()
	# glTF's imported timeline has a 1/24 s offset. Preserve Africa's initial
	# pose and the fixed parent axial tilt; replace only the runtime rotation.
	var animation := Animation.new()
	animation.length = 24.0
	animation.loop_mode = Animation.LOOP_LINEAR
	var track := animation.add_track(Animation.TYPE_ROTATION_3D)
	var root := _globe_player.get_node(_globe_player.root_node)
	animation.track_set_path(track, root.get_path_to(globe))
	for index in range(97):
		animation.rotation_track_insert_key(track, float(index) * 0.25, initial_rotation * Quaternion(Vector3.UP, TAU * float(index) / 96.0))
	var library := AnimationLibrary.new()
	library.add_animation("earth_24s", animation)
	_globe_player.add_animation_library("runtime", library)
	_globe_player.play("runtime/earth_24s")
	_globe_player.seek(0.0, true)
	_globe_player.speed_scale = 0.0 if bool(ProjectSettings.get_setting("game/reduced_motion", false)) else 1.0

func _setup_environment() -> void:
	var world_environment := WorldEnvironment.new()
	var environment := Environment.new()
	var sky_material := ProceduralSkyMaterial.new()
	# Warm white, continuing the light spilling round the door at the end of the opening film.
	sky_material.sky_top_color = Palette.LAB_SKY_TOP
	sky_material.sky_horizon_color = Palette.LAB_LIGHT
	sky_material.ground_bottom_color = Palette.LAB_FLOOR_NEAR.darkened(0.30)
	sky_material.ground_horizon_color = Palette.LAB_FLOOR_FAR
	var sky := Sky.new()
	sky.sky_material = sky_material
	environment.sky = sky
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Palette.LAB_WALL
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 0.48
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_exposure = 0.95
	# Only the ceiling strip and the screens bloom, softly.
	environment.glow_enabled = true
	environment.glow_intensity = 0.20
	environment.glow_strength = 0.9
	environment.glow_hdr_threshold = 0.95
	environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	world_environment.environment = environment
	viewport.add_child(world_environment)
	# Leave headroom where the key, fill and reading light meet the porcelain.
	_add_light(Vector3(-3.5, 6.0, 4.0), Vector3(0, 1.2, 0), Palette.LAB_LIGHT, 0.39, 75.0, 19.0, true)
	_add_light(Vector3(4.5, 5.5, 1.0), Vector3(0, 2, -1), Color("e0edf1"), 0.24, 75.0, 18.0, true)
	_add_light(Vector3(0, 5.6, 1.5), Vector3(0, 1.4, 2.4), Palette.LAB_LIGHT, 0.08, 48.0, 9.0, false)
	_add_light(Vector3(-1.2, 6.8, -8.6), Vector3(-1.2, 5.1, -11.7), Palette.LAB_LIGHT, 0.55, 62.0, 10.0, false)

func _add_light(position_3d: Vector3, target: Vector3, color: Color, energy: float, angle: float, distance: float, shadows: bool) -> void:
	var light := SpotLight3D.new()
	light.position = position_3d
	light.light_color = color
	light.light_energy = energy
	light.spot_angle = angle
	light.spot_range = distance
	light.shadow_enabled = shadows
	# Shallow wall angles need enough bias to avoid striped self-shadowing.
	light.light_size = 0.35
	light.shadow_bias = 2.0
	light.shadow_normal_bias = 2.0
	viewport.add_child(light)
	light.look_at(target, Vector3.UP)

func _plate_name(id: String, english: bool) -> String:
	var names: Dictionary = {
		"handbook": ["手册", "Handbook"], "settings": ["设置", "Settings"],
		"feedback": ["反馈", "Feedback"], "archive": ["档案", "Archive"],
		"works": ["作品", "Works"], "achievements": ["成就", "Achievements"],
	}
	return names[id][1 if english else 0]

func _furnishing(mesh_name: String, point: Vector3, shape: Mesh, color: Color, plate_region: String = "") -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = mesh_name
	instance.mesh = shape
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.65
	instance.material_override = material
	model.add_child(instance, true)
	instance.global_position = point
	_add_mesh_collision(instance, plate_region)
	return instance

func _box(mesh_name: String, point: Vector3, dimensions: Vector3, color: Color, plate_region: String = "") -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = dimensions
	return _furnishing(mesh_name, point, box, color, plate_region)

func _cylinder(mesh_name: String, point: Vector3, radius: float, height: float, color: Color, top_radius: float = -1.0) -> MeshInstance3D:
	var shape := CylinderMesh.new()
	shape.top_radius = radius if top_radius < 0 else top_radius
	shape.bottom_radius = radius
	shape.height = height
	shape.radial_segments = 24
	return _furnishing(mesh_name, point, shape, color)

## A single closed outline replaces six overlapping solids. Each corner has the
## original cylinder's six segments. Caps share continuous UVs across the cover.
func _rounded(mesh_name: String, point: Vector3, dimensions: Vector3, color: Color, radius: float) -> MeshInstance3D:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := dimensions * 0.5
	var corners := [Vector2(1,1), Vector2(-1,1), Vector2(-1,-1), Vector2(1,-1)]
	# Measure the actual polygon, including each 15-degree chord. One repeat
	# around the rim gives straight edges and tight bends the same U density.
	var straight := Vector2(dimensions.x, dimensions.z) - Vector2.ONE * (2.0 * radius)
	var chord := 2.0 * radius * sin(PI / 24.0)
	var perimeter := 2.0 * (straight.x + straight.y) + 24.0 * chord
	var distance := 0.0
	var seam := Vector2.ZERO
	for corner: int in 4:
		var center: Vector2 = corners[corner] * Vector2(half.x - radius, half.z - radius)
		for step: int in 7:
			var normal := Vector2.from_angle((corner + step / 6.0) * PI * 0.5)
			var edge := center + normal * radius
			if corner == 0 and step == 0: seam = edge
			for side: float in [1.0, -1.0]:
				var vertex := Vector3(edge.x, side * half.y, edge.y)
				surface.set_normal(Vector3.UP * side)
				surface.set_uv(edge / Vector2(dimensions.x, dimensions.z) + Vector2.ONE * 0.5)
				surface.add_vertex(vertex)
				surface.set_normal(Vector3(normal.x, 0, normal.y))
				surface.set_uv(Vector2(distance / perimeter, (1.0 - side) * 0.5))
				surface.add_vertex(vertex)
			distance += chord if step < 6 else straight[corner % 2]
	# End at U=1 on a separate pair. Reusing U=0 here would reverse the
	# last straight edge and give the shared tangent opposite directions.
	for side: float in [1.0, -1.0]:
		surface.set_normal(Vector3.RIGHT)
		surface.set_uv(Vector2(1.0, (1.0 - side) * 0.5))
		surface.add_vertex(Vector3(seam.x, side * half.y, seam.y))
	for index: int in 28:
		# Vertex order for every column: upper cap, upper rim, lower cap, lower rim.
		var a := index * 4
		var b := (index + 1) * 4
		var closing := index == 27
		var upper := b if closing else b + 1
		var lower := b + 1 if closing else b + 3
		for vertex: int in [a + 3, lower, a + 1, a + 1, lower, upper]:
			surface.add_index(vertex)
		if index > 0 and not closing:
			for vertex: int in [0, a, b, 2, b + 2, a + 2]:
				surface.add_index(vertex)
	surface.generate_tangents()
	return _furnishing(mesh_name, point, surface.commit(), color)

func _setup_furnishings() -> void:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.12
	var texture := NoiseTexture2D.new()
	texture.width = 128; texture.height = 128; texture.noise = noise
	texture.as_normal_map = true; texture.bump_strength = 0.16
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		var title := str(mesh.name)
		if title.begins_with("Architecture |") or (title.begins_with("Side wall |") and "integrated field" in title):
			var finish := StandardMaterial3D.new()
			finish.albedo_color = Palette.LAB_WALL
			if "floor" in title: finish.albedo_color = Palette.LAB_FLOOR_NEAR
			elif "ceiling" in title: finish.albedo_color = Palette.LAB_CEILING
			elif "side" in title or "Side wall" in title: finish.albedo_color = Palette.LAB_SIDE
			finish.roughness = 0.87
			mesh.material_override = finish
		if title.begins_with("Workstation |") and "light" not in title.to_lower():
			var ceramic := StandardMaterial3D.new()
			# The upward-facing porcelain catches both softboxes. Lower its
			# reflectance locally while keeping the vertical bridge unchanged.
			ceramic.albedo_color = Palette.DESK_EDGE
			if "ceramic top" in title:
				ceramic.albedo_color = Palette.DESK_TOP.darkened(0.24)
				ceramic.metallic_specular = 0.18
			if "rim" in title or "seam" in title: ceramic.albedo_color = Palette.LAB_TRIM
			ceramic.roughness = 0.82
			mesh.material_override = ceramic
		if title.begins_with("Works |") and mesh.visible:
			var finish := mesh.get_active_material(0).duplicate() as StandardMaterial3D
			finish.roughness = 0.95; finish.metallic_specular = 0.15
			mesh.material_override = finish
			mesh.scale.y *= 1.65
			mesh.global_position.y = 4.46 + (mesh.global_position.y - 4.46) * 1.65
		if title.begins_with("Ceiling continuous"):
			var diffuser := StandardMaterial3D.new()
			diffuser.albedo_color = Palette.LAB_LIGHT
			diffuser.emission_enabled = true; diffuser.emission = Palette.LAB_LIGHT
			diffuser.emission_energy_multiplier = 0.7
			mesh.material_override = diffuser
		if title.begins_with("Handbook |") or title.begins_with("Settings |") or title.begins_with("Letter |"):
			mesh.hide()
	_rounded("Handbook | pages", Vector3(-1.71,1.55,3.05), Vector3(1.08,0.15,0.76), Color("c2baa2"),0.035)
	for y in [1.46,1.65]:
		var cover := _rounded("Handbook | cloth cover", Vector3(-1.71,y,3.05), Vector3(1.19,0.045,0.84),Color("234c58"),0.055)
		var cloth := cover.material_override as StandardMaterial3D
		cloth.normal_enabled = true; cloth.normal_texture = texture; cloth.roughness = 0.95
	_cylinder("Handbook | rounded spine",Vector3(-2.26,1.55,3.05),0.105,0.78,Color("234c58")).rotation_degrees.x = 90
	for y in [1.50,1.53,1.56,1.59]:
		_box("Handbook | page edge",Vector3(-1.69,y,3.433),Vector3(1.0,0.006,0.004),Color("8d8b7e"))
	_rounded("Settings | instrument body",Vector3(3.14,1.53,2.98),Vector3(0.88,0.20,0.65),Color("233841"),0.085)
	_rounded("Settings | brushed face",Vector3(3.14,1.64,2.98),Vector3(0.80,0.025,0.56),Color("71828a"),0.065)
	for x in [2.90,3.14,3.38]:
		var knob := _cylinder("Settings | rotary dial",Vector3(x,1.73,2.91),0.08,0.15,Color("23343c"))
		(knob.material_override as StandardMaterial3D).metallic = 0.55
		_cylinder("Settings | dial cap",Vector3(x,1.81,2.91),0.065,0.012,Color("899491"))
		_box("Settings | dial index",Vector3(x,1.82,2.89),Vector3(0.012,0.006,0.055),Color("28363b"))
	var indicator := _cylinder("Settings | power indicator",Vector3(3.45,1.663,3.16),0.022,0.014,Color("8ed8c5"))
	var indicator_material := indicator.material_override as StandardMaterial3D
	indicator_material.emission_enabled = true; indicator_material.emission = Color("8ed8c5")
	_rounded("Letter | tray base",Vector3(2.06,1.44,3.02),Vector3(1.18,0.055,0.9),Palette.LAB_TRIM,0.07)
	for x in [1.49,2.63]:
		_rounded("Letter | tray lip",Vector3(x,1.50,3.02),Vector3(0.05,0.12,0.9),Color("82999c"),0.02)
	var letter := _box("Letter | envelope",Vector3(2.06,1.485,3.03),Vector3(0.91,0.023,0.62),Color("baaf95"))
	(letter.material_override as StandardMaterial3D).metallic_specular = 0.18
	for side in [-1.0,1.0]:
		var fold := _box("Letter | envelope fold",Vector3(2.06+side*0.22,1.50,2.93),Vector3(0.56,0.005,0.022),Color("6d6252"))
		fold.rotation.y = side * 0.66
	_cylinder("Letter | seal", Vector3(2.06,1.508,3.10),0.055,0.014,Color("324954"))
	# Passive equipment is outside the journey board's clickable/focus bounds.
	for x in [-5.65,-4.60]:
		_cylinder("Equipment | upright",Vector3(x,2.52,-0.35),0.045,2.60,Color("7f8c8c"))
	# The rack stands beyond the desktop. Seat its plinth on a narrow
	# ceramic pedestal, with a recessed graphite foot at floor level.
	_rounded("Equipment | foot",Vector3(-5.125,0.06,-0.35),Vector3(0.94,0.12,0.56),Palette.LAB_INK,0.06)
	_rounded("Equipment | pedestal",Vector3(-5.125,0.64,-0.35),Vector3(1.06,1.04,0.64),Palette.DESK_EDGE,0.08)
	_rounded("Equipment | plinth",Vector3(-5.125,1.22,-0.35),Vector3(1.3,0.12,0.72),Color("23343d"),0.08)
	for index in range(LabState.STATIONS.size()):
		var y := 3.65 - index * 0.21
		_rounded("Equipment | cartridge",Vector3(-5.125,y,-0.35),Vector3(0.98,0.17,0.42),Color("293d47"),0.035)
		_box("Equipment | face trim",Vector3(-5.20,y,-0.12),Vector3(0.59,0.025,0.018),Color("68777a"))
		_box("Equipment | indicator bezel",Vector3(-4.77,y,-0.12),Vector3(0.16,0.13,0.022),Color("839498"))
		var led := _cylinder("Equipment | chapter indicator",Vector3(-4.77,y,-0.10),0.055,0.025,Color("344a50"))
		led.rotation_degrees.x = 90
		var material := led.material_override as StandardMaterial3D
		material.roughness = 0.22
		material.emission = Color("8ed8c5"); material.emission_energy_multiplier = 0.5
		_chapter_lights.append(material)
		var point := Vector3(2.43 + (index % 6) * 0.39,5.04 - floorf(index / 6.0) * 0.30,-11.56)
		var rim := _cylinder("Achievements | medal rim",point,0.13,0.045,Color("9c8356"))
		rim.rotation_degrees.x = 90
		var medal := _cylinder("Achievements | chapter seal",point+Vector3(0,0,0.03),0.10,0.045,Color("344a50"))
		medal.rotation_degrees.x = 90; medal.material_override = material
	# The lead exits the front of the rack and drops behind the desktop.
	var socket := Vector3(-4.77, 1.22, 0.0)
	var inlet := Vector3(-4.03, 1.35, 1.15)
	var start := socket
	for step: int in range(1, 7):
		var t := step / 6.0
		var end := socket.lerp(inlet, t) + Vector3.DOWN * (1.20 * t * (1.0 - t))
		var cable := _cylinder("Equipment | terminal cable", start.lerp(end, 0.5), 0.021, start.distance_to(end) + 0.006, Palette.LAB_INK)
		cable.quaternion = Quaternion(Vector3.UP, start.direction_to(end))
		start = end
	var positions := {"handbook":Vector3(-1.70,1.72,3.29),"settings":Vector3(3.14,1.56,3.35),"feedback":Vector3(2.06,1.52,3.55),"works":Vector3(-1.9,6.95,-11.5),"achievements":Vector3(3.4,6.12,-11.5),"archive":Vector3(-7.20,4.40,-1.85)}
	for id: String in positions:
		var small: bool = id in ["handbook","settings","feedback"]
		var plate := Label3D.new()
		plate.font = DISPLAY_FONT; plate.font_size = 64; plate.pixel_size = 0.0025 if small else 0.005
		plate.outline_size = 0; plate.modulate = Palette.LAB_INK; plate.double_sided = true
		plate.text = _plate_name(id,false)
		model.add_child(plate); plate.global_position = positions[id]
		if small: plate.rotation_degrees.x = -20
		if id == "archive": plate.rotation_degrees.y = 90
		var prefix: String = {"handbook":"Handbook |", "settings":"Settings |", "feedback":"Letter |"}.get(id,"Nameplate |")
		var backing := _box(prefix + " engraved plate " + id, positions[id],Vector3(0.78 if small else 2.2,0.16 if small else 0.36,0.016),Palette.LAB_TRIM,id)
		backing.rotation = plate.rotation
		var face := _box(prefix + " plate face " + id, positions[id] + plate.basis.z * 0.011,Vector3(0.75 if small else 2.16,0.14 if small else 0.32,0.008),Palette.LAB_WALL_TOP,id)
		face.rotation = plate.rotation
		(backing.material_override as StandardMaterial3D).metallic = 0.55
		plate.position += plate.basis.z * 0.02
		_plates[id] = plate
	# A shaded metal lamp and an actual shadowed pool, without covering the glass.
	_cylinder("Lamp | foot",Vector3(-2.48,1.49,2.85),0.25,0.08,Color("303d43"))
	_cylinder("Lamp | stem",Vector3(-2.48,2.19,2.85),0.035,1.36,Palette.LAB_TRIM)
	var shade := _cylinder("Lamp | shade",Vector3(-2.48,2.88,2.85),0.32,0.24,Palette.DESK_EDGE.darkened(0.17),0.16)
	(shade.material_override as StandardMaterial3D).metallic_specular = 0.18
	_cylinder("Lamp | trim",Vector3(-2.48,2.76,2.85),0.325,0.018,Palette.LAB_INK_SOFT)
	var desk_light := SpotLight3D.new()
	desk_light.light_color = Palette.LAB_WARM; desk_light.light_energy = 0.34
	desk_light.spot_range = 2.7; desk_light.spot_angle = 51.0
	desk_light.shadow_enabled = true; desk_light.light_size = 0.15
	desk_light.shadow_bias = 0.5; desk_light.shadow_normal_bias = 1.0
	viewport.add_child(desk_light); desk_light.position = Vector3(-2.48,2.73,2.85)
	desk_light.look_at(Vector3(-1.55,1.4,3.05))

	_dust = GPUParticles3D.new()
	_dust.amount = 4; _dust.lifetime = 8.0; _dust.preprocess = 8.0
	_dust.visibility_aabb = AABB(Vector3(-2,-2,-2),Vector3(4,4,4))
	var mote := SphereMesh.new(); mote.radius = 0.008; mote.height = 0.016
	var dust_material := StandardMaterial3D.new()
	dust_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dust_material.albedo_color = Palette.LAB_INK_SOFT
	mote.material = dust_material; _dust.draw_pass_1 = mote
	var particles := ParticleProcessMaterial.new()
	particles.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	particles.emission_box_extents = Vector3(0.9,0.5,0.4)
	particles.gravity = Vector3(0,0.012,0)
	particles.initial_velocity_min = 0.015; particles.initial_velocity_max = 0.03
	_dust.process_material = particles
	_dust.emitting = not bool(ProjectSettings.get_setting("game/reduced_motion",false))
	viewport.add_child(_dust); _dust.position = Vector3(-1.8,2.1,2.8)
