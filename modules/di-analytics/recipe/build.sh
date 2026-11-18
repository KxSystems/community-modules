#!/bin/bash
set -e
set -x

# $PREFIX/lib/q/mod is where kdbx's own modules install to.
mkdir -p $PREFIX/lib/q/mod/di/analytics
# Copy every .q file, not just init.q: init.q loads its siblings (\l ::analytics.q).
cp di/analytics/*.q $PREFIX/lib/q/mod/di/analytics/
