extends Node

signal window_mode_changed(fullscreen: bool)
signal window_mode_changing

const DESIGN_SIZE := Vector2i(1600, 900)
const MINIMUM_WINDOWED_SIZE := Vector2i(1280, 720)
var frame_limit: int = 60
var ambience_enabled: bool = false
var ambience_volume: float = 0.3
var ambience_reduced_dynamics: bool = false
var sound_enabled: bool = true
var sound_volume: float = 0.7
var reopen_settings: bool = false
var settings_layer: CanvasLayer
var _geometry_elapsed: float = 0.0
var _saved_geometry: Dictionary = {}

var _windowed_size: Vector2i = DESIGN_SIZE
var _windowed_position: Vector2i = Vector2i.ZERO
var _has_windowed_rect: bool = false


func _ready() -> void:
	var settings := ConfigFile.new()
	if settings.load("user://presentation.cfg") == OK:
		_read_preferences(settings)
	else:
		settings.clear()
	_apply_ambience()
	_apply_sound()
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process_input(true)
	if _display_is_headless():
		set_process(false)
		return
	var icon: Texture2D=preload("res://src/ui/brand_identity.gd").texture(str(preload("res://src/ui/brand_identity.gd").settings().get("app_icon","")))
	if icon != null: DisplayServer.set_icon(icon.get_image())
	Engine.max_fps=frame_limit
	get_window().focus_entered.connect(func() -> void: Engine.max_fps=frame_limit)
	get_window().focus_exited.connect(func() -> void: Engine.max_fps=15)
	if _is_deterministic_capture():
		set_process(false)
		call_deferred("_configure_capture_window")
	else:
		call_deferred("_restore_window_geometry", settings)
		call_deferred("_configure_minimum_window")
		call_deferred("_emit_current_mode")


func _read_preferences(settings: ConfigFile) -> void:
	var speed: Variant = settings.get_value("display", "yi_text_speed", "standard")
	if speed is not String or speed not in ["slow", "standard", "fast", "instant"]:
		speed = "standard"
	ProjectSettings.set_setting("game/yi_text_speed", speed)
	ProjectSettings.set_setting("game/reduced_motion", is_same(settings.get_value("display", "reduced_motion", false), true))
	var limit: Variant = settings.get_value("display", "frame_limit", 60)
	frame_limit = limit if limit is int and limit in [0, 60, 120] else 60
	var sound: Variant = settings.get_value("audio", "enabled", true)
	sound_enabled = sound if sound is bool else true
	sound_volume = _volume(settings, "audio", 0.7)
	ambience_enabled = is_same(settings.get_value("ambience", "enabled", false), true)
	ambience_volume = _volume(settings, "ambience", 0.3)
	ambience_reduced_dynamics = is_same(settings.get_value("ambience", "reduced_dynamics", false), true)


func _volume(settings: ConfigFile, section: String, fallback: float) -> float:
	var value: Variant = settings.get_value(section, "volume", fallback)
	if (value is float or value is int) and is_finite(value):
		return clampf(value, 0.0, 1.0)
	return fallback


func _input(event: InputEvent) -> void:
	if not event is InputEventKey:
		return
	var key_event := event as InputEventKey
	if not key_event.pressed or key_event.echo:
		return
	if key_event.keycode == KEY_F10 or (OS.get_name() == "macOS" and key_event.keycode == KEY_COMMA
			and key_event.meta_pressed and not key_event.ctrl_pressed and not key_event.alt_pressed and not key_event.shift_pressed):
		open_settings()
		get_viewport().set_input_as_handled()
		return
	var requested: bool = (
		key_event.keycode == KEY_F11
		or (key_event.keycode == KEY_ENTER and key_event.alt_pressed)
		or (OS.get_name() == "macOS" and key_event.keycode == KEY_F and key_event.meta_pressed
			and key_event.ctrl_pressed and not key_event.alt_pressed and not key_event.shift_pressed)
	)
	if not requested:
		return
	toggle_fullscreen()
	get_viewport().set_input_as_handled()


func is_fullscreen() -> bool:
	if _display_is_headless():
		return false
	return DisplayServer.window_get_mode() in [
		DisplayServer.WINDOW_MODE_FULLSCREEN,
		DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN,
	]


func toggle_fullscreen() -> void:
	if _display_is_headless():
		return
	window_mode_changing.emit()
	get_viewport().gui_cancel_drag()
	if is_fullscreen():
		_leave_fullscreen()
	else:
		_enter_fullscreen()


func _enter_fullscreen() -> void:
	var mode: DisplayServer.WindowMode = DisplayServer.window_get_mode()
	if mode == DisplayServer.WINDOW_MODE_WINDOWED:
		_windowed_size = DisplayServer.window_get_size()
		_windowed_position = DisplayServer.window_get_position()
		_has_windowed_rect = true
	get_window().mode = Window.MODE_FULLSCREEN
	call_deferred("_emit_current_mode")


func _leave_fullscreen(restore_screen: bool = false) -> void:
	get_window().mode = Window.MODE_WINDOWED
	if restore_screen and OS.get_name() == "Windows" and _has_windowed_rect:
		for index: int in range(DisplayServer.get_screen_count()):
			if DisplayServer.screen_get_usable_rect(index).has_point(_windowed_position):
				get_window().current_screen = index
				break
	var screen: int = DisplayServer.window_get_current_screen()
	var usable: Rect2i = DisplayServer.screen_get_usable_rect(screen)
	var maximum := Vector2i(
		maxi(MINIMUM_WINDOWED_SIZE.x, int(float(usable.size.x) * 0.9)),
		maxi(MINIMUM_WINDOWED_SIZE.y, int(float(usable.size.y) * 0.9))
	)
	var preferred: Vector2i = _windowed_size
	if not _has_windowed_rect and OS.get_name() == "macOS":
		# Window dimensions are pixels; the initial design size is in display points.
		preferred = Vector2i(Vector2(DESIGN_SIZE) * DisplayServer.screen_get_scale(screen))
	var bounds := usable
	if OS.get_name() == "Windows":
		# Saved coordinates describe the client area. Measure the frame after leaving fullscreen.
		bounds.position += DisplayServer.window_get_position() - DisplayServer.window_get_position_with_decorations()
		bounds.size -= DisplayServer.window_get_size_with_decorations() - DisplayServer.window_get_size()
	var target := Vector2i(
		clampi(preferred.x, mini(_minimum_pixels().x, bounds.size.x), mini(maximum.x, bounds.size.x)),
		clampi(preferred.y, mini(_minimum_pixels().y, bounds.size.y), mini(maximum.y, bounds.size.y))
	)
	get_window().size = target
	var centered: Vector2i = bounds.position + (bounds.size - target) / 2
	if _has_windowed_rect and usable.has_point(_windowed_position):
		centered = _windowed_position.clamp(bounds.position, bounds.end - target)
	get_window().position = centered
	call_deferred("_emit_current_mode")


func _configure_capture_window() -> void:
	var capture_size: Vector2i = _requested_capture_size()
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = capture_size
	var screen: int = DisplayServer.window_get_current_screen()
	var usable: Rect2i = DisplayServer.screen_get_usable_rect(screen)
	get_window().position = usable.position + (usable.size - capture_size) / 2
	_emit_current_mode()


func _emit_current_mode() -> void:
	window_mode_changed.emit(is_fullscreen())


func _is_deterministic_capture() -> bool:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--capture"):
			return true
	return false


func _requested_capture_size() -> Vector2i:
	for argument: String in OS.get_cmdline_user_args():
		if not argument.begins_with("--capture-size="):
			continue
		var dimensions: PackedStringArray = argument.trim_prefix("--capture-size=").to_lower().split("x")
		if dimensions.size() != 2 or not dimensions[0].is_valid_int() or not dimensions[1].is_valid_int():
			continue
		var candidate := Vector2i(int(dimensions[0]), int(dimensions[1]))
		if candidate.x >= MINIMUM_WINDOWED_SIZE.x and candidate.y >= MINIMUM_WINDOWED_SIZE.y:
			return candidate
	return DESIGN_SIZE


func _display_is_headless() -> bool:
	return DisplayServer.get_name() == "headless"

func set_reduced_motion(value: bool) -> void:
	ProjectSettings.set_setting("game/reduced_motion",value)
	var settings := ConfigFile.new(); settings.load("user://presentation.cfg"); settings.set_value("display","reduced_motion",value)
	settings.save("user://presentation.cfg")

## How fast Yi's passages appear: slow / standard / fast / instant.
func set_yi_text_speed(value: String) -> void:
	if value not in ["slow","standard","fast","instant"]: return
	ProjectSettings.set_setting("game/yi_text_speed",value)
	var settings := ConfigFile.new(); settings.load("user://presentation.cfg"); settings.set_value("display","yi_text_speed",value)
	settings.save("user://presentation.cfg")

func _minimum_pixels() -> Vector2i:
	var scale: float = DisplayServer.screen_get_scale(DisplayServer.window_get_current_screen()) if OS.get_name()=="macOS" else 1.0
	return Vector2i(Vector2(MINIMUM_WINDOWED_SIZE)*scale)
func _configure_minimum_window() -> void:
	var usable: Rect2i = DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
	var preferred: Vector2i = _minimum_pixels()
	# Keep the root Window viewport and native size limits in sync.
	get_window().min_size = Vector2i(mini(preferred.x,int(usable.size.x*0.9)),mini(preferred.y,int(usable.size.y*0.9)))
func set_frame_limit(value: int) -> void:
	if value not in [0,60,120]: return
	frame_limit=value
	if not _display_is_headless(): Engine.max_fps=value
	var settings := ConfigFile.new(); settings.load("user://presentation.cfg")
	settings.set_value("display","frame_limit",value); settings.save("user://presentation.cfg")

func _apply_sound() -> void:
	var index: int = AudioServer.get_bus_index("Effects")
	if index<0:
		AudioServer.add_bus(); index=AudioServer.bus_count-1
		AudioServer.set_bus_name(index,"Effects")
	AudioServer.set_bus_mute(index,not sound_enabled or sound_volume<=0)
	AudioServer.set_bus_volume_db(index,linear_to_db(maxf(0.0001,sound_volume)))

func set_sound(enabled: bool, volume: float) -> void:
	if not is_finite(volume): return
	sound_enabled=enabled; sound_volume=clampf(volume,0.0,1.0); _apply_sound()
	var settings := ConfigFile.new(); settings.load("user://presentation.cfg")
	settings.set_value("audio","enabled",sound_enabled); settings.set_value("audio","volume",sound_volume)
	settings.save("user://presentation.cfg")

func _apply_ambience() -> void:
	var index: int = AudioServer.get_bus_index("Ambience")
	if index < 0:
		AudioServer.add_bus(); index=AudioServer.bus_count-1
		AudioServer.set_bus_name(index,"Ambience")
	AudioServer.set_bus_mute(index, not ambience_enabled or ambience_volume <= 0)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(0.0001, ambience_volume)))

func set_ambience(enabled: bool, volume: float, reduced: bool) -> void:
	if not is_finite(volume): return
	ambience_enabled=enabled; ambience_volume=clampf(volume,0,1); ambience_reduced_dynamics=reduced
	_apply_ambience()
	var settings := ConfigFile.new(); settings.load("user://presentation.cfg")
	settings.set_value("ambience","enabled",enabled); settings.set_value("ambience","volume",ambience_volume)
	settings.set_value("ambience","reduced_dynamics",reduced); settings.save("user://presentation.cfg")

func reset_presentation() -> void:
	set_ambience(false,0.3,false)
	set_reduced_motion(false); set_yi_text_speed("standard"); set_frame_limit(60); set_sound(true,0.7)
	get_node("/root/Localization").set_preferred_locale("zh_CN")


func settings_button() -> Button:
	var button := Button.new()
	button.name="InLevelSettings"
	button.text=get_node("/root/Localization").text(&"settings.open")
	button.tooltip_text=get_node("/root/Localization").text(&"settings.shortcut.mac" if OS.get_name()=="macOS" else &"settings.shortcut")
	button.custom_minimum_size=Vector2(80,38)
	button.pressed.connect(open_settings)
	return button

func open_settings() -> void:
	var home: Node = get_tree().get_first_node_in_group("laboratory")
	if home != null and home.terminal_pages != null:
		if not home._room_blocked(): home.settings_requested.emit()
		return
	if is_instance_valid(settings_layer): return
	get_viewport().gui_cancel_drag()
	window_mode_changing.emit() # Existing hosts cancel gestures without editing their topology.
	settings_layer=CanvasLayer.new(); settings_layer.layer=100
	var host: Control=load("res://src/ui/prototype_hub.gd").new()
	host.settings_only=true
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.settings_closed.connect(func() -> void:
		if is_instance_valid(settings_layer): settings_layer.queue_free()
		settings_layer=null)
	get_tree().root.add_child(settings_layer)
	settings_layer.add_child(host)

func reload_localized_scene(from_level: bool, return_to_settings: bool = true, locale: String = "", reset_defaults: bool = false) -> bool:
	# Check before changing preferences: a refused reload must not leave the
	# visible workbench and persisted language/defaults disagreeing.
	for owner: Node in get_tree().get_nodes_in_group("workspace_owners"):
		if owner.has_method("can_leave_workbench"):
			if not owner.can_leave_workbench(): return false
		elif owner.has_method("flush_workspace"):
			owner.flush_workspace()
	var save: Node=get_node("/root/GlobalSave")
	if not save.save_game() and save.disk_write_allowed:
		return false # Keep the current scene and unfinished work when storage fails.
	if reset_defaults:
		reset_presentation()
	elif not locale.is_empty() and not get_node("/root/Localization").set_preferred_locale(locale):
		return false
	var context: Dictionary=get_node("/root/PlaytestData").current_task_context
	var navigation: Node=get_node("/root/TaskNavigation")
	var previous_navigation := {"selected": navigation.selected, "from_tree": navigation.from_tree, "pending": navigation.pending}
	if from_level and not context.is_empty():
		navigation.selected=str(context.get("chapter_id",""))+"/"+str(context.get("level_id",""))
		navigation.from_tree=true
		navigation.pending=navigation.selected
	if is_instance_valid(settings_layer): settings_layer.queue_free(); settings_layer=null
	reopen_settings=return_to_settings and not from_level
	var scene: Node = get_tree().current_scene
	if scene != null and scene.has_method("reload_localized_scene"):
		scene.reload_localized_scene()
		if get_tree().current_scene == scene:
			# In-place translation has no new scene to consume a pending task.
			# Keep the original return route rather than inventing a fresh entry.
			navigation.selected = previous_navigation.selected
			navigation.from_tree = previous_navigation.from_tree
			navigation.pending = previous_navigation.pending
	else:
		get_tree().reload_current_scene()
	if from_level and return_to_settings: call_deferred("open_settings")
	return true

func _process(delta: float) -> void:
	_geometry_elapsed+=delta
	if _geometry_elapsed<2: return
	_geometry_elapsed=0
	_save_window_geometry()

func _save_window_geometry() -> void:
	if _display_is_headless() or _is_deterministic_capture(): return
	var mode := DisplayServer.window_get_mode()
	if mode == DisplayServer.WINDOW_MODE_MINIMIZED:
		return
	var current: Dictionary={"fullscreen":is_fullscreen()}
	if mode == DisplayServer.WINDOW_MODE_WINDOWED:
		_windowed_size=DisplayServer.window_get_size()
		_windowed_position=DisplayServer.window_get_position()
		_has_windowed_rect=true
	if _has_windowed_rect:
		current["size"]=_windowed_size; current["position"]=_windowed_position
	if current==_saved_geometry: return
	var settings := ConfigFile.new()
	if FileAccess.file_exists("user://presentation.cfg") and settings.load("user://presentation.cfg") != OK:
		return
	for key: String in current: settings.set_value("window",key,current[key])
	if settings.save("user://presentation.cfg") == OK:
		_saved_geometry=current

func _restore_window_geometry(settings: ConfigFile) -> void:
	if not settings.has_section("window"): return
	var saved_size: Variant=settings.get_value("window","size",false)
	var saved_position: Variant=settings.get_value("window","position",false)
	if saved_size is Vector2i and saved_size.x > 0 and saved_size.y > 0 and saved_position is Vector2i:
		_windowed_size=saved_size; _windowed_position=saved_position; _has_windowed_rect=true
	var fullscreen: Variant = settings.get_value("window", "fullscreen", true)
	if fullscreen is bool and not fullscreen:
		_leave_fullscreen(true)

func _exit_tree() -> void:
	_save_window_geometry()
