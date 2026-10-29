#!/usr/bin/env bash
# Builds every module under modules/*/ into local-channel/ (or just the one
# named as $1). Each module owns its own build logic via recipe/build.sh —
# rattler-build's own convention, a plain script sitting beside recipe.yaml. This script
# only resolves where that recipe directory lives (local vs upstream) and
# hands rattler-build the recipe.yaml inside it; it never assumes a single
# build shape works for every module, since it doesn't run any build steps
# itself.
#
# Usage: scripts/build_all.sh [module-name]
set -euo pipefail

for tool in rattler-build rattler-index; do
  command -v "$tool" >/dev/null 2>&1 || {
    echo "error: '$tool' not found on PATH." >&2
    echo "It lives in the 'build' micromamba env — activate it first:" >&2
    echo "  micromamba activate build" >&2
    echo "or:" >&2
    echo "  export PATH=\"\$HOME/micromamba/envs/build/bin:\$PATH\"" >&2
    exit 1
  }
done

# Prefer `python`: the conda env (where pyyaml lives) provides it on every
# platform, whereas on Windows `python3` resolves to the runner's system
# Python, which has no pyyaml.
PYTHON=python
command -v python >/dev/null 2>&1 || PYTHON=python3

# yget FILE KEY... — print a value from a YAML file (missing key => empty).
# The path goes in as an argument, not inside the -c string: Git Bash on
# Windows only translates /d/a/... to D:/a/... for real arguments, so a path
# embedded in the code would be unreadable to the native Windows Python.
yget() {
  "$PYTHON" -c '
import sys, yaml
d = yaml.safe_load(open(sys.argv[1]))
for k in sys.argv[2:]:
    d = d.get(k, "") if isinstance(d, dict) else ""
print(d)' "$@"
}

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CHANNEL="$ROOT/local-channel"
mkdir -p "$CHANNEL"

# Used by the local-recipe branch below — a tag name works fine here (plain
# git has no trouble with it), unlike rattler-build's own git-source fetcher
# (see module.yml's source.version comments).
clone_pinned() {
  local repo="$1" ref="$2" dest="$3"
  rm -rf "$dest"
  git clone --quiet --depth 1 --branch "$ref" "$repo" "$dest" \
    || { git clone --quiet "$repo" "$dest" && git -C "$dest" checkout --quiet "$ref"; }
}

# Used by the upstream branch below — downloads the published release's
# source tarball directly instead of git-cloning it.
download_release() {
  local repo="$1" version="$2" dest="$3"
  local repo_path="${repo#https://github.com/}"
  rm -rf "$dest"
  mkdir -p "$dest"
  curl -fsSL "https://github.com/$repo_path/archive/refs/tags/$version.tar.gz" \
    | tar xz -C "$dest" --strip-components=1
}

build_one() {
  local MODULE="$1"
  local MODULE_YML="$ROOT/modules/$MODULE/module.yml"
  [ -f "$MODULE_YML" ] || { echo "no module.yml for '$MODULE'"; exit 1; }

  echo "=================================================================="
  echo "building $MODULE"
  echo "=================================================================="

  "$PYTHON" "$ROOT/scripts/validate_schema.py" "$MODULE_YML"

  local RECIPE_FIELD
  RECIPE_FIELD=$(yget "$MODULE_YML" build recipe)

  local RECIPE_DIR
  if [[ "$RECIPE_FIELD" == upstream:* ]]; then
    local REPO VERSION WORK UPSTREAM_VERSION
    REPO=$(yget "$MODULE_YML" source repo)
    VERSION=$(yget "$MODULE_YML" source version)
    WORK="$ROOT/.build/$MODULE"
    echo "== downloading $REPO release $VERSION (upstream recipe) =="
    download_release "$REPO" "$VERSION" "$WORK"
    RECIPE_DIR="$WORK/${RECIPE_FIELD#upstream:}"

    [ -f "$RECIPE_DIR/recipe.yaml" ] \
      || { echo "no recipe.yaml in $RECIPE_DIR — write it first (see build.recipe in module.yml)"; exit 1; }

    # We don't own the upstream recipe, so we can't inject module.yml's version
    # into it like we do for a local recipe — instead just check the upstream
    # author kept their own context.version in step with what module.yml claims.
    UPSTREAM_VERSION=$(yget "$RECIPE_DIR/recipe.yaml" context version)
    [ "$UPSTREAM_VERSION" = "$VERSION" ] \
      || { echo "module.yml's source.version ('$VERSION') != $RECIPE_DIR/recipe.yaml's context.version ('$UPSTREAM_VERSION')"; exit 1; }
  else
    local REPO VERSION WORK
    REPO=$(yget "$MODULE_YML" source repo)
    VERSION=$(yget "$MODULE_YML" source version)
    WORK="$ROOT/.build/$MODULE"
    echo "== cloning $REPO @ $VERSION (local recipe) =="
    clone_pinned "$REPO" "$VERSION" "$WORK"
    cp -r "$ROOT/modules/$MODULE/$RECIPE_FIELD" "$WORK/$RECIPE_FIELD"
    # conda package versions can't contain '-' (it's the separator in the
    # name-version-build filename format) — checkout uses the raw tag/SHA,
    # but the package version itself needs it swapped for '_'.
    export MODULE_VERSION="${VERSION//-/_}"
    RECIPE_DIR="$WORK/$RECIPE_FIELD"
  fi

  [ -f "$RECIPE_DIR/recipe.yaml" ] \
    || { echo "no recipe.yaml in $RECIPE_DIR — write it first (see build.recipe in module.yml)"; exit 1; }

  echo "== building via $RECIPE_DIR/recipe.yaml =="
  # TARGET_PLATFORMS (optional env, space-separated; set by the CI job):
  # cross-build one package per listed conda platform from this host;
  # otherwise build natively.
  local TARGETS="${TARGET_PLATFORMS:-}"
  if [ -z "$TARGETS" ]; then
    rattler-build build --recipe "$RECIPE_DIR/recipe.yaml" --output-dir "$CHANNEL"
  else
    for TARGET in $TARGETS; do
      echo "== target platform: $TARGET =="
      rattler-build build --recipe "$RECIPE_DIR/recipe.yaml" --output-dir "$CHANNEL" \
        --target-platform "$TARGET"
    done
  fi
}

if [ "$#" -ge 1 ]; then
  build_one "$1"
else
  for dir in "$ROOT"/modules/*/; do
    build_one "$(basename "$dir")"
  done
fi

# -f/--force: rattler-build's filenames are deterministic (hash is from the
# variant config, not content), so a rebuild with unchanged version/variant
# overwrites the .conda file in place without renaming it. A non-forced
# reindex sees that filename as "already indexed" and skips it, leaving
# repodata.json's size/sha256 stale against the file that's actually there —
# which has already caused one real, silent failure.
rattler-index fs -f "$CHANNEL"
