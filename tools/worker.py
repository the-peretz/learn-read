"""Single-request offline Hebrew reading worker. Audio lives only in memory."""
import base64
import json
import os
from pathlib import Path
import sys

for var in ("OMP_NUM_THREADS", "OMP_THREAD_LIMIT", "OPENBLAS_NUM_THREADS",
            "VECLIB_MAXIMUM_THREADS", "MKL_NUM_THREADS"):
    os.environ[var] = "2"

if "--app-runtime" in sys.argv:
    # Isolated Python skips the script directory. Only add the packaged helpers.
    sys.path.insert(0, str(Path(__file__).resolve().parent))
    ROOT = Path(sys.prefix)
else:
    ROOT = Path(__file__).resolve().parents[1] / ".local-reading"


def emit(**result):
    print(json.dumps(result, ensure_ascii=False), flush=True)


def point(text):
    import nakdimon
    from nakdimon.runtime import Diacritizer, ModelCard
    import onnxruntime as ort

    options = ort.SessionOptions()
    options.intra_op_num_threads = 2
    options.inter_op_num_threads = 1
    path = nakdimon.default_model_path()
    session = ort.InferenceSession(str(path), options, providers=["CPUExecutionProvider"])
    return Diacritizer.from_session(session, ModelCard.load(path)).diacritize(text)


def ocr(path):
    from PIL import Image, ImageOps
    import tesserocr

    with Image.open(path) as image, tesserocr.PyTessBaseAPI(
        path=str(ROOT), lang="heb", psm=tesserocr.PSM.SINGLE_BLOCK
    ) as engine:
        image.thumbnail((4096, 4096))
        engine.SetImage(ImageOps.exif_transpose(image).convert("RGB"))
        return engine.GetUTF8Text().strip()


def load_whisper():
    from pywhispercpp.model import Model

    path = ROOT / "whisper.bin"
    if not path.is_file():
        raise FileNotFoundError
    return Model(str(path), n_threads=2, language="he", no_context=True,
                  print_progress=False, print_realtime=False, temperature_inc=0,
                  redirect_whispercpp_logs_to=None)


def whisper(audio, model=None):
    model = model or load_whisper()
    return " ".join(segment.text.strip() for segment in model.transcribe(audio)).strip()


def quality(audio):
    """Conservative signal checks, not a pronunciation score. Frames are 20 ms."""
    import numpy as np
    frames = audio[:audio.size // 320 * 320].reshape(-1, 320)
    if not len(frames):
        return "silence"
    if not np.isfinite(frames).all():
        return "invalid"
    x = frames - frames.mean(axis=1, keepdims=True)
    power = np.mean(x*x, axis=1)
    rms = np.sqrt(power)
    if rms.max() < .0001:
        return "silence"
    if len(frames) < 4:
        return "short"
    # Ignore isolated full-scale peaks. Count saturation in active frames only.
    active = rms > .004
    if not active.any():
        return "quiet"
    saturated = (np.abs(frames[active]) >= .995).sum(axis=1)
    if (saturated >= 8).sum() >= 2 and saturated.mean() >= 3.2:
        return "clipped"
    covariance = np.mean(x[:, 1:] * x[:, :-1], axis=1)
    correlated = covariance > .35 * power
    if active.sum() < 4:
        return "short"
    if (active & correlated).sum() < 2:
        return "noise"
    # Estimate background anew from quiet frames, never assume the first
    # frames are silence. A sustained vowel can start immediately.
    floor = np.percentile(rms, 15)
    if len(frames) >= 30 and floor > .006:
        strong = np.mean(np.partition(rms, -4)[-4:])
        if strong < floor * 2 and (correlated.mean() < .6 or len(frames) >= 100):
            return "noise"
    return "ok"


def has_voice(audio):
    return quality(audio) == "ok"


def clip_letter(audio):
    """Keep onset and tail, adapting to moderate background between attempts."""
    import numpy as np
    frames = audio[:audio.size // 320 * 320].reshape(-1, 320)
    if not len(frames):
        return audio
    rms = frames.std(axis=1)
    threshold = max(.003, min(np.percentile(rms, 15)*2, rms.max()*.15))
    active = np.flatnonzero(rms > threshold)
    if not active.size:
        return audio
    return audio[max(0, active[0]-6)*320:(active[-1]+9)*320]


def recognize(message, model=None):
    import numpy as np
    import sherpa_onnx

    def decode(data):
        return np.frombuffer(base64.b64decode(data, validate=True), "<i2").astype(np.float32) / 32768

    recognizer = sherpa_onnx.OnlineRecognizer.from_transducer(
        tokens=str(ROOT / "tokens.txt"), num_threads=2,
        encoder=str(ROOT / "encoder.int8.onnx"),
        decoder=str(ROOT / "decoder.int8.onnx"),
        joiner=str(ROOT / "joiner.int8.onnx"),
    )
    stream = recognizer.create_stream()
    if model is None and "--letter" in sys.argv:
        try:
            model = load_whisper()
        except Exception:
            pass  # Retry at submission. Primary recognition remains available.
    chunks = []
    previous = ""
    while True:
        if "pcm" in message:
            samples = decode(message["pcm"])
            chunks.append(samples)
            stream.accept_waveform(16000, samples)
        if message.get("end"):
            stream.accept_waveform(16000, np.zeros(32000, dtype=np.float32))
            stream.input_finished()
        while recognizer.is_ready(stream):
            recognizer.decode_stream(stream)
        text = recognizer.get_result(stream).strip()
        if message.get("end"):
            break
        if text and text != previous:
            emit(partial=text)
            previous = text
        message = json.loads(sys.stdin.readline())

    audio = np.concatenate(chunks) if chunks else np.empty(0, dtype=np.float32)
    status = quality(audio)
    voiced = status == "ok"
    if voiced and "--letter" in sys.argv:
        audio = clip_letter(audio)
    result = {"quality": status, "final": text if voiced else "", "voice": "yes" if voiced else "no"}
    # Rescue a missing primary transcript on the same valid recording.
    if message.get("second") or (voiced and not text):
        try:
            result["second"] = whisper(audio, model) if voiced else ""
        except Exception:
            pass  # Missing second evidence is unresolved, never approval.
    for field, key in (("reference", "sound"), ("nameReference", "nameSound")):
        if not voiced or not message.get(field):
            continue
        try:
            import acoustic
            result[key] = acoustic.compare(audio, decode(message[field]))
        except Exception:
            pass  # No acoustic evidence for this variant.
    emit(**result)


if __name__ == "__main__":
    try:
        request = json.loads(sys.stdin.readline())
        if "point" in request:
            emit(text=point(request["point"]))
        elif "ocr" in request:
            try:
                import tesserocr  # Optional: setup.sh cannot install it before macOS 15.
            except ImportError:
                emit(error="ייבוא טקסט מתמונה אינו זמין במק הזה. אפשר להקליד או להדביק את הקטע.")
            else:
                emit(text=ocr(request["ocr"]))
        else:
            recognize(request)
    except Exception:
        emit(error="העיבוד המקומי נכשל. בדקו את הקלט ואת התקנת המודלים ונסו שוב.")
