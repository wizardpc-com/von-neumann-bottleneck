extends SceneTree
## Export authored PCM for comparison without recording the user's audio device.
const Cue = preload("res://src/ui/ui_cue.gd")
const Player = preload("res://src/ui/trace_ambience_player.gd")
const Event = preload("res://src/simulation/simulation_event.gd")
const Profile = preload("res://src/ui/trace_ambience_profile.gd")
const Catalog = preload("res://src/overlap_chapter/overlap_catalog.gd")
const RATE := 22050
const OUTPUT := "res://.godot/av-audio/"
const EVENTS := [&"connect", &"reject", &"run", &"fail", &"met", &"improve", &"save"]
var failures: Array[String] = []

func _init() -> void:
	call_deferred("_run")

func _save(file: String, data: PackedByteArray) -> void:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = data
	if wav.save_to_wav(OUTPUT + file + ".wav") != OK:
		failures.append(file + " could not be written")

func _run() -> void:
	if not OS.get_user_data_dir().replace("\\", "/").contains("VonNeumannBottleneckChecks/"):
		push_error("Run via scripts/verify-project.py with isolated audio preferences.")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	var settings: Node = root.get_node("WindowMode")
	settings.set_ambience(false, 0.3, false)
	var silent := Player.new()
	var setup := Time.get_ticks_usec()
	root.add_child(silent)
	print("Disabled setup us=", Time.get_ticks_usec() - setup)
	silent.free()
	var events: Array = []
	for step: int in 128:
		events.append(Event.new(&"compute", step * 4, 2))
		events.append(Event.new(&"transfer", step * 4 + 1, 2))
	var profile := Profile.new()
	var start_profile := Time.get_ticks_usec()
	profile.configure(events, &"overlap", 512)
	var sum := Vector3.ZERO
	for i: int in 64:
		sum += profile.sample(512 - 4 * i)
	print("Profile setup + 64 samples us=", Time.get_ticks_usec() - start_profile, ", sum=", sum)
	if sum != Vector3(32, 32, 16):
		failures.append("Unexpected coverage after repeated seeking")
	settings.set_ambience(true, 0.3, false)
	var solution: Dictionary = Catalog.reference_solution("buffers")
	var trace: SimulationTrace = Catalog.evaluate("buffers", solution.board, solution.program).runs[0]
	var start := Time.get_ticks_usec()
	var player := Player.new()
	root.add_child(player)
	print("Trace setup us=", Time.get_ticks_usec() - start)
	player.set_process(false)
	player.focused = true
	player.configure(trace.events, &"overlap", trace.metrics.total_cycles)
	var tones: Array[PackedByteArray] = []
	for voice: AudioStreamPlayer in player.voices:
		tones.append(voice.stream.data)
	var peak := 0.0
	var mix := PackedByteArray()
	# Playback at 150 ms/cycle, then two seconds of release, sampled at 60 Hz.
	var frames := ceili((trace.metrics.total_cycles * 0.15 + 2.0) * RATE)
	mix.resize(frames * 2)
	var tick := -1
	for i: int in frames:
		var next_tick := floori(i * 60.0 / RATE)
		if tick != next_tick:
			tick = next_tick
			var cycle := tick / 9.0
			player.advance(cycle, cycle < trace.metrics.total_cycles)
			player._process(1.0 / 60.0)
		var value := 0.0
		for v: int in 3:
			value += tones[v].decode_s16((i * 2) % tones[v].size()) * player.envelope[v] * 0.3
		peak = maxf(peak, absf(value) / 32767.0)
		mix.encode_s16(i * 2, roundi(value))
	player.stop()
	player.queue_free()
	if peak <= 0.0 or peak > 0.05:
		failures.append("Trace peak out of range")
	_save("buffers", mix)
	print("buffers cycles=", trace.metrics.total_cycles, " overlap=", trace.metrics.overlap, " peak=", peak)
	if DisplayServer.get_name() != "headless":
		# A macOS native window can still be pending activation on the initial
		# deferred tick. Do not bypass the game's background-silence rule.
		var deadline := Time.get_ticks_msec() + 5000
		while not root.has_focus() and Time.get_ticks_msec() < deadline:
			await process_frame
		if not root.has_focus():
			push_error("Native audio check requires the foreground window")
			quit(1)
			return
		settings.set_sound(true, 0.7)
		var cues := PackedByteArray()
		for event: StringName in EVENTS:
			var host := Node.new()
			root.add_child(host)
			start = Time.get_ticks_usec()
			Cue.play(host, event)
			print(event, " first play us=", Time.get_ticks_usec() - start)
			var voice := host.get_node_or_null("UiCueVoice") as AudioStreamPlayer
			if voice == null or not voice.playing:
				failures.append("No cue on " + str(event))
			else:
				var bytes: PackedByteArray = voice.stream.data
				var gain: float = db_to_linear(voice.volume_db) * settings.sound_volume
				var offset := cues.size()
				cues.resize(offset + RATE)
				for i: int in range(0, bytes.size(), 2):
					cues.encode_s16(offset + i, roundi(bytes.decode_s16(i) * gain))
				voice.stop()
			host.queue_free()
		_save("cues", cues)
	await create_timer(0.2).timeout
	for failure: String in failures:
		push_error(failure)
	if failures.is_empty(): print("PASS: isolated audio comparison in ", OUTPUT)
	quit(0 if failures.is_empty() else 1)
