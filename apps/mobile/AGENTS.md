# Mobile app notes

Android client. The rules of the [root file](../../AGENTS.md) apply; this adds what only
matters in this folder. All commands run from `apps/mobile`.

## Where things are

| Path | Holds |
| :--- | :--- |
| `lib/src/app/` | Start, providers, router, theme, texts, reactions to Android events |
| `lib/src/data/` | drift database and repositories |
| `lib/src/platform/` | Interfaces to Android, each with its real implementation |
| `lib/src/services/` | Server connections, REST, pairing, sync, transfers |
| `lib/src/session/` | Remote session and pure logic: gestures, viewport, typing, air mouse, files |
| `lib/src/features/` | Screens, one folder each |
| `android/app/src/main/kotlin/` | Files, share target, transfer service, widget, small system calls |
| `dev/` | Preview and loopback, never part of a release |
| `test/` | Unit and widget tests; `test/support` has the fakes and the app harness |

## Commands

| Purpose | Command |
| :--- | :--- |
| Regenerate the database code | `dart run build_runner build`, `dart format lib`, then commit the `.g.dart` file |
| After changing a table | raise `schemaVersion`, then `dart run drift_dev make-migrations`, fill in the step, delete the generated `migration_test.dart` and extend `test/data/migration_test.dart` |
| Regenerate the texts | `flutter gen-l10n` (also runs with every build) |
| Every screen with made-up data | `flutter run -t dev/preview_main.dart` |
| The same for recording videos: only PC and server made up, smooth | `flutter run --profile -t dev/preview_main.dart --dart-define=ANDROID=true` |
| Real server and WebRTC without a PC | `flutter run -t dev/loopback_main.dart --dart-define=ARD_SERVER=http://10.0.2.2:8080` |

Both `dev` programs listen for commands, which makes them usable from a script:

- Preview: `adb forward tcp:8787 tcp:8787`, then `curl "localhost:8787/?to=/settings&theme=dark&lang=tr"`.
  `HOST` in a path stands for the made-up PC. See `_run` in the file for all commands.
- Loopback: `adb forward tcp:8788 tcp:8788`, then `curl "localhost:8788/?do=pair"`,
  `?do=go&to=/session/HOST`, `?do=timing` and `?do=report`.

## Rules of this app

- **Generated drift code and schemas are committed**, so CI needs no code generation. The
  localization files are generated from the ARB files in `lib/l10n` and committed too.
- Fast-changing state (cursor, telemetry, statistics) lives in listenables of
  `RemoteSession`, everything else in Riverpod providers in `app/providers.dart`.
- One PC has one session. Get it with `SessionManager.acquire` and release the lease; never
  create a `RemoteSession` in a screen.
- The server may not change what runs on the PC. The tables `macros` and `shortcut_layouts`
  hold only what the user made or approved here. Everything from the server goes through
  `SyncedRepository.applyRemote`; what this phone hasn't signed waits in `restored_items`.
- Before doing something in the user's name that they didn't just tap in the app (widget,
  clipboard, timers), check that the app is resumed and unlocked, right before doing it.
  Whatever measures the lock uses `elapsedTimeProvider`, never the wall clock.
- Pointer input needs a screen session: the host ignores it in a data session.
- Nothing may cover the remote picture for good. `test/features/session_test.dart` checks
  this for NFR-04 and has to stay green.
- Texts typed for the PC, clipboard contents, file names and codes never reach a log.
  Classes that hold them have a `toString` that only gives lengths.
- The app declares no deep link, Flutter's own handling is off in the manifest, and
  `AppCoordinator` swallows pages pushed by Android. Only `ShareActivity` is open to other apps, and it accepts
  nothing but readable `content:` files.
- `ml kit` (inside `mobile_scanner`) brings a library that reports usage to Google. The
  manifest removes its services; keep it that way when the plugin is updated.

## Pitfalls

- Flutter's automatic NDK installation fails with the new Android CLI. Install it once with
  `sdkmanager "ndk;28.2.13676358"` or let Gradle do it during the first build.
- Debug builds are far too slow to judge connecting: about 8 s on the emulator, against
  1.4 s in a profile build. Measure only profile or release builds.
- The emulator crashes when the keyboard opens unless it runs with
  `-gpu host -feature -Vulkan`.
- The emulator's frame rate drops from 60 to about 20 after an hour or two. Restart it
  before judging animations or recording.
- While a foreground service detaches, Android posts its last notification once more. The
  result of a transfer therefore goes through the service (`TransferService.stop`).
- Gboard sends Backspace as a key event and not as a text change. `RemoteKeyboard` has to
  mirror it, otherwise autocorrect deletes too much on the PC.
- `retryNow()` does nothing while the connection looks alive. Use
  `ServerDirectory.reconnect()` after a change of network.
