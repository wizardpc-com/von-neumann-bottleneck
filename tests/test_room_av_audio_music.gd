extends SceneTree

const Score = preload("res://src/lab/audio/room_score.gd")
var failures: Array[String] = []

func _init() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	if not ok: failures.append(message)

func _run() -> void:
	if not OS.get_user_data_dir().replace("\\", "/").contains("VonNeumannBottleneckChecks/"):
		push_error("Run via scripts/verify-project.py with isolated audio preferences.")
		quit(1)
		return
	var note := load("res://assets/audio/ceramic-d4.wav") as AudioStreamWAV
	check(note != null and is_equal_approx(note.get_length(), 4.0), "Original four-second note is available")
	var settings: Node = root.get_node("WindowMode")
	var native := DisplayServer.get_name() != "headless"
	# Rebuild the room like a locale change. Each host exclusively owns its voices.
	for iteration: int in 3:
		settings.set_ambience(false, 0.3, false)
		var room := Control.new()
		room.process_mode = Node.PROCESS_MODE_ALWAYS
		root.add_child(room)
		var score := Score.new()
		room.add_child(score)
		score.set_process(false)
		score._gain_focus()
		for i: int in 8: score._process(0.25)
		check(score._next == 0 and score.voices.is_empty(), "Default-off is silent and lazily allocated")
		settings.set_ambience(true, 0.3, false)
		for i: int in 5: score._process(0.25)
		check(score._next == 1, "First note follows a short rest")
		if native:
			check(score.voices.size() == 1 and score.voices[0].playing and score.voices[0].bus == &"Ambience", "Native room voice uses Ambience")
		room.hide()
		for i: int in 12: score._process(0.25)
		check(score._next == 1, "Covered room suspends the score")
		for voice: AudioStreamPlayer in score.voices: check(not voice.playing, "Terminal silences room")
		room.show()
		score.set_available(false)
		for i: int in 12: score._process(0.25)
		check(score._next == 1, "A modal over a still-visible room blocks new notes")
		score.set_available(true)
		settings.set_ambience(true, 0.3, true)
		for i: int in 7: score._process(0.25)
		if native:
			check(score.voices.size() == 1 and is_equal_approx(db_to_linear(score.voices[0].volume_db), 0.037), "Reduced dynamics uses the same quiet level")
		paused = true
		paused = false
		for voice: AudioStreamPlayer in score.voices: check(not voice.playing, "Movie pause clears earlier notes")
		for i: int in 6: score._process(0.25)
		score._lose_focus()
		score._process(10.0)
		check(score._next == 3, "No missed notes accumulate in the background")
		for voice: AudioStreamPlayer in score.voices: check(not voice.playing, "Focus loss silences music")
		score._gain_focus()
		for i: int in 13: score._process(0.25)
		settings.set_ambience(true, 0.0, false)
		score._process(0.016)
		for voice: AudioStreamPlayer in score.voices: check(not voice.playing, "Zero volume stops playback")
		settings.set_ambience(true, 0.3, false)
		for i: int in 320: score._process(0.25)
		check(score._next == 1 and score.voices.size() <= 4, "The score wraps after a rest and bounds polyphony")
		room.queue_free()
		await process_frame
		check(not is_instance_valid(score), "No voice host survives a language rebuild")
	await create_timer(0.15).timeout
	for failure: String in failures: push_error(failure)
	if failures.is_empty(): print("PASS: original D–A–E room score, dynamics, focus, pauses, mute, reentry")
	quit(0 if failures.is_empty() else 1)
