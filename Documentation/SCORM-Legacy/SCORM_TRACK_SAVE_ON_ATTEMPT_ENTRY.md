# SCORM Track Saving on Attempt Entry/Preview

## Overview
Implemented automatic SCORM progress tracking when users enter a new attempt or preview the player. This ensures the latest attempt state is always saved, with proper offline synchronization support.

## Problem Statement
Previously, when a user clicked "Enter" to start a new attempt or "Preview" to see their progress, the system didn't capture and save the latest attempt state. This meant:
- Latest progress wasn't persisted to the server
- Offline users couldn't resume with the latest state
- No automatic sync when coming back online

## Solution

### Changes Made to `LessonVideoView.swift`

#### 1. Enhanced `scormEntryScreen` Function
**File:** `LessonVideoView.swift`
**Location:** Lines 258-262

Added two new callback parameters to the `scormEntryScreen` function:

```swift
private func scormEntryScreen(
    session: ScormNativeSession,
    onEnter: @escaping () async -> Void = { },
    onPreview: @escaping () async -> Void = { }
) -> some View
```

These closures are called before entering the player or preview mode.

#### 2. Modified "Enter" Button
**Location:** Lines 300-318

Wrapped the button action in a Task that:
1. Calls `onEnter()` to save the latest attempt progress
2. Creates a new player session for the new attempt
3. Initializes live tracks

```swift
Button {
    Task {
        // Save the latest attempt progress before entering the player
        await onEnter()
        
        if let selected = scormVM.playerSession(startNewAttempt: true) {
            activeScormSession = selected
            liveScormTracks = selected.initialTracks
        }
    }
}
```

#### 3. Modified "Preview" Button
**Location:** Lines 321-357

Similarly updated the preview button to:
1. Call `onPreview()` to save the latest attempt progress
2. Set up preview session with `canSaveTrack = false`
3. Initialize the player in preview mode

```swift
Button {
    Task {
        // Save the latest attempt progress before entering preview
        await onPreview()
        
        var preview = session
        // ... setup preview session ...
        activeScormSession = preview
        liveScormTracks = preview.initialTracks
    }
}
```

#### 4. Updated nativePlayerSection
**Location:** Lines 194-199

Modified the conditional to pass the callbacks to `scormEntryScreen`:

```swift
} else if hasScormContent, let session = scormVM.nativeSession {
    scormEntryScreen(
        session: session,
        onEnter: { await saveLatestAttemptProgress(session: session, tracks: liveScormTracks) },
        onPreview: { await saveLatestAttemptProgress(session: session, tracks: liveScormTracks) }
    )
```

#### 5. New `saveLatestAttemptProgress` Method
**Location:** Lines 897-919

Implemented a new helper method that:

```swift
private func saveLatestAttemptProgress(
    session: ScormNativeSession,
    tracks: [String: String]
) async {
    // Only save if we have non-empty tracks to persist
    let tracksToSave = tracks.filter { !$0.value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    guard !tracksToSave.isEmpty else { return }

    #if DEBUG
    print("💾 [SCORM] Saving latest attempt progress cmid=\(cmid) scoid=\(session.scoid) attempt=\(session.attempt) trackKeys=\(tracksToSave.keys.sorted())")
    #endif

    // Save tracks for the current session attempt
    // This will:
    // 1. Merge tracks into the local cache immediately (so reopening offline shows changes)
    // 2. If online, save to server via scorm_track.php + insert + verify
    // 3. If offline, queue the write to replay when connectivity returns
    await scormVM.saveTracks(scoid: session.scoid, attempt: session.attempt, tracks: tracksToSave)
}
```

## How It Works

### Online Flow (When Device is Connected)
1. User clicks "Enter" or "Preview"
2. `saveLatestAttemptProgress()` is called with current tracks
3. Flow through `ScormEntryViewModel.saveTracks()` → `ScormRepository.saveNativeTracks()`:
   - Merges tracks into local cache immediately
   - Saves to server via `scorm_track.php` (POST)
   - Mirrors data through `mod_scorm_insert_scorm_tracks` (REST)
   - Verifies with `mod_scorm_get_scorm_sco_tracks` (read-back)
   - Updates resume state (scoid/attempt) in UserDefaults
4. Player opens with fresh session

### Offline Flow (When Device is Not Connected)
1. User clicks "Enter" or "Preview"
2. `saveLatestAttemptProgress()` is called with current tracks
3. Flow through `ScormEntryViewModel.saveTracks()` → `ScormRepository.saveNativeTracks()`:
   - Merges tracks into local cache immediately
   - **Queues** the write to WriteQueue (disk-based pending sync queue)
   - Returns success to UI
4. Player opens with fresh session
5. **When Online Again:**
   - ScormRepository listens to connectivity changes
   - `flushPendingTracks()` automatically replays all queued saves
   - Saves are replayed in order to `scorm_track.php`
   - Updates resume state once synced

### Track Merging & Cache
The `mergeTracksIntoCache()` function in ScormRepository ensures that:
- New track values are folded into the existing cached session
- The local cache is updated immediately, so reopening the lesson (even offline) shows the latest progress
- Cache key is per cmid, so each lesson maintains its own progress snapshot

## Benefits

1. **Always Save Latest Progress** - Captures the state before entering the player
2. **Offline Support** - Automatically queues saves when offline
3. **Automatic Sync** - Replays queued saves when connectivity returns
4. **Consistent UX** - Device always reflects the latest progress
5. **Preview Safety** - Preview mode doesn't save to server (`canSaveTrack=false`) but still merges to cache
6. **Duplicate Prevention** - Both Enter and Preview save before opening, so final state is captured
7. **Debuggable** - Debug logs show what tracks are being saved and their keys

## Testing Recommendations

### Test Scenario 1: Online Enter
1. Open a SCORM lesson online
2. Accumulate some track data
3. Click "Enter" to start a new attempt
4. Verify debug log shows tracks being saved
5. Verify server receives the save via server logs

### Test Scenario 2: Online Preview
1. Open a SCORM lesson online
2. Click "Preview"
3. Verify debug log shows tracks being saved
4. Verify `canSaveTrack=false` so no server save occurs
5. Verify tracks are still in local cache

### Test Scenario 3: Offline Then Online
1. Go offline
2. Open a SCORM lesson (shows cached version)
3. Click "Enter"
4. Verify debug log shows tracks queued
5. Go back online
6. Verify WriteQueue flushes and syncs the save
7. Verify resume state is updated

### Test Scenario 4: Multiple Attempts
1. Start Attempt 1, complete it
2. Click "Enter" to start Attempt 2
3. Verify two separate attempts are tracked in database
4. Go offline, reopen lesson
5. Verify cache shows latest attempt

## Code References

### Related Files
- **ScormRepository.swift**: `saveNativeTracks()`, `mergeTracksIntoCache()`, `enqueuePendingTracks()`
- **ScormEntryViewModel.swift**: `saveTracks()`, `playerSession(startNewAttempt:)`
- **ScormPlayerViewController.swift**: JavaScript bridge that continuously saves during playback
- **OfflineStore.swift**: WriteQueue implementation for queuing pending syncs

### API Endpoints
- `local/mobileapi/scorm_track.php` - Primary save endpoint (matches Android player)
- `mod_scorm_insert_scorm_tracks` - Mirrors to REST for get_scorm_sco_tracks consistency
- `mod_scorm_get_scorm_sco_tracks` - Verification read-back

## Notes

- Empty/whitespace-only tracks are filtered out before saving
- Debug logs help understand track flow: 💾 for saves, 🟣 for requests, 🟢 for successes
- The offline queue uses WriteQueue which ensures ordering for the same cmid
- After a successful online save, resume state is updated so next open uses correct attempt
