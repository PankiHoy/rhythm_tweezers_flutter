# Versioning and releases

Rhythm Tweezers follows Semantic Versioning using `MAJOR.MINOR.PATCH`:

- `PATCH` fixes defects without intentionally changing supported behavior.
- `MINOR` adds backward-compatible gameplay, screens, level capabilities, or
  public contracts.
- `MAJOR` permits incompatible changes to stable level formats or public
  contracts. Version `1.0.0` will mark the first production-stable release.

Versions below `1.0.0` represent active product development. A substantial
feature therefore advances the minor version, for example `0.1.0` to `0.2.0`.

Prereleases use `-alpha.N`, `-beta.N`, and `-rc.N` in that order when needed.
Examples are `0.2.0-alpha.1` and `0.2.0-rc.1`. Stable releases omit the suffix.

Flutter's build number follows `+` and always increases for every build sent to
TestFlight, App Store Connect, or Google Play, independently of the semantic
version. For example: `0.2.0+14`.

Every stable or prerelease checkpoint has:

1. An updated `pubspec.yaml` version and build number.
2. A dated entry in `CHANGELOG.md`.
3. Passing static analysis and automated tests.
4. An annotated Git tag named `v<version>`, such as `v0.2.0` or
   `v0.2.0-rc.1`.

Version scope is chosen from the user-visible and compatibility impact of the
changes, not from commit count.

