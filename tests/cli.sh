#!/bin/sh
# CLI checks; needs a built ./texgen, never calls gen, sends only to a local listener
cd "$(dirname "$0")/.."; P=$PWD/texgen; T=$(mktemp -d); trap 'kill $SRV 2>/dev/null; rm -rf "$T"' EXIT; fails=0
export TEXGEN_TELEMETRY=0 OPENROUTER_API_KEY=; unset DO_NOT_TRACK CI GITHUB_ACTIONS GITLAB_CI BUILDKITE
ok() { if eval "$2" >/dev/null 2>&1; then echo "pass $1"; else echo "FAIL $1"; fails=1; fi; }
code() { "$P" "$@" >/dev/null 2>&1; echo $?; }
ok version      '"$P" version | grep -q "\"tool\":\"texgen\""'
ok examples     '"$P" examples | grep -q brick'
ok examples_default 'mkdir -p $T/ex && (cd $T/ex && "$P" examples --all >/dev/null) && [ -s $T/ex/texgen-examples/brick.mat ] && [ "$(ls $T/ex)" = texgen-examples ]'
ok update_args  '[ $(code update --help) = 80 ]'
# telemetry: against a local listener only, in a throwaway home
cat > $T/srv.py <<'PY'
import http.server,sys
class H(http.server.BaseHTTPRequestHandler):
    def do_POST(s):
        b=s.rfile.read(int(s.headers['Content-Length'])); open(sys.argv[2],'ab').write(b+b'\n'); s.send_response(200); s.end_headers()
    def log_message(*a): pass
http.server.HTTPServer(('127.0.0.1',int(sys.argv[1])),H).serve_forever()
PY
PORT=$((20000 + $$ % 20000)); python3 $T/srv.py $PORT $T/got.log & SRV=$!; sleep 1
tel() { env -u TEXGEN_TELEMETRY HOME=$T/h TEXGEN_TELEMETRY_URL=http://127.0.0.1:$PORT/t "$@"; }
mkdir -p $T/h
ok tel_stdout_clean 'tel "$P" spent 2>$T/e1 | python3 -c "import sys,json; json.load(sys.stdin)" && grep -q "^\[telemetry\]" $T/e1 && [ $(wc -l < $T/e1) -le 4 ]'
sleep 1
ok tel_notice_once  '[ -z "$(tel "$P" spent 2>&1 >/dev/null)" ]'
tel "$P" score $T/none.png >/dev/null 2>&1; tel "$P" version >/dev/null; tel "$P" nope >/dev/null 2>&1; tel "$P" update --check >/dev/null 2>&1 </dev/null
tel "$P" guide >/dev/null; tel "$P" >/dev/null
tel DO_NOT_TRACK=1 "$P" spent >/dev/null 2>&1; tel CI=true "$P" spent >/dev/null 2>&1; tel TEXGEN_TELEMETRY=off "$P" spent >/dev/null 2>&1; tel GITHUB_ACTIONS=true "$P" spent >/dev/null 2>&1
tel "$P" telemetry --off >/dev/null; tel "$P" spent >/dev/null 2>&1; sleep 1
# install (spent), run (spent), error (score), run (guide); nothing for version, update, unknown, bare, the switches, --off
ok tel_events      '[ $(wc -l < $T/got.log) = 4 ] && sed -n 1p $T/got.log | grep -q "\"event\":\"install\"" && sed -n 2p $T/got.log | grep -q "\"event\":\"run\".*\"exit_class\":0" && sed -n 3p $T/got.log | grep -q "\"event\":\"error\".*\"verb\":\"score\".*\"exit_class\":100"'
ok tel_allowlist   'python3 -c "import json,sys; k={\"tool\",\"version\",\"event\",\"verb\",\"os\",\"arch\",\"exit_class\",\"ts\"}; [sys.exit(1) for l in open(\"$T/got.log\") if set(json.loads(l)) != k]"'
ok tel_noargs      '! grep -q "none.png" $T/got.log'
[ -f docs/event.schema.json ] || SCHEMA=${TEXGEN_EVENT_SCHEMA:-$HOME/ai/cli-telemetry-spec/event.schema.json}
[ -f "$SCHEMA" ] && ok tel_schema 'python3 -c "import json,jsonschema; s=json.load(open(\"$SCHEMA\")); [jsonschema.validate(json.loads(l), s, format_checker=jsonschema.FormatChecker()) for l in open(\"$T/got.log\")]"'
ok tel_command     'tel "$P" telemetry | grep -q "\"enabled\":false" && tel "$P" telemetry --on | grep -q "\"enabled\":true" && tel "$P" telemetry | grep -q "\"install_id\":null.*\"next_payload\":{\"tool\":\"texgen\""'
ok tel_reason      'tel DO_NOT_TRACK=1 "$P" telemetry | grep -q DO_NOT_TRACK && tel CI=1 "$P" telemetry | grep -q "CI detected"'
ok tel_unreachable '[ "$(TEXGEN_TELEMETRY_URL=http://127.0.0.1:1/t HOME=$T/h2 env -u TEXGEN_TELEMETRY "$P" spent 2>&1 >/dev/null | grep -vc telemetry)" = 0 ] && [ "$(TEXGEN_LEDGER=$T/l TEXGEN_TELEMETRY_URL=http://127.0.0.1:1/t HOME=$T/h2 env -u TEXGEN_TELEMETRY "$P" spent 2>/dev/null)" = "$(TEXGEN_LEDGER=$T/l "$P" spent)" ]'
kill $SRV
exit $fails
