# SCORM Progress Saving Fixes

## Issues Addressed

**User Reported Problems:**
- Preview mode is not saving progress offline or online
- Enter mode is not saving offline
- No progress indication when in these modes

## Root Causes Found & Fixed

### 1. **Syntax Error (Line 1397-1402)**
- **Problem**: Doubled closing braces `}}` at end of file causing parsing issues
- **Fix**: Corrected to single closing brace `}`
- **File**: `LessonVideoView.swift`

### 2. **Preview Button State Order Issue**
- **Problem**: `mergedTracks()` was being called BEFORE `liveScormTracks` state was updated in MainActor
  - This meant the merge function was using stale state
  - The calculation was needlessly complex for the initial save
- **Fix**: 
  - Moved `MainActor.run` to occur FIRST before any track calculations
  - Simplified to pass `preview.initialTracks` directly since the player hasn't opened yet
  - No need to merge at the button-click moment
- **File**: `LessonVideoView.swift` (Lines 505-544)

### 3. **Enter Button Simplified Save Logic**
- **Problem**: Similar to Preview - unnecessary merge calculation
- **Fix**: 
  - Simplified to pass `selected.initialTracks` directly
  - Moved MainActor state update earlier in the flow
  - Removed redundant merge call at button-click time
- **File**: `LessonVideoView.swift` (Lines 462-502)

### 4. **Insufficient Debug Logging**
- **Problem**: Couldn't track why saves were failing
- **Fix**: Added comprehensive DEBUG logging:
  - Track field validation at entry
  - Detailed logging of input tracks vs non-empty tracks
  - Individual track key-value pairs logged
  - Session validity checks (scoid > 0)
  - Error message capture from ScormVM
  - Separate logging for online vs offline saves
- **File**: `LessonVideoView.swift` (Lines 1200-1287)

## How Progress Saving Now Works

### Enter Button Flow:
```
1. User clicks "Enter"
2. Get player session with startNewAttempt=true
3. Session initialTracks may be empty (new attempt)
4. Update MainActor state immediately with session reference
5. Pass session.initialTracks to saveLatestAttemptProgress()
6. If no tracks:
   - Create marker track: "cmi.core.entry": "ab-initio"
7. Call scormVM.saveTracks() with tracks
8. If offline:
   - Repository queues write to WriteQueue
   - Shows "offline" toast notification
9. If online:
   - Repository POSTs to scorm_track.php
   - Mirrors via mod_scorm_insert_scorm_tracks
   - Verifies with get_scorm_sco_tracks
   - Shows "synced" toast notification
```

### Preview Button Flow:
```
1. User clicks "Preview"
2. Get player session with startNewAttempt=false (resume current)
3. Ensure session is saveable (not in browse/no-credit mode)
4. Update MainActor state immediately with session reference
5. Pass session.initialTracks to saveLatestAttemptProgress()
6. Marker track created if necessary
7. Same save pipeline as Enter from step 7 onwards
```

## Testing Checklist

### Test 1: Enter Mode Offline
- [ ] Connect to network
- [ ] Open SCORM course
- [ ] Navigate to SCORM activity
- [ ] Go OFFLINE (disable WiFi/LTE)
- [ ] Click "Enter" button
- [ ] Check DEBUG console for:
  - `🟢 [SCORM] ENTER button clicked...`
  - `💾 [SCORM] saveLatestAttemptProgress START...` with `mode=enter`
  - `⚠️ [SCORM] No non-empty tracks, using marker...` (expected for fresh attempt)
  - `📦 [SCORM] Offline save queued...`
- [ ] Close player
- [ ] Reopen activity
- [ ] Verify attempt/progress persists (should show "offline progress" indicator)

### Test 2: Preview Mode Offline
- [ ] Same setup as Test 1
- [ ] Click "Preview" button instead of "Enter"
- [ ] Check DEBUG console for:
  - `🟡 [SCORM] PREVIEW button clicked...`
  - `💾 [SCORM] saveLatestAttemptProgress START...` with `mode=preview`
  - `📦 [SCORM] Offline save queued...`
- [ ] Make progress inside SCORM player (click through content)
- [ ] Notice player update logs like `💾 [SCORM] Saving latest attempt progress...` with `mode=preview_player_update`
- [ ] Exit player
- [ ] Close SCORM activity
- [ ] Reopen activity
- [ ] Verify preview progress is persisted

### Test 3: Preview Mode Online
- [ ] Connect to network
- [ ] Open SCORM course
- [ ] Navigate to SCORM activity  
- [ ] Ensure you're ONLINE
- [ ] Click "Preview" button
- [ ] Check DEBUG console for:
  - `🟡 [SCORM] PREVIEW button clicked...`
  - `💾 [SCORM] Saving latest attempt progress START...` with `mode=preview` and `online=true`
  - `✅ [SCORM] Online save succeeded...` (success toast)
- [ ] Make progress in player
- [ ] Exit player
- [ ] Verify progress appears in course grade/completion

### Test 4: Enter Mode Online
- [ ] Connect to network
- [ ] Open SCORM course
- [ ] Navigate to SCORM activity
- [ ] Click "Enter" button
- [ ] Check DEBUG console for:
  - `🟢 [SCORM] ENTER button clicked...` with `online=true`
  - `✅ [SCORM] Online save succeeded...`
- [ ] Make progress in player
- [ ] Exit player
- [ ] Verify new attempt is recorded on server

### Test 5: Offline → Online Sync
- [ ] Start offline with Preview mode (Test 2)
- [ ] Make progress while offline
- [ ] Go ONLINE
- [ ] Check DEBUG console for:
  - `🟢 [SCORM native] USING_SCOID_FROM_SCORM_TRACK...`
  - `🔵 [SCORM offline sync] START reason=became_online...`
  - `🔵 [SCORM offline sync] FLUSH COMPACTED ITEM...`
  - `🟢 [SCORM offline sync] ITEM SYNCED...`
- [ ] Verify progress shows on server

## Key Debug Log Prefixes

| Prefix | Meaning |
|--------|---------|
| 🟢 | Successful operation |
| 🟡 | Preview mode operation |
| 💾 | Saving operation |
| 🔷 | Save queued for processing |
| 📦 | Offline queue operation |
| ✅ | Online sync succeeded |
| 🔴 | Error/failure |
| ⚠️ | Warning/edge case |
| 🔵 | Offline sync operation |

## Files Modified

1. `/Users/nohagomaa97/Desktop/iOS-OfflineRemaining-SCORMDone copy/MoodleGovApp/Presentation/Views/Lesson/LessonVideoView.swift`
   - Fixed syntax error (line 1401-1402)
   - Fixed Preview button state order (lines 505-544)
   - Simplified Enter button (lines 462-502)
   - Enhanced debug logging in saveLatestAttemptProgress (lines 1200-1287)

## Expected Behavior After Fix

### Offline Enter
- ✅ Session created and saved to offline queue
- ✅ Marker track ("cmi.core.entry": "ab-initio") queued
- ✅ "Offline progress saved" toast appears
- ✅ Progress persists when SCORM reopened offline

### Offline Preview
- ✅ Session resumed and saved to offline queue
- ✅ Initial progress persists
- ✅ Player updates are queued
- ✅ Progress syncs when device comes online

### Online Both Modes
- ✅ Immediate POST to scorm_track.php
- ✅ Tracked values stored via mod_scorm_insert_scorm_tracks
- ✅ Server confirms with get_scorm_sco_tracks
- ✅ "Progress synced" toast appears

## Next Steps if Still Not Saving

If progress still isn't saving after these fixes:

1. **Check ScormEntryViewModel.errorMessage**
   - Added logging to capture error from `saveTracks()` call
   - Look for "🔴 [SCORM] ERROR in saveTracks:" in logs

2. **Monitor WriteQueue**
   - Check if offline writes are being queued at all
   - Look for `📦 [SCORM] Offline save queued` logs
   - Verify queue count with `pendingTrackSyncCount`

3. **Verify Track Payload**
   - Look for individual track logging: `📝 Track: key=value`
   - Ensure "cmi.core.entry" is present
   - Check that values aren't empty strings

4. **Check Repository Cache**
   - Verify `mergeTracksIntoCache()` is being called
   - Confirm cached session can be loaded with `loadCachedSession()`

5. **Test Online Server Response**
   - Verify scorm_track.php returns `{"success": true, "scoid": ..., "attempt": ...}`
   - Check if server is accepting the POST payload
   - Look for network errors in Xcode Network tool
