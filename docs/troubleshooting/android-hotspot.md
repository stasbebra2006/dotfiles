# Android (OnePlus 8 Pro) & macOS: Hotspot ~3-minute internet delay

**Platform / Scope:** Android (OnePlus 8 Pro `IN2023` / OxygenOS `13.1.0.591(EX01)`, O2.CZ SIM 1, Qualcomm `OffloadHalHidlImpl` tethering offload) tethered to macOS (`stanislavs-macbook-air`, Tailscale MagicDNS). Companion to [Android phone setup](../android-phone.md).

**Status:** Diagnosed on 2026-12-03 from the 2026-12-02 hotspot session logs; fixes not yet applied.

## Symptom and evidence on 2026-12-02 (captured 2026-12-03)

After turning on the phone's Wi-Fi hotspot and connecting a laptop (such as the MacBook), the client joins Wi-Fi but has no working internet for roughly 3 minutes before connectivity recovers.

Cross-referencing phone logs (`dumpsys tethering`, `dumpsys network_stack`, `dumpsys connectivity`, `dumpsys wifi`, `dumpsys carrier_config`, `ip rule`, `getprop`) and macOS unified logs (`/usr/bin/log show` for `configd`/`IPConfiguration`, `mDNSResponder`, `captiveagent`, `nesessionmanager`) captured a complete hotspot session on `2026-12-02` (`13:00:38`–`14:20:45` CET, `wlan2`, IPv4 `10.241.43.0/24` + O2.CZ IPv6 `/64`):

- **Phone handover and hotspot startup (`13:00:38` -> `13:01:13` CET):**
  - `dumpsys connectivity` held `NET_TRANSITION_WAKELOCK` for 30 seconds (`12:00:38.620Z` -> `12:01:08.240Z`) tearing down `wlan0` and switching upstream to cellular `rmnet_data2`.
  - `[wlan2.DHCP] Starting DHCP server.` did not begin until `13:01:13.621` (~35 seconds after toggle).
  - `dumpsys tethering` showed `isCarrierConfigAffirmsEntitlementCheckRequired: true` (`require_entitlement_checks_bool = true` on O2.CZ SIM 1), with `com.ses.entitlement.o2` (`uid=1001`) holding an active `NetworkRequest` without `NOT_VPN`.
  - `dumpsys tethering` reported active Qualcomm hardware offload (`OffloadHalHidlImpl`, `tether_offload_disabled=null`) with `NAT timeout update netlink errors during the last offload session: 3`, `[BpfCoordinator] ERROR`, and O2.CZ `data_stall_recovery_timers_long_array=[180000, 180000, 180000, 180000]` (180 seconds = 3 minutes).
  - `getprop` reported `[oplus.softap.band]: [5Gband4]` with CZ/EU DFS channels (`52–64`, `100–144`) in `SupportedChannelListIn5g`; SoftAP fell back to 2.4 GHz (`channel_frequency=2437`).
- **macOS client DNS blackout (`13:01:29` -> `13:05:12` CET, 3m 43s):**
  - `en0` associated at `13:01:29.462`. IPv6 SLAAC (`RTADV en0: Acquired`) completed in 85 ms (`13:01:29.547`), 2.7 seconds before IPv4 DHCP finished binding `10.241.43.55` / gateway `10.241.43.30` (`13:01:32.241`).
  - During that 2.7-second window (`13:01:29.55`–`13:01:29.70`), macOS routed DNS queries into Tailscale (`utun4`, MagicDNS `100.100.100.100` / `fd7a:115c:a1e0::53`) before Tailscale rebound its upstream forwarder. Tailscale returned **52 authoritative `ServFail` responses** (`flags: 0x8502`).
  - `mDNSResponder` negatively cached those `ServFail` answers and returned instant `reason: server error` **2,081 times** across running apps (Firefox, Safari/WebKit, Telegram, Outlook, Notes, OrbStack, Spotify, iCloud) without re-querying until `13:02:44`, one second after `nesessionmanager` logged `plugin NEVPNTunnelPlugin(io.tailscale.ipn.macsys[packet-tunnel][inactive]) did detach from IPC` (`13:02:43.206`).
  - `mDNSResponder` continued serving stale `expired: yes` cache entries until `13:05:12` (3m 43s after connecting).

## Cause

Three independent mechanisms stack depending on the client and phone state:

1. **macOS Tailscale MagicDNS `ServFail` negative-cache poisoning (primary cause on the MacBook):**
   IPv6 RA arrives ~2.7 seconds before IPv4 DHCP on the hotspot. Apps query Tailscale MagicDNS (`utun4`) before `tailscaled` updates its upstream DNS forwarder; Tailscale answers with `ServFail`, and macOS `mDNSResponder` caches those failures for ~75 seconds (with stale/expired fallback lingering up to ~3.5 minutes) while the Tailscale packet-tunnel extension stalls/detaches.
2. **Qualcomm hardware tethering offload + dual-stack LTE stall (affects any connected device):**
   On Snapdragon 865 (`SM8250`, kernel `4.19.157`), `OffloadHalHidlImpl` (`tether_offload_disabled=null`) logs netlink/BPF errors when forwarding dual-stack IPv4 + O2.CZ IPv6 `/64` traffic and can stall initial forwarded flows until offload resyncs or the 180-second `data_stall_recovery_timers` threshold triggers.
3. **Wi-Fi -> LTE handover, O2.CZ entitlement check, and 5 GHz DFS scan (affects any connected device):**
   - Toggling Hotspot while Wi-Fi is still connected incurs ~30–35 seconds in `NET_TRANSITION_WAKELOCK` plus O2.CZ's `com.ses.entitlement.o2` check. When Tailscale (`tun1`) is also active on the phone, `ip rule` (`uidrange 0-10095 -> table 1068`) routes `uid=1001` (`com.ses.entitlement.o2`) into `tun1` while Tailscale itself is reconnecting over cellular.
   - `oplus.softap.band=5Gband4` with EU/CZ DFS channels enabled can trigger up to a 60-second radar CAC wait before falling back to 2.4 GHz.

## Proposed remedies (not yet applied)

1. **Phone — disable Qualcomm hardware tethering offload (via ADB):**
   Forces standard Linux kernel software NAT/forwarding (equivalent to **Developer options -> Tethering hardware acceleration -> OFF**):
   ```sh
   adb shell settings put global tether_offload_disabled 1
   ```
2. **macOS — stop Tailscale MagicDNS from intercepting hotspot DNS:**
   - Permanent option *(safe when `~/.ssh/config` uses literal Tailscale IPs such as `100.81.30.113`)*:
     ```sh
     tailscale set --accept-dns=false
     ```
     *(Equivalent to unchecking **Use Tailscale DNS settings** in the Tailscale menu bar.)*
   - Manual immediate recovery if keeping MagicDNS enabled:
     ```sh
     sudo dscacheutil -flushcache && sudo killall -HUP mDNSResponder
     ```
3. **Phone UI — avoid DFS delay and handover lock:**
   - **Settings -> Connection & sharing -> Personal hotspot -> Hotspot settings**: set **AP band** explicitly to **2.4 GHz** (or a non-DFS 5 GHz band).
   - Turn Wi-Fi off briefly before toggling Hotspot on to avoid the ~30-second `NET_TRANSITION_WAKELOCK`.
   - When Tailscale is enabled on the phone during tethering, exclude `com.ses.entitlement.o2` in **Tailscale -> App Split Tunneling** (if listed) or pause Tailscale on the phone while tethering.

## Rollback / Undo

- Re-enable phone hardware tethering offload:
  ```sh
  adb shell settings delete global tether_offload_disabled
  ```
- Re-enable macOS Tailscale MagicDNS:
  ```sh
  tailscale set --accept-dns=true
  ```

## Diagnostic commands

```sh
# Phone: check offload setting, tethering log, and SoftAP band
ssh phone 'adb shell "settings get global tether_offload_disabled; getprop oplus.softap.band"'
ssh phone 'adb shell "dumpsys tethering | head -n 90"'
ssh phone 'adb shell "dumpsys network_stack | grep -iE \"wlan2\.DHCP|Dhcp\" | tail -n 30"'

# macOS: inspect DHCP/RA and MagicDNS ServFail events for a recent hotspot join
/usr/bin/log show --last 10m --predicate 'process IN {"configd", "mDNSResponder", "nesessionmanager"} AND (message CONTAINS "IPConfiguration" OR message CONTAINS "ServFail" OR message CONTAINS "server error" OR message CONTAINS "Tailscale")'
```

[All troubleshooting topics](README.md)
