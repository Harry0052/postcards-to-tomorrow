"""Renders every sound in assets/audio for Postcards to Tomorrow.

All audio is synthesised from scratch by tools/audiokit.py (no samples, no
third-party recordings), so it is original and reproducible:

    python3 tools/make_audio.py          # needs numpy, scipy, soundfile

Sound effects are 16-bit mono WAV; the music loop is stereo Ogg Vorbis. The
four layers: tap (interface, a postcard picked), success (a postcard sent, the
years going by), failure (a gentle "not yet") and ambience (a slow,
wistful music-box waltz).
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np

import audiokit as ak

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "audio")
KEY = 65  # F4
fx = ak.SFX(key=KEY, voice="epiano", scale="major")
low = ak.SFX(key=KEY - 12, voice="pluck", scale="major")
bell = ak.SFX(key=KEY + 12, voice="bell", scale="major")


def mono(parts):
    return ak._mono(parts)


SOUNDS = {
    "tap": (low.tap(), dict(loud_db=-20)),
    "back": (low.back(), dict(loud_db=-20)),
    "toggle_on": (low.toggle(True), dict(loud_db=-20, max_len=0.25)),
    "toggle_off": (low.toggle(False), dict(loud_db=-20, max_len=0.25)),
    "pick": (low.paper(), dict(loud_db=-20, max_len=0.35)),
    "send": (mono([(low.stamp(), 0.0, 0.0), (fx.pickup(4), 0.12, -3.0), (bell.chime(7), 0.25, -6.0)]), dict(loud_db=-16, max_len=1.2, verb=0.3)),
    "advance": (mono([(fx.chime(0), 0.0, -2.0), (fx.chime(2), 0.35, -3.0), (fx.chime(4), 0.7, -4.0), (fx.chime(7), 1.05, -5.0), (bell.chime(9), 1.5, -6.0)]), dict(loud_db=-17, max_len=2.8, verb=0.45)),
    "nope": (low.error(), dict(loud_db=-22, max_len=0.35)),
}

THEME = dict(
    bpm=78, root=53, mode="major", bars=16, seed=1717, prog=[0, 5, 3, 4, 0, 3, 4, 4],
    reverb=dict(decay=1.5, bright=0.5, wet_db=-11), peak_db=-5.0,
    tracks=[
        dict(type="pad", gain=-28, send=0.5, kw=dict(cutoff=1300.0)),
        dict(type="bass", pattern="half", gain=-17),
        dict(type="arp", inst="bell", pattern="sparse", gain=-23, oct=1, send=0.35),
        dict(type="melody", inst="epiano", style="sing", gain=-19, oct=1, send=0.3),
        dict(type="drums", pattern="bossa", gain=-29),
    ],
)


def main():
    os.makedirs(OUT, exist_ok=True)
    for name, (raw, opts) in SOUNDS.items():
        x = ak.finish_sfx(raw, **opts)
        assert np.isfinite(x).all() and len(x) > 200, name
        ak.save_wav(os.path.join(OUT, name + ".wav"), x)
        st = ak.stats(x)
        print(f"{name:16s} {st['sec']:5.2f} {st['peak_db']:7.1f} {st['rms_db']:7.1f}")
    song = ak.Song(THEME).render()
    assert np.isfinite(song).all()
    ak.save_ogg(os.path.join(OUT, "theme.ogg"), song)
    print("theme", ak.stats(song))


if __name__ == "__main__":
    main()
