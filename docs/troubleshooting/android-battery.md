# Android (OnePlus 8 Pro): Battery replacement (Mobileko) — before/after diagnostics

**Platform / Scope:** Android (OnePlus 8 Pro `IN2023` / OxygenOS `13.1.0.591(EX01)`, single-cell `BLP759` `4,510 mAh` design capacity, Wireless ADB from Arch Linux `stasbebra2006`). Companion to [Android phone setup](../android-phone.md).

**Status:** Replaced on 2026-12-12 at Mobileko (Prague, ~2,500 CZK with back cover). Under multi-cycle observation before deciding on a warranty claim (*reklamace*).

## Summary comparison (before vs. after)

| Metric | Original 2020 battery (before swap) | Mobileko replacement (2026-12-12, cycle 1) |
| --- | --- | --- |
| **Measured capacity (`Charge counter`)** | `3,109 mAh` (`68.9%`, 2026-11-26) / `3,028–3,050 mAh` (`67.1–67.6%`, 2026-12-12) | `3,494 mAh` (`77.5%` of `4,510 mAh`, locked after 1st full charge; `+385–466 mAh` / `+12–15%`) |
| **mAh per 1% step** | `~30.5 mAh` | `39.0 mAh` pre-calibration (`58%→46%`) → `34.9–35.0 mAh` post-100% (`100%→80%`) |
| **Battery temperature sensor (`temp`)** | Live: `25.1 °C` at idle (`PhoneTemp 27.0 °C`) | **Stuck at `24.0–24.1 °C`** across 6+ h (outdoors, 5G `SoC 60 °C`, 1.5 h charge `skin 36.7 °C`) — dummy ~10 kΩ resistor |
| **Internal resistance (`ΔV/ΔI`)** | Not measured under charge (high in practice; melted rapidly in winter cold) | `~85 mΩ` initial (`3,819 mV @ +315 mA` → `4,011 mV @ -1,957 mA`); steady `4,127–4,220 mV` under 5G load |
| **5G (`network-data-nr`) screen-on step** | `+2m 30s – +2m 49s` per 1% | `+3m 13s – +3m 48s` per 1% (~`+30–35%` longer on 5G) |
| **Wi-Fi screen-on step (`1440×3168 @ 60 Hz`)** | `+3m 22s – +4m 39s` per 1% | `+3m 38s – +4m 37s` per 1% |
| **BMS / hardware status** | `BatteryHwStatus=1`, `BatteryIcStatus=1` | `BatteryHwStatus=1`, `BatteryIcStatus=1`, `health=2` (good), NFC `mState=on` |

## Baseline before replacement (original 2020 cell)

### Capacity and live state

- **2026-11-26 (`android-phone.md` snapshot):** `3,109 mAh` at `100% status=full` (`68.9%` of `4,510 mAh`).
- **2026-12-12 12:09 CET (`dumpsys battery`):**
  - `level: 87%`, `Charge counter: 2,634,000` (`2,634 mAh` → extrapolated `3,028 mAh` full, `67.1%`)
  - `voltage: 4,156 mV`, `Battery current: +185 mA`
  - `temperature: 251` (`25.1 °C`), `PhoneTemp: 270` (`27.0 °C`)
  - `BatteryHwStatus: 1`, `BatteryIcStatus: 1`, `health: 2`
- **2026-12-12 12:09 CET (`dumpsys batterystats`):**
  - `Time on battery: 16h 12m 40s`, `Screen on: 55m 1s`, `Screen off: 15h 17m 39s` (`1h 7m` awake)
  - `Discharge: 823 mAh` (`Screen off: 492 mAh`, `Screen on: 331 mAh`) vs `actual drain: 1173–1263` (~27% of `4,510 mAh` → `823 / 0.27 ≈ 3,050 mAh`, `67.6%`)
  - Wi-Fi Deep Doze screen-off steps: `+1h 01m – +1h 06m` per 1% (~0.95%/h, ~30 mAh/h) — confirmed no runaway standby drain bug.
  - Display mode: `1440×3168 @ 60 Hz` (`mActiveModeId=3`, `peak_refresh_rate=60.0`, `oplus_customize_screen_refresh_rate=2`).
  - Minor background observations: `com.zhiliaoapp.musically` (TikTok) present in `SmartDozeService whiteList`; `com.life360.android.safetymapd` had `8m 46s` wakelocks + `2m 44s` GNSS.
- **Primary user symptom:** rapid percentage collapse outdoors in winter cold (not captured in an outdoor cold ADB trace before replacement; charging `ΔV/ΔI` also not captured on the old cell).

### 9-day daily history before replacement (`dumpsys batterystats --daily`)

| Window (CET) | Steps (daily % discharged) | Total discharge time (per 100%) | Screen-on time (per 100%) |
| --- | --- | --- | --- |
| 2026-12-11 → 12-12 | `139` | `14h 24m` | `5h 15m` |
| 2026-12-10 → 12-11 | `134` | `14h 12m` | `5h 14m` |
| 2026-12-08 → 12-09 | `139` | `11h 36m` | `4h 13m` |
| 2026-12-07 → 12-08 | `124` | `9h 32m` | `3h 16m` |
| 2026-12-06 → 12-07 | `141` | `16h 09m` | `4h 18m` |
| 2026-12-05 → 12-06 | `102` | `16h 40m` | `4h 36m` |
| 2026-12-04 → 12-05 | `251` | `7h 51m` | `3h 21m` |
| 2026-12-03 → 12-04 | `192` | `10h 22m` | `4h 42m` |

## After replacement (Mobileko, 2026-12-12)

- **Service:** Mobileko (`Upex Investments s.r.o.`, Prague), battery + back cover replacement (~2,500 CZK). Mobileko terms specify a 6-month warranty against battery capacity loss; Czech Civil Code (*Občanský zákoník*) protects consumers against defective repairs (30-day warranty claim deadline; free rework on first claim, refund on unfixable/repeated defect or >30-day delay).

### Timeline and measurements on 2026-12-12

1. **Pickup boot and commute home (`16:36:55` → `17:45`, `59% → 46%`):**
   - Booted at `59%`, `charge=2,275 mAh`, `volt=3,735 mV`, `temp=241` (`24.1 °C`).
   - Across 12 exact 1% drops (`58% → 46%`): `2,264 → 1,796 mAh` (`468 mAh`, exactly `39.0 mAh` per 1% → uncalibrated gauge FCC `~3,900 mAh`).
   - Voltage held cleanly under 5G/bright screen (`3,889 mV` resting, `3,678 mV` minimum dip; `3,819 mV` at `46%`, `+315 mA`).
   - `BatteryHwStatus: 1`, `BatteryIcStatus: 1`; `dumpsys nfc` showed `mState=on` (antenna still needs a real tap test).
2. **First charge to 100% (`17:48` → `19:41`, USB-PD fast-charge powerbank, `ChargerTechnology: 3`):**
   - Charging current reached `-1,957 mA` to `-2,201 mA` at `4.93–4.95 V` (`ChargeFastCharger: false` is expected for USB-PD; original 30W Warp Charge 30T not yet tested).
   - Initial impedance check: `3,819 mV` (`+315 mA`) → `4,011 mV` (`-1,957 mA`) ⇒ `ΔV/ΔI ≈ 192 mV / 2.272 A ≈ 85 mΩ` (healthy low internal resistance; at 2 min polarized: `4,142 mV` at `-2,201 mA`).
   - **Fuel-gauge FCC drop at `94%` (`+50m 57s`):**
     - Charged steadily from `48%` (`1,864 mAh`, `4,163 mV`) to `94%` (`+50m 52s`, `3,640 mAh`, `4,394 mV`) — **`+1,776 mAh`** entered the upper ~52% (`1,776 / 0.52 ≈ 3,415 mAh`).
     - At `+50m 57s`, full-charge termination recalculated FCC downward (`charge=3640 → 3494 mAh`), and OxygenOS stepped `94% → 100%` over 59 seconds (`+51m 03s` → `+51m 56s`) with zero further charge added.
     - After 35+ min additional float at `100% status=full` (`19:41`, `4,426 mV`, `-238 mA`): **`Charge counter: 3,494,000` (`3,494 mAh` = `77.5%` of `4,510 mAh`)**.
3. **First discharge from 100% (`19:41` → `22:56`, `100% → 80%`):**
   - `20:08` off-charger (`100%`): `4,367 mV` at `+140 mA`, `Charge counter: 3,461 mAh`.
   - `21:16` (`84%`, `1h 32m` total, `54m` SOT — Instagram 24m + 5G, `u0a159` video 25m): `560 mAh` across 16 steps (`35.0 mAh/%` exact), 5G steps `+3m 13s – +3m 48s` per 1%, Wi-Fi steps `+3m 38s – +4m 37s` per 1%, voltage `4,127–4,220 mV`, `Estimated screen on time: 6h 14m`.
   - `22:56` (`80%`, `3h 11m` total, `55m` SOT): `698 mAh` (`34.9 mAh/%`), `Charge counter: 2,796 mAh` (`2,796 / 0.80 = 3,495 mAh`), `voltage: 4,169 mV` (`+118 mA`).

### Identified defects on the replacement battery

1. **Low capacity out of the box (`3,494 mAh` / `77.5%`):** Already below the 80% replacement threshold and only `+385–466 mAh` (`+12–15%`) above the 6-year-old original pack.
2. **Non-functional / faked temperature sensor (`24.0–24.1 °C`):** Across 6+ continuous hours (`16:36` → `22:56`) covering Prague December outdoors, 5G load (`SoC 60 °C`, `PhoneTemp 31.0 °C`), 1h 32m fast charging (`skin` rose `32.4 °C → 36.7 °C`), and cool idle (`PhoneTemp 27.0 °C`), `battery` temperature never left `24.0–24.1 °C` (`temp=241` on every `Battery History` entry). Classic fixed ~10 kΩ dummy resistor replacing the real NTC thermistor.
   - **Operational safety caveat while testing:** Because the phone permanently reads `24.1 °C`, cell-level overheat cutoff and `< 0 °C` cold-charge lockout are blind (motherboard `skin` throttling at `45 °C` remains active as a partial fallback). **Do not charge from a powerbank outdoors in freezing weather** and avoid covered/overheated charging.

## Open follow-up checks (next 2–3 cycles)

1. Discharge down to `~10–15%` and inspect total `Discharge` mAh (check whether the bottom of the curve delivers extra charge beyond `3,500 mAh` or ends right around `3,500 mAh`).
2. Recharge uninterrupted `~15% → 100%` (+20 min) for cycle 2 and check whether `Charge counter` at `100% status=full` updates above `3,494 mAh`.
3. Test real-world winter cold stability outdoors, original **Warp Charge 30T** (`ChargeFastCharger: true`), **NFC** tap payment, and **wireless charging**.
4. Decide within 1–2 weeks whether to open a warranty claim (*reklamace*) at Mobileko citing both hardware defects (`77.5%` capacity + frozen `24.1 °C` thermistor).

## Diagnostic commands

```sh
adb shell 'dumpsys battery | grep -E "Charger voltage|Battery current|ChargerTechnology|ChargeFastCharger|Charge counter|level|voltage|temperature|status|PhoneTemp|BatteryHwStatus|BatteryIcStatus"'
adb shell 'dumpsys thermalservice | grep -iE "mName=(battery|skin|soc)"'
adb shell 'dumpsys batterystats | grep -E "Time on battery:|Screen on:|Discharge:|Actual drain|Computed drain|Estimated screen on"'
adb shell 'dumpsys batterystats | awk "/Battery History/,/^$/" | grep "temp=" | tail -n 20'
```

[All troubleshooting topics](README.md)
