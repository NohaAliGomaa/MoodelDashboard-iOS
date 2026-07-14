import SwiftUI

struct NotificationsView: View {
    @StateObject private var vm: NotificationsViewModel
    @Environment(\.dismiss) private var dismiss

    init(viewModel: NotificationsViewModel = AppAssembly.shared.makeNotificationsViewModel()) {
        _vm = StateObject(wrappedValue: viewModel)
    }

    var body: some View {
        ZStack(alignment: .top) {
            SPAColor.surface.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    header
                    filterTabs
                    ForEach(vm.groupedEvents(), id: \.0) { group in
                        notificationGroup(title: group.0, events: group.1)
                    }
                    Spacer(minLength: 40)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 40)
            }
        }
        .navigationBarBackButtonHidden(true)
        .navigationBarHidden(true)
        .task { await vm.load() }
        .refreshOnReconnect(screenName: "Notifications") {
            guard !vm.isLoading else {
                print("[Connectivity] reconnect refresh skipped: request already running")
                return
            }
            await vm.load()
        }
        .overlay { if vm.isLoading { SPALoadingOverlay() } }
    }

    private var header: some View {
        ZStack(alignment: .topLeading) {
            SPAHeaderBackground().ignoresSafeArea(edges: .top)
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    Button { dismiss() } label: {
                        Image(systemName: "chevron.left")
                            .foregroundColor(.white)
                            .font(.system(size: 18, weight: .bold))
                            .frame(width: 44, height: 44)
                            .background(Color.white.opacity(0.14))
                            .clipShape(Circle())
                    }
                    Spacer()
                    Text("NotifyHub")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(.white)
                    Spacer()
                    Color.clear.frame(width: 44, height: 44)
                }

                HStack(alignment: .bottom) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Notifications")
                            .font(.system(size: 22, weight: .bold))
                            .foregroundColor(.white)
                        Text("Your training updates")
                            .font(.system(size: 12))
                            .foregroundColor(.white.opacity(0.75))
                    }
                    Spacer()
                    NotificationBadgeText("• \(vm.unreadCount) Unread")
                        .background(Capsule().fill(Color.white.opacity(0.15)))
                    Button { Task { await vm.markAllAsRead() } } label: {
                        Text("Mark all read")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 9)
                            .background(Color.white.opacity(0.15))
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 24)
            .padding(.bottom, 24)
        }
        .frame(height: 170)
        .clipShape(.rect(bottomLeadingRadius: 24, bottomTrailingRadius: 24))
        .padding(.horizontal, -16)
    }

    private var filterTabs: some View {
        HStack(spacing: 12) {
            ForEach(NotificationsViewModel.Filter.allCases, id: \.self) { filter in
                Button { vm.selectedFilter = filter } label: {
                    Text(filter.rawValue)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(vm.selectedFilter == filter ? .white : SPAColor.textSecondary)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 10)
                        .background(vm.selectedFilter == filter ? SPAColor.gold : Color.white)
                        .clipShape(Capsule())
                        .overlay(Capsule().stroke(SPAColor.divider, lineWidth: vm.selectedFilter == filter ? 0 : 1))
                }.buttonStyle(.plain)
            }
            Spacer()
        }
        .padding(.top, 14)
    }

    private func notificationGroup(title: String, events: [ScheduleEvent]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Text(title)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(SPAColor.navyMid.opacity(0.75))
                    .tracking(1.2)
                Rectangle().fill(SPAColor.divider).frame(height: 1)
            }
            ForEach(events) { event in NotificationRow(event: event) }
        }
    }
}
