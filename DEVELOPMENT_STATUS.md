# NULL//SWARM 0.6 • 2026-12-15

Work continues on `development/android-validation` (PR #1). Main still contains 0.5. Earlier checkpoint history is in Git at deb7818.

## Playable

- Ten-minute Reactor Zero survival, adaptive waves, Warden and Architect, six weapons, four slots, three mutations, optional corruption, four kits and Foundry research.
- Multitouch, keyboard and controller, adjustable effects/audio, pause, analysis, progress checkpoints and backup codes.
- 0.6 adds a floating stick with a small dead zone, one-tick flick direction for dash, a boss compass, range and extraction guidance.
- Fixed hits near the Architect's edge and kills after fatal boss impacts. Reduced redundant enemy transforms, pickup calculations and hidden HUD work.
- Android caps rendering at 60 FPS. Low/medium target 720/900 vertical pixels for 3D on the S23 Ultra, high uses native resolution. UI remains full resolution.
- QA bots now respect disabled rerolls and fail early if stalled. Navigation and scoring remain unchanged. Old holdout seeds are regression cases.

## Verified build

- [0.6.0 ARM64 debug APK ZIP](https://github.com/jplopez21-crypto/NULL-SWARM/actions/runs/49687924958/artifacts/16948189865) from `bc2c42b`, code 8. Extract `android/null-swarm-development-debug.apk`. SHA256 `c08b36acb116f86e0a2a9ef44d32226af36cdb6c5b9302f8f44632faa5e38ae3`.
- The GitHub build passed. Download digest, v2 signature, alignment, Android launcher, native library hashes, surface fix and changed compiled scripts checked. The 102 packaged assets booted in isolation and reached live combat.
- Godot 4.6.3 passed all 15 local suites (5,095 checks plus launch, 204 UI layouts), 136 Python tests and replay parity. Fourteen normal-rules bot runs finished with 11 wins, 3 losses and no stalls. All six Engineer stress cases preserved gameplay results vs deb7818.
- Android 35 emulator passed [42 Mobile checks](https://github.com/jplopez21-crypto/NULL-SWARM/actions/runs/49687925030/job/153053914369), [56 lifecycle checks](https://github.com/jplopez21-crypto/NULL-SWARM/actions/runs/49687925009/job/153053915633) over 18 cycles and [59 gameplay/save checks on the patched surface](https://github.com/jplopez21-crypto/NULL-SWARM/actions/runs/49687924965/job/153053915371). These use x86_64 test exports. Check remaining CI jobs on bc2c42b before promotion.

## Next

1. Measure S23 Ultra sustained FPS, heat, cutout clearance, touch and sound. At 600 synthetic enemies local CPU p95 was 22.7–30.9 ms excluding rendering. The phone target remains unverified.
2. Investigate upgrade gaps up to 319 seconds in cautious bot play and crowded text during boss fights. Compare with human play before tuning.
3. Preserve backups and configure protected signing before store distribution. Progress is checkpointed, active combat is lost on process death. Local Java could not fetch Gradle, so use the hosted export.

**Before replacing Development**, save a Progress Backup code outside the app. CI uses rotating debug keys. [Restore steps](docs/android/PROGRESS_BACKUPS.md).
