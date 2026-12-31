#!/usr/bin/env python3
"""Work out the next release version from the pull requests merged since the last release.

Used by .github/workflows/release.yml. Each merged pull request picks its size with a label:

    release:major   breaking change, or a big step (1.4.2 -> 2.0.0)
    release:minor   new feature (1.4.2 -> 1.5.0)
    release:patch   fix or small change (1.4.2 -> 1.4.3). The default when there is no label.
    release:skip    no release for this change (docs, CI, chores)

When several pull requests were merged since the last release, the biggest one wins. If every
one of them says skip, there is no release. If there is no release yet, the first one is the
version in pubspec.yaml (0.1.0).

Usage:
    python3 tools/release_version.py [--sha SHA] [--bump major|minor|patch]

Prints key=value lines (release, version, previous_tag, bump) and, in GitHub Actions, appends
them to $GITHUB_OUTPUT. Needs `git` with tags fetched and, unless --bump is given, the `gh` CLI.
"""
import argparse
import json
import os
import re
import subprocess
import sys

REPO_TAG = re.compile(r"^v(\d+)\.(\d+)\.(\d+)$")
ORDER = {"patch": 1, "minor": 2, "major": 3}
SKIP = "release:skip"


def bump_of_labels(labels):
    """One pull request's size: 'major', 'minor', 'patch', or None for skip."""
    sizes = [label.split(":", 1)[1] for label in labels if label.startswith("release:")]
    chosen = [s for s in sizes if s in ORDER]
    if chosen:
        return max(chosen, key=ORDER.get)
    if SKIP in labels:
        return None
    return "patch"


def biggest(bumps):
    """The biggest of several pull requests' sizes; None if all skipped or there are none."""
    real = [b for b in bumps if b]
    return max(real, key=ORDER.get) if real else None


def parse_version(text):
    m = REPO_TAG.match(text if text.startswith("v") else f"v{text}")
    if not m:
        raise ValueError(f"not a version: {text!r}")
    return tuple(int(x) for x in m.groups())


def latest_version(tags):
    """The highest vMAJOR.MINOR.PATCH among [tags], or None."""
    found = [t for t in tags if REPO_TAG.match(t)]
    return max(found, key=parse_version) if found else None


def apply_bump(version, bump):
    major, minor, patch = version
    if bump == "major":
        return (major + 1, 0, 0)
    if bump == "minor":
        return (major, minor + 1, 0)
    return (major, minor, patch + 1)


def next_version(previous_tag, bump, pubspec_name):
    """The version to release. The first release is the one in pubspec.yaml."""
    if previous_tag is None:
        return parse_version(pubspec_name)
    return apply_bump(parse_version(previous_tag), bump)


def pubspec_version_name(path="pubspec.yaml"):
    with open(path, encoding="utf-8") as f:
        m = re.search(r"^version:\s*(\d+\.\d+\.\d+)", f.read(), re.M)
    if not m:
        raise SystemExit("pubspec.yaml has no version: MAJOR.MINOR.PATCH")
    return m.group(1)


def run(*cmd):
    return subprocess.run(cmd, check=True, capture_output=True, text=True).stdout


def merged_labels(sha):
    """Labels of the pull requests that brought commit [sha] into main."""
    out = run("gh", "api", f"repos/{{owner}}/{{repo}}/commits/{sha}/pulls")
    return [[l["name"] for l in pr["labels"]] for pr in json.loads(out)]


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--sha", default="HEAD")
    ap.add_argument("--bump", choices=list(ORDER), help="release by hand with this size")
    args = ap.parse_args()

    previous = latest_version(run("git", "tag", "--list", "v*").split())
    if args.bump:
        bump = args.bump
    else:
        rng = args.sha if previous is None else f"{previous}..{args.sha}"
        commits = run("git", "rev-list", "--first-parent", rng).split()
        bumps = []
        for c in commits:
            prs = merged_labels(c)
            # A commit with no pull request (a direct push) counts as a patch.
            bumps += [bump_of_labels(labels) for labels in prs] or ["patch"]
        bump = biggest(bumps)

    if bump is None:
        result = {"release": "false", "bump": "", "version": "", "previous_tag": previous or ""}
    else:
        v = next_version(previous, bump, pubspec_version_name())
        result = {
            "release": "true",
            "bump": bump,
            "version": ".".join(map(str, v)),
            "previous_tag": previous or "",
        }
    for k, v in result.items():
        print(f"{k}={v}")
    if os.environ.get("GITHUB_OUTPUT"):
        with open(os.environ["GITHUB_OUTPUT"], "a", encoding="utf-8") as f:
            f.writelines(f"{k}={v}\n" for k, v in result.items())


if __name__ == "__main__":
    sys.exit(main())
