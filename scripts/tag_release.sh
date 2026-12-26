#!/usr/bin/env bash
# Tags a release and shows everything that happens until it's published: step 4 of the
# release routine (docs/DEVELOPMENT.md). Only after "Prepare the vX pre-release" is
# pushed, and only with the owner's OK: the tag publishes the release to everyone.
#
#   scripts/tag_release.sh 2.2.1-beta            check, wait for CI, tag, watch, check again
#   scripts/tag_release.sh 2.2.1-beta --dry-run  up to the tag, without it
#   scripts/tag_release.sh 2.2.1-beta --watch    follow a tag that is already pushed
#   scripts/tag_release.sh 2.2.1-beta --replay   play a past release again, quickly
#
# Exits 0 only if the release is published and its files are right.
exec python3 "$(dirname "$0")/tag_release.py" "$@"
