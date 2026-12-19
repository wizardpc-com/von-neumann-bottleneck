"""Offline comparison, mono PCM16. Run from the repository root with Python 3."""
from array import array
import math
from pathlib import Path
import re
import wave

HERE = Path(__file__).parent
RATE = 22050


def read(path):
    with wave.open(str(path), "rb") as wav:
        assert wav.getparams()[:3] == (1, 2, RATE)
        samples = array("h", wav.readframes(wav.getnframes()))
    return samples


def report(label, samples):
    peak = max(map(abs, samples)) / 32767
    rms = math.sqrt(sum(v*v for v in samples) / len(samples)) / 32767
    print(f"{label} peak {peak:.6f}, RMS {20*math.log10(rms):.2f} dBFS")


def preview(reduced):
    # Ideal note onsets and linear resampling. This is not a hardware recording.
    note = read("assets/audio/ceramic-d4.wav")
    score = Path("src/lab/audio/room_score.gd").read_text()
    notes = re.findall(r"Vector3\(([\d.]+), (\d+), ([\d.]+)\)", score)
    duration = float(re.search(r"const PERIOD := ([\d.]+)", score)[1])
    assert len(notes) == 24
    mix = array("f", [0]) * round(RATE * duration)
    active = []
    for when, pitch, level in notes:
        ratio = 2 ** ((int(pitch) - 62) / 12)
        onset = round(RATE * float(when))
        frames = int((len(note) - 1) / ratio)
        gain = (0.037 if reduced else float(level)) * 0.3
        active = [end for end in active if end > onset] + [onset + frames]
        assert len(active) <= 4 and active[-1] < len(mix)
        for i in range(frames):
            pos = i * ratio
            j = int(pos)
            mix[onset+i] += (note[j] + (pos-j) * (note[j+1]-note[j])) * gain
    report("reduced" if reduced else "normal", mix)
    if not reduced:
        with wave.open(str(HERE / "day-shift.wav"), "wb") as wav:
            wav.setparams((1, 2, RATE, 0, "NONE", "NONE"))
            wav.writeframes(array("h", (round(x) for x in mix[:RATE*16])).tobytes())


if __name__ == "__main__":
    preview(False)
    preview(True)
    for path in sorted(HERE.glob("*.wav")):
        samples = read(path)
        report(path.name, samples)
        if path.name == "cues-after.wav":
            takes = [samples[i:i+RATE//2] for i in range(0, len(samples), RATE//2)]
            for i, name in enumerate(("fail", "met", "improve"), 3):
                report("run + " + name, [a+b for a, b in zip(takes[2], takes[i])])
        if path.name.startswith("buffers"):
            report("final second", samples[-RATE:])
