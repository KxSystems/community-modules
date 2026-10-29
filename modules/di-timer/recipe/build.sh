#!/bin/bash
set -e
set -x

# $PREFIX/lib/q/mod is where kdbx's own modules install to.
mkdir -p $PREFIX/lib/q/mod/di/timer
cp di/timer/init.q $PREFIX/lib/q/mod/di/timer/
