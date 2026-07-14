# iOS SCORM + Attendance patch

## SCORM video/background fix
- Pauses all `<video>` and `<audio>` elements when the SCORM player leaves.
- Removes media `src`, calls `load()`, stops the web view loading, and blanks the web view so playback cannot continue in the background.
- Keeps the final SCORM commit/save before leaving.
- Does not close the SCORM session when only entering/exiting full-screen.
- Disabled WebKit picture-in-picture playback to prevent detached video continuing after leaving the screen.

## Attendance fix
- If a session already has `user_status_set == true` or a saved `user_status`, the action buttons are hidden.
- The selected row shows an already-marked notice/status instead of Attend/Excuse buttons.

## Localization
- Added missing localization keys for full-screen exit and already-marked attendance messages.
