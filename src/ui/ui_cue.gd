extends RefCounted
## Short event cues share the player's Effects bus and never schedule game actions.
const Relays = preload("res://src/lab/audio/relay_bank.gd")

class Voice extends AudioStreamPlayer:
	var started := -1
	var success_frame := -1

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_PAUSABLE
		bus = &"Effects"
		volume_db = -19.0
		get_window().focus_exited.connect(stop)

	func _process(_delta: float) -> void:
		if playing and AudioServer.is_bus_mute(AudioServer.get_bus_index("Effects")):
			stop()

	func _notification(what: int) -> void:
		# A cue that was already sounding must not resume after a cinematic.
		if what == NOTIFICATION_PAUSED: stop()

static func play(host: Node, event: StringName) -> void:
	if DisplayServer.get_name() == "headless" or not host.is_inside_tree(): return
	if host.get_tree().paused or not host.get_window().has_focus(): return
	var bus: int = AudioServer.get_bus_index("Effects")
	if bus < 0 or AudioServer.is_bus_mute(bus): return
	_play_relay(host, event)

static func _play_relay(host: Node, event: StringName) -> void:
	var sample := Relays.sample(event)
	if sample == null: return
	var now := Time.get_ticks_msec()
	var success_frame := Engine.get_process_frames() if event in [&"met", &"improve"] else -1
	# A synchronous run can produce its result in the very same frame.
	# Preserve the attack of both sounds, but never accumulate a queue of cues.
	var voice: Voice
	var previous_success: Voice
	var duplicate: Voice
	for slot: String in ["UiCueVoice", "UiCueTail"]:
		var current := host.get_node_or_null(slot) as Voice
		if current == null:
			if previous_success != null or duplicate != null: break
			if voice != null and not voice.playing: break
			current = Voice.new()
			current.name = slot
			host.add_child(current)
		if current.playing:
			if success_frame >= 0 and current.success_frame == success_frame:
				previous_success = current
			if sample == current.stream and now - current.started < 45:
				duplicate = current
		if voice == null or not current.playing or (voice.playing and current.started < voice.started):
			voice = current
	# A replay can announce completion and then improvement. Reuse its
	# success voice in call order, leaving the run cue and the banner alone.
	if duplicate != null:
		if previous_success != null and previous_success != duplicate: previous_success.stop()
		duplicate.success_frame = success_frame
		return
	if previous_success != null: voice = previous_success
	voice.success_frame = success_frame
	voice.started = now
	voice.stream = sample
	voice.play()

static func met(host: Node, again: bool) -> void:
	play(host, &"met")
	var old: Node = host.get_node_or_null("UiMetCue")
	if old != null:
		host.remove_child(old)
		old.queue_free()
	var cue := PanelContainer.new()
	cue.name = "UiMetCue"
	cue.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cue.z_index = 1900
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.text = host.get_node("/root/Localization").text(&"f1.met_again" if again else &"common.level_complete.title")
	label.add_theme_font_size_override("font_size", 20)
	cue.add_child(label)
	host.add_child(cue)
	cue.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	cue.size = cue.get_combined_minimum_size()
	cue.position = Vector2((host.get_viewport().get_visible_rect().size.x - cue.size.x) * 0.5, 12)
	host.get_tree().create_timer(1.8).timeout.connect(cue.queue_free)
