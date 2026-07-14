# Restructuring Report

## Completed changes

- Replaced the global `Data`, `Domain`, and `Presentation` layout with feature-based vertical slices.
- Moved app startup, dependency composition, navigation, and session code into `App/`.
- Moved generic infrastructure into `Core/` and reusable UI into `Shared/`.
- Split large multi-declaration presentation files into one top-level view/component per file.
- Split the previous global model and wire-model files into feature-owned domain models and DTOs.
- Split repository protocols by feature.
- Split the API service into its protocol, concrete service, endpoint, extensions, and assignment upload implementation.
- Split offline infrastructure into connectivity, read cache, write queue, and file-store responsibilities.
- Removed duplicate top-level type declarations introduced by large mixed files.
- Corrected the pre-existing trailing comma in `Mocks/Json files/notifications.json` so bundled mock resources are valid JSON.

## SCORM changes

- Moved all SCORM API, repository, models, offline files, pre-cache service, view model, player, and activity screen under `Features/SCORM/`.
- Added `ScormRepositoryProtocol`; SCORM presentation depends on the protocol rather than the concrete repository.
- Added one central lesson classifier used by SCORM routing and package caching.
- Moved package caching out of `RealAPIService` into `ScormLessonOfflineCacheHandler`.
- Replaced the SCORM-specific queue filter in `RealAPIService` with an injected pending-write matcher owned by the SCORM feature.
- Reused the app-wide API service in SCORM pre-caching instead of creating another `RealAPIService` and another reconnect listener.
- Split the standard activity renderer from the SCORM activity renderer. Standard activity UI has no SCORM track, score, attempt, offline-package, or player lifecycle logic.

## Validation performed

- Every Swift source file was parsed with the Swift compiler frontend after restructuring.
- No file contains more than one top-level SwiftUI view/component declaration.
- No duplicate top-level named type declarations were found during the structural pass.
- `Core/` contains no SCORM-specific symbol references after policy injection.
- The Xcode project uses a synchronized filesystem group, so moved/new source files do not require manual PBX file-reference edits.

## Local verification still required

The archive was prepared in a Linux environment, where Xcode and Apple SDKs are unavailable. Open the project on macOS and run:

1. Resolve Swift Package dependencies.
2. Build Debug for an iOS simulator.
3. Test login and ordinary activity navigation.
4. Test SCORM Enter and Preview online.
5. Test SCORM Enter and Preview offline, exit both players, reconnect, and verify track/score synchronization.
6. Test app relaunch with a cached SCORM package and the latest saved attempt.
