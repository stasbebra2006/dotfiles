# Android phone SSH, Termux & ADB setup

Verified on macOS (`stanislavs-macbook-air`, `100.94.89.60`) connecting to OnePlus 8 Pro (`oneplus-8-pro`) on 2026-11-25, updated on 2026-12-04, and extended with Arch Linux (`stasbebra2006`) Wireless ADB + battery replacement notes on 2026-12-12.

## Network and SSH connection

- **Device:** OnePlus 8 Pro (`IN2023`, `oneplus-8-pro`, Android 13 / OxygenOS `13.1.0.591(EX01)`, security patch `2024-06-05`, `aarch64 Android`, kernel `4.19.157-perf+`)
- **Tailscale IPv4:** `100.81.30.113`
- **Tailscale MagicDNS:** `oneplus-8-pro.swallow-caiman.ts.net`
- **Termux user / SSH port:** `u0_a360` on port `8022`
- **macOS alias (`~/.ssh/config`, not managed by chezmoi):**
  - `Host phone` -> `HostName 100.81.30.113`, `Port 8022`, `User u0_a360`, `IdentityFile ~/.ssh/id_ed25519`
- **Key auth:** `~/.ssh/id_ed25519.pub` installed in Termux `~/.ssh/authorized_keys` via `ssh-copy-id`.
- **Verification:** `ssh -o BatchMode=yes -o ConnectTimeout=8 phone "whoami; uname -a"` succeeded non-interactively and returned `u0_a360` and `Linux localhost 4.19.157-perf+ #1 SMP PREEMPT Sat Oct 11 17:02:28 CST 2025 aarch64 Android`.

## Phone apps and Termux packages

- **F-Droid source (`f-droid.org`, matching signing keys):**
  - `Termux` (`com.termux`, `0.118.3`)
  - `Termux:API` (`com.termux.api`) — installed and verified (`termux-notification` and `termux-battery-status` succeeded)
  - Keep Termux and add-ons on F-Droid; do not mix F-Droid, GitHub Releases, and Google Play APKs. (`Termux:GUI` was removed.)
- **GitHub Releases (rootless IMS unlock):**
  - `Shizuku` (`v13.6.0`, `moe.shizuku.privileged.api`)
  - `Pixel IMS` (`1.4.0`, `dev.bluehouse.enablevolte`)
- **Tailscale** installed, signed into the same tailnet (`stasbebra2006@`), VPN enabled.
- **Battery optimization:** `Termux`, `Termux:API`, and `Tailscale` all set to **Unrestricted**.
- **Developer options:** **Disable permission monitoring** is enabled (required on OxygenOS for `adb shell pm grant` and Shizuku).
- **Termux packages & setup completed:**
  - `pkg update && pkg upgrade -y`
  - `pkg install openssh termux-api android-tools -y` (`adb` `37.0.0p1-android-tools`)
  - `termux-setup-storage`, `passwd`, `termux-wake-lock`, `sshd`
  - `~/.bashrc` auto-starts `termux-wake-lock` and `sshd` when `pgrep -x sshd` is not running (Termux `/etc/profile` sources `~/.bashrc` on interactive login shells).

## Current capability status

- **Level 1 (Files & Linux via SSH):** Active and verified (`ssh phone`); shared storage is available under `~/storage/shared`.
- **Level 2 (`Termux:API` OS & hardware commands):** Active and verified (`termux-notification` delivered on-screen; `termux-battery-status` returned live JSON telemetry).
- **`sshd` auto-start:** Configured in Termux `~/.bashrc` so opening Termux starts `termux-wake-lock` and `sshd` automatically; `Termux:Boot` is not installed, so after a phone reboot tap Termux once to bring `sshd` back up.
- **Level 3 (Wireless ADB / UI & app control):** Active and verified.
  - *Termux local ADB:* `android-tools` paired locally (`guid=adb-54a5bca2-b4P6q3`); from macOS on shared Wi-Fi, discover port with `dns-sd -t 2 -L adb-54a5bca2-b4P6q3 _adb-tls-connect._tcp local.` and run `ssh phone "adb connect 100.81.30.113:<port>"`.
  - *Arch Linux (`stasbebra2006`) direct ADB (2026-12-12):* Official Google Android SDK Platform-Tools (`37.0.3-16887417`) installed to `~/.local/share/android/platform-tools` and symlinked into `~/.local/bin/{adb,fastboot}`. Paired directly with Wireless debugging (`guid=adb-54a5bca2-BFdkVq`, rotated after `0%` shutdown); native mDNS auto-connects on shared Wi-Fi whenever Wireless debugging is toggled on (re-enabling is required after phone reboots). Also installed portable Temurin JDK 17 + `build-tools;34.0.0` + `platforms;android-33` under `~/.local/share/android/` for building lightweight local APKs (`RealBattery`).
  - *Security choice:* `adb tcpip 5555` is intentionally avoided so unauthenticated TCP ADB is not exposed on shared or university Wi-Fi.

## O2.CZ VoLTE and VoWiFi (Shizuku + Pixel IMS)

OnePlus firmware disables VoLTE/VoWiFi (`carrier_volte_available_bool=false`) for `O2.CZ` on `IN2023` even though the O2 LTE tower advertises VoPS support (`mVopsSupport=2`).

- **Start Shizuku server over ADB:**
  - `pm_path=$(pm path moe.shizuku.privileged.api) && apk_path=${pm_path#package:} && $(dirname "$apk_path")/lib/*/libshizuku.so`
- **Grant Shizuku permission to Pixel IMS:**
  - `pm grant dev.bluehouse.enablevolte moe.shizuku.manager.permission.API_V23` (requires **Disable permission monitoring** enabled in Developer options)
- **Applied config (2026-11-26):** Enabled **Enable VoLTE**, **Enable VoWiFi**, and **Persist settings across reboots** for **SIM 1 (`O2.CZ`, `Phone Id = 0`)**. SIM 2 (`Vodafone UA` roaming on `Vodafone CZ`, `Phone Id = 1`, `mVopsSupport=3`, DSDS) was left disabled.
- **Verification:** `dumpsys carrier_config` confirmed `carrier_volte_available_bool = true` and `carrier_wfc_ims_available_bool = true` on `Phone Id = 0`; Pixel IMS UI confirmed `IMS Status for SIM1 (SIM 1): Registered` (in-call 4G retention during a live voice call is still pending a live call check).

## Applied system settings & device baseline (2026-11-26)

- **Applied global settings:** `private_dns_mode=opportunistic` (`private_dns_specifier` cleared), `wifi_scan_always_enabled=0`, `ble_scan_always_enabled=0`, and `0.5` for `window_animation_scale`, `transition_animation_scale`, and `animator_duration_scale`.
- **Storage & apps:** `34 GiB` free (`67%` used) and `76` third-party apps after cache trim, Telegram cache clear, and removing 98 unused apps.
- **Battery health history:** Original 2020 cell measured ~67–69% (`3,109 mAh` on 2026-11-26; `3,028–3,050 mAh` on 2026-12-12 vs `4,510 mAh` design) and degraded sharply in winter cold. Replaced at Mobileko on 2026-12-12; full `0% → 100%` characterization on 2026-12-13 confirmed a strong **`~4,130–4,200 mAh` (~92–93%)** physical cell paired with an aftermarket BMS (`batt_fcc=3,437 mAh`, `batt_soh=89%`, `batt_cc=0`, stuck `24.0–24.1 °C` dummy resistor); custom `RealBattery` (`cz.stas.realbattery`) app installed to display real % in the status bar — see [battery replacement diagnostics](troubleshooting/android-battery.md).

## Troubleshooting and verified fixes

- **Tailscale + Android strict Private DNS breaks internet:** Setting `private_dns_mode=hostname` (e.g. `dns.adguard-dns.com`) causes `PrivateDnsBroken` on Tailscale `tun1` (`100.100.100.100`) and breaks DNS resolution. Fix: keep `private_dns_mode=opportunistic` and delete `private_dns_specifier`; configure custom DNS (such as AdGuard) in Tailscale Admin Console instead. Verified `NO_PRIVATE_DNS_ERROR` and `curl -sI https://example.com` -> `HTTP/2 200`.
- **`adb install -r` hangs on large APKs while dozing:** Streamed `adb install -r` stalled on 32 MB `pixelims.apk` over local Wireless ADB. Fix: push first and install locally (`adb push <apk> /data/local/tmp/app.apk && adb shell pm install -r /data/local/tmp/app.apk`). Verified `Success` at `169.5 MB/s`.
- **`adb shell pm grant` fails with `SecurityException` (`GRANT_RUNTIME_PERMISSIONS`):** OxygenOS blocks shell UID 2000 from granting runtime permissions until **Disable permission monitoring** is turned on in Developer options. Verified `granted=true` afterward.
- **`adb shell pm trim-caches 999G` hangs after freeing space:** Reclaimed ~3.8 GiB immediately (`3.5 GiB -> 7.3 GiB` free), then hung waiting on the binder completion callback. Check live `df -h /data` and cancel if it does not return promptly.
- **Storage symlink & toybox `sort` quirks:** `/sdcard` and `~/storage/shared` are symlinks (`du`/`find` return `0`/empty without a trailing slash; use `/storage/emulated/0/`), and Android toybox `sort` rejects `-h` (use `du -k | sort -nr`).
- **Kyivstar (`25503`) SIM stuck on `No services` in Czechia (`EF_FPLMN` stale forbidden list, 2026-12-22):** SIM loaded cleanly (`gsm.sim.state=LOADED`, IMSI `255030...`), but auto-selection failed and fell back to emergency-only camping on experimental `901-56` (`EARFCN 5225`) because all three Czech PLMNs (`23001` T-Mobile CZ, `23002` O2 CZ, `23003` Vodafone CZ) were stored as `(Forbidden)` in the SIM's non-volatile `EF_FPLMN` list. Fix: disable **Auto select** under **Settings → Mobile network → SIM2 → Carrier**, manually register once on each forbidden Czech network (`T-Mobile CZ 4G`, `O2 - CZ 4G`, `Vodafone CZ 4G`) to clear `23001`, `23002`, and `23003` from `EF_FPLMN` on the SIM per 3GPP TS 23.122, then re-enable **Auto select**. Verified a follow-up scan showed zero `(Forbidden)` Czech networks (`4G` and `2G` all clear) and automatic mode held `mVoiceRegState=0(IN_SERVICE)` / `mDataRegState=0(IN_SERVICE)` (`isManualNetworkSelection=false`).
- **Open investigations (2026-12-03–2026-12-13):**
  - [Battery replacement (Mobileko) — before/after diagnostics](troubleshooting/android-battery.md) — original cell baseline (`67–69%`) vs Mobileko replacement (`~4,130–4,200 mAh` real cell / `+33–35%`, miscalibrated aftermarket BMS `batt_fcc=3,437 mAh` / `batt_soh=89%` / `batt_cc=0`, stuck `24.0–24.1 °C` dummy thermistor, custom `RealBattery` status-bar indicator).
  - [Delayed notifications (Telegram & Doze/FCM)](troubleshooting/android-notifications.md) — OxygenOS `CachedClean` kills, `0channel_silent_*`, Light Doze `NORMAL`/`REDUCED` push deferrals, and `OplusHansManager`.
  - [Hotspot ~3-minute internet delay](troubleshooting/android-hotspot.md) — `NET_TRANSITION_WAKELOCK` + `com.ses.entitlement.o2`, Qualcomm `OffloadHalHidlImpl` / `5Gband4` DFS, and macOS Tailscale MagicDNS `ServFail` negative-cache poisoning.
  - [Blank Google Discover (`-1`) home screen pane](troubleshooting/android-discover.md) — `GoogleDiscoverWindow` `ViewRootImpl` stuck at `viewVisibility=8` (`NO_SURFACE`) after OxygenOS Athena `subreason=2032` overnight kills and Google App `TNG:Acetone` (`overlayVisible=false`) desync against `OplusLauncher`.

## Next ideas

- **One-tap Home screen ADB reconnect icon (`Termux:Widget`):** Install `Termux:Widget` from F-Droid and add a `~/.shortcuts/` script that discovers/reconnects local Wireless ADB (and starts `sshd` / Shizuku if down) in a single tap.
- **System-wide AdGuard DNS via Tailscale:** Configure AdGuard DNS (`94.140.14.14` / `94.140.15.15`, or DoH) in **Tailscale Admin Console -> DNS** so both phone and Mac get ad/tracker blocking without triggering Android's `PrivateDnsBroken` conflict on `tun1`.
- **Rootless Shizuku apps:** `ShizuWall` (per-app firewall alongside Tailscale without consuming the VPN slot), `Canta` (safe GUI system debloater with restore), `App Ops` (granular hidden permission/wake-lock controls), `Ambient Music Mod` (offline Pixel-style lock-screen song ID), and `DarQ` (selective per-app dark mode).
- **Mac / Arch <-> Phone Tailscale workflows:**
  - Sync underground/unreleased tracks straight into `/sdcard/Music` for **Spotify Local Files**.
  - Mac <-> Phone clipboard (`pbpaste` <-> `termux-clipboard-set`) and quick `scp` file-drop aliases.
  - Offload large `/sdcard/DCIM/Camera` videos (~25 GiB) to Mac/Arch over Tailscale via `rsync`.
  - Send `termux-notification` pings when long builds, downloads, or `BI-ML1` runs finish.
  - Poll `termux-battery-status` for an 80% charge alert to preserve the ~69%-health battery.
  - `Termux:Widget` remote shortcuts (Wake-on-LAN for Arch, lock Mac) and mobile `tmux` access.
  - Wireless `scrcpy` from macOS (`scrcpy --turn-screen-off --stay-awake`) for keyboard/trackpad phone control.

## Secrets boundary

- No passwords or private keys are stored in chezmoi. Keep `~/.ssh/id_ed25519` and Termux password outside Git.
