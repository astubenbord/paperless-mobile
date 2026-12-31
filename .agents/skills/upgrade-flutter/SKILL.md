---
name: upgrade-flutter
description: Upgrades the repository's Flutter version to a specified or the latest stable release by updating .fvmrc and the Flutter submodule reference (without cloning Flutter), and applies required migrations.
---

# Upgrade Flutter Skill

## Trigger

Use this skill when the user types `/upgrade-flutter [version]`.

- If a version is provided, use that exact Flutter release version.
- If no version is provided, use the latest stable Flutter release.

## The submodule is only a reference

The `flutter` submodule is **never initialized**. The `flutter/` directory is empty, and the repository only records a commit SHA for it (a gitlink). Upgrading means changing that SHA directly in the Git index.

Never clone or download the Flutter repository. Do not run `git clone`, `git submodule update`, `git submodule init` and do not run any `git -C flutter ...` command (in an empty directory it operates on this repository instead).

## Workflow

1. From the repository root, read the current version from `.fvmrc`; it is needed for the migration step. Check that `git submodule status flutter` starts with `-` (uninitialized). If it does not, or if `.fvmrc` or the `flutter` reference already has uncommitted changes, stop and report it. Preserve unrelated changes.
2. Resolve the target version:
   - For an explicit version, use the supplied version.
   - Otherwise, read the latest stable version from Flutter's official release metadata (`https://storage.googleapis.com/flutter_infra_release/releases/releases_<platform>.json`, using `linux`, `macos`, or `windows` for the current platform). Match `current_release.stable` to a release with `channel` set to `stable` and use its `version`. Do not select a prerelease or infer the latest version from an installed SDK.
3. Resolve the tag to its commit SHA without cloning:

   ```sh
   git ls-remote --tags https://github.com/flutter/flutter 'refs/tags/<version>' 'refs/tags/<version>^{}'
   ```

   If a `^{}` line is returned (annotated tag), use its SHA; otherwise use the SHA of the plain tag line. If nothing is returned, stop; do not substitute another version.
4. Update only the `flutter` version value in `.fvmrc`, preserving its other settings.
5. Point the submodule reference at the tag's commit:

   ```sh
   git update-index --cacheinfo 160000,<sha>,flutter
   ```

   This necessarily stages the reference, since there is no checkout to hold an unstaged change. Confirm with `git ls-files -s flutter` that it shows `<sha>`.
6. Review Flutter's breaking-change migration guidance at `https://docs.flutter.dev/release/breaking-changes#released-in-flutter-<version>`, replacing `<version>` with the release's major.minor version (for example, `3.41`). Check each major.minor release between the previous SDK version and the target, and apply the documented migrations that are relevant to this project. Run any prescribed migration tools and make necessary manual code changes; do not apply unrelated migrations.
7. Verify with an SDK of the target version that is already installed, such as `~/fvm/versions/<version>/bin/flutter`: run `pub get`, `gen-l10n`, analysis, and the relevant tests. If none is installed, do not install one (FVM would clone Flutter, including implicitly through `fvm flutter`). Report that the project is unverified and ask the user to provide the SDK.
8. Report the target version and SHA, migrations applied, verification results, and that the `flutter` reference is staged. Do not stage anything else and do not commit.

## Important Notes

- The version in `.fvmrc` and the commit referenced by `flutter` must always match the same release tag.
- Never use Flutter's `master`, `beta`, or `dev` channel when the user requests the latest version without specifying a channel; latest means latest stable.
- Do not change `.gitmodules` or unrelated repository contents. Change dependencies only if the new SDK requires it, and never edit generated files by hand.
- Do not discard user changes.
