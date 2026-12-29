# shellcheck shell=bash
# Sourced by the other scripts. Finds the pinned Blood compiler and checks that Clang is new enough.
# Sets blood, and exports BLOOD_CC, SDKROOT and what the build needs to run on every supported Mac.

BLOOD_VERSION=0.0.25
MIN_MACOS=15.0

say() { printf '%s\n' "$@"; }
die() { printf '%s: %s\n' "${0##*/}" "$*" >&2; exit 1; }

[ "$(uname -s)/$(uname -m)" = Darwin/arm64 ] || die "needs a Mac with Apple silicon"

blood=$(command -v blood || true)
if [ -z "$blood" ]; then
  blood="$HOME/.blood/bin/blood"
  [ -x "$blood" ] || die "Blood $BLOOD_VERSION is not installed, see https://blood-lang.org"
fi
found=$("$blood" --version | awk '{ print $2; exit }')
[ "$found" = "$BLOOD_VERSION" ] || die "needs Blood $BLOOD_VERSION, but $blood is $found"

# Blood 0.0.25 needs Clang 16 or newer, and Apple's own version 16 is not enough
# (https://github.com/anomalyco/blood/issues/1926).
BLOOD_CC=${BLOOD_CC:-$(xcrun --find clang)}
clang=$("$BLOOD_CC" --version | head -n 1)
major=$(printf '%s\n' "$clang" | sed -nE 's/.*clang version ([0-9]+).*/\1/p')
oldest=16
case "$clang" in Apple*) oldest=17 ;; esac
[ "${major:-0}" -ge "$oldest" ] ||
  die "Blood can't link with $BLOOD_CC ($clang). Update Xcode to 16.3 or later, or set BLOOD_CC to another Clang"

SDKROOT=${SDKROOT:-$(xcrun --sdk macosx --show-sdk-path)}
MACOSX_DEPLOYMENT_TARGET=$MIN_MACOS
BLOOD_CPU=apple-m1
export BLOOD_CC SDKROOT MACOSX_DEPLOYMENT_TARGET BLOOD_CPU
