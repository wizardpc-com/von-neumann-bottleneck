extends SceneTree

const Cue = preload("res://src/ui/ui_cue.gd")
const Relays = preload("res://src/lab/audio/relay_bank.gd")
var failures: Array[String] = []

func _init() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	if not ok: failures.append(message)

func _check_replay(native: bool) -> void:
	var playbacks: Array[WeakRef] = []
	for with_run: bool in [false, true]:
		var host := Control.new()
		host.process_mode = Node.PROCESS_MODE_ALWAYS
		root.add_child(host)
		if native:
			if with_run: Cue.play(host, &"run")
			Cue.met(host, true)
		else:
			# Exercise just the allocator on the muted headless bus. The public
			# dispatch path and the real banner require a focused native window.
			if with_run: Cue._play_relay(host, &"run")
			Cue._play_relay(host, &"met")
		var result := host.get_node_or_null("UiCueTail" if with_run else "UiCueVoice") as Cue.Voice
		check(result != null and result.playing and result.stream == Relays.sample(&"met"),
			"Completion sounds before the final improvement")
		if result != null and result.playing: playbacks.append(weakref(result.get_stream_playback()))
		# A synchronous report can take longer than the repeat filter.
		for child: Node in host.get_children():
			if child is Cue.Voice: child.started -= 60 if child == result else 90
		if native:
			Cue.play(host, &"improve")
			check(host.has_node("UiMetCue"), "The replay banner survives the sound replacement")
		else:
			Cue._play_relay(host, &"improve")
		var sounding: Array[AudioStream] = []
		for child: Node in host.get_children():
			if child is AudioStreamPlayer and child.playing:
				sounding.append(child.stream)
				playbacks.append(weakref(child.get_stream_playback()))
				child.stop()
		check(sounding.count(Relays.sample(&"run")) == int(with_run), "Replay preserves the run cue")
		check(sounding.count(Relays.sample(&"improve")) == 1 and sounding.size() == 1 + int(with_run),
			"Only the final success cue sounds when completion and improvement arrive together")
		host.free()
	# stop() posts work to the mixer. Wait for the actual playbacks, including
	# the two superseded completion tones, to leave the audio thread.
	var deadline := Time.get_ticks_msec() + 2000
	for playback: WeakRef in playbacks:
		while playback.get_ref() != null and Time.get_ticks_msec() < deadline:
			await process_frame
		check(playback.get_ref() == null, "The mixer releases each stopped replay")

func _run() -> void:
	if not OS.get_user_data_dir().replace("\\", "/").contains("VonNeumannBottleneckChecks/"):
		push_error("Run via scripts/verify-project.py with isolated audio preferences.")
		quit(1)
		return
	var fingerprints: Array[int] = []
	for event: StringName in Relays.SCORE:
		var stream := Relays.sample(event)
		var data := stream.data
		var peak := 0
		for i: int in range(0, data.size(), 2):
			peak = maxi(peak, absi(data.decode_s16(i)))
		var fingerprint := hash(data)
		check(not fingerprints.has(fingerprint), "Events must have different samples")
		fingerprints.append(fingerprint)
		check(stream == Relays.sample(event), "Cached samples survive repeated requests")
		check(peak > 2500 and peak < 12000, "Leave headroom for two relays and the completion chord")
		check(data.decode_s16(0) == 0 and data.decode_s16(data.size()-2) == 0, "Clean attack and release")
		print(event, " sample peak=", peak / 32767.0, " frames=", data.size() >> 1)
	check(fingerprints.size() == 7, "Every existing cue has an authored sample")
	var host := Node.new()
	host.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child(host)
	check(Relays.sample(&"unknown") == null, "Unknown events cannot masquerade as a connection")
	var settings: Node = root.get_node("WindowMode")
	settings.set_sound(false, 0.7)
	Cue.play(host, &"save")
	check(host.get_child_count() == 0, "Mute suppresses creation")
	if DisplayServer.get_name() == "headless":
		await _check_replay(false)
	else:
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
		await _check_replay(true)
		Cue.play(host, &"unknown")
		check(host.get_child_count() == 0, "Unknown events stay silent")
		Cue.play(host, &"run")
		Cue.play(host, &"fail")
		check(host.get_child_count() == 2, "Synchronous result does not steal run attack")
		for i: int in 40:
			Cue.play(host, &"connect")
		check(host.get_child_count() == 2, "Fast repeated input has bounded polyphony")
		paused = true
		Cue.play(host, &"save")
		paused = false
		for voice: AudioStreamPlayer in host.get_children():
			check(not voice.playing and voice.bus == &"Effects", "No stale cues on movie return")
		Cue.play(host, &"save")
		settings.set_sound(false, 0.7)
		await process_frame
		await process_frame
		for voice: AudioStreamPlayer in host.get_children():
			check(not voice.playing, "Mid-note mute does not leave a tail")
		settings.set_sound(true, 0.7)
		Cue.play(host, &"save")
		await create_timer(0.4).timeout
		for voice: AudioStreamPlayer in host.get_children():
			check(not voice.playing, "One-shot tails finish")
	host.queue_free()
	await process_frame
	for failure: String in failures: push_error(failure)
	if failures.is_empty(): print("PASS: seven distinct, bounded, reusable mechanical cues")
	quit(0 if failures.is_empty() else 1)
