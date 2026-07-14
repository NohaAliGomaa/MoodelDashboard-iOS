//
//  MoodleGovAppApp.swift
//  MoodleGovApp
//
//  Created by Noha Gomaa 97 on 05/06/2026.
//

import SwiftUI
import CoreData

@main
struct MoodleGovAppApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    let persistenceController = PersistenceController.shared
    @StateObject private var localizationManager = LocalizationManager.shared
    @StateObject private var connectivityMonitor = AppAssembly.shared.connectivityMonitor

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.managedObjectContext, persistenceController.container.viewContext)
                .environmentObject(AppAssembly.shared.sharedSession)
                .environmentObject(connectivityMonitor)
                .environmentObject(localizationManager)
                .environment(\.locale, Locale(identifier: localizationManager.currentLanguage))
                .environment(\.layoutDirection, localizationManager.currentLayoutDirection)
                .id(localizationManager.currentLanguage)
                .onAppear {
                    // Trigger SCORM pre-caching on app startup
                    Task {
                        ScormPreCachingService.shared.startIfNeeded()
                        // Also listen for connectivity changes to restart pre-caching
                        ConnectivityMonitor.shared.addBecameOnlineListener {
                            ScormPreCachingService.shared.preCacheNowIfOnline()
                        }
                    }
                }
        }
    }
}
