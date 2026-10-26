"""Versions and releases, by the rules in docs/versioning.md.

  python3 tool/release/release.py status          # version, unreleased changes, required bump
  python3 tool/release/release.py check [--tags]  # pubspec, changelog, and tags agree
  python3 tool/release/release.py cut minor --name "Precision Cut"
  python3 tool/release/release.py cut patch
  python3 tool/release/release.py build           # next build number, same version

cut and build only edit pubspec.yaml and CHANGELOG.md; committing and tagging
stay manual (the commands are printed). Standard library only.
"""

from __future__ import annotations

import argparse
import datetime
import re
import subprocess
import sys
from dataclasses import dataclass
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
PUBSPEC = ROOT / "pubspec.yaml"
CHANGELOG = ROOT / "CHANGELOG.md"

UNRELEASED = "## Unreleased"
BUMPS = ("patch", "minor", "major")
# Changelog sections allowed under a version, in the order they are written.
SECTIONS = ("Breaking", "Added", "Changed", "Removed", "Fixed")
# Sections that need more than a patch: anything but fixes.
BEYOND_PATCH = {"Breaking", "Added", "Changed", "Removed"}

_PUBSPEC_VERSION = re.compile(r"^version: (\d+)\.(\d+)\.(\d+)\+(\d+)$", re.M)
_RELEASE_HEADING = re.compile(
    r'^## (\d+)\.(\d+)\.(\d+)(?: "([^"]+)")? - (\d{4}-\d{2}-\d{2})$'
)


class ReleaseError(Exception):
    pass


@dataclass(frozen=True, order=True)
class Version:
    major: int
    minor: int
    patch: int

    def __str__(self) -> str:
        return f"{self.major}.{self.minor}.{self.patch}"

    def bumped(self, bump: str) -> Version:
        if bump == "major":
            return Version(self.major + 1, 0, 0)
        if bump == "minor":
            return Version(self.major, self.minor + 1, 0)
        return Version(self.major, self.minor, self.patch + 1)


@dataclass(frozen=True)
class Release:
    version: Version
    name: str | None
    date: datetime.date


# Minor and major releases are named from this one on (0.1.0 predates names).
FIRST_NAMED = Version(0, 2, 0)


# --- pubspec ---------------------------------------------------------------


def read_pubspec(text: str) -> tuple[Version, int]:
    match = _PUBSPEC_VERSION.search(text)
    if match is None:
        raise ReleaseError("pubspec.yaml needs a 'version: X.Y.Z+BUILD' line")
    major, minor, patch, build = map(int, match.groups())
    return Version(major, minor, patch), build


def write_pubspec(text: str, version: Version, build: int) -> str:
    return _PUBSPEC_VERSION.sub(f"version: {version}+{build}", text, count=1)


# --- changelog -------------------------------------------------------------


def _unreleased_bounds(lines: list[str]) -> tuple[int, int]:
    try:
        start = lines.index(UNRELEASED)
    except ValueError:
        raise ReleaseError(f"CHANGELOG.md has no '{UNRELEASED}' heading") from None
    end = next(
        (i for i in range(start + 1, len(lines)) if lines[i].startswith("## ")),
        len(lines),
    )
    return start, end


def unreleased_sections(text: str) -> dict[str, int]:
    """Section name -> number of entries under "Unreleased"."""
    lines = text.splitlines()
    start, end = _unreleased_bounds(lines)
    sections: dict[str, int] = {}
    current = None
    for line in lines[start + 1 : end]:
        if line.startswith("### "):
            current = line[4:].strip()
            if current not in SECTIONS:
                raise ReleaseError(
                    f"unknown changelog section '{current}'; use {', '.join(SECTIONS)}"
                )
            if current in sections:
                raise ReleaseError(f"changelog section '{current}' appears twice")
            sections[current] = 0
        elif line.startswith("- "):
            if current is None:
                raise ReleaseError("changelog entry outside a section: " + line)
            sections[current] += 1
    order = [s for s in SECTIONS if s in sections]
    if list(sections) != order:
        raise ReleaseError("changelog sections out of order; write " + ", ".join(order))
    return {name: count for name, count in sections.items() if count}


def releases(text: str) -> list[Release]:
    found = []
    for line in text.splitlines():
        if line.startswith("## ") and line != UNRELEASED:
            match = _RELEASE_HEADING.match(line)
            if match is None:
                raise ReleaseError(
                    f"bad release heading '{line}'; write "
                    '\'## X.Y.Z "Name" - YYYY-MM-DD\' or \'## X.Y.Z - YYYY-MM-DD\''
                )
            major, minor, patch, name, date = match.groups()
            found.append(
                Release(
                    Version(int(major), int(minor), int(patch)),
                    name,
                    datetime.date.fromisoformat(date),
                )
            )
    return found


def cut_changelog(text: str, release: Release) -> str:
    lines = text.splitlines()
    start, end = _unreleased_bounds(lines)
    body = lines[start + 1 : end]
    while body and not body[-1].strip():
        body.pop()
    name = f' "{release.name}"' if release.name else ""
    heading = f"## {release.version}{name} - {release.date.isoformat()}"
    new = lines[: start + 1] + ["", heading] + body + [""] + lines[end:]
    return "\n".join(new) + "\n"


# --- rules -----------------------------------------------------------------


def required_bump(version: Version, sections: dict[str, int]) -> str:
    """The smallest bump the unreleased changes allow."""
    if not sections:
        raise ReleaseError("nothing under 'Unreleased' to release")
    if "Breaking" in sections and version.major >= 1:
        return "major"
    if BEYOND_PATCH & sections.keys():
        return "minor"
    return "patch"


def plan_cut(
    version: Version, sections: dict[str, int], bump: str, name: str | None
) -> Version:
    needed = required_bump(version, sections)
    # 1.0.0 is the App Store release: cut on purpose, never required by a rule.
    first_stable = bump == "major" and version.major == 0
    if not first_stable and bump != needed:
        raise ReleaseError(
            f"the unreleased changes ({', '.join(sections)}) make this a {needed} "
            f"release, not {bump}"
        )
    target = version.bumped(bump)
    if bump == "patch" and name:
        raise ReleaseError("patch releases have no name")
    if bump != "patch" and not name:
        raise ReleaseError(f"a {bump} release needs a --name")
    return target


def check(pubspec: str, changelog: str) -> list[str]:
    """Every rule the files must satisfy; an empty list means they agree."""
    problems = []
    try:
        version, build = read_pubspec(pubspec)
        unreleased_sections(changelog)
        history = releases(changelog)
    except ReleaseError as error:
        return [str(error)]
    if build < 1:
        problems.append("the build number starts at 1")
    if changelog.splitlines().count(UNRELEASED) != 1:
        problems.append(f"CHANGELOG.md needs exactly one '{UNRELEASED}' heading")
    if not history:
        problems.append("CHANGELOG.md has no released version")
        return problems
    if history[0].version != version:
        problems.append(
            f"pubspec.yaml is {version} but the latest changelog release is "
            f"{history[0].version}"
        )
    for newer, older in zip(history, history[1:]):
        if not newer.version > older.version:
            problems.append(f"{newer.version} is listed above {older.version}")
        if newer.date < older.date:
            problems.append(f"{newer.version} is dated before {older.version}")
    for release in history:
        is_patch = release.version.patch > 0
        if release.version >= FIRST_NAMED and not is_patch and not release.name:
            problems.append(f"{release.version} needs a name")
        if is_patch and release.name:
            problems.append(f"{release.version} is a patch; patches have no name")
    return problems


# --- command line ----------------------------------------------------------


def _git_tags() -> set[str]:
    out = subprocess.run(
        ["git", "-C", str(ROOT), "tag", "--list", "v*"],
        check=True, capture_output=True, text=True,
    ).stdout
    return set(out.split())


def cmd_status(_: argparse.Namespace) -> None:
    pubspec, changelog = PUBSPEC.read_text(), CHANGELOG.read_text()
    version, build = read_pubspec(pubspec)
    sections = unreleased_sections(changelog)
    print(f"version {version}+{build}")
    if not sections:
        print("nothing unreleased")
        return
    print("unreleased: " + ", ".join(f"{n} {c}" for n, c in sections.items()))
    bump = required_bump(version, sections)
    print(f"next release: {bump} -> {version.bumped(bump)}")


def cmd_check(args: argparse.Namespace) -> None:
    changelog = CHANGELOG.read_text()
    problems = check(PUBSPEC.read_text(), changelog)
    if args.tags and not problems:
        tags = _git_tags()
        problems += [
            f"no git tag v{r.version}"
            for r in releases(changelog)[1:]
            if f"v{r.version}" not in tags
        ]
    if problems:
        sys.exit("versioning check failed:\n  " + "\n  ".join(problems))
    print("versions agree")


def cmd_cut(args: argparse.Namespace) -> None:
    pubspec, changelog = PUBSPEC.read_text(), CHANGELOG.read_text()
    version, build = read_pubspec(pubspec)
    target = plan_cut(version, unreleased_sections(changelog), args.bump, args.name)
    date = datetime.date.fromisoformat(args.date) if args.date else datetime.date.today()
    release = Release(target, args.name, date)
    PUBSPEC.write_text(write_pubspec(pubspec, target, build + 1))
    CHANGELOG.write_text(cut_changelog(changelog, release))
    problems = check(PUBSPEC.read_text(), CHANGELOG.read_text())
    if problems:
        sys.exit("the cut left the files inconsistent:\n  " + "\n  ".join(problems))
    title = f'v{target} "{args.name}"' if args.name else f"v{target}"
    print(f"{version}+{build} -> {target}+{build + 1}")
    print("next: run the checks, then")
    print(f"  git commit -am 'chore(release): {title}'")
    print(f"  git tag -a v{target} -m '{title}'")


def cmd_build(_: argparse.Namespace) -> None:
    pubspec = PUBSPEC.read_text()
    version, build = read_pubspec(pubspec)
    PUBSPEC.write_text(write_pubspec(pubspec, version, build + 1))
    print(f"{version}+{build} -> {version}+{build + 1}")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    commands = parser.add_subparsers(dest="command", required=True)
    commands.add_parser("status", help="version and the bump it needs").set_defaults(
        run=cmd_status
    )
    check_parser = commands.add_parser("check", help="fail if the files disagree")
    check_parser.add_argument("--tags", action="store_true", help="also require git tags")
    check_parser.set_defaults(run=cmd_check)
    cut = commands.add_parser("cut", help="release the unreleased changes")
    cut.add_argument("bump", choices=BUMPS)
    cut.add_argument("--name")
    cut.add_argument("--date", help="YYYY-MM-DD, default today")
    cut.set_defaults(run=cmd_cut)
    commands.add_parser("build", help="next build number").set_defaults(run=cmd_build)
    args = parser.parse_args()
    try:
        args.run(args)
    except ReleaseError as error:
        sys.exit(str(error))


if __name__ == "__main__":
    main()
