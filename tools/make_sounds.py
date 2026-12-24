"""Make the small soft sounds of the game: thuds, a chair scrape, a heartbeat, a chime, a crunch.

Usage (from the project folder):
    python tools/make_sounds.py

They are drawn with maths, so there is nothing to download. Everything is soft and wooden, like the
notes of the moves. Saved in assets/sounds/game/.
"""
import os
import wave
import numpy as np

RATE = 44100
FOLDER = "assets/sounds/game/"
rng = np.random.default_rng(7)


def seconds(length):
    return np.arange(int(RATE * length)) / RATE


def low_pass(sound, hz):
    # A gentle filter: takes the sharp part away.
    spectrum = np.fft.rfft(sound)
    freq = np.fft.rfftfreq(len(sound), 1 / RATE)
    return np.fft.irfft(spectrum / (1 + (freq / hz) ** 4), len(sound))


def high_pass(sound, hz):
    return sound - low_pass(sound, hz)


def wood(hz, length=0.5, decay=9.0):
    # A marimba bar: the note, a quiet high knock, and a soft start.
    t = seconds(length)
    note = np.sin(2 * np.pi * hz * t) * np.exp(-t * decay)
    note += 0.22 * np.sin(2 * np.pi * hz * 3.93 * t) * np.exp(-t * decay * 3.2)
    note += 0.06 * np.sin(2 * np.pi * hz * 9.2 * t) * np.exp(-t * decay * 9)
    return note * np.minimum(t / 0.003, 1)


def put(into, sound, at):
    start = int(at * RATE)
    end = min(start + len(sound), len(into))
    into[start:end] += sound[:end - start]


def save(name, sound, loudness):
    # Fades the last bit, so it never ends with a click.
    fade = min(int(RATE * 0.02), len(sound))
    sound = sound.copy()
    sound[-fade:] *= np.linspace(1, 0, fade)
    sound = sound / np.max(np.abs(sound)) * loudness
    with wave.open(FOLDER + name + ".wav", "wb") as file:
        file.setnchannels(1)
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes((sound * 32767).astype("<i2").tobytes())
    print("%-12s %.2f s" % (name, len(sound) / RATE))


def thud():
    # Somebody points at you: a finger knocks on the table, low and soft.
    t = seconds(0.32)
    pitch = 62 + 75 * np.exp(-t * 32)
    body = np.sin(2 * np.pi * np.cumsum(pitch) / RATE) * np.exp(-t * 15)
    knock = low_pass(rng.normal(size=len(t)), 700) * np.exp(-t * 60) * 1.6
    save("thud", (body + knock) * np.minimum(t / 0.002, 1), 0.7)


def scrape():
    # A chair pushed back: wood that sticks and slips over the floor, slower and slower.
    t = seconds(1.0)
    speed = 1.0 - 0.75 * t
    slips = np.cumsum(30 * speed + 4 * np.interp(t, seconds(1.0)[::4410], rng.normal(size=10))) / RATE
    teeth = np.maximum(0, np.sin(2 * np.pi * slips)) ** 3
    rough = high_pass(low_pass(rng.normal(size=len(t)), 850), 140)
    hum = np.sin(2 * np.pi * np.cumsum(150 * (0.75 + 0.35 * speed)) / RATE)
    sound = (rough * 1.1 + hum * 0.35) * (0.25 + 0.75 * teeth)
    save("scrape", low_pass(sound * np.minimum(t / 0.03, 1) * np.exp(-t * 2.2), 1100), 0.6)


def heartbeat():
    # Lub-dub.
    out = np.zeros(int(RATE * 0.5))
    for at, hz, size in ((0.0, 52, 1.0), (0.17, 64, 0.65)):
        t = seconds(0.25)
        pitch = hz + 34 * np.exp(-t * 45)
        put(out, np.sin(2 * np.pi * np.cumsum(pitch) / RATE) * np.exp(-t * 19) * np.minimum(t / 0.006, 1) * size, at)
    # A bit of a higher tone, so small speakers play it too.
    save("heartbeat", out + 0.35 * np.tanh(out * 4), 0.8)


def chime():
    # Something new to wear: three wooden notes going up.
    out = np.zeros(int(RATE * 1.1))
    for index, hz in enumerate((523.25, 659.25, 783.99)):
        put(out, wood(hz, 0.8, 6.0) * (0.8 + 0.1 * index), index * 0.09)
    save("chime", out, 0.55)


def happy():
    # Somebody comes back: two notes, a small jump up.
    out = np.zeros(int(RATE * 0.8))
    put(out, wood(392.0, 0.6, 8.0), 0.0)
    put(out, wood(587.33, 0.65, 7.0), 0.1)
    save("happy", out, 0.55)


def note():
    # One low wooden note, played higher or lower by the game.
    save("low_note", wood(261.63, 0.7, 6.5), 0.6)


def step():
    # A small hop.
    t = seconds(0.12)
    pitch = 170 + 90 * np.exp(-t * 60)
    save("step", np.sin(2 * np.pi * np.cumsum(pitch) / RATE) * np.exp(-t * 42) * np.minimum(t / 0.002, 1), 0.4)


def scratch():
    # A record pulled back and forth, quick and soft.
    t = seconds(0.34)
    hand = np.sin(2 * np.pi * t / 0.34) * np.where(t < 0.17, 1.0, 0.75)
    pitch = 120 + 620 * np.abs(hand)
    tone = np.sign(np.sin(2 * np.pi * np.cumsum(pitch) / RATE)) * 0.35
    rough = high_pass(low_pass(rng.normal(size=len(t)), 1500), 250)
    save("scratch", low_pass((tone + rough * 0.7) * np.abs(hand) ** 0.7, 1700), 0.4)


def crunch():
    # A chip.
    out = np.zeros(int(RATE * 0.34))
    for bite in range(9):
        t = seconds(0.03)
        crack = low_pass(rng.normal(size=len(t)), 2600) * np.exp(-t * 170)
        put(out, crack * rng.uniform(0.4, 1.0), 0.0 + bite * 0.028 + rng.uniform(0, 0.012))
    save("crunch", out, 0.32)


def hands():
    # Two hands meet: a soft clap.
    t = seconds(0.2)
    palm = low_pass(high_pass(rng.normal(size=len(t)), 320), 1700) * np.exp(-t * 46)
    body = np.sin(2 * np.pi * 190 * t) * np.exp(-t * 40) * 0.5
    save("hands", (palm + body) * np.minimum(t / 0.0015, 1), 0.5)


if __name__ == "__main__":
    os.makedirs(FOLDER, exist_ok=True)
    for make in (thud, scrape, heartbeat, chime, happy, note, step, scratch, crunch, hands):
        make()
