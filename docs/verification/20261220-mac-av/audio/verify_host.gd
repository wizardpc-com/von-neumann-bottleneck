extends SceneTree
## Copy to scripts/ in the isolated QA project and launch with a renderer.
const Score = preload("res://src/lab/audio/room_score.gd")
const Cue = preload("res://src/ui/ui_cue.gd")
const Movie = preload("res://src/ui/cinematic_player.gd")
const Lab = preload("res://src/lab/lab_home.gd")
var failed := false

func _init() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	print("OK " if ok else "FAIL ", message)
	if not ok:
		failed = true
		push_error(message)

func mount(lab: Lab) -> Score:
	var score := lab.room.get_node_or_null("RoomScore") as Score
	if score == null:
		score = Score.new()
		lab.room.add_child(score)
	return score

func _run() -> void:
	if not OS.get_user_data_dir().replace("\\", "/").contains("VonNeumannBottleneckChecks/") or DisplayServer.get_name() == "headless":
		quit(1)
		return
	ProjectSettings.set_setting("game/reduced_motion", true)
	var settings: Node = root.get_node("WindowMode")
	settings.set_ambience(true, 0.3, false)
	settings.set_sound(true, 0.7)
	var hub: Control = load("res://src/ui/prototype_hub.tscn").instantiate()
	root.add_child(hub)
	current_scene = hub
	for i: int in 16: await process_frame
	var lab := hub.get_node("Laboratory") as Lab
	var score := mount(lab)
	var deadline := Time.get_ticks_msec() + 5000
	while score.voices.is_empty() and Time.get_ticks_msec() < deadline:
		await process_frame
	check(root.has_focus() and not score.voices.is_empty() and score.voices[0].playing, "Actual hub started an Ambience voice")
	lab.room.activated.emit("terminal")
	for i: int in 4: await process_frame
	check(not lab.room.visible and lab.room_focus, "Terminal covers physical room")
	for voice: AudioStreamPlayer in score.voices: check(not voice.playing, "Terminal stops music")
	lab.room.activated.emit("look")
	for i: int in 4: await process_frame
	lab.room.activated.emit("settings")
	for i: int in 5: await process_frame
	check(hub.options_overlay.visible and not lab.room.visible, "Settings covers room")
	hub.call("_close_options_menu")
	for i: int in 5: await process_frame
	check(lab.room.visible and not lab.room_focus and not lab._room_blocked(), "Ready after settings")
	await create_timer(2.0).timeout
	check(not score.voices.is_empty() and score.voices[0].playing, "Room resumes")
	Cue.play(lab, &"met")
	var relay := lab.get_node_or_null("UiCueVoice") as AudioStreamPlayer
	check(relay != null and relay.playing, "Result cue starts")
	var movie := Movie.new()
	movie.clip_id = &"chapter5_complete"
	root.add_child(movie)
	for i: int in 4: await process_frame
	check(paused and movie.video.is_playing(), "Chapter-five cinematic owns playback")
	for voice: AudioStreamPlayer in score.voices: check(not voice.playing, "Film stops music")
	check(relay != null and not relay.playing, "Film stops relay")
	movie.skip_button.pressed.emit()
	check(not paused and not movie.visible, "Skip restores scene")
	movie.queue_free()
	await process_frame
	check(relay != null and not relay.playing, "Stale result does not resume")
	var was_english := lab.english
	lab.open_terminal()
	for i: int in 5: await process_frame
	lab.terminal.action.emit("language")
	for i: int in 16: await process_frame
	check(not is_instance_valid(score), "Language reload releases the previous director")
	hub = current_scene as Control
	lab = hub.get_node("Laboratory") as Lab
	check(lab.english != was_english, "Language actually changed")
	score = mount(lab)
	if lab.room_focus: lab.leave_terminal()
	await create_timer(2.0).timeout
	check(lab.room.visible and not score.voices.is_empty() and score.voices[0].playing, "New locale can start music again")
	hub.queue_free()
	await create_timer(0.3).timeout
	check(not is_instance_valid(score), "Scene-owned room music released")
	if not failed: print("PASS: live hub, settings, terminal, Chapter 5 movie fixture, skip and locale change")
	quit(1 if failed else 0)
