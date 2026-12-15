#!/usr/bin/env bash
# Remove what install.sh put in place.
#   ./uninstall.sh            -> the app; your Audible sign-in and settings stay for a reinstall
#   ./uninstall.sh --purge    -> and the Audible sign-in, settings, library cache and covers
set -euo pipefail
BIN=~/.local/bin/skald
SHARE=~/.local/share

purge=false
for arg in "$@"; do
  case $arg in
    --purge) purge=true ;;
    -h|--help) sed -n '2,4p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "unknown option: $arg (try --help)" >&2; exit 2 ;;
  esac
done

if pgrep -x skald >/dev/null 2>&1; then
  pkill -x skald 2>/dev/null || true
  for _ in 1 2 3 4 5; do pgrep -x skald >/dev/null 2>&1 || break; sleep 1; done
fi

rm -f "$BIN"
rm -f "$SHARE/applications/skald.desktop"
rm -f "$SHARE/icons/hicolor/scalable/apps/skald.svg"
# And anything the Rust/GTK Skald left, under its old app id.
rm -f "$SHARE/applications/dev.turbinebmw.Skald.desktop"
rm -f "$SHARE"/icons/hicolor/*/apps/dev.turbinebmw.Skald.{png,svg}
gtk-update-icon-cache -q -t -f "$SHARE/icons/hicolor" 2>/dev/null || true
update-desktop-database "$SHARE/applications" 2>/dev/null || true

if $purge; then
  rm -rf "${XDG_CONFIG_HOME:-$HOME/.config}/skald"   # settings (and the Rust version's device sign-in)
  rm -rf "${XDG_DATA_HOME:-$HOME/.local/share}/skald" # the Audible sign-in's browser profile
  rm -rf "${XDG_CACHE_HOME:-$HOME/.cache}/skald"      # library cache, covers, browser cache
  echo "Removed Skald's Audible sign-in, settings and caches."
else
  echo "Your Audible sign-in and settings are kept; --purge removes them."
fi
echo "uninstalled: $BIN"
