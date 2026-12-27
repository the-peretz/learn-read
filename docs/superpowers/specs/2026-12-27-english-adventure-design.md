# English Adventure · לומדים אנגלית

27 December 2026 · Extended curriculum for the existing macOS game

## What counts as learning

A child hears “Put the ball under the chair” and moves the ball. That action shows understanding. A child who can do this without reading a word or using a microphone can succeed throughout English Adventure. The [Hebrew journey](2026-12-21-learn-read-design.md) keeps its existing reading rules.

English Adventure teaches letter shapes, letter names and sounds, everyday vocabulary and comprehension of short sentences. Speaking is always optional. Each child gets individual recommendations, a collection of familiar words and a choice of activities. Mistakes invite another example. No lost lives, required timer, compulsory reading, pronunciation gate or parent override.

The nine phases below describe one product. Each gets a separate implementation plan and playable acceptance check. The first plan covers phase 1 only. The numeric practice and reward rules below are initial design defaults that can be tuned after playtesting.

## A visit to Animal Friends

1. After choosing a profile, the child can open English from the existing map. The Hebrew journey stays where the child left it. The English map offers a suggested activity, free exploration, the arcade, dictionary, aquarium and shared shop. Returning from the shop restores the originating map.
2. On first entry a short, skippable warm-up samples a letter, a familiar spoken word and a simple instruction. For example, match D to d, find a dog and give the dog a ball. Use the results to choose the first suggestions and support level by skill. Skip starts with beginner support. Award no mastery or prizes for placement. Never infer English ability from Hebrew progress.
3. In Animal Friends, the pet introduces a dog. The child hears “כלב באנגלית זה” followed by “dog” in an English voice. Tapping the image repeats the word. The game connects D and d to the letter name and the initial sound in *dog*.
4. The narrator asks “איפה ה־dog?” and later “Find the dog!” The child picks from distinct pictures. A wrong choice gets a friendly demonstration and another chance. The child can always listen again, ask for Hebrew help, choose another activity or stop.
5. Reuse familiar words in a new setting. After learning *ball*, the child hears “Give the dog the ball.” Offer multiple animals and objects so both nouns matter. A correct interaction completes the task. An optional “Can you say dog?” can follow.
6. Offer a 30–90 second memory round using familiar items, then suggest the next map stop. The child can skip straight to the map. On another day, bring back the dog in a different game.

Keep Hebrew navigation and explanations right-to-left. Isolate English words, punctuation, letter rows and sentence assembly left-to-right. Use large pictorial targets, a replay control, spoken options and a tap alternative to dragging. Respect profile text size, music, effects and automatic guidance. Keep requested lesson audio available when automatic guidance is off. Offer a still, untimed version of moving targets.

## Curriculum and discovery

All 24 locations are explorable. The six stages guide recommendations. A child can learn *sun* before completing the alphabet and hear a sentence before being able to read it. Each world has a distinct setting, guide character, passport stamp and themed game content.

| Stage | Four worlds | Example learning targets |
| --- | --- | --- |
| My First English | ABC Island, Rainbow Land, Number Kingdom, Animal Friends | A–Z and a–z, sounds, color, size, shapes, quantities and animals. “I see a cat.” |
| My Little World | My Family, My House, Toy Town, Fashion Street | Mother, father, siblings, rooms, toys and clothes. “Where is my teddy bear?” |
| Everyday Life | Food Market, My Body, Feelings Garden, School Adventure | Food, senses, feelings and classroom actions. “Open your book.” |
| Exploring the World | Magic Forest, Weather Station, Transport City, Ocean Adventure | Nature, seasons, transport, directions and sea life. “The fish is under the boat.” |
| Things We Do | Sports Park, Time Machine, Busy City, Shopping Mall | Movement, time, routines, jobs and requests. “I wake up at seven.” |
| English in Real Life | Restaurant, Airport, English Town, Story Kingdom | Ordering, travel, everyday dialogue and short stories. “Can I have some water, please?” |

The bundled catalog covers all 26 letters in both cases, names and introductory phonics, at least 1,000 distinct everyday vocabulary entries and at least 150 sentence patterns. Count a word once across worlds and inflections. Count a pattern once across substitutions. Include *sun, dog, cat, father* and *mother* from the first vocabulary release. Maintain a reviewed set of common connecting words and introduce them explicitly in context.

- Give each item a stable ID independent of screen order. Letters link to names, distinct sound examples and illustrations. Represent more than one sound where needed, such as the initial sounds in *cat* and *city*. Use reviewed sound clips for phonics.
- Words carry English forms, Hebrew meaning, category, difficulty, illustration or demonstrable action, pronunciation and links to related letters and patterns. Use a shared family scene with named relationships for *mother* and *father*.
- Patterns specify permitted word types, inflections, connector words, difficulty, scene requirements and the action or choices that demonstrate understanding. A curated prompt includes narration, a Hebrew hint, accepted answers and plausible alternatives. Reject ambiguous scenes and duplicate choices.
- The personal dictionary shows undiscovered, learning, practicing and mastered items by category. A discovered entry offers its picture, English playback, Hebrew meaning and a practice shortcut. Revisiting an entry is always free.

## Practice and memory

Track uppercase recognition, lowercase recognition, letter name, letter sound, word meaning and sentence pattern comprehension separately. Record speaking participation separately from knowledge. A visual pair match alone cannot establish that the child knows the spoken word.

A round declares its target skill and item, instructions, permitted interactions, correct response and support. Use one scored observation per target prompt. Preserve the first answer across retries.

| Event | Effect |
| --- | --- |
| First presentation | Discover the item and offer a demonstration. |
| Correct first response without a revealing hint | Record independent success for the tested skill. One success starts practicing. Three successes over at least two local dates establish mastery. |
| Incorrect first response | Record one miss and the selected alternative when meaningful. Offer a hint or simpler example. Bring the target back after other items. |
| Translation, revealed answer or guided retry | Allow completion and normal play rewards. Record assisted practice without adding an independent success. Replaying the original audio alone is free of any effect. |
| Skip, interruption or unavailable input | No failure, mastery or completion award. Keep prior saved work. |
| Voluntary speech | Count a voiced attempt and encourage participation. No effect on mastery or map access. |

Keep lifetime achievements. After a miss on a mastered item, mark it due for extra review. Two consecutive independent misses move it to practicing until two fresh independent successes on separate days. Keep earned collectibles. Track confusion pairs such as b/d for targeted practice. Provide contrast with an easy example before repeating a difficult pair.

Start reviews later in the session after a miss, on the next day after the first success, then after three, seven and fourteen days of continued independent success. Repeat at fourteen days thereafter. Assisted answers bring an item forward for another independent try. Prioritize due items and repeated confusions, vary the game and fill unused slots with appropriate new content. Avoid immediate forced repetition. Use a configurable clock for reproducible scheduling.

A suggested 10–15 minute visit roughly balances 20% review, 40% discovery, 30% games and comprehension and 10% optional speech. Redistribute skipped speech time to games. These are suggestions, with no time limits. Fade support per skill from Hebrew explanation to a mixed prompt, then to English instructions and richer English combinations. Advance after independent successes, restore help after difficulty and leave the Hebrew help button available throughout.

Even at beginner level, follow a translated demonstration with an independent opportunity after one other prompt. For example, introduce *dog*, practice *cat*, then shuffle the pictures and ask “איפה ה־dog?” The Hebrew question explains the action while leaving the target untranslated. Revealing the meaning of *dog* makes that try assisted. Offer another independent opportunity later.

## Activity catalog

Use the same content, progress and audio rules in lessons and free play. A game can have multiple constructions of the same exercise. Keep all 15 main games and 22 arcade activities individually selectable as they are introduced. Provide an easy demonstration for an unfamiliar world. A player can leave any round.

### Main games

| # | Game | What the child does |
| --- | --- | --- |
| 1 | Listen & Find | Hear a word and select its picture. |
| 2 | Memory Match | Uncover pairs of English labels and pictures with audio support. |
| 3 | Letter Bubbles | Pop the letter named aloud. |
| 4 | Build a Word | Arrange audible letter tiles to spell a familiar pictured word. |
| 5 | Color Me | Follow directions to color an object. |
| 6 | Find & Place | Put an object on, under or beside another. |
| 7 | Shopping Challenge | Collect objects from a spoken shopping list. |
| 8 | Feed the Monster | Choose food requested by the character. |
| 9 | Repeat After Me | Listen and optionally try speaking, replay or skip. |
| 10 | Sentence Train | Order spoken word tiles to match a scene. |
| 11 | Picture Detective | Choose the scene matching a spoken sentence. |
| 12 | Interactive Stories | Listen to a prepared or validated generated story and answer picture questions. |
| 13 | Conversation Game | Pick an appropriate illustrated or spoken reply in a short scripted exchange. |
| 14 | What's Missing? | Supply a missing letter, word or spoken sentence part. |
| 15 | Daily Challenge | Play a varied set of personal review prompts. |

### Memory Arcade

Offer every activity from the arcade and as a suggested interlude between lessons. A round lasts about 30–90 seconds at a comfortable pace. A child who needs more time can finish at leisure.

| # | Activity | Memory challenge |
| --- | --- | --- |
| 1 | Letter Twins | Match identical letters, then uppercase and lowercase pairs. |
| 2 | Bubble Pop | Recall and pop a short sequence of named letters. |
| 3 | Flashlight Hunt | Find a remembered letter in a room by moving a light. |
| 4 | Hungry Crocodile | Feed the character only the target letter. |
| 5 | Alphabet Rocket | Collect a missing run of letters in order. |
| 6 | Letter Detective | Distinguish similar forms such as b, d, p and q. |
| 7 | Disappearing Letters | Identify the letter removed from a group. |
| 8 | Sound Match | Pick a picture starting with the sound played. |
| 9 | Picture Pairs | Match a picture with its printed or recorded name. |
| 10 | Memory Suitcase | Recall which objects were packed. |
| 11 | Copy the Monkey | Tap pictures in the order their names were spoken. |
| 12 | Lucky Wheel | Spin for a familiar category and recall a word from a clue. |
| 13 | Frozen Words | Answer clues to uncover a hidden picture. |
| 14 | Catch the Objects | Catch only the items named by the narrator. |
| 15 | Hidden Objects | Locate named objects in a busy scene. |
| 16 | Mystery Box | Identify an object from a series of simple clues. |
| 17 | Robot Commander | Arrange or execute a sequence of movement commands. |
| 18 | Simon Says | Move a character or tap a body part when prompted by “Simon says”. |
| 19 | Build My Scene | Recreate a spoken description with props. |
| 20 | Little Chef | Recall ingredients and follow cooking steps in order. |
| 21 | Telephone Game | Reconstruct a spoken sentence with ordered pictures. |
| 22 | Treasure Hunter | Follow directions on a small map to find treasure. |

Share pairing, selection, sequence, placement and scene mechanics. Change the number of options, sequence length, familiarity and hinting independently of speed. Letter Twins can grow from four identical-match cards to six mixed-case cards, eight with pictures, twelve with sounds and sixteen mixed cards. Move down on repeated difficulty. A missed location in a memory game alone gives no evidence of a language mistake.

## Rewards and aquarium

Keep one profile, avatar, pet, star balance, daily treat, shop, sticker collection and leaderboard. Use the existing star points and the same daily treat date across languages. An English success may earn today's treat once. A Hebrew success that day cannot award a second one, and vice versa. English activity never counts toward Hebrew reading minutes or story completion.

Initial defaults award one star for a completed non-placement challenge round with an active answer, including guided completion, and one optional bonus star for the first voiced English attempt of the day. A round with only skips earns nothing. Speech recognition accuracy has no bearing on rewards. Save each award once alongside its triggering event.

Give a stamp after the first completed activity in a world. Letter mastery earns alphabet puzzle pieces and completing the alphabet earns a crown. Link the graduation hat, owl companion, backpack, bookshelf and vocabulary trophies to progress milestones displayed in the collection. Use distinct ownership IDs for English gifts, including the crown. A free gift must never count as a purchased item in `Child.totalPoints`. Show earned items in the shared shop and allow equipping applicable items in both languages.

The aquarium belongs to the child and persists across visits. Children can feed the fish, place unlocked decorations and play optional English prompts such as “Feed the blue fish.” Feeding is free and never consumes shop treats. Unlock each reward once using earned mastery milestones. Count a letter once when the child knows both shapes and its name. Track sounds separately.

From phase 1, retain per-child IDs of worlds with a completed activity and items that have ever reached mastery. When phase 7 first loads a profile, grant all eligible stamps, gifts and aquarium additions from that history in one save. Use the same unique award IDs as live play so reopening the map or retrying a failed save cannot duplicate a gift. Star and treat awards start with new play in phase 7.

| Milestone | Aquarium addition |
| --- | --- |
| 5 letters | First fish |
| 10 words | Colorful coral |
| 25 words | Seahorse |
| 50 words | Turtle |
| 100 words | Treasure chest |
| 250 words | Dolphin |
| 500 words | Underwater castle |
| 1,000 words | Magical underwater kingdom |

## Local speech and generated content

After setup, all play works with networking disabled. Keep model files in the app's local runtime and bundle the reviewed curriculum, essential audio and art with the game. Document installation size, model licenses and offline setup. No cloud fallback, subscription or remote telemetry.

**Narration.** Reuse Noa for Hebrew instructions and a local English voice for English words, examples and stories. Sequence bilingual clips with explicit language choices. Audition letter names, isolated sounds, short words and sentences with a Hebrew-speaking family. Fall back to reviewed local recordings for essential prompts. If an audio asset and its fallback are both unavailable, present a playable visual task and tell the parent which resource needs attention. Never score a listening exercise without working playback.

**Optional speaking.** Start capture only on an explicit child action when enabled. Stop narration before listening. Reuse the chosen microphone, quality checks and cancellation behavior with an English recognizer separate from the Hebrew worker's Hebrew-only configuration. Evaluate an English Whisper model locally. An uncertain result invites replay or another try without grading the child's accent. Silence, noise and cancellation are neutral. When disabled, denied or missing, offer listen-and-repeat without capture or another activity. Update the app's Hebrew microphone purpose string to cover optional English practice. Do not retain audio or transcripts.

**Local language model.** Benchmark local 4B–8B instruction models on the target Mac before selecting weights. Measure peak memory, load time, generation latency and usable output across beginner and advanced examples. Load on demand off the UI thread, bound each request, release idle resources and avoid competing with speech recognition. Use prepared content immediately on timeout, memory pressure, disabled AI or model failure. Keep the model optional at runtime.

The learning engine selects a target, familiar vocabulary, allowed connectors, difficulty, theme and an optional pet type. Pass only those catalog identifiers and their definitions to the model. Exclude personal names, recordings, transcripts and raw profile history. The model proposes a structured exercise, a new sentence or a short sequence of story events and questions. There is no open-ended chat.

1. Restrict output to reviewed pattern IDs, vocabulary slots, approved characters, scene actions and question types. Construct child-facing language locally from the accepted selections. Never show or speak raw output.
2. Validate allowed words and inflections, connector level, reviewed age-appropriate combinations, agreement, length, scene consistency, available artwork, answerability and unique correct choices. For stories, derive answers from the accepted events. Reject the entire proposal if a question is unsupported.
3. On rejection, choose a reviewed exercise at the same level. The model cannot write profiles or decide correctness, scheduling, awards or mastery. Returning from a scene cancels outstanding requests and discards late results.

## Application boundaries and persistence

- **ReadingCore** owns deterministic English catalog checks, skill state, review selection, response evaluation, milestone decisions and report summaries. Keep these independent of SwiftUI, device audio and model availability. The existing Hebrew Journey and reading judge keep their current responsibilities.
- **ReadingGame** adds English routes to Home and hosts the map, games, dictionary, aquarium and parent views. Use SwiftUI for menus and simple games, and SpriteKit for interactive scenes that benefit from motion. Adapt a shared round description into each presentation. A scene returns child actions, never a proposed point balance.
- **Library** persists a versioned optional English record inside each Codable Child in the existing SwiftData Shelf. Missing English state means a new English journey. Preserve old profiles, Hebrew checkpoints, settings, purchases and logs. Use stable catalog IDs and never reassign them. Skip retired targets when scheduling. Avoid saving assets or generated stories in the profile.
- **English state** holds placement and support levels, per-item observations and due dates, confusion counts, discovery and mastery milestones, settings, world stamps, gifts, aquarium layout and daily practice aggregates. Keep the latest activity location and a round identifier for safe resume. Resume an interrupted round from its last saved prompt boundary, regenerating a curated equivalent if necessary.
- **Audio and generation services** return results tagged by child, round and prompt. Cancel playback, capture and generation on exit or profile change. Ignore stale callbacks even after cancellation. Keep microphone tests and narration mutually exclusive.

For each response, validate the active child and prompt, evaluate locally, then apply changes to a copy. Commit progress, checkpoint and any rewards together through the existing Library save path. Advance the prompt and celebrate awards only after a successful save. Reject duplicate submissions at a completed boundary. On save failure preserve the last committed state and offer retry without repeating the award. Existing profile load failures must never lead to overwriting the store with an empty collection.

## Parents area

Extend the existing parent gate with a per-child English report and settings. Show uppercase and lowercase mastery out of 26, introductory sound progress, words discovered and mastered by category, recent confusions, forgotten items due for review and recommended activities. Display sentence comprehension as correct independent first choices divided by eligible first choices, with sample count. Exclude demonstrations, revealed answers, skipped prompts and unavailable input. Show “no attempts yet” for an empty denominator.

Show voiced attempts and active English practice minutes by day with the current and previous local week. Exclude pauses and background time. Keep English aggregates separate from Hebrew reading logs. Let parents adjust difficulty, guidance and narration, and independently switch English capture and local generation on or off per child. Neither switch restricts access to curriculum or collectibles.

## Delivery and acceptance

Each row is a separate planning boundary. Test each phase with existing Hebrew profiles and offline play. Later phases extend the same saved state.

| Phase | Scope and playable acceptance check |
| --- | --- |
| 1. Foundation | Open English from the map with an existing or new child. Use a small reviewed D/d, dog, cat and ball sample for warm-up, playback, a picture choice, help, save, resume and a next suggestion. Verify a second child starts independently and Hebrew resumes unchanged. Use prepared content throughout. |
| 2. Letters | Deliver A–Z names, cases and introductory sounds with letter games and the eight letter arcade activities. Demonstrate a b/d confusion, a simpler round and a later review. |
| 3. Vocabulary | Deliver illustrated dictionary, initial themed sets including the five requested words, word games and memory rounds. Verify audio-only recognition and discovery across visits. |
| 4. Worlds | Populate the 24 locations and at least 1,000 distinct words. Check all art, audio and Hebrew meanings. Visit any world without a prerequisite. |
| 5. Sentences | Deliver at least 150 patterns, placement and instruction challenges, scripted conversations and curated stories. Complete them using pictures and actions alone. |
| 6. Games | Finish and audit every entry in both catalogs, including free and suggested arcade play. Repeat After Me supports listen-and-repeat before capture arrives. Check adaptive difficulty, skips, replay and untimed controls. |
| 7. Rewards | Integrate shared economy, gifts, stamps, stickers and aquarium. Check cross-language purchases, one daily treat, milestone persistence and no double credit. |
| 8. Local models | Add optional capture and validated generated exercises, sentences and stories. Verify both features independently enabled and disabled, offline, unavailable and cancelled. |
| 9. Family release | Complete parent reports and settings, tune personalization and check the full experience with children at different levels. Verify performance and Hebrew regressions on the target Mac. |

### Verification strategy

- Exercise selection and scheduling with a fixed clock, deterministic choices, assisted retries, mastery, lapse, skipped speech and day changes. Prove that a memory-only mistake leaves language knowledge intact.
- Validate catalog counts, IDs, translations, phonics references, audio and art coverage, grammar slots and playable answers. Review sample prompts and stories with people for natural English, clear Hebrew and child suitability.
- Use in-memory profile tests for legacy decoding, interrupted saves, duplicate actions, profile switches during audio, daily boundaries, free gifts and leaderboard totals. Run existing Hebrew core and hosted app tests serially with bounded workers.
- Substitute controlled audio and model results for automated tests. Include invalid output, unknown words, inappropriate combinations, ambiguous scenes, missing resources, cancellation and timeout. Verify that capture never starts automatically and no recordings or transcripts persist.
- Manually play the first visit and a return visit with networking off and microphone denied. Check Hebrew and English direction at the minimum window size, audio transitions, keyboard and pointer input, and an uninterrupted return to the saved Hebrew game. Test model performance and child speech separately with permission before choosing the final models.
