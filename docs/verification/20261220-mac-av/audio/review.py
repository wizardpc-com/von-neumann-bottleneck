"""Check delivered PCM without rewriting it, or print the post-integration Hub probe."""
from array import array
import argparse
import math
from pathlib import Path
import re
import wave


HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[3]
RATE = 22050


def read(path):
    with wave.open(str(path), "rb") as wav:
        if wav.getparams()[:3] != (1, 2, RATE):
            raise ValueError(f"Unexpected PCM format in {path}")
        return array("h", wav.readframes(wav.getnframes()))


def check_samples():
    cues = read(HERE / "cues-after.wav")
    width = RATE // 2
    if len(cues) != 7 * width:
        raise ValueError("Expected seven half-second cues")
    for index in range(7):
        cue = cues[index * width:(index + 1) * width]
        if not any(cue) or cue[0] or any(cue[-RATE // 10:]):
            raise ValueError(f"Missing strike or unfinished release in cue {index + 1}")
    for version in ("before", "after"):
        tail = read(HERE / f"buffers-{version}.wav")[-RATE:]
        rms = math.sqrt(sum(v * v for v in tail) / RATE) / 32767
        print(f"{version} final second {20 * math.log10(rms):.2f} dBFS, last sample {tail[-1]}")
    note = read(ROOT / "assets/audio/ceramic-d4.wav")
    score = (ROOT / "src/lab/audio/room_score.gd").read_text(encoding="utf-8")
    notes = re.findall(r"Vector3\(([\d.]+), (\d+), ([\d.]+)\)", score)
    period = float(re.search(r"const PERIOD := ([\d.]+)", score)[1])
    if len(notes) != 24 or len(note) != 4 * RATE or note[0] or note[-1]:
        raise ValueError("Check the D4 sample and phrase lengths")
    end = max(float(time) + len(note) / RATE / 2 ** ((int(key) - 62) / 12) for time, key, _ in notes)
    print(f"Score rest before wrap {period - end:.2f} seconds")
    if end >= period:
        raise ValueError("Last strike crosses the loop boundary")


def integrated_probe():
    # The standalone audition inserts a candidate. Never do that when testing
    # the actual Windows hookup, even after changing the language.
    source = (HERE / "verify_host.gd").read_text(encoding="utf-8")
    begin = source.index("func mount(")
    end = source.index("func _run()", begin)
    strict = '''func mount(lab: Lab) -> Score:
	var hosts := lab.room.get_children().filter(func(node: Node) -> bool: return node is Score)
	if hosts.size() != 1:
		check(false, "Expected one integrated room score, found %d" % hosts.size())
		return null
	return hosts[0] as Score

'''
    source = source[:begin] + strict + source[end:]
    call = "mount(lab)\n"
    terminal = '\tlab.room.activated.emit("terminal")'
    if source.count(call) != 2 or source.count(terminal) != 1 or "Score.new()" in source:
        raise ValueError("Review the changed Hub probe before generating a strict variant")
    source = source.replace(call, call + "\tif score == null:\n\t\tquit(1)\n\t\treturn\n")
    modal = '''	lab.ask_quit()
	for i: int in 4: await process_frame
	check(lab.room.visible and lab.terminal.confirming(), "Confirmation leaves the room visible")
	for voice: AudioStreamPlayer in score.voices:
		check(not voice.playing, "Visible confirmation silences music")
	lab.terminal.cancel_quit()
	for i: int in 4: await process_frame
	check(not lab._room_blocked(), "Cancel releases the room")
'''
    return source.replace(terminal, modal + terminal)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--integrated-probe", action="store_true", help="Print GDScript to stdout")
    if parser.parse_args().integrated_probe:
        print(integrated_probe(), end="")
    else:
        check_samples()
