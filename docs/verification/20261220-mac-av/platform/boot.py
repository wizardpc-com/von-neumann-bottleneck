"""Run twice against one verified offline macOS QA app. Never launch the original.

From the checkout root, pass the directory printed by scripts/verify-mac-candidate.py.
An external observer is loaded only in the private duplicate. The normal Startup
scene, binaries, PCK and existing player settings are left in place.
"""
import argparse
import hashlib
import json
import os
from pathlib import Path
import plistlib
import re
import shutil
import subprocess
import time
import uuid


OBSERVER = r'''extends Node
const CFG = @CONFIG@
var seen_opening := false
var report := {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	call_deferred("watch")

func fail(message: String) -> void:
	print("BOOT_FAIL ", message)
	get_tree().quit(2)

func key(code: Key) -> void:
	for down: bool in [true,false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		get_tree().root.push_input(event,true)
		await get_tree().process_frame

func capture(label: String) -> bool:
	await RenderingServer.frame_post_draw
	var image: Image = get_tree().root.get_texture().get_image()
	if image == null or image.is_empty(): return false
	report[label + "_pixels"] = [image.get_width(),image.get_height()]
	return image.save_png(CFG.prefix + "-" + label + ".png") == OK

func watch() -> void:
	var tree := get_tree()
	var window := tree.root
	var mode: Node = get_node("/root/GameMode")
	var settings: Node = get_node("/root/WindowMode")
	var game: bool = CFG.edition == "game"
	var first: bool = CFG.phase == "first"
	var gain: float = 0.37 if game else 0.23
	if not OS.get_user_data_dir().ends_with("/" + CFG.suffix) or DisplayServer.get_name() == "headless":
		fail("Expected an isolated macOS window")
		return
	if mode.edition() != CFG.edition or not mode.edition_locked() or mode.is_test_mode() == game or get_node("/root/RemoteFeedback").enabled:
		fail("Edition or feedback policy changed")
		return
	if ProjectSettings.get_setting("application/config/build_id") != CFG.build_id:
		fail("Build identity changed")
		return
	report = {"edition":CFG.edition, "phase":CFG.phase, "video_seconds":0.0,
		"initial_gain":settings.sound_volume, "display":DisplayServer.get_name()}
	if not is_equal_approx(settings.sound_volume,0.7 if first else gain):
		fail("Unexpected starting sound setting")
		return
	var deadline := Time.get_ticks_msec() + 40000
	while Time.get_ticks_msec() < deadline:
		var movie: Node = tree.get_first_node_in_group("cinematic_playback")
		if movie != null and not seen_opening:
			if not game or not first or movie.clip_id != &"opening" or not tree.paused:
				fail("Unexpected cinematic or missing pause")
				return
			var player: VideoStreamPlayer = movie.video
			if player.is_playing() and player.stream_position >= 0.8:
				report.video_seconds = player.stream_position
				report.opening_ms = Time.get_ticks_msec()
				if not await capture("opening"):
					fail("Opening capture failed")
					return
				seen_opening = true
				await key(KEY_ESCAPE)
				report.skip_ms = Time.get_ticks_msec()
		var hub: Node = tree.current_scene
		if hub != null and is_instance_valid(hub.get("laboratory")):
			break
		await tree.process_frame
	var scene: Node = tree.current_scene
	if scene == null or not is_instance_valid(scene.get("laboratory")) or tree.paused or seen_opening != (game and first):
		fail("Startup did not reach the unpaused laboratory with the expected opening")
		return
	report.lab_ms = Time.get_ticks_msec()
	var history := ConfigFile.new()
	var watched: bool = history.load("user://cinematics.cfg") == OK and history.get_value("watched","opening",false)
	if watched != game or tree.get_first_node_in_group("cinematic_playback") != null:
		fail("Wrong viewing history")
		return
	report.opening_watched = watched
	var tasks: Array = get_node("/root/TaskNavigation").journey_tasks()
	var unlocked := 0
	for task: Dictionary in tasks:
		if task.completed:
			fail("Unexpected progress in a new QA profile")
			return
		if task.unlocked: unlocked += 1
	if tasks.size() != 60 or unlocked == 0 or (unlocked == 60) == game:
		fail("Wrong task availability")
		return
	report.unlocked = unlocked
	var lab: Control = scene.laboratory
	await tree.create_timer(1.1).timeout
	if not lab.room.is_visible_in_tree() or not await capture("lab"):
		fail("Missing rendered room")
		return
	report.window_px = [window.size.x,window.size.y]
	report.logical_size = [window.get_visible_rect().size.x,window.get_visible_rect().size.y]
	report.mode = window.mode
	report.focused = window.has_focus()
	report.screen_scale = DisplayServer.screen_get_scale(DisplayServer.window_get_current_screen())
	var intervals: Array[float] = []
	var previous := Time.get_ticks_usec()
	for sample: int in 61:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		if sample > 0: intervals.append(float(now - previous) / 1000.0)
		previous = now
	intervals.sort()
	report.median_ms = (intervals[29] + intervals[30]) * 0.5
	report.p95_ms = intervals[56]
	report.focused_after_sample = window.has_focus()
	report.static_bytes = OS.get_static_memory_usage()
	await key(KEY_ENTER)
	await tree.create_timer(1.6).timeout
	if lab.terminal.asleep() or not lab.terminal.primary.is_visible_in_tree():
		fail("Enter did not wake the terminal")
		return
	if first: settings.set_sound(true,gain)
	report.exit_gain = settings.sound_volume
	print("BOOT_OK ", JSON.stringify(report))
	lab.quit_requested.emit()
'''


def require(condition, detail):
    if not condition:
        raise RuntimeError(detail)


# The release executable buffers stdout separately from stderr. The shader
# destructor line can precede BOOT_OK in the combined log even on a normal quit.
# See docs/verification/20261116-final-product/native-mac.md.
EXIT_PAIR = (
    "ERROR: 1 shaders of type ParticlesShaderGLES3 were never freed",
    "ERROR: 1 RID allocations of type 'N5GLES36ShaderE' were leaked at exit.",
)


def diagnostics(output):
    errors = [line for line in output.splitlines() if "ERROR:" in line or "BOOT_FAIL" in line]
    return errors, sorted(errors) == sorted(EXIT_PAIR)


def boot_report(output, phase, edition):
    lines = {line[8:] for line in output.splitlines() if line.startswith("BOOT_OK ")}
    require(len(lines) == 1, "Missing or inconsistent BOOT_OK")
    data = json.loads(lines.pop())
    require(data["phase"] == phase and data["edition"] == edition and data["display"] == "macOS",
            "Unexpected boot report")
    gain = 0.37 if edition == "game" else 0.23
    require(abs(data["initial_gain"] - (0.7 if phase == "first" else gain)) < 0.00001
            and abs(data["exit_gain"] - gain) < 0.00001 and min(data["lab_pixels"]) > 0,
            "Incomplete laboratory or settings check")
    return data


def self_test():
    shader, rid = EXIT_PAIR
    pair = shader + "\n" + rid
    require(diagnostics("") == ([], False), "Clean log")
    require(diagnostics(pair) == (list(EXIT_PAIR), True), "Preserve the exact exit pair")
    for output in (shader, rid, pair.replace("1 RID", "2 RID"), pair + "\n" + shader,
                   pair + "\nSCRIPT ERROR: other", pair + "\nBOOT_FAIL missing room"):
        errors, known = diagnostics(output)
        require(errors and not known, "Unexpected exception for " + output)
    try:
        boot_report(pair, "first", "game")
    except RuntimeError:
        pass
    else:
        raise RuntimeError("Exit diagnostics cannot replace BOOT_OK")
    print("Observer log classification checks completed. No app launched.")


def digest(path):
    with path.open("rb") as stream:
        checksum = hashlib.sha256()
        for block in iter(lambda: stream.read(1048576), b""):
            checksum.update(block)
        return checksum.hexdigest()


def measure(command, work, phase):
    # wait4 reports this child's high-water mark in bytes on macOS. A release
    # build may omit the debug allocator used by OS.get_static_memory_usage().
    started = time.monotonic()
    with (work / (phase + ".log")).open("wb") as log, subprocess.Popen(
            command, cwd=work, stdout=log, stderr=subprocess.STDOUT) as child:
        try:
            while time.monotonic() - started < 65:
                pid, status, usage = os.wait4(child.pid, os.WNOHANG)
                if pid:
                    child.returncode = os.waitstatus_to_exitcode(status)
                    return dict(returncode=child.returncode, wall_seconds=round(time.monotonic() - started, 3),
                                max_rss_bytes=usage.ru_maxrss,
                                cpu_seconds=round(usage.ru_utime + usage.ru_stime, 3))
                time.sleep(0.1)
            raise RuntimeError(f"Boot timed out, inspect {phase} logs in {work}")
        finally:
            if child.returncode is None:
                child.kill()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("qa", type=Path, nargs="?", help=".godot/package-qa/<stamp>")
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--check-only", action="store_true", help="Validate inputs without launching")
    mode.add_argument("--self-test", action="store_true", help="Check diagnostic classification without launching")
    options = parser.parse_args()
    if options.self_test:
        self_test()
        return
    if options.qa is None:
        parser.error("qa is required")
    root = Path(__file__).resolve().parents[4]
    qa = options.qa.resolve()
    require(qa.parent == root / ".godot/package-qa" and re.fullmatch("[a-f0-9]{12}", qa.name), "Use the verified QA directory")
    meta = json.loads((qa / "result.json").read_text())
    edition = meta["edition"]
    require(edition in {"game", "test"} and meta["passed"] and meta["checks"]["isolated"] and all(meta["checks"].values()), "Expected passing package checks")
    suffix = "VonNeumannBottleneckCandidates/representation/Edition" + edition.title()
    require(meta["user_suffix"] == f"VonNeumannBottleneckChecks/package-{qa.name}/{suffix}", "Expected offline Game/Test edition")
    app = Path(meta["qa_app"]).resolve()
    require(app.parent == qa and app.name == f"Von-Neumann-Bottleneck-{edition.title()}.app", "Unexpected QA app")
    executable = plistlib.loads((app / "Contents/Info.plist").read_bytes())["CFBundleExecutable"]
    require(Path(executable).name == executable, "Unexpected executable")
    binary = Path("Contents/MacOS") / executable
    pack = Path("Contents/Resources") / (executable + ".pck")
    override = binary.parent / "override.cfg"

    def verify(folder):
        for relative in (binary, pack, override):
            require((folder / relative).resolve() == folder / relative, "Do not follow app symlinks")
        require({str(k): digest(folder / k) for k in (binary, pack)} == meta["binary_and_pack_unchanged"], "Changed executable or PCK")

    verify(app)
    protection = (qa / "protect-player.sb").read_text()
    support = Path.home() / "Library/Application Support"
    protected = [support / "Godot/app_userdata/Von Neumann Bottleneck", support / "VonNeumannBottleneckCandidates"]
    expected = "(version 1)\n(allow default)\n" + "".join(
        f"(deny file-read* file-write* (subpath {json.dumps(str(path))}))\n" for path in protected)
    require(protection == expected, "Missing or changed player protection")
    if options.check_only:
        print("PASS: QA inputs", edition, meta["build_id"])
        return

    stamp = uuid.uuid4().hex
    work = root / ".godot/journey-mac/journey" / ("boot-" + stamp)
    work.mkdir(mode=0o700, parents=True)
    print("Boot evidence:", work, flush=True)
    target = work / app.name
    shutil.copytree(app, target, symlinks=True)
    verify(target)
    profile = work / "protect-player.sb"
    profile.write_text(protection)
    isolated = "VonNeumannBottleneckChecks/boot-" + stamp + "/" + suffix
    require(not (support / isolated).exists(), "Need a fresh profile")
    records = []
    result = dict(build=meta["build_id"], commit=meta["source_commit"], edition=edition,
                  profile=isolated, phases=records, passed=False)

    def save():
        (work / "result.json").write_text(json.dumps(result, indent=2) + "\n")

    for phase in ("first", "reopen"):
        config = dict(edition=edition, phase=phase, suffix=isolated, prefix=str(work / phase), build_id=meta["build_id"])
        probe = work / "boot_observer.gd"
        probe.write_text(OBSERVER.replace("@CONFIG@", json.dumps(config, ensure_ascii=False)))
        (target / override).write_text('[application]\nconfig/use_custom_user_dir=true\nconfig/custom_user_dir_name=' +
            json.dumps(isolated) + '\n[autoload]\nMacBootObserver=' + json.dumps(str(probe), ensure_ascii=False) + '\n')
        engine_log = work / (phase + "-engine.log")
        command = ["/usr/bin/sandbox-exec", "-f", str(profile), str(target / binary), "--log-file", str(engine_log)]
        usage = measure(command, work, phase)
        output = (work / (phase + ".log")).read_text(errors="replace")
        if engine_log.exists():
            output += "\n" + engine_log.read_text(errors="replace")
        errors, known = diagnostics(output)
        data = dict(phase=phase, errors=errors, known_exit_pair=known, **usage)
        records.append(data)
        save()
        require(usage["returncode"] == 0 and (not errors or known), f"Inspect {phase} logs in {work}")
        data.update(boot_report(output, phase, edition))
        save()
        print(json.dumps(data), flush=True)
    verify(target)
    verify(app)
    if any(record["errors"] for record in records):
        raise SystemExit(f"FAIL: GLES3 shutdown diagnostics retained. Inspect {work}")
    result["passed"] = True
    save()
    print("PASS: native QA boot and restart", edition, work)


if __name__ == "__main__":
    main()
