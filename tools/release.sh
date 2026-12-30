#!/usr/bin/env bash
# Makes the release of the version in tools/VERSION:
#   build/bloodnote-mac-arm64.zip          the app
#   build/bloodnote-mac-arm64.zip.sha256   its checksum, for `shasum -c`
#   build/notes.md                         the release's text, from CHANGELOG.md
#   build/bloodnote.rb                     the Homebrew cask with version and checksum filled in
#
# usage: tools/release.sh [--publish]
#
# Without --publish nothing leaves this Mac, and it shows what it would do. With it, gh makes the
# tag and the GitHub release. The commit has to be on GitHub by then.
# To sign with a Developer ID, set the variables described in tools/bundle.sh.
set -euo pipefail
cd "$(dirname "$0")/.."

publish=
case "$#:${1:-}" in
  0:) ;;
  1:--publish) publish=1 ;;
  *) sed -n '2,/^set /{/^set /d;s/^# \{0,1\}//p;}' "$0"; [ "${1:-}" = --help ] && exit 0; exit 2 ;;
esac
. tools/toolchain.sh

repo=bharathvaj-ganesan/bloodnote
version=$(cat tools/VERSION)
tag=v$version
name=bloodnote-mac-arm64.zip
commit=$(git rev-parse HEAD)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

[ -z "$(git status --porcelain)" ] || { git status --short; die "commit or remove these first"; }

# The version's section of the changelog: "## 0.1.0 (2026-12-31)".
heading=$(grep -E "^## ${version//./\\.}( |\$)" CHANGELOG.md | head -n 1) || die "CHANGELOG.md has no section for $version"
dated=
[[ $heading =~ \([0-9]{4}-[0-9]{2}-[0-9]{2}\)$ ]] && dated=1
awk -v heading="$heading" '$0 == heading { on = 1; next } /^## / { on = 0 } on' CHANGELOG.md > "$work/changes.md"
grep -q '[^[:space:]]' "$work/changes.md" || die "the section for $version in CHANGELOG.md is empty"

# Things that only matter when the release is real, found out before the long build.
if [ "${GITHUB_REF_TYPE:-}" = tag ]; then
  [ "$GITHUB_REF_NAME" = "$tag" ] || die "the tag is $GITHUB_REF_NAME, but tools/VERSION says $version"
fi
if [ -n "$publish" ] || [ "${GITHUB_REF_TYPE:-}" = tag ]; then
  [ -n "$dated" ] || die "give the section for $version in CHANGELOG.md its date: ## $version ($(date +%F))"
fi
if [ -n "$publish" ]; then
  gh auth status > /dev/null || die "sign in with 'gh auth login' first"
  gh api "repos/$repo/commits/$commit" > /dev/null 2>&1 || die "commit $commit is not on GitHub yet, push it first"
  [ -z "$(git ls-remote "https://github.com/$repo" "refs/tags/$tag")" ] || die "$tag exists already"
fi

"$blood" check
# Without this, Blood refuses to run more than 500 tests at once.
BLOOD_TEST_ALL_REACHING=1 "$blood" test
tools/bundle.sh

app=build/Bloodnote.app
rm -f "build/$name" "build/$name.sha256"
# Extra attributes would be stored as files of their own, and some unpackers leave those inside the
# app, which breaks its signature.
ditto -c -k --norsrc --noextattr --noqtn --keepParent "$app" "build/$name"
(cd build && shasum -a 256 "$name" > "$name.sha256" && shasum -a 256 -c "$name.sha256")
sha=$(cut -d ' ' -f 1 "build/$name.sha256")

# What people get has to be the app that was signed, whichever way they unpack it.
ditto -x -k "build/$name" "$work/ditto"
unzip -q "build/$name" -d "$work/unzip"
for copy in "$work/ditto" "$work/unzip"; do
  [ "$(ls -A "$copy")" = Bloodnote.app ] || die "the zip holds more than the app: $(ls -A "$copy")"
  codesign --verify --strict "$copy/Bloodnote.app"
  diff -r "$app" "$copy/Bloodnote.app"
done

# shellcheck disable=SC2016 # the backticks are Markdown
{
  cat "$work/changes.md"
  printf '\n### Install\n\nFor Macs with Apple silicon, macOS 15 or later. Paste this into Terminal, now or to update later:\n'
  printf '\n```sh\ncurl -fsSL https://bharathvaj-ganesan.github.io/bloodnote/install.sh | sh\n```\n'
  printf '\n[Read the script](https://github.com/%s/blob/main/docs/install.sh) first.' "$repo"
  printf ' If your work or school manages your Mac, ask there before you install.\n'
  printf '\n### Or download the zip\n\nUnpack `%s` and move Bloodnote to Applications.\n' "$name"
  if xcrun stapler validate -q "$app" > /dev/null 2>&1; then
    printf '\nThe app is signed and checked by Apple.\n'
  else
    printf '\nApple has not checked this app, so your Mac blocks a copy from the zip the first time. Open it once, close the message, then go to System Settings, Privacy & Security, and choose Open Anyway.\n'
  fi
  printf '\nSHA-256: `%s`\n' "$sha"
} | sed '/./,$!d' > build/notes.md
sed -e "s/^  version .*/  version \"$version\"/" -e "s/^  sha256 .*/  sha256 \"$sha\"/" \
  tools/homebrew/bloodnote.rb > build/bloodnote.rb

release=(gh release create "$tag" --repo "$repo" --target "$commit" --title "Bloodnote $version"
  --notes-file build/notes.md "build/$name" "build/$name.sha256")
if [ -n "$publish" ]; then
  "${release[@]}"
  exit
fi

say "" "Release notes:" ""
sed 's/^/  /' build/notes.md
say ""
say "Nothing was published. With --publish, this runs next:"
printf ' %q' "${release[@]}"
say ""
[ -n "$dated" ] || say "First give the section for $version in CHANGELOG.md its date: ## $version ($(date +%F))"
