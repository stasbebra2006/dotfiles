# Troubleshooting

Notes are grouped by platform. Use the dated verification and limitations in
each note before repeating a fix; an unresolved investigation is not a verified
remedy.

## Linux (Arch / KDE Plasma)

| Topic | Scope | Notes |
| --- | --- | --- |
| [CPU power and fan spikes](cpu-power-and-fans.md) | Arch Linux desktop | `performance` profile + disabled BIOS C-states locking idle cores at 5.3 GHz (`balanced` fix) and Spotify XWayland GPU crash fallback (`--ozone-platform=wayland`). |
| [Audio](linux-audio.md) | Arch Linux / PipeWire | HyperX popping investigation (unresolved), EasyEffects `FixBalance` systemd override, and Firefox muted Twitch stream fix. |
| [Gaming](linux-gaming.md) | Arch Linux / KDE Wayland | Steam/Mesa setup, Valheim FPS drops with Night Light, Steam HTTP/2 stalls, Sunshine streaming & stuck virtual key, DualSense Bluetooth `vDS`, Deadlock FOV, Death Stranding DX12 crash, and Fortnite EAC v2 boot setup. |
| [USB wake and suspend](linux-sleep.md) | Arch Linux desktop | Blanket USB wake policy, saved udev rule, verification, and undo; successful suspend remains unconfirmed. |
| [KDE panel](kde-panel.md) | KDE Plasma | Restoring a missing pinned Firefox launcher. |
| [KDE window switcher](kde-window-switcher.md) | KDE Plasma Wayland | Recent-use order and minimized games appearing late in Alt+Tab (`~/.config/kwinrc`). |
| [Drawing tablet (XP-Pen Deco LW)](drawing-tablet.md) | Arch Linux / KDE Wayland | Switching off proprietary `PenTablet` (stuck/dead keys via `uinput`) to native `hid_uclogic` + KWin `LeftHanded` + `ButtonRebinds`. |
| [Tailscale SSH](tailscale-ssh.md) | Arch Linux host ↔ macOS | Enabling Tailscale SSH on the Linux desktop and Linux-only `~/.ssh/config` override for `stasbebra2006-server`. |

## Cross-platform (Linux & macOS)

| Topic | Scope | Notes |
| --- | --- | --- |
| [Neovim and VS Code](../nvim/troubleshooting.md) | Linux & macOS | Editor profiles, highlighting, language servers, notebook Ctrl-u/viewport sync, and wrapped-line `j`/`k` motion. |
| [tmux](tmux.md) | Linux & macOS | Resurrect startup warning, `next-3.9` popup/floating-pane fixes, switcher previews, and centered status bar. |
| [Zsh history](zsh.md) | Linux & macOS *(verified on Arch)* | Repairing NUL-byte corruption in `~/.zsh_history` while preserving valid entries. |

## Android (OnePlus 8 Pro / Termux)

| Topic | Scope | Notes |
| --- | --- | --- |
| [Termux bootstrap and upgrades](termux.md) | Android / OxygenOS 13.1 | First-launch `termux-bootstrap-second-stage.sh` `error=13, Permission denied` on Oplus Android and `dpkg` conffile prompts. Companion to [Android phone setup](../android-phone.md). |
| [Delayed notifications](android-notifications.md) | Android / OxygenOS 13.1 | Telegram ~16-minute reaction delay (`CachedClean` kills, `0channel_silent_*`, `JobInfoSchedulerService`) and Light Doze / `OplusHansManager` `NORMAL`/`REDUCED` FCM deferrals; diagnosis only, fix unapplied. |
| [Hotspot internet delay](android-hotspot.md) | Android ↔ macOS / Tailscale | ~3-minute no-internet delay on hotspot join (`NET_TRANSITION_WAKELOCK`, `com.ses.entitlement.o2`, Qualcomm `OffloadHalHidlImpl` / `5Gband4` DFS, and macOS Tailscale MagicDNS `ServFail` negative-cache poisoning); diagnosis only, fix unapplied. |
| [Battery replacement (Mobileko)](android-battery.md) | Android / OxygenOS 13.1 | Before/after `BLP759` diagnostics: original cell (`67–69%`, 9-day history) vs Mobileko replacement (`3,494 mAh` / `77.5%`, stuck `24.0–24.1 °C` dummy thermistor, `~85 mΩ` impedance, improved 5G steps); under multi-cycle observation. |
| [Blank Google Discover pane](android-discover.md) | Android / OxygenOS 13.1 | Leftmost `-1` swipe shows blank wallpaper/space (`GoogleDiscoverWindow` `ViewRootImpl` stuck at `viewVisibility=8` / `NO_SURFACE` after Athena `subreason=2032` overnight kills and Google App `TNG:Acetone` `overlayVisible=false` desync); diagnosis only, fix unapplied. |

Detailed [research records](research/README.md) retain evidence and experimental
history. Supporting files stay beside their topic; the Linux USB wake rule is in
[`linux-sleep/`](linux-sleep/99-disable-usb-wakeup.rules) and is not installed by
chezmoi.

[All configuration notes](../README.md)
