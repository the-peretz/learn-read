# Troubleshooting Log

## 2026-12-23 - Voice-guide review fixes: hidden buttons, system-voice fallback, 10 s cutoff

### Problem
A code review of the uncommitted voice-guide work found five issues:

1. While the automatic instruction played, the letter-sentence buttons and the parent-approval button were hidden, so the child could not see the button the narration told them to press.
2. Thirty spoken cues had no bundled Noa clip and played in the macOS system voice: the 22 `זֹאת הָאוֹת …` phrases, three fixed cues in `Play.swift`, and five `InputCheck.instruction` strings.
3. Reading that never crossed the speech threshold was cut off and submitted at 10 s.
4. `tools/eval_phrases.py` printed hardcoded totals (`/ 23`, `5 / 5`).
5. A missing or corrupt clip index, or a clip that would not load, fell back to the system voice with nothing logged.

### Research Conducted
- Context7 docs checked: none (no library API question).
- Web sources consulted: none. The clip build followed the maintenance flow in `README.md` ("קול ההדרכה").
- Service limits verified: no.

### Cause
1. `Mission.active` includes `voice.playing`, which guide narration now sets, and two views used `!active` to hide controls.
2. The rows were never added to `tools/noa.tsv`, and `testBundledGuideClips` only checked story names and train units.
3. `ReadingEndpoint.append` submitted at frame 500 whenever no speech run had started, regardless of sub-threshold sound.
4. The totals were string literals.
5. `GuideClips.files` and `Voice.playNext` used `try?` and a silent fallback.

### Solution
1. `Mission.swift`: both controls are hidden only while `voice.listening || voice.waiting`.
2. Appended rows 268–297 to `tools/noa.tsv` and rendered only those with `tools/render_noa.py <model> --only 268 … 297` (pinned Piper Hebrew Noa revision, `piper-tts==1.9.2`). `testBundledGuideClips` now covers the phrases, every `InputCheck` instruction, the chest lines and the fixed cues.
3. `Microphone.swift`: before speech is detected, capture is submitted after 10 s of continuous near-silence (frame rms < 0.004, the same limit below which `tools/worker.py` reports "quiet") or at a 30 s idle cap. Covered by `testIdleCutoffFollowsWorkerQuietLimit`.
4. Both totals are derived from `cases`.
5. `Voice.swift` logs through `os.Logger` (`local.learnread.game` / `guide`) before each fallback; cue text stays private.

### Prevention
- When adding a spoken cue, append its row to `tools/noa.tsv`, render it with `--only`, and add it to `testBundledGuideClips`.
- Never run `render_noa.py` without `--only` unless all clips are meant to be re-synthesized: the output is not bit-reproducible.
- To see fallbacks: `log stream --predicate 'subsystem == "local.learnread.game"'`.

---
