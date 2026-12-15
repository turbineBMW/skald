# Skald

*Skald* (Old Norse *skáld*): a poet and storyteller of the Viking-age Norse courts,
who composed and recited verse from memory. A fitting name for an app whose job is
to read you stories.

Skald is a desktop player for your own Audible library. It shows your books as a
wall of covers, plays them with native controls and media keys, and follows the
Omarchy theme.

## How it works

Skald does not download, decrypt, or re-implement anything. Playback is Audible's
own web player, running unseen inside the app in an embedded Chromium (Qt
WebEngine). Skald reads what that page shows and presses its controls. Licensing,
streaming, and position sync between devices are therefore all Audible's, exactly
as in a browser tab.

- You sign in once, on Amazon's real sign-in page, shown in the window.
- The library is read from the same library pages the site shows you.
- `W` shows the underlying Audible player whenever you want to see it.

Because it reads Audible's pages, a redesign on their side can break the library
or the controls until Skald is updated. When a book does not start, Skald says so
and offers the page itself.

## Requirements

Audible streams with Widevine. Qt WebEngine has no Widevine of its own and borrows
the module from a Chromium or Chrome profile, so one of those must be installed and
have played something protected once (which is when it downloads the module). Skald
finds the module for its architecture (x86-64 or ARM64) and hands it to Qt
WebEngine, and tells you at startup if it cannot find it.

## Appearance

Skald is drawn to look like the libadwaita apps beside it (Bubo, Rustle):
header bars, GTK-style buttons, symbolic icons from your icon theme, and the
chapters in a sidebar on the left. It follows the active Omarchy theme,
including its palette and light or dark mode, and changes live with it.
Outside Omarchy it follows the system's light or dark preference.

Like Bubo, Skald reads `~/.local/state/omarchy/current/theme/colors.toml`, and a
theme can provide `skald.css`, including through an Omarchy template at
`~/.config/omarchy/themed/skald.css.tpl`. It is layered over the palette, so it
only needs what it changes: libadwaita's color variables such as
`--accent-bg-color` or `--window-bg-color` (as plain colors).

For a see-through chapter sidebar, open **Main menu → Preferences**, turn on
**Transparent sidebar** and set **Sidebar opacity**. It fades the sidebar's
background but not its text. The setting is Skald's own (kept in
`~/.config/skald/skald.ini`), so it works without Omarchy and no theme changes
it. (Themes used to set `--skald-sidebar-opacity`; the first launch with this
setting carries that value over.)

## Shortcuts

| Key | Action |
| --- | --- |
| `Space` | Play or pause |
| `←` `→` | Back or forward 30 seconds |
| `Shift` + `←` `→` | Previous or next chapter |
| `-` `=` | Slower or faster |
| `C` | Show or hide the chapters |
| `/` | Search the library |
| `Enter` | Open the selected book |
| `P` | Go to the book that is playing |
| `Esc` | Back to the library |
| `R` | Read the library from Audible again |
| `W` | Show or hide Audible's own player |
| `?` | Show the shortcuts |
| `Q` | Quit |

Media keys work too: play/pause, and next/previous move by chapter.

## Installing

```sh
./install.sh             # builds, installs to ~/.local, puts Skald in the launcher
./uninstall.sh           # removes it; your Audible sign-in and settings stay
./uninstall.sh --purge   # and removes the sign-in, settings and caches too
```

`install.sh` installs any missing Qt packages first (Arch), and replaces a
`skald` pacman package or the old Rust/GTK Skald if either is still installed.

## Building

```sh
bin/build      # qmake6 + make into build/skald
bin/test       # backend tests, offscreen
```

## Files

- `~/.local/share/skald/QtWebEngine/` holds the browser profile, including the
  Audible sign-in cookies. Treat it like a password. "Sign out" on the `?` screen
  clears it.
- `~/.cache/skald/` holds the last library listing and the cover images.
- `~/.config/skald/skald.ini` holds the playback speed and the last book. Set
  `domain=www.audible.co.uk` (or another marketplace) there to use a different
  Audible site.

## Layout

- `src/backend.*`: state: the library, and what the player page reports
- `src/library.*`: the list of titles and its search
- `src/mpris.*`: media keys over D-Bus
- `src/web/*.js`: the two small scripts that run inside Audible's pages
- `src/theme.*`: the Omarchy palette, resolved as the GTK apps resolve it
- `src/*.qml`: the window, with small libadwaita look-alike controls
  (`AdwButton`, `HeaderBar`, `SearchEntry`, …)

## Licence

MIT, see [LICENSE](LICENSE).
