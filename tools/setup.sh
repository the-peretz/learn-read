#!/bin/bash
# Run from anywhere on Apple Silicon with uv on PATH.
set -euo pipefail
cd "$(dirname "$0")/.."
runtime="$HOME/Library/Application Support/local.learnread.game/Runtime"
mkdir -p "$(dirname "$runtime")"
if [[ -d .local-reading && ! -L .local-reading ]]; then
    if [[ -e "$runtime" || -L "$runtime" ]]; then
        echo "Two runtimes found. Leaving both intact." >&2
        exit 1
    fi
    mv .local-reading "$runtime"
fi
if [[ ! -e .local-reading && ! -L .local-reading ]]; then
    ln -s "$runtime" .local-reading
fi
if [[ ! -L .local-reading || "$(readlink .local-reading)" != "$runtime" ]]; then
    echo "Unexpected .local-reading path. Leaving it intact." >&2
    exit 1
fi
if [[ "${1:-}" == --relocate-only ]]; then
    test -x "$runtime/bin/python"
    exit
fi
if [[ ! -x "$runtime/bin/python" ]]; then
    # The English setup may already have created Runtime/English. Keep it.
    uv venv --allow-existing --python 3.12 "$runtime"
fi
cd "$runtime"
UV_CONCURRENT_INSTALLS=2 uv pip install --python bin/python --only-binary :all: \
    sherpa-onnx==2.0.4 pywhispercpp==1.5.1 nakdimon==2.0.0 onnxruntime==1.32.0 \
    numpy==2.5.5 pillow==13.0.0
# tesserocr has no Apple Silicon build before macOS 15. Only photo import needs it.
if ! uv pip install --python bin/python --only-binary :all: tesserocr==2.13.0; then
    macos=$(sw_vers -productVersion)
    if (( ${macos%%.*} < 15 )); then
        echo "Could not install tesserocr (it needs macOS 15 or later). Only importing text from a photo is unavailable on this Mac. Setup continues." >&2
    else
        echo "Could not install tesserocr. Run the setup again." >&2
        exit 1
    fi
fi

verify() {
    printf '%s  %s\n' "$2" "$1" | shasum -a 256 -c - >/dev/null
}

fetch() {
    local name="$1" digest="$2" url="$3"
    if [[ -f "$name" ]] && verify "$name" "$digest"; then return; fi
    # A partial file resumes. One that is already complete only needs to be moved.
    if ! { [[ -f "$name.part" ]] && verify "$name.part" "$digest" 2>/dev/null; }; then
        echo "Downloading $name"
        curl --fail --location --show-error --silent --continue-at - \
            --speed-limit 10240 --speed-time 60 -o "$name.part" "$url"
        if ! verify "$name.part" "$digest"; then
            rm -f "$name.part"
            echo "Checksum mismatch for $name. Run the setup again." >&2
            exit 1
        fi
    fi
    mv "$name.part" "$name"
}

zipformer=https://huggingface.co/ivrit-ai/zipformer2-66m-streaming-he/resolve/ee769a2a13b887f91572eec349458bfb0fe79e7a/sherpa-onnx
fetch encoder.int8.onnx 6c6febcb74a09435315a1d872a6539f6e7fc2c333533f14c74edc0e85c49ffcd "$zipformer/encoder.int8.onnx"
fetch decoder.int8.onnx feb03e7c8aa761593a9284a6fa1e91259be3702de75f630062256c1a59c5a906 "$zipformer/decoder.int8.onnx"
fetch joiner.int8.onnx 1d2c6d8e6dabc5eb52de52e95718e9bdfbffbfe7ead3808fb5ffd74e83bd9cae "$zipformer/joiner.int8.onnx"
fetch tokens.txt e4ebb5e72a6aeef47437a55fa2308ebbedb7c51c557de7a89bf965c23ea9af4a "$zipformer/tokens.txt"
fetch whisper.bin 6c1da92e8e41dd64b8cc402eee7eb7a433d2152567e1a4d9cf181fefcc67a572 \
    https://huggingface.co/tagidu/ivrit-whisper-large-v3-turbo-ggml-quantized/resolve/540d7736f31952a65efbdff0dc41e2b4b086a197/ggml-ivrit-large-v3-turbo-q5_0.bin
fetch heb.traineddata 11f9e43ab227f786352a50f75c94c2e9906f1baba86d93276da19da7ce0904db \
    https://raw.githubusercontent.com/tesseract-ocr/tessdata_fast/main/heb.traineddata
