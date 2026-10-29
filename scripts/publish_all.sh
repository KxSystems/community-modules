#!/usr/bin/env bash
set -euo pipefail

if [ -n "${CI_JOB_TOKEN:-}" ]; then
  AUTH_HEADER="JOB-TOKEN: ${CI_JOB_TOKEN}"
  PROJECT_ID="${CI_PROJECT_ID:?CI_PROJECT_ID should be set automatically by GitLab CI}"
else
  : "${GITLAB_TOKEN:?GITLAB_TOKEN is required (a personal/project access token)}"
  : "${GITLAB_PROJECT_ID:?GITLAB_PROJECT_ID is required (the numeric GitLab project ID for community-modules)}"
  AUTH_HEADER="PRIVATE-TOKEN: ${GITLAB_TOKEN}"
  PROJECT_ID="${GITLAB_PROJECT_ID}"
fi

command -v curl >/dev/null 2>&1 || { echo "error: 'curl' not found on PATH." >&2; exit 1; }

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CHANNEL="$ROOT/local-channel"
API_URL="https://gitlab.com/api/v4/projects/${PROJECT_ID}"
ALL_ZEROS="0000000000000000000000000000000000000000"

all_module_names() {
  for dir in "$ROOT"/modules/*/; do
    basename "$dir"
  done
}

# Prints the module names to build+publish when no module was named
# explicitly. Diffs against $CI_COMMIT_BEFORE_SHA (set by GitLab CI to the
# commit before the push that triggered this pipeline) so an unchanged
# module — e.g. q-dot when only di-timer was edited — is skipped entirely,
# never even built. Falls back to every module whenever that diff base
# isn't usable (no CI_COMMIT_BEFORE_SHA, the all-zeros SHA GitLab uses for
# a branch's first push, or a revision git can't resolve, e.g. outside a
# shallow clone's fetched depth) — always safe, since building everything
# is what happened before this existed. Also falls back to everything if
# anything outside modules/ changed (e.g. scripts/*), since shared
# build/publish logic changing can affect every module.
changed_module_names() {
  local base="${CI_COMMIT_BEFORE_SHA:-}"
  if [ -z "$base" ] || [ "$base" = "$ALL_ZEROS" ]; then
    all_module_names
    return
  fi

  local changed
  if ! changed=$(git -C "$ROOT" diff --name-only "$base" HEAD 2>/dev/null); then
    echo "warning: couldn't diff against CI_COMMIT_BEFORE_SHA ($base) — building everything" >&2
    all_module_names
    return
  fi

  [ -n "$changed" ] || return 0

  if echo "$changed" | grep -qv '^modules/'; then
    echo "a path outside modules/ changed — building everything" >&2
    all_module_names
    return
  fi

  echo "$changed" | sed -n 's|^modules/\([^/]*\)/.*|\1|p' | sort -u
}

publish_one() {
  local MODULE="$1"
  local MODULE_YML="$ROOT/modules/$MODULE/module.yml"
  [ -f "$MODULE_YML" ] || { echo "no module.yml for '$MODULE'"; exit 1; }

  local NAME
  NAME=$(python3 -c "import yaml;print(yaml.safe_load(open('$MODULE_YML'))['name'])")

  local ARTIFACT
  ARTIFACT=$(compgen -G "$CHANNEL/*/${NAME}-*.conda" | head -1 || true)
  [ -n "$ARTIFACT" ] \
    || { echo "no built artifact for '$MODULE' (expected ${NAME}-*.conda under $CHANNEL) — did the build fail?" >&2; exit 1; }

  local FILENAME VERSION PACKAGE_NAME REST
  FILENAME=$(basename "$ARTIFACT")
  # name-version-build.conda — version never contains '-' (same conda
  # constraint build_all.sh already sanitizes for), so stripping the known
  # name prefix then the trailing -build.conda suffix is exact; unlike a
  # digit-anchored regex, this doesn't assume the version starts with a digit.
  REST="${FILENAME#"$NAME"-}"
  VERSION="${REST%-*.conda}"
  [ -n "$VERSION" ] && [ "$VERSION" != "$REST" ] \
    || { echo "couldn't parse a version out of '$FILENAME'" >&2; exit 1; }
  PACKAGE_NAME="conda-${MODULE}"

  echo "=================================================================="
  echo "publishing $MODULE ($FILENAME, version $VERSION)"
  echo "=================================================================="

  local PACKAGE_ID
  PACKAGE_ID=$(curl --silent \
    --header "${AUTH_HEADER}" \
    "${API_URL}/packages?package_name=${PACKAGE_NAME}&package_version=${VERSION}" \
    | grep -o '"id":[0-9]*' \
    | head -1 \
    | cut -d: -f2 || true)

  if [ -n "$PACKAGE_ID" ]; then
    echo "== deleting existing ${PACKAGE_NAME} ${VERSION} (id ${PACKAGE_ID}) =="
    curl --fail --silent \
      --request DELETE \
      --header "${AUTH_HEADER}" \
      "${API_URL}/packages/${PACKAGE_ID}"
  fi

  echo "== uploading ${FILENAME} =="
  curl --dump-header /dev/stderr --fail --location --silent \
    --write-out "%{response_code} %{url_effective}\n" \
    --upload-file "${ARTIFACT}" \
    --header "${AUTH_HEADER}" \
    "${API_URL}/packages/generic/${PACKAGE_NAME}/${VERSION}/${FILENAME}"
}

if [ "$#" -ge 1 ]; then
  MODULES="$1"
else
  MODULES="$(changed_module_names)"
  for dir in "$ROOT"/modules/*/; do
    m="$(basename "$dir")"
    if ! grep -qx "$m" <<< "$MODULES"; then
      echo "skipping $m — unchanged"
    fi
  done
  if [ -z "$MODULES" ]; then
    echo "no modules changed — nothing to build or publish"
    exit 0
  fi
fi

echo "== building =="
for m in $MODULES; do
  bash "$ROOT/scripts/build_all.sh" "$m"
done

for m in $MODULES; do
  publish_one "$m"
done
