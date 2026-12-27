#!/bin/bash
# Regenerate the English listening contrast offline with macOS Samantha.
set -euo pipefail
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
for part in dog ball bone; do
    case "$part" in
        dog) words="Give the dog" ;;
        ball) words="The ball." ;;
        bone) words="The bone." ;;
    esac
    say -v Samantha -r 95 -o "$work/$part.aiff" "$words"
    # Keep pitch stable. The lead and tail form a short break between phrases.
    ffmpeg -v error -i "$work/$part.aiff" -af 'atempo=0.76,adelay=140,apad=pad_dur=0.25' \
        -threads 1 -ar 22050 -ac 1 -c:a pcm_s16be "$work/slow-$part.aiff"
done
ffmpeg -v error -i "$work/slow-dog.aiff" -i "$work/slow-ball.aiff" \
    -filter_complex '[0:a][1:a]concat=n=2:v=0:a=1' -threads 1 -c:a pcm_s16be "$work/en-give.aiff"
cp "$work/en-give.aiff" App/English/
for part in ball bone; do
    cp "$work/slow-$part.aiff" "App/English/en-the-$part.aiff"
done

# Generate the standalone fallback prompts on this Mac.
for word in D dog cat sun ball; do
    say -v Samantha -r 110 -o "App/English/en-$word.aiff" "$word"
done
while IFS='|' read -r id phrase; do
    say -v Carmit -r 140 -o "App/English/he-$id.aiff" "$phrase"
done <<'PROMPTS'
D|חפשו את האות דִי הקטנה
dog|כלב
cat|חתול
sun|שמש
ball|כדור
give|תנו לכלב את הכדור
PROMPTS
