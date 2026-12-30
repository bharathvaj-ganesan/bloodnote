#!/bin/sh
# Installs Bloodnote on a Mac with Apple silicon, or updates it:
#   curl -fsSL https://bharathvaj-ganesan.github.io/bloodnote/install.sh | sh
# To get one certain version:
#   curl -fsSL https://bharathvaj-ganesan.github.io/bloodnote/install.sh | sh -s 0.1.0
#
# It downloads the release from GitHub, compares it with the checksum published beside it, and puts
# Bloodnote.app into /Applications, or into ~/Applications if you can't write there. It needs no
# password and changes no settings. Your notes are somewhere else, and it leaves them alone.
#
# Apple hasn't checked Bloodnote. The checksum shows that the download arrived whole, not that
# nobody tampered with the release. If your work or school manages your Mac, ask there first.
#
#   BLOODNOTE_FOLDER=/some/folder   puts the app there instead
#   BLOODNOTE_OPEN=0                doesn't open the app at the end
#
# The structure follows BloodQL's installer (MIT, https://github.com/UrosNikolic/bloodql).
set -eu

main() {
    [ "$#" -le 1 ] || stop "Give one version at most, such as 0.1.0."
    PATH="$PATH:/usr/bin:/bin:/usr/sbin:/sbin"
    id=com.bharathvajganesan.bloodnote
    file=bloodnote-mac-arm64.zip

    # In a terminal that runs under Rosetta, uname says x86_64 on Apple silicon too. sysctl doesn't.
    [ "$(uname -s)" = Darwin ] || stop "Bloodnote runs only on Macs, and this is $(uname -s)."
    [ "$(sysctl -n hw.optional.arm64 2>/dev/null)" = 1 ] || stop "Bloodnote needs a Mac with Apple silicon, and this one has an Intel processor."
    macos="$(SYSTEM_VERSION_COMPAT=0 sw_vers -productVersion)"
    [ "${macos%%.*}" -ge 15 ] || stop "Bloodnote needs macOS 15 or later, and this Mac has macOS $macos."
    [ "$(id -u)" != 0 ] || stop "Run this without sudo. It needs no password."

    site=https://github.com
    protocol='=https'
    if [ -n "${BLOODNOTE_TEST_SITE:-}" ]; then
        # Only for tools/test-install.sh, so nothing but a port of this Mac will do.
        port="${BLOODNOTE_TEST_SITE#http://127.0.0.1:}"
        case "$port" in "" | *[!0-9]*) stop "BLOODNOTE_TEST_SITE has to be http://127.0.0.1:PORT." ;; esac
        site="http://127.0.0.1:$port"
        protocol='=http'
    fi
    releases="$site/bharathvaj-ganesan/bloodnote/releases"

    if [ "$#" = 1 ]; then
        version="${1#v}"
    else
        # GitHub sends releases/latest on to releases/tag/v0.1.0.
        latest="$(fetch -sS -I -o /dev/null -w '%{redirect_url}' "$releases/latest")" || stop "GitHub could not be reached. Nothing was installed."
        version="${latest#"$releases/tag/v"}"
    fi
    case "$version" in "" | *[!0-9.]*) stop "'$version' is not a version such as 0.1.0. Nothing was installed." ;; esac

    folder="${BLOODNOTE_FOLDER:-/Applications}"
    case "$folder" in /*) ;; *) stop "BLOODNOTE_FOLDER has to be a whole path that starts with a slash." ;; esac
    [ -n "${BLOODNOTE_FOLDER:-}" ] || [ -w "$folder" ] || folder="$HOME/Applications"
    app="$folder/Bloodnote.app"

    if [ -e "$app" ] || [ -L "$app" ]; then
        # Only Bloodnote makes room for Bloodnote.
        if [ -L "$app" ] || [ "$(about "$app" CFBundleIdentifier)" != "$id" ]; then stop "$app is something else, so it was left alone. Nothing was installed."; fi
        old="$(about "$app" CFBundleShortVersionString)"
        if codesign --verify --strict "$app" 2>/dev/null; then
            if [ "$old" = "$version" ]; then echo "Bloodnote $version is already in $folder. Nothing to do."; return; fi
            if [ "$#" = 0 ] && [ "$(printf '%s\n' "$old" "$version" | sort -V | tail -n 1)" = "$old" ]; then
                echo "Bloodnote $old in $folder is newer than the latest release, $version. Nothing to do."; return
            fi
        fi
    fi

    mkdir -p "$folder" 2>/dev/null || stop "$folder could not be made. Nothing was installed."
    # Beside the app's place, so that moving it there is only a change of name.
    work="$(mktemp -d "$folder/.Bloodnote.install.XXXXXX" 2>/dev/null)" || stop "You can't write to $folder. Nothing was installed."
    trap clean EXIT
    trap 'exit 1' HUP INT TERM

    echo "Getting Bloodnote $version"
    fetch -sSL -o "$work/sum" "$releases/download/v$version/$file.sha256" || stop "Version $version could not be downloaded. Nothing was installed."
    fetch -L --progress-bar -o "$work/$file" "$releases/download/v$version/$file" || stop "The download did not finish. Nothing was installed."
    (cd "$work" && [ "$(shasum -a 256 "$file" | cut -d ' ' -f 1)" = "$(cut -d ' ' -f 1 sum)" ]) || stop "The download doesn't match its checksum. Nothing was installed."

    new="$work/new/Bloodnote.app"
    ditto -x -k "$work/$file" "$work/new" || stop "The download could not be unpacked. Nothing was installed."
    codesign --verify --strict "$new" 2>/dev/null || stop "The app in the download is damaged. Nothing was installed."
    [ "$(about "$new" CFBundleIdentifier) $(about "$new" CFBundleShortVersionString)" = "$id $version" ] || stop "The download is not Bloodnote $version. Nothing was installed."

    # If the second step fails or is interrupted, clean() takes back the first.
    if [ -e "$app" ]; then mv "$app" "$work/old.app" || stop "$app could not be replaced. Nothing was installed."; fi
    mv "$new" "$app" || stop "Bloodnote could not be put into $folder."

    echo
    echo "Bloodnote $version is in $folder. Option+A shows and hides it while it runs."
    echo "To update it, run the same line again."
    echo "To remove it, delete the app. Your notes are in ~/Library/Application Support/Bloodnote."
    # shellcheck disable=SC2009 # pgrep doesn't show which program it found
    if ps -xww -o comm= | grep -q '/Bloodnote\.app/Contents/MacOS/bloodnote$'; then
        echo "Bloodnote is open. To use version $version, quit it and open $app."
    elif [ "${BLOODNOTE_OPEN:-1}" != 0 ]; then
        open "$app" || echo "Your Mac didn't open it. If your work or school manages this Mac, ask there."
    fi
}

fetch() { curl -f --proto "$protocol" --tlsv1.2 --connect-timeout 20 "$@"; }

about() { plutil -extract "$2" raw -o - "$1/Contents/Info.plist" 2>/dev/null || true; }

clean() {
    if [ -e "$work/old.app" ] && [ ! -e "$app" ]; then
        mv "$work/old.app" "$app" || { echo "Your earlier Bloodnote is in $work/old.app" >&2; return; }
    fi
    rm -rf "$work"
}

stop() { echo "$1" >&2; exit 1; }

# Everything is in functions up to here, so a download of this script that was cut off runs nothing.
{ main "$@"; }
