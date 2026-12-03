# Linux audio troubleshooting

**Platform / Scope:** Arch Linux desktop (PipeWire, WirePlumber, EasyEffects, Firefox).

Detailed investigations live in [research/](research/README.md).

- [HyperX Cloud III S Wireless: pop after silence](research/hyperx-cloud-iii-s-audio-pop.md)
  — unresolved; evidence, completed tests, rollback state, sources, and proposed
  next steps. Latest recorded review: 2026-10-29. PipeWire was restored on 2026-10-28.

## Resolved fixes

### EasyEffects stereo balance (`FixBalance`) inactive when service stops

- **Symptom:** Headphone (`HyperX Cloud III S Wireless`) stereo balance felt off because `FixBalance` (`balanceOut=-0.16`) was inactive and `easyeffects_sink` was absent; WirePlumber fell back to the direct hardware sink (`alsa_output.usb-HP__Inc_HyperX_Cloud_III_S_Wireless_C1V5410BW4-00.analog-stereo`).
- **Cause:** The XDG-autostart unit `app-easyeffects\x2dservice@autostart.service` (`~/.config/autostart/easyeffects-service.desktop`) defaulted to `Restart=no` without PipeWire/WirePlumber ordering or binding.
- **Solution:** Created `~/.config/systemd/user/app-easyeffects\x2dservice@autostart.service.d/override.conf` with `[Unit]` ordering/binding (`After=`, `Wants=pipewire.service pipewire-pulse.service wireplumber.service`, `PartOf=pipewire.service`, `StartLimitIntervalSec=30s`, `StartLimitBurst=5`) and `[Service]` `Restart=on-failure`, `RestartSec=2s`, then ran `systemctl --user daemon-reload` and `systemctl --user restart 'app-easyeffects\x2dservice@autostart.service'`. (Note: `easyeffects 8.3.2-1` uses KConfig/Qt config under `~/.config/easyeffects/db/`, not GSettings.)
- **Verification (2026-11-15):** On `easyeffects 8.3.2-1`, `pipewire 1:1.6.10-1`, `wireplumber 0.5.18-1`: `systemctl --user show` confirmed `DropInPaths` and `Restart=on-failure`; `app-easyeffects\x2dservice@autostart.service` is `active (running)`; `pactl list sinks short` shows `easyeffects_sink`; `~/.config/easyeffects/db/easyeffectsrc` + `stereotoolsrc` show `lastLoadedOutputPreset=FixBalance`, `plugins=stereo_tools#0`, `balanceOut=-0.16`.

### Firefox silent Twitch streams (reload fails, clip navigation restores sound)

- **Symptom:** Twitch streams in Firefox (`159.0.1-1`) frequently started muted; reloading failed to restore audio, while opening a clip and navigating back unlocked sound.
- **Cause:**
  1. The `Audio Equalizer` (`0.2.1`, `{63d150c4-394c-4275-bc32-c464e76a891c}`) extension injected `data/content_script/page_context/inject.js` on `*://*/*` even when toggled `OFF` (`data/content_script/inject.js` only checked `whitelist`), attaching a `new AudioContext()` via `createMediaElementSource` on `"play"` events without ever calling `context.resume()` and setting `crossorigin="anonymous"` + `.load()` on non-`blob:` elements.
  2. Firefox had no `autoplay-media` Allow permission for `https://www.twitch.tv`, keeping the hooked `AudioContext` suspended on autoplayed/reloaded streams until user gesture navigation (opening a clip) unlocked audio.
- **Solution:** While Firefox was cleanly closed, removed `Audio Equalizer` from profile `~/.config/mozilla/firefox/0y3z6bd2.default-release-1790511115737` (`.xpi`, `extensions.json`, `addons.json`, `extension-preferences.json`, `addonStartup.json.lz4`, `prefs.js`, `storage/default/moz-extension+++419e7e4e-d403-457d-94ab-16a7d08b592c*`) while keeping `weave/addonsreconciler.json` intact so Firefox Sync recorded uninstall instead of re-syncing it, and inserted `('https://www.twitch.tv', 'autoplay-media', 1, 0, 0, ...)` into `permissions.sqlite` (`moz_perms`). Relaunched Firefox via `systemd-run --user`.
- **Verification (2026-11-15):** Post-relaunch checks on `firefox 159.0.1-1` confirmed `{63d150c4-394c-4275-bc32-c464e76a891c}` is absent from `extensions/`, `extensions.json`, and `prefs.js`, `weave/addonsreconciler.json` flipped `"installed": false`, remaining extensions stayed active, and `permissions.sqlite` retains `https://www.twitch.tv` `autoplay-media = 1` (live Twitch stream test pending user confirmation).

[All troubleshooting topics](README.md)
