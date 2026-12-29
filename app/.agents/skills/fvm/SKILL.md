---
name: fvm
description: Run every Flutter and Dart command through FVM (Flutter Version Management), using the project's pinned SDK. Use whenever you would run `flutter` or `dart`, e.g. pub get, analyze, test, format, run, build, create, gen-l10n, build_runner, or when checking or changing the Flutter version.
---

# Use FVM for Flutter and Dart

This project pins its Flutter SDK with [FVM](https://fvm.app). The version is
in `.fvmrc` at the project root:

```json
{ "flutter": "3.47.9" }
```

The `flutter` and `dart` on the PATH may be a different version. Running them
gives a different analyzer, different lints, a different `pubspec.lock` and
different behavior. **Always prefix the command with `fvm`.**

## The rule

| Never | Always |
| --- | --- |
| `flutter …` | `fvm flutter …` |
| `dart …` | `fvm dart …` |
| `flutter pub …` / `dart pub …` | `fvm flutter pub …` / `fvm dart pub …` |
| `dart run build_runner …` | `fvm dart run build_runner …` |

This applies to every command you run, and also to commands you write into
scripts, CI files, README instructions, Makefiles and IDE launch configs
(e.g. `"useFvm": true` in Zed/VS Code Dart launch configs).

## Common commands

```sh
fvm flutter pub get                 # install dependencies
fvm flutter pub upgrade             # upgrade within constraints
fvm flutter analyze                 # static analysis, must be clean before finishing
fvm dart format lib test            # format
fvm flutter test                    # all tests
fvm flutter test test/app_test.dart --plain-name "increments"   # one test
fvm flutter run -d linux            # run (devices: fvm flutter devices)
fvm flutter run -d chrome -t lib/web.dart
fvm flutter build apk|ios|web|linux
fvm dart run build_runner build --delete-conflicting-outputs
fvm flutter gen-l10n
fvm flutter create --platforms=linux,web .   # add platform folders
```

## Working directory

FVM finds the version by looking for `.fvmrc` in the current directory and
then in each parent directory. Sub-packages (e.g. `example/`, `template/`)
without their own `.fvmrc` use the root's version. Run commands from the
package you mean (`cd example && fvm flutter test`), not from the root, when
that package has its own `pubspec.yaml`.

## Checking the setup

```sh
fvm --version          # FVM is installed
fvm flutter --version  # the SDK the project uses: must match .fvmrc
fvm list               # installed versions; "Local" marks this project's
```

If the pinned version is not installed, `fvm flutter …` asks to install it, or
fails in non-interactive shells. Install it with `fvm install` (reads `.fvmrc`)
and then retry the command.

If `fvm` itself is missing, stop and tell the user. Don't fall back to the
global `flutter`.

## Things to ask before doing

- **Changing the Flutter version** (`fvm use <version>`, editing `.fvmrc`).
  It changes the SDK for everyone on the project. Only do it when asked, then
  run `fvm flutter pub get`, `fvm flutter analyze` and `fvm flutter test` to
  confirm it still works.
- **`fvm global`**: changes the user's machine-wide default. Don't run it.
- **`fvm remove`** / deleting cached SDKs.

## Don'ts

- Don't edit or commit the `.fvm/` folder. It's FVM's local state (a symlink
  to the cached SDK) and belongs in `.gitignore`. `.fvmrc` is committed.
- Don't run `flutter upgrade` or `flutter channel`. They would modify the
  cached SDK FVM manages. Use `fvm use`/`fvm install` instead (after asking).
- Don't hardcode SDK paths (`~/fvm/versions/...`). Use `fvm flutter` or the
  `.fvm/flutter_sdk` link for IDEs.
