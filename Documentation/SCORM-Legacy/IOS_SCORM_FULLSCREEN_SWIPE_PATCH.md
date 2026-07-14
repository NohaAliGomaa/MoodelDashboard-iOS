# iOS SCORM Full Screen + Swipe Back Patch

Applied from Android `final_work_Sp` flow:

- `ScormPlayerViewController.swift`
  - Keeps the existing native SCORM JS bridge.
  - Saves every `LMSSetValue` immediately.
  - Flushes dirty tracks on `Commit`, `Finish`, `pagehide`, app background, WebKit process termination, and real view exit.
  - Prevents final close/save when entering SCORM full screen so progress is not accidentally closed.
  - Adds an iOS full-screen button that moves the same `WKWebView` into a full-screen controller, matching Android's dialog behavior without restarting the SCORM file.
  - Supports popup/new-window loads through the same WKWebView.

- Swipe back
  - Existing `SwipeBackEnabler` is now applied to the root and nested navigation stacks/screens so iOS edge-swipe back remains enabled even with hidden/custom navigation bars.
  - Right-edge swipe is kept for Arabic/RTL behavior, while the default iOS left-edge interactive pop remains enabled.
