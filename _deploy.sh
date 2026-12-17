#!/bin/sh
set -eu

# Runs on the server, inside the checkout. Checks out the release tag that
# deploy.sh passes in. No PHP runs here: the SSH shell has no PHP 8.5, so
# deploy.sh builds vendor/ on the Mac and uploads it.

TAG="${1:?usage: _deploy.sh <tag>}"

case "$TAG" in
    v*) ;;
    *)
        echo "Deploy aborted: '$TAG' is not a release tag (v*)." >&2
        exit 1
        ;;
esac

git fetch --quiet --tags origin

# diff-index compares stat data; refresh first so a touched but unchanged
# file (the hosting panel fixing permissions) does not count as a change.
git update-index -q --refresh || true
if ! git -c core.fileMode=false diff-index --quiet HEAD --; then
    echo "Deploy aborted: uncommitted changes in the server working tree." >&2
    echo "Inspect on the server with: git status" >&2
    exit 1
fi

git checkout --quiet --detach "refs/tags/$TAG"

echo "Deployed: $TAG ($(git rev-parse --short HEAD))"
