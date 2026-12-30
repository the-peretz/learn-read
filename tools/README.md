# Offline Hebrew worker

Run `tools/setup.sh` on Apple Silicon with [uv](https://docs.astral.sh/uv/) installed. Setup downloads Python 3.12 if needed, installs wheels and verifies the model files in `~/Library/Application Support/local.learnread.game/Runtime`. Reading text from a photo uses tesserocr, which has no Apple Silicon build before macOS 15. On older versions setup continues without it, and only photo import is unavailable. The project’s `.local-reading` symlink keeps command-line tools compatible. The installed app runs its own bundled worker with `-I -B -u` and `--app-runtime` from that runtime directory. The worker reads audio from stdin and keeps it in memory. Only setup needs internet access.

Each invocation of `.local-reading/bin/python -u tools/worker.py` from the project root handles one request. Send newline-delimited JSON. Send either a single `{"point":"שלום"}` or `{"ocr":"image.png"}` for a text result, or stream `pcm` chunks as base64 little-endian signed 16-bit mono at 16 kHz. Finish with `{"end":true,"second":true}`. Optional `reference` uses the same audio format. The worker emits partial transcripts and a final result. The final `quality` field reports `ok`, `silence`, `quiet`, `short`, `noise`, `clipped` or `invalid`. Only `ok` with `voice=yes` reaches the reading judge. Frame energy, correlation, saturation and the quiet part of each recording are heuristics. Other people talking and music may still pass these checks. If the primary recognizer produces no text on valid input, Whisper checks the same recording. This does not relax the acoustic or ambiguous-word checks. Recognition and acoustic scores require validation with children.

## Credits

- [ivrit.ai Hebrew streaming Zipformer](https://huggingface.co/ivrit-ai/zipformer2-66m-streaming-he), unchanged INT8 models and tokens under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/), via [sherpa-onnx](https://github.com/k2-fsa/sherpa-onnx).
- [ivrit.ai Whisper large v3 turbo](https://huggingface.co/ivrit-ai/whisper-large-v3-turbo), [Q5 conversion by tagidu](https://huggingface.co/tagidu/ivrit-whisper-large-v3-turbo-ggml-quantized) under Apache 2.0, via [pywhispercpp](https://github.com/absadiki/pywhispercpp).
- [Nakdimon](https://github.com/elazarg/nakdimon) 2.0.0 and bundled niqqud model, MIT, via ONNX Runtime.
- [Tesseract Hebrew fast data](https://github.com/tesseract-ocr/tessdata_fast) and Tesseract OCR, Apache 2.0, via [tesserocr](https://github.com/sirfz/tesserocr) and Pillow.

## Local evaluation

Run these commands one at a time from the repository root. The audio fixtures use synthetic speech, never children's recordings.

- `.local-reading/bin/python tools/test_voice.py` checks signal classifications and trimming.
- `.local-reading/bin/python tools/eval_alphabet.py` compares all 44 isolated prompts plus four negatives with every target. Regenerate any cached results after changing the audio path or models.
- `.local-reading/bin/python tools/eval_phrases.py` tests letter sentences, a full sentence and five negative controls. It shares Whisper weights across examples with context disabled and uses independent recognition streams.
- `swift test -j 2` checks scoring, conflicting transcripts, input validation and pause limits.

During play, each profile retains up to 20 signal categories and a pause limit for unfinished sentences. Successful sentence readings update the limit using the longest resumed pause plus one second of headroom. It decays by 100 ms on faster readings, between 3.5 and 5.5 seconds. A retry adds up to one second within that limit. This changes timing only. No model weights or acceptance thresholds are trained on guesses.

### Synthetic baseline, 2026-12-23

Using macOS Carmit at 155 with references at 135, the recorded model outputs were replayed through the final decision rules. Results are specific to that one synthesized voice and do not predict child accuracy.

| Fixture | Automatic passes | Expected holds that stayed blocked |
| --- | --- | --- |
| Isolated names | 16 / 22 | Combined below |
| Isolated sounds | 15 / 22 | 1,012 / 1,012 cross-target and negative comparisons across both sets |
| Letter phrases | 16 / 22 | 2 / 2 |
| Reading sentence | 1 / 1 | 3 / 3 |

Across the three ways to read a letter, at least one worked for 21 of 22 targets. Ayin needed a witness in this run. Distinct target letters can share a sound, so a cross-target hold alone is not proof of correct pronunciation assessment. These fixtures helped refine the rules and are regression cases, not a held-out benchmark. Validate future changes separately with different speakers, microphones, pauses, background conditions and independent adult judgments. Track false approvals, correct answers held, signal rejections and latency separately.
