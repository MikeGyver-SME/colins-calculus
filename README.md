# Colin's Calculus 1.0.0 (1)
Native iPad/iPhone SwiftUI, iOS 18+. Original bank preserved byte-for-byte. Episode artwork compressed for bundled posters. No AI, accounts or analytics. Text works offline; media requires deployed R2. The Listen button is included. Archive visits do not increment today's streak.

## TestFlight (your steps)
Apple App ID and App Store Connect app record: studio.mikegyver.colinscalculus. Repository: MikeGyver-SME/colins-calculus. Configure only TEAM_ID, ASC_KEY_ID, ASC_ISSUER_ID, ASC_KEY_P8 (raw PEM text). Run push-to-github.ps1 from Windows. In GitHub Actions select Colins Calculus iOS, Run workflow, and optionally check upload. Tags do not trigger CI. The workflow uses the supplied Pocket Mail automatic signing pattern. Build number is github.run_number.github.run_attempt (first run 1.1); source baseline is 1.0.0 (1). The first CI run is the actual iOS compilation/signing proof. TestFlight processing and tester assignment remain your steps.

## Worker
From cloudflare, npm install or use npx wrangler, authenticate, create R2 bucket `colins-calculus` using `npx wrangler r2 bucket create colins-calculus`, then `npx wrangler deploy`. Confirm workers.dev URL matches feed base. Arrange original media under a directory with videos/ and audio/ matching JSON paths. Run publish.ps1 -MediaRoot <absolute path>. It uploads media before publishing the feed. No media supplied in this package. Check /health, /api/lessons and a video byte range. Worker is not deployed here.

## Daily updates
Original feed builder is included unchanged. It expects the original daily-show folder layout and state JSON (not supplied); use it in that environment, add a human-reviewed answer for each new episode, regenerate feed/lessons.json and run publish.ps1. Do not regenerate the bundled bank independently; copy the exact feed bytes when preparing a later app release. New lessons use the title artwork until a later app build adds more posters. No automated daily scheduler is installed; integrate the publish step after the existing show and review process.

## Verification
Source-only release; iOS SDK compilation, signing, TestFlight and live R2 playback not verified locally. Original lesson wording is unchanged, including any pedagogical simplifications. Review before public release. App Store privacy/category declarations and current Kids rules remain submission tasks.
