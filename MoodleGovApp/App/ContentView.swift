//
//  ContentView.swift
//  MoodleGovApp
//
//  Created by Noha Gomaa 97 on 05/06/2026.
//

import SwiftUI

/// Root view that decides which screen to show based on session authentication state.
struct ContentView: View {
    @StateObject private var session = AppAssembly.shared.sharedSession
    @State private var selectedTab: AppTab = .home
    @StateObject private var languageManager = LocalizationManager.shared
    @ObservedObject private var connectivityMonitor = AppAssembly.shared.connectivityMonitor
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        Group {
            if session.isAuthenticated {
                // NavigationStack manages all main screen flows at the root level
                NavigationStack {
                    ZStack(alignment: .bottom) {
                        
                        // ─── 1) GLOBAL BACKGROUND BASE LAYER ───
                        // This applies your background color globally underneath all active views
                        SPAColor.surface.ignoresSafeArea()
                        
                        // Main content area switches based on selected tab
                        VStack(spacing: 0) {
                            Group {
                                switch selectedTab {
                                case .home:
                                    DashboardView(vm: AppAssembly.shared.makeDashboardViewModel())
                                case .tasks:
                                    TasksView()
                                case .grades:
                                   GradesView(vm: AppAssembly.shared.makeGradesViewModel(), pvm: AppAssembly.shared.makeProfileViewModel())
                                case .profile:
                                    ProfileView()
                                }
                            }
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            
                            // Push content area up slightly to clear the floating custom bar space perfectly
                            Spacer(minLength: 70)
                        }
                        .environmentObject(session)
                            .enableSwipeBack()

                        // Custom tab bar shown only across the root main views
                        CustomTabBar(selected: $selectedTab)
                    }
                }
            } else {
                // Roles stack handles onboarding and authentication paths natively
                ZStack {
                    SPAColor.surface.ignoresSafeArea()
                    
                    RoleView(profileViewModel: AppAssembly.shared.makeProfileViewModel())
                        .environmentObject(session)
                        .enableSwipeBack()
                }
            }
        }.environment(\.locale, Locale(identifier: languageManager.currentLanguage))
            .environment(\.layoutDirection, languageManager.currentLayoutDirection)
            .id(languageManager.currentLanguage)
            .overlay(alignment: .top) {
                offlineSimulationBadge
            }
            .onAppear { session.refreshOfflineStatus() }
            .onChange(of: scenePhase) { _, newPhase in
                // Mirrors the official Moodle app's behavior: re-check
                // connectivity/queue state (and opportunistically try to
                // sync) whenever the app comes back to the foreground.
                if newPhase == .active {
                    session.refreshOfflineStatus()
                }
            }
    }

    @ViewBuilder
    private var offlineSimulationBadge: some View {
        #if DEBUG
        #if targetEnvironment(simulator)
        if connectivityMonitor.isOfflineSimulationEnabled {
            Text("OFFLINE SIMULATION")
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(.white)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Color.red)
                .clipShape(Capsule())
                .padding(.top, 8)
        }
        #endif
        #endif
    }
}

#Preview {
    ContentView()
}
