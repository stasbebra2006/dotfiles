# Android (OnePlus 8 Pro): Blank Google Discover (`-1`) home screen pane

**Platform / Scope:** Android (OnePlus 8 Pro `IN2023` / OxygenOS `13.1.0.591(EX01)`, `OplusLauncher` `13.1.28` `targetSdk=33`, Google App `com.google.android.googlequicksearchbox` `17.78.14.ve.arm64` `targetSdk=37`). Companion to [Android phone setup](../android-phone.md).

**Status:** Diagnosed on 2026-12-04 from live `WindowManager`, `DrawerOverlayService`, `gfxinfo`, and `logcat` captures while the bug was actively occurring; fixes not yet applied.

## Symptom and evidence on 2026-12-04

Swiping right from the leftmost home screen pane (`-1` Google Discover overlay) very often displays empty space / wallpaper instead of the Google Discover search and feed page.

Live inspection via Wireless ADB (`dumpsys activity service DrawerOverlayService`, `dumpsys window windows`, `dumpsys gfxinfo`, `dumpsys activity com.android.launcher/.Launcher`, `dumpsys activity exit-info`, `logcat`) caught the overlay actively stuck in the blank state:

- **Not a network, account, or feed-loading failure:**
  - `OplusLauncher` (`com.android.launcher`, `pid 3932`, running continuously for `8d 15h`) was bound (`hasBound=true`, `flags=0x41` `BIND_AUTO_CREATE | BIND_IMPORTANT`) to `com.google.android.googlequicksearchbox/com.google.android.apps.gsa.nowoverlayservice.DrawerOverlayService` (`TNG:Acetone`, protocol `v=7&cv=9`) in process `:googleapp` (`pid 28651`).
  - Google App was already Doze-whitelisted (`user,com.google.android.googlequicksearchbox,10119`), standby bucket `5`, `RUN_ANY_IN_BACKGROUND=allow`, and `curAdj=0 (BTOP)` — not frozen or restricted.
  - Inside `DrawerOverlayService`, the Discover stream was fully loaded (`Launch State: Finished(result=CARDS_FULLY_RENDERED)`, `Render State: Finished(result=SUCCESS, error=null)`, `Image Load State: Finished(result=IMAGES_FULLY_RENDERED)`, `Number of slices: 7`, `82 views`, `105.70 kB` render nodes).
- **Live swipe trace at `12:28:03` CET:**
  - `OplusLauncher` faded its home icons (`DragLayer Alpha=0.0`) and forwarded the swipe over `ILauncherOverlay`.
  - `SlidingFragmentPeer` and `SlidingPanelLayout` executed the full open sequence: `12:28:03.075` `DRAGGING` / `showOverlay` -> `12:28:03.145` `OPENING` / `showOverlay` / `enableTouch` -> `12:28:03.201` `OPENED` / `enableTouch` (`mPanelPositionRatio=1.0`, `isPanelOpen=true`, `isOverlayShown=true`, `Window alpha=1.0`, `FLAG_NOT_TOUCHABLE`/`FLAG_NOT_FOCUSABLE` cleared), followed by `DiscoverStreamFragmentPeer.onFeedShow` at `12:28:03.222`.
  - All three resulting `WindowManager` relayouts on `GoogleDiscoverWindow` still passed **`viewVisibility=8` (`View.GONE`)**:
    ```text
    12-04 12:28:03.134  2251  6114 V WindowManager: Relayout Window{5459dfe u0 GoogleDiscoverWindow}: viewVisibility=8, oldvis=8, req=1440x3168
    12-04 12:28:03.151  2251  6114 V WindowManager: Relayout Window{5459dfe u0 GoogleDiscoverWindow}: viewVisibility=8, oldvis=8, req=1440x3168
    12-04 12:28:03.216  2251  3696 V WindowManager: Relayout Window{5459dfe u0 GoogleDiscoverWindow}: viewVisibility=8, oldvis=8, req=1440x3168
    ```
  - `dumpsys window windows` showed `Window #10 GoogleDiscoverWindow` with `mViewVisibility=0x8`, `mHasSurface=false`, `mDrawState=NO_SURFACE`, `mLastHidden=true`, `isVisible=false`, `isOnScreen=false`. `InputDispatcher` kept focus on `com.android.launcher/.Launcher`, and `logcat` logged `DISCOVER_ATF_RENDER_END (Timed Out)` inside `OverlayBinder.setActivityState` at `12:33:03.609`.
  - `dumpsys gfxinfo 28651` reported `GoogleDiscoverWindow/android.view.ViewRootImpl@9fe5fda (visibility=8)` with **`Total frames rendered: 2`** across 10.5 hours despite **7 separate right-swipes** (`07:42:35`, `07:42:38`, `10:38:51`, `10:42:45`, `11:28:07`, `11:39:47`, `12:28:03`), each dismissed after ~1.5–2 seconds.
- **Overnight trigger (`01:30:58` CET):**
  - `dumpsys activity exit-info com.coloros.assistantscreen` recorded an OxygenOS Athena kill at `2026-12-04 01:30:58.519` (`reason=13`, `subreason=2032`, `importance=125`, `description=32|K|M:223,75|J:100`), matching the exact `-11h02m` start time of `:googleapp` (`pid 28651`) and `:interactor` (`pid 28584`). (`:googleapp`'s own exit record had rolled past the 16-entry per-UID cap because `:search` was killed 16 times between `08:47` and `12:28` by `CachedClean` / Athena.)
  - `DrawerOverlayService` restarted in the background (`createdFromFg=false`) while `OplusLauncher` remained running.
  - Oplus hybridswap also swapped 100% of `:googleapp`'s anonymous memory (`RssAnon: 0 kB`, `VmSwap: 118880 kB`) when idle.

## Cause

1. **Stuck `DecorView` visibility (`View.GONE` / `8`) in Google App `TNG:Acetone` ↔ `OplusLauncher` (`13.1.28`, `v=7&cv=9`):**
   Inside `DrawerOverlayService` (`Google App 17.78.14.ve.arm64`, updated `2026-11-26`, `BuildType: DEV(1)`), `AcetoneOptions` stays stuck with `overlayVisible=false` and `enableToggleVisibilityOnStartStop=false` while `SlidingFragment` enters `isOverlayShown=true` / `isPanelOpen=true`. Calling `showOverlay()` updates `WindowManager.LayoutParams` (`alpha=1.0`, touch/focus flags) and invokes `relayoutWindow`, but never flips `ViewRootImpl`'s root view from `View.GONE` (`8`) back to `View.VISIBLE` (`0`). Without `viewVisibility=0`, `WindowManager` never creates a surface (`NO_SURFACE`), while `OplusLauncher` still fades `DragLayer` to `0.0`, leaving blank wallpaper/space on every swipe until the overlay window is torn down and recreated.
2. **OxygenOS Athena overnight kills (`subreason=2032`) under a long-lived launcher:**
   `OplusLauncher` stays alive for days/weeks while OxygenOS Athena periodically kills its bound `-1` processes (`:googleapp`, `:interactor`, `com.coloros.assistantscreen`) overnight even when Google App is Doze-whitelisted. Android then auto-restarts `DrawerOverlayService` in the background (`createdFromFg=false`) and `OplusLauncher` silently rebinds while stopped/screen-off, repeatedly re-entering the desynced window-visibility state.

## Proposed remedies (not yet applied)

1. **Immediate recovery (tears down the stuck `visibility=8` window and forces a clean foreground attach):**
   ```sh
   adb shell am force-stop com.google.android.googlequicksearchbox
   ```
   *(If `OplusLauncher` itself remains stuck with `DragLayer Alpha=0.0`, also run `adb shell am force-stop com.android.launcher`.)*
2. **Reduce overnight OxygenOS kills of `:googleapp`:**
   - **Settings -> Apps -> App management -> Google -> Battery usage**: enable **Allow background activity** (and **Allow auto-launch** if present).
   - **Settings -> Battery -> More settings**: disable **Sleep standby optimization** (triggers the overnight `subreason=2032` cleanup; also relevant to [delayed notifications](android-notifications.md)).
3. **Check Google App Beta / `17.78.14` regression:**
   - Google App reported `17.78.14.ve.arm64` (`BuildType: DEV(1)`, updated `2026-11-26`, `targetSdk=37`). If enrolled in the **Google App Beta** in Play Store, opt out and revert to stable (or test **Settings -> Apps -> Google -> Storage usage -> Clear cache** / **Uninstall updates**).
4. **Workaround / alternative if Google's `-1` overlay remains unstable on OxygenOS 13.1:**
   - Use a **Google Search bar widget** on Home Screen 0 (or the dock Google icon), which launches `SearchActivity` directly without `DrawerOverlayService`.
   - To disable the `-1` swipe pane completely via ADB instead:
     ```sh
     adb shell settings put secure assistant_screen_type 0
     adb shell settings put secure assistant_screen_type_left_enable 0
     ```
     *(Reboot afterward for `OplusLauncher` to drop the `-1` slot.)*

## Rollback / Undo

- Restore Google Discover as the `-1` screen if disabled via ADB (original values captured on 2026-12-04):
  ```sh
  adb shell settings put secure assistant_screen_type 2
  adb shell settings put secure assistant_screen_type_left_enable 0
  ```

## Diagnostic commands

```sh
# Check DrawerOverlayService state (AcetoneOptions, SlidingFragment, MotionEvents)
ssh phone 'adb shell "dumpsys activity service com.google.android.googlequicksearchbox/com.google.android.apps.gsa.nowoverlayservice.DrawerOverlayService | head -n 95"'

# Check whether GoogleDiscoverWindow is stuck at viewVisibility=0x8 / NO_SURFACE
ssh phone 'adb shell "dumpsys window windows | grep -A 30 \"GoogleDiscoverWindow\""'

# Check total frames rendered and ViewRootImpl visibility for :googleapp
ssh phone 'adb shell "dumpsys gfxinfo com.google.android.googlequicksearchbox:googleapp | grep -E \"Total frames|ViewRootImpl|visibility=\""'

# Watch WindowManager relayouts live while swiping right on Home Screen 0
ssh phone 'adb shell "logcat -v time | grep -E \"GoogleDiscoverWindow|DrawerOverlay\""'
```

[All troubleshooting topics](README.md)
