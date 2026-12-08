#!/usr/bin/env bash
# Tags a release and shows its Release run's progress until it ends: step 4 of the
# release routine (docs/DEVELOPMENT.md). Only after "Prepare the vX pre-release" is
# pushed, and only with the owner's OK: the tag publishes the release to everyone.
#
#   scripts/tag_release.sh 2.2.1-beta            check, tag, push, watch
#   scripts/tag_release.sh 2.2.1-beta --dry-run  only the checks
#
# Exits 0 only if the Release run succeeded.
set -euo pipefail

version=${1:?usage: scripts/tag_release.sh X.Y.Z-beta [--dry-run]}
version=${version#v}
tag="v$version"
dry_run=${2:-}
cd "$(dirname "$0")/.."

fail() {
  echo "!! $*" >&2
  exit 1
}

[[ "$(git branch --show-current)" == "main" ]] || fail "not on main"
git diff --quiet HEAD -- || fail "uncommitted changes"
git fetch -q origin main --tags
[[ "$(git rev-parse HEAD)" == "$(git rev-parse origin/main)" ]] ||
  fail "main isn't the same as GitHub's: push it (or pull) first"
if git rev-parse -q --verify "refs/tags/$tag" >/dev/null; then
  fail "$tag exists already"
fi
pubspec=$(sed -n 's/^version: //p' app/pubspec.yaml)
[[ "${pubspec%%+*}" == "${version%%-*}" ]] ||
  fail "app/pubspec.yaml says $pubspec, not ${version%%-*}+<build>"
grep -q "^## $version — " CHANGELOG.md ||
  fail "CHANGELOG.md has no \"## $version — <date>\" heading"
echo "ok $tag on $(git log -1 --format='%h %s'), build ${pubspec#*+}"

if [[ "$dry_run" == "--dry-run" ]]; then exit 0; fi
git tag -a "$tag" -m "LecCheck $version"
git push -q origin "$tag"
echo "pushed $tag"
exec python3 scripts/watch_run.py --tag "$tag"
