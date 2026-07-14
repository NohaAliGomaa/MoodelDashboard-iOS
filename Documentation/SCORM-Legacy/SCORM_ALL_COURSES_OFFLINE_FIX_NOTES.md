# SCORM Offline For All Courses Fix

This patch removes the remaining behavior that made offline SCORM effectively work only for the already-tested cmid=62.

## What changed

1. `ScormPreCachingService.swift`
   - Removed the startup cache limits:
     - no `courseLimit = 8`
     - no `scormCmids.prefix(6)`
   - The service now scans every enrolled course returned by the dashboard.
   - It discovers SCORM activities using all available markers:
     - `modname`
     - `activityType` / `type`
     - `routeMode`
     - `routeApi`
     - `webviewUrl`
   - It deduplicates cmids per course so the same SCORM is not cached twice.
   - Every discovered SCORM runs the same package flow:
     - call `local_mobileapi_get_lesson`
     - read `packageurl`
     - download `package.zip`
     - validate ZIP header
     - unzip into the per-cmid folder
     - resolve `scorm_launch_filename` / `index_lms.html`
     - write `player.html` for offline WebView.

2. `ScormRepository.swift`
   - Offline mode no longer returns the remote Moodle `scorm_player.php` URL when a cached session exists but local `player.html` is missing.
   - It now always tries the per-cmid local `player.html`, and if it is unavailable, creates the friendly offline fallback page for that same cmid.

## Result

Offline SCORM storage is now keyed by each activity cmid:

`OfflineWebContent/scorm/<cmid>/package.zip`
`OfflineWebContent/scorm/<cmid>/package/`
`OfflineWebContent/scorm/<cmid>/player.html`

So cmid 62 is no longer special. Any SCORM that appears in any enrolled course and has a valid `packageurl` will be cached with the same flow.
