# Linux (KDE Plasma): XP-Pen Deco LW native setup (`hid_uclogic`)

**Platform / Scope:** Arch Linux desktop (Linux `7.3.6-arch1-2`, KDE Plasma / KWin `6.8.3` Wayland, `libinput 1.32.0-2`, `libwacom 2.20.1-1`; Linux-only chezmoi-managed `~/.config/kcminputrc` and `~/.config/autostart/xppentablet.desktop`).

## Proprietary `PenTablet` causing stuck or dead keys (2026-12-11)

**Symptom:** With XP-Pen's proprietary Linux app (`PenTablet 4.0.15`, manually installed in `/usr/lib/pentablet/`), random keys would stay permanently pressed or stop working on the physical keyboard.

**Cause:** `PenTablet` detached `usbhid` from USB interface `1-8:1.2` (`28bd:0935`), claimed raw USB via `libusb`, and created four `/dev/uinput` devices including `XP-Pen Mouse` (advertising full keyboard `KEY` bits 1–255). When Express Key macros dropped or mis-ordered `EV_KEY` key-up events (`MyInput::KeyEvent`), modifiers stayed stuck down or regular keys remained logically held on the virtual device in KWin's seat state, causing physical presses of those keys to be ignored.

**Solution:**
1. Stopped `PenTablet` (`pkill -TERM -x PenTablet`) and physically replugged the Deco LW so the kernel's native `hid_uclogic` driver bound interface `1-8:1.2` (note: software `usbreset 28bd:0935` timed out with `device descriptor read/64, error -110` on Deco LW firmware and should be avoided; if interface `1-8:1.2` stays detached after killing `PenTablet` without replugging, rebind via `pkexec sh -c 'echo -n "1-8:1.2" > /sys/bus/usb/drivers/usbhid/bind'`).
2. Mapped `Hanvon Ugee Deco LW Pen` to `DP-2` (`1920×1080`) and flipped it 180° in KWin (saved to `~/.config/kcminputrc`):
   - `OutputUuid=39b89ee7-e8db-420e-8393-32d514aa91a0` (`outputName="DP-2"`)
   - `LeftHanded=true` (for non-display pen tablets where `supportsRotation=false` and `supportsLeftHanded=true`, `LeftHanded=true` provides 180° rotation while `orientationDBus` is ignored).
3. Migrated the 8 Express Key shortcuts from `/usr/lib/pentablet/conf/xppen/config.xml` (`Dec1013`) into `~/.config/kcminputrc` under `[ButtonRebinds][Tablet][Hanvon Ugee Deco LW Pad]` (`0`..`7`) via `kwriteconfig6 --file kcminputrc --notify ...` so KWin's `buttonsrebind` plugin handles them natively without `/dev/uinput` keyboard injection. Because the tablet is rotated 180° (`LeftHanded=true`), the physical order is reversed relative to XP-Pen's `K1`..`K8`: `0=Key,1`, `1=Key,8`, `2=Key,5`, `3=Key,Ctrl+Shift+G`, `4=Key,Ctrl+Shift+G`, `5=Key,Ctrl+Shift+E`, `6=Key,Ctrl+Shift+H`, `7=Key,Ctrl+Shift+P`.
4. Disabled `/etc/xdg/autostart/xppentablet.desktop` by adding `~/.config/autostart/xppentablet.desktop` with `Hidden=true` and running `systemctl --user daemon-reload`.

**Verification:**
- `hid_uclogic` + `/usr/share/libwacom/xp-pen-deco-l.tablet` exposed `Hanvon Ugee Deco LW Pen` and `Hanvon Ugee Deco LW Pad` (8 buttons `BTN_0`–`BTN_7`); `libinput debug-events` confirmed live proximity, tip, X/Y, tilt, and pressure.
- User confirmed pen movement and 180° orientation work everywhere after mapping `DP-2` and setting `LeftHanded=true`.
- User confirmed initial `0`–`7` pad buttons were flipped relative to 180° orientation; reversed mappings were written with `kwriteconfig6 --notify` and reloaded live by KWin's `buttonsrebind` plugin with no warnings.
- `systemctl --user list-unit-files | grep -iE 'xppen|pentablet'` returned empty after `daemon-reload` (previously `app-xppentablet@autostart.service`).

**Rollback:** Delete `~/.config/autostart/xppentablet.desktop`, run `systemctl --user daemon-reload`, and start `/usr/lib/pentablet/PenTablet.sh`.
