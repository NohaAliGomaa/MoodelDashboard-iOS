# SCORM Offline ZIP Fix

What was fixed:

1. The app now prefers `packageurl` returned from `local_mobileapi_get_lesson` because it is the tokenized `media_serve.php?...forcedownload=1&token=...` URL. This avoids saving Moodle pluginfile/login/error HTML as `package.zip`.

2. `OfflineWebContentStore` now validates any existing `package.zip` before reusing it. If the old file is not a real ZIP, it is deleted and downloaded again while online.

3. Downloaded package files are validated before being saved as `package.zip`. If the server returns HTML/error text instead of ZIP bytes, the app logs a preview and does not poison the offline cache.

4. ZIP extraction is now safe. It extracts to a temporary `package_unzipping_*` folder first and only replaces the working `/package` folder after extraction succeeds and a launch HTML exists. This prevents the previous black/offline error screen caused by deleting a working `index_lms.html` before a failed unzip.

5. If extraction fails with `missingEndOfCentralDirectoryRecord`, the bad ZIP is removed so the next online pass can redownload it.

Expected offline flow:

- Online: `get_lesson` returns `packageurl`, `scorm_launch_filename`, `scorm_launch_html_url`, `scorm_content_base_url`.
- App downloads `packageurl` to `Library/Application Support/OfflineWebContent/scorm_<cmid>/package.zip`.
- App unzips safely to `Library/Application Support/OfflineWebContent/scorm_<cmid>/package/`.
- App resolves `index_lms.html` or the provided `scorm_launch_filename`.
- Offline WebView loads the local HTML through `OfflineHTMLServer` using `player.html` iframe.

Important test step:

Delete the app from the simulator/device once before testing this build, or clear `Library/Application Support/OfflineWebContent/scorm_62/package.zip`, because the old build may have already saved a corrupt ZIP.
