from pathlib import Path
import math
import struct
import wave

RATE = 22050
DURATION = 1.45

samples = [0.0] * int(RATE * DURATION)

notes = [
    (523.25, 0.00, 0.20, 0.24),
    (659.25, 0.20, 0.20, 0.24),
    (587.33, 0.40, 0.20, 0.24),
    (783.99, 0.60, 0.65, 0.22),
    (523.25, 0.60, 0.65, 0.10),
    (659.25, 0.60, 0.65, 0.10),
]

for freq, start, duration, volume in notes:
    for i in range(int(duration * RATE)):
        t = i / RATE

        envelope = max(
            0, min(1, t / 0.025, (duration-t) / 0.12)
        )

        tone = (
            math.sin(2*math.pi*freq*t)
            + 0.18*math.sin(4*math.pi*freq*t)
        )

        samples[int(start*RATE) + i] += (
            tone * volume * envelope
        )

out = (
    Path(__file__).resolve().parents[1]
    / "Sounds/DSFNVICT.wav"
)

out.parent.mkdir(exist_ok=True)

with wave.open(str(out), "wb") as audio:
    audio.setnchannels(1)
    audio.setsampwidth(2)
    audio.setframerate(RATE)
    audio.writeframes(
        b"".join(
            struct.pack("<h", round(max(-1, min(1, s))*32767))
            for s in samples
        )
    )

print(f"Fanfarria generada: {out.name}")
