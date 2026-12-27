"""Rebuild offline introductory clips with eSpeak NG 1.52, not needed to play.

Entries follow EnglishCatalog.letters. A short neutral vowel provides a release
for voiced consonants (rendered in isolation, eSpeak leaves several silent).
Audition with the family whenever changing the voice or speed.
"""
from array import array
from io import BytesIO
from pathlib import Path
import argparse
import subprocess
import wave

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("--check", action="store_true", help="compare all bundled clips with a fresh render")
args = parser.parse_args()

# Explicit stress keeps short I at /ɪ/. I@ adds a schwa and bare I can become /i/.
sounds = "a/eI b@ k/s d@ E/i: f g@/dZ@ h 'I/aI dZ@ k l@ m@ n@ A:/oU p kw r@ s t V/ju: v w@ ks/z j@ z"
for letter, variants in zip("ABCDEFGHIJKLMNOPQRSTUVWXYZ", sounds.split(), strict=True):
    for index, phone in enumerate(variants.split("/")):
        payload = subprocess.check_output(["espeak-ng", "-s", "125", "-v", "en-us", "--stdout", "[[" + phone + "]]"], timeout=5)
        with wave.open(BytesIO(payload)) as audio:
            samples = array("h", audio.readframes(audio.getnframes()))
            rate = audio.getframerate()
        active = [i for i, sample in enumerate(samples) if abs(sample) > 180]
        assert len(active) > 100
        cutoff = 0.16 if phone.endswith("@") else 0.65
        end = min(active[-1] + int(rate * .05), active[0] + int(rate * cutoff))
        samples = samples[max(0, active[0] - int(rate * .025)):end]
        gain = 24000 / max(map(abs, samples))
        for i, sample in enumerate(samples):
            samples[i] = int(sample * gain * min(1, (len(samples) - i) / (rate * .018)))
        out = Path(__file__).resolve().parents[1] / "App" / "English" / f"phonics-{letter}-{index}.wav"
        if args.check:
            with wave.open(str(out), "rb") as clip:
                if (clip.getparams()[:3] != (1, 2, rate)
                        or clip.readframes(clip.getnframes()) != samples.tobytes()):
                    raise ValueError(f"{out.name} does not match {phone}")
            continue
        with wave.open(str(out),"wb") as audio:
            audio.setparams((1,2,rate,0,"NONE",""))
            audio.writeframes(samples.tobytes())
