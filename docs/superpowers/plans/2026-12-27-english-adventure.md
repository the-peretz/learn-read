# English Adventure Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development to implement this plan task-by-task. Steps use checkbox syntax for tracking.

**Goal:** Ship the offline English journey alongside the existing Hebrew map.

**Architecture:** ReadingCore owns value-based content, progress and deterministic round rules. ReadingGame hosts interactive SwiftUI views, device services and commits to the existing Child record through Library.

**Tech Stack:** Swift, XCTest, SwiftUI, AVFoundation, local model workers, XcodeGen.

---

Use [the approved design](../specs/2026-12-27-english-adventure-design.md) for all acceptance cases. Run these sequential checks in the feature worktree. Use the first for core changes, both for app changes. Regenerate after adding sources.

```sh
perl -e 'alarm 150; exec @ARGV' xcrun swift test -j 2
xcodegen generate
perl -e 'alarm 240; exec @ARGV' xcodebuild -project LearnRead.xcodeproj -scheme ReadingGame -destination 'platform=macOS,arch=arm64' -parallel-testing-enabled NO -jobs 2 test
```

## Task 1 · Content for phases 1–5

- [x] Create Tests/ReadingCoreTests/EnglishCatalogTests.swift first. Assert 24 worlds, 26 letters with names and sound examples, unique English lemmas, Hebrew translations, pictures, 150 distinct pattern structures and valid choices. Run core and observe missing catalog failures.
- [x] In Sources/ReadingCore/EnglishCatalog.swift define public Sendable values. Start with dog, cat, sun, ball, mother, father. Add A–Z and 24 themed groups in Sources/ReadingCore/EnglishWords.swift. Supply 1,000+ actual everyday words, with Hebrew and picture associations.
- [x] Add Sources/ReadingCore/EnglishPatterns.swift for 150+ unique grammatical frames with instantiated English examples, Hebrew, answer and plausible choices. Make all content addressable by stable ID. Check duplicates and review translations.
- [x] Run core, expect zero failures. Commit catalog and tests with git commit -m "Add bilingual English curriculum".

## Task 2 · Playable phases 1–7 and 9

- [x] Start Tests/ReadingCoreTests/EnglishProgressTests.swift and Tests/ReadingGameTests/EnglishTests.swift. Exercise legacy decode, day changes, duplicate actions, misses, help, lapse, first award, memory-only mistakes and independent children. Verify red.
- [x] Add Sources/ReadingCore/EnglishProgress.swift and EnglishRound.swift. Track first responses by skill, practice dates, due scheduling, support, confusions, checkpoint, daily history, gift IDs. Evaluate semantic selections separately from memory mistakes. Test each activity has a solvable construction.
- [x] Add optional English state to Sources/ReadingGame/Library.swift. In App.swift route the existing map to EnglishAdventure.swift with a skippable three-question introduction, spoken picture choices, suggestions and return. Save through Library.change only for the active child. Add EnglishAudio.swift for bilingual local replay. Run both suites.
- [x] Add EnglishPlay.swift and focused scene files in Sources/ReadingGame. Build letter pairing and recall, picture identification, sequences, spoken instruction placement, word and sentence assembly. Connect every numbered game and arcade entry to its described action. Provide free choice and optional interludes. Test without a mic.
- [x] Add EnglishCollection.swift for illustrated dictionary, world stamps, aquarium and gifts. Connect Profiles.swift and Parents.swift to shared purchases and separate English reports. Verify daily treat, leaderboard, settings and save failure. Regenerate and run both suites. Commit only task files.

## Task 3 · Phase 8 and final integration

- [x] Test malformed local proposals, late replies, optional recording and unavailable dependencies in Tests/ReadingGameTests/EnglishModelTests.swift. Observe red.
- [x] In Sources/ReadingGame/EnglishModels.swift and Sources/ReadingGame/EnglishInference.swift use bounded local inference for English recognition and structured exercises, sentences and stories. Validate IDs, grammar, scene and answers against catalog before rendering. Cancel on exit. Connect to games, settings and optional speech bonus. Update project.yml and App/Info.plist. Document setup and offline fallback in README.md.
- [x] Check disabled and missing models, microphone denial, navigation, persistence and stale events. Benchmark available local models. Run both suites and git diff --check. Commit task files and record hardware or family checks requiring external input.

## Execution order by phase

The task groups above describe file ownership. Execute the following phase plans in order, taking only the indicated slice from each group. End every phase with the matching acceptance check from the design, the relevant bounded commands above and a scoped commit.

1. [x] **First plan only · foundation.** Task 1 sample only, task 2 first three steps. Persist completed world IDs and ever-mastered item IDs immediately. Bundle essential recordings, handle unavailable playback with a visual alternative and test that it cannot earn listening credit. Check profile isolation, warm-up and return to Hebrew.
2. [x] **Letters.** Extend sample to A–Z and implement the eight letter activities. Verify an independent contrast round for b/d.
3. [x] **Dictionary.** Add initial bilingual groups, illustrated playback, memory and vocabulary activities. Test discovery on reload.
4. [x] **Worlds.** Finish word catalog and connect all locations. Test 24 accessible worlds and 1,000 unique lemmas.
5. [x] **Comprehension.** Finish patterns, story choices, placements and conversations. Verify 150 structures and nonverbal completion.
6. [x] **Game audit.** Complete remaining activities, check all 37 routes, untimed interactions and replay.
7. [x] **Economy.** Finish collections and shop. Test one-time backfill after lapse, failed save and reload.
8. [x] **Offline services.** Execute task 3 with model switches, failure tests and resource setup.
9. [x] **Family release.** Complete reports, personalization, regressions and integration with the original working changes. Document manual verification limits.

## Verification record · 27 December 2026

The integrated checkout passed 49 core tests and 40 hosted tests with local models enabled. The Release build succeeded. Hosted rendering covered placement, map, Memory Match, Picture Detective and Build a Word at 950 × 690 and 1160 × 810. Automated checks exercised both installed models with synthetic input. The model selects among reviewed animal combinations in three activities. Most illustrations are emoji. The dictionary contains 1,099 entries and the catalog has 168 sentence patterns.

### Checks requiring family participation

- [ ] Listen to the synthetic letter sounds and confirm the Hebrew translations with a Hebrew-speaking family.
- [ ] Play an entire visit and return visit offline with different ability levels. Try the optional speech mode with permission and verify that a child can also play without recording.
