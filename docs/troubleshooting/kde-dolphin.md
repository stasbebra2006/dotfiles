# Linux (KDE Plasma): Dolphin

**Platform / Scope:** Arch Linux desktop (`linux-cachyos-eac` 7.3.7-2, Plasma 6.8.3, Dolphin 26.08.3, `systemd` 262.2; unmanaged `/etc/fstab` and `~/.config/session/dolphin_dolphin_dolphin`).

## Slow startup from offline CIFS `x-systemd.automount` (2026-12-15)

**Symptom:** Dolphin sometimes stalled for ~19–31 seconds before its window appeared (e.g., 2026-12-13 `18:45:18` and 2026-12-14 `17:57:47`).

**Cause:** `/etc/fstab` configured `//192.168.1.42/Anime` at `/mnt/anime` with `cifs` and `x-systemd.automount`. When `192.168.1.42` was offline (`ip neigh` `FAILED`, `mount error(113)` / `EHOSTUNREACH`), every syscall touching `/mnt/anime` blocked in kernel `autofs` (`D` state) for ~6–7 seconds, with no negative caching across retries. Meanwhile, Dolphin's default session restore kept `file:///mnt/anime` saved as background `Tab Data 0` in `~/.config/session/dolphin_dolphin_dolphin` (opened 2026-12-12 `19:55`), causing each Dolphin launch to trigger 3–5 back-to-back failed automounts before showing the window. Other KDE/system tools (`krunner_recentd`, `plasmashell`, `find`) occasionally hit the same stall.

**Fix:**
- Stopped `mnt-anime.automount` and `mnt-anime.mount`, removed the `/mnt/anime` CIFS entry from `/etc/fstab`, ran `systemctl daemon-reload` and `systemctl reset-failed`, and removed the empty `/mnt/anime` directory (via `pkexec`).
- Removed `file:///mnt/anime` from `~/.config/session/dolphin_dolphin_dolphin`, keeping the `Downloads` tab as `Tab Data 0` (`Tab Count=1`, `Active Tab Index=0`).

**Verification:**
- `findmnt --verify` reported `Success, no errors or warnings detected`.
- `systemctl list-units --all '*anime*'` and `systemctl list-unit-files '*anime*'` returned zero units.
- `stat /mnt/anime` returned `No such file or directory` in 1 ms (previously blocked ~6–7 s in `autofs`).
- `solid-hardware6 list` no longer exposed `/org/kde/fstab///192.168.1.42/Anime:/mnt/anime`.
- If a CIFS share is needed again on a host that is often offline, prefer `noauto,user` or an asynchronous `smb://` bookmark in Dolphin rather than `x-systemd.automount`.
