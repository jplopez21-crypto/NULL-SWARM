# NULL//SWARM 0.6 • 2026-12-15

Work continues on `development/android-validation` (PR #1). Main still contains 0.5. Earlier checkpoint history is in Git at deb7818.

## Playable

- Ten-minute Reactor Zero survival, adaptive waves, Warden and Architect, six weapons, four slots, three mutations, optional corruption, four kits and Foundry research.
- Multitouch, keyboard and controller, adjustable effects/audio, pause, analysis, progress checkpoints and backup codes.
- 0.6 adds a floating stick with a small dead zone, one-tick flick direction for dash, a boss compass, range and extraction guidance.
- Fixed hits near the Architect's edge and kills after fatal boss impacts. Reduced redundant enemy transforms, pickup calculations and hidden HUD work.
- Android caps rendering at 60 FPS. Low/medium target 720/900 vertical pixels for 3D on the S23 Ultra, high uses native resolution. UI remains full resolution.
- QA bots now respect disabled rerolls and fail early if stalled. Navigation and scoring remain unchanged. Old holdout seeds are regression cases.

## Verification and next steps

1. Local Godot 4.6.3 scene smoke, 1,384 system checks, 201 input checks, 168 GUI checks and two deterministic replays passed. Python passed 136 tests. Full rerun and signed ARM64 export pending.
2. Check Android build, APK asset smoke, emulator and performance reports. Local Gradle distribution download failed in Java. Hosted build is the preferred export.
3. Measure real S23 Ultra touch, camera cutout, audio and sustained frame times. Device FPS and thermals remain unverified. Review upgrade gaps and balance before expanding content.

Development uses rotating debug keys. Export a Progress Backup code before replacing an install. Permanent progress is checkpointed, active combat is lost on process death. Protected release signing and store distribution remain open.
