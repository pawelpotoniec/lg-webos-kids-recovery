#!/bin/sh
# macOS and Linux launcher. Uses a pinned Microsoft PowerShell archive if needed.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
VERSION=7.5.13
TARGET="$ROOT/LG-Kids-Pomoc.ps1"

if [ "${LG_KIDS_FORCE_PORTABLE:-0}" != 1 ] && command -v pwsh >/dev/null 2>&1; then
  MAJOR=$(pwsh -NoLogo -NoProfile -NonInteractive -Command '$PSVersionTable.PSVersion.Major' 2>/dev/null || true)
  case "$MAJOR" in ''|*[!0-9]*) ;; *) if [ "$MAJOR" -ge 7 ]; then exec pwsh -NoLogo -NoProfile -File "$TARGET" "$@"; fi ;; esac
fi

OS=$(uname -s)
ARCH=$(uname -m)
case "$OS:$ARCH" in
  Linux:x86_64|Linux:amd64) ASSET="powershell-$VERSION-linux-x64.tar.gz"; HASH=E9256BFC6AC98FCBEC97270E8A986577A7346A587837CC80D30595EEF3C2546B ;;
  Linux:aarch64|Linux:arm64) ASSET="powershell-$VERSION-linux-arm64.tar.gz"; HASH=6A556353CCFB0A414B80322334EAC29A540A398537D3CF8DCC3ECEC9CD8ABD66 ;;
  Darwin:x86_64) ASSET="powershell-$VERSION-osx-x64.tar.gz"; HASH=57B18193FB4038B115D2B0BFE284C275E471027CDE1AD202E777FEBF2C7DA58F ;;
  Darwin:arm64) ASSET="powershell-$VERSION-osx-arm64.tar.gz"; HASH=0D2F48707D18A388096BEE8820967C2EF78156F4EB74700D8A77C50798B99E94 ;;
  *) printf '%s\n' "Unsupported platform: $OS $ARCH. Install PowerShell 7 manually: https://aka.ms/powershell" >&2; exit 1 ;;
esac

if [ -n "${LG_KIDS_CACHE:-}" ]; then CACHE=$LG_KIDS_CACHE
elif [ "$OS" = Darwin ]; then CACHE="$HOME/Library/Caches/LG-Kids-Recovery"
else CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/LG-Kids-Recovery"
fi
mkdir -p "$CACHE"
CACHE=$(CDPATH= cd -- "$CACHE" && pwd -P)
DEST="$CACHE/PowerShell-$VERSION-$OS-$ARCH"
if [ -x "$DEST/pwsh" ]; then exec "$DEST/pwsh" -NoLogo -NoProfile -File "$TARGET" "$@"; fi
if [ -e "$DEST" ]; then printf '%s\n' "Incomplete PowerShell cache at $DEST; remove it and retry." >&2; exit 1; fi

printf '%s\n' "PowerShell 7 not found. Downloading verified portable PowerShell $VERSION from Microsoft GitHub..."
printf '%s\n' 'PowerShell 7 nie zostal znaleziony. Pobieranie wersji przenosnej od Microsoftu...'
STAGE=$(mktemp -d "$CACHE/.stage.XXXXXX")
cleanup() { case "$STAGE" in "$CACHE"/.stage.*) rm -rf -- "$STAGE" ;; esac; }
trap cleanup EXIT HUP INT TERM
URL="https://github.com/PowerShell/PowerShell/releases/download/v$VERSION/$ASSET"
if command -v curl >/dev/null 2>&1; then curl -fL --retry 2 -o "$STAGE/powershell.tar.gz" "$URL"
elif command -v wget >/dev/null 2>&1; then wget -O "$STAGE/powershell.tar.gz" "$URL"
else printf '%s\n' 'Install curl or wget and retry.' >&2; exit 1
fi
if command -v sha256sum >/dev/null 2>&1; then ACTUAL=$(sha256sum "$STAGE/powershell.tar.gz" | awk '{print $1}')
elif command -v shasum >/dev/null 2>&1; then ACTUAL=$(shasum -a 256 "$STAGE/powershell.tar.gz" | awk '{print $1}')
else printf '%s\n' 'SHA-256 tool missing (sha256sum or shasum).' >&2; exit 1
fi
ACTUAL=$(printf '%s' "$ACTUAL" | tr '[:lower:]' '[:upper:]')
if [ "$ACTUAL" != "$HASH" ]; then printf '%s\n' 'SHA-256 mismatch; download not installed.' >&2; exit 1; fi
mkdir "$STAGE/runtime"
tar -xzf "$STAGE/powershell.tar.gz" -C "$STAGE/runtime"
chmod +x "$STAGE/runtime/pwsh"
if ! "$STAGE/runtime/pwsh" -NoLogo -NoProfile -NonInteractive -Command 'exit 0'; then
  printf '%s\n' 'PowerShell could not start. Check OS dependencies and supported versions.' >&2; exit 1
fi
mv "$STAGE/runtime" "$DEST"
printf '%s\n' 'Verified portable PowerShell is ready / Zweryfikowany PowerShell jest gotowy.'
cleanup
trap - EXIT HUP INT TERM
exec "$DEST/pwsh" -NoLogo -NoProfile -File "$TARGET" "$@"
