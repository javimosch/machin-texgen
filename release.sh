#!/bin/sh
# ./release.sh vX.Y.Z NOTES.md : static binary, GitHub release, then docs/version.json (what `texgen update` reads).
# Set the same number in version() in main.src first, and commit; the tag is the current commit.
set -e
cd "$(dirname "$0")"
v=$1; notes=$2
[ -n "$v" ] && [ -f "$notes" ] || { echo "usage: ./release.sh vX.Y.Z NOTES.md"; exit 80; }
[ -z "$(git status --porcelain --untracked-files=no)" ] || { echo "commit first"; exit 1; }
./build.sh --static >/dev/null 2>&1
strip texgen
[ "$(./texgen version)" = "{\"tool\":\"texgen\",\"version\":\"${v#v}\"}" ] || { echo "version() in main.src is not ${v#v}"; exit 1; }
file texgen | grep -q 'statically linked'
d=$(mktemp -d)
a=texgen-$v-x86_64-linux
cp texgen "$d/$a"
(cd "$d" && sha256sum "$a" > "$a.sha256")
git push -q
gh release create "$v" --target "$(git rev-parse HEAD)" --title "$v" --notes-file "$notes" "$d/$a" "$d/$a.sha256"
sha=$(cut -d' ' -f1 "$d/$a.sha256")
printf '{"ok":true,"version":"%.12s","download":"https://github.com/javimosch/machin-texgen/releases/download/%s/%s","sha256":"%s"}\n' "$sha" "$v" "$a" "$sha" > docs/version.json
git add docs/version.json
git commit -qm "version.json: $v"
git push -q
echo "released $v"
