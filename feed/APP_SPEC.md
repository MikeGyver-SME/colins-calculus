# Colin's Calculus — iPad app v1.0.0 — build spec

## What it is
Colin's first iPad learning app. A daily calculus tutorial for students 8 and
older, starring cartoon Colin — the same one-idea-a-day format as the daily
"Colin's 60 Seconds Calculus Debrief" video show. Bank-only, NO AI, no chat,
no accounts, no ads, no tracking. Kids-category safe.

## The lesson source (the answer to "where do new lessons come from?")
The app does NOT generate lessons. It reads a lesson feed hosted on a
Cloudflare Worker + R2, and that feed is built from the daily show itself:

- Source of truth on disk: `~/workspace/goals/calculus-lab-daily-show/`
  - `hidden_files/message-YYYY-MM-DD.txt` — each day's lesson text
  - `hidden_files/calculus-lab-state.json` — episode N + used ideas
  - `files/calculus-lab-YYYY-MM-DD.mp4` — each day's episode video (~15-23 MB)
  - `hidden_files/audio-YYYY-MM-DD.mp3` — narration audio
- Feed builder: `~/workspace/goals/calculus-lab-daily-show/feed/build_lessons.py`
  (run it to regenerate). Output: `feed/lessons.json` — 22 lessons as of
  Nov 30, 2026, each with a HAND-VERIFIED practice answer (answers live in
  the script's ANSWERS dict; the script refuses to emit a lesson with none).
- Feed host (Worker source is built alongside this app; deploy target):
  `https://colins-calculus.mikegyver.workers.dev`
  - `GET /api/lessons` — full lessons.json (27 KB text)
  - `GET /api/today` — today's lesson by America/Chicago date
  - `GET /videos/<file>` and `/audio/<file>` — streamed from R2
  - `GET /health` — Worker status + lesson count
- Daily flow: the 4:52 PM show cron writes the new episode, then
  `feed/publish_lesson.py` uploads the new MP4 + MP3 to R2 and rebuilds +
  uploads lessons.json. The app picks the new lesson up on next launch.
  (If the Worker is not deployed yet, the app still works from its bundled
  copy of lessons.json — the feed only ADDS lessons.)

## Feed schema (lessons.json — READ THE REAL FILE, do not guess)
`~/workspace/goals/calculus-lab-daily-show/feed/lessons.json`
```json
{
  "version": 1, "feed": "colins-calculus",
  "updated": "2026-11-30",
  "base": "https://colins-calculus.mikegyver.workers.dev",
  "lessons": [
    {"episode": 1, "date": "2026-11-09",
     "title": "How fast is it changing?",
     "body": "Hi, I'm Colin! ... (idea text, practice removed)",
     "practice": {"question": "...", "answer": "..."},
     "video": "videos/calculus-lab-2026-11-09.mp4",
     "audio": "audio/audio-2026-11-09.mp3"}
  ]
}
```
Video/audio are RELATIVE to `base`. Episodes 1 and 2 both aired 2026-11-09
(ep2 files carry the `-ep2` suffix). The app must join base + relative path.
New lessons append with higher episode numbers; never reorder.

## App design (iPad-first SwiftUI, v1.0.0)
- App name: **Colin's Calculus**. Suggested bundle ID:
  `studio.mikegyver.colinscalculus` (Mike creates the App ID; pattern matches
  his other apps, e.g. studio.mikegyver.mgbirthday).
- Deployment target iOS 18.0. iPad-first layout that also runs on iPhone.
  SwiftUI + XcodeGen (`project.yml`), same shape as
  `~/workspace/mission-mg-birthday/` — READ that project's `project.yml`,
  `.github/workflows/testflight.yml`, and README.md and reuse the proven
  TestFlight pipeline shape (fastlane cert/sigh, tag-triggered).
- Art: title-card art is
  `~/workspace/goals/calculus-lab-daily-show/hidden_files/colin-calculus-reference.jpg`
  ("Colin's Calculus" title card, Colin with red balloon, chalkboard with a
  rising curve). Copy it into the app bundle and use it on the Today screen
  and as the app's visual anchor. NEVER use
  `colin-calculus-reference-misspelled.jpg` (the Nov 9 typo blooper backup)
  and NEVER use the Colin daily show's `colin-cartoon.png`.
- Screens (keep v1 small and solid):
  1. **Today** — today's lesson by Chicago date: title card art, episode
     number + date, video player (streams from the feed URL; show the title
     art as poster while loading), the idea text, then the practice problem
     with a "Show the answer" reveal and a "Got it!" button that marks the
     day done. Streak counter (consecutive Chicago days marked done,
     AppStorage/UserDefaults).
  2. **All Lessons** — list of every lesson (newest first), tap to open any
     past lesson with the same Today layout.
  3. No settings screen in v1 beyond an About row (MikeGyver Studio credit).
- Data: bundle a copy of `lessons.json` IN the app (offline fallback + day
  one). On launch, fetch `/api/lessons` from the feed base; on success,
  replace the local store and cache it; on failure, keep the bundled/cached
  copy and NEVER show an error screen for a failed refresh — the app must
  always open to a lesson. If the feed has a lesson dated after the bundled
  set, it appears in the list and becomes "today" on its date.
- Video: stream with AVPlayer from the feed URL. Videos are ~55 s, ~15-23 MB
  each — NEVER bundle them in the app (391 MB total would blow the cellular
  download limit). Audio: the narration MP3 is a nice-to-have "Listen" button
  on the lesson; include it if it fits cleanly, else v1.1.
- No network permission prompts, no accounts, no analytics, no ads, no
  in-app purchases, no external links, no chat. VoiceOver labels on the
  practice controls. Large, kid-friendly type; red shoes on Colin stay red.

## Skills and rules to read before building
- `~/workspace/custom-skills/ios_app_widget_testflight/SKILL.md` — the
  pre-tag checklist (WidgetKit entry point, version in pbxproj AND plist,
  ATS, build-number rule). This app has NO widget in v1, but the checklist's
  versioning + TestFlight rules still apply.
- `~/workspace/custom-skills/yew_wasm_trunk_shipping/SKILL.md` — NOT needed
  here (native SwiftUI, not Yew). Do not apply its rules to this project.
- iOS version rule (standing, from the YewBuilder v1.0.5 lesson): bump
  MARKETING_VERSION + CURRENT_PROJECT_VERSION in project.pbxproj (BOTH Debug
  and Release configs) AND CFBundleShortVersionString + CFBundleVersion in
  the plist; verify the version from the pbxproj, not the plist. v1.0.0 =
  build 1.
- Swift `if let` shadowing lesson (Kid Builder v1.0.4): `if let block {`
  shadows a `@State var block` — bind a different name.
- Pure ASCII in any .ps1 helper scripts (PowerShell 5.1 reads .ps1 as ANSI).
- No Swift toolchain exists on this VM — the next GitHub Actions run is the
  proof. Never call a Swift fix verified from the code change alone.

## Deliverables (in ~/workspace/colin-calculus-app/)
- Full XcodeGen source: `project.yml`, `ColinsCalculus/` (App + Views +
  Models + bundled `lessons.json` + title-card art), `ColinsCalculusTests/`
  (at least: feed JSON decodes; date-picking picks the right lesson;
  bundled lesson count matches the feed file), `.github/workflows/testflight.yml`,
  `README.md` (setup: create the App ID, repo, secrets, first TestFlight run;
  how the feed URL is configured; how a new lesson flows in).
- `push-colinscalculus.ps1` for Mike's PC (same shape as the mgbirthday one:
  clone/copy/commit/push/tag; ASCII only).
- Zip the whole folder to `~/workspace/your_files/colin-calculus-app-v1.0.0.zip`.
- Verify before zipping: every Swift file parses as UTF-8, no placeholder
  bundle IDs / URLs / secrets in the tree, `lessons.json` in the bundle is
  byte-identical to `feed/lessons.json`, the title art is the CORRECT
  reference jpg (not the misspelled one), and the workflow file matches the
  mgbirthday pattern (tag `v*` trigger, macos runner, fastlane).
- Do NOT attempt to deploy to TestFlight or create App IDs — that is Mike's
  side (portal + repo + secrets), and the README must say so plainly.
