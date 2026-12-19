extends Node
## Optional child of the visible 3D room Control. No autoload or save state.
## "Day shift" — seconds, MIDI pitch, linear gain. Four phrases breathe between
## visits to D–A–E, ending with room for the instrument to decay before the repeat.
const NOTES := [
	Vector3(1.2, 50, 0.076), Vector3(2.8, 57, 0.061), Vector3(4.4, 64, 0.070),
	Vector3(7.6, 66, 0.052), Vector3(9.2, 64, 0.043), Vector3(10.8, 62, 0.063),
	Vector3(19.6, 55, 0.080), Vector3(22.0, 62, 0.062), Vector3(22.8, 69, 0.040),
	Vector3(26.0, 59, 0.064), Vector3(27.6, 57, 0.047), Vector3(30.8, 54, 0.062),
	Vector3(39.6, 52, 0.070), Vector3(41.2, 59, 0.058), Vector3(42.8, 66, 0.044),
	Vector3(45.2, 57, 0.060), Vector3(46.0, 61, 0.052), Vector3(49.2, 64, 0.060),
	Vector3(58.0, 50, 0.074), Vector3(60.4, 57, 0.058), Vector3(62.0, 64, 0.055),
	Vector3(65.2, 62, 0.056), Vector3(66.8, 57, 0.043), Vector3(70.0, 50, 0.054),
]
const PERIOD := 86.4

@onready var _settings: Node = get_node("/root/WindowMode")
@onready var _room: CanvasItem = get_parent()
var voices: Array[AudioStreamPlayer] = []
var _next := 0
var _time := 0.0
var _focused := false
var _available := true

func _ready() -> void:
	name = "RoomScore"
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_focused = get_window().has_focus()
	get_window().focus_exited.connect(_lose_focus)
	get_window().focus_entered.connect(_gain_focus)
	_room.visibility_changed.connect(_silence)

func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED or what == NOTIFICATION_EXIT_TREE:
		_silence()

# The underlying room can remain visible behind a dialog or during travel.
func set_available(available: bool) -> void:
	if _available == available: return
	_available = available
	if not available: _silence()

func _lose_focus() -> void:
	_focused = false
	_silence()

func _gain_focus() -> void:
	_focused = true

func _silence() -> void:
	for voice: AudioStreamPlayer in voices:
		if voice.playing: voice.stop()

func _process(delta: float) -> void:
	if not _available or not _focused or not _room.is_visible_in_tree() or not _settings.ambience_enabled or _settings.ambience_volume <= 0:
		_silence()
		return
	# Suspend during a stall instead of firing overdue notes together.
	_time += minf(delta, 0.25)
	if _time >= PERIOD:
		_time -= PERIOD
		_next = 0
	if _next == NOTES.size() or _time < NOTES[_next].x: return
	var note: Vector3 = NOTES[_next]
	_next += 1
	if DisplayServer.get_name() == "headless": return
	for voice: AudioStreamPlayer in voices:
		if not voice.playing:
			_strike(voice, note)
			return
	if voices.size() >= 4: return
	var voice := AudioStreamPlayer.new()
	voice.bus = &"Ambience"
	voice.stream = load("res://assets/audio/ceramic-d4.wav")
	add_child(voice)
	voices.append(voice)
	_strike(voice, note)

func _strike(voice: AudioStreamPlayer, note: Vector3) -> void:
	voice.pitch_scale = pow(2.0, (note.y - 62.0) / 12.0)
	voice.volume_db = linear_to_db(0.037 if _settings.ambience_reduced_dynamics else note.z)
	voice.play()
