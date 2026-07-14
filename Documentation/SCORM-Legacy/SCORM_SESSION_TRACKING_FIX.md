# SCORM Session Tracking & Offline Progress Save Implementation

## Summary
Fixed critical issues with SCORM Enter/Preview sessions not properly tracking which mode was entered and progress not saving correctly when offline.

## Issues Fixed

### 1. **Session Mode Not Tracked**
- **Problem**: The app wasn't tracking whether user entered via "Enter" or "Preview" button first
- **Impact**: When switching between modes, the app couldn't resume correctly or maintain session state
- **Solution**: Added `wasSessionModeUsed` state variable to track the initial mode

### 2. **Progress Not Saving When Offline**
- **Problem**: When Enter or Preview was clicked while offline, progress wasn't properly queued for syncing
- **Impact**: Users lost progress changes made while offline
- **Solution**: Enhanced `saveLatestAttemptProgress` to properly queue offline saves with detailed logging

### 3. **Session Not Properly Persisted**
- **Problem**: Session state wasn't being cached before entering player
- **Impact**: Reopening player offline showed stale data
- **Solution**: 
  - Set `selected.canSaveTrack = true` immediately when session created
  - Store copies in `lastSavedScormSession` and `lastSavedScormTracks`
  - Ensure initial tracks are captured

## Key Changes in LessonVideoView.swift

### New State Variables
```swift
@State private var wasSessionModeUsed: String? = nil // Track "enter" or "preview"
```

### Enter Button Changes
- Added tracking: `wasSessionModeUsed = "enter"`
- Added session persistence before player opens
- Enhanced offline logging
- Updated save call: `mode: "enter"`

### Preview Button Changes  
- Added tracking: `wasSessionModeUsed = "preview"`
- Added session persistence before player opens
- Enhanced offline logging
- Updated save call: `mode: "preview"`

### saveLatestAttemptProgress Function Enhancements
- Added `mode` parameter to track context of save
- Enhanced debug logging with emoji indicators:
  - 💾 Initial save started
  - 🔷 saveTracks called
  - 📦 Offline save queued (when offline)
  - ✅ Online save succeeded (when online)
- Improved offline queue detection
- Added mode tracking for sync comeback

### Offline Save Flow
1. User clicks Enter/Preview
2. Session created with `canSaveTrack = true`
3. Session mode saved to `wasSessionModeUsed`
4. `saveLatestAttemptProgress()` called with mode
5. If offline: data queued, `hadQueuedOfflineChanges = true`, toast shown
6. When back online: `syncLastOfflineScormProgressIfNeeded()` replays saves

### Player Callbacks (onUpdate & onDismiss)
- Updated to track mode during player lifecycle
- Pass mode to saveLatestAttemptProgress for context awareness
- Example: `mode: "enter_player_update"`, `mode: "preview_player_close"`

### Connectivity Monitoring
- On reconnect, triggers `syncLastOfflineScormProgressIfNeeded()`
- Uses tracked mode for sync context
- Shows sync completion toast

## Debug Indicators
All improvements include DEBUG logging with clear, visual indicators:

```
🟢 [SCORM] ENTER button clicked - creating session...
🟡 [SCORM] PREVIEW button clicked - creating session...
💾 [SCORM] Saving latest attempt progress...
🔷 [SCORM] saveTracks called for... - data queued for immediate sync / offline save
📦 [SCORM] Offline save queued - data will sync when online
✅ [SCORM] Online save succeeded - synced to server
```

## Testing Checklist
- [ ] Click Enter while offline → session created, progress queued
- [ ] Click Preview while offline → session created, progress queued  
- [ ] Make changes in player while offline → auto-saved
- [ ] Exit player while offline → data queued to toast
- [ ] Come back online → toast shows sync completing
- [ ] Reopen lesson offline → shows previous session state
- [ ] Switch between Enter/Preview → mode tracked correctly
- [ ] Check console logs → all emoji indicators appearing

## Files Modified
- `/MoodleGovApp/Presentation/Views/Lesson/LessonVideoView.swift`

## Backward Compatibility
✅ All changes are backward compatible
✅ No breaking changes to existing APIs
✅ Mode parameter defaults to "unknown" if not specified
