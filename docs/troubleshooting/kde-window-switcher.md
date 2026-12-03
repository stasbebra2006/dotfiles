# Linux (KDE Plasma): Window switcher

**Platform / Scope:** Arch Linux desktop (KDE Plasma Wayland / KWin; unmanaged `~/.config/kwinrc`).

## Recent games appear late in Alt+Tab (2026-11-01)

The user reported that a recently played game appeared far down the window
switcher. The main switcher already defaulted to recent-use order, but
`[TabBox] OrderMinimizedMode=1` placed minimized windows after unminimized
windows. This explains the symptom if the game minimizes when losing focus;
the game's minimization behavior was not independently reproduced.

In `~/.config/kwinrc`, set `OrderMinimizedMode=0` and explicitly set
`SwitchingMode=0` (recent-use order), then reload with:

```sh
qdbus6 org.kde.KWin /KWin org.kde.KWin.reconfigure
```

Verified both saved values with `kreadconfig6`, reviewed the exact two-key
diff, and sent the reload request successfully. Gameplay switching still
needs user verification. Running KWin was 6.8.1 on Wayland, while the
installed package was 6.8.2; no session restart was performed.

`kwinrc` is not managed by chezmoi. The pre-change backup is
`~/.local/state/kwin-switcher-backups/kwinrc-20261101-202645`.
To restore the previous ordering preference, set `OrderMinimizedMode=1`,
delete the explicit `SwitchingMode` key, and reload KWin again.

References: [KDE task switcher documentation](https://docs.kde.org/stable_kf6/en/kwin/kcontrol/kwintabbox/)
and [Plasma 6.8 switcher configuration enums](https://github.com/KDE/kwin/blob/Plasma/6.8/src/tabbox/tabboxconfig.h).
