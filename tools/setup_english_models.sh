#!/bin/bash
set -euo pipefail
runtime="$HOME/Library/Application Support/local.learnread.game/Runtime/English"
mkdir -p "$runtime"

for tool in llama-completion whisper-cli; do
    if [[ ! -x "/opt/homebrew/bin/$tool" ]]; then
        echo "Install the local tools first with brew install llama.cpp whisper.cpp" >&2
        exit 1
    fi
done

verify() {
    [[ -f "$1" && "$(shasum -a 256 "$1" | cut -d ' ' -f 1)" = "$2" ]]
}

fetch() (
    local repository="$1" revision="$2" file="$3" sha="$4"
    local destination="$runtime/$file"
    if ! verify "$destination" "$sha"; then
        # The partial name is fixed so that an interrupted download resumes.
        local partial="$destination.part"
        if ! verify "$partial" "$sha"; then
            curl --proto '=https' --fail --location --continue-at - \
                --speed-limit 10240 --speed-time 60 --output "$partial" \
                "https://huggingface.co/$repository/resolve/$revision/$file"
            verify "$partial" "$sha" || { rm -f "$partial"; echo "Checksum mismatch for $file. Run the setup again." >&2; exit 1; }
        fi
        mv "$partial" "$destination"
    fi
    echo "Verified $file"
)

fetch ggerganov/whisper.cpp 5359861c739e955e79d9a303bcbc70fb988958b1 ggml-base.en.bin \
    a03779c86df3323075f5e796cb2ce5029f00ec8869eee3fdfb897afe36c6d002
fetch Qwen/Qwen3-4B-GGUF bc640142c66e1fdd12af0bd68f40445458f3869b Qwen3-4B-Q4_K_M.gguf \
    7485fe6f11af29433bc51cab58009521f205840f5b4ae3a32fa7f92e8534fdf5
