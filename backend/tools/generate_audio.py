# -*- coding: utf-8 -*-
import math
import os
import random
import struct
import wave

SAMPLE_RATE = 22050

def write_wav(path, samples):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with wave.open(path, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SAMPLE_RATE)
        frames = bytearray()
        for s in samples:
            clamped = max(-0.98, min(0.98, s))
            frames += struct.pack("<h", int(clamped * 32767))
        wf.writeframes(bytes(frames))
    print(f"[AUDIO] {path} ({len(samples)/SAMPLE_RATE:.2f}s)")

def note_freq(midi_note):
    return 440.0 * (2.0 ** ((midi_note - 69) / 12.0))

def synth_tone(freq, dur, vol=0.4, wave_type="sine", decay=2.5):
    n = int(SAMPLE_RATE * dur)
    out = []
    for i in range(n):
        t = i / SAMPLE_RATE
        env = math.exp(-decay * t) * min(1.0, t / 0.008) * min(1.0, (dur - t) / 0.015)
        phase = 2.0 * math.pi * freq * t
        if wave_type == "sine":
            val = math.sin(phase)
        elif wave_type == "tri":
            val = (2.0 / math.pi) * math.asin(math.sin(phase))
        elif wave_type == "square":
            val = 0.65 * (1.0 if math.sin(phase) >= 0 else -1.0) + 0.35 * math.sin(phase * 2.0)
        else:
            val = math.sin(phase) + 0.4 * math.sin(phase * 2.0) + 0.2 * math.sin(phase * 3.0)
        out.append(val * env * vol)
    return out

def concat_seq(parts):
    res = []
    for p in parts:
        res.extend(p)
    return res

def mix_tracks(tracks):
    length = max(len(t) for t in tracks)
    out = [0.0] * length
    for tr in tracks:
        for i, v in enumerate(tr):
            out[i] += v
    return out

def build_bgm_loop(notes_midi, step_dur, wave_type="bright", bass_offset=-24):
    melody = []
    bass = []
    for idx, m in enumerate(notes_midi):
        if m is None:
            melody.extend([0.0] * int(SAMPLE_RATE * step_dur))
            bass.extend([0.0] * int(SAMPLE_RATE * step_dur))
        else:
            melody.extend(synth_tone(note_freq(m), step_dur, 0.24, wave_type, 3.2))
            if idx % 2 == 0:
                bass.extend(synth_tone(note_freq(m + bass_offset), step_dur * 1.9, 0.20, "tri", 1.8))
    # Pad bass to match length
    if len(bass) < len(melody):
        bass.extend([0.0] * (len(melody) - len(bass)))
    return mix_tracks([melody, bass[:len(melody)]])

def main():
    root = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
    audio_dir = os.path.join(root, "godot_project", "assets", "audio")
    bgm_dir = os.path.join(audio_dir, "bgm")
    sfx_dir = os.path.join(audio_dir, "sfx")

    # 1. BGM Menu (upbeat TV show groove in C major / Mixolydian)
    menu_notes = [
        60, 64, 67, 72, 71, 67, 64, 67,
        62, 65, 69, 74, 72, 69, 65, 69,
        64, 67, 71, 76, 74, 71, 67, 71,
        67, 71, 74, 79, 76, 74, 72, 67,
    ]
    write_wav(os.path.join(bgm_dir, "bgm_menu.wav"), build_bgm_loop(menu_notes, 0.22, "bright"))

    # 2. BGM Stage (energetic quiz pulse)
    stage_notes = [
        60, None, 60, 67, 63, None, 65, 67,
        60, None, 60, 70, 67, 65, 63, 60,
        58, None, 58, 65, 62, None, 63, 65,
        67, 67, 70, 72, 74, 72, 70, 67,
    ]
    write_wav(os.path.join(bgm_dir, "bgm_stage.wav"), build_bgm_loop(stage_notes, 0.19, "tri"))

    # 3. BGM Podium (triumphant celebratory loop)
    podium_notes = [
        72, 72, 76, 79, 76, 79, 84, None,
        74, 74, 77, 81, 79, 77, 76, None,
        72, 76, 79, 84, 83, 81, 79, 76,
        74, 77, 79, 83, 84, None, 84, None,
    ]
    write_wav(os.path.join(bgm_dir, "bgm_podium.wav"), build_bgm_loop(podium_notes, 0.20, "bright"))

    # SFX
    write_wav(os.path.join(sfx_dir, "sfx_click.wav"), synth_tone(880, 0.07, 0.35, "sine", 24.0))
    write_wav(os.path.join(sfx_dir, "sfx_tick.wav"), synth_tone(1120, 0.08, 0.42, "square", 28.0))
    write_wav(os.path.join(sfx_dir, "sfx_answer_lock.wav"), concat_seq([
        synth_tone(523.25, 0.07, 0.35, "bright", 12.0),
        synth_tone(783.99, 0.11, 0.38, "bright", 10.0),
    ]))
    write_wav(os.path.join(sfx_dir, "sfx_round_start.wav"), concat_seq([
        synth_tone(523.25, 0.09, 0.4, "bright", 6.0),
        synth_tone(659.25, 0.09, 0.4, "bright", 6.0),
        synth_tone(783.99, 0.09, 0.4, "bright", 6.0),
        synth_tone(1046.5, 0.22, 0.45, "bright", 4.0),
    ]))
    write_wav(os.path.join(sfx_dir, "sfx_correct.wav"), concat_seq([
        synth_tone(659.25, 0.09, 0.45, "bright", 6.0),
        synth_tone(783.99, 0.09, 0.45, "bright", 6.0),
        synth_tone(1046.50, 0.28, 0.50, "bright", 3.5),
    ]))
    write_wav(os.path.join(sfx_dir, "sfx_wrong.wav"), concat_seq([
        synth_tone(311.13, 0.16, 0.42, "square", 5.0),
        synth_tone(233.08, 0.28, 0.42, "square", 4.0),
    ]))
    write_wav(os.path.join(sfx_dir, "sfx_victory.wav"), concat_seq([
        synth_tone(523.25, 0.11, 0.45, "bright", 4.0),
        synth_tone(659.25, 0.11, 0.45, "bright", 4.0),
        synth_tone(783.99, 0.11, 0.45, "bright", 4.0),
        synth_tone(1046.50, 0.18, 0.50, "bright", 3.0),
        synth_tone(1318.51, 0.38, 0.50, "bright", 2.5),
    ]))
    write_wav(os.path.join(sfx_dir, "sfx_lifeline.wav"), concat_seq([
        synth_tone(587.33, 0.08, 0.38, "sine", 8.0),
        synth_tone(880.00, 0.08, 0.38, "sine", 8.0),
        synth_tone(1174.66, 0.16, 0.42, "sine", 6.0),
    ]))
    write_wav(os.path.join(sfx_dir, "sfx_surprise.wav"), concat_seq([
        synth_tone(440.0, 0.08, 0.4, "bright", 9.0),
        synth_tone(932.33, 0.18, 0.45, "bright", 6.0),
    ]))

    # 4. BGM Blitz (fast adrenaline loop)
    blitz_notes = [
        64, 67, 71, 76, 74, 71, 69, 67,
        64, 67, 72, 76, 74, 72, 71, 67,
        62, 65, 69, 74, 72, 69, 67, 65,
        67, 71, 74, 79, 76, 74, 72, 71,
    ]
    write_wav(os.path.join(bgm_dir, "bgm_blitz.wav"), build_bgm_loop(blitz_notes, 0.135, "bright"))

    # 5. SFX Applause (filtered crowd burst)
    rng = random.Random(42)
    app_dur = 1.65
    app_n = int(SAMPLE_RATE * app_dur)
    app_samples = []
    lp = 0.0
    for i in range(app_n):
        t = i / SAMPLE_RATE
        env = min(1.0, t / 0.12) * math.exp(-1.55 * max(0.0, t - 0.18))
        clap_mod = 0.72 + 0.28 * math.sin(2.0 * math.pi * 11.5 * t) * math.cos(2.0 * math.pi * 7.3 * t)
        white = rng.uniform(-1.0, 1.0)
        lp = lp * 0.78 + white * 0.22
        hp_tex = (white - lp) * 0.65 + lp * 0.45
        app_samples.append(hp_tex * env * clap_mod * 0.55)
    write_wav(os.path.join(sfx_dir, "sfx_applause.wav"), app_samples)

    # 6. SFX Crowd Aww (playful descending groan)
    aww_dur = 0.85
    aww_n = int(SAMPLE_RATE * aww_dur)
    aww_samples = []
    for i in range(aww_n):
        t = i / SAMPLE_RATE
        env = min(1.0, t / 0.08) * math.exp(-2.1 * max(0.0, t - 0.15))
        f1 = 295.0 * (0.72 ** (t / aww_dur))
        f2 = f1 * 1.24
        val = 0.55 * math.sin(2.0 * math.pi * f1 * t) + 0.45 * math.sin(2.0 * math.pi * f2 * t)
        aww_samples.append(val * env * 0.36)
    write_wav(os.path.join(sfx_dir, "sfx_crowd_aww.wav"), aww_samples)

    # 7. SFX Intro (crisp TV game show launch fanfare, zero click/cut)
    intro_lead = concat_seq([
        synth_tone(523.25, 0.11, 0.38, "bright", 5.5),
        synth_tone(659.25, 0.11, 0.38, "bright", 5.5),
        synth_tone(783.99, 0.11, 0.40, "bright", 5.0),
        synth_tone(1046.50, 0.85, 0.42, "bright", 2.4),
    ])
    intro_harm = concat_seq([
        synth_tone(261.63, 0.33, 0.28, "tri", 2.5),
        synth_tone(523.25, 0.85, 0.30, "tri", 2.2),
    ])
    intro_pad = [0.0] * max(len(intro_lead), len(intro_harm))
    intro_mix = mix_tracks([
        intro_lead + [0.0] * (len(intro_pad) - len(intro_lead)),
        intro_harm + [0.0] * (len(intro_pad) - len(intro_harm)),
    ])
    # Smooth end tail to prevent any pop
    tail_n = min(len(intro_mix), int(SAMPLE_RATE * 0.06))
    for k in range(tail_n):
        intro_mix[len(intro_mix) - 1 - k] *= (k / float(max(tail_n, 1)))
    write_wav(os.path.join(sfx_dir, "sfx_intro.wav"), intro_mix)

if __name__ == "__main__":
    main()
