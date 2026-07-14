# SCORM Attempt Entry/Preview Track Saving - Flow Diagram

## Entry/Preview Button Click Flow

```
┌─────────────────────────────────────────┐
│ User clicks "Enter" or "Preview" button │
└────────────────┬────────────────────────┘
                 │
                 ▼
┌──────────────────────────────────────────┐
│ Task {                                   │
│   await onEnter() / onPreview()          │
│     ↓                                    │
│   Call saveLatestAttemptProgress()       │
└──────────────────────────────────────────┘
                 │
                 ▼
┌──────────────────────────────────────────┐
│ saveLatestAttemptProgress()              │
│ ├── Filter out empty tracks             │
│ ├── Log: "💾 Saving latest attempt..."   │
│ └── Call scormVM.saveTracks()            │
└──────────────────────────────────────────┘
                 │
                 ▼
         ┌───────────────┐
         │ ONLINE?       │
         └───┬───────┬───┘
             │       │
        YES  │       │  NO
             ▼       ▼
    ┌─────────────┐  ┌──────────────────────┐
    │   Save      │  │  Queue to WriteQueue │
    │   Online    │  │  (offline cache)     │
    └─────────────┘  │  ├─ Persist to Core  │
         │           │  │   Data             │
         │           │  └─ Return success   │
         │           └──────────────────────┘
         │                  │
         │                  │
         ▼                  ▼
    ┌──────────────────────────────────────┐
    │ mergeTracksIntoCache()                │
    │ ├─ Load cached session                │
    │ ├─ Fold new tracks into cache         │
    │ ├─ Update session snapshot            │
    │ ├─ Cache to ReadCache                 │
    │ └─ Save resume state (scoid/attempt)  │
    └──────────────────────────────────────┘
         │
         ▼
    ┌──────────────────────────────────────┐
    │ saveNativeTracksOnline() [IF ONLINE]  │
    │                                       │
    │ 1. POST scorm_track.php               │
    │    └─ POST to local/mobileapi/        │
    │    └─ Returns: scoid, attempt         │
    │                                       │
    │ 2. RE-MIRROR: insert_scorm_tracks     │
    │    └─ Push to REST mod_scorm_*        │
    │    └─ Ensures get_sco_tracks sync     │
    │                                       │
    │ 3. VERIFY: get_scorm_sco_tracks       │
    │    └─ Read-back confirmation          │
    │    └─ Update resume state             │
    │                                       │
    │ 4. Update resume state                │
    │    └─ UserDefaults:                   │
    │       scorm_last_scoid_cmid_XX        │
    │       scorm_last_attempt_cmid_XX      │
    └──────────────────────────────────────┘
         │
         ▼
    ┌──────────────────────────────────────┐
    │ Return to Entry Screen Code           │
    │                                       │
    │ if let selected = playerSession(...) │
    │   activeScormSession = selected       │
    │   liveScormTracks = [...]             │
    └──────────────────────────────────────┘
         │
         ▼
    ┌──────────────────────────────────────┐
    │ ScormPlayerView Opens                 │
    │ ├─ New attempt session starts         │
    │ ├─ Fresh tracks for this attempt      │
    │ └─ Continuous JS-based saves during   │
    │    playback                           │
    └──────────────────────────────────────┘
```

## Offline Sync Flow (When Coming Online)

```
┌──────────────────────────────────────┐
│ Device goes from OFFLINE → ONLINE    │
│                                      │
│ ConnectivityMonitor notifies:        │
│ "becameOnlineListener" triggered     │
└────────────────┬─────────────────────┘
                 │
                 ▼
┌──────────────────────────────────────┐
│ ScormRepository (in init):           │
│                                      │
│ connectivity.addBecameOnlineListener │
│   ↓                                  │
│   flushPendingTracks()               │
└────────────────┬─────────────────────┘
                 │
                 ▼
┌──────────────────────────────────────┐
│ WriteQueue.flush(matching:)          │
│                                      │
│ For each queued item where:          │
│   wsfunction == "scorm_track_save"   │
└────────────────┬─────────────────────┘
                 │
                 ▼
┌──────────────────────────────────────┐
│ For each pending track save:         │
│                                      │
│ 1. Decode tracks from JSON           │
│ 2. Call saveNativeTracksOnline()     │
│    ├─ POST to scorm_track.php        │
│    ├─ PUT to insert_scorm_tracks     │
│    └─ Verify with get_sco_tracks     │
│ 3. On success: remove from queue     │
│ 4. On failure: stop & retry later    │
└────────────────┬─────────────────────┘
                 │
                 ▼
┌──────────────────────────────────────┐
│ WriteQueue cleaned up                │
│ All pending saves synced             │
└──────────────────────────────────────┘
```

## Data Flow: Track Saving

```
LessonVideoView
    │
    └─► liveScormTracks: [String: String]
        (Accumulated during player session)
        │
        ▼
    saveLatestAttemptProgress(
        session: ScormNativeSession,   /* Current session with scoid, attempt */
        tracks: [String: String]       /* Live tracks from player */
    )
        │
        ├─► Filter empty values
        │
        ▼
    scormVM.saveTracks()
    (ScormEntryViewModel)
        │
        ▼
    repository.saveNativeTracks()
    (ScormRepository)
        │
        ├─► mergeTracksIntoCache()
        │   ├─ Load: LoadCachedSession(cmid)
        │   ├─ Merge: Fold tracks into initialTracks
        │   ├─ Store: cacheSession(updated)
        │   └─ Persist: saveResumeState(scoid, attempt)
        │
        ├─ IF ONLINE:
        │   └─► saveNativeTracksOnline()
        │       ├─ api.saveScormTrack() ──> scorm_track.php
        │       ├─ api.insertScormTracks() ──> insert_scorm_tracks
        │       ├─ api.getScormSCOTracks() ──> get_sco_tracks (verify)
        │       └─ SaveResumeState(scoid, attempt)
        │
        └─ IF OFFLINE:
            └─► enqueuePendingTracks()
                ├─ Encode tracks to JSON
                ├─ Create PendingSyncAction
                │   ├ wsfunction: "scorm_track_save"
                │   ├ params: {cmid, scoid, attempt, tracks_json}
                │   └ label: "Save lesson progress"
                ├─ WriteQueue.enqueue()
                └─ Return success immediately
```

## State Diagram: SCORM Session Lifecycle

```
                          ┌─────────────────┐
                          │ Entry Screen    │
                          │ (nativeSession) │
                          └────────┬────────┘
                                   │
                    ┌──────────────┼──────────────┐
                    │              │              │
           Click    │         Click│          Click
           Enter    │         Preview      Forward
                    │              │              │
                    ▼              ▼              ▼
            ┌─────────────┐  ┌──────────────┐  [Other]
            │ Save Latest │  │ Save Latest  │
            │  Attempt 1  │  │  Attempt 1   │
            │  Track Data │  │  Track Data  │
            └──────┬──────┘  └──────┬───────┘
                   │                │
                   ▼                ▼
            ┌─────────────────────────────────┐
            │ Create New Session               │
            │ nextAttempt = 2                  │
            │ initialTracks = []               │
            │ (Fresh for new attempt)          │
            └──────┬──────────────────────────┘
                   │
                   ▼
        ┌──────────────────────────────┐
        │ ScormPlayerView Opens        │
        │ (activeScormSession = 2)     │
        │                              │
        │ Player loads:                │
        │ ├─ scormNative bridge        │
        │ ├─ Initial tracks = []       │
        │ └─ Starts fresh attempt      │
        └──────┬───────────────────────┘
               │
               ▼ User makes progress
        ┌──────────────────────────────┐
        │ Continuous Saves             │
        │ (via JS bridge every change) │
        │                              │
        │ liveScormTracks updated      │
        │ scormVM.saveTracks() called  │
        │ (both online & offline)      │
        └──────┬───────────────────────┘
               │
               ▼ User exits/suspends
        ┌──────────────────────────────┐
        │ Final Flush                  │
        │                              │
        │ commitAndFlushBeforeLeaving()│
        │ ├─ JS dump latest snapshot   │
        │ ├─ Save final state          │
        │ └─ Update attempt 2 in DB    │
        └──────┬───────────────────────┘
               │
               ▼
        ┌──────────────────────────────┐
        │ Back to Entry Screen         │
        │ nativeSession updated:       │
        │ ├─ attemptsMade = 2          │
        │ ├─ currentProgress updated   │
        │ └─ Ready for Attempt 3       │
        └──────────────────────────────┘
```

## Error Handling & Resilience

```
Save Request
    │
    ├─ Online ──► Backend Error ─► Queue to WriteQueue
    │            (connectivity OK, server error)
    │
    ├─ Offline ──► Queue to WriteQueue
    │             (will retry later)
    │
    └─ Success ──► Clean up
                  (save removed from queue)

WriteQueue Retry Logic (when coming online):
    │
    ├─ Queue has items
    │    ├─ Replay in order (per cmid)
    │    ├─ Success: remove item
    │    ├─ Failure: STOP (don't skip ahead)
    │    └─ Retry later when online again
    │
    └─ All items flushed OR unable to reach server
         ├─ Partial success: retain failed items
         └─ Will retry immediately when online
```

## Track Merging Strategy

```
Scenario: User accumulates tracks, saves before new attempt

Session 1 (Cached):
initialTracks = {
  "cmi.core.lesson_status": "incomplete",
  "cmi.core.score.raw": "45"
}

New Save Call:
tracks = {
  "cmi.core.lesson_status": "not attempted",
  "cmi.core.score.raw": "50"
}

mergeTracksIntoCache() Result:
initialTracks = {
  "cmi.core.lesson_status": "not attempted",    ← UPDATED
  "cmi.score.raw": "50"                         ← UPDATED
}

Benefits:
✓ Old values overwritten with new ones
✓ No stale data remains
✓ Direct key replacement (simple, efficient)
✓ Cache reflects latest attempt state
```

## Offline Persistence

```
Disk Layout (Core Data: WriteQueue):

┌─ PendingSyncAction (Entity)
│  ├─ id: UUID
│  ├─ wsfunction: "scorm_track_save"
│  ├─ params: {
│  │    "cmid": "5",
│  │    "scoid": "16",
│  │    "attempt": "2",
│  │    "tracks_json": "{\"cmi.core.lesson_status\":\"incomplete\",...}"
│  │  }
│  ├─ label: "Save lesson progress"
│  ├─ createdAt: 2026-07-06 14:30:00
│  └─ status: "pending"
│
└─ Replayed on next online by flushPendingTracks()

Results in:
✓ No data loss even if app crashes
✓ Automatic replay when online
✓ Maintains order per cmid
✓ Survives app restart
```
