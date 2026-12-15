#!/usr/bin/env bash
# User-local install: binary, .desktop, icon. Root only to install missing
# system packages, or to remove a skald package installed by an older bin/install.
set -euo pipefail
cd "$(dirname "$0")"
BIN=~/.local/bin/skald
SHARE=~/.local/share

# Asks for a password in a dialog when there is no terminal to type it into.
as_root() {
  local reason=$1; shift
  if [ ! -t 0 ] && [ -n "${SUDO_ASKPASS:-}" ]; then
    ASKPASS_REASON="$reason" sudo -A "$@"
  else
    sudo "$@"
  fi
}

# qt6-webengine plays Audible's web player; the rest draw the window and its icons.
deps=(qt6-base qt6-declarative qt6-svg qt6-wayland qt6-webengine adwaita-icon-theme gcc make)
if command -v pacman >/dev/null; then
  missing=$(pacman -T "${deps[@]}" || true)
  if [ -n "$missing" ]; then
    echo "installing missing packages: $missing"
    as_root "Install the packages Skald needs to build and run: $missing" pacman -S --needed $missing
  fi
  # Skald used to install as a pacman package into /usr. Left in place it is a
  # second Skald in the launcher, so it goes.
  if pacman -Q skald >/dev/null 2>&1; then
    echo "removing the skald package from an earlier install"
    as_root "Remove the old system-wide Skald package; Skald now installs to ~/.local" pacman -R --noconfirm skald
  fi
else
  echo "not Arch: make sure these (or your distro's equivalents) are installed: ${deps[*]}"
fi

./bin/build
install -Dm755 build/skald "$BIN"

# The Rust/GTK Skald installed under another app id, so its launcher entry
# and icons would sit beside these as a second Skald.
rm -f "$SHARE/applications/dev.turbinebmw.Skald.desktop"
rm -f "$SHARE"/icons/hicolor/*/apps/dev.turbinebmw.Skald.{png,svg}

# Launchers often lack ~/.local/bin on PATH, and .desktop files don't expand ~,
# so bake the absolute binary path into the installed copy. The file is named
# skald.desktop because the window's app id is "skald".
mkdir -p "$SHARE/applications"
sed "s#^Exec=.*#Exec=$BIN#" data/skald.desktop > "$SHARE/applications/skald.desktop"
chmod 644 "$SHARE/applications/skald.desktop"
install -Dm644 data/skald.svg "$SHARE/icons/hicolor/scalable/apps/skald.svg"
gtk-update-icon-cache -q -t -f "$SHARE/icons/hicolor" 2>/dev/null || true
update-desktop-database "$SHARE/applications" 2>/dev/null || true

# Audible streams with Widevine, which Skald borrows from a Chromium profile.
case $(uname -m) in aarch64|arm64) platform=linux_arm64 ;; *) platform=linux_x64 ;; esac
if ! compgen -G "$HOME/.config/chromium/WidevineCdm/*/_platform_specific/$platform/libwidevinecdm.so" >/dev/null \
  && ! compgen -G "$HOME/.config/google-chrome/WidevineCdm/*/_platform_specific/$platform/libwidevinecdm.so" >/dev/null \
  && [ ! -e /opt/google/chrome/WidevineCdm/_platform_specific/$platform/libwidevinecdm.so ] \
  && [ ! -e /usr/lib/chromium/libwidevinecdm.so ] && [ ! -e /usr/lib/chromium/WidevineCdm/libwidevinecdm.so ]; then
  echo "note: no Widevine module found. Open Chromium once and play something protected"
  echo "      (it downloads the module then), or Audible books will not play in Skald."
fi
echo "installed: $BIN"
