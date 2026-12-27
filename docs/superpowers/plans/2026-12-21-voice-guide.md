# Spoken guide and missing words implementation plan

**Goal** — Let children hear the next step and practise listening for a missing word.
**Architecture** — Reuse the mission speech player and existing journey checkpoints. Keep answer selection in ReadingCore and navigation in SwiftUI.
**Tech stack** — Swift, SwiftUI, AVFoundation, XCTest.

- [x] Add coverage in AdventureTests for answer uniqueness, hidden words and partial trains, then implement the puzzle in Adventure.swift.
- [x] In Mission.swift and Play.swift alternate spoken missing words with ordering, preserve the reading gate and restore saved trains.
- [x] Add Hebrew action prompts to App.swift and Mission.swift, using Voice.swift for stop and replay. Keep automatic guidance optional via Library.swift and Parents.swift.
- [x] Verify old profile defaults, speech and screen transitions with AppTests and a local render. Run swift test and Xcode with two jobs, verify the release signature and keep one prior application.

The 17 Swift package tests passed. Xcode compiled the hosted tests, but the macOS loader stalled before the suite began. A separate Swift executable checked the player guards, profile migration, saved settings, all 50 journeys, and screen rendering. The release and the single previous version both passed signature verification.
