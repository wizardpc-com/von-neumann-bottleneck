extends VBoxContainer
## A replay of an earned construction, never a circuit signal or an award.

const DURATION: float = 3.0
const DEFAULT_PREVIEW_PATH: String = "res://assets/narrative/first-light-quiet-space.png"

class PathCanvas extends Control:
	var progress: float = 0.0
	var illustration: Texture2D

	func _draw() -> void:
		var has_image := illustration != null and illustration.get_width() > 0 and illustration.get_height() > 0
		draw_rect(Rect2(Vector2.ZERO, size), Color("0d1c26"))
		if has_image:
			var pane := Vector2(size.x, size.y - 46.0)
			var scale_factor := maxf(pane.x / illustration.get_width(), pane.y / illustration.get_height())
			var region := Rect2((illustration.get_size() - pane / scale_factor) * 0.5, pane / scale_factor)
			draw_texture_rect_region(illustration, Rect2(Vector2.ZERO, pane), region)
		var y := size.y - 23.0 if has_image else size.y * 0.5
		var source := Vector2(size.x / 6.0, y)
		var gate := Vector2(size.x * 0.5, y)
		var lamp := Vector2(size.x * 5.0 / 6.0, y)
		var high := Color("f6cb80")
		var low := Color("81cbd5")
		var input_progress := smoothstep(0.04, 0.48, progress)
		var output_progress := smoothstep(0.51, 0.94, progress)
		draw_line(source, lamp, Color("374c59"), 2.0, true)
		draw_line(source, source.lerp(gate, input_progress), high, 3.0, true)
		draw_line(gate, gate.lerp(lamp, output_progress), low, 2.0, true)
		# This cursor follows the explanation. Only the input carries a high value.
		if progress > 0.04 and progress < 0.94:
			var cursor := source.lerp(gate, input_progress) if progress < 0.5 else gate.lerp(lamp, output_progress)
			var tint := high if progress < 0.5 else low
			draw_circle(cursor, 11.0, Color(tint, 0.14))
			draw_circle(cursor, 4.0, tint)
		draw_circle(source, 14.0, Color(high, 0.13))
		draw_circle(source, 7.0, high)
		var outline := Color("547481").lerp(low, smoothstep(0.43, 0.57, progress))
		var triangle := PackedVector2Array([gate + Vector2(-12, -12), gate + Vector2(10, 0), gate + Vector2(-12, 12)])
		draw_colored_polygon(triangle, Color("10232d"))
		triangle.append(triangle[0])
		draw_polyline(triangle, outline, 2.0, true)
		draw_circle(gate + Vector2(14, 0), 4.0, Color("08141e"))
		draw_arc(gate + Vector2(14, 0), 4.0, 0.0, TAU, 24, outline, 2.0, true)
		draw_circle(lamp, 12.0, Color("061018"))
		draw_arc(lamp, 12.0, 0.0, TAU, 48, Color("55717c").lerp(low, output_progress), 2.0, true)

var english: bool = false
var earned: Callable
var preview_texture: Texture2D
var elapsed: float = 0.0
var playing: bool = false
var has_started: bool = false
var canvas: PathCanvas
var scene_body: VBoxContainer
var caption: Label
var play_button: Button
var skip_button: Button


func configure(use_english: bool, can_replay: Callable) -> void:
	english = use_english
	earned = can_replay


func _ready() -> void:
	if preview_texture == null and ResourceLoader.exists(DEFAULT_PREVIEW_PATH):
		preview_texture = load(DEFAULT_PREVIEW_PATH) as Texture2D
	name = "FirstLight"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 6)
	var heading := HBoxContainer.new()
	heading.add_theme_constant_override("separation", 16)
	add_child(heading)
	var title := Label.new()
	title.text = _copy("第一束光", "The first light")
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", InstrumentTheme.ACCENT)
	heading.add_child(title)
	var note := Label.new()
	note.text = _copy("你搭起的第一条线路", "The first line you built")
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 16)
	note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(note)
	play_button = Button.new()
	play_button.text = _copy("播放约3秒回顾", "Play a 3-second retrospective")
	play_button.custom_minimum_size.y = 42
	InstrumentTheme.primary(play_button)
	play_button.pressed.connect(play)
	add_child(play_button)
	scene_body = VBoxContainer.new()
	scene_body.add_theme_constant_override("separation", 8)
	add_child(scene_body)
	canvas = PathCanvas.new()
	canvas.custom_minimum_size.y = 160
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scene_body.add_child(canvas)
	var terminals := HBoxContainer.new()
	scene_body.add_child(terminals)
	for text: String in [_copy("输入 1", "Input 1"), "NOT", _copy("输出 0 · 灯灭", "Output 0 · lamp off")]:
		var label := Label.new()
		label.text = text
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.add_theme_font_size_override("font_size", 16)
		label.add_theme_color_override("font_color", Color("f6cb80") if terminals.get_child_count() == 0 else InstrumentTheme.ACCENT)
		terminals.add_child(label)
	caption = Label.new()
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caption.add_theme_font_size_override("font_size", 16)
	scene_body.add_child(caption)
	skip_button = Button.new()
	skip_button.text = _copy("跳到结尾", "Skip to the end")
	skip_button.custom_minimum_size.y = 42
	skip_button.pressed.connect(skip)
	scene_body.add_child(skip_button)
	scene_body.hide()
	visible = _is_earned()


func _process(delta: float) -> void:
	var allowed: bool = _is_earned()
	if not allowed:
		hide()
		playing = false
		return
	if not playing: return
	if playback_paused(): return
	if bool(ProjectSettings.get_setting("game/reduced_motion", false)):
		skip()
		return
	elapsed = minf(DURATION, elapsed + delta)
	playing = elapsed < DURATION
	_refresh_scene()


func play() -> void:
	# Recheck the original authority at the moment of playback, including test mode.
	if not _is_earned() or not is_visible_in_tree() or _feedback_visible(): return
	has_started = true
	elapsed = 0.0
	playing = true
	scene_body.show()
	play_button.text = _copy("从头再看", "Replay")
	skip_button.disabled = false
	skip_button.text = _copy("跳到结尾", "Skip to the end")
	if bool(ProjectSettings.get_setting("game/reduced_motion", false)):
		skip()
	else:
		_refresh_scene()


func skip() -> void:
	if not has_started: return
	elapsed = DURATION
	playing = false
	_refresh_scene()


func playback_paused() -> bool:
	return not is_visible_in_tree() or not get_window().has_focus() or _feedback_visible()


func _feedback_visible() -> bool:
	var playtest: Node = get_node_or_null("/root/PlaytestData")
	var offline: Node = get_node_or_null("/root/OfflineFeedback")
	# Capture waits for a clean frame before setting the shared visible flag.
	return (playtest != null and bool(playtest.get("_feedback_visible"))) or (offline != null and bool(offline.get("busy")))


func _is_earned() -> bool:
	return earned.is_valid() and bool(earned.call())


func _refresh_scene() -> void:
	canvas.progress = elapsed / DURATION
	canvas.illustration = preview_texture
	canvas.queue_redraw()
	if not playing:
		if skip_button.has_focus(): play_button.grab_focus()
		skip_button.disabled = true
		skip_button.text = _copy("回顾结束", "Replay complete")
	var lines: Array[String] = [_copy("你亲手搭起了一条可以检查的路径。", "You built a path that can be checked.")]
	lines.append(_copy("NOT：输入1 → 输出0。灯灭也可以是正确答案。", "NOT: input 1 → output 0. A dark lamp can be the correct answer."))
	caption.text = "\n".join(lines)


func _copy(zh: String, en: String) -> String:
	return en if english else zh


func _exit_tree() -> void:
	playing = false
