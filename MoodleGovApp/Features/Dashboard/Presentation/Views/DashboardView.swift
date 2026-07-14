import SwiftUI

extension Course {
    var title: String { fullName }
    var imageUrl: String? { courseImageUrl }
}

struct LeaderboardEntry: Identifiable {
    let id: Int
    let rank: Int
    let name: String
    let score: Int
    let avatarUrl: String?
    let isCurrentUser: Bool?
}

// MARK: - DashboardView

struct DashboardView: View {
    @StateObject var vm = AppAssembly.shared.makeDashboardViewModel()
    @State private var selectedCourseFilter: Int = 0
    @State private var searchText: String = ""
    @AppStorage("selected_language") private var selectedLanguage: String = "en"

    var body: some View {
        NavigationStack {
            ZStack(alignment: .top) {
              
                SPAColor.surface.ignoresSafeArea()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 0) {
                        DashboardHeaderView(
                            vm: vm,
                            unreadCount: vm.unreadNotificationCount == 0 ? 4 : vm.unreadNotificationCount,
                            progress: vm.user?.performance?.overallProgress ?? 65,
                            notifications: vm.notificationsResponse?.events ?? []
                        )

                        VStack(spacing: 12) {
                            DashboardSearchBar(text: $searchText, onSubmit: { vm.searchQuery = searchText })
                                .padding(.horizontal, 20)
                                .padding(.top, 16)
                            .onChange(of: searchText) { vm.searchQuery = $0 }

                            CourseFilterTabsView(selected: $selectedCourseFilter)
                                .padding(.horizontal, 12)

                            // ── Continue Training card ──
                            VStack(spacing: 0) {
                                HStack(alignment: .top) {
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text("Continue Training")
                                            .font(.system(size: 17, weight: .bold))
                                            .foregroundColor(.white)
                                        Text("Pick up where you left off")
                                            .font(.system(size: 12))
                                            .foregroundColor(.white.opacity(0.6))
                                    }
                                    Spacer()
                                
                                }
                                .padding(.horizontal, 20)
                                .padding(.top, 18)
                                .padding(.bottom, 14)

                                let filteredCourses = vm.filteredCourses(for: selectedCourseFilter)
                                if !filteredCourses.isEmpty {
                                    ScrollView(.horizontal, showsIndicators: false) {
                                        HStack(spacing: 16) {
                                            ForEach(filteredCourses) { course in
                                                ContinueTrainingCard(course: course)
                                                    .frame(width: 250)
                                            }
                                        }
                                        .padding(.horizontal, 20)
                                        .padding(.vertical, 12)
                                    }
                                } else {
                                    Text(String(localized: "No courses available"))
                                        .font(.system(size: 13))
                                        .foregroundColor(.white.opacity(0.5))
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 28)
                                }
                            }
                            .background(
                                SPAColor.navyDark
                                    .clipShape(RoundedRectangle(cornerRadius: 24))
                            )
                            .padding(.horizontal, 18)
                            .padding(.vertical, 4)

                            // ── Stats row ──
                            StatsRowView(
                                active:    vm.activeCourseCount    == 0 ? 0 : vm.activeCourseCount,
                                due:       vm.dueCourseCount       == 0 ? 0 : vm.dueCourseCount,
                                completed: vm.completedCourseCount == 0 ? 0 : vm.completedCourseCount
                            )
                            .padding(.horizontal, 20)

                            // ── Training schedule (activity-based) ──
                            TrainingScheduleSection(events: vm.upcomingEvents)

                            // ── All courses ──
                            AllTrainingProgramsSection(courses: vm.searchedCourses)
                            .padding(.horizontal, 20)

                            // ── Achievements ──
                            if let user = vm.user {
                                AchievementsSection(
                                    user: user,
                                    dashboard: vm.dashboard,
                                    rankNumber: vm.currentUserRank
                                )
                                    .padding(.horizontal, 20)
                            }

                            // ── Leaderboard ──
                            LeaderboardSection(
                                entries: vm.leaderboard.map { LeaderboardEntry(id: $0.userId, rank: $0.rank, name: $0.fullName, score: Int($0.percentage ?? 0), avatarUrl: nil, isCurrentUser: $0.userId == vm.user?.id) },
                                currentUserRank: vm.currentUserRank,
                                totalParticipants: vm.leaderboard.count
                            )
                            .padding(.horizontal, 20)

                            // ── Certificates — now driven by the loaded user profile ──
                            if !vm.certificates.isEmpty {
                                CertificatesSection(certificates: vm.certificates)
                                    .padding(.horizontal, 20)
                            }

                            Spacer(minLength: 100)
                        }
                        .padding(.top, 20)
                    }
                    .ignoresSafeArea(edges: .top)
                }
                .refreshable {
                    await vm.loadAll()
                }
            }
            .navigationBarHidden(true)
            .dynamicLocalization(language: selectedLanguage)
            .environment(\.locale, Locale(identifier: selectedLanguage))
            .environment(\.layoutDirection, selectedLanguage == "ar" ? .rightToLeft : .leftToRight)
            .id(selectedLanguage)
        }
        .enableSwipeBack()
        .task { await vm.loadAll() }
        .refreshOnReconnect(screenName: "Dashboard") {
            guard !vm.isLoading else {
                print("[Connectivity] reconnect refresh skipped: request already running")
                return
            }
            await vm.loadAll()
        }
        .overlay {
            if vm.isLoading { SPALoadingOverlay() }
        }
    }
}
