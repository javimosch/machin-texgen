#!/bin/sh
set -e
cd "$(dirname "$0")"
machin encode img.src maps.src main.src > texgen.mfl
machin build texgen.mfl -o texgen --cflags "-I$PWD -I$PWD/vendor"
