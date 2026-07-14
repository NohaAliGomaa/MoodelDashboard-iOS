# SCORM offline Enter / Preview / Sync fix

This patch is intentionally limited to SCORM attempt/progress behavior and does not change the working package ZIP download/unzip/player caching flow.

## Fixed behavior

- Online Enter: opens a new attempt when allowed and saves progress through the existing save flow.
- Online Preview: opens the latest saved attempt and still saves progress.
- Offline Enter: now also opens a new local attempt when allowed instead of falling back to preview/current attempt.
- Offline Preview: resumes the last saved cached attempt/tracks.
- Offline saves: progress is merged into the local SCORM session cache immediately and queued in `WriteQueue`.
- Online sync: queued SCORM progress is replayed through `scorm_track.php` and `mod_scorm_insert_scorm_tracks` once connectivity returns.

## Files changed

- `MoodleGovApp/Presentation/Views/Lesson/LessonVideoView.swift`
  - `Enter` no longer depends on `ConnectivityMonitor.shared.isOnline` to start a new attempt.
  - Preview now keeps the cached/latest session exactly as-is and only enables saving, so it resumes the last saved progress.
