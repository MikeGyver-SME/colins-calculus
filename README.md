# Colin's Calculus 1.0.1
Offline lesson bank and native iOS speech narration. Video streams directly from https://mikegyver-studio.si/colins-calculus/ using the original video filename in each lesson. Episode 2 requires calculus-lab-2026-11-09-ep2.mp4. No Cloudflare deployment is required. Existing Cloudflare files are retained only for historical reference.

Optional daily updates: publish feed/lessons.json as lessons.json at the same website root, appending vetted lessons in episode order without modifying the original 22 records. Publishing an MP4 alone does not create a new lesson. The app refreshes on launch, foreground and archive pull-to-refresh. Missing feed leaves bundled lessons usable. Videos require internet; no video download/cache feature in this release.

Update: extract this ZIP and copy its Colins-Calculus contents over your existing Git checkout, preserving .git. Run push-to-github.ps1 from that checkout. In GitHub Actions choose Colins Calculus iOS > Run workflow > main > check Sign and upload to TestFlight. The four existing secrets and signing workflow are unchanged. If certificate quota recurs, inspect unused development certificates before revoking anything. The SDK warning is not addressed in this release.

Test on iPhone and iPad: play episodes 1, 2 and 22; stop video; listen and stop narration; check narration in airplane mode; verify practice and streak; verify missing video message; verify version in About. Native compilation and device playback must be verified in CI/TestFlight.

## v1.0.3 — Feed Resilience

About → Feed Diagnostics → Force Sync Now. Requests bypass local HTTP caching and use a unique query parameter. Existing lesson corrections are accepted; shrinking banks and invalid episode sequences are rejected. Last accepted content remains available on failure. Diagnostics show HTTP status, attempt/success times, episode count and decoding/validation errors. Existing native narration and video behavior are unchanged. The archived app is checked for the exempt-encryption declaration before export. The bundled 23-lesson seed is unchanged; later episodes come from the live manifest.
