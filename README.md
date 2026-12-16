# NULL//SWARM

An offline sci-fi survival roguelite for Android, implemented in Godot 4.6.3 / typed GDScript. Development build 0.6.2 includes floating touch steering, directional dashes, boss guidance and Android render scaling. Art and audio are still in development.

Open `project.godot` in Godot 4.6.3 and press F6 on `scenes/main.tscn` or F5. Deploy VANGUARD, survive ten minutes and destroy The Architect, collect blue memory shards, and select upgrades. Weapons target automatically.

- Move: WASD/arrows, controller left stick, or drag on the left side. Long swipes move the stick base with your thumb.
- Dash: Space, controller A, or tap the onscreen button while steering.
- **Parry** by dashing through an enemy projectile. The first intercepted shot per dash shortens the cooldown from 2.5 to 1.5 seconds. A gold ring, rising chime and Dash readout confirm success.
- **XP Pull** draws loose memory from up to 16 m away. Tap XP Pull next to Dash, press R or controller Y. It recharges in 45 seconds. Empty taps cost nothing.
- Pause: Escape, controller Start, or onscreen Pause.
- **Pause → End Deployment** opens banked results; **Run Analysis** shows actual damage channels and shares, loadout and corruption. Drone Systems combines Hive/sentry fire; support effects are not scored. Back returns to the same results.
- Build guide: **Pause → Build // Mutations** shows current weapons, ranks and slot-aware evolution paths while combat is paused. See [guide](docs/BUILD_GUIDE.md).
- Engineer: defeat The Architect once, then select it in the Foundry. Successful dashes leave one temporary sentry; it starts with Drone Hive and lower health. See [mechanics and test scope](docs/ENGINEER.md).
- Performance overlay: F3.
- Overclock: chain 20 kills with gaps under three seconds for six seconds of faster firing. The HUD shows the remaining kills, chain deadline and bonus duration. See [feedback rules](docs/OVERCLOCK.md).

## Verification

```sh
godot --headless --editor --import --quit
godot --headless --script tests/run_tests.gd
godot --headless -- --smoke
```

Use writable `XDG_DATA_HOME`, `XDG_CONFIG_HOME`, and `XDG_CACHE_HOME` locations in sandboxed environments. Tests use their own save filename, but the scene integration harness records test runs in the current Godot user-data directory; point XDG_DATA_HOME at an isolated test directory.

## Android debug build

[Get the 0.6.1 ARM64 APK archive](https://github.com/jplopez21-crypto/NULL-SWARM/actions/runs/49701055775/artifacts/16956055038) from GitHub Actions. Sign in and extract `android/null-swarm-development-debug.apk`. It installs as **NULL SWARM Development** (`com.nullswarm.game.development`). Each CI run uses a fresh debug key. The 0.6.0 and 0.6.1 APKs have different signatures. Before uninstalling the old Development build, [save a Progress Backup code outside the app](docs/android/PROGRESS_BACKUPS.md). Earlier Corruption installs have separate storage.

Select **Settings → 3D + Effect Quality** on Android. Medium targets 900 lines, Low targets 720 and High uses native resolution. The HUD stays at display resolution. The 60 FPS cap is a target. Physical Galaxy S23 Ultra frame times and thermals still need measurement.

The [build workflow](.github/workflows/build.yml) is the reproducible development export. Use a clean checkout with the matching Godot 4.6.3 export templates, JDK 21, Android SDK platform-tools, platforms 35 and 36, build-tools 35.0.1 and 36.1.0 and a local debug keystore. Configure Godot's Java, SDK and keystore paths. The development configuration edits the disposable copy's export preset.

```sh
godot --headless --editor --import --quit
python3 tools/configure_development_export.py
python3 tools/android_surface/prepare_development.py --android-jar "$ANDROID_HOME/platforms/android-35/android.jar" --output builds/qa/android-surface
python3 tools/export_android_debug.py --output builds/android/null-swarm-development-debug.apk --report-dir builds/qa/export-primary
python3 tools/android_surface/verify_development_apk.py builds/android/null-swarm-development-debug.apk --receipt builds/qa/android-surface/surface-build.json --abi arm64-v8a --output builds/qa/android-surface/apk-export.json
"$ANDROID_HOME/build-tools/35.0.1/apksigner" verify builds/android/null-swarm-development-debug.apk
python3 tools/run_export_smoke.py builds/android/null-swarm-development-debug.apk
```

The Android Release preset targets AAB through Godot's Gradle build. Install the matching Android build template and configure protected signing credentials before release export. No release credentials or live billing are included. Windows Desktop is an additional export preset; its export has not been tested.

See [development status](DEVELOPMENT_STATUS.md), [architecture](docs/ARCHITECTURE.md), and [asset manifest](docs/ASSET_MANIFEST.md).

## Repeatable gameplay QA

The separate **Repeatable gameplay QA** Actions workflow runs normal-rules bot cases and a synthetic combat CPU benchmark on pushes/PRs, manual dispatch, and daily at 03:23 UTC. Reports and diagnostic logs are uploaded as `null-swarm-gameplay-qa`, with tables in the workflow summary. The expanded QA also exercises UI lifecycle/window geometry, uploads staged software-rendered captures, and runs six additional fixed-seed sessions. Scheduled QA retains artifacts for 14 days and does not export a new APK. See [QA methods and limits](docs/AUTOMATED_QA.md).

```sh
godot --headless --script tests/run_playtests.gd
godot --headless --script tests/run_benchmark.gd
```

Bots do not receive injected invulnerability or forced boss kills. Stress fixtures deliberately do; their headless CPU timings are not Android FPS. The QA drivers and their fixture overrides are excluded from Android exports.

The 0.3.1 patch fixes pickup merging across distant positions and marks valuable packets with larger mint/gold visuals. Updated CI verification passed; [pickup comparison results](docs/qa/0.3.1/XP_COMPARISON.md) retain both positive and negative bot outcomes. The separately labelled XP comparison is described in [QA methods](docs/AUTOMATED_QA.md).

Adaptive formations begin analysis at 02:00, announce eight seconds before changing the enemy mix, and offer persistent counterplay hints. See [Adaptive Swarm rules and limits](docs/ADAPTIVE_SWARM.md).

The 0.4.1 memory cue points from the operative toward stationary uncollected XP and displays distance. It does not identify a safe path or automatically collect packets. Human readability and pacing improvement remain to be tested.

Corruption links become an optional alternate level-up choice from level 5. Review current/projected effects and lasting costs, or return to the exact same ordinary upgrade cards. See [Corruption Protocol rules](docs/CORRUPTION.md).

## Development Android validation

Check the resources actually shipped in an APK with Godot 4.6.3 and Python 3:

```sh
python3 tools/run_export_smoke.py path/to/debug.apk
```

The check launches only APK assets in an isolated headless project and save directory. It catches startup dependencies on excluded test files; native publication and emulator boot require it to pass. Android rendering, touch and lifecycle checks run separately.

[TEST_RESULTS.md](TEST_RESULTS.md) records current pass/fail/unavailable checks. Run `python3 tools/run_headless_checks.py` for isolated movement, system, corruption, UI and startup checks with strict completion/error detection. The Android runtime workflow builds a separate x86_64 Compatibility APK with read-only opt-in telemetry, installs it on Android 35, drives actual touchscreen input through ADB, and captures Android screenshots/logcat. It does not change combat stats. ARM64 Mobile export is a separate gate; phone performance and that renderer/ABI still require device testing. Weekly emulator scheduling takes effect on the default branch after merge.

The development pipeline now passes real Android 35 emulator checks alongside native ARM64 export and strict headless/normal-gameplay suites. [Verified results and APK](TEST_RESULTS.md) distinguish emulator Compatibility coverage from untested physical ARM64/Mobile performance. CI development APKs install as NULL SWARM Development, separately from earlier builds. Debug keys remain ephemeral.
