# NULL//SWARM 0.6.2 • 2026-12-15

Work continues on `development/android-validation` (PR #1). Main still contains 0.5. Earlier checkpoint history is in Git at deb7818.

## Playable

- Ten-minute Reactor Zero survival, adaptive waves, Warden and Architect, six weapons, four slots, three mutations, optional corruption, four kits and Foundry research.
- Multitouch, keyboard and controller, adjustable effects/audio, pause, analysis, progress checkpoints and backup codes.
- 0.6 adds a floating stick with a small dead zone, one-tick flick direction for dash, a boss compass, range and extraction guidance.
- Fixed hits near the Architect's edge and kills after fatal boss impacts. Reduced redundant enemy transforms, pickup calculations and hidden HUD work.
- Android caps rendering at 60 FPS. Low/medium target 720/900 vertical pixels for 3D on the S23 Ultra, high uses native resolution. UI remains full resolution.
- QA bots now respect disabled rerolls and fail early if stalled. Navigation and scoring remain unchanged. Old holdout seeds are regression cases.

## 0.6.2 checkpoint

- Dash through a hostile projectile to parry. The first interception during movement refunds 1 s of the 2.5 s cooldown. Damage protection after the dash earns nothing. Count and time saved appear in results.
- Typed grid queries and fewer exclusion lookups kept all six Engineer stress fingerprints identical before adding parry. In the paired 600-enemy cases, CPU p95 fell from 20.9/22.0 to 17.1/15.3 ms (low/high). Headless, single paired run, no GPU. Reproduce with `godot --headless --script tests/run_benchmark.gd -- --engineer-stress --phase-profile`.
- 135 touch/dash checks, 61 audio checks and 137 Python tests passed. Full Android validation pending.

## 0.6.1 checkpoint

- **XP Pull** attracts loose memory within 16 m. Tap beside Dash, press R or controller Y. A successful pull starts a 45-second cooldown. Empty taps are free. Boss warnings now take priority over equipment and adaptation text.
- Four paired bot runs (Arcstorm and Kinetic, seeds 101 and 202) reduced the median longest gap between upgrades from 267 to 49 seconds. Both Arcstorm defeats became wins. Compare with human play before tuning. Reproduce with `godot --headless --script tests/run_playtests.gd -- --pull-comparison`.
- Two 0.6.0 emulator exports hit Maven Central HTTP 429. CI now tries the Google mirror first in temporary debug templates. All six emulator jobs cleared export on 0.6.1.

## Verified build

- [0.6.1 ARM64 debug APK ZIP](https://github.com/jplopez21-crypto/NULL-SWARM/actions/runs/49701055775/artifacts/16956055038) from `0e99219`, code 9. Extract `android/null-swarm-development-debug.apk`. APK SHA256 `3d3819425ea2d71f97445fbd5f278e96a306ee94682352aff98d523686cf53ff`.
- GitHub build passed. Verified digest, v2 signature, 16 KB alignment, launcher, engine hashes and surface patch. All 38 compiled scripts matched local export. The 102 packaged assets reached combat in an isolated Godot smoke test.
- Godot 4.6.3 passed 15 local suites (5,408 checks including 204 UI layouts), launch and replay parity. All 137 Python tests passed.

All five GitHub workflows passed. Android 35 emulator results use x86_64 test exports.

- [Gameplay QA](https://github.com/jplopez21-crypto/NULL-SWARM/actions/runs/49701055722) passed. [Android runtime](https://github.com/jplopez21-crypto/NULL-SWARM/actions/runs/49701055748) passed 59 gameplay/save checks and 56 recovery checks across 18 cycles.
- [Mobile renderer](https://github.com/jplopez21-crypto/NULL-SWARM/actions/runs/49701055715) passed 42 checks. The separate 8-check Arcstorm run earned the mutation, dealt damage and resumed with the same ranks.
- [Recovery comparison](https://github.com/jplopez21-crypto/NULL-SWARM/actions/runs/49701055750) reproduced the known failure in the unpatched control. The patched build passed both recovery and gameplay.

## Next

1. Measure sustained FPS, heat, cutout clearance, touch and sound on an S23 Ultra. Local CPU p95 at 600 synthetic enemies was 22.7–30.9 ms excluding rendering. The phone target remains unverified.
2. Check XP Pull balance and boss warning legibility during human play.
3. Configure protected signing before distribution. Progress is checkpointed but active combat is lost on process death. Use hosted Gradle export while local Java dependency downloads are blocked.

**Before uninstalling 0.6.0**, save a Progress Backup code outside the app. The 0.6.1 debug key differs. [Restore steps](docs/android/PROGRESS_BACKUPS.md).
