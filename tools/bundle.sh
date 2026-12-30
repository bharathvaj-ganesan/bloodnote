#!/usr/bin/env bash
# Builds build/Bloodnote.app.
#
# It is signed ad hoc, which is enough to run it but not to pass Gatekeeper. To make an app that
# opens without a warning, set these:
#   BLOODNOTE_SIGN_IDENTITY    a "Developer ID Application: ..." identity in your keychain
# and, to have Apple notarise it, either
#   BLOODNOTE_NOTARY_PROFILE   a profile saved with `xcrun notarytool store-credentials`
# or all three of
#   BLOODNOTE_NOTARY_KEY       the path of an App Store Connect API key (.p8)
#   BLOODNOTE_NOTARY_KEY_ID    its key id
#   BLOODNOTE_NOTARY_ISSUER    its issuer id
set -euo pipefail
cd "$(dirname "$0")/.."
. tools/toolchain.sh

identity=${BLOODNOTE_SIGN_IDENTITY:-}
notary=()
if [ -n "${BLOODNOTE_NOTARY_PROFILE:-}" ]; then
  notary=(--keychain-profile "$BLOODNOTE_NOTARY_PROFILE")
elif [ -n "${BLOODNOTE_NOTARY_KEY:-}${BLOODNOTE_NOTARY_KEY_ID:-}${BLOODNOTE_NOTARY_ISSUER:-}" ]; then
  [ -n "${BLOODNOTE_NOTARY_KEY:-}" ] && [ -n "${BLOODNOTE_NOTARY_KEY_ID:-}" ] && [ -n "${BLOODNOTE_NOTARY_ISSUER:-}" ] ||
    die "set all of BLOODNOTE_NOTARY_KEY, BLOODNOTE_NOTARY_KEY_ID and BLOODNOTE_NOTARY_ISSUER"
  [ -f "$BLOODNOTE_NOTARY_KEY" ] || die "BLOODNOTE_NOTARY_KEY is not a file"
  notary=(--key "$BLOODNOTE_NOTARY_KEY" --key-id "$BLOODNOTE_NOTARY_KEY_ID" --issuer "$BLOODNOTE_NOTARY_ISSUER")
fi
if [ "${#notary[@]}" -gt 0 ] && [ -z "$identity" ]; then
  die "Apple only notarises apps signed with a Developer ID: set BLOODNOTE_SIGN_IDENTITY too"
fi

# The app's version lives in tools/VERSION. package.blood may repeat it, but not disagree.
version=$(cat tools/VERSION)
[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || die "tools/VERSION must look like 1.2.3"
manifest=$(sed -nE 's/^[[:space:]]*version:[[:space:]]*"([^"]*)".*/\1/p' package.blood | head -n 1)
[ -z "$manifest" ] || [ "$manifest" = "$version" ] ||
  die "tools/VERSION says $version, but package.blood says $manifest"

icons=(assets/AppIcon.icns assets/menubarTemplate.png assets/menubarTemplate@2x.png)
themes=(themes/*.json)
fonts=(assets/fonts/JetBrainsMonoNL-{Regular,Bold,Italic,BoldItalic}.ttf)
# The license texts of what the app contains. THIRD-PARTY-NOTICES.md says what that is.
licenses=(
  licenses/Blood-LICENSE.txt
  licenses/Blood-THIRD-PARTY-NOTICES.md
  licenses/Blood-UNICODE-LICENSE.txt
  licenses/Dragonbox-LICENSE-Apache2-LLVM.txt
  licenses/FDLIBM-LICENSE.txt
  licenses/JetBrains-Mono-OFL.txt
  licenses/Zmij-LICENSE.txt
  licenses/musl-COPYRIGHT.txt
)
for need in "${licenses[@]}"; do
  [ -s "$need" ] || die "$need is missing or empty, and the app has to carry this license"
done
for need in "${icons[@]}" "${themes[@]}" "${fonts[@]}" LICENSE THIRD-PARTY-NOTICES.md; do
  [ -e "$need" ] || die "$need is missing"
done

app=build/Bloodnote.app
exe=$app/Contents/MacOS/bloodnote
resources=$app/Contents/Resources
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$resources/themes" "$resources/fonts" "$resources/licenses"

"$blood" build bloodnote.app.main --opt z -o "$exe"
strip -x "$exe"

[ "$(lipo -archs "$exe")" = arm64 ] || die "$exe is not an arm64 program"
minos=$(xcrun vtool -show-build "$exe" | awk '$1 == "minos" { print $2 }')
[ "$minos" = "$MIN_MACOS" ] || die "$exe asks for macOS $minos instead of $MIN_MACOS"

cp "${icons[@]}" LICENSE THIRD-PARTY-NOTICES.md "$resources/"
cp "${themes[@]}" "$resources/themes/"
cp "${fonts[@]}" "$resources/fonts/"
cp "${licenses[@]}" "$resources/licenses/"

# Reading images, notifications, the global shortcut and the clipboard need no text here.
# Sending a note to another app does, because macOS asks before one app may control another.
cat > "$app/Contents/Info.plist" <<P
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleDevelopmentRegion</key><string>en</string>
  <key>CFBundleDisplayName</key><string>Bloodnote</string>
  <key>CFBundleExecutable</key><string>bloodnote</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundleIdentifier</key><string>com.bharathvajganesan.bloodnote</string>
  <key>CFBundleInfoDictionaryVersion</key><string>6.0</string>
  <key>CFBundleName</key><string>Bloodnote</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$version</string>
  <key>CFBundleVersion</key><string>$version</string>
  <key>CFBundleURLTypes</key>
  <array>
    <dict>
      <key>CFBundleTypeRole</key><string>Editor</string>
      <key>CFBundleURLName</key><string>com.bharathvajganesan.bloodnote</string>
      <key>CFBundleURLSchemes</key><array><string>bloodnote</string></array>
    </dict>
  </array>
  <key>LSApplicationCategoryType</key><string>public.app-category.productivity</string>
  <key>LSMinimumSystemVersion</key><string>$MIN_MACOS</string>
  <key>NSAppleEventsUsageDescription</key><string>Bloodnote controls another app only when you send a note to it.</string>
  <key>NSHighResolutionCapable</key><true/>
  <key>NSHumanReadableCopyright</key><string>$(sed -n 's/^Copyright (c)/Copyright ©/p' LICENSE | head -n 1)</string>
</dict>
</plist>
P
plutil -lint -s "$app/Contents/Info.plist"

# codesign refuses files that carry Finder's extra attributes.
xattr -cr "$app"
if [ -z "$identity" ]; then
  codesign --force --sign - "$app"
else
  codesign --force --options runtime --timestamp --entitlements tools/bloodnote.entitlements --sign "$identity" "$app"
fi
codesign --verify --strict "$app"

if [ "${#notary[@]}" -gt 0 ]; then
  work=$(mktemp -d)
  trap 'rm -rf "$work"' EXIT
  ditto -c -k --keepParent "$app" "$work/Bloodnote.zip"
  # notarytool can end well for an app that Apple refused, so read the verdict.
  xcrun notarytool submit "$work/Bloodnote.zip" "${notary[@]}" --wait --output-format json > "$work/verdict.json" ||
    { cat "$work/verdict.json"; die "could not send the app to Apple"; }
  verdict=$(plutil -extract status raw "$work/verdict.json")
  if [ "$verdict" != Accepted ]; then
    xcrun notarytool log "$(plutil -extract id raw "$work/verdict.json")" "${notary[@]}" || true
    die "Apple answered: $verdict"
  fi
  xcrun stapler staple "$app"
  signed="signed with a Developer ID and notarised"
elif [ -n "$identity" ]; then
  signed="signed with a Developer ID, not notarised"
else
  signed="signed ad hoc"
fi
say "$app $version, $signed, $(du -sk "$app" | cut -f 1) KB"
