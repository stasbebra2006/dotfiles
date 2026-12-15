# Android (OnePlus 8 Pro): Battery replacement (Mobileko) — before/after diagnostics

**Platform / Scope:** Android (OnePlus 8 Pro `IN2023` / OxygenOS `13.1.0.591(EX01)`, single-cell `BLP759` `4,510 mAh` design capacity, Wireless ADB from Arch Linux `stasbebra2006`). Companion to [Android phone setup](../android-phone.md).

**Status:** Replaced on 2026-12-12 at Mobileko (Prague, ~2,500 CZK with back cover). Full `100% → 0% → 100%` wall-charge characterization completed on 2026-12-13. On 2026-12-15, the replacement back cover peeled/lifted on one side; pending warranty contact with Mobileko (re-glue + check if an alternate battery batch with a live NTC thermistor is available).

## Final verdict (2026-12-13)

The replacement pack is a **brand-new aftermarket cell (`~4,130–4,200 mAh` real usable capacity, ~92–93% of 4,510 mAh)** paired with a **miscalibrated aftermarket BMS board (`batt_cc=0`)**:

1. **Physical cell is strong (`+1,000–1,100 mAh` / `+33–35%` over original):**
   - Full discharge (`100% → true 0%` at `3,383 mV`): delivered **`~3,980 mAh`** (`3,494 mAh` counted + `486 mAh` hidden over `37m 46s` at `1%`).
   - Full wall-outlet recharge (`0% → 22:05` at `4,425 mV / -251 mA`): absorbed **`~4,130 mAh`** (`644 mAh` from `0→19%` + `3,486 mAh` integrated, of which `+675 mAh` entered *after* Android showed `100%`), extrapolating to **`~4,200 mAh`** at `<100 mA` taper.
   - Low internal impedance (`~85–135 mΩ` even near empty), no cold-weather collapse during a 2h 17m outdoor winter walk (`100% → 4%` lasted ~22.5 h / `~5h 43m – 6h 26m` SOT).
2. **Aftermarket BMS defects confirmed by kernel `OPLUS_KEVENT` (`charge_monitor`):**
   - **Wrong BMS design-capacity profile:** Kernel reported `batt_fcc@@3437`, `batt_soh@@89`, `batt_cc@@0` ⇒ implied BMS design capacity `3,437 / 0.89 ≈ 3,860 mAh` (not `4,510 mAh` for `BLP759`). Even after a full `0% → 100%` wall charge, `Charge counter` stayed locked at `3,437 mAh`, causing Android `100%` to appear at ~85% true charge (`normal_full_time@@79` min CV tail past `report_full_time@@11`) and `1%` to hold ~38 min (`~486 mAh`).
   - **Dummy temperature resistor (`24.0–24.1 °C`):** `batt_start_temp@@240`, `batt_max_temp@@241` across 90 min of charging (`skin` up to `41.8 °C`) and 2+ h outdoors in winter; persisted across full `0%` power-off and cold reboot (`240 ↔ 241` 1-LSB ADC jitter on a fixed ~10 kΩ SMD resistor).
   - **Operational safety rules:** Do **not** charge from a powerbank outdoors in freezing weather (`< 0 °C` lockout is blind), and avoid 30W Warp Charge (10–15W USB-PD at `~1.9 A` keeps `PhoneTemp` cool at `27–28 °C`).
3. **Software workaround installed (`RealBattery`, `cz.stas.realbattery`):**
   - Custom lightweight Android app (`/home/stasbebra2006/.gemini/antigravity/scratch/real-battery-pct/`) displays the calibrated real percentage (`0–100%`, `4,150 mAh` capacity) as a live monochrome status-bar icon (top-left) by tracking hardware `Charge counter` deltas on `2%–99%` and integrating live `BatteryManager.BATTERY_PROPERTY_CURRENT_NOW` (`mA`) during clamped top (`100%` CV tail) and bottom (`1%` tail) regimes.

## Summary comparison (before vs. after)

| Metric | Original 2020 battery (before swap) | Mobileko replacement (2026-12-12/13, verified) |
| --- | --- | --- |
| **Real usable capacity** | `3,109 mAh` (`68.9%`, 2026-11-26) / `3,028–3,050 mAh` (`67.1–67.6%`, 2026-12-12) | **`~4,130–4,200 mAh`** (`~92–93%` of `4,510 mAh`; `+1,000–1,100 mAh` / `+33–35%`) |
| **Reported BMS `Charge counter` (`batt_fcc`)** | `3,028–3,109 mAh` (accurate) | **`3,437 mAh`** (`batt_soh=89%`, `batt_cc=0` → wrong `~3,860 mAh` BMS profile) |
| **Battery temperature sensor (`temp`)** | Live: `25.1 °C` at idle (`PhoneTemp 27.0 °C`) | **Stuck at `24.0–24.1 °C`** (fixed ~10 kΩ dummy resistor; persisted across `0%` reboot) |
| **Internal resistance (`ΔV/ΔI`)** | Not measured under charge (collapsed in winter cold) | `~85 mΩ` mid-SOC (`3,819 → 4,011 mV` over `2.27 A`), `~135 mΩ` even at `0.0 mAh` empty |
| **Full-cycle runtime (real use)** | `7h 51m – 16h 40m` total; `3h 16m – 5h 15m` SOT (`102–251%`/day) | `~22.5–24h` total (`100% → 0%`); `~5h 43m – 6h 26m` SOT; steady outdoors in winter |
| **5G (`network-data-nr`) screen-on step** | `+2m 30s – +2m 49s` per 1% | `+3m 13s – +3m 48s` per 1% (~`+30–35%` longer on 5G) |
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
  - Wi-Fi Deep Doze screen-off steps: `+1h 01m – +1h 06m` per 1% (~0.95%/h, ~30 mAh/h).
  - Display mode: `1440×3168 @ 60 Hz` (`mActiveModeId=3`, `peak_refresh_rate=60.0`, `oplus_customize_screen_refresh_rate=2`).
  - Minor background observations: `com.zhiliaoapp.musically` (TikTok) in `SmartDozeService whiteList`; `com.life360.android.safetymapd` had `8m 46s` wakelocks + `2m 44s` GNSS.
- **Primary user symptom:** rapid percentage collapse outdoors in winter cold (not captured directly in an outdoor cold ADB trace before replacement).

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

## After replacement — full test log (2026-12-12 → 2026-12-13)

- **Service:** Mobileko (`Upex Investments s.r.o.`, Prague), battery + back cover (~2,500 CZK). Mobileko terms specify a 6-month warranty against capacity loss; Czech Civil Code (*Občanský zákoník*) provides consumer protection against defective repairs (30-day *reklamace* limit; free rework first, refund on unfixable/repeated defect or >30-day delay).

1. **Pickup & first powerbank charge (`2026-12-12 16:36 → 19:41`):**
   - Booted at `59%` (`2,275 mAh`, `3,735 mV`, `temp=241`). `58%→46%` ran `39.0 mAh/%` (~`3,900 mAh` initial gauge estimate).
   - Charged via USB-PD powerbank (`ChargerTechnology: 3`, `-1.96` to `-2.20 A`); at `94%` (`+50m 57s`, `4,394 mV`) BMS dropped `Charge counter` `3,640 → 3,494 mAh` and stepped `94%→100%` in 59s. Powerbank cut off early at `4,426 mV` (`-238 mA`).
2. **Full cycle 1 discharge + outdoor cold test (`2026-12-12 19:41 → 2026-12-13 19:07`):**
   - Overnight standby on Wi-Fi reached up to `3h 05m` per 1%.
   - 2h 17m winter walk (`43% → 26%`, `-17%` / `594 mAh`): stable voltage (`3,660–3,775 mV`, one peak burst dip to `3,579 mV` at `42%`), no cold collapse.
   - `100% → 4%` took ~22.5 h (`23h 52m` per 100% daily rate, `5h 43m – 6h 26m` SOT); at `4%` (`125 mAh`), voltage was still `3,556 mV` under `+857 mA` load, and at `1%` (`32 mAh`) still `3,661 mV` under `+384 mA`.
   - **10s live logger (`1%` tail, `18:28:58 → 19:07:25`):** `Charge counter` hit `0.0 mAh` at `18:29:39` (`3,663 mV`), then phone ran **37m 46s more** delivering **`+485.9 mAh`** smoothly down to true `0%` shutdown at **`3,383 mV`** (`+745 mA`) ⇒ **`3,494 + 486 ≈ 3,980 mAh`** delivered on cycle 1.
3. **Full wall-outlet recharge (`2026-12-13 19:12 → 22:05`):**
   - `0% → 19%`: `644 mAh`.
   - **30s live logger (`19:28:51 → 21:49:11` + final reading `22:05:53`):**
     - Hit `100%` (`status=5`, `3,494 mAh`) at `21:02:38` while still charging at **`-1,467 mA`** (`4,377 mV`).
     - At `21:16:41` (`-888 mA`, `4,400 mV`), BMS dropped `Charge counter` further to **`3,437 mAh`**.
     - By `21:49:11` (`-353 mA`, `4,421 mV`): `+3,401.9 mAh` added since `19%` (`4,045.9 mAh` total).
     - By `22:05:53` (`-251 mA`, `4,425 mV`, `PhoneTemp 28 °C`): `+84.1 mAh` more ⇒ **`~4,130 mAh` total poured in** (`+675 mAh` past `100%`), heading to `~4,200 mAh` at full termination.
   - Kernel `OPLUS_KEVENT` (`22:41:22`) confirmed: `batt_fcc@@3437`, `batt_soh@@89`, `batt_cc@@0`, `batt_start_temp@@240`, `batt_max_temp@@241`, `report_full_time@@11`, `normal_full_time@@79`, `full_reason@@full_normal`.

## Diagnostic commands

```sh
adb shell 'dumpsys battery | grep -E "Charger voltage|Battery current|ChargerTechnology|ChargeFastCharger|Charge counter|level|voltage|temperature|status|PhoneTemp|BatteryHwStatus|BatteryIcStatus"'
adb shell 'dumpsys thermalservice | grep -iE "mName=(battery|skin|soc)"'
adb shell 'logcat -d | grep -E "BSP_KEVENT_RECORD|charge_monitor|batt_fcc" | tail -n 10'
adb shell 'logcat -d | grep -i RealBattery | tail -n 15'
```

[All troubleshooting topics](README.md)
