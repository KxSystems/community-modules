#!/usr/bin/env python3
"""Validate a module.yml against the community-modules schema."""
import os
import sys
import glob
import yaml

REQUIRED = {
    "name": str,
    "description": str,
    "homepage": str,
    "source": dict,
    "license": str,
    "maintainers": list,
    "build": dict,
    "compatibility": dict,
}
SOURCE_REQUIRED = {"repo": str, "path": str, "version": str}
DISALLOWED_REFS = {"main", "master", "develop", "trunk", "HEAD"}
ALLOWED_PLATFORMS = {"linux", "linux-arm", "mac", "mac-arm", "windows"}
EXPECTED_RECIPE_VERSION = '${{ env.get("MODULE_VERSION") }}'


def errors_for(path):
    errs = []
    with open(path) as f:
        doc = yaml.safe_load(f)

    if not isinstance(doc, dict):
        return [f"{path}: file is not a YAML mapping"]

    for key, kind in REQUIRED.items():
        if key not in doc:
            errs.append(f"{path}: missing required key '{key}'")
        elif not isinstance(doc[key], kind):
            errs.append(f"{path}: '{key}' should be {kind.__name__}, got {type(doc[key]).__name__}")

    build = doc.get("build", {})
    recipe = build.get("recipe") if isinstance(build, dict) else None
    is_upstream = isinstance(recipe, str) and recipe.startswith("upstream:")

    source = doc.get("source", {})
    if isinstance(source, dict):
        for key, kind in SOURCE_REQUIRED.items():
            if key not in source:
                errs.append(f"{path}: missing required key 'source.{key}'")
            elif not isinstance(source[key], kind):
                errs.append(f"{path}: 'source.{key}' should be {kind.__name__}")

        # No module needs a separate source.ref anymore: build_all.sh checks
        # out source.version directly — via plain git for a local recipe, or
        # by downloading the matching release tarball for an upstream one —
        # so it must be a real tag/commit, never a branch.
        if "ref" in source:
            errs.append(
                f"{path}: source.ref is unused — build_all.sh checks out source.version "
                f"directly; remove source.ref"
            )
        version = source.get("version", "")
        if version in DISALLOWED_REFS:
            errs.append(
                f"{path}: source.version '{version}' looks like a branch, not a pinned "
                f"tag/commit — it's also the checkout ref build_all.sh uses"
            )

    for m in doc.get("maintainers", []):
        if not isinstance(m, dict) or "github" not in m:
            errs.append(f"{path}: each maintainers entry needs a 'github' field")

    if "platforms" in doc:
        platforms = doc["platforms"]
        if not isinstance(platforms, list):
            errs.append(f"{path}: 'platforms' should be list, got {type(platforms).__name__}")
        else:
            for p in platforms:
                if p not in ALLOWED_PLATFORMS:
                    errs.append(f"{path}: platforms entry '{p}' is not one of {sorted(ALLOWED_PLATFORMS)}")

    if isinstance(build, dict):
        if not recipe:
            errs.append(f"{path}: missing required key 'build.recipe'")
        elif is_upstream and len(recipe.split(":", 1)[1]) == 0:
            errs.append(f"{path}: 'build.recipe' upstream: prefix needs a path, e.g. upstream:recipe")
        elif not is_upstream and isinstance(source, dict):
            # `recipe` names a DIRECTORY (default "recipe"), containing
            # recipe.yaml and its own build.sh — rattler-build's own
            # convention, which is exactly why
            # a single generic build.sh per module works even though build
            # steps differ wildly between modules (a plain `cp` vs a Zig
            # cross-compile vs a `make`+librdkafka C build).
            #
            # build_all.sh clones source.version into place itself and copies
            # this recipe dir alongside it, so a local recipe.yaml must use a
            # bare `path:` source (never `git:`/`rev:` — rattler-build must
            # never fetch the source itself here) and must not hardcode its
            # own version — module.yml is the single source of truth.
            recipe_dir = os.path.join(os.path.dirname(path), recipe)
            recipe_yaml = os.path.join(recipe_dir, "recipe.yaml")
            if os.path.isdir(recipe_dir) and not os.path.isfile(recipe_yaml):
                errs.append(f"{path}: '{recipe}/' has no recipe.yaml")
            elif os.path.isfile(recipe_yaml):
                with open(recipe_yaml) as rf:
                    recipe_doc = yaml.safe_load(rf) or {}
                rsrc = recipe_doc.get("source", {})
                if isinstance(rsrc, dict) and ("git" in rsrc or "rev" in rsrc):
                    errs.append(
                        f"{path}: {recipe}/recipe.yaml's source must not use 'git:'/'rev:' — "
                        f"use a bare 'path:' instead; build_all.sh checks out source.version "
                        f"itself and copies this recipe dir alongside it"
                    )
                elif not isinstance(rsrc, dict) or "path" not in rsrc:
                    errs.append(f"{path}: {recipe}/recipe.yaml's source: needs a 'path:' key")
                recipe_context = recipe_doc.get("context", {})
                recipe_version = recipe_context.get("version") if isinstance(recipe_context, dict) else None
                if recipe_version != EXPECTED_RECIPE_VERSION:
                    errs.append(
                        f"{path}: {recipe}/recipe.yaml's context.version must be "
                        f"{EXPECTED_RECIPE_VERSION!r} (reads module.yml's source.version at "
                        f"render time) — got {recipe_version!r}, a hardcoded literal "
                        f"duplicates module.yml and can drift"
                    )

    compat = doc.get("compatibility", {})
    if isinstance(compat, dict) and "kdbx" not in compat:
        errs.append(f"{path}: missing required key 'compatibility.kdbx'")

    return errs


def main():
    paths = sys.argv[1:] or sorted(glob.glob("modules/*/module.yml"))
    if not paths:
        print("No module.yml files found (pass paths, or run from community-proposal/)")
        return 1

    total_errs = []
    for path in paths:
        errs = errors_for(path)
        if errs:
            total_errs.extend(errs)
        else:
            print(f"OK    {path}")

    for e in total_errs:
        print(f"FAIL  {e}")

    return 1 if total_errs else 0


if __name__ == "__main__":
    sys.exit(main())
