extends Node
## Scene-owned D–A–E pad. Only copied intervals and playback position enter.
const Profile = preload("res://src/ui/trace_ambience_profile.gd")
static var _tones: Dictionary[int, AudioStreamWAV] = {}
var profile = Profile.new()
@onready var settings: Node = get_node("/root/WindowMode")
var voices: Array[AudioStreamPlayer] = []
var envelope := Vector3.ZERO
var target := Vector3.ZERO
var position := 0.0
var active := false
var focused := true

func _ready() -> void:
	name = "TraceAmbience"
	focused = get_window().has_focus()
	for index: int in 3:
		var voice := AudioStreamPlayer.new()
		if settings.ambience_enabled and settings.ambience_volume > 0.0:
			voice.stream = _tone(index)
		voice.bus = &"Ambience"
		voice.volume_db = -80.0
		add_child(voice)
		voices.append(voice)
	get_window().focus_exited.connect(_lose_focus)
	get_window().focus_entered.connect(func() -> void: focused = true)

func configure(events: Array, domain: StringName, duration: float) -> void:
	stop()
	profile.configure(events, domain, duration)

func advance(cycle: float, running: bool) -> void:
	if cycle < position or absf(cycle-position) > 16.0:
		stop()
	position = cycle
	active = running
	if not running or not focused or not settings.ambience_enabled or settings.ambience_volume <= 0.0:
		target = Vector3.ZERO
		return
	var density: Vector3 = profile.sample(cycle)
	if density.z <= 0.0:
		# Sequential work within the window must not masquerade as concurrent voices.
		if density.x >= density.y: density.y = 0.0
		else: density.x = 0.0
	# Background, compute and transfer voices; overlap emerges from simultaneous voices.
	target = Vector3(0.18, density.x, density.y)

func stop() -> void:
	active = false; target = Vector3.ZERO; envelope = Vector3.ZERO; position = 0.0
	for voice: AudioStreamPlayer in voices: voice.stop()

func _lose_focus() -> void:
	focused = false
	stop()

func _process(delta: float) -> void:
	var enabled: bool = settings.ambience_enabled and settings.ambience_volume > 0.0 and focused
	if not enabled:
		if envelope != Vector3.ZERO:
			envelope = Vector3.ZERO
			for voice: AudioStreamPlayer in voices: voice.stop()
		return
	if not active and envelope == Vector3.ZERO: return
	var desired: Vector3 = target
	if settings.ambience_reduced_dynamics and active:
		desired = Vector3(0.18, 0.25 if target.y > 0 else 0.0, 0.2 if target.z > 0 else 0.0)
	# Preserve the one-second activity smoothing. On pause or stale results,
	# shorten only the release tail to clear space for the next action.
	var smoothing := 1.0 if active else 0.45
	envelope = envelope.lerp(desired, 1.0 - exp(-delta / smoothing))
	if not active and envelope.length_squared() < 0.000001:
		envelope = Vector3.ZERO
	for index: int in voices.size():
		var voice: AudioStreamPlayer = voices[index]
		var gain: float = envelope[index]
		voice.volume_db = linear_to_db(maxf(0.0001, gain))
		# Headless verification has no audio mixer; keep the same envelope without starting streams.
		if DisplayServer.get_name() == "headless": continue
		if gain > 0.001:
			if voice.stream == null: voice.stream = _tone(index)
			if not voice.playing: voice.play()
		elif voice.playing:
			voice.stop()

func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED: stop()

func _exit_tree() -> void:
	stop()
	for voice: AudioStreamPlayer in voices: voice.stream = null

static func _tone(index: int) -> AudioStreamWAV:
	if _tones.has(index): return _tones[index]
	# An open fifth for compute, a softer ninth for transfer. The second
	# partial drifts by half a hertz. Every component repeats in two seconds.
	const RATE := 22050
	const FREQUENCIES := [147.0, 220.0, 330.0]
	const LEVELS := [0.040, 0.034, 0.025]
	var frequency: float = FREQUENCIES[index]
	var level: float = LEVELS[index] * 32767.0
	var bytes := PackedByteArray()
	bytes.resize(RATE * 4)
	bytes.encode_s16(0, 0)
	bytes.encode_s16(RATE * 2, 0)
	# Sine partials times a cosine envelope are odd about zero. Mirror the
	# first second to complete the waveform without another synthesis pass.
	for i: int in range(1, RATE):
		var drift := PI * i / RATE
		var phase := 2.0 * frequency * drift
		var body := sin(phase) + 0.24 * sin(2.0 * phase + drift) + 0.06 * sin(3.0 * phase)
		var value := roundi(body * (0.88 + 0.12 * cos(drift)) * level)
		bytes.encode_s16(2 * i, value)
		bytes.encode_s16(2 * (2 * RATE - i), -value)
	# Keep the four-second PCM contract used by the original preview.
	bytes.append_array(bytes.duplicate())
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = bytes
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = 4 * RATE
	_tones[index] = stream
	return stream
