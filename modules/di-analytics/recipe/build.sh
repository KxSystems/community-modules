#!/bin/bash
set -e
set -x

# $PREFIX/lib/q/mod is where kdbx's own modules install to.
mkdir -p $PREFIX/lib/q/mod/di/analytics
cp di/analytics/init.q $PREFIX/lib/q/mod/di/analytics/
