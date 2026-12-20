extends SceneTree
## The room can stay visible while a modal, terminal or movie owns the screen.
const Movie = preload("res://src/ui/cinematic_player.gd")
const SCORE_PATH := "res://src/lab/audio/room_score.gd"
var failures: Array[String] = []
var hub: Control
var lab: Control
var score: Node
var settings: Node
var locale: Node
var bus: int
var native := DisplayServer.get_name() != "headless"


func _init() -> void:
	call_deferred("_run")


func check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
		push_error(message)


func settle(frames: int = 5) -> void:
	for frame: int in frames: await process_frame


func bind_room() -> bool:
	hub = current_scene as Control
	lab = hub.get_node_or_null("Laboratory") as Control if hub != null else null
	if lab == null or not is_instance_valid(lab.room):
		check(false, "The real hub must create its immersive room")
		return false
	score = lab.room.get_node_or_null("RoomScore")
	var hosts: Array[Node] = []
	for node: Node in hub.find_children("*", "Node", true, false):
		var script := node.get_script() as Script
		if script != null and script.resource_path == SCORE_PATH: hosts.append(node)
	check(score != null and hosts.size() == 1 and hosts[0] == score, "Hub must mount exactly one RoomScore directly under the room")
	return score != null and hosts.size() == 1 and hosts[0] == score


func silence(reason: String) -> void:
	var before: float = score._time
	await settle(3)
	check(score._time == before, reason + ": score clock stays suspended")
	for voice: AudioStreamPlayer in score.voices:
		check(not voice.playing, reason + ": existing voice stopped")


func running(reason: String) -> void:
	var before: float = score._time
	await settle(3)
	check(lab.room.is_visible_in_tree() and not lab.room_focus and not lab._room_blocked(), reason + ": back in the unobstructed room")
	check(score._available and score._time != before, reason + ": room processing resumes the score")


func open_audio(english: bool) -> CheckButton:
	lab.room.activated.emit("settings")
	await settle()
	check(hub.options_overlay.visible and lab._room_blocked() and not score._available, "Room Settings suspends music")
	var tabs := hub.options_overlay.find_child("SettingsCategories", true, false) as TabContainer
	if tabs == null or tabs.get_tab_count() < 2:
		check(false, "Missing Audio tab")
		return null
	tabs.current_tab = 1
	await settle()
	var toggle := tabs.find_child("AmbienceEnabled", true, false) as CheckButton
	if toggle == null:
		check(false, "Missing ambience control")
		return null
	var title: String = locale.text(&"settings.ambience")
	var help: String = locale.text(&"settings.ambience.help")
	var mentions_music := title.to_lower().contains("music") if english else (title.contains("音乐") or title.contains("配乐"))
	var mentions_lab := (help.to_lower().contains("lab") or help.to_lower().contains("room")) if english else (help.contains("实验室") or help.contains("房间"))
	var found := false
	for label: Label in tabs.get_current_tab_control().find_children("*", "Label", true, false):
		if label.is_visible_in_tree() and label.text == help: found = true
	check(toggle.is_visible_in_tree() and toggle.text == title and mentions_music, "Audio switch describes music in " + locale.current_locale() + ": " + title)
	check(found and mentions_lab, "Visible ambience help includes the lab in " + locale.current_locale() + ": " + help)
	for key: StringName in [&"system.level.cpu_speed.title", &"overlap.buffers.title"]:
		check(help.contains(locale.text(key)), "Audio help uses the current task title " + str(key))
	var sound := tabs.find_child("SoundEnabled", true, false) as CheckButton
	check(sound != null and sound.text.contains("cinematic" if english else "影片"), "The Effects switch also describes movie audio")
	return toggle


func _run() -> void:
	var path := OS.get_user_data_dir().replace("\\", "/")
	if not path.contains("/VonNeumannBottleneckChecks/") or not ProjectSettings.get_setting("application/config/use_custom_user_dir", false):
		push_error("Use an isolated VonNeumannBottleneckChecks profile")
		quit(1)
		return
	ProjectSettings.set_setting("game/reduced_motion", true)
	settings = root.get_node("WindowMode")
	locale = root.get_node("Localization")
	locale.set_locale("zh_CN")
	bus = AudioServer.get_bus_index("Ambience")
	if bus < 0:
		check(false, "WindowMode must create Ambience")
		quit(1)
		return
	check(not settings.ambience_enabled and AudioServer.is_bus_mute(bus), "Fresh profile starts with ambience off")
	hub = load("res://src/ui/prototype_hub.tscn").instantiate()
	root.add_child(hub)
	current_scene = hub
	await settle(12)
	if not bind_room():
		quit(1)
		return
	# Exercise the window signal connections even with a headless display.
	root.focus_entered.emit()
	check(not lab.room_focus and score._available and score.voices.is_empty(), "Fresh room is available but has no default voices")
	await silence("Default off")
	var toggle := await open_audio(false)
	if toggle == null:
		quit(1)
		return
	var volume := hub.options_overlay.find_child("AmbienceVolume", true, false) as HSlider
	check(not toggle.button_pressed and volume != null, "Audio controls reflect fresh preferences")
	if volume == null:
		quit(1)
		return
	var effects: bool = settings.sound_enabled
	volume.value = 37
	toggle.button_pressed = true
	check(settings.ambience_enabled and not AudioServer.is_bus_mute(bus)
		and is_equal_approx(db_to_linear(AudioServer.get_bus_volume_db(bus)), 0.37)
		and settings.sound_enabled == effects, "Audio controls independently enable room music at 37 percent")
	var sound := hub.options_overlay.find_child("SoundEnabled", true, false) as CheckButton
	var effects_bus := AudioServer.get_bus_index("Effects")
	sound.button_pressed = false
	check(AudioServer.is_bus_mute(effects_bus) and not AudioServer.is_bus_mute(bus), "Muting effects leaves room music enabled")
	await silence("Enabled while Settings still covers the room")
	hub.options_resume_button.pressed.emit()
	await settle()
	await running("Settings return")
	var deadline := Time.get_ticks_msec() + 6000
	while score._next == 0 and Time.get_ticks_msec() < deadline:
		await process_frame
	check(score._next > 0, "Actual scene processing reaches the first note")
	if native:
		check(not score.voices.is_empty() and score.voices[0].playing and score.voices[0].bus == &"Ambience", "The hub starts a real Ambience player")
	else:
		print("NOT_RUN: headless checks scheduling and suspension only, no audio output")
	lab.ask_quit()
	await settle()
	check(lab.terminal.confirming() and lab.room.visible and not lab.room_focus and lab._room_blocked() and not score._available,
		"Quit confirmation blocks music while the physical room remains visible")
	await silence("Quit confirmation")
	lab.escape()
	await settle()
	await running("Cancel quit")
	root.focus_exited.emit()
	await silence("Window focus lost")
	root.focus_entered.emit()
	await running("Window focus restored")
	var movie := Movie.new()
	movie.clip_id = &"chapter5_complete"
	root.add_child(movie)
	check(paused and movie.video.is_playing() and not score.can_process(), "Chapter-five playback pauses the actual room score")
	check(movie.video.bus == &"Effects" and AudioServer.is_bus_mute(effects_bus), "The movie respects muted effects")
	await silence("Cinematic")
	movie.skip_button.pressed.emit()
	check(not paused and not movie.visible, "Skip releases the movie pause")
	movie.queue_free()
	await running("Movie skip")
	lab.room.activated.emit("terminal")
	await settle()
	check(lab.room_focus and not lab._room_blocked() and not score._available, "Terminal focus alone disables room music")
	await silence("Terminal")
	var previous: WeakRef = weakref(score)
	lab.terminal.action.emit("language")
	await settle(16)
	check(previous.get_ref() == null and locale.current_locale() == "en", "Changing language releases the Chinese score host")
	if not bind_room():
		quit(1)
		return
	root.focus_entered.emit()
	if lab.room_focus: lab.leave_terminal()
	await settle()
	await running("English scene rebuild")
	toggle = await open_audio(true)
	if toggle == null:
		quit(1)
		return
	volume = hub.options_overlay.find_child("AmbienceVolume", true, false) as HSlider
	check(toggle.button_pressed and volume != null and volume.value == 37, "Rebuilt settings preserve music and level")
	sound = hub.options_overlay.find_child("SoundEnabled", true, false) as CheckButton
	check(not sound.button_pressed, "Rebuilding the room keeps effects muted")
	sound.button_pressed = true
	check(not AudioServer.is_bus_mute(effects_bus), "The Effects switch restores the movie bus")
	toggle.button_pressed = false
	hub.options_resume_button.pressed.emit()
	await settle()
	check(not settings.ambience_enabled and AudioServer.is_bus_mute(bus) and score._available, "Disabling in English keeps the returned room muted")
	await silence("Off after rebuild")
	hub.queue_free()
	await settle()
	check(not is_instance_valid(score), "Leaving the hub releases the new host")
	if failures.is_empty(): print("PASS: lab music handoff, real hub, bilingual settings, overlays, focus signals, film and rebuild")
	quit(0 if failures.is_empty() else 1)
