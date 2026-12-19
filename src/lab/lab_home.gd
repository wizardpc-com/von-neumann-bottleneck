extends Control
## The laboratory home: a small, bright room with one dark terminal at its
## centre. The default is a real fixed-observation 3D room; --flat-lab retains
## the earlier code-painted presentation without changing progression authority.
## Opening the physical terminal enters its full-screen workspace.
##
## The lab is presentation only. Progress comes from TaskNavigation; the lab's
## own record (LabState) only remembers which completions it already answered.

signal start_requested(task_key: String)
signal journey_requested
signal settings_requested
signal quit_requested
signal handbook_requested
signal new_game_requested
signal works_requested
signal achievements_requested

const Palette = preload("res://src/lab/lab_palette.gd")
const LabState = preload("res://src/lab/lab_state.gd")
const Fragments = preload("res://src/lab/archive_fragments.gd")
const TerminalType = preload("res://src/lab/lab_terminal.gd")
const ArchiveType = preload("res://src/lab/lab_archive.gd")
const Passage = preload("res://src/ui/terminal_passage.gd")
const Naming = preload("res://src/campaign/journey_naming.gd")
const Dialogues = preload("res://src/lab/chapter_dialogues.gd")
const PageSkin = preload("res://src/lab/room_page_skin.gd")
const DESIGN := Vector2(1600, 900)
# Optional art overrides. Drop a PNG at these paths (1600×900, transparent where
# the drawn layer should show) and it is used instead of the code-drawn layer.
const LAB_ART := {
	"back": "res://assets/lab/lab-back.png",
	"mid": "res://assets/lab/lab-mid.png",
	"desk": "res://assets/lab/lab-desk.png",
}
const SCREEN_RECT := Rect2(536, 300, 528, 318)
const MONITOR_RECT := Rect2(518, 282, 564, 354)
# Small status display on an arm at the terminal's right: information only.
const STATUS_RECT := Rect2(1102, 404, 138, 92)
# Glass record board on the back wall, left of the window.
const BOARD_RECT := Rect2(270, 232, 214, 192)
# Candidate copy (story team may rewrite): the learning program's three rules.
# Each line is inked once the player has reached it for real.
const RECORD_LINES := [
	{"zh": "亲手接上，再相信结果。", "en": "Connect it yourself, then trust the result.", "requires": "hardware_foundations/tutorial"},
	{"zh": "慢下来的地方，就是要看的地方。", "en": "Where it slows down is where to look.", "requires": "chapter_1/bottleneck"},
	{"zh": "留下你自己的答案。", "en": "Leave an answer of your own.", "requires": "creation/G3_keep"},
]
# Component tray: one module per prologue part, filled when that part is earned.
const TRAY_PARTS := [
	["hardware_foundations/tutorial", "NOT"], ["hardware_foundations/half_adder", "HA"],
	["hardware_foundations/full_adder", "FA"], ["hardware_foundations/alu", "ALU"],
	["hardware_foundations/latch", "SR"], ["hardware_foundations/register", "REG"],
	["hardware_foundations/ram", "RAM"], ["hardware_foundations/cpu", "CPU"],
]
# Chapter endings answered by the room. Candidate copy; story team may rewrite.
const CHAPTER_RESPONSES := {
	"hardware_foundations/load_store": {"zh_caption": "旅程板上「构造」一站亮起了暖光。", "en_caption": "The Build station glows warm on the journey board.",
		"zh": "你从一根导线开始，拼出了一台能取数、计算、写回的机器。\n接下来，我们让它真正跑起来，看看时间都去了哪里。",
		"en": "You started with one wire and built a machine that can fetch, compute and write back.\nNext we let it run, and see where the time goes."},
	"chapter_1/bottleneck": {"zh_caption": "后墙的成果区亮起了暖光。", "en_caption": "A warm light reaches the works wall.",
		"zh": "你找到了这次运行的瓶颈。\n先留住证据。换了机器或程序，再看看判断会不会变。",
		"en": "You found the bottleneck in this run.\nKeep the evidence. Change the machine or program, and check whether the diagnosis changes."},
	"chapter_2/capstone": {"zh_caption": "旅程板上「就近」一站亮起。", "en_caption": "The Nearby station lights on the journey board.",
		"zh": "你把判断变成了能运行的方案。\n以后再改时，这次记录就是比较的起点。",
		"en": "You turned a diagnosis into a working plan.\nThis run is a starting point for your next comparison."},
	"chapter_3/synthesis": {"zh_caption": "旅程板上的灯，连成了一段路。", "en_caption": "The journey board lights trace another stage.",
		"zh": "这份方案通过了这些工作负载。\n时间线里，还能找到下一次想改的地方。",
		"en": "This plan passed these workloads.\nThe timeline can help you find what to change next."},
	"chapter_4/mixed": {"zh_caption": "旅程板上「布局」一站亮起。", "en_caption": "The Layout station lights on the journey board.",
		"zh": "两种查询能共用这份布局了。\n旅程里还有别的分支，可以按你的兴趣继续。",
		"en": "Both queries can use this layout now.\nOther branches remain open; follow what interests you."},
	"creation/G3_keep": {"zh_caption": "你保存的作品，可以在作品墙回看。", "en_caption": "Your saved work is available on the works wall.",
		"zh": "这一段，是你选来留下的。\n作品和配方已经保存在本地。想继续做，就从它分出一份新草稿。",
		"en": "This is the passage you chose to keep.\nIts output and recipe are saved locally. Fork a new draft whenever you want to continue."},
}
const PARALLAX := {"back": 7.0, "mid": 13.0, "desk": 20.0, "front": 30.0}

class Painter extends Control:
	var paint: Callable
	func _draw() -> void:
		if paint.is_valid(): paint.call(self)

## The pane of glass that grows out of an object into its page, and folds
## back into it when the page closes. Pure presentation.
class GlassMorph extends Control:
	var frame := Rect2()
	var radius: float = 14.0
	var fill := Color.WHITE
	var edge := Color.WHITE
	var _box := StyleBoxFlat.new()
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		hide()
	func set_frame(rect: Rect2, corner: float) -> void:
		frame = rect; radius = corner; queue_redraw()
	func _draw() -> void:
		if not frame.has_area(): return
		_box.bg_color = fill
		_box.border_color = Color(edge, 0.85)
		_box.set_border_width_all(1)
		_box.set_corner_radius_all(int(radius))
		_box.shadow_color = Color(0.05, 0.08, 0.1, 0.22)
		_box.shadow_size = int(radius * 1.6)
		_box.anti_aliasing = true
		draw_style_box(_box, frame)

const RoomType = preload("res://src/lab/lab_room_3d.gd")
const RoomScore = preload("res://src/lab/audio/room_score.gd")
var room: RoomType
var room_score: RoomScore
var room_input_shield: Control
var terminal_pages: SubViewportContainer
var _page_was_open: bool = false
var terminal_background: ColorRect
var room_hover: Label
var room_hover_frame: HoverFrame
var _hover_id: String = ""
var room_focus: bool = false
var _terminal_was_asleep: bool = true
var room_focus_amount: float = 0.0
var room_pointer_seen: bool = false
var _archive_opener: Control
var english: bool = false
var world: Control
var layers: Dictionary = {}
var terminal: TerminalType
var archive: ArchiveType
var caption: Label
var fade: ColorRect
## Leaving for the terminal world: the screen collapses into one line of light.
var passage: Control
var base_scale: float = 1.0
var base_offset: Vector2 = Vector2.ZERO
var look: Vector2 = Vector2.ZERO
var look_target: Vector2 = Vector2.ZERO
var time: float = 0.0
var zooming: bool = false
var lamp_level: float = 0.0
var lamp_target: float = 0.0
var station_progress: Array[Dictionary] = []
var station_flash: Dictionary = {}
var fragments_open: int = 0
var fragments_unread: int = 0
var shelf_flash: float = 0.0
var hover_terminal: bool = false
var hover_shelf: bool = false
var hover_board: bool = false
var art: Dictionary = {}
var next_key: String = ""
var completed_keys: Array[String] = []
var status_next: String = ""
var status_chapter: String = ""
# Latest saved creation (read-only): the journey's ending is shown in the room.
var works: Array = []
var hover_works: bool = false
const WORK_FRAME := Rect2(1128, 150, 196, 168)
const WORK_COLORS := [Color("7fcbd6"), Color("f0c674"), Color("aab6e6"), Color("7fd8a4")]
var reduced_motion: bool = false
# Carries only the current terminal view through a language reload; never saved.
static var _language_checkpoint: Dictionary = {}
# The object the player left the room through; coming back pulls out of it.
static var _departure: String = ""
# The room object whose page is open. Closing it travels back to that object.
var _page_origin: String = ""
var _pending_caption: Array = []
# Pages wearing their room object's material while open from that object.
var _skinned: Array[Control] = []
var _skin_id: String = ""
var morph: GlassMorph
var _morph_settle: Tween
# While the glass grows, the room stays in view and the page waits behind it.
var _revealing: bool = false
var _quit_from_room: bool = false

func _ready() -> void:
	var localization: Node = get_node_or_null("/root/Localization")
	english = localization != null and str(localization.current_locale()) == "en"
	reduced_motion = bool(ProjectSettings.get_setting("game/reduced_motion", false))
	preload("res://src/ui/yi_opening.gd").dismiss()
	add_to_group("laboratory")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_PASS
	clip_contents = true
	for key: String in LAB_ART:
		if ResourceLoader.exists(LAB_ART[key]): art[key] = load(LAB_ART[key])
	var backdrop := ColorRect.new(); backdrop.name = "LabBackdrop"
	backdrop.color = Palette.LAB_SIDE_DEEP; backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); add_child(backdrop)
	world = Control.new(); world.name = "LabWorld"; world.mouse_filter = Control.MOUSE_FILTER_IGNORE
	world.size = DESIGN; add_child(world)
	_add_layer("back", _paint_back)
	_add_layer("mid", _paint_mid)
	_add_layer("desk", _paint_desk)
	_add_layer("front", _paint_front)
	_build_hotspots()
	_build_immersive_room()
	terminal = TerminalType.new(); terminal.name = "LabTerminal"
	terminal.position = SCREEN_RECT.position; terminal.size = SCREEN_RECT.size
	layers.desk.add_child(terminal)
	terminal.action.connect(_on_terminal_action)
	terminal.gui_input.connect(func(event: InputEvent) -> void:
		if room != null and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and not _room_blocked(): room_focus = true)
	caption = Label.new(); caption.name = "LabCaption"
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_font_size_override("font_size", 18)
	caption.add_theme_color_override("font_color", Palette.LAB_INK)
	caption.add_theme_color_override("font_outline_color", Palette.with_alpha(Palette.LAB_LIGHT, 0.85))
	caption.add_theme_constant_override("outline_size", 6)
	caption.anchor_left = 0.0; caption.anchor_right = 1.0; caption.anchor_top = 1.0; caption.anchor_bottom = 1.0
	caption.offset_top = -86; caption.offset_bottom = -52
	caption.modulate.a = 0.0; caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(caption)
	room_input_shield = Control.new(); room_input_shield.name = "RoomInputShield"
	room_input_shield.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	room_input_shield.mouse_filter = Control.MOUSE_FILTER_STOP
	room_input_shield.hide(); add_child(room_input_shield)
	archive = ArchiveType.new(); archive.name = "LabArchive"; archive.hide()
	add_child(archive)
	archive.closed.connect(_on_archive_closed)
	if room != null:
		terminal_pages = preload("res://src/lab/lab_terminal_pages.gd").new()
		terminal_pages.theme = get_parent().get("theme")
		layers.desk.add_child(terminal_pages)
		terminal_background = ColorRect.new()
		terminal_background.color = Palette.TERM_SCREEN
		terminal_background.mouse_filter = Control.MOUSE_FILTER_STOP
		terminal_background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		layers.desk.add_child(terminal_background)
		layers.desk.move_child(terminal_background, 0)
		terminal.message.font_size = 20
		(terminal.primary.get_node("CardLines/CardTitle") as Label).add_theme_font_size_override("font_size", 26)
		terminal.primary.custom_minimum_size = Vector2(600, 88)
		for button: Control in terminal.secondary.get_children():
			button.add_theme_font_size_override("font_size", 16)
			button.custom_minimum_size.y = 36
		archive.terminal_page = true
		terminal_pages.mount(archive)
		process_mode = Node.PROCESS_MODE_ALWAYS
	morph = GlassMorph.new(); morph.name = "LabGlassMorph"
	morph.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(morph)
	fade = ColorRect.new(); fade.name = "LabFade"; fade.color = Palette.TERM_SCREEN
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); fade.modulate.a = 0.0
	add_child(fade)
	passage = Passage.new(); passage.name = "LabPassage"
	passage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(passage)
	resized.connect(_fit)
	_fit()
	_read_progress()
	if room != null:
		var rows: Array[Dictionary] = LabState.tasks()
		var counts: Dictionary = LabState.progress_counts(rows)
		room.update_progress(station_progress, counts.done, counts.total, works.size(), rows, works, english)
	if _language_checkpoint.is_empty():
		call_deferred("_arrive")
	else:
		var checkpoint: Dictionary = _language_checkpoint
		_language_checkpoint = {}
		var task_key: String = str(checkpoint.response.get("task", {}).get("key", ""))
		for row: Dictionary in LabState.tasks():
			if str(row.key) == task_key: checkpoint.response["task"] = row
		terminal.restore_language(checkpoint)


# Real 3D room; the existing terminal/controller and route ownership stay intact.
# --flat-lab retains the previous presentation for diagnosis, not a second save.
## The pointed-at room object gets four soft corner brackets that settle in
## around it. Objects without a physical nameplate also show a name pill.
class HoverFrame extends Control:
	var target := Rect2()
	var shown := Rect2()
	var strength: float = 0.0
	func _process(delta: float) -> void:
		var reduced: bool = bool(ProjectSettings.get_setting("game/reduced_motion", false))
		var goal: float = 1.0 if target.has_area() else 0.0
		strength = goal if reduced else move_toward(strength, goal, delta * 5.0)
		if target.has_area():
			var grown: Rect2 = target.grow(10.0 + 10.0 * (1.0 - strength))
			shown = grown if reduced or not shown.has_area() else Rect2(shown.position.lerp(grown.position, 1.0 - exp(-14.0 * delta)), shown.size.lerp(grown.size, 1.0 - exp(-14.0 * delta)))
		queue_redraw()
	func _draw() -> void:
		if strength <= 0.01 or not shown.has_area(): return
		var color := Color(Palette.ACCENT, 0.9 * strength)
		var arm: float = clampf(minf(shown.size.x, shown.size.y) * 0.22, 12.0, 34.0)
		var corners: Array = [[shown.position, Vector2(1, 0), Vector2(0, 1)], [Vector2(shown.end.x, shown.position.y), Vector2(-1, 0), Vector2(0, 1)],
			[shown.end, Vector2(-1, 0), Vector2(0, -1)], [Vector2(shown.position.x, shown.end.y), Vector2(1, 0), Vector2(0, -1)]]
		for corner: Array in corners:
			var p: Vector2 = corner[0]
			draw_polyline(PackedVector2Array([p + corner[1] * arm, p, p + corner[2] * arm]), Color(0, 0, 0, 0.18 * strength), 5.0, true)
			draw_polyline(PackedVector2Array([p + corner[1] * arm, p, p + corner[2] * arm]), color, 2.5, true)

func _build_immersive_room() -> void:
	if "--flat-lab" in OS.get_cmdline_user_args(): return
	room = RoomType.new()
	room.name = "ImmersiveRoom"
	room.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(room); move_child(room, 1)
	room_score = RoomScore.new()
	room.add_child(room_score)
	room.activated.connect(_on_room_action)
	room.hover_changed.connect(_on_room_hover)
	for layer: Control in layers.values():
		layer.set("paint", Callable())
	for path: String in ["LayerMid/ArchiveShelf", "LayerMid/JourneyBoard", "LayerBack/WorkFrame"]:
		world.get_node(path).hide()
	room_hover = Label.new(); room_hover.name = "RoomObjectHint"
	room_hover.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	room_hover.offset_top = -40; room_hover.offset_bottom = -12
	room_hover.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	room_hover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	room_hover.add_theme_font_size_override("font_size",16)
	room_hover.add_theme_color_override("font_color",Color("253642"))
	room_hover.add_theme_color_override("font_outline_color",Color("eef1ec"))
	room_hover_frame = HoverFrame.new(); room_hover_frame.name = "RoomObjectFrame"
	room_hover_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	room_hover_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(room_hover_frame)
	room_hover.set_anchors_preset(Control.PRESET_TOP_LEFT)
	room_hover.add_theme_color_override("font_color",Color("eef3f2"))
	room_hover.add_theme_constant_override("outline_size",0)
	var pill := StyleBoxFlat.new(); pill.bg_color = Color(Palette.TERM_SCREEN, 0.86)
	pill.set_corner_radius_all(14); pill.content_margin_left = 14; pill.content_margin_right = 14
	pill.content_margin_top = 4; pill.content_margin_bottom = 5
	pill.border_color = Color(Palette.ACCENT, 0.6); pill.set_border_width_all(1)
	room_hover.add_theme_stylebox_override("normal", pill)
	add_child(room_hover)

func _room_blocked() -> bool:
	if terminal != null and terminal.confirming(): return true
	if terminal_pages != null and terminal_pages.active(): return true
	var window_mode: Node = get_node_or_null("/root/WindowMode")
	if window_mode != null and is_instance_valid(window_mode.get("settings_layer")): return true
	if zooming or (archive != null and archive.visible): return true
	var hub: Node = get_parent()
	for key: String in ["options_overlay", "navigation_overlay", "new_game_overlay", "journey_journal"]:
		var overlay: Variant = hub.get(key)
		if is_instance_valid(overlay) and overlay is Control and overlay.visible: return true
	var handbook: Variant = hub.get("terminology_handbook")
	if is_instance_valid(handbook) and handbook.modal.visible: return true
	var playtest: Node = get_node_or_null("/root/PlaytestData")
	return playtest != null and bool(playtest.get("_feedback_visible"))

func _process_immersive_room(_delta: float) -> void:
	reduced_motion = bool(ProjectSettings.get_setting("game/reduced_motion", false))
	if _terminal_was_asleep and not terminal.asleep() and not terminal.confirming(): room_focus = true
	_terminal_was_asleep = terminal.asleep()
	var page_open: bool = terminal_pages != null and terminal_pages.active()
	if page_open:
		# A page opened from the room (shortcut key, globally opened feedback)
		# returns to the room, just like one opened by clicking an object.
		if not room_focus and _page_origin.is_empty() and not _page_was_open: _page_origin = "room"
		room_focus = true
		if terminal.asleep(): terminal.wake()
	elif _page_was_open:
		if _page_origin.is_empty():
			terminal._focus_primary()
		else:
			var origin: String = _page_origin
			_page_origin = ""
			_clear_skins()
			_travel_out(origin)
	_page_was_open = page_open
	var blocked: bool = _room_blocked()
	var available := not blocked and not room_focus
	room.set_interaction_enabled(available)
	room_score.set_available(available)
	room_input_shield.visible = blocked and not terminal.confirming()
	room_input_shield.mouse_filter = Control.MOUSE_FILTER_IGNORE if page_open else Control.MOUSE_FILTER_STOP
	if not zooming:
		room_focus_amount = 0.0
		room.set_zoom(0.0)
		var pointer: Vector2 = get_local_mouse_position()
		var normalized := ((pointer / size.max(Vector2.ONE)) - Vector2(0.5,0.5))*2.0
		room.set_look(Vector2.ZERO if blocked or room_focus or reduced_motion or not room_pointer_seen or not Rect2(Vector2.ZERO,size).has_point(pointer) else normalized.clamp(Vector2(-1,-1),Vector2.ONE))
		_sync_room_terminal()
	var was_visible: bool = terminal.visible
	# While the glass grows the room stays in view; the destination waits.
	var covered: bool = room_focus and not _revealing
	terminal.visible = covered and not page_open
	terminal_background.visible = covered
	# The room cannot contribute pixels or input while the workspace fills the view.
	room.visible = not covered
	room.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED if covered else SubViewport.UPDATE_ALWAYS
	terminal_pages.align_to(Rect2(Vector2.ZERO, size), page_open and not _revealing)
	if terminal.visible and not was_visible and not blocked and not terminal.asleep() and not terminal.confirming():
		terminal._focus_primary()
	terminal.mouse_filter = Control.MOUSE_FILTER_IGNORE if blocked else Control.MOUSE_FILTER_PASS
	room_hover.visible = not room_focus and not terminal.confirming() and not room_hover.text.is_empty()
	_place_room_hover(blocked)
	# Room captions belong to the room; a page or the terminal covers them.
	caption.visible = not room_focus and not terminal.confirming()
	if not room_focus and not zooming and not _pending_caption.is_empty():
		var held: Array = _pending_caption
		_pending_caption = []
		_show_caption(str(held[0]), float(held[1]))
	if blocked: room_hover.text = ""

func _sync_room_terminal() -> void:
	if terminal == null or room == null: return
	var ui_scale: float = minf(size.x / 1280.0, size.y / 720.0)
	terminal.scale = Vector2.ONE * ui_scale
	terminal.size = Vector2(1040, 500)
	terminal.position = (size - terminal.size * ui_scale) * 0.5

func _place_room_hover(blocked: bool) -> void:
	if room_hover_frame == null: return
	var rect: Rect2 = room.region_screen_rect(_hover_id) if room != null and not _hover_id.is_empty() and not room_focus and not terminal.confirming() and not blocked and not zooming else Rect2()
	room_hover_frame.target = rect.intersection(Rect2(Vector2.ZERO, size)) if rect.has_area() else Rect2()
	room_hover.reset_size()
	if rect.has_area():
		var below := Vector2(rect.get_center().x - room_hover.size.x * 0.5, rect.end.y + 18.0)
		# High objects (works wall) name themselves above, clear of the terminal.
		if rect.get_center().y < size.y * 0.35 or below.y + room_hover.size.y > size.y - 8.0:
			below.y = rect.position.y - room_hover.size.y - 18.0
		room_hover.position = below.clamp(Vector2(8, 8), size - room_hover.size - Vector2(8, 8))
	else:
		room_hover.position = Vector2((size.x - room_hover.size.x) * 0.5, size.y - room_hover.size.y - 14.0)

func _on_room_hover(id: String) -> void:
	if room_hover == null: return
	# The object brightens under the pointer; the hint only names it.
	var labels: Dictionary = {
		"terminal":["终端","Terminal"], "archive":["档案","Archive"], "journey":["旅程地图","Journey map"],
		"works":["作品","Works"], "achievements":["成就","Achievements"], "handbook":["手册","Handbook"],
		"settings":["设置","Settings"], "feedback":["反馈","Feedback"], "globe":["旅程回顾","Journey journal"]}
	room_hover.text = str(labels[id][1 if english else 0]) if id in ["terminal", "globe", "journey"] else ""
	_hover_id = id if labels.has(id) and id != "terminal" else ""

func _on_room_action(id: String) -> void:
	if _room_blocked(): return
	match id:
		"terminal": open_terminal()
		"look": leave_terminal()
		"archive": _open_from_room(id, _present_archive)
		"journey": _enter(journey_requested, null, "journey")
		"works", "globe": _open_from_room(id, func() -> void: works_requested.emit())
		"achievements": _open_from_room(id, func() -> void: achievements_requested.emit())
		"handbook": _open_from_room(id, func() -> void: handbook_requested.emit())
		"settings": _open_from_room(id, func() -> void: settings_requested.emit())
		"feedback": _open_from_room(id, func() -> void: get_node("/root/PlaytestMoments").toggle())

## Walk up to the terminal: the camera pushes into the glass, then the menu.
func open_terminal() -> void:
	if room == null:
		room_focus = true
		if terminal.asleep(): terminal.wake()
		return
	_travel_in("terminal", func() -> bool:
		room_focus = true
		if terminal.asleep(): terminal.wake()
		else: terminal._focus_primary()
		return true)

## Step back from the terminal into the room.
func leave_terminal() -> void:
	terminal.release_focus_inside()
	if room == null:
		room_focus = false
		return
	_travel_out("terminal")

## A room object opens its page after the camera reaches it; closing the page
## travels back out to the same object instead of falling into the terminal.
func _open_from_room(id: String, open: Callable) -> void:
	if room == null:
		open.call()
		return
	_travel_in(id, func() -> bool:
		_page_origin = id
		var before: Array[Control] = _open_pages()
		open.call()
		if not _page_open_now():
			_page_origin = ""
			return false
		# Rows a page builds later are dressed as they enter the tree.
		_dress_pages(id, before)
		return true)

## Visible page roots hosted on the terminal display (the archive included).
func _open_pages() -> Array[Control]:
	var result: Array[Control] = []
	if terminal_pages == null: return result
	for indicator: CanvasItem in terminal_pages.indicators:
		if is_instance_valid(indicator) and indicator is Control and indicator.visible:
			result.append(indicator as Control)
	return result

func _dress_pages(id: String, before: Array[Control]) -> void:
	if not PageSkin.has(id): return
	_skin_id = id
	for page: Control in _open_pages():
		if page in before: continue
		PageSkin.apply(page, id)
		_skinned.append(page)
	if not get_tree().node_added.is_connected(_on_node_added):
		get_tree().node_added.connect(_on_node_added)

func _on_node_added(node: Node) -> void:
	if not node is Control or node.has_meta(PageSkin.GENERATED_RULE): return
	for page: Control in _skinned:
		if is_instance_valid(page) and page.is_ancestor_of(node) and (node as Control).get_window() == page.get_window():
			# A child Window retains its complete theme and independent background.
			# After setup, remap only content. Decorating every new Control also
			# decorates each generated rule, recursively starving the idle queue.
			var skin_id: String = _skin_id
			(func() -> void:
				if is_instance_valid(node) and is_instance_valid(page) and page in _skinned and skin_id == _skin_id and page.is_ancestor_of(node) and (node as Control).get_window() == page.get_window():
					PageSkin.remap_subtree(node as Control, skin_id)
			).call_deferred()
			return

func _clear_skins() -> void:
	if get_tree().node_added.is_connected(_on_node_added):
		get_tree().node_added.disconnect(_on_node_added)
	for page: Control in _skinned:
		if is_instance_valid(page): PageSkin.revert(page)
	_skinned.clear()

func _page_open_now() -> bool:
	return (terminal_pages != null and terminal_pages.active()) or archive.visible

## True while a page opened from a room object is showing.
func returns_to_room() -> bool:
	return not _page_origin.is_empty()

const TRAVEL_IN := 0.85
const GROW_DELAY := 0.28
const GROW := 0.46
const TRAVEL_OUT := 0.9
const FOLD := 0.6

## The camera steps toward the object; partway there a pane of the object's
## glass grows out of it to fill the view, and the page settles in behind it.
## `arrive` opens the destination and returns whether anything opened.
func _travel_in(id: String, arrive: Callable) -> void:
	if zooming: return
	if bool(ProjectSettings.get_setting("game/reduced_motion", false)):
		arrive.call()
		_process_immersive_room(0.0)
		return
	zooming = true
	room.set_look(Vector2.ZERO)
	room.focus_on(id)
	room_hover.text = ""
	var camera := create_tween()
	camera.tween_method(_apply_zoom, 0.0, 1.0, TRAVEL_IN).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_IN_OUT)
	await get_tree().create_timer(GROW_DELAY).timeout
	_revealing = true
	if not bool(arrive.call()):
		# Nothing to show: step back to where the player stood.
		_revealing = false
		camera.kill()
		zooming = false
		_travel_out_from(id, room.get("_zoom"))
		return
	_process_immersive_room(0.0)
	_morph_colors(id)
	morph.modulate.a = 1.0
	morph.show()
	var grow := create_tween()
	grow.tween_method(func(t: float) -> void: _morph_between(_object_rect(id), Rect2(Vector2.ZERO, size), t),
		0.0, 1.0, GROW).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	await grow.finished
	# Behind the full pane the rest of the camera move is invisible.
	camera.kill()
	# The page appears under the opaque pane of its own ground colour, then
	# the pane dissolves: only the content seems to fade in.
	_revealing = false
	terminal_pages.modulate.a = 1.0
	# The destination is usable now; the dissolve below is only cosmetic.
	zooming = false
	_process_immersive_room(0.0)
	_morph_settle = create_tween()
	_morph_settle.tween_property(morph, "modulate:a", 0.0, 0.22)
	_morph_settle.tween_callback(morph.hide)

## Closing folds the page's glass back into the object while the camera
## steps back to the observation point.
func _travel_out(id: String) -> void:
	_travel_out_from(id, 0.0 if id == "room" else 1.0)

func _travel_out_from(id: String, start_zoom: float) -> void:
	room_focus = false
	terminal.release_focus_inside()
	if room == null or bool(ProjectSettings.get_setting("game/reduced_motion", false)):
		fade.modulate.a = 0.0
		morph.hide()
		_process_immersive_room(0.0)
		return
	if _morph_settle != null and _morph_settle.is_valid(): _morph_settle.kill()
	zooming = true
	room.set_look(Vector2.ZERO)
	room.focus_on(id)
	_apply_zoom(start_zoom)
	_process_immersive_room(0.0)
	var full := Rect2(Vector2.ZERO, size)
	var covered: bool = start_zoom > 0.5 or id == "room"
	if covered:
		_morph_colors(id)
		morph.modulate.a = 1.0
		morph.set_frame(full, 0.0)
		morph.show()
	var tween := create_tween().set_parallel(true)
	if start_zoom > 0.0:
		tween.tween_method(_apply_zoom, start_zoom, 0.0, TRAVEL_OUT).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	if covered:
		var target: Callable = func() -> Rect2: return full.grow(-minf(size.x, size.y) * 0.08) if id == "room" else _object_rect(id)
		tween.tween_method(func(t: float) -> void: _morph_between(full, target.call(), t),
			0.0, 1.0, FOLD).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_IN_OUT)
		tween.tween_property(morph, "modulate:a", 0.0, FOLD * 0.45).set_delay(FOLD * 0.55)
	await tween.finished
	morph.hide()
	zooming = false
	room.focus_on("terminal")

func _morph_colors(id: String) -> void:
	morph.fill = PageSkin.ground(id) if PageSkin.has(id) else Palette.TERM_SCREEN
	morph.edge = PageSkin.accent(id) if PageSkin.has(id) else Palette.ACCENT

## The object's place on screen right now; a small pane at the centre when
## it is out of view.
func _object_rect(id: String) -> Rect2:
	var rect: Rect2 = room.region_screen_rect(id) if room != null else Rect2()
	if not rect.has_area():
		rect = Rect2(size * 0.5 - size * 0.06, size * 0.12)
	return rect.intersection(Rect2(Vector2.ZERO, size).grow(size.x)).abs()

func _morph_between(from: Rect2, to: Rect2, t: float) -> void:
	var rect := Rect2(from.position.lerp(to.position, t), from.size.lerp(to.size, t))
	# Corners open out as the pane becomes the screen.
	var near_full: float = clampf(rect.size.x / maxf(1.0, size.x), 0.0, 1.0)
	morph.set_frame(rect, lerpf(14.0, 0.0, smoothstep(0.85, 1.0, near_full)))

func _add_layer(key: String, painter: Callable) -> void:
	var layer := Painter.new(); layer.name = "Layer" + key.capitalize()
	layer.paint = painter; layer.size = DESIGN; layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	world.add_child(layer); layers[key] = layer

func _build_hotspots() -> void:
	# Invisible buttons over the drawn shelf and board keep them keyboard/mouse reachable.
	var shelf := Button.new(); shelf.name = "ArchiveShelf"; shelf.flat = true
	shelf.position = Vector2(60, 250); shelf.size = Vector2(150, 330)
	shelf.tooltip_text = "档案架" if not english else "Archive shelf"
	shelf.focus_mode = Control.FOCUS_NONE
	shelf.add_theme_stylebox_override("normal", StyleBoxEmpty.new()); shelf.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	shelf.add_theme_stylebox_override("pressed", StyleBoxEmpty.new()); shelf.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	shelf.pressed.connect(open_archive)
	shelf.mouse_entered.connect(func() -> void: hover_shelf = true)
	shelf.mouse_exited.connect(func() -> void: hover_shelf = false)
	layers.mid.add_child(shelf)
	var frame := Button.new(); frame.name = "WorkFrame"; frame.flat = true
	frame.position = WORK_FRAME.position; frame.size = WORK_FRAME.size
	frame.tooltip_text = "作品墙 · 你在创造章节留下的作品" if not english else "Work wall · what you kept in Creation"
	frame.focus_mode = Control.FOCUS_NONE
	for state: String in ["normal", "hover", "pressed", "focus"]: frame.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	frame.pressed.connect(func() -> void: _enter(start_requested, "creation/G3_keep"))
	frame.mouse_entered.connect(func() -> void: hover_works = true)
	frame.mouse_exited.connect(func() -> void: hover_works = false)
	layers.back.add_child(frame)
	var board := Button.new(); board.name = "JourneyBoard"; board.flat = true
	board.position = Vector2(1385, 230); board.size = Vector2(160, 330)
	board.tooltip_text = "旅程板 · 打开任务树" if not english else "Journey board · open the task tree"
	board.focus_mode = Control.FOCUS_NONE
	for state: String in ["normal", "hover", "pressed", "focus"]: board.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	board.pressed.connect(func() -> void: _enter(journey_requested, null, "journey"))
	board.mouse_entered.connect(func() -> void: hover_board = true)
	board.mouse_exited.connect(func() -> void: hover_board = false)
	layers.mid.add_child(board)

func _fit() -> void:
	if world == null: return
	if room != null:
		world.scale = Vector2.ONE; world.position = Vector2.ZERO; world.size = size
		for layer: Control in layers.values(): layer.size = size
		base_scale = 1.0; base_offset = Vector2.ZERO
		return
	base_scale = maxf(size.x / DESIGN.x, size.y / DESIGN.y)
	base_offset = (size - DESIGN * base_scale) * 0.5
	if not zooming:
		world.scale = Vector2.ONE * base_scale
		world.position = base_offset

func _process(delta: float) -> void:
	time += delta
	if room != null:
		_process_immersive_room(delta)
		return
	if not zooming and size.x > 0.0:
		var mouse: Vector2 = get_local_mouse_position()
		var inside: bool = Rect2(Vector2.ZERO, size).has_point(mouse)
		look_target = ((mouse / size) - Vector2(0.5, 0.5)) * 2.0 if inside else Vector2.ZERO
		look_target = look_target.clamp(Vector2(-1, -1), Vector2(1, 1))
	var follow: float = 0.0 if reduced_motion else clampf(delta * 3.0, 0.0, 1.0)
	look = look.lerp(Vector2.ZERO if reduced_motion else look_target, follow)
	for key: String in PARALLAX:
		layers[key].position = -look * float(PARALLAX[key])
	var screen_world: Rect2 = Rect2(SCREEN_RECT.position + layers.desk.position, SCREEN_RECT.size)
	var mouse_world: Vector2 = (get_local_mouse_position() - world.position) / world.scale.x
	hover_terminal = screen_world.grow(16).has_point(mouse_world) and not archive.visible
	lamp_level = move_toward(lamp_level, lamp_target, delta * 0.7)
	shelf_flash = maxf(0.0, shelf_flash - delta * 0.25)
	for key: Variant in station_flash.keys():
		station_flash[key] = maxf(0.0, float(station_flash[key]) - delta * 0.3)
	for layer: Control in layers.values(): layer.queue_redraw()

func _input(event: InputEvent) -> void:
	# A default OS pointer position is not an intentional look gesture.
	# Keep arrival neutral until actual motion occurs in this room.
	if room != null and event is InputEventMouseMotion and not _room_blocked():
		room_pointer_seen = true

func _unhandled_key_input(event: InputEvent) -> void:
	if room != null and room.confirmation_active():
		var confirmation_key := event as InputEventKey
		if confirmation_key != null and confirmation_key.keycode == KEY_ESCAPE:
			if confirmation_key.pressed and not confirmation_key.echo: escape()
			get_viewport().set_input_as_handled()
			return
		room.standby_viewport.push_input(event, true)
		get_viewport().set_input_as_handled()
		return
	if zooming or archive.visible or (room != null and _room_blocked()): return
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		if (terminal.asleep() or (room != null and not room_focus)) and not terminal.confirming():
			get_viewport().set_input_as_handled()
			open_terminal()

func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button != null and button.pressed and button.button_index == MOUSE_BUTTON_LEFT and hover_terminal and terminal.asleep():
		accept_event()
		open_terminal()

# --- progress and environmental response ----------------------------------

func _read_progress() -> void:
	var rows: Array[Dictionary] = LabState.tasks()
	var completed: Array[String] = LabState.completed_keys(rows)
	var counts: Dictionary = LabState.progress_counts(rows)
	station_progress = LabState.station_progress(rows)
	var answered: Array[String] = LabState.seen()
	var first_visit_ever: bool = answered.is_empty() and completed.is_empty()
	var fresh: Array[String] = []
	for key: String in completed:
		if not key in answered: fresh.append(key)
	lamp_target = 1.0 if "hardware_foundations/tutorial" in completed else 0.0
	# The first lamp only warms up in front of the player the first time.
	lamp_level = lamp_target if not "hardware_foundations/tutorial" in fresh else 0.0
	_refresh_archive_counts()
	works = _read_works()
	var new_fragments: Array[Dictionary] = Fragments.newly_unlocked(answered, completed)
	var response: Dictionary = {}
	if not fresh.is_empty():
		var latest: Dictionary = {}
		for row: Dictionary in rows:
			if str(row.key) in fresh: latest = row
		for index: int in station_progress.size():
			for row: Dictionary in rows:
				if str(row.key) in fresh and int(row.region) in LabState.STATIONS[index].regions:
					station_flash[index] = 1.0
		if not new_fragments.is_empty(): shelf_flash = 1.0
		response = {"task": latest, "fresh": fresh.size(), "fragments": new_fragments.size(),
			"first_light": "hardware_foundations/tutorial" in fresh}
		for key: String in CHAPTER_RESPONSES:
			if key in fresh:
				response["chapter"] = CHAPTER_RESPONSES[key]
				response["first_light"] = false
				# A later chapter response must not inherit an earlier conversation.
				response.erase("dialogue")
				var beats: Array = Dialogues.for_key(key)
				if not beats.is_empty(): response["dialogue"] = beats
	next_key = "hardware_foundations/tutorial" if completed.is_empty() else _next_task(rows, fresh)
	completed_keys = completed
	var numbering: Dictionary = Naming.numbers(rows)
	var next_title: String = ""
	status_next = ""; status_chapter = ""
	for row: Dictionary in rows:
		if str(row.key) == next_key:
			next_title = str(row.title)
			status_next = Naming.task_label(row, numbering)
			status_chapter = Naming.chapter_ordinal(int(row.region))
	terminal.configure({
		"next_key": next_key,
		"next_title": next_title,
		"english": english,
		"new_player": completed.is_empty(),
		"first_visit": first_visit_ever,
		"returning": LabState.visits() > 0,
		"response": response,
		"completed": counts.done,
		"total": counts.total,
		"temporary": counts.temporary,
		"fragments": fragments_open,
		"fragments_unread": fragments_unread,
	})
	if room != null:
		var just_done: String = ""
		if not response.is_empty() and not bool(response.get("first_light", false)):
			just_done = Naming.plain_title(str(response.get("task", {}).get("title", "")))
		room.set_standby({"english": english, "new_player": completed.is_empty(), "next_label": status_next,
			"next_chapter": status_chapter, "completed": counts.done, "total": counts.total, "just_done": just_done})
	LabState.mark_seen(completed)

func _refresh_archive_counts() -> void:
	var completed: Array[String] = LabState.completed_keys(LabState.tasks())
	var unlocked: Array[Dictionary] = Fragments.unlocked(completed)
	var read: Array[String] = LabState.read_fragments()
	fragments_open = unlocked.size()
	fragments_unread = 0
	for fragment: Dictionary in unlocked:
		if not str(fragment.id) in read: fragments_unread += 1
	if terminal != null: terminal.set_fragment_count(fragments_open, fragments_unread)

func _arrive() -> void:
	var returning: bool = LabState.note_visit() > 1
	var response: Dictionary = terminal.response
	var departure: String = "globe" if bool(response.get("first_light", false)) else (_departure if not _departure.is_empty() else "terminal")
	_departure = ""
	if returning and room != null and departure == "terminal":
		# Leaving through the terminal comes back through it: the screen opens
		# from its line of light and Yi answers. The room's own response waits
		# until the player steps back from the desk.
		room_focus = true
		terminal.wake(true)
		_process_immersive_room(0.0)
		fade.modulate.a = 1.0
		Passage.play_arrival(self, true)
		create_tween().tween_property(fade, "modulate:a", 0.0, 0.0 if reduced_motion else 0.3)
	elif returning:
		# Leaving through a room object (the journey board) pulls back out of it.
		zooming = true
		if room != null: room.focus_on(departure)
		_apply_zoom(1.0); fade.modulate.a = 1.0
		var tween := create_tween().set_parallel(true)
		tween.tween_property(fade, "modulate:a", 0.0, 0.0 if reduced_motion else 0.35)
		tween.tween_method(_apply_zoom, 1.0, 0.0, 0.0 if reduced_motion else 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		await tween.finished
		zooming = false
		if room != null:
			room.focus_on("terminal")
			room_focus = false
		else:
			terminal.wake(true)
	else:
		modulate.a = 1.0 if reduced_motion else 0.0
		if not reduced_motion: create_tween().tween_property(self, "modulate:a", 1.0, 0.6)
	if response.is_empty():
		return
	await get_tree().create_timer(0.4).timeout
	if bool(response.get("first_light", false)):
		_show_caption("地球仪亮起来了，档案架上多了一页记录。" if not english else "The globe is lit. A new page waits on the archive shelf.", 4.5)
	elif response.has("chapter"):
		_show_caption(str(response.chapter.en_caption if english else response.chapter.zh_caption), 5.0)
	elif int(response.get("fragments", 0)) > 0:
		_show_caption("档案架上多了一页记录。" if not english else "A new page has arrived on the archive shelf.", 4.5)
	else:
		_show_caption("旅程板上又亮起了一格。" if not english else "Another cell lights up on the journey board.", 4.0)

func _show_caption(text: String, seconds: float) -> void:
	# A room caption is about the room: hold it until the room is in view.
	if room != null and (room_focus or zooming):
		_pending_caption = [text, seconds]
		return
	caption.text = text
	var tween := create_tween()
	tween.tween_property(caption, "modulate:a", 1.0, 0.0 if bool(ProjectSettings.get_setting("game/reduced_motion", false)) else 0.5)
	tween.tween_interval(seconds)
	tween.tween_property(caption, "modulate:a", 0.0, 0.0 if bool(ProjectSettings.get_setting("game/reduced_motion", false)) else 0.8)

# --- terminal actions and the zoom transition ----------------------------

func _on_terminal_action(id: String) -> void:
	if zooming or (room != null and _room_blocked() and id != "quit_confirmed"): return
	match id:
		"start": _enter(start_requested, next_key)
		"mode_game", "mode_test":
			if not terminal.in_dialogue(): get_node("/root/GameMode").set_mode(&"test" if id == "mode_test" else &"game")
		"journey": _enter(journey_requested)
		"scheduling":
			if get_node("/root/GameMode").edition_locked():
				get_tree().call_deferred("change_scene_to_file", "res://experiments/layout_strategy/lab.tscn")
		"archive": open_archive()
		"settings": settings_requested.emit()
		"handbook": handbook_requested.emit()
		"new_game": new_game_requested.emit()
		"works": works_requested.emit()
		"achievements": achievements_requested.emit()
		"feedback": get_node("/root/PlaytestMoments").toggle()
		"look": leave_terminal()
		"quit": ask_quit()
		"quit_cancelled":
			if room != null and room.confirmation_active():
				room.dismiss_confirmation()
				room_focus = not _quit_from_room
				_process_immersive_room(0.0)
				if _quit_from_room: terminal.release_focus_inside()
		"quit_confirmed": quit_requested.emit()
		"language":
			get_node("/root/Localization").set_locale("en" if not english else "zh_CN")
			reload_localized_scene()

func reload_localized_scene() -> Error:
	_language_checkpoint = terminal.language_checkpoint()
	var error: Error = get_tree().reload_current_scene()
	if error != OK: _language_checkpoint = {}
	return error

## Pages close first, then Esc leaves the terminal; room Esc asks about quitting.
func escape() -> void:
	if zooming or archive.visible: return
	if terminal.confirming():
		terminal.cancel_quit()
	elif room != null and room_focus:
		leave_terminal()
	else:
		ask_quit()

func ask_quit() -> void:
	if zooming or terminal.confirming(): return
	_quit_from_room = not room_focus or returns_to_room()
	# Closing Settings must not start a competing return-to-object transition.
	_page_origin = ""
	_page_was_open = false
	_clear_skins()
	terminal.release_focus_inside()
	terminal.ask_quit()
	if room != null:
		room_focus = false
		room.show_confirmation(terminal.quit_view)
		_process_immersive_room(0.0)

## Developer route only (`--dev-call=laboratory:preview_chapter_dialogue`):
## shows the chapter 2 ending conversation for screenshots. No progress changes.
func preview_chapter_dialogue() -> void:
	if terminal.asleep(): terminal.wake(true)
	terminal.play_dialogue(Dialogues.for_key("chapter_2/capstone"))

func open_archive() -> void:
	if zooming or archive.visible: return
	_present_archive()

func _present_archive() -> void:
	if archive.visible: return
	_archive_opener = get_viewport().gui_get_focus_owner()
	archive.present(english)

func _on_archive_closed() -> void:
	_refresh_archive_counts()
	if room != null: _process_immersive_room(0.0)
	if is_instance_valid(_archive_opener) and _archive_opener.is_visible_in_tree():
		_archive_opener.call_deferred("grab_focus")
	else:
		terminal._focus_primary()
	_archive_opener = null

func _enter(signal_to_emit: Signal, argument: Variant = null, from: String = "terminal") -> void:
	if zooming: return
	zooming = true
	if room != null:
		room.set_look(Vector2.ZERO)
		room.focus_on(from)
		room_hover.text = ""
	caption.modulate.a = 0.0
	terminal.release_focus_inside()
	var tween := create_tween().set_parallel(true)
	var duration: float = 0.05 if reduced_motion else 0.8
	# The menu dims first, so the camera moves into a clean lit screen.
	tween.tween_property(terminal, "modulate:a", 0.0, duration * 0.3)
	tween.tween_method(_apply_zoom, 0.0, 1.0, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(passage, "progress", 1.0, duration * 0.42).set_delay(duration * 0.58)
	await tween.finished
	var tree: SceneTree = get_tree()
	_departure = from
	if not reduced_motion: Passage.mark_departure()
	if argument == null: signal_to_emit.emit()
	else: signal_to_emit.emit(argument)
	# If navigation did not leave this scene (e.g. nothing to open), come back out.
	await tree.create_timer(0.6).timeout
	if is_instance_valid(self) and is_inside_tree():
		Passage.pending_arrival_msec = -1
		_departure = ""
		if bool(ProjectSettings.get_setting("game/reduced_motion", false)):
			passage.progress = 0.0
			terminal.modulate.a = 1.0
			_apply_zoom(0.0)
		else:
			var back := create_tween().set_parallel(true)
			back.tween_property(passage, "progress", 0.0, 0.3)
			back.tween_property(terminal, "modulate:a", 1.0, 0.4)
			back.tween_method(_apply_zoom, 1.0, 0.0, 0.5)
			await back.finished
		zooming = false
		if room != null: _process_immersive_room(0.0)
		if terminal.visible and not terminal.asleep() and not _room_blocked() and not terminal.confirming(): terminal._focus_primary()

func _apply_zoom(amount: float) -> void:
	if room != null:
		room.set_zoom(lerpf(room_focus_amount * 0.45, 1.0, amount))
		_sync_room_terminal()
		return
	var screen := Rect2(SCREEN_RECT.position + layers.desk.position, SCREEN_RECT.size)
	var full_scale: float = maxf(size.x / screen.size.x, size.y / screen.size.y) * 1.04
	var eased: float = clampf(amount, 0.0, 1.0)
	# Interpolate scale geometrically so the push-in feels like one camera move.
	var scale_now: float = base_scale * pow(full_scale / base_scale, eased)
	world.scale = Vector2.ONE * scale_now
	var center_base: Vector2 = base_offset + screen.get_center() * base_scale
	var center_now: Vector2 = center_base.lerp(size * 0.5, eased)
	world.position = center_now - screen.get_center() * scale_now

# --- drawing --------------------------------------------------------------

func _quad(canvas: CanvasItem, points: Array, colors: Array) -> void:
	var packed := PackedVector2Array(points)
	var tints := PackedColorArray(colors if colors.size() == points.size() else [colors[0], colors[0], colors[0], colors[0]])
	canvas.draw_polygon(packed, tints)

static func _left_wall(u: float, v: float) -> Vector2:
	var x: float = lerpf(0.0, 250.0, u)
	return Vector2(x, lerpf(lerpf(0.0, 90.0, u), lerpf(900.0, 560.0, u), v))

static func _right_wall(u: float, v: float) -> Vector2:
	var x: float = lerpf(1350.0, 1600.0, u)
	return Vector2(x, lerpf(lerpf(90.0, 0.0, u), lerpf(560.0, 900.0, u), v))

func _paint_back(canvas: Control) -> void:
	if art.has("back"):
		canvas.draw_texture_rect(art.back, Rect2(Vector2.ZERO, DESIGN), false); return
	# Ceiling with one long soft light panel.
	_quad(canvas, [Vector2(-60, -40), Vector2(1660, -40), Vector2(1350, 90), Vector2(250, 90)],
		[Palette.LAB_CEILING, Palette.LAB_CEILING, Palette.LAB_WALL_TOP, Palette.LAB_WALL_TOP])
	_quad(canvas, [Vector2(560, 22), Vector2(1040, 22), Vector2(1010, 58), Vector2(590, 58)],
		[Palette.LAB_LIGHT, Palette.LAB_LIGHT, Palette.LAB_LIGHT, Palette.LAB_LIGHT])
	for ring: int in 4:
		canvas.draw_rect(Rect2(590 - ring * 26, 58 + ring * 4, 420 + ring * 52, 10), Palette.with_alpha(Palette.LAB_LIGHT, 0.10 - ring * 0.02))
	# Back wall.
	_quad(canvas, [Vector2(250, 90), Vector2(1350, 90), Vector2(1350, 560), Vector2(250, 560)],
		[Palette.LAB_WALL_TOP, Palette.LAB_WALL_TOP, Palette.LAB_WALL, Palette.LAB_WALL])
	# Soft light pooled on the wall behind the terminal.
	for ring: int in 7:
		var radius: float = 120.0 + ring * 46.0
		canvas.draw_circle(Vector2(800, 330), radius, Palette.with_alpha(Palette.LAB_LIGHT, 0.045 - ring * 0.005))
	# Panel seams give the wall a built, maintained surface.
	for x: float in [430.0, 1170.0]:
		canvas.draw_line(Vector2(x, 92), Vector2(x, 558), Palette.with_alpha(Palette.LAB_LINE, 0.35), 1.0)
	canvas.draw_line(Vector2(250, 468), Vector2(1350, 468), Palette.with_alpha(Palette.LAB_LINE, 0.28), 1.0)
	# A wide frosted window onto a quiet city.
	var window := Rect2(520, 128, 560, 196)
	_quad(canvas, [window.position, Vector2(window.end.x, window.position.y), window.end, Vector2(window.position.x, window.end.y)],
		[Palette.LAB_SKY_TOP, Palette.LAB_SKY_TOP, Palette.LAB_SKY_LOW, Palette.LAB_SKY_LOW])
	var towers := [[548, 70, 18], [590, 120, 26], [640, 92, 20], [700, 150, 34], [770, 110, 22], [820, 170, 40], [890, 128, 24], [945, 96, 30], [1010, 140, 22], [1050, 84, 18]]
	for tower_index: int in towers.size():
		var tower: Array = towers[tower_index]
		var h: float = float(tower[1]); var w: float = float(tower[2])
		canvas.draw_rect(Rect2(float(tower[0]), window.end.y - h, w, h), Color(0.78, 0.86, 0.9, 0.55))
		canvas.draw_circle(Vector2(float(tower[0]) + w * 0.5, window.end.y - h), w * 0.5, Color(0.78, 0.86, 0.9, 0.55))
		# The city answers the journey: each region with progress lights one tower.
		# The tallest central towers answer the earliest regions so first progress is easy to see.
		var station: int = [10, 3, 7, 1, 5, 0, 6, 2, 4, 8][tower_index]
		if station < station_progress.size() and int(station_progress[station].done) > 0:
			var fraction: float = float(station_progress[station].done) / float(maxi(1, int(station_progress[station].total)))
			var lit: int = clampi(int(ceil(fraction * 5.0)), 1, 5)
			var glow: Color = Palette.SIGNAL_ON if fraction >= 1.0 else Palette.LAB_LIGHT
			var flash: float = float(station_flash.get(station, 0.0))
			# Start at the tower top so the lights stay visible above the monitor.
			for row: int in lit:
				var y: float = window.end.y - h + 8.0 + row * 13.0
				if y > MONITOR_RECT.position.y - 10.0: break
				canvas.draw_rect(Rect2(float(tower[0]) + w * 0.28, y, w * 0.44, 5), Palette.with_alpha(glow, 0.8 + 0.2 * flash))
				canvas.draw_rect(Rect2(float(tower[0]) + w * 0.1, y - 3, w * 0.8, 11), Palette.with_alpha(glow, 0.12))
	canvas.draw_rect(Rect2(window.position.x, window.end.y - 26, window.size.x, 26), Color(0.84, 0.9, 0.92, 0.6))
	for i: int in range(1, 4):
		var mx: float = window.position.x + window.size.x * i / 4.0
		canvas.draw_line(Vector2(mx, window.position.y), Vector2(mx, window.end.y), Palette.LAB_TRIM, 3.0)
	canvas.draw_rect(window, Palette.LAB_TRIM, false, 5.0)
	canvas.draw_rect(Rect2(window.position.x - 10, window.end.y, window.size.x + 20, 8), Palette.DESK_EDGE)
	# Title plaque, part of the room rather than a menu header.
	var font: Font = get_theme_default_font()
	canvas.draw_string(font, Vector2(282, 168), "冯·诺依曼瓶颈" if not english else "Von Neumann Bottleneck", HORIZONTAL_ALIGNMENT_LEFT, 230, 26 if not english else 20, Palette.LAB_INK)
	canvas.draw_string(font, Vector2(283, 196), "A Thought Within the World", HORIZONTAL_ALIGNMENT_LEFT, 230, 13, Palette.LAB_INK_SOFT)
	canvas.draw_line(Vector2(283, 208), Vector2(470, 208), Palette.with_alpha(Palette.LAB_LINE, 0.6), 1.0)
	_paint_record_board(canvas, font)
	_paint_work_frame(canvas, font)
	# Floor far band.
	_quad(canvas, [Vector2(250, 560), Vector2(1350, 560), Vector2(1660, 940), Vector2(-60, 940)],
		[Palette.LAB_FLOOR_FAR, Palette.LAB_FLOOR_FAR, Palette.LAB_FLOOR_NEAR, Palette.LAB_FLOOR_NEAR])
	for i: int in range(1, 7):
		var t: float = float(i) / 7.0
		var y: float = lerpf(560.0, 940.0, t * t)
		canvas.draw_line(Vector2(lerpf(250.0, -60.0, t * t), y), Vector2(lerpf(1350.0, 1660.0, t * t), y), Palette.with_alpha(Palette.LAB_LINE, 0.18), 1.0)
	# Diagonal daylight from the window.
	for beam: int in 3:
		var x0: float = 560.0 + beam * 170.0
		canvas.draw_colored_polygon(PackedVector2Array([Vector2(x0, 324), Vector2(x0 + 90, 324), Vector2(x0 + 230, 560), Vector2(x0 + 120, 560)]), Palette.with_alpha(Palette.LAB_LIGHT, 0.10))
	# Window light falling on the floor.
	_quad(canvas, [Vector2(560, 562), Vector2(1040, 562), Vector2(1180, 700), Vector2(430, 700)],
		[Palette.with_alpha(Palette.LAB_LIGHT, 0.35), Palette.with_alpha(Palette.LAB_LIGHT, 0.35), Palette.with_alpha(Palette.LAB_LIGHT, 0.0), Palette.with_alpha(Palette.LAB_LIGHT, 0.0)])

func _paint_mid(canvas: Control) -> void:
	if art.has("mid"):
		canvas.draw_texture_rect(art.mid, Rect2(Vector2.ZERO, DESIGN), false)
	else:
		_quad(canvas, [Vector2(-60, -60), Vector2(250, 90), Vector2(250, 560), Vector2(-60, 960)],
			[Palette.LAB_SIDE_DEEP, Palette.LAB_SIDE, Palette.LAB_SIDE, Palette.LAB_SIDE_DEEP])
		_quad(canvas, [Vector2(1350, 90), Vector2(1660, -60), Vector2(1660, 960), Vector2(1350, 560)],
			[Palette.LAB_SIDE, Palette.LAB_SIDE_DEEP, Palette.LAB_SIDE_DEEP, Palette.LAB_SIDE])
		canvas.draw_line(Vector2(250, 90), Vector2(250, 560), Palette.with_alpha(Palette.LAB_LINE, 0.5), 1.5)
		canvas.draw_line(Vector2(1350, 90), Vector2(1350, 560), Palette.with_alpha(Palette.LAB_LINE, 0.5), 1.5)
	_paint_shelf(canvas)
	_paint_board(canvas)
	_paint_rack(canvas)

func _paint_shelf(canvas: Control) -> void:
	# Archive shelf on the left wall: one cell per fragment, lit when opened.
	var u0: float = 0.28; var u1: float = 0.82; var v0: float = 0.26; var v1: float = 0.66
	var frame_color: Color = Palette.LAB_TRIM if not hover_shelf else Palette.ACCENT_DEEP
	_quad(canvas, [_left_wall(u0, v0), _left_wall(u1, v0), _left_wall(u1, v1), _left_wall(u0, v1)],
		[Palette.LAB_SIDE_DEEP, Palette.LAB_TRIM, Palette.LAB_TRIM, Palette.LAB_SIDE_DEEP])
	var outline := PackedVector2Array([_left_wall(u0, v0), _left_wall(u1, v0), _left_wall(u1, v1), _left_wall(u0, v1), _left_wall(u0, v0)])
	canvas.draw_polyline(outline, frame_color, 2.0 if not hover_shelf else 3.0)
	var count: int = Fragments.FRAGMENTS.size()
	var rows: int = int(ceil(count / 2.0))
	for index: int in count:
		var column: int = index % 2; var row: int = index / 2
		var cu0: float = lerpf(u0, u1, 0.08 + column * 0.46); var cu1: float = cu0 + (u1 - u0) * 0.38
		var cv0: float = lerpf(v0, v1, 0.06 + row * 0.88 / rows); var cv1: float = cv0 + (v1 - v0) * 0.88 / rows * 0.72
		var lit: bool = index < fragments_open
		var color: Color = Palette.with_alpha(Palette.LAB_LINE, 0.55)
		if lit:
			var unread_pulse: float = 0.0
			if index >= fragments_open - fragments_unread: unread_pulse = 0.25 + 0.25 * sin(time * 2.4)
			color = Palette.with_alpha(Palette.ACCENT_DEEP, 0.55 + unread_pulse + shelf_flash * 0.3)
		_quad(canvas, [_left_wall(cu0, cv0), _left_wall(cu1, cv0), _left_wall(cu1, cv1), _left_wall(cu0, cv1)], [color])
		var handle: Vector2 = (_left_wall(cu0, (cv0 + cv1) * 0.5) + _left_wall(cu1, (cv0 + cv1) * 0.5)) * 0.5
		canvas.draw_line(handle + Vector2(-5, 0), handle + Vector2(5, 0), Palette.LAB_LIGHT if lit else Palette.LAB_TRIM, 2.0)
	var label_at: Vector2 = _left_wall(u0, v0) + Vector2(2, -12)
	var font: Font = get_theme_default_font()
	var text: String = ("档案架 · %d 页" if not english else "Archive · %d") % fragments_open
	if fragments_unread > 0: text += ("  · %d 新" if not english else "  · %d new") % fragments_unread
	canvas.draw_string(font, label_at, text, HORIZONTAL_ALIGNMENT_LEFT, 180, 15, Palette.LAB_INK if hover_shelf else Palette.LAB_INK_SOFT)

func _paint_board(canvas: Control) -> void:
	# Journey board on the right wall: eleven stations, top to bottom.
	var u0: float = 0.12; var u1: float = 0.78; var v0: float = 0.17; var v1: float = 0.71
	_quad(canvas, [_right_wall(u0, v0), _right_wall(u1, v0), _right_wall(u1, v1), _right_wall(u0, v1)],
		[Palette.TERM_PANEL, Palette.TERM_BODY, Palette.TERM_BODY, Palette.TERM_PANEL])
	var outline := PackedVector2Array([_right_wall(u0, v0), _right_wall(u1, v0), _right_wall(u1, v1), _right_wall(u0, v1), _right_wall(u0, v0)])
	canvas.draw_polyline(outline, Palette.ACCENT if hover_board else Palette.TERM_EDGE, 3.0 if hover_board else 2.0)
	var font: Font = get_theme_default_font()
	canvas.draw_string(font, _right_wall(u0, v0) + Vector2(2, -12), "旅程板" if not english else "Journey", HORIZONTAL_ALIGNMENT_LEFT, 140, 15, Palette.LAB_INK if hover_board else Palette.LAB_INK_SOFT)
	var count: int = station_progress.size()
	var points: Array[Vector2] = []
	for index: int in count:
		var t: float = (index + 0.5) / float(maxi(count, 1))
		points.append(_right_wall(lerpf(u0, u1, 0.2), lerpf(v0, v1, 0.04 + t * 0.92)))
	for index: int in range(1, points.size()):
		var done_before: bool = station_progress[index - 1].done > 0
		canvas.draw_line(points[index - 1], points[index], Palette.with_alpha(Palette.ACCENT, 0.6 if done_before else 0.16), 2.0)
	for index: int in points.size():
		var station: Dictionary = station_progress[index]
		var fraction: float = float(station.done) / float(maxi(1, int(station.total)))
		var flash: float = float(station_flash.get(index, 0.0))
		var radius: float = 6.5 + flash * 3.0 * (0.5 + 0.5 * sin(time * 6.0))
		if flash > 0.0:
			canvas.draw_circle(points[index], 14.0 * flash + 7.0, Palette.with_alpha(Palette.ACCENT, 0.28 * flash))
		canvas.draw_circle(points[index], radius + 2.5, Palette.TERM_BEZEL)
		canvas.draw_arc(points[index], radius, 0.0, TAU, 24, Palette.with_alpha(Palette.TERM_MUTED, 0.45), 1.5)
		if fraction > 0.0:
			canvas.draw_arc(points[index], radius, -PI / 2.0, -PI / 2.0 + TAU * fraction, 24, Palette.ACCENT, 2.5)
			canvas.draw_circle(points[index], 3.0, Palette.SIGNAL_ON if fraction >= 1.0 else Palette.ACCENT)
		var label_color: Color = Palette.with_alpha(Palette.TERM_TEXT, 0.92 if fraction > 0.0 else 0.55)
		canvas.draw_string(font, points[index] + Vector2(15, 5), str(station.en if english else station.zh), HORIZONTAL_ALIGNMENT_LEFT, 56, 12, label_color)
		if int(station.total) > 0:
			canvas.draw_string(font, points[index] + Vector2(72, 5), "%d/%d" % [int(station.done), int(station.total)], HORIZONTAL_ALIGNMENT_LEFT, 40, 11, Palette.with_alpha(Palette.TERM_MUTED, 0.8))

func _paint_desk(canvas: Control) -> void:
	if art.has("desk"):
		canvas.draw_texture_rect(art.desk, Rect2(Vector2.ZERO, DESIGN), false)
		_paint_screen_glow(canvas)
		return
	# Floor shadow, legs, desk slab.
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(300, 860), Vector2(1300, 860), Vector2(1240, 900), Vector2(360, 900)]), Palette.DESK_SHADOW)
	for x: float in [360.0, 1210.0]:
		_quad(canvas, [Vector2(x, 760), Vector2(x + 30, 760), Vector2(x + 30, 880), Vector2(x, 880)], [Palette.DESK_EDGE, Palette.DESK_EDGE, Palette.LAB_TRIM, Palette.LAB_TRIM])
	_quad(canvas, [Vector2(420, 640), Vector2(1180, 640), Vector2(1270, 736), Vector2(330, 736)],
		[Palette.DESK_TOP, Palette.DESK_TOP, Palette.LAB_LIGHT, Palette.LAB_LIGHT])
	_quad(canvas, [Vector2(330, 736), Vector2(1270, 736), Vector2(1270, 762), Vector2(330, 762)], [Palette.DESK_EDGE])
	canvas.draw_line(Vector2(330, 736), Vector2(1270, 736), Palette.LAB_LIGHT, 2.0)
	# The screen's light reflected on the desk top.
	var awake_reflection: float = 0.16 if terminal != null and not terminal.asleep() else 0.07
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(560, 646), Vector2(1040, 646), Vector2(1100, 690), Vector2(500, 690)]), Palette.with_alpha(Palette.ACCENT, awake_reflection))
	# A closed record notebook: someone works here.
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(1004, 696), Vector2(1082, 690), Vector2(1096, 720), Vector2(1014, 728)]), Palette.with_alpha(Palette.LAB_INK, 0.12))
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(1000, 690), Vector2(1078, 684), Vector2(1092, 714), Vector2(1010, 722)]), Palette.with_alpha(Palette.LAB_INK, 0.75))
	canvas.draw_line(Vector2(1006, 702), Vector2(1084, 696), Palette.with_alpha(Palette.LAB_LIGHT, 0.35), 1.0)
	_paint_tray(canvas)
	# Desk lamp: the "first light" responds to the first real completion.
	_paint_lamp(canvas)
	# Small plant: someone looks after this room.
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(1110, 676), Vector2(1158, 676), Vector2(1150, 716), Vector2(1118, 716)]), Palette.DESK_EDGE)
	for leaf: Array in [[1120, 640, -0.5], [1134, 628, 0.0], [1148, 640, 0.5], [1128, 652, -0.9], [1142, 652, 0.9]]:
		var center := Vector2(float(leaf[0]), float(leaf[1]))
		var direction := Vector2.UP.rotated(float(leaf[2]))
		var normal := direction.orthogonal() * 7.0
		canvas.draw_colored_polygon(PackedVector2Array([center + direction * 26.0, center + normal, center - direction * 14.0 + Vector2(0, 20), center - normal]), Palette.LAB_PLANT)
	# Terminal: body, stand, keyboard.
	_paint_screen_glow(canvas)
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(700, 662), Vector2(900, 662), Vector2(930, 680), Vector2(670, 680)]), Palette.DESK_SHADOW)
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(626, 708), Vector2(976, 708), Vector2(996, 722), Vector2(606, 722)]), Palette.DESK_SHADOW)
	_quad(canvas, [Vector2(774, 630), Vector2(826, 630), Vector2(838, 656), Vector2(762, 656)], [Palette.TERM_BODY])
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(728, 656), Vector2(872, 656), Vector2(886, 668), Vector2(714, 668)]), Palette.TERM_BEZEL)
	_rounded(canvas, MONITOR_RECT.grow(2), Palette.TERM_EDGE, 20)
	_rounded(canvas, MONITOR_RECT, Palette.TERM_BODY, 18)
	_rounded(canvas, SCREEN_RECT.grow(4), Palette.TERM_BEZEL, 11)
	var wake_glow: float = 0.0
	if terminal != null and terminal.asleep(): wake_glow = 0.10 + 0.08 * sin(time * 2.2)
	_rounded(canvas, SCREEN_RECT, Palette.TERM_SCREEN.lerp(Palette.ACCENT_DEEP, wake_glow + (0.08 if hover_terminal else 0.0)), 9)
	canvas.draw_circle(Vector2(MONITOR_RECT.get_center().x, MONITOR_RECT.end.y - 9), 2.5, Palette.with_alpha(Palette.ACCENT, 0.6 if terminal != null and not terminal.asleep() else 0.25))
	# A soft top highlight: the monitor is a physical object in daylight.
	canvas.draw_line(MONITOR_RECT.position + Vector2(22, 1), Vector2(MONITOR_RECT.end.x - 22, MONITOR_RECT.position.y + 1), Palette.with_alpha(Palette.LAB_LIGHT, 0.22), 1.5)
	_paint_status_screen(canvas)
	_quad(canvas, [Vector2(648, 676), Vector2(952, 676), Vector2(980, 712), Vector2(620, 712)], [Palette.TERM_BODY])
	for row: int in 3:
		var y: float = 683.0 + row * 9.0
		var inset: float = 6.0 + row * 7.0
		canvas.draw_line(Vector2(654 - inset * 0.6 + 14, y), Vector2(946 + inset * 0.6 - 14, y), Palette.with_alpha(Palette.TERM_MUTED, 0.25), 1.0)

func _paint_screen_glow(canvas: Control) -> void:
	var awake: bool = terminal != null and not terminal.asleep()
	var strength: float = 0.11 if awake else 0.05
	if hover_terminal: strength += 0.05
	for ring: int in 5:
		_rounded(canvas, MONITOR_RECT.grow(18.0 + ring * 22.0), Palette.with_alpha(Palette.ACCENT, strength * (1.0 - ring / 5.0) * 0.5), 40 + ring * 20)
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(600, 645), Vector2(1000, 645), Vector2(1090, 730), Vector2(510, 730)]), Palette.with_alpha(Palette.ACCENT, strength * 0.6))

func _paint_lamp(canvas: Control) -> void:
	var base := Vector2(404, 694)
	var joint := Vector2(380, 584)
	var head := Vector2(440, 520)
	if lamp_level > 0.0:
		for ring: int in 5:
			canvas.draw_circle(head + Vector2(2, 14), 26.0 + ring * 18.0, Palette.with_alpha(Palette.LAB_WARM, 0.16 * lamp_level * (1.0 - ring / 5.0)))
		canvas.draw_colored_polygon(PackedVector2Array([head + Vector2(-20, 12), head + Vector2(26, 6), Vector2(520, 716), Vector2(352, 720)]), Palette.with_alpha(Palette.LAB_WARM, 0.42 * lamp_level))
		for ring: int in 4:
			canvas.draw_circle(Vector2(436, 712), 60.0 + ring * 24.0, Palette.with_alpha(Palette.LAB_WARM, 0.16 * lamp_level * (1.0 - ring / 4.0)))
	canvas.draw_colored_polygon(PackedVector2Array([base + Vector2(-34, 6), base + Vector2(34, 6), base + Vector2(26, -6), base + Vector2(-26, -6)]), Palette.LAB_INK_SOFT)
	canvas.draw_line(base + Vector2(0, -6), joint, Palette.LAB_INK_SOFT, 5.0)
	canvas.draw_line(joint, head, Palette.LAB_INK_SOFT, 5.0)
	canvas.draw_circle(joint, 5.0, Palette.LAB_INK)
	var shade := PackedVector2Array([head + Vector2(-26, 2), head + Vector2(-8, -20), head + Vector2(30, -6), head + Vector2(26, 14)])
	canvas.draw_colored_polygon(shade, Palette.LAB_INK.lerp(Palette.LAB_INK_SOFT, 0.4))
	canvas.draw_circle(head + Vector2(2, 12), 7.0, Palette.LAB_TRIM.lerp(Palette.SIGNAL_ON, lamp_level))

func _paint_front(canvas: Control) -> void:
	# Soft vignette keeps focus on the desk.
	for ring: int in 6:
		var alpha: float = 0.035 * (6 - ring) / 6.0
		canvas.draw_rect(Rect2(Vector2(-80, -80) + Vector2(ring, ring) * 26.0, DESIGN + Vector2(160, 160) - Vector2(ring, ring) * 52.0), Color(0.2, 0.27, 0.31, alpha), false, 26.0)

func _rounded(canvas: CanvasItem, rect: Rect2, color: Color, radius: int) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	box.anti_aliasing = true
	canvas.draw_style_box(box, rect)


# After a completion, suggest the next open task instead of reopening a finished one.
func _next_task(rows: Array, fresh: Array) -> String:
	var navigation: Node = get_node_or_null("/root/TaskNavigation")
	var target: String = str(navigation.next_task_key()) if navigation != null else ""
	var target_done: bool = false
	for row: Dictionary in rows:
		if str(row.key) == target: target_done = bool(row.completed)
	if not target_done and not target.is_empty(): return target
	var start: int = 0
	for index: int in rows.size():
		if str(rows[index].key) in fresh or str(rows[index].key) == target: start = index
	for offset: int in rows.size():
		var row: Dictionary = rows[(start + offset) % rows.size()]
		if bool(row.unlocked) and not bool(row.completed) and not bool(row.get("optional", false)): return str(row.key)
	return target


func _read_works() -> Array:
	var session: Script = load("res://experiments/creation/session.gd")
	var files: Script = load("res://experiments/candidate_session/files.gd")
	if session == null or files == null: return []
	var path: String = str(session.launch_path())
	if not FileAccess.file_exists(path): return []
	var loaded: Dictionary = files.read_session(path, session.decode)
	if not bool(loaded.get("ok", false)): return []
	var value: Variant = loaded.get("data", {}).get("works", [])
	return value if value is Array else []

func _paint_work_frame(canvas: Control, font: Font) -> void:
	var frame: Rect2 = WORK_FRAME
	_rounded(canvas, frame.grow(6), Palette.LAB_TRIM if not hover_works else Palette.ACCENT_DEEP, 6)
	_rounded(canvas, frame, Palette.TERM_SCREEN, 4)
	var inner: Rect2 = frame.grow(-14)
	if works.is_empty():
		canvas.draw_string(font, inner.position + Vector2(0, inner.size.y * 0.5), "作品墙" if not english else "Work wall", HORIZONTAL_ALIGNMENT_CENTER, inner.size.x, 15, Palette.with_alpha(Palette.TERM_MUTED, 0.75))
		canvas.draw_string(font, inner.position + Vector2(0, inner.size.y * 0.5 + 22), "空着，等你留下第一件" if not english else "Empty, until you keep one", HORIZONTAL_ALIGNMENT_CENTER, inner.size.x, 12, Palette.with_alpha(Palette.TERM_MUTED, 0.5))
	else:
		var work: Dictionary = works[-1]
		var output: Array = work.get("output", [])
		var columns: int = 8
		var cell: float = inner.size.x / columns
		var shown: int = mini(output.size(), columns * 4)
		for index: int in shown:
			var symbol: int = clampi(int(output[index]), 0, WORK_COLORS.size() - 1)
			var center: Vector2 = inner.position + Vector2((index % columns + 0.5) * cell, (index / columns + 0.5) * cell * 0.82)
			var pulse: float = 0.75 + 0.25 * sin(time * 1.6 + index * 0.5)
			canvas.draw_circle(center, cell * 0.28, Palette.with_alpha(WORK_COLORS[symbol], 0.85 * pulse))
		canvas.draw_string(font, Vector2(inner.position.x, inner.end.y - 4), _clip(str(work.get("name", "")), 14), HORIZONTAL_ALIGNMENT_LEFT, inner.size.x, 14, Palette.TERM_TEXT)
	canvas.draw_string(font, frame.position + Vector2(0, -12), ("作品墙 · %d 件" if not english else "Works · %d") % works.size(), HORIZONTAL_ALIGNMENT_LEFT, frame.size.x, 14, Palette.LAB_INK if hover_works else Palette.LAB_INK_SOFT)

func _clip(text: String, limit: int) -> String:
	return text if text.length() <= limit else text.substr(0, limit - 1) + "…"


func _paint_rack(canvas: Control) -> void:
	# A low instrument cabinet against the right wall; its row of lights fills with total progress.
	var top_left: Vector2 = _right_wall(0.18, 0.80)
	var top_right: Vector2 = _right_wall(0.70, 0.80)
	var bottom_right: Vector2 = _right_wall(0.70, 0.98)
	var bottom_left: Vector2 = _right_wall(0.18, 0.98)
	_quad(canvas, [top_left, top_right, bottom_right, bottom_left], [Palette.LAB_TRIM, Palette.LAB_SIDE_DEEP, Palette.LAB_SIDE_DEEP, Palette.LAB_TRIM])
	canvas.draw_polyline(PackedVector2Array([top_left, top_right, bottom_right, bottom_left, top_left]), Palette.with_alpha(Palette.LAB_LINE, 0.7), 1.5)
	var done: int = 0
	var total: int = 0
	for station: Dictionary in station_progress:
		done += int(station.done); total += int(station.total)
	var lights: int = 10
	for index: int in lights:
		var u: float = lerpf(0.24, 0.64, (index + 0.5) / lights)
		var point: Vector2 = _right_wall(u, 0.86)
		var lit: bool = total > 0 and float(index) < float(done) / float(total) * lights
		canvas.draw_circle(point, 3.2, Palette.ACCENT if lit else Palette.with_alpha(Palette.LAB_INK_SOFT, 0.35))
		if lit: canvas.draw_circle(point, 7.0, Palette.with_alpha(Palette.ACCENT, 0.18))
	canvas.draw_line(_right_wall(0.24, 0.93), _right_wall(0.64, 0.93), Palette.with_alpha(Palette.LAB_INK_SOFT, 0.35), 1.0)


func _paint_record_board(canvas: Control, font: Font) -> void:
	# Frosted glass on four stand-offs; marker lines are inked by real progress.
	var rect: Rect2 = BOARD_RECT
	canvas.draw_rect(Rect2(rect.position + Vector2(6, 8), rect.size), Palette.with_alpha(Palette.LAB_INK, 0.05))
	_rounded(canvas, rect, Palette.with_alpha(Palette.LAB_LIGHT, 0.55), 6)
	canvas.draw_colored_polygon(PackedVector2Array([rect.position + Vector2(18, 0), rect.position + Vector2(70, 0), rect.position + Vector2(18, 70), rect.position + Vector2(0, 70), rect.position + Vector2(0, 18)]), Palette.with_alpha(Palette.LAB_LIGHT, 0.45))
	var outline := StyleBoxFlat.new()
	outline.draw_center = false; outline.set_border_width_all(1); outline.set_corner_radius_all(6)
	outline.border_color = Palette.with_alpha(Palette.LAB_TRIM, 0.9); outline.anti_aliasing = true
	canvas.draw_style_box(outline, rect)
	for corner: Vector2 in [rect.position + Vector2(10, 10), Vector2(rect.end.x - 10, rect.position.y + 10), Vector2(rect.position.x + 10, rect.end.y - 10), rect.end - Vector2(10, 10)]:
		canvas.draw_circle(corner, 3.5, Palette.LAB_TRIM)
		canvas.draw_circle(corner, 1.5, Palette.LAB_LIGHT)
	# A slight tilt, as if written by hand on the glass.
	canvas.draw_set_transform(rect.position + Vector2(20, 34), -0.02, Vector2.ONE)
	canvas.draw_string(font, Vector2.ZERO, "学习程序 · 守则" if not english else "Learning program · rules", HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 40, 13, Palette.with_alpha(Palette.LAB_MARKER, 0.85))
	canvas.draw_line(Vector2(0, 8), Vector2(118, 7), Palette.with_alpha(Palette.LAB_MARKER, 0.5), 1.2)
	for index: int in RECORD_LINES.size():
		var line: Dictionary = RECORD_LINES[index]
		var reached: bool = str(line.requires) in completed_keys
		var y: float = 30.0 + index * 40.0
		var ink: Color = Palette.with_alpha(Palette.LAB_MARKER, 0.95 if reached else 0.22)
		canvas.draw_string(font, Vector2(0, y), "%d" % (index + 1), HORIZONTAL_ALIGNMENT_LEFT, 16, 14, ink)
		canvas.draw_multiline_string(font, Vector2(16, y), str(line.en if english else line.zh), HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 50, 12 if english else 13, 2, ink)
	# A tiny sketch of the first lesson: A → NOT → lamp.
	var sketch_y: float = 150.0
	var marker: Color = Palette.with_alpha(Palette.LAB_MARKER, 0.6)
	canvas.draw_string(font, Vector2(0, sketch_y + 5), "A", HORIZONTAL_ALIGNMENT_LEFT, 14, 12, marker)
	canvas.draw_line(Vector2(12, sketch_y), Vector2(40, sketch_y), marker, 1.2)
	canvas.draw_polyline(PackedVector2Array([Vector2(40, sketch_y - 8), Vector2(56, sketch_y), Vector2(40, sketch_y + 8), Vector2(40, sketch_y - 8)]), marker, 1.2)
	canvas.draw_arc(Vector2(59, sketch_y), 3.0, 0.0, TAU, 12, marker, 1.2)
	canvas.draw_line(Vector2(62, sketch_y), Vector2(96, sketch_y), marker, 1.2)
	canvas.draw_arc(Vector2(104, sketch_y), 7.0, 0.0, TAU, 16, marker, 1.2)
	if "hardware_foundations/tutorial" in completed_keys:
		canvas.draw_circle(Vector2(104, sketch_y), 4.0, Palette.with_alpha(Palette.SIGNAL_ON, 0.9))
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _paint_status_screen(canvas: Control) -> void:
	# An arm-mounted status display beside the terminal: what comes next.
	var rect: Rect2 = STATUS_RECT
	canvas.draw_line(Vector2(MONITOR_RECT.end.x - 2, rect.get_center().y + 6), Vector2(rect.position.x + 4, rect.get_center().y + 6), Palette.TERM_BEZEL, 6.0)
	_rounded(canvas, rect.grow(5), Palette.TERM_BODY, 9)
	_rounded(canvas, rect, Palette.TERM_SCREEN, 5)
	var font: Font = get_theme_default_font()
	var inner: Rect2 = rect.grow(-10)
	var awake: bool = terminal != null and not terminal.asleep()
	var dim: float = 1.0 if awake else 0.6
	var show_chapter: bool = not status_chapter.is_empty() and not status_next.begins_with(status_chapter)
	canvas.draw_string(font, inner.position + Vector2(0, 12), ("下一项" if not english else "Next") + ("  ·  " + status_chapter if show_chapter else ""), HORIZONTAL_ALIGNMENT_LEFT, inner.size.x, 11, Palette.with_alpha(Palette.TERM_MUTED, dim))
	var next_text: String = status_next if not status_next.is_empty() else ("旅程已全部完成" if not english else "Journey complete")
	canvas.draw_multiline_string(font, inner.position + Vector2(0, 32), next_text, HORIZONTAL_ALIGNMENT_LEFT, inner.size.x, 12, 2, Palette.with_alpha(Palette.TERM_TEXT, dim))
	var done: int = completed_keys.size()
	var total: int = 0
	for station: Dictionary in station_progress: total += int(station.total)
	var bar := Rect2(inner.position.x, inner.end.y - 6, inner.size.x, 3)
	canvas.draw_rect(bar, Palette.with_alpha(Palette.TERM_EDGE, 0.9))
	if total > 0:
		canvas.draw_rect(Rect2(bar.position, Vector2(bar.size.x * float(done) / float(total), bar.size.y)), Palette.with_alpha(Palette.ACCENT, dim))
	canvas.draw_string(font, Vector2(inner.position.x, inner.end.y - 12), "%d / %d" % [done, total], HORIZONTAL_ALIGNMENT_RIGHT, inner.size.x, 10, Palette.with_alpha(Palette.TERM_MUTED, dim))


func _paint_tray(canvas: Control) -> void:
	# A shallow tray of the parts the player has built in the prologue.
	var left := Vector2(462, 702)
	var width: float = 150.0
	canvas.draw_colored_polygon(PackedVector2Array([left + Vector2(4, 4), left + Vector2(width + 10, 4), left + Vector2(width + 16, 30), left + Vector2(-2, 30)]), Palette.DESK_SHADOW)
	canvas.draw_colored_polygon(PackedVector2Array([left, left + Vector2(width, 0), left + Vector2(width + 8, 24), left + Vector2(-6, 24)]), Palette.DESK_EDGE)
	canvas.draw_colored_polygon(PackedVector2Array([left + Vector2(3, 3), left + Vector2(width - 3, 3), left + Vector2(width + 3, 21), left + Vector2(-1, 21)]), Palette.LAB_SIDE)
	var font: Font = get_theme_default_font()
	for index: int in TRAY_PARTS.size():
		var part: Array = TRAY_PARTS[index]
		var earned: bool = str(part[0]) in completed_keys
		var cell := Rect2(left + Vector2(6 + index * 17.6, 6), Vector2(14, 13))
		if earned:
			_rounded(canvas, cell, Palette.TERM_BODY, 2)
			for pin: int in 3:
				canvas.draw_rect(Rect2(cell.position + Vector2(2 + pin * 4, cell.size.y - 2), Vector2(2, 2)), Palette.ACCENT)
			canvas.draw_string(font, cell.position + Vector2(0, 9), str(part[1]), HORIZONTAL_ALIGNMENT_CENTER, cell.size.x, 6, Palette.with_alpha(Palette.TERM_TEXT, 0.85))
		else:
			var slot := StyleBoxFlat.new()
			slot.draw_center = false; slot.set_border_width_all(1); slot.set_corner_radius_all(2)
			slot.border_color = Palette.with_alpha(Palette.LAB_INK_SOFT, 0.35)
			canvas.draw_style_box(slot, cell)
