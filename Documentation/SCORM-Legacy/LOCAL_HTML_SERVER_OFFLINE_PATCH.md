# Local HTML Server Offline Patch

Added a lightweight localhost server for WebView offline content.

What changed:
- `OfflineHTMLServer.swift`: serves files from `Application Support/OfflineWebContent` on `http://127.0.0.1:<port>/...`.
- `OfflineWebContentStore.swift`: caches normal activity/forum HTML pages and SCORM player fallback shell.
- `LessonWebView`: when offline, it opens the cached localhost copy if available; when online, it silently refreshes the cache.
- `ScormRepository`: caches the SCORM player shell and package ZIP metadata while online; when offline it opens the cached localhost SCORM player page instead of the remote URL.

Important SCORM note:
- SCORM is not a normal video. It remains HTML/JS/assets and still must run in WKWebView.
- This patch adds the local HTML server and offline URL routing.
- Full SCORM package playback is ready for local serving once the downloaded package ZIP is extracted into `Application Support/OfflineWebContent/scorm_<cmid>/package/`.
