# Steam gaming on Arch Linux

**Platform / Scope:** Arch Linux desktop (KDE Plasma Wayland, Steam, Epic Games / EAC v2, Mesa RADV, Sunshine, DualSense).

## Setup on 2026-10-24

Machine: KDE Plasma Wayland, Intel Core i5-14600KF, AMD Radeon RX 9060 XT,
32 GB RAM. The Linux filesystem is ext4.

Steam was absent, `multilib` was disabled, and only the 64-bit Mesa/RADV
graphics libraries were installed. Steam needs the corresponding 32-bit
libraries as well.

Enabled only the stable `multilib` block in `/etc/pacman.conf`:

```ini
[multilib]
Include = /etc/pacman.d/mirrorlist
```

Original configuration backup:
`/etc/pacman.conf.before-steam-20261024T222707`.

Installed using a full update to avoid a partial Arch upgrade:

```sh
sudo pacman -Syu --needed lib32-mesa lib32-vulkan-radeon steam ntsync-autoload
```

The transaction completed successfully, including initramfs generation and
Secure Boot signing. Installed versions include Steam `1.0.0.87-3`, Mesa/RADV
`26.2.5-1` in both architectures, and Linux `7.2.11.arch1-1`. Steam's
dependencies include controller udev rules (`steam-devices`) and the 32-bit
Vulkan loader. Steam supplies Proton; a separate Wine installation is not
required for this setup.

## Verification and reboot

- `pacman -Qk steam steam-devices lib32-mesa lib32-vulkan-radeon ntsync-autoload`
  reported no missing files.
- `ldd /usr/lib32/libvulkan_radeon.so` resolved every dependency.
- `vulkaninfo --summary` detected the RX 9060 XT using Mesa RADV 26.2.5.
  The pre-existing RADV "not a conformant Vulkan implementation" warning was
  still printed; this check establishes device discovery, not game rendering.
- Kernel and initramfs files were present and non-empty after the update.
- No official repository updates remained immediately after the transaction.

Reboot before playing: the session was still running `7.2.9-arch1-1`, and
`/dev/ntsync` was not yet present. `ntsync-autoload` is installed for subsequent
boots. Do not infer that the new kernel or NTSync has been tested until reboot.

Steam was launched detached from the agent using:

```sh
systemd-run --user --collect --unit=steam-setup-20261024 /usr/bin/steam
```

Its initial client download and update completed. Steam reported that its
requirements were satisfied, the user service remained active, and both Steam
and `steamwebhelper` were running. `xprop` confirmed a Steam window titled
`Sign in to Steam`. Account sign-in was left to the user.

## Games

- Valheim has a native Linux build. Start with Steam's default installation.
- Deadlock uses Proton. Start with Steam's selected compatibility tool; use the
  game's Properties > Compatibility to try Proton Experimental if needed.
- Valheim's native Linux/Vulkan build was confirmed running on 2026-10-26.
  Deadlock gameplay has not been verified in these notes.

## Valheim FPS drop with Night Light (2026-10-26)

On Plasma/KWin 6.8.1, Linux 7.2.11, Mesa 26.2.5, and Valheim 1.0.20,
gameplay dropped to roughly 47–60 FPS while opening any game UI, including
a chest, restored approximately 165 FPS. DP-2 remained at 164.83 Hz;
VSync was disabled and the saved FPS limit was unlimited. GPU utilization
during a ten-second gameplay sample was mostly 36–49%, at 57°C.

The user confirmed that turning off Night Light removed the FPS drop.
This resembles [KDE bug 527766](https://bugs.kde.org/show_bug.cgi?id=527766),
which reports a fullscreen performance regression with Night Light and
the display's efficiency preference. Its internal cause has not been
independently established on this machine.

With permission, changed only the main display's preference:

```sh
kscreen-doctor output.DP-2.colorPowerTradeoff.preferAccuracy
```

Verified the live preference and the single-field persisted configuration
diff. Both monitors retained their modes, positions, scale, rotation,
priority, and brightness. The secondary HDMI-A-1 display still uses
`PreferEfficiency`. The user subsequently confirmed gameplay was good.
At the follow-up check, Night Light was still inhibited (`running: false`);
the preference change with Night Light actively running remains unverified.

The unmanaged `~/.config/kwinoutputconfig.json` was backed up to
`~/.local/state/kde-display-backups/kwinoutputconfig-20261026-150604.json`.
To restore just the previous preference, use
`kscreen-doctor output.DP-2.colorPowerTradeoff.preferEfficiency`.
*(Update `2026-12-21`: `DP-2` was restored to `PreferEfficiency` on KWin `6.8.3` / Linux `7.3.7` / Mesa `26.3.1` to re-enable Direct Scanout with hardware `GAMMA_LUT` for Night Light; see the `2026-12-21` Deadlock update below.)*

## Steam download stalls over HTTP/2 (2026-11-05)

On Steam client `1792618285` over wired Ethernet (`enp6s0`, IPv4-only), game
updates such as Deadlock (`AppID 1422450`) initially burst to 433–985 Mbps in
`~/.local/share/Steam/logs/content_log.txt` and then collapsed to
0.004–0.017 Mbps after roughly 60 seconds.

Logs and `ss -tinp` showed two contributing behaviors:

- Steam enabled `HTTP/2 available` against `cache1`–`cache12-vie1.steamcontent.com`.
  Eight of the nine CDN connections went idle and closed while the single
  remaining TCP socket (`146.66.155.8:443`) stalled with `rto:8196`,
  `rtt:1725.11` (versus a 15 ms ICMP ping), `cwnd:4`, and `rcv_ooopack:349`.
  By contrast, sessions that used `cache*-fra1.steamcontent.com` sustained
  1,404–1,497 Mbps.
- `~/.local/share/Steam/logs/connection_log.txt` attempted an IPv6 HTTP probe
  on startup (`ipv6check-http.steamserver.net`, likely triggered by
  `tailscale0`'s ULA address while `enp6s0` has no global IPv6), timed out
  after ~65 seconds, and logged `IPv6 Connectivity state has changed,
  downgrading to ipv4-only` mid-download.

Created the unmanaged `~/.local/share/Steam/steam_dev.cfg`:

```ini
@nClientDownloadEnableHTTP2PlatformLinux 0
@fDownloadRateImprovementToAddAnotherConnection 1.0
@nClientEnableIPv6ForHTTPPlatformLinux 0
```

Verified the ConVar names and defaults (`1.2` for
`@fDownloadRateImprovementToAddAnotherConnection`) against
`~/.local/share/Steam/ubuntu12_32/steamclient.so`. Steam was not running when
the file was written; confirming that `HTTP/2 available` and the IPv6 HTTP
timeout no longer occur in `content_log.txt` and `connection_log.txt` requires
the next Steam launch and download. To revert, remove
`~/.local/share/Steam/steam_dev.cfg` and restart Steam.

## Sunshine streaming to an M4 Mac over LAN (2026-11-10)

Installed the official native Arch package `sunshine 2026.914.233613-1`
from [LizardByte's stable repository](https://github.com/LizardByte/pacman-repo).
Verified its SHA-256 against both the repository database and GitHub asset
metadata before installation. Only the missing dependencies `libmfx` and
`miniupnpc` were installed; the existing Arch repositories were not refreshed
or upgraded. Added the stable `lizardbyte` repository to `/etc/pacman.conf`
for future regular `pacman -Syu` updates. Configuration backup:
`/etc/pacman.conf.before-sunshine-20261110`.

The live, currently unmanaged `~/.config/sunshine/sunshine.conf` selects:

```ini
capture = kwin
encoder = vaapi
adapter_name = /dev/dri/renderD128
output_name = DP-2
upnp = disabled
```

The user service `app-dev.lizardbyte.app.Sunshine.service` is enabled for
desktop login. Startup probes successfully captured DP-2 through KWin and
PipeWire DMA-BUF buffers and detected H.264, HEVC, and AV1 VA-API encoders on
the RX 9060 XT with Mesa 26.2.6 and Linux 7.2.14. `pacman -Qk sunshine`
reported 127 files with none missing. The desktop's existing display layout
was retained: DP-2 is 1920x1080 at 164.83 Hz. Selecting a larger Moonlight
resolution alone cannot create a native Retina-resolution source; a virtual
display or another source-display arrangement is a subsequent setup step.

Initial automatic discovery failed with `Failed to create client: Daemon
not running` because Avahi was installed but stopped. Enabled and started
`avahi-daemon.service`, then restarted Sunshine. Verified the log message
`Avahi service stasbebra2006 successfully established` and resolved
`_nvstream._tcp` on `enp6s0` to `192.168.1.39:47989`. The Ethernet link reports
2500 Mbps; the M4 Mac will use Wi-Fi. This does not measure Wi-Fi throughput
or latency.

The setup page returned HTTP 200 at `https://192.168.1.39:47990/`; it uses
Sunshine's self-signed certificate. Creating the web account, pairing the
Mac, and testing actual gameplay, audio, controls, latency, and quality
remain pending. Keep the `Desktop` and `Steam Big Picture` entries. Removed
the supplied `Low Res Desktop` X11/xrandr example because its hard-coded
HDMI-1 modes do not describe this Wayland session; original app list:
`~/.config/sunshine/apps.json.initial-20261110`.

To stop automatic streaming-host startup, run
`systemctl --user disable --now app-dev.lizardbyte.app.Sunshine.service`.
If removing Sunshine later, its live configuration and the added repository
are separate state; preserve credentials and pairing data unless deletion
is intended. Avahi is shared system infrastructure, so check other uses
before disabling it.

### Stability & FPS tuning (2026-11-19)

Live host setup now uses Sunveil hooks (`~/.config/sunshine/hooks/stream-start.sh` /
`stream-end.sh`, `DISABLE_PHYSICAL=true`) with `krfb-virtualmonitor` creating
`Virtual-sunshine-vm` at native `2560x1664@60` (`output_name = Virtual-sunshine-vm`)
while disabling `DP-2` and `HDMI-A-1`.

- **Symptom:** Streaming *Red Dead Redemption 2* (`2560x1664@60`, HEVC VA-API) to the
  M4 MacBook Air (Moonlight `6.2.0` over 5 GHz Wi-Fi 6 Ch 56 160 MHz DFS) felt choppy:
  host sent `42–55 FPS` (`50.9 FPS` avg, `17.4%` frames `>25 ms`, `10%` `>33.3 ms`,
  `1%` low `26.5 FPS`), Moonlight dropped `1.4–2.4%` frames to client jitter even at
  `0%` network loss, and burst freezes dropped `583` frames (`196` unrecoverable) in a
  single session.
- **Causes:**
  1. *Host FPS drops:* RDR2 `vSync = 1` + `amdgpu` in `0 BOOTUP_DEFAULT` trapped the
     RX 9060 XT at `~1,790 MHz` (`72–76 W`, `74–86%` busy); frames slightly over
     `16.67 ms` stalled to `33.3 ms`, keeping average GPU load below boost threshold.
  2. *150 Mbps bursts & missing FEC:* `150 Mbps` produced ~218-packet P-frames that
     truncated at `151+0 < 181` during macOS off-channel Wi-Fi scans and triggered
     Sunshine `Skipping FEC for abnormally large encoded frame (needed 5–9 FEC blocks)`
     warnings (with no RFI support on AMD VA-API, each loss cascaded into huge IDR frames).
  3. *Client pacing & Wi-Fi/BT coex:* Moonlight defaulted to `Vulkan (libplacebo)` +
     `framepacing = 0` (`7.7–12.8 ms` queue delay, `40%` Moonlight CPU, `26%` M4 GPU),
     and macOS Bluetooth (`HyperX Cloud III S Wireless` on shared `BCM_4388C2` radio) +
     AWDL caused a 32 s `btDurAir` `32%` airtime storm (`24/50` beacons received).
- **Solution:** Disabled RDR2 in-game `vSync` (`vSync = 0`); in Moonlight set
  **Bitrate = `60 Mbps`**, **Frame Pacing = On**, and **Renderer = `Metal`**
  (`VideoToolbox (Metal)`). No `gamemode` or `lact` install was needed once VSync was off.
- **Verification (2026-11-19 live dual-end test):**
  - *Host (15 s `enp6s0` burst trace):* **`900/900` frames (`60.00 FPS`, every second `60`)**,
    `0` frames `>33.3 ms` (`max 27.5 ms`), `92` median / `141` max pkts/frame, `0` Sunshine
    warnings; RX 9060 XT boosted to **`3,184 MHz` avg (`3,220 MHz` max)** at `155 W`,
    `91%` avg / `97%` max busy, `83°C` junction; host processing dropped `5.3 -> 2.5 ms` avg
    (`33.3 -> 7.1 ms` max).
  - *Client & Wi-Fi (13 s concurrent):* `65.0 Mbps` RX, `0` UDP buffer drops, `0` Moonlight
    unrecoverable frames, `260/260` pings (`0.0%` loss, `p50 4.33 ms`, `p99 8.15 ms`,
    `max 12.08 ms`); Moonlight queue/render dropped `7.69/0.66 ms -> 0.02/0.09 ms`, M4 GPU
    `26% -> 14%`, Moonlight CPU `40% -> 28%`.
- **AV1 vs. HEVC FEC skip findings (`2026-12-07`, `sunshine 2026.914.233613-1`, upgraded to `2026.914.233613-3` by `2026-12-20`, Mesa `26.3.1-arch1.3`, Plasma/KWin `6.8.3`):**
  - *Symptom:* Streaming RDR2 with Moonlight on `AV1` (`~71 Mbps`) logged **44** `Warning: Skipping FEC for abnormally large encoded frame (needed 5–9 FEC blocks)` warnings in ~15 min (`enp6s0` TX spiking to `94–100.6 Mbps`, `~8,500–8,900 pps`), despite a clean LAN link (`25/25` pings to `192.168.1.34`, `0%` loss, `4.50 ms` avg / `6.92 ms` max RTT, `0` NIC/UDP drops, `0` PipeWire XRUNs).
  - *Cause (verified in `/usr/bin/sunshine` + journal logs):* For AMD Mesa VA-API, Sunshine's hardcoded codec check (`AV_CODEC_ID_AV1` whitelist override) forces **`VBR` with single-frame VBV** on `av1_vaapi` (whereas `hevc_vaapi` uses **`CBR` with standard VBV**). Single-pass AMD VCN AV1 VBR overshoots the `~148 KB` frame budget by `2×–4×` on complex scenes, exceeding Moonlight's hard 4-FEC-block protocol cap (`~270 KB` at `20%` FEC), while `~20%` FEC + headers + Opus already puts steady `71 Mbps` video at `~90 Mbps` on the wire.
  - *Solution & verification:* User switched Moonlight back to **`HEVC`** (`60 Mbps` slider; Sunshine logged `hevc_vaapi`, `CBR rate control with standard VBV size`, `46,988,000 bps`). Over a subsequent ~110-minute session (`22:43:18–00:33:04`), `Skipping FEC` dropped to **3 total** (`needed 5 FEC blocks`).
- **RDR2 `system.xml` sharpness/latency polish (`2026-12-09`):** Kept the high-visuals 60 FPS Ultra/High Vulkan profile intact in `/mnt/games/SteamLibrary/steamapps/compatdata/1174180/pfx/drive_c/users/steamuser/Documents/Rockstar Games/Red Dead Redemption 2/Settings/system.xml` (backup: `~/.local/state/rdr2-backups/system.xml.20261209.bak`), updating `taa` `High -> Medium` (less motion blur) and `tripleBuffered` `true -> false` (unneeded with `vSync = 0`). An initial edit also changed `anisotropicFiltering` `4 -> 16`, which is out of range because RDR2 uses a `0–4` enum index (`0`=Off, `1`=2x, `2`=4x, `3`=8x, `4`=16x; confirmed by `value="3"` in the original game-generated `system.xml.bak-20261207`); reverted `anisotropicFiltering` back to `4` (16x) and verified valid XML, CRLF preserved (`lf_only=0`), and exact 2-line diff against `system.xml.20261209.bak`. Also restored Moonlight on macOS (`com.moonlight-stream.Moonlight.plist`) from `45 Mbps` (`autoadjustbitrate = true`) back to `60 Mbps` (`autoadjustbitrate = false`).
- **MacBook Retina HiDPI desktop scaling (`2026-12-24`):** Set `EXTRA_VM_KSCREEN=("output.VM.scale.1.75")` in `~/.config/sunshine/hooks/sunveil.conf` (and applied live via `kscreen-doctor output.Virtual-sunshine-vm.scale.1.75`). `Virtual-sunshine-vm` now presents `1463×951` logical (matching macOS default `1470×956` on the 13.6" M4 MacBook Air) while keeping full `2560×1664@60` physical capture. Verified via `DISPLAY=:0 xrandr` that XWayland (`[Xwayland] Scale=1` in `~/.config/kwinrc`) still exposes native `2560×1664` to Proton games, and physical monitors (`DP-2`, `HDMI-A-1`) remain at `Scale: 1`.

### Stuck key on Sunshine virtual keyboard after disconnect (2026-11-19)

- **Symptom:** A key behaved as continuously held on the host desktop (KDE Plasma Wayland, Linux `7.2.14-arch1-1`, `sunshine 2026.914.233613-1`), while all physical keyboards/mice reported no keys pressed.
- **Cause:** Querying `EVIOCGKEY` across `/dev/input/event*` showed `KEY_TAB` (keycode `15`) stuck pressed on Sunshine's `/dev/uinput` virtual keyboard (`libvirtualhid Keyboard`, `/dev/input/event265`), left held after a Moonlight client disconnect (`CLIENT DISCONNECTED` in Sunshine's journal).
- **Solution:** Restart Sunshine to drop and reset its virtual HID devices:
  ```sh
  systemctl --user restart app-dev.lizardbyte.app.Sunshine.service
  ```
- **Verification:** Confirmed `app-dev.lizardbyte.app.Sunshine.service` returned `active`, the stale `libvirtualhid Keyboard` device was cleared, and `EVIOCGKEY` across all `/dev/input/event*` devices reported no pressed keys.

## DualSense wireless features over Bluetooth via vDS (updated 2026-12-20)

**Current state (2026-12-20):** **Active (`vds 0.4.0_rc1.dirty-4` installed; `vds_hcd` DKMS built/loaded on `7.3.6-arch1-2`)**:
- `vdsd.service` is `enabled` and `active`; `vds_hcd` is loaded (`/dev/vds0`–`/dev/vds3` connected).
- `/etc/systemd/system/bluetooth.service.d/override.conf` is in place (`ExecStart=/usr/lib/bluetooth/bluetoothd --noplugin=input`), and `bluetooth.service` is running with `--noplugin=input`.
- WirePlumber config remains in place at `~/.config/wireplumber/wireplumber.conf.d/99-vds-dualsense-wireplumber.conf`: `HyperX Cloud III S Wireless Analog Stereo` / `Mono` remain desktop default sink/source (when not streaming over Sunshine), and `Wireless Controller` (`Direct__Direct__sink`) is live at `[vol: 1.00]` with 4 channels (`FL, FR, RL, RR`, `channelmix.upmix=false`, `channelmix.mix-lfe=false`).
- Controller `A0:FA:9C:62:2D:FA` verified connected over Bluetooth via `vds_hcd` as virtual USB `054c:0ce6` (`/dev/hidraw14`, `uaccess` `rw`), and verified live in RDR2 (`2026-12-13`, see RDR2 section below).

**GE-Proton for Death Stranding Director's Cut (`AppID 1850570`):**
- Valve `Proton - Experimental` (`11.0`) lacks the `proton-ds5-haptic` audio/speaker patch stack (`winepulse.so`/`mmdevapi.dll`), so audio haptics do not work there (confirmed upstream in `ge-proton#778`).
- Installed `GE-Proton11-12-x86_64` (verified via `GE-Proton11-12-x86_64.sha512sum`) to `~/.local/share/Steam/compatibilitytools.d/GE-Proton11-12-x86_64`. For AppID `1850570`, `GE-Proton11-12` automatically sets `PROTON_DEATH_STRANDING_CONTROLLER_EFFECTS=1` and `PROTON_DEATH_STRANDING_FORCE_ENVIRONMENT_EFFECTS=1` and handles PipeWire UCM `Direct` / `HiFi` split sinks cleanly. Set **Force compatibility tool -> `GE-Proton11-12-x86_64`** and **Controller -> `Disable Steam Input`** after restarting Steam.

**Symptom (initial Bluetooth setup):** In games like *Sifu* (using PlayStation PC SDK / `libScePad.dll`), native DualSense features (adaptive triggers, HD haptics, and PlayStation button glyphs) only work over USB; over standard Bluetooth, the SDK discards them.

**Cause:** `libScePad.dll` enforces USB HID report sizes (`InputReportByteLength == 64`, `OutputReportByteLength == 48`, Feature Report `0x20`), whereas standard Bluetooth uses 78-byte reports and lacks USB audio endpoints (`snd-usb-audio`).

**vDS setup (when active):** `vDS` (`hurryman2212/vds`, built at `~/.local/src/vds`) uses `vds_hcd.ko` to present DualSense `a0:fa:9c:62:2d:fa` (`054c:0ce6`) as a virtual USB controller with a 4-channel (`FL, FR, RL, RR`) audio sink under PipeWire (`99-vds-dualsense-wireplumber.conf`), while keeping desktop audio on `HyperX Cloud III S Wireless`.

**Rumble & Steam Input findings (2026-11-12):**
- **Missing vibration with `libScePad` (`flags0=0x01`):** Across 155 captured Sifu HID output reports in `/var/log/vdsd.log`, Sifu sent `flags0=0x01 flags1=0x40 light_flags=0x00` with `rumble_l=255` (55 reports), `rumble_l=178` (23 reports), or `0` (77 reports) and **`rumble_r=0` on every report** (`0` non-zero `rumble_r` reports). DualSense firmware `0x0110002a` ignored `flags0=0x01` (both over vDS Bluetooth and on wired USB `/dev/hidraw13`) unless bit 1 (`use_rumble_not_haptics`, `flags0=0x03`) or `COMPATIBLE_VIBRATION2` (`flags0=0x02 light_flags=0x04`, used by Linux `hid-playstation` `EV_FF`) was set.
- **Local vDS patch:** Initially patched `src/vds_protocol.cc` (`vds 0.4.0_rc1.dirty-2`) to force bit 1 whenever compatible rumble had a nonzero motor value (`dist/ArchLinux/vds-0.4.0_rc1.dirty-2-x86_64.pkg.tar.zst` vs. upstream `vds-0.4.0_rc1-1-x86_64.pkg.tar.zst`). See below for the `0.4.0_rc1.dirty-3` audio-haptics gate.
- **Death Stranding faint haptics & legacy-rumble regression (2026-11-13..2026-11-14):**
  - *Symptom:* *DEATH STRANDING DIRECTOR'S CUT* (`1850570`) audio haptics over Bluetooth initially felt faint, and after manually raising the sink volume to `1.00`, gameplay still reverted to deep/left-heavy, shallow/right DS4-style rumble.
  - *Cause:* (1) WirePlumber defaulted the virtual DualSense sink to `0.40` (`0.064` linear gain / `-24 dB`). (2) A 6-second live capture (`vdsctl trace on --scope output` + `pw-record`) showed game stream `188` and the `1.00` sink delivering balanced `RL`/`RR` haptics (`rms` `10386.51` / `10540.45`, peak `32768`, `0` BT `0x36` drops), while `ds.exe` simultaneously sent `353/357` HID `0x02` reports with `flags0=0x01` (`enable_rumble_emulation=1`, `use_rumble_not_haptics=0`) and equal `rumble_r == rumble_l > 0` (`335` reports up to `178`). `dirty-2` forced `use_rumble_not_haptics=1` in both `0x31` and `0x36` packets whenever `rumble_l/r != 0`, overriding HD `0x36` audio haptics with asymmetric DS4 rumble emulation.
  - *Solution:* Added `"device.routes.default-sink-volume": 1.0`, `"channelmix.upmix": false`, and `"channelmix.mix-lfe": false` to `~/.config/wireplumber/wireplumber.conf.d/99-vds-dualsense-wireplumber.conf`, and updated `src/vds_protocol.hh`, `src/vds_protocol.cc`, and `src/platform/linux/vdsd.cc` (`~/.local/src/vds-bt-rumble-fix.patch`, packaged as `vds 0.4.0_rc1.dirty-3`) to suppress the forced `use_rumble_not_haptics` bit while non-zero `ch2`/`ch3` audio haptics are active (`kAudioHapticsActiveHold = 30 s`, cleared on `AUDIO_OUT` interface off, port reset/disconnect, and clearing latched rumble on expiry).
  - *Verification:* Installed `vds 0.4.0_rc1.dirty-3` via `pkexec pacman -U`, rebuilt/signed `vds_hcd` DKMS for `7.2.14-arch1-1`, restarted `vdsd` (`active`) and `wireplumber`, and passed compiled C++ state-machine and `PcmAudioExtractor` unit tests (`test_vds_protocol`); live in-game feel and `80 Hz` symmetry check at `1.00` await Bluetooth reconnect.
- **Wired DualSense baseline & `vds` DSP comparison (2026-11-14):**
  - *Observed wired pipeline (`ds.exe` + `GE-Proton11-12` + USB DualSense `054c:0ce6`, `bcdDevice=0100`, `289`-byte HID report descriptor):* `mmdevapi.dll` (`force_death_stranding_environment_effects`) enables environmental controller effects while `ds.exe` opens two 4-ch `S16LE 48000 Hz` streams into PipeWire sink `182` (`period_size=128`, `buffer_size=32768`, `QUANT=256`, `0` XRUNs across 20s): stream `169` (`480/48000`, `ch1` independent controller speaker at `rms=451.0`, `ch0` zeroed by `winepulse.so` `pulse_haptic_write`, `ch2`/`ch3` subtle `250–500 Hz` surface textures at `rms=238.8`/`141.1`) and stream `140` (`256/48000`, `0–120 Hz` heavy actuators up to `±32768`). First non-zero `ch1` triggers 63-byte `report.68` (`02 a0 80 00 00 00 64 00 30 ... [38]=0x02`) over `/dev/hidraw`. Across `960,768` frames, PipeWire sink `182` matched `clamp(169 + 140, -32768, 32767)` bit-for-bit after startup alignment; passive `/dev/hidraw13` IN capture ran at `250.5 Hz` (`64` B, `p50=4.00 ms`, `max=4.99 ms`).
  - *Verified `vds` gaps (benchmarked in C++ against `vds_protocol.cc` + the 20s wired WAVs; `std::lround` applied in `dirty-4` below, noise shaping and Opus speaker changes unapplied since speaker output is muted in `dirty-4`):*
    1. `s16_to_s8_haptic` (`sample / 256` integer truncation toward zero) zeroes `100.0%` (`31,579/31,579`) of `1 <= |avg| < 256` subtle blocks and `77.4%` (`41,856/54,063`) of active 16-sample blocks on `169` (`51.8%` = `40,765/78,697` on mixed `sink`). `std::lround` raises `0–500 Hz` SNR by `+8.08 dB` on `169` (`10.31 -> 18.39 dB`) and `+6.20 dB` on `sink` (`36.91 -> 43.11 dB`), recovering `12,971` subtle `sink` blocks with zero idle buzz; 1st-order noise shaping reaches `21.35` / `49.12 dB` (`0–500 Hz`) but needs live controller listening for `500–1500 Hz` coil hum.
    2. `SpeakerEncoder` uses `OPUS_APPLICATION_AUDIO` (`312`-sample / `6.50 ms` lookahead, `20.40 dB` SNR) despite emitting CELT-only `TOC=0xf4` (`10 ms` stereo, avg `199.8/200` B); `OPUS_APPLICATION_RESTRICTED_LOWDELAY` reduces lookahead to `120` samples (`-4.00 ms`), and mirroring `ch0=ch1` avoids stereo-side bit waste from `winepulse` zeroing `ch0` (`+3.87 dB` SNR in offline test), both pending live BT hardware verification.
    3. `DsOutputState::apply_usb_output_report` preserves speaker volume (`0x64`) and path (`0x39`) across 63-byte `report.68` + 48-byte `0x02` rumble/trigger sequences in either order; `vds_usb_core.c` mic volume range is `-100..0 dB` vs wired `card 3`'s `0..+48 dB`.
- **One-sided (left-heavy) feel under XInput / Steam Input:** Isolated raw `/dev/hidraw` tests (`flags0=0x03`) showed `rumble_l=255, rumble_r=0` shakes the shell heavily with low frequency while `rumble_l=0, rumble_r=255` gives a subtle, fast high-frequency buzz. Running Sifu (`AppID 2138710`) wired with Steam Input **ON** (`controller_ps5_gamepad_fps.vdf`, `uses xinput : true` in `~/.local/share/Steam/logs/controller.txt`) still felt left-heavy/one-sided: Steam uses SDL3 (`SDL-release-3.4.0-1576-gab5541ec5` in `~/.local/share/Steam/ubuntu12_32/libSDL3.so.0`), whose upstream `SDL_hidapi_ps5.c` maps `low_frequency_rumble >> 8` straight to `ucRumbleLeft` and `high_frequency_rumble >> 8` straight to `ucRumbleRight` (setting `ucEnableBits3 |= 0x04` and `ucEnableBits1 |= 0x02`) without blending left and right in SDL. By contrast, *Marvel's Spider-Man: Miles Morales* (`AppID 1817190`) ran with Steam Input **OFF** (`empty.vdf`, `uses xinput : false`), allowing native DualSense haptics instead of asymmetric XInput low/high rumble emulation.
- **Native Bluetooth without `vdsd` (`hid-playstation`, *DEATH STRANDING DIRECTOR'S CUT* `1850570`, Steam Input OFF, 2026-11-16):**
  - *Symptom:* With `vdsd` stopped and `bluetoothd` running without `--noplugin=input`, the DualSense (`HID_ID=0005:0000054C:00000CE6`, `/dev/hidraw13` while connected) was detected natively by `ds.exe` under `GE-Proton11-12-x86_64`, but produced **zero vibration**.
  - *Cause (verified statically in `winebus.sys`, `winebus.so`, and `ds.exe`, combined with earlier `0x0110002a` tests; no live `hidraw13` write capture taken during the BT run):*
    1. `GE-Proton11-12` `winebus.sys` (`is_hidraw_enabled`) exposes `/dev/hidraw13` directly, but checks `bus_type == 2` (Bluetooth) and explicitly skips DualSense patches: `hidraw_disable_report_fixups` (`0x180007f30`) clears BT fixups, `bus_main_thread` (`0x180002a92`) skips `0x0302` USB haptics and `0xa002` speaker selection, and `hid_internal_dispatch` (`0x180006b81`, `0x180006cb8`) skips both BT `0x31 -> 0x02` (`flags0 |= 0x03` at `0x180006c33`) conversion and the Death Stranding `0x02` patch (`0x180006cf6`). Meanwhile `winebus.so` (`hidraw_device_set_output_report` at `0x88b0` -> `0x89d8`) writes non-zero report IDs (`0x31`) directly to `hidraw`, and native `hid-playstation` BT provides no DualSense audio-haptics sink.
    2. In `ds.exe`, `0x143905f40` (called at `0x1419b7bd2`) only enables the audio-haptics endpoint (`0x1439055c0`) when `0x60(%rcx) == 0` (wired USB). Standard `scePadSetVibration` (`0x1419b91d0` -> `0x143905e70` -> `0x1439060f0` -> `0x14390a860` -> `0x14390a490`) initializes reports with `flags0=0x01` (`enable_rumble_emulation=1`, `use_rumble_not_haptics=0` at `0x1439061f1`) and wraps them into 78-byte BT `0x31` reports (CRC-32 seed `0xa2`) without ever setting bit 1 (`flags0=0x03` in `0x14390a8b7` requires slot `+0x6` in `{2, 3}` or `0x147e77d93 != 0`; `ds.exe` `libScePad` only writes `1` to slot `+0x6` at `0x14390864f`/`0x1439089f6`, and `.text` has zero writes to `0x147e77d93`). DualSense firmware `0x0110002a` ignores `flags0=0x01` without bit 1 (`flags0=0x03`), `COMPATIBLE_VIBRATION2` (`flags0=0x02`), or active audio haptics.
    3. *Comparison with Windows Bluetooth (*Spider-Man*):* Windows likewise has no native BT DualSense HD audio-haptics transport; games that still vibrate weakly over Windows Bluetooth rely on legacy compatible rumble fallback (Steam Input / XInput translation, or per-game `COMPATIBLE` mode; *Spider-Man* binary itself not inspected here), whereas *Death Stranding DC* with Steam Input off leaves `flags0=0x01` over Bluetooth.
  - *Next options on resume:* (1) Test native BT (`vdsd` stopped) with **Steam Input ON** in `1850570` (`EV_FF` / `COMPATIBLE_VIBRATION2` weak standard rumble sanity check), or (2) re-enable `vdsd` (`vds 0.4.0_rc1.dirty-3`) and test live BT audio-haptics + `80 Hz` symmetry at WirePlumber `1.00`.
- **R1 Odradek left-bias, unwanted controller speaker footsteps, & subtle haptics truncation (`vds 0.4.0_rc1.dirty-4`, 2026-11-17):**
  - *Symptom & live wireless capture (`dirty-3`, 2026-11-16):* A 14-second live wireless capture of *DEATH STRANDING DIRECTOR'S CUT* (`1850570`, `GE-Proton11-12`) matched wired routing (`sink 123` `[vol: 1.00]`, stream `145` `480/48000` `ch1 rms=276–308` speaker + `ch2/3 rms=4.6–32.2` environmental textures, stream `176` `256/48000` `ch2/3 rms=3022–6309` actuators, `0` XRUNs; `/dev/hidraw13` IN at `233.9 Hz`, `p50=4.07 ms`). However: (1) pressing R1 (Odradek scanner) still felt biased to the left despite symmetric `80 Hz` `RL`/`RR` PCM waves (`L/R=0.99`), (2) footsteps played audibly from the DualSense speaker, and (3) `14–20%` of mixed 16-sample blocks (`100%` of quiet `|avg| < 256` environmental texture blocks on `145`) were zeroed by integer truncation (`avg / 256`).
  - *Causes:*
    1. While pressing R1, `ds.exe` simultaneously emits symmetric `80 Hz` PCM haptics and a 60 Hz USB HID `0x02` ramp (`02 01 40 01 01` -> `02 01 40 b2 b2`, `enable_rumble_emulation=1`, `use_rumble_not_haptics=0`) starting `31 ms` before PCM arrives. `dirty-3` only cleared bit 1 (`use_rumble_not_haptics`), leaving bit 0 (`enable_rumble_emulation=1`) and non-zero `rumble_r`/`rumble_l` in `state_`, which caused DualSense firmware `0x0110002a` to mix left-heavy legacy rumble emulation on top of `0x36` audio haptics and sent ~60 redundant `0x31` state packets/sec over L2CAP (plus a `30 s` hold expiry could expose pre-audio `0x02` packets to bit 1 forcing after idle pauses).
    2. `GE-Proton11-12` (`proton` line 2056) sets `PROTON_DEATH_STRANDING_FORCE_ENVIRONMENT_EFFECTS=1`, routing footsteps/environmental sound to `ch1` (`FR`) of `stream 145` alongside `ch2/ch3` environmental haptics, and `vDS` defaulted `speaker_volume` to `0x64` and `kOutputPathSpeaker` (`0x30`) whenever `AUDIO_OUT` was open.
    3. `resample_haptics_pcm` and `s16_to_s8_haptic` in `src/vds_protocol.cc` truncated toward zero (`sum / count` and `sample / 256`).
  - *Solution (`~/.local/src/vds-bt-rumble-fix.patch`, packaged as `vds 0.4.0_rc1.dirty-4`):*
    1. Updated `DsOutputState` (`src/vds_protocol.hh`, `src/vds_protocol.cc`) to suppress `enable_rumble_emulation` (`bit 0`), `use_rumble_not_haptics` (`bit 1`), `enable_improved_rumble_emulation`, and `state_[2..3]` (`rumble_r/l`) whenever `audio_haptics_active_` is true (unless `use_rumble_not_haptics` is explicitly requested, while preserving the `dirty-2` `bit 1` fallback for non-audio-haptics titles like *Sifu*), and increased `kAudioHapticsActiveHold` in `src/platform/linux/vdsd.cc` from `30 s` to `24 h` (cleared on `AUDIO_OUT` `alt=0` or disconnect).
    2. Muted internal DualSense speaker output in `DsOutputState` (`kInitialSetStateData[5] = 0x00`, `speaker_volume_ = 0`, `kOutputPathHeadphones`) and zeroed `speaker_pcm_` in `PcmAudioExtractor::push_usb_audio` while preserving `ch2/ch3` environmental + actuator haptics (`has_haptics_signal`).
    3. Switched `resample_haptics_pcm` and `s16_to_s8_haptic` to `std::lround` (`<cmath>`).
  - *Verification:* Compiled and passed all updated C++ unit assertions (`test_vds_protocol`: *Sifu* bit-1 fallback, *Death Stranding* `01..b2` ramp zero-mutation & bit-0/1 suppression, speaker mute across `report.68`/`audio_out`, `std::lround` `±180 -> ±1` rounding, and speaker-only silence gating), built `dist/ArchLinux/vds-0.4.0_rc1.dirty-4-x86_64.pkg.tar.zst`, installed via `pkexec pacman -U` (rebuilt/signed `vds_hcd` DKMS for `7.2.14-arch1-1`), and restarted `vdsd.service` (`active`); live in-game feel awaits controller reconnect.

**Audio recovery & rollback:**
- After disabling `vDS`, PipeWire audio broke until `systemctl --user restart pipewire pipewire-pulse wireplumber`; `wpctl status` confirmed `HyperX Cloud III S Wireless Analog Stereo` active as default sink (`*`) and `pw-play` succeeded.
- To fully uninstall `vDS` later: `pkexec pacman -R vds`, `rm -f ~/.config/wireplumber/wireplumber.conf.d/99-vds-dualsense-wireplumber.conf*`, and `systemctl --user restart pipewire pipewire-pulse wireplumber`. To keep `vDS` off across reboots without uninstalling, run `pkexec systemctl disable --now vdsd`. To finish re-enabling `vDS` (when `vds_hcd` and `99-vds-dualsense-wireplumber.conf` are already present), run `pkexec /usr/share/vds/override-bluetoothd.sh disable-input --restart` and `pkexec systemctl enable --now vdsd` (add `pkexec modprobe vds_hcd` if `vds_hcd` is unloaded).

## Deadlock Mod Manager library discovery and FOV override (2026-11-12)

**Symptom:** Flatpak Deadlock Mod Manager (`dev.stormix.deadlock-mod-manager`) failed to locate the game (`Game not found in any Steam library`), preventing mod management. After initial setup, the in-game FOV reset to default narrow FOV.

**Cause:**
1. Deadlock is installed in a separate Steam library mounted at `/mnt/games/SteamLibrary`. Flatpak's default sandbox profile did not grant access to `/mnt/games`.
2. When the mod manager installed mod search paths into `game/citadel/gameinfo.gi`, it replaced the file and created `gameinfo.gi.bak`, which stripped the custom `"r_aspectratio" "2.2"` convar under `ConVars`.

**Solution:**
1. Granted filesystem access to the games mount via user override:
   ```sh
   flatpak override --user --filesystem=/mnt/games dev.stormix.deadlock-mod-manager
   ```
2. Re-added `"r_aspectratio" "2.2"` under `ConVars` in `/mnt/games/SteamLibrary/steamapps/common/Deadlock/game/citadel/gameinfo.gi`.

**Verification:**
- Verified Flatpak sandbox read access to `/mnt/games/SteamLibrary/steamapps/common/Deadlock/game`.
- Confirmed `gameinfo.gi` retains mod manager search path markers (`citadel/addons`) and the restored `r_aspectratio 2.2` convar.

**Update (2026-11-23):**
- **Symptom:** In-game FOV reverted to default again after launching Deadlock on `2026-11-23`.
- **Cause:** Steam's Deadlock update on `2026-11-19` (`buildid 26770241`, previously `26546669`) overwrote `game/citadel/gameinfo.gi` with a fresh vanilla copy, removing both the mod search paths and `"r_aspectratio" "2.2"`. On launch, Deadlock Mod Manager automatically re-patched `SearchPaths` (`citadel/addons`) but did not restore custom `ConVars`.
- **Solution:** Re-added `"r_aspectratio" "2.2"` at the top of `ConVars` in `/mnt/games/SteamLibrary/steamapps/common/Deadlock/game/citadel/gameinfo.gi` (expect to re-apply after future Deadlock patches that replace `gameinfo.gi`).
- **Verification:** Confirmed an exact 1-line diff (`+25` bytes), all `680` lines CRLF (`lf_only=0`), balanced braces (`56`/`56`), intact Deadlock Mod Manager `SearchPaths` (`citadel/addons`), and no overwrite by the running mod manager; live in-game check pending next game launch.

**Update — QOL Lock `BotDrillDropDown` crash & 165 FPS / VRR optimization (2026-12-09):**
- **Crash symptom & fix:** Launching Deadlock Build `6899` (`Proton - Experimental`, DX11/DXVK, Linux `7.3.6-arch1-2`, Mesa RADV `26.3.1`) crashed with `FATAL ERROR: Unable to find child 'BotDrillDropDown' in layout file 'panorama\layout\hud_hero_testing.xml'`. Cause: outdated `QOL Lock` (`qollock_405_16october.zip` in `pak03_dir.vpk`) overrode `hud_hero_testing.vxml` from before Valve added `BotDrillDropDown`. Updated `QOL Lock` to `qol-lock-411.zip` (verified `BotDrillDropDown` present inside `pak01_dir.vpk`), moved it to #1 load order, and disabled standalone `Always Show Passive Items` (`601444`, previously only had outdated filter `10_21` without a layout) and standalone `Better Builds` (`725437`, now built into `QOL Lock 4.1.1`; both `Item Cooldowns` -> `Advanced` and `Shop` -> `Better Builds` default to off in QOL Lock).
- **165 FPS + VRR optimization (i5-14600KF, RX 9060 XT 16 GB, Acer XV242Y `DP-2` 1920x1080@164.83 Hz, 48–165 Hz FreeSync):**
  - Already active on host: `power-profiles-daemon` on `performance` (`intel_pstate` EPP `performance`), `/dev/ntsync`, `vm.max_map_count = 1048576`, `THP = always`, `DP-2 colorPowerTradeoff = PreferAccuracy`, Night Light off. Kept Xwayland + DX11/DXVK (avoided `PROTON_ENABLE_WAYLAND=1` due to Deadlock black-screen/input regressions).
  - Enabled fullscreen Adaptive Sync on `DP-2`: `kscreen-doctor output.DP-2.vrrpolicy.automatic` (backup: `~/.local/state/kde-display-backups/kwinoutputconfig-20261209-vrr.json`; revert with `kscreen-doctor output.DP-2.vrrpolicy.never`).
  - Tuned `~/.local/share/Steam/userdata/493646523/1422450/local/cfg/video.txt` (backups in `~/.local/state/deadlock-backups/*.20261209.bak`): switched `r_citadel_upscaling` `2 -> 0` (Stretch/native 100%, removing FSR2 TAA overhead/blur), `r_citadel_antialiasing` `1 -> 2` (CMAA), disabled `r_citadel_motion_blur`, `r_effects_bloom`, `r_post_bloom`, lowered `r_citadel_shadow_quality`, `shaderquality`, `r_dashboard_render_quality` to `0`, set `cpu_level`/`gpu_level` to `1`, kept textures at High (`r_texture_stream_mip_bias = 0`, `gpu_mem_level = 3`), `r_low_latency = 1`, and `mat_vsync = 0`.
  - Set `fps_max` `180 -> 161` in `machine_convars.vcfg` to stay inside `DP-2`'s `48–165 Hz` VRR window.
  - Added a delimited block of 23 verified Build-6899 non-cheat CPU/particle/shadow/V8 convars directly beneath `"r_aspectratio" "2.2"` in `game/citadel/gameinfo.gi` (`engine_low_latency_sleep_after_client_tick true`, `r_citadel_disable_particle_lights true`, `cl_ragdoll_default_scale 0`, `cloth_sim_on_tick false`, `r_citadel_distancefield_shadows false`, `v8_maximum_heap_size_mb 1024`, etc.) without breaking shadows, outlines, draw distance, or QOL Lock Panorama effects.
- **Verification:** Verified single-field `kwinoutputconfig.json` diff (`vrrPolicy: Never -> Automatic`) and live `kscreen-doctor -o` (`DP-2` at `1920x1080@164.83`, `Vrr: Automatic`, `prefer accuracy`), exact diffs on `video.txt` and `machine_convars.vcfg`, and balanced braces (`56/56`) + CRLF (`lf_only=0`) + intact `citadel/addons` & `"r_aspectratio" "2.2"` in `gameinfo.gi`. User confirmed live in-game FPS holds steady with no drops.
- **Update — Games-only KWin VRR rules & post-patch state (`2026-12-11`..`2026-12-20`):**
  - *Per-game VRR scoping (`2026-12-11`, unmanaged `~/.config/kwinrulesrc`):* Added two ordered KWin window rules (`Order=vrr-allow-games,vrr-disable-non-games`) so `DP-2`'s `Vrr: Automatic` engages only for games and never for fullscreen desktop/video windows: `vrr-allow-games` (`adaptivesyncrule=1` `DontAffect`, `wmclassmatch=3` regex `(?i)^(steam_app_.*|.*[.]exe|dota2|deadlock|valheim.*|gamescope)$`) followed by `vrr-disable-non-games` (`adaptivesync=false`, `adaptivesyncrule=2` `Force`).
  - *Deadlock state (`2026-12-20`):* `gameinfo.gi` was re-patched on `2026-12-11` (`~/.local/state/deadlock-backups/gameinfo.gi.20261211.bak`, `705` lines, `lf_only=0`, `56/56` braces) and stayed intact through the `2026-12-12` Deadlock update (`buildid 27334807`). `video.txt` (`2026-12-16`) now has `setting.shaderquality "1"` and `setting.r_citadel_shader_quality "1"`; `machine_convars.vcfg` (`2026-12-19`) retains `fps_max 161`; `.dmm.json` (`2026-12-17`) has mods `650634` (QOL Lock, order 0), `656006` (order 1), and `658729` (order 2) enabled (`627461` `goth_mina_makeup.vpk` disabled). No LACT auto-profile is configured for Deadlock yet (CPU stays on `balanced`, GPU on `auto` / `160 W`).
- **Update — VRR frame pacing & KWin Direct Scanout (`2026-12-21`):**
  - **Symptom:** Deadlock (`Proton - Experimental` `11.0-20261209`, DX11/DXVK over XWayland, KWin `6.8.3-3`, Linux `7.3.7-2-cachyos-eac`, Mesa/RADV `1:26.3.1-3`, `scx_bpfland`, `DP-2` at `1920x1080@164.83 Hz` with `Vrr: Automatic`) felt unsmooth despite a steady ~161 FPS readout.
  - **Cause (measured live on DRM `CRTC 438` / `Plane 210`):**
    1. `fps_max 161` (`6.211 ms`) + `mat_vsync 0` left only `0.14 ms` below `164.83 Hz` (`6.067 ms`). Source 2's built-in limiter jittered so 94/159 VBlanks (~59%) hit the `6.07 ms` VRR ceiling while others stretched to `6.4–8.1 ms`, causing repeated VRR ceiling hits and asynchronous phase judder.
    2. `DP-2` used `colorPowerTradeoff: PreferAccuracy` alongside Night Light (`Constant 5400K` in `~/.config/kwinrc`), keeping `GAMMA_LUT=0`/`CTM=0` and forcing KWin to composite every frame into a 16-bit `AB48` buffer (`Plane 210` `fourcc='AB48'`), disabling Direct Scanout.
  - **Solution:**
    1. Switched `DP-2` back to `PreferEfficiency` (`kscreen-doctor output.DP-2.colorPowerTradeoff.preferEfficiency`; revert with `preferAccuracy` if Night Light reproduces KDE bug 527766 in Valheim or other games).
    2. Created `/mnt/games/SteamLibrary/steamapps/common/Deadlock/dxvk.conf` (Deadlock's working directory) with `dxgi.maxFrameRate = 157` (`6.37 ms`, giving ~`0.30 ms` headroom under `164.83 Hz`) and `dxgi.syncInterval = 1` (FIFO/VSync inside VRR for 1:1 pacing without tearing).
    3. Wrote `fps_max 0` to `/mnt/games/SteamLibrary/steamapps/common/Deadlock/game/citadel/cfg/autoexec.cfg` (auto-executed at startup per `console.log`) so Source 2's limiter does not compete with DXVK.
  - **Verification:** Immediate DRM check after `kscreen-doctor` confirmed `Plane 210` switched `AB48 -> XR24` and `CRTC 438` enabled hardware `GAMMA_LUT=506` (`Color resolution: automatic (10)`) while Night Light stayed active. After the `18:27`–`19:05` Deadlock session, verified `autoexec.cfg` persisted `"fps_max" "0"` in `machine_convars.vcfg`, `dxvk.conf` remained in place, and `DP-2` retained `PreferEfficiency` and `Vrr: Automatic` (live post-restart `CRTC 438` VBlank re-sampling was not captured during that session).

## DEATH STRANDING DIRECTOR'S CUT DX12 `DeviceRemoved` / Access Violation (2026-11-14)

**Status:** Unresolved (observed once during wired gameplay; unrelated to DualSense / `vds` / PipeWire).

**Symptom:** Game crashed with an `ERROR` dialog (`Build : dsq 179/4027081`) and `error.txt` in `/mnt/games/SteamLibrary/steamapps/common/DEATH STRANDING DIRECTORS CUT/error.txt`:
- `Access Violation (C0000005h)` in thread `'Main'` at `00006FFFF6F07D85h` (`RDX = 0`)
- `Dx12-ErrorCode : 0x8007000e` (`E_OUTOFMEMORY`)
- `DeviceRemovedReason: 0x887a0005` (`DXGI_ERROR_DEVICE_REMOVED`)
- `VMEM: Used 26359.90 MB / Budget 16304.00 MB` (`Video 16304.00 MB / Shared 15924.98 MB`)
- `MEM: Used 29022.88 MB / Total 31849.95 MB`

**Cause:**
- Kernel log (`journalctl -b`) at `14:35:20` on Linux `7.2.14-arch1-1`, Mesa/RADV `1:26.2.6-1`, `GE-Proton11-12` (AMD Radeon RX 9060 XT) recorded a GPU ring hang on `ds.exe` (`pid 1544127`, thread `vkd3d_queue` `pid 1544220`):
  - `amdgpu 0000:03:00.0: ring gfx_0.0.0 timeout, signaled seq=151642590, emitted seq=151642593`
  - `Starting gfx_0.0.0 ring reset` -> `Ring gfx_0.0.0 reset succeeded` -> `[drm] device wedged, but no recovery needed` -> `radv/amdgpu: The CS has been cancelled because the context is lost. This context is guilty of a hard recovery.`
- Combined with `VMEM` committed well over the `16304 MB` VRAM budget (`26359.90 MB` spilling into GTT/shared RAM) and `29022.88 MB` of `31849.95 MB` host RAM used (`/dev/zram0` swap at `7.8 GiB / 15.6 GiB` afterward), D3D12/`vkd3d-proton` returned `E_OUTOFMEMORY` + `DXGI_ERROR_DEVICE_REMOVED` and `ds.exe` dereferenced `NULL` (`RDX=0`).
- Ruled out controller / audio stack involvement: `journalctl -b --since 14:26:00 --until 14:39:00` had zero USB, `hidraw13`, Bluetooth, or `vdsd` disconnects or errors. Active `settings.cfg` at the time had `1920x1080`, `streaming_memory_mb="3072"`, and `intel_xess="1"` (`intel_xess_mode="0"`).

**Unverified candidate workarounds (if it recurs):**
- Test disabling Intel XeSS (`intel_xess="0"`, native or `amd_fsr2`) and/or trimming background host RAM usage (`MEM` headroom) or `streaming_memory_mb`.
- If reproducible, capture `PROTON_LOG=1 VKD3D_DEBUG=warn` and check whether Mesa/RADV or kernel `amdgpu` updates address `gfx_0.0.0` ring timeouts on RDNA 4 (`0x03:00.0`).

## Fortnite Linux beta via CachyOS EAC v2 boot chain (2026-12-03; updated 2026-12-13)

**Current state (`2026-12-05`):** Verified live on `linux-cachyos-eac 7.3.7-2`, Mesa/RADV `26.3.1-arch1.3`, `GE-Proton10-34`, `/dev/ntsync` active, all 21 `/usr/local/bin/eac-status` checks passing, and matchmaking working. FPS bottleneck tuning applied (`scx_bpfland`, LACT per-game GPU/power profile, and `GameUserSettings.ini`); live in-match verification after tuning pending next launch.

- **Symptom / Requirement:** Epic Games' Fortnite Linux Beta (released `2026-12-02`, running via Proton + Easy Anti-Cheat Linux v2) rejects plain Arch Linux kernels and bootloaders signed with personal `sbctl` keys. EAC v2 enforces 8 checks: UEFI Secure Boot verified by an Epic-trusted distribution CA, TPM 2.0 + SHA-256 Measured Boot (`EV_EFI_VARIABLE_AUTHORITY` in PCR 7), `lockdown=integrity`, `module.sig_enforce=1`, IOMMU enabled (`iommu.passthrough=0` + `intel_iommu=on`), `sysctl.kernel.kexec_load_disabled=1`, and active `bpf` LSM.
- **Solution (dual boot-path into the same Arch/KDE install; normal GRUB stays default):**
  1. *Repository & packages:* Imported/locally signed CachyOS PGP key `F3B607488DB35A47`, installed `cachyos-keyring 20240331-1` and `cachyos-mirrorlist 27-1`, and appended `[cachyos]` **at the end** of `/etc/pacman.conf` (backup: `/etc/pacman.conf.bak-fortnite-eac`) so `[core]`/`[extra]`/`[multilib]` retain priority. Upgraded Arch (`linux 7.3.6.arch1-2`, `systemd 262.2-1`, `mesa` / `vulkan-radeon 1:26.3.1-3`) and installed `cachyos-eac-signing-key 1-2`, `linux-cachyos-eac 7.3.7-2`, `systemd-boot-cachyos-signed 262.2_1-1`, `sbsigntools 0.9.5-5`, `tpm2-tools 5.8-2`, `efibootmgr 18-4`, `libsecret`, `xdg-utils`, and AUR `epic-games-launcher-bin 0.127.0-1` (repackaged official Epic `.deb` `0.127.0+gc5cf008`). Extracted standalone `/usr/local/bin/eac-status` from `cachyos-settings 1:1.4.7-1` without installing `cachyos-settings` (avoiding `ananicy-cpp`, `systemd-oomd`, DNS, and udev overrides on plain Arch).
  2. *GRUB hardening for strict Secure Boot:* Reinstalled GRUB (`2:2.16-1`) with `--modules="tpm" --disable-shim-lock` to both `/boot/EFI/GRUB/grubx64.efi` and `--removable` `/boot/EFI/BOOT/BOOTX64.EFI`, set `GRUB_TOP_LEVEL="/boot/vmlinuz-linux"` in `/etc/default/grub` (backup: `/etc/default/grub.bak-fortnite-eac`) so `grub-mkconfig` keeps stock Arch as entry `0`, and signed normal GRUB + `/boot/vmlinuz-linux` with `sbctl`. **Never** sign `/boot/vmlinuz-linux-cachyos-eac` or CachyOS's `systemd-boot` with `sbctl` (excluded from mkinitcpio signing by `/etc/initcpio/post/sbctl`).
  3. *Secure Boot CA & isolated UEFI entry (`/boot` is the FAT32 ESP `/dev/nvme1n1p1`):* Appended `CachyOS EAC CA` to UEFI `db` once via `sbctl enroll-keys --append --partial db --custom --ignore-immutable`. Installed `/boot/EFI/cachyos-eac/systemd-bootx64.efi` (kept updated by `95-systemd-boot-cachyos-signed.hook`), wrote `/boot/loader/loader.conf` (`default cachyos-eac.conf`, `timeout 0`) and `/boot/loader/entries/cachyos-eac.conf`:
     ```text
     title   CachyOS (EAC)
     linux   /vmlinuz-linux-cachyos-eac
     initrd  /initramfs-linux-cachyos-eac.img
     options root=UUID=82a28f56-94e9-4872-87ba-38ed45d6b533 rw zswap.enabled=0 rootfstype=ext4 loglevel=3 quiet lockdown=integrity lsm=landlock,lockdown,yama,integrity,bpf iommu.passthrough=0 intel_iommu=on module.sig_enforce=1 sysctl.kernel.kexec_load_disabled=1
     ```
     Registered UEFI `Boot0000* CachyOS EAC` via `efibootmgr --create-only` (`BootOrder` unchanged: `0001,0002,0003,0004,0005`), and regenerated `/boot/grub/grub.cfg` (which also exposes `CachyOS EAC (EFI BootNext)` via `31_efi_bootnext`).
  4. *Launcher, game install, & switcher:* Installed Fortnite (`~65 GiB`) to `/mnt/games/EpicGames/Fortnite` and created `/usr/local/bin/fortnite-eac` + `~/.local/share/applications/fortnite-eac.desktop` (**Fortnite (EAC Boot)**), which sets `efibootmgr --bootnext 0000` and reboots when on normal Arch, or launches `com.epicgames.launcher://apps/fn:4fe75bbc5a674f4f9b356b5c90567da5:Fortnite?action=launch` when already booted into `*-cachyos-eac`.
- **Verified pre-reboot (observed on running `7.2.14-arch1-1`):**
  - `sbverify` confirmed exact single `CachyOS EAC CA` signature on `/boot/vmlinuz-linux-cachyos-eac` and `/boot/EFI/cachyos-eac/systemd-bootx64.efi`; `sbctl verify` confirmed `/boot/EFI/GRUB/grubx64.efi`, `/boot/EFI/BOOT/BOOTX64.EFI`, and `/boot/vmlinuz-linux` signed with user key.
  - `/usr/local/bin/eac-status` passed all pre-reboot checks (`Secure Boot is enabled`, `Setup Mode is disabled`, `TPM 2.0 found`, `SHA-256 PCR bank is active`, `CachyOS EAC CA is enrolled`, both CachyOS files verified -> `The boot files are ready`).
  - `tpm2_eventlog /sys/kernel/security/tpm0/binary_bios_measurements` confirmed `EV_EFI_VARIABLE_AUTHORITY` is already recorded in PCR 7 on this `MSI B760 GAMING PLUS WIFI` (`MS-7D98`, BIOS `H.C0`), despite `sbctl status` printing its static DMI `FQ0001` warning.
- **Exact resume point (pending post-reboot verification):**
  1. Run `fortnite-eac` (or **Fortnite (EAC Boot)** in KDE menu, or select `CachyOS EAC (EFI BootNext)` in GRUB — **never** select `Arch Linux, with Linux linux-cachyos-eac` under GRUB Advanced options, as GRUB's user signature fails Measured Boot).
  2. Once logged into KDE on `7.3.7-2-cachyos-eac`, run `pkexec eac-status` and confirm `All checks passed` (`[WARN] IOMMU is bypassed by the AMD GPU` is expected kernel behavior on Radeon and accepted by Fortnite). *Only if* PCR 7 fails with `Boot was not verified by CachyOS EAC CA`: enter MSI BIOS `Settings -> Security -> Secure Boot`, keep `Secure Boot Mode = Custom` (**do not** switch to Standard or reset keys), and set `Image Execution Policy = Deny Execute` / `Secure Boot Preset = Maximum Security`.
  3. Run `fortnite-eac` again (or click **Launch** in Epic Games Launcher; first launch downloads Epic's Proton runtime into `~/.local/share/com.epicgames.eglv2`) and verify matchmaking.
  4. *Optional follow-up:* User asked about switching permanently vs dual-kernel. If making `CachyOS EAC` the default boot is later desired (while keeping stock `linux` installed as fallback), run `pkexec efibootmgr --bootorder 0000,0001,0002,0003,0004,0005`.
- **Constraints & caveats in the EAC boot:**
  - *DualSense / `vDS`:* `vds_hcd` DKMS (`vdsd.service`) cannot load under `module.sig_enforce=1`. Because `/etc/systemd/system/bluetooth.service.d/override.conf` runs `bluetoothd --noplugin=input` for `vDS`, DualSense over Bluetooth will not bind input in the EAC boot — connect DualSense over **wired USB** (`hid_playstation`, in-tree) when booted into `CachyOS EAC`. Normal Arch boot retains wireless `vDS`.
  - *Updates:* `systemd-boot-cachyos-signed` depends on an exact `systemd=<ver>`. If Arch updates `systemd` before CachyOS rebuilds `systemd-boot-cachyos-signed`, wait a day or pass `--ignore systemd,systemd-libs,lib32-systemd` to `pacman -Syu`.
  - *Beta limit:* Competitive Fortnite tournaments are not yet supported on Linux.
- **FPS bottleneck tuning (`2026-12-05`):**
  - *Symptom:* In-match FPS on `i5-14600KF` + `RX 9060 XT` (`1080p@164.83 Hz`, `FrameRateLimit=165`) averaged `133–141 FPS` (earlier Medium + Nanite ON + TSR Epic ~73%) and `93.8 FPS` (later High + Nanite ON + Lumen GI/Reflections High + TSR Epic Native).
  - *Cause:* (1) `GameThread` sat at `83.5–87%` (peaks `91–93%`) while default EEVDF bounced `GameThread` (`42–63%`), `RHIThread` (`50–81%`), and `RenderThread 0` (`31–33%`) onto 4.0 GHz E-cores (`cpu12–19`), starving the GPU (`70–86%` busy, SCLK sagging to `1966–2777 MHz`). (2) On the ground with Nanite/Lumen/TSR Epic active and `amdgpu` in `0 BOOTUP_DEFAULT`, the RX 9060 XT hit `91–95%` busy and `145–157 W` against its `160 W` PPT cap.
  - *Solution:*
    1. Installed `[extra]` packages `bpf 7.3.7-1`, `scx-scheds 1.1.5-1`, `scx-tools 1.2.0-2`, and `lact 0.10.1-1` (without touching kernel cmdline or `systemd`).
    2. Wrote `/etc/scx_loader.toml` (`default_sched = "scx_bpfland"`, `default_mode = "Gaming"`) and enabled `scx_loader.service`; `scx_bpfland 1.1.5` attached with `CPU ranking: by packing priority, 2 tiers, performance order` (P-cores first).
    3. Enabled `lactd.service` and configured `/etc/lact/config.yaml` (`auto_switch_profiles: true`) with a `Fortnite` profile matching `FortniteClient-Win64-Shipping.exe` or `FortniteClient-Win64-Shipping_EAC_EOS.exe` (`performance_level: manual`, `power_profile_mode_index: 1` `3D_FULL_SCREEN`, `power_cap: 175.0`, hooks `powerprofilesctl set performance` / `balanced`) so idle desktop keeps `balanced` EPP (`800–1100 MHz`, `31–35°C`, honoring disabled BIOS C-states in `cpu-power-and-fans.md`).
    4. Backed up `~/.local/share/com.epicgames.eglv2/compat/compatdata/Fortnite/pfx/drive_c/users/steamuser/AppData/Local/FortniteGame/Saved/Config/WindowsClient/GameUserSettings.ini` to `.bak-20261205` and set DX12 SM6 with `bUseNanite=False`, `DesiredGlobalIlluminationQuality=1` (AO), `DesiredReflectionQuality=1` (SSR), `FortAntiAliasingMethod=TSRMedium` at `Native` 1080p, `sg.TextureQuality=2`, `sg.ViewDistanceQuality=2`, `sg.LandscapeQuality=2`, and `sg.ShadowQuality`/`PostProcess`/`Effects`/`Foliage`/`Shading=1`.
  - *Verification:* Confirmed `/sys/kernel/sched_ext/state=enabled` (`bpfland_1.1.5_x86_64_unknown_linux_gnu`), all 21 `/usr/local/bin/eac-status` checks passing under `lockdown=integrity`, live LACT profile toggle `Default <-> Fortnite` switching `powerprofilesctl` (`balanced <-> performance`), DPM (`auto <-> manual` + `1 3D_FULL_SCREEN`), and `power1_cap` (`160 W <-> 175 W`), and idle downclocking returning to `800–1100 MHz` (`Package id 0: 35°C`). Live in-game FPS/frame-time check pending next Fortnite launch.
  - *Rollback:* Restore `GameUserSettings.ini.bak-20261205`; disable/remove tuning with `pkexec systemctl disable --now scx_loader lactd` and optionally `pkexec pacman -Rns scx-tools scx-scheds lact bpf` + `pkexec rm -f /etc/scx_loader.toml /etc/lact/config.yaml`.
- **Launcher forced self-update failure on Arch (`2026-12-09`, `0.127.0-1` -> `0.132.0-1`):**
  - *Symptom:* `EpicGamesLauncher` (`0.127.0+gc5cf008`) showed `SelfUpdate.FailureDialogShown` (`INVALID_STATE: No update manifest URL could be built for this install`) when Epic pushed a forced update to `0.132.0+g6db2b82`.
  - *Cause:* Upstream EGLv2 self-update only handles `.deb` and AppImage installs (`Linux install is neither a .deb nor an AppImage; no update bundle`), while `[cachyos]` (`0.130.0-1`) and AUR `epic-games-launcher-bin` (`0.131.0-1`) lagged behind Epic's official redirect (`https://launcher-public-service-prod06.ol.epicgames.com/launcher/api/installer/download/EpicGamesLauncher-x86_64.deb` -> `0.132.0+g6db2b82`).
  - *Solution & verification:* Repackaged Epic's official `0.132.0+g6db2b82` `.deb` (SHA-256 `2e71dee1dfa02bdac99ab183269b539179bfe1ba38e79ac5e224bf65da20f3ef`) with the AUR `epic-games-launcher-bin` PKGBUILD (`makepkg -fc`) and upgraded via `pkexec pacman -U`. Verified `pacman -Qi`/`pacman -Qk` (`30 total files, 0 missing files`) and `ldd` resolution of `libEOSSDK-Linux-Shipping.so` without interrupting the running Fortnite session; new launcher binary takes effect on next launcher restart.
- **`fortnite-eac` failing to show Polkit dialog (`2026-12-13`):**
  - *Symptom:* Launching **Fortnite (EAC Boot)** (`/usr/local/bin/fortnite-eac`) exited immediately with code `1` and journal error `Error creating textual authentication agent: Error opening current controlling terminal for the process ('/dev/tty'): No such device or address`; `polkit-kde-authentication-agent-1` was running (`active`) but never prompted.
  - *Cause:* `/etc/greetd/config.toml` starts Plasma under `[default_session]`, which creates the graphical `seat0` session with `Class=greeter` (`session 2`). While a stale Tailscale SSH session (`session 5`, `Class=user`, `Remote=yes`, idle `-zsh` left open before suspend) existed, `systemd-logind` switched `Display=` for `stasbebra2006` from `2` to `5`. Because Plasma launches `.desktop` apps inside `user@1000.service`, `polkitd` resolved `pkexec` to `Display=5` (where no GUI agent was registered), causing `pkexec` to fall back to `/dev/tty` and fail; `org.freedesktop.login1.reboot` also degraded to `auth_admin_keep`.
  - *Workaround & verification:* Closing the idle remote shell (`kill -HUP <zsh_pid>`) immediately restored `Display=2` (`loginctl show-user stasbebra2006`) and `pkcheck --action-id org.freedesktop.login1.reboot` returned `0`. Running `pkexec --disable-internal-agent efibootmgr --bootnext 0000` then opened the KDE Polkit dialog, set `BootNext=0000`, and `systemctl reboot` booted cleanly into `7.3.7-2-cachyos-eac`. (Permanent fix would be switching `/etc/greetd/config.toml` auto-login from `[default_session]` to `[initial_session]` so Plasma runs as `Class=user`; still unapplied as of `2026-12-20`.)
- **Observed state (`2026-12-20`):** Live `GameUserSettings.ini` (`2026-12-19`) matches the `2026-12-05` tuning except `sg.FoliageQuality=2` and `bShowFPS=True`; UEFI `BootOrder` is `0001,0002` with `Boot0000* CachyOS EAC` intact.
- **Rollback:**
  ```sh
  pkexec efibootmgr -b 0000 -B
  pkexec rm -rf /boot/EFI/cachyos-eac /boot/loader /usr/local/bin/fortnite-eac /usr/local/bin/eac-status
  rm -f ~/.local/share/applications/fortnite-eac.desktop
  pkexec pacman -Rns linux-cachyos-eac systemd-boot-cachyos-signed cachyos-eac-signing-key
  # Optionally remove [cachyos] from /etc/pacman.conf and regenerate /boot/grub/grub.cfg
  ```

## Red Dead Redemption 2 DualSense adaptive triggers & haptics (2026-12-05; updated 2026-12-08)

**Platform / Versions:** Arch Linux `7.3.6-arch1-2`, Steam `AppID 1174180` (`RDR2.exe` `1.0.1491.50`), `GE-Proton11-12-x86_64`, `vds 0.4.0_rc1.dirty-4` (`vdsd.service` active; also compatible with wired USB DualSense), Steam Input disabled (`UseSteamControllerConfig = 0`), Mesa/RADV `26.3.1-3`.

- **Requirement & Linux/Proton constraints:**
  1. PC *Red Dead Redemption 2* has no native DualSense adaptive trigger or voice-coil haptics support; `DualSense for RDR2` (`OldKrab/rdr2-dualsense`, MIT, `v1.4.0`) provides native per-weapon adaptive triggers, 4-channel WASAPI voice-coil haptics, lightbar/player LEDs, and touchpad gestures as a `ScriptHookRDR2` `.asi` plugin (no DSX required).
  2. `GE-Proton11-12-x86_64/proton` unconditionally sets `self.env["PROTON_SONY_DUALSENSE_AS_DUALSHOCK4"] = "1"` for `1174180` (overriding Steam Launch Options and `user_settings.py`), which causes `winebus.so` to spoof PID `054c:0ce6` as a DualShock 4 (`054c:09cc`) so `DualSenseRDR2.asi`'s HID discovery (`ds5.cpp`) cannot find the controller.
  3. `DualSenseRDR2.asi`'s WASAPI haptics engine (`audio.cpp`) matches the 4-channel controller audio endpoint by `"DualSense"` in its name or `VID_054C&PID_0CE6` in its device instance ID; under `GE-Proton11-12`, exposing canonical Windows Sony 4-channel names requires `PROTON_SONY_WINDOWS_DEVICE_NAMES=1`.
  4. `DualSenseRDR2.asi` feeds RDR2 by hooking `xinput9_1_0.dll` (`XInputGetState`/`XInputSetState`), so Wine's automatic Sony-to-XInput fallback should be disabled (`PROTON_SONY_AUTO_XINPUT=0`), and Wine needs `WINEDLLOVERRIDES="dinput8=n,b"` to load Alexander Blade's ASI loader from the game directory.
- **Solution:**
  1. Installed Alexander Blade's `ScriptHookRDR2_1.0.1491.17.zip` (`dinput8.dll`, `ScriptHookRDR2.dll`; omitted `NativeTrainer.asi`) and `DualSenseRDR2-v1.4.0.zip` (`DualSenseRDR2.asi`, `DualSenseRDR2/`, and `lml/` staging files; SHA-256 `1e02cce13eca9c66b569c279174454ee726e8ff5fee1f9f3171f7d77b3cd14e1` matched GitHub release digest) into `/mnt/games/SteamLibrary/steamapps/common/Red Dead Redemption 2/`.
  2. Added `~/.config/protonfixes/localfixes/1174180.py` (which runs after `GE-Proton11-12`'s `Session.__init__()`). It preserves the built-in `-fullscreen -vulkan` fix and, whenever `DualSenseRDR2.asi` is present in the game folder, deletes `PROTON_SONY_DUALSENSE_AS_DUALSHOCK4`, sets `PROTON_SONY_AUTO_XINPUT=0` and `PROTON_SONY_WINDOWS_DEVICE_NAMES=1`, and adds `dinput8=n,b`.
  3. Installed Lenny's Mod Loader (`lml_rdr_beta_11.zip` `ModLoader/`: `vfs.asi`, `lml.ini`, `ModManager.Core.dll`, `ModManager.NativeInterop.dll`, `NLog.dll`) into `/mnt/games/SteamLibrary/steamapps/common/Red Dead Redemption 2/` alongside `DualSenseRDR2`'s `lml/DualSenseRDR2/` and `lml/replace/update_4/x64/data/ui/startup_data.rpf` for PlayStation button icons and the in-game `Pause > Settings > Controls > Controller > DualSense` settings page (settings can also be edited in `DualSenseRDR2.ini` and reloaded live with `F9` or holding `PS` ~1 s).
- **Verification (pre-launch):**
  - Verified SHA-256 of `DualSenseRDR2-v1.4.0.zip` against GitHub API release metadata and confirmed via `objdump -p` that all PE imports (`AVRT`, `HID`, `SETUPAPI`, `WINMM`, `ScriptHookRDR2`, `MSVCP140`, `VCRUNTIME140`, `mscoree`, etc.) exist in `compatdata/1174180/pfx/drive_c/windows/system32` and `PlayRDR2.exe` does not import `DINPUT8.dll`.
  - Confirmed `CompatToolMapping["1174180"] == "GE-Proton11-12-x86_64"`, `UseSteamControllerConfig == "0"`, `vdsd.service` active, and `99-vds-dualsense-wireplumber.conf` present.
  - Dry-ran `protonfixes.fix.run_fix("1174180", stage="main")` against `GE-Proton11-12-x86_64` and verified `PROTON_SONY_DUALSENSE_AS_DUALSHOCK4` removed, `PROTON_SONY_AUTO_XINPUT=0`, `PROTON_SONY_WINDOWS_DEVICE_NAMES=1`, `WINEDLLOVERRIDES` contains `dinput8=n,b`, and `-fullscreen -vulkan` preserved.
  - Live in-game verification (`2026-12-05`, wireless via `vDS`): `DualSenseRDR2.log` confirmed `controller: DualSense USB (in 64, out 48 bytes, gyro cal ok)`, `haptics output: Speakers (DualSense Wireless Controller)`, `haptics stream: 4 ch, 48000 Hz, float (32 bit), buffer 1440 frames, latency 35.0 ms`, `XInput hook: GetState ok, SetState ok`, `83 texts added`, and native weapon `.awc` audio banks loaded; `vfs.log` confirmed LML replaced `controls.ymt`, `gamepad_icons_pc.ytd`, `pm_settings_controls.ytd`, and `startup_data.rpf`. Set `[Lightbar] Brightness=0.25` in `DualSenseRDR2.ini` for night use.
- **Rollback / Red Dead Online:** Move or delete `DualSenseRDR2.asi`, `DualSenseRDR2/`, `DualSenseRDR2.ini`, `DualSenseRDR2.log`, `dinput8.dll`, `ScriptHookRDR2.dll`, `vfs.asi`, `vfs.log`, `lml.ini`, `ModManager.Core.dll`, `ModManager.NativeInterop.dll`, `NLog.dll`, and `lml/` from `/mnt/games/SteamLibrary/steamapps/common/Red Dead Redemption 2/` (the localfix automatically reverts to vanilla GE-Proton behavior when `DualSenseRDR2.asi` is absent; optionally remove `~/.config/protonfixes/localfixes/1174180.py`).
- **Steam Input re-enabling broke adaptive triggers (`2026-12-08`):**
  - *Symptom:* Adaptive triggers did not work during the `00:20–00:28` run; `DualSenseRDR2.log` initialized WASAPI audio haptics (`Speakers (DualSense Wireless Controller)`) but never logged `controller: DualSense USB`.
  - *Cause:* Opening RDR2's controller layout UI in Steam (`controller_ui.txt` `00:19:59: Start editing config for appid: 1174180`) automatically flipped `UseSteamControllerConfig` in `~/.local/share/Steam/userdata/493646523/config/localconfig.vdf` from `"0"` to `"2"`. Steam Input claimed the DualSense as virtual XInput (`controller.txt`: `Controller 0 uses xinput : true`) and hid the native `054c:0ce6` HID device from Wine.
  - *Solution & verification:* User set Steam **RDR2 → Properties → Controller → `Disable Steam Input`**. Verified `localconfig.vdf` returned to `"UseSteamControllerConfig" "0"` and `controller.txt` logged `Opted-in Controller Mask Forced Off`; live in-game adaptive-trigger confirmation is pending the next launch. Avoid opening the Steam controller layout editor for `1174180`.
- **Graphics tuning for 60 Hz MacBook streaming (`2026-12-07`):**
  - *Context:* With `vSync = 0` and Auto `0.50` settings at native `2560×1664`, the RX 9060 XT ran uncapped at `~100 FPS` (`92–98%` busy, `3160–3208 MHz`, `157–158 W`) while streaming to a `60 Hz` MacBook display.
  - *Changes:* Backed up `/mnt/games/SteamLibrary/steamapps/compatdata/1174180/pfx/drive_c/users/steamuser/Documents/Rockstar Games/Red Dead Redemption 2/Settings/system.xml` to `system.xml.bak-20261207` and upgraded 24 settings (preserving CRLF + valid XML): `anisotropicFiltering = 4` (16x), `asyncComputeEnabled = true`, `sharpenIntensity = 0.500000`; raised `lightingQuality`, `reflectionQuality`, `waterQuality`, `waterReflectionQuality`, `waterRefractionQuality`, `farShadowQuality`, `shadowGrassShadows`, `terrainShadowQuality`, `treeQuality`, `furDisplayQuality`, `particleLightingQuality` to `High`; raised `ssao`, `ambientLightingQuality`, `tessellation`, `POMQuality`, `deepsurfaceQuality`, `decalQuality`, `mirrorQuality`, `particleQuality`, `volumetricsRaymarchQuality`, `volumetricsLightingQuality` to `Ultra`. Kept `vSync = 0`, native `1:1` scaling, `waterSimulationQuality = 2`, `scatteringVolumeQuality = High`, and heavy traps (`MSAA`, `treeTessellationEnabled`, `ssaoFullScreenEnabled`, `volumetricsRaymarchResolutionUnclamped`) off.
  - *Status:* File verified intact after the `00:20–00:28` run; live FPS / frame-time check after tuning is **not yet measured** (game closed before checking FPS).
- **Session checkpoint (`2026-12-08 00:33 CET`; updated `2026-12-20`):**
  - *Live verification (`2026-12-13 00:13 CET` run):* `DualSenseRDR2.log` confirmed `controller: DualSense USB (in 64, out 48 bytes, gyro cal ok)`, `haptics output: Speakers (DualSense Wireless Controller)` (`4 ch, 48000 Hz, float (32 bit), buffer 1440 frames, latency 35.0 ms`), `XInput hook: GetState ok, SetState ok`, `83 texts added`, and live adaptive-trigger auto-align (`WEAPON_REVOLVER_DOUBLEACTION: shot point 204 -> 191`). `DualSenseRDR2.ini` now uses `[Lightbar] Brightness=0.2`; `system.xml` retains `taa=Medium`, `tripleBuffered=false`, `anisotropicFiltering=4`, `vSync=0`, `scalingMode=kSettingScale_Mode1o1`, with `screenWidthWindowed/HeightWindowed=2560x1664` (`windowed=2`) and `kSettingLevel_Custom` saved on `farShadowQuality`/`waterQuality`/`volumetricsQuality`.
  - *LACT GPU profile (`2026-12-20`):* Added auto-switching `RDR2` profile via `/run/lactd.sock` (`/etc/lact/config.yaml`, `RDR2.exe` -> `performance_level: manual`, `power_profile_mode_index: 1` `3D_FULL_SCREEN`, `power_cap: 175.0`, `fan_control_enabled: false`). Verified `lact cli profile list` includes `RDR2` and idle stays `Default`.
  - *Still unapplied (`2026-12-20`):* `mangohud` is not installed (no 60 FPS cap for Moonlight), and live FPS headroom / `1.25×` resolution scale (`kSettingScale_Mode5o4`) remain unmeasured/unapplied.

## Elden Ring offline modding & 60 Hz MacBook streaming (2026-12-09)

**Platform / Versions:** Arch Linux `7.3.6-arch1-2`, Steam `AppID 1245620` (`eldenring.exe` `2.7.2.0` / Patch `1.17.2` + Shadow of the Erdtree + Tarnished Pack), `Proton - Experimental` (`11.0-100`), `me3 0.13.0` (Mod Engine 3), RX 9060 XT (`lact 0.10.1-1`), `scx_bpfland`, Moonlight `2560×1664@60` HEVC `60 Mbps`.

- **Requirements:** Keep vanilla Steam online play untouched while adding an offline modded launch path with: (1) PS5 DualSense button icons, (2) true `2560×1664` (16:10) fullscreen without 16:9 black bars, (3) pulled-back camera distance + slight FOV bump, (4) max graphics (Ray Tracing off), and (5) a LACT GPU profile preventing `amdgpu` downclocking under Elden Ring's 60 FPS cap.
- **Solution (non-destructive; zero files modified in `/mnt/games/SteamLibrary/steamapps/common/ELDEN RING/`):**
  1. *Save backup:* Backed up `ER0000.sl2` to `~/.local/state/eldenring-backups/ER0000.sl2.bak-20261209`.
  2. *Mod Engine 3 (`me3 0.13.0`):* Downloaded `me3-linux-amd64.tar.gz` (SHA-256 `f31579deebf75b4702059694b664bdd8917c4773ab0c266715ca8f92e1e93fc1` verified against `attestations.intoto.jsonl`) and ran `install-user.sh` (`~/.local/bin/me3`, `~/.local/share/me3/windows-bin/`). Kept under `$HOME` (never `/usr`) for Steam Linux Runtime access.
  3. *Staged mods in `~/.config/me3/profiles/eldenring-offline-mods/`:*
     - **PS5 DualSense icons:** `losh11/EldenRingGamepadUI` commit `39765d4` (`dualsense-ui/menu/hi/01_common.sblytbnd.dcx`, updated for Tarnished Pack / `1.17.2`).
     - **16:10 / remove black bars:** `e5h/ME2_EldenRingMods` `V1.0.0` (`UltrawideFix.dll`, zip SHA-256 `37627a3430a294c06b9db2fcdcf5baee4ac8aee7263af5de11507556e2e329b3`); verified exact unique AOB hit at `0x19ee6ba + 0x94 = 0x19ee74e` (`74 -> eb`) on `eldenring.exe 2.7.2.0`.
     - **Camera distance & FOV:** `EneSuckSoi/zzostoom-quality-of-life` `v1.2.0` (`zzostoom_qol.dll`, archive SHA-256 `98abf53b2ada8b33cdca983db91e835ba68b10f61c102c4c9d64baf22a369fcc`, built with `llvm-mingw` UCRT for `2.7.2.0`). Configured `zzostoom_qol.ini` with `distance = 1.300`, `fov_add = 5.000`, `fps.unlock = 0` (keeps 60 FPS lock for Moonlight), and extra HUD/instant-roll toggles off by default (live in-game menu via hold **Create/Share (`View`)** or `HOME`). *(Rejected `Ioslmlaut/ERCameraZoom` `v1.0.0`/`v1.0.1` because its release DLLs import MSVC Debug CRT `MSVCP140D.dll`/`ucrtbased.dll`, absent in Proton.)*
  4. *Profile & launcher:* Created `~/.config/me3/profiles/eldenring-offline.me3`, wrapper `~/.local/bin/eldenring-offline` (`me3 launch --disable-arxan true -p eldenring-offline`), and desktop entry `~/.local/share/applications/eldenring-offline.desktop` (**Elden Ring (Offline Modded)**). `me3` disables online matchmaking servers and skips intro logos by default.
     - *DualSense L2/R2 camera-spin fix:* Launching via `me3` bypassed Steam's pre-launch injection of `SDL_GAMECONTROLLER_IGNORE_DEVICES` into `winedevice.exe`, causing Wine to open **both** Steam Input's virtual Xbox 360 pad (`/dev/input/event275`) **and** the raw DualSense (`/dev/hidraw13`, `054c:0ce6`) — making raw DualSense `Z`/`Rz` trigger axes spin the camera on R2 and misbehave on L2. Fixed in `~/.local/bin/eldenring-offline` by exporting `SDL_GAMECONTROLLER_ALLOW_STEAM_VIRTUAL_GAMEPAD=1`, `SDL_GAMECONTROLLER_IGNORE_DEVICES="0x054C/0x0CE6,0x054C/0x0DF2,0x054C/0x09CC,0x054C/0x05C4"`, `SDL_JOYSTICK_HIDAPI_PS5=0`, and `PROTON_DISABLE_HIDRAW="0x054C/0x0CE6,0x054C/0x0DF2,0x054C/0x09CC,0x054C/0x05C4"` before `me3 launch`.
  5. *Max graphics:* Wrote UTF-16LE `GraphicsConfig.xml` to `/mnt/games/SteamLibrary/steamapps/compatdata/1245620/pfx/drive_c/users/steamuser/AppData/Roaming/EldenRing/GraphicsConfig.xml` (`BORDERLESS`, `2560×1664`, `Auto-detectBestRenderingSettings = OFF`, all quality tags at `MAX`/`HIGH` per `eldenring.exe` string table, `MotionBlur = DISABLE`, `RaytracingQuality = DISABLE`).
  6. *LACT GPU profile:* Added auto-switching `Elden Ring` profile via `/run/lactd.sock` (`eldenring.exe` -> `performance_level: manual`, `power_profile_mode_index: 1` `3D_FULL_SCREEN`, `power_cap: 175.0`; no root hooks needed since `scx_bpfland` is already active and Elden Ring is 60 FPS-capped).
  7. *Steam Proton mapping (`me3` fallback fix):* First `me3 launch` failed with `unable to find installation of Proton runtime proton_8` because `CompatToolMapping` in `~/.local/share/Steam/config/config.vdf` had no `"1245620"` or `"0"` entry, causing `me3` to fall back to Steam Deck's `proton_8`. Backed up `config.vdf` to `~/.local/state/eldenring-backups/config.vdf.bak-20261209`, cleanly stopped Steam, added `"1245620" -> "proton_experimental"`, and relaunched Steam silently.
- **Verification (live launch `2026-12-09 23:58 CET`):**
  - Verified SHA-256 hashes for `me3`, `ME2_EldenRingMods`, and `zzostoom_qol`; confirmed via `objdump -p` all PE imports of `UltrawideFix.dll` and `zzostoom_qol.dll` resolve in Proton `1245620` `system32` (zero Debug CRT imports).
  - Live `eldenring-offline` launch confirmed `eldenring.exe 2.7.2.0` running with `dearxan::disabler::neuter_arxan finished`, Fossilize `1245620` shader cache active, `dualsense-ui/menu/hi/01_common.sblytbnd.dcx` overridden, `zzostoom_qol.log` reporting `Renderer ready: 2560x1664` and `Camera applied: 166 rows (normal camera: 4.9 m, FOV 53)` (up from `3.80 m` / `FOV 48`), and LACT auto-switching live to `Elden Ring` (`1 3D_FULL_SCREEN*`, `manual`, `175 W`). Post-launch `GraphicsConfig.xml` (`2026-12-10`) records `BorderlessScreenHeight=1440` alongside `FullScreenHeight=1664` (`BORDERLESS`, `UltrawideFix.dll` overrides 16:10).
- **Auto PC (1080p 157 FPS VRR) / Mac (2560×1664 60 FPS) borderless switching (`2026-12-24`):**
  - Backed up `GraphicsConfig.xml`, `zzostoom_qol.ini`, and `~/.local/bin/eldenring-offline` to `~/.local/state/eldenring-backups/*.bak-20261224`.
  - Updated `~/.local/bin/eldenring-offline` to detect `pgrep -f 'krfb-virtualmonitor.*sunshine-vm'` (or `ELDENRING_PROFILE=pc|mac` override) and automatically patch `GraphicsConfig.xml` (preserving BOM-less UTF-16LE + CRLF, keeping `ScreenMode = BORDERLESS` on both so switching monitors/windows on `DP-2` + `HDMI-A-1` is seamless) and `[fps]` in `zzostoom_qol.ini`:
    - `pc`: `1920×1080` `BORDERLESS`, `unlock=1`, `limit=157` (stays inside `DP-2`'s `48–165 Hz` FreeSync VRR window).
    - `mac`: `2560×1664` `BORDERLESS`, `unlock=0`, `limit=60` (60 Hz Moonlight lock).
  - Verified live on `DP-2`: `eldenring.exe` running, LACT auto-switched to `Elden Ring`, `GraphicsConfig.xml` at `BORDERLESS` `1920×1080`, and `zzostoom_qol.log` reporting `FPS: monitor up to 165 Hz` + `FPS: frame limit 157`.
- **Map/menu FreeSync VRR brightness pulsing fix (`2026-12-25`):**
  - *Symptom & cause:* On `DP-2` (`Acer XV242Y`, `1920×1080@164.83 Hz`, `Vrr: Automatic` via `vrr-allow-games`), Elden Ring's Map screen showed visible brightness pulsing caused by rapid frame-time swings across the `48–165 Hz` VRR/LFC range.
  - *Solution & verification:* Backed up `~/.config/kwinrulesrc` to `~/.local/state/kde-display-backups/kwinrulesrc.bak-20261225`, prepended a per-game rule `vrr-disable-eldenring` (`adaptivesync=false`, `adaptivesyncrule=2`, `wmclass=(?i)^(steam_app_1245620|eldenring[.]exe)$`, `wmclassmatch=3`; `WM_CLASS` verified via `xprop` as `steam_app_1245620`) ahead of `vrr-allow-games`, and reloaded KWin via `qdbus6 org.kde.KWin /KWin reconfigure` (other games retain `Vrr: Automatic`). User confirmed live on the Map screen that pulsing stopped.
- **Steam Overlay & `F12` screenshots broken under `steamrt64` client (`2026-12-25`):**
  - *Symptom & cause:* Pressing `F12` saved no screenshots and Steam's overlay/FPS counter never appeared in `eldenring-offline`. Steam's 64-bit `steamrt64` client (`Dec 16`, `BuildID 1797451042`, `steamrt64/gameoverlayui` + `steamrt64/gameoverlayrenderer.so`) added the `k_EBeginLayer` render-stream command, while `me3 0.13.0` hardcoded and prepended the stale `Nov 13` legacy `~/.local/share/Steam/ubuntu12_64/gameoverlayrenderer.so` into `LD_PRELOAD` — causing `gameoverlayui` to log `Warning: Game claims to have rendered, but render stream is not empty.` (`×119`) and enter its 20-minute self-disable backoff (`Warning: The game hasn't rendered a frame from us in over 10 seconds.`).
  - *Solution & verification:* Backed up `me3 0.13.0` to `~/.local/state/eldenring-backups/me3-0.13.0-20261225/` and atomically upgraded `~/.local/bin/me3` and `~/.local/share/me3/windows-bin/{me3-launcher.exe,me3_mod_host.dll}` to **`me3 v0.14.0`** (`me3-linux-amd64.tar.gz` SHA-256 `0284fe3e7b223f3f8d7cfbd6011915f3916375e94f417dc266613a10adcfba17` verified against GitHub digest and `attestations.intoto.jsonl`), which prefers `steamrt64/gameoverlayrenderer.so` when present. Verified live on relaunch: `/proc/<pid>/maps` loads `steamrt64/gameoverlayrenderer.so` + `steamrt64/steamoverlayvulkanlayer.so`, `gameoverlayui` logs 0 warnings, Steam FPS overlay renders in-game, and pressing `F12` saved `~/.local/share/Steam/userdata/493646523/760/remote/1245620/screenshots/20261225172931_1.jpg`.
- **PC 165 Hz FPS optimization (P-core pinning + split PC/Mac graphics preset, `2026-12-25`):**
  - *Symptom & cause (measured live on `eldenring.exe 2.7.2.0`, `i5-14600KF`, `RX 9060 XT`, `scx_bpfland 1.1.5 -m all`, `Proton - Experimental 11.0-20261221` with `/dev/ntsync` and `vkd3d-proton 3.2.0`):* (1) Under `scx_bpfland -m all` (`affinity 0-19`), `eldenring.exe`'s main thread (`~84%` CPU) landed on 4.0 GHz E-cores (`cpu12–19`) in `30–40%` of samples, `GXWorker:1..5` (`~25%` each) in `20–50%`, and `FD4JobWorker:1..4` in `30–50%`, starving the GPU (`SCLK 1722–2030 MHz`, `63.9 W`). Live pinning with `taskset -a -pc 0-11` dropped E-core hits to `0/10` across all hot threads and immediately boosted GPU `SCLK` to `2721–2917 MHz` (`102.1 W`, `GXWorker` `24% -> 27.9%`; full `0-11` with SMT also beat 6P-only `0,2,4,6,8,10` on `GXWorker` throughput `132.7–134.0%` vs `121.3–125.0%`). (2) `GraphicsConfig.xml` kept all `MAX` settings from the 60 Hz Mac profile, pushing GPU load to `82–87%`, and `zzostoom_qol.ini` remained capped at `157` FPS from when VRR was enabled.
  - *Solution:* Backed up `eldenring-offline`, `GraphicsConfig.xml`, and `zzostoom_qol.ini` to `~/.local/state/eldenring-backups/*.bak-20261225-pcopt` and updated `~/.local/bin/eldenring-offline` to:
    1. Export `PROTON_CPU_TOPOLOGY="12:0,1,2,3,4,5,6,7,8,9,10,11"` alongside `taskset -c 0-11` on both profiles so Wine reports 12 P-core threads matching the Linux affinity mask (leaving E-cores `12–19` free for desktop/OS). *Critical note:* `taskset -c 0-11` alone without `PROTON_CPU_TOPOLOGY` crashes `eldenring.exe` at startup (`[Dantelion2 Panic] ..\..\Source\Sound\Wwise\MoWwiseMan.cpp(883) Failed MagicOrchestra_Wwise::MOSoundManager::Initialize()`, `0x141ebcef9` `movl $0xdeadba, 0x0`) when Wwise spawns `AK::IOThread` and assigns an affinity bit outside `0-11` based on the 20-CPU Windows count.
    2. Hold CPU `performance` EPP on `pc` only via `powerprofilesctl launch -p performance -r "Elden Ring PC 165Hz" -i eldenring-offline -- ...` (auto-reverts to `balanced` on game exit; `mac` stays on `balanced`).
    3. Split `GraphicsConfig.xml` presets cleanly per profile: `pc` (`1920×1080`, `unlock=1`, `limit=165`) keeps `TextureQuality=MAX`, `Antialiasing=HIGH`, `WaterSurfaceQuality=HIGH`, `GIDataQuality=HIGH`, `MotionBlur=DISABLE`, `RaytracingQuality=DISABLE`, and tunes `GrassQuality`, `ShadowQuality`, `VolumetricEffectQuality`, `EffectsQuality`, `SSAO`, `LightingQuality`, `ReflectionQuality`, `ShadeQuality` to `HIGH` + `DepthOfField` to `MEDIUM`; `mac` (`2560×1664`, `unlock=0`, `limit=60`) restores all `MAX`.
  - *Verification:* Passed `bash -n`, dry-run round-trip tests (`pc -> mac -> pc` verified valid XML, BOM-less UTF-16LE, `lf_only=0`, exact `[fps]` INI updates), and `powerprofilesctl launch` + `taskset -c 0-11` wrapper check (`performance` active inside, `0-11` affinity, controller env vars preserved, `balanced` restored on exit). Verified live launch (`systemd-run --user` `eldenring-offline`): `eldenring.exe` running stably with `affinity 0-11`, `WINE_CPU_TOPOLOGY=12:0..11`, `powerprofilesctl == performance`, LACT auto-switched to `Elden Ring`, `GraphicsConfig.xml` applied (`1920×1080` `BORDERLESS`, `TextureQuality=MAX`, tuned `HIGH`/`MEDIUM`), and `zzostoom_qol.log` confirming `FPS: frame limit 165`, `Renderer ready: 3 buffers, format 28, 1920x1080`, and `Camera applied: 166 rows (normal camera: 4.9 m, FOV 53)`.
- **Rollback:** Launch vanilla **Elden Ring** directly in Steam anytime (game directory untouched). To remove completely: delete `~/.local/bin/{me3,eldenring-offline}`, `~/.local/share/me3`, `~/.local/share/applications/eldenring-offline.desktop`, `~/.config/me3/profiles/eldenring-offline*`, and delete the `Elden Ring` profile in LACT.

## It Takes Two 60 Hz MacBook streaming & DualSense setup (2026-12-22)

**Platform / Versions:** Arch Linux `7.3.6-arch1-2`, Steam `AppID 1426210` (`ItTakesTwo.exe`, `BuildID 26237470`, Steam-native build without EA App), `Proton - Experimental` (`11.0-100`), `vds 0.4.0_rc1.dirty-4` (`vdsd.service` active), `lact 0.10.1-1`, `scx_bpfland`, Moonlight `2560×1664@60` (`hevc_vaapi` CBR `46,988,000 bps`, `Virtual-sunshine-vm`, `sink-sunshine-stereo`).

- **DualSense capabilities & setup:**
  - Binary inspection of `ItTakesTwo.exe` and `libScePad.dll` confirmed native DualSense (`054c:0ce6`) support via `libScePad.dll` for PlayStation glyphs, lightbar, and standard vibration (`scePadInit`/`scePadOpen`/`scePadGetControllerInformation`/`scePadReadState`/`scePadSetLightBar`/`scePadResetLightBar`/`scePadSetVibration`/`scePadSetVibrationMode`), with **no** PC calls to `scePadSetTriggerEffect` or `scePadSetAudioOutPath` (no adaptive triggers or 4-ch voice-coil audio haptics).
  - Rebooted from `7.3.7-2-cachyos-eac` back to stock `7.3.6-arch1-2` so `vds_hcd`/`vdsd.service` loaded and bound DualSense `A0:FA:9C:62:2D:FA` as virtual USB `054c:0ce6` (`/dev/hidraw14`, `uaccess` `rw`).
  - Backed up `~/.local/share/Steam/userdata/493646523/config/localconfig.vdf` to `~/.local/state/ittakestwo-backups/localconfig.vdf.bak-20261222` and added `"UseSteamControllerConfig" "0"` (Disable Steam Input) for `"1426210"` so `libScePad.dll` accesses the `vDS` DualSense directly (relying on `vds 0.4.0_rc1.dirty-4`'s `flags0=0x01` bit-1 fallback for vibration).
- **LACT GPU profile:** Added auto-switching `It Takes Two` profile via `/run/lactd.sock` (`/etc/lact/config.yaml`, `ItTakesTwo.exe` -> `performance_level: manual`, `power_profile_mode_index: 1` `3D_FULL_SCREEN`, `power_cap: 175.0` — initially `160.0` for 60 Hz Mac, raised to `175.0` for high-FPS PC play while staying a ceiling at 60 Hz — `fan_control_enabled: false`, no CPU `performance` hook so host stays on `balanced` + `scx_bpfland`). *(Update `2026-12-24`: editing the profile via `/run/lactd.sock` had also copied `manual` / `3D_FULL_SCREEN` / `175 W` into LACT's top-level `Default` `gpus:` block; reset `Default` via `set_gpu_config` + `confirm_pending_config` back to `performance_level: auto` with stock `160 W` cap while retaining all 4 game profiles and `auto_switch_profiles: true`, verified in `/etc/lact/config.yaml` and `/sys/class/drm/card1/device/power_dpm_force_performance_level == auto`.)*
- **Dual PC (165 Hz VRR) & Mac (60 Hz Moonlight) profiles:**
  - Base `/mnt/games/SteamLibrary/steamapps/compatdata/1426210/pfx/drive_c/users/steamuser/AppData/Local/ItTakesTwo/LocalSettings.Nuts` (keys/enums verified against `UHazeGameSettings` in `ItTakesTwo.exe`; game normalizes `"Framerate"` -> `"FrameRate"`): `WindowMode = WindowedFullscreen`, `VSync = Off`, `FrameRate = Unlocked`, `TextureQuality = Ultra`, `ShadowQuality = Ultra`, `DetailLevel = High`, `AntiAliasing = TAA`, `ShaderQuality = High`, `EffectsQuality = High`, `MaxAnisotropy = 16X`, `PostProcessingQuality = High`, `ResolutionScale = 100`.
  - Split DXVK presets under `~/.config/ittakestwo/`:
    - `dxvk-pc.conf` (for `DP-2` `1920x1080@164.83 Hz` FreeSync VRR): `dxgi.maxFrameRate = 157` + `dxgi.syncInterval = 1` (same VRR ceiling headroom + FIFO pacing as Deadlock; KWin `vrr-allow-games` already covers `steam_app_.*` / `.*[.]exe`).
    - `dxvk-mac.conf` (for Moonlight `Virtual-sunshine-vm` `2560x1664@60`): `dxgi.maxFrameRate = 60` (steady 60 FPS cap without VSync 33 ms stalls or uncapped GPU load).
  - Created `~/.local/bin/ittakestwo-profile` (`pc` | `mac` | `auto` | `status`) and `~/.local/bin/ittakestwo-launch` (runs `ittakestwo-profile "${ITTAKESTWO_PROFILE:-auto}"` then `exec "$@"`) and wired Steam Launch Options for `1426210` in `localconfig.vdf` (backup: `~/.local/state/ittakestwo-backups/localconfig.vdf.bak-20261222-launchopts`) to `/home/stasbebra2006/.local/bin/ittakestwo-launch %command%`. In `auto` mode, checking `pgrep -f 'krfb-virtualmonitor.*sunshine-vm'` automatically applies `mac` (`2560x1664`, `60 FPS`) during Moonlight streams and `pc` (`1920x1080`, `157 FPS` VRR) on desktop `DP-2` (updating both `dxvk.conf` copies and `"Resolution"` in `LocalSettings.Nuts`).
- **Verification (`2026-12-22`–`2026-12-23`):** Confirmed `vdsd`/`lactd`/`scx_loader`/`sunshine` active on `7.3.6-arch1-2`, `lact cli profile list` contains `It Takes Two` (`175.0 W`, `Default` when idle), Steam logged `Opted-in Controller Mask Forced Off` and `empty.vdf` for `1426210` with `DualSense Wireless Controller` (`DSa0fa9c622dfa`), `ItTakesTwo` ran cleanly on Moonlight (`2560x1664@60`) and on PC (`1920x1080`) through `ittakestwo-launch` (`21:41` launch confirmed `ItTakesTwo.exe` running and LACT auto-switching live to `It Takes Two`), and `ittakestwo-profile` toggles cleanly between `mac` and `pc`.
- **Caveat — DualSense BT (`vDS`) → wired USB mid-session disconnect (`2026-12-23`):** When the DualSense dropped off `vDS` Bluetooth (`usb 3-1`) at `5%` battery and was plugged in via wired USB (`usb 1-5.1`, `/dev/hidraw8`), Linux, Steam, and `winedevice.exe` all opened `/dev/hidraw8`, but the running `ItTakesTwo.exe` (`libScePad.dll`) did not hot-swap the active player slot onto the new USB device path (and plugging into PC USB disables DualSense Bluetooth). Restarting the game binds the wired DualSense cleanly while charging.
- **Rollback:** Clear `LaunchOptions` for `1426210` in Steam (or restore `localconfig.vdf.bak-20261222-launchopts`), delete `~/.local/bin/ittakestwo-{profile,launch}`, `~/.config/ittakestwo/`, `LocalSettings.Nuts`, and the two `dxvk.conf` files, restore `~/.local/state/ittakestwo-backups/localconfig.vdf.bak-20261222` (or re-enable Steam Input in Steam Properties), and delete the `It Takes Two` profile in LACT.

References: [Arch Steam setup](https://wiki.archlinux.org/title/Steam),
[Arch AMDGPU setup](https://wiki.archlinux.org/title/AMDGPU),
[CachyOS Easy Anti-Cheat (Linux v2) Wiki](https://wiki.cachyos.org/configuration/easy_anti_cheat/),
[Valve Proton](https://github.com/ValveSoftware/Proton),
[vDS GitHub Repository](https://github.com/hurryman2212/vds),
[DualSense for RDR2](https://github.com/OldKrab/rdr2-dualsense),
[Mod Engine 3 (`me3`)](https://github.com/garyttierney/me3),
[Elden Ring Gamepad UI](https://github.com/losh11/EldenRingGamepadUI),
[ME2_EldenRingMods](https://github.com/e5h/ME2_EldenRingMods),
[zzostoom Quality of Life](https://github.com/EneSuckSoi/zzostoom-quality-of-life).
