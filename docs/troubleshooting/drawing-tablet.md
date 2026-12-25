# Linux (KDE Plasma): XP-Pen Deco LW native setup (`hid_uclogic`)

**Platform / Scope:** Arch Linux desktop (Linux `7.3.6-arch1-2`, KDE Plasma / KWin `6.8.3` Wayland, `libinput 1.32.0-2`, `libwacom 2.20.1-1`, Xournal++ `1.3.8`; Linux-only chezmoi-managed `~/.config/kcminputrc`, `~/.config/autostart/xppentablet.desktop`, and `~/.config/xournalpp/plugins/TabletShortcuts/`).

## Proprietary `PenTablet` causing stuck or dead keys (2026-12-11)

**Symptom:** With XP-Pen's proprietary Linux app (`PenTablet 4.0.15`, manually installed in `/usr/lib/pentablet/`), random keys would stay permanently pressed or stop working on the physical keyboard.

**Cause:** `PenTablet` detached `usbhid` from USB interface `1-8:1.2` (`28bd:0935`), claimed raw USB via `libusb`, and created four `/dev/uinput` devices including `XP-Pen Mouse` (advertising full keyboard `KEY` bits 1–255). When Express Key macros dropped or mis-ordered `EV_KEY` key-up events (`MyInput::KeyEvent`), modifiers stayed stuck down or regular keys remained logically held on the virtual device in KWin's seat state, causing physical presses of those keys to be ignored.

**Solution:**
1. Stopped `PenTablet` (`pkill -TERM -x PenTablet`) and physically replugged the Deco LW so the kernel's native `hid_uclogic` driver bound interface `1-8:1.2` (note: software `usbreset 28bd:0935` timed out with `device descriptor read/64, error -110` on Deco LW firmware and should be avoided; if interface `1-8:1.2` stays detached after killing `PenTablet` without replugging, rebind via `pkexec sh -c 'echo -n "1-8:1.2" > /sys/bus/usb/drivers/usbhid/bind'`).
2. Mapped `Hanvon Ugee Deco LW Pen` to `DP-2` (`1920×1080`) and flipped it 180° in KWin (saved to `~/.config/kcminputrc`):
   - `OutputUuid=39b89ee7-e8db-420e-8393-32d514aa91a0` (`outputName="DP-2"`)
   - `LeftHanded=true` (for non-display pen tablets where `supportsRotation=false` and `supportsLeftHanded=true`, `LeftHanded=true` provides 180° rotation while `orientationDBus` is ignored).
3. Migrated the 8 Express Key shortcuts from `/usr/lib/pentablet/conf/xppen/config.xml` (`Dec1013`) into `~/.config/kcminputrc` under `[ButtonRebinds][Tablet][Hanvon Ugee Deco LW Pad]` (`0`..`7`) via `kwriteconfig6 --file kcminputrc --notify ...` so KWin's `buttonsrebind` plugin handles them natively without `/dev/uinput` keyboard injection. Because the tablet is rotated 180° (`LeftHanded=true`), the physical order is reversed relative to XP-Pen's `K1`..`K8` (see layout-independent bindings below).
4. Disabled `/etc/xdg/autostart/xppentablet.desktop` by adding `~/.config/autostart/xppentablet.desktop` with `Hidden=true` and running `systemctl --user daemon-reload`.

## Express Key letter shortcuts failing on Russian (`ru`) layout (2026-12-11)

**Symptom:** Switching keyboard layout from `us` to `ru` (`LayoutList=us,ru` in `~/.config/kxkbrc`) broke the `Ctrl+Shift+P/H/E/G` Express Keys, while `1`, `5`, `8` kept working. KWin logged `Could not convert QKeySequence("Ctrl+Shift+E") syms: QList(69) to keycode` (and similarly for `H`, `P`, `G`).

**Cause:** KWin's `ButtonRebindsFilter` calls `Xkb::keycodeFromKeysym()`, which only searches the active layout (`XKB_STATE_LAYOUT_EFFECTIVE`). Latin keysyms do not exist in the Russian keymap, so KWin drops the button event instead of falling back to layout 0.

**Solution:**
1. Replaced the Latin-letter bindings in `~/.config/kcminputrc` under `[ButtonRebinds][Tablet][Hanvon Ugee Deco LW Pad]` with layout- and Caps-Lock-independent function keys (`F1`–`F4` exist identically on both `us` and `ru`, with no conflicts in `~/.config/kglobalshortcutsrc` or Xournal++):
   - `0=Key,1`, `1=Key,8`, `2=Key,5`
   - `3=Key,Ctrl+Shift+F4`, `4=Key,Ctrl+Shift+F4` (Select Region)
   - `5=Key,Ctrl+Shift+F3` (Eraser)
   - `6=Key,Ctrl+Shift+F2` (Highlighter)
   - `7=Key,Ctrl+Shift+F1` (Pen)
2. Added an auto-enabled Xournal++ Lua plugin (`~/.config/xournalpp/plugins/TabletShortcuts/{plugin.ini,main.lua}`) registering `<Control><Shift>F1`..`F4` to `app.changeActionState("select-tool", ...)` for `Tool_pen`, `Tool_highlighter`, `Tool_eraser`, and `Tool_selectRegion`.

**Verification:**
- `hid_uclogic` + `/usr/share/libwacom/xp-pen-deco-l.tablet` exposed `Hanvon Ugee Deco LW Pen` and `Hanvon Ugee Deco LW Pad` (8 buttons `BTN_0`–`BTN_7`); `libinput debug-events` confirmed live proximity, tip, X/Y, tilt, and pressure.
- `systemctl --user list-unit-files | grep -iE 'xppen|pentablet'` returned empty after `daemon-reload` (previously `app-xppentablet@autostart.service`).
- `luac -p ~/.config/xournalpp/plugins/TabletShortcuts/main.lua` passed and `kwriteconfig6 --notify` reloaded KWin's `buttonsrebind` plugin with no warnings.
- User confirmed pen tracking, 180° orientation, reversed button order, and layout-independent Xournal++ Express Keys all work after restarting Xournal++.

**Rollback:** Delete `~/.config/autostart/xppentablet.desktop`, run `systemctl --user daemon-reload`, and start `/usr/lib/pentablet/PenTablet.sh`.

## Focus window under stylus (`tablet-focus`, 2026-12-12)

- **Setup (unmanaged by chezmoi):** Added a lightweight stylus-focus stack so hovering/moving the Deco LW pen automatically focuses the window underneath on KWin Wayland:
  - Python D-Bus/evdev daemon `~/.local/bin/tablet-focus-daemon` running via enabled user service `~/.config/systemd/user/tablet-focus.service` (`active`), reading pen `evdev` coordinates (`BTN_TOOL_PEN`, `ABS_X`/`ABS_Y`) and KWin `InputDevice` properties (`outputName`, `leftHanded`, `inputArea`, `outputArea`) and exposing `local.TabletFocus` (`/TabletFocus` `GetTarget`).
  - KWin script `~/.local/share/kwin/scripts/tablet-focus/` (`Tablet Focus Follows Pen`, `tablet-focusEnabled=true` in `~/.config/kwinrc`), registering global shortcut `TabletFocusUnderPen` (triggered by the daemon via `org.kde.kglobalaccel`) to set `workspace.activeWindow` to the window under the pen (skipping popups, tooltips, and special windows).
- **Verification (2026-12-20):** Confirmed `tablet-focus.service` `active`, `tablet-focusEnabled=true` in `~/.config/kwinrc`, and `TabletFocusUnderPen` registered in `~/.config/kglobalshortcutsrc`.
- **Rollback:** `systemctl --user disable --now tablet-focus.service`, disable `tablet-focus` in KWin Scripts (`tablet-focusEnabled=false`), and remove `~/.local/bin/tablet-focus-daemon`, `~/.config/systemd/user/tablet-focus.service`, and `~/.local/share/kwin/scripts/tablet-focus/`.
