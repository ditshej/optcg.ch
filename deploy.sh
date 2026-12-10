#!/bin/sh
set -eu

# Runs on the Mac. Deploys the newest release tag (v*), or the tag given as
# argument: ./deploy.sh v1.2.0. Builds the production vendor/ from that tag,
# uploads it, then triggers _deploy.sh over SSH, which checks the tag out.
# Composer runs here because the server's SSH shell has no PHP 8.5.

cd "$(dirname "$0")"

if [ ! -f .env.deploy ]; then
    echo "Error: .env.deploy not found. Copy .env.deploy.example and fill in the server values." >&2
    exit 1
fi

set -a
# shellcheck source=/dev/null
# (.env.deploy is untracked and machine-local; only .env.deploy.example ships in the repo)
. ./.env.deploy
set +a

git fetch --quiet --tags origin

TAG="${1:-$(git tag --list 'v*' --sort=-v:refname | head -n 1)}"
if [ -z "$TAG" ]; then
    echo "Deploy aborted: no release tag (v*) found. Make a release first, e.g. v0.1.0." >&2
    exit 1
fi
case "$TAG" in
    v*) ;;
    *)
        echo "Deploy aborted: '$TAG' is not a release tag (v*)." >&2
        exit 1
        ;;
esac
if ! git ls-remote --exit-code --tags origin "refs/tags/$TAG" >/dev/null; then
    echo "Deploy aborted: tag '$TAG' not found on origin." >&2
    exit 1
fi

# Build from the tag, not from the local working tree, so vendor/ matches the
# composer.lock the server is about to check out. The local vendor/ (with dev
# packages) stays untouched.
build_dir=$(mktemp -d)
trap 'rm -rf "$build_dir"' EXIT

echo "Building vendor/ from $TAG..."
git archive "refs/tags/$TAG" composer.json composer.lock src | tar -x -C "$build_dir"
composer install --working-dir="$build_dir" --no-dev --optimize-autoloader --no-interaction --quiet

echo "Uploading vendor/..."
rsync -az --delete -e "ssh -p $DEPLOY_PORT" \
    "$build_dir/vendor/" \
    "$DEPLOY_USER@$DEPLOY_HOST:$DEPLOY_PATH/vendor/"

echo "Deploying $TAG..."
ssh -p "$DEPLOY_PORT" "$DEPLOY_USER@$DEPLOY_HOST" -t \
    "cd '$DEPLOY_PATH' && sh ./_deploy.sh '$TAG'"
