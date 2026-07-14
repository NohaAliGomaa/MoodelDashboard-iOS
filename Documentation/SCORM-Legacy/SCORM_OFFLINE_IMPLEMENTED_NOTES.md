# SCORM offline handling applied

Online stays unchanged:
- `launch_url` / `content_url` keeps opening Moodle `scorm_player.php` so LMS resume + tracking still work online.

Offline cache now uses the new backend fields from `local_mobileapi_get_lesson`:
- `packageurl`
- `scorm_launch_html_url`
- `scorm_launch_filename`
- `scorm_content_base_url`
- `media_files[]`

What changed:
1. `Lesson` domain model now includes the SCORM offline fields.
2. `MobileLessonDTO` now decodes these fields from the backend response.
3. `MobileLessonDTO.toDomain()` now passes them into `Lesson`.
4. `APIService.cacheOfflineWebContentIfNeeded` now saves:
   - all SCORM `media_files[]` preserving paths under `/mod_scorm/content/{itemid}/...`
   - the launch HTML from `scorm_launch_html_url`
   - package ZIP from `packageurl` when available
   - a local `player.html` wrapper that loads the local launch file through `OfflineHTMLServer`
5. Existing `ScormRepository` flow is now actually fed with those fields, so offline can choose local player while online keeps using remote player.

Important:
- If `packageurl` is present, ZIP extraction only runs when `ZIPFoundation` is added to the iOS target. Without it, Option B still works if `media_files[]` includes all SCORM assets and `scorm_launch_html_url` is present.
- Do not open raw `index_lms.html` pluginfile URLs directly. The code saves the backend-provided `scorm_launch_html_url` and injects/replaces `<base href>` to point to the local package folder.
