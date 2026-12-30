#!/bin/sh
# Builds the demo as an app bundle in a temporary folder and runs it there.
#   mac/demo/run.sh           everything except what macOS tells the person about
#   mac/demo/run.sh --login   also turns opening at login on and off again
# The folder above mac/ needs a workspace.blood whose members include "mac" and "mac/demo".
set -eu
cd "$(dirname "$0")/../.."
PATH="$HOME/.blood/bin:$PATH"
out=$(mktemp -d "${TMPDIR:-/tmp}/bloodnote-demo.XXXXXX")
app="$out/BloodnoteDemo.app"
lsregister=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister
cleanup() {
    "$lsregister" -u "$app" 2>/dev/null || :
    [ -n "${KEEP:-}" ] && echo "kept $out" || rm -rf "$out"
}
trap cleanup EXIT

"${CC:-clang}" -std=c23 -fobjc-arc -Wall -Wextra mac/shim/notes_request_test.m -o "$out/notes_request_test" \
    -framework AppKit -framework CoreServices -framework CoreText -framework ImageIO \
    -framework Quartz -framework ServiceManagement -framework UniformTypeIdentifiers -framework Vision
"$out/notes_request_test"

mkdir -p "$app/Contents/MacOS" "$out/files"
cp mac/demo/Info.plist "$app/Contents/Info.plist"
blood build bloodnote_mac_demo.main -o "$app/Contents/MacOS/demo"
codesign --force --sign - "$app"
status=0
"$app/Contents/MacOS/demo" "$out/files" "$@" || status=$?

echo "---- URLs, sent by macOS: the first one starts the app"
: > "$out/urls"
url=bloodnote://x-callback-url
open -g -n --stdout "$out/urls" -a "$app" "$url/createNote?content=started%20by%20this%20URL" --args --listen
sleep 2
for rest in 'overwriteCurrent?content=x' 'search?searchTerm=a&x-success=https%3A%2F%2Fevil.example' 'deleteEverything'; do
    open -g -a "$app" "$url/$rest"
done
# A long note, to see that macOS passes it whole.
long=$(head -c 100000 /dev/zero | tr '\0' a)
open -g -a "$app" "$url/appendToCurrent?content=$long"
sleep 9
cut -c1-150 "$out/urls"
long_got=$(grep -o 'a*' "$out/urls" | awk '{ if (length > n) n = length } END { print n }')
echo "longest text received: $long_got of 100000 characters"
[ "$(grep -c '^url' "$out/urls")" = 5 ] && [ "$long_got" = 100000 ] || { echo "FAIL URLs"; status=1; }
exit $status
