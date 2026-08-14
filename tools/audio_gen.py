#!/usr/bin/env python3
"""Procedural chiptune music + SFX generator for Crown of Embers.
Writes 16-bit 44.1kHz mono WAV files into assets/audio/."""

import math
import os
import random
import struct
import wave

SR = 44100
ROOT = os.path.join(os.path.dirname(__file__), "..", "assets", "audio")
MUSIC_DIR = os.path.join(ROOT, "music")
SFX_DIR = os.path.join(ROOT, "sfx")

random.seed(20260814)

# ---------------------------------------------------------------- synth core
def env(n, a, d, s, r):
    """Simple ADSR envelope over n samples: a/d in seconds, sustain 0..1, release."""
    a_n, d_n, r_n = int(a * SR), int(d * SR), int(r * SR)
    out = [0.0] * n
    for i in range(n):
        if i < a_n and a_n > 0:
            out[i] = i / a_n
        elif i < a_n + d_n:
            out[i] = 1.0 - (1.0 - s) * (i - a_n) / max(d_n, 1)
        elif i < n - r_n:
            out[i] = s
        else:
            out[i] = s * max(0.0, (n - i) / max(r_n, 1))
    return out


def osc(waveform, freq, n, phase=0.0):
    out = []
    for i in range(n):
        t = i / SR + phase / (2 * math.pi * freq) if freq else 0.0
        ph = (t * freq) % 1.0
        if waveform == "sine":
            out.append(math.sin(2 * math.pi * ph))
        elif waveform == "square":
            out.append(1.0 if ph < 0.5 else -1.0)
        elif waveform == "tri":
            out.append(4.0 * abs(ph - 0.5) - 1.0)
        elif waveform == "saw":
            out.append(2.0 * ph - 1.0)
    return out


def noise(n, lowpass=0.0):
    out = [random.uniform(-1, 1) for _ in range(n)]
    if lowpass > 0:
        lp = lowpass / (SR / 2)
        prev = 0.0
        for i in range(n):
            prev = prev + lp * (out[i] - prev)
            out[i] = prev
    return out


def tone(waveform, freq, dur, vol=1.0, a=0.005, d=0.05, s=0.8, r=0.05, pitch_slide=0.0):
    n = int(dur * SR)
    e = env(n, a, d, s, r)
    out = [0.0] * n
    phase = 0.0
    for i in range(n):
        f = freq * (1.0 + pitch_slide * i / max(n, 1))
        phase += f / SR
        ph = phase % 1.0
        if waveform == "sine":
            v = math.sin(2 * math.pi * ph)
        elif waveform == "square":
            v = 1.0 if ph < 0.5 else -1.0
        elif waveform == "tri":
            v = 4.0 * abs(ph - 0.5) - 1.0
        else:
            v = 2.0 * ph - 1.0
        out[i] = v * e[i] * vol
    return out


def mix(*tracks, gain=1.0):
    n = max(len(t) for t in tracks)
    out = [0.0] * n
    for t in tracks:
        for i in range(len(t)):
            out[i] += t[i]
    return [min(1.0, max(-1.0, v * gain)) for v in out]


def concat(*tracks):
    out = []
    for t in tracks:
        out.extend(t)
    return out


def silence(dur):
    return [0.0] * int(dur * SR)


def note(waveform, freq, dur, vol=1.0, a=0.005, d=0.05, s=0.8, r=0.05, slide=0.0):
    return tone(waveform, freq, dur, vol, a, d, s, r, slide)


def place(track, sample, start_sec):
    i0 = int(start_sec * SR)
    for i in range(min(len(sample), len(track) - i0)):
        track[i0 + i] += sample[i]


def write_wav(path, samples):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with wave.open(path, "w") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        frames = bytearray()
        for v in samples:
            frames += struct.pack("<h", int(max(-1.0, min(1.0, v)) * 32767))
        w.writeframes(bytes(frames))
    print("wrote", os.path.relpath(path, os.path.join(ROOT, "..")))


NOTE_FREQ = {}
_names = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]
for octv in range(0, 8):
    for i, nm in enumerate(_names):
        NOTE_FREQ[f"{nm}{octv}"] = 440.0 * 2 ** ((octv - 4) + (i - 9) / 12)


def freq(nm):
    return NOTE_FREQ[nm]


# ------------------------------------------------------------------- SFX
def sfx_jump():
    return tone("square", 320, 0.16, 0.5, a=0.005, d=0.1, s=0.5, r=0.05, pitch_slide=1.1)


def sfx_land():
    return mix(note("sine", 140, 0.09, 0.7, a=0.001, d=0.05, s=0.3, r=0.03),
               noise(int(0.06 * SR), 400), gain=0.9)


def sfx_gem():
    return mix(note("square", freq("E6"), 0.09, 0.4, r=0.03),
               note("square", freq("B6"), 0.14, 0.4, a=0.06, r=0.05), gain=0.8)


def sfx_heart():
    return concat(
        note("tri", freq("C5"), 0.1, 0.6, r=0.03),
        note("tri", freq("E5"), 0.1, 0.6, r=0.03),
        note("tri", freq("G5"), 0.2, 0.7, r=0.1),
    )


def sfx_stomp():
    return mix(note("sine", 180, 0.12, 0.9, a=0.002, d=0.1, s=0.2, r=0.02, slide=-0.4),
               noise(int(0.05 * SR), 800), gain=0.9)


def sfx_enemy_die():
    return tone("square", 520, 0.22, 0.45, a=0.005, d=0.15, s=0.4, r=0.06, pitch_slide=-0.8)


def sfx_hurt():
    return tone("saw", 300, 0.25, 0.5, a=0.005, d=0.1, s=0.6, r=0.1, pitch_slide=-0.5)


def sfx_checkpoint():
    return concat(
        note("tri", freq("G4"), 0.12, 0.6, r=0.04),
        note("tri", freq("C5"), 0.12, 0.6, r=0.04),
        note("tri", freq("E5"), 0.12, 0.6, r=0.04),
        note("tri", freq("G5"), 0.3, 0.7, r=0.15),
    )


def sfx_fireball():
    return tone("saw", 900, 0.3, 0.35, a=0.01, d=0.2, s=0.5, r=0.08, pitch_slide=-0.7)


def sfx_explode():
    return mix(note("sine", 120, 0.3, 1.0, a=0.001, d=0.2, s=0.4, r=0.1, slide=-0.3),
               noise(int(0.25 * SR), 300), gain=1.0)


def sfx_boss_roar():
    return mix(note("saw", 90, 0.8, 0.9, a=0.05, d=0.4, s=0.7, r=0.25, slide=0.25),
               noise(int(0.6 * SR), 500), gain=0.8)


def sfx_click():
    return tone("square", 1800, 0.05, 0.3, a=0.001, d=0.02, s=0.2, r=0.02)


def sfx_level_complete():
    return concat(
        note("square", freq("C5"), 0.14, 0.5, r=0.03),
        note("square", freq("E5"), 0.14, 0.5, r=0.03),
        note("square", freq("G5"), 0.14, 0.5, r=0.03),
        note("square", freq("C6"), 0.4, 0.6, r=0.15),
    )


def sfx_door():
    return mix(note("sine", 90, 0.35, 0.9, a=0.05, d=0.2, s=0.6, r=0.1, slide=-0.15),
               noise(int(0.2 * SR), 200), gain=0.8)


def sfx_death():
    return concat(
        note("saw", 400, 0.2, 0.5, r=0.05, slide=-0.3),
        note("saw", 280, 0.2, 0.5, r=0.05, slide=-0.3),
        note("saw", 180, 0.35, 0.6, r=0.2, slide=-0.4),
    )


def sfx_crusher():
    return mix(note("square", 220, 0.12, 0.7, a=0.001, d=0.08, s=0.4, r=0.03, slide=-0.2),
               noise(int(0.1 * SR), 1200), gain=0.8)


def sfx_splash():
    return mix(noise(int(0.4 * SR), 900),
               note("sine", 300, 0.35, 0.4, a=0.02, d=0.25, s=0.3, r=0.1, slide=-0.6), gain=0.8)


def sfx_win():
    return concat(
        note("square", freq("C5"), 0.12, 0.5, r=0.03),
        note("square", freq("E5"), 0.12, 0.5, r=0.03),
        note("square", freq("G5"), 0.12, 0.5, r=0.03),
        note("square", freq("C6"), 0.12, 0.5, r=0.03),
        note("square", freq("E6"), 0.5, 0.6, r=0.2),
    )


SFX = {
    "jump": sfx_jump, "land": sfx_land, "gem": sfx_gem, "heart": sfx_heart,
    "stomp": sfx_stomp, "enemy_die": sfx_enemy_die, "hurt": sfx_hurt,
    "checkpoint": sfx_checkpoint, "fireball": sfx_fireball, "explode": sfx_explode,
    "boss_roar": sfx_boss_roar, "click": sfx_click, "level_complete": sfx_level_complete,
    "door": sfx_door, "death": sfx_death, "crusher": sfx_crusher,
    "splash": sfx_splash, "win": sfx_win,
}


def gen_sfx():
    for name, fn in SFX.items():
        write_wav(os.path.join(SFX_DIR, name + ".wav"), fn())


# ------------------------------------------------------------------- MUSIC
def sequence(events, bpm):
    """events: list of (start_seconds, dur_seconds, freq, wave, vol)."""
    total = max(e[0] + e[1] for e in events) + 2.0
    track = silence(total)
    for ev in events:
        sb, db, f, wv, vol = ev
        sample = note(wv, f, db, vol, a=0.004, d=0.06, s=0.7, r=0.05)
        place(track, sample, sb)
    return track


def music_menu():
    bpm = 96
    beat = 60.0 / bpm
    evs = []
    chords = [
        [freq("C4"), freq("E4"), freq("G4")],
        [freq("A3"), freq("C4"), freq("E4")],
        [freq("F3"), freq("A3"), freq("C4")],
        [freq("G3"), freq("B3"), freq("D4")],
    ]
    for bar in range(4):
        chord = chords[bar % 4]
        for i, f in enumerate(chord):
            evs.append((bar * 4 * beat, 4 * beat, f, "tri", 0.5))
        arp = chord * 3
        for i in range(8):
            evs.append((bar * 4 * beat + i * 0.5 * beat, 0.42 * beat, arp[i] * 2, "square", 0.22))
    return sequence(evs, bpm)


def music_level1():
    bpm = 118
    beat = 60.0 / bpm
    evs = []
    melody = [
        ("E5", 0.5), ("G5", 0.5), ("A5", 1.0), ("G5", 0.5), ("E5", 0.5),
        ("C5", 1.5), ("D5", 0.5), ("E5", 1.0), ("G5", 1.0),
        ("A5", 0.5), ("G5", 0.5), ("E5", 1.0), ("D5", 0.5), ("C5", 0.5),
        ("D5", 2.0), ("E5", 0.5), ("G5", 0.5), ("A5", 1.0), ("G5", 0.5), ("E5", 0.5),
        ("C5", 1.0), ("D5", 0.5), ("E5", 0.5), ("G5", 1.0), ("A5", 1.0),
        ("G5", 0.5), ("E5", 0.5), ("D5", 1.0), ("C5", 1.0), ("C5", 2.0),
    ]
    bass = [
        ("C3", 4), ("A2", 4), ("F2", 4), ("G2", 4),
        ("C3", 4), ("A2", 4), ("F2", 4), ("G2", 4),
    ]
    t = 0.0
    for nm, d in melody:
        evs.append((t * beat, d * beat, freq(nm), "square", 0.3))
        t += d
    t = 0.0
    for nm, d in bass:
        evs.append((t * beat, d * beat, freq(nm), "tri", 0.5))
        t += d
    return sequence(evs, bpm)


def music_level2():
    bpm = 104
    beat = 60.0 / bpm
    evs = []
    melody = [
        ("A4", 1.0), ("C5", 0.5), ("D5", 0.5), ("E5", 1.0), ("D5", 1.0),
        ("C5", 1.0), ("A4", 1.0), ("G4", 1.0), ("A4", 2.0),
        ("F4", 1.0), ("A4", 0.5), ("C5", 0.5), ("D5", 1.0), ("C5", 1.0),
        ("B4", 1.0), ("G4", 1.0), ("A4", 2.0),
        ("A4", 1.0), ("C5", 0.5), ("D5", 0.5), ("E5", 1.0), ("F5", 1.0),
        ("E5", 1.0), ("D5", 0.5), ("C5", 0.5), ("D5", 2.0),
        ("G4", 1.0), ("A4", 1.0), ("B4", 1.0), ("C5", 1.0), ("A4", 2.0),
    ]
    bass = [
        ("A2", 4), ("F2", 4), ("G2", 4), ("E2", 4),
        ("A2", 4), ("F2", 4), ("G2", 4), ("E2", 4),
    ]
    t = 0.0
    for nm, d in melody:
        evs.append((t * beat, d * beat, freq(nm), "tri", 0.34))
        t += d
    t = 0.0
    for nm, d in bass:
        evs.append((t * beat, d * beat, freq(nm), "sine", 0.55))
        t += d
    return sequence(evs, bpm)


def music_level3():
    bpm = 142
    beat = 60.0 / bpm
    evs = []
    riff = ["A3", "A3", "C4", "A3", "D4", "A3", "E4", "G3"]
    t = 0.0
    for bar in range(8):
        for i, nm in enumerate(riff):
            st = (bar * 4 + i * 0.5) * beat
            evs.append((st, 0.48 * beat, freq(nm), "saw", 0.3))
            if i % 2 == 0:
                evs.append((st, 0.48 * beat, freq(nm) / 2, "tri", 0.5))
            t += 0.5 * beat
    return sequence(evs, bpm)


def music_level4():
    bpm = 112
    beat = 60.0 / bpm
    evs = []
    bass = [("D2", 2), ("D2", 2), ("A1", 2), ("A1", 2), ("A#1", 2), ("A#1", 2), ("A1", 4),
            ("D2", 2), ("D2", 2), ("A1", 2), ("A1", 2), ("A#1", 2), ("C2", 2), ("D2", 4)]
    t = 0.0
    for nm, d in bass:
        evs.append((t * beat, d * beat, freq(nm), "sine", 0.6))
        evs.append((t * beat, d * beat, freq(nm) * 2, "square", 0.12))
        t += d
    top = [("F5", 3), ("E5", 1), ("D5", 3), ("C5", 1), ("A#4", 2), ("A4", 2), ("G4", 4),
           ("F5", 3), ("E5", 1), ("G5", 2), ("F5", 2), ("E5", 4)]
    t = 0.0
    for nm, d in top:
        evs.append((t * beat, d * beat, freq(nm), "tri", 0.3))
        t += d
    return sequence(evs, bpm)


def music_boss():
    bpm = 156
    beat = 60.0 / bpm
    evs = []
    bass = ["E2", "E2", "E2", "G2", "E2", "E2", "E2", "A#1", "E2", "E2", "G2", "E2", "C2", "B1", "E2", "E2"]
    t = 0.0
    for nm in bass:
        evs.append((t * beat, 0.95 * beat, freq(nm), "saw", 0.42))
        evs.append((t * beat, 0.45 * beat, freq(nm) * 2, "square", 0.16))
        t += 1.0
    stab = ["E5", "G5", "B5", "E6"]
    for i in range(4):
        evs.append((i * 4 * beat, 0.24 * beat, freq(stab[i]), "square", 0.3))
        evs.append((i * 4 * beat + 0.5 * beat, 0.24 * beat, freq(stab[i]), "square", 0.3))
    return sequence(evs, bpm)


def music_win():
    return concat(
        note("square", freq("C5"), 0.16, 0.5, r=0.03),
        note("square", freq("E5"), 0.16, 0.5, r=0.03),
        note("square", freq("G5"), 0.16, 0.5, r=0.03),
        note("square", freq("C6"), 0.16, 0.5, r=0.03),
        note("square", freq("E6"), 0.6, 0.6, r=0.2),
        note("tri", freq("C4"), 1.4, 0.5, r=0.4),
    )


MUSIC = {
    "menu": music_menu,
    "level1_grass": music_level1,
    "level2_cave": music_level2,
    "level3_foundry": music_level3,
    "level4_keep": music_level4,
    "boss": music_boss,
    "win": music_win,
}


def gen_music():
    for name, fn in MUSIC.items():
        write_wav(os.path.join(MUSIC_DIR, name + ".wav"), fn())


if __name__ == "__main__":
    os.makedirs(MUSIC_DIR, exist_ok=True)
    os.makedirs(SFX_DIR, exist_ok=True)
    gen_sfx()
    gen_music()
    print("audio done")
