# English Adventure family release implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development to implement this plan task-by-task. Steps use checkboxes for tracking.

**Goal:** Protect progress across app versions, expand and review the English experience, then install the verified local Release build.

**Architecture:** Keep stable Child and curriculum IDs. Isolate the new save format from older binaries, select reviewed language locally, and use offline illustrations with accessible animated SwiftUI components. Preserve the original checkout's unrelated edits separately from the feature branch.

**Tech Stack:** SwiftUI, SwiftData, ReadingCore, AVFoundation, local Whisper and Qwen, XCTest, XcodeGen.

---

Use the [approved design](../specs/2026-12-27-english-adventure-design.md) and previous plan as baseline. Work in .superpowers/english. Each task starts with a failing regression check for its contract, then implementation, the relevant checks below, a scoped commit, spec review and quality review. Run one foreground job at a time. Expect zero failures after the change. Regenerate LearnRead.xcodeproj from project.yml with xcodegen generate when adding sources.

```sh
perl -e 'alarm 150; exec @ARGV' xcrun swift test -j 2
TEST_RUNNER_LEARNREAD_MODEL_TESTS=1 perl -e 'alarm 240; exec @ARGV' xcodebuild -project LearnRead.xcodeproj -scheme ReadingGame -destination 'platform=macOS,arch=arm64' -parallel-testing-enabled NO -jobs 2 test
git diff --check
```

### 1. Preserve saves

- [x] In Tests/ReadingGameTests/EnglishTests.swift create a temporary legacy store containing Hebrew checkpoints, shared awards and English state. Simulate an old binary re-encoding a profile with its English field missing. Confirm the new game retains all state, including after reload.
- [x] In Sources/ReadingGame/Library.swift import the current Profiles.store exactly once to a distinct versioned store using the full decoded snapshot including SQLite WAL data. Keep the old store intact. Reject unreadable sources or targets, never replace new data on retry, prevent empty-store resurrection, keep hosted tests in memory. Document independent histories after migration in README.md.
- [x] Test interrupted migration, repeated launch, fresh install, failed save and corrupt data in temporary directories. Run hosted tests and commit.

### 2. Language review and phonics

- [x] Audit Sources/ReadingCore/EnglishWords.swift, EnglishCatalog.swift, EnglishPatterns.swift, EnglishRound.swift and EnglishActivities.swift for translation, grammar, word sense and indistinguishable cues. Add counterexamples to Tests/ReadingCoreTests/EnglishCatalogTests.swift.
- [x] Correct errors while preserving IDs, filter ambiguous alternatives, and check puzzle answers against prompts. Review the 34 App/English/phonics files with tools/render_english_phonics.py and Tests/ReadingGameTests/EnglishTests.swift. Check signal, clipping and sound-to-example mapping. Test offline playback of letter names, short words, sentences and Hebrew–English transitions. Verify missing audio, visual assistance and no listening score after failed playback. Repair synthetic issues, document a Hebrew family listening protocol in README.md.
- [x] Run both suites. Do not record children or claim a human listening session. Family participation requires a willing family outside automated testing.

### 3. Broader AI activities

- [x] Add tests in Tests/ReadingGameTests/EnglishModelTests.swift for nonanimal themes, wrong combinations, fallback and resumed due reviews. Preserve old generated animal IDs.
- [x] Expand Sources/ReadingCore/EnglishProposal.swift and EnglishProgress.swift to vetted noun sets across at least food, toys, home and school. Vary prompts, scenes and questions in Listen & Find, Picture Detective and Interactive Stories. Keep exact allowed outputs, limited vocabulary, local validation and independent fallback.
- [x] Update Sources/ReadingGame/EnglishPlay.swift, EnglishInference.swift and README.md to reflect themes. Test actual local inference and cancellation. Commit.

### 4. Artwork and motion

- [x] Add offline visual coverage tests to Tests/ReadingGameTests/EnglishTests.swift. In Sources/ReadingGame/EnglishArt.swift draw original illustrated scenes, objects and characters in SwiftUI. Use a licensed local illustration set for broad vocabulary coverage if needed, with attribution and a reproducible mapping.
- [x] Replace bare emoji presentation throughout EnglishMap.swift, EnglishPlay.swift, EnglishAdventure.swift and EnglishCollection.swift. Keep textual and accessible alternatives, animations for discovery, feedback and aquarium life. Honor Reduce Motion, untimed input and readable Hebrew and English.
- [x] Check art availability, no answer leaks, no new network dependencies and both window sizes. Inspect rendered captures before commit.

### 5. Playthrough and family checks

- [x] Extend Tests/ReadingGameTests/EnglishTests.swift and Tests/ReadingCoreTests/EnglishGameTests.swift. Drive all 37 activities in memory through the actual application state and SwiftUI controls where possible, including wrong answers, help, skip, replay, completion, resume, disabled microphone and absent models.
- [x] Render each activity in context at 950 × 690 and 1160 × 810. Inspect contact sheets, exercise pointer or accessibility controls with disposable profiles, fix layout, misleading instructions and stalled rounds. Check Hebrew return and reports. Record exactly what was automated and what remains human-only.
- [x] Verify full suites and review changes. Keep screenshots outside source control.

#### QA record for 27 December 2026

The feature branch passed 62 ReadingCore tests and 49 hosted macOS tests with local models enabled. The final change to the bubble outlines passed a separate render check for both bubble games at both window sizes.

- **Game state.** A disposable in-memory Library completed all 37 activities, including all five tasks in Daily Challenge. Tests chose wrong answers where available, requested help, reopened English, completed rounds and checked rewards, the parent report and the saved Hebrew story, game and tile order. Core tests separately encoded and decoded assisted rounds before finishing them.
- **SwiftUI controls.** Tests sent mouse events directly to the hosted windows. They pressed Resume, Skip and Return to Hebrew for every activity at 950 × 690 and 1160 × 810 and checked the return callback and checkpoint. Letter Detective also received clicks for a wrong answer, Hebrew help, replay and a correct answer at 950 × 690. The other activities used application actions for answer selection and completion.
- **Visual review.** Eight contact sheets covered 74 activity captures inside the map navigation, plus warmup, map, collection and report views. Daily Challenge displayed its first assigned activity. Review found duplicate blanks in Alphabet Rocket and letter puzzles, unclear disabled answers before listening and stray lines around bubbles. The fixes show a single sequence or fill the gap in place, label the listening prerequisite and round bubble outlines to fit. Contact sheets stayed outside version control.
- **Speech and generation.** Installed Whisper recognized a synthetic “dog” sample. Qwen produced validated prompts across food, home, school, toys and animals. Separate tests simulated disabled capture, denied permission, missing models, cancellation and timeouts. No personal profiles, live microphone input or child recordings were used.
- **Remaining family checks.** With networking off and microphone permission denied, try first and return visits, keyboard and pointer input, and returning to a saved Hebrew game. Follow the README listening protocol with a willing Hebrew-speaking family to assess pronunciation, bilingual transitions and whether the instructions make sense to children. Any live speech check requires separate permission.

### 6. Git integration and installation

- [x] Compare original integrated workspace with feature base 138bc60 and the saved seven-file user patch. Apply only the new feature delta. Fast-forward main locally while preserving uncommitted user work and check that the remaining diff matches. Never push or include pre-existing edits in feature commits.
- [x] Run the two full checks above on the combined tree. Build with the bounded Xcode command above replacing test with -configuration Release -derivedDataPath .build-game/EnglishAdventure build. Verify codesign --verify --deep --strict on the resulting app.
- [x] Check for live game processes. Preserve the current installed bundle with a dated rollback name. Stage the verified app in ~/Applications, verify it, swap it into ~/Applications/ReadingGame.app and verify again. Restore on failure. No launches against personal data. Document version compatibility, release results and outstanding family checks. Stop owned sessions.

#### Integrated release results

The final checkout at bba926f with the seven original local changes passed 63 package tests and 53 hosted tests with both installed models enabled. This includes rejection of malformed stored worlds, levels and seeds before reconstructing a round. The Release build and strict signature checks passed. Local main advanced to the feature commit and the original working changes remained uncommitted. The installed binary matches the tested checkout's Release build.

The previous bundle remains at `~/Applications/ReadingGame-backup-20261227-before-English.app`. The new `~/Applications/ReadingGame.app` imports the previous store on first launch and uses Profiles-v2 thereafter. Later saves in the two versions are independent. Use the new app for ongoing progress. The installer did not open family profiles. Human listening, child speech and a family visit with networking disabled remain unverified.
