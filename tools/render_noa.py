"""Offline asset build. Run with piper-tts==1.9.2, ffmpeg and the Noa ONNX path."""
import argparse
import hashlib
import json
from pathlib import Path
import re
import subprocess
import numpy as np
import onnxruntime as ort
from piper_tts import PiperVoice, PiperConfig, SynthesisConfig

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'App/Noa'
RATE = 22050


def checked(path, digest):
    if hashlib.sha256(path.read_bytes()).hexdigest() != digest:
        raise ValueError(f"Unexpected file: {path}")
    return path


def render(voice, ipa):
    parts = []
    for clause in re.findall(r'[^.!?]+[.!?]?', ipa):
        phonemes = list(clause.strip())
        if not phonemes:
            continue
        unknown = set(phonemes) - voice.config.phoneme_id_map.keys()
        if unknown:
            raise ValueError(unknown)
        config = SynthesisConfig(speaker_id=0, length_scale=1.09, noise_scale=.58, noise_w_scale=.65)
        x = voice.phoneme_ids_to_audio(voice.phonemes_to_ids(phonemes), config)
        if not np.isfinite(x).all() or np.max(np.abs(x)) < .001:
            raise ValueError(ipa)
        # Match perceived loudness across short and long lines without clipping.
        active = x[np.abs(x) > .02*np.max(np.abs(x))]
        x *= min(.87/np.max(np.abs(x)), .135/np.sqrt(np.mean(active**2)))
        parts.extend([x, np.zeros(int(RATE*.21))])
    return np.concatenate(parts).astype('<f4')


def main(model, only):
    checked(model, '83b18c0b8fad6ac00fcea5c5bdf3c1fdbec182f9eadad9f97bc423ab4e22be7d')
    cfg = checked(Path(str(model)+'.json'), '109a7a2a0739061510f318d987e81c27ba81ca57c9303444298f712f71b1082c')
    opts = ort.SessionOptions()
    opts.intra_op_num_threads = 2
    opts.inter_op_num_threads = 1
    voice = PiperVoice(ort.InferenceSession(str(model), opts, providers=['CPUExecutionProvider']),
                       PiperConfig.from_dict(json.loads(cfg.read_text())))
    OUT.mkdir(exist_ok=True)
    index = {}
    for i, row in enumerate((ROOT/'tools/noa.tsv').read_text().splitlines(), 1):
        text, ipa = row.split('\t')
        if text in index:
            raise ValueError(text)
        name = f'{i:03d}.m4a'
        if only and i not in only and (OUT/name).exists():
            index[text] = name
            continue
        pcm = render(voice, ipa)
        subprocess.run(['ffmpeg','-v','error','-y','-f','f32le','-ar',str(RATE),'-ac','1',
                        '-i','pipe:0','-threads','1','-c:a','aac','-b:a','64k',str(OUT/name)],
                       input=pcm.tobytes(), check=True, timeout=10)
        index[text] = name
    (OUT/'index.json').write_text(json.dumps(index,ensure_ascii=False,indent=2)+'\n')
    print(f'Built {len(index)} clips')


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('model',type=Path)
    parser.add_argument('--only', nargs='+', type=int)
    args = parser.parse_args()
    main(args.model,args.only)
