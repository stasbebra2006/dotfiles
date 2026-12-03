# Linux (Arch): CPU power profile and loud fan spikes

**Platform / Scope:** Arch Linux desktop (`KDE Plasma Wayland`, Intel Core i5-14600KF, MSI B760 GAMING PLUS WIFI).

## Symptom on 2026-11-07

Machine: Intel Core i5-14600KF, MSI B760 GAMING PLUS WIFI (MS-7D98), Linux
`7.2.11-arch1-1`.

Desktop apps with a single runaway thread (`spotify` under `spotify-launcher` at
~120% CPU, Chromium/Helium renderer tabs, or TUI CLI tools such as `deepagents`)
caused CPU fans to ramp up audibly even when total system load was under 10%.

## Cause

1. **System power profile was set to `performance`:**
   `powerprofilesctl get` reported `performance`, setting Intel HWP
   `energy_performance_preference` (`EPP`) to `performance` on all 20 threads.
   Even at 99% idle, all P-cores remained locked at `5300 MHz` (5.3 GHz) and
   E-cores at `4000 MHz` (4.0 GHz), keeping idle core temperatures at 40–48°C
   and causing any single-thread load on a P-core to immediately spike
   `Package id 0` to 66–67°C+.
2. **BIOS C-states intentionally disabled (`current_driver: none`):**
   Although `CONFIG_INTEL_IDLE=y` and `CONFIG_ACPI_PROCESSOR_IDLE=y` are built
   into the kernel, `/sys/devices/system/cpu/cpuidle/current_driver` reports
   `none` and no `/sys/devices/system/cpu/cpu*/cpuidle/state*` directories exist
   (the kernel logs `process: using mwait in idle threads`). **Intel C-State**
   was intentionally disabled in the MSI BIOS because deep C-state transitions
   caused audible high-pitched VRM coil whine / buzzing on the motherboard.
   Because deep C-states (`C6`/`C8`) are disabled, P-state frequency/voltage
   scaling (`intel_pstate`) is the sole mechanism reducing idle power and heat;
   leaving the OS profile on `performance` prevented any idle downclocking or
   voltage reduction.
3. **Runaway Spotify process:**
   At the time of the report, `spotify` (`PID 1843677` + `1867056`) was pegging
   `Core 16` at 67°C until `app-spotify\x2dlauncher@....service` exited.

## Solution and verification

Switched the persistent `power-profiles-daemon` profile from `performance` to
`balanced`:

```sh
powerprofilesctl set balanced
```

Verified on 2026-11-07:

- `powerprofilesctl get` reports `balanced`.
- `/sys/devices/system/cpu/cpu*/cpufreq/energy_performance_preference` reports
  `balance_performance`.
- Idle `scaling_cur_freq` across all 20 threads (`cpu0`–`cpu19`) dropped from
  `5300 MHz` / `4000 MHz` down to `898–1565 MHz` (`0.9–1.5 GHz`).
- Idle P-core and E-core temperatures (`sensors coretemp-isa-0000`) dropped from
  `40–48°C` down to `31–34°C` (`Package id 0` at `38.0°C`).

## Optional BIOS improvements

- **Keep Intel C-State disabled** in the MSI BIOS to avoid motherboard VRM coil
  whine / buzzing (or, if ever testing C-states again, enable **Acoustic Noise
  Mitigation** / limit Package C-State to `C1E`). Because C-states are disabled,
  keep `powerprofilesctl` on `balanced` so P-states still downclock idle cores to
  ~800–1200 MHz.
- Increase **CPU Fan Step Up** delay (e.g. `0.7s–1.0s`) and/or lower **CPU Lite
  Load** in the MSI BIOS if brief single-core turbo bursts still trigger audible
  fan ramps.

## Spotify GPU crash fallback causing 140–152% CPU spikes (2026-11-20)

- **Symptom:** Even with `powerprofilesctl` on `balanced`, Spotify (`spotify-launcher 0.6.7-1`, `Spotify/1.3.8.620` / Chromium `151.0.7922.138`, Mesa `1:26.2.6-1`, Linux `7.2.14-arch1-1`, KDE Plasma Wayland) pegged its renderer (`spotify --type=renderer`, `Compositor`, `ThreadPoolForeg`, `CodecWorker`) at ~142–152% CPU, spiking P-cores to 65–69°C (`Package id 0` 68°C) and holding cores near 5.3 GHz / 4.0 GHz (`avg ~4.5 GHz`).
- **Cause:** Spotify defaulted to `--ozone-platform=x11` under XWayland while `WAYLAND_DISPLAY` was set. On every launch since at least 2026-11-06 (`coredumpctl list spotify`), its `--type=gpu-process` immediately segfaulted (`SIGSEGV` in `libEGL_mesa.so.0` -> `wl_proxy_create_wrapper` -> `pthread_mutex_lock`) 2–3 times, causing Chromium to fall back to `--use-gl=disabled` (CPU software compositing and video decoding).
- **Solution:** Created the unmanaged `~/.config/spotify-launcher.conf` to run Spotify natively on Wayland:
  ```toml
  [spotify]
  extra_arguments = ["--ozone-platform=wayland"]
  ```
- **Verification:** `spotify-launcher -v --skip-update --no-exec` assembled `["spotify", "--ozone-platform=wayland"]`. Launched Spotify detached via `systemd-run --user` and verified:
  - Zero coredumps (`coredumpctl list spotify --since "2 minutes ago"`).
  - `--type=gpu-process` runs with `--ozone-platform=wayland --render-node-override=/dev/dri/renderD128` (no `--use-gl=disabled`), holding `/dev/dri/renderD128` (`amdgpu`, `0000:03:00.0`, ~172 MiB VRAM), `/dmabuf:` surfaces, `libEGL_mesa.so.0`, and `libgallium-26.2.6-arch1.1.so`.
  - Idle Spotify CPU dropped from ~142–152% to 0.0%, average CPU clock dropped to `1107 MHz` (`800–1400 MHz`), and temperatures dropped from `68°C` to `Package id 0: 36°C` (cores `29–31°C`).
  - To revert, remove `~/.config/spotify-launcher.conf` and restart Spotify.
