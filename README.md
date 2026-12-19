# Krellis

An infinite-canvas tiling desktop for KDE Plasma 6 on Wayland, written as a KWin effect.

Your windows live in a tiled layout on a canvas much bigger than the screen. A camera looks at part of it, zooming and panning with spring motion by default. You can focus on one window, zoom out to see them all on a minimap, drag windows around to re-dock them, and still float anything you like on top.

Krellis is a port of the "desktop" demo of [DanFessler/trellis](https://github.com/DanFessler/trellis) to KWin (see [Credits](#credits)). The name is KDE + Trellis.

## Why

I liked Hyprland, but I found it not mouse-friendly enough. Then I came across Trellis and was inspired by it, so I wanted a combination of the two in KDE: the keyboard-driven tiling of Hyprland, with a canvas you can also grab, drag, zoom and pan with the mouse.

The aim is to stay mouse-first without giving up keyboard friendliness or floatiness. The main actions work from the keyboard as well as the mouse, and you can still float any window, or make floating the default, instead of being forced into tiles.

> **Status: 0.0.2, early, and entirely vibe coded with Sonnet 5.5.** I did not write the code by hand; I steered an AI model through it and tested the result on my own desktop. It runs daily on one machine (CachyOS, Plasma 6.8.2, two monitors). Expect rough edges, and read [Safety](#safety) before enabling it.

## Features

- **Tiled layout on an infinite canvas.** Windows dock into rows and columns; a camera zooms and pans over them, with spring physics in the default Playful preset. One canvas per monitor.
- **Drag to re-dock.** Drop on the left, right, top or bottom of a window to split just that tile in half. Drop in the gap between tiles to share space across their row or column, or on a screen edge to dock there. The title strip accepts tabs. Shift-drag a title bar to float it, or shake the window (a quick back-and-forth) while dragging.
- **Motion and depth.** Playful, the default, gives the camera a spring and windows a slight overshoot. Applications resize directly to their destination while Krellis animates their contents. Choose Instant to skip transitions or Custom to tune the individual settings. Small tiles gain app icons and title labels as you zoom out, with boundaries for saved views.
- **Floating windows.** Float any window, or switch to floating-first mode where new windows float and only edge and corner drops tile. Floats snap to screen edges and corners.
- **Keyboard movement and focus.** Move the focused tile through the layout with Meta+arrows (or Meta+A/S/D/F), focus neighbours with Meta+Ctrl+arrows, resize with the arrow keys. A tile at the edge of a monitor moves on to the next monitor.
- **Quick jump.** Meta+/ opens a palette: type part of a window title, app or saved view and go straight there.
- **Urgent windows.** A window you are not using that asks for attention (a chat message, a finished build, a program denied focus) gets an amber outline, an amber tile on the minimap and first place in the quick-jump list, and a toast names it. Meta+U jumps to it. KWin clears the flag when you focus the window. Turn it off with `urgent=false`.
- **Pin** (opt-in, `pin=true`). Pin a tile and, while it is scrolled out of view, it follows you as a live thumbnail in the corner; click it to jump back.
- **Tabbed tiles** (on by default, `tabs=false` turns them off). Several windows can share one tile with a tab strip along its top; drop a window on a tile's title bar (the top strip) to tab it, drag a tab, or the bare part of the strip, to pull a window out.
- **Minimap.** Shows the whole canvas, tucks itself away at the screen edge, and lets you drag a square to zoom to those tiles. The cogwheel in its header opens quick switches for the common settings (including whether new windows open at the pointer).
- **Saved views, undo and redo** for layout edits, and **session restore**: the layout comes back after a login, matched by app id and window role.
- **Edge drawers and a scratchpad.** Stash windows in a drawer at a screen edge; mark windows as scratch windows that come and go together with Meta+G (the scratchpad is opt-in).
- **Per-application rules**: placement, scaling, minimum size, singleton, closability.
- **Follows your Plasma colour scheme and accent colour.**
- **Settings module** in System Settings, and a built-in cheat sheet (hold Meta+Alt).

## Requirements

- KDE Plasma **6.8** on Wayland (KWin 6.8.x; built and run against 6.8.2). The effect uses KWin's private C++ API, so it is **locked to the KWin it was built against**. Rebuild after every KWin upgrade (`./install.sh` again, or let the [pacman hook](#after-a-kwin-upgrade) do it). This branch targets 6.8 only: the paint hooks return the render result and the springs use KWin's own, see [6.8 notes](#kwin-68). For Plasma 6.7 use the v0.0.2 release.
- A C++20 compiler, CMake 3.20+, and Ninja or Make.
- Development packages for KWin and its dependencies: KWin, KDecoration3, Qt 6 (Gui, Widgets, Quick, DBus), KDE Frameworks 6 (CoreAddons, GlobalAccel, ColorScheme, Config, and for the settings module KCMUtils, I18n, Kirigami), extra-cmake-modules, and the Vulkan headers (KWin's CMake config asks for them).

On Arch and CachyOS, where this was developed:

```sh
sudo pacman -S --needed base-devel cmake ninja extra-cmake-modules vulkan-headers kwin kdecoration kcmutils
```

Other distributions need the equivalent `-dev`/`-devel` packages (on Debian and Ubuntu `kwin-dev`, on Fedora `kwin-devel`); I have not built it there. If `./install.sh` fails at configure time, the CMake error names the missing package.

## Install

```sh
git clone https://github.com/Ivan-Malinovski/krellis.git
cd krellis
./install.sh            # builds, then installs to /usr with sudo
```

Then switch it on in **System Settings → Window Management → Desktop Effects → Krellis**, or run `./install.sh --enable`. It is not enabled by default, and installing does not enable it.

If an older Krellis was already running, log out and back in: KWin keeps a plugin file it has loaded for the rest of the session, so the new build does not load until then.

`./install.sh --help` lists the options (`--prefix`, `--no-kcm`, `--enable`, `--check`, `--build-only`, `--install-only`, `--pacman-hook`, `--uninstall`). Extra CMake arguments go in `CMAKE_ARGS`. KWin only looks for effects under the system Qt plugin path, so keep the default prefix unless you know your KWin searches elsewhere.

### After a KWin upgrade

The plugin only loads into the exact KWin it was built against. After a Plasma update that changes KWin, Krellis does not load (it logs why and sends one notification) until you rebuild: run `./install.sh` again and log out and back in. `./install.sh --check` tells you whether the installed plugin matches the installed KWin, and also prints `advisory:` lines for kwinrc entries whose plugin is missing or was built for another KWin (a local Aurorae decoration, an enabled effect from another package) without changing its exit code.

If you are not sure whether Krellis is running at all, `tools/healthcheck.sh` answers it read-only: is a krellis effect loaded, is the running build the newest installed one, was that build made for the installed KWin, and does kwinrc enable it. It prints PASS/FAIL with the command that fixes a failure, exits 0/1, and takes `--quiet` (say nothing when healthy) or `--notify` (one desktop notification on failure) — suitable for a login autostart or a systemd user unit. The classic silent failure it catches: `kwinrc` still says `krellisEnabled=true` while nothing is loaded, so the desktop has quietly lost its tiling, bar and shortcuts. To make it proactive, add a login autostart entry:

```ini
[Desktop Entry]
Type=Application
Name=Krellis health check
Exec=/path/to/krellis/tools/healthcheck.sh --wait 60 --quiet --notify
Terminal=false
NoDisplay=true
```

It is silent while everything is fine and sends one notification naming the fix when it is not; `--wait 60` covers a login that starts the check before KWin has taken its D-Bus name.

On Arch and CachyOS you can have pacman deal with it:

```sh
./install.sh --pacman-hook=rebuild   # or =warn to only print what to do
```

This installs `/etc/pacman.d/hooks/krellis-kwin.hook`. After a transaction that upgrades `kwin`, it rebuilds Krellis from this checkout as your user and installs it (`rebuild`), or just prints the rebuild command (`warn`). The hook records the user who asked for it, so installing it with `pkexec` or `sudo` still rebuilds as you rather than as root (it also records that user's login `PATH`, which is where user-installed `cmake`/`ninja` live). Keep the checkout where it is, or rerun the command after moving it. `./install.sh --no-pacman-hook` removes the hook. The hook has only been exercised against a staging directory, not through a real pacman upgrade.

Installs remove superseded `krellis*.so`/`trellis*.so` plugin files (each build installs under a fresh id, so they would otherwise pile up); an effect KWin has already loaded keeps working, because the running compositor holds the old file open.

### KWin 6.8

Plasma 6.8 is supported as of KWin 6.8.2, and is what this branch builds against; for Plasma 6.7 use the v0.0.2 release. Three things changed under the effect, all handled here:

- `paintWindow`, `drawWindow` and `paintScreen` now return the **render result**, and KWin abandons the rest of the frame when it is `false`. A window Krellis decides not to paint (behind a tab, off screen, closing) therefore reports success and is simply skipped.
- KWin's own spring moved into the effect API and now drives the camera and tile fades. KWin does not install its `effect/springmotion.h`, so `effect/kwin_springmotion.h` carries a size-checked declaration of it; a KWin that changes that layout fails the build instead of misbehaving. Each axis keeps Krellis' stiffness and damping, so motion is unchanged.
- KWin's interactive move/resize geometry helpers are internal to KWin (not available to effects), so Krellis keeps its own canvas maths for dragging and border resizing.

If you build on a different KWin than 6.8.2, `effect/kwin_springmotion.h` is the one file that may need re-deriving; the build stops at its assertions if the layout no longer matches.

### Uninstall

```sh
./install.sh --uninstall
```

This removes the plugin and the settings module and disables the effect. Your settings (`~/.config/krellisrc`) and saved layouts (`~/.local/state/krellis`) stay; delete them by hand if you want them gone.

## Keyboard

Krellis registers its shortcuts as KDE global shortcuts, so you can change any of them in **System Settings → Shortcuts** (look for "Krellis").

| Keys | Action |
|---|---|
| Meta + arrows, or Meta + A / S / D / F (left / down / up / right) | Move the focused panel that way |
| Meta+Ctrl + arrows | Focus the tile in that direction |
| Meta+Ctrl+R | Resize with the arrow keys |
| Meta + `[` / `]` | Previous / next panel |
| Meta + `/` | Quick Jump: search windows and saved views, or type `>` to search commands and shortcuts. Return runs the selection |
| Meta+Alt + Up / Down | Overview / step out |
| Meta+Alt + Left / Right | Back / forward through camera history |
| Meta+Shift+Return | Maximize panel |
| Meta+Shift+F | Float / tile panel |
| Meta+Shift+X | Stash the window in an edge drawer |
| Meta+Shift+T | Flip stacked / side by side |
| Meta+U | Jump to the window that is asking for attention (needs `urgent`, on by default) |
| Meta+Shift+P | Pin panel: show it in the corner while its tile is out of view (needs `pin` enabled) |
| Meta+PageDown / Meta+PageUp | Next / previous tab in the tile (needs `tabs`, on by default) |
| Meta+Ctrl+Shift + arrows | Group the focused window into the neighbouring tile as a tab (needs `tabs`, on by default) |
| Meta+Shift+U | Split the shown tab out into its own tile (needs `tabs`, on by default) |
| Meta+Shift+H | Hide panel to the dock |
| Meta+Shift+D | Dock beside the stage |
| Meta+Shift+W | Close panel |
| Meta+G / Meta+Shift+G | Show or hide the scratchpad / mark a window as scratch (scratchpad must be enabled) |
| Meta+Alt+F | Toggle floating-first mode |
| Meta+Alt+B / M / S | Toggle bar / toggle map / save view |
| Meta+Alt+Z / Meta+Alt+Shift+Z | Undo / redo a layout edit |
| **Meta+Alt+Escape** | **Turn Krellis off** |

Holding a move shortcut (Meta+arrows or Meta+A/S/D/F, including custom bindings) moves once immediately, waits 320 ms, then repeats every 150 ms. The selected tile stays outlined through the hold and fades after release. Releasing the shortcut or a modifier, changing focus, or pressing another key stops the repeat.

Holding Meta+Alt shows the full cheat sheet.

Moving a panel: it behaves as if you dropped it in the middle of the neighbour. Beside a wide tile, under or over a tall one. Two tiles that are all there is to their split swap places. At the edge of a monitor the tile moves to the monitor next to it, and when there is none it shrinks by 20%.

**Shortcut conflicts.** Plasma already uses some of these: Meta+arrows are Quick Tile, Meta+D is Show Desktop, Meta+A may switch activities. KDE keeps a shortcut you have stored over a new default, so Krellis will not take them on its own. Free them under System Settings → Shortcuts, then assign the Krellis ones.

## Mouse

| Gesture | Action |
|---|---|
| Alt / Meta + scroll | Zoom a column and row |
| Scroll on a title bar | Zoom |
| Scroll on the gap between two tiles | Zoom to the tile on its right/lower side (Shift: left/upper); works on any window, including ones with their own title bar |
| Ctrl+Alt + drag | Pan |
| Meta + drag | Zoom to a rectangle |
| Meta+Shift + drag | Frame exactly the tiles touched; Escape cancels |
| Middle-drag on minimap tiles | Pan at the current zoom; Escape restores the original position |
| Ctrl while dragging a tiled window | Swap with another tile, including its whole tab group; release Ctrl for normal docking |
| Middle-click / Shift+middle-click a divider | Flip the split / balance just the two neighbours, respecting minimum sizes |
| Drag a square on the minimap | Zoom to the tiles it touches |
| Shift + drag a title bar | Float the window (inverts the mode) |

### Saved views and layouts

Use **+** on the bar to name a camera view (up to 128 per output). Shift-click to rename, Ctrl-click to update it from the current framing, Alt-click to cycle its colour, or drag it onto another view to reorder. Hover to highlight its tiles on the enabled minimap. A half circle marks a partially restored view. Use **…** to cycle through overflow pages. The first nine positions have optional bindings under KDE Shortcuts → Krellis → Saved View.

For reusable **window arrangements**, open Quick Jump and run `> Save Layout 1` or `> Load Layout 1` (slots 1–3). Saving replaces that slot for all outputs. Loading starts a new layout history and uses the same matching as login restore: it rearranges open windows, does not launch apps, and skips ambiguous app ID / role pairs. Tab order and selection are saved; missing tabs are skipped. Older single-window snapshots still load. The slot files live beside `session.json` in the Krellis state directory.

## Configuration

Use the settings module (System Settings → Window Management → Krellis, or the Configure button of the effect), or edit `~/.config/krellisrc`. To add a rule without knowing an application's identifier, click **Pick a window…** and then the window: the field is filled in with its desktop file, or its window class when it has none. Settings go under `[General]`; per-app rules go under `[ViewRules]`. The effect reloads them when the module saves.

| Key | Default | Meaning |
|---|---|---|
| `closeFocus` | `true` | Closing the focused window focuses its neighbour in the layout |
| `floatFirst` | `false` | New windows float; drops tile only at screen edges and corners |
| `spawnTarget` | pointer | Where a new window opens: `pointer` (beside the tile under the pointer), `focused` (beside the focused tile), `dwindle` (halves the focused tile, like Hyprland's dwindle layout), or `end` (the end of the row) |
| `dwindleSide` | cursor | With `spawnTarget=dwindle`, which half of the focused tile the new window takes: `cursor` (the half the pointer is in, as in Hyprland) or `after` (right of / below the tile). Closing a dwindle window gives its split-sibling the whole pair's share, as in Hyprland |
| `peek` | `40` | Pixels of neighbouring tiles kept in view around a zoomed framing (0 = off) |
| `shakeFloat` | `true` | Shaking a window by its title bar while dragging floats it (tiling-first mode; with `floatFirst` a drag floats already) |
| `map` | `true` | Minimap available |
| `mapPinned` | `false` | Keep the minimap out instead of sliding it off the edge |
| `motionPreset` | `playful` | `custom` uses individual settings. `instant` suppresses transitions; `snappy` and `fluid` enable fast or smooth glides. `playful` uses a springy camera, slight overshoot, 240 ms layouts, 160 ms pop-ins, 170 ms elastic drops and 210 ms drawers. It scales buffers instead of requesting intermediate client sizes during layout glides. |
| `glide` | `false` | Custom only: spring camera and animated layout changes. Off, windows go straight to their new rectangles and play a short move-and-scale (`landMs`, default 200 ms) |
| `animationProfile` | `trellis` | Custom only: `hyprland` selects window animations based on Hyprland 0.54's preset, with destination-only app resizing. It overrides `glide`, `landMs` and `flyTo`; the camera moves directly |
| `windowAnimation` | `popin` | Hyprland opening/closing style: `popin` (87%), `slide` (nearest output edge), or `gnomed` (vertical collapse) |
| `scratchpad` | `false` | The scratch layer and its shortcuts |
| `urgent` | `true` | Mark windows that ask for attention, list them first in the palette, and register Meta+U |
| `pin` | `false` | Pin shortcut (Meta+Shift+P) and the corner thumbnails |
| `tabs` | `true` | Tabbed tiles: tab strips, the tab shortcuts, and dropping a window on a tile's title bar tabs it; dropping on its body splits it |
| `followTheme` | `true` | Overlays use the Plasma colour scheme and accent |
| `toasts` | `true` | Brief labels on toggles, undo and redo |
| `flyTo` | `false` | Distant camera jumps follow a continuous, shallow zoom arc (requires an animated camera) |
| `whichKey` | `true` | Holding Meta+Alt shows the cheat sheet (`whichKeyDelayMs`, default 400). Click a row to run it or the heading to search commands |
| `tileMinWidth`, `tileMinHeight` | `1` | Pixel minimum of a tile for apps without a rule |
| `iconBelow` | `0` | Tiles narrower than this show an icon instead of the live window; 0 keeps windows live at any size |
| `loneWidth` | `0` | A window alone on the canvas takes this percent of the screen, centred, instead of filling it (0 or 100 = full size). A second window brings the usual split back. Set it to `70` to keep a browser readable on an ultrawide, or override it per app with the rule key of the same name (`-1` follows this setting, `0` is full size) |
| `loneLongAxis` | `true` | Take that share along the screen's longer side: the window gets fewer columns on a wide output and fewer rows on one used on its side, so a portrait monitor gets a full-width window rather than a narrow strip. `false` always takes the share out of the width |

New installations and **Defaults** use **Playful**. Upgrading keeps your chosen preset. If your configuration predates presets and specifies `glide`, `landMs`, `animationProfile` or `windowAnimation`, Krellis uses **Custom** to preserve those settings. To switch, choose **Motion preset → Playful** in the settings module.

Choose **Motion preset → Custom**, then **Animation profile → Hyprland** to try the Hyprland animations. It works with `glide=false`: applications receive their destination size once, and their available contents are scaled while the painted window moves. Geometry and opacity have independent curves and durations. A slow client can still visibly change its contents when its new buffer arrives; this is not a guarantee of identical rendering or frame pacing to Hyprland. Workspace transitions, animated Hyprland borders/shadows, and newer spring presets are not included. See [the animation reference and limits](docs/hyprland-animations.md).

Animations update the canvas for the output being rendered, and ordinary animation repaints target that output. Cross-monitor flights repaint both sides until landing. The Hyprland profile skips native geometry scans while only the painted rectangle is animating; changing a destination, moving the camera, or changing a drag preview still refreshes client geometry.

With the Hyprland profile, backdrop blur pauses during camera zoom animations and held navigation gestures, then returns when they settle. Transparent contents remain visible, with a temporarily sharper backdrop during motion. Very small or oversized tiles also skip forced blur: KWin otherwise allocates blur buffers for their entire scaled size, including the part outside the screen. Window geometry and resize timing are unaffected.

For example, to keep KDE's Emoji Selector floating and prevent docking it by shortcut or drag, add this rule (or set the same placement permissions in the settings module):

```ini
[ViewRules]
org.kde.plasma.emojier\placement=floating
org.kde.plasma.emojier\allowSide=false
org.kde.plasma.emojier\allowStage=false
org.kde.plasma.emojier\allowFloating=true
```

A rule can also give one application a reading width when it is alone on the canvas, whatever the general `loneWidth` says:

```ini
[ViewRules]
org.mozilla.firefox\loneWidth=70
```

Neither `-1` (the default: follow `[General] loneWidth`) nor `0` (full width) narrows anything. The width is a share of the screen, applied only while that window is the only tile; a second window, a tab or a stashed drawer does not count as one, so `loneWidth` never changes a split.

The settings module edits all of these under **Application rules**; the file is the same either way.

A floating window otherwise opens at 60% × 65% of the screen. Three more rule keys change that for one app: `floatWidth` and `floatHeight` (pixels; 0 or absent on an axis keeps the window's own size) and `floatAtPointer=true` (its top-left corner opens at the pointer, shifted to stay on the screen). To make the Emoji Selector a small popup where you are working:

```ini
org.kde.plasma.emojier\floatWidth=420
org.kde.plasma.emojier\floatHeight=480
org.kde.plasma.emojier\floatAtPointer=true
```

Wayland gives a compositor no text-caret position for other apps, so the pointer is the closest stand-in.

## Safety

An effect that crashes takes the compositor down with it, and every Wayland app goes with it. Krellis loads with that in mind:

- **Meta+Alt+Escape** turns it off at any time and puts windows back at their normal geometry.
- A crash-loop breaker refuses to load the effect after it has taken KWin down twice in a row soon after loading, and sends a notification, so you can still log in.
- The plugin is tied to the exact KWin it was built against. If KWin changed, it refuses to load rather than risk the compositor, and says so in the journal and in a notification. Reinstall (see [After a KWin upgrade](#after-a-kwin-upgrade)).

It has been exercised in a nested KWin and on one real desktop. Hardware input, fractional scaling and unusual monitor layouts have had little testing.

With many windows, Krellis shares painted geometry within each animation frame and skips label work for tiles outside the view or too small to read. Overview labels reuse their rendering scene across zooms, avoiding repeated setup when returning to overview. With the **Hyprland animation profile**, a discrete zoom requests destination sizes once for visible content tiles at the start of the transition. Offscreen, icon-only and background-tab windows retain their buffers. Continuous pinch/pan gestures defer client sizing until release. Available buffers animate directly into their tile, with no cover-cropping; a late client can briefly show rescaled contents. Layout edits and native border resizing keep their normal behavior. Apps continue running; hundreds of windows still have a cost. See the [zoom performance investigation](docs/zoom-performance.md). Long pauses with SVG/Aurorae decorations and an optional Aurorae 6.7.5 cache fix are covered in the [decoration-cache investigation](docs/aurorae-cache-fix-2026-10-30.md).

## Building and testing

The layout model is a pure C++ library with no Qt GUI or KWin dependency, so it builds and tests anywhere:

```sh
cmake -S . -B build-core -G Ninja -DCMAKE_BUILD_TYPE=Debug
cmake --build build-core && ctest --test-dir build-core --output-on-failure
```

The effect and the settings module need the KWin development files (`-DKRELLIS_BUILD_EFFECT=ON`). Scenario scripts in `scenarios/` drive the effect inside a nested KWin that never touches your session; `tools/nested.sh` runs one, and `tools/scenarios.sh [name...]` runs several (or all of them) in parallel. [`AGENTS.md`](AGENTS.md) describes the architecture, the harness, and the many gotchas.

For an isolated zoom benchmark, build the test probe (`cmake --build build --target krellis_paint_probe`), then run `ZOOM_LOAD_COUNTS="25 50 100" tools/scenarios.sh -j 1 -k zoom-load`. It reports frame processing times and frame intervals for quiet Qt windows in one process; this measures neither GPU execution time separately nor real Dolphin/Kitty performance. The normal scenario run uses 25 windows. Run benchmarks without other scenarios in parallel. The `deep-out` diagnostic additionally requires Python’s `dbus` module and verifies a genuinely deep starting camera plus distinct outward steps.

To use real apps, set `ZOOM_LOAD_APP=kitty` or `ZOOM_LOAD_APP=dolphin` with `ZOOM_LOAD_COUNTS=25`. Kitty uses no personal config and runs `sleep`; Dolphin opens an empty temporary directory. Both run inside the isolated compositor. For example: `ZOOM_LOAD_APP=dolphin ZOOM_LOAD_COUNTS=25 tools/scenarios.sh -j 1 -k zoom-load`.

## Credits

Krellis is a **clean-room port** of the behaviour of [DanFessler/trellis](https://github.com/DanFessler/trellis) (infinite-canvas desktop, springs, docking, minimap). It follows that project's semantics and contains none of its code, because the original is under a noncommercial license. Krellis is not affiliated with or endorsed by its author.

## License

[MIT](LICENSE)
