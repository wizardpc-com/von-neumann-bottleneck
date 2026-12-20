extends SceneTree
## Disposable native check. Read only this process's game mix, keep numeric levels only.
const Cue = preload("res://src/ui/ui_cue.gd")
const Score = preload("res://src/lab/audio/room_score.gd")
const Player = preload("res://src/ui/trace_ambience_player.gd")
const Event = preload("res://src/simulation/simulation_event.gd")
var capture := AudioEffectCapture.new()
var failed := false
var fixture := false
var slots: Array[AudioStreamPlayer] = []
var next_slot := 0

func _init() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)

func level(label: String, audible: bool) -> float:
	var count := capture.get_frames_available()
	var peak := 0.0
	var energy := 0.0
	if count > 0:
		for sample: Vector2 in capture.get_buffer(count):
			peak = maxf(peak, maxf(absf(sample.x), absf(sample.y)))
			energy += sample.length_squared() * 0.5
	print(label, " frames=", count, " peak=", peak, " RMS=", sqrt(energy / maxi(1, count)))
	check(count > 0 and peak < 0.10 and (peak > 0.001 if audible else peak < 0.00001), label)
	return peak

func cue(host: Control, event: StringName) -> void:
	if not fixture:
		Cue.play(host, event)
		return
	# The optional dummy-driver run tests PCM through actual buses, separately
	# from the native call-site and focus tests. Do not simulate OS activation.
	if slots.size() < 2:
		var voice := Cue.Voice.new()
		host.add_child(voice)
		slots.append(voice)
	var target := slots[next_slot]
	next_slot = 1 - next_slot
	target.stream = Cue.Relays.sample(event)
	target.play()

func _run() -> void:
	if not OS.get_user_data_dir().replace("\\", "/").contains("VonNeumannBottleneckChecks/") or DisplayServer.get_name() == "headless":
		push_error("Requires a native window and an isolated verification profile")
		quit(1)
		return
	var settings: Node = root.get_node("WindowMode")
	var host := Control.new()
	root.add_child(host)
	fixture = "--mix-fixture" in OS.get_cmdline_user_args()
	var lost_focus := func() -> void: check(false, "Window lost focus during sampling")
	if fixture:
		var driver := ""
		for method: Dictionary in AudioServer.get_method_list():
			if method.name in [&"get_driver_name", &"get_current_driver"] and method.args.is_empty():
				driver = str(AudioServer.call(method.name))
				break
		print("Mixer backend ", driver)
		if driver != "Dummy":
			push_error("Fixture mode requires --audio-driver Dummy")
			quit(1)
			return
		print("Dummy-driver fixture. No device, window focus or cue dispatch claim.")
	else:
		await create_timer(0.8).timeout
		if not root.has_focus(): root.grab_focus()
		var deadline := Time.get_ticks_msec() + 12000
		while not root.has_focus() and Time.get_ticks_msec() < deadline:
			await process_frame
		if not root.has_focus():
			push_error("Activate the QA window before running the mixer probe")
			quit(1)
			return
		print("Native window focused, sampling")
		root.focus_exited.connect(lost_focus)
	var master := AudioServer.get_bus_index("Master")
	var slot := AudioServer.get_bus_effect_count(master)
	capture.buffer_length = 3.0
	AudioServer.add_bus_effect(master, capture)
	print("mix_rate=", AudioServer.get_mix_rate())
	await create_timer(0.1).timeout
	var reference := 0.0
	for gain: float in [0.7, 0.35, 0.0]:
		settings.set_sound(true, gain)
		capture.clear_buffer()
		cue(host, &"met")
		await create_timer(0.45).timeout
		var peak := level("Effects %.2f" % gain, gain > 0.0)
		if gain == 0.7:
			reference = peak
		elif gain > 0:
			check(absf(peak - 0.5 * reference) < 0.05 * reference, "Half volume scales measured peak")
	settings.set_sound(true, 1.0)
	capture.clear_buffer()
	for i: int in 8:
		cue(host, &"run")
		cue(host, &"improve" if i % 2 == 0 else &"fail")
		await create_timer(0.06).timeout
	await create_timer(0.45).timeout
	level("16 rapid cues", true)
	settings.set_ambience(true, 0.3, false)
	capture.clear_buffer()
	var trace := Player.new()
	host.add_child(trace)
	if fixture: trace.focused = true
	trace.configure([Event.new(&"compute", 0, 16), Event.new(&"transfer", 0, 16)], &"overlap", 16)
	trace.advance(8, true)
	await create_timer(1.0).timeout
	level("Overlapping trace", true)
	trace._lose_focus()
	await create_timer(0.15).timeout
	capture.clear_buffer()
	await create_timer(0.3).timeout
	level("After focus handler", false)
	trace.queue_free()
	var score := Score.new()
	host.add_child(score)
	if fixture: score._gain_focus()
	capture.clear_buffer()
	await create_timer(1.95).timeout
	level("Room first note", true)
	host.hide()
	await create_timer(0.15).timeout
	capture.clear_buffer()
	await create_timer(0.3).timeout
	level("Room covered", false)
	check(capture.get_discarded_frames() == 0, "Mixer probe did not overflow")
	if not fixture: root.focus_exited.disconnect(lost_focus)
	AudioServer.remove_bus_effect(master, slot)
	host.queue_free()
	await create_timer(0.2).timeout
	if not failed: print("PASS: isolated game mixer levels, attenuation and silence")
	quit(1 if failed else 0)
