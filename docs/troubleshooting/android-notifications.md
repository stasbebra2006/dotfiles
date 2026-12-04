# Android (OnePlus 8 Pro): Delayed notifications (Telegram & Doze/FCM)

**Platform / Scope:** Android (OnePlus 8 Pro `IN2023` / OxygenOS `13.1.0.591(EX01)`, kernel `4.19.157-perf+`, `org.telegram.messenger`, Google Play Services FCM). Companion to [Android phone setup](../android-phone.md).

**Status:** Diagnosed on 2026-12-03; fixes not yet applied.

## Symptom and evidence on 2026-12-03

Sporadic 5–16 minute push notification delays across apps. As a concrete example, a Telegram message reaction did not alert when sent and appeared silently roughly 16 minutes later.

Live traces collected over `ssh phone` via `dumpsys activity service com.google.android.gms/.gcm.GcmService`, `dumpsys activity exit-info org.telegram.messenger`, `dumpsys deviceidle`, `dumpsys notification`, and `logcat -b events` captured both the exact Telegram incident and system-wide FCM delays on the same day:

- **Captured Telegram incident (`20:00:19` -> `20:13:30`, seen `20:17:01` CET):**
  - `org.telegram.messenger` (`uid=10292`) was not in `dumpsys deviceidle whitelist` (only `com.tailscale.ipn` was user-whitelisted).
  - At `20:00:01`–`20:00:19`, Google FCM delivered three `priority=HIGH` pushes to `org.telegram.messenger`; at `20:00:19`, the notification was cancelled with `REASON_APP_CANCEL` (active/read on another session).
  - From `20:00:19` to `20:20:52`, `GcmService` received zero pushes for `org.telegram.messenger`.
  - At `20:10:16`, OxygenOS killed the cached Telegram process (`am_kill: CachedClean[(cch-empty)]`, `reason=13 OTHER KILLS BY SYSTEM`, destroying `org.telegram.messenger/.NotificationsService`) and killed it again at `20:17:00`.
  - At `20:13:29` (~13 minutes later), Android `JobScheduler` started `org.telegram.messenger/com.google.android.datatransport.runtime.scheduling.jobscheduling.JobInfoSchedulerService`, which incidentally woke the process, synced missed updates, and enqueued the reaction notification at `20:13:30` onto Telegram's silent channel (`0channel_silent_*`: `mImportance=2`, `mSound=null`, `mVibration=null`, `mShowBanner=false`). No sound or banner fired until the notification shade was opened at `20:17:01` (~16m 42s after `20:00:19`).
- **System-wide `NORMAL` / `REDUCED` FCM deferrals (`Enhanced GcmService Diagnostics` `[MSG_DELAYED]`):**
  - `com.ftband.mono`: `700s` (`11m 40s`, `pri=REDUCED`) and `116s` (`pri=REDUCED`)
  - `org.zwanoo.android.speedtest`: `651s` (`10m 51s`, `pri=NORMAL`)
  - `com.google.android.apps.photos`: `591s` (`9m 51s`, `pri=NORMAL`)
  - `com.kick.mobile`: `406s` (`6m 46s`, `pri=REDUCED`)
  - `com.google.android.gm`: `227s` (`3m 47s`, `pri=NORMAL`)

## Cause

1. **Missing `HIGH`-priority FCM push for muted/silent Telegram reactions (or desktop-active sessions):**
   Telegram servers often omit `HIGH`-priority wakeup pushes for reactions on muted/silent chats or shortly after another Telegram session (e.g., Desktop) was active, relying on an open background MTProto socket or the next sync.
2. **OxygenOS background process kills and Oplus Hans freezing:**
   Because `org.telegram.messenger` is not whitelisted from Doze/battery optimization, OxygenOS kills its cached process (`CachedClean`) within minutes, tearing down `.NotificationsService` so silent updates must wait for an incidental periodic job (`JobInfoSchedulerService`). Separately, `OplusHansManager` freezes non-whitelisted background UIDs within seconds even with the screen on (`scene: LcdOn`).
3. **Silent Telegram notification channel routing:**
   The affected chat routed its reaction alert to `0channel_silent_*` (`mImportance=2`, `mShowBanner=false`, no sound or vibration), hiding it until the notification shade was manually opened.
4. **Aggressive Light Doze deferring `NORMAL`/`REDUCED` FCM pushes:**
   `dumpsys deviceidle` reports `light_after_inactive_to=+4m0s0ms` and `light_idle_to=+5m0s0ms` (escalating 5–15+ minute maintenance windows). While in Doze (`Client Entering doze`), `GcmService` delivers `priority=HIGH` pushes immediately but queues `NORMAL` and `REDUCED` pushes until `Client Exiting doze` or screen unlock.

## Proposed remedies (not yet applied)

1. **Whitelist Telegram from Doze and OxygenOS background kills:**
   - Via ADB:
     ```sh
     adb shell dumpsys deviceidle whitelist +org.telegram.messenger
     ```
   - On phone UI *(separate OxygenOS background-management toggles)*: **Settings -> Apps -> App management -> Telegram -> Battery usage** -> enable **Allow background activity** and **Allow auto-launch**.
2. **Enable Telegram's persistent background socket and check reaction channels:**
   - In **Telegram -> Settings -> Notifications and Sounds -> Other**, enable **Keep-Alive Service** (and **Background Connection** if zero-delay sync is wanted even when FCM does not push).
   - Review **Reactions** and per-chat notification settings if sound/banners are desired instead of `0channel_silent_*` (`mImportance=2`).
3. **Optional per-app Doze whitelisting for other latency-sensitive apps:**
   - Whitelist specific packages (`adb shell dumpsys deviceidle whitelist +<pkg>`, e.g., Gmail, Monobank, Discord) rather than disabling Doze globally (`adb shell dumpsys deviceidle disable`, non-persistent across reboots) to preserve the ~69%-health battery.

## Rollback / Undo

- Remove a package from the Doze whitelist:
  ```sh
  adb shell dumpsys deviceidle whitelist -org.telegram.messenger
  ```
- Re-enable Doze if globally disabled (or reboot):
  ```sh
  adb shell dumpsys deviceidle enable
  ```

## Diagnostic commands

```sh
ssh phone 'adb shell "dumpsys deviceidle whitelist | grep -iE \"telegram|gms|tailscale\""'
ssh phone 'adb shell "dumpsys activity exit-info org.telegram.messenger | head -n 40"'
ssh phone 'adb shell "dumpsys activity service com.google.android.gms/.gcm.GcmService | tail -n 120"'
```

[All troubleshooting topics](README.md)
