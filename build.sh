#!/bin/sh
set -e
cd "$(dirname "$0")"
# the page template becomes a string function
python3 -I -c 'import json;print("func view_template() (s) { s = "+json.dumps(open("view.html",encoding="utf-8").read(), ensure_ascii=False)+" }")' > view_tpl.src
python3 -I -c 'import json;print("func guide_text() (s) { s = "+json.dumps(open("guide.md",encoding="utf-8").read(), ensure_ascii=False)+" }")' >> view_tpl.src
python3 -I - >> view_tpl.src <<'PY'
import json, pathlib
files = sorted(pathlib.Path("examples").glob("*.mat"))
print("func example_names() (n) { n = []string{" + ", ".join(json.dumps(f.stem) for f in files) + "} }")
body = " ".join('if name == %s { t = %s }' % (json.dumps(f.stem), json.dumps(f.read_text(encoding="utf-8"), ensure_ascii=False)) for f in files)
print('func example_text(name) (t) { t = "" ' + body + " }")
PY
machin encode img.src maps.src view.src relief.src view_tpl.src proc.src update.src examples.src telemetry.src cli.src main.src > texgen.mfl
# ./build.sh --static makes the release binary (needs the static libssl, libcrypto and libz)
machin build texgen.mfl -o texgen $1 --cflags "-I$PWD -I$PWD/vendor"
