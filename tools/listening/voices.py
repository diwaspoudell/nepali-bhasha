"""Recordings of every line the learner says, made by computer voices, for
trying the listening on. Nothing here is committed: no sound, no voice, no
model. They go in the folder given, with a manifest.json saying what each
recording is.

python3 tools/listening/voices.py <folder> [--only N]

Needs piper-tts and numpy. The voices are fetched into <folder>/voices-model
the first time: Piper's ne_NP-google-medium (speakers 0, 2, 5, 8, 11, 16, at
normal speed and 1.3 times slower) and four English voices, two American and
two British, reading the line's romanisation. That stands in for a strong
English accent; computer voices aren't learners. Each recording is made in
quiet, and once more with three other recordings of other lines behind it,
10 dB softer, with 0.3 s of silence on both ends. 16 kHz, as the model wants.
Running it again only makes what is missing."""
import hashlib, json, pathlib, sys, wave
from multiprocessing import Pool

import numpy as np

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import lines as course_lines

RATE = 16000
SPEAKERS = [0, 2, 5, 8, 11, 16]
ENGLISH = ["en_US-amy-medium", "en_US-lessac-medium",
           "en_GB-alan-medium", "en_GB-jenny_dioco-medium"]
NEPALI = "ne_NP-google-medium"


def respell(ro):
    """The romanisation spelled so an English voice reads it sensibly:
    ā as aa, ī as ee, ū as oo, ṭ as t, ḍ as d, ṣ as sh, chh as ch, and a
    tilde (a nasal vowel) as n after the vowel."""
    ro = ro.replace("chh", "ch")
    marked = {"ā": "aa", "ī": "ee", "ū": "oo", "ṭ": "t", "ḍ": "d", "ṣ": "sh",
              "ẽ": "en", "ã": "aan", "ũ": "un", "ĩ": "een", "\u0303": "n"}
    return "".join(marked.get(c, c) for c in ro)


def _resample(x, rate):
    if rate == RATE:
        return x.astype(np.float32)
    n = int(round(len(x) * RATE / rate))
    spectrum = np.fft.rfft(x)
    out = np.zeros(n // 2 + 1, dtype=complex)
    keep = min(len(spectrum), len(out))
    out[:keep] = spectrum[:keep]
    return (np.fft.irfft(out, n) * n / len(x)).astype(np.float32)


def _write(path, x):
    path.parent.mkdir(parents=True, exist_ok=True)
    pcm = np.clip(np.round(x * 32767), -32768, 32767).astype("<i2")
    with wave.open(str(path), "wb") as wav:
        wav.setnchannels(1)
        wav.setsampwidth(2)
        wav.setframerate(RATE)
        wav.writeframes(pcm.tobytes())


def _read(path):
    with wave.open(str(path), "rb") as wav:
        return np.frombuffer(wav.readframes(wav.getnframes()), dtype="<i2").astype(np.float32) / 32768


def _seed(text):
    return int(hashlib.sha256(text.encode("utf-8")).hexdigest()[:8], 16) % (2 ** 31)


def _synth(job):
    """One voice saying its lines in quiet. Returns the recordings made."""
    folder, voice_name, texts = job
    try:
        from piper_tts import PiperVoice
        from piper_tts.config import SynthesisConfig
    except ImportError:
        from piper import PiperVoice
        from piper.config import SynthesisConfig
    voice = PiperVoice.load(str(pathlib.Path(folder) / "voices-model" / f"{voice_name}.onnx"))
    made = []
    for text, speaker, speed, path in texts:
        path = pathlib.Path(path)
        if not path.exists():
            np.random.seed(_seed(path.name + text))
            chunks = list(voice.synthesize(
                text, SynthesisConfig(speaker_id=speaker, length_scale=speed)))
            x = np.concatenate([c.audio_float_array for c in chunks])
            x = _resample(x, chunks[0].sample_rate)
            silence = np.zeros(int(0.3 * RATE), dtype=np.float32)
            _write(path, np.concatenate([silence, x, silence]))
        made.append(str(path))
    return made


def _loud(job):
    """The same recording with three other lines behind it, 10 dB softer.
    The silence on both ends stays silent."""
    quiet_path, loud_path, behind_paths = job
    quiet_path, loud_path = pathlib.Path(quiet_path), pathlib.Path(loud_path)
    if loud_path.exists():
        return str(loud_path)
    x = _read(quiet_path)
    pad = int(0.3 * RATE)
    speech = x[pad:-pad] if len(x) > 2 * pad else x
    behind = np.zeros(len(speech), dtype=np.float32)
    for i, path in enumerate(behind_paths):
        other = _read(path)
        other = other[pad:-pad] if len(other) > 2 * pad else other
        if len(other) == 0:
            continue
        start = (i * 7919) % len(other)
        tiled = np.tile(np.roll(other, -start), len(speech) // len(other) + 1)[:len(speech)]
        behind += tiled
    rms = lambda v: float(np.sqrt((v.astype(np.float64) ** 2).mean())) or 1.0
    behind *= (rms(speech) / (10 ** (10 / 20))) / rms(behind)
    mixed = speech + behind
    peak = float(np.abs(mixed).max())
    if peak > 0.99:
        mixed *= 0.99 / peak
    _write(loud_path, np.concatenate([np.zeros(pad, np.float32), mixed,
                                      np.zeros(pad, np.float32)]))
    return str(loud_path)


def main():
    folder = pathlib.Path(sys.argv[1])
    only = int(sys.argv[sys.argv.index("--only") + 1]) if "--only" in sys.argv else None
    folder.mkdir(parents=True, exist_ok=True)
    try:
        from piper_tts.download_voices import download_voice
    except ImportError:
        from piper.download_voices import download_voice
    for name in [NEPALI] + ENGLISH:
        if not (folder / "voices-model" / f"{name}.onnx").exists():
            download_voice(name, folder / "voices-model")

    lines = course_lines.unique()
    if only:
        lines = lines[:only]
    recordings, jobs = [], {}
    for i, line in enumerate(lines):
        for speaker in SPEAKERS:
            for speed, speed_name in [(1.0, "normal"), (1.3, "slow")]:
                name = f"{i:04d}-nepali-s{speaker}-{speed_name}"
                recordings.append({"file": f"recordings/{name}-quiet.wav", "line": i,
                                   "ne": line["ne"], "voice": "nepali",
                                   "speaker": speaker, "speed": speed_name, "loud": False})
                jobs.setdefault((NEPALI, speaker, speed_name), []).append(
                    (line["ne"], speaker, speed,
                     str(folder / "recordings" / f"{name}-quiet.wav")))
        for voice_name in ENGLISH:
            short = voice_name.split("-")[1]
            name = f"{i:04d}-english-{short}"
            recordings.append({"file": f"recordings/{name}-quiet.wav", "line": i,
                               "ne": line["ne"], "voice": "english",
                               "speaker": voice_name, "speed": "normal", "loud": False})
            jobs.setdefault((voice_name,), []).append(
                (respell(line["ro"]), None, 1.0,
                 str(folder / "recordings" / f"{name}-quiet.wav")))

    with Pool(4) as pool:
        for made in pool.imap_unordered(_synth, [(str(folder), name[0], texts)
                                                 for name, texts in jobs.items()]):
            print(f"quiet: {len(made)} recordings", flush=True)

    # each one again, with three other lines behind it in the same voice
    by_voice = {}
    for rec in recordings:
        by_voice.setdefault((rec["voice"], str(rec["speaker"]), rec["speed"]), {})[rec["line"]] = rec
    loud_jobs, loud_recordings = [], []
    for rec in recordings:
        peers = by_voice[(rec["voice"], str(rec["speaker"]), rec["speed"])]
        behind = [str(folder / peers[(rec["line"] + step) % len(lines)]["file"])
                  for step in (37, 91, 149) if (rec["line"] + step) % len(lines) != rec["line"]]
        loud = dict(rec, file=rec["file"].replace("-quiet.wav", "-loud.wav"), loud=True)
        loud_recordings.append(loud)
        loud_jobs.append((str(folder / rec["file"]), str(folder / loud["file"]), behind))
    with Pool(4) as pool:
        for _ in pool.imap_unordered(_loud, loud_jobs, chunksize=64):
            pass
    recordings += loud_recordings
    recordings.sort(key=lambda r: (r["line"], r["voice"], str(r["speaker"]),
                                   r["speed"], r["loud"]))
    manifest = {"lines": lines, "recordings": recordings,
                "respelling": "ā aa, ī ee, ū oo, ṭ t, ḍ d, ṣ sh, chh ch, tilde n"}
    (folder / "manifest.json").write_text(
        json.dumps(manifest, ensure_ascii=False, indent=1), encoding="utf-8")
    print(f"{len(lines)} lines, {len(recordings)} recordings in {folder}")


if __name__ == "__main__":
    main()
