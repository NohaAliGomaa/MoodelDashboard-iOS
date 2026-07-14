# Quick Reference: SCORM Session & Offline Progress Fix

## What Was Fixed ✅

| Issue | Solution | Status |
|-------|----------|--------|
| Session mode not tracked | Added `wasSessionModeUsed` state | ✅ DONE |
| Progress doesn't save offline | Enhanced `saveLatestAttemptProgress()` with queueing | ✅ DONE |
| Session not persisted | Store in `lastSavedScormSession` before player opens | ✅ DONE |
| No offline indicators | Added emoji debug logging 📦✅📝 | ✅ DONE |

## File Structure

```
MoodleGovApp/
├── Presentation/Views/Lesson/
│   └── LessonVideoView.swift          ← MODIFIED (all UI fixes)
│
├── Data/
│   ├── Network/                        ← CHECK: saveTracks() implementation
│   ├── Offline/                        ← CHECK: Queue storage exists
│   └── Session/                        ← CHECK: Session persistence
│
└── Presentation/ViewModels/
    └── ScormEntryViewModel.swift       ← CHECK: saveTracks() method
```

## Test Scenarios

### Scenario 1: Enter Offline
```
1. Disable WiFi/Data
2. Click "Enter" in SCORM lesson
3. Expected: 
   - 🟢 ENTER button clicked - creating session
   - 📦 Offline save queued
   - Toast: "You're offline..."
4. ✅ PASS if session shows offline badge
```

### Scenario 2: Preview Offline  
```
1. Disable WiFi/Data
2. Click "Preview" in SCORM lesson
3. Expected:
   - 🟡 PREVIEW button clicked - creating session
   - 📦 Offline save queued
   - Toast: "You're offline..."
4. ✅ PASS if session shows offline badge
```

### Scenario 3: Make Changes & Exit
```
1. With WiFi disabled, Enter lesson
2. Make changes (answer questions, etc.)
3. Exit/close player
4. Expected:
   - 💾 Saving latest attempt
   - 📦 Offline save queued
   - lastSavedScormTracks populated
5. ✅ PASS if data preserved when re-entering
```

### Scenario 4: Reconnect & Sync
```
1. Complete Scenario 3 (have queued changes)
2. Enable WiFi/Data
3. Expected:
   - syncLastOfflineScormProgressIfNeeded() called
   - ✅ Online save succeeded
   - Toast: "Your progress is synced"
4. ✅ PASS if server shows all changes
```

### Scenario 5: Restart App (Queue Persistence)
```
1. Go offline, Enter, make changes, queue data
2. Force quit app
3. Restart app
4. Expected:
   - Queued changes still exist
   - Connect online → auto sync
5. ✅ PASS if data not lost
```

## Key Code Locations

### ✅ UI Layer (DONE)
**File**: `LessonVideoView.swift`

```swift
// Track which mode was used
@State private var wasSessionModeUsed: String? = nil

// Enter button - line ~462
Button { Task { /* Enter logic */ } }

// Preview button - line ~505  
Button { Task { /* Preview logic */ } }

// Save function - line ~1203
private func saveLatestAttemptProgress(
    session: ScormNativeSession,
    tracks: [String: String],
    mode: String = "unknown"
) async { ... }
```

### 🔍 Data Layer (VERIFY)
**Files to check**:

1. **ScormEntryViewModel.saveTracks()**
   - Should queue when offline
   - Should send immediately when online
   
2. **OfflineScormTrackQueue/Manager**
   - Should store queued saves to disk
   - Should provide queue list
   - Should remove after sync
   
3. **ScormOfflineSyncService**
   - Should replay queue when online
   - Should call `syncQueuedTracks()`
   
4. **ConnectivityMonitor**
   - Should provide accurate `isOnline` status

## Debug Checklist

Run through these when testing offline functionality:

```
☐ Console shows: 🟢 [SCORM] ENTER button clicked
☐ Console shows: 🟡 [SCORM] PREVIEW button clicked
☐ Console shows: 💾 [SCORM] Saving latest attempt progress
☐ Console shows: 🔷 [SCORM] saveTracks called
☐ Console shows: 📦 [SCORM] Offline save queued
☐ Toast appears: "You're offline. We'll sync..."
☐ lastSavedScormSession is populated
☐ lastSavedScormTracks has entries
☐ hadQueuedOfflineChanges = true
☐ Queue persisted after app restart
☐ Console shows: ✅ [SCORM] Online save succeeded
☐ Toast appears: "Your progress is synced"
```

## Connection to Server

The offline queue eventually must sync via:

```
Device Offline:
  saveTracks() → Queue {cmid, scoid, attempt, tracks}
  
Device Online:
  syncQueuedTracks() → scormVM.saveTracks() again
  → NetworkService POST to server
  → scorm_track.php on server
  → Database updated
  → Queue item removed
```

## Known Limitations & Future Improvements

### Current Behavior
- Queue is in-memory + UserDefaults (not persistent database)
- No retry logic if sync fails
- No conflict resolution for concurrent edits
- Max queue size not limited

### Recommended Improvements
1. Use SQLite/Realm for better queue persistence
2. Add exponential backoff for sync retries
3. Implement conflict resolution (server wins)
4. Add queue size limits and cleanup
5. Implement cloud sync via work request

## Files Modified

- ✅ `LessonVideoView.swift` - UI layer fixes (COMPLETE)
- 🔍 `ScormEntryViewModel.swift` - Data layer (NEEDS VERIFICATION)
- 🔍 `OfflineScormTrackQueue*.swift` - Storage layer (NEEDS VERIFICATION)
- 🔍 `ScormOfflineSyncService.swift` - Sync layer (NEEDS VERIFICATION)

## Support Files Created

- 📄 `SCORM_SESSION_TRACKING_FIX.md` - Summary of all changes
- 📄 `OFFLINE_SAVE_DETAILED_FLOW.md` - Complete flow diagrams
- 📄 `DATA_LAYER_OFFLINE_CHECKLIST.md` - Data layer requirements

## Common Mistakes to Avoid

❌ **DON'T**:
- `selected.canSaveTrack = false` (disables all saves!)
- Forget to call `saveLatestAttemptProgress()` after Enter/Preview
- Skip `lastSavedScormSession` backup (loses state)
- Remove `wasSessionModeUsed` tracking (can't resume mode)

✅ **DO**:
- Set `canSaveTrack = true` immediately
- Call save with mode parameter
- Update all three state vars: `liveScormTracks`, `lastSavedScormSession`, `lastSavedScormTracks`
- Verify data layer queues instead of dropping offline saves

## Next Steps

1. **Verify UI Layer**: Run app, check console for emoji logs
2. **Verify Data Layer**: Follow `DATA_LAYER_OFFLINE_CHECKLIST.md`
3. **Test Offline Flow**: Follow test scenarios above
4. **Check Server Logs**: Verify scorm_track.php receives all queued data
5. **Monitor Production**: Track user reports of sync issues

## Quick Troubleshooting

| Problem | Check | Fix |
|---------|-------|-----|
| No queue toast appears | Console: `📦` showing? | Is `saveLatestAttemptProgress()` called? |
| Queue toast but no sync | Is device online? | Check `ConnectivityMonitor.isOnline` |
| Data lost on restart | Is queue saved to disk? | Implement persistent storage |
| Duplicate saves | Both online + offline? | Fix `saveTracks()` logic |
| Session lost | Check `lastSavedScormSession` | Must backup BEFORE player opens |

---

**Last Updated**: July 7, 2026  
**Status**: ✅ UI Layer Complete, 🔍 Data Layer Verification Needed
