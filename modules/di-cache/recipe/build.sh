#!/bin/bash
set -e
set -x

# $PREFIX/lib/q/mod is where kdbx's own modules install to.
# Copy every .q file, not just init.q: init.q loads its siblings (\l ::cache.q).
mkdir -p $PREFIX/lib/q/mod/di/cache
cp di/cache/*.q $PREFIX/lib/q/mod/di/cache/
