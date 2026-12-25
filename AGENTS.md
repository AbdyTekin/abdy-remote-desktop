# AGENTS.md

Instructions for AI coding agents. This file is the single source of rules for this
repo: `CLAUDE.md` only imports it, and Codex and Antigravity read it directly.

Abdy Remote Desktop controls a Windows laptop from an Android phone while the phone,
the laptop and the home server may all be on different networks. It is a university
Mobile Programming project built by one person.

## Read first

| File | Read it when |
| :--- | :--- |
| [docs/prd.md](docs/prd.md) | Starting any task. Requirements (FR, NFR), decisions (K), risks (R), security model |
| [docs/roadmap.md](docs/roadmap.md) | Starting any task. Task list (T) and what is in progress |
| [docs/crd-analizi.md](docs/crd-analizi.md) | Working on UI, or on anything compared with Chrome Remote Desktop |

Docs are in Turkish because the class and the instructor read them. Cite IDs (FR-22,
K-04, T-015) in branches, commits, PRs and code comments where they help.

## Current state

v1.0.0 was released on 2026-12-24 with the phone app, the Windows host and the server. The
roadmap has the status of each task. Don't document a command that hasn't been run.

## Working across agents

Claude Code, Codex and Antigravity all work here. They don't share chats or memory, so
the repo is the only shared memory.

1. **Start.** Run `git status`, `git fetch` and `git branch -r`. Another agent may have
   left uncommitted work; don't revert or reformat changes you didn't make.
2. **Pick one task.** Use the task the user names, otherwise the first `yapılacak` task
   in the roadmap whose dependencies are `bitti`. One task per session.
3. **Claim it.** Work on the branch `t-015-short-name`. A remote branch with that task
   number means it is taken. Only push when the user has asked for it, so if you can't
   push, tell the user which task you are holding.
4. **Isolate.** Two agents never share a working tree. Use a git worktree per task and
   don't run two tasks that touch the same package at once. `packages/protocol` changes
   go alone and merge first.
5. **Stay in scope.** Build what the task's FR acceptance criteria say. Put anything
   else you notice in the PR under "Follow-ups".
6. **Verify.** See Checking your work. Paste real output in the PR, never a claim.
7. **Hand off.** The PR description is the handoff. Use these headings: `Task`,
   `What changed`, `How it was verified`, `Not done or not verified`, `Follow-ups`.
   Work stopped midway goes in a draft PR with the same headings.
8. **Cross-review.** A different agent from the author reviews each PR against the FR
   criteria and the security model. The reviewer reports; the author fixes.
9. **Merge.** Only the user merges. The PR that finishes a task also sets its status to
   `bitti` in the roadmap.

### Who may decide what

| Change | Rule |
| :--- | :--- |
| Implementation detail inside one package | Agent decides, notes it in the PR |
| New dependency, message type or table | Agent proposes in the PR with the reason |
| Anything in PRD section 10 (K), security model, scope or priorities | Ask the user first, then update the PRD in the same PR |

If code and docs disagree, stop and ask which one is right. Don't silently fix either.

### Keeping this file useful

- What the next agent needs to know goes here, in the docs or in a code comment.
- `CLAUDE.md` must keep importing this file with `@AGENTS.md` and hold nothing else.
- Keep this file under 200 lines and 24,000 bytes, the smallest limit among the agents.
- When a package needs its own rules, add `AGENTS.md` in its folder plus a `CLAUDE.md`
  containing only `@AGENTS.md`.

## Repo map

One pub workspace (K-06): a single `pubspec.lock` at the root, and every package's
`pubspec.yaml` has `resolution: workspace`.

| Path | Holds |
| :--- | :--- |
| `docs/` | PRD, roadmap, analysis, reports, screenshots |
| `apps/mobile/` | Flutter Android client (`ard_mobile`). **Read [its notes](apps/mobile/AGENTS.md) before you work there**, because not every tool loads them by itself |
| `apps/host/` | Flutter Windows host (`ard_host`) |
| `apps/server/` | Dart server: registration, presence, signaling, sync (`ard_server`) |
| `packages/protocol/` | Shared messages, signing, versioning. No Flutter imports |
| `packages/rtc/` | Signaling connection and WebRTC session shared by mobile and host |
| `packages/ui/` | Theme, fonts and logo shared by mobile and host |
| `infra/` | Docker Compose, Tailscale Serve config, backups |

## Commands

Run from the repo root. Flutter 3.50.4; the Android build needs JDK 17
(`flutter config --jdk-dir`), the Windows build needs Visual Studio Build Tools 2022 with
C++ and ATL, and Windows Developer Mode for plugin symlinks.

| Purpose | Command |
| :--- | :--- |
| Get dependencies | `flutter pub get` |
| Format | `dart format apps packages` |
| Analyze | `dart analyze --fatal-infos` |
| Test protocol | `dart test packages/protocol` |
| Test rtc | `flutter test packages/rtc` |
| Test mobile | `flutter test` in `apps/mobile` |
| Build mobile | `flutter build apk --release --split-per-abi` in `apps/mobile` |
| Try mobile without a PC | `flutter run -t dev/preview_main.dart` in `apps/mobile`, see [its notes](apps/mobile/AGENTS.md) |
| Test host | `flutter test` in `apps/host` |
| Build host | `flutter build windows --release` in `apps/host` |
| Host screenshots | `flutter test test/ui/screenshots_test.dart` in `apps/host`, with `ARD_SCREENSHOTS=<folder>`; made-up data only |
| Check capture, sound and files on Windows | `flutter build windows --release -t dev/session_check.dart` in `apps/host`, then run the exe with `ARD_PROFILE=dev-check` |
| Measure leftovers, sharpness and encoder, or file speed on a bad network | the same with `dev/picture_check.dart` or `dev/file_speed_check.dart` |
| Check the whole host with a server | the same with `dev/server_check.dart` and `ARD_SERVER=http://127.0.0.1:8080` |
| Start the server's test database | `docker compose -f infra/compose.test.yaml up -d --wait` |
| Test server | `dart test apps/server`, with `ARD_TEST_DATABASE_URL=postgres://ard:ard@127.0.0.1:55432/ard`; without it the integration tests are skipped |
| Build the server image | `docker build -f apps/server/Dockerfile -t ard-server:dev .` |
| Run the server locally | `docker compose -f infra/compose.local.yaml up -d --wait`, with `ARD_SERVER_IMAGE=ard-server:dev` |
| Check a running server | `dart run apps/server/tool/smoke.dart http://127.0.0.1:8080` |

Material widgets come from `package:material_ui/material_ui.dart`, not from
`package:flutter/material.dart`.

### Host notes

- **Set `ARD_PROFILE=<name>` for every run that isn't the owner's.** It has its own
  settings, key, receive folder and instance lock.
- Code that needs a window handle, a message loop or COM is in the C++ runner
  (`host_shell.cpp`, seen from Dart as `NativeShell`). Plain Win32 calls go through FFI.
- A session starts and ends only in `SessionController`. Its value is set before anything
  is captured, and the session bar follows that value.
- Whatever gives a phone more rights (pairing, permissions) is refused while a session runs,
  because the phone can press the buttons of the host window too. Use `changePermissions`.
- System sound is added after the picture and needs a second offer in the session. The
  capture plugin stops the sound whenever any screen capture ends.
- The host prefers VP9: VP8, H.264 and AV1 leave traces of closed windows on still
  backgrounds. Measure with `picture_check` before changing codec or encoder limits.
- `webrtc_overrides.h` turns off TCP candidates in the plugin, which would open ports and
  make the Windows firewall ask. After a plugin update, check that no TCP port listens.
- Macros press keys only after the opened app is in front. `dart run dev/windows_check.dart
  zen.exe` shows which windows the launcher sees.
- `ActionResult` with ref `host` is a notice, not an answer: `input_blocked`, `locked`,
  `unlocked`.

## Rules that protect the user

This app gives full control of a computer. Don't weaken these without being asked to.

- **Nothing on the public internet.** The server is reachable only inside the tailnet.
  No Tailscale Funnel, no port forwarding, no public TURN (K-03).
- **The server is not trusted with control.** Session descriptions are signed end to end
  with device keys exchanged by QR. The server relays; it can't impersonate a device.
- **Media and files never pass through the server** (K-04), unless the R-01 fallback has
  been approved in the PRD.
- **The host always shows an active session.** The indicator can't be turned off, and
  one click ends the session.
- **Pairing is short-lived and confirmed.** 120 seconds, single use, approved on the host.
- **No free-form shell execution.** Macros are key sequences or apps on the host's allow
  list. The only argument an app ever gets is an http(s) address checked by `parseWebLink`,
  and only if its owner marked it as a browser. The host builds Claude's link itself.
- **File writes are confined.** Fixed target folder, sanitized names, no `..` or absolute
  paths, no overwriting.
- **Never log input.** No keystrokes, clipboard contents, file contents, keys or tokens
  in logs, crash reports or test fixtures.
- **No telemetry.** The apps contact only the user's own server, their paired devices,
  and the operating system services a feature needs, such as speech recognition.

## Code

- Dart everywhere, strict analysis, no `dynamic` outside JSON decoding boundaries.
- `packages/protocol` is the only place message shapes are defined. Every message has an
  encode/decode round-trip test and a rejection test.
- Platform calls (camera, sensors, `SendInput`, capture, Keystore) sit behind interfaces,
  so logic can be tested without a device.
- Pointer movement goes on the unreliable channel; clicks and keys on the reliable one.
  Never mix them (PRD 7.2).
- Text input goes as Unicode, not key codes, so Turkish characters survive. Test with
  `ğüşıİöç`.
- User-facing strings live in the localization files, Turkish first, then English.
- Code, comments, commits and PRs are in English. Comments explain why, not what.
- Pin dependency versions. A new dependency must be maintained and must not phone home.
- Package APIs change often. Check the current pub.dev docs instead of relying on memory.

## Checking your work

- Run the format, analyze and test commands before calling anything done.
- If it touches UI, run the app, look at it in portrait, landscape, light and dark, and
  attach screenshots.
- If it touches capture, input or networking, test on a real phone and laptop. If you
  can't, write "not verified on device" in the PR.
- Compare network changes on the same Wi-Fi and on different networks.
- Security rules need a test that shows the bad input being rejected.

## Screenshots and data

Mask email addresses, tailnet names, device names and tokens before adding an image. The
repo is public. The same goes for code, docs, commits and PRs: no tailnet names, no addresses
of the user's devices.

## Git

- Commit or push only when asked. `main` stays releasable; work goes through PRs.
- Short imperative subjects with the task ID: `T-014: show offline hosts from SQLite`.
- Never commit `.env`, keys, keystores, build output, or local agent files such as
  `CLAUDE.local.md`.
- Don't rewrite history that has been pushed.
