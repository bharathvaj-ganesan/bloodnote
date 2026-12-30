#!/usr/bin/env bash
# Tests docs/install.sh against made-up releases on a port of this Mac.
#
# usage: tools/test-install.sh
#
# The installer runs with a home folder of its own, can't write to /Applications, and gets a stand-in
# for `open`, so your own Bloodnote and its notes are left alone. Nothing comes from the internet.
set -euo pipefail
cd "$(dirname "$0")/.."

installer=$PWD/docs/install.sh
work=$(cd "$(mktemp -d)" && pwd -P)
server=
running=
finish() {
  [ -z "$server" ] || { kill "$server"; wait "$server"; } 2> /dev/null || true
  [ -z "$running" ] || kill "$running" 2> /dev/null || true
  chmod -R u+w "$work"
  rm -rf "$work"
}
trap finish EXIT

# make_app FOLDER VERSION [ID]: a signed Bloodnote.app that only waits.
make_app() {
  mkdir -p "$1/Bloodnote.app/Contents/MacOS"
  cp "$work/wait" "$1/Bloodnote.app/Contents/MacOS/bloodnote"
  plutil -create xml1 "$1/Bloodnote.app/Contents/Info.plist"
  local pair
  for pair in CFBundleExecutable=bloodnote CFBundlePackageType=APPL "CFBundleShortVersionString=$2" \
    "CFBundleIdentifier=${3:-com.bharathvajganesan.bloodnote}"; do
    plutil -insert "${pair%%=*}" -string "${pair#*=}" "$1/Bloodnote.app/Contents/Info.plist"
  done
  codesign --force --sign - "$1/Bloodnote.app" 2> /dev/null
}

# release VERSION: puts the app in $work/app on the server.
release() {
  local to=$work/web/bharathvaj-ganesan/bloodnote/releases/download/v$1
  mkdir -p "$to"
  ditto -c -k --norsrc --noextattr --noqtn --keepParent "$work/app/Bloodnote.app" "$to/bloodnote-mac-arm64.zip"
  (cd "$to" && shasum -a 256 bloodnote-mac-arm64.zip > bloodnote-mac-arm64.zip.sha256)
  rm -rf "$work/app"
}

# stub NAME LINE: a stand-in for a program, until the next case.
stub() { printf '#!/bin/sh\n%s\n' "$2" > "$work/stubs/$1"; chmod +x "$work/stubs/$1"; }

# begin NAME: a case with an empty home folder and an empty folder for the app.
begin() {
  name=$1
  rm -rf "${work:?}/stubs" "${work:?}/home" "${work:?}/goal"
  mkdir -p "$work/stubs" "$work/home/Library/Application Support/Bloodnote" "$work/goal"
  echo "my notes" > "$work/home/Library/Application Support/Bloodnote/notes"
  echo 0.2.0 > "$work/web/latest"
  goal="$work/goal/My Apps"
  mkdir "$goal"
  settings=("BLOODNOTE_FOLDER=$goal" "BLOODNOTE_TEST_SITE=$site")
  stub open "echo \"\$@\" >> '$work/opened'"
  stub ps :
  : > "$work/opened"
}

# macOS runs ps with more rights than its caller, which a sandbox refuses unless told otherwise.
fence='(version 1) (allow default) (deny file-write* (subpath "/Applications"))
  (allow process-exec (with no-sandbox) (literal "/bin/ps"))'

# install [VERSION]: runs the installer as `curl | sh` does. Sets status and said.
install() {
  status=0
  said=$(sandbox-exec -p "$fence" \
    env -i PATH="$work/stubs:/usr/bin:/bin:/usr/sbin:/sbin" HOME="$work/home" TMPDIR="$work" NO_PROXY=127.0.0.1 \
    "${settings[@]}" "${shell[@]}" -s "$@" < "$installer" 2>&1) || status=$?
}

bad() { printf 'not ok: %s: %s\n--- status %s, it said:\n%s\n' "$name" "$1" "$status" "$said" >&2; exit 1; }
fails() { [ "$status" != 0 ] || bad "it should have failed"; says "$1"; }
works() { [ "$status" = 0 ] || bad "it failed"; says "$1"; }
says() { case $said in *"$1"*) ;; *) bad "it should say: $1" ;; esac; }
opened() { [ "$(cat "$work/opened")" = "$1" ] || bad "opened '$(cat "$work/opened")' instead of '$1'"; }

# ends VERSION [FOLDER]: what is there afterwards. An empty version means nothing at all.
ends() {
  local in=${2:-$goal}
  if [ -z "$1" ]; then
    [ -z "$(ls -A "$in" 2> /dev/null)" ] || bad "something is left: $(ls -A "$in")"
  else
    [ "$(ls -A "$in")" = Bloodnote.app ] || bad "wrong files in the folder: $(ls -A "$in")"
    [ "$(plutil -extract CFBundleShortVersionString raw "$in/Bloodnote.app/Contents/Info.plist")" = "$1" ] || bad "not version $1"
    codesign --verify --strict "$in/Bloodnote.app" || bad "the signature is broken"
  fi
  [ "$(cat "$work/home/Library/Application Support/Bloodnote/notes")" = "my notes" ] || bad "the notes changed"
  count=$((count + 1))
  echo "ok: ${shell[*]##*/}: $name"
}

mkdir "$work/web"
printf '#include <unistd.h>\nint main(void) { sleep(600); }\n' > "$work/wait.c"
xcrun clang -arch arm64 -o "$work/wait" "$work/wait.c"
for version in 0.1.0 0.2.0; do make_app "$work/app" "$version"; release "$version"; done
make_app "$work/app" 0.3.0; release 0.3.0
echo "$(printf '%064d' 0)  bloodnote-mac-arm64.zip" > "$work/web/bharathvaj-ganesan/bloodnote/releases/download/v0.3.0/bloodnote-mac-arm64.zip.sha256"
make_app "$work/app" 0.4.0; release 0.4.0
make_app "$work/app" 0.5.0; echo more >> "$work/app/Bloodnote.app/Contents/Info.plist"; release 0.5.0
make_app "$work/app" 0.6.0 com.example.other; release 0.6.0
make_app "$work/app" 0.1.0; release 0.7.0

# Answers like GitHub: releases/latest leads to the tag's page. Version 0.4.0 breaks off halfway.
cat > "$work/server.py" <<'P'
import http.server, os, sys
root = sys.argv[1]
class Handler(http.server.BaseHTTPRequestHandler):
    def do_HEAD(self): self.answer(False)
    def do_GET(self): self.answer(True)
    def log_message(self, *a): pass
    def answer(self, body):
        if self.path.endswith("/releases/latest"):
            self.send_response(302)
            tag = open(root + "/latest").read().strip()
            self.send_header("Location", self.path.replace("latest", "tag/v" + tag))
            return self.end_headers()
        try: data = open(root + self.path, "rb").read()
        except OSError: return self.send_error(404)
        self.send_response(200)
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        if body: self.wfile.write(data[:len(data) // 2] if "v0.4.0" in self.path and self.path.endswith(".zip") else data)
server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Handler)
print(server.server_port, file=open(root + "/port.new", "w"), flush=True)
os.rename(root + "/port.new", root + "/port")
server.serve_forever()
P
python3 "$work/server.py" "$work/web" & server=$!
for _ in $(seq 100); do [ -e "$work/web/port" ] && break; sleep 0.1; done
site=http://127.0.0.1:$(cat "$work/web/port")

count=0
cases() {
  begin "fresh install"
  install; works "Bloodnote 0.2.0 is in $goal."; says "Option+A"; says "run the same line again"; says "delete the app"; opened "$goal/Bloodnote.app"; ends 0.2.0

  begin "without opening it"
  settings+=(BLOODNOTE_OPEN=0); install; works "0.2.0 is in"; opened ""; ends 0.2.0

  begin "a version of your choice"
  install 0.1.0; works "0.1.0 is in"; ends 0.1.0

  begin "home folder when /Applications is closed"
  settings=("BLOODNOTE_TEST_SITE=$site"); install; works "$work/home/Applications"; ends 0.2.0 "$work/home/Applications"

  begin "update"
  make_app "$goal" 0.1.0; install; works "0.2.0 is in"; opened "$goal/Bloodnote.app"; ends 0.2.0

  begin "same version"
  make_app "$goal" 0.2.0; install; works "already in"; opened ""; ends 0.2.0

  begin "same version, but damaged"
  make_app "$goal" 0.2.0; echo more >> "$goal/Bloodnote.app/Contents/Info.plist"; install; works "0.2.0 is in"; ends 0.2.0

  begin "newer than the latest release"
  make_app "$goal" 0.10.0; install; works "newer than the latest"; ends 0.10.0

  begin "an older version when asked for"
  make_app "$goal" 0.10.0; install 0.1.0; works "0.1.0 is in"; ends 0.1.0

  begin "wrong checksum"
  make_app "$goal" 0.1.0; install 0.3.0; fails "doesn't match its checksum"; ends 0.1.0

  begin "download cut off"
  make_app "$goal" 0.1.0; install 0.4.0; fails "did not finish"; ends 0.1.0

  begin "broken signature"
  install 0.5.0; fails "is damaged"; ends ""

  begin "another app in the release"
  install 0.6.0; fails "is not Bloodnote 0.6.0"; ends ""

  begin "another version in the release"
  install 0.7.0; fails "is not Bloodnote 0.7.0"; ends ""

  begin "no such version"
  install 9.9.9; fails "could not be downloaded"; ends ""

  begin "not a version"
  install ../0.1.0; fails "is not a version"; ends ""

  begin "nobody answers"
  settings[1]=BLOODNOTE_TEST_SITE=http://127.0.0.1:1; install; fails "could not be reached"; ends ""

  begin "folder that can't be written"
  chmod a-w "$goal"; install; fails "You can't write to"; ends ""

  begin "folder that can't be made"
  settings[0]=BLOODNOTE_FOLDER=$goal/in/it; chmod a-w "$goal"; install; fails "could not be made"; ends ""

  begin "different app in the way"
  make_app "$goal" 1.0.0 com.example.other; install; fails "left alone"; ends 1.0.0

  begin "link in the way"
  make_app "$work/goal/real" 0.1.0; ln -s "$work/goal/real/Bloodnote.app" "$goal/Bloodnote.app"
  install; fails "left alone"; [ -L "$goal/Bloodnote.app" ] || bad "the link is gone"; ends 0.1.0

  begin "earlier app comes back when the new one won't go in"
  make_app "$goal" 0.1.0
  # shellcheck disable=SC2016 # for the stand-in
  stub mv 'case "$1" in */new/Bloodnote.app) exit 1 ;; esac; exec /bin/mv "$@"'
  install; fails "could not be put into"; ends 0.1.0

  begin "earlier app comes back after Control-C"
  make_app "$goal" 0.1.0
  # shellcheck disable=SC2016 # for the stand-in
  stub mv 'case "$1" in */new/Bloodnote.app) kill -INT "$PPID"; exit 1 ;; esac; exec /bin/mv "$@"'
  install; [ "$status" != 0 ] || bad "it should have stopped"; ends 0.1.0

  begin "open app"
  rm "$work/stubs/ps"
  make_app "$goal" 0.1.0; "$goal/Bloodnote.app/Contents/MacOS/bloodnote" & running=$!
  sleep 0.5; install; works "Bloodnote is open."; opened ""
  kill -0 "$running" 2> /dev/null || bad "it ended the app"
  kill "$running"; wait "$running" 2> /dev/null || true; running=
  ends 0.2.0

  begin "Linux"
  stub uname "echo Linux"; install; fails "only on Macs"; ends ""

  begin "Intel Mac"
  stub sysctl "exit 1"; install; fails "Apple silicon"; ends ""

  begin "macOS 14"
  stub sw_vers "echo 14.7.1"; install; fails "macOS 15 or later"; ends ""

  begin "sudo"
  stub id "echo 0"; install; fails "without sudo"; ends ""

  for other in https://example.com http://127.0.0.1 http://127.0.0.1:80@example.com http://127.0.0.1.example.com:80; do
    begin "test address $other"
    settings[1]=BLOODNOTE_TEST_SITE=$other; install; fails "has to be http://127.0.0.1:PORT"; ends ""
  done
}

shell=(/bin/sh); cases
shell=(/bin/dash); cases
if arch -x86_64 /usr/bin/true 2> /dev/null; then
  shell=(arch -x86_64 /bin/sh)
  begin "under Rosetta"
  install; works "0.2.0 is in"; ends 0.2.0
fi

# A script that arrives in part does nothing, wherever it breaks off.
shell=(/bin/sh)
begin "script cut off"
whole=$installer
installer=$work/part.sh
size=$(($(wc -c < "$whole")))
for at in $(seq 1 211 "$size") $(seq $((size - 20)) $((size - 2))); do
  head -c "$at" "$whole" > "$installer"
  install
  [ -z "$(ls -A "$goal")" ] || bad "it ran after $at bytes"
done
ends ""

echo "$count cases passed"
