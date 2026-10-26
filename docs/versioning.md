# Versioning and releases

Versions are `MAJOR.MINOR.PATCH+BUILD` ([Semantic Versioning](https://semver.org/)
plus Flutter's build number). The rules below are enforced by
`tool/release/release.py`; CI fails when `pubspec.yaml`, `CHANGELOG.md`, and
the rules disagree.

## Which number moves

The bump is decided by what is under "Unreleased" in the changelog, not by
judgement or commit count:

| Unreleased contains | Before 1.0 | From 1.0 |
| --- | --- | --- |
| only `Fixed` | patch | patch |
| any `Added`, `Changed`, or `Removed` | minor | minor |
| any `Breaking` | minor | major |

- `Breaking` is a change that loses or ignores something a player or a level
  author already had: a save that no longer loads, a level format that no
  longer parses, a removed mode. A change with a migration is not breaking.
- `Changed` is any change a player can notice (look, sound, timing, copy,
  layout). Refactors, docs, tests, and tooling with no visible effect are not
  logged and release nothing on their own.
- `1.0.0` is the App Store release. It is cut on purpose
  (`cut major`); no rule requires it.

The tool refuses a bump that is smaller or larger than the rule gives.

## Names

Every minor and major release from 0.2.0 on has a name in the changelog
heading and the tag message (`0.2.0 "Salon Opening"`); patches never do.

## Build number

The number after `+` only goes up, by one, and is never reused or reset:
every release cut adds one, and every further upload of the same version to
TestFlight or a store adds one with `release.py build`. Installs on the
development iPhone don't need a new build number.

## Changelog

[Keep a Changelog](https://keepachangelog.com/) style, in `CHANGELOG.md`:

- `## Unreleased` at the top, always present (empty after a cut).
- Releases below it, newest first: `## X.Y.Z "Name" - YYYY-MM-DD` (patches
  without the name).
- Under each version only these sections, in this order: `Breaking`,
  `Added`, `Changed`, `Removed`, `Fixed`. One `- ` entry per change, written
  for a player.
- Every user-visible change adds its entry in the same commit as the change.

## Cutting a release

```bash
python3 tool/release/release.py status                       # what the rule requires
python3 tool/release/release.py cut minor --name "Name"      # or: cut patch
# format, analyze, test (docs/tooling.md), then:
git commit -am 'chore(release): vX.Y.Z "Name"'
git tag -a vX.Y.Z -m 'vX.Y.Z "Name"'
python3 tool/release/release.py check --tags
git push && git push origin vX.Y.Z
```

`cut` moves "Unreleased" under a dated heading, sets the version, and adds
one to the build number; it never commits or tags. A release commit holds
only the version bump and the changelog move, after the work it releases is
committed. The tag is annotated and named `v<version>`; every released
version in the changelog has one.

## Prereleases

Not used before the App Store: test builds go out as build numbers. From
then on, `-rc.N` may precede a major or minor release when one needs outside
testing.
