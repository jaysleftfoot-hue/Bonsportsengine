#!/bin/sh
# Links the shared engine into this prototype as res://bse. Nothing is copied. Run it once after a checkout.
cd "$(dirname "$0")" || exit 1
[ -e bse/bse.gd ] && { echo "bse is linked"; exit 0; }
cmd //c mklink //J "$(cygpath -w "$PWD/bse")" "$(cygpath -w "$PWD/../../engine/bse")" >/dev/null && echo "bse linked"
