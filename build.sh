#!/bin/sh
set -e
cd "$(dirname "$0")"
# the page template becomes a string function
python3 -I -c 'import json;print("func view_template() (s) { s = "+json.dumps(open("view.html",encoding="utf-8").read(), ensure_ascii=False)+" }")' > view_tpl.src
python3 -I -c 'import json;print("func guide_text() (s) { s = "+json.dumps(open("guide.md",encoding="utf-8").read(), ensure_ascii=False)+" }")' >> view_tpl.src
machin encode img.src maps.src view.src view_tpl.src proc.src update.src main.src > texgen.mfl
# ./build.sh --static makes the release binary (needs the static libssl, libcrypto and libz)
machin build texgen.mfl -o texgen $1 --cflags "-I$PWD -I$PWD/vendor"
