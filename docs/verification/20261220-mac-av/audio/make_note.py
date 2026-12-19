"""Build the original D4 sample. Run from the repository root using Python 3."""
import math
import struct
import wave
from pathlib import Path


def note(t):
    # A slow split fundamental, a bright rim and a felted strike.
    phase = math.tau * 293.6647679 * t
    body = (math.sin(phase) + 0.32 * math.sin(phase * 1.0023)) * math.exp(-1.10 * t)
    rim = (0.20 * math.sin(phase * 2.003) + 0.10 * math.sin(phase * 3.007)) * math.exp(-2.6 * t)
    hammer = 0.13 * math.sin(phase * 4.21) * math.exp(-19.0 * t)
    return (body + rim + hammer) * (1.0 - math.exp(-45.0 * t)) * min(1.0, (4.0 - t) / 0.4)


if __name__ == "__main__":
    rate = 22050
    path = Path("assets/audio/ceramic-d4.wav")
    with wave.open(str(path), "wb") as wav:
        wav.setparams((1, 2, rate, 0, "NONE", "NONE"))
        wav.writeframes(b"".join(struct.pack("<h", round(note(i / rate) * 16384)) for i in range(rate * 4)))
