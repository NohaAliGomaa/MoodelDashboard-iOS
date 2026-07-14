# SCORM Offline Package Flow Patch

Implemented for iOS:

## Online remains unchanged
- `launch_url` / `content_url` still opens `scorm_player.php` online, so Moodle LMS tracking/resume/grading keeps working.
- Native SCORM progress read/save still uses:
  - `mod_scorm_get_scorm_user_data`
  - `mod_scorm_get_scorm_sco_tracks`
  - `local/mobileapi/scorm_track.php`
  - `mod_scorm_insert_scorm_tracks`

## Offline Option A — ZIP
When `packageurl` exists:
1. App downloads `packageurl` once while online.
2. App extracts it to `Application Support/OfflineWebContent/scorm_<cmid>/package`.
3. Offline WebView opens the local launch file, preferring:
   - backend `scorm_launch_filename`
   - playable SCO launch path
   - `index_lms.html`
   - `index.html`
4. Local files are served through the existing `OfflineHTMLServer` so WKWebView can load JS/CSS/images reliably.

> ZIP extraction requires the added Swift Package dependency: `ZIPFoundation`.

## Offline Option B — Path-based launch HTML/assets
When package ZIP is unavailable or protected:
1. App downloads `scorm_launch_html_url` while online.
2. It stores it locally as `scorm_launch_filename` (usually `index_lms.html`).
3. It replaces/injects `<base href>` to point to the local cached package folder.
4. It downloads `media_files[]` into the same relative structure under the local package folder.
5. It opens the local launch HTML offline.

## Important behavior
- The app does **not** use raw pluginfile `index_lms.html` URLs as the offline launch source.
- It uses the backend path-based `scorm_launch_html_url` and `scorm_content_base_url` metadata to keep relative assets valid.
- Offline progress is saved by the injected native SCORM API bridge and queued locally.
- When connectivity returns, queued progress syncs through `scorm_track.php` and `mod_scorm_insert_scorm_tracks`.
